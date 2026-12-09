#!/bin/zsh
# WIEDERHERSTELLEN: spielt die gesicherte Iris-Xe-Installation zurueck (ohne Internet, ohne Compiler, ohne Quellcode).
#   zsh wiederherstellen.sh                 pruefen und einspielen
#   zsh wiederherstellen.sh --nur-pruefen   nur Pruefsummen und System kontrollieren
# Gebraucht wird danach: Neustart (und ggf. Freigabe unter Systemeinstellungen > Datenschutz & Sicherheit).
set -e
HERE=${0:A:h}
R=${XE_ROOT:-}            # nur zum Testen; normal leer

rot()   { print -P "%F{red}✗ $1%f"; }
gruen() { print -P "%F{green}✓%f $1"; }
gelb()  { print -P "%F{yellow}! $1%f"; }
halt()  { rot "$1"; [[ -n $2 ]] && print "  $2"; exit 1; }

NUR=0; [[ "$1" == --nur-pruefen ]] && NUR=1
print -P "%B== Iris-Xe-Installation wiederherstellen ==%b"
[[ $(uname -s) == Darwin || -n $R ]] || halt "Das laeuft nur auf macOS."
(( EUID != 0 )) || [[ -n $R ]] || halt "Nicht mit sudo starten." "Das Skript fragt selbst nach dem Passwort."
[[ -d $HERE/system && -f $HERE/pruefsummen.sha256 ]] || halt "Das ist kein vollstaendiger Sicherungsordner (system/ oder pruefsummen.sha256 fehlt)."

# 1. Pruefsummen
print "Pruefe Dateien ..."
if ( cd $HERE/system && shasum -a 256 -c ../pruefsummen.sha256 >/dev/null 2>&1 ); then
  gruen "Alle $(wc -l < $HERE/pruefsummen.sha256 | tr -d ' ') Dateien sind unveraendert (SHA-256 stimmt)"
else
  ( cd $HERE/system && shasum -a 256 -c ../pruefsummen.sha256 2>&1 | grep -v ': OK$' | head -10 ) || true
  halt "Die Sicherung ist beschaedigt oder veraendert." "Nicht einspielen. Eine andere Kopie der Sicherung verwenden."
fi

# 2. macOS-Version
SAVED=$(grep '^BUILD=' $HERE/info.txt 2>/dev/null | cut -d= -f2)
NOW=$(sw_vers -buildVersion 2>/dev/null || echo ?)
if [[ -n $SAVED && $SAVED == $NOW ]]; then gruen "macOS-Build passt ($NOW)"
else gelb "Gesichert unter Build $SAVED, jetzt laeuft $NOW. Die Treiber sind an diesen Build gebunden."
     [[ $XE_FORCE == 1 ]] || { (( NUR )) || halt "Abbruch zur Sicherheit." "Mit XE_FORCE=1 trotzdem einspielen (auf eigenes Risiko)."; }; fi

(( NUR )) && { gruen "Pruefung abgeschlossen (nichts geaendert)."; exit 0; }

# 3. Bestaetigung
print; print "Folgendes wird im System ERSETZT:"
ITEMS=()
for d in $HERE/system/Library/Extensions/* $HERE/system/Library/GPUBundles/* $HERE/system/System/Library/Caches/*; do
  [[ -d $d ]] && ITEMS+=(${d#$HERE/system})
done
for p in $ITEMS; do print "    $p"; done
print -n "Fortfahren? [j/N] "; read -r a; [[ $a == [jJyY]* ]] || halt "Abgebrochen."

# 4. Einspielen (wie install-macos.sh: ditto + root:wheel)
sudo -v
for p in $ITEMS; do
  sudo rm -rf "$R$p"; sudo mkdir -p "$R${p:h}"
  sudo ditto "$HERE/system$p" "$R$p"
  sudo chown -R root:wheel "$R$p"
  print "    eingespielt: $p"
done

# 5. Kexts im Auxiliary Kernel Collection registrieren (wie install-macos.sh)
if [[ -z $R ]]; then
  print "Registriere Kexts ..."
  sudo /usr/bin/kmutil load -z --load-style match-only \
    -p /Library/Extensions/AppleIntelTGLGraphics.kext -p /Library/Extensions/AppleIntelTGLGraphicsFramebuffer.kext \
    -p /Library/Extensions/HookCase.kext 2>&1 || true
fi

print; gruen "Fertig."
print "  1. Falls macOS fragt: Systemeinstellungen > Datenschutz & Sicherheit > Erweiterung zulassen."
print "  2. Neu starten."
[[ -d $HERE/EFI-Kext/NootedGreen.kext ]] && print "  3. Der Boot-Kext liegt in: $HERE/EFI-Kext/NootedGreen.kext (gehoert in EFI/OC/Kexts/)."
print "  Pruefen danach:  kmutil showloaded | grep NootedGreen"
