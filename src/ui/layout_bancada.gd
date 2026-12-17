class_name LayoutBancada
extends RefCounted
## Layout das bancadas (lanche e pizza) pensado pro celular: a bancada 3D fica no meio, livre pro toque,
## e em volta só cartõezinhos que cabem em qualquer tela (a altura útil é 720):
##   topo   — o pedido (◀ #3 X-Burger ▶ e a pilha em ícones), no meio em cima
##   info   — como anda a chapa/forno e o que já está no lanche, à esquerda
##   lado   — os botões grandes de ação (cortar, embrulhar, jogar fora, sair), à direita
##   dica   — uma linha de ajuda embaixo
## O ✕ da TelaBase fica no canto de cima à direita.

const LARGURA_LADO := 250.0
const LARGURA_INFO := 290.0
const TOPO_INFO := 214.0  # abaixo do cartão de dia/dinheiro do HUD


static func criar(tela: TelaBase) -> Dictionary:
	var ui := {}
	# pedido em cima
	var topo := _cartao(tela, "CartaoPedido")
	topo.anchor_left = 0.5
	topo.anchor_right = 0.5
	topo.offset_left = -280.0
	topo.offset_right = 280.0
	topo.offset_top = 8.0
	topo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var vt := VBoxContainer.new()
	vt.add_theme_constant_override("separation", 2)
	topo.add_child(vt)
	ui["topo_painel"] = topo
	ui["topo"] = vt
	# situação à esquerda
	var info := _cartao(tela, "CartaoInfo")
	info.offset_left = 16.0
	info.offset_top = TOPO_INFO
	info.custom_minimum_size = Vector2(LARGURA_INFO, 0)
	var vi := VBoxContainer.new()
	vi.add_theme_constant_override("separation", 4)
	info.add_child(vi)
	ui["info_painel"] = info
	ui["info"] = vi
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
	# dica embaixo
	var dica := Tema.rotulo("", 17, Tema.TEXTO)
	dica.name = "Dica"
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(Tema.LANCHONETE_CREME, 0.85)
	fundo.set_corner_radius_all(14)
	fundo.set_content_margin_all(8)
	dica.add_theme_stylebox_override("normal", fundo)
	dica.anchor_left = 0.5
	dica.anchor_right = 0.5
	dica.anchor_top = 1.0
	dica.anchor_bottom = 1.0
	dica.offset_left = -300.0
	dica.offset_right = 300.0
	dica.offset_top = -64.0
	dica.offset_bottom = -10.0
	dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(dica)
	ui["dica"] = dica
	return ui


static func _cartao(tela: Control, nome: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = nome
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(Tema.LANCHONETE_CREME, 0.94)
	caixa.set_corner_radius_all(18)
	caixa.set_content_margin_all(12)
	caixa.border_color = Color(Tema.TEXTO, 0.25)
	caixa.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", caixa)
	tela.add_child(p)
	return p


## Botão grande de ação (dedo no celular: 78 px de altura).
static func acao(texto: String, ao_apertar: Callable, cor := Color(), lado: VBoxContainer = null) -> Button:
	var b := Tema.botao(texto, ao_apertar, Vector2(LARGURA_LADO, 78))
	b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if cor != Color():
		Tema.pintar_botao(b, cor)
	if lado != null:
		lado.add_child(b)
	return b


## O toque caiu num cartão ou botão (não vai pra bancada 3D)?
static func sobre_ui(tela: TelaBase, ui: Dictionary, pos: Vector2) -> bool:
	if tela.bt_x != null and tela.bt_x.visible and tela.bt_x.get_global_rect().has_point(pos):
		return true
	for k in ["topo_painel", "info_painel"]:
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
