-- Transazioni ricorrenti: una transazione che si ripete ogni mese, per un
-- numero di mesi oppure senza fine.
--
-- - recurring_transactions: una riga per ogni ricorrente. La n-esima
--   transazione cade il giorno start_date + n mesi (contando da 0): Postgres
--   porta il giorno all'ultimo del mese, quindi 31/01 -> 28/02 -> 31/03 senza
--   slittare. generated conta le transazioni già aggiunte; months NULL vuol
--   dire senza fine. "Interrompi" mette months = generated.
-- - transactions.recurring_id: la ricorrente da cui viene la transazione.
--   Eliminando la ricorrente le transazioni restano, scollegate.
-- - apply_recurring_transactions(): aggiunge le transazioni scadute fino a
--   oggi (ora italiana) e aggiorna bilancio e portafoglio come
--   insert_transaction_and_update_balance. La chiama ogni mattina pg_cron
--   (transazioni_ricorrenti_cron.sql), come postgres, che è il proprietario
--   delle tabelle e quindi salta le RLS: elabora tutti gli utenti. La chiama
--   anche l'app, all'apertura e dopo aver creato una ricorrente: lì le RLS
--   le fanno vedere solo le ricorrenti dell'utente.
--
-- Le tabelle e le RPC esistenti non cambiano: l'APK attuale vede le
-- transazioni generate come transazioni normali.
--
-- Da eseguire una volta nel SQL Editor di Supabase, prima di
-- transazioni_ricorrenti_cron.sql.

begin;

create table public.recurring_transactions (
  id bigint generated always as identity primary key,
  title text not null,
  amount numeric not null check (amount > 0),
  type public.type not null,
  -- Senza "on delete": una categoria usata da una ricorrente non si elimina.
  category_id bigint not null references public.categories (id),
  wallet_id bigint references public.wallets (id) on delete set null,
  start_date date not null,
  months integer check (months >= 0),
  generated integer not null default 0,
  user_id uuid not null default auth.uid(),
  created_at timestamp default now()
);

alter table public.transactions
  add column recurring_id bigint
  references public.recurring_transactions (id) on delete set null;

alter table public.recurring_transactions enable row level security;

create policy "Enable users to view their own data only" on public.recurring_transactions
  as permissive for select to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable insert for users based on user_id" on public.recurring_transactions
  as permissive for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable users to update their own data only" on public.recurring_transactions
  as permissive for update to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id))
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable delete for users based on user_id" on public.recurring_transactions
  as permissive for delete to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

-- Per .stream() dell'app.
alter publication supabase_realtime add table public.recurring_transactions;

create or replace function public.apply_recurring_transactions()
returns void
language plpgsql
set search_path to ''
as $function$
declare
  r public.recurring_transactions;
  v_today date := (now() at time zone 'Europe/Rome')::date;
  v_date timestamp;
  v_signed numeric;
begin
  -- skip locked: se il job e l'app la chiamano insieme, una ricorrente la
  -- elabora una sola delle due.
  for r in
    select * from public.recurring_transactions
    where (months is null or generated < months)
      and start_date + make_interval(months => generated) <= v_today
    for update skip locked
  loop
    v_signed := case when r.type = 'entrata' then r.amount else -r.amount end;

    -- Più giri se il job è saltato per qualche giorno.
    loop
      v_date := r.start_date + make_interval(months => r.generated);
      exit when v_date > v_today or (r.months is not null and r.generated >= r.months);

      insert into public.transactions (title, type, amount, category_id, date, user_id, recurring_id)
      values (r.title, r.type, r.amount, r.category_id, v_date, r.user_id, r.id);

      update public.users set total_balance = total_balance + v_signed where id = r.user_id;

      if r.wallet_id is not null then
        update public.wallets set amount = amount + v_signed where id = r.wallet_id;
        update public.users set total_wallet = total_wallet + v_signed where id = r.user_id;
      end if;

      r.generated := r.generated + 1;
    end loop;

    update public.recurring_transactions set generated = r.generated where id = r.id;
  end loop;
end;
$function$;

commit;
