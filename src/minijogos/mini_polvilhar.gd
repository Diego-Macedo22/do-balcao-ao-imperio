class_name MiniPolvilhar
extends MiniMundo
## Polvilhar (açúcar, cacau, gergelim) e ralar queijo: cobrir por igual. Ralar só cai com a mão indo e vindo.

const CHEIO := 1.0
const DEMAIS := 3.2

var _pontos: Array = []
var _mao: Node3D
var _antes := Vector3.INF
var _graos: Array = []
var _chao: MultiMeshInstance3D
var _som := 0.0


func _ralar() -> bool:
	return passo == "ralar"


func _y() -> float:
	return float(cfg.get("y", 0.066))


func _raio() -> float:
	return float(cfg.get("raio", 0.052))


func plano() -> float:
	return centro().y + _y() + 0.02


func largura() -> float:
	return 0.36


func vista() -> Array:
	return [centro() + Vector3(0, _y() + 0.42, 0.26), centro() + Vector3(0, _y(), 0.0), 40.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - _raio() - 0.03, c.z - _raio() - 0.03, (_raio() + 0.03) * 2, (_raio() + 0.03) * 2)


func progresso() -> float:
	return float(_pontos.filter(func(p): return p["q"] >= CHEIO).size()) / maxf(_pontos.size(), 1.0)


func _posto() -> bool:
	return movel.montagem.has(str(cfg["ing"]))


func texto_confirmar() -> String:
	return Dados.t("mini_sem", {"ing": Dados.nome_ingrediente(str(cfg["ing"])).to_lower()}) if cfg.get("opcional", 0) and not _posto() else Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and (progresso() >= 0.3 or (cfg.get("opcional", 0) and not _posto()))


func acima_do_dedo() -> float:
	return 40.0


var _relevo: Relevo


func comecar() -> void:
	_relevo = Relevo.de(cena().get_children())
	for anelzinho in [[0.0, 1], [0.5, 6], [0.95, 9]]:
		for k in anelzinho[1]:
			var a: float = k * TAU / anelzinho[1] + anelzinho[0]
			var p := Vector3(cos(a), 0, sin(a)) * _raio() * float(anelzinho[0])
			var m := anel(0.0085, 0.0026, Color(1, 1, 1, 0.75), 4)
			m.position = centro() + p + Vector3(0, maxf(_y(), _relevo.molho(p.x, p.z)) + 0.002, 0)
			add_child(m)
			_pontos.append({"p": p, "q": 0.0, "no": m})
	_mao = Node3D.new()
	var v := PratosMundo.peca(str(cfg["modelo"]))
	if _ralar():
		var r := PratosMundo.peca("loja:ralador")
		r.rotation = Vector3(0.5, 0, 0)
		r.position = Vector3(0, 0.03, -0.02)
		_mao.add_child(r)
		v.position = Vector3(0, 0.075, 0.0)
	elif not str(cfg["modelo"]).begins_with("loja:"):  # potinho virado
		v.position = Vector3(0.03, 0.10, -0.05)
		v.rotation = Vector3(PI - 0.8, 0.5, 0)
	else:
		v.position = Vector3(0, 0.05, -0.02)  # peneira um pouco atrás e no alto: dá pra ver onde cai
		v.scale = Vector3.ONE * 0.68
	_queijo = v
	_mao.add_child(v)
	add_child(_mao)


var _queijo: Node3D


func andar(delta: float) -> void:
	if terminou:
		_mao.visible = false
		return
	var anda := 0.0 if _antes == Vector3.INF else ponta.distance_to(_antes)
	_antes = ponta
	var treme := sin(Time.get_ticks_msec() / 28.0) * 0.005 if apertado and not _ralar() else 0.0
	_mao.position = _mao.position.lerp(ponta + Vector3(treme, 0.03, 0), 1.0 - exp(-26.0 * delta))
	if _ralar() and apertado:
		_queijo.position.z = sin(Time.get_ticks_msec() / 70.0) * 0.02 * clampf(anda * 200.0, 0.0, 1.0)
	if not apertado:
		return
	if not gastar(str(cfg["ing"])):
		apertado = false
		return
	var quanto := minf(anda, 0.06) * 30.0 + (0.0 if _ralar() else delta * 1.4)
	if por_tecla and _ralar():
		quanto += delta * 1.2  # no teclado a mão rala sozinha
	if quanto <= 0.0:
		return
	var c := centro()
	var q := Vector2(ponta.x - c.x, ponta.z - c.z)
	for p in _pontos:
		var d := q.distance_to(Vector2(p["p"].x, p["p"].z))
		if d >= 0.026:
			continue
		var era: float = p["q"]
		p["q"] = era + quanto * (1.0 - d / 0.036)
		if era < CHEIO and p["q"] >= CHEIO:
			pintar(p["no"], Mira.COR_PERFEITO)
			Visuais.tocar("encaixe_bom", -20.0)
		elif era < DEMAIS and p["q"] >= DEMAIS:
			pintar(p["no"], Mira.COR_LONGE)
			recado(Dados.t("chef_demais"), c + p["p"] + Vector3(0, _y() + 0.04, 0), Mira.COR_LONGE.lightened(0.3), 26)
	if q.length() < _raio() + 0.012 and _graos.size() < 200:
		for i in 3:
			var g := q + Vector2(randf_range(-0.013, 0.013), randf_range(-0.013, 0.013))
			if g.length() < _raio():
				_graos.append(Vector3(g.x, _relevo.em(g.x, g.y) + randf() * 0.0019, g.y))
		if Engine.get_process_frames() % 3 == 0:
			_mostrar_graos()
	_som -= delta
	if _som <= 0.0:
		_som = 0.18
		Visuais.tocar("rala_queijo" if _ralar() else "sal_polvilha", -8.0)
	if progresso() >= 1.0:
		confirmar()


func _mostrar_graos() -> void:
	if _chao != null:
		_chao.queue_free()
	_chao = PratosChef.pitadas(_graos, Color(str(cfg["cor"])), float(cfg.get("grao", 0.006)))
	_chao.position = centro()
	add_child(_chao)


func confirmar() -> void:
	if terminou:
		return
	if not _posto():
		terminou = true
		acabou.emit("")  # o pedido pode ser sem
		return
	if not arte().has("graos"):
		arte()["graos"] = {}
	arte()["graos"][passo] = _graos.duplicate()
	for p in _pontos:
		p["no"].visible = false
	nota_final(nota_de(progresso() - 0.08 * _pontos.filter(func(p): return p["q"] >= DEMAIS).size()))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_passar(range(13).map(func(k): return centro() + Vector3(0.012 if k % 2 == 0 else -0.012, 0, 0) + Vector3(-0.6 + 0.1 * k, 0, 0) * _raio() + Vector3(0, _y(), 0)), 2.0)
