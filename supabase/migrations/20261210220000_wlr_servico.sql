-- Apresentação do serviço (Luli, 10/12/2026): uma tela por vinho, na ordem em que é servido,
-- passada pelo controle remoto. Passo próprio, separado do da premiação.
create table if not exists wlr_servico (id int primary key default 1 check (id = 1), passo int not null default 0, atualizado timestamptz default now());
insert into wlr_servico (id, passo) values (1, 0) on conflict do nothing;
alter table wlr_servico enable row level security;

create or replace function wlr_servico_get(p_token text) returns int
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  return (select passo from wlr_servico where id = 1);
end $$;

create or replace function wlr_servico_set(p_token text, p_passo int) returns int
language plpgsql security definer set search_path = public as $$
begin
  perform wlr_admin_check(p_token);
  update wlr_servico set passo = greatest(0, p_passo), atualizado = now() where id = 1;
  return p_passo;
end $$;
grant execute on function wlr_servico_get(text), wlr_servico_set(text, int) to anon, authenticated;
