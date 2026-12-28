extends Node
## Prints da operação Next Level, por assunto. xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_next.tscn -- <pasta> <assunto...>

var _saida := "user://next"
var loja: Loja


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	if args.size() > 0:
		_saida = args.pop_front()
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_next_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	if not ("moto" in args and not "pose" in OS.get_cmdline_user_args()):
		Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.dia = 3
	Jogo.tutorial_feito = true
	if "demo" in args:
		Jogo.aplicar_demo()
	loja = Loja.new()
	add_child(loja)
	await esperar(0.6)
	for a in args:
		if has_method("p_" + a):
			await call("p_" + a)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
	print("print ", nome)


func cliente_no_balcao() -> Cliente:
	if Jogo.fase != "aberta":
		loja.abrir_loja()
	loja._novo_cliente()
	loja._proximo_cliente = 999.0
	var c: Cliente = loja.clientes[-1]
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	await esperar(0.3)
	return c


## Atender por cima do balcão, nas três câmeras.
func p_balcao() -> void:
	var c := await cliente_no_balcao()
	var j := loja.jogador
	j.global_position = Vector3(loja.ponto_pedido.x + 0.3, 0.05, -0.95)
	j.rotation.y = PI
	await esperar(0.3)
	print("OLHOS ", j.acao_atual)
	await foto("balcao_olhos")
	for v in ["inclinada", "cima"]:
		loja.camera_jogo.trocar(v)
		await esperar(0.9)
		print(v, " ", j.acao_atual, " alvo ", j.alvo)
		await foto("balcao_" + v)
	c = null
	loja.camera_jogo.trocar("primeira")


## Boné, chapéu, capacete e mochila acompanhando a animação (4 quadros de cada, de perto).
func p_bone() -> void:
	loja.ui.visible = false
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.current = true
	cam.fov = 48
	cam.global_position = Vector3(0, 1.3, 6.4)
	cam.look_at(Vector3(0, 0.95, 3.0))
	var ids := ["funcionario_atendente", "funcionario_atendente_m", "funcionario_zelador", "funcionario_cozinheiro", "funcionario_cozinheiro_m", "funcionario_entregador", "funcionario_zelador_f"]
	var nos := []
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		loja.add_child(m)
		m.position = Vector3(-2.7 + i * 0.9, 0, 3.2)
		m.rotation.y = 0.5
		nos.append(m)
	Acessorios.por_chapeu(nos[1], "chef")
	for anim in ["andando", "sentado", "pegando", "feliz", "correndo"]:
		for m in nos:
			Visuais.animar(m, anim, "parado")
		await esperar(0.37)
		await foto("bone_" + anim)
	for m in nos:
		m.queue_free()
	cam.queue_free()
	loja.ui.visible = true


func camera_livre(de: Vector3, para: Vector3, fov := 55.0) -> Camera3D:
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.fov = fov
	cam.global_position = de
	cam.look_at(para)
	cam.current = true
	return cam


## O canto da limpeza: onde está e como fica na obra.
func p_limpeza() -> void:
	loja.ui.visible = false
	var cam := camera_livre(Vector3(2.4, 1.7, -3.3), Vector3(4.3, 0.6, -2.0))
	await esperar(0.3)
	await foto("limpeza")
	cam.queue_free()
	loja.ui.visible = true


## Obra com a loja aberta e o canto da limpeza sendo mudado.
func p_obra() -> void:
	var c := await cliente_no_balcao()
	loja.anotar_pedido(c, "jogador")
	loja._novo_cliente()
	loja._proximo_cliente = 999.0
	await esperar(5.0)
	loja.abrir_obra()
	var m := loja.modo_obra
	await esperar(0.4)
	m._selecionar(loja.suporte_vassoura, false)
	m._arrastar_peca(Vector3(-3.5, 0, 6.4))
	await esperar(0.5)
	await foto("obra_limpeza_ok")
	m._arrastar_peca(Vector3(-0.2, 0, 6.4))
	await esperar(0.2)
	await foto("obra_limpeza_nao")
	m.cancelar_selecao()
	var mesa: ObjetoLoja = c.assento.get("mesa")
	if mesa != null:
		m._avisar_ocupado(mesa, "obra_uso_cliente")
		await esperar(0.15)
		await foto("obra_ocupada")
	m.fechar()


## A moto: parada, em reta, em curva, dos olhos, inclinada, de cima e de lado.
func p_moto() -> void:
	var j := loja.jogador
	var m := loja.moto
	await esperar(1.5)
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	await esperar(0.9)
	if not "pose" in OS.get_cmdline_user_args():
		await foto("moto_olhos_parada")
	loja.ui.visible = false
	var cj := loja.camera_jogo
	cj._montar_corpo()
	cj.modo = "inclinada"
	cj.set_process(false)
	cj._corpo.visible = true
	var cam := camera_livre(j.global_position + Vector3(0, 1.0, 2.6), j.global_position + Vector3(0, 0.75, 0), 45.0)
	for pose in [["lado", Vector3(0.2, 1.0, 3.0), 0.0], ["tras", Vector3(-2.2, 1.6, 1.4), 0.0], ["frente", Vector3(2.4, 1.3, 1.4), 0.0], ["curva", Vector3(3.0, 1.2, 0.3), 0.45]]:
		cam.global_position = j.global_position + pose[1]
		cam.look_at(j.global_position + Vector3(0.1, 0.8, 0))
		m.inclinacao = pose[2]
		for n in 30:
			m._inclina.rotation.z = -m.inclinacao
			m._direcao.rotation.y = -float(pose[2]) * 0.7
			m.inclinacao = pose[2]
			m.sentar_corpo(cj._corpo)
			await get_tree().process_frame
		await foto("moto_pose_" + pose[0])
	cam.queue_free()
	cj.set_process(true)
	cj.modo = "primeira"
	cj._corpo.visible = false
	loja.ui.visible = true
	j.camera.current = true
	if "pose" in OS.get_cmdline_user_args():
		return
	j.global_position = Vector3(-4.0, 0.1, 14.6)
	j.rotation.y = -PI / 2.0
	j.mover_toque = Vector2(0, -1)
	await esperar(1.6)
	print("km/h ", m.kmh())
	await foto("moto_olhos_reta")
	j.mover_toque = Vector2(0.8, -0.6)
	await esperar(0.6)
	await foto("moto_olhos_curva")
	print("inclina ", m.inclinacao, " guidao ", m.guidao, " v ", m.velocidade)
	for v in ["inclinada", "cima"]:
		m._zerar()
		j.global_position = Vector3(-14.0, 0.1, 14.6)
		j.rotation.y = -PI / 2.0
		loja.camera_jogo.trocar(v)
		j.mover_toque = Vector2(0, -1)
		await esperar(1.8)
		await foto("moto_%s_reta" % v)
		j.mover_toque = Vector2(-0.9, -0.7)
		await esperar(0.55)
		await foto("moto_%s_curva" % v)
		print(v, " km/h ", m.kmh(), " inclina ", m.inclinacao)
	j.mover_toque = Vector2.ZERO


## Montagem do lanche: silhueta, longe, quase, no lugar e depois de soltar (mouse de mentira).
func p_mira() -> void:
	Jogo.aplicar_demo()
	for ing in ["queijo", "alface", "bacon", "tomate"]:
		Jogo.estoque_estacao[ing] = 8
	await esperar(0.2)
	var b: BancadaMontagem = loja.find_children("*", "", true, false).filter(func(n): return n is BancadaMontagem)[0]
	b.montagem = ["pao"]
	b.desvios = [Vector2.ZERO]
	b.adicionar_carne("ponto")
	b.montar_cubas()
	b._atualizar_pilha()
	loja.abrir_montagem(b)
	await esperar(0.8)
	var t := loja.ui.find_children("*", "", true, false).filter(func(n): return n is TelaMontagem)
	var modo: ModoBancada = b.get_node("ModoBancada")
	print(t.size(), " ", modo.ingredientes)
	await foto("mira_0")
	for caso in [["queijo", 0.05, "longe"], ["alface", 0.026, "quase"], ["bacon", 0.0, "certo"]]:
		if not modo.ingredientes.has(caso[0]):
			continue
		for k in modo._potes.size():
			if modo._potes[k]["ing"] == caso[0]:
				modo._pegar(k)
		if caso[2] == "longe":
			await esperar(0.2)
			await foto("mira_1_pegou")
		var c := modo.centro_mira() + Vector3(caso[1], 0, caso[1] * 0.4)
		var px := modo._na_tela(c)
		get_viewport().warp_mouse(px)
		var ev := InputEventMouseMotion.new()
		ev.position = px
		ev.global_position = px
		Input.parse_input_event(ev)
		await esperar(0.35)
		await foto("mira_2_" + str(caso[2]))
		modo.clicar(get_viewport().get_mouse_position())
		await esperar(0.35)
		await foto("mira_3_" + str(caso[2]))
		await esperar(0.5)


## Cozinha em uso: balão nos olhos e de cima, tamanho das comidas, prato na mesa.
func p_balao() -> void:
	Jogo.aplicar_demo()
	for ing in ["carne", "frango", "linguica", "peixe", "asinha", "batata"]:
		Jogo.estoque_estacao[ing] = 20
	var j := loja.jogador
	loja.colocar_peca({"id": "fogao", "pos": [-2.75, 0, -3.5]})
	await esperar(0.3)
	for e in loja.find_children("*", "StaticBody3D", true, false):
		if e is Fogao:
			e.colocar_carne(null, "frango")
			e.colocar_carne(null, "linguica")
			e.carnes[0]["lados"] = [e.tempo_lado() + 1.0, 0.0]
		elif e is Chapa:
			for i in e.lugares():
				e.colocar_carne()
			var l: float = e.tempo_lado()
			e.carnes[0]["lados"] = [1.0, 0.0]
			e.carnes[1]["lados"] = [l + 1.0, 0.0]
			e.carnes[2]["lados"] = [l + 1.0, l + 0.5]
			e.carnes[3]["lados"] = [l + e.margem() + 1.0, l]
		elif e is Fritadeira:
			e.por_batata(null, false)
			e.cestos[0]["segundos"] = e.tempo_fritar() * 0.6
			if e.cestos.size() > 1:
				e.por_asinhas()
		elif e is FornoPizza:
			e.colocar({"coberturas": ["massa", "molho_tomate", "queijo", "calabresa"], "ponto": "cru", "seed": 3})
	var alvo := loja.chapa as Node3D
	j.segurar({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo", "alface"], "pontos_carne": ["ponto"], "fritas": "", "bebida": "", "extra": ""})
	j.global_position = alvo.to_global(Vector3(0, 0.1, 1.15))
	j.rotation.y = alvo.global_rotation.y
	j._pitch = -0.45
	j.camera.rotation.x = -0.45
	await esperar(0.5)
	await foto("balao_olhos")
	loja.camera_jogo.trocar("inclinada")
	await esperar(0.9)
	await foto("balao_inclinada")
	loja.camera_jogo.trocar("cima")
	await esperar(0.9)
	await foto("balao_cima")
	loja.camera_jogo.trocar("primeira")
	await esperar(0.9)
	var fo := loja.find_children("*", "StaticBody3D", true, false).filter(func(e): return e is FornoPizza or e is Fogao)
	for e in fo:
		j.global_position = e.to_global(Vector3(0, 0.1, 1.5))
		j.rotation.y = e.global_rotation.y
		j._pitch = -0.2
		j.camera.rotation.x = -0.2
		await esperar(0.5)
		await foto("balao_" + ("fogao" if e is Fogao else "forno"))


## Corte da pizza (rode com `demo`): riscando, 8 pedaços, desigual e a nota.
func p_corte() -> void:
	Jogo.aplicar_demo()
	var bp := loja.bancada_pizza
	bp.receber({"coberturas": ["massa", "molho_tomate", "queijo", "calabresa", "cebola", "azeitona"], "ponto": "pronto", "fatiada": false, "oregano": true, "seed": 5})
	var ped := Pedido.new()
	ped.receita = "pizza_portuguesa"
	ped.pedacos = 8
	ped.numero = 7
	loja.tickets.append(ped)
	var j := loja.jogador
	j.global_position = loja.ponto_da_peca(bp, "ponto_uso")
	loja.abrir_pizza(bp)
	await esperar(0.6)
	await foto("corte_0_bancada")
	var tela := loja._tela_aberta as TelaPizza
	tela._on_cortar()
	await esperar(1.6)
	var mini := tela.palco.mini as MiniCortePizza
	var arrastar := func(de: Vector2, ate: Vector2, nome := ""):
		var c := tela.palco._cam
		var a := c.unproject_position(mini.to_global(BancadaPizza.LUGAR_PIZZA + Vector3(de.x * MiniCortePizza.R, 0.012, de.y * MiniCortePizza.R)))
		var b := c.unproject_position(mini.to_global(BancadaPizza.LUGAR_PIZZA + Vector3(ate.x * MiniCortePizza.R, 0.012, ate.y * MiniCortePizza.R)))
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = a
		tela.palco.entrada(e)
		tela.palco._mouse = b
		await esperar(0.25)
		if nome != "":
			await foto(nome)
		e = e.duplicate()
		e.pressed = false
		e.position = b
		tela.palco.entrada(e)
		await esperar(1.6)
	await arrastar.call(Vector2(-0.95, 0.3), Vector2(0.5, -0.2), "corte_1_riscando")
	await arrastar.call(Vector2(-0.3, -0.95), Vector2(0.3, 0.9))
	await foto("corte_2_quatro")
	await arrastar.call(Vector2(-0.8, -0.5), Vector2(0.8, 0.45))
	await arrastar.call(Vector2(0.45, -0.9), Vector2(-0.5, 0.8))
	await foto("corte_3_oito")
	while tela.palco.mini._ocupado:
		await esperar(0.1)
	tela.palco._confirmar()
	await esperar(0.9)
	await foto("corte_4_nota")
	while tela.palco != null:
		await esperar(0.1)
	await foto("corte_5_volta")
	bp.pizza["cortes"] = [CortePizza.reta(Vector2(-1, 0.5), Vector2(1, 0.45)), CortePizza.reta(Vector2(0.55, -1), Vector2(0.6, 1))]
	bp._redesenhar()
	tela._on_cortar()
	mini = tela.palco.mini
	mini.quer = 4
	tela.palco._por_mouse = false
	await esperar(0.6)
	await foto("corte_6_teclado")
	tela.palco._confirmar()
	await esperar(0.5)
	await foto("corte_7_desigual")


## Estação do Chef (rode com `demo`): escolha, cada minijogo no meio e o prato pronto.
func p_chef() -> void:
	ModoTeste.encher()
	var est := loja.estacao_chef
	var j := loja.jogador
	j.global_position = loja.ponto_da_peca(est, "ponto_uso")
	est.asinhas = ["ponto", "ponto", "ponto", "ponto"]
	for r in ["prato_feito", "canja"]:
		var p := Pedido.new()
		p.receita = r
		p.numero = 3 + loja.tickets.size()
		loja.tickets.append(p)
	loja.abrir_chef(est)
	await esperar(1.2)
	await foto("chef_00_escolha")
	var estado := func(id: String, passo: int, pronto_ate: Array, extra := {}):
		est.preparo = {}
		est.asinhas = ["ponto", "ponto", "ponto", "ponto"]
		est.comecar(id)
		est.preparo["passo"] = passo
		est.preparo["montagem"] = pronto_ate
		est.preparo.merge(extra, true)
		(loja._tela_aberta as TelaChef)._seguir()
		await esperar(1.0)
	var palco := func() -> PalcoMini: return (loja._tela_aberta as TelaChef).palco
	var legumes := ["batata", "cenoura", "abobora"]
	await estado.call("sopa_legumes", 0, ["batata"])
	await foto("chef_01_panela")
	await estado.call("sopa_legumes", 1, legumes.duplicate(), {"mexido": 0.45})
	var m: MiniJogo = palco.call().mini
	m.apertado = true
	palco.call()._por_mouse = false
	m._vel = 3.0
	await esperar(0.3)
	await foto("chef_02_mexer")
	await estado.call("sopa_legumes", 2, legumes.duplicate(), {"mexido": 1.0})
	m = palco.call().mini
	palco.call()._apertar()
	m._nivel = 0.6
	await esperar(0.25)
	await foto("chef_03_concha")
	m.apertado = false
	await estado.call("sopa_legumes", 3, legumes.duplicate())
	m = palco.call().mini
	for k in 3:
		m._pontos[k]["q"] = 1.1
		MiniJogo.pintar(m._pontos[k]["no"], Mira.COR_PERFEITO)
	await foto("chef_04_verde")
	await estado.call("tilapia_grelhada", 0, [])
	await foto("chef_05_sal")
	await estado.call("tilapia_grelhada", 1, [], {"fogo": {"ing": "tilapia", "lados": [6.0, 0.0], "baixo": 0, "notas": []}})
	await foto("chef_06_grelha")
	await estado.call("bacon_crocante", 0, [])
	for k in 4:
		est.preparo["tiras"][k]["t"] = [3.0, 7.3, 5.8, 10.5][k]
	await esperar(0.2)
	await foto("chef_07_bacon")
	await estado.call("prato_feito", 1, ["bife", "arroz"], {"pontos": ["ponto"]})
	await foto("chef_08_empratar")
	await estado.call("asinhas_barbecue", 0, ["asinha", "asinha", "asinha", "asinha"])
	m = palco.call().mini
	m._cobriu = 0.5
	PratosChef.molhar(m._asinhas, 0.5)
	await foto("chef_09_sacudir")
	for id in ["sopa_legumes", "canja", "tilapia_grelhada", "bacon_crocante", "prato_feito", "asinhas_barbecue"]:
		await estado.call(id, 9, PratosChef.ingredientes(id).duplicate(), {"pronto": true, "pontos": ["ponto", "ponto", "ponto", "ponto"]})
		await foto("chef_1_" + id)


## Cachorro-quente: riscando ketchup e mostarda, e o resultado na bancada e na mão.
func p_bisnaga() -> void:
	ModoTeste.encher()
	var b := loja.bancada
	var j := loja.jogador
	j.global_position = loja.ponto_da_peca(b, "ponto_uso")
	b.montagem = ["pao_hotdog"]
	b.desvios = [Vector2.ZERO]
	b.receber_espera("salsicha", ["ponto"])
	b.escolher("salsicha")
	loja.abrir_montagem(b)
	await esperar(0.9)
	var tela := loja._tela_aberta as TelaMontagem
	for molho in ["ketchup", "mostarda"]:
		tela._riscar_molho(molho)
		await esperar(1.6)
		await foto("bisnaga_%s_0" % molho)
		var palco := tela.palco
		var m := palco.mini
		var g := RiscoMolho.guia(molho, 80)
		palco._por_mouse = false
		m.ponta = Vector3(g[0].x, m.plano(), g[0].y)
		m.apertado = true
		m.apertar()
		palco.set_process(false)
		for k in g.size():
			m.ponta = Vector3(g[k].x, m.plano(), g[k].y + sin(k * 0.7) * 0.0015)
			m.andar(0.016)
			if k == 48:
				palco._atualizar_cartao()
				await foto("bisnaga_%s_1" % molho)
		m.apertado = false
		m.soltar()
		palco.set_process(true)
		while tela.palco != null:
			await esperar(0.2)
		await esperar(0.6)
	await foto("bisnaga_z_bancada")
	tela._on_embrulhar()
	await esperar(0.8)
	await foto("bisnaga_z_mao")


## Pratos do chef na mão (1ª e 3ª pessoa) e na mesa, com o cliente comendo.
func p_pratos() -> void:
	ModoTeste.encher()
	var j := loja.jogador
	var feito := func(id: String) -> Dictionary:
		var est := loja.estacao_chef
		est.preparo = {}
		est.asinhas = ["ponto", "ponto", "ponto", "ponto"]
		est.comecar(id)
		est.preparo["montagem"] = PratosChef.ingredientes(id).duplicate()
		est.preparo["pontos"] = ["ponto", "ponto", "ponto", "ponto"] if id in ["bacon_crocante", "asinhas_barbecue"] else ["ponto"]
		est.preparo["pronto"] = true
		return est.servir()
	j.global_position = Vector3(1.0, 0.0, 2.6)
	j.rotation.y = PI
	for id in ["prato_feito", "canja"]:
		j.segurar(feito.call(id))
		await esperar(0.6)
		await foto("pratos_mao_" + id)
		j.esvaziar_mao()
	var c := ModoTeste.pedir(loja, "prato_feito")
	loja._proximo_cliente = 9999.0
	await esperar(0.3)
	c.interagir(j)
	if not c.assento.is_empty():
		var p: Vector3 = c.assento["pos"]
		c.global_position = p
		c._rota.clear()
		await esperar(0.6)
		c.receber_lanche(feito.call("prato_feito"), 1.0)
		var cam := Camera3D.new()
		add_child(cam)
		var m: Vector3 = (c.assento["mesa"] as Node3D).global_position
		var d := Vector3(m.x - p.x, 0, m.z - p.z)
		cam.look_at_from_position(m + d * 0.9 + Vector3(0.35, 1.75, 0.5), p + d * 0.5 + Vector3(0, 0.85, 0), Vector3.UP)
		loja.hud.visible = false
		cam.fov = 45.0
		cam.current = true
		await esperar(3.0)
		await foto("pratos_mesa_0")
		if is_instance_valid(c.prato):
			c.prato.comer(0.6)
		await esperar(0.6)
		await foto("pratos_mesa_1")


## App Cardápio, passaporte, dia temático na fachada, dica contextual e mão fantasma.
func p_cardapio() -> void:
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	for id in ["onigiri", "carbonara", "feijoada"]:
		Jogo.maestria[id] = {"onigiri": 7, "carbonara": 31, "feijoada": 16}[id]
	Jogo.selos = {"japao": 7, "italia": 9, "brasil": 3, "mexico": 1}
	Jogo.cardapio_fora = ["x_bacon"]
	loja.abrir_computador("cardapio")
	await esperar(0.8)
	await foto("cardapio_1")
	(loja._tela_aberta as TelaComputador)._mostrar_aba("passaporte")
	await esperar(0.5)
	await foto("cardapio_2_passaporte")
	loja.fechar_tela()
	Jogo.evento_dia = {"tema": "italia", "tema_servidos": 2}
	Varal.atualizar(loja)
	var cam := Camera3D.new()
	loja.add_child(cam)
	cam.global_position = loja.porta.global_position + Vector3(1.5, 2.4, 7.5)
	cam.look_at(loja.porta.global_position + Vector3(0, 1.8, 0))
	cam.fov = 60
	cam.current = true
	await esperar(0.6)
	await foto("cardapio_3_varal")
	cam.queue_free()
	loja.camera_jogo.trocar("primeira")


func p_dicas() -> void:
	Dados.config["tutorial"] = true
	loja._proximo_cliente = 9999.0
	var j := loja.jogador
	var d := loja.dicas
	loja.criar_sujeira()
	d._pausa = 0.0
	await esperar(1.6)
	print("SETA ", d._seta.visible, d._seta.global_position, " borda ", d._borda.visible, d._borda.position, " cam ", get_viewport().get_camera_3d().global_position, " alvo na tela ", get_viewport().get_camera_3d().unproject_position(d._seta.global_position))
	await foto("dica_1_sujeira")
	j.rotation.y += PI
	await esperar(0.3)
	await foto("dica_2_borda")
	d.dispensar()
	Jogo.dicas_vistas["sujeira"] = true
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	var est: EstacaoChef = loja.estacoes["estacao_doces"]
	est.comecar("brigadeiro")
	loja.abrir_chef(est)
	await esperar(1.5)
	await esperar(1.6)
	await foto("mao_1_mexer")
	(loja._tela_aberta as TelaChef).palco._por_mouse = false
	await esperar(0.6)
	await foto("mao_2_teclado")
	loja.fechar_tela()
	est.preparo["passos"].pop_front()
	est.preparo["passos"].pop_front()
	loja.abrir_chef(est)
	await esperar(2.9)
	await foto("mao_3_empanar")
	loja.fechar_tela()
	d._abrir("obra", "novo")
	await esperar(1.0)
	await foto("dica_3_obra")


## Telas com os ingredientes e pratos novos: estoque, melhorias, livro de receitas e teste de pratos.
func p_telas() -> void:
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	for a in ["estoque", "melhorias"]:
		loja.abrir_computador(a)
		await esperar(0.6)
		await foto("tela_" + a)
		loja.fechar_tela()
		await esperar(0.1)
	loja.abrir_receitas(false)
	await esperar(0.6)
	var tela := loja._tela_aberta as TelaReceitas
	await foto("tela_livro_1")
	tela._mostrar("lamen")
	await esperar(0.4)
	await foto("tela_livro_2")


## Conversas com escolha, turma, lousa, balanço explicado, mural do caderninho e a pergunta do "novo jogo".
func p_conversas() -> void:
	Jogo.dia = 6
	Escola.dispensar()
	Jogo.rival = {"aberto": 1, "vitorias": 0, "jogada": "boato"}
	for cv in ["recomenda", "bruno_carona", "bigode_pao"]:
		CmdBairro.conversa(loja, cv)
		loja._proximo_cliente = 999.0
		var c: Cliente = loja.clientes[-1]
		c.global_position = loja.ponto_pedido
		c._rota.clear()
		c.ja_estava(loja._rng)
		c.estado = "balcao"
		if cv == "recomenda":
			loja.jogador.global_position = loja.ponto_pedido - loja.frente_balcao * 1.9
			loja.jogador.look_at(loja.ponto_pedido + Vector3.UP * 0.05, Vector3.UP)
			await esperar(1.2)
			await foto("cv_balao")
		c.interagir(loja.jogador)
		await esperar(0.8)
		await foto("cv_" + cv)
		(loja._tela_aberta as TelaFregues).responder(0)
		loja.fechar_tela()
		await esperar(0.5)
		if cv == "recomenda":
			await foto("cv_resposta")
		loja._tirar_da_loja(c)
		loja.clientes.erase(c)
		c.queue_free()
	loja.chegar_turma(3)
	for c in loja.clientes:
		c.ja_estava(loja._rng)
	loja._atualizar_filas()
	await esperar(4.0)
	await foto("cv_turma")
	Caderninho.abrir(loja)
	await esperar(0.8)
	await foto("cv_caderninho")
	loja.fechar_tela()
	Jogo.registro["atendidos"] = 14
	Jogo.registro["vendas"] = 212.0
	Jogo.registro["clientes"] = [{"nome": "Bia", "receita": "classico", "nota": 5.0, "etapas": {"espera": 5.0, "ponto": 5.0, "montagem": 5.0}}, {"nome": "Caio", "receita": "x_salada", "nota": 2.0, "etapas": {"espera": 1.0, "ponto": 5.0, "montagem": 1.0}},
		{"nome": "Rute", "receita": "classico", "nota": 3.0, "caro": true, "etapas": {"espera": 5.0, "ponto": 5.0, "montagem": 5.0}}]
	Jogo.registro["perdidos"] = 2
	Jogo.preco_mult = 1.4
	var b := TelaBalanco.new()
	b.loja = loja
	loja.abrir_tela(b)
	await esperar(2.5)
	await foto("cv_balanco")
	loja.fechar_tela()
	CmdBairro.lousa(loja)
	await esperar(1.2)
	await foto("cv_lousa")
	loja.fechar_tela()
	Jogo.salvar()
	remove_child(loja)
	loja.queue_free()
	var main := (load("res://src/main.tscn") if ResourceLoader.exists("res://src/main.tscn") else load(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	var m := main.instantiate()
	add_child(m)
	await esperar(1.5)
	m.call("_confirmar_novo", (m.get("_menu") as Node).get_parent())
	await esperar(0.6)
	await foto("cv_novo")


## Vó e tio (modelos da Duet): de pé no balcão, de lado, e sentados comendo.
func p_familia() -> void:
	if Jogo.fase != "aberta":
		loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 45
	loja.add_child(cam)
	var x := -0.8
	for id in ["vo", "tio"]:
		var c := loja._entrar(Escola.pedido(id), "normal", Escola.pessoa(id))
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.global_position = Vector3(x, 0.05, 2.0)
		c.rotation.y = PI  # de frente pra câmera
		x += 1.6
	cam.global_position = Vector3(0, 1.3, 5.2)
	cam.look_at(Vector3(0, 0.75, 2.0))
	cam.current = true
	await esperar(3.5)
	await foto("fam_frente")
	cam.global_position = Vector3(2.6, 1.6, 4.2)
	cam.look_at(Vector3(0, 0.75, 2.0))
	await foto("fam_lado")
	for c: Cliente in loja.clientes:
		c.estado = "esperando"
		print(c.fixo["familia"], " reservou ", loja.reservar_assento(c))
		c.global_position = c.assento["pos"]
		c._sentar()
		await esperar(0.3)
		print("  sentado ", c.sentado, " modelo ", c._corpo_sentado)
		var alvo := c.global_position + Vector3.UP * 0.75
		for outro: Cliente in loja.clientes:
			outro.visible = outro == c
		var meio := Vector3(0, alvo.y, 1.5) - alvo  # sempre do lado do salão, nunca de dentro da parede
		cam.global_position = alvo + meio.normalized() * 1.9 + Vector3.UP * 0.6
		cam.look_at(alvo)
		await foto("fam_mesa_" + str(c.fixo["familia"]))
