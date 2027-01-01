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
const LUZ_ATE := 4.5  # z: daqui pra frente nenhuma lâmpada do quiosque chega (a mais perto do mar alcança 4,3)
const DECK_MESAS := Rect2(-8.5, -0.8, 3.0, 7.7)
const ALA_DO_BAR := Vector3(7.0, 0, -1.6)
const COMPUTADOR := [3.95, 0, -3.65]
const LIXEIRA := [1.6, 0, 4.2]

## O chão de tábua da cozinha, do balcão pra trás: só aqui existe sujeira de vassoura e pano. Dali pra fora é areia.
const COZINHA := Rect2(-4.7, -4.4, 9.4, 4.4)
const SUJA_POR_PRATO := 0.17  # seis pratos e a bancada pede pano de qualquer jeito
const AGUA_JUNTO := 0.45  # chance de o bartender mandar água com o drink com álcool
const RESTO_NO_CHAO := 0.22  # chance de um prato derrubar resto no chão da cozinha

var areia: PraiaLimpa
var copos: CoposPraia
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


# --- Sujeira: dentro é cozinha, fora é areia ---------------------------------------------------------------

static func dentro(p: Vector3) -> bool:
	return COZINHA.has_point(Vector2(p.x, p.z))


## A única porta por onde suja (Loja.sujar): na cozinha, resto de preparo e mancha; na areia, lixo que se cata.
func sujar(onde: Vector3, tipo := "sujeira", folga := 4) -> Node3D:
	return super(onde, tipo, folga) if dentro(onde) else areia.soltar(onde)


## Freguês deixa lixo na areia; sem freguês, é o vento ou quem passou. Chão de cozinha só suja cozinhando (usou_estacao).
func criar_sujeira(de: Node3D = null) -> void:
	if de is Cliente:
		areia.do_fregues(de)
	else:
		areia.trazer()


## Lixo na areia pesa a metade (PraiaLimpa.PESO), então aparece mais.
func chance_de_sujar() -> float:
	return minf(super() * 2.4, 1.0)


func derrubar_migalhas() -> void:
	sujar(_chao_da_cozinha(balcao.global_position + Vector3(0, 0, -1.0)), "sujeira", 0)


## Copo de papel e coco ninguém leva pra pia: saiu da mesa, é lixo na areia.
func virou_lixo(p: PratoNaMesa) -> bool:
	var qual := CoposPraia.lixo_da_mesa(p.lanche)
	if qual == "" or areia.soltar(p.global_position + Vector3(0.5, 0, 0.5), qual, p.global_position) == null:
		return false
	pratos_na_mesa.erase(p)
	p.queue_free()
	return true


## Tomou em pé: o copo de vidro fica no balcão (o de quem levou pra viagem só volta amanhã).
func lanche_entregue(c: Cliente, vai_pagar: bool, lanche: Dictionary = {}) -> void:
	super(c, vai_pagar, lanche)
	if c.prato == null and c.pedido != null and not c.pedido.viagem and c.pedido.delivery == "":
		copos.devolver(lanche)
	elif vai_pagar and is_instance_valid(c.prato) and Bebidas.receita_com_alcool(str(lanche.get("receita", ""))) and tem_funcao("bartender") and _rng.randf() < AGUA_JUNTO:
		_agua_da_casa(c)


## Drink com álcool: de vez em quando o bartender manda um copo d'água junto. Não custa, não rende: é cuidado.
func _agua_da_casa(c: Cliente) -> void:
	var agua := ModelosPraia.peca("copo_agua")
	agua.scale = Vector3.ONE * 1.1
	agua.position = Vector3(-0.13, 0.0, 0.05)
	c.prato._visual.add_child(agua)
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(c) and c.estado == "comendo":
			c.falar(Dados.t("bar_agua_%d" % _rng.randi_range(1, 3)), 3.0, "feliz"))


func usou_estacao(est: ObjetoLoja) -> void:
	if not est is EstacaoChef:
		return
	(est as EstacaoChef).suja += SUJA_POR_PRATO * (1.0 - Progressao.bonus("limpeza"))
	if professor() == null and _rng.randf() < RESTO_NO_CHAO * (1.0 - Progressao.bonus("limpeza")):
		sujar(_chao_da_cozinha(est.global_position + Vector3(_rng.randf_range(-0.6, 0.6), 0, 0.9)), _tipo_de_sujeira(), 0)


## Lugar livre do chão da cozinha mais perto de `p`.
func _chao_da_cozinha(p: Vector3) -> Vector3:
	var melhor := Vector3.INF
	for c: Vector3 in nav.celulas_livres_em(_chao_que_se_varre()):
		if c.distance_squared_to(p) < melhor.distance_squared_to(p) and sujeiras.all(func(s): return not is_instance_valid(s) or s.global_position.distance_to(c) > 0.7):
			melhor = c
	return melhor if melhor.is_finite() else Vector3(p.x, 0, clampf(p.z, COZINHA.position.y + 0.3, COZINHA.end.y - 0.6))


func _chao_que_se_varre() -> Rect2:
	return COZINHA.grow(-0.35)


func sujeira_no_chao() -> int:
	return sujeiras.size() + areia.peso() + pecas.filter(func(o): return is_instance_valid(o) and o is EstacaoChef and (o as EstacaoChef).suja >= 1.0).size()


func lixo_solto() -> Array:
	return areia.lixos


func lixeiras_cheias() -> Array:
	return super() + pecas.filter(func(o): return is_instance_valid(o) and o is LixeiraPraia and (o as LixeiraPraia).cheia())


func lugar_do_saco() -> Array:
	return [ponto_livre_perto(ColetaPraia.DE_ONDE), areia.coleta.global_position]


func jogar_saco(de: Vector3) -> void:
	areia.coleta.arremesso_da_equipe(de)


## Saco largado na praia não some: fica lá até alguém levar pra coleta.
func saco_foi_embora(_p: Vector3) -> bool:
	return false


func reconstruir_navegacao() -> void:
	super()
	if areia != null:
		areia.arrumar()


func _preparar_dia() -> void:
	super()
	areia.voltar()
	copos.voltar()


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
	areia = PraiaLimpa.new()
	areia.montar(self)
	copos = CoposPraia.new()
	copos.name = "CoposDoBar"
	copos.loja = self
	add_child(copos)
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
## São duas malhas, cortadas em LUZ_ATE: a da frente, a que mais aparece, fica fora do alcance das lâmpadas e não faz a conta delas.
static func avental() -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = AREIA
	m.roughness = 0.95
	var mi := _areia([PLANA.position.y - BORDA, PLANA.position.y, LUZ_ATE], [-0.13, 0.004, 0.004], m)
	var frente := _areia([LUZ_ATE, PLANA.end.y, PLANA.end.y + BORDA], [0.004, 0.004, -0.13], m)
	mi.name = "Areia"
	frente.name = "Frente"
	mi.add_child(frente)
	return mi


static func _areia(zs: Array, ys: Array, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs := [PLANA.position.x - BORDA, PLANA.position.x, PLANA.end.x, PLANA.end.x + BORDA]
	for j in zs.size() - 1:
		for i in 3:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_smooth_group(0)
				st.add_vertex(Vector3(xs[i + k.x], ys[j + k.y] if i + k.x in [1, 2] else -0.13, zs[j + k.y]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Praia.vestir_peca(mi, m)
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
	Casca.sala(Rect2(-500, -500, 1000, 1000))  # sem parede em volta: nenhum canto pra escurecer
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
		PortalCidade.so_na_loja(luz)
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
		PortalCidade.so_na_loja(luz)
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
	var falta := false
	for par: Array in [["computador", {"id": "mesa_computador", "pos": COMPUTADOR}], ["lixeira_praia", {"id": "lixeira_praia", "pos": LIXEIRA}]]:  # save de antes delas
		if not pecas.any(func(o): return is_instance_valid(o) and str(Dados.peca(o.id_peca).get("papel", "")) == par[0]):
			_por_no_layout(par[1])
			falta = true
	if falta or not is_same(Jogo.layout, layout):
		layout_mudou()  # o lixo da areia e a bancada suja moram no layout: ele tem que ser o do save
	for o in pecas:
		if is_instance_valid(o) and o is EstacaoChef:
			(o as EstacaoChef).suja = float((o.get_meta("dados", {}) as Dictionary).get("suja", 0.0))
	copos.voltar()
	if Bebidas.liberar_copos():
		Eventos.estoque_mudou.emit()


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
		var v := Visuais.modelo("loja", "cobertura_sape", "quiosque", Vector3(9.6, 3.9, 5.8))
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
