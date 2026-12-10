-- Luli, 10/12/2026: cada confrade vota em 3 vinhos — 1º (3 pontos), 2º (2) e 3º (1).
-- As "categorias" passam a ser as três posições do voto; o pódio do Melhor Vinho sai pela soma dos pontos.
delete from wlr_votos;
delete from wlr_categorias;
insert into wlr_categorias (nome, tipo_filtro, ordem) values ('1º lugar', null, 1), ('2º lugar', null, 2), ('3º lugar', null, 3);

create or replace function wlr_votar(p_participante uuid, p_categoria uuid, p_garrafa uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_g wlr_garrafas; v_fecha timestamptz;
begin
  select urna_fecha_em into v_fecha from wlr_config where id = 1;
  if not (select votacao_aberta from wlr_config where id = 1) then raise exception 'A votação não está aberta'; end if;
  if v_fecha is not null and now() > v_fecha then raise exception 'A votação já encerrou'; end if;
  if not exists (select 1 from wlr_participantes where id = p_participante and confirmado) then
    raise exception 'Participante não encontrado';
  end if;
  if not exists (select 1 from wlr_categorias where id = p_categoria) then raise exception 'Posição inválida'; end if;
  select * into v_g from wlr_garrafas where id = p_garrafa;
  if v_g is null or wlr_situacao(v_g) <> 'aprovado' then raise exception 'Garrafa não encontrada'; end if;
  if exists (select 1 from wlr_votos where participante_id = p_participante and garrafa_id = p_garrafa and categoria_id <> p_categoria) then
    raise exception 'Você já escolheu este vinho em outra posição';
  end if;
  insert into wlr_votos (categoria_id, participante_id, garrafa_id) values (p_categoria, p_participante, p_garrafa)
  on conflict (categoria_id, participante_id) do update set garrafa_id = excluded.garrafa_id, votado_em = now();
end $$;

-- Uma linha por vinho, categoria "Melhor Vinho"; a coluna votos traz os PONTOS (3/2/1).
create or replace function wlr__resultados()
returns table(categoria_id uuid, categoria text, garrafa_id uuid, vinho text, safra text, tipo text, formato text, membros text[], votos bigint)
language sql security definer set search_path = public as $$
  select (select id from wlr_categorias order by ordem limit 1), 'Melhor Vinho'::text, g.id, g.vinho, g.safra, g.tipo, g.formato,
         coalesce((select array_agg(p.nome order by p.nome) from wlr_garrafa_membros m
                   join wlr_participantes p on p.id = m.participante_id where m.garrafa_id = g.id), '{}'),
         sum(4 - c.ordem)::bigint
  from wlr_votos v
  join wlr_categorias c on c.id = v.categoria_id
  join wlr_garrafas g on g.id = v.garrafa_id
  group by g.id
  order by sum(4 - c.ordem) desc, count(*) filter (where c.ordem = 1) desc, g.vinho;
$$;
