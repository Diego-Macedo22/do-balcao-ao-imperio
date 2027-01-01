extends Node
## Fotos de modelos soltos num fundo liso, pra conferir o desenho: xvfb-run -a godot --fixed-fps 60 --rendering-method gl_compatibility
##   res://tests/prints_modelo.tscn -- <pasta> <pasta/id[@giro][!nó=graus]> ...   (nove por folha)


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	var pasta: String = a.pop_front()
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#CFE0DA")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF4E6")
	amb.environment.ambient_light_energy = 0.38
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, 34, 0)
	sol.light_energy = 0.62
	sol.shadow_enabled = true
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	for folha in ceili(a.size() / 9.0):
		var meus := a.slice(folha * 9, folha * 9 + 9)
		var col := mini(ceili(sqrt(meus.size())), 3)
		var lin := ceili(meus.size() / float(col))
		var nos: Array = []
		for i in meus.size():
			var partes: PackedStringArray = str(meus[i]).split("!")
			var nome := partes[0].get_slice("@", 0)
			var m := (load("res://assets/modelos/%s.glb" % nome) as PackedScene).instantiate() as Node3D
			for p in partes.slice(1):
				var n := m.find_child(p.get_slice("=", 0), true, false) as Node3D
				if n != null:
					n.rotation_degrees.y = float(p.get_slice("=", 1))
			var b := Forma.medida(m)
			print("%s  %s  de %s" % [nome, b.size.snappedf(0.001), b.position.snappedf(0.001)])
			var f := 1.0 / maxf(b.size.length(), 0.001) * 1.25
			var g := Node3D.new()
			m.position = -b.get_center() * f
			m.scale *= f
			g.add_child(m)
			g.rotation_degrees.y = float(partes[0].get_slice("@", 1)) if partes[0].contains("@") else 0.0
			add_child(g)
			g.position = Vector3((i % col - (col - 1) / 2.0) * 1.35, 0, (i / col - (lin - 1) / 2.0) * 1.55)
			nos.append(g)
		cam.position = Vector3(0, 2.6, 2.4).normalized() * maxf(lin * 1.35, col * 0.95) * 1.25
		cam.look_at(Vector3.ZERO)
		for k in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/modelos_%d.png" % [pasta, folha])
		for g in nos:
			g.free()
	get_tree().quit()
