#!/bin/bash
# Ruhezustand abschalten: nur der Bildschirm geht nach der eingestellten Zeit aus.
clear
echo "Ruhezustand ausschalten (nur der Bildschirm geht aus)"
echo
echo "Gleich wird dein Passwort abgefragt (beim Tippen unsichtbar)."
echo
sudo -v || { echo "Nichts geaendert."; read -n 1 -s -r -p "Taste druecken..."; exit 1; }
sudo pmset -a sleep 0 hibernatemode 0 standby 0 autopoweroff 0 powernap 0
sudo pmset -b displaysleep 2
sudo pmset -c displaysleep 5
echo
echo "Fertig. Aktuelle Werte:"
pmset -g custom | grep -E "Power:|displaysleep| sleep "
echo
echo "Hinweis: Zuklappen des Deckels und 'Ruhezustand' im Apfelmenue"
echo "schicken ihn weiterhin schlafen."
echo
read -n 1 -s -r -p "Taste druecken zum Schliessen..."; echo
