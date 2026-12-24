class_name MiniRegar
extends MiniMundo
## Regar com mel ou molho em cima do prato: segue o desenho em espiral de ponta a ponta. Parado faz poça.

const PASSO := 0.0035
const GROSSO := 0.0021

var _tracos: Array = []
var _risco: MeshInstance3D
var _pontos: Array = []
var _guia: Array = []
var _mao: Node3D
var _cobriu := 0.0
var _som := 0.0
var _suja := false


## Espiral de fora pra dentro (x, z).
static func guia(raio: float, n := 44) -> Array:
	return range(n).map(func(k: int):
		var t: float = k / float(n - 1)
		var a: float = t * TAU * 1.75
		return Vector2(cos(a), sin(a)) * raio * lerpf(0.86, 0.12, t))


static func guia_padrao(raio: float) -> Array:
	return [guia(raio, 60).map(func(p): return Vector3(p.x, p.y, GROSSO))]


func _y() -> float:
	return float(cfg["y"])


func _raio() -> float:
	return float(cfg["raio"])


func plano() -> float:
	return centro().y + _y()


func largura() -> float:
	return 0.34


func vista() -> Array:
	return [centro() + Vector3(0, _y() + 0.38, 0.20), centro() + Vector3(0, _y(), 0.0), 38.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - _raio(), c.z - _raio(), _raio() * 2, _raio() * 2)


func progresso() -> float:
	return _cobriu


func texto_confirmar() -> String:
	return Dados.t("mini_sem", {"ing": Dados.nome_ingrediente(str(cfg["ing"])).to_lower()}) if _tracos.is_empty() else Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and not apertado and (_tracos.is_empty() or _cobriu > 0.2)


func acima_do_dedo() -> float:
	return 50.0


var _relevo: Relevo


func comecar() -> void:
	_relevo = Relevo.de(cena().get_children())
	_guia = guia(_raio())
	for k in _guia.size():
		var d := CylinderMesh.new()
		d.top_radius = 0.0017
		d.bottom_radius = 0.0017
		d.height = 0.0004
		d.radial_segments = 8
		var b := marca(d, Color.WHITE, 3)
		b.position = centro() + Vector3(_guia[k].x, _relevo.molho(_guia[k].x, _guia[k].y) + 0.004, _guia[k].y)
		add_child(b)
		_pontos.append(b)
	_mao = Node3D.new()
	var v := PratosMundo.peca(str(cfg["modelo"]))
	var c := Vitrine.caixa_de(v)
	v.position = Vector3(0, 0.05 + c.size.y, -0.03)
	v.rotation = Vector3(PI - 0.9, 0, 0)
	_mao.add_child(v)
	add_child(_mao)
	ponta = centro() + Vector3(_guia[0].x, _y(), _guia[0].y)


## No teclado a mão segue a espiral sozinha enquanto segura; as setas corrigem.
var _sozinha := 0.0


func teclas(v: Vector2, delta: float) -> bool:
	if not apertado:
		if _tracos.is_empty() and v == Vector2.ZERO:
			ponta = centro() + Vector3(_guia[0].x, _y(), _guia[0].y)
			return true
		return false
	_sozinha = minf(_sozinha + delta / 5.0, 1.0)
	var p: Vector2 = guia(_raio(), 90)[int(_sozinha * 89)]
	# a mão treme: sem corrigir, sai "boa"
	var treme := Vector2(sin(_sozinha * 23.0), cos(_sozinha * 17.0)) * 0.0035
	ponta = centro() + Vector3(p.x + treme.x + v.x * 0.012, _y(), p.y + treme.y + v.y * 0.012)
	if _sozinha >= 1.0:
		apertado = false
		soltar()
	return true


func apertar() -> void:
	if gastar(str(cfg["ing"])):
		_tracos.append([])
	else:
		apertado = false


func soltar() -> void:
	if not _tracos.is_empty() and (_tracos[-1] as Array).is_empty():
		_tracos.pop_back()
	if _cobriu >= 0.9:
		confirmar()


func andar(delta: float) -> void:
	var c := centro()
	_mao.visible = not terminou
	_mao.position = _mao.position.lerp(ponta + Vector3(0, 0.0 if apertado else 0.02, 0), 1.0 - exp(-26.0 * delta))
	if not apertado or terminou or _tracos.is_empty():
		return
	_som -= delta
	if _som <= 0.0:
		_som = 0.45
		Visuais.tocar("bisnaga_aperta", -9.0)
	var p := Vector2(ponta.x - c.x, ponta.z - c.z)
	var t: Array = _tracos[-1]
	var de := Vector2(t[-1].x, t[-1].y) if not t.is_empty() else p
	var n := 1 if t.is_empty() else int(de.distance_to(p) / PASSO)
	for k in n:
		var q := de.lerp(p, (k + 1.0) / n)
		if q.length() < _raio() * 1.15 and t.size() < 260:
			t.append(Vector3(q.x, q.y, GROSSO))
			_suja = true
	if n == 0 and not t.is_empty():
		t[-1].z = minf(t[-1].z + 0.004 * delta, 0.008)
		_suja = true
	if _suja:
		_suja = false
		if _risco != null:
			_risco.queue_free()
		_risco = ArteComida.cordao(_tracos, Color(str(cfg["cor"])), _y(), _relevo)
		_risco.position = c
		add_child(_risco)
		for k in _guia.size():
			if _pontos[k].visible and t.any(func(q): return Vector2(q.x, q.y).distance_to(_guia[k]) < 0.0085):
				_pontos[k].visible = false
		_cobriu = float(_pontos.filter(func(b): return not b.visible).size()) / _pontos.size()


func confirmar() -> void:
	if terminou:
		return
	if _tracos.is_empty():
		terminou = true
		acabou.emit("")
		return
	var soma := 0.0
	var total := 0
	for t in _tracos:
		for q in t:
			var d := INF
			for g in _guia:
				d = minf(d, Vector2(q.x, q.y).distance_to(g))
			soma += clampf(1.0 - (d - 0.004) / 0.012, 0.0, 1.0)
			total += 1
	arte()["risco"] = _tracos.duplicate(true)
	for b in _pontos:
		b.visible = false
	nota_final(nota_de(soma / maxf(total, 1.0) * lerpf(0.3, 1.0, _cobriu) + 0.06))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_passar(guia(_raio(), 24).map(func(p): return centro() + Vector3(p.x, _y(), p.y)), 3.0)
