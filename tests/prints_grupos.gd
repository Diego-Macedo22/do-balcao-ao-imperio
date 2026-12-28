extends Node
## Conferência visual dos grupos, da mesa VIP e dos móveis novos.
## xvfb-run -a godot --rendering-method gl_compatibility res://tests/prints_grupos.tscn -- <pasta> modelos,moveis,grupo,vip

var _saida := "user://prints"
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_saida = args[0] if args.size() > 0 else _saida
	var quais: PackedStringArray = (args[1] if args.size() > 1 else "moveis,grupo,vip").split(",")
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://prints_grupos_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	for q in quais:
		if has_method("_ver_" + q):
			await call("_ver_" + q)
	get_tree().quit()


func _palco() -> Node3D:
	var p := Node3D.new()
	add_child(p)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#CFE3EA")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.55
	p.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, -30, 0)
	sol.light_energy = 1.0
	p.add_child(sol)
	_cam = Camera3D.new()
	p.add_child(_cam)
	_cam.current = true
	return p


## Todos os fregueses comuns, com número e altura: pra escolher adulto, criança e VIP.
func _ver_modelos() -> void:
	var p := _palco()
	var ids := Cliente.modelos_do_tipo("normal") + ["cliente_apressado", "cliente_exigente"]
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 9.6
	_cam.position = Vector3(7.0, -3.6, 12)
	for i in ids.size():
		var m := Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		p.add_child(m)
		m.position = Vector3((i % 11) * 1.4, -(i / 11) * 2.9, 0)
		m.rotation.y = PI if m.name != "Placeholder" else 0.0
		m.rotation.y = PI
		var l := Label3D.new()
		l.text = "%s\n%.2f" % [str(ids[i]).trim_prefix("cliente_"), Vitrine.caixa_de(m).end.y]
		l.font_size = 40
		l.position = m.position + Vector3(0, -0.35, 0)
		p.add_child(l)
	await _print("modelos")
	p.queue_free()


func _ver_moveis() -> void:
	var p := _palco()
	_cam.fov = 38
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(30, 30)
	chao.material_override = StandardMaterial3D.new()
	(chao.material_override as StandardMaterial3D).albedo_color = Color("#D8B48A")
	p.add_child(chao)
	var x := -4.2
	for d in [["mesa_familia", 6, "cadeira_madeira"], ["mesa_grande", 8, "cadeira_fofa"], ["mesa_vip", 5, "cadeira_vip"]]:
		var t: Array = Dados.peca(d[0])["tamanho"]
		var m := Visuais.modelo("decoracao", d[0], "", Vector3(t[0], t[1], t[2]))
		p.add_child(m)
		x += float(t[0]) / 2.0
		m.position = Vector3(x, 0, 0)
		var lados := int(d[1]) / 2
		for k in int(d[1]):
			var c := Visuais.modelo("decoracao", d[2], "", Vector3(0.48, 1.05, 0.48))
			p.add_child(c)
			var z: float = float(t[2]) / 2.0 + 0.32
			if d[0] == "mesa_vip" and k == 4:
				c.position = m.position + Vector3(float(t[0]) / 2.0 + 0.32, 0, 0)
				c.rotation.y = -PI / 2
				continue
			c.position = m.position + Vector3((k % lados - (lados - 1) / 2.0) * 0.62, 0, z if k < lados else -z)
			c.rotation.y = PI if k < lados else 0.0
		x += float(t[0]) / 2.0 + 1.1
	_cam.position = Vector3(0.2, 3.6, 7.6)
	_cam.look_at(Vector3(0.2, 0.3, 0))
	await _print("moveis")
	_cam.fov = 26
	_cam.position = Vector3(6.4, 1.8, 4.2)
	_cam.look_at(Vector3(3.6, 0.55, 0))
	await _print("moveis_vip")
	p.queue_free()


func _print(nome: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
