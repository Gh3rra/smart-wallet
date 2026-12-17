"""Comandi per pilotare l'app sull'emulatore Android con adb.

Agisce solo sull'emulatore (adb -e), mai su un telefono collegato.

Uso, dalla root del repository:
  python tools/app/ui.py screenshot NOME      salva tools/app/out/NOME.png
  python tools/app/ui.py elementi             testi sullo schermo con il centro (x, y)
  python tools/app/ui.py tocca "TESTO"        tocca l'elemento che contiene TESTO
  python tools/app/ui.py tocca X Y            tocca il punto (X, Y)
  python tools/app/ui.py scorri DIREZIONE [Y] swipe del dito: sinistra, destra, su, giu
  python tools/app/ui.py scrivi "TESTO"       scrive nel campo attivo (senza accenti)
  python tools/app/ui.py indietro             tasto Indietro di Android
  python tools/app/ui.py invia FILE           copia FILE nella cartella Download
  python tools/app/ui.py chiudi               chiude l'app
"""

import os
import re
import shlex
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

OUT = Path(__file__).resolve().parent / "out"
PACKAGE = "com.smartwallet.mobile"


def find_adb():
    if shutil.which("adb"):
        return "adb"
    sdk = os.environ.get("ANDROID_HOME") or os.path.join(
        os.environ.get("LOCALAPPDATA", ""), "Android", "Sdk")
    adb = Path(sdk) / "platform-tools" / ("adb.exe" if os.name == "nt" else "adb")
    if not adb.exists():
        sys.exit("adb non trovato: installa l'SDK Android o imposta ANDROID_HOME")
    return str(adb)


ADB = find_adb()


def adb(*args):
    result = subprocess.run([ADB, "-e", *args], capture_output=True)
    if result.returncode != 0:
        sys.exit(result.stderr.decode(errors="replace").strip() or "adb non ha risposto")
    return result.stdout


def shell(command):
    return adb("shell", command).decode(errors="replace")


def screen_size():
    width, height = re.findall(r"(\d+)x(\d+)", shell("wm size"))[-1]
    return int(width), int(height)


def elements():
    """Testi esposti all'accessibilità, con il centro del loro riquadro."""
    shell("uiautomator dump /sdcard/ui.xml")
    root = ET.fromstring(adb("exec-out", "cat", "/sdcard/ui.xml"))
    found = []
    for node in root.iter("node"):
        label = node.get("text") or node.get("content-desc")
        if label:
            x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
            found.append((label.replace("\n", " / "), (x1 + x2) // 2, (y1 + y2) // 2))
    return found


def tap_text(text):
    found = elements()
    matches = [e for e in found if e[0] == text] or [e for e in found if text in e[0]]
    if len(matches) != 1:
        print(f'"{text}": {len(matches)} elementi trovati, usa le coordinate')
        for label, x, y in matches or found:
            print(f"  {x:5} {y:5}  {label}")
        sys.exit(1)
    label, x, y = matches[0]
    shell(f"input tap {x} {y}")
    print(f"toccato ({x}, {y}) {label}")


def swipe(direction, y=None):
    width, height = screen_size()
    y = int(y) if y else height // 2
    left, right = width // 5, width * 4 // 5
    top, bottom = height // 4, height * 3 // 4
    x = width // 2
    moves = {
        "destra": (left, y, right, y),
        "sinistra": (right, y, left, y),
        "su": (x, bottom, x, top),
        "giu": (x, top, x, bottom),
    }
    if direction not in moves:
        sys.exit("direzione: sinistra, destra, su o giu")
    shell("input swipe {} {} {} {} 300".format(*moves[direction]))


def main(args):
    sys.stdout.reconfigure(encoding="utf-8")
    if not args:
        sys.exit(__doc__)
    command, rest = args[0], args[1:]
    if command == "screenshot" and len(rest) == 1:
        OUT.mkdir(exist_ok=True)
        path = OUT / f"{rest[0]}.png"
        path.write_bytes(adb("exec-out", "screencap", "-p"))
        width, height = screen_size()
        print(f"{path} ({width}x{height})")
    elif command == "elementi":
        for label, x, y in elements():
            print(f"{x:5} {y:5}  {label}")
    elif command == "tocca" and len(rest) == 1:
        tap_text(rest[0])
    elif command == "tocca" and len(rest) == 2:
        shell(f"input tap {int(rest[0])} {int(rest[1])}")
    elif command == "scorri" and len(rest) in (1, 2):
        swipe(*rest)
    elif command == "scrivi" and len(rest) == 1:
        shell("input text " + shlex.quote(rest[0].replace(" ", "%s")))
    elif command == "indietro":
        shell("input keyevent 4")
    elif command == "invia" and len(rest) == 1:
        adb("push", rest[0], "/sdcard/Download/")
        print(f"copiato in /sdcard/Download/{Path(rest[0]).name}")
    elif command == "chiudi":
        shell(f"am force-stop {PACKAGE}")
    else:
        sys.exit(__doc__)
    # Lascia finire le animazioni prima del comando successivo.
    time.sleep(1)


if __name__ == "__main__":
    main(sys.argv[1:])
