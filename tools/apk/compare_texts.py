"""Confronta l'app compilata (APK) con il codice del repository.

1. File sorgente: quali file package:mobile/... ci sono solo nell'APK o solo nel repo.
2. Testi del repo: le stringhe letterali dei .dart (commenti esclusi) che NON compaiono
   nel binario, cioè testi cambiati o rimossi.
3. Testi nuovi: frasi italiane presenti nel binario ma non nel repo.

Attenzione ai falsi positivi, da scartare a mano:
- "solo nel repo" e "testi assenti" includono il codice che il compilatore elimina perché
  non è mai usato (tree shaking), anche se nel repo esiste;
- le "frasi nuove" includono le traduzioni interne di Flutter (date picker, menu…) in
  italiano e in altre lingue: non vengono dal codice dell'app.

Uso:
    python -I tools/apk/compare_texts.py <file.apk> <cartella lib del progetto Flutter>
es.:
    python -I tools/apk/compare_texts.py docs/smart-wallet.apk frontend/mobile/lib
"""
import pathlib
import re
import sys
import zipfile

ABI = "arm64-v8a"
PACKAGE = "mobile"

ITALIAN_HINTS = (
    r"(?:di|il|la|le|lo|gli|per|non|un|una|del|della|delle|dei|con|nel|nella|ha|hai|"
    r"sono|questo|questa|tua|tuo|tue|tuoi|ancora|nessun|nessuna|aggiungi|seleziona|"
    r"inserisci|elimina|modifica|totale|mese|anno|settimana|giorno|oggi|ieri|categoria|"
    r"categorie|entrate|uscite|spese|transazioni|transazione|portafoglio|portafogli)"
)


def strip_comments(src: str) -> str:
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.S)
    return re.sub(r"(?m)^\s*//.*$", "", src)


def unescape_dart(s: str) -> str:
    return s.replace("\\n", "\n").replace("\\'", "'").replace('\\"', '"').replace("\\\\", "\\")


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.stdout.reconfigure(encoding="utf-8")
    apk_path, lib_dir = sys.argv[1], pathlib.Path(sys.argv[2])

    with zipfile.ZipFile(apk_path) as z:
        raw = z.read(f"lib/{ABI}/libapp.so")
    blob_latin1 = raw.decode("latin-1")
    # UTF-16LE con entrambi gli allineamenti possibili
    blob_utf16 = raw.decode("utf-16-le", errors="ignore") + raw[1:].decode("utf-16-le", errors="ignore")

    def in_apk(s: str) -> bool:
        return s in blob_latin1 or s in blob_utf16

    # --- 1. file sorgente --------------------------------------------------
    apk_files = set(re.findall(rf"package:{PACKAGE}/([A-Za-z0-9_/ .-]+?\.dart)", blob_latin1))
    repo_files = {p.relative_to(lib_dir).as_posix() for p in lib_dir.rglob("*.dart")}
    print(f"=== FILE SORGENTE  (APK: {len(apk_files)}, repo: {len(repo_files)})")
    print("--- solo nell'APK (nuovi o rinominati)")
    for f in sorted(apk_files - repo_files):
        print("  " + f)
    print("--- solo nel repo (rimossi, rinominati o mai usati)")
    for f in sorted(repo_files - apk_files):
        print("  " + f)

    # --- 2. testi del repo assenti nell'APK --------------------------------
    repo_strings: dict[str, str] = {}
    for f in lib_dir.rglob("*.dart"):
        code = strip_comments(f.read_text(encoding="utf-8"))
        for m in re.finditer(r'"((?:[^"\\\n]|\\.){4,})"|\'((?:[^\'\\\n]|\\.){4,})\'', code):
            s = m.group(1) or m.group(2)
            if s.startswith(("package:", "dart:", "assets/")) or "$" in s:
                continue
            s = unescape_dart(s)
            # solo testo "umano": parole separate da spazi, oppure parole MAIUSCOLE
            if re.search(r"[a-zà-ù] [a-zà-ù]", s, re.I) or re.fullmatch(r"[A-ZÀ-Ù ]{4,}", s):
                repo_strings.setdefault(s, f.relative_to(lib_dir).as_posix())

    missing = sorted((path, s) for s, path in repo_strings.items() if not in_apk(s))
    print(f"\n=== TESTI DEL REPO ASSENTI NELL'APK  ({len(missing)} su {len(repo_strings)})")
    for path, s in missing:
        print(f"  {path}: {s!r}")

    # --- 3. frasi italiane nuove -------------------------------------------
    candidates = set()
    for blob in (blob_latin1, blob_utf16):
        for m in re.finditer(r"[A-Za-zÀ-ÿ0-9'’€%.,:!?()/\- ]{6,140}", blob):
            s = m.group().strip()
            if " " in s and re.search(rf"(?i)(?:^|\s){ITALIAN_HINTS}(?:\s|$|[.,!?:])", s):
                candidates.add(s)
    known = "\n".join(repo_strings)
    new = sorted(s for s in candidates if s not in known and s[1:] not in known)
    print(f"\n=== FRASI ITALIANE SOLO NELL'APK  ({len(new)}, da filtrare a mano)")
    for s in new:
        print("  " + s)


if __name__ == "__main__":
    main()
