class_name MiniAjuste
extends MiniCostura
## Ajustar o tamanho com alfinetes: o freguês diz a medida dele e a folga que gosta; o jogador faz a conta, aperta os dois lados por
## igual olhando a fita e prende com alfinete. cfg: roupa ("vestido", "camiseta"...), medida, sobra (cm a mais na roupa), folga (cm).

const ESC := 0.0026  # m na mesa por cm de volta

var _passo := "medir"
var _lados := [0.0, 0.0]  # cm tirados de cada lado
var _pega := -1
var _base := 0.0
var _mede := 80.0
var _roupa_cm := 90.0
var _folga := 2.0
var _malha: MeshInstance3D
var _alcas: Array = []
var _rotulo: Label3D
var _marcas: Array = []
var _meia := 0.11
var _molde: Array = []


func _preparar() -> void:
	_mede = float(cfg.get("medida", 70 + _rng.randi() % 9 * 2))
	_folga = float(cfg.get("folga", [0, 2, 4][_rng.randi() % 3]))
	_roupa_cm = _mede + _folga + float(cfg.get("sobra", 8 + _rng.randi() % 4 * 2))
	_molde = Tecido.PECAS[str(cfg.get("roupa", "vestido"))]["molde"]
	for q: Array in _molde:
		if absf(float(q[1])) < 0.09:
			_meia = float(q[0])
	_malha = trabalho(MeshInstance3D.new()) as MeshInstance3D
	_malha.material_override = Tecido.material()
	_malha.position = centro()
	# a fita métrica atravessada na cintura
	var fita := trabalho(Node3D.new())
	fita.position = centro() + Vector3(0, 0.012, _z())
	fita.add_child(Forma.caixa(Vector3(0.50, 0.002, 0.030), Color("#F2C64B"), Vector3.ZERO, 0.3))
	for k in 51:
		fita.add_child(Forma.caixa(Vector3(0.0012, 0.0005, 0.022 if k % 5 == 0 else 0.011), Color("#3A2B24"), Vector3(-0.25 + k * 0.01, 0.0013, -0.003), 0.1))
	for s in [-1, 1]:
		var a := Node3D.new()
		var d := marca(CylinderMesh.new(), Color("#FFD23F", 0.9), 6)
		(d.mesh as CylinderMesh).top_radius = 0.022
		(d.mesh as CylinderMesh).bottom_radius = 0.022
		(d.mesh as CylinderMesh).height = 0.002
		a.add_child(d)
		var l := letreiro("▶" if s < 0 else "◀", 40)
		l.position.y = 0.01
		a.add_child(l)
		trabalho(a)
		_alcas.append(a)
	_rotulo = letreiro("", 42)
	_rotulo.position = centro() + Vector3(0, 0.06, -0.205)
	trabalho(_rotulo)
	_refazer()


func _z() -> float:
	return -0.02 if str(cfg.get("roupa", "vestido")) != "vestido" else -0.06


func _agora() -> float:
	return _roupa_cm - _lados[0] - _lados[1]


func _alvo() -> float:
	return _mede + _folga


## Meia largura na altura z do molde.
func _larg(z: float) -> float:
	for k in _molde.size() - 1:
		var a: Array = _molde[k]
		var b: Array = _molde[k + 1]
		if z >= minf(a[1], b[1]) and z <= maxf(a[1], b[1]) and absf(float(b[1]) - float(a[1])) > 0.001:
			return lerpf(a[0], b[0], (z - float(a[1])) / (float(b[1]) - float(a[1])))
	return _meia


## O pano entra mais perto da cintura e some pras pontas, como se aperta de verdade.
func _refazer() -> void:
	var t := Tecido.new()
	var dir := PackedVector2Array()
	for k in _molde.size() - 1:
		var a := Vector2(_molde[k][0], _molde[k][1])
		var b := Vector2(_molde[k + 1][0], _molde[k + 1][1])
		for j in 4:
			dir.append(a.lerp(b, j / 4.0))
	dir.append(Vector2(_molde[-1][0], _molde[-1][1]))
	var pts := PackedVector2Array()
	for v in dir:
		pts.append(Vector2(v.x - _entra(v.y, 1), v.y))
	var esq := PackedVector2Array()
	for v in dir:
		if v.x > 0.0001:
			esq.append(Vector2(-v.x + _entra(v.y, 0), v.y))
	esq.reverse()
	pts.append_array(esq)
	t._por(pts, 0, false)
	_malha.mesh = Tecido.malha(t.pedacos, cores()[0], cores()[1])
	for s in 2:
		var x := (_larg(_z()) - _entra(_z(), s)) * (1 if s == 1 else -1)
		_alcas[s].position = centro() + Vector3(x + (0.028 if s == 1 else -0.028), 0.016, _z())
	_rotulo.text = Dados.t("cst_aj_agora", {"n": roundi(_agora())})
	_rotulo.modulate = Color("#FFF8EE")


func _entra(z: float, lado: int) -> float:
	return _lados[lado] * ESC * exp(-pow((z - _z()) / 0.15, 2.0))


func plano() -> float:
	return centro().y + 0.016


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.72, 0.40), CENTRO + Vector3(0, 0, -0.01), 42.0]


func titulo() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_aj_" + _passo)


func dica() -> String:
	if _fase == "escolha":
		return super()
	if _passo == "medir":
		return Dados.t("cst_aj_pedido_%d" % int(_folga), {"m": int(_mede)}) + " " + Dados.t("cst_aj_medir_dica")
	return Dados.t("cst_aj_prender_dica")


func texto_confirmar() -> String:
	return Dados.t("cst_aj_pronto") if _fase != "escolha" and _passo == "medir" and not terminou else ""


func pode_confirmar() -> bool:
	return _passo == "medir" and (_lados[0] > 0.0 or _lados[1] > 0.0)


func confirmar() -> void:
	var erro_cm := absf(roundf(_agora()) - _alvo())
	var manco := absf(_lados[0] - _lados[1])
	if erro_cm >= 2.0:
		erros += clampi(int(erro_cm / 2.0), 1, 4)
		recado(Dados.t("cst_aj_apertou" if _agora() < _alvo() else "cst_aj_largo"), centro() + Vector3(0, 0.10, 0), cor_nota("torto"), 36)
	elif manco > 2.5:
		erros += 1
		recado(Dados.t("cst_aj_manco"), centro() + Vector3(0, 0.10, 0), cor_nota("bom"), 36)
	else:
		recado(Dados.t("cst_aj_certo"), centro() + Vector3(0, 0.10, 0), cor_nota("perfeito"), 40)
		Visuais.tocar("encaixe_bom", -6.0)
	_passo = "prender"
	for a in _alcas:
		a.visible = false
	for s in 2:
		for k in 3:
			var z := _z() + (k - 1) * 0.055
			var x := (_larg(z) - _entra(z, s) - 0.008) * (1 if s == 1 else -1)
			var a := anel(0.014, 0.004, Color("#FFD23F"), 6)
			a.position = centro() + Vector3(x, 0.018, z)
			trabalho(a)
			_marcas.append({"no": a, "p": a.position, "feito": false, "s": s})


func apertar() -> void:
	if _passo == "medir":
		_pega = -1
		for s in 2:
			if perto(_alcas[s].position, 0.06):
				_pega = s
				_base = ponta.x - _alcas[s].position.x
		return
	for m: Dictionary in _marcas:
		if not m["feito"] and perto(m["p"], 0.026):
			m["feito"] = true
			m["no"].visible = false
			var al := Forma.peca("cost_alfinete", Color("#2F6FD6") if m["s"] == 0 else Color("#D9382E"))
			al.position = m["p"] + Vector3(0, 0.04, 0)
			al.rotation = Vector3(0, 0.0, 1.35 if m["s"] == 1 else -1.35)
			trabalho(al)
			al.create_tween().tween_property(al, "position", m["p"], 0.12)
			Visuais.tocar("encaixe_bom", -14.0, 1.6)
			if _marcas.all(func(q): return q["feito"]):
				fim(nota_por(40.0, 0.2), 0.8)
			return
	if perto(centro(), 0.24):
		errou(ponta, "cst_aj_furo")


func soltar() -> void:
	_pega = -1


func andar(_delta: float) -> void:
	if _fase == "escolha" or terminou or _pega < 0 or _passo != "medir":
		return
	var x := ponta.x - _base - centro().x
	var beira := absf(x) - 0.028
	var cm := clampf((_larg(_z()) - beira) / ESC, 0.0, 16.0)
	if signf(x) != (1.0 if _pega == 1 else -1.0):
		cm = 16.0
	if roundf(cm) != roundf(_lados[_pega]):
		Visuais.tocar("pop_ui", -20.0, 1.4)
	_lados[_pega] = roundf(cm)
	_refazer()


func _demo() -> Array:
	return demo_arrastar(_alcas[0].position, _alcas[0].position + Vector3(0.02, 0, 0))


func _gesto() -> Array:
	if _passo == "medir":
		var quer := (_roupa_cm - _alvo()) / 2.0
		for s in 2:
			if absf(_lados[s] - quer) > 0.6:
				var d: float = (quer - _lados[s]) * ESC * (1.0 if s == 0 else -1.0)
				return ["arrastar", _alcas[s].position, _alcas[s].position + Vector3(d, 0, 0)]
		return ["confirmar"]
	for m: Dictionary in _marcas:
		if not m["feito"]:
			return ["tocar", m["p"]]
	return ["esperar"]
