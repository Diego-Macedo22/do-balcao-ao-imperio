class_name MaosGuidao
extends Node3D
## As mãos do jogador fechadas nas manoplas (só nos olhos). Mão gordinha de boneco, feita em código: palma por cima,
## quatro dedos dobrados em volta da manopla, polegar por baixo, punho e manga com barra virada. Cada mão é uma malha
## e cada braço outra (duas cores no vértice, um material só): 4 draw calls e ~1300 triângulos no total.
## Espaço da mão: origem no meio da manopla, X pra fora da moto, Y pra cima, Z pra quem pilota.

const PUNHO := Vector3(0.0, 0.026, 0.112)  # onde o braço dobra
const CORES := {
	"feminino": {"pele": Color("#F0BE9B"), "manga": Color("#F4C95D"), "barra": Color("#FFF1D6")},
	"masculino": {"pele": Color("#E2A27C"), "manga": Color("#F4C95D"), "barra": Color("#FFF1D6")}}

var _cores := {}
var _bracos := {}  # lado -> MeshInstance3D
static var _material: StandardMaterial3D


## `punhos`: lado -> posição no guidão.
static func criar(punhos: Dictionary) -> MaosGuidao:
	var m := MaosGuidao.new()
	m.name = "Maos"
	var cor := _cores_atuais()
	m._cores = cor
	for lado in punhos:
		var s := -1.0 if lado == "esquerdo" else 1.0
		var mao := m._peca(_malha_mao(s, cor["pele"]), "Mao_" + lado, m)
		mao.position = punhos[lado]
		mao.rotation = Vector3(0.0, -0.10 * s, -0.10 * s)  # o cotovelo fica um pouco pra fora
		var braco := m._peca(_malha_braco(cor), "Braco_" + lado, mao)
		braco.position = PUNHO
		m._bracos[lado] = braco
	return m


static func _cores_atuais() -> Dictionary:
	var cor: Dictionary = (CORES["masculino" if Jogo.personagem == "masculino" else "feminino"] as Dictionary).duplicate()
	var ap := GuardaRoupa.cores_da_roupa(Jogo.aparencia)
	if ap.has("pele"):
		cor["pele"] = Color(str(ap["pele"]))
	if ap.has("camisa"):
		cor["manga"] = Color(str(ap["camisa"]))
	return cor


# O veículo já pode estar estacionado há várias trocas de roupa.
func atualizar_roupa() -> void:
	var cor := _cores_atuais()
	if cor == _cores:
		return
	for lado in _bracos:
		var braco: MeshInstance3D = _bracos[lado]
		if cor.pele != _cores.pele:
			var mao := braco.get_parent() as MeshInstance3D
			mao.mesh = _malha_mao(-1.0 if lado == "esquerdo" else 1.0, cor.pele)
		braco.mesh = _malha_braco(cor)
	_cores = cor


func _peca(malha: ArrayMesh, nome: String, pai: Node3D) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.name = nome
	p.mesh = malha
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
	p.material_override = _material
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(p)
	return p


## Os braços saem sempre do ombro de quem olha, mesmo com a moto no grau ou o guidão virado.
func apontar(olhos: Camera3D, corpo: Node3D) -> void:
	for lado in _bracos:
		var b: MeshInstance3D = _bracos[lado]
		var s := -1.0 if lado == "esquerdo" else 1.0
		var ombro := olhos.global_position + corpo.global_basis * Vector3(0.27 * s, -0.42, 0.02)
		var dir := (b.get_parent() as Node3D).global_basis.inverse() * (ombro - b.global_position)
		dir = dir.normalized()
		if dir.z < 0.35:  # punho não dobra pra trás
			dir = Vector3(dir.x, dir.y, 0.35).normalized()
		b.quaternion = Quaternion(Vector3.BACK, dir)


# --- Malha -----------------------------------------------------------------------------------

static func _malha_mao(s: float, pele: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	# dorso e palma: chata nos nós dos dedos, redonda no punho
	_tubo(st, [
		[Vector3(0, 0.040, -0.030), 0.050, 0.014], [Vector3(0, 0.049, -0.008), 0.057, 0.021],
		[Vector3(0, 0.049, 0.030), 0.056, 0.026], [Vector3(0, 0.038, 0.070), 0.045, 0.028],
		[Vector3(0, 0.028, 0.100), 0.034, 0.028], [Vector3(0, 0.024, 0.128), 0.032, 0.029]], 10, pele)
	# dedos: do nó, por cima e pela frente da manopla, até fechar embaixo
	for i in 4:
		var x := (-0.0415 + i * 0.0275) * s  # o indicador fica do lado de dentro
		var curto: float = [0.98, 1.05, 1.0, 0.86][i]
		var r: float = [0.0150, 0.0156, 0.0150, 0.0132][i]
		var pts := []
		for par in [[82.0, 0.052, 1.08], [28.0, 0.057 * curto, 1.06], [-22.0, 0.054 * curto, 1.0], [-75.0, 0.047, 0.92], [-118.0, 0.043, 0.78]]:
			var a := deg_to_rad(par[0])
			pts.append([Vector3(x, sin(a) * par[1], -cos(a) * par[1]), r * par[2], r * par[2]])
		_tubo(st, pts, 7, pele.darkened(0.03 + 0.02 * (i % 2)))
	# polegar: sai da palma pelo lado de dentro e abraça por baixo
	_tubo(st, [
		[Vector3(-0.036 * s, 0.030, 0.052), 0.020, 0.020], [Vector3(-0.055 * s, 0.004, 0.046), 0.0185, 0.0185],
		[Vector3(-0.056 * s, -0.030, 0.026), 0.0165, 0.0165], [Vector3(-0.044 * s, -0.046, -0.004), 0.0140, 0.0140]], 8, pele.darkened(0.05))
	st.generate_normals()
	return st.commit()


static func _malha_braco(cor: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pele: Color = cor["pele"]
	_tubo(st, [[Vector3(0, 0, -0.012), 0.030, 0.028], [Vector3(0, 0, 0.03), 0.034, 0.031], [Vector3(0, 0, 0.075), 0.038, 0.035]], 10, pele)
	_tubo(st, [[Vector3(0, 0, 0.052), 0.050, 0.046], [Vector3(0, 0, 0.060), 0.055, 0.051], [Vector3(0, 0, 0.084), 0.056, 0.052],
		[Vector3(0, 0, 0.092), 0.051, 0.047]], 12, cor["barra"])
	_tubo(st, [[Vector3(0, 0, 0.086), 0.049, 0.045], [Vector3(0, 0, 0.16), 0.057, 0.053], [Vector3(0, 0, 0.26), 0.064, 0.060],
		[Vector3(0, 0, 0.38), 0.070, 0.067]], 12, cor["manga"])
	st.generate_normals()
	return st.commit()


## Um tubo liso por anéis [centro, meia largura (X), meia altura], com as pontas arredondadas.
static func _tubo(st: SurfaceTool, aneis: Array, lados: int, cor: Color) -> void:
	var todos := aneis.duplicate()
	var ini: Vector3 = (aneis[0][0] - aneis[1][0]).normalized()
	var fim: Vector3 = (aneis[-1][0] - aneis[-2][0]).normalized()
	var a: Array = aneis[0]
	var z: Array = aneis[-1]
	todos.push_front([a[0] + ini * a[2] * 0.62, a[1] * 0.72, a[2] * 0.66])
	todos.append([z[0] + fim * z[2] * 0.62, z[1] * 0.72, z[2] * 0.66])
	var voltas := []
	for i in todos.size():
		var dir: Vector3 = (todos[mini(i + 1, todos.size() - 1)][0] - todos[maxi(i - 1, 0)][0]).normalized()
		var lado := Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP
		lado = (lado - dir * lado.dot(dir)).normalized()
		var alto := dir.cross(lado)
		var volta := PackedVector3Array()
		for k in lados:
			var t := TAU * k / lados
			volta.append(todos[i][0] + lado * cos(t) * todos[i][1] + alto * sin(t) * todos[i][2])
		voltas.append(volta)
	st.set_color(cor)
	for i in voltas.size() - 1:
		for k in lados:
			var k2 := (k + 1) % lados
			for v in [voltas[i][k], voltas[i + 1][k], voltas[i][k2], voltas[i][k2], voltas[i + 1][k], voltas[i + 1][k2]]:
				st.add_vertex(v)
	var p0: Vector3 = a[0] + ini * a[2] * 0.95
	var p1: Vector3 = z[0] + fim * z[2] * 0.95
	for k in lados:
		var k2 := (k + 1) % lados
		for v in [p0, voltas[0][k], voltas[0][k2], p1, voltas[-1][k2], voltas[-1][k]]:
			st.add_vertex(v)
