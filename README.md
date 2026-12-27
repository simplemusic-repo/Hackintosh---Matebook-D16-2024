# Hackintosh – Huawei MateBook D16 2024 (i5-12450H) mit macOS Tahoe

OpenCore-EFI und Anleitung für das **Huawei MateBook D16 2024 (MCLF-XX, i5-12450H, Intel-UHD-Grafik)** unter **macOS Tahoe 26.7.5**, mit Grafikbeschleunigung über **WhateverXe** und funktionierendem **Ruhezustand** über **S0ixStandby**.

Die EFI ist fertig: Nach der Installation von macOS musst du nur noch das Paket **WhateverXe Graphics** installieren und einmal das Skript `Nach der Installation.command` ausführen. Kein Xcode, kein Selberbauen.

> ℹ️ Getestet mit macOS Tahoe **26.7.4 und 26.7.5**. Andere Versionen sind nicht getestet.

> ⚠️ Hackintosh ist inoffiziell. Alles hier geschieht auf eigene Verantwortung. Mach vorher ein Backup und halte einen Boot-Stick mit funktionierender EFI bereit.

## Hardware

| Bereich | Verbaut |
|---|---|
| Gerät | Huawei MateBook D16 2024, Modell MCLF-XX (Board MCLF-XX-PCB), BIOS 1.08 |
| CPU | Intel Core i5-12450H (Alder Lake-H, 4 P- + 4 E-Kerne, 8 Kerne / 12 Threads) |
| Grafik | Intel UHD Graphics (Alder Lake-P GT1, PCI-ID 8086:46A3) |
| Display | 16 Zoll, 1920 × 1200 (16:10) |
| RAM | 16 GB LPDDR5, fest verlötet |
| SSD | NVMe, PCI-ID 2646:5017 (Kingston) |
| WLAN / Bluetooth | Intel AX201 (CNVi, PCI 8086:51F0; Bluetooth am USB 8087:0026) |
| Audio | Intel Alder-Lake-PCH-HDA (8086:51C8) mit Codec SN6140, Layout-ID 15 |
| Touchpad | I²C-HID am Controller I2C0 |
| Tastatur | PS/2 (VoodooPS2) |

## Was funktioniert

| Funktion | Status |
|---|---|
| Grafikbeschleunigung (Metal) | ✅ WhateverXe + WhateverXe Graphics |
| Display, Helligkeit, Helligkeitstasten | ✅ |
| Anmeldefenster ohne Grafikfehler | ✅ nach `Login-Bild reparieren.command` |
| Audio (Lautsprecher, Kopfhörer) | ✅ AppleALC + SimpleHDA |
| WLAN | ✅ |
| Bluetooth | ✅ auch nach dem Ruhezustand (TPSleepFix lädt die Firmware neu) |
| Touchpad inkl. Gesten | ✅ VoodooI2C im Polling-Modus |
| Tastatur | ✅ |
| USB | ✅ eigene USB-Map |
| NVMe-SSD | ✅ |
| Akku-Anzeige | ✅ |
| **Ruhezustand / Aufwachen** | ✅ auch nach Stunden, am Akku und am Netzteil. Wecken mit Einschaltknopf, Leertaste oder Aufklappen |
| Herunterfahren / Neustart | ✅ |
| Startbild | Apfel-Logo statt Text, im Bootmenü nur startfähige Laufwerke |

## Bekannte Einschränkungen

- **Stromverbrauch im Ruhezustand:** etwa 2–3 % Akku pro Stunde. Der Prozessor erreicht im Schlaf noch nicht seinen tiefsten Zustand (PC10). Über Nacht also lieber ans Netzteil hängen oder ausschalten.
- **Touchpad weckt nicht.** Zum Wecken Einschaltknopf, Leertaste oder Deckel nehmen.
- **Externe USB-Geräte wecken nicht.** Das ist Absicht: Sonst weckt der USB-C-Ladeanschluss das Notebook am Netzteil ständig, und es bleibt irgendwann hängen (siehe `SSDT-GPRW`).
- **Touchpad bleibt im Polling-Modus.** Ohne `-vi2c-force-polling` ruckelt es, mit dem GPIO-Interrupt-Modus geht es gar nicht.
- **Lange Pause beim Start** mit eingestecktem USB-Stick: Manche Sticks lösen einen Timeout (`MODE_SENSE_06`) aus. Ohne Stick ist die Pause weg.

## Inhalt des Repos

| Ordner | Inhalt |
|---|---|
| `EFI-Beispiel/EFI` | Fertige OpenCore-EFI (ohne Seriennummern, siehe Schritt 2) |
| `Skripte/` | Doppelklick-Skripte für nach der Installation |
| `docs/` | Quelltexte von `SSDT-TPDX` (Touchpad) und `SSDT-GPRW` (kein Wecken durch USB) |
| `Werkzeuge/TPSleepFix` | Quelltext und Bauskript von `TPSleepFix.kext` |
| `Werkzeuge/acpi-auslesen.py` | Hilfsskript zum Auslesen von ACPI-Tabellen |
| `Werkzeuge/gltest.*` | Kleiner OpenGL-Test (Diagnose) |

Die frühere Version dieses Repos mit NootedGreen (macOS 26.7.1, Nacharbeit mit Xcode) liegt im Zweig [`v1-nootedgreen`](../../tree/v1-nootedgreen).

## Schritt-für-Schritt-Anleitung

### 1. Vorbereitung
1. Im BIOS **Secure Boot ausschalten**.
2. Einen macOS-Tahoe-Installationsstick erstellen (z. B. mit `createinstallmedia`).
3. Den Ordner `EFI` aus `EFI-Beispiel` auf die EFI-Partition des Sticks kopieren.

### 2. Eigene Seriennummern eintragen (wichtig!)
In `EFI/OC/config.plist` stehen unter `PlatformInfo → Generic` nur Platzhalter. Erzeuge eigene Werte für **MacBookPro16,2** mit [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) und trage sie ein:
- `SystemSerialNumber`
- `MLB`
- `SystemUUID`
- `ROM` (z. B. die MAC-Adresse deines WLANs)

Benutze **nie** die Platzhalter oder fremde Seriennummern. Lade deine eigene `config.plist` mit echten Werten auch nicht öffentlich hoch.

### 3. macOS installieren
Vom Stick starten und macOS installieren. Während der Installation startet der Rechner mehrfach neu, jedes Mal wieder über OpenCore starten. Danach die EFI vom Stick auf die EFI-Partition der SSD kopieren.

### 4. WhateverXe Graphics installieren (Grafikbeschleunigung)
Nach der Installation läuft macOS zunächst **ohne Grafikbeschleunigung**: Fenster und Animationen ruckeln, das ist normal. Die Beschleunigung kommt erst mit dem Paket **WhateverXe Graphics**. Es installiert die Grafiktreiber unter `/Library`, an den Systemdateien und an der EFI ändert es nichts.

> ⚠️ Nimm **Version 0.4.5**, nicht die neueste. Sie passt zur `WhateverXe.kext` 0.8.6 in dieser EFI. Mit 0.4.6 gibt es Grafikfehler.

1. Auf der Release-Seite [WhateverXe Graphics v0.4.5](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.5) die Datei `WhateverXe-Graphics-0.4.5.pkg` herunterladen.
2. Das Paket öffnen. Es ist nicht von Apple signiert, deshalb blockt macOS den Doppelklick: **Rechtsklick → Öffnen**, oder unter Systemeinstellungen → Datenschutz & Sicherheit „Trotzdem öffnen“ klicken.
3. Installation durchlaufen lassen und das Passwort eingeben. Erst neu starten, wenn die Installation erfolgreich abgeschlossen ist.
4. **Neu starten.**
5. Prüfen, ob es geklappt hat:
   ```
   pkgutil --pkg-info org.b00t0x.WhateverXe.Tahoe
   system_profiler SPDisplaysDataType | grep -i metal
   ```
   Die erste Zeile muss `version: 0.4.5` zeigen, die zweite eine Metal-Unterstützung. Das Skript `Nach der Installation.command` prüft die Version ebenfalls.

**Falls schon eine andere Version installiert ist** (z. B. 0.4.6):
1. Das `uninstall.sh` aus dem [WhateverXe-Graphics-Repo](https://github.com/b00t0x/WhateverXe-Graphics) herunterladen und ausführen:
   ```
   sudo bash ~/Downloads/uninstall.sh
   ```
2. Neu starten.
3. Dann 0.4.5 wie oben installieren.

**Nach einem macOS-Update:** Läuft die Grafik danach wieder ruckelig, hat das Update das Paket entfernt. Einfach 0.4.5 erneut installieren und neu starten. Bekommt das Anmeldefenster wieder Streifen, `Login-Bild reparieren.command` ausführen.

### 5. Skripte ausführen
Im Ordner `Skripte` liegen Doppelklick-Skripte. Beim ersten Mal blockt macOS sie eventuell: Rechtsklick → Öffnen.

| Skript | Wozu |
|---|---|
| `Nach der Installation.command` | **Einmal ausführen.** Stellt die Energieeinstellungen so ein, dass der Ruhezustand zuverlässig funktioniert (Bildschirm und System schlafen gleichzeitig: Akku 2 Min., Netzteil 5 Min.), und erlaubt dem Anmeldefenster dein Hintergrundbild. Prüft außerdem die Version von WhateverXe Graphics. |
| `Login-Bild reparieren.command` | Falls das Anmeldefenster wieder Streifen zeigt, z. B. nach einem macOS-Update. |
| `Ruhezustand aus.command` | Schaltet den System-Ruhezustand ab, nur der Bildschirm geht noch aus. |
| `Ruhezustand wieder an.command` | Macht das wieder rückgängig. |
| `Schlaf-Diagnose.command` | Nach einem Ruhezustand ausführen. Speichert die Messwerte von S0ixStandby als `s0ix.txt` auf dem Schreibtisch (für Fehlersuche). |

Wichtig für den Ruhezustand: `displaysleep` und `sleep` müssen **gleich** sein. Geht der Bildschirm früher aus als das System einschläft, wacht das Notebook danach nicht mehr auf.

## Technische Details

### Grafik
- `WhateverXe.kext` **0.8.6** (Fork von [brandonedley](https://github.com/brandonedley/WhateverXe), Zweig mit S0ix-Unterstützung)
- Boot-Argumente: `-allow3d -igfxdvmt -disablegfxfirmware igfxonln=1 -wex-s0-csb-resync -wex-d13-dc9-pwroff`
- **Login-Glitch:** Das Anmeldefenster darf `/var/db/Wallpapers` normalerweise nicht lesen und zeigt dann Apples Standardbild, das mit WhateverXe Streifen bekommt. Die Lösung (steckt in den Skripten):
  ```
  sudo chmod -R +a "_securityagent allow read,execute,readattr,readextattr,readsecurity,file_inherit,directory_inherit" /var/db/Wallpapers
  ```

### Ruhezustand (S0ix / Deep Idle)
- `S0ixStandby.kext` **0.10.8** von [labrouss](https://github.com/labrouss/S0ixStandby) mit `DeepIdleInputWake.kext`, `SSDT-DEEPIDLE` und `SSDT-LIDWAKE`
- Boot-Argumente:
  - `-s0ixgpureset`: Grafik nach dem Aufwachen zurücksetzen. Ohne das wacht er nach längerem Schlaf nicht auf.
  - `-s0ixpwrbtnwake -s0ixwifipm -s0ixlpssd3`: Wecken per Einschaltknopf, WLAN und Touchpad-Controller schlafen
  - `-s0ixacnortc`: am Netzteil keine Wartungs-Weckvorgänge
  - `-s0ixhdapm s0ixhdapg=0`: Audio schläft
  - `-s0ixd3 s0ixd3skip=02.0,14.2,16.0,1f.3`: Chip-Funktionen ohne macOS-Treiber schlafen (Grafik, ME, Shared SRAM und Audio ausgenommen)
- **`SSDT-GPRW`** + ACPI-Umbenennung `GPRW → XGPR`: USB und der USB-C-Anschluss (`XDCI`) dürfen nicht wecken. Ohne das weckt der Ladeanschluss das Notebook am Netzteil fast jede Minute, und nach einigen Stunden bleibt es beim Wiedereinschlafen hängen.
- **`TPSleepFix.kext`** 1.1.0 (eigener, kleiner Lilu-Plugin, Quelltext in `Werkzeuge/TPSleepFix`):
  - VoodooI2C bekommt bei S0ix den Schlafbefehl nicht. TPSleepFix hält deshalb das Touchpad-Polling vor dem Einschlafen an und startet es nach dem Aufwachen wieder.
  - Der Intel-Bluetooth-Chip verliert im Schlaf seine Firmware. TPSleepFix meldet ihn etwa 3 Sekunden nach dem Aufwachen einmal am USB ab und wieder an, damit `IntelBluetoothFirmware` die Firmware neu lädt. Bluetooth trennt sich dabei kurz.
  - Boot-Argumente: `-tpsfoff` schaltet TPSleepFix ganz ab, `-tpsfnobt` nur den Bluetooth-Teil.

### CPU
- `Cpuid1Data` `E5060700 00008000 00000000 00000000`, `Cpuid1Mask` `FFFFFFFF 0000FF00 00000000 00000000` (Ice-Lake-Kennung plus fester Wert für die Thread-Zahl). **Ohne den Zusatz bleibt der Start hängen** (bei `EXITBS:START` bzw. Apfel ohne Ladebalken).
- `CpuTopologyRebuild.kext` + `ctrsmt=full` für die Hybrid-Kerne

### Touchpad
- `VoodooI2C` 2.9.1 + `VoodooI2CHID` mit `-vi2c-force-polling`
- `SSDT-TPDX` bildet eine `PNP0C50`-Brücke zum nativen Touchpad `TPD0` der DSDT (Quelltext: `docs/SSDT-TPDX.dsl`)

### Audio und Bluetooth
- `AppleALC` 1.9.6 (gepatcht für SN6140) + `SimpleHDA`, Boot-Argumente `alcid=15 shda-lang=de`, `hda-gfx` in den Device-Properties
- `IntelBluetoothFirmware`, `IntelBTPatcher` 2.5.3, `BlueToolFixup` 2.7.2, Boot-Argument `-btlfxboardid`

### Bootmenü
- Kein `-v`, Apfel-Logo statt Text
- `EFI/BOOT/.contentVisibility` mit `Disabled` blendet den EFI-Eintrag aus. Andere startfähige Laufwerke (z. B. Windows) bleiben sichtbar.

### Weitere Kexts
Lilu 1.7.3, VirtualSMC 1.3.9 (+ SMCBatteryManager, SMCProcessor, SMCSuperIO, SMCLightSensor), ECEnabler, BrightnessKeys, RestrictEvents, AMFIPass, ForbiddenItlwm (WLAN), NVMeFix 1.1.4, VoodooPS2Controller 2.3.8, USBToolBox + UTBMap

## Danksagung
- [b00t0x/WhateverXe](https://github.com/b00t0x/WhateverXe) und [WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics), [brandonedley/WhateverXe](https://github.com/brandonedley/WhateverXe) (S0ix-Zweig)
- [labrouss/S0ixStandby](https://github.com/labrouss/S0ixStandby)
- [alessandroamodei90-code/Hackintosh-Tahoe-Matebook-D16-2024](https://github.com/alessandroamodei90-code/Hackintosh-Tahoe-Matebook-D16-2024) (Hinweise zum Ruhezustand und zum Login-Bild auf demselben Modell)
- OpenCore, Acidanthera, VoodooI2C, USBToolBox, OpenIntelWireless, SimpleHDA

## Hinweis zu Rechten
Dieses Repo enthält keine Apple-Dateien. Die enthaltenen Kexts stammen von ihren jeweiligen Projekten und stehen unter deren Lizenzen.
