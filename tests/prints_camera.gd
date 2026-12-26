extends Node
## Prints das câmeras da partida com gente perto de porta e parede, pra conferir as proporções de cada vista.
## xvfb-run -s "-screen 0 2400x1200x24" godot --rendering-method gl_compatibility --fixed-fps 60 res://tests/prints_camera.tscn -- <pasta> [primeira,inclinada,cima] [gente|moto|porta]

var loja: Loja
var pasta := "user://prints_camera"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	var vistas := a[1].split(",") if a.size() > 1 else PackedStringArray(["primeira", "inclinada", "cima"])
	DirAccess.make_dir_recursive_absolute(pasta)
	get_window().size = Vector2i(1600, 720)
	Jogo.caminho_save = "user://prints_camera_%d.json" % OS.get_process_id()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Dados.config["tutorial"] = false
	Jogo.nivel = 8
	Jogo.dinheiro = 90000.0
	# uma parede no meio do salão com portas de vários modelos
	var pecas: Array = Jogo.layout.get("pecas", [])
	loja = Loja.new()
	add_child(loja)
	await _espera(0.6)
	pecas = loja.layout["pecas"]
	for d in [["porta_madeira", -5.5], ["parede", -4.5], ["porta_gala", -3.0], ["parede", -1.5], ["porta_vidro", -0.5]]:
		var e := {"id": d[0], "pos": [d[1], 0, 3.0], "giro": 0.0}
		pecas.append(e)
		loja.colocar_peca(e)
	loja.layout_mudou()
	var j := loja.jogador
	var z := loja.z_cozinha()
	var porta := Vector3.ZERO
	for o in loja.pecas:
		if o is PortaParede and o.id_peca == "parede_porta":
			porta = o.position
	if "gente" in a:
		await _com_gente(vistas)
		get_tree().quit()
		return
	if "porta" in a:
		await _porta_da_rua(vistas)
		get_tree().quit()
		return
	if "moto" in a:
		j.global_position = loja.moto.global_position + Vector3(0.8, 0.1, 0)
		loja.moto.interagir(j)
		for v in vistas:
			loja.camera_jogo.trocar(v)
			await _espera(2.5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/moto_%s.png" % [pasta, v])
		get_tree().quit()
		return
	for v in vistas:
		loja.camera_jogo.trocar(v)
		for l in [["cozinha", porta + Vector3(0, 0, 1.2), 0.0], ["portas", Vector3(-3.0, 0, 4.3), 0.0], ["atras", Vector3(-3.0, 0, 1.6), PI], ["entrada", Vector3(0, 0, loja.retangulo_lote().end.y - 1.2), PI], ["rua", Vector3(0, 0, loja.retangulo_lote().end.y + 2.2), 0.0]]:
			j.global_position = l[1] + Vector3(0, 0.05, 0)
			j.rotation.y = l[2]
			loja.camera_jogo.giro = 0.0
			await _espera(1.4)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, v, l[0]])
	get_tree().quit()


func _espera(s: float) -> void:
	RenderingServer.render_loop_enabled = false  # só desenha o que vai ser fotografado (precisa de --fixed-fps 60)
	await get_tree().create_timer(s).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame


## Loja aberta com equipe e fregueses: um print a cada tanto, com o jogador atrás do balcão.
func _com_gente(vistas: PackedStringArray) -> void:
	for f in ["cozinheiro", "atendente", "garcom"]:
		Jogo.contratar({"id": "p_" + f, "nome": f.capitalize(), "trait": "cantor", "funcao": f, "salario": 30.0})
	loja.abrir_loja()
	loja.jogador.global_position = Vector3(1.0, 0.05, 1.2)
	for i in 8:
		await _espera(7.0)
		for v in vistas:
			loja.camera_jogo.trocar(v)
			await _espera(1.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/gente_%d_%s.png" % [pasta, i, v])


## A porta de aço parada em quatro alturas: de dentro, da calçada e de baixo do rolo (nos olhos), e nas outras vistas.
func _porta_da_rua(vistas: PackedStringArray) -> void:
	var p := loja.porta
	var frente := p.global_position
	for v in vistas:
		loja.camera_jogo.trocar(v)
		var lugares := [["dentro", Vector3(0.9, 0, -2.6), 0.0, 0.12], ["rua", Vector3(-0.8, 0, 3.0), 0.0, 0.12], ["rolo", Vector3(0.75, 0, -0.95), 0.0, 0.75]] if v == "primeira" \
			else [["dentro", Vector3(0, 0, -1.8), PI, 0.0], ["rua", Vector3(0.6, 0, 1.8), 0.0, 0.0]]
		for l in lugares:
			loja.jogador.global_position = frente + (l[1] as Vector3) + Vector3(0, 0.05, 0)
			var olha: Vector3 = -(l[1] as Vector3)
			loja.jogador.rotation.y = atan2(-olha.x, -olha.z)
			loja.jogador.camera.rotation.x = l[3]
			for k in [0.0, 0.35, 0.7, 1.0]:
				p._por(k)
				loja.camera_jogo.giro = l[2]
				await _espera(1.0)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/porta_%s_%s_%d.png" % [pasta, v, l[0], int(k * 100)])
