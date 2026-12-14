extends Node
## Ponto de entrada: configura os controles, mostra o menu inicial e abre a loja.

const LOGO := "res://assets/ui/logo.svg"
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
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(centro)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 18)
	caixa.custom_minimum_size = Vector2(620, 0)
	centro.add_child(caixa)
	var titulo: Control
	if ResourceLoader.exists(LOGO):  # logo da Marin
		var logo := TextureRect.new()
		logo.texture = load(LOGO)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(620, 300)
		titulo = logo
	else:
		var l := Tema.titulo(Dados.t("titulo_jogo"), 72, Tema.DESTAQUE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo = l
	titulo.name = "Titulo"
	caixa.add_child(titulo)
	var sub := Tema.rotulo(Dados.t("subtitulo"), 24, Color(Tema.TEXTO, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(sub)
	var botoes: Array[Control] = []
	if Jogo.carregar():
		botoes.append(Tema.botao(Dados.t("menu_continuar", {"dia": Jogo.dia}), _iniciar_loja, Vector2(0, 80)))
	botoes.append(Tema.botao(Dados.t("menu_novo"), _escolher_personagem.bind(caixa), Vector2(0, 80)))
	for b in botoes:
		caixa.add_child(b)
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


func _escolher_personagem(caixa: VBoxContainer) -> void:
	for filho in caixa.get_children():
		filho.queue_free()
	var pergunta := Tema.rotulo(Dados.t("menu_escolha_personagem"), 40, Tema.DESTAQUE)
	pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(pergunta)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_child(h)
	# Mina e o protagonista masculino com o mesmo peso (direção do Diego)
	for id in ["mina", "masculino"]:
		h.add_child(Tema.botao(Dados.t("personagem_" + id), _intro.bind(caixa, id), Vector2(290, 160)))


func _intro(caixa: VBoxContainer, personagem: String) -> void:
	Jogo.novo_jogo(personagem)
	for filho in caixa.get_children():
		filho.queue_free()
	var texto := Tema.rotulo(Dados.t("intro"), 26)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(texto)
	caixa.add_child(Tema.botao(Dados.t("intro_botao"), _iniciar_loja, Vector2(0, 80)))


func _iniciar_loja() -> void:
	_menu.get_parent().queue_free()
	_loja = Loja.new()
	_loja.name = "Loja"
	add_child(_loja)
