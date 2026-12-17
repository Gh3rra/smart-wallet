"""Estrae le stringhe leggibili dal codice Dart compilato di un APK Flutter.

Legge lib/<abi>/libapp.so direttamente dallo ZIP dell'APK, in memoria: nulla viene
estratto su disco né eseguito.

Dart AOT conserva le stringhe come Latin-1 (OneByteString) oppure come UTF-16LE
(TwoByteString, quando contengono caratteri come ’ o €): le cerco in entrambe le forme.
Davanti a molte stringhe compare un carattere spurio (es. "àhttps://..."): è il byte
con cui Dart ne memorizza la lunghezza, non fa parte del testo.

Uso:
    python -I tools/apk/apk_strings.py <file.apk> <cartella_output>

Produce nella cartella di output:
    strings.txt  tutte le stringhe uniche (una per riga)
    files.txt    i file sorgente dell'app (package:mobile/...) presenti nel binario
"""
import pathlib
import re
import sys
import zipfile

ABI = "arm64-v8a"
PACKAGE = "mobile"  # nome del package Dart (campo name: del pubspec.yaml)
MIN_LEN = 4


def read_libapp(apk_path: str) -> bytes:
    with zipfile.ZipFile(apk_path) as z:
        return z.read(f"lib/{ABI}/libapp.so")


def extract_strings(data: bytes) -> set[str]:
    found = set()
    # Latin-1: ASCII stampabile + lettere accentate (0xC0-0xFF)
    for m in re.finditer(rb"[\x20-\x7e\xc0-\xff]{%d,}" % MIN_LEN, data):
        found.add(m.group().decode("latin-1").strip())
    # UTF-16LE: coppie (carattere, 0x00) più i caratteri tipografici ’ € “ ”
    utf16 = rb"(?:[\x20-\x7e\xc0-\xff]\x00|\x19\x20|\xac\x20|\x1c\x20|\x1d\x20){%d,}" % MIN_LEN
    for m in re.finditer(utf16, data):
        try:
            found.add(m.group().decode("utf-16-le").strip())
        except UnicodeDecodeError:
            pass
    found.discard("")
    return found


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    apk_path, out_dir = sys.argv[1], pathlib.Path(sys.argv[2])
    out_dir.mkdir(parents=True, exist_ok=True)

    data = read_libapp(apk_path)
    strings = extract_strings(data)
    (out_dir / "strings.txt").write_text("\n".join(sorted(strings)) + "\n", encoding="utf-8")

    blob = data.decode("latin-1")
    files = sorted(set(re.findall(rf"package:{PACKAGE}/([A-Za-z0-9_/ .-]+?\.dart)", blob)))
    (out_dir / "files.txt").write_text("\n".join(files) + "\n", encoding="utf-8")

    print(f"libapp.so ({ABI}): {len(data):,} byte")
    print(f"  {len(strings):,} stringhe uniche -> {out_dir / 'strings.txt'}")
    print(f"  {len(files)} file sorgente package:{PACKAGE} -> {out_dir / 'files.txt'}")


if __name__ == "__main__":
    main()
