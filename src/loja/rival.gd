class_name Rival
extends Node3D
## A lanchonete rival do outro lado da rua (Bigode Lanches): o prédio de restaurante rival do Duet,
## de frente pra nossa porta, com a placa da jogada do dia ("PROMOÇÃO 2 POR 1!", "FECHADO PRA REFORMA"...).
## As regras ficam no DiaEspecial; aqui é só o que se vê.

const MODELO := "res://assets/modelos/cidade/pecas/rival_restaurante.glb"
const LUGAR := Vector3(-2.0, -0.14, 36.0)  # do outro lado da rua, no estacionamento do shopping

var _placa: Label3D
var _nome: Label3D


func montar() -> void:
	name = "Rival"
	var predio: Node3D
	if ResourceLoader.exists(MODELO):
		predio = Visuais._instanciar(MODELO)
	if predio == null:
		predio = Visuais.placeholder(Vector3(10, 5, 9), {"cor": Color("#7A4FA0")})
	add_child(predio)
	position = LUGAR
	rotation.y = PI  # a frente (+Z do modelo) olha pra nossa loja
	for g in predio.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var topo := Vitrine.caixa_de(predio).end.y if predio.name != "Placeholder" else 5.0
	_nome = _letreiro(Dados.t("rival_nome").to_upper(), 150, Color("#FFD34D"), Color("#5A2A6E"))
	_nome.position = Vector3(0, topo + 2.2, 3.0)
	_placa = _letreiro("", 90, Color.WHITE, Color("#C0392B"))
	_placa.position = Vector3(0, topo + 0.6, 3.2)
	atualizar()


func _letreiro(texto: String, fonte: int, cor: Color, contorno: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = fonte
	l.pixel_size = 0.01
	l.outline_size = 24
	l.modulate = cor
	l.outline_modulate = contorno
	l.double_sided = true
	add_child(l)
	return l


func atualizar() -> void:
	var j := DiaEspecial.jogada_rival()
	_placa.text = Dados.t("rival_placa_" + j) if j != "" else ""
