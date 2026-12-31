extends "res://tests/caso.gd"
## Quiosque de praia: ramo próprio, compra do ponto, loja aberta virada pro mar, petiscos, drinks, equipe, save e pesca.


func provas() -> Array:
	return [_dados, _compra_do_ponto, _carreira, _aulas, _loja, _crescer, _pratos, _minis_novos, _equipe, _dia, _save, _pesca, _mini_pesca, _limpeza]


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
	var gestos := {}
	for id: String in r["cardapio"]:
		gestos[str(Dados.mundo["receitas"][id]["passos"])] = true
	checar(gestos.size() >= 9, "preparos diferentes (%d)" % gestos.size())
	Jogo.novo_jogo("mina", false, "quiosque")
	Jogo.nivel = 20
	for i in r["ingredientes"]:
		Jogo.liberados.append(i)
	_alcool(r)


## Uma pergunta só (Bebidas.alcool_liberado) liga e desliga: cardápio, Feira e pedido trocam pelo par sem álcool.
func _alcool(r: Dictionary) -> void:
	var com := (r["cardapio"] as Dictionary).keys().filter(func(i): return r["cardapio"][i]["alcool"])
	checar(Bebidas.alcool_liberado() and com.size() >= 6, "ambiente de desenvolvimento: drinks com álcool no cardápio (%d)" % com.size())
	for id: String in com:
		var par := Bebidas.par_sem(id)
		checar(par != id and not Bebidas.receita_com_alcool(par) and r["cardapio"].has(par), "%s: tem o par sem álcool (%s)" % [id, par])
		checar(PratosChef.ingredientes(par).all(func(i): return not Bebidas.tem_alcool_no_estoque(i)), par + ": nenhum ingrediente com álcool")
		checar(PratosMundo.receita(id)["passos"] == PratosMundo.receita(par)["passos"], id + ": o par tem os mesmos gestos")
		checar(float(PratosMundo.receita(id)["preco"]) - float(PratosMundo.receita(par)["preco"]) <= 3.0, id + ": sem vantagem grande em vender com álcool")
	Jogo.nivel = 20
	checar(Jogo.receita_disponivel("caipirinha") and r["ingredientes"].has("cachaca"), "ligado: caipirinha à venda")
	var p := Pedido.new()
	p.receita = "caipirinha"
	Acesso.definir("alcool", false, false)
	checar(not Jogo.receita_disponivel("caipirinha") and not r["cardapio"].has("chope") and not r["ingredientes"].has("cachaca") and not r["ingredientes"].has("barril_chope"), "desligado: some do cardápio e da Feira")
	checar(Jogo.receita_disponivel("caipirinha_sem") and int(r["cardapio"]["caipirinha_sem"]["peso"]) == 4, "e o sem álcool fica com a freguesia dele")
	checar(Bebidas.tirar_alcool(p) and p.receita == "caipirinha_sem", "o pedido em aberto troca de par")
	Acesso.definir("alcool", true, false)
	checar(Jogo.receita_disponivel("caipirinha") and int(r["cardapio"]["caipirinha_sem"]["peso"]) == 1, "religado: tudo volta")
	Dados.bebidas["alcool_liberado"] = false
	Bebidas.aplicar()
	checar(not Bebidas.alcool_liberado() and not r["cardapio"].has("caipirinha"), "a versão do jogo sem álcool vale mais que a opção")
	Dados.bebidas["alcool_liberado"] = true
	Bebidas.aplicar()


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


func _apertar(t: Node, id: String) -> void:
	(t.find_child(id, true, false) as BaseButton).pressed.emit()
	for k in 3:
		await get_tree().process_frame


func _carreira() -> void:
	Dados.config["tutorial"] = true
	var t := TelaInicio.new()
	add_child(t)
	await _apertar(t, "Avancar")
	checar(t.find_child("Ramo_quiosque", true, false) != null, "o quiosque está na escolha do negócio")
	await _apertar(t, "Ramo_quiosque")
	await _apertar(t, "Avancar")
	await _apertar(t, "SugerirNome")
	var nome: String = t.nomes["quiosque"]
	await _apertar(t, "Avancar")
	checar(t.preparo == "pronta" and t.find_child("Preparo_reformar", true, false) == null, "começa funcionando, sem Dia 0")
	await _apertar(t, "Avancar")
	t.free()
	checar(Jogo.ramo == "quiosque" and Jogo.ramo_inicial == "quiosque" and Imperio.atual() == Imperio.MATRIZ and Imperio.filiais().is_empty(), "é a loja principal, não uma filial")
	Jogo.ramo = "lanchonete"
	Cidade.definir_origem("loja")
	checar(Jogo.carregar() and Jogo.ramo == "quiosque" and Cidade.origem == "praia00" and Imperio.nome(Imperio.MATRIZ) == nome, "o save volta na praia")
	checar(int(Jogo.estoque_estacao.get("coco_verde", 0)) > 0 and Jogo.liberados.has("camarao_casca"), "começa com estoque de praia")
	checar(Imperio.situacao("praia00") == "filial" and Imperio.motivo_compra("praia00") != "" and Imperio.nome("praia00") == nome, "o ponto da praia já é dele: não fica à venda")
	checar(float(Imperio.custo_fixo(Imperio.MATRIZ)["lugar"]) == 12.0, "paga o aluguel do quiosque")
	Jogo.dia = 5
	Jogo.dinheiro = 90000.0
	Jogo.xp = Jogo.xp_do_nivel(20)
	Jogo.nivel = 20
	var lote := "terreno05"
	Imperio.montar_demo(lote)
	checar(Imperio.situacao(lote) == "filial" and Imperio.trocar(lote) and Jogo.ramo == "lanchonete" and Cidade.origem == lote, "abre uma lanchonete depois e vai até ela")
	var l: Loja = Negocio.nova_loja()
	add_child(l)
	await esperar(0.3)
	checar(l.pronta and not l is LojaQuiosque and l.chapa != null, "a lanchonete monta inteira")
	l.free()
	checar(Imperio.trocar("praia00") and Jogo.ramo == "quiosque" and Imperio.atual() == Imperio.MATRIZ and Cidade.origem == "praia00", "volta pro quiosque pela porta da praia")
	l = Negocio.nova_loja()
	add_child(l)
	await esperar(0.3)
	checar(l is LojaQuiosque and l.fachada != null and l.pecas.any(func(o): return o is Computador), "e ele monta com letreiro e computador")
	Dados.config["tutorial"] = false


func _aulas() -> void:
	Dados.config["tutorial"] = true
	Jogo.novo_jogo("mina", true, "quiosque", {"loja": "Teste"})
	checar(Jogo.dia == 1, "sem Dia 0")
	var l: Loja = Negocio.nova_loja()
	add_child(l)
	await esperar(0.4)
	checar(l.professor() != null and l.professor().id_passo() == "andar", "a campanha começa com a aula")
	Engine.time_scale = 4.0
	var vistos := {}
	var fim := Time.get_ticks_msec() + 100000
	while l.professor() != null and Time.get_ticks_msec() < fim:
		var p := l.professor()
		var s: Dictionary = p._passo_agora
		var id := p.id_passo()
		if not vistos.has(id):
			vistos[id] = true
			var c := GuiaPedido.chave(s)
			checar(id == "" or Dados.textos.has(c + "_t") or Dados.textos.has(c + "_praia_t"), "%s: %s" % [id, p._titulo.text])
		var a: Variant = s.get("alvo")
		if id == "andar":
			l.jogador.global_position += Vector3(1, 0, 0)
		elif id == "estacao":
			var est := a as EstacaoChef
			var receita: String = p.cliente.pedido.receita
			checar(est.comecar(receita), "%s: a estação começa %s" % [receita, est.falta(receita)])
			for passo in est.preparo["passos"].duplicate():
				est.passar("bom")
			for ing in PratosChef.ingredientes(receita):
				if not est.montagem.has(ing):
					est.por(ing)
			l.jogador.segurar(est.servir())
		elif a is Node3D and is_instance_valid(a):
			await _chegar(l, a)
			if not id.begins_with("conhecer_") and l.jogador.acao_atual != "" and not l.jogador.acao_atual.begins_with("!"):
				l.jogador.interagir()
		await esperar(0.5)
	Engine.time_scale = 1.0
	checar(l.professor() == null and Jogo.tutorial_feito, "as três aulas terminam %s" % [vistos.keys()])
	for id in ["praia_mae", "praia_vo", "praia_tio"]:
		checar(Escola.feita(id), id + ": servida")
	Dados.config["tutorial"] = false


func _chegar(l: Loja, a: Node3D) -> void:
	var j := l.jogador
	var p := a.global_position
	var livres: Array = l.nav.celulas_livres_em(l.retangulo_lote().grow(0.6)).filter(func(c):
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		return d > 0.7 and d < 2.4)
	livres.sort_custom(func(m, n): return m.distance_to(p) < n.distance_to(p))
	for k in mini(livres.size(), 24):
		j.global_position = livres[k] + Vector3(0, 0.05, 0)
		for h in [1.2 if a is Cliente else 0.6, 0.3, 0.0, 0.95]:
			var v := a.global_position + Vector3(0, h, 0) - (j.global_position + Vector3(0, 1.35, 0))
			j.rotation.y = atan2(-v.x, -v.z)
			j._pitch = atan2(v.y, Vector2(v.x, v.z).length())
			j.camera.rotation.x = j._pitch
			for q in 2:
				await get_tree().physics_frame
			await get_tree().process_frame
			if not is_instance_valid(a) or j.alvo == a or (j.alvo != null and a.is_ancestor_of(j.alvo)):
				return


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


## Monta o minijogo na estação e devolve ele pronto pra jogar por código (sem o palco).
func _mini(l: Loja, id: String, passo: String) -> MiniJogo:
	var est: EstacaoChef = l.estacoes[PratosChef.estacao_da_receita(id)]
	est.descartar()
	checar(est.comecar(id), "%s: começa %s" % [id, est.falta(id)])
	var m := TelaChef.mini_do_passo(passo)
	m.movel = est
	m.passo = passo
	m.cfg = PratosMundo.cfg(id, passo)
	est.add_child(m)
	m.comecar()
	m.ponta = m.centro()
	return m


## Passa o tempo do minijogo (`cada`: o que a mão faz a cada quadro). Devolve a nota ("" = não acabou).
func _jogar(m: MiniJogo, segundos: float, cada: Callable) -> String:
	var nota := [""]
	m.acabou.connect(func(n: String): nota[0] = n)
	var t := 0.0
	while t < segundos and nota[0] == "" and not m.terminou:
		cada.call(t)
		m.andar(0.02)
		t += 0.02
		if roundi(t / 0.02) % 4 == 0:
			await get_tree().process_frame
	await ate(func(): return nota[0] != "", 3.0)
	m.queue_free()
	return nota[0]


## Os cinco gestos novos jogados de verdade: do jeito certo sai perfeito, do jeito errado sai torto.
func _minis_novos() -> void:
	var l := await _quiosque(20)
	l.colocar_peca({"id": "brasa_praia", "pos": [3.4, 0, -2.0]})
	await get_tree().process_frame
	# chope: enche deitado e endireita no fim
	var c := await _mini(l, "chope", "chope") as MiniChope
	c.apertado = true
	checar(await _jogar(c, 12.0, func(_t): c.ponta.x = c.centro().x + (0.09 if c._liquido + c._espuma < 0.7 else 0.0)) == "perfeito", "chope: copo deitado e depois de pé, colarinho certo")
	c = await _mini(l, "mate_pressao", "chope") as MiniChope
	c.apertado = true
	checar(await _jogar(c, 12.0, func(_t): pass) == "torto", "mate: copo sempre de pé vira espuma")
	# dose: solta antes da linha; quem não solta passa
	var d := await _mini(l, "batida_coco", "dosar") as MiniDosar
	checar(await _jogar(d, 14.0, func(_t): d.apertado = d._nivel < d._marca() - 0.11) == "perfeito", "dosar: duas doses na linha")
	d = await _mini(l, "caipirinha", "dosar") as MiniDosar
	d.apertado = true
	checar(await _jogar(d, 8.0, func(_t): pass) == "torto", "dosar: sem soltar, passa da dose")
	# manteiga: de ponta a ponta
	var p := await _mini(l, "milho_manteiga", "pincelar") as MiniPincelar
	p.apertado = true
	checar(await _jogar(p, 30.0, func(t): p.ponta.x = p.centro().x + sin(t * 5.0) * 0.11) in ["perfeito", "bom"], "milho: manteiga de ponta a ponta")
	# toc-toc: no fecho da argola
	var a := await _mini(l, "caranguejo_toc", "martelar") as MiniMartelar
	checar(await _jogar(a, 20.0, func(_t):
		a.ponta = a._onde(a._feitas)
		if a._t >= a._ritmo() - 0.02:
			a.apertar()) == "perfeito", "caranguejo: no ritmo das argolas")
	a = await _mini(l, "caranguejo_toc", "martelar") as MiniMartelar
	checar(await _jogar(a, 20.0, func(_t):
		a.ponta = a._onde(a._feitas)
		a.apertar()) == "torto", "caranguejo: bater sem olhar sai torto")
	# brasa: abanar até o verde, segurar lá e virar
	var b := await _mini(l, "peixe_brasa", "abanar") as MiniAbanar
	checar(await _jogar(b, 30.0, func(t):
		b.apertado = true
		if b._calor < 0.55:
			b.ponta.x = b.centro().x + (0.06 if fmod(t, 0.2) < 0.1 else -0.06)
		if b._lado_pronto() and b._baixo == 0:
			b.ponta = b.centro()
			b.apertar()) == "perfeito", "peixe: calor no verde e virou na hora")
	checar((l.estacoes["brasa_praia"] as EstacaoChef).preparo["pontos"] == ["ponto"], "o peixe saiu no ponto")
	b = await _mini(l, "peixe_brasa", "abanar") as MiniAbanar
	checar(await _jogar(b, 40.0, func(t):
		b.apertado = true
		b.ponta.x = b.centro().x + (0.06 if fmod(t, 0.12) < 0.06 else -0.06)
		if b._lado_pronto() and b._baixo == 0:
			b.ponta = b.centro()
			b.apertar()) == "torto", "peixe: labareda queima")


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
