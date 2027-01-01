class_name MiniZiper
extends MiniCostura
## Trocar o zíper: desmancha a costura velha ponto a ponto, tira o quebrado, encaixa o novo no vão e testa o cursor: com calma ele corre,
## no tranco ele engasga. (A costura do novo é o passo seguinte, na máquina.) cfg: cores ([pano, zíper]), pergunta (o zíper certo).

const COMP := 0.26
const MEIO := Vector3(0, 0, -0.01)
const N := 4  # pontos de cada lado

var _passo := "desmanchar"  # desmanchar, tirar, por, testar
var _velho: Node3D
var _novo: Node3D
var _pontos: Array = []
var _pegou := false
var _dentes: Array = []
var _cursor: Node3D
var _u := 0.0  # 0 = aberto embaixo, 1 = fechado
var _pressa := 0.0
var _tool: Node3D
var _marca: MeshInstance3D


func _preparar() -> void:
	var c := trabalho(Node3D.new())
	c.position = centro()
	for s in [-1, 1]:  # os dois lados da peça, com o vão no meio
		c.add_child(Forma.caixa(Vector3(0.25, 0.008, 0.42), cores()[0], Vector3(s * 0.143, 0, 0), 0.05))
		c.add_child(Forma.caixa(Vector3(0.010, 0.003, 0.42), cores()[0].darkened(0.22), Vector3(s * 0.030, 0.005, 0), 0.05))
	c.add_child(Forma.caixa(Vector3(0.05, 0.008, 0.10), cores()[0], Vector3(0, 0, 0.165), 0.05))
	c.add_child(Forma.caixa(Vector3(0.53, 0.014, 0.035), cores()[0].darkened(0.12), Vector3(0, 0.002, -0.195), 0.05))
	_velho = trabalho(ziper(COMP, Color("#8A8378")))
	_velho.position = centro() + MEIO + Vector3(0, 0.005, 0)
	for k in [3, 4, 9, 15]:  # dentes que faltam
		var d := _velho.get_child(mini(k, _velho.get_child_count() - 1)) as Node3D
		d.visible = false
	for s in [-1, 1]:
		for k in N + roundi(dif()):
			var z := -COMP / 2.0 + 0.025 + k * (COMP - 0.05) / float(N + roundi(dif()) - 1)
			var p := centro() + MEIO + Vector3(s * 0.027, 0.010, z)
			var no := Node3D.new()
			no.position = p
			no.add_child(fio(Vector3(0, 0, -0.014), Vector3(0, 0, 0.014), Color("#FFF8EE") if cores()[0].get_luminance() < 0.5 else Color("#B5362C"), 0.007))
			trabalho(no)
			_pontos.append({"no": no, "p": p, "fora": false})
	_tool = trabalho(Forma.peca("cost_desmanchador", Color("#2F6FD6")))


func plano() -> float:
	return centro().y + 0.014


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.68, 0.36), CENTRO, 42.0]


func largura() -> float:
	return 0.72


func titulo() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_zp_" + _passo)


func dica() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_zp_%s_dica" % _passo)


func progresso() -> float:
	if _fase == "escolha":
		return -1.0
	return _u if _passo == "testar" else _pontos.filter(func(x): return x["fora"]).size() / float(_pontos.size()) * 0.8


func apertar() -> void:
	match _passo:
		"desmanchar":
			for x: Dictionary in _pontos:
				if not x["fora"] and perto(x["p"], 0.026):
					x["fora"] = true
					var tw: Tween = x["no"].create_tween()
					tw.tween_property(x["no"], "position", x["p"] + Vector3(0.05 * signf(x["p"].x), 0.05, 0.03), 0.25)
					tw.parallel().tween_property(x["no"], "rotation:y", 2.0, 0.25)
					tw.tween_callback(x["no"].hide)
					Visuais.tocar("faca_corte_unico", -12.0, 1.6)
					if _pontos.all(func(q): return q["fora"]):
						_passo = "tirar"
					return
			if absf(ponta.x - centro().x) < 0.2 and absf(ponta.z - centro().z) < 0.2:
				errou(ponta, "cst_zp_furou")  # o desmanchador no pano faz buraco
		"tirar":
			_pegou = absf(ponta.x - _velho.position.x) < 0.05 and absf(ponta.z - _velho.position.z) < COMP / 2.0 + 0.03
		"por":
			_pegou = Vector2(ponta.x - _novo.position.x, ponta.z - _novo.position.z).length() < 0.13
		"testar":
			_pegou = perto(_cursor.position, 0.05)


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	match _passo:
		"tirar":
			if absf(_velho.position.x - centro().x) > 0.12 or _velho.position.z > centro().z + 0.16:
				_velho.visible = false
				Visuais.tocar("lixo", -12.0)
				_passo = "por"
				var tipo := str(escolheu[1]) if escolheu.size() > 1 else "ziper_longo"
				_novo = trabalho(ziper(COMP if tipo != "ziper_curto" else COMP * 0.68, Color(str(escolheu[2])) if escolheu.size() > 2 else cores()[1], 1.5 if tipo == "ziper_grosso" else 1.0))
				_novo.position = centro() + Vector3(0.33, 0.006, 0.02)
				_novo.rotation.y = 0.4
				Efeitos.pulinho(_novo)
				_marca = trabalho(marca(BoxMesh.new(), Color("#FFD23F", 0.45), 4)) as MeshInstance3D
				(_marca.mesh as BoxMesh).size = Vector3(0.046, 0.001, COMP + 0.024)
				_marca.position = centro() + MEIO + Vector3(0, 0.006, 0)
			else:
				_velho.position = centro() + MEIO + Vector3(0, 0.005, 0)
		"por":
			var alvo := centro() + MEIO
			var fora := Vector2(_novo.position.x - alvo.x, _novo.position.z - alvo.z).length()
			if fora > 0.035:
				errou(_novo.position, "cst_fora_marca")
				return
			_marca.visible = false
			_novo.visible = false
			_passo = "testar"
			Visuais.tocar("encaixe_bom", -6.0)
			_montar_dentes()


## O zíper novo no lugar, aberto: cada dente fecha quando o cursor passa.
func _montar_dentes() -> void:
	var cor: Color = Color(str(escolheu[2])) if escolheu.size() > 2 else cores()[1]
	var n := int(COMP / 0.012)
	for s in [-1, 1]:
		for k in n:
			var d := Node3D.new()
			d.add_child(Forma.caixa(Vector3(0.018, 0.003, 0.0125), cor, Vector3(s * 0.012, 0, 0), 0.1))
			d.add_child(Forma.caixa(Vector3(0.011, 0.005, 0.0055), Color("#D8DCE2"), Vector3(s * 0.002, 0.003, 0.002 * s), 0.8))
			trabalho(d)
			_dentes.append({"no": d, "s": s, "u": k / float(n - 1)})
	_cursor = trabalho(Node3D.new())
	_cursor.add_child(Forma.caixa(Vector3(0.024, 0.010, 0.024), Color("#E2AC3C"), Vector3(0, 0.004, 0), 0.85))
	_cursor.add_child(Forma.caixa(Vector3(0.011, 0.005, 0.040), Color("#E2AC3C"), Vector3(0, 0.011, 0.024), 0.85))
	_arrumar()


func _z(u: float) -> float:
	return centro().z + MEIO.z + COMP / 2.0 - u * COMP


func _arrumar() -> void:
	for d: Dictionary in _dentes:
		var abre := clampf((float(d["u"]) - _u) * 2.2, 0.0, 1.0)
		d["no"].position = Vector3(centro().x + d["s"] * 0.020 * sqrt(abre), centro().y + 0.007, _z(d["u"]))
	_cursor.position = Vector3(centro().x, centro().y + 0.010, _z(_u))


func andar(delta: float) -> void:
	if _fase == "escolha" or terminou:
		return
	_tool.visible = _passo == "desmanchar"
	_tool.position = ponta + Vector3(0, 0.012, 0)
	match _passo:
		"tirar":
			if _pegou:
				_velho.position = _velho.position.lerp(Vector3(ponta.x, centro().y + 0.05, ponta.z), minf(delta * 16.0, 1.0))
		"por":
			if _pegou:
				_novo.position = _novo.position.lerp(Vector3(ponta.x, centro().y + 0.03, ponta.z), minf(delta * 18.0, 1.0))
				_novo.rotation.y = lerpf(_novo.rotation.y, 0.0, minf(delta * 8.0, 1.0))
		"testar":
			if _pegou:
				var quer := clampf((_z(0.0) - ponta.z) / COMP, 0.0, 1.0)
				var d := quer - _u
				if d > 0.0:
					_pressa = lerpf(_pressa, d / maxf(delta, 0.001), minf(delta * 6.0, 1.0))
					_u = minf(_u + minf(d, delta * 1.6), 1.0)
					if fmod(_u * 24.0, 1.0) < 0.3:
						Visuais.tocar("carretilha_corte", -20.0, 1.0 + _u)
				if _pressa > lerpf(5.0, 3.4, dif()):
					_pressa = 0.0
					_u = maxf(_u - 0.25, 0.0)
					_pegou = false
					apertado = false
					errou(_cursor.position, "cst_zp_engasgou")
			_arrumar()
			if _u >= 0.985:
				_u = 1.0
				_arrumar()
				recado(Dados.t("cst_zp_correu"), centro() + Vector3(0, 0.08, 0), cor_nota("perfeito"), 40)
				fim(nota_por(26.0, 0.15), 1.0)


func _demo() -> Array:
	return demo_toque(_pontos[0]["p"])


func _gesto() -> Array:
	match _passo:
		"desmanchar":
			for x: Dictionary in _pontos:
				if not x["fora"]:
					return ["tocar", x["p"]]
		"tirar":
			return ["arrastar", _velho.position, centro() + Vector3(-0.30, 0, 0.05)]
		"por":
			return ["arrastar", _novo.position, centro() + MEIO]
		"testar":
			return ["seguir", func(): return [Vector3(centro().x, plano(), _z(_u) - 0.012), not terminou]]
	return ["esperar"]
