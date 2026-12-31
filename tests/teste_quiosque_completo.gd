extends "res://tests/caso.gd"
## O quiosque de ponta a ponta: sujeira só na cozinha, lixo só na areia (catar, cesta de perto e de longe, saco, coleta),
## bancada suja, copos do bar e um dia inteiro da equipe com bebida com e sem álcool, salvando e abrindo no fim.


func provas() -> Array:
	return [_dentro_e_fora, _catar_e_jogar, _cesta_de_longe, _saco, _bancada, _auxiliar, _dia_inteiro]


func _quiosque(nivel := 8) -> LojaQuiosque:
	var l: Loja = await nova_loja("quiosque", nivel)
	for i in Dados.ramo("quiosque")["ingredientes"]:
		if not Jogo.liberados.has(i):
			Jogo.liberados.append(i)
		Jogo.estoque_estacao[i] = 20
	return l as LojaQuiosque


func _contratar(l: Loja, cargos: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for cargo: String in cargos:
		var c := Jogo.gerar_candidato(rng, cargo)
		c["traits"] = []
		Jogo.funcionarios.append(c)
		l._criar_funcionario(c)


func _so_dentro(l: LojaQuiosque) -> bool:
	return l.sujeiras.all(func(s): return not is_instance_valid(s) or LojaQuiosque.dentro(s.global_position)) \
		and l.areia.lixos.all(func(x): return not is_instance_valid(x) or not LojaQuiosque.dentro(x.global_position))


func _sumiu(no: Object, s: float) -> bool:
	var id := no.get_instance_id()
	return await ate(func(): return not is_instance_id_valid(id), s)


func _dentro_e_fora() -> void:
	var l := await _quiosque()
	checar(l.pecas.any(func(o): return o is LixeiraPraia) and is_instance_valid(l.areia.coleta), "tem lixeira na areia e contêiner de coleta")
	for p: Vector3 in [Vector3(0, 0, 4), Vector3(-5, 0, 2), Vector3(3, 0, 6)]:
		checar(l.sujar(p, "mancha") is LixoAreia, "na areia nada vira mancha")
	checar(l.sujar(Vector3(0, 0, -1.6)) is Sujeira, "na cozinha é sujeira de vassoura")
	for k in 4:
		l.criar_sujeira()
	checar(l.sujeiras.size() == 1 and l.areia.lixos.size() == 7, "o vento só traz lixo pra areia (%d, %d)" % [l.sujeiras.size(), l.areia.lixos.size()])
	var it := {"tipo": "bebida", "sabor": "cola"}
	var pr := Projetil.lancar(l, it, Node3D.new(), Vector3(0, 1.5, 3.0), Vector3(0, 0, 2.0), null, null)
	checar(await _sumiu(pr, 5.0) and _so_dentro(l), "copo que cai na areia vira lixo, não poça")
	var pd := Projetil.lancar(l, it, Node3D.new(), Vector3(0, 1.5, -1.8), Vector3(0.3, 0, 0), null, null)
	checar(await _sumiu(pd, 5.0) and l.sujeiras.size() == 2, "o que cai na cozinha é pra esfregar ou varrer")
	for k in 30:
		l.criar_sujeira()
	checar(l.areia.lixos.size() == PraiaLimpa.MAX and _so_dentro(l), "a areia tem limite de lixo")
	checar(Fiscal.avaliar(l)["problemas"] >= 2 + PraiaLimpa.MAX / 2, "o fiscal repara na areia")
	# de um dia pro outro
	l.areia.guardado()["dia"] = Jogo.dia - 1
	l.areia.voltar()
	checar(l.areia.lixos.size() == PraiaLimpa.MARE_DEIXA, "a maré leva uma parte (%d ficaram)" % l.areia.lixos.size())
	Jogo.salvar()
	var onde: Array = l.areia.lixos.map(func(x): return x.qual)
	checar(Jogo.carregar() and ((Jogo.layout["areia"] as Dictionary)["lixos"] as Array).map(func(q): return q[0]) == onde, "e o save lembra do que sobrou")


func _catar_e_jogar() -> void:
	var l := await _quiosque()
	var j := l.jogador
	for k in 6:
		l.areia.soltar(Vector3(-1.5 + 0.7 * k, 0, 4.0))
	checar(l.areia.lixos[0].acao(j) == Dados.t("acao_catar_lixo"), "de mão vazia: catar")
	j.segurar({"tipo": "vassoura"})
	checar(l.areia.lixos[0].acao(j).begins_with("!"), "a vassoura avisa que areia é com a mão")
	l.areia.lixos[0].interagir(j)
	checar(l.areia.lixos.size() == 6, "e não varre")
	j.esvaziar_mao()
	for k in 5:
		l.areia.lixos[0].interagir(j)
	checar(LixoAreia.na_mao(j.segurando).size() == 5 and l.areia.lixos.size() == 1, "cata cinco")
	l.areia.lixos[0].interagir(j)
	checar(l.areia.lixos.size() == 1, "o sexto não cabe")
	var cesto := l.areia.lixeira_perto(Vector3.ZERO)
	cesto.interagir(j)
	checar(j.mao_vazia() and cesto.itens == 5, "de perto larga tudo na lixeira")
	var rep := Jogo.reputacao
	Jogo.reputacao = 3.0
	l.areia.lixos[0].interagir(j)
	checar(l.areia.lixos.is_empty() and Jogo.reputacao > 3.0, "praia limpa melhora a reputação")
	Jogo.reputacao = rep
	j.soltar_item()
	checar(j.mao_vazia() and l.areia.lixos.size() == 1, "largar devolve pra areia")


## Arremesso de verdade, com a mira balançando: soltou com o anel fechado entra; aberto, não.
func _cesta_de_longe() -> void:
	var l := await _quiosque()
	var j := l.jogador
	var cesto := l.areia.lixeira_perto(Vector3.ZERO)
	var b := cesto.global_position
	for caso: Array in [[2.0, 0.0, true], [6.6, PI / 2.0 / LixeiraPraia.RITMO, true], [6.6, 0.0, false]]:
		cesto.itens = 0
		j.segurar({"tipo": "lixo_praia", "qual": "lixo_copo", "pilha": ["lixo_latinha"]})
		j.global_position = Vector3(b.x, 0.05, b.z - caso[0]) if caso[0] < 3.0 else Vector3(b.x - 1.0, 0.05, b.z + sqrt(caso[0] * caso[0] - 1.0))
		var v := b - j.global_position
		j.rotation.y = atan2(-v.x, -v.z)
		await get_tree().physics_frame
		l.arremesso.alvo = cesto
		l.arremesso._t = caso[1]
		l.areia.seguidas = 0
		var p := l.arremesso.jogar(cesto)
		checar(LixoAreia.na_mao(j.segurando) == ["lixo_latinha"], "joga um de cada vez")
		await _sumiu(p, 7.0)
		await get_tree().process_frame
		checar((cesto.itens == 1) == caso[2], "a %.1f m com a mira %s: %s" % [caso[0], "aberta" if not caso[2] else "fechada", "entra" if caso[2] else "não entra"])
		if caso[0] > 6.0 and caso[2]:
			checar(l.areia.seguidas == 1 and float(Jogo.extra("quiosque").get("cesta_recorde", 0.0)) > 6.0, "cesta de três conta na sequência e no recorde")
		if not caso[2]:
			checar(l.areia.seguidas == 0 and l.areia.lixos.size() == 1, "errou: volta pra areia (%d)" % l.areia.lixos.size())
		j.esvaziar_mao()


func _saco() -> void:
	var l := await _quiosque()
	var j := l.jogador
	var cesto := l.areia.lixeira_perto(Vector3.ZERO)
	cesto.guardar(LixeiraPraia.CABE)
	checar(cesto.cheia() and not cesto.aceita_arremesso({"tipo": "lixo_praia"}), "cheia não aceita mais")
	checar(l.lixeiras_cheias() == [cesto], "e pede pra trocar o saco")
	cesto.interagir(j)
	checar(j.segura("saco_lixo") and cesto.itens == 0, "tira o saco")
	checar(l.porta.acao(j).begins_with("!"), "o saco não vai pela placa")
	j.soltar_item()
	checar(j.segura("saco_lixo"), "nem largado na areia")
	l.areia.coleta.interagir(j)
	checar(await ate(func(): return j.mao_vazia(), 4.0) and l.areia.coleta._sacos.size() == 1, "vai pro contêiner")


func _bancada() -> void:
	var l := await _quiosque()
	var est: EstacaoChef = l.estacoes["fogareiro_praia"]
	for k in 3:
		l.usou_estacao(est)
	checar(est.pede_pano() and est.acao(l.jogador) == Dados.t("acao_limpar_estacao"), "três pratos depois ela pede pano se ninguém espera (%.2f)" % est.suja)
	var p := Pedido.new()
	p.receita = "camarao_alho"
	l.tickets.append(p)
	checar(not est.pede_pano(), "com pedido na fila dá pra cozinhar antes")
	for k in 4:
		l.usou_estacao(est)
	checar(est.suja >= 1.0 and est.pede_pano(), "imunda: só depois de limpar")
	checar(float((est.get_meta("dados") as Dictionary)["suja"]) >= 1.0, "e isso fica no save")
	l.tickets.clear()
	checar(_so_dentro(l), "resto de preparo cai na cozinha")
	for id: String in ["fogareiro_praia", "brasa_praia"]:
		var e: EstacaoChef = est if id == "fogareiro_praia" else l.colocar_peca({"id": id, "pos": [3.0, 0, -1.6]}) as EstacaoChef
		e.suja = 1.0
		var m := MiniLimparBancada.new()
		m.estacao = id
		m.movel = e
		e.add_child(m)
		m.comecar()
		m.ponta = m.centro()
		var nota := [""]
		m.acabou.connect(func(n: String): nota[0] = n)
		m.apertado = true
		var t := 0.0
		while t < 40.0 and nota[0] == "" and not m.terminou:
			var c := m.centro()
			if m._grelha():
				var alvo: Vector3 = m._manchas[0]["no"].position if not m._manchas.is_empty() else c
				m.ponta = Vector3(alvo.x, m.plano(), alvo.z + sin(t * 9.0) * 0.05)
			elif not m._restos.is_empty():  # põe o pano em cima do resto e leva até a pazinha
				var r: Vector3 = (m._restos[0] as Node3D).position
				if m.apertado and Vector2(m.ponta.x - r.x, m.ponta.z - r.z).length() < 0.05:
					m.ponta = m.ponta.move_toward(Vector3(c.x, m.plano(), c.z + MiniLimparBancada.MEIO.y + 0.06), 0.01)
				else:
					m.apertado = Vector2(m.ponta.x - r.x, m.ponta.z - r.z).length() < 0.03
					m.ponta = Vector3(r.x, m.plano(), r.z)
			else:
				m.apertado = true
				var alvo2: Vector3 = m._manchas[0]["no"].position
				m.ponta = Vector3(alvo2.x + sin(t * 9.0) * 0.05, m.plano(), alvo2.z)
			m.andar(0.02)
			t += 0.02
			if roundi(t / 0.02) % 10 == 0:
				await get_tree().process_frame
		await ate(func(): return nota[0] != "", 3.0)
		checar(nota[0] in ["bom", "perfeito"], "%s: limpar dá pra fazer (%s, %.1f s, %d no chão)" % [id, nota[0], t, m.no_chao])
		m.queue_free()
	l.jogador.esvaziar_mao()
	est.suja = 1.0
	est.interagir(l.jogador)
	await esperar(0.6)
	checar(l.tem_tela_aberta(), "abre o minijogo da limpeza")
	l.fechar_tela()
	await esperar(0.3)
	checar(est.suja >= 1.0 and not est.em_uso, "saiu no meio: continua suja")


func _auxiliar() -> void:
	var l := await _quiosque(12)
	_contratar(l, ["auxiliar"])
	for k in 6:
		l.areia.soltar([Vector3(-2, 0, 5), Vector3(2, 0, 3), Vector3(4.6, 0, 5)][k % 3])
	l.sujar(Vector3(1.0, 0, -1.6))
	l.areia.lixeira_perto(Vector3.ZERO).guardar(9)
	(l.estacoes["bar_praia"] as EstacaoChef).suja = 1.0
	checar(l.sujeira_no_chao() == 5, "conta da sujeira: 6 na areia valem 3, mais o chão e a bancada (%d)" % l.sujeira_no_chao())
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	l._proxima_sujeira = 9999.0
	Engine.time_scale = 6.0
	checar(await ate(func(): return l.sujeira_no_chao() == 0 and l.areia.lixos.is_empty(), 40.0), "o auxiliar cata a areia, varre a cozinha e passa o pano (%d)" % l.sujeira_no_chao())
	checar(await ate(func(): return l.areia.coleta._sacos.size() >= 1, 20.0), "e leva o saco cheio pra coleta")
	Engine.time_scale = 1.0


func _dia_inteiro() -> void:
	var l := await _quiosque(12)
	_contratar(l, ["cozinheiro", "bartender", "garcom", "atendente", "auxiliar"])
	for r in Dados.ramo("quiosque")["cardapio"]:
		Jogo.maestria[r] = 999
	await esperar(0.3)
	l.abrir_loja()
	var antes := Jogo.dinheiro
	var fora := 0
	var lixo_visto := 0
	var com := 0
	var sem := 0
	var vistos := {}
	Engine.time_scale = 6.0
	var t := 0.0
	while t < 420.0 and Jogo.fase == "aberta":
		t += get_process_delta_time()
		await get_tree().process_frame
		if not _so_dentro(l):
			fora += 1
		lixo_visto = maxi(lixo_visto, l.areia.lixos.size())
		for i in Dados.ramo("quiosque")["ingredientes"]:
			if int(Jogo.estoque_estacao.get(i, 0)) < 4:
				Jogo.estoque_estacao[i] = 20
		for c in l.clientes:
			if is_instance_valid(c) and c.pedido != null and not vistos.has(c.get_instance_id()) and c.estado == "comendo":
				vistos[c.get_instance_id()] = true
				if Bebidas.receita_com_alcool(c.pedido.receita):
					com += 1
					if c.crianca:
						com += 1000
				elif PratosChef.estacao_da_receita(c.pedido.receita) == "bar_praia":
					sem += 1
		if t > 210.0 and Bebidas.alcool_liberado():  # no meio do dia a opção é desligada
			Acesso.definir("alcool", false, false)
			com = com if com > 0 else -1
	Engine.time_scale = 1.0
	print("     servidos=%d com álcool=%d sem=%d lixo=%d sujeira=%d catados=%d sacos=%d caixa=%+.0f" % [vistos.size(), com, sem, lixo_visto, l.sujeiras.size(),
		int(Jogo.contadores.get("praias_limpas", 0)), l.areia.coleta._sacos.size(), Jogo.dinheiro - antes])
	checar(fora == 0, "o dia inteiro sem mancha na areia nem lixo na cozinha (%d quadros)" % fora)
	checar(lixo_visto > 0, "os fregueses deixaram lixo")
	checar(vistos.size() >= 8 and Jogo.dinheiro > antes, "a equipe serviu (%d)" % vistos.size())
	checar(com > 0 and com < 1000, "saiu bebida com álcool, nunca pra criança (%d)" % com)
	checar(not l.clientes.any(func(c): return is_instance_valid(c) and c.pedido != null and Bebidas.receita_com_alcool(c.pedido.receita)), "desligada a opção, ninguém mais pede")
	Acesso.definir("alcool", true, false)
	Jogo.salvar()
	var d := Jogo.dinheiro
	Jogo.dinheiro = 1.0
	checar(Jogo.carregar() and is_equal_approx(Jogo.dinheiro, d) and Jogo.layout.has("areia"), "salva e abre com a areia do dia")
