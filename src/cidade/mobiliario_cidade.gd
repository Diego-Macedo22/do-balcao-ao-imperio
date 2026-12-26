class_name MobiliarioCidade
extends RefCounted
## A miudeza das calçadas: placa de rua com o nome do bairro, floreira, lixeira e hidrante. O lugar de cada uma vem
## de data/cidade2/mobiliario_cidade2.json (fontes_dados/auditar_cidade.py --mobiliar: a um passo do meio-fio, sem
## tapar porta, faixa de pedestre nem passagem).
## Barato: tudo de um quadrado de QUADRA m vira uma malha só (cor no vértice, 1 material, 1 draw call) e some de
## longe pelo tamanho (Cidade.miudeza). O nome na placa é um Label3D que só existe de bem perto.

const LUGARES := "res://data/cidade2/mobiliario_cidade2.json"
const QUADRA := 100.0
const VISTA_NOME := 32.0
const ALTOS := ["placa"]
const FLORES := ["#E4572E", "#FFC94D", "#F08FB4", "#FFF4E0", "#8E6BD8"]
const COLISOR := {"floreira": Vector3(1.1, 0.75, 0.46), "lixeira": Vector3(0.44, 0.9, 0.44), "hidrante": Vector3(0.32, 0.75, 0.32)}

static var _modelos: Dictionary = {}  # "tipo_variação" -> arrays da malha
static var _lugares: Array = []

var quantos := 0


static func lugares() -> Array:
	if _lugares.is_empty() and FileAccess.file_exists(LUGARES):
		_lugares = JSON.parse_string(FileAccess.get_file_as_string(LUGARES))
	return _lugares


static func lugar(q: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(q["rot"])), Vector3(float(q["x"]), float(q["y"]), float(q["z"])))


func montar(c: Cidade) -> void:
	var raiz := Node3D.new()
	raiz.name = "Mobiliario"
	c.add_child(raiz)
	var corpo := StaticBody3D.new()
	var formas := {}
	for tipo: String in COLISOR:
		formas[tipo] = BoxShape3D.new()
		(formas[tipo] as BoxShape3D).size = COLISOR[tipo]
	var juntos := {}  # [quadra, alto?] -> SurfaceTool
	var i := 0
	for q: Dictionary in lugares():
		i += 1
		var tipo := str(q["tipo"])
		var xf := lugar(q)
		if Cidade.no_lote(c.transform * xf.origin):
			continue
		quantos += 1
		var chave := Vector3i(floori(xf.origin.x / QUADRA), floori(xf.origin.z / QUADRA), int(tipo in ALTOS))
		if not juntos.has(chave):
			juntos[chave] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
		_somar(juntos[chave], _modelo(tipo, i), xf)
		if formas.has(tipo):
			var dono := corpo.create_shape_owner(corpo)
			corpo.shape_owner_set_transform(dono, xf * Transform3D(Basis(), Vector3(0, (COLISOR[tipo] as Vector3).y / 2.0, 0)))
			corpo.shape_owner_add_shape(dono, formas[tipo])
		if tipo == "placa":
			_nome(raiz, c, xf, str(q["bairro"]))
	raiz.add_child(corpo)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.8
	for chave: Vector3i in juntos:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = juntos[chave][0]
		a[Mesh.ARRAY_NORMAL] = juntos[chave][1]
		a[Mesh.ARRAY_COLOR] = juntos[chave][2]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.name = "Miudeza_%d_%d_%d" % [chave.x, chave.y, chave.z]
		mi.mesh = malha
		raiz.add_child(mi)
		c.miudeza(mi, mat, 2.4 if chave.z == 1 else 1.3)
		c.no_portal(mi)


## O nome do bairro nos dois lados da placa.
func _nome(raiz: Node3D, c: Cidade, xf: Transform3D, bairro: String) -> void:
	var l := Label3D.new()
	l.text = Dados.t(bairro)
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color("#FFF4E0")
	l.pixel_size = minf(0.0032, 1.2 / (64.0 * 0.6 * maxf(1.0, l.text.length())))
	l.visibility_range_end = VISTA_NOME
	l.set_meta("bairro", bairro)
	l.add_to_group("placa_bairro")
	raiz.add_child(l)
	l.transform = xf * Transform3D(Basis(), Vector3(0, 2.42, 0.045))
	c.no_portal(l)


static func _somar(a: Array, m: Array, xf: Transform3D) -> void:
	for v: Vector3 in m[0]:
		a[0].append(xf * v)
	for n: Vector3 in m[1]:
		a[1].append(xf.basis * n)
	a[2].append_array(m[2])


# --- As peças ----------------------------------------------------------------------------------

static func _modelo(tipo: String, i: int) -> Array:
	var variacao := i % FLORES.size() if tipo == "floreira" else 0
	var chave := "%s_%d" % [tipo, variacao]
	if _modelos.has(chave):
		return _modelos[chave]
	var m := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	match tipo:
		"placa":
			_tronco(m, Vector3.ZERO, 0.045, 0.04, 2.75, 6, Color("#4A4A55"))
			_tronco(m, Vector3.ZERO, 0.11, 0.07, 0.16, 6, Color("#4A4A55"))
			_caixa(m, Vector3(0, 2.42, 0), Vector3(1.34, 0.34, 0.06), Color("#FFF4E0"))
			_caixa(m, Vector3(0, 2.42, 0), Vector3(1.28, 0.28, 0.08), Color("#2F6F5E"))
			_tronco(m, Vector3(0, 2.75, 0), 0.07, 0.0, 0.1, 6, Color("#FFC94D"))
		"floreira":
			_caixa(m, Vector3(0, 0.23, 0), Vector3(1.1, 0.46, 0.46), Color("#C9774B"))
			_caixa(m, Vector3(0, 0.44, 0), Vector3(1.18, 0.08, 0.54), Color("#A85B34"))
			for k in 4:
				var x := -0.39 + k * 0.26
				_bola(m, Vector3(x, 0.56, 0.06 * (1 if k % 2 == 0 else -1)), 0.19, Color("#4F8F3D") if k % 2 == 0 else Color("#5FA34A"))
				_bola(m, Vector3(x + 0.06, 0.74, 0.08 * (1 if k % 2 == 0 else -1)), 0.075, Color(FLORES[variacao]))
				_bola(m, Vector3(x - 0.07, 0.71, -0.1), 0.06, Color(FLORES[(variacao + k) % FLORES.size()]))
		"lixeira":
			_tronco(m, Vector3.ZERO, 0.17, 0.22, 0.72, 8, Color("#3F7D6B"))
			_tronco(m, Vector3(0, 0.72, 0), 0.25, 0.25, 0.06, 8, Color("#2B5A4C"))
			_tronco(m, Vector3(0, 0.78, 0), 0.23, 0.08, 0.14, 8, Color("#2B5A4C"))
			_caixa(m, Vector3(0, 0.5, 0.2), Vector3(0.18, 0.12, 0.04), Color("#FFF4E0"))
		"hidrante":
			_tronco(m, Vector3.ZERO, 0.17, 0.17, 0.07, 8, Color("#B83226"))
			_tronco(m, Vector3(0, 0.07, 0), 0.115, 0.115, 0.45, 8, Color("#E4572E"))
			_tronco(m, Vector3(0, 0.52, 0), 0.15, 0.04, 0.18, 8, Color("#B83226"))
			_caixa(m, Vector3(0, 0.4, 0), Vector3(0.36, 0.11, 0.11), Color("#FFC94D"))
			_caixa(m, Vector3(0, 0.36, 0.1), Vector3(0.14, 0.14, 0.12), Color("#FFC94D"))
	_modelos[chave] = m
	return m


static func _tri(m: Array, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	m[0].append_array([a, b, c])
	m[1].append_array([n, n, n])
	m[2].append_array([cor, cor, cor])


static func _caixa(m: Array, centro: Vector3, t: Vector3, cor: Color) -> void:
	var h := t / 2.0
	for eixo in 3:
		for s: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[eixo] = s
			var u := Vector3.ZERO
			u[(eixo + 1) % 3] = h[(eixo + 1) % 3]
			var v := n.cross(u.normalized()) * h[(eixo + 2) % 3]
			var p := centro + n * h[eixo]
			_tri(m, p - u - v, p + u + v, p + u - v, cor)
			_tri(m, p - u - v, p - u + v, p + u + v, cor)


static func _tronco(m: Array, base: Vector3, r0: float, r1: float, alto: float, lados: int, cor: Color) -> void:
	for i in lados:
		var a := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados))
		var b := Vector3(cos(TAU * (i + 1) / lados), 0, sin(TAU * (i + 1) / lados))
		var cima := base + Vector3.UP * alto
		_tri(m, base + a * r0, base + b * r0, cima + b * r1, cor)
		if r1 > 0.0:
			_tri(m, base + a * r0, cima + b * r1, cima + a * r1, cor)
			_tri(m, cima, cima + a * r1, cima + b * r1, cor)


## Tufo: octaedro achatado (8 triângulos).
static func _bola(m: Array, c: Vector3, r: float, cor: Color) -> void:
	for i in 4:
		var a := Vector3(cos(TAU * i / 4 + 0.4), 0, sin(TAU * i / 4 + 0.4)) * r
		var b := Vector3(cos(TAU * (i + 1) / 4 + 0.4), 0, sin(TAU * (i + 1) / 4 + 0.4)) * r
		_tri(m, c + a, c + b, c + Vector3.UP * r * 0.9, cor)
		_tri(m, c + b, c + a, c + Vector3.DOWN * r * 0.9, cor.darkened(0.2))
