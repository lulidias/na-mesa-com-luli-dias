-- Regra do Luli (07/12/2026): nunca mais de um e-mail por pessoa por dia.
-- Vale para todo e-mail que entra na fila (resumo, pauta, lembretes, avisos).
-- Exceção: aprovar-dispositivo, que a própria pessoa pediu para conseguir entrar.
create or replace function wlr_email_um_por_dia() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.tipo = 'aprovar-dispositivo' then return new; end if;
  if exists (
    select 1 from wlr_emails e
    where lower(e.para) = lower(new.para)
      and e.tipo <> 'aprovar-dispositivo'
      and e.status in ('pendente', 'enviado')
      and (e.criado_em at time zone 'America/Recife')::date = (now() at time zone 'America/Recife')::date
  ) then
    new.status := 'bloqueado';
    new.erro := 'Regra: no máximo 1 e-mail por pessoa por dia';
  end if;
  return new;
end $$;
drop trigger if exists wlr_email_um_por_dia on wlr_emails;
create trigger wlr_email_um_por_dia before insert on wlr_emails
  for each row execute function wlr_email_um_por_dia();
