-- Correzione del bug B10 (docs/STATO_FUNZIONALITA.md): icona della categoria
-- REGALI.
--
-- handle_new_user() creava REGALI con il codepoint 984587 (0xf060b), che in
-- MaterialIcons è gif_box_outlined: l'app mostra un riquadro con scritto "GIF".
-- Ora usa card_giftcard (0xe13e = 57662).
--
-- 1. Corregge le categorie REGALI già create, solo se hanno ancora l'icona
--    sbagliata.
-- 2. Ridefinisce handle_new_user(): cambia solo l'icona di REGALI.
--
-- Da eseguire una volta nel SQL Editor di Supabase.

begin;

update public.categories
set icon = 57662
where name = 'REGALI' and type = 'entrata' and icon = 984587;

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

commit;
