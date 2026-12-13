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
const TAMANHOS := {"p": Vector3(0.44, 0.45, 0.46), "m": Vector3(0.64, 0.65, 0.66), "g": Vector3(0.9, 0.91, 0.92)}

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
	if Dados.peca(id).is_empty() or not Jogo.gastar(preco(id), "compras"):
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
	for nome in ["roda*", "calota*"]:
		rodas.append_array(no.find_children(nome, "Node3D", true, false))
	caminhoes.append({"no": no, "ids": ids, "jogadas": 0, "rodas": rodas, "buzinou": false, "t": 0.0})


func _andar_caminhao(c: Dictionary, delta: float) -> void:
	var no: Node3D = c["no"]
	c["t"] += delta
	no.position.x += VELOCIDADE * delta
	no.position.y = absf(sin(c["t"] * 13.0)) * 0.035  # sacolejando
	no.rotation.x = sin(c["t"] * 9.0) * 0.015
	for r in c["rodas"]:
		(r as Node3D).rotate_object_local(Vector3(0, 0, 1), -VELOCIDADE / 0.3 * delta)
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


## Joga a caixa pela traseira, sem parar: herda a velocidade do caminhão, voa pra calçada girando.
func _arremessar(id: String, caminhao: Node3D) -> void:
	var origem := caminhao.position + Vector3(-1.3, 1.7, -0.5)
	var vel := Vector3(VELOCIDADE * 0.55 + _rng.randf_range(-0.8, 0.8), _rng.randf_range(2.6, 3.6),
		-_rng.randf_range(5.6, 6.8))
	var giro := Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6), _rng.randf_range(-9, 9))
	criar_caixa(id, origem, vel, giro)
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
