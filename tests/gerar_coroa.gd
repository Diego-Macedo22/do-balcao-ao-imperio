extends Node
## Gera a coroa do nível 15: o modelo (assets/modelos/produtos/uniforme/chapeu_coroa.glb) e o ícone do vestiário.
## Rodar duas vezes, com `godot --headless --import` no meio (a segunda fotografa o modelo importado):
## xvfb-run godot --rendering-driver opengl3 res://tests/gerar_coroa.tscn [-- icone]

const MODELO := "res://assets/modelos/produtos/uniforme/chapeu_coroa.glb"
const ICONE := "res://assets/ui/icones/interface/chapeu_coroa.png"
const PONTAS := 7
const RAIO := 0.135


func _ready() -> void:
	if OS.get_cmdline_user_args().has("icone"):
		await _icone()
	else:
		_modelo()
	get_tree().quit()


func _modelo() -> void:
	var raiz := Node3D.new()
	raiz.name = "chapeu_coroa"
	add_child(raiz)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := PONTAS * 6
	for i in passos:  # a faixa que sobe em pontas, com parede por dentro e por fora
		var a0 := TAU * i / passos
		var a1 := TAU * (i + 1) / passos
		_faixa(st, a0, a1, 0.0, 0.0, _alto(i, passos), _alto(i + 1, passos), RAIO, RAIO + 0.018)
	raiz.add_child(_no(st, "coroa", Color("#F2C04A"), 0.35, raiz))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		_faixa(st, TAU * i / 28.0, TAU * (i + 1) / 28.0, -0.005, -0.005, 0.03, 0.03, RAIO + 0.004, RAIO + 0.006)
	raiz.add_child(_no(st, "aro", Color("#D99A2B"), 0.4, raiz))
	for i in PONTAS:
		var a := TAU * i / PONTAS
		_bola(raiz, Vector3(cos(a), 0, sin(a)) * (RAIO + 0.018) + Vector3(0, 0.152, 0), 0.017, Color("#FFF4DC"))
		var b := a + PI / PONTAS
		_bola(raiz, Vector3(cos(b), 0, sin(b)) * (RAIO + 0.008) + Vector3(0, 0.045, 0), 0.016, [Color("#D8342B"), Color("#2E8B80")][i % 2])
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	doc.append_from_scene(raiz, estado)
	print("modelo ", error_string(doc.write_to_filesystem(estado, ProjectSettings.globalize_path(MODELO))))


func _alto(i: int, passos: int) -> float:
	var t := absf(fposmod(float(i) / passos * PONTAS, 1.0) - 0.5) * 2.0  # 1 na ponta, 0 no vale
	return lerpf(0.07, 0.145, t * t)


func _faixa(st: SurfaceTool, a0: float, a1: float, b0: float, b1: float, c0: float, c1: float, r_baixo: float, r_cima: float) -> void:
	var d0 := Vector3(cos(a0), 0, sin(a0))
	var d1 := Vector3(cos(a1), 0, sin(a1))
	for lado: float in [1.0, -1.0]:
		var e := 0.0 if lado > 0.0 else -0.01
		var p := [d0 * (r_baixo + e) + Vector3(0, b0, 0), d1 * (r_baixo + e) + Vector3(0, b1, 0), d1 * (r_cima + e) + Vector3(0, c1, 0), d0 * (r_cima + e) + Vector3(0, c0, 0)]
		for k: int in ([0, 1, 2, 0, 2, 3] if lado > 0.0 else [0, 2, 1, 0, 3, 2]):
			st.set_normal((d0 if k in [0, 3] else d1) * lado)
			st.add_vertex(p[k])
	var topo := [d0 * r_cima + Vector3(0, c0, 0), d1 * r_cima + Vector3(0, c1, 0), d1 * (r_cima - 0.01) + Vector3(0, c1, 0), d0 * (r_cima - 0.01) + Vector3(0, c0, 0)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.add_vertex(topo[k])


func _no(st: SurfaceTool, nome: String, cor: Color, aspero: float, _raiz: Node) -> MeshInstance3D:
	var malha := st.commit()
	malha.surface_set_material(0, _mat(cor, aspero))
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	return mi


func _mat(cor: Color, aspero: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspero
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _bola(raiz: Node3D, onde: Vector3, raio: float, cor: Color) -> void:
	var b := SphereMesh.new()
	b.radius = raio
	b.height = raio * 2.0
	b.radial_segments = 10
	b.rings = 5
	b.material = _mat(cor, 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position = onde
	raiz.add_child(mi)


func _icone() -> void:
	var v := Vitrine.new(Vector2i(512, 512))
	add_child(v)
	v.mostrar_no(RetratoChef.chapeu("coroa"))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto := v.get_texture().get_image()
	foto = foto.get_region(foto.get_used_rect())
	foto.convert(Image.FORMAT_RGBA8)
	var escala := 484.0 / maxi(foto.get_width(), foto.get_height())
	foto.resize(int(foto.get_width() * escala), int(foto.get_height() * escala), Image.INTERPOLATE_CUBIC)
	var folha := Image.create_empty(512, 512, false, Image.FORMAT_RGBA8)
	var canto := (Vector2i(512, 512) - foto.get_size()) / 2
	var borda := foto.duplicate() as Image  # contorno marrom, como nos outros ícones do vestiário
	for y in borda.get_height():
		for x in borda.get_width():
			borda.set_pixel(x, y, Color(0.45, 0.22, 0.05, borda.get_pixel(x, y).a))
	for i in 24:
		folha.blend_rect(borda, Rect2i(Vector2i.ZERO, borda.get_size()), canto + Vector2i((Vector2.from_angle(TAU * i / 24.0) * 11.0).round()))
	folha.blend_rect(foto, Rect2i(Vector2i.ZERO, foto.get_size()), canto)
	folha.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	print("ícone ", error_string(folha.save_png(ProjectSettings.globalize_path(ICONE))))
