class_name BonecoSalao
extends RefCounted
## O boneco de treino do salão, deitado no tampo e visto de cima: cabeça com carinha, capa vinho e os montes de mecha que os
## minijogos de cabelo mexem. A testa fica pro fundo (-Z) e o queixo pra quem joga (+Z).

const PELES := ["#F3C7A4", "#D9986C", "#A5694A", "#7A4A34"]
const VINHO := Color("#64293F")
const OURO := Color("#D9A441")
const PESSEGO := Color("#F4BE98")
const MENTA := Color("#A9D8C2")
const CREME := Color("#FFF3E6")


## Esfera achatada (raios nos três eixos).
static func bolota(r: Vector3, cor: Color, pos := Vector3.ZERO, brilho := 0.3) -> MeshInstance3D:
	var e := Forma.esfera(1.0, cor, pos, brilho)
	if maxf(r.x, r.z) > 0.05:  # as grandes aparecem de contorno: mais lados
		(e.mesh as SphereMesh).radial_segments = 40
	e.scale = r
	return e


## Cabeça de frente: rosto, orelhas, olhos fechados de quem está gostando, boca e bochecha. Raio de uns 11 cm.
static func rosto(pele: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Rosto"
	n.add_child(bolota(Vector3(0.100, 0.030, 0.115), pele))
	for s in [-1.0, 1.0]:
		n.add_child(bolota(Vector3(0.018, 0.012, 0.026), pele.darkened(0.06), Vector3(s * 0.102, 0.0, 0.012)))
		n.add_child(bolota(Vector3(0.019, 0.004, 0.012), Color("#E8806A"), Vector3(s * 0.056, 0.0245, 0.046)))
		for k in 3:  # olho fechado: um arquinho
			var p := Forma.caixa(Vector3(0.012, 0.003, 0.005), Color("#3A2A2A"), Vector3(s * 0.040 + (k - 1) * 0.0095, 0.0285, 0.016 - 0.004 * absf(k - 1)))
			p.rotation.y = (k - 1) * 0.6
			n.add_child(p)
	for k in 5:
		var b := Forma.caixa(Vector3(0.010, 0.003, 0.005), Color("#9E3D3D"), Vector3((k - 2) * 0.0085, 0.0265, 0.066 - 0.0025 * absf(k - 2) * absf(k - 2)))
		b.rotation.y = -(k - 2) * 0.35
		n.add_child(b)
	n.add_child(bolota(Vector3(0.009, 0.008, 0.012), pele.darkened(0.08), Vector3(0, 0.028, 0.038)))
	return n


## A capa que protege a roupa, com a gola dourada.
static func capa(cor := VINHO) -> Node3D:
	var n := Node3D.new()
	n.name = "Capa"
	n.add_child(bolota(Vector3(0.30, 0.010, 0.20), cor, Vector3(0, -0.006, 0.23), 0.15))
	n.add_child(bolota(Vector3(0.062, 0.012, 0.026), OURO, Vector3(0, -0.001, 0.105), 0.5))
	return n


static func pele(semente: int) -> Color:
	return Color(str(PELES[absi(semente) % PELES.size()]))


## Muitas peças iguais num desenho só: cada uma com o seu lugar e a sua cor.
static func monte(malha: PrimitiveMesh, n: int, brilho := 0.45, textura := "") -> MultiMeshInstance3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0 - brilho
	if textura != "":  # os mesmos fios que o freguês leva na cabeça
		m.albedo_texture = Penteado.desenho(textura)
		m.uv1_triplanar = true  # os fios correm no comprimento da mecha (z de cada peça), sem emenda entre as bolas
		m.uv1_scale = Vector3.ONE * 0.45
	malha.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-0.6, -0.1, -0.5), Vector3(1.2, 0.4, 1.0))
	for i in n:
		some(mi, i)
	return mi


static func por(mi: MultiMeshInstance3D, i: int, pos: Vector3, escala: Vector3, cor: Color, giro := 0.0) -> void:
	mi.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, giro).scaled_local(escala), pos))
	mi.multimesh.set_instance_color(i, cor)


static func some(mi: MultiMeshInstance3D, i: int) -> void:
	mi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -0.05, 0)))


## Desenho recortado com espessura (a joia de estrela): contorno em metros, apoiado no zero.
static func recorte(pts: PackedVector2Array, alto: float, cor: Color, brilho := 0.5) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(pts):
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(pts[i].x, alto, pts[i].y))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		st.set_normal(Vector3(b.y - a.y, 0.6, a.x - b.x).normalized())
		for v: Vector3 in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, alto, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, alto, b.y), Vector3(a.x, alto, a.y)]:
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 1.0 - brilho
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


static func bola_barata(r := 1.0, lados := 10) -> SphereMesh:
	var e := SphereMesh.new()
	e.radius = r
	e.height = r * 2.0
	e.radial_segments = lados
	e.rings = 5
	return e


static func cor_cabelo(cfg: Dictionary) -> Color:
	return Color(str(cfg.get("cabelo", "#5B3A29")))


## Mão de manicure: dedos grandes, de frente pra quem trabalha, com a unha virada pra cima. Devolve o lugar da base de cada unha.
static func dedos(pai: Node3D, c: Vector3, larguras: Array, passo: float, tom: Color) -> Array:
	var r := []
	var n := larguras.size()
	pai.add_child(bolota(Vector3(passo * n * 0.56, 0.030, 0.10), tom, c + Vector3(0, -0.004, 0.235), 0.2))
	pai.add_child(bolota(Vector3(passo * n * 0.50, 0.024, 0.045), VINHO, c + Vector3(0, 0.006, 0.305), 0.2))
	for k in n:
		var x := (k - (n - 1) / 2.0) * passo
		var z := 0.012 * pow(absf(k - (n - 1) / 2.0), 1.6)
		var l: float = larguras[k]
		pai.add_child(bolota(Vector3(l * 0.70, 0.028, 0.155), tom, c + Vector3(x, 0.0, z + 0.085), 0.2))
		pai.add_child(bolota(Vector3(l * 0.62, 0.005, 0.030), tom.darkened(0.05), c + Vector3(x, 0.0255, z + 0.052), 0.2))  # cutícula
		r.append(c + Vector3(x, 0.026, z + 0.045))
	return r


const FORMAS := ["quadrada", "redonda", "amendoada", "bailarina", "stiletto"]


## Meia largura da unha (fração) em `f`: 0 na cutícula, 1 na ponta.
static func beira(forma: String, f: float) -> float:
	var base := sqrt(clampf(f / 0.16, 0.0, 1.0)) if f < 0.16 else 1.0  # a cutícula é redonda
	match forma:
		"quadrada": return base * (1.0 if f < 0.97 else 0.94)
		"redonda": return base * (1.0 if f < 0.72 else sqrt(maxf(1.0 - pow((f - 0.72) / 0.28, 2.0), 0.0)))
		"amendoada": return base * (1.0 if f < 0.48 else sqrt(maxf(1.0 - pow((f - 0.48) / 0.52, 1.7), 0.0)))
		"bailarina": return base * (1.0 if f < 0.45 else lerpf(1.0, 0.52, (f - 0.45) / 0.55))
		"stiletto": return base * (1.0 if f < 0.40 else pow(1.0 - (f - 0.40) / 0.60, 0.8))
	return base


## Chapinha com a forma da unha, da base (z = 0) pra ponta (-z), entre as alturas `de(x)` e `ate(x)` (x de -1 a 1; z em metros).
static func unha(larg: float, comp: float, forma: String, cor: Color, alto := 0.004, de := Callable(), ate := Callable()) -> MeshInstance3D:
	const N := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const M := 16
	var ponto := func(j: int, i: int) -> Vector3:
		var f := pow(j / float(N), 1.4)  # mais voltas perto da cutícula, que é redonda
		var u := i / float(M) * 2.0 - 1.0
		var b := beira(forma, f)
		var z := comp * f
		if de.is_valid():
			z = maxf(z, de.call(u * b))
		if ate.is_valid():
			z = minf(z, ate.call(u * b))
		return Vector3(u * b * larg / 2.0, alto + larg * 0.10 * (1.0 - u * u * b * b), -z)
	for j in N:
		for i in M:
			for c: Array in [[j, i], [j + 1, i + 1], [j, i + 1], [j, i], [j + 1, i], [j + 1, i + 1]]:
				st.set_smooth_group(0)
				st.add_vertex(ponto.call(c[0], c[1]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## O risquinho de luz da unha pronta.
static func luz(larg: float, comp: float) -> MeshInstance3D:
	var b := bolota(Vector3(larg * 0.045, 0.0012, comp * 0.15), Color("#FFFFFF"), Vector3(-larg * 0.20, 0.0055 + larg * 0.095, -comp * 0.42), 0.9)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b
