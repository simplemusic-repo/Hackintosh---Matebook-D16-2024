#!/bin/bash
# Macht "Ruhezustand aus" rueckgaengig: Bildschirm und System schlafen gleichzeitig ein.
clear
echo "Ruhezustand wieder einschalten"
echo
sudo -v || { echo "Nichts geaendert."; read -n 1 -s -r -p "Taste druecken..."; exit 1; }
sudo pmset -b displaysleep 2 sleep 2
sudo pmset -c displaysleep 5 sleep 5
echo
echo "Fertig. Aktuelle Werte:"
pmset -g custom | grep -E "Power:|displaysleep| sleep "
echo
read -n 1 -s -r -p "Taste druecken zum Schliessen..."; echo
