/* Ordem de serviço da Magnum Fest 2026 (sugestão do sommelier, PDF de 02/12/2026) — usada pela
   apresentação do serviço (servico.html) e pelo seu controle remoto (controle-servico.html).
   Para mudar a ordem, mexa só aqui: vinho + safra exatamente como estão na carta.
   Vinho da carta que não estiver nesta lista entra no fim, para nunca sumir da apresentação. */
var SERVICO_VOOS = [
  { voo: 'Champagne', vinhos: [['Cristal', '2012'], ['Henri Giraud Fût de Chêne Aÿ Grand Cru Brut', 'MV19'], ['Dom Pérignon', '2012'], ['Krug Vintage', '1998'], ['Cristal Rosé', '2014'], ['Dom Pérignon Rosé', '2000']] },
  { voo: 'Borgonha branco', vinhos: [['Meursault-Porusots 1er Cru Cuvée Jehan Humblot', '2015']] },
  { voo: 'Bordeaux', vinhos: [['Château Palmer', '1991'], ['Chateau Cos D’Estournel', '1991'], ['Château Canon', '2005']] },
  { voo: 'Rioja', vinhos: [['Viña Arana Gran Reserva', '2015'], ['Prado Enea Gran Reserva', '2009'], ['Gran Reserva 890', '2010']] },
  { voo: 'Itália', vinhos: [['Il Caberlot', '2008'], ['Brunello di Montalcino', '2015'], ['Barolo Cannubi', '2015']] },
  { voo: 'Douro e Rhône', vinhos: [['Tinta Roriz', '2016'], ['Vinha da Ponte', '2014'], ['Honore', '2015'], ['Hermitage Les Bessards', '2009']] },
  { voo: 'Napa', vinhos: [['Insignia', '2006'], ['Opus One', '2016']] },
  { voo: 'Porto', vinhos: [['Fonseca Vintage Port', '1994']] }
];
// devolve [{voo, nVoo, g}] na ordem de serviço
function servicoSequencia(carta) {
  var usados = {}, seq = [];
  function norm(s) { return String(s || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[’']/g, "'").trim(); }
  SERVICO_VOOS.forEach(function (v, iv) {
    v.vinhos.forEach(function (par) {
      var g = (carta || []).filter(function (x) { return !usados[x.id] && norm(x.vinho) === norm(par[0]) && String(x.safra || '') === par[1]; })[0];
      if (g) { usados[g.id] = true; seq.push({ voo: v.voo, nVoo: iv + 1, g: g }); }
    });
  });
  (carta || []).forEach(function (g) { if (!usados[g.id]) seq.push({ voo: 'Mais na mesa', nVoo: SERVICO_VOOS.length + 1, g: g }); });
  return seq;
}
