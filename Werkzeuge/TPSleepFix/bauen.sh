#!/bin/bash
# Baut TPSleepFix.kext (Lilu-Plugin).
# Benoetigt: clang, ld64, MacKernelSDK (https://github.com/acidanthera/MacKernelSDK)
# und die Lilu-Quellen (https://github.com/acidanthera/Lilu).
# Aufruf: SDK=/pfad/MacKernelSDK LILU=/pfad/Lilu/Lilu ./bauen.sh
set -e
cd "$(dirname "$0")"
: "${SDK:?SDK=/pfad/zu/MacKernelSDK setzen}"; : "${LILU:?LILU=/pfad/zu/Lilu/Lilu setzen}"; LD=${LD:-ld}
F="-target x86_64-apple-macos10.6 -std=c++17 -O2 -mkernel -fapple-kext -fno-use-cxa-atexit -mllvm -disable-atexit-based-global-dtor-lowering -fno-exceptions -fno-rtti -fno-stack-protector -fno-builtin -fno-asynchronous-unwind-tables -mno-red-zone -nostdinc -DKERNEL -DKERNEL_PRIVATE -DDRIVER_PRIVATE -DAPPLE -DNeXT -D__APPLE__ -D__MACH__ -fno-common -msse3 -mssse3 -I$SDK/Headers -I$LILU -Wno-everything -DPRODUCT_NAME=TPSleepFix -DMODULE_VERSION=1.1.0"
mkdir -p o TPSleepFix.kext/Contents/MacOS
clang++ $F -c TPSleepFix.cpp -o o/a.o
clang++ $F -c "$LILU/Library/plugin_start.cpp" -o o/p.o
clang -target x86_64-apple-macos10.6 -mkernel -nostdinc -DKERNEL -I$SDK/Headers -Wno-everything -c info.c -o o/i.o
cp Info.plist TPSleepFix.kext/Contents/Info.plist
$LD -arch x86_64 -kext -undefined dynamic_lookup -no_fixup_chains -macos_version_min 10.6 -S \
  -o TPSleepFix.kext/Contents/MacOS/TPSleepFix o/a.o o/p.o o/i.o "$SDK/Library/x86_64/libkmod.a"
echo "Fertig: TPSleepFix.kext"
