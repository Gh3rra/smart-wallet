"""Cerca parole nel codice Dart compilato di un APK e mostra quante volte compaiono
e il testo che hanno intorno.

Utile per capire se una funzionalità esiste (es. "Hai speso", "CREDITO", il nome di
una RPC) e in che contesto. Intorno alla parola compaiono spesso nomi di icone o di
classi di Flutter: il binario mette le stringhe una dopo l'altra, senza separatori.

Uso:
    python -I tools/apk/apk_context.py <file.apk> <parola> [<parola> ...]
es.:
    python -I tools/apk/apk_context.py docs/smart-wallet.apk "Hai speso" CREDITO supabase.co
"""
import re
import sys
import zipfile

ABI = "arm64-v8a"
CONTEXT = 50     # caratteri mostrati prima e dopo
MAX_HITS = 3     # occorrenze mostrate per parola


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    sys.stdout.reconfigure(encoding="utf-8")
    with zipfile.ZipFile(sys.argv[1]) as z:
        blob = z.read(f"lib/{ABI}/libapp.so").decode("latin-1")

    for word in sys.argv[2:]:
        hits = [m.start() for m in re.finditer(re.escape(word), blob)]
        print(f"{word!r}: {len(hits)} occorrenze")
        for h in hits[:MAX_HITS]:
            around = blob[max(0, h - CONTEXT): h + len(word) + CONTEXT]
            # i byte non stampabili (separatori, lunghezze) diventano "·"
            print("   …" + re.sub(r"[^\x20-\x7e\xa0-\xff]", "·", around) + "…")


if __name__ == "__main__":
    main()
