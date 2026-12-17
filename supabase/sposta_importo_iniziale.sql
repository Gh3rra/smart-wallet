-- Trasforma una transazione "importo iniziale" in users.initial_amount.
--
-- Da usare dopo importo_iniziale.sql, una transazione alla volta. Il bilancio
-- (total_balance) non cambia: l'importo esce dalle transazioni ed entra
-- nell'importo iniziale. Un'uscita diventa un importo iniziale negativo.

-- 1. Elenco delle transazioni da trasformare: prendi l'id.
select t.id, u.name, u.surname, t.title, t.type, t.amount, t.date
from public.transactions t
join public.users u on u.id = t.user_id
where t.title ilike '%inizial%'
order by u.name, t.date;

-- 2. Metti l'id al posto di 0 ed esegui solo questa istruzione.
--    Elimina la transazione e aggiunge il suo importo all'importo iniziale
--    dello stesso utente, in un'unica operazione. Con un id che non esiste
--    non fa nulla.
with trasformata as (
  delete from public.transactions
  where id = 0
  returning user_id, case when type = 'entrata' then amount else -amount end as importo
)
update public.users u
set initial_amount = u.initial_amount + trasformata.importo
from trasformata
where u.id = trasformata.user_id;
