-- Correzione del bug B9 (docs/STATO_FUNZIONALITA.md).
--
-- Con un id inesistente (riga già eliminata, doppio tap, altro dispositivo)
-- la select non trovava nulla, i conti si facevano con NULL e
-- users.total_balance o users.total_wallet diventavano NULL.
--
-- Ora:
-- - eliminare una riga che non c'è più non fa nulla (lo scopo è già raggiunto);
-- - modificarla restituisce un errore.
-- Il resto del comportamento non cambia.
--
-- Da eseguire una volta nel SQL Editor di Supabase.

begin;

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

commit;
