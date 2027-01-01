class_name MiniGel
extends MiniOficina
## Unha de gel: segure em cima da unha até o gel cobrir e solte antes de escorrer. Depois leve a luzinha por cima de cada uma até
## endurecer, sem esquecer parada. cfg: pele, cor (do gel), forma, comp (comprimento), n.

const PASSO := 0.155

var _bases: Array = []
var _larg: Array = []
var _u: Array = []  # {v (gel), no, mat, fechada, luz}
var _fase := 0
var _enchendo := -1
var _cor: Color
var _vidro: Node3D
var _gota: MeshInstance3D
var _lamp: Node3D
var _raio: MeshInstance3D
var _barras: Array = []
var _som := 0.0


func _n() -> int:
	return int(cfg.get("n", 4)) + int(dif() > 0.6)


func _comp() -> float:
	return float(cfg.get("comp", 0.135))


func comecar() -> void:
	_cor = Color(str(cfg.get("cor", "#C8433B")))
	for k in _n():
		_larg.append([0.100, 0.110, 0.106, 0.096, 0.088][k])
	_bases = BonecoSalao.dedos(self, centro() + Vector3(0, 0, 0.005), _larg, PASSO, Color(str(cfg.get("pele", "#D9986C"))))
	for k in _n():
		var crua := BonecoSalao.unha(_larg[k], _comp(), str(cfg.get("forma", "amendoada")), Color("#F6D9CC"))
		crua.position = _bases[k]
		add_child(crua)
		var g := BonecoSalao.unha(_larg[k] * 1.03, _comp() * 1.01, str(cfg.get("forma", "amendoada")), _cor, 0.0075)
		g.visible = false
		add_child(g)
		_u.append({"v": 0.0, "no": g, "mat": g.material_override, "fechada": false, "luz": 0.0})
		var a := anel(0.030, 0.006, Color("#FFD23F"), 6)
		a.position = meio(k) + Vector3(0, 0.014, 0)
		add_child(a)
		_barras.append(a)
	_vidro = Node3D.new()  # a bisnaga do gel
	_vidro.add_child(Forma.cilindro(0.004, 0.030, Color("#F3EEE8"), Vector3(0, 0.022, 0), 0.5, 0.012))
	_vidro.add_child(Forma.cilindro(0.021, 0.085, _cor, Vector3(0, 0.080, 0), 0.7))
	_vidro.add_child(Forma.cilindro(0.022, 0.014, BonecoSalao.OURO, Vector3(0, 0.126, 0), 0.7))
	_vidro.rotation = Vector3(0.5, 0, -0.5)
	add_child(_vidro)
	_gota = BonecoSalao.bolota(Vector3.ONE * 0.008, _cor, Vector3.ZERO, 0.8)
	add_child(_gota)
	_lamp = Node3D.new()
	_lamp.add_child(Forma.caixa(Vector3(0.130, 0.024, 0.085), Color("#FFF3E6"), Vector3(0, 0.100, 0), 0.6))
	_lamp.add_child(Forma.caixa(Vector3(0.110, 0.004, 0.065), Color("#8E6BFF"), Vector3(0, 0.086, 0), 0.9))
	_lamp.add_child(Forma.caixa(Vector3(0.022, 0.020, 0.110), BonecoSalao.VINHO, Vector3(0, 0.104, 0.090), 0.5))
	_raio = marca(CylinderMesh.new(), Color("#A78BFF", 0.28), 4)
	(_raio.mesh as CylinderMesh).top_radius = 0.045
	(_raio.mesh as CylinderMesh).bottom_radius = 0.066
	(_raio.mesh as CylinderMesh).height = 0.075
	_raio.position.y = 0.046
	_lamp.add_child(_raio)
	_lamp.visible = false
	add_child(_lamp)


func meio(k: int) -> Vector3:
	return _bases[k] + Vector3(0, 0.010, -_comp() * 0.50)


func plano() -> float:
	return centro().y + 0.040


func titulo() -> String:
	return Dados.t("mini_of_gel_luz") if _fase == 1 else texto()


func dica() -> String:
	return Dados.t("mini_of_gel_luz_dica") if _fase == 1 else texto_dica()


func progresso() -> float:
	if _enchendo >= 0:
		return clampf(float(_u[_enchendo]["v"]) / 1.25, 0.0, 1.0)
	var s := 0.0
	for u: Dictionary in _u:
		s += (1.0 if u["fechada"] else 0.0) if _fase == 0 else minf(u["luz"], 1.0)
	return s / _u.size()


func faixa_boa() -> Vector2:
	return Vector2(0.64, 0.86) if _enchendo >= 0 else Vector2.ZERO


func _mostrar(k: int) -> void:
	var u: Dictionary = _u[k]
	var no: MeshInstance3D = u["no"]
	var v := clampf(float(u["v"]), 0.0, 1.12)
	no.visible = v > 0.02
	# a poça abre do meio pra fora
	no.scale = Vector3(pow(minf(v, 1.0), 0.7) * (1.0 + maxf(v - 1.0, 0.0)), 0.6 + v * 0.6, minf(v, 1.0))
	no.position = _bases[k] + Vector3(0, 0, -_comp() * 0.5 * (1.0 - minf(v, 1.0)))


func apertar() -> void:
	if terminou or _fase != 0:
		return
	for k in _u.size():
		if not _u[k]["fechada"] and absf(ponta.x - meio(k).x) < 0.060 and absf(ponta.z - meio(k).z) < _comp() * 0.62:
			_enchendo = k
			return


func soltar() -> void:
	if _enchendo < 0:
		return
	var k := _enchendo
	_enchendo = -1
	var v: float = _u[k]["v"]
	if v < 0.80:
		return  # falta gel: dá pra completar
	_fechar(k)


func _fechar(k: int) -> void:
	_u[k]["v"] = minf(_u[k]["v"], 1.0)
	_u[k]["fechada"] = true
	_barras[k].visible = false
	_mostrar(k)
	Visuais.tocar("encaixe_bom", -9.0)
	if _u.all(func(x): return x["fechada"]):
		_fase = 1
		for b: Node3D in _barras:
			b.visible = true
		recado("💜", centro() + Vector3(0, 0.12, -0.05), Color("#D9CBFF"), 54)


func andar(delta: float) -> void:
	_som -= delta
	_vidro.visible = _fase == 0 and not terminou
	_gota.visible = _enchendo >= 0
	_lamp.visible = _fase == 1 and not terminou
	_raio.visible = apertado
	_vidro.position = ponta + Vector3(0, 0.0 if _enchendo >= 0 else 0.025, 0)
	_gota.position = ponta + Vector3(0, 0.004 - 0.012 * fposmod(tempo * 3.0, 1.0), 0)
	_lamp.position = ponta + Vector3(0, -0.005, 0)
	if terminou:
		return
	for k in _barras.size():
		_barras[k].scale = Vector3(1, 0.15, 1) * (1.0 + 0.10 * sin(tempo * 7.0 + k))
	if _enchendo >= 0:
		var u: Dictionary = _u[_enchendo]
		u["v"] = float(u["v"]) + delta * lerpf(0.62, 0.90, dif())
		_mostrar(_enchendo)
		if _som <= 0.0:
			_som = 0.3
			Visuais.tocar("ingrediente_agua", -18.0, 1.4)
		if u["v"] > 1.09:
			errou(meio(_enchendo), "of_escorreu")
			var k := _enchendo
			_enchendo = -1
			_fechar(k)
		return
	if _fase != 1 or not apertado:
		return
	for k in _u.size():
		var u: Dictionary = _u[k]
		if absf(ponta.x - meio(k).x) > 0.070 or absf(ponta.z - meio(k).z) > 0.095:
			continue
		var antes: float = u["luz"]
		u["luz"] = antes + delta * lerpf(0.85, 1.05, dif())
		var m := u["mat"] as StandardMaterial3D
		m.roughness = lerpf(0.55, 0.06, minf(u["luz"], 1.0))
		m.emission_enabled = u["luz"] < 1.0
		m.emission = Color("#8E6BFF") * 0.35
		if _som <= 0.0:
			_som = 0.45
			Visuais.tocar("spray", -20.0, 1.6)
		if antes < 1.0 and u["luz"] >= 1.0:
			_barras[k].visible = false
			var z := BonecoSalao.luz(_larg[k], _comp())
			z.position += _bases[k] + Vector3(0, 0.006, 0)
			add_child(z)
			Visuais.tocar("limpou", -9.0)
			recado("✦", meio(k) + Vector3(0, 0.07, 0), Color("#FFF3B0"), 42, 0.5)
		elif antes < 2.1 and u["luz"] >= 2.1:  # esqueceu a luz parada
			errou(meio(k), "of_esquentou")
		break
	for k in _u.size():
		if not apertado or absf(ponta.x - meio(k).x) > 0.070:
			(_u[k]["mat"] as StandardMaterial3D).emission_enabled = false
	if _u.all(func(x): return x["luz"] >= 1.0):
		fim(nota_por(6.0 + _n() * 4.5, 0.17), 0.9)


func demo() -> Array:
	return demo_segurar(meio(0), 1.4)


func jogada() -> Array:
	for k in _u.size():
		var u: Dictionary = _u[k]
		if _fase == 0 and not u["fechada"]:
			return ["segurar", meio(k), func(): return u["v"] >= 0.92 or u["fechada"]]
		if _fase == 1 and u["luz"] < 1.0:
			return ["segurar", meio(k), func(): return u["luz"] >= 1.0 or terminou]
	return ["esperar"]
