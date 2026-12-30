class_name Drinks
extends RefCounted
## O que os drinks do bar têm de desenho próprio: o líquido em duas cores ("liq:#cima:#baixo") e o vidro. As receitas estão em
## data/quiosque.json, feitas na mesma EstacaoChef dos pratos: um drink novo é só dado (docs/BEBIDAS.md).

const PLACEHOLDER := ["copo_alto", "copo_tropical", "coco_aberto", "coco_verde", "coqueteleira", "canudo_papel", "rodela_limao", "rodela_laranja", "gelo_cubo", "guarda_chuvinha", "hortela_ramo", "cunha_abacaxi"]


## "liq:#CFE39A:#EEF6D2": o de cima e o de baixo, com um meio-termo entre eles.
static func liquido(id: String) -> Node3D:
	var c := id.trim_prefix("liq:").split(":")
	var raiz := Node3D.new()
	var cima := Color(c[0])
	var baixo := Color(c[1] if c.size() > 1 else c[0])
	if c.size() > 2:  # ":t": o bojo da taça tropical (fica acima da haste)
		var r := [0.0085, 0.0245, 0.0315, 0.0322, 0.0272]
		var y := [0.034, 0.055, 0.076, 0.090, 0.112]
		for i in 4:
			raiz.add_child(_parte(_cil(r[i], r[i + 1], y[i + 1] - y[i], 20), baixo.lerp(cima, i / 3.0), Vector3(0, (y[i] + y[i + 1]) / 2.0, 0), 0.18))
		return raiz
	for i in 4:
		var m := CylinderMesh.new()
		m.bottom_radius = 0.0255 + 0.0018 * i
		m.top_radius = 0.0255 + 0.0018 * (i + 1)
		m.height = 0.028
		m.radial_segments = 20
		m.rings = 1
		raiz.add_child(_parte(m, baixo.lerp(cima, i / 3.0), Vector3(0, 0.014 + 0.028 * i, 0), 0.18))
	return raiz


static func _parte(malha: Mesh, cor: Color, onde: Vector3, liso := 0.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.position = onde
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = liso
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	return mi


static func _cil(r0: float, r1: float, h: float, lados := 18) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = lados
	m.rings = 1
	return m


## O modelo do Duet quando existe; senão um desenho simples com a mesma medida.
static func peca(id: String) -> Node3D:
	if id != "coco_aberto" and Visuais.existe("produto", id, "lanchonete"):
		return Visuais.modelo("produto", id, "lanchonete", Vector3.ONE * 0.1, {"cru": true})
	if id == "coco_aberto" and Visuais.existe("produto", "coco_verde", "lanchonete"):
		var v := Visuais.modelo("produto", "coco_verde", "lanchonete", Vector3.ONE * 0.13, {"cru": true})
		var t := v.find_child("tampa", true, false) as Node3D
		if t != null:
			t.visible = false
		var c := peca("canudo_papel")
		c.position = Vector3(0.004, 0.09, 0)
		c.rotation.z = -0.25
		v.add_child(c)
		return v
	var raiz := Node3D.new()
	match id:
		"copo_alto", "copo_tropical":
			raiz.add_child(_parte(_cil(0.029, 0.037, 0.15), Color(0.85, 0.95, 1.0, 0.28), Vector3(0, 0.075, 0), 0.05))
			raiz.add_child(_parte(_cil(0.029, 0.0295, 0.01), Color(0.85, 0.95, 1.0, 0.7), Vector3(0, 0.005, 0), 0.05))
		"coco_verde", "coco_aberto":
			var s := SphereMesh.new()
			s.radius = 0.062
			s.height = 0.135
			raiz.add_child(_parte(s, Color("#6DA544"), Vector3(0, 0.066, 0)))
			if id == "coco_verde":
				var t := _parte(_cil(0.03, 0.018, 0.022, 10), Color("#7FB653"), Vector3(0, 0.13, 0))
				t.name = "tampa"
				raiz.add_child(t)
			else:
				raiz.add_child(_parte(_cil(0.028, 0.028, 0.004), Color("#F4FBF0"), Vector3(0, 0.127, 0)))
				var c := peca("canudo_papel")
				c.position = Vector3(0.004, 0.09, 0)
				c.rotation.z = -0.25
				raiz.add_child(c)
		"coqueteleira":
			raiz.add_child(_parte(_cil(0.03, 0.038, 0.11), Color("#C9D2D8"), Vector3(0, 0.055, 0), 0.2))
			raiz.add_child(_parte(_cil(0.038, 0.016, 0.05), Color("#DDE4E8"), Vector3(0, 0.135, 0), 0.2))
			raiz.add_child(_parte(_cil(0.016, 0.014, 0.025), Color("#C9D2D8"), Vector3(0, 0.172, 0), 0.2))
		"canudo_papel":
			for i in 5:
				raiz.add_child(_parte(_cil(0.0035, 0.0035, 0.03, 8), Color("#FF7A59") if i % 2 == 0 else Color("#FFF8EE"), Vector3(0, 0.015 + 0.03 * i, 0)))
		"rodela_limao", "rodela_laranja":
			var limao := id == "rodela_limao"
			for a: Array in [[0.021, 0.005, Color("#7DB338") if limao else Color("#F2902B")], [0.0185, 0.0056, Color("#F2F7D8") if limao else Color("#FFE3B0")], [0.0165, 0.0062, Color("#C5DD7B") if limao else Color("#FFB347")]]:
				var d := _parte(_cil(a[0], a[0], a[1]), a[2], Vector3.ZERO)
				d.rotation.x = PI / 2.0
				raiz.add_child(d)
		"gelo_cubo":
			var b := BoxMesh.new()
			b.size = Vector3.ONE * 0.024
			raiz.add_child(_parte(b, Color(0.88, 0.96, 1.0, 0.65), Vector3(0, 0.012, 0), 0.08))
		"guarda_chuvinha":
			raiz.add_child(_parte(_cil(0.0012, 0.0012, 0.07, 6), Color("#E9C98F"), Vector3(0, 0.03, 0)))
			raiz.add_child(_parte(_cil(0.034, 0.001, 0.014, 8), Color("#FF7A59"), Vector3(0, 0.064, 0)))
		"hortela_ramo":
			for i in 6:
				var f := SphereMesh.new()
				f.radius = 0.010
				f.height = 0.006
				f.radial_segments = 8
				f.rings = 4
				var a := i * TAU / 6.0
				raiz.add_child(_parte(f, Color("#4F9A3F").lightened(0.12 * (i % 2)), Vector3(cos(a) * 0.011, 0.012 + 0.005 * (i % 3), sin(a) * 0.011)))
		"cunha_abacaxi":
			var p := PrismMesh.new()
			p.size = Vector3(0.034, 0.034, 0.010)
			raiz.add_child(_parte(p, Color("#F7CF45"), Vector3(0, 0.012, 0)))
			var casca := BoxMesh.new()
			casca.size = Vector3(0.036, 0.005, 0.012)
			raiz.add_child(_parte(casca, Color("#A8762E"), Vector3(0, -0.006, 0)))
	return raiz
