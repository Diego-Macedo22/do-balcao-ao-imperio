class_name MiniDobra
extends MiniOficina
## Dobrar roupa: cada peça tem a sua técnica (Tecido.PECAS). Puxa a ponta que brilha até a marca; dobrou torto, fica torto.
## cfg: roupas ([ids]), cores ([[c1, c2], ...] opcional).

var _tec: Tecido
var _qual := 0
var _passo := 0
var _g := 0.0
var _pegou := false
var _notas: Array = []
var _parado: MeshInstance3D
var _vira: MeshInstance3D
var _de := Vector2.ZERO
var _ate := Vector2.ZERO
var _o := Vector2.ZERO
var _n := Vector2.ZERO
var _anel: MeshInstance3D
var _alvo: MeshInstance3D
var _linha: MeshInstance3D
var _espera := 0.0
var _t_passo := 0.0
var _extras: Node3D
const PALETA := [["#2F6FD6", "#F5F5F5"], ["#D9382E", "#FFD23F"], ["#1F7A4D", "#F6F1E7"], ["#8C4FB0", "#F3C6E0"], ["#E9A5BE", "#FFFFFF"], ["#22283A", "#C6CCD2"]]


func _roupas() -> Array:
	return cfg.get("roupas", ["camiseta"])


func comecar() -> void:
	arrasta = true
	for x in 2:
		var mi := MeshInstance3D.new()
		mi.material_override = Tecido.material()
		mi.position = centro()
		add_child(mi)
		if x == 0:
			_parado = mi
		else:
			_vira = mi
	_extras = Node3D.new()
	_extras.position = centro()
	add_child(_extras)
	_anel = anel(0.024, 0.006, Color("#FFD23F"), 6)
	_alvo = anel(0.030, 0.005, Mira.COR_PERFEITO, 5)
	_linha = marca(BoxMesh.new(), Color("#FFFFFF", 0.7), 4)
	for m in [_anel, _alvo, _linha]:
		add_child(m)
	_nova_peca()


func _cores() -> Array:
	var c: Array = cfg.get("cores_roupas", PALETA)[(_qual + int(cfg.get("semente", 0))) % (cfg.get("cores_roupas", PALETA) as Array).size()]
	return [Color(str(c[0])), Color(str(c[1]))]


func _nova_peca() -> void:
	_tec = Tecido.nova(str(_roupas()[_qual]))
	_passo = 0
	_parado.position = centro()
	Forma.remover_filhos(_extras)
	for p: Array in _passos():
		if p[0] == "botao":
			var b := Forma.cilindro(0.008, 0.003, Color("#F6F1E7"), Vector3(float(p[1]) - 0.02, 0.004, p[2]), 0.6)
			b.name = "b%d" % _passos().find(p)
			_extras.add_child(b)
	_preparar()


func _passos() -> Array:
	return Tecido.PECAS[str(_roupas()[_qual])]["passos"]


func _botao() -> bool:
	return _passo < _passos().size() and _passos()[_passo][0] == "botao"


func _preparar() -> void:
	_g = 0.0
	_t_passo = 0.0
	var c := _cores()
	var p: Array = _passos()[_passo]
	if p[0] == "botao":
		_parado.mesh = Tecido.malha(_tec.pedacos, c[0], c[1])
		_vira.mesh = null
		_de = Vector2(float(p[1]) - 0.02, p[2])
		_ate = Vector2(p[1], p[2])
		return
	_o = Vector2(p[1], p[2])
	_n = Vector2(p[3], p[4]).normalized()
	var par := _tec.partir(_o, _n)
	_parado.mesh = Tecido.malha(par[0], c[0], c[1]) if not par[0].is_empty() else null
	_vira.mesh = Tecido.malha(par[1], c[0], c[1], _o)
	_de = Tecido.pega(par[1], _o, _n)
	_ate = Tecido.refletir(_de, _o, _n)
	(_linha.mesh as BoxMesh).size = Vector3(0.42, 0.0008, 0.003)
	_linha.position = _p3(_o, 0.012 + _tec.topo() * Tecido.ESP)
	_linha.rotation.y = -_n.orthogonal().angle()


func _p3(v: Vector2, y := 0.0) -> Vector3:
	return centro() + Vector3(v.x, y, v.y)


func titulo() -> String:
	return "%s: %s (%d/%d)" % [texto(), Dados.t("roupa_" + str(_roupas()[mini(_qual, _roupas().size() - 1)])), mini(_qual + 1, _roupas().size()), _roupas().size()]


func dica() -> String:
	return Dados.t("mini_of_dobra_botao") if not terminou and _botao() else texto_dica()


func progresso() -> float:
	return (_qual + (_passo + _g) / float(_passos().size())) / _roupas().size() if not terminou else 1.0


func apertar() -> void:
	if _espera > 0.0 or not perto(_p3(_de), 0.07):
		return
	if _botao():
		var b := _extras.get_node_or_null("b%d" % _passo) as Node3D
		if b != null:
			b.position.x += 0.02
			b.scale = Vector3(1.15, 1, 1.15)
		Visuais.tocar("pop_ui", -4.0, 1.3)
		_seguinte()
		return
	_pegou = true
	Visuais.tocar("pop_ui", -8.0)


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	var v := Vector2(ponta.x - centro().x, ponta.z - centro().z)
	var erro := v - _ate
	if _g < 0.55:
		return
	var d := erro.length()
	var n := "perfeito" if d < lerpf(0.026, 0.017, dif()) else ("bom" if d < 0.055 else "torto")
	_notas.append(n)
	recado(Dados.t("mira_" + n), _p3(_ate, 0.06), cor_nota(n), 32)
	Visuais.tocar("dobra_massa", -5.0)
	_tec.dobrar(_o, _n, erro.limit_length(0.03) * 0.6 if n != "perfeito" else Vector2.ZERO)
	_seguinte()


func _seguinte() -> void:
	_passo += 1
	_espera = 0.12
	if _passo < _passos().size():
		_preparar()
		return
	# pronta: vai pra pilha
	var c := _cores()
	_vira.mesh = null
	var pronta := MeshInstance3D.new()
	pronta.mesh = Tecido.malha(_tec.pedacos, c[0], c[1])
	pronta.material_override = Tecido.material()
	pronta.position = centro()
	add_child(pronta)
	Forma.remover_filhos(_extras)
	_parado.mesh = null
	MiniMundo.pular(pronta, centro() + Vector3(0.36, 0.022 * _qual, -0.02), 0.4, 0.14)
	Visuais.tocar("repor", -6.0)
	_qual += 1
	if _qual >= _roupas().size():
		_qual -= 1
		_passo = _passos().size() - 1
		fim(media(_notas), 0.8)
	else:
		_espera = 0.3
		_nova_peca()


func andar(delta: float) -> void:
	_espera -= delta
	_t_passo += delta
	var ativo := not terminou
	_anel.visible = ativo
	_alvo.visible = ativo and not _botao() and (dif() < 0.6 or _t_passo < 1.6)
	_linha.visible = _alvo.visible
	if not ativo:
		return
	if _pegou:
		var v := _ate - _de
		var q := Vector2(ponta.x - centro().x, ponta.z - centro().z) - _de
		_g = clampf(q.dot(v) / maxf(v.length_squared(), 0.0001), 0.0, 1.0)
	else:
		_g = move_toward(_g, 0.0, delta * 3.5)
	if not _botao():
		var ang := _g * PI * 0.985
		var eixo := Vector3(_n.y, 0, -_n.x)
		_vira.basis = Basis(eixo.normalized(), -ang)
		_vira.position = _p3(_o, (_tec.topo() * 2 + 1) * Tecido.ESP * _g)
	_anel.position = _p3(_de.lerp(_ate, _g), 0.012 + _tec.topo() * Tecido.ESP + sin(_g * PI) * (_ate - _de).length() * 0.5)
	_anel.scale = Vector3(1, 0.15, 1) * (1.0 + 0.10 * sin(tempo * 7.0))
	_alvo.position = _p3(_ate, 0.012 + _tec.topo() * Tecido.ESP)


func demo() -> Array:
	return demo_toque(_p3(_de)) if _botao() else demo_arrastar(_p3(_de), _p3(_ate), 0.9)
