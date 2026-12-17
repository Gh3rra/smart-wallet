-- Job giornaliero delle transazioni ricorrenti (pg_cron).
--
-- Da eseguire nel SQL Editor di Supabase dopo transazioni_ricorrenti.sql e
-- dopo aver attivato Cron (dashboard: Integrations -> Cron; la riga
-- "create extension" qui sotto fa la stessa cosa e, se è già attivo, non fa
-- niente).
--
-- Gli orari di pg_cron sono in UTC: alle 05:00 UTC in Italia sono le 06:00
-- (le 07:00 con l'ora legale), prima della notifica che l'app programma per
-- le 9:00. Rieseguire il file aggiorna il job con lo stesso nome.

create extension if not exists pg_cron with schema pg_catalog;

select cron.schedule(
  'transazioni-ricorrenti',
  '0 5 * * *',
  $$select public.apply_recurring_transactions()$$
);

-- Controlli:
--   select jobid, jobname, schedule, command, active from cron.job;
--   select status, return_message, start_time from cron.job_run_details
--   order by start_time desc limit 5;
