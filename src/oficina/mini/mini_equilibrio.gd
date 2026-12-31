class_name MiniEquilibrio
extends MiniOficina
## Manter o ponteiro no verde: segurar esfria (ou enche), soltar esquenta. O teste de desempenho do computador, a água do ofurô,
## a esteira da loja. cfg: segundos, txt, tema ("pc", "agua", "esteira").

var _v := 0.5
var _vel := 0.0
var _bom := 0.0
var _total := 0.0
var _agulha: Node3D
var _helice: Node3D
var _barras: Array = []
var _alvo := 0.55
var _luz: MeshInstance3D


func _dura() -> float:
	return float(cfg.get("segundos", 11.0))


func comecar() -> void:
	var c := centro()
	# a tela com as barras do teste
	add_child(Forma.caixa(Vector3(0.40, 0.012, 0.25), Color("#2A2D33"), c + Vector3(-0.13, 0.004, 0.0), 0.5))
	add_child(Forma.caixa(Vector3(0.37, 0.004, 0.22), Color("#16324A"), c + Vector3(-0.13, 0.011, 0.0), 0.6))
	for k in 9:
		var b := marca(BoxMesh.new(), Color("#4BE0C4"), 4)
		(b.mesh as BoxMesh).size = Vector3(0.026, 0.001, 0.18)
		b.position = c + Vector3(-0.13 + (k - 4) * 0.038, 0.014, 0.09)
		add_child(b)
		_barras.append(b)
	# a ventoinha (ou o registro)
	var base := c + Vector3(0.24, 0, 0.05)
	add_child(Forma.cilindro(0.10, 0.025, Color("#50565F"), base + Vector3(0, 0.012, 0), 0.5))
	add_child(Forma.cilindro(0.088, 0.027, Color("#22262C"), base + Vector3(0, 0.013, 0), 0.3))
	_helice = Node3D.new()
	_helice.position = base + Vector3(0, 0.032, 0)
	add_child(_helice)
	for k in 5:
		var p := Forma.caixa(Vector3(0.034, 0.004, 0.066), Color("#F2B33D"), Vector3(sin(k * TAU / 5.0), 0, cos(k * TAU / 5.0)) * 0.046, 0.5)
		p.rotation.y = k * TAU / 5.0 + 0.5
		_helice.add_child(p)
	_helice.add_child(Forma.cilindro(0.018, 0.012, Color("#D9382E"), Vector3.ZERO, 0.5))
	_luz = Forma.esfera(0.014, Color("#50565F"), c + Vector3(0.12, 0.016, -0.13))
	add_child(_luz)


func progresso() -> float:
	return clampf(_v, 0.0, 1.0)


func _folga() -> float:
	return lerpf(0.17, 0.11, dif())


func faixa_boa() -> Vector2:
	return Vector2(_alvo - _folga(), _alvo + _folga()) if not terminou else Vector2.ZERO


func titulo() -> String:
	return "%s · %d s" % [texto(), ceili(maxf(_dura() - _total, 0.0))]


func andar(delta: float) -> void:
	_helice.rotation.y += delta * (26.0 if apertado else 5.0)
	if terminou:
		return
	_total += delta
	_alvo = 0.55 + 0.13 * sin(_total * lerpf(0.35, 0.75, dif()))
	var empurra := (-1.0 if apertado else 0.85) * lerpf(1.0, 1.4, dif()) + sin(_total * 3.1) * 0.25
	_vel = clampf(_vel + empurra * delta * 1.5, -0.75, 0.75)
	_v = clampf(_v + _vel * delta, 0.0, 1.0)
	if _v <= 0.0 or _v >= 1.0:
		_vel = 0.0
	var dentro := absf(_v - _alvo) <= _folga()
	if dentro:
		_bom += delta
	for k in _barras.size():
		var h := clampf(0.25 + 0.6 * absf(sin(_total * 2.0 + k * 0.9)) * (1.0 if dentro else 0.45), 0.05, 1.0)
		var b: MeshInstance3D = _barras[k]
		b.scale.z = h
		b.position.z = centro().z + 0.09 - 0.09 * h
	_luz.material_override = Forma.material(Mira.COR_PERFEITO if dentro else Color("#D9382E"), 0.6)
	if _total >= _dura():
		var n := nota_de(_bom / _dura() * 1.12)
		recado(Dados.t("mira_" + n), centro() + Vector3(0, 0.12, 0), cor_nota(n), 42)
		fim(n, 0.9)


func demo() -> Array:
	return demo_segurar(centro() + Vector3(0.24, 0.03, 0.05), 0.8)


func jogada() -> Array:
	# segura quando está alto ou subindo rápido
	return ["manter", centro() + Vector3(0.24, 0, 0.05), func(): return _v + _vel * 0.42 > _alvo]
