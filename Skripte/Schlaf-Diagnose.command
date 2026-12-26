#!/bin/bash
# Speichert nach einem Ruhezustand die Werte von S0ixStandby auf den Schreibtisch.
clear
F=~/Desktop/s0ix.txt
ioreg -rd1 -c S0ixStandby -w0 > "$F"
pmset -g log | grep -E "Sleep  |Wake  |DarkWake" | tail -12 >> "$F"
ioreg -l -d1 -w0 | grep "\"TPSleepFix" >> "$F"
if grep -q '"Sleep count" = 0' "$F"; then
  echo "Achtung: Seit dem Start gab es noch keinen Ruhezustand."
  echo "Erst schlafen lassen, aufwecken, dann dieses Skript nochmal starten."
else
  echo "Gespeichert: s0ix.txt auf dem Schreibtisch."
fi
echo; read -n 1 -s -r -p "Taste druecken zum Schliessen..."; echo
