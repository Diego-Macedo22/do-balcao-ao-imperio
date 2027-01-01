class_name Mechas
extends RefCounted
## As malhas de mechas que todo cabelo do salão usa (fios.gdshader põe cada uma no lugar). São sempre as mesmas: o que muda é a grade
## do CabeloVivo. `perto` é a versão do cabeleireiro e dos retratos; a outra, mais leve, é a de quem anda pela loja.

const TIPOS := 4
const QUANTAS := [[240, 34], [92, 0], [860, 0], [64, 0]]  # [em pé, deitadas no topo] por tipo
const LONGE := [[96, 16], [44, 0], [260, 0], [40, 0]]

static var _prontas := {}
static var _sombra: Shader
static var _base: Shader


static func malha(tipo: int, perto: bool) -> ArrayMesh:
	var chave := tipo * 2 + int(perto)
	if not _prontas.has(chave):
		_prontas[chave] = _tufos(perto) if tipo == 2 else _fitas(tipo, perto)
	return _prontas[chave]


static func material(tipo: int) -> ShaderMaterial:
	if _sombra == null:
		_sombra = load("res://src/oficina/salao/fios.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _sombra
	m.set_shader_parameter("tipo", tipo)
	return m


static func base() -> ShaderMaterial:
	if _base == null:
		_base = load("res://src/oficina/salao/cabelo_base.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _base
	return m


static func _nova(v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, c0: PackedFloat32Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-0.75, -0.55, -0.75), Vector3(1.5, 1.7, 1.5))
	return m


static func _fitas(tipo: int, perto: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + tipo
	var q: Array = (QUANTAS if perto else LONGE)[tipo]
	var ao_longo: int = [[12, 84, 0, 40], [7, 44, 0, 18]][0 if perto else 1][tipo]
	var de_lado := 4 if perto else 3
	if tipo == 1:
		de_lado = 3
	var gorda := 1.0 if perto else 1.5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var idx := PackedInt32Array()
	for k: int in q[0] + q[1]:
		var deita: bool = k >= q[0]
		var u: float = (k + rng.randf_range(-0.4, 0.4)) / float(q[0])
		var v0 := rng.randf_range(0.2, 3.6)
		var ate := 1.0
		var larga: float = [0.040, 0.030, 0.0, 0.027][tipo] * rng.randf_range(0.75, 1.3) * gorda
		if deita:
			u = (k - q[0] + 0.5 + rng.randf_range(-0.3, 0.3)) / float(q[1])
			v0 = rng.randf_range(0.0, 0.06)
			ate = rng.randf_range(0.90, 1.0)
		elif tipo == 0 and k % 3 == 0:  # as de cima, mais curtas: é o que dá camada
			ate = rng.randf_range(0.55, 0.93)
		elif tipo == 0:
			ate = rng.randf_range(0.96, 1.0)
		elif tipo == 3:
			u = (k + 0.5) / float(q[0])
			v0 = 0.2 if k % 2 == 0 else 1.4
		var acaso := rng.randf()
		var ini := v.size()
		for a in ao_longo + 1:
			for b in de_lado:
				v.append(Vector3.ZERO)
				uv.append(Vector2(fposmod(u, 1.0) if not deita else u, lerpf(-1.0, 1.0, b / float(de_lado - 1))))
				uv2.append(Vector2(a / float(ao_longo), acaso))
				c0.append_array([v0, ate, larga, 1.0 if deita else 0.0])
		for a in ao_longo:
			for b in de_lado - 1:
				var i := ini + a * de_lado + b
				idx.append_array([i, i + de_lado, i + 1, i + 1, i + de_lado, i + de_lado + 1])
	return _nova(v, uv, uv2, c0, idx)


## Crespo: domos miúdos por toda a superfície, como uma nuvem.
static func _tufos(perto: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var n: int = (QUANTAS if perto else LONGE)[2][0]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var idx := PackedInt32Array()
	const G := 7
	for k in n:
		var f := (k + 0.5) / n  # do cocuruto à ponta, mais junto embaixo porque a volta é maior
		var u := fposmod(k * 0.6180339887, 1.0)
		var j := sqrt(f)
		var larga := rng.randf_range(0.020, 0.046) * (1.0 if perto else 1.6)
		var acaso := rng.randf()
		var ini := v.size()
		for a in 2:
			for b in G:
				v.append(Vector3.ZERO)
				uv.append(Vector2(u, b / float(G) * 2.0 - 1.0))
				uv2.append(Vector2([0.55, 1.0][a], acaso))
				c0.append_array([0.0, j, larga, 0.0])
		v.append(Vector3.ZERO)
		uv.append(Vector2(u, 0.0))
		uv2.append(Vector2(0.0, acaso))
		c0.append_array([0.0, j, larga, 0.0])
		for b in G:
			var d := (b + 1) % G
			idx.append_array([ini + 2 * G, ini + b, ini + d, ini + b, ini + G + b, ini + G + d, ini + b, ini + G + d, ini + d])
	return _nova(v, uv, uv2, c0, idx)
