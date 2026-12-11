-- Telão do serviço: quantos confrades já deram nota a cada vinho (só a contagem, nunca a nota).
create or replace function wlr_notas_por_vinho(p_token text) returns table(garrafa_id uuid, notas bigint, votantes bigint)
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  return query
    select n.garrafa_id, count(*)::bigint, (select count(distinct participante_id) from wlr_notas)::bigint
    from wlr_notas n group by n.garrafa_id;
end $$;
grant execute on function wlr_notas_por_vinho(text) to anon, authenticated;
