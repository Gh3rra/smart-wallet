# CLAUDE.md

Istruzioni per Claude Code su questo repository. Rispondere e documentare **in italiano**.

## Contesto

Smart Wallet: app Flutter (Android) per gestire a mano entrate e uscite, con portafogli, categorie, grafici e un form a step per l'inserimento.

**Il repo è partito da uno snapshot vecchio** (codice di gennaio 2025, più un allineamento delle versioni a ottobre 2026) dell'app che era in uso. Il sorgente di quella versione è andato perso: ne resta solo l'APK 1.0.0 (`docs/smart-wallet.apk`, ignorato da git). **Strada seguita da dicembre 2026:** le funzionalità mancanti si reimplementano qui, e gli APK si compilano da questo repository a partire dalla 1.1.0. Sono firmati con la stessa chiave dell'APK originale, quindi si installano come aggiornamento (S4). L'APK originale resta il riferimento per capire cosa faceva l'app.

Fatti verificati sull'APK ([docs/ANALISI_APK.md](docs/ANALISI_APK.md)): è Flutter, stesso package, **stesso progetto Supabase e stesse 8 RPC**. Le differenze stanno soprattutto nei grafici (aggregazioni per settimana, mese e anno, importi per categoria, schermata delle transazioni di una categoria ordinabile per data o importo), in `color_list.dart` e nel dialog delle categorie unificato.

Delle differenze con l'APK originale, sono già stati reimplementati i grafici, seguendo `docs/SPEC_GRAFICI.md` (logica in `lib/screens/graphs/components/graphs_data.dart`). Mancano ancora i colori dei portafogli di `color_list.dart` e il dialog delle categorie unificato.

Documentazione dettagliata (da tenere aggiornata quando si cambia qualcosa):
- [docs/ARCHITETTURA.md](docs/ARCHITETTURA.md): livelli, flussi, form a step, tema
- [docs/STRUTTURA.md](docs/STRUTTURA.md): mappa dei file
- [docs/BACKEND_SUPABASE.md](docs/BACKEND_SUPABASE.md): schema, RLS e RPC verificati sul progetto, con le query per rileggerli
- [docs/STATO_FUNZIONALITA.md](docs/STATO_FUNZIONALITA.md): cosa funziona, bug B1–B10, sicurezza S1–S6
- [docs/ANALISI_APK.md](docs/ANALISI_APK.md): metodo e risultati del confronto con l'APK attuale
- [docs/SPEC_GRAFICI.md](docs/SPEC_GRAFICI.md): specifica della pagina Grafici e del dettaglio categoria dell'app attuale (dagli screenshot), con i bug G1–G3 da non replicare
- [docs/COLLAUDO.md](docs/COLLAUDO.md): prove dell'app avviata con il subagente `collaudo-app`, sull'emulatore e con l'account di prova

## Comandi

```bash
cd frontend/mobile
flutter pub get
flutter analyze            # riferimento attuale: 0 errori, 3 warning, 16 info
flutter test test/graphs_data_test.dart test/graphs_view_test.dart test/initial_amount_test.dart test/transactions_test.dart test/categories_test.dart test/wallets_test.dart test/import_files_test.dart test/recurring_test.dart test/signup_test.dart
flutter run                # dispositivo o emulatore Android
flutter build apk --release --no-tree-shake-icons   # le icone delle categorie arrivano dal DB e non sono costanti
```

- Su Windows i plugin richiedono la Modalità sviluppatore (symlink).
- `analysis_options.yaml` ignora `unused_import`: gli import morti non vengono segnalati.
- `test/widget_test.dart` è il template del contatore e non c'entra con l'app: non considerarlo una suite di test, e non lanciare `flutter test` senza argomenti.
- Prove dell'app avviata: subagente `collaudo-app` ([.claude/agents/collaudo-app.md](.claude/agents/collaudo-app.md)) con `tools/app/ui.py`. Agisce solo sull'emulatore e solo con l'account di prova (portafoglio PROVA in Home), **mai con l'account reale**. Dati di prova: `dart run tool/dati_prova.dart` da `frontend/mobile`.
- Web app di reset password: `cd frontend/change-password && npm install && npm start`.
- Analisi dell'APK (solo Python 3, nessuna estrazione né esecuzione): `python -I tools/apk/compare_texts.py docs/smart-wallet.apk frontend/mobile/lib`. Gli output vanno in `tools/apk/out/` (ignorata). Prima di trarre conclusioni, leggere in `docs/ANALISI_APK.md` la sezione sui falsi positivi (tree shaking, stringhe unificate, traduzioni di Flutter).

## Architettura in breve

- **Backend = Supabase** (`vnedtoqwbeifzbwscpxn`), solo con la anon key. Policy, trigger e funzioni sono in `supabase/estratto_schema.sql`, copiati dal database il 17/12/2026; le colonne sono in `docs/BACKEND_SUPABASE.md`. Chiavi, vincoli ed enum non sono nel repo: non inventarli. Le modifiche al database le esegue l'utente su Supabase: scriverle in un file in `supabase/` (come `correzione_b9.sql`), provarle prima (per esempio con PGlite installato in una cartella temporanea: sul PC non c'è un Postgres locale), e dopo l'esecuzione aggiornare l'estratto.
- **`lib/common/services/db.dart` (classe `Db`) è l'unico livello dati.** Si usa con `Db().metodo()` ovunque.
- Le schermate leggono con `StreamBuilder` su `.stream()` di Supabase e fanno la join transazioni→categorie nel client.
- Stato globale: solo `ThemeManager` (provider) per `themeMode` e `capsLock`.
- Navigazione imperativa (`Navigator.push` + `MaterialPageRoute`). Root: `AuthGate` → `LoginScreen` | `MainScreen` (tab Home / Grafici / Impostazioni).

## Regole del dominio

- **I saldi si modificano solo tramite RPC** (`insert_/edit_/delete_transaction_and_update_balance`, `insert_/edit_/delete_wallet`, `insert_transactions_from_import`, `edit_initial_amount`, `align_initial_amount`, `apply_recurring_transactions`). Non scrivere direttamente su `transactions` o `wallets`: `users.total_balance`, `users.total_wallet` e `wallets.amount` andrebbero fuori sincrono.
- `amount` è **sempre positivo**; il segno dipende da `type`.
- **Importo iniziale** (`users.initial_amount`): non è una transazione ed è già compreso nel bilancio, quindi `total_balance` = importo iniziale + entrate − uscite. Così l'APK attuale, che non conosce la colonna, vede lo stesso bilancio. Può essere negativo. Si modifica in Impostazioni → Generali; il pulsante "Annulla differenza" in Home lo sposta per pareggiare bilancio e portafogli.
- **Transazioni ricorrenti** (`recurring_transactions`): si ripetono ogni mese, per `months` mesi o senza fine (NULL). Le transazioni le aggiunge `apply_recurring_transactions`, chiamata ogni mattina da pg_cron e dall'app (all'apertura e dopo la creazione); hanno `transactions.recurring_id`. La n-esima cade il giorno `start_date + n mesi`, e `addMonths` in `recurring_model.dart` fa lo stesso calcolo di Postgres. Le notifiche sono locali (`notifications.dart`): le programma il telefono alle 9:00, non c'è push.
- `Type` (in `lib/common/utils/utils.dart`) vale `entrata` | `uscita`; nel DB è la stringa minuscola (`type.name`).
- Nomi delle categorie in MAIUSCOLO. Categorie speciali: `ALTRO` (ripiego nell'import), `CREDITO` (uscita) e `DEBITO` (entrata), per la sezione crediti. I nomi sono nelle costanti `creditCategoryNames` e `protectedCategoryNames` di `utils.dart`: usare quelle.
- Le categorie iniziali, il portafoglio "Contanti" e la riga di `users` li crea il trigger `handle_new_user` alla registrazione. `initial_categories.dart` è superato.
- Una transazione non ricorda il portafoglio (`transactions` non ha `wallet_id`): è voluto, perché il portafoglio si può eliminare prima della transazione. Modificarla o eliminarla quindi non aggiorna il portafoglio (B8: per ora resta così, si correggerà più avanti).
- Icone delle categorie: codepoint `int` di `MaterialIcons`.
- Importi formattati con `formatDoubleToString` (locale `it_IT`); date mostrate come `dd/MM/yyyy`.
- Gli stream non filtrano per utente: l'isolamento dipende dalle RLS, verificate il 17/12/2026 (policy limitate al proprietario su tutte le tabelle).

## Codice semplice

Il codice deve essere **semplice e con poca complessità**: chi apre un file per la prima volta deve capirlo e modificarlo senza fatica. Tra due soluzioni che funzionano, scegliere quella con meno righe e meno concetti.

- Scrivere la soluzione più diretta: niente astrazioni, classi base, generics o pattern pensati "per il futuro". Si generalizza solo quando lo stesso codice serve davvero in un secondo punto.
- Funzioni e widget brevi, con un solo compito. Poca nidificazione: meglio un `return` anticipato che una serie di `if` annidati. Quando un `build` diventa lungo, estrarre widget privati con un nome chiaro.
- Tenere i calcoli fuori dai widget, in funzioni pure e testabili (esempio: `graphs_data.dart`).
- Prima di scrivere qualcosa di nuovo, cercare cosa esiste già (`TransactionCard`, `CategoryIcon`, `formatDoubleToString`, …). Non aggiungere dipendenze al `pubspec.yaml` senza un motivo concreto.
- Niente codice speculativo: niente parametri, opzioni o rami che nessuno usa. Il codice che non serve più si elimina, non si commenta.
- I commenti spiegano il perché, non il cosa.

## Convenzioni UI

- Testi in italiano scritti direttamente nel codice (non c'è un sistema di localizzazione attivo).
- Colori sempre da `Theme.of(context).colorScheme`, con ruoli **ridefiniti**: `onPrimary` = blu/accento/entrate, `onSecondary` = rosso/uscite/errori, `secondary` = sfondo delle card, `surface` = sfondo della pagina, `onSurface` = testo, `tertiary` = sfondo dei campi, `surfaceContainer` = sfondo dei pulsanti tenui. Non usare colori fissi (vedi B5).
- Widget base: `MyButton`, `MyTextField`, `SettingWidget`, `showCustomSnackBar`. Card con `borderRadius` 20–40 e ombra `colorScheme.shadow` (blur 30, spread −8). Font Poppins.

## Codice morto da non riattivare senza motivo

`lib/prova.dart`, `lib/provider/user_provider.dart`, `lib/screens/settings/account/**` (voce di menu commentata, schermate non raggiungibili), `lib/common/services/*_local_storage.dart`, `local_storage_service.dart`, `lib/screens/transactions/components/credits_screen.dart`, `lib/screens/settings/import_export/components/start_import.dart`, tutto ciò che usa Firebase/Firestore (Firebase non viene inizializzato).

## Sicurezza

- Non aggiungere segreti al repo. In `reset_password_screen.dart` c'è già una password per app Gmail in chiaro (S1): va revocata e rimossa, non riusata.
- La anon key di Supabase è nel codice per scelta storica; per nuove configurazioni preferire `--dart-define`.
- Non fare commit né push senza una richiesta esplicita.
