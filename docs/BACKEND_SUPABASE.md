# Backend Supabase

Il 17/12/2026 lo schema è stato **verificato sul progetto**, leggendo il catalogo con le query in fondo a questo documento.
- Policy, trigger e funzioni sono in [supabase/estratto_schema.sql](../supabase/estratto_schema.sql), con lo stesso testo che hanno sul database. Fanno eccezione le quattro funzioni corrette per B9, che hanno il testo di [correzione_b9.sql](../supabase/correzione_b9.sql), `handle_new_user`, che ha quello di [correzione_icona_regali.sql](../supabase/correzione_icona_regali.sql), le due funzioni dell'importo iniziale, che hanno quello di [importo_iniziale.sql](../supabase/importo_iniziale.sql), e le transazioni ricorrenti (tabella, policy, funzione e job), che hanno quello di [transazioni_ricorrenti.sql](../supabase/transazioni_ricorrenti.sql) e [transazioni_ricorrenti_cron.sql](../supabase/transazioni_ricorrenti_cron.sql).
- Le colonne sono descritte qui sotto.
- Le transazioni ricorrenti sono state aggiunte il 17/12/2026 con [transazioni_ricorrenti.sql](../supabase/transazioni_ricorrenti.sql) e [transazioni_ricorrenti_cron.sql](../supabase/transazioni_ricorrenti_cron.sql), provati prima su PGlite. Dopo l'esecuzione, tabella e colonna nuove rispondono all'API REST.
- **Non sono stati letti:** chiavi primarie ed esterne, vincoli di unicità, la definizione dell'enum `public.type` (dall'uso: `entrata`, `uscita`), i permessi delle funzioni e le impostazioni di Auth che l'API pubblica non mostra (vedi "Auth" più sotto).

Altre informazioni di base:
- Progetto: `vnedtoqwbeifzbwscpxn.supabase.co` (URL in [main.dart](../frontend/mobile/lib/main.dart) e in [supabase-client.js](../frontend/change-password/src/supabase-client.js)).
- Il client usa solo la **anon key**, quindi ogni accesso ai dati passa dalle policy RLS.
- Le modifiche al database si fanno su Supabase, non da questo repository. Ognuna va salvata come file SQL in `supabase/` (per esempio `correzione_b9.sql`); dopo che è stata eseguita, va aggiornato `estratto_schema.sql`.

## Tabelle

Le date sono tutte `timestamp without time zone`. `user_id` ha come default `auth.uid()`, quindi l'app non lo passa quasi mai.

### `users`

| Colonna | Tipo | Note |
|---|---|---|
| `id` | uuid, not null | uguale a `auth.users.id` |
| `email` | varchar | copiata da `auth.users` alla registrazione; la legge `check_user_exists` |
| `name` | text, not null | dai metadata della registrazione (`name` o `full_name`) |
| `surname` | text | |
| `total_balance` | numeric, default 0 | bilancio totale, mostrato in grande nella home: importo iniziale + entrate − uscite |
| `total_wallet` | numeric, default 0 | somma dei portafogli |
| `initial_amount` | numeric, not null, default 0 | importo iniziale: non è una transazione ed è già compreso in `total_balance`. Aggiunta il 17/12/2026 con [importo_iniziale.sql](../supabase/importo_iniziale.sql) |
| `dark_theme`, `caps_lock` | boolean, default false | preferenze |
| `created_at`, `updated_at` | timestamp, default now() | |

### `wallets`

| Colonna | Tipo | Note |
|---|---|---|
| `id` | bigint, not null | |
| `name` | text, not null | |
| `amount` | numeric, not null | saldo del portafoglio |
| `color` | bigint, not null | colore ARGB a 32 bit |
| `order_index` | integer | se manca lo calcola il trigger `set_wallet_order_id` (massimo dell'utente + 1) |
| `user_id` | uuid, default auth.uid() | |
| `created_at`, `updated_at` | timestamp, default now() | |

### `categories`

| Colonna | Tipo | Note |
|---|---|---|
| `id` | bigint, not null | |
| `name` | text, not null | sempre MAIUSCOLO |
| `type` | `public.type`, not null | `entrata` / `uscita` |
| `icon` | integer, not null | codepoint di un'icona `MaterialIcons` |
| `user_id` | uuid, default auth.uid() | |
| `created_at` | timestamp, default now() | |

### `transactions`

| Colonna | Tipo | Note |
|---|---|---|
| `id` | bigint, not null | |
| `title` | text, not null | |
| `amount` | numeric, not null | sempre **positivo**: il segno dipende da `type` |
| `type` | `public.type`, not null | copia del tipo della categoria |
| `category_id` | bigint | |
| `date` | timestamp, not null | data scelta dall'utente, senza fuso orario |
| `user_id` | uuid, default auth.uid() | |
| `created_at`, `updated_at` | timestamp, default now() | |
| `recurring_id` | bigint, `references recurring_transactions(id) on delete set null` | la ricorrente da cui viene la transazione; NULL se è stata inserita a mano o se la ricorrente è stata eliminata |

**Non c'è una colonna `wallet_id`:** la transazione non ricorda il portafoglio da cui è uscita. È una scelta voluta, perché il portafoglio si può eliminare prima della transazione. L'effetto e la proposta per gestirlo sono in B8 di [STATO_FUNZIONALITA.md](STATO_FUNZIONALITA.md).

### `recurring_transactions`

Una transazione che si ripete ogni mese. La crea l'app (icona Ripeti nello step Data del form) con un insert diretto, perché da sola non tocca i saldi; le transazioni le aggiunge `apply_recurring_transactions`.

| Colonna | Tipo | Note |
|---|---|---|
| `id` | bigint identity, primary key | |
| `title`, `amount`, `type`, `category_id` | come in `transactions` | `amount` con `check > 0`; `category_id` not null, `references categories(id)`: una categoria usata da una ricorrente non si può eliminare |
| `wallet_id` | bigint, `references wallets(id) on delete set null` | portafoglio da aggiornare; se viene eliminato, la ricorrente continua senza |
| `start_date` | date, not null | data della prima transazione |
| `months` | integer, `check >= 0` | numero di mesi; NULL = senza fine. "Interrompi" mette `months = generated` |
| `generated` | integer, not null, default 0 | transazioni già aggiunte |
| `user_id` | uuid, not null, default auth.uid() | |
| `created_at` | timestamp, default now() | |

La transazione numero n (contando da 0) cade il giorno `start_date + n mesi`. Postgres porta il giorno all'ultimo del mese, senza slittare: 31/01 → 28/02 → 31/03. `addMonths` in [recurring_model.dart](../frontend/mobile/lib/model/recurring_model.dart) fa lo stesso calcolo, per le notifiche e per l'elenco.

## Registrazione

Alla creazione di un utente in `auth.users`, il trigger `on_auth_user_created` esegue `handle_new_user()` (`security definer`, `search_path` vuoto). La funzione crea:
- la riga in `users`, con email, nome e cognome presi dai metadata;
- 14 categorie:
  - **uscite:** ABBONAMENTI, ALTRO, CASA, CREDITO, SALUTE, SPORT, UNIVERSITÀ, USCITE, VEICOLI, VIAGGI;
  - **entrate:** ALTRO, DEBITO, REGALI, STIPENDIO;
- il portafoglio "Contanti", con importo 0.

Quindi **DEBITO è un'entrata** (soldi ricevuti in prestito) e **CREDITO un'uscita** (soldi prestati). [initial_categories.dart](../frontend/mobile/lib/common/utils/initial_categories.dart) è superato, perché mette DEBITO tra le uscite, e non è usato: `db.dart` lo importa e basta.

REGALI riceve l'icona `card_giftcard` (57662) dal 17/12/2026 ([correzione_icona_regali.sql](../supabase/correzione_icona_regali.sql)). Prima riceveva 984587, che in MaterialIcons è l'icona "GIF" (B10).

## RLS e policy

RLS attiva su tutte le tabelle (non forzata: il proprietario delle tabelle e il service role la saltano, come di norma). Tutte le policy sono `permissive`, valgono per il ruolo `authenticated` e hanno la condizione `auth.uid() = user_id` (per `users`: `auth.uid() = id`).

| Tabella | select | insert | update | delete |
|---|---|---|---|---|
| `users` | ✅ | ✅ | ✅ | — |
| `wallets` | ✅ | ✅ | ✅ | ✅ |
| `categories` | ✅ | ✅ | — | ✅ |
| `transactions` | ✅ | ✅ | ✅ | ✅ |
| `recurring_transactions` | ✅ | ✅ | ✅ | ✅ |

Cosa ne segue:
- **Gli utenti sono isolati**, in lettura e in scrittura, anche negli stream che non filtrano per utente. Il ruolo `anon` non vede nulla.
- **Le RPC rispettano le RLS.** Tranne le tre `security definer` (sotto), girano con i permessi di chi le chiama: con l'id di un altro utente non trovano nulla, e l'import non può scrivere con lo `user_id` di un altro, perché la policy di insert lo blocca.
- **"I saldi solo tramite RPC" è una convenzione, non un vincolo.** Le policy di update permettono a un utente di cambiare a mano i propri `total_balance`, `total_wallet` e `wallets.amount`. Riguarda solo i suoi dati, quindi non è un problema di sicurezza.
- **Le categorie non si possono modificare**, perché manca la policy di update. L'app infatti non lo fa.

## Funzioni

Tutte le RPC intercettano gli errori e li rilanciano con un messaggio in italiano: in caso di errore l'intera chiamata viene annullata.

| Funzione | Parametri | Cosa fa |
|---|---|---|
| `check_user_exists` | `p_email text` → boolean | `security definer`: dice se in `users` c'è quell'email. Usata in registrazione. Permette di sapere chi è registrato (S6). |
| `insert_transaction_and_update_balance` | `p_title`, `p_type`, `p_amount`, `p_category_id` (integer), `p_date` | Inserisce la transazione e aggiorna `total_balance`. |
| `insert_transaction_and_update_balance` | come sopra + `p_wallet_id` (integer) | Come sopra; in più aggiorna `wallets.amount` e `total_wallet`. Il portafoglio non viene salvato nella transazione (B8). |
| `edit_transaction_and_update_balance` | `p_id`, `p_title`, `p_amount`, `p_category_id`, `p_date` | Aggiorna la transazione e applica la differenza a `total_balance`, ma non al portafoglio (B8). Il tipo non si può cambiare. |
| `delete_transaction_and_update_balance` | `p_id` | Annulla l'effetto su `total_balance` ed elimina la transazione. Il portafoglio non viene toccato (B8). |
| `insert_wallet` | `p_name`, `p_amount`, `p_color` | Crea il portafoglio (l'`order_index` lo assegna il trigger) e aggiunge l'importo a `total_wallet`. |
| `edit_wallet` | `p_id`, `p_name`, `p_amount`, `p_color` | Aggiorna il portafoglio e applica la differenza a `total_wallet`. |
| `delete_wallet` | `p_id` | Toglie l'importo da `total_wallet`, elimina il portafoglio e scala l'`order_index` dei successivi. Non ci sono transazioni collegate da aggiornare. |
| `insert_transactions_from_import` | `transactions jsonb[]` con `{title, amount, type, category_id, date, user_id}` | Per ogni elemento: inserisce la transazione e aggiorna `total_balance`. Nessun portafoglio. Il cast a `timestamp` ignora il fuso orario della data. |
| `edit_initial_amount` | `p_amount` (numeric) | Cambia `initial_amount` e sposta `total_balance` della stessa differenza. Con NULL dà errore. |
| `align_initial_amount` | — | Annulla la differenza tra bilancio e portafogli: `initial_amount` += `total_wallet` − `total_balance`, poi `total_balance` = `total_wallet`. Il calcolo si fa sul database, con i valori del momento. |
| `apply_recurring_transactions` | — | Per ogni ricorrente scaduta aggiunge le transazioni fino a oggi (ora italiana), anche più di una se il job è saltato, con `recurring_id`. Aggiorna `total_balance` e, se c'è il portafoglio, `wallets.amount` e `total_wallet`, come `insert_transaction_and_update_balance`. È `security invoker`: chiamata dall'app vede solo le ricorrenti dell'utente (RLS), chiamata da pg_cron come `postgres`, proprietario delle tabelle, le elabora tutte. `for update skip locked` evita i doppioni se job e app la chiamano insieme. |

Dal 17/12/2026 ([correzione_b9.sql](../supabase/correzione_b9.sql)), `delete_transaction_and_update_balance` e `delete_wallet` con un id inesistente non fanno nulla, mentre `edit_transaction_and_update_balance` e `edit_wallet` restituiscono un errore. Prima i totali diventavano NULL (B9).

Altre funzioni:
- **`handle_new_user()`:** trigger della registrazione (sopra).
- **`increment_wallet_order()`:** trigger `before insert` su `wallets`. È `security definer` senza `search_path` fisso, cosa che l'advisor di Supabase segnala; non ha bisogno di `security definer`.
- **`sync_wallet_from_offline(wallets jsonb[])`:** non la usa nessuno, è un residuo della vecchia sincronizzazione offline. È anche rotta: confronta `id` (bigint) con `auth.uid()` (uuid) e del testo con dei numeri, quindi fallirebbe al primo uso. Si può eliminare.

## Realtime

Tutte le tabelle sono nella publication `supabase_realtime`, come richiedono gli stream dell'app (`.stream(primaryKey: ['id'])`): le quattro originali e, dal 17/12/2026, `recurring_transactions`.

## Job pianificati (pg_cron)

[transazioni_ricorrenti_cron.sql](../supabase/transazioni_ricorrenti_cron.sql) attiva l'estensione Cron (si può fare anche dalla dashboard: Integrations → Cron) e pianifica il job `transazioni-ricorrenti`, che ogni giorno alle 05:00 UTC (le 06:00 in Italia, le 07:00 con l'ora legale) esegue `select public.apply_recurring_transactions()`. Il job gira come `postgres`, quindi salta le RLS e lavora per tutti gli utenti.

L'app chiama la stessa funzione all'apertura (nel caso il job sia saltato) e dopo aver creato una ricorrente. Le notifiche invece non passano dal database: le programma il telefono per le 9:00 (vedi [ARCHITETTURA.md](ARCHITETTURA.md)).

Per controllare il job:

```sql
select jobid, jobname, schedule, command, active from cron.job;
select status, return_message, start_time from cron.job_run_details
order by start_time desc limit 5;
```

Eseguire a mano `select public.apply_recurring_transactions();` nel SQL Editor fa esattamente quello che fa il job.

## Auth (ricostruita dal codice)

Le impostazioni pubbliche di Auth si leggono con la anon key, senza accedere alla dashboard:

```bash
curl -H "apikey: <anon key>" https://vnedtoqwbeifzbwscpxn.supabase.co/auth/v1/settings
```

Il 18/12/2026 rispondevano `mailer_autoconfirm: true` (conferma dell'email disattivata), `disable_signup: false` e i provider `email` e `google` attivi.

- **Email e password**: `signUp` con `data: {name, surname}`. La conferma dell'email è disattivata, quindi `signUp` restituisce subito la sessione e l'app porta alla `MainScreen`. Se `signUp` fallisce, la pagina della password resta aperta con un messaggio. Se un giorno si attivasse la conferma, dopo `signUp` la sessione mancherebbe: la registrazione andrebbe cambiata per rimandare al login.
- **Google**: `google_sign_in` con due client ID OAuth (web/server e iOS, progetto Google `180600360464`), poi `signInWithIdToken(provider: google, idToken, accessToken)`. Nella dashboard il provider Google deve elencare quei client ID.
- **Recupero password**: `resetPasswordForEmail(email, redirectTo: https://lighthearted-fairy-53bf17.netlify.app/)`. Il template dell'email "Reset password" deve produrre un link con `?token_hash={{ .TokenHash }}`, perché la web app usa `verifyOtp({token_hash, type: "recovery"})`.
- **Cambio email**: l'app chiama `auth.admin.updateUserById`, che con la anon key **non può funzionare**. Andrebbe usato `auth.updateUser({email})`.

## Query per rileggere lo schema

Da eseguire una alla volta nel SQL Editor. Leggono solo il catalogo e nessuna riga delle tabelle.

```sql
-- 1. RLS attive
select c.relname as tabella, c.relrowsecurity as rls_attiva, c.relforcerowsecurity as rls_forzata
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r' order by 1;

-- 2. Policy
select tablename, policyname, permissive, roles, cmd, qual, with_check
from pg_policies where schemaname = 'public' order by tablename, policyname;

-- 3. Colonne
select table_name, column_name, data_type, is_nullable, column_default
from information_schema.columns where table_schema = 'public'
order by table_name, ordinal_position;

-- 4. Funzioni (una sola cella con tutto il testo)
select string_agg(pg_get_functiondef(p.oid), E'\n\n' order by p.proname) as funzioni
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.prokind = 'f';

-- 5. Trigger (anche su auth.users)
select n.nspname || '.' || c.relname as tabella, t.tgname as trigger, pg_get_triggerdef(t.oid) as definizione
from pg_trigger t join pg_class c on c.oid = t.tgrelid join pg_namespace n on n.oid = c.relnamespace
where not t.tgisinternal and n.nspname in ('public', 'auth') order by 1, 2;

-- 6. Realtime
select schemaname, tablename from pg_publication_tables
where pubname = 'supabase_realtime' order by 2;
```

Per completare lo schema mancano chiavi, vincoli ed enum. Si possono ottenere con la Supabase CLI (`supabase db dump --schema public`), che però richiede la password del database.
