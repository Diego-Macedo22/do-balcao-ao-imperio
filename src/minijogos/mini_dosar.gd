class_name MiniDosar
extends MiniMundo
## Dose medida: segura pra virar a garrafa no dosador e solta na linha. O fio engrossa enquanto se segura e ainda pinga um
## pouco depois de soltar: quem solta em cima da linha passa dela. Faltou, completa; passou, a dose já conta torta.

const FOLGA := 0.055

var _nivel := 0.0
var _fio := 0.0
var _parado := 0.0
var _feitas := 0
var _notas: Array = []
var _virando := false
var _dosador: Node3D
var _liq: MeshInstance3D
var _linha: MeshInstance3D
var _garrafa: Node3D
var _filete: MeshInstance3D
var _copo_liq: MeshInstance3D


func plano() -> float:
	return centro().y + 0.12


func largura() -> float:
	return 0.44


func vista() -> Array:
	return [centro() + Vector3(-0.02, 0.27, 0.42), centro() + Vector3(-0.02, 0.09, 0), 38.0]


func teclas(_v: Vector2, _d: float) -> bool:
	return true


func _marca() -> float:
	return float((cfg["marcas"] as Array)[mini(_feitas, (cfg["marcas"] as Array).size() - 1)])


func progresso() -> float:
	return clampf(_nivel, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return Vector2(_marca() - FOLGA, _marca() + FOLGA)


func demo() -> Array:
	return demo_segurar(centro() + Vector3(0, 0.12, 0), 0.9)


func comecar() -> void:
	gastar(str(cfg["ing"]))
	var copo := PratosMundo.peca(str(cfg.get("copo", "copo_alto")))
	copo.position = centro() + Vector3(-0.13, 0, -0.01)
	add_child(copo)
	_copo_liq = Drinks._parte(ModelosPraia.cil(0.0262, 0.0275, 0.03, 18), Color(str(cfg.get("cor2", cfg["cor"]))), centro() + Vector3(-0.13, 0.012, -0.01), 0.2)
	_copo_liq.visible = false
	add_child(_copo_liq)
	_dosador = Node3D.new()
	_dosador.position = centro()
	add_child(_dosador)
	_dosador.add_child(PratosMundo.peca("dosador"))
	_liq = Drinks._parte(ModelosPraia.cil(0.012, 0.03, 0.01, 18), Color(str(cfg["cor"])), Vector3.ZERO, 0.15)
	_dosador.add_child(_liq)
	_linha = anel(0.03, 0.0035, Color("#FF7A59"), 5)
	_dosador.add_child(_linha)
	_garrafa = Node3D.new()
	var g := PratosMundo.modelo_do_ingrediente(rid(), str(cfg["ing"]))
	g.position.y = -0.155
	_garrafa.add_child(g)
	_garrafa.position = centro() + Vector3(0.045, 0.215, 0)
	add_child(_garrafa)
	_filete = Drinks._parte(ModelosPraia.cil(0.0016, 0.0022, 1.0, 8), Color(str(cfg["cor"])), Vector3.ZERO, 0.15)
	add_child(_filete)
	_desenhar()


static func _raio(n: float) -> float:
	return lerpf(0.0115, 0.0325, n)


func _desenhar() -> void:
	_liq.visible = _nivel > 0.01
	var m := _liq.mesh as CylinderMesh
	m.height = maxf(_nivel, 0.01) * 0.077
	m.top_radius = _raio(_nivel)
	m.bottom_radius = 0.0115
	_liq.position.y = 0.0275 + m.height / 2.0
	_linha.position.y = 0.0275 + _marca() * 0.077
	_linha.scale = Vector3.ONE * (_raio(_marca()) + 0.0025) / 0.03
	_linha.scale.y = 0.15


func andar(delta: float) -> void:
	var vira := apertado and not terminou and not _virando
	_fio = clampf(_fio + delta * (0.95 if vira else -3.4), 0.0, 1.0)
	_garrafa.rotation.z = lerpf(_garrafa.rotation.z, 1.05 + 0.75 * _fio if (vira or _fio > 0.02) else 0.35, 1.0 - exp(-14.0 * delta))
	_filete.visible = _fio > 0.03 and not _virando
	if _filete.visible:
		var topo := centro().y + 0.2
		var fundo := centro().y + 0.03 + _nivel * 0.077
		(_filete.mesh as CylinderMesh).height = topo - fundo
		_filete.position = Vector3(centro().x, (topo + fundo) / 2.0, centro().z)
		_filete.scale = Vector3(0.6 + 1.6 * _fio, 1, 0.6 + 1.6 * _fio)
	if terminou or _virando:
		return
	if _fio > 0.0:
		_nivel += delta * (0.1 + 0.62 * _fio)
		_parado = 0.0
	else:
		_parado += delta
	pintar(_linha, Mira.COR_PERFEITO if absf(_nivel - _marca()) <= FOLGA else Color("#FF7A59"))
	_desenhar()
	if _nivel >= 1.05:
		_dose("torto")
	elif _parado > 0.35 and _nivel >= _marca() - FOLGA:
		var passou := _nivel - _marca()
		_dose("perfeito" if passou <= FOLGA else ("bom" if passou <= FOLGA * 2.4 else "torto"))
	elif _parado > 0.9 and _nivel > 0.12 and _parado - delta <= 0.9:
		recado(texto("_falta"), centro() + Vector3(0, 0.17, 0), Color("#FFF8EE"), 28)


## A dose vai pro copo e o dosador volta pra linha seguinte.
func _dose(n: String) -> void:
	_virando = true
	_fio = 0.0
	_notas.append(n)
	_feitas += 1
	recado(Dados.t("chef_nota_" + n) if n != "torto" else texto("_passou"), centro() + Vector3(0, 0.17, 0), cor_nota(n), 34)
	Visuais.tocar("encaixe_" + n, -10.0)
	var tw := _dosador.create_tween()
	tw.tween_property(_dosador, "position", centro() + Vector3(-0.075, 0.15, -0.01), 0.24)
	tw.parallel().tween_property(_dosador, "rotation:z", 2.0, 0.3)
	tw.tween_callback(func():
		_nivel = 0.0
		_desenhar()
		_copo_liq.visible = true
		(_copo_liq.mesh as CylinderMesh).height = 0.026 * _feitas
		_copo_liq.position.y = centro().y + 0.012 + 0.013 * _feitas
		Visuais.tocar("ingrediente_agua", -8.0, 1.3))
	tw.tween_interval(0.12)
	tw.tween_property(_dosador, "position", centro(), 0.2)
	tw.parallel().tween_property(_dosador, "rotation:z", 0.0, 0.2)
	tw.tween_callback(func():
		_virando = false
		_parado = 0.0
		if _feitas >= (cfg["marcas"] as Array).size():
			nota_final(media(_notas), 0.7))
