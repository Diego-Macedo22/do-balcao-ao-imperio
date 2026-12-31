class_name MiniGelo
extends MiniCorreio
## O que é gelado viaja no isopor: encaixar as quatro barras de gelo em volta antes que o termômetro suba.

const TEMPO := 11.0  # s até começar a derreter

var _barras: Array = []  # [nó, casa, posta]
var _vagas: Array = []  # [posição, giro, sombra, cheia]
var _pegou := -1
var _calor := 0.0
var _mercurio: MeshInstance3D
var _pote: Node3D


func comecar() -> void:
	arrasta = true
	paredes(0.15, Correio.ISOPOR)
	_pote = coisa(0.15)
	_pote.position = centro()
	add_child(_pote)
	for v: Array in [[Vector3(0, 0, -0.115), 0.0], [Vector3(-0.145, 0, 0), PI / 2.0], [Vector3(0.145, 0, 0), PI / 2.0], [Vector3(0, 0, 0.115), 0.0]]:
		var s := marca(MiniEtiqueta._quadro(Vector3(0.16, 0.002, 0.045)), Color(1.0, 0.82, 0.25, 0.6), 1)
		s.position = centro() + v[0] + Vector3(0, 0.004, 0)
		s.rotation.y = v[1]
		add_child(s)
		_vagas.append([centro() + v[0], v[1], s, false])
	for i in 4:
		var n := Node3D.new()
		var g := Forma.caixa(Vector3(0.15, 0.06, 0.04), Color("#8FD3F0"), Vector3(0, 0.03, 0), 0.7)
		n.add_child(g)
		n.add_child(Forma.caixa(Vector3(0.11, 0.004, 0.02), Color("#E8F8FF"), Vector3(0, 0.062, 0), 0.8))
		n.position = centro() + Vector3(-0.36 if i % 2 == 0 else 0.36, 0, -0.06 + 0.12 * (i / 2))
		add_child(n)
		_barras.append([n, n.position, false])
	# termômetro deitado na frente
	var t := marca(MiniEtiqueta._quadro(Vector3(0.44, 0.003, 0.03)), Color("#FFFDF4"), 1)
	t.position = centro() + Vector3(0, 0.004, 0.215)
	add_child(t)
	_mercurio = marca(MiniEtiqueta._quadro(Vector3(1.0, 0.004, 0.016)), Color("#E2574C"), 2)
	add_child(_mercurio)
	_termometro()


func _termometro() -> void:
	var w := lerpf(0.04, 0.42, clampf(_calor, 0.0, 1.0))
	_mercurio.scale.x = w
	_mercurio.position = centro() + Vector3(-0.21 + w / 2.0, 0.006, 0.215)


func progresso() -> float:
	return float(_barras.filter(func(b): return b[2]).size()) / 4.0


func apertar() -> void:
	for i in _barras.size():
		if not _barras[i][2] and perto(_barras[i][0].position, 0.09):
			_pegou = i
			Visuais.tocar("pegar", -8.0, 1.5)
			return


func soltar() -> void:
	if _pegou < 0:
		return
	var b: Array = _barras[_pegou]
	_pegou = -1
	var melhor := -1
	var parado := ponta.distance_to(b[1]) < 0.05  # um toque também manda pra vaga livre
	for k in _vagas.size():
		if not _vagas[k][3] and (parado or perto(_vagas[k][0], 0.1)) and (melhor < 0 or ponta.distance_to(_vagas[k][0]) < ponta.distance_to(_vagas[melhor][0])):
			melhor = k
	if melhor < 0:
		(b[0] as Node3D).create_tween().tween_property(b[0], "position", b[1], 0.14)
		return
	var v: Array = _vagas[melhor]
	v[3] = true
	v[2].visible = false
	b[2] = true
	b[0].rotation.y = v[1]
	(b[0] as Node3D).create_tween().tween_property(b[0], "position", v[0], 0.08)
	_calor = maxf(_calor - 0.06, 0.0)
	Visuais.tocar("encaixe_bom", -8.0, 1.2 + 0.1 * progresso())
	if progresso() >= 1.0:
		var n := "perfeito" if _calor < 0.55 else ("bom" if _calor < 1.0 else "torto")
		fez["caixa"] = str(pacote["tam"])
		fez["gelo"] = {"perfeito": 1.0, "bom": 0.85, "torto": 0.4}[n]
		recado(Dados.t("cor_gelo_" + n), centro() + Vector3(0, 0.24, 0), cor_nota(n), 46, 1.0)
		fim(n, 0.9)


func andar(delta: float) -> void:
	if terminou:
		return
	if _pegou >= 0:
		seguir(_barras[_pegou][0], delta, 0.08)
	var antes := _calor
	_calor += delta / TEMPO
	_termometro()
	if antes < 1.0 and _calor >= 1.0:
		recado(Dados.t("cor_gelo_pingando"), centro() + Vector3(0, 0.22, 0), cor_nota("torto"), 42, 1.4)
		Visuais.tocar("encaixe_torto", -6.0)


func demo() -> Array:
	return demo_arrastar(_barras[0][1], _vagas[1][0], 0.7) if progresso() == 0.0 else []


func gesto() -> Array:
	var b := _barras.filter(func(x): return not x[2])
	var v := _vagas.filter(func(x): return not x[3])
	return [b[0][1], v[0][0]] if not b.is_empty() else []
