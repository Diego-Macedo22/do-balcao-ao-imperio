extends Node3D
## Personagens de perto, com a luz da loja: matéria da roupa, dobras, costura, cabelo.
## xvfb-run -a godot --resolution 1600x900 --rendering-method gl_compatibility res://tests/prints_gente.tscn -- <foto.png> <id,id,...> [animação] [segundos]
## Variáveis: GRAFICO (qualidade), PERTO (distância da câmera), COSTAS=1.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if OS.has_environment("GRAFICO"):
		Graficos.qualidade = OS.get_environment("GRAFICO")
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#C9B9A3")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E0")
	amb.environment.ambient_light_energy = 0.36
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.75, 0.75, 0)
	sol.light_energy = 0.6
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(20, 20)
	chao.material_override = Visuais.material(Color("#7A624C"))
	add_child(chao)
	var ids := a[1].split(",")
	var gente := []
	var t0 := Time.get_ticks_usec()
	for i in ids.size():
		var c: Node3D
		if ids[i].begins_with("+"):  # o jogador com uma peça do guarda-roupa: +terno_marinho ou +macacao+cartola
			var ap := {"corpo": i % 3, "avental_fora": true}
			for peca in ids[i].substr(1).split("+"):
				ap[str(GuardaRoupa.peca(peca)["lugar"])] = peca
			c = Aparencia.boneco("mina", ap)
		else:
			c = Visuais.modelo("personagem", ids[i], "", Vector3(0.6, 1.6, 0.6))
		add_child(c)
		gente.append(c)
		if OS.has_environment("MATERIA"):  # pinta cada peça pelo que o jogo acha que ela é
			var mi := c.find_child("body-mesh", true, false) as MeshInstance3D
			var sh := ShaderMaterial.new()
			sh.shader = Shader.new()
			sh.shader.code = "shader_type spatial; varying flat int m; void vertex(){m=int(CUSTOM0.w+.5);} void fragment(){vec3 c[9]=vec3[9](vec3(1,.6,.5),vec3(1,1,1),vec3(.1,.2,1),vec3(.4,.4,.5),vec3(.1,.8,.3),vec3(.3,.12,.02),vec3(0,0,0),vec3(1,.9,0),vec3(1,0,1)); ALBEDO=c[m]; }"
			mi.material_override = sh
		c.position.x = (i - (ids.size() - 1) / 2.0) * 1.15
		c.rotation.y += PI + 0.45 if not OS.has_environment("COSTAS") else 0.45
		if a.size() > 2:
			Visuais.animar(c, {"andar": "andando", "correr": "correndo"}.get(a[2], a[2]))
			for p: AnimationPlayer in c.find_children("*", "AnimationPlayer", true, false):
				p.advance(float(a[3]) if a.size() > 3 else 0.3)
				p.pause()
	print("montou em %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if OS.has_environment("COLUNAS"):  # muita gente: em fileiras
		var col := int(OS.get_environment("COLUNAS"))
		for i in gente.size():
			gente[i].position = Vector3((i % col - (col - 1) / 2.0) * 1.35, -1.75 * (i / col), 0)
		chao.visible = false
	var cam := Camera3D.new()
	cam.fov = 32.0
	add_child(cam)
	var d := float(OS.get_environment("PERTO")) if OS.has_environment("PERTO") else 4.2
	cam.position = Vector3(0, 1.0 + d * 0.16 if not OS.has_environment("ALVO") else float(OS.get_environment("ALVO")) + d * 0.1, d)
	cam.look_at(Vector3(0, float(OS.get_environment("ALVO")) if OS.has_environment("ALVO") else 0.72 if d > 2.5 else 0.5, 0))
	cam.make_current()
	for n in 6:
		await get_tree().process_frame
	if OS.has_environment("TEMPO"):  # quanto custa desenhar esta gente, sem placa de vídeo
		for x: Array in [["normal", true], ["normal", false], ["ultra", true], ["ultra", false], ["normal", true], ["normal", false], ["ultra", true], ["ultra", false]]:
			Roupa.desligar = x[1]
			Graficos.definir(x[0], false)
			var q := "%s %s" % [x[0], "sem roupa nova" if x[1] else "com roupa nova"]
			for n in 8:
				await get_tree().process_frame
			var t1 := Time.get_ticks_usec()
			for n in 20:
				await get_tree().process_frame
			print("%s: %.1f ms, %d triângulos, %d desenhos, %.1f MB de buffer" % [q, (Time.get_ticks_usec() - t1) / 20000.0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
