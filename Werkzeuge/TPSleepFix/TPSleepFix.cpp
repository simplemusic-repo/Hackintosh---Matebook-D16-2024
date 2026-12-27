// SPDX-License-Identifier: BSD-3-Clause
// Stops VoodooI2CHID's polling timer (and powers the touchpad down) before system
// sleep, and starts it again after wake, by calling the device's own setPowerState().
// After wake it also re-enumerates the Intel Bluetooth USB device (8087:xxxx), so that
// IntelBluetoothFirmware uploads the firmware again (the chip loses it in S0ix).
// No code is patched. Disable everything with -tpsfoff, only the Bluetooth part with -tpsfnobt.
#include <Headers/plugin_start.hpp>
#include <Headers/kern_api.hpp>
#include <Headers/kern_util.hpp>
#include <IOKit/IOService.h>
#include <IOKit/IOMessage.h>
#include <IOKit/pwr_mgt/RootDomain.h>
#include <libkern/c++/OSIterator.h>
#include <IOKit/usb/IOUSBHostDevice.h>
#include <kern/thread_call.h>

static IONotifier *sleepNotifier, *rootNotifier;
static volatile SInt32 stops, starts, btResets;
static thread_call_t btCall;
// Direct call by symbol: independent of the vtable layout of IOUSBHostDevice.
extern "C" IOReturn tpsfUSBReset(IOUSBHostDevice *dev) __asm("__ZN15IOUSBHostDevice5resetEv");
static bool btEnabled = true;

static void resetBluetooth(thread_call_param_t, thread_call_param_t) {
	auto match = IOService::serviceMatching("IOUSBHostDevice");
	if (!match) return;
	if (auto it = IOService::getMatchingServices(match)) {
		while (auto dev = OSDynamicCast(IOUSBHostDevice, it->getNextObject())) {
			auto vid = OSDynamicCast(OSNumber, dev->getProperty(kUSBHostMatchingPropertyVendorID));
			if (!vid || vid->unsigned32BitValue() != 0x8087) continue;
			IOReturn r = tpsfUSBReset(dev);
			__atomic_fetch_add(&btResets, 1, __ATOMIC_RELAXED);
			SYSLOG("tpsf", "bluetooth reset -> %x", r);
		}
		it->release();
	}
	match->release();
	IORegistryEntry::getRegistryRoot()->setProperty("TPSleepFixBTResets", static_cast<unsigned long long>(btResets), 32);
}

static void forEachTouchpad(unsigned long state) {
	auto match = IOService::serviceMatching("VoodooI2CHIDDevice");
	if (!match) return;
	if (auto it = IOService::getMatchingServices(match)) {
		while (auto dev = OSDynamicCast(IOService, it->getNextObject())) {
			IOReturn r = dev->setPowerState(state, dev);
			if (state == 0) __atomic_fetch_add(&stops, 1, __ATOMIC_RELAXED);
			else __atomic_fetch_add(&starts, 1, __ATOMIC_RELAXED);
			SYSLOG("tpsf", "%s %s -> %x", dev->getName(), state ? "start" : "stop", r);
		}
		it->release();
	}
	match->release();
	auto root = IORegistryEntry::getRegistryRoot();
	root->setProperty("TPSleepFixStops", static_cast<unsigned long long>(stops), 32);
	root->setProperty("TPSleepFixStarts", static_cast<unsigned long long>(starts), 32);
}

static IOReturn sleepWake(void *, void *, UInt32 type, IOService *, void *, vm_size_t) {
	if (type == kIOMessageSystemWillSleep) forEachTouchpad(0);
	else if (type == kIOMessageSystemHasPoweredOn) {
		forEachTouchpad(1);
		if (btEnabled && btCall) {
			uint64_t deadline;
			clock_interval_to_deadline(3, kSecondScale, &deadline);
			thread_call_enter_delayed(btCall, deadline);
		}
	}
	return kIOReturnSuccess;
}

static bool rootPublished(void *, void *, IOService *, IONotifier *) {
	if (!sleepNotifier) sleepNotifier = registerPrioritySleepWakeInterest(sleepWake, nullptr, nullptr);
	IORegistryEntry::getRegistryRoot()->setProperty("TPSleepFixActive", sleepNotifier != nullptr);
	return true;
}

static void pluginStart() {
	char tmp[16];
	btEnabled = !PE_parse_boot_argn("-tpsfnobt", tmp, sizeof(tmp));
	btCall = thread_call_allocate(resetBluetooth, nullptr);
	auto match = IOService::serviceMatching("IOPMrootDomain");
	if (!match) return;
	rootNotifier = IOService::addMatchingNotification(gIOPublishNotification, match, rootPublished, nullptr);
	match->release();
}

static const char *bootargOff[] { "-tpsfoff" };
static const char *bootargDebug[] { "-tpsfdbg" };
static const char *bootargBeta[] { "-tpsfbeta" };

PluginConfiguration ADDPR(config) {
	xStringify(PRODUCT_NAME), parseModuleVersion(xStringify(MODULE_VERSION)), LiluAPI::AllowNormal,
	bootargOff, arrsize(bootargOff), bootargDebug, arrsize(bootargDebug), bootargBeta, arrsize(bootargBeta),
	KernelVersion::Tahoe, KernelVersion::Tahoe, pluginStart
};
