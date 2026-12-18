# Prove dell'app avviata

Un subagente di Claude Code, **collaudo-app** ([.claude/agents/collaudo-app.md](../.claude/agents/collaudo-app.md)), prova l'app sull'emulatore Android. Avvia l'app, la naviga con adb, guarda gli screenshot, controlla il log di `flutter run` e restituisce un rapporto passo per passo. Non modifica il codice.

Si usa così, chiedendolo in una sessione di Claude Code:

> fai provare a collaudo-app la pagina Grafici, anche con il tema chiaro

## Pezzi

| File | Cosa fa |
|---|---|
| [.claude/agents/collaudo-app.md](../.claude/agents/collaudo-app.md) | Istruzioni dell'agente: regole di sicurezza, avvio, comandi, formato del rapporto |
| [tools/app/ui.py](../tools/app/ui.py) | Comandi adb: screenshot, elenco dei testi sullo schermo con le coordinate, tap, swipe, scrittura, invio di file. Agisce solo sull'emulatore (`adb -e`). Solo libreria standard di Python. |
| [frontend/mobile/tool/dati_prova.dart](../frontend/mobile/tool/dati_prova.dart) | Genera `tools/app/out/dati_prova.xlsx`: circa 190 transazioni inventate degli ultimi 18 mesi, nel formato dell'import dell'app |
| `tools/app/out/` | Screenshot, log e file generati. È ignorata da git. |

## Sicurezza dei dati

L'app usa il progetto Supabase vero, quindi l'agente lavora solo su un **account di prova**:
- **Come riconosce l'account.** In Home deve esserci il portafoglio **PROVA**. Se manca, o se compare la schermata di login, l'agente si ferma. Ripete il controllo prima di ogni azione che scrive dati.
- **Le credenziali non le vede mai.** Il login lo fai tu sull'emulatore, e la sessione resta salvata anche tra un `flutter run` e l'altro.
- **Le RLS.** L'isolamento tra l'account di prova e il tuo dipende dalle RLS di Supabase, perché gli stream non filtrano per utente. Le RLS sono state verificate il 17/12/2026: su tutte le tabelle ogni utente vede e modifica solo i propri dati ([BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)).

## Preparazione (una volta sola)

1. Avvia l'emulatore e l'app:
   ```bash
   flutter emulators --launch Pixel_9_Pro_API_35
   cd frontend/mobile && flutter run
   ```
2. Se l'app sull'emulatore è già collegata al tuo account reale, fai il logout (icona nella barra in alto di Impostazioni). Poi registra un account di prova dall'app, con un'email che controlli: per esempio un alias con il `+` di Gmail. Se Supabase chiede la conferma dell'email, confermala. Infine fai il login.
3. Il resto lo può fare l'agente: chiedi "fai preparare l'account di prova a collaudo-app". L'agente controlla di essere su un account appena creato (bilancio 0, solo "Contanti" a 0, nessuna transazione), poi crea PROVA, copia i dati ed esegue l'import. Se preferisci farlo a mano, segui i passi 4-6.
4. In Home crea un portafoglio chiamato **PROVA**, con un importo qualsiasi.
5. Genera i dati e copiali nella cartella Download dell'emulatore:
   ```bash
   cd frontend/mobile && dart run tool/dati_prova.dart && cd ../..
   python tools/app/ui.py invia tools/app/out/dati_prova.xlsx
   ```
6. Nell'app apri Impostazioni → Importa/Esporta → "Importa da Excel" e scegli `dati_prova.xlsx` dalla cartella Download.

Note sui dati:
- Le categorie usate sono tutte tra quelle che il database crea a ogni nuovo account (vedi "Registrazione" in [BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)). Se una categoria mancasse, l'import userebbe ALTRO.
- Il nuovo account ha anche il portafoglio "Contanti", con importo 0. L'import aggiorna solo il bilancio totale, non i portafogli.
- Ogni import aggiunge le transazioni a quelle già presenti, quindi importare due volte le duplica.
- I dati dipendono dalla data in cui li generi: coprono i 18 mesi precedenti. Contengono apposta alcuni casi limite dei grafici:
  - l'ultimo giorno del mese;
  - importi oltre i mille;
  - una categoria sotto l'1% (UNIVERSITÀ);
  - un mese senza transazioni.

Se l'emulatore viene azzerato, bisogna ripetere il login. I dati invece restano su Supabase.

## Limiti

- Gli elementi senza testo (le barre dei grafici e le icone della barra in basso) non compaiono in `ui.py elementi`. L'agente li tocca con le coordinate prese dallo screenshot. Aggiungere un `semanticLabel` a quelle icone e un `Semantics` alle barre renderebbe le prove più affidabili, e servirebbe anche a TalkBack.
- `ui.py scrivi` non sa scrivere le lettere accentate né il simbolo €: è un limite di `adb shell input text`.
- Mentre gira un'animazione, `uiautomator dump` può fallire con "could not get idle state". L'agente aspetta e riprova.
- Le notifiche delle ricorrenti arrivano alle 9:00, quindi nella prova non si vedono: si controlla che siano programmate. `dumpsys alarm` elenca anche gli allarmi già annullati (`Reason=alarm_cancelled`), quindi per contare solo quelli in attesa serve:
  ```bash
  "$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" -e shell dumpsys alarm | grep -c "^      tag=\*walarm\*:com.smartwallet.mobile"
  ```
  L'emulatore è in GMT: le 9:00 di Roma compaiono come 08:00 d'inverno e 07:00 d'estate.
- Le prove non sono ripetibili come un test automatico: servono a vedere l'app vera. I test automatici restano quelli in `frontend/mobile/test/`.
