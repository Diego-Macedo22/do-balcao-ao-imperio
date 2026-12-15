extends Node
## Ponto de entrada: configura os controles, mostra o menu inicial e abre a loja.

const LOGO := "res://assets/ui/logo.svg"
const LOGO_CURVAS := "res://assets/ui/logo_curvas.svg"  # o letreiro em curvas (o Godot não desenha <text>)
const MENU_FUNDO := "res://assets/ui/menu_fundo.png"

var _menu: Control
var _loja: Loja


func _ready() -> void:
	_mostrar_menu()


# --- Menu inicial ---------------------------------------------------------------

func _mostrar_menu() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_menu = Control.new()
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.theme = Tema.criar()
	camada.add_child(_menu)
	var fundo := ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(fundo)
	if ResourceLoader.exists(MENU_FUNDO):  # ilustração da Marin
		var arte := TextureRect.new()
		arte.texture = load(MENU_FUNDO)
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_menu.add_child(arte)
	# Com a ilustração, o menu fica no céu (metade de cima) e deixa a lanchonete à mostra.
	var com_arte := ResourceLoader.exists(MENU_FUNDO)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if com_arte else Control.PRESET_FULL_RECT)
	if com_arte:
		centro.offset_top = 16
		centro.offset_bottom = 380
	_menu.add_child(centro)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10 if com_arte else 18)
	caixa.custom_minimum_size = Vector2(620, 0)
	centro.add_child(caixa)
	var titulo: Control
	if ResourceLoader.exists(LOGO):  # logo da Marin
		titulo = _logo()
	else:
		var l := Tema.titulo(Dados.t("titulo_jogo"), 72, Tema.DESTAQUE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo = l
	titulo.name = "Titulo"
	caixa.add_child(titulo)
	var sub := _plaquinha(Tema.rotulo(Dados.t("subtitulo"), 22, Tema.TEXTO))
	caixa.add_child(sub)
	var fileira := HBoxContainer.new()
	fileira.alignment = BoxContainer.ALIGNMENT_CENTER
	fileira.add_theme_constant_override("separation", 20)
	caixa.add_child(fileira)
	var botoes: Array[Control] = []
	if Jogo.carregar():
		botoes.append(Tema.botao(Dados.t("menu_continuar", {"dia": Jogo.dia}), _iniciar_loja, Vector2(300, 72)))
	botoes.append(Tema.botao(Dados.t("menu_novo"), _escolher_personagem.bind(caixa), Vector2(300, 72)))
	var bt_graficos := Tema.botao(Dados.t("pausa_graficos", {"qual": Graficos.nome()}), func(): pass, Vector2(250, 72))
	bt_graficos.pressed.connect(func():
		Graficos.definir(Graficos.proxima())
		bt_graficos.text = Dados.t("pausa_graficos", {"qual": Graficos.nome()}))
	botoes.append(bt_graficos)
	for b in botoes:
		fileira.add_child(b)
	_animar_menu(titulo, sub, botoes)


## Título cai do alto e quica, depois fica balançando de leve; botões entram um de cada vez.
func _animar_menu(titulo: Control, sub: Control, botoes: Array[Control]) -> void:
	await get_tree().process_frame  # deixa o container posicionar antes de animar
	if not is_instance_valid(titulo):
		return
	titulo.pivot_offset = titulo.size / 2.0
	var y_titulo := titulo.position.y
	titulo.position.y -= 420.0
	var tw := titulo.create_tween()
	tw.tween_property(titulo, "position:y", y_titulo, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		var bob := titulo.create_tween().set_loops()
		bob.tween_property(titulo, "rotation", 0.025, 1.2).set_trans(Tween.TRANS_SINE)
		bob.tween_property(titulo, "rotation", -0.025, 1.2).set_trans(Tween.TRANS_SINE))
	sub.modulate.a = 0.0
	sub.create_tween().tween_property(sub, "modulate:a", 1.0, 0.4).set_delay(0.6)
	for i in botoes.size():
		var b := botoes[i]
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2.ZERO
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.35).set_delay(0.75 + 0.12 * i) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Logo da Marin: o hambúrguer vem do SVG; o letreiro é montado com a fonte do jogo,
## porque o importador de SVG do Godot não desenha <text>.
func _logo() -> Control:
	if ResourceLoader.exists(LOGO_CURVAS):
		var arte := TextureRect.new()
		arte.texture = load(LOGO_CURVAS)
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		arte.custom_minimum_size = Vector2(680, 210)
		return arte
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 18)
	var svg: Texture2D = load(LOGO)
	var k := svg.get_width() / 1100.0  # viewBox do logo.svg
	var recorte := AtlasTexture.new()
	recorte.atlas = svg
	recorte.region = Rect2(Vector2(76, 58) * k, Vector2(250, 222) * k)
	var burger := TextureRect.new()
	burger.texture = recorte
	burger.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	burger.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	burger.custom_minimum_size = Vector2(170, 150)
	linha.add_child(burger)
	var nome := VBoxContainer.new()
	nome.add_theme_constant_override("separation", -26)
	nome.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_child(nome)
	for parte: Array in [["Do Balcão", Tema.TEXTO], ["ao Império", Tema.DESTAQUE]]:
		var l := Tema.titulo(parte[0], 84, parte[1])
		l.add_theme_font_override("font", Tema.fonte(true))
		l.add_theme_color_override("font_outline_color", Tema.SUPERFICIE)
		l.add_theme_constant_override("outline_size", 18)
		l.add_theme_color_override("font_shadow_color", Color(Tema.TEXTO, 0.35))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.add_child(l)
	return linha


## Cartão creme por trás de um texto, para ler bem em cima da ilustração.
func _plaquinha(conteudo: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(Tema.SUPERFICIE, 0.92)
	estilo.set_corner_radius_all(18)
	estilo.content_margin_left = 22
	estilo.content_margin_right = 22
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", estilo)
	if conteudo is Label:
		(conteudo as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(conteudo as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(conteudo)
	return p


func _escolher_personagem(caixa: VBoxContainer) -> void:
	for filho in caixa.get_children():
		filho.queue_free()
	var cartao := PanelContainer.new()  # painel do tema, por cima da ilustração
	caixa.add_child(cartao)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 18)
	cartao.add_child(dentro)
	var pergunta := Tema.rotulo(Dados.t("menu_escolha_personagem"), 40, Tema.DESTAQUE)
	pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(pergunta)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	dentro.add_child(h)
	# Mina e o protagonista masculino com o mesmo peso (direção do Diego)
	for id in ["mina", "masculino"]:
		h.add_child(Tema.botao(Dados.t("personagem_" + id), _escolher_cozinha.bind(caixa, id), Vector2(290, 160)))


## Cozinha inicial (direção do Diego): o jogador escolhe a cara do restaurante; as outras ele libera
## depois, no computador, na ordem que quiser.
func _escolher_cozinha(caixa: VBoxContainer, personagem: String) -> void:
	for filho in caixa.get_children():
		filho.queue_free()
	var cartao := PanelContainer.new()
	caixa.add_child(cartao)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 18)
	cartao.add_child(dentro)
	var pergunta := Tema.rotulo(Dados.t("menu_escolha_cozinha"), 40, Tema.DESTAQUE)
	pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(pergunta)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	dentro.add_child(h)
	for id in Cozinhas.disponiveis():
		var pratos: Array = Cozinhas.pratos_de(id).map(func(p): return Extras.nome(p))
		var b := Tema.botao("%s\n%s" % [Cozinhas.nome(id), ", ".join(pratos.slice(0, 3))],
			_intro.bind(caixa, personagem, id), Vector2(330, 170))
		b.name = "Cozinha_" + id
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Tema.pintar_botao(b, Cozinhas.cor(id).lightened(0.55))
		h.add_child(b)
	var dica := Tema.rotulo(Dados.t("menu_cozinha_dica"), 22)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.custom_minimum_size.x = 620
	dentro.add_child(dica)


func _intro(caixa: VBoxContainer, personagem: String, cozinha: String = "") -> void:
	Jogo.novo_jogo(personagem, cozinha)
	for filho in caixa.get_children():
		filho.queue_free()
	var cartao := PanelContainer.new()
	caixa.add_child(cartao)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 18)
	cartao.add_child(dentro)
	var texto := Tema.rotulo(Dados.t("intro"), 26)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = 620
	dentro.add_child(texto)
	dentro.add_child(Tema.botao(Dados.t("intro_botao"), _iniciar_loja, Vector2(0, 80)))


func _iniciar_loja() -> void:
	_menu.get_parent().queue_free()
	_loja = Loja.new()
	_loja.name = "Loja"
	add_child(_loja)
