class_name MiniFita
extends MiniCorreio
## Fechar a caixa: puxar a fita pela emenda de ponta a ponta, em cima da linha. Fita torta abre na viagem.

var _cx: Node3D
var _x0 := 0.0
var _x1 := 0.0
var _topo := 0.0
var _colado := 0.0
var _fora := 0.0
var _passou := 0.0
var _pegou := false
var _ultimo := Vector3.ZERO
var _rolo: Node3D
var _faixa: Node3D


func comecar() -> void:
	arrasta = true
	var p := pacote.duplicate()
	p["caixa"] = str(p.get("caixa", p["tam"]))
	p["selo"] = ""
	_cx = Forma.ajustar(Correio.visual(p), {"p": 0.3, "m": 0.34, "g": 0.4}[p["caixa"]])
	_cx.position = centro() + Vector3(0, 0, 0)
	add_child(_cx)
	var b := Forma.medida(_cx)
	_topo = b.size.y
	_x0 = -b.size.x / 2.0 - 0.01
	_x1 = b.size.x / 2.0 + 0.01
	# a caixa ainda está aberta: papelão por cima da fita do modelo, com a emenda das abas
	add_child(Forma.caixa(Vector3(b.size.x * 0.985, 0.004, 0.075), Correio.cor_da_caixa(p), Vector3(0, centro().y + _topo, centro().z), 0.1))
	add_child(Forma.caixa(Vector3(b.size.x * 0.985, 0.0045, 0.005), Color("#7A5630"), Vector3(0, centro().y + _topo + 0.0005, centro().z), 0.1))
	add_child(marca_linha(b.size.x))
	_faixa = Node3D.new()
	add_child(_faixa)
	_rolo = Node3D.new()
	var r := Forma.cilindro(0.034, 0.03, Color("#E3B35A"), Vector3(0, 0.034, 0), 0.6)
	r.rotation.x = PI / 2.0
	_rolo.add_child(r)
	var m := Forma.cilindro(0.018, 0.034, Color("#8A5A34"), Vector3(0, 0.034, 0), 0.2)
	m.rotation.x = PI / 2.0
	_rolo.add_child(m)
	_rolo.position = _ponto(_x0)
	add_child(_rolo)


func marca_linha(l: float) -> MeshInstance3D:
	var c := BoxMesh.new()
	c.size = Vector3(l, 0.002, 0.004)
	var m := marca(c, Color(1, 1, 1, 0.75))
	m.position = _ponto(0.0)
	return m


func _ponto(x: float) -> Vector3:
	return Vector3(x, centro().y + _topo + 0.006, centro().z)


func plano() -> float:
	return centro().y + _topo + 0.006


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.86, 0.42), CENTRO + Vector3(0, 0.1, 0.0), 42.0]


func progresso() -> float:
	return clampf((_colado - _x0) / (_x1 - _x0), 0.0, 1.0) if _x1 > _x0 and _pegou else (0.0 if not terminou else 1.0)


func apertar() -> void:
	if perto(_ponto(_x0), 0.09) or (_passou > 0.0 and perto(_rolo.position, 0.09)):
		if _passou <= 0.0:
			_colado = _x0
		_pegou = true
		_ultimo = _rolo.position
		Visuais.tocar("embrulhar", -8.0, 1.3)


func soltar() -> void:
	if _pegou and _colado < _x1 - 0.03:
		_pegou = false
		errou(_rolo.position, "cor_fita_soltou")


func andar(_delta: float) -> void:
	if not _pegou or terminou:
		return
	if ponta.x <= _colado + 0.006:
		return
	var ate := Vector3(minf(ponta.x, _x1), _ponto(0).y, clampf(ponta.z, centro().z - 0.09, centro().z + 0.09))
	var d := ate - _ultimo
	var pedaco := Forma.caixa(Vector3(d.length() + 0.012, 0.0025, 0.036), Color("#E9C27A"), (_ultimo + ate) / 2.0, 0.7)
	pedaco.rotation.y = -atan2(d.z, d.x)
	_faixa.add_child(pedaco)
	_fora += absf(ate.z - centro().z) * d.length()
	_passou += d.length()
	_ultimo = ate
	_colado = ate.x
	_rolo.position = ate
	if _colado >= _x1 - 0.004:
		var desvio := _fora / maxf(_passou, 0.01)
		var n := nota_de(1.0 - maxf(desvio - 0.006, 0.0) * 22.0 - erros * 0.2)
		fez["fita"] = n
		recado(Dados.t("chef_nota_" + n), _ponto(0) + Vector3(0, 0.08, 0), cor_nota(n), 46)
		fim(n, 0.7)


func demo() -> Array:
	return demo_arrastar(_ponto(_x0), _ponto(_x1), 1.1)


func gesto() -> Array:
	return [_rolo.position if _passou > 0.0 else _ponto(_x0), _ponto(_x1 + 0.03)]
