class_name CaixaEntrega
extends RigidBody3D
## Caixa de papelão com um móvel dentro. Física de verdade: quica, rola e bate fazendo barulho.
## Mirar e apertar a ação abre a caixa e o móvel vai pra mão (pra colocar onde quiser).

const INTERVALO_SOM := 0.12

var entregas: Entregas
var id := ""
var _som: AudioStreamPlayer3D
var _etiqueta: Label3D
var _ultimo_som := -1.0
var _vel_antes := Vector3.ZERO
var _altura_etiqueta := 0.75
var chao := Vector3(0, 0.9, 9.5)  # calçada da loja: pra onde ela volta se cair pra fora do mundo


func preparar(p_entregas: Entregas, p_id: String, tam: Vector3, letra: String) -> void:
	entregas = p_entregas
	_altura_etiqueta = tam.y / 2.0 + 0.3
	id = p_id
	name = "Caixa_" + p_id
	collision_layer = 1 | 2  # o jogador esbarra e mira nela
	collision_mask = 1
	mass = 8.0
	continuous_cd = true  # jogada com força, num quadro lento ela atravessava o chão
	var fis := PhysicsMaterial.new()
	fis.friction = 0.8
	fis.bounce = 0.3
	physics_material_override = fis
	contact_monitor = true
	max_contacts_reported = 4
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	forma.shape = b
	add_child(forma)
	var v := Visuais.modelo("entrega", "caixa_" + letra, "", tam, {"cor": Color("#C89B62")})
	v.position.y = -tam.y / 2.0  # o modelo tem o pivô na base; o corpo, no meio
	add_child(v)
	_etiqueta = Label3D.new()
	var etiqueta := _etiqueta
	etiqueta.text = entregas.nome_caixa(id)
	Dados.idioma_mudou.connect(func(): etiqueta.text = entregas.nome_caixa(id))
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.top_level = true  # não gira junto com a caixa rolando
	etiqueta.font_size = 40
	etiqueta.outline_size = 10
	etiqueta.pixel_size = 0.0036
	etiqueta.no_depth_test = false
	add_child(etiqueta)
	_som = AudioStreamPlayer3D.new()
	_som.stream = SonsGerados.som("caixa_batendo")
	_som.unit_size = 5.0
	_som.bus = "Efeitos"
	add_child(_som)
	body_entered.connect(_bateu)


func _physics_process(_delta: float) -> void:
	if position.y < -1.0:
		position = chao
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
	_etiqueta.global_position = global_position + Vector3(0, _altura_etiqueta, 0)
	# só a caixa de perto diz o nome: num monte delas as letras se embolavam
	var cam := get_viewport().get_camera_3d()
	_etiqueta.visible = cam == null or cam.global_position.distance_to(_etiqueta.global_position) < 3.2
	_vel_antes = linear_velocity


func _bateu(_outro: Node) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	var forca := _vel_antes.length()
	if forca < 0.8 or agora - _ultimo_som < INTERVALO_SOM:
		return
	_ultimo_som = agora
	_som.volume_db = linear_to_db(clampf(forca / 6.0, 0.25, 1.0)) + 2.0
	_som.pitch_scale = randf_range(0.85, 1.15)
	_som.play()
	LegendaSom.ouvir("caixa_batendo", global_position)


func acao(j: Jogador) -> String:
	if Entregas.eh_ingrediente(id):
		if j.mao_vazia() or (j.segura("caixa") and j.pode_empilhar_caixa()):
			return Dados.t("acao_pegar_caixa", {"ing": entregas.nome_caixa(id).to_lower()})
		return Dados.t("acao_mao_cheia")
	if Entregas.eh_mercadoria(id) and j.mao_vazia():
		return Dados.t("vj_acao_pegar_caixa", {"forn": entregas.nome_caixa(id)})
	if not j.mao_vazia():
		return "!" + Dados.t("acao_mao_cheia").trim_prefix("!")
	return Dados.t("acao_abrir_caixa", {"nome": entregas.loja.construcao.nome_peca(id)})


func interagir(j: Jogador) -> void:
	if Entregas.eh_ingrediente(id):
		entregas.pegar_ingrediente(self, j)
		return
	if Entregas.eh_mercadoria(id):
		entregas.pegar_mercadoria(self, j)
		return
	if j.mao_vazia():
		entregas.abrir(self, j)
