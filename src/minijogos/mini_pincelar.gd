class_name MiniPincelar
extends MiniMundo
## Passar manteiga no milho: ele gira sozinho no espeto e o pincel cobre o que passa embaixo. Vai de ponta a ponta sem
## ficar parado: manteiga demais no mesmo lugar escorre.

const NX := 10
const NA := 10
const ESCALA := 1.75
const COMPRIDO := 0.118

var _manteiga: Array = []
var _milho: Node3D
var _pincel: Node3D
var _brilho: MultiMesh
var _ang := 0.0
var _som := 0.0
var _pingou := 0


func plano() -> float:
	return centro().y + 0.075


func largura() -> float:
	return 0.44


func vista() -> Array:
	return [centro() + Vector3(0, 0.4, 0.34), centro() + Vector3(0, 0.03, 0), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.14, centro().z - 0.09, 0.28, 0.18)


func acima_do_dedo() -> float:
	return 24.0


func progresso() -> float:
	return float(_manteiga.filter(func(q): return q >= 0.55).size()) / _manteiga.size()


func demo() -> Array:
	var c := centro() + Vector3(0, 0.075, 0)
	return demo_passar([c - Vector3(0.09, 0, 0), c + Vector3(0.09, 0, 0), c - Vector3(0.09, 0, 0), c + Vector3(0.09, 0, 0)], 2.4)


func comecar() -> void:
	gastar(str(cfg["ing"]))
	_manteiga.resize(NX * NA)
	_manteiga.fill(0.0)
	_milho = Node3D.new()
	_milho.position = centro() + Vector3(0, 0.045, 0)
	add_child(_milho)
	var v := PratosMundo.peca(str(cfg["modelo"]))
	v.scale = Vector3.ONE * ESCALA
	v.position.y = -0.02 * ESCALA
	_milho.add_child(v)
	var q := BoxMesh.new()
	q.size = Vector3(COMPRIDO * ESCALA / NX * 0.96, 0.002, 0.024)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	q.material = m
	_brilho = MultiMesh.new()
	_brilho.transform_format = MultiMesh.TRANSFORM_3D
	_brilho.use_colors = true
	_brilho.mesh = q
	_brilho.instance_count = NX * NA
	for k in NX * NA:
		var a := (k / NX) * TAU / NA
		var raio := lerpf(0.0255, 0.0205, pow(float(k % NX) / NX, 1.6)) * ESCALA
		_brilho.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, a), Vector3(_x(k % NX), cos(a) * raio, sin(a) * raio)))
		_brilho.set_instance_color(k, Color(1, 0.9, 0.4, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _brilho
	_milho.add_child(mi)
	_pincel = Node3D.new()
	var p := PratosMundo.peca("pincel_manteiga")
	p.scale = Vector3.ONE * 1.5
	p.rotation.x = 0.55
	_pincel.add_child(p)
	_pincel.position = centro() + Vector3(0, 0.16, 0.05)
	add_child(_pincel)


static func _x(i: int) -> float:
	return (0.056 - (i + 0.5) * COMPRIDO / NX) * ESCALA


func andar(delta: float) -> void:
	if terminou:
		return
	_ang += delta * (0.9 if Acesso.calma else 1.25)
	_milho.rotation.x = _ang
	var toca := (apertado or por_tecla) and absf(ponta.z - centro().z) < 0.1
	var alvo := Vector3(ponta.x, centro().y + (0.092 if toca else 0.15), centro().z + 0.004)
	_pincel.position = _pincel.position.lerp(alvo, 1.0 - exp(-22.0 * delta))
	if not toca:
		return
	var cima := posmod(roundi(-_ang / (TAU / NA)), NA)
	for i in NX:
		var d := absf(_x(i) - (ponta.x - centro().x))
		if d > 0.026:
			continue
		for da in [-1, 0, 1]:
			var k: int = posmod(cima + da, NA) * NX + i
			var antes: float = _manteiga[k]
			_manteiga[k] = antes + delta * (4.6 if da == 0 else 2.2) * (1.0 - d / 0.034)
			if antes < 2.2 and _manteiga[k] >= 2.2:
				_pingou += 1
				if _pingou % 5 == 1:
					recado(texto("_escorre"), Vector3(ponta.x, centro().y + 0.14, centro().z), Color("#FFF8EE"), 26)
			_brilho.set_instance_color(k, Color(1.0, 0.88, 0.35, clampf(_manteiga[k] * 0.5, 0.0, 0.62)))
	_som -= delta
	if _som <= 0.0:
		_som = 0.3
		Visuais.tocar("espalha_crepe", -14.0, 1.3)
	if progresso() >= 0.95:
		nota_final(nota_de(1.0 - 1.4 * float(_pingou) / _manteiga.size()))
