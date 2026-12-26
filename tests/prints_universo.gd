extends Node
## Fotos das novidades: menu, laboratório, Mod Menu, carregamento, início da carreira, bancada e fachadas.
## xvfb-run godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_universo.tscn -- pasta parte[,parte]
## Sem placa de vídeo o quadro desenhado custa 0,3 s: só desenha perto da foto (precisa de --fixed-fps; tirar se entrar partícula de GPU).

var pasta := "/tmp"
var _n := 0


func quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await quadros(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	Jogo.caminho_save = "user://prints_universo.json"
	Laboratorio.save = "user://prints_universo_lab.json"
	Dados.config["tutorial"] = false
	RenderingServer.render_loop_enabled = false
	for p in args[1].split(","):
		await call("_" + p)
	get_tree().quit()


func _menu() -> void:
	var m: Node = load("res://src/main.gd").new()
	add_child(m)
	await quadros(200)
	await foto("menu")
	m._abrir_laboratorio(m._menu.get_parent())
	await quadros(30)
	await foto("laboratorio")
	m.queue_free()
	await quadros(3)


func abrir(ramo: String) -> Loja:
	Laboratorio.comecar(ramo)
	var l := Negocio.nova_loja()
	add_child(l)
	await quadros(30)
	return l


func fechar(l: Loja) -> void:
	remove_child(l)
	l.free()
	Laboratorio.sair()


func _mods() -> void:
	var l := await abrir("lanchonete")
	await foto("hud_mods")
	TelaMods.abrir(l)
	await quadros(30)
	await foto("mods")
	(l._tela_aberta as TelaMods)._busca.text = "pizza"
	(l._tela_aberta as TelaMods)._mostrar()
	await quadros(5)
	await foto("mods_busca")
	fechar(l)


func _carga() -> void:
	for r in Negocio.todos():
		var c := Carregamento.abrir(get_tree(), r, "Duet Centro", ["Ontem: 12 clientes"])
		c.valor = 0.62
		await quadros(60)
		await foto("carga_" + r)
		c.free()


## Cada minijogo da bancada no meio do jogo: `-- pasta oficina <ramo> [serviço...]`
func _oficina() -> void:
	var args := OS.get_cmdline_user_args()
	Laboratorio.comecar(args[2])
	if not Jogo.layout["pecas"].any(func(p): return p["id"] == "bancada_servico"):
		Jogo.layout["pecas"].append({"id": "bancada_servico", "pos": [1.6, 0, 0.6]})
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await quadros(20)
	var b := l.bancada_servico()
	for id: String in (args.slice(3) if args.size() > 3 else Servicos.do_ramo().keys()):
		var t := Servicos.criar(id, 0.0)
		for i in t["passos"].size():
			var um := t.duplicate()
			um["passos"] = [t["passos"][i]]
			var robo := RoboOficina.new()
			add_child(robo)
			robo.tela = b.abrir(null, um)
			await quadros(45)
			var fim := [false]
			(func():
				await robo.jogar()
				fim[0] = true).call()
			var n := 0
			while not fim[0] and n < 70 and (not is_instance_valid(robo.tela.palco) or robo.tela.palco.mini.progresso() < 0.45):
				n += 1
				await quadros(1)
			await foto("of_%s_%d" % [id, i])
			robo.free()
			l.fechar_tela()
			await quadros(30)
	fechar(l)


## A frente de cada loja vista da rua.
func _frente() -> void:
	for r in ["lanchonete", "esportes"]:
		var l := await abrir(r)
		l.hud.visible = false
		var c := Camera3D.new()
		l.add_child(c)
		var z := l.retangulo_lote().end.y
		c.position = Vector3(3.2, 2.0, z + 8.5)
		c.look_at(Vector3(0, 1.9, z))
		c.current = true
		await quadros(10)
		await foto("frente_" + r)
		fechar(l)


func _pessoas() -> void:
	var h := HBoxContainer.new()
	add_child(h)
	for s in ["mina", "masculino"]:
		for f in ["cozinheiro", "atendente", "garcom", "vendedor"]:
			Jogo.personagem = s
			var r := RetratoChef.criar(Vector2(150, 340))
			h.add_child(r)
			if f != "cozinheiro":
				r._corpo.queue_free()
				var m := Visuais.modelo("personagem", Jogo.modelo_funcionario(f, "m" if s == "masculino" else "f"), "", Vector3(0.6, 1.6, 0.6), {})
				m.rotation.y = 0
				r._palco.add_child(m)
				Visuais.animar(m, "feliz", "parado")
	await quadros(40)
	await foto("pessoas")
	h.free()


## Os quatro passos do começo da carreira.
func _inicio() -> void:
	var args := OS.get_cmdline_user_args()
	var t := TelaInicio.new()
	add_child(t)
	var ramos: Array = args[2].split(",") if args.size() > 2 else ["lanchonete"]
	if ramos[0] == "lanchonete":
		await quadros(70)
		await foto("ini_1_mina")
		t.personagem = "masculino"
		t.aparencia = {"corpo": 1, "pele": "#8A5138", "cabelo": "#2B2730", "camisa": "#3E9A78", "avental": "#F2B33D"}
		t.mostrar(0)
		await quadros(70)
		await foto("ini_1_marco")
	for r: String in ramos:
		t.ramo = r
		for k in [1, 2, 3]:
			t.mostrar(k)
			await quadros(75)
			await foto("ini_%s_%d" % [r, k + 1])
	t.mostrar(2)
	t._noite = true
	t._fachada()
	await quadros(60)
	await foto("ini_%s_noite" % ramos[-1])
	t.free()


## A pizza em cada etapa, feita pelo robô com o mouse.
func _pizza() -> void:
	var l := await abrir("lanchonete")
	var bp: BancadaPizza = l.bancada_pizza
	bp.descartar()
	var robo := RoboPizza.new()
	add_child(robo)
	l.abrir_pizza(bp)
	robo.tela = l._tela_aberta
	await quadros(50)
	await foto("pz_0_bancada")
	robo.por("massa")
	await quadros(76)
	await foto("pz_1_massa")
	while robo.no_palco() or not bp.tem("massa") or bp.animando:
		await quadros(1)
	await quadros(30)
	robo.por("molho_tomate")
	await quadros(105)
	await foto("pz_2_molho")
	while robo.no_palco() or not bp.tem("molho_tomate"):
		await quadros(1)
	await quadros(30)
	robo.por("queijo")
	await quadros(105)
	await foto("pz_3_queijo")
	while robo.no_palco() or not bp.tem("queijo"):
		await quadros(1)
	await quadros(30)
	for ing in ["calabresa", "calabresa", "cebola", "azeitona"]:
		bp.escolher(ing)
		await quadros(110)
	await foto("pz_4_montada")
	l.fechar_tela()
	var j := l.jogador
	j.segurar(bp.para_a_pa())
	await quadros(25)
	await foto("pz_5_pa")
	var forno: FornoPizza = l.forno_pizza
	var outra := j.segurando.duplicate(true)
	forno.colocar(j.esvaziar_mao())
	forno.colocar(outra)
	await quadros(60)
	forno.pizzas[0]["t"] = forno.tempo() * 0.8
	forno.pizzas[1]["t"] = forno.tempo() * 0.2
	j.global_position = forno.to_global(Vector3(0, 0, 1.5))
	j.global_position.y = 0.05
	j.rotation.y = forno.global_rotation.y
	j.camera.rotation.x = -0.25
	j._pitch = -0.25
	await quadros(20)
	await foto("pz_6_forno")
	forno.pizzas[0]["t"] = forno.tempo() + 0.1
	await quadros(3)
	bp.receber(forno.tirar(forno.pizzas[0]))
	l.abrir_pizza(bp)
	robo.tela = l._tela_aberta
	await quadros(50)
	bp.por_oregano()
	await quadros(60)
	await foto("pz_7_assada")
	await robo.cortar(8)
	await quadros(20)
	robo.servir()
	await quadros(82)
	await foto("pz_8_levando")
	while robo.no_palco():
		await quadros(1)
	await quadros(30)
	await foto("pz_9_mao")
	var mesas := get_tree().get_nodes_in_group(Superficie.GRUPO)
	var lanche := j.esvaziar_mao()
	lanche["bebida"] = "cola"
	var prato := PratoNaMesa.new()
	l.add_child(prato)
	prato.preparar(l, lanche, null)
	prato.global_position = Vector3(0, 0.62, 0)
	for m in l.find_children("*", "Mesa", true, false):
		prato.global_position = (m as Node3D).global_position + Vector3(0, 0.66, 0)
		break
	j.global_position = prato.global_position + Vector3(0, -0.6, 1.1)
	j.rotation.y = 0.0
	j.camera.rotation.x = -0.6
	j._pitch = -0.6
	await quadros(30)
	await foto("pz_10_mesa")
	fechar(l)
