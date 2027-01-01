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
