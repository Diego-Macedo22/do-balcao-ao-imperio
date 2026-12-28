class_name CarroDrive
extends AnimatableBody3D
## Um carro no drive-thru: vem da rua, para no totem pra pedir, anda até a janela, pega o pacote e vai embora. Quem manda andar e
## parar é o DriveThru; aqui ficam o corpo, as rodas, o motorista, o balão e a paciência. A frente do modelo é o +X.

const MODELOS := {"carro_compacto": 3.0, "carro_sedan": 3.5, "carro_picape": 3.5}
const CORES := {"vermelho": "#D8493B", "azul": "#3F7FC4", "amarelo": "#F0B93A", "verde": "#5FA777", "branco": "#F2EEE6", "roxo": "#8B6BB8", "laranja": "#EE8A3C"}
const EIXO := 1.0  # do meio do carro até cada eixo
const RAIO := 0.3
const ASSENTO := 0.48  # altura do banco
const ESCALA_GENTE := 0.72

## O motorista visto pela equipe: um Cliente sem corpo, na janela. O cozinheiro faz o pedido dele e o garçom leva até lá.
class NoCarro extends Cliente:
	var carro: CarroDrive

	func _process(_delta: float) -> void:
		pass

	func falar(texto: String, segundos: float = 2.5, humor := "") -> void:
		if is_instance_valid(carro):
			carro.falar(texto, segundos)
			resmungar(humor)

	func receber_lanche(lanche: Dictionary, gorjeta: float) -> void:
		carro.drive.entregou(carro, lanche, gorjeta)


var drive: DriveThru
var cliente: NoCarro
var estado := "vindo"  # vindo → pedindo → indo → janela → servido → saindo
var s := 0.0  # onde está na pista
var v := 0.0
var comp := 3.0
var cor := "vermelho"
var modelo := "carro_compacto"
var liberado := false  # na saída: já olhou a rua e foi; não para mais no meio
var sombra: Carro  # o lugar dele na faixa da rua, enquanto está nela
var na_fase := 0.0
var parado := 0.0  # segundos com o pedido anotado e ninguém fazendo
var barrado := 0.0  # segundos com alguém na frente
var recebeu := false
var _motorista: Node3D
var _corpo: Node3D
var _rodas: Array[Node3D] = []
var _balao: Label3D
var _anel: AnelCoracoes
var _fala := ""
var _tempo_fala := 0.0
var _buzinou := -99.0
var _motor: AudioStreamPlayer3D
var _t := 0.0


func preparar(p_drive: DriveThru, rng: RandomNumberGenerator, p_modelo := "", p_cor := "") -> void:
	drive = p_drive
	name = "Carro"
	sync_to_physics = false
	collision_layer = 1 | 2
	collision_mask = 0
	var id: String = MODELOS.keys()[rng.randi() % MODELOS.size()] if p_modelo == "" else p_modelo
	modelo = id
	comp = MODELOS[id]
	cor = CORES.keys()[rng.randi() % CORES.size()] if p_cor == "" else p_cor
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(comp, 1.3, 1.5)
	forma.shape = caixa
	forma.position.y = 0.85
	add_child(forma)
	_montar(id)
	_sentar_motorista(rng)
	_balao = Label3D.new()
	_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balao.pixel_size = 0.0032
	_balao.font_size = Tema.tamanho(40)
	_balao.outline_size = 14
	_balao.width = 760.0
	_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_balao.position.y = 2.15
	add_child(_balao)
	_anel = AnelCoracoes.new()
	_anel.position.y = 1.85
	add_child(_anel)
	_anel.visible = false
	_motor = AudioStreamPlayer3D.new()
	_motor.stream = SonsGerados.som("motor")
	_motor.unit_size = 3.0
	_motor.volume_db = -14.0
	_motor.max_distance = 30.0
	_motor.bus = "Efeitos"
	add_child(_motor)
	_motor.play()


static func caminho(id: String) -> String:
	return "res://assets/modelos/veiculos/%s.glb" % id


## O corpo vira uma malha só (menos desenhos na tela do celular) e as rodas ficam soltas, pra girar.
func _montar(id: String) -> void:
	_corpo = Node3D.new()
	_corpo.name = "Visual"
	add_child(_corpo)
	if not ResourceLoader.exists(caminho(id)):
		var p := Visuais.placeholder(Vector3(comp, 1.3, 1.5), {"cor": Color(CORES[cor])})
		_corpo.add_child(p)
		return
	var cru: Node3D = (load(caminho(id)) as PackedScene).instantiate()
	for r: Node3D in cru.find_children("roda*", "Node3D", true, false):
		var xf := Visuais._transform_ate(r, cru)
		r.get_parent().remove_child(r)
		r.owner = null
		add_child(r)
		r.transform = xf
		_rodas.append(r)
	var mi := MeshInstance3D.new()
	mi.mesh = Visuais._mesclar(cru)["mesh"]
	mi.name = "Carroceria"
	cru.free()
	_corpo.add_child(mi)
	for i in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(i) as StandardMaterial3D
		if mat != null and mat.resource_name.ends_with("_pintura"):
			mi.set_surface_override_material(i, _tinta(mat))


static var _tintas := {}

func _tinta(de: StandardMaterial3D) -> StandardMaterial3D:
	if not _tintas.has(cor):
		var m: StandardMaterial3D = de.duplicate()
		m.albedo_color = Color(CORES[cor])
		_tintas[cor] = m
	return _tintas[cor]


func _sentar_motorista(rng: RandomNumberGenerator) -> void:
	var gente := Cliente.modelos_do_tipo("normal").filter(func(m): return ResourceLoader.exists(Visuais.caminho("personagem_sentado", str(m))) \
		and not (GrupoMesa.regra("criancas", []) as Array).has(m))
	if gente.is_empty():
		return
	var id := str(gente[rng.randi() % gente.size()])
	var m := Visuais.modelo("personagem_sentado", id, "", Vector3(0.6, 1.0, 0.6))
	m.name = "Motorista"
	m.scale *= ESCALA_GENTE
	m.position = Vector3(-0.12, 0.3, -0.33)
	m.rotation.y = PI / 2.0
	_corpo.add_child(m)
	_motorista = m
	m.position.y = ASSENTO - float(PoseSentado.medir(m, id)["base"]) * ESCALA_GENTE
	Visuais.animar(m, "comendo")
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():  # o primeiro quadro é o sentado de mãos na mesa: serve de mãos no volante
		(aps[0] as AnimationPlayer).seek(0.0, true)
		(aps[0] as AnimationPlayer).pause()


func falar(texto: String, segundos := 2.5) -> void:
	_fala = texto
	_tempo_fala = segundos


func mudar(novo: String) -> void:
	estado = novo
	na_fase = 0.0


## O pedido ainda depende da loja?
func pendente() -> bool:
	return estado in ["vindo", "pedindo", "indo", "janela"]


func buzinar() -> void:
	if Time.get_ticks_msec() / 1000.0 - _buzinou < 5.0:
		return
	_buzinou = Time.get_ticks_msec() / 1000.0
	Visuais.tocar_em("buzina", global_position, -8.0, 1.15)


## Põe o carro na pista: os dois eixos em cima do caminho, como carro de verdade.
func pousar(pista: PistaDrive, andou: float) -> void:
	var tras := pista.ponto(s - EIXO)
	var frente := pista.ponto(s + EIXO)
	global_position = pista.to_global((tras + frente) / 2.0)
	var d := frente - tras
	global_rotation = Vector3(0, atan2(-d.z, d.x), 0)
	_corpo.rotation.z = lerp_angle(_corpo.rotation.z, asin(clampf(d.y / d.length(), -0.4, 0.4)), 0.3)
	for r in _rodas:
		r.rotate_object_local(Vector3.FORWARD, andou / RAIO)


func _process(delta: float) -> void:
	if _motorista != null:  # olha pra quem está falando com ele; andando, olha pra frente
		_motorista.rotation.y = lerp_angle(_motorista.rotation.y, PI / 2.0 + (0.85 if estado in ["pedindo", "janela", "servido"] else 0.0), minf(5.0 * delta, 1.0))
	_t += delta
	na_fase += delta
	_corpo.position.y = sin(_t * 21.0) * 0.004 if v < 0.2 else sin(s * 2.4) * 0.012
	_motor.pitch_scale = 0.8 + v * 0.09
	_tempo_fala = maxf(_tempo_fala - delta, 0.0)
	if _tempo_fala > 0.0:
		_balao.text = _fala
	elif estado == "pedindo":
		_balao.text = Dados.t("dt_fala_pedindo")
	elif estado in ["indo", "janela"]:
		_balao.text = "#%d %s" % [cliente.numero, cliente.pedido.resumo()]
	else:
		_balao.text = ""
	_anel.visible = estado in ["pedindo", "indo", "janela"]
	if _anel.visible:
		_anel.mostrar(cliente.coracoes, cliente.paciencia / maxf(cliente.paciencia_max, 0.01), cliente.paciencia < 0.0, cliente.nota_espera())


# Falar com o carro (do lado de fora) é o mesmo que falar pela janela.
func acao(j: Jogador) -> String:
	return drive.acao(j) if estado in ["pedindo", "janela"] else ""


func interagir(j: Jogador) -> void:
	drive.interagir(j)
