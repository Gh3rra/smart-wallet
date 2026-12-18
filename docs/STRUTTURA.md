# Struttura del repository

Legenda: ⚰️ = codice morto (commentato per intero o mai usato) · ⚠️ = funziona solo in parte o è rotto (dettagli in [STATO_FUNZIONALITA.md](STATO_FUNZIONALITA.md)).

## Radice

```
smart-wallet/
├── README.md
├── CLAUDE.md
├── .gitignore                  esclude *.apk, *.aab, tools/apk/out/ e tools/app/out/
├── .claude/agents/collaudo-app.md   subagente di Claude Code che prova l'app sull'emulatore (vedi COLLAUDO.md)
├── docs/                       documentazione (questa cartella)
│   └── smart-wallet.apk        APK dell'app attuale (ignorato da git), analizzato in ANALISI_APK.md
├── tools/apk/                  script Python per analizzare l'APK (vedi ANALISI_APK.md)
│   ├── apk_strings.py          stringhe e file sorgente presenti in libapp.so
│   ├── compare_texts.py        confronto file e testi APK ↔ repository
│   └── apk_context.py          ricerca di parole con il contesto
├── supabase/estratto_schema.sql   RLS, policy, trigger e funzioni copiati dal database (vedi BACKEND_SUPABASE.md)
├── supabase/correzione_b9.sql    correzione del bug B9, eseguita su Supabase il 17/12/2026
├── supabase/correzione_icona_regali.sql   correzione del bug B10 (icona di REGALI), eseguita su Supabase il 17/12/2026
├── supabase/importo_iniziale.sql   colonna users.initial_amount e RPC edit_/align_initial_amount, eseguita su Supabase il 17/12/2026
├── supabase/sposta_importo_iniziale.sql   trasforma una transazione "importo iniziale" in users.initial_amount, una alla volta
├── supabase/transazioni_ricorrenti.sql   tabella recurring_transactions, transactions.recurring_id, RPC apply_recurring_transactions, eseguita su Supabase il 17/12/2026
├── supabase/transazioni_ricorrenti_cron.sql   job pg_cron di ogni mattina per le ricorrenti, eseguita su Supabase il 17/12/2026
├── tools/app/ui.py             comandi adb per pilotare l'app sull'emulatore (vedi COLLAUDO.md)
├── .vscode/settings.json       solo l'impostazione Java "interactive"
└── frontend/
    ├── mobile/                 app Flutter
    └── change-password/        web app React per il reset della password
```

## frontend/mobile

```
mobile/
├── pubspec.yaml                dipendenze, asset, font Poppins, icone di lancio
├── pubspec.lock
├── analysis_options.yaml       flutter_lints; unused_import ignorato; piattaforme escluse
├── firebase.json               ⚰️ config FlutterFire (punta a un firebase_options.dart che non esiste)
├── devtools_options.yaml
├── assets/
│   ├── fonts/                  Poppins (tutti i pesi)
│   ├── images/                 logo, logo_foreground (icona adattiva), wallet.svg, google_logo.svg, mailbox.gif
│   ├── icons/add_rounded_icon.svg
│   └── download/               esempio.xlsx e how_to_import_transactions.pdf (guida all'import)
├── android/                    progetto Gradle (Groovy DSL): AGP 8.11.1, Kotlin 2.2.20, Gradle 8.14, compileSdk 36
│   ├── app/build.gradle        applicationId com.smartwallet.mobile; versione da pubspec (1.2.3+7); release firmata con la chiave DEBUG, la stessa dell'APK attuale (S4)
│   ├── app/src/main/AndroidManifest.xml  permessi (internet, notifiche), receiver delle notifiche programmate, predictive back attivo
│   ├── app/src/main/res/drawable/ic_notification.xml  icona piccola delle notifiche
│   ├── app/src/main/res/raw/keep.xml   salva ic_notification dallo shrink della release
│   ├── app/proguard-rules.pro  regole di Gson per le notifiche programmate in release
│   ├── app/google-services.json ⚰️ package com.example.smart_wallet (non combacia; il plugin gms non è applicato)
│   └── build/reports/…         ⚠️ report di build finito per errore nel commit
├── ios/ macos/ linux/ windows/ web/   scaffolding standard di Flutter, mai personalizzato
├── tool/dati_prova.dart        genera l'Excel con le transazioni inventate per l'account di prova
├── test/
│   ├── graphs_data_test.dart   test della logica dei grafici (gruppi, totali, categorie, formati)
│   ├── graphs_view_test.dart   test del widget dei grafici (tap, deselezione, Entrate, anno, swipe, spunta del menu di ordinamento)
│   ├── initial_amount_test.dart   importo iniziale: pulsante "Annulla differenza", dialog, lettura degli importi
│   ├── categories_test.dart    cestino nascosto per ALTRO, CREDITO e DEBITO (B4)
│   ├── wallets_test.dart       colore casuale dei portafogli (B6)
│   ├── import_files_test.dart  salvataggio di istruzioni ed esempio dal dialog di import (B7); righe dell'import: importo e data scritti come testo, ALTRO, numero della riga sbagliata
│   ├── signup_test.dart        registrazione: regola degli 8 caratteri, errore di signUp mostrato senza andare in Home
│   ├── recurring_test.dart     ricorrenti: date come Postgres (31 → 28/02 → 31/03), riepilogo, notifiche, card dell'elenco
│   ├── transactions_test.dart  lista transazioni: totale del giorno con il segno (B1), giorni, mesi e barra dei mesi (B2), con la pill sul mese visibile
│   └── widget_test.dart        ⚠️ test di esempio del contatore di Flutter: non riguarda l'app e fallisce
└── lib/                        codice sorgente (vedi sotto)
```

## frontend/mobile/lib

```
lib/
├── main.dart                         avvio: Supabase, refresh rate, notifiche, tema, AuthGate
├── prova.dart                        ⚰️ schermata di prova, tutta commentata
├── da fare.txt                       TODO dell'autore (date scroll, grafici, colori dei portafogli)
│
├── model/
│   ├── user_model.dart               id, name, surname, total_balance, total_wallet, dark_theme, caps_lock, …
│   ├── wallet_model.dart             id, name, amount, color (ARGB int), order_index, …
│   ├── category_model.dart           id, name, type (entrata/uscita), icon (codepoint di MaterialIcons), …
│   ├── transaction_model.dart        id, title, amount, date, category_id, category (annidata), type, recurring_id, …
│   └── recurring_model.dart          ricorrente: start_date, months, generated; date, riepilogo e notifiche (funzioni pure)
│
├── provider/
│   └── user_provider.dart            ⚰️ ChangeNotifier vuoto, mai registrato
│
├── theme/
│   ├── theme_constants.dart          lightTheme / darkTheme (ruoli del ColorScheme ridefiniti, vedi ARCHITETTURA)
│   └── theme_manager.dart            ChangeNotifier: themeMode, capsLock, toggle e caricamento dopo il login
│
├── common/
│   ├── services/
│   │   ├── db.dart                   ★ unico livello dati: auth, query, stream, RPC, import Excel, preferenze
│   │   ├── notifications.dart        notifiche locali delle ricorrenti: init, permesso, programmazione alle 9:00
│   │   ├── local_storage_service.dart       ⚰️ inizializzazione SQLite (commentata)
│   │   ├── users_local_storage.dart         ⚰️
│   │   ├── wallets_local_storage.dart       ⚰️
│   │   ├── categories_local_storage.dart    ⚰️
│   │   └── transactions_local_storage.dart  ⚰️
│   ├── utils/
│   │   ├── utils.dart                enum Type { entrata, uscita }; formattazione degli importi in it_IT
│   │   ├── colors.dart               costanti di colore vecchie (in gran parte sostituite dal tema)
│   │   ├── wallet_color.dart         5 colori predefiniti per i portafogli e randomWalletColor()
│   │   └── initial_categories.dart   ⚰️ elenco delle categorie iniziali (riferimento; il seeding è su Supabase)
│   └── widgets/
│       ├── my_button.dart            pulsante arrotondato con stato di caricamento
│       ├── my_text_field.dart        campo di testo riempito con prefisso
│       ├── custom_snack_bar.dart     helper showCustomSnackBar
│       ├── wallet_card.dart          card del portafoglio nella home; il tap apre WalletEditWidget
│       ├── add_wallet_widget.dart    dialog: nome, importo iniziale, colore (flutter_colorpicker)
│       ├── wallet_edit_widget.dart   dialog: modifica ed eliminazione del portafoglio
│       ├── transaction_card.dart     riga di una transazione (+/− importo, icona categoria); il tap apre il dettaglio
│       ├── transaction_detail_screen.dart  dettaglio, con i pulsanti Modifica ed Elimina e la riga "Transazione ricorrente"
│       ├── category_icon.dart        icona della categoria a partire dal codepoint
│       ├── category_widget.dart      riga della categoria, eliminabile (tranne ALTRO/CREDITO/DEBITO)
│       └── loading_import_widget.dart  dialog di import: scelta del .xlsx, avanzamento, errore con la riga da controllare; saveAsset salva esempio e guida con "Salva con nome"
│
└── screens/
    ├── auth/
    │   ├── widgets/auth_gate.dart          sceglie Login o Main in base alla sessione Supabase
    │   ├── login_screen.dart               email/password + Google, link a registrazione e password dimenticata
    │   ├── signup_screen.dart              passo 1: email (RPC check_user_exists) oppure Google
    │   ├── signup_personal_data_screen.dart passo 2: nome e cognome
    │   ├── signup_password_screen.dart     passo 3: password con regole e conferma → auth.signUp
    │   ├── forgot_password_screen.dart     invio del link di reset (redirect su Netlify)
    │   └── reset_password_screen.dart      "controlla l'email" con reinvio ogni 30 s (contiene un vecchio blocco SMTP commentato)
    │
    ├── main/
    │   ├── main_screen.dart                contenitore con le 3 tab; applica le ricorrenti e ne programma le notifiche
    │   └── components/bottom_bar_navigation.dart  barra Home / Grafici / Impostazioni
    │
    ├── home/
    │   ├── home_screen.dart                stream di users → header + sezioni
    │   ├── wallet_section.dart             lista orizzontale dei portafogli + "Aggiungi"
    │   └── components/
    │       ├── home_header.dart            bilancio totale, differenza con i portafogli, "Annulla differenza", pulsante "+"
    │       ├── recent_transactions_screen.dart      ultime 3 transazioni + "Vedi tutte"
    │       └── recent_credits_and_debts_screen.dart ultime 3 transazioni delle categorie CREDITO/DEBITO
    │
    ├── transactions/
    │   ├── transactions_screen.dart        lista per giorno con la barra dei mesi: "Transazioni" e "Crediti e Debiti"
    │   ├── credit_transactions_screen.dart legge lo stream di CREDITO e DEBITO e apre transactions_screen
    │   └── components/
    │       ├── add_transaction_screen.dart Scaffold "Nuova Transazione" che contiene StepWidget
    │       ├── step_widget.dart            ★ form a 7 step; la data ha l'icona Ripeti (vedi ARCHITETTURA)
    │       ├── transaction_edit_widget.dart modifica: titolo, importo, data, categoria
    │       ├── day_section.dart            un giorno della lista (data, totale, card raggruppate); dayExtent ne calcola l'altezza
    │       ├── date_transaction_widget.dart intestazione del giorno con il totale
    │       ├── date_scroll_transactions_widget.dart barra dei mesi: pill sul mese visibile, tocco per saltare; posizioni dei mesi calcolate (monthOffsets), non misurate
    │       ├── scrollable_title.dart       SliverAppBar con titolo che si sposta
    │       ├── search_bar_widget.dart      campo "Cerca"; il filtro è filterTransactions in transactions_screen.dart
    │       └── credits_screen.dart         ⚰️ vecchia versione Firestore, commentata
    │
    ├── graphs/
    │   ├── graphs_screen.dart              GraphsScreen (stream + join) → GraphsView (tipo, periodo, pagina, barra selezionata)
    │   ├── category_transactions_screen.dart  dettaglio di una categoria nel periodo, per data o per importo (SortButton, con la spunta sulla voce attiva)
    │   └── components/
    │       ├── graphs_data.dart            logica pura: gruppi del mese e dell'anno, totali, categorie, ordinamenti, formati
    │       ├── graphs.dart                 grafico a barre (asse Y a destra, linee tratteggiate, tap sulle barre)
    │       ├── graphs_carousel.dart        PageView per lo swipe tra mesi o anni
    │       ├── category_amount_card.dart   card di una categoria (importo, transazioni, percentuale)
    │       └── categories_amount_list.dart lista delle card
    │
    ├── recurring/
    │   ├── recurring_screen.dart           Impostazioni → Ricorrenti: attive e terminate
    │   └── components/recurring_card.dart  card di una ricorrente; il tocco apre Interrompi / Elimina
    │
    └── settings/
        ├── settings_screen.dart            menu: Generali, Categorie, Ricorrenti, Importa/Esporta; logout con l'icona nell'app bar (voce Account commentata)
        ├── components/setting_widget.dart  riga di impostazione riutilizzabile
        ├── general/general_settings_screen.dart  interruttori per tema scuro e titoli maiuscolo, riga "Importo iniziale"
        ├── general/initial_amount_dialog.dart    dialog per modificare l'importo iniziale
        ├── account/                        ⚰️ non raggiungibile: la voce "Account" del menu è commentata
        │   ├── account_settings_screen.dart  Cambia email, Modifica password, Elimina account (finto)
        │   ├── change_email_screen.dart      incompleta (usa l'API admin, OTP commentato)
        │   └── change_password_screen.dart   invia l'email di reset all'utente loggato
        ├── category/
        │   ├── category_settings_screen.dart   scelta tra Entrate e Uscite
        │   ├── income_category_screen.dart     lista delle categorie di entrata + aggiunta
        │   ├── expense_category_screen.dart    lista delle categorie di uscita + aggiunta
        │   └── components/
        │       ├── add_income_category_widget.dart        dialog: nome + icona (flutter_iconpicker)
        │       └── "add_expense_category_widget copy.dart" stessa cosa per le uscite (nome file con spazio e "copy")
        └── import_export/
            ├── import_export_screen.dart     Importa (attivo) / Esporta ("Funzionalità non ancora disponibile!")
            └── components/start_import.dart  ⚰️ variante precedente della UI di import
```

## frontend/change-password

Progetto Create React App (React 19, `@supabase/supabase-js` 2.47, `react-icons`).

| File | Ruolo |
|---|---|
| `src/supabase-client.js` | client Supabase con URL e anon key scritti nel codice |
| `src/App.js` | legge `?token_hash=`, chiama `verifyOtp(type: recovery)`, poi un form con nuova password e conferma (stesse regole dell'app) e `updateUser({password})`. Mostra "Password cambiata" oppure "Sessione scaduta". |
| `src/App.css`, `src/index.*` | stile ed entry point |

Pubblicata su Netlify all'indirizzo `lighthearted-fairy-53bf17.netlify.app`, usato come `redirectTo` dall'app.
