-- Luli, 10/12/2026: cada confrade dá uma nota inteira de 80 a 100 a cada vinho.
-- O ranking é a MÉDIA das notas; empate → safra mais antiga; depois mais notas; depois o nome.
create table if not exists wlr_notas (
  participante_id uuid not null references wlr_participantes(id) on delete cascade,
  garrafa_id uuid not null references wlr_garrafas(id) on delete cascade,
  nota int not null check (nota between 80 and 100),
  dado_em timestamptz not null default now(),
  primary key (participante_id, garrafa_id));
alter table wlr_notas enable row level security;
delete from wlr_votos;

create or replace function wlr_dar_nota(p_participante uuid, p_garrafa uuid, p_nota int) returns void
language plpgsql security definer set search_path = public as $$
declare v_g wlr_garrafas; v_fecha timestamptz;
begin
  select urna_fecha_em into v_fecha from wlr_config where id = 1;
  if not (select votacao_aberta from wlr_config where id = 1) then raise exception 'A votação não está aberta'; end if;
  if v_fecha is not null and now() > v_fecha then raise exception 'A votação já encerrou'; end if;
  if not exists (select 1 from wlr_participantes where id = p_participante and confirmado) then raise exception 'Participante não encontrado'; end if;
  select * into v_g from wlr_garrafas where id = p_garrafa;
  if v_g is null or wlr_situacao(v_g) <> 'aprovado' then raise exception 'Garrafa não encontrada'; end if;
  if p_nota is null then delete from wlr_notas where participante_id = p_participante and garrafa_id = p_garrafa; return; end if;
  if p_nota < 80 or p_nota > 100 then raise exception 'A nota vai de 80 a 100'; end if;
  insert into wlr_notas (participante_id, garrafa_id, nota) values (p_participante, p_garrafa, p_nota)
  on conflict (participante_id, garrafa_id) do update set nota = excluded.nota, dado_em = now();
end $$;

create or replace function wlr_minhas_notas(p_participante uuid) returns table(garrafa_id uuid, nota int)
language sql security definer set search_path = public as $$
  select garrafa_id, nota from wlr_notas where participante_id = p_participante;
$$;

drop function if exists wlr_resultados();
drop function if exists wlr_admin_resultados(text);
drop function if exists wlr__resultados();
-- votos = quantas notas o vinho recebeu; media = média das notas
create function wlr__resultados()
returns table(categoria_id uuid, categoria text, garrafa_id uuid, vinho text, safra text, tipo text, formato text, membros text[], votos bigint, media numeric)
language sql security definer set search_path = public as $$
  select (select id from wlr_categorias order by ordem limit 1), 'Melhor Vinho'::text, g.id, g.vinho, g.safra, g.tipo, g.formato,
         coalesce((select array_agg(p.nome order by p.nome) from wlr_garrafa_membros m
                   join wlr_participantes p on p.id = m.participante_id where m.garrafa_id = g.id), '{}'),
         count(*)::bigint, round(avg(n.nota), 2)
  from wlr_notas n join wlr_garrafas g on g.id = n.garrafa_id
  group by g.id
  order by avg(n.nota) desc,
           (case when g.safra ~ '\d{4}' then substring(g.safra from '\d{4}')::int
                 when g.safra ~ '\d{2}' then 2000 + substring(g.safra from '\d{2}')::int end) asc nulls last,
           count(*) desc, g.vinho;
$$;
create function wlr_resultados()
returns table(categoria_id uuid, categoria text, garrafa_id uuid, vinho text, safra text, tipo text, formato text, membros text[], votos bigint, media numeric)
language plpgsql security definer set search_path = public as $$
begin
  if not (select resultados_publicos from wlr_config where id = 1) then raise exception 'Os resultados ainda não foram divulgados'; end if;
  return query select * from wlr__resultados();
end $$;
create function wlr_admin_resultados(p_token text)
returns table(categoria_id uuid, categoria text, garrafa_id uuid, vinho text, safra text, tipo text, formato text, membros text[], votos bigint, media numeric)
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  return query select * from wlr__resultados();
end $$;

create or replace function wlr_admin_votantes(p_token text) returns bigint
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  return (select count(distinct participante_id) from wlr_notas);
end $$;
create or replace function wlr_admin_quem_votou(p_token text) returns table(nome text)
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  return query select distinct p.nome from wlr_notas v join wlr_participantes p on p.id = v.participante_id order by p.nome;
end $$;
create or replace function wlr_admin_remove(p_token text, p_participante uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  delete from wlr_garrafa_membros where participante_id = p_participante;
  delete from wlr_votos where participante_id = p_participante;
  delete from wlr_notas where participante_id = p_participante;
  update wlr_participantes set confirmado = false, confirmado_em = null, whatsapp = null, pago = false,
    pago_em = null, comprovante_url = null where id = p_participante;
  delete from wlr_garrafas g where g.sigla is null
    and not exists (select 1 from wlr_garrafa_membros m where m.garrafa_id = g.id);
end $$;

revoke all on function wlr__resultados() from public, anon, authenticated;
grant execute on function wlr_dar_nota(uuid, uuid, int), wlr_minhas_notas(uuid), wlr_resultados(), wlr_admin_resultados(text) to anon, authenticated;
