class_name MiniBotao
extends MiniCostura
## Pregar botão: põe no risco, passa a linha de furo em furo no mesmo desenho dos outros botões da roupa e enrola embaixo pra ele não
## ficar bambo. cfg: desenho ("x", "paralelo", "quadrado"), cores ([pano, botão]).

const R := 0.078
const FUROS := [Vector2(-0.024, -0.024), Vector2(0.024, -0.024), Vector2(0.024, 0.024), Vector2(-0.024, 0.024)]
const PARES := {"x": [[0, 2], [1, 3]], "paralelo": [[0, 1], [3, 2]], "quadrado": [[0, 1], [1, 2], [2, 3], [3, 0]]}

var _passo := "por"  # por, furos, enrolar
var _botao: Node3D
var _alvo: Vector3
var _pegou := false
var _feitos: Array = []  # quantas vezes cada par já levou linha
var _de := -1
var _rasto: MeshInstance3D
var _agulha: Node3D
var _giro := 0.0
var _ang := INF
var _volta: Node3D
var _marca: MeshInstance3D
var _aneis: Array = []
var _torto := 0.0


func _preparar() -> void:
	var pano := trabalho(Node3D.new())
	pano.position = centro()
	pano.add_child(Forma.caixa(Vector3(0.62, 0.008, 0.40), cores()[0], Vector3(0, 0, 0), 0.05))
	pano.add_child(Forma.caixa(Vector3(0.13, 0.006, 0.40), cores()[0].lightened(0.10), Vector3(0, 0.005, 0), 0.05))
	for s in [-1, 1]:
		for k in 13:
			pano.add_child(Forma.caixa(Vector3(0.003, 0.002, 0.018), cores()[0].darkened(0.25), Vector3(s * 0.058, 0.009, -0.18 + k * 0.03), 0.05))
	# o botão vizinho, já pregado: é dele que se copia o desenho
	var viz := _um_botao()
	viz.position = Vector3(-0.235, 0.008, -0.06)
	viz.scale = Vector3.ONE * 0.72
	pano.add_child(viz)
	for p: Array in PARES[_desenho()]:
		viz.add_child(fio(_furo(p[0], 0.021), _furo(p[1], 0.021), cor_linha(), 0.008))
	var l := letreiro(Dados.t("cst_igual"), 26)
	l.position = Vector3(-0.235, 0.03, 0.045)
	pano.add_child(l)
	_alvo = centro() + Vector3(0, 0.010, 0)
	_marca = anel(R, 0.006, Color("#FFD23F"), 4)
	_marca.position = _alvo + Vector3(0, 0.002, 0)
	trabalho(_marca)
	_botao = trabalho(_um_botao())
	_botao.position = centro() + Vector3(0.245, 0.010, 0.10)
	Efeitos.pulinho(_botao)
	_feitos = PARES[_desenho()].map(func(_x): return 0)
	_agulha = trabalho(Forma.peca("cost_agulha"))
	_agulha.visible = false


func _desenho() -> String:
	return str(cfg.get("desenho", "x"))


func _um_botao() -> Node3D:
	return Forma.peca("cost_botao", cores()[1], cores()[1].darkened(0.3))


func _furo(i: int, y := 0.02) -> Vector3:
	return Vector3(FUROS[i].x, y, FUROS[i].y)


func _no_mundo(i: int) -> Vector3:
	return _botao.position + _furo(i, 0.0)


func plano() -> float:
	return centro().y + 0.028


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.62, 0.34), CENTRO, 42.0]


func largura() -> float:
	return 0.66


func titulo() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_bt_" + _passo)


func dica() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_bt_%s_dica" % _passo)


func progresso() -> float:
	if _fase == "escolha" or _passo == "por":
		return -1.0
	var total := _feitos.size() * _voltas()
	return clampf((_feitos.reduce(func(a, b): return a + b, 0) + _giro / TAU * 2.0) / (total + 6.0), 0.0, 1.0)


func _voltas() -> int:
	return 1 if _desenho() == "quadrado" else 2


func apertar() -> void:
	match _passo:
		"por":
			_pegou = perto(_botao.position, 0.10)
		"furos":
			_de = _furo_perto()
			if _de >= 0:
				Visuais.tocar("pegar", -12.0, 1.5)
		"enrolar":
			_ang = INF


func _furo_perto() -> int:
	var melhor := -1
	var d := 0.028
	for i in 4:
		var q := _no_mundo(i)
		var x := Vector2(ponta.x - q.x, ponta.z - q.z).length()
		if x < d:
			d = x
			melhor = i
	return melhor


func soltar() -> void:
	match _passo:
		"por":
			if not _pegou:
				return
			_pegou = false
			var fora := Vector2(_botao.position.x - _alvo.x, _botao.position.z - _alvo.z).length()
			if fora > 0.035:
				errou(_botao.position, "cst_fora_marca")
				return
			_torto = fora
			erros += int(fora > 0.016)
			_botao.position = Vector3(_botao.position.x, _alvo.y, _botao.position.z) if fora > 0.016 else _alvo
			_marca.visible = false
			_passo = "furos"
			Visuais.tocar("encaixe_bom", -8.0)
			for i in 4:
				var a := anel(0.013, 0.004, Color("#FFD23F"), 6)
				a.position = _no_mundo(i) + Vector3(0, 0.022, 0)
				trabalho(a)
				_aneis.append(a)
		"furos":
			var de := _de
			_de = -1
			if is_instance_valid(_rasto):
				_rasto.queue_free()
			_agulha.visible = false
			var ate := _furo_perto()
			if de < 0 or ate < 0 or ate == de:
				return
			_passar(de, ate)


func _passar(a: int, b: int) -> void:
	var pares: Array = PARES[_desenho()]
	for k in pares.size():
		if (pares[k] as Array).has(a) and (pares[k] as Array).has(b):
			if int(_feitos[k]) >= _voltas():
				recado(Dados.t("cst_bt_chega"), _botao.position + Vector3(0, 0.07, 0), cor_nota("bom"), 30)
				return
			var d := Vector3(0, 0, 0.005 * int(_feitos[k])) if a != b else Vector3.ZERO
			_botao.add_child(fio(_furo(a, 0.021 + 0.002 * int(_feitos[k])) + d, _furo(b, 0.021 + 0.002 * int(_feitos[k])) + d, cor_linha(), 0.0075))
			_feitos[k] = int(_feitos[k]) + 1
			Visuais.tocar("dobra_massa", -10.0, 1.4)
			Efeitos.pulinho(_botao)
			if _feitos.all(func(x): return x >= _voltas()):
				_passo = "enrolar"
				for an in _aneis:
					an.visible = false
				_volta = trabalho(anel(R * 1.55, 0.007, Color("#FFD23F"), 5))
				_volta.position = _botao.position + Vector3(0, 0.02, 0)
			return
	errou(_botao.position, "cst_bt_errado")


func andar(delta: float) -> void:
	if _fase == "escolha" or terminou:
		return
	match _passo:
		"por":
			if _pegou:
				_botao.position = _botao.position.lerp(Vector3(ponta.x, _alvo.y + 0.03, ponta.z), minf(delta * 18.0, 1.0))
			else:
				_botao.position.y = lerpf(_botao.position.y, _alvo.y, minf(delta * 12.0, 1.0))
			_marca.scale = Vector3(1, 0.15, 1) * (1.0 + 0.05 * sin(tempo * 7.0))
		"furos":
			if is_instance_valid(_rasto):
				_rasto.queue_free()
			if _de >= 0:
				var a := _no_mundo(_de) + Vector3(0, 0.024, 0)
				_rasto = fio(a, Vector3(ponta.x, a.y + 0.004, ponta.z), cor_linha(), 0.006)
				add_child(_rasto)
				_agulha.visible = true
				_agulha.position = Vector3(ponta.x, a.y + 0.01, ponta.z)
		"enrolar":
			_volta.rotation.y += delta * 2.0
			_botao.position.y = lerpf(_botao.position.y, centro().y + 0.050, minf(delta * 6.0, 1.0))  # levanta de lado pra se ver embaixo
			_botao.rotation.x = lerpf(_botao.rotation.x, -0.55, minf(delta * 6.0, 1.0))
			if apertado:
				var v := Vector2(ponta.x - _botao.position.x, ponta.z - _botao.position.z)
				if v.length() > 0.045:
					var g := v.angle()
					if _ang != INF:
						_giro += minf(absf(angle_difference(_ang, g)), 0.7)
					_ang = g
					_agulha.visible = true
					_agulha.position = Vector3(ponta.x, centro().y + 0.02, ponta.z)
				var q := int(_giro / TAU * 2.0)
				if q > int(_volta.get_meta("q", 0)):
					_volta.set_meta("q", q)
					var t := TorusMesh.new()
					t.inner_radius = 0.012
					t.outer_radius = 0.030
					t.rings = 20
					t.ring_segments = 6
					var mi := Forma._no(t, cor_linha(), Vector3(_botao.position.x, centro().y + 0.008 + q * 0.006, _botao.position.z), 0.3)
					trabalho(mi)  # o pé de linha, entre o pano e o botão
					Visuais.tocar("dobra_massa", -14.0, 1.2 + q * 0.06)
				if _giro >= TAU * 3.0:
					_pronto()


func _pronto() -> void:
	_agulha.visible = false
	_volta.visible = false
	recado(Dados.t("cst_firme"), _botao.position + Vector3(0, 0.08, 0), cor_nota("perfeito"), 40)
	var tw := _botao.create_tween()
	tw.tween_property(_botao, "rotation:x", 0.0, 0.15)
	for k in 3:  # puxou pra ver: não solta
		tw.tween_property(_botao, "rotation:z", 0.18 if k % 2 == 0 else -0.18, 0.09)
	tw.tween_property(_botao, "rotation:z", 0.0, 0.09)
	fim(nota_por(26.0), 1.1)


func _demo() -> Array:
	return demo_arrastar(centro() + Vector3(0.245, 0.02, 0.10), _alvo)


func _gesto() -> Array:
	match _passo:
		"por":
			return ["arrastar", _botao.position, _alvo]
		"furos":
			var pares: Array = PARES[_desenho()]
			for k in pares.size():
				if int(_feitos[k]) < _voltas():
					return ["arrastar", _no_mundo(pares[k][0]), _no_mundo(pares[k][1])]
		"enrolar":
			return ["passar", range(40).map(func(k): return _botao.position + Vector3(cos(k * 0.55), 0, sin(k * 0.55)) * 0.10)]
	return ["esperar"]
