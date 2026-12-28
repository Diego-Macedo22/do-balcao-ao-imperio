extends "res://tests/prints_vida.gd"
## Fotos do estacionamento e do drive-thru construídos pelo jogador.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_patio.tscn -- pasta parte[,parte] [ramo] [toque]


func _montar(com_drive := true, com_vagas := true, extras := true) -> void:
	Jogo.xp = Jogo.xp_do_nivel(14)
	Jogo.nivel = 14
	Jogo.dinheiro = 90000.0
	Conversas.calado = true
	Dados.config["cartao_receita_nova"] = false
	for ing in Dados.produtos:
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao()
		Jogo.estoque_reserva[ing] = 60
	if com_drive:
		l.drive.instalar()
	var g := l.patio.grade.copia()
	if com_drive and com_vagas:  # a volta curta, pra sobrar lugar do lado
		g.faixa.assign([])
		for q in [Vector2i(g.nx, 0), Vector2i(g.nx, g.nz), Vector2i(-1, g.nz), Vector2i(-1, 0)]:
			g.levar_faixa(q)
	if com_vagas:
		var e := g.estacionamento()
		g = e if e != null else g
	if extras:
		if com_drive:
			var i := g.faixa.find(Vector2i(g.nx, 3))
			g.por_objeto(g.faixa[i], "totem_digital")
			g.por_objeto(g.faixa[i - 1], "painel_menu")
		if com_vagas:
			var v0: Vector2i = g.vagas()[0]["q"]
			var via := v0 - GradePatio.DIR[int(g.vagas()[0]["d"])]
			g.por_objeto(Vector2i(via.x, 0), "placa_patio")
			g.por_objeto(Vector2i(via.x, g.nz), "poste_patio")
			g.por_objeto(Vector2i(via.x, 1), "jardineira_patio")
	l.layout[GradePatio.CHAVE] = g.gravar()
	l.layout_mudou()
	l.abrir_loja()
	l._proximo_cliente = 9999.0


func _cam(de: Vector3, alvo: Vector3, nome: String) -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 55.0
	c.global_position = de
	c.look_at(alvo)
	c.current = true
	await foto(nome)
	c.queue_free()
	l.jogador.camera.current = true
	await quadros(2)


func _encher(segundos: float) -> void:
	l.drive._proximo = 0.0
	for k in int(segundos * 60.0):
		await get_tree().process_frame
		if k % 200 == 0 and l.clientes.size() < 8:
			l._numero_cliente += 1
			l._entrar(Pedido.gerar(Dados.ramo(Jogo.ramo), l._rng, Dados.clientes, false, l.receitas_possiveis(), [], []), "normal", {})
		l.drive._proximo = minf(l.drive._proximo, 5.0)
		var a := l.drive.no_totem()
		if a != null and a.na_fase > 2.0:
			l.drive.anotar(a, "jogador")


func _tudo() -> void:
	_montar()
	await olhar(Vector3(0, 0, 12.0), Vector3(12, 0.8, 4))
	await _encher(55.0)
	await _cam(Vector3(21, 15, 26), Vector3(6, 0, 2), "tudo_alto")
	await foto("tudo_hud")
	await _cam(Vector3(9.4, 1.7, 14.6), Vector3(12, 0.6, 2), "vagas")
	await _cam(Vector3(7.8, 1.9, 9.6), Vector3(5.2, 1.0, 3.0), "totem")
	print(l.patio.visitas.map(func(x): return x.estado), l.drive.carros.map(func(x): return x.estado))


func _fila() -> void:
	_montar(true, false)
	var g := l.patio.grade.copia()
	g.obj.clear()
	g.faixa = g.volta_comprida()
	g.por_objeto(Vector2i(g.nx, 4), "totem_digital")
	l.layout[GradePatio.CHAVE] = g.gravar()
	l.layout_mudou()
	await olhar(Vector3(0, 0, 12.0), Vector3(12, 0.8, 4))
	await _encher(75.0)
	await _cam(Vector3(17, 11, 19), Vector3(6, 0, 1), "fila")


func _noite() -> void:
	_montar()
	await olhar(Vector3(0, 0, 12.0), Vector3(12, 0.8, 4))
	await _encher(30.0)
	l.tempo_dia = 0.93 * Ritmo.duracao_dia()
	await viver(2.0)
	await _cam(Vector3(17, 8, 20), Vector3(8, 0, 3), "noite")


func _obra() -> void:
	_montar(false, false, false)
	Jogo.fase = "fechada"
	l.clientes.clear()
	print("obra: ", l.motivo_obra(), l.abrir_obra())
	await quadros(30)
	var o: ModoObra = l.modo_obra
	o.escolher("patio")
	await quadros(60)
	await foto("obra_vazia")
	o.pincel_patio.modelo("estacionamento")
	o._mostrar_patio()
	await quadros(20)
	await foto("obra_vagas")
	o.confirmar()
	o.pincel_patio.peca = "vaga"
	o.pincel_patio.tocar(l.patio.grade.centro(Vector2i(-3, 3)))
	o._mostrar_patio()
	await quadros(10)
	await foto("obra_nao_pode")
