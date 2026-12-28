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
	var ini: Dictionary = Dados.varejo.get(ramo, {}).get("inicial", {})
	var m := {"verba_inicial": float(p.get("estoque", ini.get("verba", 1500)))}
	if p.has("setores"):  # o porte grande já vem com mais setores abertos
		m["setores"] = (ini.get("setores", []) as Array) + (p["setores"] as Array)
	return {"mercadoria": m}


## O que já vem no ponto vazio: o resto o jogador compra do jeito dele, com o orçamento.
const KIT_MINIMO := ["porta", "balcao", "caixa", "mesa_computador", "suporte_vassoura", "estante_estoque", "cabideiro"]


## A carreira começa neste ramo. "pronta": a loja montada e com mercadoria. "montar": só a casca, o balcão, o caixa e um estoque,
## com dinheiro pra escolher móveis e produtos.
func comecar_carreira(preparo: String) -> void:
	Jogo.aparencia["avental_fora"] = true  # avental é da cozinha; aqui ele fica no guarda-roupa pra quem quiser
	var ini: Dictionary = Dados.varejo.get(ramo, {}).get("inicial", {})
	Jogo.layout = Dados.layout_inicial(ramo)
	if preparo != "montar":
		Jogo.dinheiro = float(ini.get("caixa", 400))
		Jogo.mercadoria = {"verba_inicial": float(ini.get("verba", 1500))}
		return
	Jogo.dinheiro = float(ini.get("orcamento", 4200))
	Jogo.mercadoria = {}
	var tem := {}
	Jogo.layout["pecas"] = (Jogo.layout["pecas"] as Array).filter(func(e):
		var id := str(e["id"])
		var p := Dados.peca(id)
		if id.begins_with("parede") and not p.has("expo") or id.begins_with("letreiro") or str(p.get("script", "")) == "letreiro":
			return true
		for k in KIT_MINIMO:
			if (id == k or str(p.get("papel", "")) == k or str(p.get("script", "")) == k) and not tem.has(k):
				tem[k] = true
				return true
		return false)
	Jogo.extra("preparo")["abrindo"] = true  # a loja nova tem a lista de primeiros passos (PrimeirosPassos)


## A matriz deste ramo pronta pra testar: segundo tamanho de loja, todos os setores e um caixa cheio.
func montar_demo() -> void:
	Jogo.layout = Jogo.layout_ampliado(1)
	Jogo.mercadoria = {"setores": (Mercadoria.dados().get("setores", {}) as Dictionary).keys(),
		"verba_inicial": float((Mercadoria.dados().get("inicial", {}) as Dictionary).get("demo", 9000))}


## Primeira vez que a unidade abre (com os campos dela no Jogo): transforma a verba inicial em mercadoria nas prateleiras.
func preparar_unidade() -> void:
	var verba := float(Mercadoria.estado().get("verba_inicial", 0.0))
	if verba <= 0.0:
		return
	Jogo.mercadoria.erase("verba_inicial")
	var teto := verba * 0.15
	for id: String in (Mercadoria.dados().get("inicial", {}) as Dictionary).get("vitrine", []):  # o que é caro e chama gente vem primeiro
		var custo := Mercadoria.custo(id)
		if Mercadoria.liberado(id) and custo <= teto:
			Mercadoria.por(Fornecedores.grade_de_compra(id, 1)[0])
			verba -= custo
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


func _de(cargos: Array) -> Array:
	return Jogo.funcionarios.filter(func(f): return cargos.has(str(f["funcao"])))


## O que a lista dá conta de `de` até `ate`, somando o ritmo da manhã e o da tarde.
static func _rende(lista: Array, base: float, por_nota: float, de: float, ate: float) -> float:
	var s := 0.0
	for k in 2:
		var parte := minf(ate, 0.5 * (k + 1)) - maxf(de, 0.5 * k)
		if parte > 0.0:
			s += parte * Imperio._capacidade(lista, base, por_nota, Operacao.METADES[k])
	return s


func abrir_dia(ctx: Dictionary) -> void:
	var r: Dictionary = ctx["r"]
	var g: Dictionary = ctx["gerente"]
	preparar_unidade()
	Campeonato.atualizar()
	var repoe := _de(["repositor"])
	# --- de manhã: chega o pedido, alguém guarda, alguém arruma
	Fornecedores.chegar()
	var braco := Imperio._capacidade(_de(["estoquista"]) + repoe, Mercadoria.num("guarda_base", 20), Mercadoria.num("guarda_por_nota", 0.7)) + (12.0 if not g.is_empty() else 0.0)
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
	# o fôlego do dia pra encher prateleira: a loja abre arrumada (é o que chama gente) e o que sobra repõe durante o serviço
	var passos := (_rende(repoe, Mercadoria.num("repoe_base", 14), Mercadoria.num("repoe_por_nota", 0.5), float(ctx["h"]["ate"]), 1.0) \
		+ (10.0 * (1.0 - float(ctx["h"]["ate"])) if not g.is_empty() else 0.0)) * efic
	passos -= Mercadoria.repor_tudo(int(passos))
	if _de(["vendedor", "especialista"]).is_empty():
		Imperio._fato(r, "rel_sem_vendedor", "ruim")
	if _de(["caixa", "supervisor"]).is_empty() and g.is_empty():
		Imperio._fato(r, "rel_sem_caixa", "ruim")
	(ctx["plano"] as Dictionary).merge({"efic": efic, "demanda": Imperio.demanda_do_dia(ctx) * Mercadoria.num("demanda", 0.65) * Fregues.movimento(),
		"sem_ajuda": 0, "faltas": 0, "fila": 0, "passos": passos, "sobra": [0.0, 0.0]}, true)


func servir(ctx: Dictionary, de: float, ate: float) -> void:
	var u: Dictionary = ctx["u"]
	var r: Dictionary = ctx["r"]
	var plano: Dictionary = ctx["plano"]
	var rng: RandomNumberGenerator = ctx["rng"]
	var tem_gerente := not (ctx["gerente"] as Dictionary).is_empty()
	var vende := _de(["vendedor", "especialista"])
	var efic := float(plano["efic"])
	var tempo := ate - de
	# --- quem vem e quanta gente a equipe dá conta. O que não chegou a dar um atendimento inteiro passa pro pedaço seguinte
	var sobra: Array = plano["sobra"]
	var passos := float(plano["passos"])
	var atende := (_rende(vende, Mercadoria.num("atende_base", 7), Mercadoria.num("atende_por_nota", 0.2), de, ate) + (5.0 * tempo if tem_gerente else 0.0)) * efic + float(sobra[0])
	var cobra := (_rende(_de(["caixa", "supervisor"]), Mercadoria.num("caixa_base", 16), Mercadoria.num("caixa_por_nota", 0.45), de, ate) + (Imperio._sim("gerente_atende", 7) * tempo if tem_gerente else 0.0)) * efic
	cobra = minf(cobra, float(Imperio.porte(str(u["porte"])).get("lugares", 40)) * tempo) + float(sobra[1])
	var oficio := 0.0
	for f in vende:
		oficio += Carreira.nota(f) / 100.0 / vende.size()
	var clientes := 0
	var perdidos := 0
	var vendas := 0.0
	var soma_notas := 0.0
	var sem_ajuda := 0
	var faltas := 0
	var fila := 0
	for n in _quantos(ctx, float(plano["demanda"]), de, ate):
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
			perdidos += 1
			continue
		if cobra < 1.0:  # largou a sacola na fila
			fila += 1
			perdidos += 1
			for x: Array in sacola:
				Mercadoria.por(x[1])
			continue
		cobra -= 1.0
		for x: Array in sacola:
			var id: String = x[0]
			var valor := Mercadoria.preco(id) * (0.5 + 0.5 * float((ctx["lugar"] as Dictionary).get("renda", 1.0)))
			Mercadoria.registrar_venda(id, valor)
			vendas += valor
		clientes += 1
		var nota := clampf(3.0 + (oficio * 1.6 if ajuda > 0.0 else 0.35) + float(u.get("condicao", 100.0)) / 100.0 * 0.7 + rng.randf_range(-0.8, 0.5), 0.5, 5.0)
		soma_notas += nota
		Jogo.reputacao = clampf(Jogo.reputacao * 0.985 + nota * 0.015, 0.0, 5.0)
		if passos >= 1.0 and n % 4 == 3:
			passos -= Mercadoria.repor_tudo(mini(int(passos), 6))
	Jogo.reputacao = clampf(Jogo.reputacao - fila * 0.02 - faltas * 0.006, 0.3, 5.0)
	vendas = snappedf(vendas, 0.01)
	r["clientes"] = int(r["clientes"]) + clientes
	r["perdidos"] = int(r["perdidos"]) + perdidos
	r["vendas"] = float(r["vendas"]) + vendas
	r["soma_notas"] = float(r["soma_notas"]) + soma_notas
	plano["sem_ajuda"] = int(plano["sem_ajuda"]) + sem_ajuda
	plano["faltas"] = int(plano["faltas"]) + faltas
	plano["fila"] = int(plano["fila"]) + fila
	plano["passos"] = passos
	plano["sobra"] = [atende, cobra].map(func(x): return clampf(x, 0.0, 1.0))
	Mercadoria.hoje()["clientes"] = int(Mercadoria.hoje()["clientes"]) + clientes
	Jogo.dinheiro += vendas


func resumir(ctx: Dictionary) -> void:
	var plano: Dictionary = ctx["plano"]
	for x in [["faltas", 2, "rel_faltou_tamanho"], ["sem_ajuda", 2, "rel_falta_vendedor"], ["fila", 1, "rel_fila_caixa"]]:
		if int(plano[x[0]]) > int(x[1]):
			Imperio._fato(ctx["r"], x[2], "ruim", {"n": int(plano[x[0]])})
		plano[x[0]] = 0


func encerrar_dia(ctx: Dictionary) -> void:
	super(ctx)
	var r: Dictionary = ctx["r"]
	var h := Mercadoria.hoje()  # tudo que saiu hoje, com o jogador ou sem ele
	r["cmv"] = snappedf(float(h["cmv"]), 0.01)
	r["itens"] = int(h["itens"])
	r["setor"] = h["setor"].duplicate()
	var top := Mercadoria.mais_vendidos(1)
	r["top"] = top[0] if not top.is_empty() else ""
	Mercadoria.virar_dia()
	# --- fim do dia: o gerente olha o que falta e faz o pedido
	if not (ctx["gerente"] as Dictionary).is_empty() and bool(ctx["ordens"]["repor"]):
		comprar_sozinho(ctx["ordens"], r, ctx["adm"], ctx["rng"])


## O gerente compra o que falta pra uns dias, dentro do limite da ordem. Bom de administração erra menos e pechincha.
func comprar_sozinho(ordens: Dictionary, r: Dictionary, adm: float, rng: RandomNumberGenerator) -> void:
	var verba := minf(limite_de_compra(ordens, int(Jogo.layout.get("ampliacao", 0))), Jogo.dinheiro - 150.0)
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
