class_name MiniBolha
extends MiniCorreio
## Frágil: rodar o plástico bolha em volta da coisa, segurando e girando. Cada quarto de volta estoura umas bolhinhas.

const VOLTAS := 2.2
const RAIO := 0.15

var _no: Node3D
var _folha: Node3D
var _camadas: Array = []
var _ang := 0.0
var _antes := INF
var _estouro := 0.0


func comecar() -> void:
	_no = coisa(0.17)
	_no.position = centro()
	add_child(_no)
	var alto := Forma.medida(_no).size.y
	for k in 3:
		var a := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.108 + 0.008 * k
		cil.bottom_radius = cil.top_radius
		cil.height = alto * 0.9 + 0.02
		cil.radial_segments = 14
		cil.cap_top = false
		cil.cap_bottom = false
		cil.material = Forma.material(Color(0.8, 0.94, 1.0, 0.26), 0.9, true)
		a.mesh = cil
		a.position = centro() + Vector3(0, alto * 0.45 + 0.01, 0)
		a.visible = false
		add_child(a)
		_camadas.append(a)
	_folha = Node3D.new()
	_folha.add_child(Forma.cilindro(0.034, alto * 0.8 + 0.05, Color("#CFEFFF"), Vector3(0, alto * 0.4 + 0.02, 0), 0.8))
	add_child(_folha)
	_folha.position = centro() + Vector3(RAIO, 0, 0)
	var r := anel(RAIO, 0.006, Color(1, 1, 1, 0.5))
	r.position = centro() + Vector3(0, 0.004, 0)
	add_child(r)


func progresso() -> float:
	return clampf(_ang / (TAU * VOLTAS), 0.0, 1.0)


func andar(_delta: float) -> void:
	if terminou:
		return
	var v := Vector2(ponta.x - centro().x, ponta.z - centro().z)
	if not apertado or v.length() < 0.04:
		_antes = INF
		return
	var a := v.angle()
	if is_finite(_antes):
		var d := absf(wrapf(a - _antes, -PI, PI))
		if d < 1.6:
			_ang += d
			_estouro += d
	_antes = a
	_folha.position = centro() + Vector3(cos(a), 0, sin(a)) * RAIO
	if _estouro > PI / 2.0:
		_estouro = 0.0
		Visuais.tocar("pop_ui", -8.0, 1.2 + _rng.randf() * 0.5)
	for k in _camadas.size():
		_camadas[k].visible = progresso() > (k + 0.4) / 3.0
	if progresso() >= 1.0:
		fez["bolha"] = true
		_folha.visible = false
		Efeitos.pulinho(_no, 0.03)
		fim(nota_por(9.0), 0.7)


func demo() -> Array:
	return demo_roda(centro(), RAIO, 1.8, 1.0)


func gesto() -> Array:
	return []
