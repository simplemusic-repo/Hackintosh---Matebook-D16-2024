# Hackintosh – Huawei MateBook D16 2024 (i5-12450H) mit macOS Tahoe 26.7.1

OpenCore-EFI und Anleitung für das **Huawei MateBook D16 2024 (MCLF-XX, i5-12450H, Intel UHD/Iris-Xe-Grafik)** unter **macOS Tahoe 26.7.1 (Build 25G241)**, inklusive echter **Grafikbeschleunigung (Metal)** über NootedGreen.

> ℹ️ **Diese EFI ist ausschließlich für macOS Tahoe 26.7.1 (Build 25G241) gedacht.** Für andere macOS-Versionen (z. B. Sequoia oder Sonoma) ist sie nicht getestet und funktioniert so nicht.

> ⚠️ Hackintosh ist inoffiziell. Alles hier geschieht auf eigene Verantwortung. Mach vorher ein Backup und halte einen Boot-Stick mit funktionierender EFI bereit.

## Hardware

| Bereich | Verbaut |
|---|---|
| Gerät | Huawei MateBook D16 2024, Modell MCLF-XX (Board MCLF-XX-PCB), BIOS 1.08 (Stand 01/2024) |
| CPU | Intel Core i5-12450H (Alder Lake-H, 4 P- + 4 E-Kerne, 8 Kerne / 12 Threads, Basis 2,5 GHz) |
| Grafik | Intel UHD Graphics (Alder Lake-P GT1, PCI-ID 8086:46A3, 48 EUs), als Tiger-Lake-GPU getarnt (device-id 9A49) |
| Display | 16 Zoll, 1920 × 1200 (16:10) |
| RAM | 16 GB Samsung LPDDR5 (Typ K4UBE3D4AA-MGCR), fest verlötet, nicht erweiterbar |
| SSD | NVMe, PCI-ID 2646:5017 (Kingston) |
| WLAN / Bluetooth | Intel AX201 (CNVi, PCI 8086:51F0; Bluetooth am USB 8087:0026) |
| Audio | Intel Alder-Lake-PCH-HDA (8086:51C8) mit Codec SN6140, Layout-ID 15 |
| Touchpad | I²C-HID (Typ wird von der DSDT über TPDT gewählt, z. B. ELAN/Goodix/FocalTech) |
| Kamera | HD-Webcam am internen USB-Port HS07 |
| Tastatur | PS/2 (VoodooPS2) mit Huawei-Fn-Tasten |

## Was funktioniert

| Funktion | Status |
|---|---|
| Grafikbeschleunigung (Metal, Desktop, Safari, Firefox, YouTube) | ✅ |
| Display, Helligkeit | ✅ |
| Audio (Lautsprecher, Kopfhörer) | ✅ |
| WLAN | ✅ (AirportItlwm) |
| Bluetooth | ✅ (Intel-Firmware-Kexts) |
| Touchpad inkl. Gesten | ✅ (VoodooI2C + SSDT-TPDX) |
| Tastatur, Fn-Tasten | ✅ (Fn-Sperre mit Fn+Esc beachten) |
| USB-Ports links/rechts/USB-C | ✅ (eigene USB-Map) |
| Kamera | ✅ in Safari; in Firefox siehe „Bekannte Probleme“ |
| NVMe-SSD | ✅ (NVMeFix) |
| Akku-Anzeige | ✅ |
| **Ruhezustand / Aufwachen** | ❌ – Display wird nicht wieder angeschaltet. Workaround: kein System-Ruhezustand, nur Display aus |
| Spiele mit OpenGL | ❌ funktionieren nicht |
| Spiele mit Metal | ⚠️ funktionieren meistens |
| HDMI, USB-C-Geschwindigkeit | nicht getestet |

## Inhalt des Repos

| Ordner | Inhalt |
|---|---|
| `EFI-Beispiel/EFI` | Fertige OpenCore-1.0.8-EFI für macOS Tahoe 26.7.1 (ohne persönliche Seriennummern) |
| `docs/` | Quelltexte der selbstgeschriebenen SSDTs (`SSDT-TPDX.dsl`, `SSDT-HWFN.dsl`) |
| `Werkzeuge/Ruhezustand` | Skripte für „Display aus statt Ruhezustand“ |
| `Werkzeuge/XE-Paket` | Baut aus einer fertigen Installation ein `.pkg` für die Systemdateien (offline neu installierbar) |
| `Werkzeuge/XE-Sicherung` | Sichern/Wiederherstellen der Systemdateien |
| `Werkzeuge/acpi-auslesen.py` | Hilfsskript zum Auslesen von ACPI-Tabellen |
| `Werkzeuge/gltest.*` | Kleiner OpenGL-Test (Diagnose) |

## Schritt-für-Schritt-Anleitung

### 0. Vorbereitung
1. Aktuelles BIOS verwenden (hier 1.08). Im BIOS: Secure Boot **aus**; falls vorhanden Fast Boot aus, VT-d/DMAR-Probleme beachten (die EFI bringt dafür bereits Einstellungen mit).
2. Einen macOS-Tahoe-Installationsstick erstellen (z. B. mit `createinstallmedia`) und die EFI aus `EFI-Beispiel/EFI` auf dessen EFI-Partition legen.
3. Installiere macOS Tahoe. Während der Installation startet der Rechner mehrfach neu – jedes Mal wieder vom Stick bzw. von der installierten Platte über OpenCore booten.

### 1. Eigene SMBIOS-Daten erzeugen (wichtig!)
In `config.plist` stehen unter `PlatformInfo → Generic` bewusst nur Platzhalter. Erzeuge eigene Werte (SMBIOS **MacBookPro16,2**) mit [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) oder `macserial` und trage ein:
- `SystemSerialNumber`
- `MLB`
- `SystemUUID`
- `ROM` (z. B. die MAC-Adresse deines WLANs)

Benutze **nie** die Platzhalter oder fremde Seriennummern.

### 2. EFI in die EFI-Partition
Kopiere den Ordner `EFI` auf die EFI-Partition der Boot-SSD (oder des Sticks). Danach im BIOS-Bootmenü OpenCore wählen.

> Der Ordner `Kexts/NootedGreen.kext` ist ein eigener Build mit Huawei-Patch (siehe Schritt 5). Bis du ihn selbst gebaut hast, kannst du die mitgelieferte Version nutzen.

### 3. Grundinstallation prüfen
Nach dem ersten Start sollten Display, Tastatur, WLAN und Audio da sein; die Grafik läuft noch ohne Beschleunigung. Boot-Argumente sind schon in der `config.plist` gesetzt (u. a. `-ngreentglwithgfx ngreen-eu=48 ngreen-l3=6 amfi_get_out_of_my_way=1 alcid=15 shda-lang=de -btlfxboardid`). Wenn du den Startvorgang sehen willst, setze `-v` vor die Argumente.

### 4. Entwicklerwerkzeuge installieren
```
xcode-select --install
```

### 5. Grafikbeschleunigung (NootedGreen) einrichten
Die Beschleunigung nutzt den Fork von dssoftx plus einen Huawei-Patch. Alle Schritte im Terminal:

```
git clone https://github.com/dssoftx/Hackintosh-X1Carbon-G11-IrisXe-Tahoe.git ~/xe
cd ~/xe
git checkout c4cc862a8959741f360044a60a6022508a983511
curl -LO https://raw.githubusercontent.com/olaf11071107/Hackintosh-Huawei-Matebook-D16-2024-iGPU-i5-13th-Gen/main/patches/nootedgreen-huawei.diff
git apply nootedgreen-huawei.diff
zsh install.sh
```
Der Build dauert einige Minuten; das Passwort wird einmal abgefragt. Am Ende liegt `~/xe/build/NootedGreen.kext`. Kopiere diese Datei nach `EFI/OC/Kexts/NootedGreen.kext` (alte vorher sichern) und starte neu.

Prüfen:
```
kmutil showloaded | grep NootedGreen
system_profiler SPDisplaysDataType | grep Metal
```

### 6. Audio
`AppleALC` (mit Patch für den SN6140-Codec, `alcid=15`) und `SimpleHDA` sind in der EFI. Für eine deutsche Oberfläche im Audio-Setup `shda-lang=de` (steht bereits in den Boot-Args). Optional: das SimpleHDA-HAL-Paket installieren.

### 7. Bluetooth
Es werden `IntelBluetoothFirmware`, `IntelBTPatcher` und `BlueToolFixup` verwendet. Wichtig sind das Boot-Argument `-btlfxboardid` und die NVRAM-Einträge `bluetoothExternalDongleFailed` und `bluetoothInternalControllerInfo` in der `config.plist`. **Kein** `IntelBluetoothInjector` verwenden.

### 8. Touchpad
- `VoodooI2C` + `VoodooI2CHID` mit Boot-Arg `-vi2c-force-polling`.
- `SSDT-TPDX.aml` bildet eine `PNP0C50`-Brücke zum nativen Touchpad `TPD0` der DSDT. Dadurch wird der richtige Touchpad-Typ/die richtige I²C-Adresse automatisch genutzt (Quelltext: `docs/SSDT-TPDX.dsl`).

### 9. USB-Map
`UTBMap.kext` gibt diese Ports frei: HS01 (links), HS02 (rechts), HS04 (USB-C), SS01–SS03; HS07 (Kamera) und HS10 (Bluetooth) sind als intern markiert. Ändert sich deine Hardware, erstelle die Map mit [USBToolBox](https://github.com/USBToolBox/tool) neu.

### 10. Fn-Tasten
`SSDT-HWFN.aml` plus die ACPI-Umbenennungen `_Q0A/_Q0B/_Q0D/_Q0E/_Q0F` aktivieren die Huawei-Sondertasten. Ist die Taste ohne Wirkung: **Fn+Esc** schaltet die Fn-Sperre um.

> Den „Fake-EC“ (`ACID0001`) in `SSDT-EC-USBX` nicht entfernen – ohne ihn startet das Gerät nicht.

### 11. Ruhezustand abschalten (Workaround)
Das Aufwachen aus dem Ruhezustand funktioniert nicht (die Grafik schaltet das Display nicht wieder ein). Daher:
```
cd Werkzeuge/Ruhezustand
sudo zsh 10-pmset-safe.sh      # System-Ruhezustand aus
zsh install-xe-lid.sh          # Deckel zu = nur Display aus
```
Rückgängig mit `90-pmset-revert.sh`.

### 12. Offline-Sicherung (optional)
- `Werkzeuge/XE-Sicherung/sichern.sh` sichert die installierten Systemdateien, `wiederherstellen.sh` spielt sie zurück.
- `Werkzeuge/XE-Paket/pkg-erstellen.sh` erzeugt aus einer funktionierenden Installation ein `.pkg`, das die fertigen Dateien ohne Internet in die Systemordner kopiert (die EFI ist nicht enthalten).

## Bekannte Probleme
- **Ruhezustand:** siehe oben.
- **Kamera in Firefox:** Wegen `amfi_get_out_of_my_way=1` erscheint die Kamera-Freigabe nicht. Workaround: den Eintrag manuell in die TCC-Datenbank schreiben; Safari funktioniert direkt.
- **Pause von 45–60 s beim Start:** Ein USB-Stick (hier Intenso) kann mit einem Timeout (`MODE_SENSE_06`) den Start verzögern. Ohne den Stick entfällt die Pause.
- **OpenGL-Spiele:** funktionieren nicht. Metal-Spiele laufen dagegen meistens.

## Wichtige Eckdaten der EFI
- OpenCore **1.0.8**, SMBIOS **MacBookPro16,2**
- Kexts: Lilu 1.7.3, VirtualSMC 1.3.9 (+SMCBatteryManager/SMCProcessor), WhateverGreen, ECEnabler, VoodooPS2Controller 2.3.8, USBToolBox 1.2.0 + UTBMap, NootedGreen (eigener Build), AirportItlwm 2.4.0, NVMeFix 1.1.3, VoodooI2C + VoodooI2CHID, AppleALC 1.9.6 (gepatcht), SimpleHDA 1.0.0, IntelBluetoothFirmware, IntelBTPatcher 2.5.3, BlueToolFixup 2.7.2
- ACPI: SSDT-PLUG-ALT, SSDT-RTCAWAC, SSDT-EC-USBX, SSDT-XOSI (+ `_OSI`→`XOSI`-Umbenennung), SSDT-PNLF, SSDT-TPDX, SSDT-HWFN, SSDT-GPRW

## Danksagung
- [dssoftx – Hackintosh-X1Carbon-G11-IrisXe-Tahoe](https://github.com/dssoftx/Hackintosh-X1Carbon-G11-IrisXe-Tahoe) (NootedGreen-Fork)
- [sgiammori/NootedGreen](https://github.com/sgiammori/NootedGreen)
- [olaf11071107 – Hackintosh Huawei MateBook D16 2024](https://github.com/olaf11071107/Hackintosh-Huawei-Matebook-D16-2024-iGPU-i5-13th-Gen) (Huawei-Patch)
- OpenCore, Acidanthera, VoodooI2C, USBToolBox, OpenIntelWireless, SimpleHDA

## Hinweis zu Rechten
Dieses Repo enthält keine Apple-Treiberdateien. Die Anleitung lädt sie über die oben genannten Projekte. Die enthaltenen Kexts stammen von ihren jeweiligen Projekten und stehen unter deren Lizenzen.
