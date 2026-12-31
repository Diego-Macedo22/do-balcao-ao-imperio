extends Node
## Fotos do quiosque de Maravela. xvfb-run godot --rendering-method gl_compatibility res://tests/prints_quiosque.tscn -- <pasta> [cidade] [cenas]
## `cidade` monta na praia de verdade; sem ela, só a loja (rápido).

var _saida := ""
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://prints_quiosque_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://prints_quiosque_%d.cfg" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	if not "cidade" in args:
		Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	RenderingServer.render_loop_enabled = false
	Jogo.novo_jogo("mina", false)
	Jogo.dia = 3
	Jogo.tutorial_feito = true
	Jogo.xp = Jogo.xp_do_nivel(12)
	Jogo.nivel = 12
	Jogo.dinheiro = 9000.0
	Imperio.comprar_terreno("praia00")
	Imperio.trocar("praia00")
	Jogo.xp = Jogo.xp_do_nivel(12)
	Jogo.nivel = 12
	for i in Dados.ramo("quiosque")["ingredientes"]:
		if not Jogo.liberados.has(i):
			Jogo.liberados.append(i)
		Jogo.estoque_estacao[i] = 20
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for cargo in ["cozinheiro", "bartender", "auxiliar", "garcom", "atendente"]:
		var c := Jogo.gerar_candidato(rng, cargo)
		c["traits"] = []
		Jogo.funcionarios.append(c)
	var l: Loja = Negocio.nova_loja()
	add_child(l)
	await _esperar(0.5)
	if "maior" in args:
		Jogo.dinheiro = 20000.0
		l.ampliar()
		l.ampliar()
	l.colocar_peca({"id": "mesa_peixe", "pos": [4.6, 0, -2.0]})
	l.colocar_peca({"id": "caixa_gelo_praia", "pos": [4.6, 0, -0.6]})
	if not "minis" in args:
		l.abrir_loja()
	Jogo.fracao_dia = 0.35
	for i in 0 if "minis" in args else 5:
		l._novo_cliente()
	l._proximo_cliente = 9999.0
	_cam = Camera3D.new()
	_cam.fov = 60
	l.add_child(_cam)
	_cam.current = true
	l.ui.visible = false
	await _esperar(1.0 if "minis" in args else (14.0 if not "cidade" in args else 20.0))
	if "minis" in args:
		await _minis(l)
		get_tree().quit()
		return
	if "areia" in args:
		await _areia(l as LojaQuiosque)
		get_tree().quit()
		return
	if "copos" in args:
		await _copos(l as LojaQuiosque)
		get_tree().quit()
		return
	if "opcoes" in args:
		l.ui.visible = true
		l.abrir_tela(TelaOpcoes.new())
		await _esperar(1.0)
		await _print("opcoes")
		get_tree().quit()
		return
	if "covo" in args:
		await _covo(l as LojaQuiosque)
		get_tree().quit()
		return
	for f in [["frente", Vector3(0.5, 2.2, 11.5), Vector3(0, 1.3, -1)], ["lado", Vector3(9.5, 3.2, 6.5), Vector3(-0.5, 0.6, 0.5)], ["cozinha", Vector3(-0.4, 1.9, 1.6), Vector3(0.8, 0.6, -3.2)],
			["mar", Vector3(0.0, 1.8, -1.2), Vector3(0.6, 0.6, 9.0)], ["alto", Vector3(-7.0, 8.0, 10.0), Vector3(0.5, 0, 1.0)], ["equipe", Vector3(1.6, 1.5, -0.2), Vector3(0.4, 0.8, -3.4)]] + ([["praia", Vector3(-14, 5.5, 2.0), Vector3(-2, 0, 14.0)], ["orla", Vector3(0, 14, -26), Vector3(0, 0, 12)], ["pesca", Vector3(3.0, 1.9, 8.0), Vector3(8, 0.9, 16)], ["letreiro", Vector3(20, 2.0, -50), Vector3(22, 1.4, -30)], ["trapiche", Vector3(25, 3.2, 7), Vector3(31, 0.4, 26)], ["costao", Vector3(-42, 2.6, 10), Vector3(-48, 0.2, 22)]] if "cidade" in args else []):
		if args.size() > 2 and args[-1] != "cidade" and not f[0] in args[-1]:
			continue
		_cam.global_position = l.to_global(f[1])
		_cam.look_at(l.to_global(f[2]))
		await _print(f[0])
	get_tree().quit()


## O lixo da areia, a lixeira de vazia a cheia, a mira da cesta, o contêiner, a bancada suja e a limpeza dela.
func _areia(l: LojaQuiosque) -> void:
	for k in 8:
		l.areia.soltar(Vector3(-0.6 + 0.55 * (k % 4), 0, 4.6 + 0.7 * (k / 4)), LixoAreia.TIPOS[k])
	var cesto := l.areia.lixeira_perto(Vector3.ZERO)
	await _foto(l, "areia_lixo", Vector3(0.2, 1.5, 7.4), Vector3(0.4, 0.1, 4.6))
	cesto.guardar(6)
	await _foto(l, "areia_lixeira", Vector3(1.6, 1.7, 6.0), Vector3(1.6, 0.5, 4.2))
	cesto.guardar(6)
	await _esperar(0.5)
	await _foto(l, "areia_cheia", Vector3(2.4, 1.5, 5.8), Vector3(1.6, 0.5, 4.2))
	cesto.tirar_saco()
	l.areia.coleta.receber_arremesso({"tipo": "saco_lixo"}, null)
	l.areia.coleta.receber_arremesso({"tipo": "saco_lixo"}, null)
	await _esperar(0.25)
	await _foto(l, "areia_coleta", Vector3(-7.6, 1.8, 0.6), Vector3(-6.0, 0.5, -3.0))
	for id: String in ["fogareiro_praia", "bar_praia"]:
		(l.estacoes[id] as EstacaoChef).suja = 1.0
	for f in l.funcionarios_nos:
		f.visible = false
	await _foto(l, "bancada_suja", Vector3(-1.8, 2.0, -1.2), Vector3(-1.8, 0.6, -3.6))
	for f in l.funcionarios_nos:
		f.visible = true
	# a mira: do lado do jogador
	var j := l.jogador
	l.ui.visible = true
	j.segurar({"tipo": "lixo_praia", "qual": "lixo_copo", "pilha": ["lixo_latinha", "lixo_coco"]})
	j.global_position = cesto.global_position + Vector3(-1.2, 0.05, 6.2)
	var v := cesto.global_position + Vector3(0, 0.8, 0) - j.camera.global_position
	j.rotation.y = atan2(-v.x, -v.z)
	j._pitch = -0.08
	j.camera.rotation.x = -0.08
	j.camera.current = true
	await _esperar(0.3)
	l.arremesso.apertar()
	await _esperar(0.25)
	await _print("cesta_aberta")
	await _esperar(maxf(PI / 2.0 / LixeiraPraia.RITMO - l.arremesso._t, 0.0))
	await _print("cesta_fechada")
	l.arremesso.soltar()
	await _esperar(1.25)
	await _print("cesta_foi")
	for id: String in ["fogareiro_praia", "bar_praia", "brasa_praia"]:
		j.esvaziar_mao()
		var e: EstacaoChef = l.estacoes[id] if l.estacoes.has(id) else l.colocar_peca({"id": id, "pos": [3.0, 0, -1.6]})
		e.preparo = {}
		e.suja = 1.0
		e._passar_pano()
		await _esperar(1.0)
		var m: MiniLimparBancada = e.get_children().filter(func(n): return n is MiniLimparBancada)[0]
		await _print("limpar_" + id)
		m.queue_free()
		l.fechar_tela()
		await _esperar(0.4)


## Os copos do bar: a prateleira esvaziando, a pia, o copo sujo e o descartável na mesa, e o minijogo passo a passo.
func _copos(l: LojaQuiosque) -> void:
	for f in l.funcionarios_nos.duplicate():
		f.queue_free()
	var bar: EstacaoChef = l.estacoes["bar_praia"]
	await _foto(l, "copos_cheia", bar.position + Vector3(0.1, 1.6, 1.3), bar.position + Vector3(0, 0.9, -0.2))
	l.copos.limpos = 3
	l.pia.receber(5, 4)
	await _foto(l, "copos_tres", bar.position + Vector3(0.8, 1.8, 1.5), bar.position + Vector3(0.8, 0.85, -0.2))
	var k := 0
	for caso: Array in [["limonada_hortela", "vidro"], ["mate_pressao", "vidro"], ["por_do_sol", "descartavel"], ["limonada_hortela", "descartavel"]]:
		var pr := PratoNaMesa.new()
		l.add_child(pr)
		pr.global_position = Vector3(-0.45 + 0.3 * k, 0.86, 0.0)
		pr.preparar(l, {"tipo": "lanche", "chef": true, "prato": caso[0], "receita": caso[0], "ingredientes": PratosChef.ingredientes(caso[0]), "arranjo": {}, "arte": {}, caso[1]: true}, null)
		if k == 1:
			pr.sujar()
		k += 1
	await _foto(l, "copos_mesa", Vector3(0, 1.4, 1.0), Vector3(0, 0.95, 0))
	l.ui.visible = true
	l.pia.interagir(l.jogador)
	await _esperar(1.0)
	await _print("lavar_0")
	var m: MiniLavarCopos = l.pia.get_children().filter(func(n): return n is MiniLavarCopos)[0]
	m.por_tecla = false
	m.set_process(false)
	var palco: PalcoMini = (l._tela_aberta as TelaMini).palco
	palco.set_process(false)
	m.apertar()
	for f in 30:
		m.ponta = m._na_escova() + Vector3(0, 0, sin(f * 0.6) * 0.03)
		m.andar(0.02)
	await _print("lavar_1")
	for f in 60:
		m.ponta = m._na_escova() + Vector3(0, 0, sin(f * 0.6) * 0.05)
		m.andar(0.02)
	for f in 16:
		m.ponta = m._bico()
		m.andar(0.02)
	await _print("lavar_2")
	for f in 60:
		m.andar(0.02)
	m.ponta = m._vaga(0) + Vector3(0, 0.1, 0)
	for f in 20:
		m.andar(0.02)
	m.soltar()
	await _esperar(0.4)
	await _print("lavar_3")


func _covo(l: LojaQuiosque) -> void:
	var covo := l.get_node("LocaisPesca/beira/Covo") as Covo
	var p := l.to_local(covo.global_position)
	await _foto(l, "covo_terra", p + Vector3(1.6, 1.5, -2.2), p + Vector3(0.6, 0.4, 0.6))
	Pesca.estado()["iscas"] = {"sardinha_corte": 9}
	covo.tocar()
	await _foto(l, "covo_agua", p + Vector3(1.6, 1.5, -2.2), p + Vector3(0.6, 0.4, 0.6))
	Pesca.estado()["covos"] = {"beira": {"t": float(Jogo.dia) - 0.9, "isca": "sardinha_corte"}}
	l.ui.visible = true
	covo.tocar()
	await _esperar(1.0)
	await _print("covo_0")
	var m: MiniCovo = covo.alvo.get_children().filter(func(n): return n is MiniCovo)[0]
	(l._tela_aberta as TelaMini).palco.set_process(false)
	m.apertado = true
	m.ponta = Vector3(0.12, m.plano(), 0.6)
	m._puxado = 4.2
	m._balanco = 0.3
	m._por_gaiola()
	await _print("covo_1")
	m._puxado = 5.0
	m.andar(0.01)
	for k in 90:
		await get_tree().process_frame
		m.andar(1.0 / 60.0)
	m.ponta = Vector3(m._bichos[0]["no"].position.x, 0, m._bichos[0]["no"].position.z)
	m.apertar()
	m.ponta.x = 0.4
	for k in 20:
		m.andar(0.02)
	await _print("covo_2")


func _foto(l: Loja, nome: String, de: Vector3, ate: Vector3) -> void:
	_cam.current = true
	_cam.global_position = l.to_global(de)
	_cam.look_at(l.to_global(ate))
	await _print(nome)


## Cada gesto novo aberto na estação, os quatro momentos da pesca, a limpeza e os pratos e copos prontos lado a lado.
func _minis(l: Loja) -> void:
	l.fechar_tela()
	l.ui.visible = true
	Jogo.maestria.clear()
	for f in l.funcionarios_nos.duplicate():
		f.queue_free()
	await _esperar(0.3)
	for est: String in ["brasa_praia", "tacho_praia"]:
		l.colocar_peca({"id": est, "pos": [3.4 if est == "brasa_praia" else 4.6, 0, -4.0]})
	await _esperar(0.3)
	var vistos := {}
	for id: String in Dados.ramo("quiosque")["cardapio"]:
		var est: EstacaoChef = l.estacoes[PratosChef.estacao_da_receita(id)]
		for passo in Dados.mundo["receitas"][id]["passos"]:
			if vistos.has(passo) or not passo in (["chope", "dosar", "pincelar", "martelar", "abanar", "polvilhar", "abafar", "mexer"] if "novos" in OS.get_cmdline_user_args() else ["descascar", "brasa", "coco", "macerar", "bater", "camadas_copo", "decorar"]):
				continue
			vistos[passo] = true
			var m := TelaChef.mini_do_passo(passo)
			m.passo = passo
			m.cfg = PratosMundo.cfg(id, passo)
			est.comecar(id)
			await _abrir(l, est, m, "mini_" + passo)
			est.preparo = {}
	if "novos" in OS.get_cmdline_user_args():
		l.abrir_chef(l.estacoes["bar_praia"])
		await _esperar(0.6)
		await _print("lista_do_bar")
		l.fechar_tela()
		await _esperar(0.2)
		await _pratos_prontos(l)
		return
	var esc := MiniEscamar.new()
	esc.especie = "pargo"
	var mesa: Array = l.pecas.filter(func(o): return o is MesaPeixe)
	await _abrir(l, mesa[0], esc, "mini_escamar")
	var alvo := l.get_node("LocaisPesca/beira/Alvo") as Node3D
	l.abrir_tela(TelaPesca.nova("beira", alvo))
	await _esperar(0.4)
	await _print("tela_pesca")
	(l._tela_aberta as TelaPesca)._mostrar("varas")
	await _esperar(0.2)
	await _print("tela_varas")
	var p := MiniPesca.new()
	await _abrir(l, alvo, p, "pesca_lancar")
	p = null
	await _pratos_prontos(l)


## Tudo que sai do quiosque, lado a lado.
func _pratos_prontos(l: Loja) -> void:
	var prato_de := func(id: String) -> Node3D:
		var est: EstacaoChef = l.estacoes[PratosChef.estacao_da_receita(id)]
		est.comecar(id)
		while not est.preparo.is_empty() and not est.preparo.get("pronto", false):
			est.passar("perfeito")
		for ing in PratosChef.ingredientes(id):
			if not est.montagem.has(ing):
				est.por(ing)
		return LancheVisual.criar_do(est.servir())
	var k := 0
	for id: String in Dados.ramo("quiosque")["cardapio"]:
		var v: Node3D = prato_de.call(id)
		l.add_child(v)
		v.position = Vector3(-1.2 + 0.34 * (k % 8), 0.8, 9.0 + 0.32 * (k / 8))
		k += 1
	var tampo := MeshInstance3D.new()
	tampo.mesh = BoxMesh.new()
	(tampo.mesh as BoxMesh).size = Vector3(3.0, 0.05, 1.5)
	tampo.position = Vector3(0, 0.77, 9.34)
	tampo.material_override = Visuais.material(Color("#C99B66"))
	l.add_child(tampo)
	l.ui.visible = false
	_cam.current = true
	_cam.fov = 40
	_cam.global_position = l.to_global(Vector3(0, 2.0, 11.2))
	_cam.look_at(l.to_global(Vector3(0, 0.82, 9.35)))
	await _esperar(0.3)
	await _print("pratos")


func _abrir(l: Loja, movel: Node3D, m: MiniJogo, nome: String) -> void:
	var t := TelaMini.new()
	t.movel = movel
	t.mini = m
	l.abrir_tela(t)
	if movel is EstacaoChef:
		(movel as EstacaoChef).mostrar_cena(false)  # como a TelaChef: a louça é do minijogo
	await _esperar(0.9)
	await _print(nome)
	if m is MiniPesca:
		m.apertar()
		m._forca = 0.85
		m.soltar()
		await _esperar(1.2)
		await _print("pesca_esperar")
		m._t = 0.0
		m.andar(0.01)
		m.apertar()
		await _esperar(0.5)
		await _print("pesca_puxar")
		m._pegou()
		await _esperar(0.8)
		await _print("pesca_pegou")
	elif "novos" in OS.get_cmdline_user_args():  # no meio do gesto
		_mexer(m)
		await _esperar(0.05)
		m.set_process(false)
		await _print(nome + "_meio")
	l.fechar_tela()
	await _esperar(0.15)


func _mexer(m: MiniJogo) -> void:
	var c := m.centro()
	for k in 60:
		m.apertado = true
		if m is MiniChope:
			m.ponta.x = c.x + 0.08
		elif m is MiniDosar:
			m.apertado = k < 38
		elif m is MiniPincelar:
			m.ponta = c + Vector3(sin(k * 0.12) * 0.1, 0.07, 0)
		elif m is MiniAbanar:
			m.ponta = c + Vector3(0.07 if k % 8 < 4 else -0.07, 0, 0.1)
		if k < 50 or not m is MiniMartelar:
			m.andar(0.03)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _print(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_saida, nome])
	RenderingServer.render_loop_enabled = false
