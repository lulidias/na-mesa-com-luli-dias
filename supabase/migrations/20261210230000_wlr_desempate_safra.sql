-- Luli, 10/12/2026: empate em pontos → ganha a safra mais antiga (MV19 conta como 2019).
-- Persistindo o empate: mais votos de 1º lugar; depois o nome.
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
  order by sum(4 - c.ordem) desc,
           (case when g.safra ~ '\d{4}' then substring(g.safra from '\d{4}')::int
                 when g.safra ~ '\d{2}' then 2000 + substring(g.safra from '\d{2}')::int end) asc nulls last,
           count(*) filter (where c.ordem = 1) desc, g.vinho;
$$;
