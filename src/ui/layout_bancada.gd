class_name LayoutBancada
extends RefCounted
## Layout das bancadas (lanche e pizza) pensado pro celular: a bancada 3D fica no meio, livre pro toque,
## e em volta só o que cabe em qualquer tela (a altura útil é 720):
##   receita — a receita desenhada (PainelReceita), à esquerda; recolhe numa coluna de ícones
##   lado    — os botões grandes de ação (cortar, embrulhar, jogar fora, sair), à direita
## O ✕ da TelaBase fica no canto de cima à direita. A explicação aparece uma vez, como aviso.

const LARGURA_LADO := 250.0

static var _explicou := {}  # dica -> já apareceu nesta partida


static func criar(tela: TelaBase, bancada: Node3D, pizza := false) -> Dictionary:
	var ui := {}
	var receita := PainelReceita.new()
	receita.loja = tela.loja
	receita.bancada = bancada
	receita.pizza = pizza
	tela.add_child(receita)
	ui["receita"] = receita
	ui["topo_painel"] = receita.painel
	ui["aba"] = receita.bt_aba
	# botões à direita, de baixo pra cima (o polegar alcança)
	var lado := VBoxContainer.new()
	lado.name = "Acoes"
	lado.add_theme_constant_override("separation", 10)
	lado.alignment = BoxContainer.ALIGNMENT_END
	lado.anchor_left = 1.0
	lado.anchor_right = 1.0
	lado.anchor_top = 0.0
	lado.anchor_bottom = 1.0
	lado.offset_left = -LARGURA_LADO - 16.0
	lado.offset_right = -16.0
	lado.offset_top = 112.0  # abaixo do ✕
	lado.offset_bottom = -16.0
	lado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(lado)
	ui["lado"] = lado
	return ui


## Conta como a bancada funciona (uma vez por partida, no lugar dos avisos).
static func explicar(chave: String) -> void:
	if not _explicou.has(chave):
		_explicou[chave] = true
		Eventos.avisar(Dados.t(chave), "info")


## Botão grande de ação (dedo no celular: 78 px de altura).
static func acao(texto: String, ao_apertar: Callable, cor := Color(), lado: VBoxContainer = null, icone := "") -> Button:
	var b := Tema.botao(texto, ao_apertar, Vector2(LARGURA_LADO, 78))
	b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if cor != Color():
		Tema.pintar_botao(b, cor)
	if icone != "":
		Tema.por_icone(b, icone, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if lado != null:
		lado.add_child(b)
	return b


## O toque caiu num cartão ou botão (não vai pra bancada 3D)?
static func sobre_ui(tela: TelaBase, ui: Dictionary, pos: Vector2) -> bool:
	if tela.bt_x != null and tela.bt_x.visible and tela.bt_x.get_global_rect().has_point(pos):
		return true
	for k in ["topo_painel", "aba"]:
		var c: Control = ui.get(k)
		if c != null and c.visible and c.get_global_rect().has_point(pos):
			return true
	var lado: Control = ui.get("lado")
	if lado != null:
		for b in lado.get_children():
			if b is Control and b.visible and (b as Control).get_global_rect().has_point(pos):
				return true
	return false


## Clique/toque da tela da bancada: no celular o toque já chega como clique de mouse emulado,
## então só o clique conta (senão um toque vira dois: pega e solta na hora).
static func toque_na_bancada(tela: TelaBase, ui: Dictionary, modo: ModoBancada, event: InputEvent) -> void:
	if modo == null or not is_instance_valid(modo) or modo._saindo:
		return
	var pos := Vector2.INF
	var direito := false
	# arrastar e soltar: dedo (ou botão) levantado longe de onde pegou solta no prato
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not sobre_ui(tela, ui, event.position):
			modo.soltar_arrasto(event.position)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			pos = event.position
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			pos = event.position
			direito = true
	elif event is InputEventScreenTouch and event.pressed \
			and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true):
		pos = event.position
	if pos == Vector2.INF or sobre_ui(tela, ui, pos):
		return
	if direito:
		modo._largar()
	else:
		modo.clicar(pos)
	tela.get_viewport().set_input_as_handled()
