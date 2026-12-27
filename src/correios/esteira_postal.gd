class_name EsteiraPostal
extends ObjetoLoja
## Esteira: puxa sozinha o que foi recebido no balcão, corre com ele pela borracha e deixa na mesa de embalar.

const ALTO := 0.62
const DURA := 3.2

var _leva: Dictionary = {}
var _no: Node3D
var _t := 0.0
var _procura := 0.0
var _de := Vector3.ZERO
var _ate := Vector3.ZERO
var _riscas: Array = []


func preparar() -> void:
	for k in 5:
		var r := Forma.caixa(Vector3(0.03, 0.004, 0.44), Color("#5C6B73"), Vector3(-0.9 + k * 0.42, ALTO + 0.003, 0), 0.1)
		add_child(r)
		_riscas.append(r)


func _process(delta: float) -> void:
	if _leva.is_empty():
		_procura -= delta
		if _procura <= 0.0:
			_procura = 0.8
			_puxar()
		return
	if Correio.pacote(_leva["id"]).is_empty() or _leva["onde"] != "esteira":
		_soltar()
		return
	_t += delta
	for r in _riscas:
		r.position.x = wrapf(r.position.x + delta * 0.6, -1.05, 1.05)
	var k := _t / DURA
	if k < 0.2:
		_no.global_position = _pulo(_de, to_global(Vector3(-0.85, ALTO, 0)), k / 0.2)
	elif k < 0.8:
		_no.global_position = to_global(Vector3(lerpf(-0.85, 0.85, (k - 0.2) / 0.6), ALTO, 0))
	else:
		_no.global_position = _pulo(to_global(Vector3(0.85, ALTO, 0)), _ate, minf((k - 0.8) / 0.2, 1.0))
	if k >= 1.0:
		Correio.por(_leva, "mesa", "", _ate)
		Visuais.tocar_em("caixa_batendo", _ate, -14.0, 1.3)
		_soltar()


static func _pulo(a: Vector3, b: Vector3, k: float) -> Vector3:
	return a.lerp(b, k) + Vector3(0, sin(k * PI) * 0.35, 0)


func _soltar() -> void:
	_leva = {}
	if is_instance_valid(_no):
		_no.queue_free()
	_no = null


func _puxar() -> void:
	for p: Dictionary in Correio.em("balcao"):
		if p["etapa"] != "recebido" or p.get("reservado", false):
			continue
		for m: MesaEmbalar in loja.com_papel("embalar"):
			var v := m.vaga()
			if v.is_finite() and not Correio.em("esteira").any(func(o): return true):
				_leva = p
				_t = 0.0
				_de = Correio.pos_de(p)
				_ate = v
				Correio.por(p, "esteira")
				_no = Correio.visual(p)
				loja.add_child(_no)
				_no.global_position = _de
				return


func _exit_tree() -> void:
	if not _leva.is_empty() and _leva["onde"] == "esteira":
		Correio.por(_leva, "chao", "", global_position * Vector3(1, 0, 1))
	if is_instance_valid(_no):
		_no.queue_free()
