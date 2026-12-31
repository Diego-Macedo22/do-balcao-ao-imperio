class_name MiniCorte
extends MiniOficina
## Aparar o cabelo na linha: a tesoura corta cada mecha na altura em que passa por ela. Passou abaixo da linha, dá pra aparar de
## novo; acima, ficou curto e não volta. cfg: linha ("reta", "curva", "bico", "diagonal"), cabelo (cor), mechas.

const LARGO := 0.38  # do primeiro ao último fio
const NASCE := -0.055  # z em que as mechas começam (a cabeça cobre o resto)
const COMPRIDO := 0.245  # z da ponta antes do corte, mais ou menos

var _mechas: Array = []  # {x, z (ponta), alvo, pronta}
var _fios: MultiMeshInstance3D
var _pontas: MultiMeshInstance3D
var _tes: Node3D
var _lam: Array = []
var _ant := Vector3.INF
var _som := 0.0
var _cor: Color


func _n() -> int:
	return int(cfg.get("mechas", 11)) + roundi(dif() * 4.0)


func _folga() -> float:
	return lerpf(0.016, 0.010, dif())


## A altura pedida em cada ponto da largura.
func linha(x: float) -> float:
	var u := x / (LARGO / 2.0)
	match str(cfg.get("linha", "reta")):
		"curva": return 0.175 - 0.055 * u * u
		"bico": return 0.180 - 0.070 * absf(u)
		"diagonal": return 0.145 + 0.045 * u
	return 0.140


func comecar() -> void:
	_cor = BonecoSalao.cor_cabelo(cfg)
	var c := BonecoSalao.capa()
	c.position = centro() + Vector3(0, 0, -0.06)
	add_child(c)
	var n := _n()
	_fios = BonecoSalao.monte(BoxMesh.new(), n, 0.5)
	_pontas = BonecoSalao.monte(BonecoSalao.bola_barata(), n, 0.5)
	add_child(_fios)
	add_child(_pontas)
	for i in n:
		var x := lerpf(-LARGO / 2.0, LARGO / 2.0, i / float(n - 1))
		_mechas.append({"x": x, "z": COMPRIDO + _rng.randf_range(-0.012, 0.022), "alvo": linha(x), "pronta": false, "tom": _rng.randf_range(-0.07, 0.07)})
		_desenhar(i)
	# o cabelo por cima da cabeça e o rosto na frente dele
	var topo := centro() + Vector3(0, 0.012, -0.115)
	add_child(BonecoSalao.bolota(Vector3(0.205, 0.022, 0.125), _cor, topo + Vector3(0, -0.006, 0.0), 0.45))
	var r := BonecoSalao.rosto(BonecoSalao.pele(int(cfg.get("semente", _rng.randi() % 4))))
	r.position = topo + Vector3(0, 0.006, 0.030)
	add_child(r)
	add_child(BonecoSalao.bolota(Vector3(0.118, 0.034, 0.066), _cor.lightened(0.05), topo + Vector3(0, 0.010, -0.060), 0.5))  # franja
	for k in 25:  # a linha pedida
		var x := lerpf(-LARGO / 2.0 - 0.03, LARGO / 2.0 + 0.03, k / 24.0)
		var m := marca(BoxMesh.new(), Color("#FFD23F", 0.95), 6)
		(m.mesh as BoxMesh).size = Vector3(0.011, 0.0008, 0.005)
		m.position = centro() + Vector3(x, 0.030, linha(clampf(x, -LARGO / 2.0, LARGO / 2.0)))
		add_child(m)
	_tesoura()


func _tesoura() -> void:
	_tes = Node3D.new()
	for s in [-1.0, 1.0]:
		var l := Node3D.new()
		l.add_child(Forma.caixa(Vector3(0.105, 0.005, 0.011), Color("#D5DBE0"), Vector3(0.045, 0.004 * s, 0), 0.85))
		var a := TorusMesh.new()
		a.inner_radius = 0.012
		a.outer_radius = 0.020
		a.rings = 16
		a.ring_segments = 8
		a.material = Forma.material(BonecoSalao.VINHO, 0.4)
		var mi := MeshInstance3D.new()
		mi.mesh = a
		mi.position = Vector3(-0.045, 0.004 * s, s * 0.017)
		l.add_child(mi)
		l.add_child(Forma.caixa(Vector3(0.045, 0.005, 0.008), BonecoSalao.VINHO, Vector3(-0.020, 0.004 * s, s * 0.007), 0.4))
		_tes.add_child(l)
		_lam.append(l)
	_tes.add_child(Forma.cilindro(0.005, 0.014, BonecoSalao.OURO, Vector3.ZERO, 0.7))
	add_child(_tes)


func _desenhar(i: int) -> void:
	var m: Dictionary = _mechas[i]
	var larg := LARGO / _n() * 1.16
	var cor := _cor.lightened(m["tom"]) if m["tom"] > 0.0 else _cor.darkened(-m["tom"])
	var comp: float = m["z"] - NASCE
	# sai apertado da cabeça e abre até embaixo: um leque, não um tapete
	var cima := Vector2(float(m["x"]) * 0.74, NASCE)
	var ponta_m := Vector2(lerpf(float(m["x"]) * 0.74, m["x"], minf(comp / 0.20, 1.0)), m["z"])
	var giro := atan2(ponta_m.x - cima.x, comp)
	BonecoSalao.por(_fios, i, centro() + Vector3((cima.x + ponta_m.x) / 2.0, 0.010 + 0.0006 * (i % 3), NASCE + comp / 2.0), Vector3(larg, 0.018, comp), cor, giro)
	BonecoSalao.por(_pontas, i, centro() + Vector3(ponta_m.x, 0.010 + 0.0006 * (i % 3), m["z"]), Vector3(larg * 0.5, 0.009, larg * 0.62), cor, giro)


func plano() -> float:
	return centro().y + 0.026


func progresso() -> float:
	return _mechas.filter(func(m): return m["pronta"]).size() / float(maxi(_mechas.size(), 1))


func andar(delta: float) -> void:
	_som -= delta
	_tes.visible = not terminou
	_tes.position = ponta + Vector3(-0.045, 0.012, 0)
	var abre := 0.10 + 0.22 * absf(sin(tempo * 14.0)) if apertado else 0.30
	_lam[0].rotation.y = abre
	_lam[1].rotation.y = -abre
	if terminou:
		return
	if apertado:
		var de := _ant if _ant.is_finite() else ponta
		for i in _mechas.size():
			var m: Dictionary = _mechas[i]
			var x: float = centro().x + m["x"]
			var meia := LARGO / _mechas.size() * 0.5
			if (de.x < x - meia and ponta.x < x - meia) or (de.x > x + meia and ponta.x > x + meia):
				continue
			var f := 1.0 if absf(ponta.x - de.x) < 0.0001 else clampf((x - de.x) / (ponta.x - de.x), 0.0, 1.0)
			_cortar(i, lerpf(de.z, ponta.z, f) - centro().z)
		_ant = ponta
	else:
		_ant = Vector3.INF
	if _mechas.all(func(m): return m["pronta"]):
		_acabou()


func _cortar(i: int, z: float) -> void:
	var m: Dictionary = _mechas[i]
	if z >= m["z"] - 0.004 or z < NASCE + 0.07:
		return
	if m["pronta"] and z > m["alvo"] - _folga():
		return  # já está na linha: a tesoura só passa
	var cai: float = m["z"] - z
	m["z"] = z
	_desenhar(i)
	if _som <= 0.0:
		_som = 0.09
		Visuais.tocar("carretilha_corte", -10.0, 1.5)
	var t := Forma.caixa(Vector3(LARGO / _mechas.size(), 0.010, minf(cai, 0.12)), _cor, centro() + Vector3(m["x"], 0.016, z + cai / 2.0), 0.4)
	add_child(t)
	var tw := t.create_tween().set_parallel(true)
	tw.tween_property(t, "position", t.position + Vector3(_rng.randf_range(-0.04, 0.04), -0.004, 0.16), 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(t, "rotation:y", _rng.randf_range(-1.5, 1.5), 0.45)
	tw.tween_property(t, "scale", Vector3.ONE * 0.2, 0.45)
	tw.chain().tween_callback(t.queue_free)
	if z < m["alvo"] - _folga() * 1.6:
		m["pronta"] = true
		errou(centro() + Vector3(m["x"], 0.02, z), "of_curto")
	elif z <= m["alvo"] + _folga():
		m["pronta"] = true


func _acabou() -> void:
	var s := 0.0
	for m: Dictionary in _mechas:
		s += clampf(1.0 - maxf(absf(m["z"] - m["alvo"]) - _folga() * 0.5, 0.0) / 0.035, 0.0, 1.0)
	Efeitos.pulinho(get_node("Rosto"))
	Visuais.tocar("limpou", -6.0)
	recado("✨", centro() + Vector3(0, 0.10, 0.02), Color("#FFF3B0"), 60)
	fim(nota_de(s / _mechas.size() - maxf(tempo - 25.0, 0.0) * 0.01), 0.9)


func demo() -> Array:
	return demo_passar(range(7).map(func(k):
		var x := lerpf(-LARGO / 2.0 - 0.03, LARGO / 2.0 + 0.03, k / 6.0)
		return centro() + Vector3(x, 0, linha(clampf(x, -LARGO / 2.0, LARGO / 2.0)))), 1.8)


## O próximo gesto certo (robô dos testes; o formato está em MiniOficina.jogada).
func jogada() -> Array:
	return ["passar", range(9).map(func(k):
		var x := lerpf(-LARGO / 2.0 - 0.03, LARGO / 2.0 + 0.03, k / 8.0)
		return centro() + Vector3(x, 0, linha(clampf(x, -LARGO / 2.0, LARGO / 2.0))))]
