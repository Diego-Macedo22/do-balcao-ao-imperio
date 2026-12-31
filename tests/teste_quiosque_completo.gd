extends "res://tests/caso.gd"
## O quiosque de ponta a ponta: sujeira só na cozinha, lixo só na areia (catar, cesta de perto e de longe, saco, coleta),
## bancada suja, copos do bar e um dia inteiro da equipe com bebida com e sem álcool, salvando e abrindo no fim.


func provas() -> Array:
	return [_dentro_e_fora, _catar_e_jogar, _cesta_de_longe, _saco, _bancada, _auxiliar, _copos, _lavar_copos, _maquina, _agua, _praia_de_verdade, _do_mar_ao_prato, _fornecedor, _dia_inteiro]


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
	var d := l.dicas
	d.set_process(false)
	checar(d._quando("lixo_areia"), "a dica do lixo aparece")
	d._abrir("lixo_areia", "alerta")
	checar(d._alvo("lixo_areia") is Vector3 and not d._feito("lixo_areia"), "aponta pro lixo")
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
	checar(d._alvo("lixo_areia") is Vector3 and not d._feito("lixo_areia"), "de mão cheia, a dica aponta a lixeira")
	var cesto := l.areia.lixeira_perto(Vector3.ZERO)
	cesto.interagir(j)
	checar(d._feito("lixo_areia"), "jogou fora: dica feita")
	d._fechar(0.0)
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


func _drink(l: LojaQuiosque, receita := "limonada_hortela") -> Dictionary:
	var bar: EstacaoChef = l.estacoes["bar_praia"]
	if not bar.comecar(receita):
		return {}
	while bar.passo_atual() != "":
		bar.passar("bom")
	for i in PratosChef.ingredientes(receita):
		if not bar.montagem.has(i):
			bar.por(i)
	return bar.servir()


func _copos() -> void:
	var l := await _quiosque()
	var c := l.copos
	var bar: EstacaoChef = l.estacoes["bar_praia"]
	Jogo.estoque_estacao["copo"] = 2
	checar(c.limpos == c.total() and Jogo.liberados.has("copo"), "abre com %d copos limpos e o descartável à venda" % c.total())
	var d := _drink(l)
	checar(d.get("vidro", false) and c.limpos == c.total() - 1, "cada drink leva um copo da prateleira")
	checar(bar.get_node("Copos").multimesh.visible_instance_count == c.limpos, "e a prateleira mostra")
	checar(not _drink(l, "agua_de_coco").get("vidro", false) and c.limpos == c.total() - 1, "coco não usa copo")
	# tomou na mesa: o copo sujo vai pra pia
	var pr := PratoNaMesa.new()
	l.add_child(pr)
	pr.global_position = Vector3(3.7, 0.75, 3.1)
	pr.preparar(l, d, null)
	l.pratos_na_mesa.append(pr)
	pr.sujar()
	checar(pr.sujo and pr.collision_layer == 2, "sobra o copo na mesa")
	pr.interagir(l.jogador)
	checar(int(l.jogador.segurando.get("copos", 0)) == 1, "recolhe o copo")
	l.pia.interagir(l.jogador)
	checar(l.pia.copos == 1 and l.pia.suja == 1 and l.jogador.mao_vazia(), "e põe na pia")
	# jogou fora: o copo volta pra lavar
	l.jogador.segurar(_drink(l))
	l.lixeira.interagir(l.jogador)
	checar(l.pia.copos == 2, "drink jogado fora: o copo fica")
	bar.comecar("limonada_hortela")
	bar.descartar()
	checar(l.pia.copos == 3 and c.limpos == c.total() - 3, "preparo descartado também")
	# viagem: descartável
	var p := Pedido.new()
	p.receita = "limonada_hortela"
	p.viagem = true
	l.tickets.append(p)
	var v := _drink(l)
	checar(v.get("descartavel", false) and c.limpos == c.total() - 3 and int(Jogo.estoque_estacao["copo"]) == 1, "pra viagem vai no descartável")
	l.tickets.clear()
	c.limpos = 0
	checar(_drink(l).get("descartavel", false) and bar.falta("limonada_hortela") == Dados.t("chef_falta_copo"), "sem limpo gasta o descartável; sem nenhum, avisa")
	checar(bar.falta("agua_de_coco") == "", "água de coco continua saindo")
	c.garantir("limonada_hortela")
	checar(c.limpos == 1 and l.pia.copos == 2, "a equipe lava um na hora")
	var antes := l.areia.lixos.size()
	var pd := PratoNaMesa.new()
	l.add_child(pd)
	pd.global_position = Vector3(3.7, 0.75, 3.1)
	pd.preparar(l, v, null)
	l.pratos_na_mesa.append(pd)
	pd.sujar()
	checar(l.areia.lixos.size() == antes + 1 and not l.pratos_na_mesa.has(pd), "o descartável vira lixo na areia, não louça")
	l.copos.voltar()
	checar(c.limpos == c.total() - 2, "dia novo: só faltam os que dormiram na pia")
	# bartender à toa lava
	_contratar(l, ["bartender"])
	l.pia.receber(2)
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	Engine.time_scale = 4.0
	checar(await ate(func(): return l.pia.copos == 0 and c.limpos == c.total(), 30.0), "o bartender lava os copos quando ninguém pede (%d)" % l.pia.copos)
	_contratar(l, ["auxiliar"])
	checar(await ate(func(): return l.pia.suja == 0, 30.0), "e o auxiliar, a louça (%d)" % l.pia.suja)
	Engine.time_scale = 1.0


## O bartender manda água com o drink com álcool; com criança e com a opção desligada nunca sai álcool.
func _agua() -> void:
	var l := await _quiosque()
	_contratar(l, ["bartender"])
	var veio := 0
	for k in 30:
		var c := Cliente.new()
		l.add_child(c)
		c.pedido = Pedido.new()
		c.pedido.receita = "caipirinha"
		c.prato = PratoNaMesa.new()
		l.add_child(c.prato)
		c.prato.preparar(l, {"tipo": "lanche", "chef": true, "prato": "caipirinha", "receita": "caipirinha", "ingredientes": PratosChef.ingredientes("caipirinha"), "arranjo": {}, "arte": {}, "vidro": true}, c)
		var n := c.prato._visual.get_child_count()
		if l._rng.randf() < LojaQuiosque.AGUA_JUNTO:
			l._agua_da_casa(c)
			veio += int(c.prato._visual.get_child_count() == n + 1)
		c.prato.free()
		c.free()
	checar(veio > 4, "água da casa na mesa (%d de 30)" % veio)
	Acesso.definir("alcool", false, false)
	checar(not l.receitas_possiveis().has("caipirinha") and l.receitas_possiveis().has("caipirinha_sem"), "opção desligada: só o par sem álcool")
	checar(not Dados.ramo("quiosque")["ingredientes"].has("cachaca"), "e a cachaça sai até do fornecedor")
	Acesso.definir("alcool", true, false)
	checar(l.receitas_possiveis().has("caipirinha"), "ligou, voltou")


func _lavar_copos() -> void:
	var l := await _quiosque()
	l.copos.limpos = l.copos.total() - 3
	l.pia.receber(3, 3)
	checar(l.pia.acao(l.jogador) == Dados.t("acao_lavar_copos", {"n": 3}), "a pia chama pra lavar os copos")
	var m := MiniLavarCopos.new()
	m.movel = l.pia
	l.pia.add_child(m)
	m.comecar()
	var nota := [""]
	m.acabou.connect(func(n: String): nota[0] = n)
	# primeiro, com pressa: solta sem lavar
	m.ponta = m._vaga(0)
	m.apertar()
	for k in 20:
		m.andar(0.02)
	m.soltar()
	checar(l.pia.copos == 3 and m._voltou == 1, "copo sujo não vai pro escorredor")
	var t := 0.0
	while t < 40.0 and not m.terminou:
		if m._copo != null and not m._segura:
			m.apertar()
		var alvo := m._na_escova() + Vector3(0, 0, sin(t * 14.0) * 0.05) if m._sujo > 0.0 else (m._bico() if m._sabao > 0.05 else m._vaga(1) + Vector3(0, 0.1, 0))
		m.ponta = m.ponta.move_toward(alvo, 0.03)
		m.andar(0.02)
		if m._sujo <= 0.0 and m._sabao <= 0.05 and m.ponta.x > m._vaga(0).x:
			m.soltar()
		t += 0.02
	await ate(func(): return nota[0] != "", 3.0)
	checar(nota[0] in ["bom", "perfeito"] and l.pia.copos == 0 and l.copos.limpos == l.copos.total(), "lava os três em %.1f s (%s)" % [t, nota[0]])
	m.queue_free()
	l.pia.receber(1, 1)
	l.jogador.esvaziar_mao()
	l.pia.interagir(l.jogador)
	await esperar(0.5)
	checar(l.tem_tela_aberta(), "abre pela pia")
	l.fechar_tela()


## Máquina de refrigerante e refresqueira na cozinha do quiosque: abastecem, servem e entram no pedido.
func _maquina() -> void:
	var l := await _quiosque(12)
	for par: Array in [["maquina_refrigerante", [3.4, 0, -1.6], "guarana"], ["refresqueira", [2.2, 0, -1.6], "agua"]]:
		l.colocar_peca({"id": par[0], "pos": par[1]})
		var mq: MaquinaBebida = l.pecas.filter(func(o): return is_instance_valid(o) and o.id_peca == par[0])[0]
		checar(mq.sabores.has(par[2]) and Bebidas.falta(par[2]) == "", "%s chega com a primeira carga" % par[0])
		var copos := int(Jogo.estoque_estacao["copo"])
		var k: int = mq.sabores.find(par[2])
		checar(mq.servir(k), "tira o copo e abre o bico")
		checar(await ate(func(): return float(mq.bicos[k]["t"]) >= mq.tempo_encher, 8.0) and int(Jogo.estoque_estacao["copo"]) == copos - 1, "enche o copo de %s" % par[2])
	var com := 0
	for k in 60:
		var p := Pedido.gerar(Dados.ramo("quiosque"), l._rng, Dados.clientes, false, l.receitas_possiveis(), l.sabores_disponiveis())
		com += int(p.bebida != "")
	checar(com > 8, "o freguês pede refrigerante junto (%d de 60)" % com)


## Todo mundo de praia (freguês e equipe), cadeira virada pro mar, garçom que leva até o guarda-sol.
func _praia_de_verdade() -> void:
	var l := await _quiosque(12)
	_contratar(l, ["cozinheiro", "bartender", "garcom", "atendente", "auxiliar", "gerente"])
	var farda := {}
	for f in l.funcionarios_nos:
		var m := Negocio.atual().modelo_da_equipe(str(f.dados["funcao"]), str(f.dados.get("sexo", "")))
		farda[f.dados["funcao"]] = m if ResourceLoader.exists(Visuais.caminho("personagem", m)) else "FALTA"
	checar(farda.size() == 6 and farda.values().all(func(m): return str(m).begins_with("praia_")), "equipe de uniforme de praia: %s" % [farda])
	l.abrir_loja()
	var outros := {}
	for k in 80:
		l._novo_cliente()
		for c in l.clientes:
			if is_instance_valid(c) and not c._modelo_id.begins_with("cliente_praia"):
				outros["%s/%s/%s" % [c.tipo, c._modelo_id, c.fixo.get("id", "")]] = true
		for c in l.clientes.duplicate():
			if is_instance_valid(c):
				l.esperando.erase(c)
				l.clientes.erase(c)
				c.free()
		l.recepcao.set_process(false)
	checar(outros.is_empty(), "freguês de roupa de praia (fora disso: %s)" % [outros.keys()])
	var lugares := l.lugares_livres()
	checar(lugares.size() >= 6 and lugares.all(func(x): return (x["obj"] as Node3D).global_basis.z.z > 0.2), "%d cadeiras, todas viradas pro mar" % lugares.size())
	checar(lugares.all(func(x): return l.pecas.any(func(o): return is_instance_valid(o) and str(o.id_peca).begins_with("guarda_sol") and o.global_position.distance_to(x["pos"]) < 2.2)), "e debaixo de um guarda-sol")


## Peixe e caranguejo do mar ao prato: pescou, limpou, guardou, cozinhou fresco. E o covo, jogado com calma e com pressa.
func _do_mar_ao_prato() -> void:
	var l := await _quiosque(12)
	Jogo.xp = Jogo.xp_do_nivel(12)
	Jogo.estoque_estacao["peixe_inteiro"] = 0
	Pesca.guardar({"e": "tainha", "kg": 2.0})
	var r := Pesca.limpar(0, "perfeito")
	checar(r[0] == "peixe_inteiro" and int(Jogo.estoque_estacao["peixe_inteiro"]) == int(r[1]), "tainha limpa vira %d peixes na cozinha" % int(r[1]))
	l.colocar_peca({"id": "brasa_praia", "pos": [3.0, 0, -1.6]})
	var br: EstacaoChef = l.estacoes["brasa_praia"]
	checar(br.comecar("peixe_brasa"), "vai pra brasa")
	while br.passo_atual() != "":
		br.passar("perfeito")
	for i in PratosChef.ingredientes("peixe_brasa"):
		if not br.montagem.has(i):
			br.por(i)
	var prato := br.servir()
	checar(prato.get("fresco", false) and float(prato["gorjeta_mult"]) >= 1.2, "e sai fresco, com gorjeta melhor")
	# covo
	var covo := l.get_node("LocaisPesca/beira/Covo") as Covo
	Pesca.estado()["iscas"] = {"massinha": 1, "camaraozinho": 3}
	checar(covo.texto() == Dados.t("covo_armar", {"i": Dados.t("isca_camaraozinho").to_lower()}), "o covo escolhe a melhor isca que dá")
	covo.tocar()
	checar(Covo.situacao("beira") == "agua" and Pesca.iscas("camaraozinho") == 1 and covo._boia.visible and not covo._no.visible, "armado: só a boia na água")
	checar(covo.texto().begins_with("!"), "cedo demais não puxa")
	Jogo.dia += 1
	covo._atualizar()
	checar(Covo.situacao("beira") == "pronto", "no outro dia está pronto")
	Jogo.estoque_estacao["caranguejo"] = 0
	covo.tocar()
	await esperar(0.4)
	checar(l.tem_tela_aberta(), "abre o minijogo")
	l.fechar_tela()
	checar(Covo.situacao("beira") == "pronto", "desistiu: ele continua na água")
	for pressa: bool in [false, true]:
		var m := MiniCovo.new()
		m.movel = covo.alvo
		m.local = "beira"
		covo.alvo.add_child(m)
		m.comecar()
		var grandes := m._itens.count(true)
		var t := 0.0
		while m._fase == "puxar" and t < 60.0:
			for k in 24:  # uma braçada
				m.apertado = true
				m.ponta.z = 1.0 - k * (0.13 if pressa else 0.02)
				m.andar(0.02)
				t += 0.02
			m.apertado = false
			m.andar(0.02)
		checar(m._fase == "escolher" and (m._cairam > 0) == (pressa and grandes > 1), "%s: %d de %d caíram (%.0f s)" % ["com pressa" if pressa else "com calma", m._cairam, grandes, t])
		for k in 60:
			m.andar(0.02)
		while not m._bichos.is_empty():
			var b: Dictionary = m._bichos[0]
			m.ponta = Vector3(b["no"].position.x, m.plano(), b["no"].position.z)
			m.apertar()
			m.ponta = Vector3(0.7 if b["grande"] or pressa else -0.7, m.plano(), 0.75)
			for k in 30:
				m.andar(0.02)
			m.soltar()
		if not pressa:
			checar(m._erros == 0 and int(Jogo.estoque_estacao["caranguejo"]) == grandes and Covo.situacao("beira") == "vazio", "%d caranguejos na cozinha" % grandes)
			Covo.armar("beira")
			Pesca.estado()["covos"] = {"beira": {"t": float(Jogo.dia) - 1.0, "isca": "camaraozinho"}}
		else:
			checar(m._erros > 0 and m.terminou, "filhote no balde conta erro e volta pro mar")
		m.queue_free()
	checar(int(Pesca.estado()["fresco"]["caranguejo"]) > 0, "caranguejo do covo é fresco")
	Jogo.salvar()
	checar(Jogo.carregar() and Covo.situacao("beira") == "vazio", "o save lembra do covo")


## Compra de verdade: o app do computador, o caminhão na avenida, a caixa na mão, a geladeira e o auxiliar enchendo o pote.
func _fornecedor() -> void:
	var l := await _quiosque(12)
	var j := l.jogador
	Jogo.dinheiro = 2000.0
	l.abrir_computador("estoque")
	var pc := l._tela_aberta as TelaComputador
	await esperar(0.3)
	checar(pc != null and l.tem_tela_aberta(), "o computador abre na feira do quiosque")
	for ing: String in ["alho", "limao", "copo"]:
		var antes := Jogo.dinheiro
		var tinha := int(Jogo.estoque_reserva.get(ing, 0))
		pc._comprar_ingrediente(ing)
		checar(is_equal_approx(Jogo.dinheiro, antes - Projetos.custo_caixa(ing)) and int(Jogo.estoque_reserva.get(ing, 0)) == tinha, "%s: pagou e ainda não chegou" % ing)
	l.fechar_tela()
	Engine.time_scale = 6.0
	var chegou := await ate(func(): return l.entregas.caixas.size() == 3, 40.0)
	Engine.time_scale = 1.0
	checar(chegou, "o caminhão trouxe as três caixas (%d)" % l.entregas.caixas.size())
	await esperar(1.0)
	checar(l.entregas.caixas.all(func(c): return c.global_position.y > -0.5), "e nenhuma sumiu na areia")
	for c in l.entregas.caixas.duplicate():
		c.interagir(j)
	checar(j.segura("caixa") and j.caixas().size() == 3, "empilhou as três nos braços")
	var gel: Geladeira = l.pecas.filter(func(o): return is_instance_valid(o) and o is Geladeira)[0]
	gel.interagir(j)
	checar(j.mao_vazia() and ["alho", "limao", "copo"].all(func(i): return int(Jogo.estoque_reserva.get(i, 0)) >= 1), "guardou tudo na geladeira")
	Jogo.estoque_estacao["alho"] = 1
	_contratar(l, ["auxiliar"])
	Engine.time_scale = 6.0
	var encheu := await ate(func(): return int(Jogo.estoque_estacao["alho"]) > 5, 30.0)
	Engine.time_scale = 1.0
	checar(encheu, "e o auxiliar encheu o pote (%d)" % int(Jogo.estoque_estacao["alho"]))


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
	var na_sombra := 0
	var do_garcom := {}
	var do_bar := {}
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
		for f in l.funcionarios_nos:
			if not is_instance_valid(f):
				continue
			if str(f.dados["funcao"]) == "garcom" and f.estado == "levando" and is_instance_valid(f.cliente) and f.cliente.sentado:
				do_garcom[f.cliente.numero] = true
			elif str(f.dados["funcao"]) == "bartender" and is_instance_valid(f.cliente) and f.cliente.pedido != null and f.estado == "preparando":
				do_bar[f.cliente.pedido.receita] = bool(Dados.ramo("quiosque")["cardapio"].get(f.cliente.pedido.receita, {}).get("drink", false))
		for c in l.clientes:
			if is_instance_valid(c) and c.pedido != null and not vistos.has(c.get_instance_id()) and c.estado == "comendo":
				vistos[c.get_instance_id()] = true
				na_sombra += int(c.sentado and l.pecas.any(func(o): return is_instance_valid(o) and str(o.id_peca).begins_with("guarda_sol") and o.global_position.distance_to(c.global_position) < 2.2))
				if Bebidas.receita_com_alcool(c.pedido.receita):
					com += 1
					if c.crianca:
						com += 1000
				elif PratosChef.estacao_da_receita(c.pedido.receita) == "bar_praia":
					sem += 1
		if com == 0:  # o sorteio pode não trazer nenhum: quem acaba de entrar, adulto, pede caipirinha
			for c in l.clientes:
				if is_instance_valid(c) and c.estado in ["entrando", "fila", "grupo"] and not c.crianca and c.pedido != null and not Bebidas.receita_com_alcool(c.pedido.receita):
					c.pedido.receita = "caipirinha"
					break
		if (t > 210.0 and com > 0 or t > 360.0) and Bebidas.alcool_liberado():  # no meio do dia a opção é desligada
			Acesso.definir("alcool", false, false)
	Engine.time_scale = 1.0
	print("     servidos=%d com álcool=%d sem=%d lixo=%d sujeira=%d catados=%d sacos=%d caixa=%+.0f" % [vistos.size(), com, sem, lixo_visto, l.sujeiras.size(),
		int(Jogo.contadores.get("praias_limpas", 0)), l.areia.coleta._sacos.size(), Jogo.dinheiro - antes])
	checar(fora == 0, "o dia inteiro sem mancha na areia nem lixo na cozinha (%d quadros)" % fora)
	checar(lixo_visto > 0, "os fregueses deixaram lixo")
	checar(vistos.size() >= 8 and Jogo.dinheiro > antes, "a equipe serviu (%d)" % vistos.size())
	checar(na_sombra >= 4, "de frente pro mar, debaixo do guarda-sol (%d)" % na_sombra)
	checar(do_garcom.size() >= 4, "o garçom levou até a cadeira (%d)" % do_garcom.size())
	checar(do_bar.size() >= 2 and not do_bar.values().has(false), "o bartender preparou os drinks %s" % [do_bar.keys()])
	checar(com > 0 and com < 1000, "saiu bebida com álcool, nunca pra criança (%d)" % com)
	Acesso.definir("alcool", false, false)  # se a loja fechou antes
	checar(not l.clientes.any(func(c): return is_instance_valid(c) and c.pedido != null and Bebidas.receita_com_alcool(c.pedido.receita)), "desligada a opção, ninguém mais pede")
	Acesso.definir("alcool", true, false)
	Jogo.salvar()
	var d := Jogo.dinheiro
	Jogo.dinheiro = 1.0
	checar(Jogo.carregar() and is_equal_approx(Jogo.dinheiro, d) and Jogo.layout.has("areia"), "salva e abre com a areia do dia")
