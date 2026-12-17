# Backend Supabase (ricostruito dal codice)

Lo schema SQL, le policy RLS, i trigger e le funzioni RPC **non sono versionati** in questo repository. Questo documento li ricostruisce da come l'app li usa. Tipi e vincoli sono **dedotti**: vanno confermati sul progetto reale.

- Progetto: `vnedtoqwbeifzbwscpxn.supabase.co` (URL in [main.dart](../frontend/mobile/lib/main.dart) e in [supabase-client.js](../frontend/change-password/src/supabase-client.js))
- Il client usa solo la **anon key**: ogni accesso ai dati passa dalle policy RLS.

## Recuperare lo schema reale (da fare per primo)

Se il progetto Supabase esiste ancora, è la fonte più affidabile e probabilmente la più aggiornata: è possibile che anche l'app attuale lo usi. Dalla dashboard: *Settings → Database* per vedere se è attivo o in pausa. Poi:

```bash
# con la Supabase CLI (serve la password del database)
supabase link --project-ref vnedtoqwbeifzbwscpxn
supabase db dump --schema public  -f supabase/schema.sql
supabase db dump --schema public --data-only -f supabase/seed.sql   # facoltativo
```

Oppure, dal SQL Editor, per leggere le funzioni:

```sql
select p.proname, pg_get_functiondef(p.oid)
from pg_proc p
where p.pronamespace = 'public'::regnamespace;
```

Conviene salvare il risultato in `supabase/` nel repository.

## Tabelle

### `users`
Una riga per utente, con `id` uguale a `auth.users.id`.

| Colonna | Tipo dedotto | Uso |
|---|---|---|
| `id` | uuid, PK | `Db.userId` = `auth.currentSession.user.id` |
| `name`, `surname` | text | dai metadata della registrazione; modificabili con `update` |
| `total_balance` | numeric | bilancio da transazioni, mostrato in grande nella home |
| `total_wallet` | numeric | somma dei portafogli |
| `dark_theme` | boolean | preferenza del tema |
| `caps_lock` | boolean | "titoli in maiuscolo" |
| `created_at`, `updated_at` | timestamptz | |

Creata con ogni probabilità da un **trigger su `auth.users`** al momento della registrazione: l'app non la inserisce mai.

### `wallets`

| Colonna | Tipo dedotto | Uso |
|---|---|---|
| `id` | int/bigint, PK | |
| `name` | text | |
| `amount` | numeric | saldo del portafoglio |
| `color` | int/bigint | colore ARGB a 32 bit (`Color.toARGB32()`) |
| `order_index` | int | ordinamento nella home (non c'è UI per cambiarlo) |
| `created_at`, `updated_at` | timestamptz | |
| `user_id` | uuid | non letto dall'app; impostato lato server (RPC o default `auth.uid()`) |

### `categories`

| Colonna | Tipo dedotto | Uso |
|---|---|---|
| `id` | int/bigint, PK | |
| `name` | text | sempre MAIUSCOLO; nomi speciali: `ALTRO`, `CREDITO`, `DEBITO` |
| `type` | text | `'entrata'` oppure `'uscita'` |
| `icon` | int | codepoint di un'icona `MaterialIcons` |
| `created_at` | timestamptz | |
| `user_id` | uuid | non passato nell'`insert`, quindi ha un default `auth.uid()` oppure c'è un trigger |

C'è probabilmente un vincolo di unicità (nome, tipo, utente): la UI mostra "Esiste già una categoria con quel nome".

Categorie iniziali previste ([initial_categories.dart](../frontend/mobile/lib/common/utils/initial_categories.dart), create lato server):

- **Uscite:** ABBONAMENTI, ALTRO, CASA, CREDITO, DEBITO, SALUTE, SPORT, UNIVERSITÀ, USCITE, VEICOLI, VIAGGI
- **Entrate:** ALTRO, REGALI, STIPENDIO

Attenzione: nei dati dell'app attuale **DEBITO è di tipo entrata** (soldi ricevuti in prestito), mentre CREDITO è un'uscita (soldi prestati). Lo si vede negli screenshot dei grafici in [SPEC_GRAFICI.md](SPEC_GRAFICI.md). Va verificato come le crea il seeding lato server.

### `transactions`

| Colonna | Tipo dedotto | Uso |
|---|---|---|
| `id` | int/bigint, PK | |
| `title` | text | |
| `amount` | numeric | sempre **positivo**: il segno dipende da `type` |
| `date` | timestamptz | data scelta dall'utente |
| `category_id` | FK → `categories.id` | |
| `type` | text | `'entrata'` / `'uscita'` (copia del tipo della categoria) |
| `wallet_id` | FK → `wallets.id`, nullable | dedotto da `p_wallet_id`; **il modello Dart non lo legge** |
| `created_at`, `updated_at` | timestamptz | |
| `user_id` | uuid | passato esplicitamente solo nell'import |

## Funzioni RPC

| Funzione | Parametri | Effetto atteso |
|---|---|---|
| `check_user_exists` | `p_email text` → `boolean` | Usata in fase di registrazione per dire "Email già registrata". Deve essere `security definer` per poter leggere `auth.users`. |
| `insert_transaction_and_update_balance` | `p_title`, `p_type`, `p_amount`, `p_category_id`, `p_date` (ISO), `p_wallet_id` facoltativo | Inserisce la transazione e aggiorna `users.total_balance` e, se c'è il portafoglio, `wallets.amount` e `users.total_wallet`. |
| `edit_transaction_and_update_balance` | `p_id`, `p_title`, `p_amount`, `p_category_id`, `p_date` | Modifica e ricalcola la differenza sui saldi. Non permette di cambiare tipo né portafoglio. |
| `delete_transaction_and_update_balance` | `p_id` | Elimina e annulla l'effetto sui saldi. |
| `insert_wallet` | `p_name`, `p_amount`, `p_color` | Crea il portafoglio (con `order_index`) e aggiorna `total_wallet`. |
| `edit_wallet` | `p_id`, `p_name`, `p_amount`, `p_color` | Modifica e aggiorna `total_wallet`. |
| `delete_wallet` | `p_id` | Elimina e aggiorna `total_wallet`. Va verificato cosa succede alle transazioni collegate. |
| `insert_transactions_from_import` | `transactions jsonb` (array di `{title, amount, date, type, category_id, user_id}`) | Inserimento in blocco dall'Excel e aggiornamento del bilancio. |

## Auth

- **Email e password**: `signUp` con `data: {name, surname}`. Va verificato se la conferma via email è attiva: l'app porta subito alla `MainScreen` dopo la registrazione.
- **Google**: `google_sign_in` con due client ID OAuth (web/server e iOS, progetto Google `180600360464`), poi `signInWithIdToken(provider: google, idToken, accessToken)`. Nella dashboard il provider Google deve elencare quei client ID.
- **Recupero password**: `resetPasswordForEmail(email, redirectTo: https://lighthearted-fairy-53bf17.netlify.app/)`. Il template dell'email "Reset password" deve produrre un link con `?token_hash={{ .TokenHash }}`, perché la web app usa `verifyOtp({token_hash, type: "recovery"})`.
- **Cambio email**: l'app chiama `auth.admin.updateUserById`, che con la anon key **non può funzionare**. Andrebbe usato `auth.updateUser({email})`.

## Realtime

L'app usa `.stream(primaryKey: ['id'])` su `users`, `wallets`, `categories` e `transactions`. Queste tabelle devono stare nella publication `supabase_realtime`, e le policy RLS devono restringere le righe a `user_id = auth.uid()`: **gli stream non filtrano per utente**.

## Checklist RLS (da verificare sul progetto)

- [ ] RLS attivo su `users`, `wallets`, `categories` e `transactions`
- [ ] policy `select` / `insert` / `update` / `delete` con `auth.uid() = user_id` (per `users`: `auth.uid() = id`)
- [ ] le RPC `security definer` controllano `auth.uid()` al loro interno, senza fidarsi dei parametri (`insert_transactions_from_import` riceve `user_id` dal client)
- [ ] `check_user_exists` restituisce solo un booleano: anche così permette di sapere se un'email è registrata (user enumeration)
