class_name MotoJogador
extends StaticBody3D
## A moto do jogador (pedido do Diego: andar a pé pela cidade é um porre). Fica parada na calçada;
## "Subir na moto" e o jogador pilota: frente/trás acelera e freia, os lados (ou o olhar) viram.
## Não entra na loja: na porta ela para. "Descer da moto" deixa ela onde estiver.
## Números em data/config.json → "moto".

const PARADA := Vector3(-5.6, 0, 11.7)  # calçada, do outro lado da porta (a do entregador fica à direita)
const RAIO_RODA := 0.2
const SENTADO := 0.1

var loja: Node = null
var piloto: Jogador = null
var velocidade := 0.0
var _visual: Node3D
var _rodas: Array = []
var _forma: CollisionShape3D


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
	var c := "res://assets/modelos/veiculos/moto.glb"
	_visual = (load(c) as PackedScene).instantiate() if ResourceLoader.exists(c) \
		else Visuais.placeholder(Vector3(0.63, 1.06, 1.48), {"cor": Color("#E4572E")})
	add_child(_visual)
	# 45 pecinhas viram 3 malhas: o corpo e as duas rodas, que giram cada uma no seu eixo
	for lado in ["roda_frente", "roda_tras"]:
		var eixo := _visual.find_child(lado, true, false) as MeshInstance3D
		if eixo == null:
			continue
		var roda := Node3D.new()
		_visual.add_child(roda)
		roda.position = Visuais._transform_ate(eixo, _visual).origin
		var partes := _visual.find_children(lado + "*", "MeshInstance3D", true, false)
		for p: MeshInstance3D in partes:
			p.owner = null
			var xf := Visuais._transform_ate(p, _visual)
			p.get_parent().remove_child(p)
			roda.add_child(p)
			p.transform = Transform3D(Basis(), -roda.position) * xf
		Visuais.juntar(roda, partes, "Roda")
		_rodas.append(roda)
	var corpo := _visual.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.name != "Roda")
	if corpo.size() > 1:
		Visuais.juntar(_visual, corpo, "Corpo")
	estacionar()


## Volta pra vaga (começo do dia).
func estacionar() -> void:
	if piloto != null:
		descer()
	position = PARADA
	rotation.y = -PI / 2.0
	velocidade = 0.0


func acao(j: Jogador) -> String:
	if piloto == j:
		return Dados.t("acao_descer_moto")
	if not j.mao_vazia():
		return "!" + Dados.t("aviso_moto_mao")
	return Dados.t("acao_subir_moto")


func interagir(j: Jogador) -> void:
	if piloto == j:
		descer()
	elif j.mao_vazia():
		subir(j)


func subir(j: Jogador) -> void:
	piloto = j
	j.moto = self
	collision_layer = 0
	j.global_position = Vector3(global_position.x, j.global_position.y, global_position.z)
	j.rotation.y = rotation.y
	# a moto vai junto, embaixo da câmera: dá pra ver o guidão
	get_parent().remove_child(self)
	j.add_child(self)
	transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.35))
	j.camera.position.y -= SENTADO  # sentado: a câmera desce e o guidão aparece embaixo
	velocidade = 0.0
	Visuais.tocar("moto_saindo", -6.0)
	Eventos.avisar(Dados.t("aviso_moto_subiu"))


func descer() -> void:
	if piloto == null:
		return
	var j := piloto
	var xf := global_transform
	j.remove_child(self)
	loja.add_child(self)
	global_transform = xf
	position.y = 0.0
	piloto = null
	j.moto = null
	j.camera.position.y += SENTADO
	velocidade = 0.0
	collision_layer = 2
	# o jogador desce do lado esquerdo
	j.global_position = global_position + xf.basis.x * -0.8 + Vector3(0, 0.1, 0)


## Chamado pelo jogador no _physics_process enquanto pilota. `entrada`: x vira, y acelera (−1 frente).
func pilotar(j: Jogador, entrada: Vector2, delta: float) -> void:
	var c := cfg()
	var max_frente := float(c.get("velocidade_max", 16.0))
	var max_re := float(c.get("velocidade_re", 4.0))
	var acel := float(c.get("aceleracao", 7.0))
	var freio := float(c.get("freio", 14.0))
	var quer := -entrada.y
	if quer > 0.05:
		velocidade = move_toward(velocidade, max_frente * quer, (acel if velocidade >= 0.0 else freio) * delta)
	elif quer < -0.05:
		velocidade = move_toward(velocidade, -max_re * -quer, (freio if velocidade > 0.0 else acel) * delta)
	else:
		velocidade = move_toward(velocidade, 0.0, float(c.get("atrito", 3.0)) * delta)
	# vira mais devagar quanto mais rápido (e ao contrário de ré)
	var giro := float(c.get("giro", 2.2)) * clampf(absf(velocidade) / 4.0, 0.0, 1.0) / (1.0 + absf(velocidade) / 20.0)
	j.rotate_y(-entrada.x * giro * signf(velocidade if absf(velocidade) > 0.01 else 1.0) * delta)
	var frente := -j.global_transform.basis.z
	var nova := j.global_position + frente * velocidade * delta
	# não entra na loja: a porta é o limite
	if loja != null and loja.retangulo_lote().grow(0.6).has_point(Vector2(nova.x, nova.z)):
		velocidade = 0.0
		j.velocity = Vector3(0.0, j.velocity.y, 0.0)
		return
	j.velocity.x = frente.x * velocidade
	j.velocity.z = frente.z * velocidade
	# inclina na curva e as rodas giram
	_visual.rotation.z = lerpf(_visual.rotation.z, entrada.x * 0.25 * clampf(absf(velocidade) / max_frente, 0.0, 1.0), 6.0 * delta)
	for r in _rodas:
		(r as Node3D).rotate_object_local(Vector3.RIGHT, -velocidade * delta / RAIO_RODA)
