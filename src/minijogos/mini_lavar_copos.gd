class_name MiniLavarCopos
extends MiniJogo
## Lavar os copos do bar, um arrasto por copo: esfrega de boca pra baixo na escova até cobrir de espuma, segura embaixo da
## torneira até a espuma ir embora e solta no escorredor. Copo que chega lá com marca ou espuma volta pra fila.

const MAX := 4
const RITMO := 5.0  # s por copo, pra sair brilhando
const ALTO := 1.55

var fila: Array = []  # modelos dos que faltam
var _total := 0
var _prontos := 0
var _voltou := 0
var _t := 0.0
var _copo: Node3D
var _espuma: Node3D
var _marca: Node3D
var _sujo := 1.0
var _sabao := 0.0
var _antes := Vector3.INF
var _som := 0.0
var _jato: MeshInstance3D
var _escova: Node3D
var _segura := false  # o copo está no dedo
var _espera: Array = []


func pia() -> Pia:
	return movel as Pia


func _cuba() -> Vector3:
	return pia().ponto_da_cuba()


func _bico() -> Vector3:
	var b := pia().ponto_da_torneira()
	return Vector3(b.x, plano(), b.z + 0.06)


func _fundo() -> float:
	return _cuba().y - 0.11


func _na_escova() -> Vector3:
	var c := _cuba()
	return Vector3(c.x - 0.13, plano(), c.z + 0.1)


func _vaga(i: int) -> Vector3:
	return Vector3(_cuba().x + 0.47 + 0.105 * i, pia().tamanho.y * 0.83, _cuba().z - 0.04)


func _descanso() -> Vector3:
	return Vector3(_cuba().x + 0.27, plano(), _cuba().z + 0.2)


func centro() -> Vector3:
	return Vector3(_cuba().x + 0.24, plano(), _cuba().z)


func plano() -> float:
	return pia().tamanho.y * 0.85


func acima_do_dedo() -> float:
	return 46.0


func largura() -> float:
	return 1.16


func vista() -> Array:
	var c := centro()
	return [c + Vector3(0, 0.78, 0.86), c + Vector3(0, -0.06, 0.02), 42.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - 0.5, c.z - 0.2, 1.05, 0.46)


func titulo() -> String:
	return Dados.t("mini_lavar_copos")


func dica() -> String:
	if _sujo > 0.0:
		return Dados.t("mini_lavar_copos_dica")
	return Dados.t("mini_lavar_copos_dica_agua" if _sabao > 0.05 else "mini_lavar_copos_dica_solta")


func progresso() -> float:
	return (_prontos + (1.0 - _sujo) * 0.5 + (0.4 * (1.0 - _sabao) if _sujo <= 0.0 else 0.0)) / maxf(_total, 1.0)


func demo() -> Array:
	var e := _na_escova()
	return [[0.01, _descanso(), false], [0.4, _descanso(), true], [0.6, e, true], [0.25, e + Vector3(0, 0, 0.05), true], [0.25, e - Vector3(0, 0, 0.05), true],
		[0.25, e + Vector3(0, 0, 0.05), true], [0.5, _bico(), true], [0.8, _bico(), true], [0.7, _vaga(0) * Vector3(1, 0, 1) + Vector3(0, plano(), 0), true], [0.4, _vaga(0) * Vector3(1, 0, 1) + Vector3(0, plano(), 0), false]]


func comecar() -> void:
	for k in clampi(pia().copos, 1, MAX):
		fila.append(CoposPraia.VIDRO[k % CoposPraia.VIDRO.size()])
	_total = fila.size()
	pia().mostrar_pilhas(false)
	_escova = ModelosPraia.peca("escova_copo")
	_escova.position = _na_escova() * Vector3(1, 0, 1) + Vector3(0, _fundo(), 0)
	add_child(_escova)
	var c := CylinderMesh.new()
	c.top_radius = 0.008
	c.bottom_radius = 0.011
	c.height = 0.14
	c.radial_segments = 8
	_jato = Drinks._parte(c, Color(0.75, 0.9, 1.0, 0.7), Vector3.ZERO, 0.05)
	_jato.position = Vector3(_bico().x, pia().ponto_da_torneira().y - 0.03, _bico().z)
	_jato.visible = false
	add_child(_jato)
	var grade := Node3D.new()
	for i in _total:
		grade.add_child(LojaQuiosque._parte(ModelosPraia.cil(0.046, 0.046, 0.006, 20), Color("#2BA6A0") if i % 2 == 0 else Color("#FFF1D6"), _vaga(i) - Vector3(0, 0.002, 0)))
		if i > 0:
			var e := _vidro(fila[i], true)
			e.position = _lugar_espera(i)
			add_child(e)
			_espera.append(e)
	add_child(grade)
	_proximo()


func _lugar_espera(i: int) -> Vector3:
	return Vector3(_cuba().x + [0.0, 0.03, 0.13, 0.13][i], _fundo(), _cuba().z + [0.0, 0.13, 0.13, 0.02][i])


## O copo de boca pra baixo (a escova entra por ali), com o resto do drink dentro.
func _vidro(id: String, sujo: bool) -> Node3D:
	var r := Node3D.new()
	var v := ModelosPraia.peca("copo_prateleira")
	v.scale = Vector3(1.0, 1.1 if id == "copo_tropical" else 1.25, 1.0) * ALTO
	v.rotation.x = PI
	v.position.y = 0.106 * v.scale.y
	r.add_child(v)
	if sujo:
		var m := Node3D.new()
		m.name = "Marca"
		var cores := [Color("#F2A93B"), Color("#D9472B"), Color("#8FBF4F")]
		for k in 3:
			m.add_child(Drinks._parte(ModelosPraia.bola(0.014 - 0.002 * k, 8, 5), Color(cores[(k + fila.size()) % 3], 0.85), Vector3(cos(k * 2.3) * 0.036, 0.05 + 0.045 * k, absf(sin(k * 2.3)) * 0.03 + 0.012)))
		r.add_child(m)
	return r


func _proximo() -> void:
	if fila.is_empty():
		return
	var id: String = fila.pop_front()
	var de := _descanso()
	if not _espera.is_empty() and _prontos + _voltou > 0:
		var e: Node3D = _espera.pop_front()
		de = e.position
		e.queue_free()
	_copo = _vidro(id, true)
	_copo.set_meta("id", id)
	_marca = _copo.get_node("Marca")
	_espuma = Node3D.new()
	for k in 9:
		var a := k * 2.4
		_espuma.add_child(Drinks._parte(ModelosPraia.bola(0.019 + 0.004 * (k % 3), 8, 5), Color(1, 1, 1, 0.92), Vector3(cos(a) * 0.036, 0.025 + 0.018 * k, sin(a) * 0.036), 0.9))
	_espuma.scale = Vector3.ONE * 0.01
	_espuma.visible = false
	_copo.add_child(_espuma)
	add_child(_copo)
	_copo.position = de
	_sujo = 1.0
	_sabao = 0.0
	_segura = false


func apertar() -> void:
	_segura = _copo != null and not terminou


func soltar() -> void:
	if not _segura or _copo == null:
		return
	_segura = false
	if ponta.x > _vaga(0).x - 0.09:
		_guardar()


func _guardar() -> void:
	var c := _copo
	_copo = null
	if _sujo > 0.0 or _sabao > 0.05:
		_voltou += 1
		recado(Dados.t("mini_lavar_copos_marca" if _sujo > 0.0 else "mini_lavar_copos_espuma"), c.position + Vector3(0, 0.2, 0), Mira.COR_LONGE.lightened(0.3), 30)
		_copo = c
		return
	pular(c, _vaga(_prontos), 0.16, 0.03)
	_prontos += 1
	Visuais.tocar("encaixe_bom", -6.0, 1.0 + 0.12 * _prontos)
	recado("✦", _vaga(_prontos - 1) + Vector3(0, 0.2, 0), Color("#FFF3B0"), 54, 0.7)
	pia().copo_limpo(_voltou == 0 and _t < RITMO * _prontos + 2.0)
	if _prontos >= _total:
		nota_final(nota_de(1.0 - 0.25 * _voltou - maxf(_t - RITMO * _total, 0.0) * 0.03))
	else:
		_proximo()


func pular(no: Node3D, ate: Vector3, dura: float, alto: float) -> void:
	var de := no.position
	no.create_tween().tween_method(func(k: float): no.position = de.lerp(ate, k) + Vector3(0, sin(k * PI) * alto, 0), 0.0, 1.0, dura)


func andar(delta: float) -> void:
	if terminou or _copo == null:
		_jato.visible = false
		return
	_t += delta
	var na_mao := _segura or por_tecla
	var alvo := ponta if na_mao else _descanso()
	var esc := Vector2(alvo.x - _na_escova().x, alvo.z - _na_escova().z).length() < 0.085 and na_mao
	var agua := Vector2(alvo.x - _bico().x, alvo.z - _bico().z).length() < 0.085 and na_mao and not esc
	var y := (_fundo() + 0.04 if esc or agua else plano()) if na_mao else _vaga(0).y
	_copo.position = _copo.position.lerp(Vector3(alvo.x, y, alvo.z), 1.0 - exp(-22.0 * delta))
	var mov := 0.0 if _antes == Vector3.INF else ((ponta - _antes) * Vector3(1, 0, 1)).length()
	_antes = ponta
	_som -= delta
	if esc and mov > 0.0005:
		_sujo = maxf(_sujo - minf(mov, 0.06) * 2.6, 0.0)
		_sabao = maxf(_sabao, minf(1.0 - _sujo + 0.15, 1.0))
		_copo.rotation.y += mov * 26.0
		if _som <= 0.0:
			_som = 0.16
			Visuais.tocar("esfregar", -10.0, 1.4)
	elif agua:
		_sabao = maxf(_sabao - delta * 1.7, 0.0)
		if _som <= 0.0:
			_som = 0.55
			Visuais.tocar("agua_pia", -10.0)
	_jato.visible = agua
	_marca.scale = Vector3.ONE * maxf(_sujo, 0.01)
	_marca.visible = _sujo > 0.0
	_espuma.visible = _sabao > 0.05
	_espuma.scale = Vector3.ONE * lerpf(0.55, 1.0, _sabao)
	if por_tecla and apertado and ponta.x > _vaga(0).x - 0.09:
		_guardar()


func largar() -> void:
	if is_instance_valid(movel):
		pia().mostrar_pilhas(true)
