// SPDX-License-Identifier: BSD-3-Clause
// Stops VoodooI2CHID's polling timer (and powers the touchpad down) before system
// sleep, and starts it again after wake, by calling the device's own setPowerState().
// No code is patched. Disable with -tpsfoff.
#include <Headers/plugin_start.hpp>
#include <Headers/kern_api.hpp>
#include <Headers/kern_util.hpp>
#include <IOKit/IOService.h>
#include <IOKit/IOMessage.h>
#include <IOKit/pwr_mgt/RootDomain.h>
#include <libkern/c++/OSIterator.h>

static IONotifier *sleepNotifier, *rootNotifier;
static volatile SInt32 stops, starts;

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
	else if (type == kIOMessageSystemHasPoweredOn) forEachTouchpad(1);
	return kIOReturnSuccess;
}

static bool rootPublished(void *, void *, IOService *, IONotifier *) {
	if (!sleepNotifier) sleepNotifier = registerPrioritySleepWakeInterest(sleepWake, nullptr, nullptr);
	IORegistryEntry::getRegistryRoot()->setProperty("TPSleepFixActive", sleepNotifier != nullptr);
	return true;
}

static void pluginStart() {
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
