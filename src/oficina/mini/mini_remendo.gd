class_name MiniRemendo
extends MiniCostura
## Fechar um rasgo: o retalho certo por cima e a linha entrando no pano e saindo no remendo, um ponto de cada lado, na ordem.
## Pular ponto deixa o canto solto. cfg: cores ([pano, retalho]), forma ("joelho", "cotovelo").

var _passo := "por"
var _ret: Node3D
var _t := Vector2(0.19, 0.15)
var _alvo: Vector3
var _pegou := false
var _pts: Array = []  # onde a agulha entra e sai, na ordem
var _bolas: Array = []
var _i := 0
var _marca: MeshInstance3D
var _rasto: MeshInstance3D
var _agulha: Node3D
var _soltos := 0


func _preparar() -> void:
	var pano := trabalho(Node3D.new())
	pano.position = centro()
	pano.add_child(Forma.caixa(Vector3(0.56, 0.008, 0.42), cores()[0], Vector3.ZERO, 0.05))
	for s in [-1, 1]:
		for k in 14:
			pano.add_child(Forma.caixa(Vector3(0.003, 0.002, 0.018), cores()[0].lightened(0.3), Vector3(s * 0.25, 0.005, -0.195 + k * 0.03), 0.05))
	# o rasgo: escuro no meio, fiapos claros atravessados
	for k in 7:
		var x := -0.055 + k * 0.018
		pano.add_child(Forma.caixa(Vector3(0.020, 0.002, 0.026 * sin((k + 0.7) / 7.4 * PI) + 0.006), Color("#241C22"), Vector3(x, 0.0046, 0.006 * sin(k * 2.3)), 0.0))
		pano.add_child(fio(Vector3(x, 0.007, -0.020), Vector3(x + 0.006, 0.007, 0.018), Color("#EDE7DA"), 0.0022))
	_alvo = centro() + Vector3(0, 0.007, 0)
	_marca = trabalho(marca(BoxMesh.new(), Color("#FFD23F", 0.35), 4)) as MeshInstance3D
	(_marca.mesh as BoxMesh).size = Vector3(_t.x + 0.01, 0.001, _t.y + 0.01)
	_marca.position = _alvo
	var tipo := str(escolheu[1]) if escolheu.size() > 1 else "pano_firme"
	_ret = trabalho(retalho(tipo, Color(str(escolheu[2])) if escolheu.size() > 2 else cores()[1], _t))
	_ret.position = centro() + Vector3(0.32, 0.01, 0.10)
	_ret.rotation.y = 0.5
	Efeitos.pulinho(_ret)
	_agulha = trabalho(Forma.peca("cost_agulha"))
	_agulha.visible = false


func plano() -> float:
	return centro().y + 0.022


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.68, 0.38), CENTRO, 42.0]


func largura() -> float:
	return 0.78


func titulo() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_rm_" + _passo)


func dica() -> String:
	return super() if _fase == "escolha" else Dados.t("cst_rm_%s_dica" % _passo)


func progresso() -> float:
	return float(_i) / maxf(_pts.size(), 1.0) if _passo == "costurar" else -1.0


func apertar() -> void:
	if _passo == "por":
		_pegou = Vector2(ponta.x - _ret.position.x, ponta.z - _ret.position.z).length() < 0.12


func soltar() -> void:
	if _passo != "por" or not _pegou:
		return
	_pegou = false
	var fora := Vector2(_ret.position.x - _alvo.x, _ret.position.z - _alvo.z).length()
	if fora > 0.040:
		errou(_ret.position, "cst_rm_descoberto")
		return
	erros += int(fora > 0.02)
	_ret.position = _alvo if fora <= 0.02 else Vector3(_ret.position.x, _alvo.y, _ret.position.z)
	_ret.rotation.y = 0.0
	_marca.visible = false
	_passo = "costurar"
	Visuais.tocar("encaixe_bom", -8.0)
	_marcar_pontos()


## Um ponto fora, um dentro, dando a volta no retalho.
func _marcar_pontos() -> void:
	var n := [5 + roundi(dif()), 4]
	var volta: Array = []
	for lado in 4:
		var q: int = n[lado % 2]
		for k in q:
			var u := (k + 0.5) / q * 2.0 - 1.0
			var p: Vector2 = [Vector2(u, -1), Vector2(1, u), Vector2(-u, 1), Vector2(-1, -u)][lado] * _t / 2.0
			var nrm: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][lado]
			volta.append(p + nrm * (0.014 if volta.size() % 2 == 0 else -0.014))
	for v: Vector2 in volta:
		var p := _ret.position + Vector3(v.x, 0.014, v.y)
		_pts.append(p)
		var m := marca(SphereMesh.new(), Color("#FFF8EE", 0.8), 5)
		(m.mesh as SphereMesh).radius = 0.0065
		(m.mesh as SphereMesh).height = 0.013
		m.position = p
		trabalho(m)
		_bolas.append(m)
	_agulha.visible = true


func andar(delta: float) -> void:
	if _fase == "escolha" or terminou:
		return
	if _passo == "por":
		if _pegou:
			_ret.position = _ret.position.lerp(Vector3(ponta.x, _alvo.y + 0.03, ponta.z), minf(delta * 18.0, 1.0))
			_ret.rotation.y = lerpf(_ret.rotation.y, 0.0, minf(delta * 8.0, 1.0))
		return
	_agulha.position = ponta + Vector3(0, 0.008, 0)
	for k in _bolas.size():
		_bolas[k].visible = k >= _i
		_bolas[k].scale = Vector3.ONE * (1.5 + 0.25 * sin(tempo * 8.0) if k == _i else 1.0)
		if k == _i:
			((_bolas[k].mesh as SphereMesh).material as StandardMaterial3D).albedo_color = Color("#FFD23F")
	if is_instance_valid(_rasto):
		_rasto.queue_free()
	if _i > 0 and _i < _pts.size():
		_rasto = fio(_pts[_i - 1], Vector3(ponta.x, _pts[_i - 1].y + 0.002, ponta.z), cor_linha(), 0.004)
		add_child(_rasto)
	if not apertado:
		return
	for k in range(_i, mini(_i + 4, _pts.size())):
		if perto(_pts[k], 0.015):
			if k == _i + 1 and perto(_pts[_i], 0.030):
				continue
			if k > _i:  # pulou: aquele canto fica solto
				_soltos += k - _i
				errou(_pts[_i], "cst_rm_pulou")
			if k > 0:
				trabalho(fio(_pts[k - 1], _pts[k], cor_linha(), 0.0055))
			_i = k + 1
			Visuais.tocar("dobra_massa", -16.0, 1.3 + 0.02 * k)
			break
	if _i >= _pts.size():
		trabalho(fio(_pts[-1], _pts[0], cor_linha(), 0.0055))
		_agulha.visible = false
		if is_instance_valid(_rasto):
			_rasto.queue_free()
		recado(Dados.t("cst_firme"), centro() + Vector3(0, 0.08, 0), cor_nota("perfeito"), 40)
		Efeitos.pulinho(_ret)
		fim(nota_por(26.0, 0.14), 1.1)


func _demo() -> Array:
	return demo_arrastar(centro() + Vector3(0.32, 0.02, 0.10), _alvo)


func _gesto() -> Array:
	if _passo == "por":
		return ["arrastar", _ret.position, _alvo]
	return ["seguir", func(): return [_pts[mini(_i, _pts.size() - 1)], not terminou]]
