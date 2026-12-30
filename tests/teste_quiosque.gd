extends "res://tests/caso.gd"
## Quiosque de praia: ramo próprio, compra do ponto, loja aberta virada pro mar, petiscos, drinks, equipe, save e pesca.


func provas() -> Array:
	return [_dados, _compra_do_ponto, _loja, _crescer, _pratos, _equipe, _dia, _save, _pesca, _mini_pesca, _limpeza]


func _quiosque(nivel := 8) -> LojaQuiosque:
	var l: Loja = await nova_loja("quiosque", nivel)
	for i in Dados.ramo("quiosque")["ingredientes"]:
		if not Jogo.liberados.has(i):
			Jogo.liberados.append(i)
		Jogo.estoque_estacao[i] = 20
	return l as LojaQuiosque


func _dados() -> void:
	var r := Dados.ramo("quiosque")
	checar(not Negocio.todos().has("quiosque") and Negocio.de("quiosque") is NegocioQuiosque, "quiosque não aparece entre os prédios")
	checar(Dados.receitas_do_ramo("lanchonete").keys().all(func(i): return not r["cardapio"].has(i)), "cardápios separados")
	checar(not Cardapio.cozinhas().has("praia"), "passaporte da matriz não pede prato da praia")
	for id: String in r["cardapio"]:
		var c: Dictionary = r["cardapio"][id]
		var q: Dictionary = Dados.mundo["receitas"][id]
		checar((c["ingredientes"] as Array).all(func(i): return Dados.produtos.has(i) and Dados.textos.has("ing_" + i)) and Dados.textos.has("receita_" + id) and Dados.textos.has("sobre_" + id), id + ": ingredientes e textos")
		checar((q["passos"] as Array).all(func(p): return not TelaChef.mini_do_passo(p) is MiniVitrine and TelaChef.ICONE_PASSO.has(p)), id + ": minijogos existem")
		checar(not c["alcool"], id + ": sem álcool")
	var gestos := {}
	for id: String in r["cardapio"]:
		gestos[str(Dados.mundo["receitas"][id]["passos"])] = true
	checar(gestos.size() >= 9, "preparos diferentes (%d)" % gestos.size())
	r["cardapio"]["brisa_maravela"]["alcool"] = true
	Jogo.novo_jogo("mina", false, "quiosque")
	Jogo.nivel = 20
	for i in r["ingredientes"]:
		Jogo.liberados.append(i)
	checar(not Jogo.receita_disponivel("brisa_maravela") and Jogo.receita_disponivel("por_do_sol"), "trava do álcool segura o drink futuro")
	r["cardapio"]["brisa_maravela"]["alcool"] = false


func _compra_do_ponto() -> void:
	Jogo.novo_jogo("mina", false)
	Jogo.dia = 5
	Jogo.dinheiro = 9000.0
	checar(Imperio.terrenos().has("praia00"), "o ponto da praia está no mapa")
	Jogo.nivel = 2
	checar(Imperio.motivo_compra("praia00") != "", "trancado no começo")
	Jogo.xp = Jogo.xp_do_nivel(5)
	Jogo.nivel = 5
	checar(Imperio.motivo_compra("praia00") == "", "liberado: " + Imperio.motivo_compra("praia00"))
	var antes := Jogo.dinheiro
	checar(Imperio.comprar_terreno("praia00") and Imperio.situacao("praia00") == "filial", "compra e já abre")
	checar(is_equal_approx(antes - Jogo.dinheiro, 2800.0 - 350.0) or Jogo.dinheiro < antes, "pagou o ponto")
	checar(Imperio.lotes_de_obra() == 0, "não gasta vaga de filial")
	checar(Imperio.negocio("praia00") is NegocioQuiosque, "a unidade é um quiosque")
	checar(int((Imperio.campo("praia00", "estoque_estacao") as Dictionary).get("coco_verde", 0)) > 0, "abre com estoque")
	checar(Jogo.liberados.has("camarao_casca"), "ingredientes de praia à venda")
	checar(Imperio.trocar("praia00") and Jogo.ramo == "quiosque", "dá pra ir trabalhar nele")
	checar(Jogo.receitas_disponiveis().has("camarao_alho") and Jogo.receitas_disponiveis().has("agua_de_coco") and not Jogo.receitas_disponiveis().has("burger"), "cardápio do quiosque")
	checar(Imperio.trocar(Imperio.MATRIZ) and Jogo.receitas_disponiveis().has("burger"), "e a lanchonete segue a mesma")


func _loja() -> void:
	var l := await _quiosque()
	checar(l != null and l.pronta, "loja montada")
	checar(l.chapa == null and l.bancada == null and l.estacoes.size() == 2, "cozinha é fogareiro e bar")
	checar(not l.pecas.any(func(o): return str(o.id_peca).begins_with("parede")), "sem paredes")
	checar(l.caminho(l.nascer, l.ponto_pedido).size() > 1, "da areia ao balcão tem caminho")
	var cadeiras := l.pecas.filter(func(o): return o.id_peca == "cadeira_praia")
	checar(cadeiras.size() == 6 and cadeiras.all(func(o): return o.global_basis.z.dot(Vector3(0, 0, 1)) > 0.9), "todas as cadeiras olham pro mar")
	checar(l.lugares_livres().size() == 6, "seis lugares (%d)" % l.lugares_livres().size())
	l.abrir_loja()
	await esperar(0.8)
	checar(Jogo.fase == "aberta" and l.porta.aberta == 1.0, "virar a placa abre o dia")
	l._proximo_cliente = 0.0
	checar(await ate(func(): return l.fila_pedido.size() > 0 and l.fila_pedido[0].estado == "balcao", 20.0), "freguês vem da areia até o balcão")
	if not l.fila_pedido.is_empty():
		var c: Cliente = l.fila_pedido[0]
		checar(Dados.ramo("quiosque")["cardapio"].has(c.pedido.receita), "pede do cardápio do quiosque")


func _crescer() -> void:
	var l := await _quiosque(2)
	Jogo.dinheiro = 20000.0
	checar(l.pecas.any(func(o): return o is Computador), "tem computador pra repor, contratar e ampliar")
	checar(not l.ampliar(), "deck trancado no nível 2")
	Jogo.xp = Jogo.xp_do_nivel(6)
	Jogo.nivel = 6
	checar(l.ampliar() and l.ampliar() and not l.ampliar(), "cresce duas vezes e para")
	checar(is_equal_approx(Jogo.dinheiro, 20000.0 - 2600.0 - 5200.0), "pagou as duas obras (%.0f)" % Jogo.dinheiro)
	await get_tree().physics_frame
	checar(l.lugares_livres().size() == 16, "dezesseis lugares (%d)" % l.lugares_livres().size())
	for ate_la: Array in [[l.nascer, Vector3(-6.0, 0, 2.2)], [Vector3(0, 0, -2.0), Vector3(7.0, 0, -2.0)]]:
		var c := l.caminho(ate_la[0], ate_la[1])
		checar(not c.is_empty() and c[-1].distance_to(ate_la[1]) < 0.8, "dá pra andar até %s: %s" % [ate_la[1], c])
	var neg := Negocio.atual()
	checar(neg.postos_de("bartender", l.layout) == 2 and neg.limite_cargo("bartender", l.layout) == 2, "dois bartenders")
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 2:
		var c := Jogo.gerar_candidato(rng, "bartender")
		Jogo.funcionarios.append(c)
		l._criar_funcionario(c)
	await esperar(0.2)
	var a: EstacaoChef = l.funcionarios_nos[0]._estacao_livre("agua_de_coco")
	a.cozinheiro = l.funcionarios_nos[0]
	var b: EstacaoChef = l.funcionarios_nos[1]._estacao_livre("agua_de_coco")
	checar(b != null and b != a, "cada um no seu bar")
	l.abrir_computador("reforma")
	await get_tree().process_frame
	checar(l._tela_aberta.find_child("CozinhaMaior", true, false) == null, "a reforma do quiosque só tem a ampliação")


func _pratos() -> void:
	var l := await _quiosque(20)
	for est: String in ["brasa_praia", "tacho_praia"]:
		l.colocar_peca({"id": est, "pos": [3.4 if est == "brasa_praia" else 4.6, 0, -2.0]})
	await get_tree().process_frame
	for id: String in Dados.ramo("quiosque")["cardapio"]:
		var est: EstacaoChef = l.estacoes[PratosChef.estacao_da_receita(id)]
		checar(est.comecar(id), id + ": começa " + est.falta(id))
		for passo in est.preparo["passos"].duplicate():
			var m := TelaChef.mini_do_passo(passo)
			m.movel = est
			m.passo = passo
			m.cfg = PratosMundo.cfg(id, passo)
			est.add_child(m)
			m.comecar()
			checar(m.titulo() != "" and not m.titulo().begins_with("mini_") and not m.dica().begins_with("mini_"), "%s/%s: texto na tela" % [id, passo])
			for k in 3:
				m.andar(0.05)
				await get_tree().process_frame
			m.queue_free()
			est.passar("perfeito")
		var quer: Array = PratosChef.ingredientes(id)
		for ing in quer:
			if not est.montagem.has(ing):
				est.por(ing)
		var lanche := est.servir()
		var p := Pedido.new()
		p.receita = id
		checar(not lanche.is_empty() and GuiaPedido.diagnostico(p, lanche).is_empty(), "%s: sai certo %s" % [id, GuiaPedido.diagnostico(p, lanche)])
		var v := LancheVisual.criar_do(lanche)
		checar(v.find_children("*", "GeometryInstance3D", true, false).size() > 0, id + ": tem desenho")
		v.free()


func _equipe() -> void:
	var l := await _quiosque(12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for cargo: String in ["cozinheiro", "bartender", "auxiliar", "garcom", "atendente"]:
		var c := Jogo.gerar_candidato(rng, cargo)
		c["traits"] = []
		Jogo.funcionarios.append(c)
		l._criar_funcionario(c)
	await esperar(0.3)
	var nos := l.funcionarios_nos
	checar(nos.size() == 5, "equipe de praia no lugar")
	for r in Dados.ramo("quiosque")["cardapio"]:
		Jogo.maestria[r] = 999
	for par in [["cozinheiro", "camarao_alho", "agua_de_coco"], ["bartender", "agua_de_coco", "camarao_alho"]]:
		var f: Funcionario = nos.filter(func(x): return str(x.dados["funcao"]) == par[0])[0]
		var a := Pedido.new()
		a.receita = par[1]
		var b := Pedido.new()
		b.receita = par[2]
		checar(f.sabe_fazer(a) and not f.sabe_fazer(b), par[0] + " faz só o que é dele")
	l.abrir_loja()
	l._proximo_cliente = 0.0
	Jogo.estoque_reserva["alho"] = 2
	Jogo.estoque_estacao["alho"] = 1
	Engine.time_scale = 6.0
	checar(await ate(func(): return l.clientes.any(func(c): return is_instance_valid(c) and c.estado in ["comendo", "saindo"]), 40.0), "a equipe atende sozinha")
	checar(await ate(func(): return int(Jogo.estoque_estacao["alho"]) > 1, 15.0), "o auxiliar repõe")
	Engine.time_scale = 1.0


## Um pedaço de dia tocado só pela equipe: chegar pela areia, pedir, sentar de frente pro mar, consumir e ir embora.
func _dia() -> void:
	var l := await _quiosque(12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for cargo: String in ["cozinheiro", "bartender", "garcom", "atendente"]:
		var c := Jogo.gerar_candidato(rng, cargo)
		c["traits"] = []
		Jogo.funcionarios.append(c)
		l._criar_funcionario(c)
	for r in Dados.ramo("quiosque")["cardapio"]:
		Jogo.maestria[r] = 999
	await esperar(0.3)
	l.abrir_loja()
	var antes := Jogo.dinheiro
	var vistos := {}
	var sentados := {}
	var foram := {}
	var pico := 0
	var fila := 0
	Engine.time_scale = 5.0
	var t := 0.0
	while t < 240.0:  # segundos de jogo
		t += get_process_delta_time()
		await get_tree().process_frame
		pico = maxi(pico, l.clientes.size())
		fila = maxi(fila, l.fila_pedido.size())
		for c in l.clientes:
			if not is_instance_valid(c):
				continue
			vistos[c.get_instance_id()] = true
			if c.estado == "comendo" and not c.assento.is_empty():
				sentados[c.get_instance_id()] = true
	for id in vistos:
		if not is_instance_id_valid(id):
			foram[id] = true
	Engine.time_scale = 1.0
	print("     vistos=%d sentados=%d foram=%d pico=%d fila=%d atendidos=%d perdidos=%d caixa=%+.0f" % [vistos.size(), sentados.size(), foram.size(), pico, fila,
		int(Jogo.registro["atendidos"]), int(Jogo.registro["perdidos"]), Jogo.dinheiro - antes])
	checar(int(Jogo.registro["atendidos"]) >= 4, "a equipe toca o dia (%d atendidos)" % int(Jogo.registro["atendidos"]))
	checar(sentados.size() >= 2, "sentam e consomem nas mesas da areia (%d)" % sentados.size())
	checar(foram.size() >= 4, "e vão embora quando acabam (%d)" % foram.size())
	checar(Jogo.dinheiro > antes, "entrou dinheiro no caixa")


func _save() -> void:
	Jogo.novo_jogo("mina", false)
	Jogo.dia = 3
	Jogo.dinheiro = 9000.0
	Jogo.xp = Jogo.xp_do_nivel(6)
	Jogo.nivel = 6
	Imperio.comprar_terreno("praia00")
	Pesca.comprar_vara("caicara")
	Pesca.guardar({"e": "tainha", "kg": 1.4})
	Jogo.salvar()
	Jogo.extras = {}
	Jogo.dinheiro = 1.0
	checar(Jogo.carregar() and Jogo.dinheiro > 1.0, "carrega")
	checar(Imperio.situacao("praia00") == "filial", "o quiosque continua")
	checar(str(Pesca.estado()["vara"]) == "caicara" and Pesca.gelo().size() == 1, "vara e peixe continuam")


func _pesca() -> void:
	Jogo.novo_jogo("mina", false)
	Jogo.dinheiro = 20000.0
	Jogo.xp = Jogo.xp_do_nivel(20)
	Jogo.nivel = 20
	checar(Pesca.cfg("varas").size() == 10, "dez varas")
	var perfis := {}
	for id in Pesca.cfg("varas"):
		var v: Dictionary = Pesca.cfg("varas")[id]
		perfis[str([v["alcance"], v["pressa"], v["controle"], v["forca"]])] = true
		checar(Dados.textos.has("vara_" + id), id + ": tem nome")
	checar(perfis.size() == 10, "cada vara é diferente")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var media := func(vara: String, metros: float) -> float:
		if vara != "bambu":
			Pesca.comprar_vara(vara)
		Pesca.estado()["vara"] = vara
		var s := 0.0
		for i in 300:
			s += Pesca.valor(Pesca.sortear("trapiche", metros, rng))
		return s / 300.0
	var fraca: float = media.call("bambu", 12.0)
	var boa: float = media.call("mestra", 55.0)
	checar(boa > fraca * 1.5, "vara melhor rende mais (%.1f x %.1f)" % [boa, fraca])
	checar(Pesca.chances("beira", 40.0).keys().all(func(e): return not e in ["garoupa", "badejo"]), "garoupa é do costão")
	checar(not Pesca.chances("costao", 5.0).has("garoupa") and Pesca.chances("costao", 40.0).has("garoupa"), "peixe fundo pede arremesso longo")
	# fornecedor x pesca: a porção pescada custa menos
	var r := Pesca.rende({"e": "robalo", "kg": 3.0})
	var caixa: Dictionary = Dados.produtos["file_peixe"]
	checar(r[0] == "file_peixe" and int(r[1]) >= 6 and float(caixa["custo_caixa"]) / float(caixa["unidades_caixa"]) * int(r[1]) > 20.0, "pescar economiza compra")
	checar(Pesca.capacidade() == 4, "sem caixa de gelo cabe pouco")
	for i in 4:
		Pesca.guardar({"e": "sardinha", "kg": 0.1})
	checar(Pesca.motivo("beira") != "", "caixa cheia não deixa pescar")
	var antes := Jogo.dinheiro
	checar(Pesca.vender(0) > 0.0 and Jogo.dinheiro > antes and Pesca.gelo().size() == 3, "vende na peixaria")
	Jogo.dia += 5
	checar(Pesca.gelo().is_empty(), "peixe velho sai do gelo")
	checar(Dados.produtos.has("peixe_inteiro") and Dados.ramo("quiosque")["ingredientes"].has("peixe_inteiro"), "o fornecedor também vende")


func _mini_pesca() -> void:
	var l := await _quiosque(12)
	var alvo := l.get_node_or_null("LocaisPesca/beira/Alvo") as Node3D
	checar(alvo != null, "ponto de pesca ao lado do quiosque")
	if alvo == null:
		return
	l.abrir_tela(TelaPesca.nova("beira", alvo))
	await get_tree().process_frame
	checar(l._tela_aberta is TelaPesca and l._tela_aberta.find_child("Pescar", true, false) != null, "tela da pesca")
	for a in ["varas", "iscas", "gelo", "pescar"]:
		(l._tela_aberta as TelaPesca)._mostrar(a)
		await get_tree().process_frame
	var m := MiniPesca.new()
	m.movel = alvo
	alvo.add_child(m)
	m.comecar()
	m._forca = 0.85
	m.soltar()
	checar(await ate(func(): return m._fase == "esperar", 3.0), "arremessa")
	m._t = 0.01
	m.andar(0.02)
	checar(m._fase == "fisgar" and not m.peixe.is_empty(), "a boia afunda")
	m.apertar()
	checar(m._fase == "puxar", "fisga")
	for i in 6000:
		if m.terminou:
			break
		var b := m.faixa_boa()
		m.apertado = m._tensao < (b.x + b.y) / 2.0
		m.ponta.x = -0.7 * signf(m._foge)
		m.andar(1.0 / 60.0)
	checar(m.terminou and not m.peixe.is_empty() and Pesca.gelo().size() == 1, "briga ganha: peixe no gelo")
	m.queue_free()


func _limpeza() -> void:
	var l := await _quiosque(12)
	l.fechar_tela()
	var mesa := l.colocar_peca({"id": "mesa_peixe", "pos": [4.6, 0, -2.0]}) as MesaPeixe
	checar(mesa.acao(l.jogador).begins_with("!"), "sem peixe não limpa")
	Pesca.guardar({"e": "robalo", "kg": 2.0})
	Jogo.estoque_estacao["file_peixe"] = 0
	var m := MiniEscamar.new()
	m.movel = mesa
	m.especie = "robalo"
	mesa.add_child(m)
	m.comecar()
	m.apertado = true
	for z in [-0.026, 0.0, 0.026]:
		m._antes = Vector3.INF
		for i in 60:
			m.ponta = m.centro() + Vector3(0.12 - 0.004 * i, 0.05, z)
			m.andar(0.02)
	checar(m._fase == "cortar", "raspou todas as escamas (%.2f)" % m.progresso())
	m._antes = Vector3.INF
	for i in 60:
		m.ponta = Vector3(m.centro().x + 0.12 - 0.004 * i, 0, m._linha.position.z)
		m.andar(0.02)
	checar(m.terminou, "corta")
	var r := Pesca.limpar(0, "perfeito")
	checar(r[0] == "file_peixe" and int(Jogo.estoque_estacao["file_peixe"]) == 5, "2 kg de robalo rendem 5 filés (%s)" % [r])
	checar(Pesca.gorjeta_do_prato(["file_peixe"]) > 1.0, "peixe fresco melhora a gorjeta")
	m.queue_free()
