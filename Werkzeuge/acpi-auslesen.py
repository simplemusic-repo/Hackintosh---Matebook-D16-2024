#!/usr/bin/env python3
# Liest die ACPI-Tabellen (DSDT/SSDT) aus der laufenden macOS-IORegistry aus.
# Aendert nichts am System. Ergebnis: ~/Desktop/ACPI-Tabellen.zip
import subprocess, plistlib, os, struct, sys, shutil, zipfile

OUT = os.path.expanduser("~/Desktop/ACPI-Tabellen")

def valid_table(b):
    # ACPI-Kopf: 4 Zeichen Signatur, 4 Byte Laenge (= Gesamtlaenge), Pruefsumme ueber alles = 0
    if len(b) < 36 or len(b) > 8_000_000: return None
    sig = b[:4]
    if not all(c in b"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_" for c in sig): return None
    if struct.unpack("<I", b[4:8])[0] != len(b): return None
    if sum(b) % 256 != 0: return None
    return sig.decode()

def scan(o, found):
    if isinstance(o, dict):
        for v in o.values(): scan(v, found)
    elif isinstance(o, list):
        for v in o: scan(v, found)
    elif isinstance(o, (bytes, bytearray)):
        b = bytes(o); s = valid_table(b)
        if s: found.setdefault(b, s)

def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--plist":      # nur zum Testen
        sources = [open(sys.argv[2], "rb").read()]
    else:
        sources = []
        for plane in ("IOService", "IODeviceTree"):
            try:
                sources.append(subprocess.run(["ioreg", "-a", "-l", "-w0", "-p", plane],
                               capture_output=True, check=True).stdout)
            except Exception as e:
                print("ioreg", plane, "fehlgeschlagen:", e)
    found = {}
    for raw in sources:
        try: scan(plistlib.loads(raw), found)
        except Exception as e: print("Konnte Ausgabe nicht lesen:", e)
    if not found:
        print("\nKEINE ACPI-Tabellen in der IORegistry gefunden.")
        print("Bitte melde das zurueck (dann nehmen wir den Weg ueber ACPI-Dump.zip).")
        return 1
    shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
    names = {}
    for b, sig in sorted(found.items(), key=lambda kv: (kv[1] != "DSDT", kv[1])):
        names[sig] = names.get(sig, 0) + 1
        n = f"{sig}.aml" if names[sig] == 1 else f"{sig}-{names[sig]}.aml"
        open(os.path.join(OUT, n), "wb").write(b)
        print(f"  {n:16} {len(b):8} Bytes")
    zp = OUT + ".zip"
    with zipfile.ZipFile(zp, "w", zipfile.ZIP_DEFLATED) as z:
        for f in sorted(os.listdir(OUT)): z.write(os.path.join(OUT, f), f)
    has = "DSDT" in names
    print(f"\nFertig: {len(found)} Tabellen. DSDT {'gefunden' if has else 'FEHLT'}.")
    print("Bitte diese Datei hier hochladen:", zp)
    return 0 if has else 2

sys.exit(main())
