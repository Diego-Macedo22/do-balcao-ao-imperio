class_name Rival
extends Node3D
## A lanchonete rival do outro lado da rua (Bigode Lanches): o prédio de restaurante rival do Duet,
## de frente pra nossa porta, com a placa da jogada do dia ("PROMOÇÃO 2 POR 1!", "FECHADO PRA REFORMA"...).
## As regras ficam no DiaEspecial; aqui é só o que se vê.

const MODELO := "res://assets/modelos/cidade/pecas/rival_restaurante.glb"
const LETREIRO := "res://assets/modelos/cidade/pecas/letreiro_rival.glb"  # do Duet, mesmo espaço do prédio
const LUGAR := Vector3(-2.0, -0.05, 38.0)  # do outro lado da rua, no estacionamento do shopping
const ESCALA := 1.6  # filial grande: o prédio do Duet 60% maior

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
	# filial grande (pedido do Diego): o Bigode já é o chefão da cidade, a loja dele intimida
	predio.scale = Vector3.ONE * ESCALA
	position = LUGAR
	rotation.y = PI  # a frente (+Z do modelo) olha pra nossa loja
	for g in predio.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var caixa := Vitrine.caixa_de(predio)
	caixa = AABB(caixa.position * ESCALA, caixa.size * ESCALA) if caixa.size.y < 20.0 else caixa
	var topo := caixa.end.y if predio.name != "Placeholder" else 5.0 * ESCALA
	_nome = _letreiro(Dados.t("rival_nome").to_upper(), 150, Color("#FFD34D"), Color("#5A2A6E"))
	_nome.position = Vector3(0, topo + 2.2, 3.0)
	_placa = _letreiro("", 90, Color.WHITE, Color("#C0392B"))
	_placa.position = Vector3(0, topo + 0.6, 3.2)
	if ResourceLoader.exists(LETREIRO):
		# letreiro do Duet por cima da placa antiga: o nome e a placa do dia vão nos painéis dele
		var letreiro: Node3D = (load(LETREIRO) as PackedScene).instantiate()
		predio.add_child(letreiro)  # mesmo espaço (e escala) do prédio
		_encaixar(_nome, letreiro.find_child("texto_nome", true, false), Color("#5A2A6E"), Color("#FFE9A8"))
		_encaixar(_placa, letreiro.find_child("texto_placa", true, false), Color("#C0392B"), Color.WHITE)
	# o Seu Bigode, dono do rival, de braços pra trás na porta dele
	var bigode := Visuais.modelo("personagem", "seu_bigode", "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#6E3F8F")})
	if bigode.name != "Placeholder":
		bigode.rotation.y = 0.0  # de frente pra rua (pra nossa loja)
		bigode.position = Vector3(2.2 * ESCALA, 0.0, (caixa.end.z if predio.name != "Placeholder" else 4.5 * ESCALA) + 1.0)
		add_child(bigode)
	else:
		bigode.free()
	var corpo := StaticBody3D.new()  # sólido: dá pra andar até a porta dele, não atravessar
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = caixa.size
	cs.shape = b
	cs.position = caixa.get_center()
	corpo.add_child(cs)
	add_child(corpo)
	atualizar()


## Texto no painel do letreiro (Empty com extras largura/altura): letra escura, sem flutuar.
func _encaixar(l: Label3D, painel: Node, cor: Color, contorno: Color) -> void:
	if not painel is Node3D:
		return
	var p := painel as Node3D
	var xf := Transform3D()
	var no: Node = p
	while no != null and no != self:  # posição do Empty no espaço do Rival (pode não estar na árvore ainda)
		if no is Node3D:
			xf = (no as Node3D).transform * xf
		no = no.get_parent()
	l.position = xf.origin + Vector3(0, 0, 0.03)
	l.modulate = cor
	l.outline_modulate = contorno
	l.outline_size = 6
	var extras: Dictionary = p.get_meta("extras", {}) if p.has_meta("extras") else {}
	l.set_meta("largura", float(extras.get("largura", 4.0)) * ESCALA)
	l.set_meta("altura", float(extras.get("altura", 0.6)) * ESCALA)
	_ajustar_tamanho(l)


## Cabe no painel: a letra encolhe se o texto for comprido.
func _ajustar_tamanho(l: Label3D) -> void:
	if not l.has_meta("largura") or l.text == "":
		return
	var alt := float(l.get_meta("altura")) * 0.8 / float(l.font_size)
	var larg := float(l.get_meta("largura")) * 0.92 / (float(l.font_size) * 0.62 * l.text.length())
	l.pixel_size = minf(alt, larg)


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
	_nome.text = Dados.t("rival_nome").to_upper()
	_ajustar_tamanho(_nome)
	var j := DiaEspecial.jogada_rival()
	_placa.text = Dados.t("rival_placa_" + j) if j != "" else ""
	_ajustar_tamanho(_placa)
