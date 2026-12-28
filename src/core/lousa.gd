class_name Lousa
extends RefCounted
## A lousa de amanhã: depois das contas você vê o que vem por aí (tempo, crítico, rival, quem prometeu voltar) e escolhe 1 de 3
## jeitos de tocar o dia seguinte. Cartas em data/conversas.json ("lousa"), textos em cv_carta_*.
##
## Jogo.extra("lousa"): {amanha: {dia, semente, opcoes: [{id, receita?}], escolha}, hoje: {dia, id, receita?}}.
## A previsão não chuta: o dia seguinte já tem semente, e Jogo.fechar_dia sorteia com ela.


static func cfg() -> Dictionary:
	return Conversas.regra("lousa", {})


static func estado() -> Dictionary:
	return Jogo.extra("lousa")


## A carta que vale hoje, com as regras dela ({} = dia comum).
static func carta() -> Dictionary:
	var h: Dictionary = estado().get("hoje", {})
	if int(h.get("dia", -1)) != Jogo.dia or not Bairro.ligado():
		return {}
	var c: Dictionary = (cfg().get("cartas", {}) as Dictionary).get(str(h.get("id", "")), {}).duplicate()
	c.merge(h, true)
	return c


static func eh(id: String) -> bool:
	return str(carta().get("id", "")) == id


static func mult_preco() -> float:
	return float(carta().get("preco", 1.0))


## O prato do dia que você escreveu ("" = nenhum).
static func prato() -> String:
	return str(carta().get("receita", ""))


## Dá pra escolher o dia que vem?
static func vale() -> bool:
	return Bairro.ligado() and Jogo.dia + 1 >= int(cfg().get("dia", 3)) and not Escola.ainda_aprendendo()


## As opções de amanhã, sorteadas uma vez só: reabrir a tela não troca as cartas.
static func preparar(receitas: Array) -> Dictionary:
	var a: Dictionary = estado().get("amanha", {})
	if int(a.get("dia", -1)) == Jogo.dia + 1:
		return a
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var ops := sortear_cartas(rng, receitas)
	a = {"dia": Jogo.dia + 1, "semente": rng.randi() % 1000000, "opcoes": ops, "escolha": ops.size() - 1}  # sem escolher = dia comum
	estado()["amanha"] = a
	return a


## Duas cartas e o dia comum. O prato do dia já vem com a receita (nunca a de hoje).
static func sortear_cartas(rng: RandomNumberGenerator, receitas: Array) -> Array:
	var cartas: Dictionary = cfg().get("cartas", {})
	var ids: Array = cartas.keys().filter(func(k): return float(cartas[k].get("peso", 1)) > 0.0)
	var pratos: Array = receitas.filter(func(r): return r != prato())
	if pratos.is_empty():
		ids.erase("prato")
	var r: Array = []
	while r.size() < 2 and not ids.is_empty():
		var total := 0.0
		for k in ids:
			total += float(cartas[k]["peso"])
		var s := rng.randf() * total
		var qual: String = ids[-1]
		for k in ids:
			s -= float(cartas[k]["peso"])
			if s <= 0.0:
				qual = k
				break
		ids.erase(qual)
		r.append({"id": qual, "receita": str(pratos[rng.randi() % pratos.size()])} if qual == "prato" else {"id": qual})
	r.append({"id": "normal"})
	return r


static func escolher(i: int) -> void:
	estado()["amanha"]["escolha"] = i


static func texto(op: Dictionary, parte: String) -> String:
	return Dados.t("cv_carta_%s_%s" % [op["id"], parte], {"receita": Dados.nome_receita(str(op.get("receita", ""))) if op.has("receita") else ""})


## O dado do dia seguinte: o da previsão, se a lousa já olhou; senão o de sempre.
static func dado(rng: RandomNumberGenerator, dia: int) -> RandomNumberGenerator:
	var a: Dictionary = estado().get("amanha", {})
	if int(a.get("dia", -1)) != dia:
		return rng
	var d := RandomNumberGenerator.new()
	d.seed = int(a["semente"])
	return d


## O dia virou (Jogo.fechar_dia, já com a data nova): a escolha passa a valer.
static func virar() -> void:
	var a: Dictionary = estado().get("amanha", {})
	estado()["amanha"] = {}
	estado()["hoje"] = {}
	if int(a.get("dia", -1)) != Jogo.dia:
		return
	if str(Jogo.evento_dia.get("tipo", "")) in ["rush", "festival"]:  # agora é você quem chama a correria e o prato do dia
		Jogo.evento_dia.erase("tipo")
		Jogo.evento_dia.erase("receita")
	var ops: Array = a.get("opcoes", [])
	var i := int(a.get("escolha", 0))
	if i >= 0 and i < ops.size() and str(ops[i]["id"]) != "normal":
		var h: Dictionary = (ops[i] as Dictionary).duplicate()
		h["dia"] = Jogo.dia
		estado()["hoje"] = h


## O que o dia seguinte vai trazer, sem mexer em nada: joga o dado dele de mentira e devolve tudo pro lugar.
static func espiar(receitas: Array) -> Dictionary:
	var antes := [Jogo.evento_dia, Jogo.rival, Jogo.reputacao]
	Jogo.evento_dia = Jogo.evento_dia.duplicate(true)
	Jogo.rival = Jogo.rival.duplicate(true)
	var notas: Array = Jogo.registro.get("notas", [])
	var media := 0.0
	for x in notas:
		media += float(x) / notas.size()
	DiaEspecial.placar_rival(media, notas.size())
	Jogo.dia += 1
	DiaEspecial.sortear(Jogo.dia, dado(null, Jogo.dia), receitas)
	Jogo.dia -= 1
	var r := {"evento": Jogo.evento_dia, "jogada": DiaEspecial.jogada_rival()}
	Jogo.evento_dia = antes[0]
	Jogo.rival = antes[1]
	Jogo.reputacao = antes[2]
	return r


## Linhas do "o que vem por aí": [{t, ruim}].
static func previsao(receitas: Array) -> Array:
	var v := espiar(receitas)
	var ev: Dictionary = v["evento"]
	var tempo := str(ev.get("tipo", ""))
	var l := [{"t": Dados.t("cv_previsao_" + (tempo if tempo in ["chuva", "critico"] else "sol")), "ruim": false}]
	if Conversas.fiscal_avisado(Jogo.dia + 1):
		l.append({"t": Dados.t("cv_previsao_fiscal"), "ruim": true})
	if ev.has("rival_abriu"):
		l.append({"t": Dados.t("cv_previsao_rival"), "ruim": true})
	for t: String in Conversas.previsao(Jogo.dia + 1):
		l.append({"t": t, "ruim": false})
	return l
