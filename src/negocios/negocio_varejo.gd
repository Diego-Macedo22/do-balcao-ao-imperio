class_name NegocioVarejo
extends Negocio
## Loja de prateleira: artigos esportivos hoje; roupas, brinquedos, pet e o que vier usam o mesmo motor com outros dados.
## A equipe toca a loja de verdade: vendedor atende, caixa cobra, repositor enche a prateleira, estoquista guarda a caixa.


func eh_varejo() -> bool:
	return true


func criar_loja() -> Loja:
	return LojaVarejo.new()


func cargos_do_salao() -> Array:
	return ["vendedor", "especialista", "caixa"]


## Especialista também vende; supervisor cobre o caixa.
func cobre(cargo: String, funcao: String) -> bool:
	return cargo == funcao or (cargo == "vendedor" and funcao == "especialista") or (cargo == "caixa" and funcao == "supervisor")


## Vaga de emprego vem do que a loja tem: salão, caixas, móveis de exposição, estantes e gente pra supervisionar.
func limite_cargo(cargo: String, layout: Dictionary) -> int:
	var lote: Dictionary = layout.get("lote", {"x": [-4.5, 4.5], "z": [-4, 7]})
	var area := (float(lote["x"][1]) - float(lote["x"][0])) * (float(lote["z"][1]) - float(lote["z"][0]))
	var n := {"caixa": 0, "expo": 0, "guarda": 0}
	for e in layout.get("pecas", []):
		var p := Dados.peca(str(e.get("id", "")))
		if str(p.get("papel", "")) == "caixa" and str(p.get("script", "")) != "caixa_expresso":
			n["caixa"] += 1
		if p.has("expo"):
			n["expo"] += 1
		if p.has("guarda"):
			n["guarda"] += 1
		if float((e.get("pos", [0, 0, 0]) as Array)[1]) > 2.5 and p.has("expo"):
			n["cima"] = true
	if n.has("cima"):
		area *= 1.6
	match cargo:
		"vendedor": return clampi(floori(area / 45.0), 2, 8)
		"especialista": return clampi(floori(area / 70.0), 1, 4)
		"caixa": return maxi(int(n["caixa"]), 1)  # um por caixa montado; de manhã e de tarde podem ser pessoas diferentes
		"repositor": return clampi(1 + int(n["expo"]) / 7, 1, 6)
		"estoquista": return clampi(1 + int(n["guarda"]) / 3, 1, 4)
		"zelador": return clampi(roundi(area / 110.0), 1, 3)
		"supervisor": return clampi(floori(area / 130.0), 1, 2)
	return 1


func equipe_minima(por_cargo: int) -> Dictionary:
	return {"vendedor": por_cargo, "caixa": 1, "repositor": 1, "zelador": 1} if por_cargo < 2 else \
		{"vendedor": por_cargo, "caixa": 1, "repositor": 1, "zelador": 1, "estoquista": 1}


func custo_vendido() -> float:
	return float(Mercadoria.hoje()["cmv"])


## No varejo o lucro desconta o custo do que saiu, não o que entrou no estoque: comprar mercadoria não é prejuízo.
func lucro(r: Dictionary) -> float:
	return float(r["vendas"]) - float(r.get("cmv", 0.0)) - float(r["salarios"]) - float(r["fixo"]) - float(r.get("conserto", 0.0)) - float(r.get("recrutou", 0.0))


## A loja nova abre com a primeira compra feita: a grade básica dos setores do começo, já arrumada nos móveis.
func estado_inicial(p: Dictionary) -> Dictionary:
	return {"mercadoria": {"verba_inicial": float(p.get("estoque", (Dados.varejo.get(ramo, {}).get("inicial", {}) as Dictionary).get("verba", 1500)))}}


## Primeira vez que a unidade abre (com os campos dela no Jogo): transforma a verba inicial em mercadoria nas prateleiras.
func preparar_unidade() -> void:
	var verba := float(Mercadoria.estado().get("verba_inicial", 0.0))
	if verba <= 0.0:
		return
	Jogo.mercadoria.erase("verba_inicial")
	for passo in 3:  # em voltas: primeiro um pouco de tudo, depois reforça
		var caixa := Jogo.dinheiro
		Jogo.dinheiro = verba
		var s := Fornecedores.sugestao(2.0 + passo, verba, 0.75)
		for forn: String in s:
			for k: String in s[forn]:
				Mercadoria.por(k, int(s[forn][k]))
			verba -= Fornecedores.subtotal(forn, s[forn])
		Jogo.dinheiro = caixa
		if s.is_empty() or verba < 60.0:
			break
	Mercadoria.organizar()
	Mercadoria.repor_tudo()


func servir_dia(ctx: Dictionary) -> void:
	var u: Dictionary = ctx["u"]
	var r: Dictionary = ctx["r"]
	var rng: RandomNumberGenerator = ctx["rng"]
	var g: Dictionary = ctx["gerente"]
	preparar_unidade()
	Campeonato.atualizar()
	var de := func(cargo: Array): return Jogo.funcionarios.filter(func(f): return cargo.has(str(f["funcao"])))
	var vende: Array = de.call(["vendedor", "especialista"])
	var no_caixa: Array = de.call(["caixa", "supervisor"])
	var repoe: Array = de.call(["repositor"])
	var guarda: Array = de.call(["estoquista"])
	# --- de manhã: chega o pedido, alguém guarda, alguém arruma
	Fornecedores.chegar()
	var braco := Imperio._capacidade(guarda + repoe, Mercadoria.num("guarda_base", 20), Mercadoria.num("guarda_por_nota", 0.7)) + (12.0 if not g.is_empty() else 0.0)
	var presas := 0
	for cx: Dictionary in (Mercadoria.estado()["caixas"] as Array).duplicate():
		if braco <= 0.0:
			presas += 1
			continue
		braco -= Mercadoria.volume(cx["itens"])
		Fornecedores.guardar(str(cx["id"]))
	if presas > 0:
		Imperio._fato(r, "rel_caixas_paradas", "ruim", {"n": presas})
	var efic := Imperio.eficiencia_do_dia(ctx)
	if not g.is_empty() or not repoe.is_empty():
		Mercadoria.organizar(true)
	var passos := (Imperio._capacidade(repoe, Mercadoria.num("repoe_base", 14), Mercadoria.num("repoe_por_nota", 0.5)) + (10.0 if not g.is_empty() else 0.0)) * efic
	passos -= Mercadoria.repor_tudo(int(passos))
	# --- quem vem e quanta gente a equipe dá conta
	var demanda := Imperio.demanda_do_dia(ctx) * Mercadoria.num("demanda", 0.65) * Fregues.movimento()
	var atende := (Imperio._capacidade(vende, Mercadoria.num("atende_base", 7), Mercadoria.num("atende_por_nota", 0.2)) + (5.0 if not g.is_empty() else 0.0)) * efic
	var cobra := (Imperio._capacidade(no_caixa, Mercadoria.num("caixa_base", 16), Mercadoria.num("caixa_por_nota", 0.45)) + (Imperio._sim("gerente_atende", 7) if not g.is_empty() else 0.0)) * efic
	cobra = minf(cobra, float(Imperio.porte(str(u["porte"])).get("lugares", 40)))
	var oficio := 0.0
	for f in vende:
		oficio += Carreira.nota(f) / 100.0 / vende.size()
	if vende.is_empty():
		Imperio._fato(r, "rel_sem_vendedor", "ruim")
	if no_caixa.is_empty() and g.is_empty():
		Imperio._fato(r, "rel_sem_caixa", "ruim")
	r["cmv"] = 0.0
	r["itens"] = 0
	var soma_notas := 0.0
	var sem_ajuda := 0
	var faltas := 0
	var fila := 0
	for n in int(demanda):
		var f := Fregues.sortear(rng)
		var ajuda := 0.0
		if bool(f["ajuda"]):
			if atende >= 1.0:
				atende -= 1.0
				ajuda = 0.35 + 0.65 * oficio
			else:
				sem_ajuda += 1
		var sacola: Array = []
		var achou := true
		for i in int(f["itens"]):
			var op := Fregues.escolher(f, Mercadoria.opcoes(), rng)
			if op.is_empty():
				if i == 0:
					achou = false
				break
			var id: String = op["p"]
			var tam := Fregues.tamanho(f, id)
			var onde := Mercadoria.onde_tem(op, tam)
			var assistido := Mercadoria.so_amostra(op["e"]) or onde == "estoque"
			if onde == "":
				Mercadoria.registrar_falta(id)
				faltas += 1
				continue
			if assistido and ajuda <= 0.0:  # alguém precisa ir buscar lá dentro
				if atende < 0.5:
					sem_ajuda += 1
					continue
				atende -= 0.5
				ajuda = 0.35 + 0.65 * oficio
			if rng.randf() < Fregues.chance(f, id, ajuda) and Mercadoria.pegar(op, tam):
				sacola.append([id, Mercadoria.chave(id, op["c"], tam)])
				Fregues.levou(f, id)
		if not achou:
			var quis := Fregues.faltou(f, rng)
			if quis != "":
				Mercadoria.registrar_falta(quis)
				faltas += 1
		if sacola.is_empty():
			r["perdidos"] += 1
			continue
		if cobra < 1.0:  # largou a sacola na fila
			fila += 1
			r["perdidos"] += 1
			for x: Array in sacola:
				Mercadoria.por(x[1])
			continue
		cobra -= 1.0
		for x: Array in sacola:
			var id: String = x[0]
			var valor := Mercadoria.preco(id) * (0.5 + 0.5 * float((ctx["lugar"] as Dictionary).get("renda", 1.0)))
			Mercadoria.registrar_venda(id, valor)
			r["vendas"] += valor
			r["cmv"] += Mercadoria.custo(id)
			r["itens"] += 1
		r["clientes"] += 1
		var nota := clampf(3.0 + (oficio * 1.6 if ajuda > 0.0 else 0.35) + float(u.get("condicao", 100.0)) / 100.0 * 0.7 + rng.randf_range(-0.8, 0.5), 0.5, 5.0)
		soma_notas += nota
		Jogo.reputacao = clampf(Jogo.reputacao * 0.985 + nota * 0.015, 0.0, 5.0)
		if passos >= 1.0 and n % 4 == 3:
			passos -= Mercadoria.repor_tudo(mini(int(passos), 6))
	if faltas > 2:
		Imperio._fato(r, "rel_faltou_tamanho", "ruim", {"n": faltas})
	if sem_ajuda > 2:
		Imperio._fato(r, "rel_falta_vendedor", "ruim", {"n": sem_ajuda})
	if fila > 1:
		Imperio._fato(r, "rel_fila_caixa", "ruim", {"n": fila})
	Jogo.reputacao = clampf(Jogo.reputacao - fila * 0.02 - faltas * 0.006, 0.3, 5.0)
	r["vendas"] = snappedf(r["vendas"], 0.01)
	r["cmv"] = snappedf(r["cmv"], 0.01)
	r["nota"] = soma_notas / maxi(r["clientes"], 1)
	Jogo.dinheiro += float(r["vendas"])
	var top := Mercadoria.mais_vendidos(1)
	r["top"] = top[0] if not top.is_empty() else ""
	Mercadoria.hoje()["clientes"] = r["clientes"]
	r["setor"] = Mercadoria.hoje()["setor"].duplicate()
	Mercadoria.virar_dia()
	# --- fim do dia: o gerente olha o que falta e faz o pedido
	if not g.is_empty() and bool(ctx["ordens"]["repor"]):
		comprar_sozinho(ctx["ordens"], r, ctx["adm"], rng)


## Mercadoria custa mais que ingrediente: a mesma ordem vale um tanto maior aqui (a tela mostra o valor certo).
func limite_de_compra(ordens: Dictionary) -> float:
	return float(ordens.get("limite", 160.0)) * 5.0


## O gerente compra o que falta pra uns dias, dentro do limite da ordem. Bom de administração erra menos e pechincha.
func comprar_sozinho(ordens: Dictionary, r: Dictionary, adm: float, rng: RandomNumberGenerator) -> void:
	var verba := minf(limite_de_compra(ordens), Jogo.dinheiro - 150.0)
	if verba < 60.0:
		if Mercadoria.ocupado() < 20:
			Imperio._fato(r, "rel_sem_verba_estoque", "ruim")
		return
	if rng.randf() < Imperio._sim("chance_esquecer", 0.3) * (1.0 - adm / 100.0):
		Imperio._fato(r, "rel_esqueceu_estoque", "ruim")
		return
	for forn: String in Fornecedores.todos():
		if Fornecedores.liberado(forn):
			Fornecedores.pechinchar(forn, float(Fornecedores.de(forn)["pechincha"]) * (0.3 + 0.6 * adm / 100.0), rng)
	var s := Fornecedores.sugestao(2.0 + adm / 40.0, verba)
	var n := 0
	for forn: String in s:
		var antes := Jogo.dinheiro
		if Fornecedores.pedir(forn, s[forn]):
			r["compras"] = float(r.get("compras", 0.0)) + antes - Jogo.dinheiro
			for k in s[forn]:
				n += int(s[forn][k])
	if n > 0:
		Imperio._fato(r, "rel_comprou_mercadoria", "bom", {"n": n})
	# encalhou? vai pra banca de ofertas (e sai dela quando gira)
	for id: String in Mercadoria.estado()["vendas"]:
		if Mercadoria.produto(id).is_empty():
			continue
		if Mercadoria.encalhado(id) and adm > 45.0:
			Mercadoria.por_em_oferta(id, true)
		elif Mercadoria.em_oferta(id) and Mercadoria.vendas_por_dia(id) >= 0.6:
			Mercadoria.por_em_oferta(id, false)
