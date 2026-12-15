class_name Entregas
extends Node3D
## Encomendas de móveis: compra no computador, ~10 s depois um caminhãozinho passa na rua
## sem nem parar e arremessa a caixa na calçada, de qualquer jeito (inspiração: Totally Reliable Delivery).
## A caixa é física: quica, rola e faz barulho. O jogador abre a caixa e o móvel vai pra mão (Construcao).
## Encomenda não montada fica no save (Jogo.encomendas) e volta como caixa na calçada.

const ESPERA := 10.0  # segundos entre comprar e o caminhão passar
const Z_RUA := 15.2
const X_INICIO := -26.0
const X_FIM := 26.0
const VELOCIDADE := 8.0
const X_ARREMESSO := 0.6  # onde ele joga a primeira caixa (mais caixas: um pouco depois cada)
const TAMANHOS := {"p": Vector3(0.47, 0.48, 0.55), "m": Vector3(0.72, 0.72, 0.8), "g": Vector3(1.02, 1.02, 1.1),
	"tv": Vector3(1.12, 0.77, 0.35), "alta": Vector3(0.57, 1.32, 0.65)}
const RAIO_RODA := 0.48  # rodas do caminhão da Marin (assets/modelos/veiculos/caminhao.glb)
const RAIO_DETALHE := 0.4  # os detalhes da roda foram medidos numa roda de 0,4: crescem junto
const GOMOS_PNEU := 8
const COR_GOMO := Color("#3B414D")
const COR_FAIXA := Color("#E9E4D8")
const COR_RAIO := Color("#C27A22")
const COR_PORCA := Color("#9AA0AA")
const COR_MIOLO := Color("#F4EDDC")
var _mats_roda := {}
const ESCAPAMENTO := Vector3(-2.55, 0.32, 0.62)  # embaixo da traseira do baú
const MOTORISTA := Vector3(1.15, 0.62, 0.45)  # no banco do motorista (se o modelo vier sem um sentado)
const TRASEIRA := Vector3(-2.8, 1.5, -0.4)  # porta de trás do baú, de onde a caixa sai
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
		criar_caixa(str(id), Vector3(2.2 + (i % 3) * 1.1, 0.6, 9.0 + int(i / 3) * 1.1), Vector3.ZERO)
		i += 1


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
	var no := Node3D.new()
	no.name = "Caminhao"
	var modelo: Node3D
	var c := Visuais.caminho("veiculo", "caminhao")
	if ResourceLoader.exists(c):
		modelo = (load(c) as PackedScene).instantiate()  # sem mesclar: as rodas giram
	else:
		modelo = Visuais.placeholder(Vector3(1.9, 2.6, 4.9), {"cor": Color("#E8792A")})
	modelo.rotation.y = PI / 2.0  # a Marin modela de frente pro +Z; aqui ele anda pro +X
	modelo.name = "Modelo"
	no.add_child(modelo)
	Visuais.aplicar_vidros(modelo)
	# o modelo novo já traz o motorista sentado na cabine; sem ele, entra o NPC
	if modelo.find_children("*", "Skeleton3D", true, false).is_empty():
		_motorista(no)
	add_child(no)
	no.position = Vector3(X_INICIO, 0, Z_RUA)
	var motor := AudioStreamPlayer3D.new()
	motor.stream = SonsGerados.som("motor")
	motor.unit_size = 6.0
	motor.volume_db = -6.0
	no.add_child(motor)
	motor.play()
	var buzina := AudioStreamPlayer3D.new()
	buzina.name = "Buzina"
	buzina.stream = SonsGerados.som("buzina")
	buzina.unit_size = 10.0
	no.add_child(buzina)
	var rodas: Array = []
	for nome in ["roda_*", "aro_*", "cubo_*"]:
		rodas.append_array(modelo.find_children(nome, "Node3D", false, false))
	for r in modelo.find_children("roda_*", "Node3D", false, false):
		_detalhar_roda(r as Node3D)
	# a carroceria balança sobre as rodas: tudo do modelo que não é roda
	var corpo: Array = []
	for f in modelo.get_children():
		if f is Node3D and not rodas.has(f):
			corpo.append({"no": f, "base": (f as Node3D).transform})
	_fumaca(no)
	caminhoes.append({"no": no, "ids": ids, "jogadas": 0, "rodas": rodas, "corpo": corpo,
		"buzinou": false, "t": 0.0, "y": 0.0, "vy": 0.0, "giro": 0.0, "vgiro": 0.0, "buraco": 0.3})


func _andar_caminhao(c: Dictionary, delta: float) -> void:
	var no: Node3D = c["no"]
	c["t"] += delta
	var antes := no.position
	no.position.x += VELOCIDADE * delta
	_balancar(c, delta)
	_girar_rodas(c, no.position - antes)
	if not c["buzinou"] and no.position.x > X_ARREMESSO - 9.0:
		c["buzinou"] = true
		(no.get_node("Buzina") as AudioStreamPlayer3D).play()
	var ids: Array = c["ids"]
	if c["jogadas"] < ids.size() and no.position.x > X_ARREMESSO + c["jogadas"] * 1.3:
		_arremessar(str(ids[c["jogadas"]]), no)
		c["jogadas"] += 1
	if no.position.x > X_FIM:
		no.queue_free()
		caminhoes.erase(c)


## Detalhes de roda de verdade, presos na roda (giram junto e mostram que ela está rodando): banda de
## rodagem em gomos, faixa branca no pneu e, na calota, três raios, cinco porcas e o miolo. O cilindro da
## roda tem o eixo no Y local (no modelo, o X: de um lado ao outro); o lado de fora é o do sinal do X dela.
func _detalhar_roda(roda: Node3D) -> void:
	var fora := 1.0 if roda.position.x >= 0.0 else -1.0
	if roda.basis.y.x < 0.0:
		fora = -fora  # o Y local da roda aponta pro outro lado
	var det := Node3D.new()
	det.name = "Detalhes"
	det.scale = Vector3.ONE * (RAIO_RODA / RAIO_DETALHE)
	roda.add_child(det)
	# banda de rodagem: gomos um pouco mais claros que o pneu, saltando da borda (8: sem parecer andar pra trás)
	for i in GOMOS_PNEU:
		var a := TAU * i / GOMOS_PNEU
		var g := _peca_roda(BoxMesh.new(), COR_GOMO)
		(g.mesh as BoxMesh).size = Vector3(0.09, 0.27, 0.05)
		g.position = Vector3(cos(a), 0, sin(a)) * (RAIO_DETALHE - 0.01)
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


## As rodas rolam no eixo delas (o X do modelo, de um lado ao outro), o quanto o caminhão andou pra frente:
## andando pra trás, giram ao contrário. O eixo é o do modelo (o pai das rodas), não o da roda.
func _girar_rodas(c: Dictionary, deslocamento: Vector3) -> void:
	var no: Node3D = c["no"]
	var frente := no.basis.x.normalized()  # o caminhão anda pro +X dele (o +Z do modelo)
	var eixo := Vector3(1, 0, 0)
	var angulo := deslocamento.dot(frente) / RAIO_RODA  # girando no +X do modelo, o topo da roda vai pro +Z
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
	var giro := Transform3D(Basis(Vector3(1, 0, 0), clampf(c["giro"], -0.03, 0.03)), Vector3(0, y, 0))
	for p in c["corpo"]:
		(p["no"] as Node3D).transform = giro * (p["base"] as Transform3D)


## Entregador sentado na cabine, visto pelo vidro. Ele faz o gesto de arremessar quando joga a caixa.
func _motorista(caminhao: Node3D) -> void:
	var id := "entregador" if Visuais.existe("personagem", "entregador") else "cliente_normal_3"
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
func _arremessar(id: String, caminhao: Node3D) -> void:
	var origem := caminhao.position + TRASEIRA  # sai pela porta de trás do baú
	var vel := Vector3(VELOCIDADE * 0.55 + _rng.randf_range(-0.8, 0.8), _rng.randf_range(2.6, 3.6),
		-_rng.randf_range(5.6, 6.8))
	var giro := Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6), _rng.randf_range(-9, 9))
	criar_caixa(id, origem, vel, giro)
	var motorista := caminhao.get_node_or_null("Motorista")
	if motorista != null:
		Visuais.animar(motorista, "interact-right", "parado")
	Eventos.avisar(Dados.t("entrega_chegou", {"nome": loja.construcao.nome_peca(id)}), "bom")


# --- Caixas -------------------------------------------------------------------------------

func criar_caixa(id: String, pos: Vector3, vel: Vector3, giro := Vector3.ZERO) -> CaixaEntrega:
	var tam: Vector3 = TAMANHOS.get(str(Dados.peca(id).get("caixa", "m")), TAMANHOS["m"])
	var cx := CaixaEntrega.new()
	cx.preparar(self, id, tam, str(Dados.peca(id).get("caixa", "m")))
	add_child(cx)
	cx.global_position = pos
	cx.rotation = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-PI, PI), 0) if vel != Vector3.ZERO else Vector3.ZERO
	cx.linear_velocity = vel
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
	p.add_child(som)
	som.play()
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
