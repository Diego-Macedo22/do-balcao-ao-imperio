class_name Campeonato
extends RefCounted
## O campeonato dos times inventados: uma rodada por dia, sempre rolando. Quem ganha vende camisa; quem é campeão some da arara.
## É um só pra empresa toda (Jogo.imperio["liga"]) e sai do número do dia: no mesmo save o resultado nunca muda.
##   {temporada, rodada, dia, tabela: {time: {p, v, e, d, gp, gc, fase: ["V","D"...]}}, jogos: [[casa, gc, fora, gf]], campeao, festa}

const FESTA := 4  # dias de camisa do campeão voando
const RAMO := "esportes"


static func times(liga := "") -> Dictionary:
	var t: Dictionary = Dados.varejo.get(RAMO, {}).get("times", {})
	if liga == "":
		return t
	var r := {}
	for id in t:
		if str(t[id]["liga"]) == liga:
			r[id] = t[id]
	return r


static func time(id: String) -> Dictionary:
	return times().get(id, {})


static func estado() -> Dictionary:
	var e: Dictionary = Imperio.estado()
	if not e.has("liga"):
		e["liga"] = _nova(1, "")
	return e["liga"]


static func _nova(temporada: int, campeao: String) -> Dictionary:
	var tab := {}
	for id in times("br"):
		tab[id] = {"p": 0, "v": 0, "e": 0, "d": 0, "gp": 0, "gc": 0, "fase": []}
	return {"temporada": temporada, "rodada": 0, "dia": Jogo.dia, "tabela": tab, "jogos": [], "campeao": campeao, "festa": FESTA if campeao != "" else 0}


static func total_rodadas() -> int:
	return maxi(times("br").size() - 1, 1)


## Joga as rodadas que faltam até hoje. Devolve true se teve jogo novo.
static func atualizar() -> bool:
	var e := estado()
	var jogou := false
	while int(e["dia"]) < Jogo.dia:
		e["dia"] = int(e["dia"]) + 1
		_rodada(e)
		e = estado()
		jogou = true
	return jogou


static func _rodada(e: Dictionary) -> void:
	if int(e["rodada"]) >= total_rodadas():  # acabou ontem: começa a temporada nova
		var nova := _nova(int(e["temporada"]) + 1, str(classificacao()[0]))
		nova["dia"] = e["dia"]
		nova["festa"] = int(e.get("festa", 0))
		Imperio.estado()["liga"] = nova
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("liga%d" % int(e["dia"]))
	var ids: Array = times("br").keys()
	var n := ids.size()
	var r := int(e["rodada"])
	var jogos: Array = []
	for i in n / 2:  # todos contra todos: um fica parado e o resto roda
		var a: String = ids[0] if i == 0 else ids[1 + (r + i - 1) % (n - 1)]
		var b: String = ids[1 + (r + n - 2 - i) % (n - 1)]
		if (r + i) % 2 == 1:
			var troca := a
			a = b
			b = troca
		var dif := float(times()[a]["forca"]) - float(times()[b]["forca"]) + 0.5
		var ga := _gols(1.25 + dif * 0.22, rng)
		var gb := _gols(1.25 - dif * 0.22, rng)
		jogos.append([a, ga, b, gb])
		_anotar(e["tabela"][a], ga, gb)
		_anotar(e["tabela"][b], gb, ga)
	e["jogos"] = jogos
	e["rodada"] = r + 1
	e["festa"] = maxi(int(e.get("festa", 0)) - 1, 0)
	if int(e["rodada"]) >= total_rodadas():
		e["campeao"] = classificacao()[0]
		e["festa"] = FESTA


static func _gols(media: float, rng: RandomNumberGenerator) -> int:
	var limite := exp(-maxf(media, 0.2))
	var p := 1.0
	var k := 0
	while k < 7:
		p *= rng.randf()
		if p <= limite:
			break
		k += 1
	return k


static func _anotar(t: Dictionary, fez: int, levou: int) -> void:
	t["gp"] = int(t["gp"]) + fez
	t["gc"] = int(t["gc"]) + levou
	var res := "V" if fez > levou else ("E" if fez == levou else "D")
	t[{"V": "v", "E": "e", "D": "d"}[res]] = int(t[{"V": "v", "E": "e", "D": "d"}[res]]) + 1
	t["p"] = int(t["p"]) + {"V": 3, "E": 1, "D": 0}[res]
	(t["fase"] as Array).append(res)
	t["fase"] = (t["fase"] as Array).slice(-5)


static func classificacao() -> Array:
	var tab: Dictionary = estado()["tabela"]
	var ids := tab.keys()
	ids.sort_custom(func(a, b):
		var x: Dictionary = tab[a]
		var y: Dictionary = tab[b]
		if int(x["p"]) != int(y["p"]):
			return int(x["p"]) > int(y["p"])
		if int(x["v"]) != int(y["v"]):
			return int(x["v"]) > int(y["v"])
		return int(x["gp"]) - int(x["gc"]) > int(y["gp"]) - int(y["gc"]))
	return ids


## Quanto a fase do time mexe com a procura pela camisa: 0,6 (só perde) a 3 (acabou de ser campeão).
static func febre(id: String) -> float:
	var e := estado()
	var t: Dictionary = e["tabela"].get(id, {})
	var f := 1.0
	var saldo := 0
	for r in t.get("fase", []):
		saldo += 1 if r == "V" else (-1 if r == "D" else 0)
	f += 0.14 * saldo if saldo > 0 else 0.07 * saldo
	if str(e.get("campeao", "")) == id and int(e.get("festa", 0)) > 0:
		f = maxf(f, 1.4) * 2.0
	return clampf(f, 0.6, 3.0)


## Torcida grande aparece mais, e time em boa fase bota a camisa pra passear.
static func sortear_torcedor(rng: RandomNumberGenerator) -> String:
	var pesos := {}
	for id in times():
		if Jogo.nivel_aqui() >= Progressao.nivel_pedido("times_" + Jogo.ramo, id, int(times()[id]["nivel"]), Progressao.antes_no_ramo(Jogo.ramo)):
			pesos[id] = float(times()[id]["torcida"]) * febre(id)
	return "" if pesos.is_empty() else Fregues._sorte(pesos, rng)
