-- 06/12/2026 — Pesquisa de satisfação da 1ª Confra das Confras
-- (mesmo espírito da pesquisa do Black Sigs: anônima de verdade — sem nome,
--  sem IP e sem hora exata, só o dia — notas 1–5 e campos abertos).

create table if not exists confras_pesquisa_perguntas (
  id uuid primary key default gen_random_uuid(),
  ordem int not null,
  bloco text not null,
  chave text not null unique,
  rotulo text not null,
  ajuda text,
  tipo text not null default 'nota' check (tipo in ('nota','texto')),
  legenda_min text,
  legenda_max text,
  ativa boolean not null default true
);

create table if not exists confras_pesquisa_respostas (
  id uuid primary key default gen_random_uuid(),
  criado_dia date not null default current_date,
  notas jsonb not null default '{}'::jsonb,
  textos jsonb not null default '{}'::jsonb
);

alter table confras_config add column if not exists pesquisa_aberta boolean not null default false;
update confras_config set pesquisa_aberta = true where id = 1;

create or replace view confras_pesquisa_perguntas_publica as
  select ordem, bloco, chave, rotulo, ajuda, tipo, legenda_min, legenda_max
  from confras_pesquisa_perguntas where ativa;

drop view if exists confras_config_publica;
create view confras_config_publica as
  select chave_pix, nome_pix, valor_rateio, rsvp_aberto, votacao_aberta,
         resultados_publicos, premio1, premio2, premio3, meta_confrades,
         edicao_atual, video_url, urna_fecha, pesquisa_aberta
  from confras_config;

grant select on confras_pesquisa_perguntas_publica to anon, authenticated;
grant select on confras_config_publica to anon, authenticated;

create or replace function public.confras_pesquisa_responder(p_notas jsonb default '{}'::jsonb, p_texto jsonb default '{}'::jsonb)
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  if not (select pesquisa_aberta from confras_config where id = 1) then
    raise exception 'A pesquisa está encerrada.';
  end if;
  if coalesce(p_notas, '{}'::jsonb) = '{}'::jsonb and coalesce(p_texto, '{}'::jsonb) = '{}'::jsonb then
    raise exception 'Responda ao menos uma pergunta.';
  end if;
  insert into confras_pesquisa_respostas (notas, textos)
  values (coalesce(p_notas, '{}'::jsonb), coalesce(p_texto, '{}'::jsonb));
end $$;

create or replace function public.confras_pesquisa_abrir(p_token text, p_aberta boolean)
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  perform confras_admin_check(p_token);
  update confras_config set pesquisa_aberta = p_aberta where id = 1;
end $$;

create or replace function public.confras_pesquisa_resumo(p_token text)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare v jsonb;
begin
  perform confras_admin_check(p_token);
  select jsonb_build_object(
    'total', (select count(*) from confras_pesquisa_respostas),
    'aberta', (select pesquisa_aberta from confras_config where id = 1),
    'notas', coalesce((select jsonb_agg(x order by (x->>'ordem')) from (
        select jsonb_build_object(
          'ordem', lpad(q.ordem::text, 3, '0'),
          'bloco', q.bloco,
          'rotulo', q.rotulo,
          'n', (select count(*) from confras_pesquisa_respostas r where r.notas ? q.chave),
          'media', (select round(avg((r.notas->>q.chave)::numeric), 1) from confras_pesquisa_respostas r where r.notas ? q.chave),
          'dist', (select jsonb_object_agg(n.v, coalesce(c.qtd, 0))
                   from (values ('1'),('2'),('3'),('4'),('5')) n(v)
                   left join lateral (select count(*) qtd from confras_pesquisa_respostas r where r.notas->>q.chave = n.v) c on true)
        ) as x
        from confras_pesquisa_perguntas q where q.tipo = 'nota' and q.ativa
      ) t), '[]'::jsonb),
    'texto', coalesce((select jsonb_agg(x order by (x->>'ordem')) from (
        select jsonb_build_object(
          'ordem', lpad(q.ordem::text, 3, '0'),
          'rotulo', q.rotulo,
          'itens', coalesce((select jsonb_agg(r.textos->>q.chave order by r.criado_dia)
                             from confras_pesquisa_respostas r
                             where coalesce(trim(r.textos->>q.chave), '') <> ''), '[]'::jsonb)
        ) as x
        from confras_pesquisa_perguntas q where q.tipo = 'texto' and q.ativa
      ) t), '[]'::jsonb)
  ) into v;
  return v;
end $$;

-- perguntas da 1ª edição
delete from confras_pesquisa_perguntas;
insert into confras_pesquisa_perguntas (ordem, bloco, chave, rotulo, ajuda, tipo, legenda_min, legenda_max) values
 (10,  'A festa',    'geral',      'Nota geral da 1ª Confra das Confras', null, 'nota', 'fraca', 'inesquecível'),
 (20,  'A festa',    'local',      'O local — PSG Academy', null, 'nota', 'fraco', 'ótimo'),
 (30,  'A festa',    'churrasco',  'O churrasco e a comida', null, 'nota', 'fraco', 'ótimo'),
 (40,  'A festa',    'servico',    'O serviço dos sommeliers', 'Ângelo e Givanildo abrindo, decantando e servindo as garrafas.', 'nota', 'fraco', 'ótimo'),
 (45,  'A festa',    'musica',     'A música', null, 'nota', 'fraca', 'ótima'),
 (50,  'Os vinhos',  'carta',      'A carta — variedade e nível das garrafas', null, 'nota', 'fraca', 'ótima'),
 (60,  'Os vinhos',  'mesa_unica', 'A mesa única, com todas as garrafas abertas', 'O sistema de circular com a taça e provar o que quiser.', 'nota', 'fraco', 'ótimo'),
 (70,  'A votação',  'votacao',    'Votar pelo celular', 'Apontar a câmera no QR e escolher os campeões.', 'nota', 'difícil', 'fácil'),
 (80,  'A votação',  'telao',      'Os telões e a revelação dos campeões', null, 'nota', 'fracos', 'ótimos'),
 (82,  'Antes da festa', 'comunicacao', 'A comunicação até o dia', 'Convite, avisos e e-mails: você ficou sabendo de tudo na hora certa?', 'nota', 'confusa', 'clara'),
 (84,  'Antes da festa', 'site',        'O site', 'Se cadastrar, registrar a garrafa e acompanhar tudo pelo painel.', 'nota', 'difícil', 'fácil'),
 (90,  '2027',       'volta2027',  'O quanto é provável você vir em 2027?', 'Sexta, 26 de novembro de 2027, de novo na PSG Academy.', 'nota', 'não venho', 'com certeza'),
 (100, 'Nas suas palavras', 'ponto_alto', 'Qual foi o ponto alto?', null, 'texto', null, null),
 (110, 'Nas suas palavras', 'melhorar',   'O que faltou ou pode melhorar?', null, 'texto', null, null),
 (120, 'Nas suas palavras', 'livre',      'Fica à vontade — recado para a organização', null, 'texto', null, null);
