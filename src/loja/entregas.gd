class_name Entregas
extends Node3D
## Encomendas de móveis: compra no computador, ~10 s depois um caminhãozinho passa na rua
## sem nem parar e arremessa a caixa na calçada, de qualquer jeito (inspiração: Totally Reliable Delivery).
## A caixa é física: quica, rola e faz barulho. O jogador abre a caixa e o móvel vai pra mão (Construcao).
## Encomenda não montada fica no save (Jogo.encomendas) e volta como caixa na calçada.

const ESPERA := 10.0  # segundos entre comprar e o caminhão passar
const Z_RUA := 15.2
## A mão da rua encostada na loja vai pra -x: o caminhão vem da direita. As contas aqui são em metros ANDADOS (-x do mundo).
const X_INICIO := -26.0
const X_FIM := 26.0
const VELOCIDADE := 8.0
const X_ARREMESSO := 0.6  # onde ele joga a primeira caixa (mais caixas: um pouco depois cada)
const TAMANHOS := {"p": Vector3(0.47, 0.48, 0.55), "m": Vector3(0.72, 0.72, 0.8), "g": Vector3(1.02, 1.02, 1.1),
	"tv": Vector3(1.12, 0.77, 0.35), "alta": Vector3(0.57, 1.32, 0.65)}
const RAIO_RODA := 0.4
const GOMOS_PNEU := 8
const COR_GOMO := Color("#3B414D")
const COR_FAIXA := Color("#E9E4D8")
const COR_RAIO := Color("#C27A22")
const COR_PORCA := Color("#9AA0AA")
const COR_MIOLO := Color("#F4EDDC")
var _mats_roda := {}
const ESCAPAMENTO := Vector3(-2.45, 0.32, 0.62)  # ponta do cano, no modelo da Marin
const MOTORISTA := Vector3(0.98, 0.66, 0.35)  # no banco que a Marin modelou, atrás do volante
const MOLA := 260.0  # balancinho elástico da carroceria (mola + amortecedor)
const AMORTECE := 7.0

var loja: Loja
var a_caminho: Array = []  # [{id, t}] compradas, esperando o caminhão sair
var caminhoes: Array = []  # [{no, ids, jogadas, motor}]
var caixas: Array = []  # CaixaEntrega na calçada/loja
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	# o que foi comprado e não montado volta como caixa na calçada
	var i := 0
	for id in Jogo.encomendas:
		if Jogo.dia == 0:
			# Dia 0: o inventário inicial espera em caixas empoeiradas, em fileiras no salão
			criar_caixa(str(id), Vector3(-3.6 + (i % 5) * 1.2, 0.6, 2.4 + int(i / 5) * 1.3), Vector3.ZERO)
		else:
			criar_caixa(str(id), Vector3(2.2 + (i % 3) * 1.1, 0.6, 9.0 + int(i / 3) * 1.1), Vector3.ZERO)
		i += 1
	# mercadoria que chegou e ninguém guardou (loja de prateleira)
	var cxs: Array = Mercadoria.estado()["caixas"] if Negocio.atual().eh_varejo() else []
	for k in cxs.size():
		criar_caixa(PREFIXO_MERC + str(cxs[k]["id"]), Vector3(-2.2 - (k % 4) * 0.85, 0.4, 9.0 + int(k / 4) * 0.9), Vector3.ZERO)
	# ingredientes comprados e não guardados: as caixinhas continuam na calçada
	for k in Jogo.ingredientes_entrega.size():
		criar_caixa(PREFIXO_ING + str(Jogo.ingredientes_entrega[k]), Vector3(-2.2 - (k % 4) * 0.6, 0.4, 9.0 + int(k / 4) * 0.6), Vector3.ZERO)


## Caixa de ingrediente comprada no computador (Feira Express): vem no caminhão e cai na calçada; o
## jogador busca e guarda na prateleira (ou na geladeira). Nada aparece sozinho no estoque.
const PREFIXO_ING := "ing:"


func encomendar_ingrediente(ing: String) -> bool:
	var custo := Projetos.custo_caixa(ing)
	if not Jogo.gastar(custo, "compras"):
		return false
	if Obra.liberado("porao"):
		# com porão (missão da obra), a entrega desce direto pro estoque: nada de caixa na calçada
		Jogo.devolver_caixa_a_reserva(ing)
		Eventos.avisar(Dados.t("aviso_porao", {"ing": Dados.nome_ingrediente(ing)}), "bom")
		Visuais.tocar("comprou")
		return true
	Jogo.ingredientes_entrega.append(ing)
	a_caminho.append({"id": PREFIXO_ING + ing, "t": ESPERA})
	Visuais.tocar("comprou")
	return true


## Caixa de fornecedor (Fornecedores.caixa): vai pra mão e daí pra estante do estoque.
const PREFIXO_MERC := "merc:"


static func eh_mercadoria(id: String) -> bool:
	return id.begins_with(PREFIXO_MERC)


func pegar_mercadoria(cx: CaixaEntrega, j: Jogador) -> void:
	if not j.mao_vazia():
		return
	j.segurar({"tipo": "caixa_mercadoria", "id": cx.id.trim_prefix(PREFIXO_MERC)})
	Visuais.tocar("pegar")
	tirar_caixa(cx)


func tirar_caixa(cx: CaixaEntrega) -> void:
	caixas.erase(cx)
	cx.queue_free()


static func eh_ingrediente(id: String) -> bool:
	return id.begins_with(PREFIXO_ING)


func nome_caixa(id: String) -> String:
	if eh_ingrediente(id):
		return Dados.nome_ingrediente(id.trim_prefix(PREFIXO_ING))
	if eh_mercadoria(id):
		return str(Fornecedores.de(str(Fornecedores.caixa(id.trim_prefix(PREFIXO_MERC)).get("forn", ""))).get("nome", ""))
	return loja.construcao.nome_peca(id) if loja != null else id


## Pegou a caixa de ingrediente da calçada: vai pra mão (empilha com outras caixas).
func pegar_ingrediente(cx: CaixaEntrega, j: Jogador) -> void:
	var ing := cx.id.trim_prefix(PREFIXO_ING)
	if j.mao_vazia():
		j.segurar({"tipo": "caixa", "ingrediente": ing, "entrega": true})
	elif j.segura("caixa") and j.pode_empilhar_caixa():
		j.empilhar_caixa(ing)
	else:
		return
	Jogo.ingredientes_entrega.erase(ing)
	Visuais.tocar("pegar")
	caixas.erase(cx)
	cx.queue_free()


func preco(id: String) -> float:
	return float(Dados.peca(id).get("preco", 0))


func encomendar(id: String) -> bool:
	if Dados.peca(id).is_empty() or not Jogo.movel_liberado(id) or not Jogo.gastar(preco(id), "compras"):
		return false
	Jogo.encomendas.append(id)
	Jogo.salvar()
	a_caminho.append({"id": id, "t": ESPERA})
	Visuais.tocar("comprou")
	return true


func _process(delta: float) -> void:
	var prontas: Array = []
	for e in a_caminho.duplicate():
		e["t"] -= delta
		if e["t"] <= 0.0:
			prontas.append(e["id"])
			a_caminho.erase(e)
	if not prontas.is_empty():
		_chamar_caminhao(prontas)
	for c in caminhoes.duplicate():
		_andar_caminhao(c, delta)


# --- Caminhão ---------------------------------------------------------------------------

func _chamar_caminhao(ids: Array) -> void:
	var no: Node3D
	var c := Visuais.caminho("entrega", "caminhao")
	if ResourceLoader.exists(c):
		no = (load(c) as PackedScene).instantiate()  # sem mesclar: as rodas giram
	else:
		no = Visuais.placeholder(Vector3(3.2, 1.8, 1.5), {"cor": Color("#E8B23A")})
	no.name = "Caminhao"
	Visuais.aplicar_vidros(no)
	_motorista(no)
	add_child(no)
	no.position = Vector3(-X_INICIO, loja.altura_rua(), Z_RUA + (1.7 if loja.get("van") != null or loja.frete != null and is_instance_valid(loja.frete.caminhao) else 0.0))  # por fora do carro de carga
	no.rotation.y = PI
	var motor := AudioStreamPlayer3D.new()
	motor.stream = SonsGerados.som("motor")
	motor.unit_size = 6.0
	motor.volume_db = -4.0
	motor.bus = "Efeitos"
	no.add_child(motor)
	motor.play()
	var buzina := AudioStreamPlayer3D.new()
	buzina.name = "Buzina"
	buzina.stream = SonsGerados.som("buzina")
	buzina.unit_size = 10.0
	buzina.bus = "Efeitos"
	no.add_child(buzina)
	var rodas: Array = []
	for nome in ["roda*", "calota*"]:
		rodas.append_array(no.find_children(nome, "Node3D", true, false))
	for r in no.find_children("roda*", "Node3D", true, false):
		_detalhar_roda(r as Node3D)
	# a carroceria balança sobre as rodas: tudo que é filho direto e não é roda
	var corpo: Array = []
	for f in no.get_children():
		if f is Node3D and not rodas.has(f) and not (f is AudioStreamPlayer3D):
			corpo.append({"no": f, "y": (f as Node3D).position.y, "base": (f as Node3D).transform})
	_fumaca(no)
	caminhoes.append({"no": no, "ids": ids, "jogadas": 0, "rodas": rodas, "corpo": corpo,
		"buzinou": false, "t": 0.0, "y": 0.0, "vy": 0.0, "giro": 0.0, "vgiro": 0.0, "buraco": 0.3})


func _andar_caminhao(c: Dictionary, delta: float) -> void:
	var no: Node3D = c["no"]
	c["t"] += delta
	var antes := no.position
	c["parado"] = _fechada(no.position.x - 2.6)
	if not c["parado"]:  # carro entrando ou saindo do pátio: espera ele sair da frente
		no.position.x -= VELOCIDADE * delta
	var x := -no.position.x
	_balancar(c, delta)
	_girar_rodas(c, no.position - antes)
	if not c["buzinou"] and x > X_ARREMESSO - 9.0:
		c["buzinou"] = true
		(no.get_node("Buzina") as AudioStreamPlayer3D).play()
		LegendaSom.ouvir("buzina", no.global_position)
	var ids: Array = c["ids"]
	if c["jogadas"] < ids.size() and x > X_ARREMESSO + c["jogadas"] * 1.3:
		# num quadro lento o caminhão pula pra frente: a caixa sai do ponto certo da rua, não de onde ele foi parar
		_arremessar(str(ids[c["jogadas"]]), no, X_ARREMESSO + c["jogadas"] * 1.3)
		c["jogadas"] += 1
	if x > X_FIM:
		no.queue_free()
		caminhoes.erase(c)


## Tem carro na frente do caminhão? (`x` do mundo, no para-choque dele)
func _fechada(x: float) -> bool:
	if loja.drive != null and loja.drive.fecha_a_rua(x):
		return true
	if loja.patio == null or loja.vida == null or not loja.vida.ativa() or not loja.vida.montada():
		return false
	if loja.patio.fecha_a_rua(x):
		return true
	# rua estreita: a pista dele é a dos carros
	return loja.patio.faixa_da_rua() >= 0 and not loja.patio._tem_acostamento(clampf(x, -12.0, 12.0)) and loja.patio.carro_logo_a_frente(x)


## Levou uma vassourada e vai voar (Golpe): tudo que faltava entregar cai ali mesmo. Ninguém perde encomenda.
func caminhao_voou(no: Node3D) -> void:
	for c in caminhoes.duplicate():
		if c["no"] != no:
			continue
		for k in range(int(c["jogadas"]), (c["ids"] as Array).size()):
			_arremessar(str(c["ids"][k]), no, clampf(-no.position.x, -8.0, 8.0) + (k - int(c["jogadas"])) * 0.8)
		caminhoes.erase(c)


## Detalhes de roda de verdade, presos na roda (giram junto e mostram que ela está rodando): banda de
## rodagem em gomos, faixa branca no pneu e, na calota, três raios, cinco porcas e o miolo. O cilindro da
## roda tem o eixo no Y local; o lado de fora é o do sinal do Z dela no caminhão.
func _detalhar_roda(roda: Node3D) -> void:
	var fora := 1.0 if roda.position.z >= 0.0 else -1.0
	var det := Node3D.new()
	det.name = "Detalhes"
	roda.add_child(det)
	# banda de rodagem: gomos um pouco mais claros que o pneu, saltando da borda (8: sem parecer andar pra trás)
	for i in GOMOS_PNEU:
		var a := TAU * i / GOMOS_PNEU
		var g := _peca_roda(BoxMesh.new(), COR_GOMO)
		(g.mesh as BoxMesh).size = Vector3(0.09, 0.27, 0.05)
		g.position = Vector3(cos(a), 0, sin(a)) * (RAIO_RODA - 0.01)
		g.rotation.y = PI / 2.0 - a
		det.add_child(g)
	# faixa branca na lateral do pneu
	var faixa := _peca_roda(TorusMesh.new(), COR_FAIXA)
	(faixa.mesh as TorusMesh).inner_radius = 0.255
	(faixa.mesh as TorusMesh).outer_radius = 0.3
	(faixa.mesh as TorusMesh).rings = 24
	(faixa.mesh as TorusMesh).ring_segments = 6
	faixa.scale = Vector3(1, 0.12, 1)
	faixa.position.y = fora * 0.13
	det.add_child(faixa)
	# calota (fica um pouco pra fora do pneu): três raios, cinco porcas e o miolo
	var face := fora * 0.168
	for i in 3:
		var a := TAU * i / 3.0
		var raio := _peca_roda(BoxMesh.new(), COR_RAIO)
		(raio.mesh as BoxMesh).size = Vector3(0.06, 0.02, 0.15)
		raio.position = Vector3(cos(a), 0, sin(a)) * 0.095 + Vector3(0, face, 0)
		raio.rotation.y = PI / 2.0 - a
		det.add_child(raio)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var porca := _peca_roda(CylinderMesh.new(), COR_PORCA)
		var cm := porca.mesh as CylinderMesh
		cm.top_radius = 0.02
		cm.bottom_radius = 0.02
		cm.height = 0.03
		cm.radial_segments = 6
		cm.rings = 1
		porca.position = Vector3(cos(a), 0, sin(a)) * 0.13 + Vector3(0, face, 0)
		det.add_child(porca)
	var miolo := _peca_roda(CylinderMesh.new(), COR_MIOLO)
	var mm := miolo.mesh as CylinderMesh
	mm.top_radius = 0.045
	mm.bottom_radius = 0.05
	mm.height = 0.035
	mm.radial_segments = 12
	mm.rings = 1
	miolo.position.y = fora * 0.175
	det.add_child(miolo)


func _peca_roda(malha: PrimitiveMesh, cor: Color) -> MeshInstance3D:
	if not _mats_roda.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.85 if cor == COR_GOMO else 0.45
		m.metallic = 0.6 if cor == COR_PORCA else 0.0
		_mats_roda[cor] = m
	malha.material = _mats_roda[cor]
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## As rodas rolam no eixo do caminhão (o Z dele, de um lado ao outro), o quanto ele andou pra frente:
## andando pra trás, giram ao contrário. O eixo é o do caminhão, não o da roda (o cilindro da roda já
## vem deitado no modelo, então o eixo local dela não é o da rolagem).
func _girar_rodas(c: Dictionary, deslocamento: Vector3) -> void:
	var no: Node3D = c["no"]
	var frente := no.basis.x.normalized()  # o caminhão anda pro +X dele
	var eixo := Vector3(0, 0, 1)  # no espaço do caminhão (o pai das rodas)
	var angulo := -deslocamento.dot(frente) / RAIO_RODA
	for r in c["rodas"]:
		var roda := r as Node3D
		roda.basis = Basis(eixo, angulo) * roda.basis


## Mola amortecida: de vez em quando a rua dá um tranquinho e a carroceria quica de leve,
## subindo/descendo e inclinando pra frente e pra trás (as rodas ficam no chão).
func _balancar(c: Dictionary, delta: float) -> void:
	c["buraco"] -= delta
	if c["buraco"] <= 0.0:
		c["buraco"] = _rng.randf_range(0.25, 0.7)
		c["vy"] += _rng.randf_range(0.25, 0.45)
		c["vgiro"] += _rng.randf_range(-0.12, 0.12)
	var passo := minf(delta, 1.0 / 60.0)
	var resta := delta
	while resta > 0.0:  # passos curtos: a mola é dura
		var h := minf(passo, resta)
		c["vy"] += (-MOLA * c["y"] - AMORTECE * c["vy"]) * h
		c["y"] += c["vy"] * h
		c["vgiro"] += (-MOLA * c["giro"] - AMORTECE * c["vgiro"]) * h
		c["giro"] += c["vgiro"] * h
		resta -= h
	var y := clampf(c["y"], -0.05, 0.06)
	var giro := Transform3D(Basis(Vector3(0, 0, 1), clampf(c["giro"], -0.03, 0.03)), Vector3(0, y, 0))
	for p in c["corpo"]:
		(p["no"] as Node3D).transform = giro * (p["base"] as Transform3D)


## Entregador sentado na cabine, visto pelo vidro. Ele faz o gesto de arremessar quando joga a caixa.
func _motorista(caminhao: Node3D) -> void:
	var id := "funcionario_entregador" if ResourceLoader.exists(Visuais.caminho("personagem", "funcionario_entregador")) else "cliente_normal_3"
	var c := Visuais.caminho("personagem", id)
	if not ResourceLoader.exists(c):
		return
	var m: Node3D = (load(c) as PackedScene).instantiate()
	m.name = "Motorista"
	m.position = MOTORISTA
	m.rotation.y = PI / 2.0  # olhando pra frente (+X)
	m.scale = Vector3.ONE * 0.85
	caminhao.add_child(m)
	Visuais.animar(m, "parado")


## Fumacinha cinza saindo do escapamento, ficando pra trás enquanto ele anda.
func _fumaca(caminhao: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.name = "Fumaca"
	p.position = ESCAPAMENTO
	p.local_coords = false
	p.amount = 80
	p.lifetime = 1.4
	p.direction = Vector3(-1, 0.6, 0)
	p.spread = 18.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.9, 0)
	p.damping_min = 0.6
	p.damping_max = 1.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.1
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.35))
	curva.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = curva
	var cor := Gradient.new()
	cor.set_color(0, Color(0.42, 0.42, 0.45, 0.95))
	cor.set_color(1, Color(0.85, 0.85, 0.87, 0.0))
	p.color_ramp = cor
	var m := SphereMesh.new()
	m.radius = 0.2
	m.height = 0.4
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	caminhao.add_child(p)
	p.emitting = true


## Joga a caixa pela traseira, sem parar: herda a velocidade do caminhão, voa pra calçada girando.
func _arremessar(id: String, caminhao: Node3D, x: float) -> void:
	var origem := Vector3(-x, caminhao.position.y, caminhao.position.z) + Vector3(2.6, 1.5, -0.4)  # sai pela porta de trás do baú
	var vel := Vector3(-VELOCIDADE * 0.55 + _rng.randf_range(-0.8, 0.8), _rng.randf_range(2.6, 3.6),
		-_rng.randf_range(5.6, 6.8))
	var giro := Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6), _rng.randf_range(-9, 9))
	criar_caixa(id, origem, vel, giro)
	var motorista := caminhao.get_node_or_null("Motorista")
	if motorista != null:
		Visuais.animar(motorista, "interact-right", "parado")
	Eventos.avisar(Dados.t("entrega_chegou", {"nome": nome_caixa(id)}), "bom")


# --- Caixas -------------------------------------------------------------------------------

func criar_caixa(id: String, pos: Vector3, vel: Vector3, giro := Vector3.ZERO) -> CaixaEntrega:
	var letra := "p" if eh_ingrediente(id) else str(Dados.peca(id).get("caixa", "m"))
	var tam: Vector3 = TAMANHOS.get(letra, TAMANHOS["m"])
	if eh_ingrediente(id):
		tam *= 0.75
	elif eh_mercadoria(id):
		tam *= 0.8
	var cx := CaixaEntrega.new()
	cx.preparar(self, id, tam, letra)
	add_child(cx)
	cx.global_position = pos
	cx.rotation = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-PI, PI), 0) if vel != Vector3.ZERO else Vector3.ZERO
	cx.linear_velocity = vel
	cx.chao = Vector3(clampf(pos.x, -8.0, 8.0), 0.9, 9.5)
	cx.angular_velocity = giro
	caixas.append(cx)
	return cx


## O jogador abriu a caixa: o móvel vai pra mão pra ele colocar.
func abrir(cx: CaixaEntrega, j: Jogador) -> void:
	if not loja.construcao.pegar_novo(cx.id, j):
		return
	_puf(cx.global_position)
	caixas.erase(cx)
	cx.queue_free()


## Desistiu de montar: a caixa cai na frente dele.
func devolver(id: String) -> void:
	var j := loja.jogador
	var frente := -j.global_transform.basis.z
	frente.y = 0.0
	criar_caixa(id, j.global_position + frente.normalized() * 1.0 + Vector3(0, 0.9, 0), frente * 1.5 + Vector3(0, 1, 0))


## Montou: sai da lista de encomendas (o save é feito em layout_mudou).
func montada(id: String) -> void:
	Jogo.encomendas.erase(id)


func _puf(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 18
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -3, 0)
	p.scale_amount_min = 0.6
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.08
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#C89B62")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	add_child(p)
	p.global_position = pos
	var som := AudioStreamPlayer3D.new()
	som.stream = SonsGerados.som("puf")
	som.bus = "Efeitos"
	p.add_child(som)
	som.play()
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
