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


## A pizza em cada etapa.
func _pizza() -> void:
	var l := await abrir("lanchonete")
	var bp: BancadaPizza = l.bancada_pizza
	bp.descartar()
	l.abrir_pizza(bp)
	await quadros(50)
	bp.escolher("massa")
	await quadros(90)
	await foto("pz_1_massa")
	for ing in ["molho_tomate", "queijo", "calabresa", "calabresa", "cebola", "azeitona"]:
		bp.escolher(ing)
		await quadros(110)
	await foto("pz_2_montada")
	l.fechar_tela()
	var j := l.jogador
	j.segurar(bp.para_a_pa())
	await quadros(20)
	await foto("pz_3_pa")
	var item := j.esvaziar_mao()
	item["ponto"] = "pronto"
	bp.receber(item)
	l.abrir_pizza(bp)
	await quadros(50)
	bp.por_oregano()
	await quadros(40)
	await foto("pz_4_assada")
	(l._tela_aberta as TelaPizza)._on_cortar()
	await quadros(50)
	for k in 4:
		bp.cortar(CortePizza.reta(Vector2.from_angle(k * PI / 4.0), -Vector2.from_angle(k * PI / 4.0)))
	((l._tela_aberta as TelaPizza).palco.mini as MiniCortePizza)._por_pedacos({"a": 1})
	await quadros(30)
	await foto("pz_5_corte")
	l.fechar_tela()
	await quadros(30)
	j.receber_lanche(bp.servir())
	await quadros(30)
	await foto("pz_6_mao")
	fechar(l)
