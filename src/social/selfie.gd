class_name Selfie
extends Node3D
## O freguês gostou e quer mostrar: levanta o celular na frente do rosto, faz pose, o flash pisca, e SÓ AÍ a foto vai pro Varal.
## Se ele for embora antes, não tem foto nem post.

const SOBE := 0.45
const POSE := 1.1

var _autor: Dictionary = {}
var _receita := ""


## Daqui a pouquinho (o cartão de nota e o agradecimento vêm antes), se ele ainda estiver aqui.
static func marcar(c: Cliente, autor: Dictionary) -> void:
	if c.loja == null or not c.is_inside_tree():
		return
	var id := c.get_instance_id()
	c.get_tree().create_timer(2.6, false).timeout.connect(func(): _comecar(id, autor))


static func _comecar(id: int, autor: Dictionary) -> void:
	var c := instance_from_id(id) as Cliente
	if c == null or c.is_queued_for_deletion() or not c.is_inside_tree():
		return
	var s := Selfie.new()
	s.name = "Selfie"
	s._autor = autor
	s._receita = c.pedido.receita
	c.add_child(s)


func _ready() -> void:
	var c := get_parent() as Cliente
	c.set_meta("selfie", true)  # AnimadorCliente estica o braço; o celular segue a mão (_process)
	position = Vector3(0.1, (1.05 if c.sentado else 1.15) - c._abaixo, -0.42)
	scale = Vector3.ONE * 0.05
	var aparelho := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.1, 0.17, 0.018)
	aparelho.mesh = caixa
	aparelho.material_override = _cor(Color("#2B2F5B"))
	add_child(aparelho)
	var tela := MeshInstance3D.new()
	var plano := BoxMesh.new()
	plano.size = Vector3(0.085, 0.148, 0.004)
	tela.mesh = plano
	tela.position.z = 0.011  # a tela olha pra ele; a câmera, pra quem está vendo
	tela.material_override = _cor(Color("#BFE6FF"), true)
	add_child(tela)
	rotation.x = -0.18
	var v := RedeVaral._vez("f_selfie")
	c.falar(RedeVaral.frase("f_selfie", v), SOBE + POSE + 0.8, "feliz")
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, SOBE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(POSE)
	tw.tween_callback(_clique)
	tw.tween_interval(0.5)
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)


func _process(_delta: float) -> void:
	var c := get_parent() as Cliente
	var mao: Vector3 = c._animador.mao_direita() if is_instance_valid(c._animador) else Vector3.INF
	if mao != Vector3.INF:
		global_position = mao + Vector3.UP * 0.07


func _exit_tree() -> void:
	if get_parent() != null:
		get_parent().remove_meta("selfie")


static func _cor(cor: Color, acesa := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = acesa
	m.emission = cor
	return m


func _clique() -> void:
	var c := get_parent() as Cliente
	var luz := OmniLight3D.new()
	luz.light_color = Color("#FFFDF2")
	luz.omni_range = 2.2
	luz.light_energy = 4.0
	luz.position.z = 0.1
	add_child(luz)
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 0.0, 0.28)
	tw.tween_callback(luz.queue_free)
	Visuais.tocar_em("camera_troca", global_position, -4.0)
	Efeitos.brilho(c.loja, global_position)
	RedeVaral._daqui("selfie", _autor, _receita)
