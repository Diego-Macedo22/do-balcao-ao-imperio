class_name QuadroEspecial
extends Node3D
## O quadro-negro do balcão com o Especial do Dia: nome, preço e a foto do prato, dos dois lados (cliente e você).
## Acabou um ingrediente, ganha a faixa de ESGOTADO. Sem especial hoje, o quadro nem aparece.

var _titulos: Array[Label3D] = []
var _nomes: Array[Label3D] = []
var _precos: Array[Label3D] = []
var _faixas: Array[Label3D] = []
var _fotos: Array[Sprite3D] = []
var _estado := ""


## No balcão, do lado da registradora.
static func por_no_balcao(caixa: ObjetoLoja) -> QuadroEspecial:
	if caixa == null or caixa.has_node("QuadroEspecial"):
		return null
	var q := QuadroEspecial.new()
	q.name = "QuadroEspecial"
	q.position = Vector3(caixa.tamanho.x / 2.0 + 0.2, 0.0, 0.04)
	caixa.add_child(q)
	return q


func _ready() -> void:
	add_child(Visuais.modelo("loja", "quadro_especial", "lanchonete", Vector3(0.3, 0.36, 0.14), {"cor": Color("#3E5A4C"), "cru": true}))
	for lado in 2:
		var face := Node3D.new()
		face.rotation.y = PI * lado
		add_child(face)
		var placa := Node3D.new()  # as faces do cavalete são inclinadas
		placa.position = Vector3(0, 0.185, 0.041)
		placa.rotation.x = -0.17
		face.add_child(placa)
		_titulos.append(_texto(placa, Vector3(0, 0.118, 0), 20, Color("#F2C14E")))
		_nomes.append(_texto(placa, Vector3(0, 0.076, 0), 26, Color("#FFF8EE")))
		_precos.append(_texto(placa, Vector3(0, -0.108, 0), 34, Color("#BFE3A8")))
		var f := Sprite3D.new()
		f.pixel_size = 0.115 / 256.0
		f.position = Vector3(0, -0.018, 0.001)
		f.shaded = false
		placa.add_child(f)
		_fotos.append(f)
		var faixa := _texto(placa, Vector3(0, -0.018, 0.006), 36, Color("#FF7A66"))
		faixa.rotation.z = 0.28
		faixa.outline_size = 12
		faixa.outline_modulate = Color("#2A1A14")
		_faixas.append(faixa)
	Eventos.estoque_mudou.connect(atualizar)
	Dados.idioma_mudou.connect(atualizar)
	atualizar()


static func _texto(pai: Node3D, onde: Vector3, tam: int, cor: Color) -> Label3D:
	var l := Label3D.new()
	l.pixel_size = 0.00085
	l.font_size = tam
	l.outline_size = 0
	l.modulate = cor
	l.position = onde
	l.width = 300
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.line_spacing = -6
	l.double_sided = false
	pai.add_child(l)
	return l


func atualizar() -> void:
	var vale := EspecialDaCasa.vale_hoje() and Jogo.ramo == Negocio.PADRAO
	visible = vale
	if not vale:
		_estado = ""
		return
	var acabou := EspecialDaCasa.falta() != ""
	var agora := "%s|%s|%s|%s|%s" % [Dados.idioma, EspecialDaCasa.nome(), Jogo.preco_receita(EspecialDaCasa.ID), acabou, Jogo.especial["ingredientes"]]
	if agora == _estado:
		return
	_estado = agora
	for i in 2:
		_titulos[i].text = Dados.t("especial_do_dia")
		_nomes[i].text = EspecialDaCasa.nome()
		_precos[i].text = "R$ " + Dados.reais(Jogo.preco_receita(EspecialDaCasa.ID))
		_faixas[i].text = Dados.t("especial_esgotado") if acabou else ""
		_fotos[i].modulate = Color(1, 1, 1, 0.35 if acabou else 1.0)
	_fotografar()


## A foto é o prato de verdade, montado pelo jogo.
func _fotografar() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := Vitrine.new(Vector2i(256, 256))
	add_child(vp)
	vp.mostrar_no(TelaReceitas.prato_pronto(EspecialDaCasa.ID))
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var tex := ImageTexture.create_from_image(vp.get_texture().get_image())
	for f in _fotos:
		f.texture = tex
	vp.queue_free()
