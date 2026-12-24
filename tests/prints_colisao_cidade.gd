extends Node
## Prints da cidade na altura do olho: a base dos prédios no chão e, com "caixas", os colisores em vermelho.
## xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_colisao_cidade.tscn -- <pasta> <sufixo> [caixas] [só estes nomes...]

## nome, modelo, qual deles, distância da câmera (m, a partir da frente do modelo), lado (m), altura do olho
const ALVOS := [["estadio", "estadio", 0, 14.0, 30.0, 1.7], ["estadio_longe", "estadio", 0, 70.0, 40.0, 6.0],
	["shopping", "predio_rival_shopping", 0, 14.0, 16.0, 1.7], ["shopping_longe", "predio_rival_shopping", 0, 130.0, 10.0, 12.0],
	["condominio", "casa_escandinava", 30, 9.0, 6.0, 1.7], ["condominio_longe", "casa_escandinava", 30, 110.0, 20.0, 14.0],
	["casa_americana", "casa_americana", 3, 7.0, 5.0, 1.7], ["casa_brasileira", "casa_brasileira", 25, 7.0, 5.0, 1.7],
	["predio", "predio_artdeco", 5, 9.0, 6.0, 1.7], ["mansao", "mansao_colonial", 4, 9.0, 7.0, 1.7],
	["igreja", "igreja_barroca", 0, 10.0, 8.0, 1.7], ["casa_do_jogador", "casa_do_jogador", 0, 8.0, 10.0, 1.7],
	["predio_cima", "predio_artdeco", 5, 9.0, 6.0, 14.0], ["estadio_cima", "estadio", 0, 14.0, 30.0, 14.0], ["casa_cima", "casa_americana", 3, 5.0, 4.0, 10.0],
	["frente_da_loja", "", 0, 9.0, 7.0, 1.7],
	["rua_arvores", "arvore", 700, 9.0, 5.0, 2.2]]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "user://prints_cidade"
	var sufixo := args[1] if args.size() > 1 else "x"
	DirAccess.make_dir_recursive_absolute(pasta)
	get_window().size = Vector2i(1280, 720)
	Graficos.definir("equilibrado", false)
	Jogo.caminho_save = "user://save_prints_colisao.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	for c in loja.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 65
	cam.far = 2000
	loja.add_child(cam)
	cam.current = true
	var cidade := loja.cidade
	if "caixas" in args:
		_desenhar_caixas(cidade)
	var so := args.slice(2)
	so.erase("caixas")
	for a in ALVOS:
		if not so.is_empty() and not a[0] in so:
			continue
		if a[1] == "":  # a nossa loja, vista da rua
			cam.global_position = Vector3(a[4], a[5] - 0.25, 13.0 + a[3])
			cam.look_at(Vector3(0, 1.0, 9.0))
			await _fotografar(pasta, a[0], sufixo)
			continue
		var xf := _lugar(cidade, a[1], a[2])
		var caixa := _caixa_de(cidade, a[1])
		var alvo := xf * Vector3(caixa.get_center().x, 0, caixa.end.z)
		cam.global_position = xf * Vector3(caixa.get_center().x + a[4], a[5], caixa.end.z + a[3])
		cam.look_at(alvo + Vector3(0, minf(a[5], 2.0) * 0.7 if a[5] < 4.0 else 2.0, 0))
		await _fotografar(pasta, a[0], sufixo)
	get_tree().quit()


func _fotografar(pasta: String, nome: String, sufixo: String) -> void:
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, nome, sufixo])
	print("print ", nome, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " chamadas, ",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triângulos")


func _lugar(c: Cidade, tipo: String, n: int) -> Transform3D:
	var no := c.find_child(tipo, true, false) as Node3D
	if no != null:
		return no.global_transform
	var lista := []
	for mmi: MultiMeshInstance3D in c.find_children(tipo + "_*", "MultiMeshInstance3D", true, false):
		for i in mmi.multimesh.instance_count:
			lista.append(mmi.global_transform * mmi.multimesh.get_instance_transform(i))
	return lista[mini(n, lista.size() - 1)]


func _caixa_de(c: Cidade, tipo: String) -> AABB:
	var no := c.find_child(tipo, true, false) as MeshInstance3D
	if no != null:
		return no.mesh.get_aabb()
	return (c.find_children(tipo + "_*", "MultiMeshInstance3D", true, false)[0] as MultiMeshInstance3D).multimesh.mesh.get_aabb()


func _desenhar_caixas(c: Cidade) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.1, 0.1, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for corpo: StaticBody3D in c.find_children("*", "StaticBody3D", true, false):
		for dono in corpo.get_shape_owners():
			for i in corpo.shape_owner_get_shape_count(dono):
				var forma := corpo.shape_owner_get_shape(dono, i)
				if forma is ConcavePolygonShape3D:
					continue  # o chão
				var mi := MeshInstance3D.new()
				mi.mesh = _malha_da_forma(forma)
				mi.material_override = mat
				mi.visibility_range_end = 90.0
				corpo.add_child(mi)
				mi.transform = corpo.shape_owner_get_transform(dono)


func _malha_da_forma(f: Shape3D) -> Mesh:
	if f is BoxShape3D:
		var b := BoxMesh.new()
		b.size = (f as BoxShape3D).size
		return b
	if f is CylinderShape3D:
		var c := CylinderMesh.new()
		c.height = (f as CylinderShape3D).height
		c.top_radius = (f as CylinderShape3D).radius
		c.bottom_radius = c.top_radius
		c.radial_segments = 12
		return c
	var st := SurfaceTool.new()  # prisma: os lados
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := (f as ConvexPolygonShape3D).points
	for i in range(0, p.size(), 2):
		var j := (i + 2) % p.size()
		for v in [p[i], p[i + 1], p[j + 1], p[i], p[j + 1], p[j]]:
			st.add_vertex(v)
	return st.commit()
