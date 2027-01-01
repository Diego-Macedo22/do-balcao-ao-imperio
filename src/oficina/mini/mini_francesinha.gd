class_name MiniFrancesinha
extends MiniOficina
## Francesinha: em cada unha, um traço só, de um lado ao outro, em cima do sorriso pontilhado. Tremeu, a ponta sai torta.
## cfg: pele, cor (da ponta), fundo (o esmalte por baixo), estilo ("classica", "fininha", "meia_lua"), forma, n.

const COMP := 0.150
const PASSO := 0.155

var _bases: Array = []
var _larg: Array = []
var _vez := 0
var _tracando := false
var _x := 0.0  # até onde o traço já foi (-1..1)
var _desvio := 0.0
var _amostras := 0
var _soma := 0.0
var _notas: Array = []
var _trilha: Array = []
var _rastro: MultiMeshInstance3D
var _guia: MultiMeshInstance3D
var _inicio: MeshInstance3D
var _pincel: Node3D
var _tinta: Color
var _ult := Vector3.ZERO


func _n() -> int:
	return int(cfg.get("n", 4)) + int(dif() > 0.6)


func comecar() -> void:
	_tinta = Color(str(cfg.get("cor", "#FFFFFF")))
	for k in _n():
		_larg.append([0.104, 0.112, 0.108, 0.098, 0.090][k])
	_bases = BonecoSalao.dedos(self, centro() + Vector3(0, 0, 0.005), _larg, PASSO, Color(str(cfg.get("pele", "#D9986C"))))
	for k in _n():
		var u := BonecoSalao.unha(_larg[k], COMP, _forma(), Color(str(cfg.get("fundo", "#F3C3B4"))))
		u.position = _bases[k]
		add_child(u)
	_guia = BonecoSalao.monte(BonecoSalao.bola_barata(1.0, 6), 15, 0.2)
	_rastro = BonecoSalao.monte(BonecoSalao.bola_barata(1.0, 8), 90, 0.6)
	add_child(_guia)
	add_child(_rastro)
	_inicio = anel(0.016, 0.005, Color("#FFD23F"), 6)
	add_child(_inicio)
	_pincel = Node3D.new()
	_pincel.add_child(Forma.cilindro(0.0075, 0.12, Color("#33303A"), Vector3(0, 0.095, 0), 0.6))
	_pincel.add_child(Forma.cilindro(0.005, 0.016, BonecoSalao.OURO, Vector3(0, 0.028, 0), 0.8))
	_pincel.add_child(Forma.cilindro(0.0015, 0.022, _tinta, Vector3(0, 0.010, 0), 0.5, 0.005))
	_pincel.rotation = Vector3(0.45, 0, -0.45)
	add_child(_pincel)
	_guiar()


func _forma() -> String:
	return str(cfg.get("forma", "redonda"))


## Distância da cutícula até o sorriso em x (-1..1).
func sorriso(x: float) -> float:
	match str(cfg.get("estilo", "classica")):
		"fininha": return COMP * (0.86 - 0.16 * x * x)
		"meia_lua": return COMP * (0.16 + 0.15 * (1.0 - x * x))
	return COMP * (0.74 - 0.20 * x * x)


func ponto(k: int, x: float) -> Vector3:
	var l: float = _larg[k] / 2.0 * BonecoSalao.beira(_forma(), sorriso(x) / COMP)
	return _bases[k] + Vector3(x * l, 0.016, -sorriso(x))


func plano() -> float:
	return centro().y + 0.040


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_vez + 1, _n()), _n()]


func progresso() -> float:
	return (_vez + (_x + 1.0) / 2.0 * float(_tracando)) / _n()


func _guiar() -> void:
	for i in 15:
		if _vez >= _n():
			BonecoSalao.some(_guia, i)
		else:
			BonecoSalao.por(_guia, i, ponto(_vez, lerpf(-1.0, 1.0, i / 14.0)) + Vector3(0, 0.002, 0), Vector3(0.0026, 0.0015, 0.0026), Color("#7A2A3F"))
	_inicio.visible = _vez < _n()
	if _vez < _n():
		_inicio.position = ponto(_vez, -1.0) + Vector3(0, 0.006, 0)
	for i in 90:
		BonecoSalao.some(_rastro, i)
	_trilha.clear()


func apertar() -> void:
	if terminou or _vez >= _n():
		return
	if perto(ponto(_vez, -1.0), 0.034):
		_tracando = true
		_x = -1.0
		_soma = 0.0
		_amostras = 0
		_ult = ponta
		Visuais.tocar("mergulho", -14.0, 1.3)
	elif perto(ponto(_vez, 0.3), 0.07):
		recado(Dados.t("of_comece_no_anel"), ponto(_vez, 0.0) + Vector3(0, 0.07, 0), cor_nota("torto"), 30)


func soltar() -> void:
	if not _tracando:
		return
	_tracando = false
	if _x > 0.72:
		_fechar()
	else:
		errou(ponta, "of_traco_parou")
		_guiar()


func _fechar() -> void:
	_tracando = false
	var medio := _soma / maxf(_amostras, 1)
	var n := clampf(1.18 - medio / lerpf(0.020, 0.014, dif()), 0.0, 1.0)
	_notas.append(n)
	var k := _vez
	# o que foi pintado é o que aparece: a borda segue o traço da pessoa
	var tr := _trilha.duplicate()
	var l: float = _larg[k] / 2.0
	var borda := func(u: float) -> float:
		if tr.is_empty():
			return sorriso(u)
		var melhor: Vector3 = tr[0]
		for p: Vector3 in tr:
			if absf(p.x - _bases[k].x - u * l) < absf(melhor.x - _bases[k].x - u * l):
				melhor = p
		return clampf(lerpf(sorriso(u), _bases[k].z - melhor.z, 0.8), 0.0, COMP)
	var lua := str(cfg.get("estilo", "classica")) == "meia_lua"
	var t := BonecoSalao.unha(_larg[k] * 1.004, COMP * 1.002, _forma(), _tinta, 0.0058, Callable() if lua else borda, borda if lua else Callable())
	t.position = _bases[k]
	add_child(t)
	var z := BonecoSalao.luz(_larg[k], COMP)
	z.position += _bases[k] + Vector3(0, 0.003, 0)
	add_child(z)
	Visuais.tocar("encaixe_" + nota_de(n), -7.0)
	recado(Dados.t("chef_nota_" + nota_de(n)), _bases[k] + Vector3(0, 0.08, -0.08), cor_nota(nota_de(n)), 32, 0.6)
	_vez += 1
	_guiar()
	if _vez >= _n():
		var s := 0.0
		for x: float in _notas:
			s += x / _n()
		fim(nota_de(s - erros * 0.08 - maxf(tempo - _n() * 7.0, 0.0) * 0.008), 0.9)


func andar(_delta: float) -> void:
	_pincel.visible = not terminou
	_pincel.position = ponta + Vector3(0, 0.0 if apertado else 0.02, 0)
	_inicio.scale = Vector3(1, 0.15, 1) * (1.0 + 0.15 * sin(tempo * 8.0))
	if not _tracando or terminou:
		return
	var l: float = _larg[_vez] / 2.0
	var passos := maxi(int(ponta.distance_to(_ult) / 0.003), 1)  # um puxão só ainda deixa risco inteiro
	for i in passos:
		var p := _ult.lerp(ponta, (i + 1.0) / passos)
		var u: float = (p.x - _bases[_vez].x) / l
		if u <= _x:
			continue
		_x = u
		if u > -1.0 and u < 1.0:
			_desvio = absf((_bases[_vez].z - p.z) - sorriso(u))
			_soma += _desvio
			_amostras += 1
			_trilha.append(p)
			if _trilha.size() <= 90:
				BonecoSalao.por(_rastro, _trilha.size() - 1, Vector3(p.x, _bases[_vez].y + 0.014, p.z), Vector3(0.0042, 0.002, 0.0042), _tinta)
	_ult = ponta
	if _desvio > 0.045:
		_tracando = false
		errou(ponta, "of_escapou")
		_x = -1.0
		_guiar()
	elif _x >= 0.96:
		_fechar()


func demo() -> Array:
	return demo_passar(range(9).map(func(i): return ponto(0, lerpf(-1.0, 1.0, i / 8.0))), 1.5)


func jogada() -> Array:
	if _vez >= _n():
		return ["esperar"]
	return ["passar", range(13).map(func(i): return ponto(_vez, lerpf(-1.0, 1.06, i / 12.0)))]
