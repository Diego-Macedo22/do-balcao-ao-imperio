class_name MiniJoia
extends MiniOficina
## Piercing de brincadeira: a joia tem ímã e gruda na marca do molde de orelha. Ache na bandeja a do cartão e encaixe no ponto que
## brilha. cfg: n (quantas joias). Quem capricha na pontaria perde menos.

const FORMAS := ["argola", "bolinha", "estrela", "gota"]
const CORES := {"ouro": "#E2B54A", "prata": "#C9D2DA", "rosa": "#E8806A", "menta": "#6FC3A2"}
const MARCAS := [Vector3(-0.050, 0, 0.098), Vector3(-0.108, 0, 0.030), Vector3(-0.098, 0, -0.052), Vector3(-0.036, 0, -0.104)]  # lóbulo pra cima, no molde
const MOLDE := Vector3(-0.185, 0, -0.015)

var _band: Array = []  # {no, forma, cor, casa, usada}
var _vez := 0
var _pedido := {}
var _pega := -1
var _brilho: MeshInstance3D
var _cartao: Node3D
var _desvio := 0.0


func _n() -> int:
	return clampi(int(cfg.get("n", 2)) + roundi(dif() * 1.4), 1, MARCAS.size())


static func joia(forma: String, cor: String, r := 0.025) -> Node3D:
	var n := Node3D.new()
	var c := Color(str(CORES.get(cor, "#E2B54A")))
	match forma:
		"argola":
			var t := TorusMesh.new()
			t.inner_radius = r * 0.62
			t.outer_radius = r * 1.05
			t.rings = 20
			t.ring_segments = 8
			t.material = Forma.material(c, 0.85)
			var mi := MeshInstance3D.new()
			mi.mesh = t
			mi.position.y = r * 0.3
			n.add_child(mi)
		"estrela":
			var pts := PackedVector2Array()
			for k in 10:
				pts.append(Vector2(sin(TAU * k / 10.0), -cos(TAU * k / 10.0)) * r * (1.15 if k % 2 == 0 else 0.55))
			n.add_child(BonecoSalao.recorte(pts, r * 0.45, c, 0.8))
		"gota":
			n.add_child(BonecoSalao.bolota(Vector3(r * 0.72, r * 0.5, r * 0.78), c, Vector3(0, r * 0.4, r * 0.25), 0.9))
			var p := Forma.cilindro(r * 0.62, r * 1.15, c, Vector3(0, r * 0.4, -r * 0.55), 0.9, 0.0005)
			p.rotation.x = -PI / 2.0
			n.add_child(p)
		_:
			n.add_child(Forma.esfera(r * 0.72, c, Vector3(0, r * 0.5, 0), 0.9))
			n.add_child(Forma.esfera(r * 0.20, Color("#FFFFFF"), Vector3(-r * 0.25, r * 1.05, -r * 0.2), 0.9))
	return n


func comecar() -> void:
	arrasta = true
	var c := centro()
	# almofada de veludo com o molde de orelha
	add_child(BonecoSalao.bolota(Vector3(0.190, 0.012, 0.180), BonecoSalao.VINHO, c + MOLDE + Vector3(0.0, -0.004, 0), 0.1))
	var pele := BonecoSalao.pele(int(cfg.get("semente", _rng.randi() % 4)))
	var o := Node3D.new()
	o.position = c + MOLDE + Vector3(0, 0.006, 0)
	o.add_child(BonecoSalao.bolota(Vector3(0.096, 0.016, 0.122), pele, Vector3(-0.018, 0, -0.014)))
	o.add_child(BonecoSalao.bolota(Vector3(0.050, 0.017, 0.046), pele, Vector3(-0.040, 0, 0.092)))
	o.add_child(BonecoSalao.bolota(Vector3(0.056, 0.010, 0.078), pele.darkened(0.16), Vector3(0.002, 0.0105, -0.014)))
	o.add_child(BonecoSalao.bolota(Vector3(0.030, 0.010, 0.044), pele.darkened(0.28), Vector3(0.012, 0.0145, -0.002)))
	o.add_child(BonecoSalao.bolota(Vector3(0.016, 0.012, 0.022), pele, Vector3(0.046, 0.014, 0.008)))
	add_child(o)
	for i in _n():
		var m := marca(CylinderMesh.new(), Color("#FFFFFF", 0.9), 4)
		(m.mesh as CylinderMesh).top_radius = 0.0055
		(m.mesh as CylinderMesh).bottom_radius = 0.0055
		(m.mesh as CylinderMesh).height = 0.001
		m.position = _alvo(i)
		add_child(m)
	# bandeja
	add_child(Forma.caixa(Vector3(0.30, 0.010, 0.25), Color("#F0D9C0"), c + Vector3(0.250, 0.0, 0.070), 0.2))
	add_child(Forma.caixa(Vector3(0.315, 0.006, 0.265), BonecoSalao.OURO, c + Vector3(0.250, -0.004, 0.070), 0.6))
	var jogo: Array = []
	for f in FORMAS:
		for k: String in CORES:
			jogo.append([f, k])
	jogo.shuffle()
	for i in 8:
		var casa := c + Vector3(0.145 + (i % 4) * 0.070, 0.006, 0.015 + (i / 4) * 0.110)
		var j := joia(jogo[i][0], jogo[i][1])
		j.position = casa
		add_child(j)
		_band.append({"no": j, "forma": jogo[i][0], "cor": jogo[i][1], "casa": casa, "usada": false})
	_brilho = anel(0.018, 0.005, Color("#FFD23F"), 6)
	add_child(_brilho)
	_pedir()


func _alvo(i: int) -> Vector3:
	return centro() + MOLDE + MARCAS[i] + Vector3(0, 0.022, 0)


func _pedir() -> void:
	var livres := _band.filter(func(b): return not b["usada"])
	_pedido = livres[_rng.randi() % livres.size()]
	if _cartao != null:
		_cartao.queue_free()
	_cartao = Node3D.new()
	_cartao.position = centro() + Vector3(0.225, 0.004, -0.155)
	_cartao.add_child(Forma.caixa(Vector3(0.150, 0.006, 0.110), BonecoSalao.OURO, Vector3(0, -0.002, 0), 0.5))
	_cartao.add_child(Forma.caixa(Vector3(0.138, 0.006, 0.098), Color("#FFFFFF"), Vector3.ZERO, 0.1))
	var j := joia(_pedido["forma"], _pedido["cor"], 0.034)
	j.position.y = 0.004
	_cartao.add_child(j)
	add_child(_cartao)
	Efeitos.pulinho(_cartao)
	_brilho.position = _alvo(_vez)


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_vez + 1, _n()), _n()]


func plano() -> float:
	return centro().y + 0.02


func progresso() -> float:
	return _vez / float(_n())


func acima_do_dedo() -> float:
	return 40.0


func apertar() -> void:
	for i in _band.size():
		if not _band[i]["usada"] and perto(_band[i]["casa"], 0.042):
			_pega = i
			Visuais.tocar("pegar", -10.0, 1.4)
			return


func soltar() -> void:
	if _pega < 0:
		return
	var b: Dictionary = _band[_pega]
	_pega = -1
	var d := Vector2(b["no"].position.x - _alvo(_vez).x, b["no"].position.z - _alvo(_vez).z).length()
	if d < lerpf(0.050, 0.036, dif()):
		if is_same(b, _pedido):
			_encaixou(b, d)
			return
		errou(_alvo(_vez), "of_joia_errada")
	elif perto(_alvo(_vez), 0.13):
		recado(Dados.t("of_quase"), _alvo(_vez) + Vector3(0, 0.05, 0), cor_nota("bom"), 30, 0.6)
	(b["no"] as Node3D).create_tween().tween_property(b["no"], "position", b["casa"], 0.18)


func _encaixou(b: Dictionary, d: float) -> void:
	b["usada"] = true
	_desvio += maxf(d - 0.012, 0.0)
	(b["no"] as Node3D).create_tween().tween_property(b["no"], "position", _alvo(_vez), 0.08)
	Visuais.tocar("encaixe_" + ("perfeito" if d < 0.016 else "bom"), -6.0)
	recado("✦", _alvo(_vez) + Vector3(0, 0.05, 0), cor_nota("perfeito" if d < 0.016 else "bom"), 46, 0.6)
	_vez += 1
	if _vez >= _n():
		_vez = _n() - 1
		_brilho.visible = false
		fim(nota_de(1.0 - erros * 0.22 - _desvio * 8.0 / _n() - maxf(tempo - 10.0 * _n(), 0.0) * 0.02), 0.9)
	else:
		_pedir()


func andar(delta: float) -> void:
	_brilho.scale = Vector3(1, 0.15, 1) * (1.0 + 0.16 * sin(tempo * 7.0))
	if _pega >= 0 and not terminou:
		var no: Node3D = _band[_pega]["no"]
		var quer := Vector3(ponta.x, centro().y + 0.045, ponta.z)
		var al := _alvo(_vez)
		if Vector2(quer.x - al.x, quer.z - al.z).length() < 0.030:  # o ímã puxa um pouquinho
			quer = quer.lerp(al + Vector3(0, 0.012, 0), 0.45)
		no.position = no.position.lerp(quer, minf(delta * 22.0, 1.0))


func demo() -> Array:
	return demo_arrastar(_pedido["casa"], _alvo(_vez), 0.9)


## O próximo gesto certo (robô dos testes; o formato está em MiniOficina.jogada).
func jogada() -> Array:
	if terminou or _pedido.is_empty() or _pedido["usada"]:
		return ["esperar"]
	return ["arrastar", _pedido["casa"], _alvo(_vez)]
