class_name MotoJogador
extends StaticBody3D
## A moto do jogador (pedido do Diego: andar a pé pela cidade é um porre). Fica parada na calçada;
## "Subir na moto" e o jogador pilota: frente/trás acelera e freia, os lados viram o guidão. Olhar não vira a moto.
## Não entra na loja: na porta ela para. "Descer da moto" deixa ela onde estiver.
## Números em data/config.json → "moto".
##
## Dar grau: no gás, um puxão rápido pra trás levanta a frente; puxar sobe, empurrar desce, soltar cai. Puxar sem vir
## do gás (ou devagar, ou com parede perto) continua sendo o freio; Espaço / gatilho esquerdo freia sempre. A conta e
## o porquê estão no GrauMoto.
##
## Três estados: PILOTADA (vai presa no corpo do jogador, que é quem colide), ASSENTANDO (acabou de ser largada: gravidade em
## cada roda, mola, o embalo que sobrou e o descanso lateral) e ESTACIONADA (quieta, só confere de vez em quando se o chão
## continua lá). As rodas e a mola são da SuspensaoMoto; o corpo do jogador nunca conta como chão (Chao).
##
## Cada coisa no seu nó: a direção da moto é o giro do corpo do jogador; `_apoio` segue a rua (altura e rampa); `_inclina` deita na curva; `_empina` levanta
## a frente em volta do eixo da roda de trás; `_direcao` é o guidão com a roda da frente; cada roda gira no próprio pivô; a câmera (olhos ou CameraJogo) só acompanha.

const PARADA := Vector3(-5.6, 0, 11.7)  # calçada, do outro lado da porta (a do entregador fica à direita)
const RAIO_RODA := 0.2
const ENTRE_EIXOS := 0.98
const G := 9.8
const NA_FRENTE := Vector3(0, 0, -0.35)  # da moto pro corpo do jogador: o banco fica embaixo dos olhos
const OLHO := Vector3(0, 1.42, 0.02)  # olhos de quem está sentado: vê a rua por cima do guidão
const BANCO := Vector3(0, 0.66, 0.17)  # onde o quadril apoia, no espaço da moto
const NA_MANOPLA := Vector3(0, -0.014, -0.009)  # do punho ao meio da borracha
const EIXO_GUIDAO := Vector3(0, 0, -0.42)
const GUIDAO := ["guidao", "manopla_", "farol", "roda_frente", "paralama_frente"]  # o que vira junto
const TEMPO_SUBIR := 0.5
const APOIO := Vector3(0, 0.204, 0.49)  # eixo da roda de trás: o grau gira aqui, e o pneu continua encostado no chão
const FREIO := "freio_moto"
const LUZ_ACESA := Color("#FF4A32")
const DESCANSO := 0.085  # rad: parada, ela deita um tiquinho pra esquerda, em cima do descanso
const PE_DO_DESCANSO := Vector3(-0.27, 0, 0.1)  # onde o descanso pisa
const DOBRA_DO_DESCANSO := Vector3(-0.1, 0.2, 0.06)  # onde ele prende na moto

enum Estado { PILOTADA, ASSENTANDO, ESTACIONADA }

var loja: Node = null
var piloto: Jogador = null
var velocidade := 0.0  # m/s pra frente (negativo = ré); depois da batida é a de verdade
var inclinacao := 0.0  # rad, positivo = pra direita
var guidao := 0.0  # rad, positivo = pra direita
var freando := false
var transicao := 1.0  # 0 a 1: subindo na moto
var _giro := 0.0  # rad/s, positivo = virando pra direita
var _vel_inclina := 0.0
var _gas := 0.0
var _parada_re := 0.0  # s segurando pra trás depois de parar: aí engata a ré
var estado := Estado.ASSENTANDO
var suspensao := SuspensaoMoto.new()
var _embalo := 0.0  # m/s que sobraram quando desceu andando
var _vigia := 0.0  # s até conferir o chão de novo
var _quieta := 0.0  # s sossegada
var _voava := false
var _descanso: MeshInstance3D
var _pe := 0.0  # 1 = descanso no chão, 0 = recolhido
var _v_antes := 0.0
var _acel := 0.0  # m/s², alisada
var _tremor := 0.0  # fase do motor
var _luz_freio: MeshInstance3D
var _fumaca: CPUParticles3D
var _freou := false
var _visual: Node3D
var _apoio: Node3D
var _escora: Node3D  # a deitadinha de quem está no descanso
var _inclina: Node3D
var _empina: Node3D
var _direcao: Node3D
var grau := GrauMoto.new()
var tempo_recorde := 0.0  # s que o velocímetro ainda comemora o recorde novo
var _quica := 0.0  # 0 a 1: a batida da roda da frente nos olhos
var _no_ar := 0.0  # s sem encostar no chão
var _roda_solta := 0.0  # m/s da roda da frente no ar
var _rodas: Array = []
var _eixo_y: Array[float] = []  # altura do eixo de cada roda no modelo
var _punhos := {}  # "esquerdo"/"direito" -> Node3D no guidão
var _maos: MaosGuidao  # as mãos no guidão, só nos olhos
var _forma: CollisionShape3D
var _corpo_no_piloto: CollisionShape3D  # o comprimento da moto na colisão enquanto anda
var _sons := {}
var _de_onde := Transform3D()


static func cfg() -> Dictionary:
	return Dados.cfg("moto", {})


func _ready() -> void:
	name = "MotoJogador"
	collision_layer = 2  # mira; não trava ninguém
	collision_mask = 0
	_forma = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.7, 1.1, 1.5)
	_forma.shape = b
	_forma.position.y = 0.55
	add_child(_forma)
	_apoio = Node3D.new()
	_apoio.name = "Apoio"
	add_child(_apoio)
	_escora = Node3D.new()
	_escora.name = "Escora"
	_apoio.add_child(_escora)
	_inclina = Node3D.new()  # o ponto de apoio é o chão: deita em cima do pneu
	_inclina.name = "Inclina"
	_escora.add_child(_inclina)
	var c := "res://assets/modelos/veiculos/moto.glb"
	_visual = (load(c) as PackedScene).instantiate() if ResourceLoader.exists(c) \
		else Visuais.placeholder(Vector3(0.63, 1.06, 1.48), {"cor": Color("#E4572E")})
	_empina = Node3D.new()
	_empina.name = "Empina"
	_empina.position = APOIO
	_inclina.add_child(_empina)
	_empina.add_child(_visual)
	_visual.position = -APOIO
	_direcao = Node3D.new()
	_direcao.name = "Guidao"
	_direcao.position = EIXO_GUIDAO
	_visual.add_child(_direcao)
	_montar_partes()
	for r: Node3D in _rodas:
		_eixo_y.append(r.position.y)
	_descanso = MeshInstance3D.new()
	_descanso.name = "Descanso"
	var haste := CylinderMesh.new()
	haste.top_radius = 0.013
	haste.bottom_radius = 0.02
	haste.height = 1.0
	haste.radial_segments = 8
	haste.rings = 0
	_descanso.mesh = haste
	_descanso.material_override = Visuais.material(Color("#4A4A55"))
	_descanso.visible = false
	add_child(_descanso)
	for lado in {"esquerdo": -1.0, "direito": 1.0}:
		var p := Node3D.new()
		p.name = "Punho_" + lado
		p.position = Vector3(0.245 * (-1.0 if lado == "esquerdo" else 1.0), 1.02, -0.345) - EIXO_GUIDAO
		_direcao.add_child(p)
		_punhos[lado] = p
	_por_fumaca()
	_maos = MaosGuidao.criar({"esquerdo": _punhos["esquerdo"].position + NA_MANOPLA, "direito": _punhos["direito"].position + NA_MANOPLA})
	_direcao.add_child(_maos)
	_maos.visible = false
	_criar_freio()
	grau.subiu.connect(_subiu_no_grau)
	grau.perdeu.connect(_perdeu_o_grau)
	grau.pousou.connect(_pousou_do_grau)
	_vestir()
	Eventos.desbloqueio.connect(func(_t, _i): _vestir())
	estacionar()


## O baú de entrega acompanha o pedido na moto.
func _vestir() -> void:
	if _visual != null and _direcao != null:
		var levando: bool = loja is Loja and loja.delivery != null and loja.delivery.pessoal.get("estado") == "rua"
		MelhoriasMoto.vestir(_visual, levando, _direcao, EIXO_GUIDAO)
		if levando and not Jogo.tem("equipamento", "moto_bau") and not Jogo.tem("equipamento", "moto_bau_grande"):
			MelhoriasMoto._por(_visual.get_node("Melhorias"), "mochila_termica", MelhoriasMoto.NO_BAGAGEIRO)


## Velocidade máxima, em m/s: o motor preparado dá metade do ganho das entregas (na rua, mais que isso não faz curva).
static func vel_max() -> float:
	return float(cfg().get("velocidade_max", 16.0)) * (1.0 + (Jogo.efeito("moto_velocidade", 1.0) - 1.0) * 0.5)


## A lanterna acesa: só existe depois da primeira freada e só aparece freando (apagada, é a do próprio modelo).
func _acender_freio(sim: bool) -> void:
	if _luz_freio == null:
		if not sim:
			return
		var disco := CylinderMesh.new()
		disco.top_radius = 0.046
		disco.bottom_radius = 0.046
		disco.height = 0.02
		disco.radial_segments = 14
		disco.rings = 0
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = LUZ_ACESA
		_luz_freio = MeshInstance3D.new()
		_luz_freio.name = "LuzFreio"
		_luz_freio.mesh = disco
		_luz_freio.material_override = mat
		_luz_freio.position = Vector3(0, 0.4216, 0.748)
		_luz_freio.rotation.x = PI / 2.0
		_luz_freio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(_luz_freio)
	_luz_freio.visible = sim


## A fumacinha do escapamento, só com alguém em cima e devagar.
func _por_fumaca() -> void:
	if Graficos.qualidade == "desempenho":
		return
	_fumaca = CPUParticles3D.new()
	_fumaca.name = "Fumaca"
	_fumaca.emitting = false
	_fumaca.amount = 7
	_fumaca.lifetime = 0.8
	_fumaca.direction = Vector3(-0.15, 0.25, 1.0)
	_fumaca.spread = 12.0
	_fumaca.initial_velocity_min = 0.35
	_fumaca.initial_velocity_max = 0.7
	_fumaca.gravity = Vector3(0, 0.35, 0)
	_fumaca.scale_amount_min = 0.7
	_fumaca.scale_amount_max = 1.2
	var cresce := Curve.new()
	cresce.max_value = 2.0
	cresce.add_point(Vector2(0, 0.35))
	cresce.add_point(Vector2(1, 1.5))
	_fumaca.scale_amount_curve = cresce
	var some := Gradient.new()
	some.set_color(0, Color(0.86, 0.87, 0.9, 0.34))
	some.set_color(1, Color(0.92, 0.93, 0.95, 0.0))
	_fumaca.color_ramp = some
	var bola := GradientTexture2D.new()
	bola.width = 32
	bola.height = 32
	bola.fill = GradientTexture2D.FILL_RADIAL
	bola.fill_from = Vector2(0.5, 0.5)
	bola.fill_to = Vector2(0.5, 0.0)
	var miolo := Gradient.new()
	miolo.set_color(0, Color.WHITE)
	miolo.set_color(1, Color(1, 1, 1, 0))
	bola.gradient = miolo
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = bola
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.13
	q.material = mat
	_fumaca.mesh = q
	_fumaca.position = Vector3(-0.15, 0.19, 0.69)
	_visual.add_child(_fumaca)


## Tudo que é só de ver andando: o peso que vai e volta, o motor tremendo, a luz do freio, a fumaça e o descanso subindo.
func _dar_vida(j: Jogador, delta: float) -> void:
	_acel = lerpf(_acel, clampf((velocidade - _v_antes) / maxf(delta, 0.001), -14.0, 14.0), 1.0 - exp(-12.0 * delta))
	_v_antes = velocidade
	suspensao.transferir(_acel)
	_tremor = fposmod(_tremor + delta * (70.0 + 5.0 * absf(velocidade)), TAU)
	var treme := 0.0 if Acesso.calma else 0.0022 * clampf(1.0 - absf(velocidade) / 5.0, 0.25, 1.0) * (1.0 + 0.5 * maxf(_gas, 0.0))
	_visual.position = -APOIO + Vector3(cos(_tremor) * treme * 0.4, sin(_tremor) * treme, 0)
	_acender_freio(freando)
	if _fumaca != null:
		_fumaca.emitting = transicao >= 1.0 and absf(velocidade) < 7.0
	if freando and velocidade > 7.0 and _gas < -0.8 and not _freou and Graficos.qualidade != "desempenho":
		Efeitos.rajada(loja, j.global_position + j.global_basis.z * 0.85 + Vector3(0, 0.05, 0), Efeitos.COR_POEIRA, 9, 0.1, 1.1, -0.6, 0.5)
	_freou = freando
	if _pe > 0.0:
		_pe = move_toward(_pe, 0.0, delta * 4.5)
		_por_descanso(j.get_world_3d().direct_space_state)


## Freio de trás no teclado e no controle (no toque, puxar sem vir do gás já freia).
static func _criar_freio() -> void:
	if InputMap.has_action(FREIO):
		return
	InputMap.add_action(FREIO, 0.15)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_SPACE
	InputMap.action_add_event(FREIO, tecla)
	var gatilho := InputEventJoypadMotion.new()
	gatilho.axis = JOY_AXIS_TRIGGER_LEFT
	gatilho.axis_value = 1.0
	InputMap.action_add_event(FREIO, gatilho)


## 45 pecinhas viram 4 malhas: o corpo, o guidão e as duas rodas, que giram cada uma no seu eixo.
func _montar_partes() -> void:
	for lado in ["roda_frente", "roda_tras"]:
		var partes := _visual.find_children(lado + "*", "MeshInstance3D", true, false)
		if partes.is_empty():
			continue
		var roda := montar_roda(_visual, partes)
		if lado == "roda_frente":
			var onde := roda.position
			_visual.remove_child(roda)
			_direcao.add_child(roda)
			roda.position = onde - EIXO_GUIDAO
		_rodas.append(roda)
	var todas := _visual.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.name != "Roda")
	var frente := todas.filter(func(m): return GUIDAO.any(func(g): return str(m.name).begins_with(g)))
	var resto := todas.filter(func(m): return not m in frente)
	if resto.size() > 1:
		Visuais.juntar(_visual, resto, "Corpo")
	if not frente.is_empty():
		var junto := Visuais.juntar(_visual, frente, "Frente")
		_visual.remove_child(junto)
		_direcao.add_child(junto)
		junto.position = -EIXO_GUIDAO


## Um pivô no eixo da roda, sem giro nenhum (o X dele é o eixo da roda), com a malha dela dentro. O pneu do modelo
## vem deitado de lado: girar a malha no X dela fazia a roda rodopiar como moeda.
static func montar_roda(raiz: Node3D, partes: Array) -> Node3D:
	var roda := Node3D.new()
	roda.name = "EixoRoda"
	raiz.add_child(roda)
	roda.position = Visuais._transform_ate(partes[0], raiz).origin
	for p: MeshInstance3D in partes:
		p.owner = null
		var xf := Visuais._transform_ate(p, raiz)
		p.get_parent().remove_child(p)
		roda.add_child(p)
		p.transform = Transform3D(Basis(), -roda.position) * xf
	Visuais.juntar(roda, partes, "Roda")
	return roda


## Rodou `metros` pra frente (-Z): sem patinar.
static func girar_roda(roda: Node3D, metros: float) -> void:
	roda.rotation.x = wrapf(roda.rotation.x - metros / RAIO_RODA, -PI, PI)


## Volta pra vaga (começo do dia).
func estacionar() -> void:
	if piloto != null:
		descer()
	position = PARADA if loja == null or loja.patio == null else loja.patio.vaga_da_moto(PARADA)
	rotation = Vector3(0, -PI / 2.0, 0)
	_zerar()
	suspensao.por_em(global_position.y if is_inside_tree() else PARADA.y)
	_escora.rotation.z = DESCANSO
	_largar(0.0)


func _zerar() -> void:
	velocidade = 0.0
	_giro = 0.0
	_gas = 0.0
	_vel_inclina = 0.0
	_parada_re = 0.0
	freando = false
	grau.zerar()
	_empina.rotation.x = 0.0
	_quica = 0.0
	_v_antes = 0.0
	_acel = 0.0
	_visual.position = -APOIO
	_acender_freio(false)
	if _fumaca != null:
		_fumaca.emitting = false


func acao(j: Jogador) -> String:
	if piloto == j:
		return Dados.t("acao_descer_moto") if absf(velocidade) < 3.0 else ""  # andando não desce (e a tela fica limpa)
	if loja is Loja and loja.delivery != null and loja.delivery.cabe_na_moto(j):
		return Dados.t("rota_guardar")
	if not j.mao_vazia():
		return "!" + Dados.t("aviso_moto_mao")
	return Dados.t("acao_subir_moto")


func interagir(j: Jogador) -> void:
	if piloto == j:
		descer()
	elif loja is Loja and loja.delivery != null and loja.delivery.cabe_na_moto(j):
		loja.delivery.carregar_moto(j)
	elif j.mao_vazia():
		subir(j)


func subir(j: Jogador) -> void:
	_maos.atualizar_roupa()
	piloto = j
	j.moto = self
	estado = Estado.PILOTADA
	collision_layer = 0
	inclinacao = -_escora.rotation.z  # sai do descanso com a mola da inclinação, sem pulo
	_escora.rotation.z = 0.0
	_inclina.rotation.z = -inclinacao
	var olho_antes := j.camera.global_position
	var giro_antes := j.rotation.y
	_de_onde = j.global_transform
	var na_moto := global_transform * Transform3D(Basis(), -NA_FRENTE)
	# na altura das rodas: com a moto na calçada e o jogador na rua, ele não entra no meio-fio
	j.global_position = Vector3(na_moto.origin.x, maxf(j.global_position.y, suspensao.altura() + 0.02), na_moto.origin.z)
	j.rotation.y = rotation.y
	# a moto vai junto, embaixo da câmera: dá pra ver o guidão
	get_parent().remove_child(self)
	j.add_child(self)
	transform = Transform3D(Basis.IDENTITY, NA_FRENTE)
	_corpo_no_piloto = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.4
	_corpo_no_piloto.shape = cap
	_corpo_no_piloto.rotation.x = PI / 2.0
	_corpo_no_piloto.position = NA_FRENTE + Vector3(0, 0.42, 0)
	j.add_child(_corpo_no_piloto)
	_zerar()
	_maos.visible = false
	# passa a perna: a câmera (ou o corpo, nas vistas de cima) vai de onde estava até o banco
	transicao = 0.0
	j.camera.position = j.to_local(olho_antes)
	j.olhar_moto = Vector2(wrapf(giro_antes - j.rotation.y, -PI, PI), 0.0)
	var tw := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "transicao", 1.0, TEMPO_SUBIR)
	tw.tween_property(j.camera, "position", OLHO, TEMPO_SUBIR)
	tw.tween_property(j, "olhar_moto", Vector2.ZERO, TEMPO_SUBIR)
	for id in ["moto_lenta", "moto_motor", "moto_vento"]:
		if not _sons.has(id):
			_sons[id] = Som.criar_laco(id, "Moto_" + id)
			add_child(_sons[id])
	Visuais.tocar("moto_ligar", -4.0)
	Eventos.avisar(Dados.t("aviso_moto_subiu"))
	if not Jogo.contadores.has("grau_recorde"):
		Eventos.avisar(Dados.t("aviso_moto_grau_toque" if Jogo.usar_toque() else "aviso_moto_grau"))


func descer() -> void:
	if piloto == null:
		return
	var j := piloto
	var xf := global_transform
	var assento := j.global_transform
	j.remove_child(self)
	loja.add_child(self)
	piloto = null
	j.moto = null
	if is_instance_valid(_corpo_no_piloto):
		_corpo_no_piloto.free()
	# sai exatamente de onde estava andando: quem põe no chão é a gravidade, roda por roda (_repousar)
	global_transform = Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), xf.origin)
	if absf(xf.origin.y - suspensao.altura()) > 0.35:  # largada no ar: cai dali
		suspensao.por_em(xf.origin.y)
	var embalo := velocidade
	# a frente de quem olhava pro lado continua sendo pra onde olhava
	j.rotation.y += j.olhar_moto.x
	j.olhar_moto = Vector2.ZERO
	j.camera.rotation = Vector3(j.camera.rotation.x, 0, 0)
	j.camera.fov = Jogador.FOV
	var olho_antes := j.camera.global_position
	_zerar()
	_escora.rotation.z = -inclinacao
	_inclina.rotation.z = 0.0
	inclinacao = 0.0
	guidao = 0.0
	_maos.visible = false
	transicao = 1.0
	_largar(embalo)
	for s in _sons.values():
		(s as Node).queue_free()
	_sons.clear()
	j.velocity = Vector3.ZERO
	j.global_position = _onde_descer(j, global_transform)
	# desce de verdade: a vista (e o corpo) vai do banco até o chão do lado
	j.camera.position = j.to_local(olho_antes)
	j.create_tween().tween_property(j.camera, "position", Jogador.OLHO, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if loja != null and loja.get("camera_jogo") != null:
		loja.camera_jogo.desceu_da_moto(assento)


# --- Parada: o mundo segura a moto ---------------------------------------------------------------

## Ninguém mais manda nela: daqui pra frente é gravidade, chão e descanso.
func _largar(embalo: float) -> void:
	estado = Estado.ASSENTANDO
	_embalo = clampf(embalo, -3.0, 3.0)
	_quieta = 0.0
	collision_layer = 2
	_mostrar_apoio(0.0)


func _physics_process(delta: float) -> void:
	if piloto != null or not is_inside_tree():
		return
	if has_meta("voando"):  # uma vassourada mandou ela pro céu (VooVeiculo): volta sozinha, de paraquedas
		_descanso.visible = false
		_pe = 0.0
		_voava = true
		return
	if _voava:
		_voava = false
		_largar(0.0)
	if estado == Estado.ESTACIONADA:
		_vigia -= delta
		if _vigia <= 0.0:
			_vigia = 0.4
			_conferir()
		return
	_repousar(delta)


func _repousar(delta: float) -> void:
	var espaco := get_world_3d().direct_space_state
	if absf(_embalo) > 0.01:
		var anda := -global_basis.z * _embalo * delta
		var livre := _cabe_andar(espaco, anda)
		global_position += anda * livre
		for r: Node3D in _rodas:
			girar_roda(r, _embalo * delta * livre)
		_embalo = move_toward(_embalo, 0.0, 7.0 * delta) if livre > 0.99 else 0.0
	suspensao.assentar(espaco, global_transform, _fora(), delta)
	global_position.y = suspensao.altura()
	_escora.rotation.z = lerpf(_escora.rotation.z, DESCANSO, 1.0 - exp(-7.0 * delta))
	_direcao.rotation.y = lerpf(_direcao.rotation.y, 0.0, 1.0 - exp(-9.0 * delta))
	_mostrar_apoio(0.0)
	_pe = move_toward(_pe, 1.0, delta * 5.0)
	_por_descanso(espaco)
	_quieta = _quieta + delta if _pe >= 1.0 and suspensao.sossegada() and is_zero_approx(_embalo) and absf(_escora.rotation.z - DESCANSO) < 0.002 else 0.0
	if _quieta > 0.2:
		estado = Estado.ESTACIONADA
		_vigia = 0.0


## De tempos em tempos: o chão mudou debaixo dela (a cidade acabou de montar, uma obra)? Volta a assentar. E, com o jogador
## fora de cima dela, passa a ser sólida pra ele.
func _conferir() -> void:
	var espaco := get_world_3d().direct_space_state
	for i in 2:
		var y := suspensao.chao_da_roda(espaco, global_transform, i, _fora())
		if not is_nan(y) and absf(y - suspensao.roda[i]) > 0.01:
			_largar(0.0)
			return
	var j: Jogador = loja.jogador if loja != null else null
	if j != null and collision_layer == 2:
		var onde := to_local(j.global_position)
		if absf(onde.x) > 0.68 or absf(onde.z) > 1.08 or absf(onde.y) > 2.0:
			collision_layer = 2 | Loja.LIMITE_JOGADOR


func _fora() -> Array[RID]:
	var r: Array[RID] = [get_rid()]
	return r


## Quanto (0 a 1) deste passo cabe sem encostar em parede, poste ou carro. Quem acabou de descer não atrapalha.
func _cabe_andar(espaco: PhysicsDirectSpaceState3D, anda: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.4
	q.shape = cap
	q.transform = Transform3D(global_basis * Basis(Vector3.RIGHT, PI / 2.0), global_position + Vector3(0, 0.46, 0))
	q.motion = anda
	q.collision_mask = 1
	var fora := _fora()
	if loja != null and loja.jogador != null:
		fora.append(loja.jogador.get_rid())
	q.exclude = fora
	var r := espaco.cast_motion(q)
	return r[0] if not r.is_empty() else 1.0


## Passa a conta da suspensão pros nós: altura e rampa no `_apoio`, a mola em cada roda. No grau quem manda é a roda de trás.
func _mostrar_apoio(empinada: float) -> void:
	var k := clampf(1.0 - empinada / 0.2, 0.0, 1.0)
	_apoio.position.y = lerpf(suspensao.corpo[1], suspensao.altura(), k) - (global_position.y if is_inside_tree() else position.y)
	_apoio.rotation.x = suspensao.rampa() * k
	for i in mini(_rodas.size(), 2):
		(_rodas[i] as Node3D).position.y = _eixo_y[i] + suspensao.curso(i) * k


## O descanso desce da moto até o chão que tiver ali do lado (na ladeira ou na beira da calçada ele estica o que precisa).
func _por_descanso(espaco: PhysicsDirectSpaceState3D) -> void:
	var pe := global_transform * PE_DO_DESCANSO
	var y := Chao.altura(espaco, pe, global_position.y + 0.3, global_position.y - 0.5, _fora())
	pe.y = global_position.y if is_nan(y) else maxf(y, global_position.y - 0.2)
	var dobra := _escora.global_transform * DOBRA_DO_DESCANSO
	if _pe < 1.0:  # dobra pra trás, embaixo do assoalho
		pe = dobra + (pe - dobra).rotated(global_basis.x.normalized(), -1.4 * (1.0 - smoothstep(0.0, 1.0, _pe)))
	var haste := dobra - pe
	_descanso.visible = _pe > 0.0 and haste.length() > 0.02
	if _descanso.visible:
		var cima := haste.normalized()
		var lado := cima.cross(global_basis.z).normalized()
		_descanso.global_transform = Transform3D(Basis(lado, cima * haste.length(), lado.cross(cima)), (pe + dobra) / 2.0)


## As duas rodas no chão e tudo parado?
func parada_no_chao() -> bool:
	return piloto == null and estado == Estado.ESTACIONADA and suspensao.no_chao()


## Do lado esquerdo; se ali não cabe (parede, poste, carro), do direito, atrás ou na frente. Sempre em cima do chão dali: do
## lado da calçada ele já desce na calçada, não dentro do meio-fio.
func _onde_descer(j: Jogador, xf: Transform3D) -> Vector3:
	var lados := [xf.basis.x * -0.8, xf.basis.x * 0.8, xf.basis.z * 1.25, xf.basis.z * -1.35]
	var forma := CapsuleShape3D.new()
	forma.radius = 0.28
	forma.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [j.get_rid()]
	if is_inside_tree():
		var espaco := get_world_3d().direct_space_state
		for l in lados:
			var p: Vector3 = xf.origin + l
			var y := Chao.altura(espaco, p, xf.origin.y + 0.6, xf.origin.y - 1.0, _fora())
			if is_nan(y):
				continue
			p.y = y
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.85, 0))
			if espaco.intersect_shape(q, 1).is_empty():
				return p + Vector3(0, 0.04, 0)
	return xf.origin + lados[0] + Vector3(0, 0.1, 0)


## Chamado pelo jogador no _physics_process enquanto pilota, antes do move_and_slide.
## `entrada`: x vira o guidão, y acelera (−1 frente).
func pilotar(j: Jogador, entrada: Vector2, delta: float) -> void:
	var c := cfg()
	if transicao < 1.0:
		entrada = Vector2.ZERO
	var v_max := vel_max()
	var freio := 0.0 if j.bloqueado or transicao < 1.0 else Input.get_action_strength(FREIO)
	_no_ar = 0.0 if j.is_on_floor() else _no_ar + delta  # um pulinho no meio-fio não conta
	grau.passo(entrada, freio, velocidade, _no_ar < 0.2, _rua_livre, delta)
	if grau.ativo:
		_andar_no_grau(-entrada.y, freio, v_max, c, delta)
	elif freio > 0.0:
		_acelerar(-freio if absf(velocidade) > 0.05 else 0.0, v_max, c, delta)
	else:
		_acelerar(-entrada.y, v_max, c, delta)
	_virar(entrada.x, v_max, c, delta)
	j.rotate_y(-_giro * delta)
	var frente := -j.global_transform.basis.z
	var nova := j.global_position + frente * (velocidade * delta + signf(velocidade) * 0.35)
	# não entra na loja: a porta é o limite (mas sair de perto dela sempre pode)
	if loja != null:
		var r: Rect2 = loja.retangulo_lote().grow(0.6)
		var dentro := r.has_point(Vector2(nova.x, nova.z))
		var centro := Vector3(r.get_center().x, 0, r.get_center().y)
		if dentro and frente.dot(centro - j.global_position) * velocidade > 0.0:
			velocidade = 0.0
	j.velocity.x = frente.x * velocidade
	j.velocity.z = frente.z * velocidade


## No grau quem empurra é o motor: segura a velocidade puxando, ganha um pouco abaixando, perde soltando.
func _andar_no_grau(quer: float, freio: float, v_max: float, c: Dictionary, delta: float) -> void:
	_gas = move_toward(_gas, 0.0 if freio > 0.1 or grau.caindo else (0.35 if is_zero_approx(quer) else 0.75), 5.0 * delta)
	_parada_re = 0.0
	freando = freio > 0.1
	if freando:
		velocidade = move_toward(velocidade, 0.0, float(c.get("freio", 11.0)) * 0.7 * freio * delta)
	elif grau.caindo:
		velocidade = move_toward(velocidade, 0.0, 6.0 * delta)
	elif quer > 0.1:
		velocidade = minf(velocidade + float(c.get("aceleracao", 7.5)) * 0.35 * quer * delta, v_max)
	else:
		velocidade = move_toward(velocidade, 0.0, (0.35 if quer < -0.1 else 1.0) * delta)


## Dá pra dar grau aqui? Com parede ou carro na distância de frear, o puxão é freio.
func _rua_livre() -> bool:
	var de := piloto.global_position + Vector3(0, 0.6, 0)
	var ate := de - piloto.global_basis.z * (3.0 + velocidade * 0.35 + velocidade * velocidade / (2.0 * float(cfg().get("freio", 11.0))))
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1)
	q.exclude = [piloto.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _subiu_no_grau() -> void:
	_roda_solta = velocidade


## Passou do ponto: susto, a frente desaba e a velocidade vai junto (ninguém cai da moto).
func _perdeu_o_grau() -> void:
	velocidade *= 0.7
	Visuais.tocar_em("moto_freada", piloto.global_position, -4.0)
	_tremer(0.5)


func _pousou_do_grau(forca: float) -> void:
	_quica = forca
	Visuais.tocar_em("caixa_batendo", piloto.global_position, lerpf(-20.0, -5.0, forca), 0.75)
	_tremer(forca * 0.6)
	var antes := int(Jogo.contadores.get("grau_recorde", 0))
	var agora := int(grau.tempo * 10.0)
	if agora > antes and agora >= 10:
		Jogo.contar("grau_recorde", agora - antes)
		tempo_recorde = 2.5
		if agora >= 20:
			Visuais.tocar("brilho", -8.0)


func _tremer(forca: float) -> void:
	if not Acesso.calma and loja != null and loja.get("camera_jogo") != null:
		loja.camera_jogo.tranco(forca)


## Os olhos no grau: quem pilota joga o corpo pra trás, sobe um pouco e continua vendo a rua por cima do guidão.
func olho_no_grau() -> Vector3:
	var k := grau.angulo / GrauMoto.equilibrio()
	return Vector3(0, 0.12 * k - (0.0 if Acesso.calma else 0.045 * _quica), 0.98 * k)


## Quanto a vista empina junto (rad): só uma parte, pra rua não sumir.
func vista_no_grau() -> float:
	return grau.angulo * (0.10 if Acesso.calma else 0.17) - (0.0 if Acesso.calma else 0.035 * _quica - 0.45 * suspensao.mergulho())


## O freio na mão: aí o Espaço não serve pra descer da moto.
func freio_apertado() -> bool:
	return Input.is_action_pressed(FREIO) and absf(velocidade) > 0.3


## Peso: o gás enche aos poucos, a forca cai perto da máxima, solto ela só rola e o motor segura.
func _acelerar(quer: float, v_max: float, c: Dictionary, delta: float) -> void:
	_gas = move_toward(_gas, quer, delta * (3.2 if absf(quer) > absf(_gas) else 6.0))
	var rola := float(c.get("atrito", 1.6)) + 0.012 * velocidade * velocidade
	freando = false
	if _gas > 0.02:
		_parada_re = 0.0
		if velocidade < -0.05:
			freando = true
			velocidade = move_toward(velocidade, 0.0, float(c.get("freio", 11.0)) * _gas * delta)
		else:
			var alvo := v_max * clampf(quer, 0.0, 1.0)
			if velocidade > alvo:
				velocidade = move_toward(velocidade, alvo, rola * delta)
			else:
				var forca := float(c.get("aceleracao", 7.5)) * _gas * (1.0 - pow(clampf(velocidade / v_max, 0.0, 1.0), 2.2) * 0.94)
				velocidade = minf(velocidade + forca * delta, alvo)
	elif _gas < -0.02:
		if velocidade > 0.05:
			freando = true
			_parada_re = 0.0
			velocidade = move_toward(velocidade, 0.0, float(c.get("freio", 11.0)) * -_gas * delta)
		else:
			_parada_re += delta
			if _parada_re > 0.3:  # parou de verdade antes: aí empurra pra trás com os pés
				velocidade = move_toward(velocidade, -float(c.get("velocidade_re", 2.6)) * -_gas, 3.0 * delta)
	else:
		_parada_re = 0.0
		velocidade = move_toward(velocidade, 0.0, rola * delta)


## Curva de moto: devagar quem manda é o guidão; rápido, o quanto dá pra deitar. Em reta ela quer continuar reta:
## o giro demora a entrar e a sair, mais ainda na velocidade.
func _virar(lado: float, v_max: float, c: Dictionary, delta: float) -> void:
	var v := absf(velocidade)
	var no_guidao := v * tan(deg_to_rad(float(c.get("guidao_max", 36.0)))) / ENTRE_EIXOS
	var deitando := float(c.get("aderencia", 6.8)) / maxf(v, 0.5)
	var no_ar := clampf(grau.angulo / 0.3, 0.0, 1.0)  # no grau só o corpo vira a moto
	lado *= lerpf(1.0, 0.4, no_ar)
	var alvo := lado * absf(lado) ** 0.3 * minf(no_guidao, deitando) * (signf(velocidade) if v > 0.05 else 0.0)
	var peso := lerpf(0.10, float(c.get("inercia_curva", 0.34)), clampf(v / v_max, 0.0, 1.0)) * (1.0 + 0.6 * no_ar)
	_giro = lerpf(_giro, alvo, 1.0 - exp(-delta / peso))
	if v < 0.05:
		_giro = 0.0
	# guidão: o ângulo que faz essa curva, exagerado um pouco pra dar pra ver; parado, vira de leve no lugar
	var ang := atan(_giro * ENTRE_EIXOS / maxf(v, 0.6)) * (1.0 if velocidade >= 0.0 else -1.0)
	var parado := lado * deg_to_rad(28.0) * clampf(1.0 - v / 1.5, 0.0, 1.0)
	guidao = lerpf(guidao, clampf(ang * 1.25 + parado, -0.65, 0.65), 1.0 - exp(-10.0 * delta))
	# inclinação: o equilíbrio de verdade (forca da curva x gravidade), com molinha pra voltar
	var deita := clampf(atan(velocidade * _giro / G), -0.66, 0.66)
	_vel_inclina += ((deita - inclinacao) * 60.0 - _vel_inclina * 13.0) * delta
	inclinacao += _vel_inclina * delta


## Depois do move_and_slide: a velocidade é a que a moto andou de fato (bateu, parou; raspou, perdeu).
func depois_de_andar(j: Jogador, delta: float) -> void:
	var frente := -j.global_transform.basis.z
	var real := j.get_real_velocity() * Vector3(1, 0, 1)
	var andou := real.dot(frente)
	if absf(andou) < absf(velocidade) - 0.4:
		if absf(velocidade) - absf(andou) > 5.0:
			Visuais.tocar_em("moto_freada", j.global_position, -2.0)
			if loja != null and loja.get("camera_jogo") != null:
				loja.camera_jogo.tranco(clampf(absf(velocidade) / 16.0, 0.2, 1.0))
		if absf(velocidade) - absf(andou) > 2.0:
			grau.derrubar()
		velocidade = move_toward(velocidade, andou, 60.0 * delta)
	_roda_solta = move_toward(_roda_solta, 0.0, 3.0 * delta) if grau.ativo else andou
	for r: Node3D in _rodas:
		girar_roda(r, (_roda_solta if r.get_parent() == _direcao else andou) * delta)
	_quica = move_toward(_quica, 0.0, delta * 4.0)
	_dar_vida(j, delta)
	tempo_recorde = maxf(0.0, tempo_recorde - delta)
	var fora := _fora()
	fora.append(j.get_rid())
	suspensao.seguir(j.get_world_3d().direct_space_state, global_transform, fora, j.global_position.y, _no_ar < 0.1, delta)
	_mostrar_apoio(grau.angulo)
	_empina.rotation.x = grau.angulo
	_inclina.rotation.z = -inclinacao
	_direcao.rotation.y = -guidao
	_barulho(delta)


## km/h de verdade, do quanto andou no último quadro.
func kmh() -> float:
	if piloto == null:
		return 0.0
	return (piloto.get_real_velocity() * Vector3(1, 0, 1)).length() * 3.6


func _barulho(delta: float) -> void:
	if _sons.is_empty():
		return
	var v := clampf(absf(velocidade) / vel_max(), 0.0, 1.0)
	var motor := clampf((v - 0.06) / 0.16, 0.0, 1.0)
	var lenta: AudioStreamPlayer = _sons["moto_lenta"]
	var alta: AudioStreamPlayer = _sons["moto_motor"]
	Som.levar(lenta, lerpf(-7.0, Som.MUDO, motor) if transicao >= 0.8 else Som.MUDO, delta)
	Som.levar(alta, lerpf(Som.MUDO, -8.0 + 2.0 * maxf(_gas, 0.0), motor), delta)
	Som.levar(_sons["moto_vento"], lerpf(Som.MUDO, -3.0, smoothstep(0.35, 1.0, v)), delta)
	# três marchas: o giro sobe, cai na troca e sobe de novo
	var marcha := 0 if v < 0.34 else (1 if v < 0.67 else 2)
	var na_marcha := (v - marcha * 0.335) / 0.335
	lenta.pitch_scale = lerpf(lenta.pitch_scale, lerpf(0.95, 1.5, clampf(v * 5.0 + maxf(_gas, 0.0) * 0.4, 0.0, 1.0)), minf(1.0, delta * 6.0))
	alta.pitch_scale = lerpf(alta.pitch_scale, 0.75 + 0.18 * marcha + 0.62 * na_marcha + 0.12 * maxf(_gas, 0.0) + 0.28 * grau.angulo, minf(1.0, delta * 7.0))
	if freando and velocidade > 7.0 and _gas < -0.8:
		Visuais.tocar("moto_freada", -9.0)


# --- Piloto ----------------------------------------------------------------------------------

## O corpo do jogador (vistas de cima) em cima do banco, deitando junto com a moto. A pose é do PosePiloto.
func sentar_corpo(corpo: Node3D) -> void:
	var escala := corpo.scale.x
	var pose := PosePiloto.do_corpo(corpo)
	if pose == null:
		return
	pose.moto = self
	pose.ligada = true
	var no_banco := piloto.global_transform.affine_inverse() * _visual.global_transform \
		* Transform3D(Basis(Vector3.UP, PI), BANCO - Vector3(0, PosePiloto.QUADRIL * escala, 0))
	var chao := piloto.global_transform.affine_inverse() * _de_onde * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var k := smoothstep(0.0, 1.0, transicao)
	if k > 0.3:  # o avental é de ficar em pé: sentado no banco, a saia dele furava a perna
		var av := corpo.find_child("Avental", true, false) as Node3D
		if av != null:
			av.visible = false
	var xf := chao.interpolate_with(no_banco, k)
	xf.origin.y += sin(k * PI) * 0.22  # passa a perna por cima
	corpo.transform = Transform3D(xf.basis.orthonormalized().scaled(Vector3.ONE * escala), xf.origin)


## Onde a mão do corpo fecha: a ponta da manopla (a malha da mão do boneco é virada pra dentro).
func punho(lado: String) -> Vector3:
	return (_punhos[lado] as Node3D).to_global(Vector3(-0.09 if lado == "esquerdo" else 0.09, 0, -0.02))


## O que muda num carro maior (CaminhaoJogador): a câmera mais longe, o foco mais alto e pé nenhum no chão.
func recuo_da_camera() -> float:
	return 1.0


func alto_do_foco() -> float:
	return 0.0


func apoia_o_pe() -> bool:
	return true


func mostrar_maos(sim: bool) -> void:
	_maos.visible = sim and transicao >= 0.7
	if _maos.visible:
		_maos.apontar(piloto.camera, piloto)
