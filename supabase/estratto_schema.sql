-- Estratto dello schema Supabase (progetto vnedtoqwbeifzbwscpxn), letto dal
-- catalogo il 17/12/2026 con le query di docs/BACKEND_SUPABASE.md.
-- Contiene RLS, policy, trigger e funzioni come sono sul database.
-- NON è un dump completo: mancano tabelle, chiavi, vincoli e il tipo enum
-- public.type. Le colonne sono descritte in docs/BACKEND_SUPABASE.md.
-- L'export ha perso l'indentazione originale delle funzioni.
-- È un riferimento da leggere: non eseguirlo così com'è sul progetto.
--
-- Il 17/12/2026 delete_/edit_transaction_and_update_balance, edit_wallet e
-- delete_wallet sono state sostituite con supabase/correzione_b9.sql: qui
-- c'è il testo di quel file.
-- Lo stesso giorno handle_new_user è stata sostituita con
-- supabase/correzione_icona_regali.sql (icona di REGALI, B10): anche qui c'è
-- il testo di quel file.
-- Sempre il 17/12/2026 supabase/importo_iniziale.sql ha aggiunto la colonna
-- users.initial_amount e le funzioni align_initial_amount ed
-- edit_initial_amount, con il testo di quel file.
-- Ancora il 17/12/2026 supabase/transazioni_ricorrenti.sql ha aggiunto la
-- tabella recurring_transactions (colonne e chiavi sono in quel file e in
-- docs/BACKEND_SUPABASE.md), la colonna transactions.recurring_id, le policy
-- e la funzione apply_recurring_transactions, qui con il testo di quel file;
-- supabase/transazioni_ricorrenti_cron.sql ha pianificato il job pg_cron
-- (in fondo).

-- RLS

alter table public.categories enable row level security;
alter table public.recurring_transactions enable row level security;
alter table public.transactions enable row level security;
alter table public.users enable row level security;
alter table public.wallets enable row level security;

-- Policy (tutte PERMISSIVE, ruolo authenticated)

create policy "Enable delete for users based on user_id" on public.categories
  as permissive for delete to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable insert for users based on user_id" on public.categories
  as permissive for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable users to view their own data only" on public.categories
  as permissive for select to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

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

create policy "Enable delete for users based on user_id" on public.transactions
  as permissive for delete to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable insert for users based on user_id" on public.transactions
  as permissive for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable users to update their own data only" on public.transactions
  as permissive for update to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable users to view their own data only" on public.transactions
  as permissive for select to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable users to view their own data only" on public.users
  as permissive for select to authenticated
  using ((( SELECT auth.uid() AS uid) = id));

create policy "Users can insert their own profile." on public.users
  as permissive for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = id));

create policy "Users can update own profile." on public.users
  as permissive for update to authenticated
  using ((( SELECT auth.uid() AS uid) = id));

create policy "Enable delete for users based on user_id" on public.wallets
  as permissive for delete to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Enable users to view their own data only" on public.wallets
  as permissive for select to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

create policy "Users can insert their own wallets." on public.wallets
  as permissive for insert to authenticated
  with check ((( SELECT auth.uid() AS uid) = user_id));

create policy "Users can update own wallets." on public.wallets
  as permissive for update to authenticated
  using ((( SELECT auth.uid() AS uid) = user_id));

-- Trigger

CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user();
CREATE TRIGGER set_wallet_order_id BEFORE INSERT ON public.wallets FOR EACH ROW EXECUTE FUNCTION increment_wallet_order();

-- Funzioni

create or replace function public.align_initial_amount()
returns void
language plpgsql
set search_path to ''
as $function$
begin
  update public.users
  set initial_amount = initial_amount + (total_wallet - total_balance),
      total_balance = total_wallet
  where id = auth.uid();
end;
$function$;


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


CREATE OR REPLACE FUNCTION public.check_user_exists(p_email text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
begin
 return exists(select 1 from public.users where email = p_email);
end;
$function$;


create or replace function public.delete_transaction_and_update_balance(p_id bigint)
returns void
language plpgsql
as $function$
declare
  p_amount numeric;
  p_type public.type;
begin
  select amount, type
  into p_amount, p_type
  from transactions
  where id = p_id;

  if not found then
    return;
  end if;

  if p_type = 'entrata' then
    update users set total_balance = total_balance - p_amount where id = auth.uid();
  else
    update users set total_balance = total_balance + p_amount where id = auth.uid();
  end if;

  delete from transactions where id = p_id;
exception
  when others then
    raise exception 'Errore nella transazione o nell''aggiornamento del bilancio: %', sqlerrm;
end;
$function$;


create or replace function public.delete_wallet(p_id bigint)
returns void
language plpgsql
as $function$
declare
  p_amount numeric;
  p_order_index int;
begin
  select amount, order_index
  into p_amount, p_order_index
  from wallets
  where id = p_id;

  if not found then
    return;
  end if;

  update users set total_wallet = total_wallet - p_amount where id = auth.uid();

  delete from wallets where id = p_id;

  update wallets
  set order_index = order_index - 1
  where order_index > p_order_index;
exception
  when others then
    raise exception 'Errore nell''eliminazione del wallet o nell''aggiornamento del totale wallet: %', sqlerrm;
end;
$function$;


create or replace function public.edit_initial_amount(p_amount numeric)
returns void
language plpgsql
set search_path to ''
as $function$
begin
  -- Con NULL anche total_balance diventerebbe NULL (come in B9).
  if p_amount is null then
    raise exception 'Importo iniziale mancante';
  end if;

  update public.users
  set total_balance = total_balance + (p_amount - initial_amount),
      initial_amount = p_amount
  where id = auth.uid();
end;
$function$;


create or replace function public.edit_transaction_and_update_balance(
  p_id bigint,
  p_title text,
  p_amount numeric,
  p_category_id bigint,
  p_date timestamp without time zone
)
returns void
language plpgsql
as $function$
declare
  p_difference numeric;
  p_type public.type;
begin
  select amount, type
  into p_difference, p_type
  from transactions
  where id = p_id;

  if not found then
    raise exception 'Transazione % non trovata', p_id;
  end if;

  update transactions
  set title = p_title,
      amount = p_amount,
      category_id = p_category_id,
      date = p_date
  where id = p_id;

  p_difference = p_amount - p_difference;

  if p_type = 'entrata' then
    update users set total_balance = total_balance + p_difference where id = auth.uid();
  else
    update users set total_balance = total_balance - p_difference where id = auth.uid();
  end if;
exception
  when others then
    raise exception 'Errore nella modifica della transazione o nell''aggiornamento del totale balance: %', sqlerrm;
end;
$function$;


create or replace function public.edit_wallet(p_id bigint, p_name text, p_amount numeric, p_color bigint)
returns void
language plpgsql
as $function$
declare
  p_difference numeric;
begin
  select amount
  into p_difference
  from wallets
  where id = p_id;

  if not found then
    raise exception 'Portafoglio % non trovato', p_id;
  end if;

  p_difference = p_amount - p_difference;

  update wallets
  set name = p_name,
      amount = amount + p_difference,
      color = p_color
  where id = p_id;

  update users set total_wallet = total_wallet + p_difference where id = auth.uid();
exception
  when others then
    raise exception 'Errore nella aggiunta del wallet o nell''aggiornamento del totale wallet: %', sqlerrm;
end;
$function$;


create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  insert into public.users (id, email, name, surname)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name'),
    coalesce(new.raw_user_meta_data ->> 'surname', '')
  );

  raise log 'I''M INSERTING USER';

  insert into public.categories (name, type, icon, user_id)
  values
    ('ABBONAMENTI', 'uscita', 984763, new.id),
    ('ALTRO', 'uscita', 58500, new.id),
    ('CASA', 'uscita', 58136, new.id),
    ('CREDITO', 'uscita', 58474, new.id),
    ('SALUTE', 'uscita', 985004, new.id),
    ('SPORT', 'uscita', 58866, new.id),
    ('UNIVERSITÀ', 'uscita', 58713, new.id),
    ('USCITE', 'uscita', 58094, new.id),
    ('VEICOLI', 'uscita', 57815, new.id),
    ('VIAGGI', 'uscita', 58007, new.id),
    ('ALTRO', 'entrata', 58500, new.id),
    ('DEBITO', 'entrata', 58474, new.id),
    ('REGALI', 'entrata', 57662, new.id),
    ('STIPENDIO', 'entrata', 58638, new.id);

  insert into public.wallets (name, amount, color, order_index, user_id)
  values ('Contanti', 0, 4281099493, 0, new.id);

  return new;
end;
$function$;


CREATE OR REPLACE FUNCTION public.increment_wallet_order()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$BEGIN
If New.order_index IS NULL THEN
NEW.order_index := COALESCE(
 (
 select
 max(order_index) + 1
 from
 wallets
 where
 user_id = new.user_id
 ),
 0
);
END IF;

RETURN NEW;

END;$function$;


CREATE OR REPLACE FUNCTION public.insert_transaction_and_update_balance(p_title text, p_type type, p_amount numeric, p_category_id integer, p_date timestamp without time zone)
 RETURNS void
 LANGUAGE plpgsql
AS $function$begin
 -- Inserisce la nuova transazione
 insert into transactions (title, type, amount, category_id, date)
 values (p_title, p_type, p_amount, p_category_id, p_date);

 if p_type = 'entrata'
 then
 update users
 set
 total_balance = total_balance + p_amount
 where id = auth.uid();
 else
 update users
 set
 total_balance = total_balance - p_amount
 where id = auth.uid();
 end if;
 exception
 when others then
 -- In caso di errore, fai rollback
 raise exception 'Errore nella transazione o nell''aggiornamento del bilancio: %', sqlerrm;
end;$function$;


CREATE OR REPLACE FUNCTION public.insert_transaction_and_update_balance(p_title text, p_type type, p_amount numeric, p_category_id integer, p_date timestamp without time zone, p_wallet_id integer)
 RETURNS void
 LANGUAGE plpgsql
AS $function$begin
 -- Inserisce la nuova transazione
 insert into transactions (title, type, amount, category_id, date)
 values (p_title, p_type, p_amount, p_category_id, p_date);

 if p_type = 'entrata'
 then
 update users
 set
 total_balance = total_balance + p_amount,
 total_wallet = total_wallet + p_amount
 where id = auth.uid();

 update wallets
 set amount = amount +p_amount
 where id = p_wallet_id;
 else
 update users
 set
 total_balance = total_balance - p_amount,
 total_wallet = total_wallet - p_amount
 where id = auth.uid();

 update wallets
 set amount = amount -p_amount
 where id = p_wallet_id;
 end if;
 exception
 when others then
 -- In caso di errore, fai rollback
 raise exception 'Errore nella transazione o nell''aggiornamento del bilancio: %', sqlerrm;
end;$function$;


CREATE OR REPLACE FUNCTION public.insert_transactions_from_import(transactions jsonb[])
 RETURNS void
 LANGUAGE plpgsql
AS $function$declare transaction JSONB;
begin
foreach transaction in array transactions loop
insert into
 transactions (
 title,
 amount,
 type,
 category_id,
 date,
 user_id
 )
values
 (
 transaction ->> 'title',
 (transaction ->> 'amount')::numeric,
 (transaction ->> 'type')::public.type,
 (transaction ->> 'category_id')::int,
 (transaction ->> 'date')::timestamp,
 (transaction ->> 'user_id')::uuid
 );

if transaction ->> 'type' = 'entrata' then
update users
set
 total_balance = total_balance + (transaction ->> 'amount')::numeric
where
 id = auth.uid ();

else
update users
set
 total_balance = total_balance - (transaction ->> 'amount')::numeric
where
 id = auth.uid ();

end if;
end loop;

exception when others then
-- In caso di errore, fai rollback
raise exception 'Errore nella transazione o nell''aggiornamento del bilancio: %',
sqlerrm;

end;$function$;


CREATE OR REPLACE FUNCTION public.insert_wallet(p_name text, p_amount numeric, p_color bigint)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
 -- Inserisce la nuova transazione
 insert into wallets (name, amount, color)
 values (p_name, p_amount, p_color);

 update users
 set
 total_wallet = total_wallet + p_amount
 where id = auth.uid();
 exception
 when others then
 -- In caso di errore, fai rollback
 raise exception 'Errore nella aggiunta del wallet o nell''aggiornamento del totale wallet: %', sqlerrm;
end;
$function$;


CREATE OR REPLACE FUNCTION public.sync_wallet_from_offline(wallets jsonb[])
 RETURNS void
 LANGUAGE plpgsql
AS $function$
declare wallet JSONB;
begin
foreach wallet in array wallets loop
if wallet ->> 'to_create' = 1 then

insert into wallets(name,amount,color,user_id)
values(
 wallet ->> 'name',
 (wallet ->> 'amount')::numeric,
 (wallet ->> 'color')::int,
 (wallet ->> 'user_id')::uuid
 );

else if wallet ->> 'to_delete' = 1 then

delete from wallets where id = wallet ->> 'id';

else
update wallets
set
 name = wallet ->> 'name',
 amount = (wallet ->> 'amount')::numeric,
 color = (wallet ->> 'color')::int
where
 id = auth.uid ();

end if;
end if;
end loop;
exception when others then
-- In caso di errore, fai rollback
raise exception 'Errore nella sincronizzazione dei wallets: %',
sqlerrm;

end;
$function$;


-- Job pg_cron (supabase/transazioni_ricorrenti_cron.sql)

select cron.schedule(
  'transazioni-ricorrenti',
  '0 5 * * *',
  $$select public.apply_recurring_transactions()$$
);
