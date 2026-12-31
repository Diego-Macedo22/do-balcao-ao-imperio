class_name MiniLavar
extends MiniOficina
## Lavar o cabelo: esfrega até espumar tudo, depois enxágua com o chuveirinho. Espuma ou água no rosto arde e tira nota.
## cfg: cabelo (cor), n (pontos a espumar), creme (true = hidratação: o segundo tempo é tirar o creme).

const POR_PONTO := 4  # bolhas em cada ponto

var _pontos: Array = []  # {p, v (espuma 0..1)}
var _enxague := false
var _bolhas: MultiMeshInstance3D
var _gotas: MultiMeshInstance3D
var _mao: Node3D
var _chuveiro: Node3D
var _ant := Vector3.ZERO
var _som := 0.0
var _arde := 0.0
var _cabelo: MeshInstance3D


func comecar() -> void:
	var c := centro()
	# a cuba, a água e a cabeça apoiada nela
	add_child(BonecoSalao.bolota(Vector3(0.34, 0.016, 0.235), Color("#FFFFFF"), c + Vector3(0, -0.010, -0.045), 0.6))
	add_child(BonecoSalao.bolota(Vector3(0.305, 0.014, 0.205), Color("#8FD3DE"), c + Vector3(0, -0.004, -0.045), 0.7))
	var cor := BonecoSalao.cor_cabelo(cfg)
	_cabelo = BonecoSalao.bolota(Vector3(0.205, 0.034, 0.150), cor, c + Vector3(0, 0.0, -0.060), 0.5)
	add_child(_cabelo)
	for k in 6:  # pontas espalhadas na água
		var a := lerpf(-2.7, -0.45, k / 5.0)
		add_child(BonecoSalao.bolota(Vector3(0.040, 0.016, 0.070), cor.darkened(0.08), c + Vector3(cos(a) * 0.185, -0.002, -0.06 + sin(a) * 0.125), 0.5))
		(get_child(-1) as Node3D).rotation.y = -a - PI / 2.0
	var capa := BonecoSalao.capa(BonecoSalao.MENTA.darkened(0.15))
	capa.position = c + Vector3(0, 0, 0.085)
	add_child(capa)
	var r := BonecoSalao.rosto(BonecoSalao.pele(int(cfg.get("semente", _rng.randi() % 4))))
	r.position = c + Vector3(0, 0.020, 0.100)
	r.scale = Vector3(0.92, 1, 0.92)
	add_child(r)
	var n := int(cfg.get("n", 11)) + roundi(dif() * 4.0)
	for k in n:
		var a := k * 2.4 + 0.7
		var q := sqrt((k + 0.5) / n) * 0.86
		_pontos.append({"p": c + Vector3(cos(a) * q * 0.185, 0.036 - 0.012 * q, -0.075 + sin(a) * q * 0.110), "v": 0.0})
	_bolhas = BonecoSalao.monte(BonecoSalao.bola_barata(), n * POR_PONTO, 0.6)
	add_child(_bolhas)
	_gotas = BonecoSalao.monte(BonecoSalao.bola_barata(1.0, 6), 14, 0.8)
	add_child(_gotas)
	_mao = Node3D.new()  # duas mãos de luva
	for s in [-1.0, 1.0]:
		_mao.add_child(BonecoSalao.bolota(Vector3(0.028, 0.014, 0.034), BonecoSalao.PESSEGO, Vector3(s * 0.036, 0.012, 0.012), 0.3))
		for k in 3:
			_mao.add_child(BonecoSalao.bolota(Vector3(0.008, 0.009, 0.020), BonecoSalao.PESSEGO, Vector3(s * 0.036 + (k - 1) * 0.017, 0.010, -0.026), 0.3))
	add_child(_mao)
	_chuveiro = Node3D.new()
	_chuveiro.add_child(Forma.cilindro(0.036, 0.020, Color("#D5DBE0"), Vector3(0, 0.060, 0), 0.8, 0.026))
	_chuveiro.add_child(Forma.caixa(Vector3(0.016, 0.016, 0.110), BonecoSalao.OURO, Vector3(0, 0.074, 0.062), 0.6))
	_chuveiro.visible = false
	add_child(_chuveiro)
	for k in n:
		_mostrar(k)


func titulo() -> String:
	return Dados.t("mini_of_lavar_enxague") if _enxague else texto()


func dica() -> String:
	return Dados.t("mini_of_lavar_enxague_dica") if _enxague else texto_dica()


func plano() -> float:
	return centro().y + 0.03


func _mostrar(k: int) -> void:
	var q: Dictionary = _pontos[k]
	for j in POR_PONTO:
		var i := k * POR_PONTO + j
		var v := clampf(float(q["v"]) * POR_PONTO - j * 0.6, 0.0, 1.0)
		if v <= 0.02:
			BonecoSalao.some(_bolhas, i)
			continue
		var a := j * 2.1 + k
		var r := (0.017 + 0.005 * ((k + j) % 3)) * v
		BonecoSalao.por(_bolhas, i, q["p"] + Vector3(cos(a) * 0.020, 0.004 + r * 0.5, sin(a) * 0.018), Vector3(r, r * 0.8, r),
			(Color("#FFF1DC") if cfg.get("creme", false) else Color("#FFFFFF")).lerp(Color("#DDF3F6"), 0.25 * (j % 2)))


func progresso() -> float:
	var s := 0.0
	for q: Dictionary in _pontos:
		s += float(q["v"])
	s /= maxf(_pontos.size(), 1.0)
	return s * 0.5 if not _enxague else 1.0 - s * 0.5


func no_rosto(p: Vector3) -> bool:
	return Vector2((p.x - centro().x) / 0.085, (p.z - centro().z - 0.108) / 0.080).length() < 1.0


func andar(delta: float) -> void:
	_mao.visible = not _enxague and not terminou
	_chuveiro.visible = _enxague and not terminou
	var ativo := apertado and not terminou
	_mao.position = ponta + Vector3(0, 0.008 if ativo else 0.035, 0)
	if ativo and not _enxague:
		_mao.rotation.y = 0.18 * sin(tempo * 13.0)
	_chuveiro.position = ponta
	var d := minf(Vector2(ponta.x - _ant.x, ponta.z - _ant.z).length(), 0.08)
	_ant = ponta
	_chover(ativo and _enxague)
	_arde -= delta
	if not ativo:
		return
	_som -= delta
	if _som <= 0.0 and (_enxague or d > 0.002):
		_som = 0.35 if _enxague else 0.17
		Visuais.tocar("ingrediente_agua" if _enxague else "esfregar", -10.0, 1.1)
	if no_rosto(ponta):
		if _arde <= 0.0:
			_arde = 1.2
			errou(centro() + Vector3(0, 0.03, 0.10), "of_no_olho")
		return
	for k in _pontos.size():
		var q: Dictionary = _pontos[k]
		var dist := Vector2(q["p"].x - ponta.x, q["p"].z - ponta.z).length()
		if _enxague:
			if q["v"] > 0.0 and dist < 0.062:
				q["v"] = maxf(float(q["v"]) - delta * lerpf(3.4, 2.4, dif()), 0.0)
				_mostrar(k)
		elif q["v"] < 1.0 and dist < 0.070:
			q["v"] = minf(float(q["v"]) + d * lerpf(8.0, 6.0, dif()), 1.0)
			_mostrar(k)
	if not _enxague and _pontos.all(func(x): return x["v"] >= 0.97):
		_enxague = true
		Visuais.tocar("agua_pia", -6.0)
		recado(Dados.t("of_enxague"), centro() + Vector3(0, 0.12, -0.06), cor_nota("bom"), 40)
	elif _enxague and _pontos.all(func(x): return x["v"] <= 0.0):
		Visuais.tocar("limpou", -6.0)
		(_cabelo.mesh as PrimitiveMesh).material = Forma.material(BonecoSalao.cor_cabelo(cfg).lightened(0.10), 0.85)
		recado("✨", centro() + Vector3(0, 0.10, -0.06), Color("#FFF3B0"), 60)
		fim(nota_por(14.0 + _pontos.size() * 1.1), 0.9)


## A chuvinha saindo do chuveirinho.
func _chover(sim: bool) -> void:
	for i in _gotas.multimesh.instance_count:
		if not sim:
			BonecoSalao.some(_gotas, i)
			continue
		var f := fposmod(tempo * 3.2 + i * 0.37, 1.0)
		var a := i * 2.4
		BonecoSalao.por(_gotas, i, ponta + Vector3(cos(a) * 0.024 * (1.0 + f), 0.050 - f * 0.045, sin(a) * 0.024 * (1.0 + f)), Vector3(0.003, 0.009, 0.003), Color("#BFE9F2"))


func demo() -> Array:
	var c := centro() + Vector3(0, 0, -0.08)
	return demo_passar([c + Vector3(-0.10, 0, 0), c + Vector3(0.10, 0, -0.03), c + Vector3(-0.08, 0, 0.04), c + Vector3(0.10, 0, 0.03)], 1.8)


## O próximo gesto certo (robô dos testes; o formato está em MiniOficina.jogada).
func jogada() -> Array:
	for q: Dictionary in _pontos:
		var p: Vector3 = q["p"]
		if not _enxague and q["v"] < 0.97:
			return ["passar", [p + Vector3(-0.03, 0, -0.01), p + Vector3(0.03, 0, -0.01), p + Vector3(-0.03, 0, -0.02), p + Vector3(0.03, 0, -0.02)]]
		if _enxague and q["v"] > 0.0:
			var alvo := p + Vector3(0, 0, -0.02)
			return ["segurar", alvo, func(): return q["v"] <= 0.0 or terminou]
	return ["esperar"]
