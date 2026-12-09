#!/bin/zsh
# SICHERN: speichert den FERTIG INSTALLIERTEN Zustand der Iris-Xe-Beschleunigung (das, was "zsh install.sh" ins System
# geschrieben hat) in einen Ordner. Danach laesst er sich OHNE Quellcode, Compiler und Internet wiederherstellen.
#
#   zsh sichern.sh                          -> ~/XE-Sicherung-<Datum>
#   zsh sichern.sh /Pfad/Zielordner         -> eigener Zielordner
#   zsh sichern.sh --efi /Volumes/EFI/EFI   -> sichert zusaetzlich deinen EFI-Ordner (wenn die EFI-Partition eingehaengt ist)
# Nur lesen: das Skript aendert nichts am System. (Fragt einmal nach dem Passwort, weil die Dateien root gehoeren.)
set -e
HERE=${0:A:h}
R=${XE_ROOT:-}            # nur zum Testen; normal leer

rot()   { print -P "%F{red}✗ $1%f"; }
gruen() { print -P "%F{green}✓%f $1"; }
gelb()  { print -P "%F{yellow}! $1%f"; }
halt()  { rot "$1"; [[ -n $2 ]] && print "  $2"; exit 1; }

DEST=""; EFI=""
while (( $# )); do
  case "$1" in
    --efi) EFI="$2"; shift 2 ;;
    -*) halt "Unbekannte Option: $1" ;;
    *) DEST="$1"; shift ;;
  esac
done
[[ -n $DEST ]] || DEST=$HOME/XE-Sicherung-$(date +%Y%m%d)

[[ $(uname -s) == Darwin || -n $R ]] || halt "Das laeuft nur auf macOS."
(( EUID != 0 )) || [[ -n $R ]] || halt "Nicht mit sudo starten." "Das Skript fragt selbst nach dem Passwort."

# Alles, was install.sh / install-macos.sh ins System schreibt:
KERN=(AppleIntelTGLGraphics.kext AppleIntelTGLGraphicsFramebuffer.kext AppleIntelTGLGraphicsMTLDriver.bundle
      AppleIntelTGLGraphicsGLDriver.bundle AppleIntelTGLGraphicsVADriver.bundle AppleIntelTGLGraphicsVAME.bundle
      AppleIntelGraphicsShared.bundle HookCase.kext)
ITEMS=()
for k in $KERN; do ITEMS+=(/Library/Extensions/$k); done
ITEMS+=(/Library/GPUBundles/AppleIntelTGLGraphicsMTLDriver.bundle /Library/GPUBundles/AppleIntelGraphicsShared.bundle
        /System/Library/Caches/xe.bundle)

print -P "%B== Sicherung der Iris-Xe-Installation ==%b"
FEHLT=()
for p in $ITEMS; do [[ -d $R$p ]] || FEHLT+=($p); done
if (( ${#FEHLT} )); then
  rot "Diese Teile sind auf diesem System nicht installiert:"; for p in $FEHLT; do print "    $p"; done
  halt "Die Installation ist unvollstaendig, es wird nichts gesichert." "Sichere nur von einem System, auf dem die Beschleunigung laeuft."
fi
gruen "Alle ${#ITEMS} Teile gefunden"

[[ -e $DEST ]] && halt "Zielordner existiert schon: $DEST" "Anderen Ordner angeben oder den alten umbenennen."
mkdir -p $DEST/system
sudo -v

print "Kopiere ..."
for p in $ITEMS; do
  sudo mkdir -p "$DEST/system${p:h}"
  sudo ditto "$R$p" "$DEST/system$p"
  print "    $p"
done
sudo chown -R $(id -un) "$DEST"

# gebauter Boot-Kext (gehoert in die EFI, nicht ins System)
mkdir -p $DEST/EFI-Kext
NGK=""
for c in $HOME/xe/build/NootedGreen.kext /Volumes/EFI/EFI/OC/Kexts/NootedGreen.kext; do [[ -d $c ]] && { NGK=$c; break; }; done
if [[ -n $NGK ]]; then ditto "$NGK" "$DEST/EFI-Kext/NootedGreen.kext"; gruen "NootedGreen.kext gesichert (aus $NGK)"
else gelb "NootedGreen.kext nicht gefunden (weder ~/xe/build noch eingehaengte EFI). Den Kext bitte aus der EFI separat sichern."; fi

if [[ -n $EFI ]]; then
  [[ -d $EFI/OC ]] || halt "$EFI sieht nicht wie ein EFI-Ordner aus (EFI/OC fehlt)."
  ditto "$EFI" "$DEST/EFI"; gruen "EFI-Ordner gesichert"
fi

# Pruefsummen + Infos
( cd $DEST/system && find . -type f -print0 | xargs -0 shasum -a 256 ) > $DEST/pruefsummen.sha256
{
  echo "Gesichert am:    $(date '+%Y-%m-%d %H:%M:%S')"
  echo "macOS:           $(sw_vers -productVersion) (Build $(sw_vers -buildVersion))"
  echo "Kernel:          $(uname -rm)"
  echo "Modell:          $(sysctl -n hw.model 2>/dev/null)"
  echo "BUILD=$(sw_vers -buildVersion)"
  echo; echo "Gesicherte Teile:"; for p in $ITEMS; do echo "  $p"; done
  echo; echo "geladene Treiber:"; kmutil showloaded 2>/dev/null | grep -i -E "NootedGreen|TGL|HookCase|Lilu" || true
} > $DEST/info.txt
{ echo "--- pmset -g custom"; pmset -g custom 2>/dev/null; } > $DEST/pmset.txt 2>&1 || true

cp "$HERE/wiederherstellen.sh" $DEST/wiederherstellen.sh && chmod +x $DEST/wiederherstellen.sh
cp "$HERE/LIES-MICH.txt" $DEST/LIES-MICH.txt 2>/dev/null || true

print
gruen "Fertig: $DEST ($(du -sh $DEST | cut -f1))"
print "  Kopiere den ganzen Ordner an einen sicheren Ort (externe Platte, zweiter Rechner)."
print "  Wiederherstellen spaeter:  zsh $DEST/wiederherstellen.sh"
