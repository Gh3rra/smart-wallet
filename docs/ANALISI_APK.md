# Analisi dell'APK dell'app attuale

Confronto tra l'APK dell'app oggi in uso (il cui sorgente è andato perso) e il codice di questo repository. Analisi del 17/12/2026.

## In sintesi

- È **un'app Flutter** ed è **la stessa app** di questo repository, più avanti: stesso package `com.smartwallet.mobile` e gran parte del codice in comune.
- Usa **lo stesso progetto Supabase** (`vnedtoqwbeifzbwscpxn`) e **le stesse 8 RPC**: il contratto con il backend non è cambiato.
- Le differenze reali stanno soprattutto nei **grafici**, che sono stati riscritti con aggregazioni per settimana, mese e anno e una vista per categoria. Ci sono poi i colori dei portafogli, il dialog delle categorie e qualche correzione. La specifica dei grafici, ricavata dagli screenshot, è in [SPEC_GRAFICI.md](SPEC_GRAFICI.md).

## File analizzato

| | |
|---|---|
| File | `docs/smart-wallet.apk` (73 MB, **escluso da git** tramite `.gitignore`) |
| Package | `com.smartwallet.mobile`, versionName `1.0.0`, versionCode `1` (mai incrementati, come nel `pubspec.yaml`) |
| SDK | minSdk 23, targetSdk 35, compileSdk 34: compilato **prima** dell'allineamento a SDK 36 di ottobre 2026 |
| ABI | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| Firma | Chiave di debug (`CN=Android Debug`, creata il 12/11/2024), v1 e v2. SHA-256 del certificato `16:43:DD:9F:…:04:55:18`: è la stessa di `~/.android/debug.keystore` su questo PC, quindi un APK compilato qui con la configurazione attuale si installa come aggiornamento |

## Metodo

Nessuna installazione e nessuna esecuzione: il file viene solo letto.

1. **L'APK è uno ZIP.** L'elenco del contenuto mostra `lib/<abi>/libflutter.so`, il motore Flutter uguale per tutte le app, e `lib/<abi>/libapp.so`, cioè **il codice Dart dell'app compilato AOT**. Gli asset stanno in `assets/flutter_assets/`.
2. **Il manifest** (XML binario) si legge con `aapt2 dump badging`, incluso nell'SDK Android (`build-tools/<versione>/aapt2.exe`).
3. **I testi sopravvivono alla compilazione.** In `libapp.so` le istruzioni sono codice macchina, ma le stringhe restano leggibili: URL, nomi di tabelle e RPC, testi della UI e percorsi dei sorgenti `package:mobile/...`. Dart le salva in Latin-1 oppure in UTF-16LE (se contengono `’` o `€`), e gli script le cercano in entrambe le forme.
4. **Confronto con il repository**: file sorgente, testi letterali del codice e frasi italiane nuove.

### Come leggere i risultati (falsi positivi)

- **Tree shaking:** il compilatore elimina il codice che non si può raggiungere. Un file o un testo "assente nell'APK" è una differenza reale **solo se nel repository è raggiungibile**. I file commentati, le funzioni mai chiamate e le voci di menu commentate (come la sezione Account) sparirebbero anche compilando questo repository.
- **Stringhe unificate:** Dart conserva **una sola copia** di ogni testo identico. Conta se un testo c'è o non c'è, non quante volte compare.
- **Traduzioni di Flutter:** frasi come "Mese precedente", "Seleziona anno" o "Formato non valido." (e le loro versioni in francese, spagnolo e altre lingue) vengono da `flutter_localizations`, non dal codice dell'app.
- **Carattere spurio:** davanti a molte stringhe compare un carattere in più (es. `àhttps://…`). È il byte con cui Dart memorizza la lunghezza.

## Risultati

### Invariato

- URL Supabase `https://vnedtoqwbeifzbwscpxn.supabase.co` (rest, auth, realtime, storage, functions), pagina di reset `lighthearted-fairy-53bf17.netlify.app`, gli stessi due client OAuth di Google.
- Tabelle `users`, `wallets`, `categories`, `transactions`.
- RPC: esattamente le stesse 8 del repository (`check_user_exists`, `insert_/edit_/delete_transaction_and_update_balance`, `insert_/edit_/delete_wallet`, `insert_transactions_from_import`). **Nessuna RPC nuova.**
- Asset: stessi file (font Poppins, logo, `mailbox.gif`, `esempio.xlsx`, guida PDF all'import).
- 93 testi della UI su 119 identici. Quasi tutti i 26 "assenti" sono codice che il compilatore elimina anche dal repository; vedi sotto.
- Il permesso per le notifiche c'è, ma solo perché lo aggiunge il plugin: non risultano notifiche programmate (`zonedSchedule` e `AndroidNotificationDetails` sono assenti).

### Nuovo nell'app attuale

| File nell'APK | Cosa suggerisce |
|---|---|
| `screens/graphs/components/graphs.dart`, `graphs_carousel.dart` | Grafici riscritti; sostituiscono `date_graphs.dart` |
| `…/week_amount_model.dart`, `month_amount_model.dart`, `year_amount_model.dart`, `amount_model.dart` | Aggregazioni **settimanali, mensili e annuali**: la vista annuale che manca nel repository. `month_amount_model` corregge il nome `month_amount_mondel`. |
| `…/category_amount_model.dart`, `category_amount_card.dart`, `categories_amount_list.dart` | Lista degli importi per categoria, con una card per ciascuna |
| `screens/graphs/category_transactions_screen.dart` | Schermata con le transazioni di una categoria. Vicino al testo c'è l'icona `swap_vert`, insieme ai testi nuovi **"Per data"** e **"Per importo"**: è probabilmente l'ordinamento della lista. |
| `common/utils/color_list.dart` | Sostituisce `wallet_color.dart`: probabilmente più colori per i portafogli (voce "AGGIUNGI COLORI WALLET" del TODO) |
| `screens//auth/login_screen.dart` | Lo stesso login importato con un doppio `/` per errore (refuso innocuo) |

Testi nuovi dell'app: **"Hai speso"** (probabilmente il riepilogo dei grafici), "Per data", "Per importo". Il titolo della pagina dei grafici è diventato "Grafici" (prima "Analisi"). Le etichette "ENTRATE"/"USCITE" del vecchio carosello non ci sono più.

### Cambiato o rimosso (differenze reali)

- **Grafici:** `date_graphs.dart` e `month_amount_mondel.dart` sono stati sostituiti dai file elencati sopra.
- **Colori dei portafogli:** `wallet_color.dart` → `color_list.dart`.
- **Dialog delle categorie:** nell'APK c'è solo `add_income_category_widget.dart`, mentre `add_expense_category_widget copy.dart` non c'è più. Probabilmente i due dialog quasi identici sono stati unificati.
- **Categorie speciali (bug B4):** i testi `CREDITI`/`DEBITI` non compaiono più, nemmeno nel widget delle categorie che nell'app è usato; `CREDITO`/`DEBITO` invece ci sono. Il controllo che impedisce di eliminare le categorie speciali è quindi cambiato. **Da verificare nell'app** se è stato corretto (ora usa il singolare) o tolto: basta provare a eliminare la categoria CREDITO.
- Rimosso un `print` di debug da `transactions_generator.dart`.

### Assenti, ma senza prove di una modifica

Questi file e testi mancano nell'APK, ma sarebbero assenti anche compilando il repository, perché lì non sono raggiungibili:

- **Sezione Account** (`account_settings_screen`, `change_email_screen`, `change_password_screen`): già nel repository la voce "Account" in `settings_screen.dart` è commentata.
- **Export** (`loading_export_widget`): `exportOldData` non viene mai chiamata; il pulsante mostra "Funzionalità non ancora disponibile!", testo presente anche nell'APK.
- Codice morto: `*_local_storage.dart`, `local_storage_service.dart`, `prova.dart`, `user_provider.dart`, `category_graphs.dart`, `start_import.dart`, `credits_screen.dart`, `initial_categories.dart`. `colors.dart` contiene solo costanti, che il compilatore copia dove servono.

## Limiti e prossimi passi

- Le stringhe dicono **cosa c'è**, non **come funziona**: calcoli dei grafici, layout, colori esatti.
- Per vedere la logica si può usare **blutter** (decompilatore per Flutter AOT su arm64). Ricostruisce classi, metodi e chiamate con i nomi originali, in forma di pseudo-assembly. Non restituisce codice Dart ricompilabile.
- Per l'aspetto e il comportamento, la fonte più rapida è usare l'app: screenshot o registrazione dello schermo delle schermate dei grafici e del dettaglio categoria.

## Rieseguire l'analisi

Gli script sono in [tools/apk/](../tools/apk/), richiedono solo Python 3 e leggono l'APK senza estrarlo. Gli output vanno in `tools/apk/out/`, cartella ignorata da git.

```bash
# stringhe e file sorgente presenti nel binario
python -I tools/apk/apk_strings.py docs/smart-wallet.apk tools/apk/out

# confronto con il codice del repository (file, testi assenti, frasi nuove)
python -I tools/apk/compare_texts.py docs/smart-wallet.apk frontend/mobile/lib > tools/apk/out/compare.txt

# cercare parole specifiche con il loro contesto
python -I tools/apk/apk_context.py docs/smart-wallet.apk "Hai speso" CREDITO supabase.co

# identità dell'app dal manifest (aapt2 dall'SDK Android)
"$LOCALAPPDATA/Android/Sdk/build-tools/37.0.0/aapt2.exe" dump badging docs/smart-wallet.apk
```

## Appendice: file sorgente presenti nell'APK (65)

★ = non presente nel repository

```
common/services/db.dart
common/utils/color_list.dart                              ★
common/utils/utils.dart
common/widgets/add_wallet_widget.dart
common/widgets/category_icon.dart
common/widgets/category_widget.dart
common/widgets/custom_snack_bar.dart
common/widgets/loading_import_widget.dart
common/widgets/my_button.dart
common/widgets/my_text_field.dart
common/widgets/transaction_card.dart
common/widgets/transaction_detail_screen.dart
common/widgets/wallet_card.dart
common/widgets/wallet_edit_widget.dart
main.dart
model/category_model.dart
model/transaction_model.dart
model/user_model.dart
model/wallet_model.dart
screens//auth/login_screen.dart                           ★ (refuso nell'import)
screens/auth/forgot_password_screen.dart
screens/auth/login_screen.dart
screens/auth/reset_password_screen.dart
screens/auth/signup_password_screen.dart
screens/auth/signup_personal_data_screen.dart
screens/auth/signup_screen.dart
screens/auth/widgets/auth_gate.dart
screens/graphs/category_transactions_screen.dart          ★
screens/graphs/components/amount_model.dart               ★
screens/graphs/components/categories_amount_list.dart     ★
screens/graphs/components/category_amount_card.dart       ★
screens/graphs/components/category_amount_model.dart      ★
screens/graphs/components/graphs.dart                     ★
screens/graphs/components/graphs_carousel.dart            ★
screens/graphs/components/month_amount_model.dart         ★
screens/graphs/components/week_amount_model.dart          ★
screens/graphs/components/year_amount_model.dart          ★
screens/graphs/graphs_screen.dart
screens/home/components/home_header.dart
screens/home/components/recent_credits_and_debts_screen.dart
screens/home/components/recent_transactions_screen.dart
screens/home/home_screen.dart
screens/home/wallet_section.dart
screens/main/components/bottom_bar_navigation.dart
screens/main/main_screen.dart
screens/settings/category/category_settings_screen.dart
screens/settings/category/components/add_income_category_widget.dart
screens/settings/category/expense_category_screen.dart
screens/settings/category/income_category_screen.dart
screens/settings/components/setting_widget.dart
screens/settings/general/general_settings_screen.dart
screens/settings/import_export/import_export_screen.dart
screens/settings/settings_screen.dart
screens/transactions/components/add_transaction_screen.dart
screens/transactions/components/date_scroll_transactions_widget.dart
screens/transactions/components/date_transaction_widget.dart
screens/transactions/components/scrollable_title.dart
screens/transactions/components/search_bar_widget.dart
screens/transactions/components/step_widget.dart
screens/transactions/components/transaction_edit_widget.dart
screens/transactions/components/transactions_generator.dart
screens/transactions/credit_transactions_screen.dart
screens/transactions/transactions_screen.dart
theme/theme_constants.dart
theme/theme_manager.dart
```
