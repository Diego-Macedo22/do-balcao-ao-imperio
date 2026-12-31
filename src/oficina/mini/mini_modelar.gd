class_name MiniModelar
extends MiniOficina
## Escovar com o secador: desce por cada mecha da raiz à ponta no passo certo. Correu, ela volta a arrepiar; parou, esquenta
## demais. A barra é o calor da mecha. cfg: jeito ("liso", "cachos", "ondas"), cabelo (cor), mechas.

const GOMOS := 12  # pedaços de cada mecha
const IDEAL := 0.17  # m/s de quem escova direito

var _m: Array = []  # {x0, x1, i, notas}
var _vez := 0
var _calor := 0.0
var _pegou := false
var _fios: MultiMeshInstance3D
var _cor: Color
var _esc: Node3D
var _anel: MeshInstance3D
var _ant := Vector3.ZERO
var _vel := 0.0
var _som := 0.0
var _queimou := 0.0
var _vapor: MultiMeshInstance3D


func _n() -> int:
	return int(cfg.get("mechas", 5)) + roundi(dif() * 2.0)


func comecar() -> void:
	_cor = BonecoSalao.cor_cabelo(cfg)
	var c := centro()
	var capa := BonecoSalao.capa()
	capa.position = c + Vector3(0, 0, -0.07)
	add_child(capa)
	var n := _n()
	_fios = BonecoSalao.monte(BonecoSalao.bola_barata(), n * GOMOS, 0.55)
	add_child(_fios)
	for k in n:
		var u := lerpf(-1.0, 1.0, k / float(n - 1))
		_m.append({"x0": u * 0.120, "x1": u * 0.225, "i": 0, "notas": [], "tom": _rng.randf_range(-0.06, 0.06)})
		for g in GOMOS:
			_gomo(k, g)
	var topo := c + Vector3(0, 0.012, -0.150)
	add_child(BonecoSalao.bolota(Vector3(0.150, 0.026, 0.105), _cor, topo, 0.5))
	var r := BonecoSalao.rosto(BonecoSalao.pele(int(cfg.get("semente", _rng.randi() % 4))))
	r.position = topo + Vector3(0, 0.006, 0.020)
	r.scale = Vector3(0.80, 1, 0.80)
	add_child(r)
	add_child(BonecoSalao.bolota(Vector3(0.098, 0.034, 0.050), _cor.lightened(0.05), topo + Vector3(0, 0.010, -0.058), 0.5))
	_anel = anel(0.026, 0.006, Color("#FFD23F"), 6)
	add_child(_anel)
	_esc = Node3D.new()  # a escova redonda e o secador soprando nela
	_esc.add_child(Forma.cilindro(0.017, 0.085, BonecoSalao.VINHO, Vector3(0, 0.018, 0), 0.4))
	(_esc.get_child(0) as Node3D).rotation.z = PI / 2.0
	_esc.add_child(Forma.caixa(Vector3(0.060, 0.012, 0.012), BonecoSalao.OURO, Vector3(0.072, 0.018, 0), 0.5))
	var s := Forma.cilindro(0.026, 0.100, Color("#4A3A3F"), Vector3(-0.095, 0.075, 0.045), 0.5, 0.019)
	s.rotation = Vector3(0.0, -0.5, -1.0)
	_esc.add_child(s)
	_esc.add_child(Forma.caixa(Vector3(0.020, 0.018, 0.070), Color("#4A3A3F"), Vector3(-0.125, 0.085, 0.095), 0.5))
	add_child(_esc)
	_vapor = BonecoSalao.monte(BonecoSalao.bola_barata(1.0, 6), 5, 0.2)
	add_child(_vapor)


## Onde passa a mecha `k` no ponto `f` (0 raiz, 1 ponta).
func ponto(k: int, f: float) -> Vector3:
	var m: Dictionary = _m[k]
	return centro() + Vector3(lerpf(m["x0"], m["x1"], sqrt(f)), 0.012, lerpf(-0.070, 0.225, f))


func _gomo(k: int, g: int) -> void:
	var m: Dictionary = _m[k]
	var f := (g + 0.5) / GOMOS
	var p := ponto(k, f)
	var grosso := lerpf(0.240, 0.450, sqrt(f)) / (_n() - 1.0) * 0.46 * lerpf(1.0, 0.86, f)
	var cor := _cor.lightened(m["tom"]) if m["tom"] > 0.0 else _cor.darkened(-m["tom"])
	var i := k * GOMOS + g
	if g >= int(m["i"]):  # arrepiado
		var t := sin(g * 2.7 + k * 1.3)
		BonecoSalao.por(_fios, i, p + Vector3(t * 0.013, 0.004 * absf(t), 0), Vector3(grosso * (0.86 + 0.22 * absf(t)), 0.012, 0.017), cor.darkened(0.08), t * 0.8)
		return
	var feito: float = m["notas"][g] if g < (m["notas"] as Array).size() else 1.0
	cor = cor.lightened(0.10 * feito) if feito > 0.5 else cor.darkened(0.15)
	match str(cfg.get("jeito", "liso")):
		"cachos":
			var v := sin(g * PI / 1.5)
			BonecoSalao.por(_fios, i, p + Vector3(v * 0.012, 0.006 + 0.006 * cos(g * PI / 1.5), 0), Vector3(grosso * 0.90, 0.016, 0.0165), cor, v * 1.1)
		"ondas":
			var v := sin(g * PI / 3.0)
			BonecoSalao.por(_fios, i, p + Vector3(v * 0.010, 0.003, 0), Vector3(grosso, 0.012, 0.019), cor, cos(g * PI / 3.0) * 0.6)
		_:
			BonecoSalao.por(_fios, i, p, Vector3(grosso, 0.011, 0.020), cor)


func plano() -> float:
	return centro().y + 0.02


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_vez + 1, _m.size()), _m.size()]


func progresso() -> float:
	return clampf(_calor, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return Vector2(0.30, 0.78)


func apertar() -> void:
	if _vez < _m.size() and perto(ponto(_vez, float(_m[_vez]["i"]) / GOMOS), 0.075):
		_pegou = true
		_calor = maxf(_calor, 0.40)


func soltar() -> void:
	_pegou = false


func andar(delta: float) -> void:
	_esc.visible = not terminou
	_esc.position = ponta + Vector3(0, 0.0 if _pegou else 0.03, 0)
	_queimou -= delta
	var d := Vector2(ponta.x - _ant.x, ponta.z - _ant.z).length()
	_ant = ponta
	_vel = lerpf(_vel, d / maxf(delta, 0.001), minf(delta * 9.0, 1.0))
	_anel.visible = not terminou
	if terminou:
		return
	var m: Dictionary = _m[_vez]
	_anel.position = ponto(_vez, minf(float(m["i"]) / GOMOS, 1.0)) + Vector3(0, 0.022, 0)
	_anel.scale = Vector3(1, 0.15, 1) * (1.0 + 0.12 * sin(tempo * 8.0))
	for i in 5:
		if not _pegou or _calor < 0.70:
			BonecoSalao.some(_vapor, i)
			continue
		var f := fposmod(tempo * 1.4 + i * 0.2, 1.0)
		BonecoSalao.por(_vapor, i, ponta + Vector3(sin(i * 2.4) * 0.02, 0.03 + f * 0.09, 0), Vector3.ONE * 0.012 * (1.0 - f * 0.6), Color("#F3EEE8"))
	if not _pegou:
		_calor = maxf(_calor - delta * 0.5, 0.0)
		return
	var quer := clampf(1.18 - 0.62 * _vel / (IDEAL * lerpf(1.0, 1.15, dif())), 0.0, 1.2)
	_calor = lerpf(_calor, quer, minf(delta * lerpf(1.7, 2.3, dif()), 1.0))
	_som -= delta
	if _som <= 0.0:
		_som = 0.28
		Visuais.tocar("spray", -15.0, 0.75)
	if _calor > 0.98 and _queimou <= 0.0:
		_queimou = 1.4
		_calor = 0.55
		errou(ponta, "of_queimou")
	# desce enquanto a escova acompanha a mecha
	while int(m["i"]) < GOMOS and ponta.z >= ponto(_vez, (int(m["i"]) + 1.0) / GOMOS).z - 0.004:
		var q := ponto(_vez, (int(m["i"]) + 0.5) / GOMOS)
		if absf(ponta.x - q.x) > lerpf(0.075, 0.055, dif()):
			_pegou = false
			errou(q, "of_escapou")
			return
		(m["notas"] as Array).append(1.0 if _calor >= 0.30 and _calor <= 0.78 and _vel < IDEAL * 2.4 else 0.35)  # num puxão o calor nem reage
		m["i"] = int(m["i"]) + 1
		_gomo(_vez, int(m["i"]) - 1)
	if int(m["i"]) >= GOMOS:
		_pegou = false
		_calor = 0.0
		var media_m := 0.0
		for x: float in m["notas"]:
			media_m += x / GOMOS
		Visuais.tocar("encaixe_" + nota_de(media_m), -8.0)
		recado("✦", ponto(_vez, 0.9) + Vector3(0, 0.05, 0), cor_nota(nota_de(media_m)), 44, 0.6)
		_vez += 1
		if _vez >= _m.size():
			var s := 0.0
			for z: Dictionary in _m:
				for x: float in z["notas"]:
					s += x / (GOMOS * _m.size())
			_vez = _m.size() - 1
			fim(nota_de(s - erros * 0.10), 0.9)


func demo() -> Array:
	return demo_passar(range(6).map(func(k): return ponto(0, k / 5.0)), 1.7)


## O próximo gesto certo (robô dos testes; o formato está em MiniOficina.jogada).
func jogada() -> Array:
	if _vez >= _m.size() or int(_m[_vez]["i"]) >= GOMOS:
		return ["esperar"]
	var f0 := float(_m[_vez]["i"]) / GOMOS
	var n := maxi(ceili((1.05 - f0) * 0.295 / 0.0165), 2)
	return ["passar", range(n + 1).map(func(k): return ponto(_vez, lerpf(f0, 1.05, k / float(n))))]
