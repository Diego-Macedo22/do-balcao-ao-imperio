class_name MiniSeparar
extends MiniOficina
## Separar nas caixas certas, uma de cada vez e contra o tempo: cartas pela raridade, camisetas pelo tamanho.
## cfg: caixas ([[id, cor, sinal], ...]), modelo, n.

var _fila: Array = []
var _no: Node3D
var _certa := 0
var _feitos := 0
var _pegou := false
var _relogio := 0.0
var _cx: Array = []
var _brilho := 0.0


func _caixas() -> Array:
	return cfg.get("caixas", [["comum", "#9AA2AA", "●"], ["rara", "#2F6FD6", "◆"], ["lendaria", "#F2B33D", "★"]])


func _total() -> int:
	return int(cfg.get("n", 8)) + roundi(dif() * 5.0)


func comecar() -> void:
	arrasta = true
	var c := _caixas()
	for i in c.size():
		var p := centro() + Vector3((i - (c.size() - 1) / 2.0) * 0.25, 0, -0.15)
		var cor := Color(str(c[i][1]))
		add_child(Forma.caixa(Vector3(0.21, 0.006, 0.15), cor.darkened(0.35), p + Vector3(0, 0.003, 0)))
		for l in [[Vector3(0.21, 0.045, 0.008), Vector3(0, 0.022, 0.075)], [Vector3(0.21, 0.045, 0.008), Vector3(0, 0.022, -0.075)],
				[Vector3(0.008, 0.045, 0.15), Vector3(0.105, 0.022, 0)], [Vector3(0.008, 0.045, 0.15), Vector3(-0.105, 0.022, 0)]]:
			add_child(Forma.caixa(l[0], cor, p + l[1]))
		var r := letreiro("%s\n%s" % [c[i][2], Dados.t("cx_" + str(c[i][0]))], 34)
		r.position = p + Vector3(0, 0.05, -0.115)
		add_child(r)
		_cx.append(p)
	_proximo()


func _proximo() -> void:
	_certa = _rng.randi() % _caixas().size()
	var c: Array = _caixas()[_certa]
	_no = Node3D.new()
	var modelo := str(cfg.get("modelo", "carta_frente"))
	if modelo == "roupa":
		var pal: Array = MiniDobra.PALETA[_rng.randi() % MiniDobra.PALETA.size()]
		var f: float = [0.40, 0.52, 0.66, 0.78][_certa]
		var t := Tecido.peca_aberta("camiseta", Color(str(pal[0])), Color(str(pal[1])))
		t.scale = Vector3(f, 1, f)
		_no.add_child(t)
		if dif() < 0.5:
			var s := letreiro(str(c[2]), 60)
			s.position.y = 0.02
			_no.add_child(s)
	else:
		var m := Forma.ajustar(Forma.peca(modelo, Color.from_hsv(_rng.randf(), 0.45, 0.92), Color("#FFF8EE")), 0.13)
		_no.add_child(m)
		var s := letreiro(str(c[2]), 78 if dif() < 0.5 else 46)
		s.modulate = Color(str(c[1])).lightened(0.25)
		s.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		s.rotation.x = -PI / 2.0
		s.position = Vector3(0, 0.03, 0.0 if dif() < 0.5 else 0.045)
		_no.add_child(s)
	_no.position = centro() + Vector3(0, 0.004, 0.15)
	add_child(_no)
	_relogio = lerpf(5.0, 2.6, dif())
	Efeitos.pulinho(_no)


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_feitos + 1, _total()), _total()]


func progresso() -> float:
	return clampf(_relogio / lerpf(5.0, 2.6, dif()), 0.0, 1.0)


func apertar() -> void:
	_pegou = _no != null and perto(_no.position, 0.11)
	if _pegou:
		Visuais.tocar("pegar", -10.0)


func soltar() -> void:
	if not _pegou or _no == null:
		return
	_pegou = false
	for i in _cx.size():
		if absf(ponta.x - _cx[i].x) < 0.125 and ponta.z < centro().z + 0.02:
			_guardar(i)
			return
	_no.create_tween().tween_property(_no, "position", centro() + Vector3(0, 0.004, 0.15), 0.15)


func _guardar(i: int) -> void:
	var no := _no
	_no = null
	if i == _certa:
		recado("✔", _cx[i] + Vector3(0, 0.09, 0), cor_nota("perfeito"), 46, 0.5)
		Visuais.tocar("encaixe_bom" if _certa < _caixas().size() - 1 else "medalha", -8.0)
	else:
		errou(_cx[i], "of_caixa_errada")
	var tw := no.create_tween()
	tw.tween_property(no, "position", _cx[_certa if i == _certa else i] + Vector3(_rng.randf_range(-0.03, 0.03), 0.01 + 0.002 * _feitos, 0), 0.14)
	tw.parallel().tween_property(no, "scale", Vector3.ONE * 0.75, 0.14)
	_feitos += 1
	if _feitos >= _total():
		fim(nota_de(1.0 - float(erros) / _total() * 2.0), 0.8)
	else:
		_proximo()


func andar(delta: float) -> void:
	if terminou or _no == null:
		return
	if _pegou:
		_no.position = _no.position.lerp(Vector3(ponta.x, centro().y + 0.07, ponta.z), minf(delta * 22.0, 1.0))
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = lerpf(5.0, 2.6, dif())
		errou(centro() + Vector3(0, 0, 0.12), "of_demorou")


func demo() -> Array:
	return demo_arrastar(centro() + Vector3(0, 0, 0.15), _cx[_certa], 0.7)
