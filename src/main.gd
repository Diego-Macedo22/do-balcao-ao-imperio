extends Node
## Ponto de entrada: configura os controles, mostra o menu inicial e abre a loja.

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
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(centro)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 18)
	caixa.custom_minimum_size = Vector2(620, 0)
	centro.add_child(caixa)
	var titulo := Tema.rotulo(Dados.t("titulo_jogo"), 64, Tema.DESTAQUE)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)
	var sub := Tema.rotulo(Dados.t("subtitulo"), 24, Color(Tema.TEXTO, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(sub)
	if Jogo.carregar():
		caixa.add_child(Tema.botao(Dados.t("menu_continuar", {"dia": Jogo.dia}), _iniciar_loja, Vector2(0, 80)))
	caixa.add_child(Tema.botao(Dados.t("menu_novo"), _escolher_personagem.bind(caixa), Vector2(0, 80)))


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
