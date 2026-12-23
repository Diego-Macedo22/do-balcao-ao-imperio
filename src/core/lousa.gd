class_name Lousa
extends RefCounted
## A lousa de amanhã: no fim do dia o jogador vê o que vem por aí (tempo, crítico, rival, quem prometeu
## voltar) e escolhe 1 de 3 jeitos de tocar o dia seguinte. O que muda o dia por fora (chuva, crítico) é
## sorteado e avisado; a correria e o prato do dia são escolha. Cartas em data/bairro.json ("lousa").
##
## Jogo.amanha = {dia, evento, placar, opcoes: [{id, receita?}], escolha}: sorteado no fechamento, vira
## Jogo.evento_dia na virada (Jogo.fechar_dia). A carta escolhida fica em Jogo.evento_dia["lousa"].


static func cfg() -> Dictionary:
	return Dados.bairro.get("lousa", {})


## A carta que vale hoje, com id e receita ({} = nenhuma).
static func carta() -> Dictionary:
	var e: Dictionary = Jogo.evento_dia.get("lousa", {})
	if e.is_empty():
		return {}
	var c: Dictionary = (cfg().get("cartas", {}) as Dictionary).get(str(e.get("id", "")), {}).duplicate()
	c.merge(e, true)
	return c


static func eh(id: String) -> bool:
	return str(Jogo.evento_dia.get("lousa", {}).get("id", "")) == id


static func mult_preco() -> float:
	return float(carta().get("preco", 1.0))


## Já dá pra escolher o dia `n` na lousa?
static func vale_no_dia(n: int) -> bool:
	return n >= int(cfg().get("dia", 2))


## Sorteia o dia seguinte (uma vez só: reabrir o fechamento não sorteia de novo).
static func preparar(rng: RandomNumberGenerator, receitas: Array) -> Dictionary:
	var n := Jogo.dia + 1
	if int(Jogo.amanha.get("dia", -1)) == n:
		return Jogo.amanha
	var notas: Array = Jogo.registro.get("notas", [])
	var media := 0.0
	for x in notas:
		media += float(x) / notas.size()
	var placar := DiaEspecial.placar_rival(media, notas.size())
	var de_hoje: Dictionary = Jogo.evento_dia
	DiaEspecial.sortear(n, rng, receitas)
	var ev: Dictionary = Jogo.evento_dia
	Jogo.evento_dia = de_hoje
	if vale_no_dia(n) and str(ev.get("tipo", "")) in ["rush", "festival"]:
		ev.erase("tipo")  # agora é o jogador quem chama a correria e o prato do dia
		ev.erase("receita")
	var b := Bairro.estado()
	if int(b.get("fiscal_dia", -1)) == n:
		ev["fiscal"] = 0.5  # o Cabo Nunes avisou
	if int(b.get("tregua", -1)) >= n and Jogo.rival.has("jogada"):
		Jogo.rival["jogada"] = "normal"
	var ops := sortear_cartas(rng, receitas) if vale_no_dia(n) else []
	Jogo.amanha = {"dia": n, "evento": ev, "placar": placar, "opcoes": ops, "escolha": maxi(ops.size() - 1, 0)}  # sem escolher = dia comum
	return Jogo.amanha


## Três cartas diferentes. O prato do dia já vem com a receita (nunca a mesma de hoje).
static func sortear_cartas(rng: RandomNumberGenerator, receitas: Array) -> Array:
	var cartas: Dictionary = cfg().get("cartas", {})
	var ids: Array = cartas.keys().filter(func(k): return float(cartas[k].get("peso", 1)) > 0.0)
	var saida: Array = []
	var pratos: Array = receitas.filter(func(r): return r != str(Jogo.evento_dia.get("lousa", {}).get("receita", "")))
	while saida.size() < 2 and not ids.is_empty():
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
		if qual == "prato":
			if pratos.is_empty():
				continue
			saida.append({"id": "prato", "receita": str(pratos[rng.randi() % pratos.size()])})
		else:
			saida.append({"id": qual})
	saida.append({"id": "normal"})  # sempre dá pra ter um dia comum
	return saida


static func escolher(i: int) -> void:
	Jogo.amanha["escolha"] = i


static func titulo(op: Dictionary) -> String:
	return str(cfg()["cartas"][op["id"]]["titulo"]).format({"receita": Dados.nome_receita(str(op.get("receita", "")))})


## O dia virou: o que foi sorteado e escolhido passa a valer. false = não tinha nada preparado.
static func virar(n: int) -> bool:
	var a: Dictionary = Jogo.amanha
	if int(a.get("dia", -1)) != n:
		Jogo.amanha = {}
		return false
	Jogo.evento_dia = a.get("evento", {})
	var ops: Array = a.get("opcoes", [])
	var i := int(a.get("escolha", 0))
	if i >= 0 and i < ops.size() and str(ops[i]["id"]) != "normal":
		Jogo.evento_dia["lousa"] = ops[i]
	if str(a.get("placar", "")) != "":
		Jogo.evento_dia["placar_rival"] = a["placar"]
		Jogo.evento_dia["placar_visto"] = true  # já apareceu nas contas do dia
	Jogo.amanha = {}
	return true


## Linhas do "o que vem por aí": tempo, crítico, rival e quem prometeu voltar. [{t, tipo}]
static func previsao() -> Array:
	var l: Array = []
	var a: Dictionary = Jogo.amanha
	var ev: Dictionary = a.get("evento", {})
	match str(ev.get("tipo", "")):
		"chuva": l.append({"t": Dados.t("previsao_chuva"), "tipo": "tempo"})
		"critico": l.append({"t": Dados.t("previsao_critico"), "tipo": "tempo"})
		_: l.append({"t": Dados.t("previsao_sol"), "tipo": "tempo"})
	if int(Bairro.estado().get("fiscal_dia", -1)) == int(a.get("dia", 0)):
		l.append({"t": Dados.t("previsao_fiscal"), "tipo": "tempo"})
	if ev.has("rival_abriu"):
		l.append({"t": Dados.t("previsao_rival_abre"), "tipo": "rival"})
	elif DiaEspecial.rival_aberto():
		l.append({"t": Dados.t("previsao_rival_" + DiaEspecial.jogada_rival()), "tipo": "rival"})
	for p in Bairro.previsao(int(a.get("dia", Jogo.dia + 1))):
		l.append({"t": str(p["t"]), "tipo": "gente", "id": str(p["id"])})
	return l
