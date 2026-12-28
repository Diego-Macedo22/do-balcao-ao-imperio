class_name EmbalagemVisual
extends RefCounted
## As embalagens: caixa de pizza (modelo da Duet, três tamanhos) e, desenhados em código, caixinha de lanche, saco de papel e
## pote com tampa. Origem no centro do fundo, frente em +Z. A tampa (ver `tampa`): fechada = rotation.x 0, aberta = -ABRE.

const KRAFT := Color("#C99A5F")
const KRAFT_CLARO := Color("#E3C08C")
const PAPEL := Color("#F7EFE0")
const FAIXA := Color("#C9402F")
const FILME := Color("#EFE8DA")
const ABRE := 1.95
const FINO := 0.006

static var _mats := {}


static func _mat(cor: Color) -> StandardMaterial3D:
	if not _mats.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.85
		_mats[cor] = m
	return _mats[cor]


static func _bloco(pai: Node3D, t: Vector3, p: Vector3, cor: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = t
	return _por(pai, b, p, cor)


static func _tubo(pai: Node3D, baixo: float, topo: float, alto: float, p: Vector3, cor: Color) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = baixo
	c.top_radius = topo
	c.height = alto
	c.radial_segments = 20
	c.rings = 1
	return _por(pai, c, p, cor)


static func _por(pai: Node3D, malha: Mesh, p: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat(cor)
	mi.position = p
	pai.add_child(mi)
	return mi


static func _letra(pai: Node3D, texto: String, p: Vector3, altura: float, giro: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = Tema.fonte(true)
	l.font_size = 64
	l.pixel_size = altura / 64.0
	l.outline_size = 0
	l.modulate = PAPEL
	l.position = p
	l.rotation = giro
	pai.add_child(l)


## Só a embalagem. `aberta`: tampa levantada.
static func criar(id: String, aberta := false) -> Node3D:
	var r := Node3D.new()
	r.name = "Embalagem"
	match id:
		"caixinha": _caixinha(r)
		"saco": _saco(r, aberta)
		"pote": _pote(r)
		_: _pizza(r, id)
	var t := tampa(r)
	if t != null and aberta:
		t.rotation.x = -ABRE
	return r


static func tampa(v: Node3D) -> Node3D:
	var c := v.get_node_or_null("Caixa")
	return c.find_child("Tampa", true, false) as Node3D if c != null else v.get_node_or_null("Tampa") as Node3D


## A caixa da Duet, em partes que dobram no vinco: fundo, aba_1 (frente), aba_2 (direita), aba_3 (trás, com a tampa) e aba_4.
static func _pizza(r: Node3D, id: String) -> void:
	var c := Visuais.modelo("pizzaria", "caixa_pizza_" + id.trim_prefix("caixa_"), "", Vector3.ONE * 0.3, {"cru": true})
	c.name = "Caixa"
	r.add_child(c)
	var t := c.find_child("tampa", true, false) as Node3D
	if t == null:
		return  # sem o modelo: fica o provisório, sem tampa que abre
	t.name = "Tampa"
	var l := float(Embalagens.tipo(id)["dentro"]) + 0.012
	_letra(t, Embalagens.letra(id.trim_prefix("caixa_")), (t.find_child("letra", true, false) as Node3D).position + Vector3.UP * 0.003, l * 0.42, Vector3(-PI / 2.0, 0, 0))


## Sai da pilha aberta no chão e sobe aba por aba (só a caixa de pizza). As dobras: frente +90°, direita -90°, esquerda +90°.
static func dobrar(v: Node3D) -> void:
	var c := v.get_node_or_null("Caixa")
	if c == null:
		return
	var tw := v.create_tween().set_parallel()
	var espera := 0.0
	for d: Array in [["aba_2", "z", -PI / 2.0], ["aba_4", "z", PI / 2.0], ["aba_1", "x", PI / 2.0]]:
		var a := c.find_child(d[0], true, false) as Node3D
		if a == null:
			continue
		a.rotation[d[1]] = d[2]
		tw.tween_property(a, "rotation:" + str(d[1]), 0.0, 0.16).set_delay(espera).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		espera += 0.07


static func _caixinha(r: Node3D) -> void:
	var l := 0.2
	_por(r, _bacia(l * 0.82, l, 0.066), Vector3.ZERO, KRAFT)
	_bloco(r, Vector3(l * 0.82, 0.004, l * 0.82), Vector3(0, 0.004, 0), KRAFT_CLARO)
	var t := Node3D.new()
	t.name = "Tampa"
	t.position = Vector3(0, 0.066, -l / 2.0)
	r.add_child(t)
	var c := _por(t, _bacia(l * 0.76, l, 0.082), Vector3(0, 0.082, l / 2.0), KRAFT)
	c.rotation.x = PI
	_bloco(t, Vector3(l * 0.761, 0.004, l * 0.761), Vector3(0, 0.081, l / 2.0), KRAFT)
	_tubo(t, l * 0.23, l * 0.23, 0.003, Vector3(0, 0.0845, l / 2.0), FAIXA)


static func _saco(r: Node3D, aberto: bool) -> void:
	var t := Vector3(0.19, 0.25 if aberto else 0.215, 0.125)
	_bloco(r, Vector3(t.x, FINO, t.z), Vector3(0, FINO / 2.0, 0), KRAFT)
	for s: float in [-1.0, 1.0]:
		_bloco(r, Vector3(FINO, t.y, t.z), Vector3(s * t.x / 2.0, t.y / 2.0, 0), KRAFT)
		_bloco(r, Vector3(t.x, t.y, FINO), Vector3(0, t.y / 2.0, s * t.z / 2.0), KRAFT)
	_bloco(r, Vector3(t.x + 0.004, 0.05, t.z + 0.004 + FINO), Vector3(0, 0.05, 0), FAIXA)
	if aberto:
		return
	# boca dobrada: duas abas que se encontram e a tira enrolada em cima
	for s: float in [-1.0, 1.0]:
		var a := _bloco(r, Vector3(t.x, 0.088, FINO), Vector3(0, t.y + 0.028, s * t.z * 0.26), KRAFT)
		a.rotation.x = -s * 0.83
	_bloco(r, Vector3(t.x + 0.004, 0.036, 0.02), Vector3(0, t.y + 0.07, 0), KRAFT_CLARO)


static func _pote(r: Node3D) -> void:
	_por(r, _bacia_redonda(0.076, 0.105, 0.085), Vector3.ZERO, PAPEL)
	_tubo(r, 0.076, 0.076, 0.004, Vector3(0, 0.004, 0), PAPEL)
	_tubo(r, 0.097, 0.103, 0.022, Vector3(0, 0.055, 0), FAIXA)
	var t := Node3D.new()
	t.name = "Tampa"
	t.position = Vector3(0, 0.085, -0.105)
	r.add_child(t)
	_tubo(t, 0.111, 0.108, 0.013, Vector3(0, 0.0065, 0.105), FILME)
	_tubo(t, 0.085, 0.085, 0.005, Vector3(0, 0.0145, 0.105), PAPEL)


## Quatro paredes inclinadas, sem fundo nem tampa (vista dos dois lados).
static func _bacia(baixo: float, topo: float, alto: float) -> ArrayMesh:
	var b: Array = []
	var c: Array = []
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		b.append(Vector3(s.x * baixo / 2.0, 0, s.y * baixo / 2.0))
		c.append(Vector3(s.x * topo / 2.0, alto, s.y * topo / 2.0))
	return _paredes(b, c, false)


static func _bacia_redonda(baixo: float, topo: float, alto: float) -> ArrayMesh:
	var b: Array = []
	var c: Array = []
	for k in 20:
		var d := Vector2.from_angle(k * TAU / 20.0)
		b.append(Vector3(d.x * baixo, 0, d.y * baixo))
		c.append(Vector3(d.x * topo, alto, d.y * topo))
	return _paredes(b, c, true)


static func _paredes(b: Array, c: Array, liso: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not liso:
		st.set_smooth_group(-1)
	for k in b.size():
		var n := (k + 1) % b.size()
		for v in [b[k], c[k], c[n], b[k], c[n], b[n], b[k], c[n], c[k], b[k], b[n], c[n]]:  # frente e verso
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


# --- Com a comida dentro ------------------------------------------------------------------------------------

## O lanche embalado: na mão, na janela, na bandeja, na moto e com o freguês.
static func do_lanche(lanche: Dictionary) -> Node3D:
	var e: Dictionary = lanche["embalagem"]
	var aberta := not bool(e.get("fechada", true))
	var r := criar(str(e["id"]), aberta)
	if aberta:
		r.add_child(comida(lanche))
	elif str(e["id"]).begins_with("caixa_") and e.get("dobrada", false):
		tampa(r).rotation.x = -0.2  # estufada: a tampa não assenta
		r.add_child(comida(lanche))
	var beb := str(lanche.get("bebida", ""))
	if beb != "" and str(e["id"]) != "saco":  # o copo vai junto, do lado
		var copo := MaquinaBebida.copo(beb)
		copo.scale = Vector3.ONE * 0.7
		copo.position = Vector3(_meio(str(e["id"])) + 0.06, 0, 0.02)
		r.add_child(copo)
	return r


static func _meio(id: String) -> float:
	return float(Embalagens.tipo(id).get("dentro", 0.2)) / 2.0


## A comida no lugar dela dentro da embalagem.
static func comida(lanche: Dictionary) -> Node3D:
	var e: Dictionary = lanche["embalagem"]
	var id := str(e["id"])
	var r := Node3D.new()
	r.name = "Comida"
	if id.begins_with("caixa_"):
		var p := PizzaVisual.criar(lanche)
		p.position.y = FINO + 0.002
		if e.get("dobrada", false):  # espremida: menor que a caixa de um lado, encavalada e torta
			var q := float(Embalagens.tipo(id)["dentro"]) / Embalagens.largura(lanche)
			p.scale = Vector3(q * 0.98, 2.3, q * 0.72)
			p.rotation = Vector3(0.13, 0.35, 0.05)
			p.position.y += 0.02
		else:
			p.position += Vector3(0.03, 0, -0.025) * Embalagens.folga(lanche)  # sobra caixa: escorrega pro canto
		r.add_child(p)
		return r
	var limpo := lanche.duplicate()
	limpo.erase("embalagem")
	var v := LancheVisual.criar_do(limpo)
	var cx := LancheVisual._caixa(v)
	var lado: float = {"caixinha": 0.165, "saco": 0.115, "pote": 0.15}[id]
	var k := lado / maxf(maxf(cx.size.x, cx.size.z), 0.01)
	v.scale = Vector3.ONE * k
	v.position = Vector3(0, 0.006 - cx.position.y * k, 0)
	if id == "saco":
		v.position.y = 0.2 - cx.size.y * k * 0.55
		if str(lanche.get("fritas", "")) != "":
			var f := Fritadeira.porcao_visual(str(lanche["fritas"]))
			f.scale = Vector3.ONE * 0.6
			f.position = Vector3(0.05, 0.16, 0)
			r.add_child(f)
			v.position.x = -0.035
	elif id == "pote":
		v.position.y += 0.02
	r.add_child(v)
	return r
