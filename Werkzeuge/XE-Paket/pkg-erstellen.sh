#!/bin/zsh
# PAKET ERSTELLEN: macht aus der FERTIG installierten Iris-Xe-Beschleunigung ein doppelklickbares .pkg,
# das die Dateien spaeter nur noch kopiert (nichts bauen, kein Internet, keine EFI).
#
#   zsh pkg-erstellen.sh                         liest die 11 Teile direkt aus deinem laufenden System
#   zsh pkg-erstellen.sh --quelle ORDNER         liest sie aus einem Ordner mit Library/ und System/ (z.B. .../XE-Sicherung-.../system)
#   zsh pkg-erstellen.sh --ausgabe /Pfad/x.pkg   eigener Dateiname
# Braucht nur Bordmittel von macOS (pkgbuild, productbuild, ditto, python3). Fragt einmal nach dem Passwort.
set -e
HERE=${0:A:h}

rot()   { print -P "%F{red}✗ $1%f"; }
gruen() { print -P "%F{green}✓%f $1"; }
halt()  { rot "$1"; [[ -n $2 ]] && print "  $2"; exit 1; }

QUELLE=""; OUT=""
while (( $# )); do
  case "$1" in
    --quelle) QUELLE="${2%/}"; shift 2 ;;
    --ausgabe) OUT="$2"; shift 2 ;;
    *) halt "Unbekannte Option: $1" ;;
  esac
done
for t in pkgbuild productbuild ditto python3 sw_vers; do command -v $t >/dev/null || halt "Werkzeug fehlt: $t"; done
(( EUID != 0 )) || halt "Nicht mit sudo starten." "Das Skript fragt selbst nach dem Passwort."
[[ -d $HERE/pkg ]] || halt "Der Ordner pkg/ neben dem Skript fehlt."

BUILD=$(sw_vers -buildVersion)
VERSION=$(date +%Y.%m.%d)
[[ -n $OUT ]] || OUT=$HOME/XE-IrisXe-$BUILD.pkg
[[ -e $OUT ]] && halt "Ausgabedatei existiert schon: $OUT" "Anderen Namen mit --ausgabe waehlen oder die Datei verschieben."

# Die 11 Teile, die "zsh install.sh" ins System geschrieben hat
EXT=(AppleIntelTGLGraphics.kext AppleIntelTGLGraphicsFramebuffer.kext AppleIntelTGLGraphicsMTLDriver.bundle
     AppleIntelTGLGraphicsGLDriver.bundle AppleIntelTGLGraphicsVADriver.bundle AppleIntelTGLGraphicsVAME.bundle
     AppleIntelGraphicsShared.bundle HookCase.kext)
GPU=(AppleIntelTGLGraphicsMTLDriver.bundle AppleIntelGraphicsShared.bundle)
Q=${QUELLE:-}
print -P "%B== .pkg aus der fertigen Installation erstellen ==%b"
print "Quelle: ${QUELLE:-laufendes System}   |   macOS-Build: $BUILD"

FEHLT=()
for k in $EXT; do [[ -d $Q/Library/Extensions/$k ]] || FEHLT+=(/Library/Extensions/$k); done
for k in $GPU; do [[ -d $Q/Library/GPUBundles/$k ]] || FEHLT+=(/Library/GPUBundles/$k); done
[[ -d $Q/System/Library/Caches/xe.bundle ]] || FEHLT+=(/System/Library/Caches/xe.bundle)
if (( ${#FEHLT} )); then
  rot "Diese Teile fehlen in der Quelle:"; for p in $FEHLT; do print "    $p"; done
  halt "Es wird nichts erstellt." "Nur von einem System erstellen, auf dem die Beschleunigung installiert ist und laeuft."
fi
gruen "Alle 11 Teile gefunden"

WORK=$(mktemp -d /tmp/xepkg.XXXXXX)
STAGE=$WORK/root; SUP="Library/Application Support/XeIrisXe"
mkdir -p $STAGE/Library/Extensions $STAGE/Library/GPUBundles "$STAGE/$SUP" $WORK/scripts $WORK/res
sudo -v
print "Kopiere die Dateien in den Paket-Rohling ..."
for k in $EXT; do sudo ditto "$Q/Library/Extensions/$k" "$STAGE/Library/Extensions/$k"; done
for k in $GPU; do sudo ditto "$Q/Library/GPUBundles/$k" "$STAGE/Library/GPUBundles/$k"; done
# xe.bundle liegt im Paket unter "Application Support"; postinstall kopiert es nach /System/Library/Caches
sudo ditto "$Q/System/Library/Caches/xe.bundle" "$STAGE/$SUP/xe.bundle"
sudo cp "$HERE/pkg/deinstallieren.sh" "$STAGE/$SUP/deinstallieren.sh"
sudo chmod 755 "$STAGE/$SUP/deinstallieren.sh"
sudo chown -R root:wheel $STAGE

# Skripte und Texte mit dem Build/Versionsstand fuellen
for f in preinstall postinstall; do sed "s/@@BUILD@@/$BUILD/g" $HERE/pkg/$f > $WORK/scripts/$f; chmod 755 $WORK/scripts/$f; done
for f in welcome.txt conclusion.txt; do sed "s/@@BUILD@@/$BUILD/g" $HERE/pkg/$f > $WORK/res/$f; done
sed "s/@@BUILD@@/$BUILD/g; s/@@VERSION@@/$VERSION/g" $HERE/pkg/distribution.xml.in > $WORK/distribution.xml

# Bundles NICHT verschieben/relozieren lassen und immer ueberschreiben (sonst koennte der Installer sie umleiten oder auslassen)
sudo pkgbuild --analyze --root $STAGE $WORK/components.plist >/dev/null
python3 - $WORK/components.plist <<'PY'
import plistlib, sys
f = sys.argv[1]; d = plistlib.load(open(f, 'rb'))
for e in d:
    e['BundleIsRelocatable'] = False
    e['BundleIsVersionChecked'] = False
    e['BundleHasStrictIdentifier'] = False
    e['BundleOverwriteAction'] = 'overwrite'
plistlib.dump(d, open(f, 'wb'))
print("   %d Bundles im Paket auf 'nicht verschieben, immer ueberschreiben' gesetzt" % len(d))
PY
print "Baue das Paket ..."
sudo pkgbuild --root $STAGE --component-plist $WORK/components.plist --scripts $WORK/scripts \
  --identifier de.xe.irisxe.accel --version $VERSION --install-location / --ownership preserve $WORK/component.pkg >/dev/null
productbuild --distribution $WORK/distribution.xml --resources $WORK/res --package-path $WORK "$OUT" >/dev/null
sudo chown $(id -un) "$OUT"
sudo rm -rf $WORK

gruen "Fertig: $OUT ($(du -h "$OUT" | cut -f1))"
print "  SHA-256: $(shasum -a 256 "$OUT" | cut -d' ' -f1)"
print
print "Installieren (ohne Internet, ohne Bauen):"
print "  Doppelklick (falls macOS blockt: Rechtsklick > Oeffnen)   oder   sudo installer -pkg \"$OUT\" -target /"
print "Hinweis: Das Paket ist nur fuer macOS-Build $BUILD. Den Boot-Kext in der EFI kopierst du wie gewohnt selbst."
