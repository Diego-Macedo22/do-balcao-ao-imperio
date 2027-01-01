class_name MiniHigAutoclave
extends MiniHigiene
## A autoclave: arrumar os envelopes na bandeja sem um tapar o outro (o vapor precisa passar), fechar a porta, escolher o ciclo de
## material embalado, esperar a pressão e segurar a válvula até o ponteiro zerar. Abrir antes disso espirra vapor.

const CICLOS := ["embalado", "rapido", "secar"]
const E := 0.74  # escala do envelope
const MEIO := Vector2(0.088, 0.176) * E / 2.0
const AREA := Vector2(0.136, 0.148)  # metade útil da bandeja

var _env: Array = []  # {no, pos, casa}
var _pega := -1
var _fase := "arrumar"  # arrumar, fechando, ciclo, rodando, soltar, abrindo
var _maquina: Node3D
var _porta: Node3D
var _ponteiro: Node3D
var _valvula: Node3D
var _luz: MeshInstance3D
var _bandeja: Node3D
var _escondida: Node3D
var _visor: Label3D
var _pressao := 0.0
var _mostra := 0.0
var _conta := 0.0
var _som := 0.0
var _nuvem := 0.0
var _volta_por := Vector3.ZERO


func _n() -> int:
	return 4 + roundi(dif() * 2.0)


func _onde_maquina() -> Vector3:
	return Vector3(-0.64, CENTRO.y, -0.14) if _na_estacao() else centro() + Vector3(-0.26, 0, -0.20)


func _onde_bandeja() -> Vector3:
	return centro() + (Vector3(0.0, 0, 0.06) if _na_estacao() else Vector3(0.18, 0, 0.06))


func comecar() -> void:
	arrasta = true
	if _na_estacao():
		_escondida = movel.find_child("autoclave", true, false) as Node3D
		if _escondida != null:
			_escondida.visible = false
	_maquina = modelo("autoclave", _onde_maquina())
	_porta = _maquina.find_child("porta", true, false)
	_ponteiro = _maquina.find_child("ponteiro", true, false)
	_valvula = _maquina.find_child("valvula", true, false)
	_luz = _maquina.find_child("luz", true, false)
	_porta.rotation.y = -1.9
	_visor = letreiro("", 30)
	_visor.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_visor.no_depth_test = false
	_visor.outline_size = 0
	_visor.modulate = Color("#8FF0B8")
	_visor.pixel_size = 0.0007
	_visor.position = _maquina.position + Vector3(0.172, 0.288, 0.1685)
	add_child(_visor)
	_bandeja = modelo("autoclave_bandeja", _onde_bandeja())
	var n := _n()
	var c := _onde_bandeja() + Vector3(0.262, 0.003, 0.0)
	for i in n:
		var casa := c + Vector3((i % 3) * 0.032 - 0.02 + _rng.randf_range(-0.006, 0.006), 0.004 * i, (i - (n - 1) / 2.0) * 0.022 + _rng.randf_range(-0.01, 0.01))
		var no := envelope(i, casa, E, _rng.randf_range(-0.35, 0.35))
		_env.append({"no": no, "casa": casa, "giro": no.rotation.y, "dentro": false})
	_acender(Color("#3C4A52"))


func _acender(cor: Color) -> void:
	if _luz != null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cor
		_luz.material_override = m


func vista() -> Array:
	var b := _onde_bandeja()
	var m := _onde_maquina()
	if _fase == "arrumar":
		return [b + Vector3(0.06, 0.72, 0.50), b + Vector3(0.06, 0.0, 0.0), 42.0]
	return [m + Vector3(0.20, 0.52, 1.02), m + Vector3(0.05, 0.235, 0.0), 42.0]


func largura() -> float:
	return 0.80


func limites() -> Rect2:
	if _fase == "soltar":
		return Rect2(_onde_maquina().x - 0.3, _onde_maquina().z - 0.2, 0.7, 0.6)
	return Rect2(_onde_bandeja().x - 0.3, _onde_bandeja().z - 0.25, 0.75, 0.5)


func plano() -> float:
	return _onde_maquina().y + 0.515 if _fase in ["soltar", "rodando"] else _onde_bandeja().y + 0.016


func titulo() -> String:
	return Dados.t("mini_of_hig_autoclave" + ("" if _fase in ["arrumar", "fechando"] else "_ciclo" if _fase in ["ciclo", "rodando"] else "_soltar"))


func dica() -> String:
	match _fase:
		"ciclo": return Dados.t("mini_of_hig_autoclave_ciclo_dica")
		"rodando": return Dados.t("mini_of_hig_autoclave_rodando_dica")
		"soltar", "abrindo": return Dados.t("mini_of_hig_autoclave_soltar_dica")
	return texto("_dica")


func progresso() -> float:
	return -1.0


func acima_do_dedo() -> float:
	return 30.0 if _fase == "arrumar" else 0.0


# --- Arrumar --------------------------------------------------------------------------------------

func _cabe(p: Vector3) -> bool:
	var d := p - _onde_bandeja()
	return absf(d.x) <= AREA.x - MEIO.x + 0.004 and absf(d.z) <= AREA.y - MEIO.y + 0.004


func _por_cima(i: int) -> bool:
	for k in _env.size():
		if k == i or not _env[k]["dentro"]:
			continue
		var d: Vector3 = _env[k]["pos"] - _env[i]["pos"]
		if absf(d.x) < MEIO.x * 2.0 - 0.006 and absf(d.z) < MEIO.y * 2.0 - 0.006:
			return true
	return false


func apertar() -> void:
	if _fase != "arrumar":
		return
	for i in range(_env.size() - 1, -1, -1):  # o de cima primeiro
		var p: Vector3 = _env[i]["no"].position
		if absf(ponta.x - p.x) < 0.042 and absf(ponta.z - p.z) < 0.072:
			_pega = i
			_env[i]["dentro"] = false
			_volta_por = Vector3(p.x - ponta.x, 0, p.z - ponta.z) if _cabe(p) else Vector3.ZERO
			Visuais.tocar("sacola_papel", -12.0, 1.5)
			return


func soltar() -> void:
	if _pega < 0:
		return
	var e: Dictionary = _env[_pega]
	var i := _pega
	_pega = -1
	var p := Vector3(ponta.x, _onde_bandeja().y + 0.009, ponta.z) + _volta_por
	var d := p - _onde_bandeja()
	if absf(d.x) > AREA.x + 0.03 or absf(d.z) > AREA.y + 0.05:
		pular_pra(e["no"], e["casa"], e["giro"], E)
		return
	p.x = _onde_bandeja().x + clampf(d.x, -AREA.x + MEIO.x, AREA.x - MEIO.x)
	p.z = _onde_bandeja().z + clampf(d.z, -AREA.y + MEIO.y, AREA.y - MEIO.y)
	e["pos"] = p
	e["dentro"] = true
	if _por_cima(i):  # encosta do lado, se for só um tico
		for desvio: Vector3 in [Vector3(0.016, 0, 0), Vector3(-0.016, 0, 0), Vector3(0, 0, 0.018), Vector3(0, 0, -0.018), Vector3(0.016, 0, 0.018), Vector3(-0.016, 0, 0.018), Vector3(0.016, 0, -0.018), Vector3(-0.016, 0, -0.018)]:
			e["pos"] = p + desvio
			if _cabe(e["pos"]) and not _por_cima(i):
				break
			e["pos"] = p
	if _por_cima(i):
		errou(p, "hig_tapou")
		e["dentro"] = false
		pular_pra(e["no"], e["casa"], e["giro"], E)
		return
	var no: Node3D = e["no"]
	var tw := no.create_tween().set_parallel(true)
	tw.tween_property(no, "position", e["pos"], 0.10)
	tw.tween_property(no, "rotation:y", 0.0, 0.10)
	Visuais.tocar("encaixe_bom", -12.0)


func texto_confirmar() -> String:
	if _fase == "arrumar":
		return Dados.t("hig_bt_fechar")
	return Dados.t("hig_bt_abrir") if _fase == "soltar" else ""


func pode_confirmar() -> bool:
	return not terminou and (_fase == "soltar" or (_fase == "arrumar" and _env.all(func(e): return e["dentro"])))


func confirmar() -> void:
	if _fase == "arrumar":
		_fechar()
	elif _fase == "soltar":
		if _pressao > 0.06:
			errou(_maquina.position + Vector3(0, 0.30, 0.25), "hig_espirrou")
			vapor(_maquina.position + Vector3(-0.045, 0.235, 0.24), 14, 1.8)
			Visuais.tocar("spray", -2.0, 0.7)
			_pressao = maxf(_pressao - 0.25, 0.0)
		else:
			_abrir()


func _fechar() -> void:
	_fase = "fechando"
	_olhar_maquina()
	for e: Dictionary in _env:
		(e["no"] as Node3D).reparent(_bandeja)
	var boca := _maquina.position + Vector3(-0.045, 0.158, 0.0)
	var tw := _bandeja.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bandeja, "position", boca + Vector3(0, 0.0, 0.42), 0.55)
	tw.tween_property(_bandeja, "position", boca + Vector3(0, 0, 0.055), 0.45)
	tw.tween_callback(Visuais.tocar.bind("tampa_panela", -6.0))
	tw.tween_property(_porta, "rotation:y", 0.0, 0.45)
	tw.tween_callback(func():
		Visuais.tocar("encaixe_bom", -4.0, 0.8)
		_fase = "ciclo"
		_acender(Color("#F2C14E")))


## A câmera desce pra frente da máquina.
func _olhar_maquina() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.get_parent() != movel:
		return
	var v := vista()
	cam.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).tween_property(cam, "transform", Transform3D(Basis(), v[0]).looking_at(v[1], Vector3.UP), 0.7)


# --- Ciclo ----------------------------------------------------------------------------------------

func opcoes() -> Array:
	if _fase != "ciclo":
		return []
	return CICLOS.map(func(c): return [Dados.t("hig_ciclo_" + c), ""])


func escolher(i: int) -> void:
	if _fase != "ciclo" or terminou:
		return
	if i != 0:
		errou(_maquina.position + Vector3(0.05, 0.42, 0.25), "hig_ciclo_nao_" + CICLOS[i])
		return
	_fase = "rodando"
	_conta = 0.0
	_acender(Color("#E8563E"))
	Visuais.tocar("bip_caixa", -4.0)


const DURA := 3.4  # os 20 minutos de verdade, em segundos de jogo


func andar(delta: float) -> void:
	if _pega >= 0:
		var no: Node3D = _env[_pega]["no"]
		no.position = no.position.lerp(Vector3(ponta.x, _onde_bandeja().y + 0.05, ponta.z) + _volta_por, minf(delta * 22.0, 1.0))
		no.rotation.y = lerp_angle(no.rotation.y, 0.0, minf(delta * 12.0, 1.0))
	_som -= delta
	_nuvem -= delta
	match _fase:
		"rodando":
			_conta += delta
			_pressao = smoothstep(0.0, 0.9, _conta / DURA)
			_visor.text = "%02d:00" % ceili(20.0 * (1.0 - _conta / DURA))
			if _som <= 0.0:
				_som = 0.8
				Visuais.tocar("sopa_borbulha", -12.0, 0.8)
			if _conta >= DURA:
				_fase = "soltar"
				_visor.text = "00:00"
				_acender(Color("#57C785"))
				Visuais.tocar("apito_pronto", -8.0)
		"soltar":
			var na_valvula := perto(_valvula_em(), 0.075) and apertado
			_valvula.rotation.y = lerp_angle(_valvula.rotation.y, -1.2 if na_valvula else 0.0, minf(delta * 12.0, 1.0))
			if na_valvula and _pressao > 0.0:
				_pressao = maxf(_pressao - delta * lerpf(0.55, 0.42, dif()), 0.0)
				if _nuvem <= 0.0:
					_nuvem = 0.10
					vapor(_valvula_em() + Vector3(0, 0.02, 0), 2, 0.6 + _pressao)
				if _som <= 0.0:
					_som = 0.28
					Visuais.tocar("spray", -9.0, 1.3)
				if _pressao <= 0.0:
					Visuais.tocar("sininho", -6.0)
					recado("✔", _valvula_em() + Vector3(0, 0.10, 0), cor_nota("perfeito"), 50, 0.7)
	_mostra = lerpf(_mostra, _pressao + (sin(tempo * 31.0) * 0.012 if _pressao > 0.5 else 0.0), minf(delta * 8.0, 1.0))
	if _ponteiro != null:
		_ponteiro.rotation.z = deg_to_rad(222.0 - 168.0 * _mostra)


func _valvula_em() -> Vector3:
	return _maquina.position + Vector3(0.165, 0.515, -0.04)


func _abrir() -> void:
	_fase = "abrindo"
	for e: Dictionary in _env:
		seta(e["no"], PRONTA)
	Visuais.tocar("tampa_panela", -6.0, 1.2)
	var boca := _maquina.position + Vector3(-0.045, 0.158, 0.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_porta, "rotation:y", -1.9, 0.5)
	tw.tween_callback(vapor.bind(boca + Vector3(0, 0.08, 0.20), 8, 1.1))
	tw.tween_property(_bandeja, "position", boca + Vector3(0, 0, 0.30), 0.5)
	tw.tween_callback(func(): fim(nota_por(26.0 + _n() * 3.0, 0.16), 0.8))


## Com a máquina na frente, o pano verde ia ficar flutuando no canto.
func tapete() -> void:
	pass


func largar() -> void:
	if is_instance_valid(_escondida):
		_escondida.visible = true


func demo() -> Array:
	var j := jogada()
	match str(j[0]):
		"arrastar": return demo_arrastar(j[1], j[2], 0.9)
		"segurar": return demo_segurar(j[1], 1.6)
	return []


func jogada() -> Array:
	if terminou:
		return ["esperar"]
	match _fase:
		"arrumar":
			for i in _env.size():
				if not _env[i]["dentro"]:
					var vagas: Array = []
					for k in 6:
						vagas.append(_onde_bandeja() + Vector3((k % 3 - 1) * 0.0685, 0, (k / 3 - 0.5) * 0.138))
					for v: Vector3 in vagas:
						if not _env.any(func(e): return e["dentro"] and Vector2(e["pos"].x - v.x, e["pos"].z - v.z).length() < 0.045):
							return ["arrastar", _env[i]["no"].position, v]
			return ["confirmar"]
		"ciclo": return ["opcao", 0]
		"soltar":
			return ["segurar", _valvula_em(), func(): return _pressao <= 0.0] if _pressao > 0.0 else ["confirmar"]
	return ["esperar"]
