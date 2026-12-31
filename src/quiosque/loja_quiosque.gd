class_name LojaQuiosque
extends Loja
## O quiosque na areia (data/layouts/quiosque.json): balcão e cozinha debaixo da cobertura de sapê, mesas na areia viradas
## pro mar (+Z daqui é o mar). Sem paredes, teto de alvenaria, pátio nem rival.
## Modelos: assets/modelos/loja/quiosque/. Sem o arquivo da cobertura, `_sape` desenha uma.

const COBERTURA := Rect2(-4.8, -4.5, 9.6, 5.8)  # x, z
const LETREIRO := Vector3(0, 3.02, 1.42)
const AREIA := Color("#F3D9A4")
const PLANA := Rect2(-9.0, -5.5, 18.0, 15.0)  # onde a areia fica no nível do deck
const BORDA := 1.6
const DECK_MESAS := Rect2(-8.5, -0.8, 3.0, 7.7)
const ALA_DO_BAR := Vector3(7.0, 0, -1.6)
const COMPUTADOR := [3.95, 0, -3.65]

var cobertura: Node3D
var _varal: Array = []  # lâmpadas do beiral: OmniLight3D


func _ready() -> void:
	Acesso.mudou.connect(func(k: String):
		if k == "alcool":
			_alcool_mudou())
	await super()


## Ligou ou desligou "bebidas com álcool" com a loja andando: quem já pediu e o copo no meio do preparo trocam de par na hora.
func _alcool_mudou() -> void:
	var pode := Bebidas.alcool_liberado()
	if not pode:
		for c in clientes:
			if is_instance_valid(c):
				Bebidas.tirar_alcool((c as Cliente).pedido)
		for p in tickets:
			Bebidas.tirar_alcool(p as Pedido)
	for o in pecas:
		if not is_instance_valid(o) or not o is EstacaoChef:
			continue
		var e := o as EstacaoChef
		if pode:
			Jogo.liberar_acompanhamentos(e.id_peca)
		elif Bebidas.receita_com_alcool(str(e.preparo.get("receita", ""))):
			e.preparo["receita"] = Bebidas.par_sem(e.preparo["receita"])
			e.preparo["tipo"] = e.preparo["receita"]
			e._desenhar()
	Eventos.pedidos_mudaram.emit()
	Eventos.estoque_mudou.emit()
	Eventos.avisar(Dados.t("quiosque_alcool_voltou" if pode else "quiosque_alcool_saiu"), "info")


func _montar_chao_de_fora() -> void:
	var areia := _peca_fixa("rua", "areia_longe", Vector3(0, -0.36, 4.0), Vector3(90, 0.2, 60), AREIA)
	rua = [areia]
	var mundo := StaticBody3D.new()
	mundo.name = "ChaoMundo"
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	mundo.add_child(cs)
	mundo.position.y = -0.4
	add_child(mundo)


func _montar_piso() -> ObjetoLoja:
	add_child(avental())
	var corpo := StaticBody3D.new()
	corpo.name = "ChaoDoQuiosque"
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(PLANA.size.x, 0.4, PLANA.size.y)
	cs.shape = f
	cs.position = Vector3(PLANA.get_center().x, -0.2, PLANA.get_center().y)
	corpo.add_child(cs)
	add_child(corpo)
	var deck := _peca_fixa("loja", "deck", Vector3(0, -0.188, -1.5), Vector3(9.4, 0.2, 5.8), Color("#C99A62"))
	deck.collision_layer = 0
	_tabuas(deck, Vector2(9.4, 5.8))
	return deck


## Areia do ponto: plana debaixo dos móveis e descendo nas bordas até sumir na areia da praia.
static func avental() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := [PLANA.position.x - BORDA, PLANA.position.x, PLANA.end.x, PLANA.end.x + BORDA]
	var zs := [PLANA.position.y - BORDA, PLANA.position.y, PLANA.end.y, PLANA.end.y + BORDA]
	var ponto := func(i: int, j: int) -> Vector3:
		return Vector3(xs[i], 0.004 if i in [1, 2] and j in [1, 2] else -0.13, zs[j])
	for i in 3:
		for j in 3:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_smooth_group(0)
				st.add_vertex(ponto.call(i + k.x, j + k.y))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Areia"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = AREIA
	m.roughness = 0.95
	mi.material_override = m
	return mi


## As frestas do deck: riscos escuros a cada tábua, uma malha só.
static func _tabuas(deck: Node3D, tam: Vector2) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(tam.x, 0.002, 0.014)
	mm.mesh = b
	mm.instance_count = int(tam.y / 0.32)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, 0.201, -tam.y / 2.0 + 0.32 * (i + 1))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Visuais.material(Color("#8E6538"))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(mmi)


func _montar_teto() -> void:
	teto = Node3D.new()  # a cidade pergunta por ele: invisível, ela nunca se esconde atrás de um teto que não existe
	teto.name = "Teto"
	teto.visible = false
	add_child(teto)
	cobertura = Node3D.new()
	cobertura.name = "Coberturas"
	cobertura.add_child(nova_cobertura())
	add_child(cobertura)
	var postes := StaticBody3D.new()
	for x in [-4.5, 0.0, 4.5]:
		for z in [-4.2, 1.0]:
			if x == 0.0 and z > 0.0:
				continue  # o do meio da frente cairia em cima do balcão
			var cs := CollisionShape3D.new()
			var c := CylinderShape3D.new()
			c.radius = 0.1
			c.height = 2.4
			cs.shape = c
			cs.position = Vector3(x, 1.2, z)
			postes.add_child(cs)
	add_child(postes)
	for x in [-3.0, 0.0, 3.0]:
		var luz := OmniLight3D.new()
		luz.position = Vector3(x, 2.2, -1.2)
		luz.omni_range = 5.5
		luz.light_color = Color("#FFD29A")
		add_child(luz)
		_luzes_teto.append([luz, null])
		Graficos.ligar_luz(luz, _luzes_acesas)
	for i in range(1, int(layout.get("ampliacao", 0)) + 1):
		_crescer(i)


func _crescer(n: int) -> void:
	if n == 1:
		add_child(novo_deck())
	elif n == 2:
		cobertura.add_child(nova_ala())
		var postes := StaticBody3D.new()
		for x in [-1.8, 1.8]:
			for z in [-2.35, 2.35]:
				var cs := CollisionShape3D.new()
				var c := CylinderShape3D.new()
				c.radius = 0.08
				c.height = 2.4
				cs.shape = c
				cs.position = ALA_DO_BAR + Vector3(x, 1.2, z)
				postes.add_child(cs)
		add_child(postes)
		var luz := OmniLight3D.new()
		luz.position = ALA_DO_BAR + Vector3(0, 2.1, 0.4)
		luz.omni_range = 5.0
		luz.light_color = Color("#FFD29A")
		add_child(luz)
		_luzes_teto.append([luz, null])
		Graficos.ligar_luz(luz, _luzes_acesas)


func ampliar() -> bool:
	var prox := proxima_ampliacao()
	if prox.is_empty() or Progressao.nivel_de_ampliar() < int(prox.get("nivel", 1)) or not Jogo.gastar(float(prox.get("preco", 0)), "compras"):
		return false
	layout["ampliacao"] = int(layout.get("ampliacao", 0)) + 1
	layout["lote"] = (prox["lote"] as Dictionary).duplicate(true)
	_crescer(int(layout["ampliacao"]))
	for p: Dictionary in prox["pecas"]:
		_por_no_layout(p)
	reconstruir_navegacao()
	Visuais.tocar("estrela_charme")
	Eventos.avisar(Dados.t(str(prox["aviso"])), "bom")
	Progressao.ganhar("ampliar", 1, str(layout["ampliacao"]))
	layout_mudou()
	return true


func _por_no_layout(p: Dictionary) -> void:
	var d := p.duplicate(true)
	d["gratis"] = true
	(layout["pecas"] as Array).append(d)
	colocar_peca(d)


func _depois_de_montar() -> void:
	if pecas.any(func(o): return is_instance_valid(o) and str(Dados.peca(o.id_peca).get("papel", "")) == "computador"):
		return
	_por_no_layout({"id": "mesa_computador", "pos": COMPUTADOR})
	reconstruir_navegacao()


static func vitrine(ident: Dictionary, nome: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.add_child(avental())
	raiz.add_child(nova_cobertura())
	for x: float in [-2.1, 0.0, 2.1]:
		var b := Visuais.modelo("loja", "balcao_bambu", "quiosque", Vector3(2.1, 0.7, 0.8), {"cor": Color("#C9A46A")})
		b.position.x = x
		raiz.add_child(b)
	var letreiro := Fachada.so_letreiro(ident, nome, 4.2)
	letreiro.name = "Fachada"
	letreiro.position = LETREIRO
	raiz.add_child(letreiro)
	return raiz


static func novo_deck() -> Node3D:
	var b := BoxMesh.new()
	b.size = Vector3(DECK_MESAS.size.x, 0.2, DECK_MESAS.size.y)
	var c := DECK_MESAS.get_center()
	var raiz := Node3D.new()
	raiz.name = "DeckMesas"
	raiz.position = Vector3(c.x, -0.188, c.y)
	raiz.add_child(_parte(b, Color("#C99A62"), Vector3(0, 0.1, 0)))
	_tabuas(raiz, DECK_MESAS.size)
	return raiz


static func nova_ala() -> Node3D:
	var v := nova_cobertura()
	v.name = "AlaDoBar"
	v.position = ALA_DO_BAR
	v.scale *= Vector3(0.4, 0.92, 0.9)
	return v


static func nova_cobertura() -> Node3D:
	if Visuais.existe("loja", "cobertura_sape", "quiosque"):
		var v := Visuais.modelo("loja", "cobertura_sape", "quiosque", Vector3(9.6, 3.9, 5.8), {"cru": true})
		v.position = Vector3(0, 0, COBERTURA.get_center().y)
		return v
	return _sape()


## Cobertura desenhada: seis postes de tronco e quatro águas de palha em duas camadas.
static func _sape() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Cobertura"
	raiz.position.z = COBERTURA.get_center().y
	for x in [-4.5, 0.0, 4.5]:
		for z in [-2.6, 2.6]:
			if x == 0.0 and z > 0.0:
				continue
			var c := CylinderMesh.new()
			c.top_radius = 0.075
			c.bottom_radius = 0.095
			c.height = 2.5
			c.radial_segments = 8
			raiz.add_child(_parte(c, Color("#9C7346"), Vector3(x, 1.25, z)))
	var palha: Array = [[Vector2(4.95, 3.05), 2.42, Vector2(3.0, 0.95), 3.35, Color("#C79A4B")], [Vector2(3.35, 1.35), 3.12, Vector2(1.7, 0.06), 3.95, Color("#D9B163")]]
	for a: Array in palha:
		raiz.add_child(_parte(_aguas(a[0], a[1], a[2], a[3]), a[4], Vector3.ZERO))
	return raiz


static func _aguas(baixo: Vector2, y0: float, cima: Vector2, y1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cantos := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		var p: Vector2 = cantos[i]
		var q: Vector2 = cantos[(i + 1) % 4]
		var a := Vector3(p.x * baixo.x, y0, p.y * baixo.y)
		var b := Vector3(q.x * baixo.x, y0, q.y * baixo.y)
		var c := Vector3(q.x * cima.x, y1, q.y * cima.y)
		var d := Vector3(p.x * cima.x, y1, p.y * cima.y)
		for v: Vector3 in [a, b, c, a, c, d]:
			st.set_smooth_group(-1)
			st.add_vertex(v)
	var t := [Vector3(-cima.x, y1, -cima.y), Vector3(cima.x, y1, -cima.y), Vector3(cima.x, y1, cima.y), Vector3(-cima.x, y1, cima.y)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_smooth_group(-1)
		st.add_vertex(t[k])
	st.generate_normals()
	return st.commit()


static func _parte(malha: Mesh, cor: Color, onde: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = onde
	return mi


## O quiosque visto por quem está em outra unidade (TerrenosCidade).
static func por_fora(lote: Node3D, ampliacao := 0) -> void:
	lote.add_child(avental())
	lote.add_child(nova_cobertura())
	var mesas := [Vector2(-3.7, 3.1), Vector2(3.7, 3.1), Vector2(-3.7, 5.7)]
	var balcoes := [-2.1, 0.0, 2.1]
	if ampliacao >= 1:
		lote.add_child(novo_deck())
		mesas.append_array([Vector2(-7.2, 1.2), Vector2(-7.2, 3.6), Vector2(-7.2, 6.0)])
	if ampliacao >= 2:
		lote.add_child(nova_ala())
		mesas.append_array([Vector2(6.6, 3.1), Vector2(6.6, 5.7)])
		balcoes.append(ALA_DO_BAR.x)
	for x: float in balcoes:
		var b := Visuais.modelo("loja", "balcao_bambu", "quiosque", Vector3(2.1, 0.7, 0.8), {"cor": Color("#C9A46A")})
		b.position.x = x
		lote.add_child(b)
	for m: Vector2 in mesas:
		var g := Visuais.modelo("loja", "guarda_sol_palha", "quiosque", Vector3(2.3, 2.3, 2.3), {"cor": Color("#D9B36A")})
		g.position = Vector3(m.x + 0.75, 0, m.y - 0.1)
		lote.add_child(g)
	for g in lote.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = 220.0
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(9.4, 2.4, 5.2)
	cs.shape = f
	cs.position = Vector3(0, 1.2, -1.6)
	corpo.add_child(cs)
	lote.add_child(corpo)


func _atualizar_teto() -> void:
	if cobertura == null or modo_obra != null:
		return
	var cam := get_viewport().get_camera_3d()
	var c := to_local(cam.global_position) if cam != null else Vector3(99, 0, 0)
	# some só pra quem olha de cima pra dentro; da areia e da rua ela está sempre lá
	cobertura.visible = (camera_jogo == null or camera_jogo.forro_visivel()) and not (c.y > 2.9 and absf(c.x) < 9.0 and c.z > -7.0 and c.z < 9.0)


func area_coberta() -> Rect2:
	return Rect2()  # ao ar livre: a luz é a do dia


func refazer_fachada() -> void:
	if fachada != null:
		fachada.free()
	fachada = Fachada.so_letreiro(Identidade.atual(), Imperio.nome(Imperio.atual()), 4.2)
	fachada.position = LETREIRO
	add_child(fachada)
	_hora_luz = -1.0


# --- O que não existe aqui -----------------------------------------------------------------------------------

func tem_patio() -> bool:
	return false


func _montar_rival() -> void:
	pass


func _visita_da_familia() -> bool:
	return false


func avisar_comodo_fechado() -> void:
	pass


## A primeira vez aqui: três frases, sem lição (quem chega já trabalhou na lanchonete).
func _comecar_tutorial() -> void:
	if Escola.na_praia():
		if not Jogo.tutorial_feito:
			super()
		return
	var e: Dictionary = Jogo.extra("quiosque")
	if e.get("boas_vindas", false):
		return
	e["boas_vindas"] = true
	for i in 3:
		get_tree().create_timer(1.5 + 4.0 * i).timeout.connect(func(): Eventos.avisar(Dados.t("quiosque_bem_vindo_%d" % (i + 1)), "bom"))


# --- Equipe e entrega ------------------------------------------------------------------------------------------

## Sem bancada de montagem: as caixas vão pra primeira estação, que divide o estoque com as outras.
func onde_abastece() -> ObjetoLoja:
	for id: String in ["fogareiro_praia", "bar_praia", "brasa_praia", "tacho_praia"]:
		if is_instance_valid(estacoes.get(id)):
			return estacoes[id]
	return balcao


## O prato pronto espera na ponta do balcão.
func janela_entrega() -> ObjetoLoja:
	var longe := balcao
	for o in pecas:
		if is_instance_valid(o) and str(Dados.peca(o.id_peca).get("papel", "")) == "balcao" and (longe == null or o.position.x < longe.position.x):
			longe = o
	return longe
