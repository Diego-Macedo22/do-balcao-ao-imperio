extends Node3D
## Folhas de contato do provador: as peças nos clientes de verdade.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --resolution 1600x900 --rendering-method gl_compatibility res://tests/prints_estilo.tscn -- <pasta> <lugar>[:costas] ... | look:<id,id:tom,...>

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#C9B9A3")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E0")
	amb.environment.ambient_light_energy = 0.42
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.75, 0.6, 0)
	sol.light_energy = 0.65
	sol.shadow_enabled = true
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 26.0
	add_child(cam)
	cam.make_current()
	var adultos := Traje.adultos()
	if OS.has_environment("MASC"):
		adultos = ["cliente_normal_9"]
	var looks := []
	var nomes := []
	var costas := OS.has_environment("COSTAS")
	for x in a.slice(1):
		if x.begins_with("look:"):
			var l := {}
			for p in x.trim_prefix("look:").split(","):
				var q := p.split(":")
				l = Estilo.por(l, q[0], int(q[1]) if q.size() > 1 else 0)
			looks.append(l)
			nomes.append("look")
		else:
			var tons := x.ends_with("*")
			for id: String in Estilo.dados()["pecas"]:
				var d := Estilo.peca(id)
				if d["lugar"] == x.trim_suffix("*"):
					for t in ((d["tons"] as Array).size() if tons else 1):
						var l := Estilo.por({}, id, t)
						looks.append(l)
						nomes.append(id)
	var col := int(OS.get_environment("COL")) if OS.has_environment("COL") else 8
	var lin := int(OS.get_environment("LIN")) if OS.has_environment("LIN") else 3
	var pag := 0
	while pag * col * lin < looks.size():
		var gente := []
		for i in col * lin:
			var k := pag * col * lin + i
			if k >= looks.size():
				break
			var modelo := str(adultos[k % adultos.size()])
			var c := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6))
			c.set_meta("traje_fem", not PedidoCabelo.masculino(modelo))
			add_child(c)
			Traje.vestir(c, looks[k])
			c.position = Vector3((i % col - (col - 1) / 2.0) * 1.28, -1.72 * (i / col), 0)
			c.rotation.y += PI + 0.35 if not costas else 0.35
			Visuais.animar(c, "parado")
			for p: AnimationPlayer in c.find_children("*", "AnimationPlayer", true, false):
				p.advance(0.3)
				p.pause()
			var r := Label3D.new()
			r.text = nomes[k] + ("\n" + modelo.trim_prefix("cliente_normal") if OS.has_environment("QUEM") else "")
			r.font_size = 40
			r.pixel_size = 0.0028
			r.position = c.position + Vector3(0, -0.10, 0.3)
			r.modulate = Color.BLACK
			r.outline_size = 0
			add_child(r)
			gente.append_array([c, r])
		var alto := 1.72 * lin
		cam.position = Vector3(0, 0.75 - 1.72 * (lin - 1) / 2.0 + 0.5, maxf(alto, 1.28 * col * 9.0 / 16.0) / (2.0 * tan(deg_to_rad(13.0))) + 0.4)
		cam.look_at(Vector3(0, 0.66 - 1.72 * (lin - 1) / 2.0, 0))
		for n in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], pag])
		for g in gente:
			g.queue_free()
		pag += 1
	get_tree().quit()
