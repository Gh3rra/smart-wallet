# Architettura

## Visione d'insieme

```mermaid
flowchart LR
    subgraph Device["App Flutter (frontend/mobile)"]
        UI["Screens e widget<br/>(StatefulWidget + StreamBuilder)"]
        DB["Db<br/>lib/common/services/db.dart"]
        TM["ThemeManager<br/>(Provider)"]
        SP[("SharedPreferences<br/>tema, maiuscolo")]
        NOT["Notifiche locali<br/>flutter_local_notifications"]
    end
    subgraph Supabase["Supabase (non nel repo)"]
        AUTH["Auth<br/>email/password, Google id_token"]
        PG[("Postgres<br/>users, wallets, categories, transactions,<br/>recurring_transactions")]
        RPC["Funzioni RPC<br/>aggiornano i saldi"]
        CRON["pg_cron<br/>ricorrenti ogni mattina"]
        RT["Realtime<br/>stream delle tabelle"]
    end
    WEB["change-password<br/>(React, su Netlify)"]

    UI --> DB
    UI --> TM
    TM --> DB
    DB --> SP
    DB --> AUTH
    DB --> PG
    DB --> RPC
    CRON --> RPC
    RT --> UI
    UI --> NOT
    AUTH -- "email di reset con token_hash" --> WEB
    WEB --> AUTH
```

L'app è un client "sottile". **Tutta la logica che tiene allineati i saldi** (bilancio dell'utente, importo dei portafogli) sta nelle funzioni RPC di Supabase. L'app chiama la RPC e poi riceve il nuovo stato tramite gli stream realtime.

## Livelli

Non c'è una separazione formale (niente repository, use case o BLoC). Nella pratica i livelli sono tre:

| Livello | Dove | Note |
|---|---|---|
| Presentazione | `lib/screens/**`, `lib/common/widgets/**` | Widget con stato locale (`setState`). I dati arrivano da `StreamBuilder`/`FutureBuilder` creati direttamente nel `build`. |
| Accesso dati | `lib/common/services/db.dart` (classe `Db`) | Un'unica classe che fa tutto: auth, query, stream, RPC, import Excel, preferenze. Si istanzia ovunque con `Db()`, quindi la cache interna (`_user`, `_userId`) dura una sola chiamata. |
| Modelli | `lib/model/*.dart` | `UserModel`, `WalletModel`, `CategoryModel`, `TransactionModel`: classi immutabili con `fromMap`/`toMap`/`copyWith` generate. |

Servizi fuori da `Db`: [notifications.dart](../frontend/mobile/lib/common/services/notifications.dart), con le funzioni per inizializzare e programmare le notifiche locali.

Stato globale: solo `ThemeManager` (in [lib/theme/theme_manager.dart](../frontend/mobile/lib/theme/theme_manager.dart)), esposto con `provider`. Contiene `themeMode` e `capsLock` (titoli in maiuscolo). `UserProvider` esiste ma è vuoto e non viene registrato.

## Avvio

[lib/main.dart](../frontend/mobile/lib/main.dart):

1. `Supabase.initialize(url, anonKey)`, con credenziali scritte nel codice.
2. `FlutterDisplayMode.setHighRefreshRate()` per sfruttare i display a 90/120 Hz.
3. `initNotifications()`: fuso orario `Europe/Rome` (lo stesso del job su Supabase) e plugin delle notifiche, con l'icona `ic_notification`.
4. Legge tema e "maiuscolo" iniziali con `Db().getInitialTheme()` e `Db().getInitialCapsLock()`: prova la tabella `users` su Supabase; se non c'è sessione o rete, ripiega su `SharedPreferences`.
5. `runApp` con `MultiProvider(ThemeManager)` e `MaterialApp(home: AuthGate)`. Le lingue supportate sono `en` e `it`, ma tutti i testi sono in italiano e scritti direttamente nel codice.

Firebase **non viene inizializzato** (`Firebase.initializeApp` non è mai chiamato), quindi ogni codice Firestore rimasto andrebbe in crash se eseguito.

## Autenticazione

```mermaid
flowchart TD
    Gate["AuthGate<br/>StreamBuilder su onAuthStateChange"] -->|sessione presente| Main[MainScreen]
    Gate -->|nessuna sessione| Login[LoginScreen]
    Login -->|email + password| SignIn["Db.signInWithEmailAndPassword"]
    Login -->|Google| G["GoogleSignIn → idToken → auth.signInWithIdToken"]
    Login --> Forgot["ForgotPasswordScreen<br/>resetPasswordForEmail(redirectTo: Netlify)"]
    Forgot --> Reset["ResetPasswordScreen<br/>reinvio con timer di 30 s"]
    Login --> SU1["SignUpScreen<br/>email → RPC check_user_exists"]
    SU1 --> SU2["SignUpPersonalDataScreen<br/>nome, cognome"]
    SU2 --> SU3["SignUpPasswordScreen<br/>≥8 caratteri, maiuscola, minuscola, cifra"]
    SU3 -->|"auth.signUp(data: name, surname)"| Main
```

- Prima di ogni login o registrazione l'app controlla la connessione con `internet_connection_checker_plus`.
- Dopo il login chiama `ThemeManager.getThemeAfterLogin()` per caricare le preferenze dell'utente.
- La registrazione passa `name` e `surname` come metadata. La riga in `public.users`, le categorie iniziali e il portafoglio "Contanti" li crea **lato Supabase** il trigger `handle_new_user` su `auth.users` ([BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)).
- La conferma dell'email è disattivata su Supabase, quindi dopo `signUp` la sessione c'è già e l'app va alla `MainScreen`. Se `signUp` fallisce, `SignUpPasswordScreen` resta aperta e mostra "Registrazione non riuscita…".
- Il link di reset porta a `https://lighthearted-fairy-53bf17.netlify.app/?token_hash=…`, cioè la web app [frontend/change-password](../frontend/change-password/src/App.js), che chiama `verifyOtp({type: "recovery"})` e poi `updateUser({password})`.

## Navigazione

Non ci sono route con nome: solo `Navigator.push` con `MaterialPageRoute`.

```
AuthGate
├── LoginScreen ─┬─ ForgotPasswordScreen ── ResetPasswordScreen
│                └─ SignUpScreen ── SignUpPersonalDataScreen ── SignUpPasswordScreen
└── MainScreen (bottom bar con 3 tab)
    ├── [0] HomeScreen
    │     ├── HomeHeader ──(+)── AddTransactionScreen ── StepWidget
    │     ├── WalletSection ── AddWalletWidget (dialog) / WalletCard ── WalletEditWidget (dialog)
    │     ├── RecentTransactionsScreen ── TransactionsScreen
    │     └── RecentCreditsAndDebtsScreen ── CreditTransactionsScreen
    │           (TransactionCard ── TransactionDetailScreen ── TransactionEditWidget
    │                                     └── RecurringScreen, se viene da una ricorrente)
    ├── [1] GraphsScreen ── GraphsView ── CategoryTransactionsScreen
    │     (TransactionCard ── TransactionDetailScreen)
    └── [2] SettingsScreen (icona logout nell'app bar → signOut)
          ├── GeneralSettingsScreen (tema scuro, titoli maiuscolo)
          ├── CategorySettingsScreen ── IncomeCategoryScreen / ExpenseCategoryScreen ── Add*CategoryWidget
          ├── RecurringScreen ── RecurringCard ── dialog Interrompi / Elimina
          ├── ImportExportScreen ── LoadingImportWidget (export disattivato)
          └── (voce "Account" commentata: AccountSettingsScreen, ChangeEmailScreen
               e ChangePasswordScreen esistono ma non si possono raggiungere)
```

Il tasto Indietro fa solo il pop della schermata, del dialog o del menu aperto: non ci sono `WillPopScope` né `PopScope`. Il manifest attiva il "predictive back" (`android:enableOnBackInvokedCallback="true"`): con il `targetSdk` 36 su Android 16 è già attivo di default, e così si comporta allo stesso modo anche da Android 13 a 15. Chi aggiunge un controllo sull'uscita da una schermata deve usare `PopScope`: `WillPopScope` con il predictive back non funziona.

## Flusso dei dati

### Lettura: stream realtime + join fatta nel client

Quasi tutte le schermate seguono lo stesso schema:

```dart
StreamBuilder(stream: Db().getTransactions(),          // transactions ordinate per data desc
  builder: (_, tx) => StreamBuilder(stream: Db().getCategoriesStream(),
    builder: (_, cat) {
      // per ogni transazione cerca la categoria con id == category_id
      // e costruisce TransactionModel.fromMap({...t, "category": c})
    }));
```

- Gli stream non filtrano per `user_id`: l'isolamento tra utenti dipende **interamente dalle policy RLS** di Supabase.
- La join tra transazioni e categorie avviene in memoria, a ogni evento. Il codice della join è copiato in 2 punti della home; i grafici e `TransactionsScreen` usano `joinTransactionsWithCategories` di `graphs_data.dart`, che scarta le transazioni con una categoria inesistente.
- Anche la ricerca di `TransactionsScreen` (Transazioni, Crediti e Debiti) avviene in memoria: dopo la join, `filterTransactions` tiene le transazioni con il testo di "Cerca" nel titolo o nel nome della categoria, e poi `groupSortedByDay` le raggruppa per giorno senza cambiarne l'ordine, che resta quello dello stream come nella Home.
- I dati sono tutti in memoria, ma la lista di `TransactionsScreen` è lazy: un `SliverVariedExtentList` costruisce solo i giorni visibili (`DaySection`). L'altezza di ogni giorno è nota prima di costruirlo (`dayExtent`: margini, intestazione e card da 90; l'altezza dell'intestazione la misura `dayHeaderHeight` con un `TextPainter`, perché Flutter arrotonda l'interlinea), quindi la lunghezza della lista è esatta e la barra dei mesi calcola la posizione di ogni mese (`monthOffsets`) invece di misurarla: i giorni lontani non esistono finché non ci si arriva. Se cambia il layout di `DaySection` va cambiato anche `dayExtent`; un test lo controlla.
- Ogni `build` crea stream nuovi e ogni `TransactionCard` riceve un proprio `stream.map(...)`: sono tante sottoscrizioni realtime aperte insieme. Fanno eccezione `GraphsScreen`, `CategoryTransactionsScreen` e `TransactionsScreen`, che creano i loro stream una sola volta.

### Scrittura: RPC che aggiornano i saldi

| Azione | Chiamata |
|---|---|
| Nuova transazione | RPC `insert_transaction_and_update_balance` (con `p_wallet_id` facoltativo) |
| Modifica transazione | RPC `edit_transaction_and_update_balance` (senza portafoglio né tipo) |
| Elimina transazione | RPC `delete_transaction_and_update_balance` |
| Nuovo / modifica / elimina portafoglio | RPC `insert_wallet` / `edit_wallet` / `delete_wallet` |
| Import da Excel | RPC `insert_transactions_from_import` (array JSON). Le righe le prepara `importTransactions`; una riga illeggibile ferma l'import prima della RPC |
| Importo iniziale / Annulla differenza | RPC `edit_initial_amount` / `align_initial_amount` |
| Nuova ricorrente | `insert` diretto su `recurring_transactions`, poi RPC `apply_recurring_transactions` |
| Interrompi / elimina ricorrente | `update` (`months = generated`) / `delete` diretti su `recurring_transactions` |
| Transazioni delle ricorrenti | RPC `apply_recurring_transactions`, dal job pg_cron e dall'app |
| Nuova / elimina categoria | `insert` / `delete` diretti su `categories` |
| Nome, cognome, preferenze | `update` diretto su `users` |

Dettagli e parametri in [BACKEND_SUPABASE.md](BACKEND_SUPABASE.md).

### Bilancio totale e portafogli

`users.total_balance` è il bilancio totale: l'importo iniziale (`users.initial_amount`) più le entrate meno le uscite. `users.total_wallet` è la somma dei portafogli. Se i due valori sono diversi, [HomeHeader](../frontend/mobile/lib/screens/home/components/home_header.dart) mostra la differenza ("Il totale dei portafogli è…", "La differenza è di…") e il pulsante "Annulla differenza": dopo una conferma, `align_initial_amount` sposta la differenza sull'importo iniziale.

L'importo iniziale non è una transazione, quindi non compare nelle liste né nei grafici. Si modifica in Impostazioni → Generali ([initial_amount_dialog.dart](../frontend/mobile/lib/screens/settings/general/initial_amount_dialog.dart)) e può essere negativo. Prima esisteva solo come entrata "importo iniziale": [sposta_importo_iniziale.sql](../supabase/sposta_importo_iniziale.sql) trasforma quelle transazioni senza cambiare il bilancio. Una transazione può anche non avere un portafoglio ("NON SPECIFICATO").

## Form a step (inserimento transazione)

[step_widget.dart](../frontend/mobile/lib/screens/transactions/components/step_widget.dart) usa il widget `Stepper` di Material con i controlli predefiniti nascosti (`controlsBuilder` restituisce un `SizedBox`). Ogni step ha i propri pulsanti INDIETRO e CONTINUA.

| # | Step | Validazione | Note |
|---|---|---|---|
| 0 | Tipo | — | Pulsanti ENTRATA (blu) e USCITA (rosso). La scelta carica le categorie di quel tipo. |
| 1 | Importo | regex `^\d+([.,]\d{1,2})?$` | Tastiera numerica, prefisso "€". |
| 2 | Titolo | non vuoto | Tutto maiuscolo se l'opzione "Titoli maiuscolo" è attiva. |
| 3 | Data | con Ripeti: mesi ≥ 1 oppure "Senza fine" | Riquadro unico (widget privati `_DateRepeatBox` e `_MonthsRow`). Il tocco sulla data apre `showDatePicker` con locale `it_IT`, dal 2000 al 2100, predefinita oggi. L'icona Ripeti a destra attiva la ripetizione: compaiono "e poi ogni mese", "Per [12] mesi", la casella "Senza fine" e l'anteprima (`repeatPreview`: "12 transazioni, dal … al … · 3 aggiunte subito"). |
| 4 | Categoria | obbligatoria | Dropdown con le categorie del tipo scelto. |
| 5 | Portafoglio | — | Dropdown con "NON SPECIFICATO" più i portafogli dell'utente. |
| 6 | Invia | — | Riepilogo dei campi e pulsante INVIA. Senza ripetizione chiama `Db().insertTransaction`; con la ripetizione crea la ricorrente, chiama `applyRecurringTransactions` (le date fino a oggi compaiono subito, e il riepilogo dice quante sono) e chiede il permesso delle notifiche. |

Lo stato tiene `step` (step attuale) e `stepReached` (lo step più avanzato raggiunto): si può tornare indietro toccando uno step già completato, ma non saltare in avanti. Il focus passa da solo al campo successivo con un ritardo di 200 ms.

## Transazioni ricorrenti e notifiche

Una ricorrente (`recurring_transactions`, dettagli in [BACKEND_SUPABASE.md](BACKEND_SUPABASE.md)) si ripete ogni mese per un numero di mesi o senza fine.

```mermaid
flowchart LR
    Form["Nuova transazione<br/>step Data, icona Ripeti"] -->|insert| RT[(recurring_transactions)]
    Form -->|subito| Apply
    Cron["pg_cron, 05:00 UTC"] --> Apply["apply_recurring_transactions"]
    Main["MainScreen all'apertura"] --> Apply
    Apply -->|"transazioni con recurring_id,<br/>bilancio e portafoglio"| TX[(transactions)]
    RT -->|stream| Main2["MainScreen"]
    Main2 -->|"scheduleRecurringNotifications"| N["Notifiche alle 9:00<br/>SPESA AGGIUNTA / ENTRATA AGGIUNTA"]
```

- **Chi aggiunge le transazioni.** Il database, con pg_cron, anche ad app chiusa. L'app chiama la stessa RPC all'apertura, nel caso il job sia saltato, e dopo la creazione. La funzione è idempotente: aggiunge solo le date fino a oggi che mancano.
- **Notifiche.** Sono locali, non push. `MainScreen` ascolta lo stream delle ricorrenti e, a ogni evento, `scheduleRecurringNotifications` cancella tutto e riprogramma con `zonedSchedule` le prossime date di ogni ricorrente: al massimo 12, alle 9:00, quando il job ha già aggiunto la transazione. Si usa `inexactAllowWhileIdle`, quindi non serve il permesso degli allarmi esatti; dopo un riavvio ci pensa il `ScheduledNotificationBootReceiver` del manifest. Il permesso delle notifiche (Android 13+) si chiede alla prima ricorrente creata. Al logout gli avvisi vengono cancellati.
- **Dove si vedono.** Impostazioni → Ricorrenti elenca le attive e le terminate; il tocco apre Interrompi ed Elimina. Il dettaglio di una transazione con `recurring_id` mostra la riga "Transazione ricorrente", che porta all'elenco.
- **Calcoli.** Le date, il riepilogo e i testi sono funzioni pure in [recurring_model.dart](../frontend/mobile/lib/model/recurring_model.dart), coperte da `test/recurring_test.dart`.
- **Release.** `res/raw/keep.xml` salva l'icona della notifica dallo shrink; `android/app/proguard-rules.pro` contiene le regole di Gson che il plugin richiede per le notifiche programmate.

## Tema

[lib/theme/theme_constants.dart](../frontend/mobile/lib/theme/theme_constants.dart) definisce `lightTheme` e `darkTheme` (Material 3, font Poppins). I ruoli del `ColorScheme` sono usati con un significato **proprio**, diverso da quello di Material:

| Ruolo | Uso nell'app | Chiaro | Scuro |
|---|---|---|---|
| `primary` | bianco/nero di base | `#FFFFFF` | `#000000` |
| `onPrimary` | **blu** (accento, entrate) | `#2C64E5` | `#6197FF` |
| `secondary` | sfondo delle card | `#FFFFFF` | `#2A2A2A` |
| `onSecondary` | **rosso** (uscite, errori) | `#FF4848` | `#FF6161` |
| `surface` | sfondo della pagina | `#F7F7F7` | `#000000` |
| `onSurface` | testo | `#232323` | `#FFFFFF` |
| `tertiary` | sfondo dei campi di testo | `#EDEFF3` | `#373639` |
| `onTertiary` | testo secondario | `#909092` | `#909092` |
| `surfaceContainer` | sfondo dei pulsanti tenui | `#D1E4FF` | `#1A2330` |
| `shadow` | ombra delle card | `#25000000` | trasparente |

Nota: entrambi i temi dichiarano `brightness: Brightness.dark`.

## Residui di architetture precedenti

Dal codice si leggono tre fasi:

1. **Firebase** (Auth + Firestore, con dati in `users/{uid}/transactions`): restano import in 9 file, [credits_screen.dart](../frontend/mobile/lib/screens/transactions/components/credits_screen.dart) tutto commentato, `google-services.json` e `firebase.json`. Il vecchio export da Firestore è stato eliminato con B7.
2. **Cache offline con SQLite** (`sqflite`): i file `*_local_storage.dart` e `local_storage_service.dart` sono interamente commentati; il campo `is_synced` dei modelli viene da qui.
3. **Supabase** (attuale): tutto passa da `Db`.
