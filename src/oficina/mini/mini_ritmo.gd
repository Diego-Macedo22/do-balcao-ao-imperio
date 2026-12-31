class_name MiniRitmo
extends MiniOficina
## Tocar cada ponto quando o anel fecha nele: os raios da roda da bicicleta, a máquina de costura, a massagem.
## cfg: desenho ("roda", "linha", "costas", "tambor"), n (toques), modelo/base opcional.

const JANELA := 0.17

var _pontos: Array = []
var _fila: Array = []  # {k, t}
var _t := 0.0
var _i := 0
var _aneis := {}
var _notas: Array = []
var _roda: Node3D


func comecar() -> void:
	var c := centro()
	match str(cfg.get("desenho", "roda")):
		"roda":
			_roda = Node3D.new()
			_roda.position = c + Vector3(0, 0.012, 0)
			add_child(_roda)
			var aro := TorusMesh.new()
			aro.inner_radius = 0.165
			aro.outer_radius = 0.20
			aro.rings = 28
			aro.ring_segments = 8
			_roda.add_child(Forma._no(aro, Color("#2A2D33"), Vector3.ZERO, 0.3))
			var aro2 := TorusMesh.new()
			aro2.inner_radius = 0.152
			aro2.outer_radius = 0.168
			aro2.rings = 28
			aro2.ring_segments = 6
			_roda.add_child(Forma._no(aro2, Color("#C6CCD2"), Vector3.ZERO, 0.8))
			_roda.add_child(Forma.cilindro(0.022, 0.03, Color("#C6CCD2"), Vector3.ZERO, 0.8))
			for k in 8:
				var a := TAU * k / 8.0
				var r := Forma.caixa(Vector3(0.004, 0.004, 0.14), Color("#E6EAEE"), Vector3(sin(a), 0, cos(a)) * 0.085, 0.8)
				r.rotation.y = a
				_roda.add_child(r)
				_pontos.append(c + Vector3(sin(a) * 0.155, 0.02, cos(a) * 0.155))
		"costas":
			add_child(Forma.caixa(Vector3(0.62, 0.03, 0.34), Color("#F6F1E7"), c + Vector3(0, 0.0, 0.02), 0.1))
			add_child(Forma.caixa(Vector3(0.30, 0.05, 0.27), Color("#D9A878"), c + Vector3(0, 0.02, 0.02), 0.2))
			add_child(Forma.esfera(0.075, Color("#5A3A28"), c + Vector3(-0.235, 0.05, 0.02), 0.2))
			add_child(Forma.caixa(Vector3(0.16, 0.055, 0.29), Color("#4BA3A0"), c + Vector3(0.23, 0.022, 0.02), 0.1))
			for k in 6:
				_pontos.append(c + Vector3(-0.10 + (k % 3) * 0.10, 0.055, -0.045 if k < 3 else 0.085))
		"tambor":  # quatro tambores de mesa, cada um de uma cor
			for k in 4:
				var p := c + Vector3(-0.255 + k * 0.17, 0, 0.05 * (1 if k % 2 == 0 else -1))
				add_child(Forma.cilindro(0.074, 0.05, Color(["#D9382E", "#2F6FD6", "#F2B33D", "#1F7A4D"][k]), p + Vector3(0, 0.025, 0), 0.3))
				add_child(Forma.cilindro(0.078, 0.008, Color("#8F6038"), p + Vector3(0, 0.05, 0), 0.3))
				add_child(Forma.cilindro(0.068, 0.010, Color("#F6E9CF"), p + Vector3(0, 0.054, 0), 0.2))
				_pontos.append(p + Vector3(0, 0.062, 0))
		_:
			var pano := Tecido.peca_aberta(str(cfg.get("roupa", "calca")), cores()[0], cores()[1])
			pano.position = c + Vector3(0, 0, -0.04)
			add_child(pano)
			var qual := str(cfg.get("roupa", "calca"))
			for k in 7:  # a costura segue a peça: a lateral da calça, a barra das outras
				var u := k / 6.0
				if qual in ["calca", "short"]:
					var alto := 0.23 if qual == "calca" else 0.11
					_pontos.append(c + Vector3(lerpf(0.085, 0.105, u), 0.015, lerpf(-alto, alto, u) - 0.04))
				else:
					var larga: float = {"vestido": 0.14}.get(qual, 0.10)
					_pontos.append(c + Vector3(lerpf(-larga, larga, u), 0.015, (0.21 if qual in ["vestido", "casaco"] else 0.16) - 0.04))
	var n := int(cfg.get("n", 10)) + roundi(dif() * 5.0)
	var passo_s := lerpf(0.85, 0.56, dif())
	var ant := -1
	for i in n:
		var k := i % _pontos.size() if str(cfg.get("desenho", "")) == "linha" else _rng.randi() % _pontos.size()
		if k == ant:
			k = (k + 1 + _rng.randi() % (_pontos.size() - 1)) % _pontos.size()
		ant = k
		_fila.append({"k": k, "t": 1.4 + i * passo_s})
	for p: Vector3 in _pontos:
		var m := marca(CylinderMesh.new(), Color("#FFF8EE", 0.75), 4)
		(m.mesh as CylinderMesh).top_radius = 0.017
		(m.mesh as CylinderMesh).bottom_radius = 0.017
		(m.mesh as CylinderMesh).height = 0.001
		m.position = p
		add_child(m)


func plano() -> float:
	return centro().y + 0.03


func progresso() -> float:
	return float(_i) / maxf(_fila.size(), 1.0)


func _bateu(n: String) -> void:
	var p: Vector3 = _pontos[_fila[_i]["k"]]
	_notas.append(n)
	if n == "torto":
		erros += 1
	recado("✔" if n != "torto" else "✖", p + Vector3(0, 0.05, 0), cor_nota(n), 44, 0.4)
	Visuais.tocar(str(cfg.get("som", "bip_caixa")) if n != "torto" else "encaixe_torto", -9.0, 1.0 + 0.04 * (_i % 5))
	if _aneis.has(_i):
		_aneis[_i].queue_free()
		_aneis.erase(_i)
	_i += 1
	if _i >= _fila.size():
		fim(media(_notas), 0.9)


func apertar() -> void:
	if terminou or _i >= _fila.size():
		return
	var d := absf(float(_fila[_i]["t"]) - _t)
	if d > 0.5:
		return  # cedo demais: não é com esse ainda
	if not perto(_pontos[_fila[_i]["k"]], 0.065):
		_bateu("torto")
	else:
		_bateu("perfeito" if d <= JANELA * 0.5 else ("bom" if d <= JANELA * 1.2 else "torto"))


func andar(delta: float) -> void:
	if terminou:
		return
	_t += delta
	for i in range(_i, mini(_i + 3, _fila.size())):
		var falta: float = float(_fila[i]["t"]) - _t
		if falta > 1.0:
			break
		if not _aneis.has(i):
			var a := anel(0.03, 0.005, Color("#FFD23F") if i == _i else Color("#FFF8EE", 0.7), 6)
			a.position = _pontos[_fila[i]["k"]] + Vector3(0, 0.003, 0)
			add_child(a)
			_aneis[i] = a
		var e := 1.0 + maxf(falta, 0.0) * 2.4
		(_aneis[i] as Node3D).scale = Vector3(e, 0.15, e)
		pintar(_aneis[i], Mira.COR_PERFEITO if absf(falta) <= JANELA * 0.5 else (Color("#FFD23F") if i == _i else Color("#FFF8EE", 0.6)))
	if _i < _fila.size() and _t - float(_fila[_i]["t"]) > JANELA * 1.5:
		_bateu("torto")


func demo() -> Array:
	return demo_toque(_pontos[_fila[0]["k"]])


func jogada() -> Array:
	if _i >= _fila.size():
		return ["esperar"]
	return ["na_hora", _pontos[_fila[_i]["k"]], func(): return _t >= float(_fila[_i]["t"]) - 0.02]
