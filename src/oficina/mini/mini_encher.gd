class_name MiniEncher
extends MiniOficina
## Encher a bola na bomba: puxa o cabo pra cima e empurra pra baixo. O ponteiro tem que parar no verde daquela bola.
## Passou demais, ela estoura; com prática as bolas vêm com vazamento.

const BOMBA := Vector3(0.25, 0, 0.0)
const CURSO := 0.17
const LISTA := [["bola_campo", 0.62, "#F5F5F5", "#2A2D33"], ["bola_volei", 0.40, "#FFD23F", "#2F6FD6"], ["bola_basquete", 0.78, "#E07A2F", "#2A2D33"],
	["bola_futsal", 0.50, "#D9382E", "#F5F5F5"], ["bola_futebol_americano", 0.88, "#8A4B2A", "#F5F5F5"]]

var _qual := 0
var _ordem: Array = []
var _p := 0.1
var _h := 0.0  # cabo: 0 embaixo, 1 em cima
var _bola: Node3D
var _cabo: Node3D
var _agulha: Node3D
var _verde: MeshInstance3D
var _notas: Array = []
var _troca := 0.0
var _y_ant := 0.0


func comecar() -> void:
	_ordem = LISTA.duplicate() if not cfg.get("pneu", false) else [["", 0.55, "#2A2D33", "#BCC3C9"], ["", 0.7, "#2A2D33", "#D9382E"]]
	_ordem.shuffle()
	_ordem = _ordem.slice(0, int(cfg.get("n", 2)) + roundi(dif()))
	var bomba := Node3D.new()
	bomba.position = centro() + BOMBA
	add_child(bomba)
	bomba.add_child(Forma.caixa(Vector3(0.17, 0.014, 0.06), Color("#2A2D33"), Vector3(0, 0.007, 0)))
	bomba.add_child(Forma.cilindro(0.026, 0.20, Color("#D9382E"), Vector3(0, 0.11, 0), 0.6))
	bomba.add_child(Forma.cilindro(0.030, 0.018, Color("#BCC3C9"), Vector3(0, 0.21, 0), 0.7))
	_cabo = Node3D.new()
	bomba.add_child(_cabo)
	_cabo.add_child(Forma.cilindro(0.008, 0.20, Color("#BCC3C9"), Vector3(0, 0.12, 0), 0.8))
	_cabo.add_child(Forma.caixa(Vector3(0.15, 0.028, 0.032), Color("#2A2D33"), Vector3(0, 0.23, 0), 0.5))
	# manômetro
	var man := Node3D.new()
	man.position = centro() + Vector3(-0.29, 0.03, -0.02)
	man.rotation.x = deg_to_rad(28)
	add_child(man)
	man.add_child(Forma.cilindro(0.088, 0.03, Color("#50565F"), Vector3.ZERO, 0.6))
	man.add_child(Forma.cilindro(0.077, 0.032, Color("#FBF6EA")))
	for k in 11:
		var a := _angulo(k / 10.0)
		var t := Forma.caixa(Vector3(0.004, 0.002, 0.014), Color("#2A2D33") if k < 9 else Color("#D9382E"), Vector3(sin(a), 0, -cos(a)) * 0.064 + Vector3(0, 0.017, 0))
		t.rotation.y = -a
		man.add_child(t)
	_verde = marca(BoxMesh.new(), Mira.COR_PERFEITO, 4)
	man.add_child(_verde)
	_agulha = Node3D.new()
	_agulha.position.y = 0.02
	_agulha.add_child(Forma.caixa(Vector3(0.006, 0.003, 0.062), Color("#D9382E"), Vector3(0, 0, -0.026)))
	_agulha.add_child(Forma.cilindro(0.009, 0.006, Color("#2A2D33")))
	man.add_child(_agulha)
	_nova()


func _angulo(p: float) -> float:
	return deg_to_rad(lerpf(-130.0, 130.0, clampf(p, 0.0, 1.06)))


func _alvo() -> float:
	return float(_ordem[_qual][1])


func _folga() -> float:
	return lerpf(0.085, 0.05, dif())


func _nova() -> void:
	if _bola != null:
		_bola.queue_free()
	var b: Array = _ordem[_qual]
	_bola = Node3D.new()
	_bola.position = centro() + Vector3(-0.02, 0, 0.0)
	_bola.add_child(Forma.ajustar(Forma.peca("tipo:" + str(b[0]), Color(str(b[2])), Color(str(b[3]))), 0.22) if b[0] != "" else _pneu(Color(str(b[3]))))
	add_child(_bola)
	_p = 0.06
	var a := _angulo(_alvo())
	(_verde.mesh as BoxMesh).size = Vector3(0.064 * deg_to_rad(260.0) * _folga() * 1.6, 0.003, 0.016)
	_verde.position = Vector3(sin(a), 0, -cos(a)) * 0.05 + Vector3(0, 0.0175, 0)
	_verde.rotation.y = -a


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_qual + 1, _ordem.size()), _ordem.size()]


func progresso() -> float:
	return clampf(_p, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return Vector2(_alvo() - _folga(), minf(_alvo() + _folga(), 1.0)) if not terminou else Vector2.ZERO


func texto_confirmar() -> String:
	return "" if terminou else Dados.t("of_tirar_bomba")


func pode_confirmar() -> bool:
	return not terminou and _troca <= 0.0 and _p > 0.12


func confirmar() -> void:
	var d := absf(_p - _alvo())
	var n := "perfeito" if d <= _folga() * 0.6 else ("bom" if d <= _folga() * 1.4 else "torto")
	_notas.append(n)
	recado(Dados.t("mira_" + n), _bola.position + Vector3(0, 0.26, 0), cor_nota(n), 38)
	Visuais.tocar("bola_quica", -2.0)
	Efeitos.pulinho(_bola)
	_passar()


func _passar() -> void:
	_troca = 0.8
	_qual += 1
	if _qual >= _ordem.size():
		_qual = _ordem.size() - 1
		fim(media(_notas))


func teclas(v: Vector2, delta: float) -> bool:
	_mover_cabo(clampf(_h - v.y * delta * 4.5, 0.0, 1.0))
	return true


func _mover_cabo(novo: float) -> void:
	if terminou or _troca > 0.0:
		return
	if novo < _h:
		_p += (_h - novo) * lerpf(0.085, 0.105, dif())
		if fmod(_h, 0.34) < fmod(novo, 0.34):
			Visuais.tocar("spray", -10.0, 0.75 + _p * 0.5)
	_h = novo


func apertar() -> void:
	_y_ant = ponta.z


func andar(delta: float) -> void:
	if apertado and not por_tecla:
		_mover_cabo(clampf(_h - (ponta.z - _y_ant) / CURSO, 0.0, 1.0))
		_y_ant = ponta.z
	_cabo.position.y = _h * 0.13
	if _troca > 0.0:
		_troca -= delta
		if _troca <= 0.0 and not terminou:
			_nova()
	elif not terminou:
		if dif() > 0.35:
			_p = maxf(_p - delta * 0.012 * dif(), 0.03)
		if _p > 1.0:
			erros += 1
			_notas.append("torto")
			recado(Dados.t("of_estourou"), _bola.position + Vector3(0, 0.2, 0), cor_nota("torto"), 40)
			Visuais.tocar("puf", 0.0)
			_bola.visible = false
			_passar()
	_agulha.rotation.y = lerp_angle(_agulha.rotation.y, -_angulo(_p + (0.008 * sin(tempo * 40.0) if apertado else 0.0)), minf(delta * 14.0, 1.0))
	var cheia := clampf(_p / _alvo(), 0.0, 1.35)
	var alvo_esc := Vector3(lerpf(1.06, 1.0, minf(cheia, 1.0)), lerpf(0.42, 1.0, minf(cheia, 1.0)), lerpf(1.06, 1.0, minf(cheia, 1.0))) * (1.0 + maxf(cheia - 1.0, 0.0) * 0.45)
	if _troca <= 0.0:
		_bola.scale = _bola.scale.lerp(alvo_esc, minf(delta * 12.0, 1.0))


func demo() -> Array:
	var c := centro() + BOMBA + Vector3(0, 0, 0.02)
	return [[0.01, c, false], [0.3, c, true], [0.4, c + Vector3(0, 0, -0.14), true], [0.4, c, true], [0.4, c + Vector3(0, 0, -0.14), true], [0.4, c, true], [0.3, c, false]]


## Roda deitada: o pneu preto por fora, o aro e os raios.
func _pneu(aro: Color) -> Node3D:
	var r := Node3D.new()
	for d: Array in [[0.074, 0.112, Color("#2A2D33"), 0.020], [0.064, 0.076, aro, 0.022]]:
		var t := TorusMesh.new()
		t.inner_radius = d[0]
		t.outer_radius = d[1]
		t.rings = 28
		t.ring_segments = 10
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = Forma.material(d[2])
		mi.position.y = d[3]
		r.add_child(mi)
	for k in 6:
		var raio := Forma.caixa(Vector3(0.13, 0.003, 0.003), Color("#BCC3C9"), Vector3(0, 0.022, 0), 0.7)
		raio.rotation.y = PI * k / 6.0
		r.add_child(raio)
	r.add_child(Forma.cilindro(0.016, 0.03, Color("#BCC3C9"), Vector3(0, 0.022, 0), 0.7))
	return r
