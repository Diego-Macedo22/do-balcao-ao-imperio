extends Node
## A praia nas quatro qualidades, do deck, da beira e de longe.
## xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 --resolution 1170x540 res://tests/prints_praia.tscn -- <pasta> [qualidades...]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Jogo.caminho_save = "user://prints_praia.json"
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
	print("quiosque na cidade: ", na_loja.affine_inverse().origin)
	var o := na_loja.affine_inverse().origin
	for q in (a.slice(1) if a.size() > 1 else Graficos.QUALIDADES):
		Graficos.definir(q)
		var i := 0
		for c: Array in [[Vector3(o.x + 6, 2.6, o.z + 6), Vector3(o.x - 6, 0.0, o.z - 14)], [Vector3(o.x + 8, 1.7, -86), Vector3(o.x - 10, -0.4, -104)], [Vector3(o.x, 16, -50), Vector3(o.x - 10, -2, -150)]]:
			cam.global_position = na_loja * c[0]
			cam.look_at(na_loja * c[1])
			cam.current = true
			RenderingServer.render_loop_enabled = true
			for k in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], q, i])
			RenderingServer.render_loop_enabled = false
			i += 1
	get_tree().quit()
