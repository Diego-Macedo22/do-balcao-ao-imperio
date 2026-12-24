class_name MiniTemperar
extends MiniJogo
## Temperar por igual: sacode o saleiro (ou o cheiro-verde) por cima, cobrindo tudo sem carregar num ponto só.
## Serve pro peixe (sal) e pro fim da sopa (cheiro-verde).

const CHEIO := 1.0
const DEMAIS := 2.4

var verde := false  # cheiro-verde na sopa; senão, sal no peixe
var _pontos: Array = []  # [{p: Vector3, q: quanto caiu, no}]
var _mao: Node3D
var _antes := Vector3.INF
var _som := 0.0
var _graos: Array = []
var _chao: Node3D
var _alvo: Vector3


func plano() -> float:
	return 0.86


func largura() -> float:
	return 0.42


func vista() -> Array:
	return [_centro() + Vector3(0, 0.5, 0.26), _centro() + Vector3(0, 0.02, 0.0), 40.0]


func _centro() -> Vector3:
	return EstacaoChef.PRATO + (Vector3(0, float(cfg.get("y", 0.06)), 0) if verde else Vector3(0, 0.02, 0))


func titulo() -> String:
	return Dados.t("chef_verde" if verde else "chef_sal")


func dica() -> String:
	return Dados.t("chef_temperar_dica_teclas" if por_tecla else "chef_temperar_dica")


func progresso() -> float:
	return float(_pontos.filter(func(p): return p["q"] >= CHEIO).size()) / maxf(_pontos.size(), 1.0)


func texto_confirmar() -> String:
	return Dados.t("chef_sem_verde") if verde and movel.montagem.count("cheiro_verde") == 0 else Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and (verde or progresso() >= 0.3)


func limites() -> Rect2:
	var c := _centro()
	return Rect2(c.x - 0.17, c.z - 0.12, 0.34, 0.24)


func comecar() -> void:
	_alvo = _centro()
	if verde:
		var v := PratosChef.visual(movel.como_lanche())
		v.scale = Vector3.ONE / PratosChef.ESCALA
		v.position = EstacaoChef.PRATO
		add_child(v)
		for r in [[0.0, 1], [0.045, 5]]:
			for k in r[1]:
				var a: float = k * TAU / r[1]
				_por_ponto(Vector3(cos(a) * r[0], 0.0, sin(a) * r[0]))
	else:
		var tab := Visuais.modelo("produto", "prato_raso", "lanchonete", Vector3(0.3, 0.025, 0.3), {"cor": Color("#F4F1EA")})
		tab.position = EstacaoChef.PRATO
		add_child(tab)
		var v := PratosChef.modelo("tilapia", "cru")
		v.position = EstacaoChef.PRATO + Vector3(0, 0.012, 0)
		add_child(v)
		for x in [-0.08, -0.04, 0.0, 0.04]:
			for z in [-0.02, 0.02]:
				_por_ponto(Vector3(x, 0.034, z))
	_mao = Node3D.new()
	var v: Node3D
	if verde:
		v = PratosChef.modelo("cheiro_verde")
	else:
		v = Visuais.modelo("loja", "saleiro", "lanchonete", Vector3(0.046, 0.09, 0.042), {"cor": Color("#E8EDF0")})
		v.position = Vector3(0.05, 0.075, -0.055)  # tombado pra trás: não tapa o que está salgando
		v.rotation = Vector3(PI - 0.75, 0.6, 0)
	_mao.add_child(v)
	add_child(_mao)
	_chao = Node3D.new()
	add_child(_chao)


func _por_ponto(p: Vector3) -> void:
	var a := anel(0.013, 0.0035, Color(1, 1, 1, 0.75), 4)
	a.position = _alvo + p
	add_child(a)
	_pontos.append({"p": p, "q": 0.0, "no": a})


func andar(delta: float) -> void:
	if terminou:
		return
	var anda := 0.0 if _antes == Vector3.INF else ponta.distance_to(_antes)
	_antes = ponta
	var tremor := sin(Time.get_ticks_msec() / 28.0) * 0.006 if apertado else 0.0
	_mao.position = _mao.position.lerp(ponta + Vector3(0, 0.045 + tremor, 0), 1.0 - exp(-26.0 * delta))
	if not apertado:
		return
	# cai mais quando a mão sacode; parado cai pouco (e sempre no mesmo lugar)
	var quanto := delta * 1.3 + minf(anda, 0.06) * 26.0
	var q := Vector2(ponta.x - _alvo.x, ponta.z - _alvo.z)
	for p in _pontos:
		var d := q.distance_to(Vector2(p["p"].x, p["p"].z))
		if d < 0.032:
			var era: float = p["q"]
			p["q"] = era + quanto * (1.0 - d / 0.045)
			if era < CHEIO and p["q"] >= CHEIO:
				pintar(p["no"], Mira.COR_PERFEITO)
				Visuais.tocar("encaixe_bom", -18.0)
			elif era < DEMAIS and p["q"] >= DEMAIS:
				pintar(p["no"], Mira.COR_LONGE)
				recado(Dados.t("chef_demais"), _alvo + p["p"] + Vector3(0, 0.04, 0), Mira.COR_LONGE.lightened(0.3), 26)
	if q.length() < 0.16 and _graos.size() < 160:
		for i in 2:
			_graos.append(Vector3(ponta.x + randf_range(-0.016, 0.016), _alvo.y + (0.002 if verde else 0.036), ponta.z + randf_range(-0.016, 0.016)))
		if Engine.get_process_frames() % 3 == 0:
			for f in _chao.get_children():
				f.queue_free()
			_chao.add_child(PratosChef.pitadas(_graos, Color("#5E9A3A") if verde else Color("#FFFFFF"), 0.006 if verde else 0.0035))
	if verde and movel.montagem.count("cheiro_verde") == 0:
		if not movel.por("cheiro_verde"):
			recado(Dados.t("chef_acabou"), _alvo + Vector3(0, 0.08, 0), Mira.COR_LONGE.lightened(0.3), 30)
			apertado = false
			return
	_som -= delta
	if _som <= 0.0:
		_som = 0.16
		Visuais.tocar("sal_polvilha", -8.0)
	if progresso() >= 1.0:
		confirmar()


func confirmar() -> void:
	if verde and not cfg.is_empty():
		movel.preparo["arte"]["graos"] = {"verde": _graos.map(func(g): return g - EstacaoChef.PRATO)}
	if verde and movel.montagem.count("cheiro_verde") == 0:
		terminou = true
		acabou.emit("")  # sem cheiro-verde: o pedido pode ser assim
		return
	var carregou := _pontos.filter(func(p): return p["q"] >= DEMAIS).size()
	var n := nota_de(progresso() - 0.12 * carregou)
	recado(Dados.t("chef_nota_" + n), _alvo + Vector3(0, 0.1, 0), cor_nota(n), 44)
	for p in _pontos:
		p["no"].visible = false
	fim(n)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_passar(range(9).map(func(k): return _alvo + Vector3(-0.06 + 0.015 * k, 0, 0.025 if k % 2 == 0 else -0.025)))
