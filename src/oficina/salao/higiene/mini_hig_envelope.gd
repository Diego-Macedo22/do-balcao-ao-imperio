class_name MiniHigEnvelope
extends MiniHigiene
## Embalar: o instrumento entra no papel grau cirúrgico, a aba dobra e o dedo corre a beirada devagar pra selar. Correu demais, fica
## um pedaço aberto: é só passar de novo nele.

const ESCALA := 1.55
const PARTES := 14
const LUGAR := Vector3(0.0, 0, 0.015)

var _itens: Array = []  # {no, k, casa}
var _env: Node3D
var _vez := 0
var _pega := -1
var _fase := "por"  # por, dobrando, selar, indo
var _selo: Array = []  # 0..1 por pedaço
var _barras: Array = []
var _ant := Vector3.ZERO
var _som := 0.0
var _correu := 0.0
var _seta_guia: MeshInstance3D


func _n() -> int:
	return 2 + roundi(dif())


func comecar() -> void:
	arrasta = true
	var c := centro()
	var t := modelo("unhas_toalha", c + Vector3(-0.325, -0.006, 0.03))
	t.scale = Vector3(0.245, 1.0, 0.32)
	for i in _n():
		var casa := c + Vector3(-0.325 + (i - (_n() - 1) / 2.0) * 0.070, 0.014, 0.03)
		_itens.append({"no": modelo(INSTRUMENTOS[i], casa, 1.05), "k": i, "casa": casa})
	# a caixinha de onde saem os envelopes
	add_child(Forma.caixa(Vector3(0.175, 0.050, 0.060), Color("#F4F7F8"), c + Vector3(0.0, 0.025, -0.225), 0.2))
	add_child(Forma.caixa(Vector3(0.150, 0.004, 0.020), Color("#4B86B8"), c + Vector3(0.0, 0.0505, -0.225), 0.2))
	_seta_guia = marca(BoxMesh.new(), Color("#FFD23F", 0.9), 5)
	(_seta_guia.mesh as BoxMesh).size = Vector3(0.010, 0.0015, 0.030)
	_seta_guia.visible = false
	add_child(_seta_guia)
	_novo()


func _novo() -> void:
	_fase = "por"
	_env = modelo("hig_envelope", centro() + Vector3(0, 0.03, -0.20), 0.6)
	seta(_env, CRUA)
	pular_pra(_env, centro() + LUGAR, 0.0, ESCALA, 0.28)
	_selo.clear()
	for b: Node in _barras:
		b.queue_free()
	_barras.clear()
	for k in PARTES:
		_selo.append(0.0)
		var b := Forma.caixa(Vector3(0.124 / PARTES * 1.06, 0.0016, 0.0065), Color("#4B86B8"), _pedaco(k) + Vector3(0, 0.0012, 0), 0.3)
		b.visible = false
		add_child(b)
		_barras.append(b)


func _pedaco(k: int) -> Vector3:
	return centro() + LUGAR + Vector3(((k + 0.5) / PARTES - 0.5) * 0.124, 0.0085, (-0.069 + 0.019) * ESCALA)


func plano() -> float:
	return centro().y + 0.014


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_vez + 1, _n()), _n()]


func dica() -> String:
	return Dados.t("mini_of_hig_envelope_selar") if _fase == "selar" else texto("_dica")


func progresso() -> float:
	var s := 0.0
	for x: float in _selo:
		s += x
	return (_vez + (s / PARTES if _fase != "por" else 0.0)) / float(_n())


func apertar() -> void:
	if _fase != "por":
		return
	var i := _vez
	if Vector2(ponta.x - _itens[i]["casa"].x, (ponta.z - _itens[i]["casa"].z) * 0.4).length() < 0.040:
		_pega = i
	else:
		for k in range(_vez, _n()):  # qualquer um da toalha serve
			if Vector2(ponta.x - _itens[k]["casa"].x, (ponta.z - _itens[k]["casa"].z) * 0.4).length() < 0.036:
				var x: Dictionary = _itens[k]
				_itens[k] = _itens[i]
				_itens[i] = x
				_pega = i
				break
	if _pega >= 0:
		Visuais.tocar("pegar", -10.0, 1.3)


func soltar() -> void:
	if _pega < 0:
		return
	var x: Dictionary = _itens[_pega]
	_pega = -1
	var d := ponta - (centro() + LUGAR)
	if absf(d.x) < 0.085 and absf(d.z) < 0.13:
		_fase = "dobrando"
		var no: Node3D = x["no"]
		var tw := no.create_tween()
		tw.tween_property(no, "position", centro() + LUGAR + Vector3(0, 0.010, -0.055), 0.12)
		tw.parallel().tween_property(no, "rotation:y", 0.0, 0.12)
		tw.parallel().tween_property(no, "scale", Vector3.ONE * 1.05, 0.12)
		tw.tween_property(no, "position", centro() + LUGAR + Vector3(0, 0.0040, -0.012), 0.22)  # escorrega pra dentro
		tw.tween_callback(Visuais.tocar.bind("sacola_papel", -8.0, 1.4))
		tw.tween_method(func(v): fechar_aba(_env, v), 0.0, 1.0, 0.28)
		tw.tween_callback(func(): _fase = "selar")
	else:
		pular_pra(x["no"], x["casa"], 0.0, 1.05)


func andar(delta: float) -> void:
	var d := Vector2(ponta.x - _ant.x, ponta.z - _ant.z).length()
	var de := _ant
	_ant = ponta
	if _pega >= 0:
		var no: Node3D = _itens[_pega]["no"]
		no.position = no.position.lerp(Vector3(ponta.x, centro().y + 0.06, ponta.z), minf(delta * 22.0, 1.0))
		return
	_seta_guia.visible = _fase == "selar" and not apertado
	if _seta_guia.visible:
		var falta := _selo.find(_selo.min())
		_seta_guia.position = _pedaco(falta) + Vector3(0, 0.006, 0.030 + 0.006 * sin(tempo * 6.0))
	if _fase != "selar" or not apertado or terminou:
		return
	var vel := d / maxf(delta, 0.0001)
	var rapido := vel > lerpf(0.62, 0.48, dif())
	_som -= delta
	_correu -= delta
	for k in PARTES:
		var p := _pedaco(k)
		if absf(p.z - ponta.z) > 0.030 or p.x < minf(de.x, ponta.x) - 0.007 or p.x > maxf(de.x, ponta.x) + 0.007 or _selo[k] >= 1.0:
			continue
		if rapido:
			if _correu <= 0.0:
				_correu = 1.2
				errou(p, "hig_devagar")
			continue
		_selo[k] = 1.0
		_barras[k].visible = true
		if _som <= 0.0:
			_som = 0.12
			Visuais.tocar("obra_confirma", -16.0, 1.2 + k * 0.04)
	if _selo.min() >= 1.0:
		_fechou()


func _fechou() -> void:
	_fase = "indo"
	apertado = false
	var no: Node3D = _itens[_vez]["no"]
	no.reparent(_env)
	for b: Node3D in _barras:
		b.reparent(_env)
	_barras.clear()
	Visuais.tocar("encaixe_bom", -6.0)
	recado("✔", centro() + LUGAR + Vector3(0, 0.08, 0), cor_nota("perfeito"), 50, 0.6)
	pular_pra(_env, centro() + Vector3(0.300 + (_vez % 2) * 0.045, 0.004 + _vez * 0.010, 0.02 + (_vez % 2) * 0.02), 0.10 * (_vez - 1), 1.0, 0.4)
	_vez += 1
	if _vez >= _n():
		fim(nota_por(9.0 + _n() * 6.0, 0.14), 0.9)
	else:
		_novo.call_deferred()


func demo() -> Array:
	var j := jogada()
	if j[0] == "arrastar":
		return demo_arrastar(j[1], j[2], 0.9)
	return demo_passar(j[1], 1.8) if j[0] == "passar" else []


func jogada() -> Array:
	if terminou or _vez >= _n():
		return ["esperar"]
	if _fase == "por":
		return ["arrastar", _itens[_vez]["casa"], centro() + LUGAR]
	if _fase == "selar":
		var pts: Array = []
		for k in range(0, PARTES + 1):
			pts.append(centro() + LUGAR + Vector3((float(k) / PARTES - 0.5) * 0.130, 0, _pedaco(0).z - centro().z - LUGAR.z))
		return ["passar", pts]
	return ["esperar"]
