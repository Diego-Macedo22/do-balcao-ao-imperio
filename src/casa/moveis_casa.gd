class_name MoveisCasa
extends RefCounted
## Os móveis que só a casa tem (cama, sofá, guarda-roupa, TV, piano...), feitos em código: cantos macios, cor no vértice
## e uma malha só por móvel (1 draw call, dividida por todas as cópias). Medidas em data/casa.json; frente no +Z.

const MADEIRA := Color("#C58A54")
const MADEIRA_ESCURA := Color("#8F5B38")
const CLARO := Color("#F4E6CC")
const BRANCO := Color("#FBF6EC")
const LENCOL := Color("#FFF7E8")
const LATAO := Color("#E0AE4A")
const PRETO := Color("#3A3436")

static var _malhas: Dictionary = {}
static var _mat: StandardMaterial3D


static func tem(id: String) -> bool:
	return Casa.dados()["moveis"].has(id)


## Qualquer móvel da casa, pronto pra pôr no chão (o da parede já vem na altura dele).
static func modelo(id: String) -> Node3D:
	var p := Casa.peca(id)
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var v: Node3D
	if tem(id):
		v = no_da_malha(malha(id))
	else:
		v = Vitrine.modelo_peca(id)
	v.position.y += float(p["elevar"])
	raiz.add_child(v)
	return raiz


static func no_da_malha(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material()
	return mi


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.75
	return _mat


static func malha(id: String) -> ArrayMesh:
	if not _malhas.has(id):
		var m := nova()
		var t: Vector3 = Casa.peca(id)["tamanho"] if tem(id) else PlantaCasa.FIXOS.get(id.trim_prefix("fixo_"), Vector3.ONE)
		Callable(MoveisCasa, "_" + id.trim_prefix("casa_")).call(m, t)
		_malhas[id] = fechar(m)
	return _malhas[id]


static func nova() -> Array:
	return [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]


static func fechar(m: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m[0]
	a[Mesh.ARRAY_NORMAL] = m[1]
	a[Mesh.ARRAY_COLOR] = m[2]
	var malha_nova := ArrayMesh.new()
	malha_nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return malha_nova


# --- Formas ------------------------------------------------------------------------------------------------------

static func tri(m: Array, v: Array, n: Array, cor: Color) -> void:
	var a: Vector3 = v[0]
	var ordem := [0, 1, 2]
	if ((v[2] as Vector3) - a).cross((v[1] as Vector3) - a).dot(n[0] + n[1] + n[2]) < 0.0:
		ordem = [0, 2, 1]
	for i: int in ordem:
		m[0].append(v[i])
		m[1].append((n[i] as Vector3).normalized())
		m[2].append(cor)


## Caixa de cantos macios: `r` é o arredondado (a luz corre pela quina, sem aresta dura).
static func bloco(m: Array, c: Vector3, t: Vector3, cor: Color, r := 0.03) -> void:
	var h := t / 2.0
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
	var pt := func(s: Vector3, eixo: int) -> Vector3:  # o canto `s`, no lado que olha pro `eixo`
		var v := s * (h - Vector3.ONE * r)
		v[eixo] = s[eixo] * h[eixo]
		return c + v
	var nm := func(s: Vector3, eixo: int) -> Vector3:
		var v := Vector3.ZERO
		v[eixo] = s[eixo]
		return v
	for e in 3:
		var u := (e + 1) % 3
		var w := (e + 2) % 3
		for s: float in [-1.0, 1.0]:
			var q := []
			for k: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var x := Vector3.ZERO
				x[e] = s
				x[u] = k[0]
				x[w] = k[1]
				q.append(x)
			var n: Vector3 = nm.call(q[0], e)
			tri(m, [pt.call(q[0], e), pt.call(q[1], e), pt.call(q[2], e)], [n, n, n], cor)
			tri(m, [pt.call(q[0], e), pt.call(q[2], e), pt.call(q[3], e)], [n, n, n], cor)
			for s2: float in [-1.0, 1.0]:  # a quina entre a face `e` e a face `u`
				var a := Vector3.ZERO
				a[e] = s
				a[u] = s2
				a[w] = -1.0
				var b := a
				b[w] = 1.0
				tri(m, [pt.call(a, e), pt.call(b, e), pt.call(b, u)], [nm.call(a, e), nm.call(b, e), nm.call(b, u)], cor)
				tri(m, [pt.call(a, e), pt.call(b, u), pt.call(a, u)], [nm.call(a, e), nm.call(b, u), nm.call(a, u)], cor)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				tri(m, [pt.call(s, 0), pt.call(s, 1), pt.call(s, 2)], [nm.call(s, 0), nm.call(s, 1), nm.call(s, 2)], cor)


## Tubo redondo do `a` ao `b`, com tampa.
static func tubo(m: Array, a: Vector3, b: Vector3, r0: float, r1: float, cor: Color, lados := 10) -> void:
	var eixo := (b - a).normalized()
	var u := eixo.cross(Vector3.RIGHT if absf(eixo.x) < 0.9 else Vector3.UP).normalized()
	var w := eixo.cross(u)
	for i in lados:
		var d0 := u * cos(TAU * i / lados) + w * sin(TAU * i / lados)
		var d1 := u * cos(TAU * (i + 1) / lados) + w * sin(TAU * (i + 1) / lados)
		tri(m, [a + d0 * r0, a + d1 * r0, b + d1 * r1], [d0, d1, d1], cor)
		tri(m, [a + d0 * r0, b + d1 * r1, b + d0 * r1], [d0, d1, d0], cor)
		if r1 > 0.0:
			tri(m, [b, b + d0 * r1, b + d1 * r1], [eixo, eixo, eixo], cor)
		if r0 > 0.0:
			tri(m, [a, a + d0 * r0, a + d1 * r0], [-eixo, -eixo, -eixo], cor)


static func bola(m: Array, c: Vector3, r: Vector3, cor: Color, lados := 10) -> void:
	var voltas := maxi(4, lados / 2)
	for i in voltas:
		for k in lados:
			var q := []
			for par: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var f := PI * float(par[0]) / voltas
				var g := TAU * float(par[1]) / lados
				q.append(Vector3(sin(f) * cos(g), cos(f), sin(f) * sin(g)))
			if i > 0:
				tri(m, [c + q[0] * r, c + q[1] * r, c + q[2] * r], [q[0], q[1], q[2]], cor)
			if i < voltas - 1:
				tri(m, [c + q[0] * r, c + q[2] * r, c + q[3] * r], [q[0], q[2], q[3]], cor)


## Quatro pés redondos nos cantos.
static func _pes(m: Array, t: Vector3, alto: float, cor: Color, dentro := 0.09, r := 0.035) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			tubo(m, Vector3(x * (t.x / 2 - dentro), 0, z * (t.z / 2 - dentro)), Vector3(x * (t.x / 2 - dentro), alto, z * (t.z / 2 - dentro)), r * 0.75, r, cor, 8)


# --- Quarto ------------------------------------------------------------------------------------------------------

static func _cama(m: Array, t: Vector3, colcha: Color, detalhe: Color, travesseiros: int, cabeceira: float, madeira: Color) -> void:
	_pes(m, t, 0.14, madeira.darkened(0.15))
	bloco(m, Vector3(0, 0.2, 0), Vector3(t.x, 0.16, t.z), madeira, 0.04)
	bloco(m, Vector3(0, cabeceira / 2.0 + 0.05, -t.z / 2 + 0.05), Vector3(t.x, cabeceira - 0.1, 0.1), madeira, 0.05)
	bloco(m, Vector3(0, cabeceira * 0.62, -t.z / 2 + 0.105), Vector3(t.x - 0.22, cabeceira * 0.42, 0.04), madeira.lightened(0.18), 0.02)
	bloco(m, Vector3(0, 0.36, 0.05), Vector3(t.x - 0.06, 0.24, t.z - 0.16), LENCOL, 0.08)
	# a colcha cai um pouco pros lados, com a dobra virada
	bloco(m, Vector3(0, 0.395, t.z * 0.16), Vector3(t.x + 0.02, 0.24, t.z * 0.62), colcha, 0.09)
	bloco(m, Vector3(0, 0.5, -t.z * 0.13), Vector3(t.x + 0.02, 0.07, 0.2), detalhe, 0.035)
	for i in 3:
		bloco(m, Vector3(0, 0.513, t.z * (0.02 + i * 0.14)), Vector3(t.x - 0.1, 0.015, 0.05), detalhe, 0.007)
	for i in travesseiros:
		var x := 0.0 if travesseiros == 1 else (i - 0.5) * t.x * 0.46
		bloco(m, Vector3(x, 0.545, -t.z / 2 + 0.34), Vector3(minf(0.62, t.x * (0.68 if travesseiros == 1 else 0.42)), 0.16, 0.34), BRANCO, 0.08)


static func _cama_solteiro(m: Array, t: Vector3) -> void:
	_cama(m, t, Color("#6FA8C9"), Color("#F6D98B"), 1, t.y, MADEIRA)


static func _cama_casal(m: Array, t: Vector3) -> void:
	_cama(m, t, Color("#D9785F"), Color("#F9DDB0"), 2, t.y, MADEIRA_ESCURA)


static func _cama_dossel(m: Array, t: Vector3) -> void:
	var d := Vector3(t.x - 0.16, 0, t.z - 0.12)
	_cama(m, d, Color("#7C6BB0"), Color("#F2D06B"), 2, 1.05, MADEIRA_ESCURA)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p := Vector3(x * (t.x / 2 - 0.05), 0, z * (t.z / 2 - 0.05))
			tubo(m, p, p + Vector3(0, t.y - 0.08, 0), 0.045, 0.035, MADEIRA_ESCURA, 8)
			bola(m, p + Vector3(0, t.y - 0.05, 0), Vector3.ONE * 0.05, LATAO, 8)
			# a cortina amarrada em cada coluna
			tubo(m, p + Vector3(-x * 0.05, 0.75, -z * 0.05), p + Vector3(-x * 0.12, t.y - 0.14, -z * 0.12), 0.05, 0.13, Color("#F6EDE0"), 8)
			tubo(m, p + Vector3(-x * 0.05, 0.75, -z * 0.05), p + Vector3(-x * 0.05, 0.28, -z * 0.05), 0.05, 0.09, Color("#F6EDE0"), 8)
			bloco(m, p + Vector3(-x * 0.05, 0.75, -z * 0.05), Vector3(0.13, 0.05, 0.13), LATAO, 0.02)
	for z: float in [-1.0, 1.0]:
		bloco(m, Vector3(0, t.y - 0.13, z * (t.z / 2 - 0.05)), Vector3(t.x - 0.1, 0.07, 0.06), MADEIRA_ESCURA, 0.02)
	for x: float in [-1.0, 1.0]:
		bloco(m, Vector3(x * (t.x / 2 - 0.05), t.y - 0.13, 0), Vector3(0.06, 0.07, t.z - 0.1), MADEIRA_ESCURA, 0.02)


static func _guarda_roupa(m: Array, t: Vector3) -> void:
	var cor := Color("#E7C28E")
	_pes(m, t, 0.1, MADEIRA_ESCURA)
	bloco(m, Vector3(0, t.y / 2 + 0.02, -0.02), Vector3(t.x, t.y - 0.12, t.z - 0.04), cor, 0.04)
	bloco(m, Vector3(0, t.y - 0.05, 0), Vector3(t.x + 0.04, 0.09, t.z + 0.02), MADEIRA, 0.03)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * t.x / 4, t.y / 2 + 0.16, t.z / 2 - 0.03), Vector3(t.x / 2 - 0.06, t.y - 0.56, 0.05), cor.lightened(0.22), 0.02)
		bloco(m, Vector3(s * t.x / 4, t.y / 2 + 0.16, t.z / 2 - 0.008), Vector3(t.x / 2 - 0.2, t.y - 0.74, 0.03), cor.lightened(0.05), 0.012)
		bola(m, Vector3(s * 0.07, t.y / 2 + 0.1, t.z / 2 + 0.01), Vector3.ONE * 0.03, LATAO, 8)
		bloco(m, Vector3(s * t.x / 4, 0.24, t.z / 2 - 0.03), Vector3(t.x / 2 - 0.06, 0.2, 0.05), cor.lightened(0.22), 0.02)
		bola(m, Vector3(s * t.x / 4, 0.24, t.z / 2 + 0.005), Vector3.ONE * 0.028, LATAO, 8)


static func _gaveteiro(m: Array, t: Vector3, n: int, cor: Color, frente: Color) -> void:
	_pes(m, t, 0.1, MADEIRA_ESCURA, 0.07)
	bloco(m, Vector3(0, t.y / 2 + 0.03, -0.01), Vector3(t.x - 0.04, t.y - 0.12, t.z - 0.04), cor, 0.03)
	bloco(m, Vector3(0, t.y - 0.03, 0), Vector3(t.x, 0.06, t.z), cor.lightened(0.15), 0.025)
	var alto := (t.y - 0.2) / n
	for i in n:
		var y := 0.12 + alto * (i + 0.5)
		bloco(m, Vector3(0, y, t.z / 2 - 0.025), Vector3(t.x - 0.12, alto - 0.035, 0.04), frente, 0.015)
		for x: float in ([0.0] if t.x < 0.6 else [-t.x * 0.22, t.x * 0.22]):
			bola(m, Vector3(x, y, t.z / 2 + 0.005), Vector3.ONE * 0.022, LATAO, 8)


static func _comoda(m: Array, t: Vector3) -> void:
	_gaveteiro(m, t, 3, Color("#8FB7A6"), Color("#CFE5D8"))


static func _criado(m: Array, t: Vector3) -> void:
	_gaveteiro(m, t, 2, MADEIRA, Color("#E7BE8B"))


static func _cesto_roupa(m: Array, t: Vector3) -> void:
	var vime := Color("#D8AF74")
	for i in 5:
		tubo(m, Vector3(0, 0.02 + i * 0.08, 0), Vector3(0, 0.1 + i * 0.08, 0), 0.155 + i * 0.012 + (0.008 if i % 2 == 0 else 0.0), 0.165 + i * 0.012, vime if i % 2 == 0 else vime.darkened(0.12), 12)
	bola(m, Vector3(-0.04, 0.44, 0.02), Vector3(0.14, 0.08, 0.13), Color("#7FA9C6"))
	bola(m, Vector3(0.07, 0.45, -0.03), Vector3(0.1, 0.09, 0.11), Color("#E9826B"))
	bloco(m, Vector3(0.12, 0.36, 0.14), Vector3(0.12, 0.2, 0.04), Color("#F6EDE0"), 0.02)


# --- Sala --------------------------------------------------------------------------------------------------------

static func _estofado(m: Array, t: Vector3, lugares: int, cor: Color, almofadas: Array) -> void:
	_pes(m, t, 0.1, MADEIRA_ESCURA)
	var braco := 0.17
	bloco(m, Vector3(0, 0.2, 0), Vector3(t.x - 0.06, 0.2, t.z - 0.06), cor.darkened(0.08), 0.05)
	bloco(m, Vector3(0, t.y / 2 + 0.05, -t.z / 2 + 0.12), Vector3(t.x - 0.1, t.y - 0.12, 0.24), cor, 0.1)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * (t.x / 2 - braco / 2), 0.33, 0.02), Vector3(braco, 0.46, t.z - 0.06), cor, 0.08)
	var largo := (t.x - braco * 2) / lugares
	for i in lugares:
		var x := -t.x / 2 + braco + largo * (i + 0.5)
		bloco(m, Vector3(x, 0.36, 0.09), Vector3(largo - 0.02, 0.16, t.z - 0.3), cor.lightened(0.12), 0.06)
		bloco(m, Vector3(x, 0.58, -t.z / 2 + 0.28), Vector3(largo - 0.05, 0.32, 0.15), cor.lightened(0.07), 0.07)
	for i in almofadas.size():
		bloco(m, Vector3((-1.0 if i == 0 else 1.0) * (t.x / 2 - braco - 0.15) * (1.0 if lugares > 1 else 0.0), 0.56, -0.02), Vector3(0.3, 0.27, 0.12), almofadas[i], 0.06)


static func _sofa(m: Array, t: Vector3) -> void:
	_estofado(m, t, 2, Color("#5E9C93"), [Color("#F3C25B"), Color("#EE8E6B")])


static func _poltrona(m: Array, t: Vector3) -> void:
	_estofado(m, t, 1, Color("#D98A5B"), [Color("#F8E7C4")])


static func _puff(m: Array, t: Vector3) -> void:
	bola(m, Vector3(0, t.y * 0.48, 0), Vector3(t.x / 2, t.y * 0.48, t.z / 2), Color("#E3A53F"), 14)
	bola(m, Vector3(0, t.y * 0.92, 0), Vector3(0.05, 0.025, 0.05), Color("#B97B22"), 8)


static func _mesa_centro(m: Array, t: Vector3) -> void:
	_pes(m, t, t.y - 0.05, MADEIRA_ESCURA, 0.1, 0.035)
	bloco(m, Vector3(0, t.y - 0.03, 0), t * Vector3(1, 0, 1) + Vector3(0, 0.06, 0), MADEIRA, 0.03)
	bloco(m, Vector3(0, 0.12, 0), Vector3(t.x - 0.2, 0.03, t.z - 0.18), MADEIRA.darkened(0.12), 0.012)
	bloco(m, Vector3(-0.12, 0.16, 0), Vector3(0.24, 0.045, 0.18), Color("#C9584A"), 0.01)
	bloco(m, Vector3(-0.1, 0.2, 0.01), Vector3(0.22, 0.035, 0.17), Color("#5B86B5"), 0.01)


static func _rack_tv(m: Array, t: Vector3) -> void:
	_pes(m, t, 0.12, MADEIRA_ESCURA)
	bloco(m, Vector3(0, 0.29, 0), Vector3(t.x, 0.34, t.z), MADEIRA, 0.035)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * t.x * 0.34, 0.29, t.z / 2), Vector3(t.x * 0.27, 0.25, 0.03), Color("#F0D5A8"), 0.012)
		bola(m, Vector3(s * t.x * 0.235, 0.29, t.z / 2 + 0.02), Vector3.ONE * 0.02, LATAO, 8)
	bloco(m, Vector3(0, 0.29, t.z / 2 - 0.005), Vector3(t.x * 0.34, 0.25, 0.02), PRETO, 0.008)
	bloco(m, Vector3(0, 0.23, t.z / 2 + 0.005), Vector3(0.34, 0.07, 0.03), Color("#5B5560"), 0.01)
	bloco(m, Vector3(0, 0.49, -0.02), Vector3(0.4, 0.04, 0.2), PRETO, 0.015)
	bloco(m, Vector3(0, 0.54, -0.04), Vector3(0.09, 0.1, 0.05), PRETO, 0.015)
	bloco(m, Vector3(0, 0.88, -0.04), Vector3(1.1, 0.64, 0.07), PRETO, 0.03)
	bloco(m, Vector3(0, 0.885, 0.0), Vector3(1.02, 0.55, 0.012), Color("#24303F"), 0.005)
	tubo(m, Vector3(0.58, 0.46, 0.05), Vector3(0.58, 0.58, 0.05), 0.045, 0.055, Color("#EE8E6B"), 10)
	bola(m, Vector3(0.58, 0.66, 0.05), Vector3(0.09, 0.1, 0.09), Color("#6FA35B"), 8)


static func _estante_livros(m: Array, t: Vector3) -> void:
	var cores := [Color("#C9584A"), Color("#F0B94D"), Color("#5B86B5"), Color("#6FA35B"), Color("#F4E6CC"), Color("#8E6BA8"), Color("#E38B5B")]
	bloco(m, Vector3(0, t.y / 2, -t.z / 2 + 0.015), Vector3(t.x, t.y, 0.03), MADEIRA.darkened(0.14), 0.01)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * (t.x / 2 - 0.025), t.y / 2, 0), Vector3(0.05, t.y, t.z), MADEIRA, 0.015)
	var n := 4
	for i in n + 1:
		var y := 0.06 + (t.y - 0.09) * i / n
		bloco(m, Vector3(0, y, 0), Vector3(t.x - 0.04, 0.045, t.z - 0.01), MADEIRA, 0.012)
		if i == n:
			continue
		var x := -t.x / 2 + 0.09
		var k := i * 3
		while x < t.x / 2 - 0.11 - (0.22 if i % 2 == 1 else 0.0):
			var larga := 0.045 + 0.014 * (k % 3)
			var alto := 0.22 + 0.035 * ((k * 5) % 4)
			bloco(m, Vector3(x + larga / 2, y + 0.025 + alto / 2, -0.01), Vector3(larga - 0.005, alto, 0.2), cores[k % cores.size()], 0.008)
			x += larga
			k += 1
		if i == 1:
			tubo(m, Vector3(t.x / 2 - 0.17, y + 0.02, 0), Vector3(t.x / 2 - 0.17, y + 0.14, 0), 0.05, 0.065, Color("#F4E6CC"), 10)
			bola(m, Vector3(t.x / 2 - 0.17, y + 0.22, 0), Vector3(0.09, 0.1, 0.09), Color("#6FA35B"), 8)
		elif i == 3:
			bola(m, Vector3(t.x / 2 - 0.17, y + 0.11, 0), Vector3.ONE * 0.085, Color("#7FB4CF"), 10)
			tubo(m, Vector3(t.x / 2 - 0.17, y + 0.02, 0), Vector3(t.x / 2 - 0.17, y + 0.04, 0), 0.06, 0.05, LATAO, 10)


static func _violao(m: Array, t: Vector3) -> void:
	# o apoio e o violão em pé, um tico deitado pra trás
	for s: float in [-1.0, 1.0]:
		tubo(m, Vector3(s * 0.17, 0, 0.13), Vector3(0, 0.45, -0.1), 0.014, 0.014, PRETO, 6)
	tubo(m, Vector3(0, 0, -0.16), Vector3(0, 0.45, -0.1), 0.014, 0.014, PRETO, 6)
	bloco(m, Vector3(0, 0.1, 0.07), Vector3(0.3, 0.025, 0.14), PRETO, 0.01)
	var corpo := Color("#D9893E")
	var de := Vector3(0, 0.14, 0.07)
	var dir := Vector3(0, 0.98, -0.17).normalized()
	var fundo := Vector3(0, 0.17, 0.98).normalized()
	tubo(m, de + dir * 0.15 - fundo * 0.045, de + dir * 0.15 + fundo * 0.045, 0.17, 0.17, corpo, 14)
	tubo(m, de + dir * 0.36 - fundo * 0.045, de + dir * 0.36 + fundo * 0.045, 0.13, 0.13, corpo, 14)
	tubo(m, de + dir * 0.3 + fundo * 0.04, de + dir * 0.3 + fundo * 0.05, 0.05, 0.05, PRETO, 12)
	tubo(m, de + dir * 0.12 + fundo * 0.05, de + dir * 0.12 + fundo * 0.062, 0.05, 0.045, MADEIRA_ESCURA, 6)
	tubo(m, de + dir * 0.4 + fundo * 0.045, de + dir * 0.8 + fundo * 0.045, 0.026, 0.022, MADEIRA_ESCURA, 6)
	tubo(m, de + dir * 0.8 + fundo * 0.04, de + dir * 0.93 + fundo * 0.02, 0.035, 0.042, MADEIRA_ESCURA, 6)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			bola(m, de + dir * (0.83 + i * 0.06) + fundo * 0.03 + Vector3(s * 0.05, 0, 0), Vector3.ONE * 0.013, BRANCO, 6)


static func _piano(m: Array, t: Vector3) -> void:
	var cor := Color("#6B4632")
	bloco(m, Vector3(0, t.y / 2, -0.12), Vector3(t.x, t.y, t.z - 0.28), cor, 0.03)
	bloco(m, Vector3(0, t.y - 0.02, -0.1), Vector3(t.x + 0.03, 0.05, t.z - 0.22), cor.lightened(0.12), 0.02)
	bloco(m, Vector3(0, 0.58, 0.14), Vector3(t.x, 0.1, 0.3), cor, 0.02)
	bloco(m, Vector3(0, 0.638, 0.17), Vector3(t.x - 0.14, 0.025, 0.2), BRANCO, 0.006)
	var n := 14
	for i in n - 1:
		if i % 7 in [2, 6]:
			continue
		bloco(m, Vector3(-(t.x - 0.14) / 2 + (i + 1) * (t.x - 0.14) / n, 0.655, 0.125), Vector3(0.035, 0.02, 0.11), PRETO, 0.005)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * (t.x / 2 - 0.05), 0.3, 0.22), Vector3(0.08, 0.56, 0.08), cor, 0.02)
	bloco(m, Vector3(0, 0.86, 0.045), Vector3(0.5, 0.24, 0.02), BRANCO, 0.006)
	for i in 4:
		bloco(m, Vector3(0, 0.8 + i * 0.045, 0.057), Vector3(0.4, 0.006, 0.004), PRETO, 0.001)
	bola(m, Vector3(0.48, t.y + 0.05, -0.12), Vector3(0.05, 0.05, 0.05), Color("#EE8E6B"), 8)
	for i in 2:
		bloco(m, Vector3(-0.06 + i * 0.12, 0.05, 0.05), Vector3(0.05, 0.03, 0.1), LATAO, 0.01)


static func _fliperama(m: Array, t: Vector3) -> void:
	var cor := Color("#4B4F9C")
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * (t.x / 2 - 0.03), t.y / 2, -0.08), Vector3(0.06, t.y, t.z - 0.18), Color("#EE6B8B"), 0.02)
	bloco(m, Vector3(0, 0.42, -0.04), Vector3(t.x - 0.08, 0.84, t.z - 0.12), cor, 0.03)
	bloco(m, Vector3(0, 0.88, 0.14), Vector3(t.x, 0.09, 0.42), PRETO, 0.03)
	tubo(m, Vector3(-0.17, 0.92, 0.18), Vector3(-0.17, 1.0, 0.18), 0.014, 0.014, CLARO, 6)
	bola(m, Vector3(-0.17, 1.02, 0.18), Vector3.ONE * 0.035, Color("#E94F4F"), 8)
	for i in 4:
		tubo(m, Vector3(0.03 + (i % 2) * 0.1, 0.92, 0.12 + (i / 2) * 0.1), Vector3(0.03 + (i % 2) * 0.1, 0.945, 0.12 + (i / 2) * 0.1), 0.03, 0.026, [Color("#F3C25B"), Color("#5ED1C2"), Color("#E94F4F"), Color("#7FB4CF")][i], 10)
	bloco(m, Vector3(0, 1.16, -0.1), Vector3(t.x - 0.08, 0.52, 0.3), PRETO, 0.02)
	bloco(m, Vector3(0, 1.17, 0.055), Vector3(0.48, 0.38, 0.012), Color("#1D3B57"), 0.005)
	for p: Array in [[-0.12, 1.28, "#F3C25B"], [0.0, 1.28, "#F3C25B"], [0.12, 1.28, "#F3C25B"], [-0.06, 1.21, "#5ED1C2"], [0.06, 1.21, "#5ED1C2"], [0.03, 1.05, "#FFFFFF"]]:
		bloco(m, Vector3(p[0], p[1], 0.066), Vector3(0.05, 0.035, 0.008), Color(str(p[2])), 0.003)
	bloco(m, Vector3(0, t.y - 0.13, -0.03), Vector3(t.x - 0.06, 0.22, 0.42), Color("#F3C25B"), 0.03)
	bloco(m, Vector3(0, t.y - 0.13, 0.185), Vector3(0.44, 0.1, 0.02), Color("#EE6B8B"), 0.01)
	bloco(m, Vector3(0, 0.45, 0.275), Vector3(0.26, 0.3, 0.02), PRETO, 0.01)


static func _cafeteira(m: Array, t: Vector3) -> void:
	var cor := Color("#D9594C")
	bloco(m, Vector3(0, 0.025, 0.01), Vector3(t.x, 0.05, t.z), cor, 0.02)
	bloco(m, Vector3(0, 0.17, -t.z / 2 + 0.05), Vector3(t.x, 0.32, 0.1), cor, 0.03)
	bloco(m, Vector3(0, t.y - 0.05, 0), Vector3(t.x, 0.1, t.z - 0.02), cor, 0.035)
	tubo(m, Vector3(0, 0.055, 0.03), Vector3(0, 0.17, 0.03), 0.08, 0.065, Color("#4A2E22"), 12)
	tubo(m, Vector3(0, 0.17, 0.03), Vector3(0, 0.2, 0.03), 0.07, 0.05, PRETO, 12)
	bloco(m, Vector3(0.1, 0.13, 0.05), Vector3(0.025, 0.09, 0.025), PRETO, 0.01)
	bola(m, Vector3(0, t.y - 0.05, t.z / 2 - 0.01), Vector3.ONE * 0.018, Color("#FFE9A8"), 6)


# --- Chão e parede -----------------------------------------------------------------------------------------------

static func _tapete(m: Array, t: Vector3, borda: Color, meio: Color, detalhe: Color) -> void:
	bloco(m, Vector3(0, 0.012, 0), Vector3(t.x, 0.024, t.z), borda, 0.012)
	bloco(m, Vector3(0, 0.017, 0), Vector3(t.x - 0.18, 0.026, t.z - 0.18), meio, 0.012)
	bloco(m, Vector3(0, 0.02, 0), Vector3(t.x - 0.42, 0.026, t.z - 0.42), detalhe, 0.012)
	bloco(m, Vector3(0, 0.023, 0), Vector3(t.x - 0.52, 0.026, t.z - 0.52), meio, 0.012)
	var n := int(t.z / 0.09)
	for i in n:  # a franja
		for s: float in [-1.0, 1.0]:
			bloco(m, Vector3(s * (t.x / 2 + 0.015), 0.008, -t.z / 2 + (i + 0.5) * t.z / n), Vector3(0.05, 0.012, 0.035), BRANCO, 0.005)


static func _tapete_fofo(m: Array, t: Vector3) -> void:
	_tapete(m, t, Color("#D9785F"), Color("#F7E3BF"), Color("#EDB06A"))


static func _tapete_grande(m: Array, t: Vector3) -> void:
	_tapete(m, t, Color("#4F7F8C"), Color("#F2E6CF"), Color("#9CC3C9"))
	for x in 3:
		bola(m, Vector3((x - 1) * t.x * 0.2, 0.036, 0), Vector3(0.13, 0.008, 0.13), Color("#D9785F") if x != 1 else Color("#F0B94D"), 12)


static func _moldura(m: Array, t: Vector3, cor: Color, fundo: Color) -> void:
	bloco(m, Vector3(0, t.y / 2, 0), t, cor, 0.02)
	bloco(m, Vector3(0, t.y / 2, t.z / 2), Vector3(t.x - 0.1, t.y - 0.1, 0.012), fundo, 0.004)


## A foto da família: três rostinhos e o sol.
static func _quadro_familia(m: Array, t: Vector3) -> void:
	_moldura(m, t, MADEIRA, Color("#BFE0EA"))
	var z := t.z / 2 + 0.008
	bloco(m, Vector3(0, 0.11, z), Vector3(t.x - 0.11, 0.12, 0.008), Color("#8CBF7A"), 0.003)
	for p: Array in [[-0.17, 0.2, 0.075, "#E8B48A", "#5B3A29", "#C9584A"], [0.17, 0.2, 0.075, "#D9986B", "#2A1B1B", "#5B86B5"], [0.0, 0.15, 0.06, "#E8B48A", "#8A5A3C", "#F0B94D"]]:
		bloco(m, Vector3(p[0], p[1], z + 0.006), Vector3(p[2] * 1.9, 0.14, 0.01), Color(str(p[5])), 0.004)
		bola(m, Vector3(p[0], p[1] + 0.13, z + 0.006), Vector3(p[2], p[2] * 1.1, 0.014), Color(str(p[3])), 12)
		bola(m, Vector3(p[0], p[1] + 0.13 + p[2] * 0.65, z + 0.008), Vector3(p[2] * 1.05, p[2] * 0.55, 0.014), Color(str(p[4])), 10)
	bola(m, Vector3(-0.27, 0.47, z), Vector3(0.05, 0.05, 0.008), Color("#FFD975"), 10)


static func _quadro_praia(m: Array, t: Vector3) -> void:
	_moldura(m, t, CLARO, Color("#F9C98B"))
	var z := t.z / 2 + 0.008
	bola(m, Vector3(0.18, 0.36, z), Vector3(0.11, 0.11, 0.008), Color("#F2785C"), 14)
	bloco(m, Vector3(0, 0.23, z + 0.004), Vector3(t.x - 0.11, 0.2, 0.008), Color("#4FA3B5"), 0.003)
	for i in 3:
		bloco(m, Vector3(0.18 - i * 0.02, 0.29 - i * 0.05, z + 0.01), Vector3(0.24 - i * 0.05, 0.014, 0.004), Color("#F9C98B"), 0.001)
	bloco(m, Vector3(0, 0.1, z + 0.008), Vector3(t.x - 0.11, 0.1, 0.008), Color("#F2DDA9"), 0.003)
	tubo(m, Vector3(-0.3, 0.1, z + 0.014), Vector3(-0.24, 0.4, z + 0.014), 0.016, 0.011, MADEIRA_ESCURA, 6)
	for i in 5:
		var a := PI * (0.05 + i * 0.225)
		bola(m, Vector3(-0.24 + cos(a) * 0.09, 0.41 + sin(a) * 0.035, z + 0.016), Vector3(0.085, 0.022, 0.008), Color("#5E9C5B"), 8)


static func _relogio(m: Array, t: Vector3) -> void:
	var c := Vector3(0, t.y / 2, 0)
	tubo(m, c - Vector3(0, 0, t.z / 2), c + Vector3(0, 0, t.z / 2 - 0.01), t.x / 2, t.x / 2 - 0.01, Color("#D9785F"), 20)
	tubo(m, c, c + Vector3(0, 0, t.z / 2 - 0.004), t.x / 2 - 0.05, t.x / 2 - 0.05, BRANCO, 20)
	for i in 12:
		var d := Vector3(sin(TAU * i / 12), cos(TAU * i / 12), 0) * (t.x / 2 - 0.075)
		bloco(m, c + d + Vector3(0, 0, t.z / 2), Vector3.ONE * (0.022 if i % 3 == 0 else 0.012), PRETO, 0.004)
	tubo(m, c + Vector3(0, 0, t.z / 2 + 0.004), c + Vector3(0.07, 0.05, t.z / 2 + 0.004), 0.011, 0.007, PRETO, 6)
	tubo(m, c + Vector3(0, 0, t.z / 2 + 0.008), c + Vector3(-0.03, 0.12, t.z / 2 + 0.008), 0.008, 0.005, PRETO, 6)


# --- O que já vem na casa ----------------------------------------------------------------------------------------

static func _fixo_vaso(m: Array, t: Vector3) -> void:
	bloco(m, Vector3(0, 0.56, -t.z / 2 + 0.1), Vector3(t.x - 0.04, 0.42, 0.18), BRANCO, 0.05)
	bloco(m, Vector3(0, 0.79, -t.z / 2 + 0.1), Vector3(t.x, 0.05, 0.21), BRANCO.darkened(0.04), 0.02)
	tubo(m, Vector3(0, 0, 0.0), Vector3(0, 0.3, 0.08), 0.13, 0.18, BRANCO, 14)
	bola(m, Vector3(0, 0.34, 0.1), Vector3(0.2, 0.07, 0.24), BRANCO, 14)
	bola(m, Vector3(0, 0.39, 0.1), Vector3(0.21, 0.035, 0.25), Color("#8FC0C9"), 14)
	bloco(m, Vector3(0.14, 0.7, -t.z / 2 + 0.2), Vector3(0.06, 0.03, 0.03), LATAO, 0.01)


static func _fixo_pia(m: Array, t: Vector3) -> void:
	bloco(m, Vector3(0, 0.36, 0), Vector3(t.x - 0.06, 0.62, t.z - 0.06), Color("#8FC0C9"), 0.03)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * t.x * 0.23, 0.36, t.z / 2 - 0.02), Vector3(t.x * 0.4, 0.5, 0.03), Color("#B8DADF"), 0.015)
		bola(m, Vector3(s * 0.05, 0.42, t.z / 2 + 0.005), Vector3.ONE * 0.018, LATAO, 8)
	bloco(m, Vector3(0, 0.72, 0), Vector3(t.x, 0.1, t.z), BRANCO, 0.04)
	bola(m, Vector3(0, 0.77, 0.03), Vector3(0.18, 0.014, 0.13), Color("#CFE3E6"), 14)
	tubo(m, Vector3(0, 0.76, -0.14), Vector3(0, 0.9, -0.14), 0.016, 0.014, LATAO, 8)
	tubo(m, Vector3(0, 0.9, -0.14), Vector3(0, 0.88, -0.03), 0.014, 0.012, LATAO, 8)
	# espelho redondo
	tubo(m, Vector3(0, 1.4, -t.z / 2), Vector3(0, 1.4, -t.z / 2 + 0.03), 0.25, 0.25, LATAO, 32)
	tubo(m, Vector3(0, 1.4, -t.z / 2 + 0.02), Vector3(0, 1.4, -t.z / 2 + 0.036), 0.22, 0.22, Color("#D4ECF2"), 32)


static func _fixo_chuveiro(m: Array, t: Vector3) -> void:
	bloco(m, Vector3(0, 0.05, 0), Vector3(t.x, 0.1, t.z), BRANCO, 0.04)
	bloco(m, Vector3(0, 0.1, 0), Vector3(t.x - 0.14, 0.015, t.z - 0.14), Color("#CFE3E6"), 0.006)
	# azulejo atrás
	for i in 5:
		for k in 9:
			bloco(m, Vector3(-t.x / 2 + (i + 0.5) * t.x / 5, 0.12 + (k + 0.5) * 0.21, -t.z / 2 + 0.012), Vector3(t.x / 5 - 0.012, 0.198, 0.024), Color("#BFE0E6") if (i + k) % 2 == 0 else Color("#E4F2F3"), 0.006)
	tubo(m, Vector3(0, 0.9, -t.z / 2 + 0.05), Vector3(0, 1.9, -t.z / 2 + 0.05), 0.015, 0.015, LATAO, 8)
	tubo(m, Vector3(0, 1.9, -t.z / 2 + 0.05), Vector3(0, 1.95, -0.1), 0.015, 0.015, LATAO, 8)
	tubo(m, Vector3(0, 1.95, -0.1), Vector3(0, 1.88, -0.08), 0.03, 0.1, LATAO, 12)
	for s: float in [-1.0, 1.0]:
		bola(m, Vector3(s * 0.08, 0.95, -t.z / 2 + 0.07), Vector3.ONE * 0.03, LATAO, 8)
	# a cortina recolhida de um lado
	tubo(m, Vector3(-t.x / 2, 2.0, t.z / 2 - 0.03), Vector3(t.x / 2, 2.0, t.z / 2 - 0.03), 0.013, 0.013, LATAO, 8)
	for i in 5:
		tubo(m, Vector3(-t.x / 2 + 0.04 + i * 0.055, 0.2, t.z / 2 - 0.03), Vector3(-t.x / 2 + 0.04 + i * 0.055, 2.0, t.z / 2 - 0.03), 0.04, 0.03, Color("#F3C25B") if i % 2 == 0 else Color("#F9E2AE"), 8)


static func _fixo_horta(m: Array, t: Vector3) -> void:
	_pes(m, t, 0.32, MADEIRA_ESCURA, 0.08, 0.04)
	bloco(m, Vector3(0, 0.36, 0), Vector3(t.x, 0.26, t.z), MADEIRA, 0.03)
	bloco(m, Vector3(0, 0.36, t.z / 2), Vector3(t.x - 0.1, 0.05, 0.02), MADEIRA.lightened(0.15), 0.01)
	bloco(m, Vector3(0, 0.485, 0), Vector3(t.x - 0.1, 0.03, t.z - 0.1), Color("#5B3A29"), 0.01)


static func _fixo_trofeus(m: Array, t: Vector3) -> void:
	bloco(m, Vector3(0, 0.3, 0), Vector3(t.x, 0.6, t.z), MADEIRA_ESCURA, 0.03)
	for i in 4:
		bloco(m, Vector3(-t.x / 2 + (i + 0.5) * t.x / 4, 0.3, t.z / 2), Vector3(t.x / 4 - 0.06, 0.46, 0.03), MADEIRA, 0.015)
		bola(m, Vector3(-t.x / 2 + (i + 0.5) * t.x / 4, 0.42, t.z / 2 + 0.02), Vector3.ONE * 0.022, LATAO, 8)
	bloco(m, Vector3(0, 1.25, -t.z / 2 + 0.02), Vector3(t.x, 1.3, 0.04), Color("#6E4128"), 0.01)
	for y: float in [1.1, 1.55]:
		bloco(m, Vector3(0, y, 0), Vector3(t.x - 0.04, 0.04, t.z - 0.06), MADEIRA_ESCURA, 0.012)
	for s: float in [-1.0, 1.0]:
		bloco(m, Vector3(s * (t.x / 2 - 0.03), 1.25, 0), Vector3(0.06, 1.3, t.z - 0.04), MADEIRA_ESCURA, 0.015)
	bloco(m, Vector3(0, 1.88, 0), Vector3(t.x + 0.04, 0.06, t.z), MADEIRA_ESCURA, 0.02)


## Um troféu (InteriorCasa põe um por conquista).
static func trofeu(m: Array, p: Vector3, i: int) -> void:
	var cor: Color = [LATAO, Color("#C9CED3"), Color("#D08A55")][i % 3]
	bloco(m, p + Vector3(0, 0.03, 0), Vector3(0.12, 0.06, 0.12), PRETO, 0.012)
	tubo(m, p + Vector3(0, 0.06, 0), p + Vector3(0, 0.14, 0), 0.02, 0.018, cor, 8)
	if i % 2 == 0:
		tubo(m, p + Vector3(0, 0.14, 0), p + Vector3(0, 0.27, 0), 0.035, 0.075, cor, 12)
		for s: float in [-1.0, 1.0]:
			bola(m, p + Vector3(s * 0.08, 0.22, 0), Vector3(0.02, 0.035, 0.014), cor, 6)
	else:
		bola(m, p + Vector3(0, 0.21, 0), Vector3.ONE * 0.075, cor, 10)


## O que cresce na horta: `f` de 0 (acabou de plantar) a 1 (pronto pra colher).
static func plantinhas(f: float) -> ArrayMesh:
	var m := nova()
	for i in 6:
		var p := Vector3(-0.63 + i * 0.252, 0.5, 0.06 if i % 2 == 0 else -0.07)
		var alto := lerpf(0.07, 0.24, f)
		tubo(m, p, p + Vector3(0, alto, 0), 0.01, 0.008, Color("#5E8F45"), 6)
		bola(m, p + Vector3(0, alto, 0), Vector3(0.09, 0.07, 0.09) * lerpf(0.45, 1.0, f), Color("#7DB35C") if i % 3 != 1 else Color("#93C46B"), 8)
		if f >= 1.0 and i % 2 == 0:
			for k in 3:
				bola(m, p + Vector3(cos(k * 2.1) * 0.075, alto - 0.03 + k * 0.02, sin(k * 2.1) * 0.075), Vector3.ONE * 0.032, Color("#E4513B"), 8)
	return fechar(m)
