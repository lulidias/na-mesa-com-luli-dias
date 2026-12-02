-- Urna da festa: o confrade CONFIRMADO entra só com o WhatsApp, sem e-mail nem código (Luli, 02/12/2026).
-- Só funciona com a votação aberta; o aparelho fica aprovado para o resto do site também.
create or replace function wlr_urna_entrar(p_whatsapp text, p_disp text, p_aparelho text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare p wlr_participantes;
begin
  if not (select votacao_aberta from wlr_config where id = 1) then raise exception 'A urna ainda não está aberta'; end if;
  if length(wlr_dig8(p_whatsapp)) < 8 then raise exception 'Digite o seu WhatsApp com DDD'; end if;
  p := wlr__membro_por_telefone(p_whatsapp);
  if p.id is null then raise exception 'Este WhatsApp não está na lista da Wine Lovers Recife. Fale com o organizador.'; end if;
  if not p.confirmado then raise exception 'O seu nome não está na lista da Magnum Fest. Fale com o organizador.'; end if;
  if length(coalesce(p_disp, '')) >= 20 then
    insert into wlr_dispositivos (participante_id, disp_hash, aparelho, aprovado, aprovado_em, ultimo_uso)
    values (p.id, wlr_hash(p_disp), left(coalesce(p_aparelho, 'urna'), 80), true, now(), now())
    on conflict (participante_id, disp_hash) do update set aprovado = true, aprovado_em = coalesce(wlr_dispositivos.aprovado_em, now()), ultimo_uso = now();
  end if;
  return jsonb_build_object('id', p.id, 'nome', p.nome);
end $$;
grant execute on function wlr_urna_entrar(text, text, text) to anon, authenticated;
