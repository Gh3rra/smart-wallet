# Stato delle funzionalità, bug noti e debito tecnico

Stato del codice su `main` al 18/12/2026. Il documento è nato come fotografia del commit `445c38e` (ottobre 2026, codice applicativo di gennaio 2025) e da allora viene aggiornato a ogni correzione.
- `flutter analyze` con Flutter 3.47.6: **0 errori, 3 warning, 16 info**.
- Test automatici: 9 suite, 91 test, tutti verdi (il comando è in [CLAUDE.md](../CLAUDE.md)).
- Le prove dell'app avviata sull'emulatore sono descritte in [COLLAUDO.md](COLLAUDO.md). Quando una funzionalità è stata provata così, lo dice la sua riga.

Per il confronto con l'app attuale (cosa ha in più l'APK) vedi [ANALISI_APK.md](ANALISI_APK.md).

Legenda: ✅ funziona (dal codice) · 🟡 parziale o con bug · ❌ non funziona o è finto · ⚰️ codice morto

## Inventario delle funzionalità

| Area | Funzionalità | Stato | Note |
|---|---|---|---|
| Auth | Login con email e password | ✅ | Controllo della connessione prima del login |
| Auth | Login e registrazione con Google | ✅ | Va verificata la configurazione OAuth su Supabase/Google |
| Auth | Registrazione in 3 passi | ✅ | Corretta il 18/12/2026, con due modifiche. Se `signUp` fallisce, la pagina della password resta aperta con "Registrazione non riuscita…": prima l'errore veniva ignorato e si arrivava alla Home senza un account. "Continua" controlla anche la regola degli 8 caratteri: prima accettava "Ab1". La conferma dell'email è disattivata su Supabase, quindi dopo `signUp` la sessione c'è già ([BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)). Coperta da `test/signup_test.dart`. Non è stata provata sull'emulatore, perché la prova creerebbe un account vero |
| Auth | Password dimenticata | ✅ | Email → web app su Netlify |
| Auth | Logout | ✅ | Icona nell'app bar delle Impostazioni |
| Home | Bilancio totale e differenza con i portafogli | ✅ | |
| Home | Importo iniziale e pulsante "Annulla differenza" | ✅ | L'importo si modifica in Impostazioni → Generali. Database aggiornato il 17/12/2026 con [importo_iniziale.sql](../supabase/importo_iniziale.sql) |
| Home | Portafogli: lista, aggiunta, modifica, eliminazione | ✅ | Non c'è UI per riordinarli (`order_index`) |
| Home | Ultime 3 transazioni | ✅ | |
| Home | Ultimi crediti e debiti | ✅ | Usa le categorie `CREDITO`/`DEBITO`, che non si possono eliminare (B4 corretto) |
| Transazioni | **Form a step** di inserimento | ✅ | 7 step; il portafoglio è facoltativo |
| Transazioni | **Ricorrenti** (ogni mese, per N mesi o senza fine) | ✅ | Icona Ripeti nello step Data del form, con "Per N mesi" o "Senza fine" e l'anteprima delle date; elenco in Impostazioni → Ricorrenti con Interrompi ed Elimina; riga "Transazione ricorrente" nel dettaglio. Le transazioni le aggiunge pg_cron ogni mattina (e l'app all'apertura). Coperte da `test/recurring_test.dart`, SQL provato su PGlite ed eseguito su Supabase il 17/12/2026 ([transazioni_ricorrenti.sql](../supabase/transazioni_ricorrenti.sql)). Collaudo sull'emulatore del 17/12/2026: creazione con date passate e senza fine, saldi, nessun doppione alla riapertura, dettaglio, Interrompi, Elimina e allarmi programmati sono ok. Il secondo collaudo, dello stesso giorno, ha provato lo step Data con l'icona Ripeti: validazione dei mesi, "Senza fine", anteprima, invio con 2 date passate, transazione normale e temi; dopo ha corretto l'icona del calendario, bianca nel tema chiaro. Non sono ancora stati visti la notifica vera alle 9:00 e il primo giro del job |
| Transazioni | Lista raggruppata per giorno | ✅ | Totale del giorno con il segno (B1 corretto). La lista è lazy: costruisce solo i giorni visibili (`SliverVariedExtentList` con l'altezza di ogni giorno calcolata da `dayExtent`); con 2000 transazioni, in un test, le card costruite all'apertura passano da 2000 a 6 |
| Transazioni | Barra dei mesi per saltare nella lista | ✅ | B2 corretto: compare scorrendo, se ci sono almeno due mesi. Una pill evidenzia il mese che si sta guardando e la barra scorre da sola per tenerla in vista |
| Transazioni | Ricerca | ✅ | Il campo "Cerca" filtra per titolo e nome della categoria, senza distinguere maiuscole e minuscole, in Transazioni e in Crediti e Debiti; totali del giorno e barra dei mesi seguono il filtro. La logica è `filterTransactions` in `transactions_screen.dart`, coperta da `test/transactions_test.dart` |
| Transazioni | Dettaglio, modifica, eliminazione | 🟡 | In modifica non si possono cambiare tipo e portafoglio; modifica ed eliminazione non aggiornano il portafoglio (B8) |
| Grafici | Spese/Entrate per mese (gruppi di 7 giorni) e per anno (12 mesi), swipe tra i periodi, tap su una barra per filtrare | ✅ | Riscritti secondo [SPEC_GRAFICI.md](SPEC_GRAFICI.md); coperti da test di logica e widget, non provati su un dispositivo |
| Grafici | Importi per categoria e dettaglio della categoria ordinabile per data o importo | ✅ | Senza i bug G1–G3 dell'app attuale |
| Categorie | Lista entrate e uscite, aggiunta con icona | ✅ | |
| Categorie | Eliminazione | ✅ | Bloccata se ci sono transazioni; ALTRO, CREDITO e DEBITO non hanno il cestino (B4 corretto) |
| Impostazioni | Tema scuro | ✅ | Salvato su Supabase e in SharedPreferences |
| Impostazioni | Titoli in maiuscolo | ✅ | |
| Impostazioni | Import da Excel | ✅ | Voce "Importa da Excel", accetta solo `.xlsx`: fino al 18/12/2026 la voce diceva ".csv". Colonne A-E: titolo, importo, data, categoria, tipo; una categoria sconosciuta diventa ALTRO. Corretto il 18/12/2026, con tre modifiche. Un importo scritto come testo accetta sia "12,50" sia "12.50": prima la virgola faceva fallire tutto l'import. Una data scritta come testo si legge nel formato GG/MM/AAAA chiesto dalle istruzioni: prima diventava, senza avvisi, la data di oggi. Una riga illeggibile ferma l'import prima di scrivere qualcosa, e il dialog dice quale riga controllare. La logica è in `importTransactions`, `importAmount` e `importDate` di `db.dart`, coperte da `test/import_files_test.dart`. Collaudo sull'emulatore del 18/12/2026: con la data della riga 2 scritta male compare "Riga 2 non valida…" in tutti e due i temi e non viene scritto niente; importi e date scritti come testo finiscono nel giorno giusto, con importo e categoria giusti. Non provati il file con più fogli e la pagina Grafici dopo l'import. Annullare la scelta del file mostra comunque "Importazione non completata" |
| Impostazioni | Export | ❌ | Mostra "Funzionalità non ancora disponibile!"; il vecchio codice su Firestore è stato eliminato con B7 |
| Account | Intera sezione | ⚰️ | **Non raggiungibile**: la voce "Account" in `settings_screen.dart` è commentata. Le schermate sotto esistono ma nessuno le apre. |
| Account | Cambio password | ⚰️🟡 | Manderebbe l'email di reset, ma il testo mostra un indirizzo email **scritto nel codice**, non quello dell'utente ([change_password_screen.dart:100](../frontend/mobile/lib/screens/settings/account/change_password_screen.dart#L100)) |
| Account | Cambio email | ⚰️❌ | Usa `auth.admin.updateUserById`, che richiede la service role key; la schermata OTP è incompleta |
| Account | Elimina account | ⚰️❌ | Riporterebbe solo al login: non cancella nulla e non fa nemmeno il logout |
| Offline | Cache locale SQLite | ⚰️ | Tutta commentata |
| Notifiche | "SPESA AGGIUNTA" / "ENTRATA AGGIUNTA" delle ricorrenti | ✅ | Locali, programmate dal telefono alle 9:00 del giorno ([notifications.dart](../frontend/mobile/lib/common/services/notifications.dart)); non ci sono notifiche push |

## Bug noti (con causa)

**B1. ✅ Corretto il 17/12/2026: totale giornaliero sbagliato.** `transactions_screen.dart` e `credit_transactions_screen.dart` sommavano `element.amount` senza guardare `type`: un giorno con +100 e −30 mostrava 130. Ora sommano `TransactionModel.signedAmount` (le uscite in negativo) e `DateTransactionWidget` mostra il segno, come le card: `+70 €`, `-30 €`.

**B2. ✅ Corretto il 17/12/2026: la barra dei mesi non compariva e, se fosse comparsa, sarebbe andata in crash.** Le cause erano tre:
- `date_scroll_transactions_widget.dart` registrava il listener dello scroll solo se `months.length > 1` **in `initState`**, quando la lista era ancora vuota;
- `transactions_generator.dart` usava `key: widget.setKey(i)`, ma `setKey` restituiva `void`: le `GlobalKey` non venivano mai assegnate e `keys[index].currentContext!` avrebbe lanciato un'eccezione;
- la barra stava fuori dallo stream e leggeva una lista modificata durante il `build`.

Ora `TransactionsScreen` è una sola schermata per "Transazioni" e "Crediti e Debiti" (cambiano il titolo e lo stream). Calcola giorni, mesi e una chiave fissa per mese a ogni evento dello stream, e la passa alla lista e alla barra. La barra ascolta sempre lo scroll, compare oltre i 100 pixel se ci sono almeno due mesi e porta il primo giorno del mese toccato subito sotto di sé (prima `ensureVisible` lo avrebbe lasciato sotto il titolo fisso).

**B3. ✅ Risolto in `feat/grafici`: i grafici non si aggiornavano mentre la tab restava aperta.** Il vecchio `date_graphs.dart` calcolava i dati solo in `initState` e non implementava `didUpdateWidget`. I nuovi grafici ricalcolano tutto a ogni evento dello stream.

**B4. ✅ Corretto il 17/12/2026: nomi delle categorie speciali incoerenti.** Lo stream dei crediti usava `CREDITO` / `DEBITO` (singolare, come il trigger della registrazione), mentre la protezione contro l'eliminazione in `category_widget.dart` e `getRecentDebitsAndCredits` (non usata) usavano `CREDITI` / `DEBITI`. Così CREDITO e DEBITO si potevano eliminare (se senza transazioni) e la sezione dei crediti si svuotava.

Ora i nomi stanno in due costanti di `utils.dart`: `creditCategoryNames` (CREDITO, DEBITO), usata dallo stream dei crediti, e `protectedCategoryNames` (ALTRO, CREDITO, DEBITO), usata per nascondere il cestino. `getRecentDebitsAndCredits` è stata eliminata. Anche l'app attuale usa il singolare (vedi [ANALISI_APK.md](ANALISI_APK.md)).

**B5. ✅ Risolto in `feat/grafici`: grafici illeggibili con il tema chiaro.** Il vecchio `date_graphs.dart` usava `Colors.white` e `Colors.grey` fissi. I nuovi grafici prendono tutti i colori dal tema.

**B6. ✅ Corretto il 17/12/2026: colore casuale dei portafogli.** `getRandomColorValue` usava `Random().nextInt(walletColors.length - 1)`, che non sceglieva mai l'ultimo colore (viola), e passava per `Color.value`, deprecato. Ora `randomWalletColor()` in `wallet_color.dart` restituisce direttamente uno qualsiasi dei colori. Nei due dialog delle categorie c'era un campo `color` calcolato allo stesso modo e mai usato: eliminato.

**B7. ✅ Corretto il 17/12/2026: percorsi Android fissi.** Il dialog di import copiava `istruzioni.pdf` ed `esempio.xlsx` in `/storage/emulated/0/Download/...` con `File.writeAsBytes`. Con lo scoped storage (da Android 10) l'app non può scrivere lì da sola, né sovrascrivere un file creato da un'altra installazione, e l'errore non veniva mostrato. Anche l'APK attuale usa gli stessi percorsi.

Ora `saveAsset` in `loading_import_widget.dart` apre la finestra di sistema "Salva con nome" (`FilePicker.saveFile`): l'utente sceglie la cartella e non servono permessi. Se annulla non succede niente, se il salvataggio fallisce compare "File non salvato". Il pulsante "Apri" dello snackbar è stato tolto, perché `file_picker` non restituisce il percorso vero del file scelto. `file_picker` è passato dalla 8 alla 11: la 8 apriva la finestra con il tipo `*/*`, e se il file esisteva già Android lo chiamava `istruzioni.pdf (1)`, che non si apre più come PDF; la 11 ricava il tipo dal nome e produce `istruzioni (1).pdf`.

L'export con il percorso fisso era `loading_export_widget.dart`, basato su Firestore e non raggiungibile (il pulsante Esporta mostra "Funzionalità non ancora disponibile!", come nell'APK attuale): eliminato insieme a `exportOldData`. Lo stesso percorso resta solo in `start_import.dart`, codice morto.

**B8. Modificare o eliminare una transazione non aggiorna il portafoglio** (database, scelta voluta). La transazione non è collegata al portafoglio (`transactions` non ha `wallet_id`), perché il portafoglio si può eliminare prima della transazione: a quel punto non ci sarebbe più niente da aggiornare. In pratica:
- l'inserimento con `p_wallet_id` aggiorna `wallets.amount` e `users.total_wallet`;
- modifica ed eliminazione correggono solo `total_balance`, quindi il saldo del portafoglio va sistemato a mano.

Decisione del 17/12/2026: **per ora resta così**, si correggerà più avanti. La proposta da riprendere è aggiungere una colonna `wallet_id` nullable con `references wallets(id) on delete set null`.
- Finché il portafoglio esiste, modifica ed eliminazione lo aggiornano.
- Quando il portafoglio viene eliminato, Postgres azzera `wallet_id` nelle sue transazioni, che da quel momento non toccano più nessun portafoglio.
- Le transazioni già esistenti restano senza portafoglio e funzionano come oggi.

**B9. ✅ Corretto il 17/12/2026: un id inesistente portava i totali a NULL** (database). `edit_`/`delete_transaction_and_update_balance`, `edit_wallet` e `delete_wallet` leggevano la riga con `select … into` senza controllare di averla trovata. Se la riga non c'era (già eliminata da un altro dispositivo o con un doppio tap), i conti si facevano con NULL e `total_balance` o `total_wallet` diventavano NULL.

La correzione è [supabase/correzione_b9.sql](../supabase/correzione_b9.sql), eseguita su Supabase: ora eliminare una riga che non c'è più non fa nulla, mentre modificarla restituisce un errore. Prima di eseguirla nessun utente aveva totali NULL. È stata provata su PGlite (un Postgres in WebAssembly): le funzioni vecchie riproducevano il bug in tutti e 4 i casi, quelle nuove lasciano i totali invariati e danno gli stessi risultati nei casi normali.

**B10. ✅ Corretto il 17/12/2026: la categoria REGALI aveva l'icona "GIF"** (database, trovato dall'agente di collaudo; succedeva anche nell'app attuale). `handle_new_user()` creava REGALI con il codepoint 984587 (`0xf060b`), che in MaterialIcons è `gif_box_outlined`. Lo stesso numero è in `initial_categories.dart`, che però non è usato. La correzione è [supabase/correzione_icona_regali.sql](../supabase/correzione_icona_regali.sql), eseguita su Supabase:
- ha passato a `card_giftcard` (57662) le REGALI esistenti che avevano ancora l'icona sbagliata (dopo l'esecuzione non ne resta nessuna);
- ha aggiornato il trigger, quindi anche i nuovi utenti ricevono il regalo.

È stata provata prima su PGlite: utenti esistenti e nuovi hanno il regalo, il resto del trigger non cambia.

## Sicurezza

| # | Problema | Dove | Cosa fare |
|---|---|---|---|
| S1 | **Password per app Gmail** di `smartwallet.app.help@gmail.com` in chiaro (dentro un blocco commentato, ma presente nella storia git) | [reset_password_screen.dart:48](../frontend/mobile/lib/screens/auth/reset_password_screen.dart#L48) | **Revocarla subito** dall'account Google e togliere il blocco. Se il repo è o è stato pubblico, considerarla compromessa. |
| S2 | Supabase anon key nel codice (app e web app) | [main.dart:16-19](../frontend/mobile/lib/main.dart#L16-L19), `supabase-client.js` | La anon key è pensata per essere pubblica, quindi **le RLS sono l'unica difesa**. ✅ Verificate il 17/12/2026: RLS attive su tutte le tabelle, con policy limitate al proprietario ([BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)). Per comodità la chiave si può spostare in `--dart-define`. |
| S3 | Email personale scritta nella UI | [change_password_screen.dart:100](../frontend/mobile/lib/screens/settings/account/change_password_screen.dart#L100) | Sostituirla con l'email della sessione |
| S4 | Build di release firmata con la chiave di debug | `android/app/build.gradle` | Anche l'APK attuale è firmato con la chiave di debug di questo PC (`~/.android/debug.keystore`, vedi [ANALISI_APK.md](ANALISI_APK.md)): finché si firma con quella, il nuovo APK si installa come aggiornamento. Una chiave di release nuova obbligherebbe gli utenti a disinstallare l'app una volta. **Decisione del 17/12/2026: si continua con la chiave di debug di questo PC.** Va salvata una copia di `debug.keystore` fuori dal PC: senza, non si possono più pubblicare aggiornamenti. |
| S5 | ✅ `FlutterDownloader.initialize(debug: true)` | `main.dart` | Risolto il 17/12/2026: `flutter_downloader` non era usato da nessuna parte ed è stato tolto, con la sua inizializzazione |
| S6 | `check_user_exists` permette di sapere se un'email è registrata | RPC | Accettabile per una app personale; altrimenti rimuoverla |

## Debito tecnico

- **Codice duplicato**: la join transazioni-categorie è ancora copiata a mano nelle due liste della Home (`recent_transactions_screen.dart`, `recent_credits_and_debts_screen.dart`) e nel dettaglio della transazione; grafici e lista delle transazioni usano `joinTransactionsWithCategories`. I due dialog di aggiunta categoria sono quasi identici (uno è nel file `add_expense_category_widget copy.dart`); l'APK attuale li ha unificati.
- **Stream creati nel `build`**: ogni rebuild apre nuove sottoscrizioni realtime, e ogni `TransactionCard` ne ha una propria.
- **`Db` fa tutto** e mostra perfino un `AlertDialog` (`deleteCategory` riceve un `BuildContext`).
- **Errori ignorati**: molti `catch (e) { print(e); }`, e una quarantina di `print` di debug nel codice.
- **`enum Type`** in `utils.dart` nasconde `dart:core.Type`.
- **Dipendenze inutili** in `pubspec.yaml`: `firebase_*`, `cloud_firestore`, `sqflite`, `localization`, `flutter_email_sender`, `mailer`, `material` (non usate o usate solo da codice morto).
- **Firebase residuo**: `google-services.json` con un package diverso, `firebase.json` che punta a un file inesistente, 9 file con import di Firebase o Firestore.
- **Test**: le 9 suite coprono logica e widget (grafici, importo iniziale, transazioni, categorie, portafogli, file dell'import, ricorrenti, registrazione), ma nessuna parla con Supabase. `test/widget_test.dart` è il template del contatore e fallirebbe.
- **`anonKey` deprecato**: `supabase_flutter` suggerisce `publishableKey` ([main.dart:18](../frontend/mobile/lib/main.dart#L18)).
- **Artefatti nel commit**: `android/build/reports/problems/problems-report.html`.
- **Testi**: tutti in italiano direttamente nel codice, nonostante `supportedLocales: [en, it]`.

## TODO dell'autore ([lib/da fare.txt](../frontend/mobile/lib/da%20fare.txt))

```
- TRANSACTION SCREEN (AGGIUSTARE DATE SCROLL, )   → bug B2, corretto
- CREDIT SCREEN (AGGIUSTARE DATE SCROLL,)         → bug B2, corretto
- GRAFICI                                         → riscritti in feat/grafici (mese, anno, categorie)
- AGGIUNGI COLORI WALLET                          → solo 5 colori predefiniti
```
