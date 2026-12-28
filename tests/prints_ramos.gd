extends Node
## Prints da experiência dos ramos: porta sua, placa, janelas, pisos, roupa. Uma cena por chamada.
## xvfb-run godot --rendering-method gl_compatibility res://tests/prints_ramos.tscn -- <pasta> <cena> [ramo]

var pasta := ""
var ramo := "roupas"
var loja: Loja
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto (rodar com --fixed-fps 60)
	if a.size() > 2:
		ramo = a[2]
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://prints_ramos_%d.json" % OS.get_process_id()
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	await call(a[1])
	get_tree().quit()


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, ramo, nome])
	RenderingServer.render_loop_enabled = false


func esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func olhar(de: Vector3, para: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 65
		add_child(cam)
	cam.look_at_from_position(de, para)
	cam.make_current()


func montar(jeito := "pronta") -> void:
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina", false, ramo, {"preparo": jeito})
	Jogo.dinheiro = 9999
	loja = Negocio.atual().criar_loja()
	add_child(loja)
	await esperar(1.0)


func janelas() -> void:
	await montar()
	var r := loja.retangulo_lote()
	var z := r.position.y - 0.1
	var x := r.position.x + 1.0
	for id in ["janela_simples", "janela_alta", "janela_madeira", "janela_floreira"]:
		var t := float(Dados.peca(id)["tamanho"][0])
		x += t / 2.0
		_por(id, Vector3(x, 0, z), 0.0)
		x += t / 2.0 + 0.4
	var zz := r.position.y + 1.6
	for id in ["janela_moderna", "janela_grande", "vitrine_loja"]:
		_por(id, Vector3(r.position.x - 0.1, 0, zz), PI / 2.0)
		zz += 2.7
	_por("vitrine_toldo", Vector3(r.end.x + 0.1, 0, r.position.y + 3.0), PI / 2.0)
	loja.layout_mudou()
	await esperar(0.4)
	var c := r.get_center()
	olhar(Vector3(c.x + 1.5, 2.0, c.y + 1.0), Vector3(r.position.x + 1, 1.3, r.position.y))
	await foto("janelas_dentro")
	olhar(Vector3(r.position.x - 5, 2.4, r.position.y - 4), Vector3(c.x - 1.5, 1.2, c.y - 1))
	await foto("janelas_fora")
	olhar(Vector3(c.x, 2.0, r.end.y + 9), Vector3(c.x, 1.6, r.end.y))
	await foto("frente")


func _por(id: String, p: Vector3, giro: float) -> ObjetoLoja:
	var d := {"id": id, "pos": [p.x, 0, p.z], "giro": rad_to_deg(giro)}
	(loja.layout["pecas"] as Array).append(d)
	return loja.colocar_peca(d)


## A frente de dentro e de fora: a sua porta e a placa.
func frente() -> void:
	await montar(OS.get_cmdline_user_args()[3] if OS.get_cmdline_user_args().size() > 3 else "pronta")
	var r := loja.retangulo_lote()
	var c := r.get_center()
	olhar(Vector3(c.x, 2.0, r.end.y + 7), Vector3(c.x, 1.5, r.end.y))
	await foto("frente_rua")
	olhar(Vector3(c.x, 1.9, r.end.y - 5.5), Vector3(c.x, 1.3, r.end.y))
	await foto("frente_dentro")
	Jogo.mudar_fase("aberta")
	await esperar(1.2)
	for o in loja.pecas:
		if o is PlacaFuncionamento:
			olhar(o.position + Vector3(0.4, 1.7, -1.6), o.position + Vector3(0, 1.6, 0))
			await foto("placa_aberta")
	for o in loja.pecas:
		if o is PortaParede and Paredes.casca_da(o) != "":
			loja.jogador.global_position = o.position + Vector3(0, 0, 0.6)
			olhar(o.position + Vector3(1.2, 1.7, 3.4), o.position + Vector3(0, 1.2, 0))
			await esperar(1.0)
			await foto("porta_sua")


## Piso por quadradinhos: três materiais e uma escolha ainda na prévia.
func pisos() -> void:
	await montar()
	loja.abrir_obra()
	var m := loja.modo_obra
	m.escolher("piso")
	var r := loja.retangulo_lote()
	m.piso = "espinha_peixe"
	m.pincel.jeito = "comodo"
	m.pincel.tocar(Vector3(0, 0, r.end.y - 1), m.piso)
	m.confirmar()
	m.pincel.jeito = "area"
	m.piso = "porcelanato_grafite"
	m.pincel.arrastar(Vector3(r.position.x + 0.1, 0, r.position.y + 0.1), Vector3(r.end.x - 0.1, 0, r.position.y + 1.9), m.piso)
	m.confirmar()
	m.piso = "hidraulico"
	m.pincel.arrastar(Vector3(-1.4, 0, r.end.y - 2.2), Vector3(1.4, 0, r.end.y - 0.1), m.piso)
	m.pincel.soltar()
	m.pincel.tocar(Vector3(-2.2, 0, r.end.y - 0.7), m.piso)
	m._mostrar_piso()
	await esperar(0.8)
	await foto("pisos_obra")
	m.confirmar()
	m.fechar()
	await esperar(0.5)
	olhar(Vector3(1.5, 2.2, r.end.y - 0.6), Vector3(-1.0, 0.0, r.position.y + 2.0))
	await foto("pisos_dentro")
	print("areas ", (loja.layout["pisos_area"] as Array).size())
