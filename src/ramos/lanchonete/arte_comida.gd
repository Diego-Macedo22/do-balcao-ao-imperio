class_name ArteComida
extends RefCounted
## Comida desenhada pelo que o jogador fez: arroz espalhado no nori, disco de tapioca/crepe, açúcar queimado no
## maçarico, o rolo de sushi e as fatias dele (com a largura de cada corte). Tudo vira uma malha só por peça.

const FOLHA := Rect2(-0.095, -0.066, 0.19, 0.152)  # onde vai arroz no nori (a borda do fundo fica limpa: é ela que cola)
const FOLHA_NX := 19
const FOLHA_NZ := 15
const DISCO_N := 32


static func material_cor(liso := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = liso
	return m


# --- Arroz no nori --------------------------------------------------------------------------------

static func centro_folha(k: int) -> Vector2:
	return FOLHA.position + Vector2((k % FOLHA_NX + 0.5) * FOLHA.size.x / FOLHA_NX, (k / FOLHA_NX + 0.5) * FOLHA.size.y / FOLHA_NZ)


static func folha_nova() -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var s := SphereMesh.new()
	s.radius = 0.0068
	s.height = 0.0085
	s.radial_segments = 6
	s.rings = 3
	s.material = material_cor(0.45)
	mm.mesh = s
	mm.instance_count = FOLHA_NX * FOLHA_NZ
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


## `q`: quanto arroz em cada quadradinho (1 = no ponto, mais de 2 = grumo).
static func folha_por(mmi: MultiMeshInstance3D, q: Array) -> void:
	var mm := mmi.multimesh
	for k in mm.instance_count:
		var t := clampf(float(q[k]) if k < q.size() else 0.0, 0.0, 2.6)
		var c := centro_folha(k)
		var treme := Vector2(sin(k * 12.9), cos(k * 7.7)) * 0.0022
		var b := Basis(Vector3.UP, k * 1.7).scaled(Vector3(1.35, 0.55 + 0.3 * t, 0.9) * (clampf(t * 1.3, 0.0, 1.0) if t > 0.12 else 0.0001))
		mm.set_instance_transform(k, Transform3D(b, Vector3(c.x + treme.x, 0.001 + 0.0012 * t, c.y + treme.y)))
		mm.set_instance_color(k, Color("#FDFBF4") if k % 3 != 0 else Color("#EFE9DB"))


# --- Discos (tapioca, crepe, crosta do maçarico) --------------------------------------------------

## Textura de DISCO_N² com a cor de cada célula; fora do círculo, transparente.
static func disco_textura(q: Array, cor_de: Callable) -> ImageTexture:
	return ImageTexture.create_from_image(disco_imagem(q, cor_de))


static func disco_imagem(q: Array, cor_de: Callable) -> Image:
	var img := Image.create(DISCO_N, DISCO_N, false, Image.FORMAT_RGBA8)
	for k in DISCO_N * DISCO_N:
		img.set_pixel(k % DISCO_N, k / DISCO_N, cor_de.call(float(q[k]) if k < q.size() else 0.0))
	return img


static func celula(k: int, raio: float) -> Vector2:
	return (Vector2(k % DISCO_N + 0.5, k / DISCO_N + 0.5) / DISCO_N * 2.0 - Vector2.ONE) * raio


static func disco_dentro() -> Array:
	return range(DISCO_N * DISCO_N).filter(func(k): return celula(k, 1.0).length() < 0.97)


static func disco(raio: float, tex: Texture2D, liso := 0.7) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LADOS := 36
	for k in LADOS:
		var a := k * TAU / LADOS
		var b := (k + 1) * TAU / LADOS
		for v in [Vector2.ZERO, Vector2(cos(a), sin(a)), Vector2(cos(b), sin(b))]:
			st.set_normal(Vector3.UP)
			st.set_uv(v * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(v.x * raio, 0, v.y * raio))
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = liso
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func cor_goma(q: float) -> Color:
	return Color(Color("#FFFEFA").lerp(Color("#EBDDC0"), clampf(q - 1.6, 0.0, 1.0)), clampf(q * 1.5, 0.0, 1.0))


static func cor_crepe(q: float) -> Color:
	return Color(Color("#F7E2B0").lerp(Color("#D9A052"), clampf((q - 0.6) * 0.7, 0.0, 1.0)), clampf(q * 1.8, 0.0, 1.0))


## Do cru ao queimado, passando pelo dourado: `cores` = [cru, dourado, queimado].
static func cor_calor(q: float, cores: Array) -> Color:
	var a := Color(str(cores[0]))
	var b := Color(str(cores[1]))
	var c := Color(str(cores[2]))
	if q < 1.0:
		return Color(a.lerp(b, clampf(q, 0.0, 1.0)), clampf(q * 2.0, 0.0, 1.0))
	return b.lerp(c, clampf((q - 1.55) / 0.8, 0.0, 1.0))


# --- Rolo de sushi --------------------------------------------------------------------------------

## Um cilindro em pé (eixo Y) de `h`, com a tampa mostrando o recheio: camadas = [[centro, raio, cor]...] de baixo pra cima.
static func _cilindro(st: SurfaceTool, t: Transform3D, r: float, h: float, lado: Color, camadas: Array, oval := 1.0) -> void:
	const LADOS := 18
	for k in LADOS:
		var a := k * TAU / LADOS
		var b := (k + 1) * TAU / LADOS
		var p := Vector3(cos(a) * oval, 0, sin(a) / oval)
		var q := Vector3(cos(b) * oval, 0, sin(b) / oval)
		var cima := Vector3(0, h, 0)
		st.set_color(lado)
		for v in [[p * r, p], [p * r + cima, p], [q * r + cima, q], [p * r, p], [q * r + cima, q], [q * r, q]]:
			st.set_normal((t.basis * v[1]).normalized())
			st.add_vertex(t * (v[0] as Vector3))
	for ponta in 2:
		var n := Vector3.UP if ponta == 1 else Vector3.DOWN
		for c in camadas.size():
			var meio: Vector2 = camadas[c][0]
			var raio: float = camadas[c][1]
			st.set_color(camadas[c][2])
			var y := h + 0.0002 * c if ponta == 1 else -0.0002 * c
			for k in LADOS:
				var a := k * TAU / LADOS
				var b := (k + 1) * TAU / LADOS
				var tri := [Vector3(meio.x, y, meio.y), Vector3(meio.x + cos(a) * raio * oval, y, meio.y + sin(a) * raio / oval),
					Vector3(meio.x + cos(b) * raio * oval, y, meio.y + sin(b) * raio / oval)]
				if ponta == 0:
					tri.reverse()
				for v in tri:
					st.set_normal(t.basis * n)
					st.add_vertex(t * (v as Vector3))


static func _camadas_do_rolo(rolo: Dictionary) -> Array:
	var r: float = rolo["raio"]
	var arroz := Color("#FBF8F0")
	var nori := Color("#22382A")
	var rec: Array = rolo["recheio"]
	var lista: Array = []
	if str(rolo["fora"]) == "nori":
		lista = [[Vector2.ZERO, r, nori], [Vector2.ZERO, r * 0.93, arroz]]
	else:  # uramaki: arroz por fora, a alga vira um anel no meio
		lista = [[Vector2.ZERO, r, arroz], [Vector2.ZERO, r * 0.66, nori], [Vector2.ZERO, r * 0.60, arroz]]
	for k in rec.size():
		var a := k * TAU / rec.size() - 0.5
		lista.append([Vector2.ZERO if rec.size() == 1 else Vector2(cos(a), sin(a)) * r * 0.27, r * (0.4 if rec.size() == 1 else 0.24), Color(str(rec[k]))])
	return lista


static func _malha(st: SurfaceTool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material_cor(0.5)
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## O rolo deitado em X, já cortado nas `larguras` (m); `vao` separa os pedaços.
static func rolo_deitado(rolo: Dictionary, larguras: Array, vao := 0.004, oval := 1.0) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total: float = larguras.reduce(func(a, b): return a + b, 0.0) + vao * (larguras.size() - 1)
	var x := -total / 2.0
	var r: float = rolo["raio"]
	var lado := Color("#22382A") if str(rolo["fora"]) == "nori" else Color("#FBF8F0")
	for l in larguras:
		_cilindro(st, Transform3D(Basis(Vector3(0, 0, 1), -PI / 2.0), Vector3(x, r, 0)), r, l, lado, _camadas_do_rolo(rolo), oval)
		x += float(l) + vao
	var raiz := Node3D.new()
	raiz.add_child(_malha(st))
	if str(rolo["fora"]) == "arroz":  # gergelim por fora
		var pts: Array = []
		for k in 60:
			var a := k * 2.4
			pts.append(Vector3(lerpf(-total, total, fposmod(k * 0.618, 1.0)) / 2.0, r + sin(a) * r, cos(a) * r))
		raiz.add_child(PratosChef.pitadas(pts, Color("#C99A4B"), 0.0032))
	return raiz


## As peças em pé na tábua, em duas fileiras, mostrando o recheio. A altura é a largura do corte: corte torto aparece.
static func pecas(rolo: Dictionary, larguras: Array) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = rolo["raio"]
	var lado := Color("#22382A") if str(rolo["fora"]) == "nori" else Color("#FBF8F0")
	var por_fila := ceili(larguras.size() / 2.0)
	for k in larguras.size():
		var onde := Vector3(-0.092 + (k % por_fila) * (r * 2.0 + 0.007), 0.030, -0.024 + 0.05 * (k / por_fila))
		_cilindro(st, Transform3D(Basis(Vector3.UP, k * 0.9), onde), r, clampf(float(larguras[k]), 0.008, 0.06), lado, _camadas_do_rolo(rolo))
	return _malha(st)


static func larguras_iguais(n: int, total := 0.2) -> Array:
	return range(n).map(func(_k): return total / n)


## Molho riscado num prato: cordão achatado na altura `y`.
static func cordao(tracos: Array, cor: Color, y: float, relevo: Relevo = null) -> MeshInstance3D:
	return RiscoMolho.malha(tracos, "", y, cor, relevo)
