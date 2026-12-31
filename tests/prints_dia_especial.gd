extends Node
## A loja num dia especial: bandeirinhas na testeira e a rua a caráter. xvfb-run -a godot --path . --fixed-fps 60 --rendering-method gl_compatibility
## res://tests/prints_dia_especial.tscn -- <pasta> <ramo> <dia especial>


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Laboratorio.save = "user://prints_dia.json"
	Laboratorio.comecar(a[1])
	var eventos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/eventos.json"))
	var est: String = eventos[a[1]].filter(func(e): return e["id"] == a[2])[0]["estacao"]
	Jogo.layout["pecas"].append({"id": est, "pos": [0, 0, -30], "giro": 0})
	while EventosRamo.hoje().get("id", "") != a[2]:
		Jogo.dia += 1
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	for k in 20:
		await get_tree().process_frame
	CmdGerais.encher(l)
	Varal.atualizar(l)
	l.abrir_loja()
	for k in 7:
		l._novo_cliente()
	for k in 60 * 9:
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 60
	add_child(cam)
	var r := l.retangulo_lote()
	for f: Array in [["frente", Vector3(r.get_center().x + 2.5, 2.2, r.end.y + 6.0), Vector3(r.get_center().x, 1.6, r.end.y)], ["dentro", Vector3(r.end.x - 0.9, 2.1, r.end.y - 1.0), Vector3(r.get_center().x - 1.0, 0.7, r.get_center().y)]]:
		cam.look_at_from_position(f[1], f[2])
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], a[2], f[0]])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
