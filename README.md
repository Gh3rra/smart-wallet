# Smart Wallet

App mobile (Flutter, pensata per Android) per gestire le finanze personali a mano: l'utente registra ogni entrata e uscita, la collega a una categoria e, se vuole, a un portafoglio, e consulta saldi e grafici.

> **Storia del repository.** Il codice è partito da una versione precedente dell'app che era in uso (gennaio 2025). Il sorgente di quella versione è andato perso: ne resta solo l'APK 1.0.0. Da dicembre 2026 le funzionalità mancanti si reimplementano qui, e gli APK si compilano da questo repository a partire dalla 1.1.0. Vedi [docs/STATO_FUNZIONALITA.md](docs/STATO_FUNZIONALITA.md) per sapere cosa funziona.

## Contenuto del repository

| Cartella | Cosa contiene |
|---|---|
| [frontend/mobile/](frontend/mobile/) | L'app Flutter (package Dart `mobile`, applicationId `com.smartwallet.mobile`) |
| [frontend/change-password/](frontend/change-password/) | Mini web app React (Create React App) per reimpostare la password dal link ricevuto via email |
| [docs/](docs/) | Documentazione: architettura, struttura, backend, stato delle funzionalità, analisi dell'APK |
| [tools/apk/](tools/apk/) | Script Python per confrontare l'APK dell'app attuale con questo codice |
| [tools/app/](tools/app/), [.claude/agents/](.claude/agents/) | Prove dell'app avviata sull'emulatore con un subagente di Claude Code ([docs/COLLAUDO.md](docs/COLLAUDO.md)) |

Il backend è **Supabase** (Postgres, Auth, Realtime, funzioni RPC). Le policy, i trigger e le funzioni, copiati dal progetto, sono in [supabase/estratto_schema.sql](supabase/estratto_schema.sql); tabelle, RLS e RPC sono descritte in [docs/BACKEND_SUPABASE.md](docs/BACKEND_SUPABASE.md). Il database si modifica dal progetto Supabase, non da qui.

## Funzionalità

- Login e registrazione con email e password oppure con Google; reset password via email
- Home con bilancio totale, importo iniziale e pulsante "Annulla differenza", portafogli, ultime 3 transazioni, ultimi crediti e debiti
- Inserimento di entrate e uscite con un **form a step**: Tipo → Importo → Titolo → Data → Categoria → Portafoglio → Riepilogo
- Transazioni ricorrenti ogni mese, per N mesi o senza fine, con notifica
- Elenco transazioni raggruppato per giorno, con barra dei mesi e ricerca; dettaglio, modifica ed eliminazione
- Portafogli: creazione (nome, importo, colore), modifica, eliminazione
- Categorie di entrata e di uscita: creazione con icona, eliminazione
- Grafici: spese o entrate per mese (gruppi di 7 giorni) e per anno, swipe tra i periodi, tap su una barra per filtrare, importi per categoria e dettaglio della categoria ordinabile per data o importo
- Impostazioni: tema scuro, titoli in maiuscolo, importo iniziale, elenco delle ricorrenti, import da Excel (.xlsx)

## Stack

- Flutter, SDK Dart `^3.5.4` (verificato con Flutter 3.47.6 / Dart 3.13.5)
- `supabase_flutter` per auth, dati e realtime
- `provider` per il tema
- `fl_chart` e `carousel_slider`: non più usati dai nuovi grafici, che sono disegnati a mano
- `excel`, `file_picker`, `open_file` per l'import
- `google_sign_in` per l'accesso con Google
- Le dipendenze Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`) e `sqflite` sono **residui** di versioni precedenti: vedi [docs/ARCHITETTURA.md](docs/ARCHITETTURA.md).

## Avvio rapido

```bash
cd frontend/mobile
flutter pub get
flutter analyze        # oggi: 0 errori, 3 warning, 16 info
flutter run            # con un dispositivo o emulatore Android collegato
```

Su Windows, `flutter pub get` chiede di attivare la **Modalità sviluppatore** (serve per i symlink dei plugin) prima di poter compilare.

Web app di reset password:

```bash
cd frontend/change-password
npm install
npm start
```

## Documentazione

- [docs/ARCHITETTURA.md](docs/ARCHITETTURA.md): livelli, flussi (auth, dati, inserimento transazione), tema, navigazione
- [docs/STRUTTURA.md](docs/STRUTTURA.md): mappa di cartelle e file con il ruolo di ciascuno
- [docs/BACKEND_SUPABASE.md](docs/BACKEND_SUPABASE.md): tabelle, colonne e RPC ricavate dal codice
- [docs/STATO_FUNZIONALITA.md](docs/STATO_FUNZIONALITA.md): cosa funziona, cosa no, bug noti, problemi di sicurezza
- [docs/ANALISI_APK.md](docs/ANALISI_APK.md): cosa aveva in più l'APK originale rispetto allo snapshot di partenza, e come è stato verificato
- [docs/SPEC_GRAFICI.md](docs/SPEC_GRAFICI.md): specifica dei nuovi grafici (spese/entrate, mese/anno, dettaglio categoria)
- [docs/COLLAUDO.md](docs/COLLAUDO.md): prove dell'app avviata con l'agente collaudo-app, account e dati di prova
- [CLAUDE.md](CLAUDE.md): istruzioni per lavorare sul repository con Claude Code, compresa la regola sul codice: **semplice e con poca complessità** (sezione "Codice semplice")
