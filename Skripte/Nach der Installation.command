#!/bin/bash
# Einmalige Einstellungen nach einer frischen macOS-Installation
# (Huawei MateBook D16 2024, OpenCore).

clear
echo "=================================================="
echo "  MateBook D16 - Einstellungen nach der Installation"
echo "=================================================="
echo
echo "Dieses Skript setzt die Energie-Einstellungen fuer einen"
echo "funktionierenden Ruhezustand:"
echo "  - Hibernation, Power Nap und Co. aus"
echo "  - Bildschirm und System schlafen gleichzeitig ein"
echo "    (Akku: 2 Minuten, Netzteil: 5 Minuten)"
echo "  - Anmeldefenster darf dein Hintergrundbild lesen"
echo
echo "Gleich wird dein Passwort abgefragt. Beim Tippen ist nichts"
echo "zu sehen, das ist normal. Danach mit Enter bestaetigen."
echo

if ! sudo -v; then
    echo
    echo "Passwort nicht akzeptiert, es wurde nichts geaendert."
    read -n 1 -s -r -p "Taste druecken zum Schliessen..."
    exit 1
fi

ok=1
sudo pmset -a hibernatemode 0 standby 0 autopoweroff 0 powernap 0 tcpkeepalive 0 proximitywake 0 || ok=0
sudo pmset -b displaysleep 2 sleep 2 || ok=0
sudo pmset -c displaysleep 5 sleep 5 || ok=0
sudo chmod -R +a "_securityagent allow read,execute,readattr,readextattr,readsecurity,file_inherit,directory_inherit" /var/db/Wallpapers || ok=0

echo
if [ $ok -eq 1 ]; then
    echo "Fertig. Die Einstellungen sind gesetzt und bleiben dauerhaft erhalten."
else
    echo "Achtung: Mindestens eine Einstellung konnte nicht gesetzt werden."
fi
echo
echo "Aktuelle Werte:"
pmset -g custom | grep -E "Power:|displaysleep|^ sleep| sleep |hibernatemode|standby |powernap"

echo
if pkgutil --pkgs 2>/dev/null | grep -qi "whateverxe"; then
    v=$(pkgutil --pkg-info org.b00t0x.WhateverXe.Tahoe 2>/dev/null | awk '/version/{print $2}')
    echo "WhateverXe Graphics ist installiert${v:+ (Version $v)}."
    [ -n "$v" ] && [ "$v" != "0.4.5" ] && echo "Hinweis: Zu dieser EFI gehoert Version 0.4.5."
else
    echo "Noch zu tun: WhateverXe Graphics 0.4.5 installieren und neu starten:"
    echo "  https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.5"
fi

echo
echo "Wichtig: Wird spaeter in den Systemeinstellungen die Zeit fuer das"
echo "Ausschalten des Bildschirms geaendert, dieses Skript erneut ausfuehren"
echo "oder displaysleep und sleep per pmset wieder gleich setzen."
echo
read -n 1 -s -r -p "Taste druecken zum Schliessen..."
echo
