class_name Relevo
extends RefCounted
## Altura da comida vista de cima, numa gradinha: o molho riscado e o que se polvilha pousam em cima dela em vez de
## ficar boiando numa altura fixa. Sai das malhas do próprio prato, então vale pra qualquer prato novo.

const N := 52
const LADO := 0.26  # metros cobertos, em volta do meio do prato
const PASSO := LADO / N

var _y := PackedFloat32Array()  # altura de cada casa
var _liso := PackedFloat32Array()  # a mesma, alisada: cordão de molho não cai em degrau


## Junta os nós (louça, comida), cada um já no lugar em relação ao prato. O que é pitada (MultiMesh) não conta.
static func de(nos: Array) -> Relevo:
	var r := Relevo.new()
	r._y.resize(N * N)
	for no in nos:
		r._somar(no, Transform3D.IDENTITY)
	r._alisar()
	return r


func _somar(no: Node, t: Transform3D) -> void:
	var aqui := t
	if no is Node3D:
		if not (no as Node3D).visible:
			return
		aqui = t * (no as Node3D).transform
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		var f := (no as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size() - 2, 3):
			_triangulo(aqui * f[i], aqui * f[i + 1], aqui * f[i + 2])
	for filho in no.get_children():
		_somar(filho, aqui)


func _triangulo(a: Vector3, b: Vector3, c: Vector3) -> void:
	var meio := LADO / 2.0
	var x0 := maxi(int(floor((minf(a.x, minf(b.x, c.x)) + meio) / PASSO)), 0)
	var x1 := mini(int(floor((maxf(a.x, maxf(b.x, c.x)) + meio) / PASSO)), N - 1)
	var z0 := maxi(int(floor((minf(a.z, minf(b.z, c.z)) + meio) / PASSO)), 0)
	var z1 := mini(int(floor((maxf(a.z, maxf(b.z, c.z)) + meio) / PASSO)), N - 1)
	if x0 > x1 or z0 > z1:
		return
	if x0 == x1 and z0 == z1:  # menor que uma casa
		_y[z0 * N + x0] = maxf(_y[z0 * N + x0], maxf(a.y, maxf(b.y, c.y)))
		return
	var area := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(area) < 1e-9:  # em pé
		return
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			var px := (x + 0.5) * PASSO - meio - c.x
			var pz := (z + 0.5) * PASSO - meio - c.z
			var u := ((b.z - c.z) * px + (c.x - b.x) * pz) / area
			var v := ((c.z - a.z) * px + (a.x - c.x) * pz) / area
			if u >= -0.02 and v >= -0.02 and u + v <= 1.02:
				_y[z * N + x] = maxf(_y[z * N + x], a.y * u + b.y * v + c.y * (1.0 - u - v))


func _alisar() -> void:
	_liso = _y.duplicate()
	for vez in 2:
		var antes := _liso.duplicate()
		for z in range(1, N - 1):
			for x in range(1, N - 1):
				var i := z * N + x
				var media := (antes[i] * 2.0 + antes[i - 1] + antes[i + 1] + antes[i - N] + antes[i + N]) / 6.0
				_liso[i] = maxf(media, _y[i])  # nunca entra na comida


func _ler(g: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + LADO / 2.0) / PASSO - 0.5, 0.0, N - 1.001)
	var fz := clampf((z + LADO / 2.0) / PASSO - 0.5, 0.0, N - 1.001)
	var i := int(fz) * N + int(fx)
	var u := fx - int(fx)
	var v := fz - int(fz)
	return lerpf(lerpf(g[i], g[i + 1], u), lerpf(g[i + N], g[i + N + 1], u), v)


## Altura pra um grão.
func em(x: float, z: float) -> float:
	return _ler(_y, x, z)


## Altura pro cordão de molho.
func molho(x: float, z: float) -> float:
	return _ler(_liso, x, z)


## Pousa as pitadas, com a espalhada de altura que elas já tinham. O que caiu fora do prato fica na bancada.
func pousar(pontos: Array) -> Array:
	return pontos.filter(func(p): return em(p.x, p.z) > 0.004).map(func(p): return Vector3(p.x, em(p.x, p.z) + fmod(absf(p.y), 0.002), p.z))
