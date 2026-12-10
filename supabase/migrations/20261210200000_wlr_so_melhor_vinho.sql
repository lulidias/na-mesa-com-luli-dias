-- Luli, 10/12/2026: a premiação é só "Melhor Vinho", com 1º, 2º e 3º lugar pelos votos.
-- Saem as categorias Tinto, Branco e Espumante (nenhum voto registrado nelas).
delete from wlr_votos where categoria_id in (select id from wlr_categorias where nome <> 'Melhor Vinho');
delete from wlr_categorias where nome <> 'Melhor Vinho';
update wlr_categorias set ordem = 1, tipo_filtro = null where nome = 'Melhor Vinho';
