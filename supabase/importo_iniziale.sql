-- Importo iniziale: un importo che non è una transazione.
--
-- users.initial_amount è già compreso in users.total_balance, che resta il
-- bilancio totale:
--   total_balance = initial_amount + entrate - uscite
-- Così l'APK attuale, che non conosce la colonna, continua a mostrare lo
-- stesso bilancio, e le RPC delle transazioni non cambiano.
--
-- - edit_initial_amount(p_amount): cambia l'importo iniziale e sposta
--   total_balance della stessa differenza.
-- - align_initial_amount(): annulla la differenza tra bilancio e portafogli
--   spostandola sull'importo iniziale. Il calcolo si fa qui, con i valori
--   del momento, e non nell'app.
--
-- Da eseguire una volta nel SQL Editor di Supabase.

begin;

alter table public.users add column initial_amount numeric not null default 0;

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

commit;
