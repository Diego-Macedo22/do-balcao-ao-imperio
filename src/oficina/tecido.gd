class_name Tecido
extends RefCounted
## Pano de papel: uma roupa vista de cima, feita de polígonos que se dobram de verdade numa linha (o que passa da linha vira por
## cima do resto). Cada peça tem o seu molde e a sua técnica de dobrar.

const ESP := 0.0022  # m entre uma camada e outra

## Molde (metade direita, x >= 0; espelha sozinho), enfeites ([contorno...]) e os passos: ["dobra", x, z, nx, nz] vira o lado pra onde a
## normal aponta; ["botao", x, z] fecha um botão.
const PECAS := {
	"camiseta": {"molde": [[0.05, -0.19], [0.10, -0.18], [0.20, -0.11], [0.165, -0.045], [0.115, -0.075], [0.115, 0.19]],
		"enfeite": [[[-0.05, -0.19], [0.05, -0.19], [0.0, -0.15]]],
		"passos": [["dobra", 0.062, 0, 1, 0], ["dobra", -0.062, 0, -1, 0], ["dobra", 0, 0.06, 0, 1], ["dobra", 0, -0.065, 0, 1]]},
	"camisa_social": {"molde": [[0.045, -0.20], [0.095, -0.19], [0.15, -0.14], [0.225, 0.06], [0.185, 0.08], [0.115, -0.06], [0.115, 0.19]],
		"enfeite": [[[-0.05, -0.20], [0.05, -0.20], [0.028, -0.155], [0.0, -0.18], [-0.028, -0.155]], [[-0.010, -0.17], [0.010, -0.17], [0.010, 0.19], [-0.010, 0.19]]],
		"passos": [["botao", 0, -0.13], ["botao", 0, -0.03], ["botao", 0, 0.08], ["dobra", 0.06, 0, 1, 0], ["dobra", -0.06, 0, -1, 0], ["dobra", 0, 0.09, 0, 1], ["dobra", 0, -0.05, 0, 1]]},
	"vestido": {"molde": [[0.03, -0.24], [0.06, -0.24], [0.075, -0.13], [0.055, -0.06], [0.17, 0.24]],
		"enfeite": [[[-0.057, -0.07], [0.057, -0.07], [0.062, -0.045], [-0.062, -0.045]]],
		"passos": [["dobra", 0.06, 0, 0.94, -0.34], ["dobra", -0.06, 0, -0.94, -0.34], ["dobra", 0, 0.10, 0, 1], ["dobra", 0, -0.03, 0, 1]]},
	"short": {"molde": [[0.12, -0.13], [0.165, 0.13], [0.035, 0.13], [0.0, 0.0]],
		"enfeite": [[[-0.12, -0.13], [0.12, -0.13], [0.124, -0.10], [-0.124, -0.10]]],
		"passos": [["dobra", 0, 0, 1, 0], ["dobra", 0, 0.0, 0, 1]]},
	"calca": {"molde": [[0.10, -0.25], [0.125, 0.25], [0.045, 0.25], [0.0, -0.08]],
		"enfeite": [[[-0.10, -0.25], [0.10, -0.25], [0.102, -0.22], [-0.102, -0.22]]],
		"passos": [["dobra", 0, 0, 1, 0], ["dobra", 0, 0.08, 0, 1], ["dobra", 0, -0.085, 0, 1]]},
	"cueca": {"molde": [[0.12, -0.09], [0.13, 0.08], [0.045, 0.09], [0.0, 0.055]],
		"enfeite": [[[-0.12, -0.09], [0.12, -0.09], [0.121, -0.062], [-0.121, -0.062]]],
		"passos": [["dobra", 0.045, 0, 1, 0], ["dobra", -0.045, 0, -1, 0], ["dobra", 0, -0.005, 0, 1]]},
	"calcinha": {"molde": [[0.13, -0.075], [0.13, -0.045], [0.035, 0.075]],
		"enfeite": [[[-0.018, -0.075], [0.0, -0.062], [-0.018, -0.049]], [[0.018, -0.075], [0.018, -0.049], [0.0, -0.062]]],
		"passos": [["dobra", 0, 0.0, 0, 1], ["dobra", 0.042, 0, 1, 0], ["dobra", -0.042, 0, -1, 0]]},
	"casaco": {"molde": [[0.05, -0.21], [0.11, -0.20], [0.17, -0.15], [0.225, 0.10], [0.165, 0.115], [0.13, -0.03], [0.14, 0.24]],
		"enfeite": [[[-0.055, -0.21], [0.055, -0.21], [0.0, -0.07]], [[-0.006, -0.07], [0.006, -0.07], [0.006, 0.24], [-0.006, 0.24]]],
		"passos": [["dobra", 0.128, 0, 1, 0], ["dobra", -0.128, 0, -1, 0], ["dobra", 0, 0, 1, 0], ["dobra", 0, 0.03, 0, 1]]},
}

var pedacos: Array = []  # {p: PackedVector2Array, c: camada, v: virado, e: enfeite}


static func nova(id: String) -> Tecido:
	var t := Tecido.new()
	var d: Dictionary = PECAS[id]
	var pts := PackedVector2Array()
	for q: Array in d["molde"]:
		pts.append(Vector2(q[0], q[1]))
	var volta: Array = (d["molde"] as Array).duplicate()
	volta.reverse()
	for q: Array in volta:
		if absf(float(q[0])) > 0.0001:
			pts.append(Vector2(-float(q[0]), q[1]))
	t._por(pts, 0, false)
	for e: Array in d.get("enfeite", []):
		var pe := PackedVector2Array()
		for q: Array in e:
			pe.append(Vector2(q[0], q[1]))
		t._por(pe, 0, true)
	return t


func _por(pts: PackedVector2Array, camada: int, enfeite: bool) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	for k in range(0, tri.size(), 3):
		pedacos.append({"p": PackedVector2Array([pts[tri[k]], pts[tri[k + 1]], pts[tri[k + 2]]]), "c": camada, "v": false, "e": enfeite})


func topo() -> int:
	var m := 0
	for d: Dictionary in pedacos:
		m = maxi(m, d["c"])
	return m


## Separa o que fica do que vira. Devolve [fica, vira].
func partir(o: Vector2, n: Vector2) -> Array:
	var fica: Array = []
	var vira: Array = []
	for d: Dictionary in pedacos:
		for lado in [[-1.0, fica], [1.0, vira]]:
			var p := _cortar(d["p"], o, n * float(lado[0]))
			if p.size() >= 3:
				var q := d.duplicate()
				q["p"] = p
				lado[1].append(q)
	return [fica, vira]


static func _cortar(p: PackedVector2Array, o: Vector2, n: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var da := (a - o).dot(n)
		var db := (b - o).dot(n)
		if da >= 0.0:
			r.append(a)
		if da * db < 0.0:
			r.append(a.lerp(b, da / (da - db)))
	return r


## A ponta do lado que vira: é por ela que se puxa.
static func pega(vira: Array, o: Vector2, n: Vector2) -> Vector2:
	var m := 0.0
	for d: Dictionary in vira:
		for v in d["p"]:
			m = maxf(m, (v - o).dot(n))
	var soma := Vector2.ZERO
	var q := 0
	for d: Dictionary in vira:
		for v in d["p"]:
			if (v - o).dot(n) > m * 0.86:
				soma += v
				q += 1
	return soma / maxf(q, 1.0)


static func refletir(v: Vector2, o: Vector2, n: Vector2) -> Vector2:
	return v - 2.0 * (v - o).dot(n) * n


## Fecha a dobra: o lado que virou passa a ser a camada de cima, espelhado e com o desvio de quem dobrou torto.
func dobrar(o: Vector2, n: Vector2, desvio := Vector2.ZERO) -> void:
	var par := partir(o, n)
	var alto := topo()
	pedacos = par[0]
	for d: Dictionary in par[1]:
		var p := PackedVector2Array()
		for v in d["p"]:
			p.append(refletir(v, o, n) + desvio * clampf((v - o).dot(n) * 12.0, 0.0, 1.0))
		p.reverse()
		d["p"] = p
		d["c"] = alto + 1 + (alto - int(d["c"]))
		d["v"] = not d["v"]
		pedacos.append(d)


static func malha(lista: Array, c1: Color, c2: Color, origem := Vector2.ZERO) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d: Dictionary in lista:
		var p: PackedVector2Array = d["p"]
		var frente := (c2 if d["e"] else c1).lerp(Color.WHITE, 0.03 * (int(d["c"]) % 2))
		var tras := c1.darkened(0.16)
		var de_cima := tras if d["v"] else frente
		var de_baixo := frente if d["v"] else tras
		var y := int(d["c"]) * ESP + ((0.0009 if not d["v"] else -0.0009) if d["e"] else 0.0)
		for k in range(1, p.size() - 1):
			var a := p[0] - origem
			var b := p[k] - origem
			var c := p[k + 1] - origem
			if (b - a).cross(c - a) < 0.0:
				var t := b
				b = c
				c = t
			for lado in [[Vector3.UP, de_cima, [a, b, c], 0.0], [Vector3.DOWN, de_baixo, [a, c, b], -0.0004]]:
				if d["e"] and (lado[0] == Vector3.DOWN) != bool(d["v"]):
					continue
				st.set_normal(lado[0])
				st.set_color(lado[1])
				for v: Vector2 in lado[2]:
					st.set_normal(lado[0])
					st.set_color(lado[1])
					st.add_vertex(Vector3(v.x, y + float(lado[3]), v.y))
	return st.commit()


static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.95
	return _mat


static func peca_aberta(id: String, c1: Color, c2: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha(nova(id).pedacos, c1, c2)
	mi.material_override = material()
	return mi
