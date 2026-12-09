#!/bin/zsh
# Entfernt die Iris-Xe-Beschleunigung wieder (entspricht install.sh --uninstall). Mit: sudo zsh deinstallieren.sh
[[ $EUID -eq 0 ]] || { echo "Bitte mit sudo starten:  sudo zsh $0"; exit 1; }
for k in AppleIntelTGLGraphics.kext AppleIntelTGLGraphicsFramebuffer.kext AppleIntelTGLGraphicsMTLDriver.bundle \
         AppleIntelTGLGraphicsGLDriver.bundle AppleIntelTGLGraphicsVADriver.bundle AppleIntelTGLGraphicsVAME.bundle \
         AppleIntelGraphicsShared.bundle HookCase.kext; do rm -rf /Library/Extensions/$k; done
rm -rf /Library/GPUBundles/AppleIntelTGLGraphicsMTLDriver.bundle /Library/GPUBundles/AppleIntelGraphicsShared.bundle
rm -rf /System/Library/Caches/xe.bundle
/usr/bin/kmutil load -z --load-style match-only 2>/dev/null || true
echo "Entfernt. WICHTIG: In der EFI vorher NootedGreen.kext deaktivieren bzw. config-sicher nutzen, dann neu starten."
echo "(Dieser Ordner /Library/Application Support/XeIrisXe kann danach geloescht werden.)"
