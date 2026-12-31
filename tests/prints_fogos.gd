extends Node
## A queima de fogos vista do quiosque.
## xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 --resolution 1170x540 res://tests/prints_fogos.tscn -- <pasta>


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Jogo.caminho_save = "user://prints_fogos.json"
	Dados.config["tutorial"] = false
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto (precisa de --fixed-fps)
	Jogo.novo_jogo("mina", false)
	Jogo.dia = 3
	Jogo.tutorial_feito = true
	Jogo.xp = Jogo.xp_do_nivel(12)
	Jogo.nivel = 12
	Jogo.dinheiro = 9000.0
	Imperio.comprar_terreno("praia00")
	Imperio.trocar("praia00")
	Graficos.detalhe.ligado = false
	var l: Loja = Negocio.nova_loja()
	add_child(l)
	Jogo.fracao_dia = 0.35
	for k in 900:
		await get_tree().process_frame
		if l.cidade != null and is_instance_valid(l.cidade) and l.pronta:
			break
	for k in 90:
		await get_tree().process_frame
	l.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 60
	cam.far = 600
	add_child(cam)
	var na_loja := (l.cidade as Node3D).global_transform
	var o := na_loja.affine_inverse().origin
	l.set_process(false)
	l.tempo_dia = Ritmo.duracao_dia() * 0.97
	l.ceu.definir_hora(l.hora_atual())
	cam.global_position = na_loja * Vector3(o.x + 4, 1.8, o.z - 9)
	cam.look_at(na_loja * Vector3(o.x, 34, -170))
	cam.current = true
	var f := l.find_child("QueimaFogos", true, false) as QueimaFogos
	f.set_process(false)
	f.ano = 2027
	f.get_child(-1).queue_free()  # o relógio dela
	for i in 3:
		if i == 2:
			f._escrever("2027")
		else:
			for k in 5:
				f._soltar(f._bocas[k], QueimaFogos.figura(["bola", "anel", "bola", "coracao", "estrela"][k]), Vector3(o.x + (k - 2) * 40.0, 52.0 + (k * 37 + i * 11) % 30, -170), 20.0 if k > 2 else 30.0, 3.0, k > 2, 0.0)
		f._espera = 99.0
		for k in 100 if i == 2 else 50 + i * 40:
			f._process(1.0 / 60.0)
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/fogos_%d.png" % [a[0], i])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
