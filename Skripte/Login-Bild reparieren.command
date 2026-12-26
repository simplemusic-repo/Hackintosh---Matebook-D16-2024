#!/bin/bash
# Erlaubt dem Anmeldefenster, dein Hintergrundbild zu lesen.
# Ohne das zeigt es Apples Standardbild (DefaultAerial), das mit WhateverXe Streifen bekommt.
clear
echo "Login-Bild reparieren"
echo
echo "Gleich wird dein Passwort abgefragt (beim Tippen unsichtbar)."
echo
sudo -v || { echo "Nichts geaendert."; read -n 1 -s -r -p "Taste druecken..."; exit 1; }
sudo chmod -R +a "_securityagent allow read,execute,readattr,readextattr,readsecurity,file_inherit,directory_inherit" /var/db/Wallpapers && echo "Fertig. Einmal abmelden oder neu starten, dann sollte dein eigenes Bild erscheinen." || echo "Achtung: Das hat nicht geklappt."
echo
read -n 1 -s -r -p "Taste druecken zum Schliessen..."; echo
