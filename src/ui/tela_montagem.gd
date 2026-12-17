class_name TelaMontagem
extends TelaBase
## Bancada de montagem: monta o lanche na ordem que quiser e embrulha. A carne vem da chapa, na mão
## (aqui só aparece como anda cada carne na chapa, pra não deixar queimar).

var bancada: BancadaMontagem
var _indice_ticket := 0
var _rot_ticket: Label
var _rot_ponto: Label
var _bts_ing: Dictionary = {}
var _rot_montagem: Label
var _bt_embrulhar: Button
var _bt_cortar: Button
var _icones_ticket: HBoxContainer  # a pilha do pedido em ícones, de baixo (esquerda) pra cima
var _ticket_desenhado := "-"
var modo: ModoBancada  # a câmera em cima da bancada e os potinhos 3D


func montar() -> void:
	titulo.text = Dados.t("montagem_titulo")
	titulo.visible = false  # a bancada fica à vista: o painel é só uma faixa embaixo
	painel.custom_minimum_size = Vector2(1100, 0)
	_fundo.color = Color(0, 0, 0, 0.0)
	var centro := painel.get_parent() as Control
	centro.anchor_top = 0.7

	var topo := linha()
	var bt_ant := Tema.botao("◀", func(): _trocar_ticket(-1), Vector2(64, 56))
	_rot_ticket = Tema.rotulo("", 26, Tema.DESTAQUE)
	_rot_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_ticket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bt_prox := Tema.botao("▶", func(): _trocar_ticket(1), Vector2(64, 56))
	topo.add_child(bt_ant)
	topo.add_child(_rot_ticket)
	topo.add_child(bt_prox)
	_icones_ticket = linha()
	_icones_ticket.alignment = BoxContainer.ALIGNMENT_CENTER
	_icones_ticket.add_theme_constant_override("separation", 4)

	var meio := linha()
	# coluna da chapa
	var col_chapa := VBoxContainer.new()
	col_chapa.custom_minimum_size = Vector2(280, 0)
	meio.add_child(col_chapa)
	col_chapa.add_child(Tema.rotulo(Dados.t("montagem_na_chapa"), 22, Tema.DESTAQUE))
	_rot_ponto = Tema.rotulo("", 22)
	_rot_ponto.autowrap_mode = TextServer.AUTOWRAP_WORD
	col_chapa.add_child(_rot_ponto)
	# grade de ingredientes
	var grade := GridContainer.new()
	var lista := Jogo.ingredientes_em_uso().filter(func(i): return not Proteina.eh(i) and not Jogo.eh_da_pizza(i))  # carne, frango... vêm do fogo; massa e cia. são da pizza
	grade.columns = 2 if lista.size() <= 8 else 3
	var tam := Vector2(190, 80) if lista.size() <= 8 else Vector2(150, 62)
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	meio.add_child(grade)
	grade.visible = false  # os ingredientes agora são os potinhos 3D em cima da bancada (ModoBancada)
	for ing in lista:
		var b := Tema.botao("", _on_ingrediente.bind(ing), tam)
		var icone := Visuais.icone(ing)
		if icone != null:
			b.icon = icone
			b.expand_icon = true
		grade.add_child(b)
		_bts_ing[ing] = b
	# coluna da montagem
	var col_mont := VBoxContainer.new()
	col_mont.custom_minimum_size = Vector2(250, 0)
	col_mont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.add_child(col_mont)
	_rot_montagem = Tema.rotulo("", 22)
	_rot_montagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_mont.add_child(_rot_montagem)
	_bt_cortar = Tema.botao("", _on_cortar, Vector2(240, 72))
	col_mont.add_child(_bt_cortar)
	_rot_montagem.add_theme_font_size_override("font_size", 18)
	_rot_ponto.add_theme_font_size_override("font_size", 18)
	var dica := Tema.rotulo(Dados.t("bancada_dica_preparo" if Jogo.fase == "fechada" else "bancada_dica"), 18, Color(Tema.TEXTO, 0.8))
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.custom_minimum_size = Vector2(300, 0)
	dica.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.add_child(dica)
	if bancada != null and bancada.is_inside_tree():
		modo = ModoBancada.new()
		modo.iniciar(bancada, lista)

	var baixo := linha()
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	baixo.add_child(Tema.botao(Dados.t("montagem_lixo"), _on_lixo, Vector2(200, 72)))
	_bt_embrulhar = Tema.botao(Dados.t("montagem_embrulhar"), _on_embrulhar, Vector2(260, 72))
	baixo.add_child(_bt_embrulhar)
	baixo.add_child(Tema.botao(Dados.t("montagem_sair"), fechar, Vector2(200, 72)))


func _process(_delta: float) -> void:
	# pedido selecionado
	var tickets: Array = loja.tickets
	if tickets.is_empty():
		_rot_ticket.text = Dados.t("montagem_livre")
	else:
		_indice_ticket = clampi(_indice_ticket, 0, tickets.size() - 1)
		var p: Pedido = tickets[_indice_ticket]
		var nomes: Array = []
		for ing in p.esperado(Dados.ramo(Jogo.ramo)):
			nomes.append(Dados.nome_ingrediente(ing))
		if p.fritas:
			nomes.append(Dados.t("item_fritas"))
		if p.bebida != "":
			nomes.append(MaquinaBebida.nome(p.bebida))
		if p.extra != "":
			nomes.append(Extras.nome(p.extra))
		_rot_ticket.text = "#%d %s\n%s" % [p.numero, p.resumo(), " + ".join(nomes)]
		_desenhar_ticket(p.esperado(Dados.ramo(Jogo.ramo)), str(p.numero))
	if tickets.is_empty():
		_desenhar_ticket([], "")
	# como anda cada carne na chapa
	var chapa: Chapa = loja.chapa
	if chapa == null or chapa.carnes.is_empty():
		_rot_ponto.text = Dados.t("ponto_vazia")
	else:
		var linhas_chapa: Array = []
		for c in chapa.carnes:
			var p := chapa.ponto(c)
			var txt := Dados.t("ponto_" + p)
			if p == "cru":
				txt = Dados.t("chapa_virar") if chapa.precisa_virar(c) else Dados.t("ponto_cru")
			linhas_chapa.append("%d. %s" % [int(c["lugar"]) + 1, txt])
		_rot_ponto.text = "\n".join(linhas_chapa)
	for ing in _bts_ing:
		var n := int(Jogo.estoque_estacao.get(ing, 0))
		var b: Button = _bts_ing[ing]
		b.text = "%s (%d)" % [Dados.nome_ingrediente(ing), n]
		b.disabled = n <= 0 or bancada.na_tabua != "" or bancada.cortando \
			or (ing == "pao" and bancada.montagem.has("pao")) \
			or (bancada.palitos and bancada.eh_de_fritar(ing))
	# tábua: o que espera a faquinha
	_bt_cortar.visible = bancada.na_tabua != ""
	if bancada.cortando:
		_bt_cortar.text = Dados.t("montagem_cortando")
	elif bancada.na_tabua != "":
		_bt_cortar.text = Dados.t("montagem_cortar", {"ing": Dados.nome_ingrediente(bancada.na_tabua).to_lower()})
	_bt_cortar.disabled = bancada.cortando
	# montagem
	var tabua := ""
	if bancada.na_tabua != "":
		tabua = Dados.t("montagem_na_tabua", {"ing": Dados.nome_ingrediente(bancada.na_tabua)}) + "\n\n"
	if bancada.palitos:
		tabua += Dados.t("montagem_palitos") + "\n\n"
	if bancada.bebida != "":
		tabua += Dados.t("montagem_bebida", {"bebida": MaquinaBebida.nome(bancada.bebida)}) + "\n\n"
	if bancada.extra != "":
		tabua += Dados.t("montagem_extra", {"item": Extras.nome(bancada.extra)}) + "\n\n"
	if bancada.fritas != "":
		tabua += Dados.t("montagem_fritas", {"ponto": Dados.t("ponto_" + bancada.fritas).to_lower().trim_suffix("!")}) + "\n\n"
	if bancada.montagem.is_empty():
		_rot_montagem.text = tabua + Dados.t("montagem_vazia")
	else:
		var linhas: Array = []
		var i_carne := 0
		for ing in bancada.montagem:
			var nome := Dados.nome_ingrediente(ing)
			if Proteina.eh(ing):
				nome += " (" + Dados.t("ponto_" + str(bancada.pontos_carne[i_carne])).to_lower().trim_suffix("!") + ")"
				i_carne += 1
			linhas.append(nome)
		linhas.reverse()
		_rot_montagem.text = tabua + "\n".join(linhas)
	_bt_embrulhar.disabled = bancada.montagem.is_empty() or bancada.na_tabua != "" or bancada.cortando


## Mostra a pilha do pedido em ícones (Papa Louie): pão → carne → ... → tampa.
func _desenhar_ticket(ings: Array, chave: String) -> void:
	if chave == _ticket_desenhado:
		return
	_ticket_desenhado = chave
	for f in _icones_ticket.get_children():
		f.queue_free()
	var ordem := ings.duplicate()
	if ordem.has("pao"):
		ordem.append("pao")
	for k in ordem.size():
		if k > 0:
			_icones_ticket.add_child(Tema.rotulo("›", 22, Color(Tema.TEXTO, 0.5)))
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = Visuais.icone(str(ordem[k]))
		ic.tooltip_text = Dados.nome_ingrediente(str(ordem[k]))
		_icones_ticket.add_child(ic)


func _trocar_ticket(d: int) -> void:
	_indice_ticket += d
	if loja.tickets.size() > 0:
		_indice_ticket = posmod(_indice_ticket, loja.tickets.size())


func _on_ingrediente(ing: String) -> void:
	bancada.escolher(ing)


func _on_cortar() -> void:
	bancada.cortar()


func _on_lixo() -> void:
	bancada.descartar()


func _on_embrulhar() -> void:
	if bancada.montagem.is_empty():
		return
	loja.jogador.receber_lanche(bancada.embrulhar())
	Visuais.tocar("embrulhar_som")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


## Clique fora da faixa de botões vai pra bancada 3D: pegar, soltar, cortar. Botão direito larga.
func _input(event: InputEvent) -> void:
	if modo == null or not is_instance_valid(modo):
		return
	if event is InputEventMouseButton and event.pressed:
		if painel.get_global_rect().has_point(event.position):
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			modo.clicar(event.position)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			modo._largar()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed and not painel.get_global_rect().has_point(event.position):
		modo.clicar(event.position)
		get_viewport().set_input_as_handled()


func fechar() -> void:
	if modo != null and is_instance_valid(modo):
		modo.sair()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	super.fechar()


func _exit_tree() -> void:
	if modo != null and is_instance_valid(modo) and not modo._saindo:
		modo.sair()
