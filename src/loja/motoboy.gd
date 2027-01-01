class_name Motoboy
extends Node3D
## Um entregador contratado: espera em pé na calçada, do lado da moto dele, e sai com uma entrega por vez (com o baú duplo ou o grande,
## das Melhorias, junta duas ou três na mesma viagem).
## Quem cuida dos pedidos, dos prazos e do pagamento é o Delivery; aqui ficam o corpo, a moto e a viagem.

const SAIDA_X := -48.0  # some no fim da quadra, na mão da rua
const RUA_Z := 13.95  # pelo cantinho, do lado dos carros
const GUIA_Z := 13.0  # o meio-fio
const TEMPO_MANOBRA := 2.6
const DISTANCIA := Vector3(1.9, 0, 0)  # de uma moto pra outra, ao longo da guia

var delivery: Delivery
var dados: Dictionary = {}
var lugar := 0  # 0 = o mais perto da porta
var viagem: Dictionary = {}  # a entrega na rua agora ({} = em casa)
var carga: Array = []  # já no baú, esperando companhia pra sair
var espera := 0.0  # s que ele ainda espera o próximo lanche
var fila: Array = []  # as próximas paradas desta viagem
var feitas: Array = []  # paradas já feitas: o dinheiro chega na volta
var corpo: Node3D
var alvo: StaticBody3D  # onde o jogador mira pra entregar o lanche
var moto: Node3D
var _parada: Node3D
var _andando: Node3D
var _rodas: Array = []
var _rota: Curve3D
var _giro_antes := PI / 2.0
var _v_antes := 0.0
var _pos_antes := Vector3.ZERO
var _tw: Tween
var _chegando := false  # a moto ainda está voltando pela rua: ele só aparece em pé quando ela para
var fora := false  # em curso


func preparar(p_delivery: Delivery, p_dados: Dictionary, p_lugar: int) -> void:
	delivery = p_delivery
	dados = p_dados
	lugar = p_lugar
	name = "Motoboy"
	# moto da Marin: parada sozinha na guia; na rua vai a versão com o entregador sentado
	moto = Node3D.new()
	moto.name = "Moto"
	add_child(moto)
	_parada = _carregar_moto("moto")
	_andando = _carregar_moto("moto_entregador")
	_andando.visible = false
	for lado in ["roda_frente", "roda_tras"]:
		var partes := _andando.find_children(lado + "*", "MeshInstance3D", true, false)
		if not partes.is_empty():
			_rodas.append(MotoJogador.montar_roda(_andando, partes))
	_vestir()
	Eventos.desbloqueio.connect(func(_t, _i): _vestir())
	moto.position = vaga_moto()
	moto.rotation.y = PI / 2.0  # de lado, como quem estaciona na guia, com a frente (-Z) pra mão da rua
	var a := _Alvo.new()
	a.motoboy = self
	alvo = a
	alvo.name = "Entregador"
	alvo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	forma.shape = cap
	forma.position.y = 0.85
	alvo.add_child(forma)
	add_child(alvo)
	alvo.position = Delivery.LUGAR_ENTREGADOR + _ao_lado()
	alvo.rotation.y = PI * 0.25  # olhando pra porta (a frente do modelo é o -Z)
	corpo = Visuais.modelo("personagem", Jogo.modelo_funcionario("entregador", str(dados.get("sexo", ""))), "",
		Vector3(0.6, 1.6, 0.6), {"cor": Color("#3A78C8")})
	Funcionario._vestir_bone(corpo, hash(str(dados.get("id", dados.get("nome", "")))))
	alvo.add_child(corpo)
	Perspectiva.marcar(corpo, Perspectiva.GENTE)
	Visuais.animar(corpo, "parado")
	atualizar_presenca()


func _vestir() -> void:
	MelhoriasMoto.vestir(_parada)
	MelhoriasMoto.vestir(_andando)


## Quantas entregas cabem numa viagem.
static func cabe() -> int:
	return clampi(int(Jogo.efeito("entregas_viagem", 1.0)), 1, 3)


func vaga_moto() -> Vector3:
	return Delivery.PARADA_MOTO + _ao_lado()


## As motos param uma do lado da outra, pra direita; com drive-thru, as que ficariam na pista dos carros vão pro outro lado.
func _ao_lado() -> Vector3:
	var cabem := 99
	if delivery.loja.patio != null:
		var livre := delivery.loja.patio.calcada_livre().y - 0.9 - Delivery.PARADA_MOTO.x
		cabem = 0 if livre < 0.0 else 1 + floori(livre / DISTANCIA.x)
	return DISTANCIA * lugar if lugar < cabem else Vector3(-1.2, 0, 0) * (lugar - cabem + 1)


## A pista do drive-thru nasceu ou mudou: quem está parado vai pro lugar certo.
func mudar_de_vaga() -> void:
	alvo.position = Delivery.LUGAR_ENTREGADOR + _ao_lado()
	if viagem.is_empty() and moto.visible:
		moto.position = Vector3(vaga_moto().x, moto.position.y, vaga_moto().z)


func _carregar_moto(id: String) -> Node3D:
	var c := "res://assets/modelos/veiculos/%s.glb" % id
	var m: Node3D = (load(c) as PackedScene).instantiate() if ResourceLoader.exists(c) \
		else Visuais.placeholder(Vector3(0.63, 1.06, 1.48), {"cor": Color("#3A78C8")})
	m.name = id
	moto.add_child(m)
	return m


## Na loja e com lugar no baú: pode receber um lanche agora.
func livre() -> bool:
	return viagem.is_empty() and carga.size() < cabe() and not ausente()


## Em curso ou fora do turno. Com pedido na cozinha ele faz hora extra: espera o lanche antes de ir embora.
func ausente() -> bool:
	return Carreira.fora(dados) and (Carreira.em_treino(dados) or delivery.na_cozinha().is_empty())


func atualizar_presenca() -> void:
	fora = ausente()
	if fora or viagem.is_empty():
		moto.visible = not fora
	corpo.visible = livre() and not _chegando
	alvo.collision_layer = 2 if corpo.visible else 0


func nivel() -> int:
	return Delivery.nivel_de(int(dados.get("entregas", 0)))


## Onde a moto está no mapa (0 = loja, 1 = endereço), pra desenhar a motinha andando.
func progresso() -> float:
	if viagem.is_empty():
		return 0.0
	var t := float(viagem["t"])
	var ida := float(viagem["ida"])
	if t <= ida:
		return t / ida
	return clampf(1.0 - (t - ida) / float(viagem["volta"]), 0.0, 1.0)


func _process(delta: float) -> void:
	if not _andando.visible or not moto.visible:
		return
	# rodas giram pelo eixo (X local) conforme a distância andada: sem patinar
	var anda := moto.position.distance_to(_pos_antes)
	_pos_antes = moto.position
	if anda <= 0.0 or anda > 5.0:
		return
	for r in _rodas:
		MotoJogador.girar_roda(r, anda)
	# o corpo: deita na curva, senta no arranque e mergulha na freada
	var dt := maxf(delta, 0.001)
	var v := anda / dt
	var virou := angle_difference(_giro_antes, moto.rotation.y) / dt
	_giro_antes = moto.rotation.y
	var k := 1.0 - exp(-9.0 * delta)
	_andando.rotation.z = lerpf(_andando.rotation.z, clampf(atan(v * virou / 9.8), -0.5, 0.5), k)
	_andando.rotation.x = lerpf(_andando.rotation.x, clampf((v - _v_antes) / dt * 0.004, -0.05, 0.05), k)
	_v_antes = v


## O caminho da vaga até a rua (ou de volta): uma curva só, sem quina. `reta` = o x da outra ponta.
func _tracar(reta: float) -> void:
	var vaga := vaga_moto()
	var lado := signf(reta - vaga.x)
	_rota = Curve3D.new()
	_rota.bake_interval = 0.1
	_rota.add_point(Vector3(vaga.x, 0, vaga.z), Vector3.ZERO, Vector3(lado * 2.2, 0, 0))
	_rota.add_point(Vector3(vaga.x + lado * 5.5, 0, RUA_Z), Vector3(-lado * 2.4, 0, 0), Vector3(lado * 2.0, 0, 0))
	_rota.add_point(Vector3(reta, 0, RUA_Z))


## `s` metros pela rota, sempre de frente pra mão da rua (-X).
func _por_na_rota(s: float) -> void:
	var p := _rota.sample_baked(s, true)
	var d := (_rota.sample_baked(minf(s + 0.15, _rota.get_baked_length()), true) - _rota.sample_baked(maxf(s - 0.15, 0.0), true)) * Vector3(1, 0, 1)
	p.y = lerpf(vaga_moto().y, delivery.loja.altura_rua(), smoothstep(GUIA_Z - 0.15, GUIA_Z + 0.35, p.z))
	moto.position = p
	if d.x > 0.0:
		d = -d
	if d.length() > 0.01:
		moto.rotation.y = atan2(-d.x, -d.z)


func _na_rua(sim: bool) -> void:
	_parada.visible = not sim
	_andando.visible = sim
	_andando.rotation = Vector3.ZERO
	moto.rotation.y = PI / 2.0
	_giro_antes = moto.rotation.y
	_v_antes = 0.0


func animar_saida() -> void:
	_chegando = false
	if not is_inside_tree():
		return
	_na_rua(true)
	Visuais.tocar_em("moto_saindo", moto.global_position)
	if _tw != null:
		_tw.kill()
	_tracar(SAIDA_X)
	_pos_antes = moto.position
	_tw = create_tween()
	_tw.tween_method(_por_na_rota, 0.0, _rota.get_baked_length(), TEMPO_MANOBRA + 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func():
		moto.visible = false
		_na_rua(false))


func animar_volta() -> void:
	if _tw != null:
		_tw.kill()
	if not is_inside_tree():
		moto.position = vaga_moto()
		atualizar_presenca()
		return
	_chegando = true
	moto.visible = true
	_na_rua(true)
	_tracar(-SAIDA_X)
	_por_na_rota(_rota.get_baked_length())
	_pos_antes = moto.position
	Visuais.tocar_em("moto_chegando", to_global(vaga_moto()))
	_tw = create_tween()
	_tw.tween_method(_por_na_rota, _rota.get_baked_length(), 0.0, TEMPO_MANOBRA + 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func():
		_chegando = false
		_na_rua(false)
		moto.position = vaga_moto()
		Visuais.tocar_em("sino_moto", moto.global_position)
		atualizar_presenca())


## O alvo de mira do entregador (o jogador acha quem tem acao/interagir).
class _Alvo:
	extends StaticBody3D
	var motoboy: Motoboy

	func acao(j: Jogador) -> String:
		return motoboy.delivery.acao_entregador(j, motoboy)

	func interagir(j: Jogador) -> void:
		motoboy.delivery.interagir_entregador(j, motoboy)
