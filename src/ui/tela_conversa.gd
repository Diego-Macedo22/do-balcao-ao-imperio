class_name TelaConversa
extends TelaBase
## Conversa no balcão: a pessoa, o que ela disse e 2 ou 3 respostas. Depois de escolher, mostra o que ela
## respondeu e o que mudou. O jogo espera (pausado): ler com calma não queima lanche.
## As conversas vêm prontas do Bairro (montar_conversa, conversa_sempre, conversa_satisfacao).

const LARGURA := 420.0
const ROXO := Color("#8A63D2")  # roxo = gente do bairro

var cliente: Cliente
var conversa: Dictionary = {}
var _opcoes: VBoxContainer
var _fala: Label
var _quem: Label
var _aberta_em := Time.get_ticks_msec()  # o toque que abriu não pode escolher junto (o botão fica no mesmo canto)
var _escolhida: Dictionary = {}
var _nome_novo: LineEdit
var _entregue := false  # a loja já soube do resultado


func montar() -> void:
	var id := str(cliente.fixo.get("id", ""))
	esconder_painel()
	cliente.calar()  # o que ele tem pra dizer está no cartão
	_fundo.color = Color(0, 0, 0, 0.12)
	# quem fala fica embaixo à esquerda e as respostas à direita: o meio é do cliente, nas duas câmeras
	var cartao := PanelContainer.new()
	cartao.name = "Fala"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.set_corner_radius_all(20)
	sb.border_color = ROXO
	sb.set_border_width_all(4)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0.25, 0.12, 0.05, 0.3)
	sb.shadow_size = 8
	cartao.add_theme_stylebox_override("panel", sb)
	_no_canto(cartao, true)
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 14)
	cartao.add_child(corpo)
	corpo.add_child(retrato_moldura(ClientesFixos.retrato(cliente.fixo if id != "" else {"modelo": cliente._modelo_id}), 116.0))
	var lado := VBoxContainer.new()
	lado.custom_minimum_size.x = 350
	corpo.add_child(lado)
	_quem = Tema.titulo(str(cliente.fixo.get("nome", Dados.t("bairro_cliente"))), 26, ROXO)
	lado.add_child(_quem)
	_fala = Tema.rotulo(str(conversa.get("fala", "")), 23)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.custom_minimum_size = Vector2(350, 60)
	lado.add_child(_fala)
	_opcoes = VBoxContainer.new()
	_opcoes.name = "Opcoes"
	_opcoes.add_theme_constant_override("separation", 10)
	_no_canto(_opcoes, false)
	if bool(conversa.get("dica", false)):
		lado.add_child(Tema.rotulo(Dados.t("conversa_dica_sempre"), 20, Color(Tema.TEXTO, 0.7)))
	var ops: Array = conversa.get("opcoes", [])
	for i in ops.size():
		_opcoes.add_child(_botao_opcao(i, ops[i]))
	if str(conversa.get("especial", "")) == "apelido":
		_campo_apelido()
	Visuais.tocar("pop_ui", -4.0)
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS


## Prende no canto de baixo e cresce pra cima.
func _no_canto(c: Control, esquerda: bool) -> void:
	c.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if esquerda else Control.PRESET_BOTTOM_RIGHT)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.grow_horizontal = Control.GROW_DIRECTION_END if esquerda else Control.GROW_DIRECTION_BEGIN
	c.offset_left = 24.0 if esquerda else -24.0
	c.offset_right = c.offset_left
	c.offset_top = -24.0
	c.offset_bottom = -24.0
	add_child(c)


## Quanto custa escolher isso, em dinheiro (o efeito na pessoa o jogador descobre).
func custo(op: Dictionary) -> String:
	var ef: Dictionary = op.get("ef", {})
	if ef.has("fiado") and cliente.pedido.receita != "":
		return Dados.t("conversa_custo_" + str(ef["fiado"]), {"valor": Dados.reais(Jogo.preco_receita(cliente.pedido.receita))})
	if float(ef.get("din", 0.0)) < 0.0:
		return "− R$ " + Dados.reais(-float(ef["din"]))
	return ""


## Foto redonda nos cantos, com moldura creme (também usada no caderninho).
static func retrato_moldura(foto: Texture2D, lado: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#F7D9A8")
	sb.set_corner_radius_all(int(lado * 0.12))
	sb.border_color = Tema.MADEIRA
	sb.set_border_width_all(4)
	sb.set_content_margin_all(4)
	p.add_theme_stylebox_override("panel", sb)
	var t := TextureRect.new()
	t.texture = foto
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(lado, lado)
	p.add_child(t)
	return p


func _botao_opcao(i: int, op: Dictionary) -> Button:
	var falta := motivo(op)
	var pe := falta if falta != "" else custo(op)
	var b := Tema.botao(("" if Jogo.usar_toque() else "%d. " % (i + 1)) + str(op["t"]) + ("\n" + pe if pe != "" else ""),
		escolher.bind(i), Vector2(LARGURA, 84))
	b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = falta != ""
	return b


## O que falta pra poder escolher ("" = pode).
static func motivo(op: Dictionary) -> String:
	if float(op.get("precisa", 0.0)) > 0.0 and Jogo.dinheiro < float(op["precisa"]):
		return Dados.t("conversa_falta_dinheiro", {"valor": Dados.reais(float(op.get("precisa", 0.0)))})
	if str(op.get("ef", {}).get("fiado", "")) == "casa" and Jogo.nivel < 5 and int(Bairro.hoje().get("cortesias", 0)) > 0:
		return Dados.t("conversa_so_uma")  # casa pequena não aguenta dar lanche toda hora
	for ing in op.get("precisa_estoque", {}):
		if int(Jogo.estoque_reserva.get(ing, 0)) < int(op["precisa_estoque"][ing]):
			return Dados.t("conversa_falta_estoque", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	return ""


func _campo_apelido() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_opcoes.add_child(h)
	_nome_novo = LineEdit.new()
	_nome_novo.placeholder_text = Dados.t("conversa_apelido_seu")
	_nome_novo.max_length = 18
	_nome_novo.custom_minimum_size = Vector2(LARGURA - 130.0, 80)
	_nome_novo.add_theme_font_size_override("font_size", 24)
	var papel := StyleBoxFlat.new()
	papel.bg_color = Color("#FFF8EA")
	papel.border_color = Color("#8A63D2")
	papel.set_border_width_all(3)
	papel.set_corner_radius_all(14)
	papel.set_content_margin_all(14)
	for est in ["normal", "focus"]:
		_nome_novo.add_theme_stylebox_override(est, papel)
	_nome_novo.add_theme_color_override("font_color", Tema.TEXTO)
	_nome_novo.add_theme_color_override("caret_color", Tema.TEXTO)
	_nome_novo.add_theme_color_override("font_placeholder_color", Color(Tema.TEXTO, 0.55))
	_nome_novo.text_submitted.connect(func(_t): _apelido_escrito())
	h.add_child(_nome_novo)
	h.add_child(Tema.botao(Dados.t("conversa_apelido_ok"), _apelido_escrito, Vector2(120, 80)))


func _apelido_escrito() -> void:
	var n := _nome_novo.text.strip_edges()
	if n == "":
		_nome_novo.grab_focus()
		return
	_resolver({"t": n, "r": Dados.t("conversa_batizou", {"nome": n}), "ef": {"apelido": n, "v": 1, "coracao": 1}})


func escolher(i: int) -> void:
	var ops: Array = conversa.get("opcoes", [])
	if i < 0 or i >= ops.size() or motivo(ops[i]) != "":
		return
	_resolver(ops[i])


func _resolver(op: Dictionary) -> void:
	if not _escolhida.is_empty() or not is_instance_valid(cliente) or Time.get_ticks_msec() - _aberta_em < 300:
		return
	_escolhida = op
	var id := str(cliente.fixo.get("id", ""))
	var linhas := Bairro.aplicar(op.get("ef", {}), id, str(conversa.get("id", "")), loja, cliente)
	Visuais.tocar("pop_ui", -4.0)
	if id != "":
		_quem.text = Bairro.nome(id)  # acabou de ganhar apelido
	_fala.text = str(op.get("r", "..."))
	for filho in _opcoes.get_children():
		filho.queue_free()
	for l in linhas:
		_opcoes.add_child(_etiqueta(str(l)))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	_opcoes.add_child(h)
	h.add_child(Tema.botao(Dados.t("conversa_ok"), _on_fechar, Vector2(260, 84)))


func _etiqueta(texto: String) -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FBE3B5")
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(Tema.rotulo(texto, 20))
	(p.get_child(0) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	return p


## ✕ sem escolher: o cliente continua esperando a resposta.
func _on_fechar() -> void:
	if _escolhida.is_empty():
		fechar()
		return
	_avisar_loja()
	# anotar pode ter aberto o cartão "Receita nova!" no lugar desta tela
	if loja._tela_aberta == self:
		fechar()


func fechar() -> void:
	for n in ["Fala", "Opcoes"]:
		var c := get_node_or_null(n) as Control
		if c != null:
			c.visible = false
	super.fechar()


func _avisar_loja() -> void:
	if _entregue or _escolhida.is_empty():
		return
	_entregue = true
	loja.conversa_terminada(cliente, conversa, _escolhida)


func _exit_tree() -> void:
	if loja != null and loja.is_inside_tree():
		_avisar_loja()
	if loja == null or not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()
	elif event is InputEventKey and event.pressed and not event.echo:
		var n: int = (event as InputEventKey).physical_keycode - KEY_1
		if _escolhida.is_empty() and n >= 0 and n < 3:
			get_viewport().set_input_as_handled()
			escolher(n)
		elif not _escolhida.is_empty() and event.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
			get_viewport().set_input_as_handled()
			_on_fechar()
