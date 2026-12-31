class_name MiniCovo
extends MiniJogo
## Puxar o covo e escolher o que fica. Primeiro a corda, de braçada em braçada (arrasta pra baixo, solta, pega de novo):
## com pressa a gaiola balança e cai caranguejo. Depois a bandeja: os grandes vão pro balde, filhote volta pro mar.

const FUNDO := 5.0  # m de corda
const APARECE := 3.3  # daqui pra cima a gaiola já saiu da água
const LUGAR := Vector3(0, 0.0, 1.45)
const TOPO := 1.72
const BANDEJA := Rect2(-0.42, 0.52, 0.84, 0.5)
const MESA := 0.62
const LADO := 0.52  # passou daqui, é balde ou mar

var local := "beira"
var _fase := "puxar"
var _itens: Array = []  # true = grande
var _bichos: Array = []  # {no, grande, dir, t}
var _puxado := 0.0
var _balanco := 0.0
var _antes := Vector3.INF
var _na_mao := {}
var _certos := 0
var _erros := 0
var _cairam := 0
var _gaiola: Node3D
var _corda: MeshInstance3D
var _corda_mao: MeshInstance3D
var _mesa: Node3D
var _agua := 0.0
var _som := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func plano() -> float:
	return MESA + 0.04


func vista() -> Array:
	return [Vector3(0.0, 1.95, -0.95), Vector3(0, 0.62, 1.05), 50.0]


func largura() -> float:
	return 1.9


func limites() -> Rect2:
	return Rect2(-0.8, 0.35, 1.6, 0.8)


func titulo() -> String:
	return Dados.t("mini_covo_" + _fase)


func dica() -> String:
	return Dados.t("mini_covo_%s_dica%s" % [_fase, "_teclas" if por_tecla else ""])


func passo_id() -> String:
	return "covo_" + _fase


func progresso() -> float:
	return _puxado / FUNDO if _fase == "puxar" else 1.0 - float(_bichos.size()) / maxf(_itens.size() - _cairam, 1.0)


func demo() -> Array:
	var c := Vector3(0.12, plano(), 0.95)
	return demo_arrastar(c, c - Vector3(0, 0, 0.5), 0.7) if _fase == "puxar" else demo_arrastar(Vector3(0, plano(), 0.75), Vector3(0.7, plano(), 0.75), 0.8)


func comecar() -> void:
	_rng.randomize()
	_itens = Covo.conteudo(local, _rng)
	_agua = float(movel.get_meta("agua", 0.0))
	var poste := Node3D.new()
	var pau := ModelosPraia.cil(0.035, 0.045, TOPO - _agua + 0.4, 10)
	poste.add_child(Drinks._parte(pau, Color("#8A5A2E"), Vector3(0.62, (TOPO + _agua) / 2.0 - 0.16, LUGAR.z + 0.05)))
	var braco := ModelosPraia.cil(0.026, 0.03, 0.74, 8)
	var b := Drinks._parte(braco, Color("#A9753F"), Vector3(0.3, TOPO + 0.02, LUGAR.z + 0.05))
	b.rotation.z = PI / 2.0
	poste.add_child(b)
	var roldana := Drinks._parte(ModelosPraia.cil(0.05, 0.05, 0.03, 14), Color("#C9D2D8"), Vector3(0, TOPO - 0.03, LUGAR.z), 0.3)
	roldana.rotation.x = PI / 2.0
	roldana.rotation.y = PI / 2.0
	poste.add_child(roldana)
	add_child(poste)
	_gaiola = Node3D.new()
	add_child(_gaiola)
	var g := ModelosPraia.peca("covo")
	g.position.y = -0.34
	_gaiola.add_child(g)
	for i in _itens.size():
		var c := _bicho(_itens[i])
		c.position = Vector3(cos(i * 2.2) * 0.09, -0.3 + 0.05 * (i % 2), sin(i * 2.2) * 0.09)
		c.rotation.y = i * 1.7
		c.scale *= 0.62
		c.set_meta("i", i)
		_gaiola.add_child(c)
	_corda = Drinks._parte(ModelosPraia.cil(0.009, 0.009, 1.0, 6), Color("#E9D9A6"), Vector3.ZERO)
	_corda_mao = Drinks._parte(ModelosPraia.cil(0.009, 0.009, 1.0, 6), Color("#E9D9A6"), Vector3.ZERO)
	add_child(_corda)
	add_child(_corda_mao)
	_por_gaiola()


static func _bicho(grande: bool) -> Node3D:
	var v := ModelosPraia.peca("caranguejo")
	v.scale = Vector3.ONE * (2.1 if grande else 1.05)
	return v


## Estica um cilindro de 1 m entre dois pontos.
static func _esticar(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	mi.position = (a + b) / 2.0
	if d.length() < 0.001:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
	mi.basis = Basis(x, y * d.length(), x.cross(y).normalized())


func _por_gaiola() -> void:
	var k := clampf((_puxado - APARECE) / (FUNDO - APARECE), 0.0, 1.0)
	var y := lerpf(_agua - 0.12, 1.2, k) if _puxado > APARECE else _agua - 0.4
	var s := sin(_t * 7.0) * _balanco * (0.25 if Acesso.calma else 0.5)
	_gaiola.position = Vector3(s * 0.4, y, LUGAR.z)
	_gaiola.rotation.z = s
	_gaiola.visible = _puxado > APARECE - 0.2
	_esticar(_corda, Vector3(0, TOPO, LUGAR.z), _gaiola.position)
	_esticar(_corda_mao, Vector3(0, TOPO, LUGAR.z), ponta if apertado or por_tecla else Vector3(0.12, plano() + 0.15, 0.7))


func teclas(v: Vector2, delta: float) -> bool:
	if _fase != "puxar":  # a câmera olha pro mar: na tela, direita é -X e pra baixo é -Z
		var l := limites()
		ponta = Vector3(clampf(ponta.x - v.x * delta * 0.9, l.position.x, l.end.x), plano(), clampf(ponta.z - v.y * delta * 0.9, l.position.y, l.end.y))
		return true
	_puxar(maxf(v.y, 0.0) * delta * 0.95, delta)
	return true


func _puxar(quanto: float, delta: float) -> void:
	var vel := quanto / maxf(delta, 0.001)
	if quanto > 0.0:
		var fora := _puxado > APARECE
		_puxado = minf(_puxado + quanto * 1.7, FUNDO)
		_som -= quanto
		if _som <= 0.0:
			_som = 0.22
			Visuais.tocar("esfregar", -13.0, 0.7)
		if not fora and _puxado > APARECE:
			Visuais.tocar("agua_pia", -4.0)
			Efeitos.rajada(self, to_global(Vector3(0, _agua, LUGAR.z)), Color("#EAF7FB", 0.9), 18, 0.04, 0.7, 1.8, 0.6)
	_balanco = clampf(_balanco + (vel - 1.35) * 0.5 * delta if vel > 1.35 else _balanco - 0.35 * delta, 0.0, 1.2)
	if _balanco > 0.85 and _puxado > 1.0:
		_balanco = 0.45
		_cair()


## Sacudiu demais: um dos que estavam na porta volta pro mar.
func _cair() -> void:
	var i := _itens.find(true)
	recado(Dados.t("covo_caiu"), Vector3(0, maxf(_gaiola.position.y, _agua) + 0.35, LUGAR.z), Mira.COR_LONGE.lightened(0.3), 105)
	if i < 0 or _itens.count(true) <= 1:
		return
	_cairam += 1
	_itens[i] = null
	for c in _gaiola.get_children():
		if c.has_meta("i") and int(c.get_meta("i")) == i:
			var tw := (c as Node3D).create_tween()
			tw.tween_property(c, "position", (c as Node3D).position + Vector3(0.25, -1.4, 0), 0.5).set_ease(Tween.EASE_IN)
			tw.tween_callback(c.queue_free)


func _chegou() -> void:
	_fase = "escolher"
	arrasta = true
	_antes = Vector3.INF
	Visuais.tocar("encaixe_bom", -4.0)
	_corda.visible = false
	_corda_mao.visible = false
	_mesa = Node3D.new()
	add_child(_mesa)
	var tabua := BoxMesh.new()
	tabua.size = Vector3(BANDEJA.size.x + 0.12, 0.04, BANDEJA.size.y + 0.1)
	_mesa.add_child(LojaQuiosque._parte(tabua, Color("#C99A62"), Vector3(0, MESA - 0.02, BANDEJA.get_center().y)))
	var balde := ModelosPraia.peca("balde_caranguejo")
	balde.position = Vector3(0.76, MESA - 0.2, 0.78)
	_mesa.add_child(balde)
	var agua := BoxMesh.new()
	agua.size = Vector3(0.36, 0.03, 0.56)
	_mesa.add_child(Drinks._parte(agua, Color("#4FB6C9"), Vector3(-0.76, MESA - 0.05, 0.77), 0.1))
	var borda := BoxMesh.new()
	borda.size = Vector3(0.42, 0.07, 0.62)
	_mesa.add_child(LojaQuiosque._parte(borda, Color("#2BA6A0"), Vector3(-0.76, MESA - 0.09, 0.77)))
	for a: Array in [["covo_balde", 0.76], ["covo_mar", -0.76]]:
		var l := letreiro(Dados.t(a[0]), 46)
		l.pixel_size = 0.0019
		l.position = Vector3(a[1], MESA + 0.24, 1.0)
		_mesa.add_child(l)
	_gaiola.create_tween().tween_property(_gaiola, "position", Vector3(0, 1.3, 1.75), 0.4)
	for c in _gaiola.get_children():
		if c.has_meta("i"):
			c.queue_free()
	var k := 0
	for i in _itens.size():
		if _itens[i] == null:
			continue
		var no := _bicho(_itens[i])
		add_child(no)
		no.position = Vector3(-0.3 + 0.6 * _rng.randf(), 1.1, 1.2)
		var ate := Vector3(BANDEJA.position.x + 0.1 + (BANDEJA.size.x - 0.2) * ((k * 0.382) - floorf(k * 0.382)), MESA, BANDEJA.position.y + 0.1 + 0.3 * float(k % 3) / 2.0)
		var b := {"no": no, "grande": _itens[i], "dir": _rng.randf() * TAU, "t": 0.6 + _rng.randf(), "voa": 0.35}
		no.create_tween().tween_property(no, "position", ate, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_bichos.append(b)
		k += 1


func apertar() -> void:
	_antes = ponta
	if _fase != "escolher":
		return
	var perto := 0.19
	for b: Dictionary in _bichos:
		var d := Vector2(b["no"].position.x - ponta.x, b["no"].position.z - ponta.z).length()
		if d < perto:
			perto = d
			_na_mao = b
	if not _na_mao.is_empty():
		Visuais.tocar("pegar", -8.0, 1.2)


func soltar() -> void:
	_antes = Vector3.INF
	if _na_mao.is_empty():
		return
	var b := _na_mao
	_na_mao = {}
	var no: Node3D = b["no"]
	if absf(no.position.x) < LADO:
		no.position.y = MESA
		return
	var balde := no.position.x > 0.0
	_bichos.erase(b)
	var certo: bool = balde == b["grande"]
	if certo:
		_certos += int(balde)
	else:
		_erros += 1
		recado(Dados.t("covo_filhote" if balde else "covo_era_grande"), Vector3(no.position.x * 0.8, MESA + 0.42, 0.8), Mira.COR_LONGE.lightened(0.3), 95, 1.2)
	Visuais.tocar("encaixe_bom" if certo else "encaixe_torto", -8.0)
	var tw := no.create_tween()
	if balde and not certo:  # filhote no balde: ele mesmo pula pro mar
		tw.tween_method(func(k: float): no.position = Vector3(0.76, MESA, 0.78).lerp(Vector3(-0.76, MESA - 0.05, 0.78), k) + Vector3(0, sin(k * PI) * 0.4, 0), 0.0, 1.0, 0.5)
	else:
		tw.tween_property(no, "position", Vector3(0.76 if balde else -0.76, MESA - 0.12, 0.78), 0.18)
	tw.tween_property(no, "scale", no.scale * 0.6, 0.12)
	if not balde or not certo:
		tw.tween_callback(func(): Efeitos.rajada(self, to_global(Vector3(-0.76, MESA, 0.78)), Color("#EAF7FB", 0.9), 8, 0.03, 0.5, 1.0, 0.5))
	tw.tween_callback(no.queue_free)
	if _bichos.is_empty():
		_acabou()


func _acabou() -> void:
	Covo.recolher(local, _certos)
	Eventos.avisar(Dados.t("covo_rendeu", {"n": _certos}) if _certos > 0 else Dados.t("covo_nada"), "bom" if _certos > 0 else "info")
	var n := nota_de(1.0 - 0.25 * _erros - 0.2 * _cairam)
	recado(Dados.t("chef_nota_" + n), Vector3(0, MESA + 0.35, 0.8), cor_nota(n), 130)
	fim(n, 1.2)


func andar(delta: float) -> void:
	_t += delta
	if terminou:
		return
	if _fase == "puxar":
		if not por_tecla:
			var quanto := 0.0
			if apertado and _antes != Vector3.INF:
				quanto = maxf(_antes.z - ponta.z, 0.0)
			_antes = ponta if apertado else Vector3.INF
			_puxar(quanto, delta)
		if not apertado and not por_tecla:
			_puxado = maxf(_puxado - 0.08 * delta, 0.0)
		_por_gaiola()
		if _puxado >= FUNDO:
			_chegou()
		return
	for b: Dictionary in _bichos:
		var no: Node3D = b["no"]
		b["voa"] = float(b["voa"]) - delta
		if is_same(b, _na_mao):
			no.position = no.position.lerp(Vector3(ponta.x, MESA + 0.14, ponta.z), 1.0 - exp(-20.0 * delta))
			no.rotation.z = sin(_t * 26.0) * (0.05 if Acesso.calma else 0.14)
			continue
		if float(b["voa"]) > 0.0:
			continue
		no.rotation.z = 0.0
		b["t"] = float(b["t"]) - delta
		if float(b["t"]) <= 0.0:
			b["t"] = _rng.randf_range(0.5, 1.6)
			b["dir"] = _rng.randf() * TAU
		var v := Vector3(cos(b["dir"]), 0, sin(b["dir"])) * (0.10 if b["grande"] else 0.16) * delta
		var p := no.position + v
		var r := BANDEJA.grow(-0.06)
		if not r.has_point(Vector2(p.x, p.z)):
			b["dir"] = atan2(r.get_center().y - no.position.z, r.get_center().x - no.position.x) + _rng.randf_range(-0.5, 0.5)
			p = Vector3(clampf(p.x, r.position.x, r.end.x), p.y, clampf(p.z, r.position.y, r.end.y))
		no.position = Vector3(p.x, MESA + 0.004 * absf(sin(_t * 18.0)), p.z)
		no.rotation.y = lerp_angle(no.rotation.y, -float(b["dir"]), 1.0 - exp(-5.0 * delta))  # caranguejo anda de lado: o corpo fica atravessado
