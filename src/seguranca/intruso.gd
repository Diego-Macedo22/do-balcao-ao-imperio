class_name Intruso
extends StaticBody3D
## Gente que entra na loja sem ser freguês: ladrão, arruaceiro, o Seu Bigode. Anda pelos mesmos caminhos dos clientes, fala no
## balão, leva pancada (Arremessaveis.GENTE) e, na rua, corre até sumir. O que cada um quer fica em quem herda (`pensar`).

signal foi_embora

const SOME := 27.0  # m da porta em que ele some na rua
const RAIO := 0.4

var loja: Loja
var estado := "entrando"
var anda := 1.5
var corre := 3.6
var correndo := false
var tonto := 0.0
var levou := 0  # pancadas
var _corpo: Node3D
var _rota: Array[Vector3] = []
var _vel := Vector3.ZERO
var _t := 0.0  # s no estado de agora
var _balao: Label3D
var _fala_t := 0.0
var _rua := false  # já está na calçada, indo pra longe
var _lado := 1.0
var _passo := 0.0
var _estrelas: Node3D
var _solto := 0.0  # s andando sem sair do lugar
var _acabou := false


func montar(p_loja: Loja, modelo: String, gorro := "") -> void:
	loja = p_loja
	add_to_group(Arremessaveis.GENTE)
	collision_layer = 2
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	_corpo = Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#5A5F6E")})
	add_child(_corpo)
	Perspectiva.marcar(_corpo, Perspectiva.GENTE)
	add_child(SombraContato.redonda(0.34))
	if gorro != "":
		Figurino.gorro(_corpo, Color(gorro))  # a pista de quem repara
	_balao = Label3D.new()
	_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balao.pixel_size = 0.004
	_balao.font_size = Tema.tamanho(34)
	_balao.outline_size = 12
	_balao.width = 480
	_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_balao.position.y = 2.1
	add_child(_balao)
	Visuais.animar(_corpo, "parado")


# --- Andar ----------------------------------------------------------------------------------------

func mudar(novo: String) -> void:
	estado = novo
	_t = 0.0


func ir(p: Vector3) -> void:
	_rota = loja.caminho(global_position, p)
	_solto = 0.0


func chegou() -> bool:
	return _rota.is_empty()


func velocidade_agora() -> Vector3:
	return _vel


## No meio do peito (a mira do arremesso).
func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return global_position + Vector3(0, 0.85, 0)


func dentro() -> bool:
	return loja.retangulo_lote().has_point(Vector2(global_position.x, global_position.z))


## Vai pra rua e some. `corrido`: fugindo.
func sair(corrido := false) -> void:
	correndo = corrido
	_lado = signf(global_position.x) if absf(global_position.x) > 0.5 else [-1.0, 1.0].pick_random()
	mudar("fugindo" if corrido else "saindo")
	_rua = false
	ir(loja.nascer + Vector3(_lado * 2.0, 0, 1.0))


func _process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	if _fala_t > 0.0:
		_fala_t -= delta
		if _fala_t <= 0.0:
			_balao.text = ""
	if tonto > 0.0:
		tonto -= delta
		_vel = Vector3.ZERO
		if is_instance_valid(_estrelas):
			_estrelas.rotation.y += delta * 6.0
		if tonto <= 0.0:
			_acordar()
		return
	_mover(delta)
	if estado in ["saindo", "fugindo"]:
		_ir_pela_rua()
	else:
		pensar(delta)


## O que ele faz da vida (quem herda).
func pensar(_delta: float) -> void:
	pass


func _mover(delta: float) -> void:
	if _rota.is_empty():
		_vel = Vector3.ZERO
		Visuais.animar(_corpo, "parado")
		return
	var antes := global_position
	var rapidez := corre if correndo else anda
	var passo := rapidez * delta
	var el: Elevador = loja.elevador_da_rota(self, _rota)
	if el != null:
		el.conduzir(self, _rota, passo)
	else:
		while passo > 0.0 and not _rota.is_empty():
			var d := _rota[0] - global_position
			var l := d.length()
			if l <= maxf(passo, 0.05):
				global_position = _rota.pop_front()
				passo -= l
			else:
				global_position += d / l * passo
				passo = 0.0
	_vel = (global_position - antes) / maxf(delta, 0.0001)
	var plano := _vel * Vector3(1, 0, 1)
	if plano.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(-plano.x, -plano.z), minf(1.0, 11.0 * delta))
	Visuais.animar(_corpo, "correndo" if correndo and _sabe_correr() else "andando")
	_passo += plano.length() * delta
	if _passo > (1.1 if correndo else 0.8):
		_passo = 0.0
		Visuais.tocar_em("passos", global_position, -8.0 if correndo else -14.0, 1.15)
	_solto = _solto + delta if _vel.length() < 0.1 else 0.0
	if _solto > 2.5:  # algo fechou o caminho: recalcula
		ir(_rota[-1])


func _sabe_correr() -> bool:
	if not has_meta("corre_anim"):
		var ap := _corpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
		set_meta("corre_anim", ap != null and Array(ap.get_animation_list()).any(func(a): return str(a).contains("sprint") or str(a).contains("correndo")))
	return get_meta("corre_anim")


func _ir_pela_rua() -> void:
	if not _rota.is_empty():
		return
	if not _rua:
		_rua = true
		_rota = [Vector3(_lado * (SOME + 3.0), global_position.y, global_position.z)] as Array[Vector3]
	elif true:
		_sumir()
	if absf(global_position.x) > SOME:
		_sumir()


func _sumir() -> void:
	if _acabou:
		return
	_acabou = true
	escapou()
	foi_embora.emit()
	queue_free()


## Passou da esquina (quem herda conta o que ele levou).
func escapou() -> void:
	pass


# --- Falar, apanhar -------------------------------------------------------------------------------

func falar(texto: String, seg := 2.6, humor := "") -> void:
	_balao.text = texto
	_fala_t = seg
	if humor != "":
		var som := "resmungo_" + humor
		Visuais.tocar_em(som, global_position + Vector3.UP * 1.4, -3.0)


func olhar_pra(p: Vector3, delta := 1.0) -> void:
	var d := (p - global_position) * Vector3(1, 0, 1)
	if d.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, 8.0 * delta))


func levar_pancada(item: Dictionary, de: Vector3, forca: float, quem: Node) -> void:
	if _acabou:
		return
	levou += 1
	Pancada.cambalear(_corpo, global_transform.basis.inverse() * de, forca * 1.3)
	if bool(Arremessaveis.do_item(item).get("suja_gente", false)):
		Pancada.lambuzar(self)
	tonto = maxf(tonto, clampf(0.7 + forca, 0.9, 2.6))
	# empurrado pra trás, sem atravessar parede
	var p := loja.ponto_livre_perto(global_position + (de * Vector3(1, 0, 1)).normalized() * 0.45 * forca) if dentro() else global_position + (de * Vector3(1, 0, 1)).normalized() * 0.4 * forca
	if not has_meta(Tombo.META):  # voando, quem leva ele é o Tombo
		create_tween().tween_property(self, "global_position", Vector3(p.x, global_position.y, p.z), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_por_estrelas()
	apanhou(item, forca, quem)


## Quem herda decide o que muda (o ladrão larga o que levou).
func apanhou(_item: Dictionary, _forca: float, _quem: Node) -> void:
	pass


func _por_estrelas() -> void:
	if is_instance_valid(_estrelas):
		return
	_estrelas = Node3D.new()
	_estrelas.position.y = 1.62
	add_child(_estrelas)
	for i in 4:
		var mi := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 0.045
		e.height = 0.09
		e.radial_segments = 5
		e.rings = 2
		mi.mesh = e
		mi.material_override = Visuais.material(Color("#FFD94A"))
		var a := TAU * i / 4.0
		mi.position = Vector3(cos(a), 0, sin(a)) * 0.3
		_estrelas.add_child(mi)


func _acordar() -> void:
	if is_instance_valid(_estrelas):
		_estrelas.queue_free()
	_estrelas = null


## Está em condição de ser segurado? (tonto, ou perto o bastante numa corrida)
func ao_alcance(j: Node3D, d := 1.7) -> bool:
	return j.global_position.distance_to(global_position) < d
