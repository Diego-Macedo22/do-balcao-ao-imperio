class_name TelaMontagem
extends TelaBase
## Bancada de montagem: monta o lanche na ordem que quiser e embrulha. A carne vem da chapa, na mão
## (aqui só aparece como anda cada carne na chapa, pra não deixar queimar).

var bancada: BancadaMontagem
var _indice_ticket := 0
var _rot_ticket: Label
var _rot_ponto: Label
var _rot_montagem: Label
var _bt_embrulhar: Button
var _bt_cortar: Button
var _icones_ticket: HBoxContainer  # a pilha do pedido em ícones, de baixo (esquerda) pra cima
var _ticket_desenhado := "-"
var modo: ModoBancada  # a câmera em cima da bancada e os potinhos 3D
var _ui: Dictionary = {}  # cartões e botões em volta da bancada (LayoutBancada)
var _bt_lixo: Button


func montar() -> void:
	titulo.text = Dados.t("montagem_titulo")
	_fundo.color = Color(0, 0, 0, 0.0)
	esconder_painel()  # nada de painel no meio: a bancada fica à vista e livre pro toque
	_ui = LayoutBancada.criar(self)
	# pedido (em cima)
	var topo: VBoxContainer = _ui["topo"]
	var linha_t := HBoxContainer.new()
	topo.add_child(linha_t)
	linha_t.add_child(Tema.botao("◀", func(): _trocar_ticket(-1), Vector2(60, 56)))
	_rot_ticket = Tema.rotulo("", 20, Tema.DESTAQUE)
	_rot_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_ticket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rot_ticket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rot_ticket.max_lines_visible = 2
	linha_t.add_child(_rot_ticket)
	linha_t.add_child(Tema.botao("▶", func(): _trocar_ticket(1), Vector2(60, 56)))
	_icones_ticket = HBoxContainer.new()
	_icones_ticket.alignment = BoxContainer.ALIGNMENT_CENTER
	_icones_ticket.add_theme_constant_override("separation", 4)
	topo.add_child(_icones_ticket)
	# chapa e o que já está no lanche (à esquerda)
	var info: VBoxContainer = _ui["info"]
	info.add_child(Tema.rotulo(Dados.t("montagem_na_chapa"), 18, Tema.DESTAQUE))
	_rot_ponto = Tema.rotulo("", 17)
	_rot_ponto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rot_ponto.max_lines_visible = 4
	info.add_child(_rot_ponto)
	info.add_child(HSeparator.new())
	info.add_child(Tema.rotulo(Dados.t("montagem_no_lanche"), 18, Tema.DESTAQUE))
	_rot_montagem = Tema.rotulo("", 17)
	_rot_montagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rot_montagem.max_lines_visible = 9
	info.add_child(_rot_montagem)
	# ações (à direita, botões grandes)
	var lado: VBoxContainer = _ui["lado"]
	_bt_cortar = LayoutBancada.acao("", _on_cortar, Tema.DESTAQUE, lado)
	_bt_lixo = LayoutBancada.acao(Dados.t("montagem_lixo"), _on_lixo, Color(), lado)
	_bt_embrulhar = LayoutBancada.acao(Dados.t("montagem_embrulhar"), _on_embrulhar, Tema.SUCESSO.darkened(0.15), lado)
	LayoutBancada.acao(Dados.t("montagem_sair"), fechar, Tema.ALERTA.darkened(0.15), lado)
	var dica: Label = _ui["dica"]
	dica.text = Dados.t("bancada_dica_preparo" if Jogo.fase == "fechada" else "bancada_dica")
	var lista := Jogo.ingredientes_em_uso().filter(func(i): return not Proteina.eh(i) and not Jogo.eh_da_pizza(i) and not Pratos.DA_ESPERA.has(i))  # carne, frango... vêm do fogo; massa e cia. são da pizza
	if bancada != null:
		for ing in bancada.espera:  # salsicha e asinhas fritas esperando no potinho
			if not (bancada.espera[ing] as Array).is_empty() and not lista.has(ing):
				lista.append(ing)
	if bancada != null and bancada.is_inside_tree():
		modo = ModoBancada.new()
		modo.iniciar(bancada, lista)
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(false)  # o pedido já está no cartão de cima (e no trilho)


func _process(_delta: float) -> void:
	if modo != null and is_instance_valid(modo) and _ui.has("dica"):
		(_ui["dica"] as Label).text = Dados.t("bancada_dica_mira") if modo.mira_ativa() else Dados.t("bancada_dica_preparo" if Jogo.fase == "fechada" else "bancada_dica")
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
	# tábua: o que espera a faquinha
	_bt_cortar.visible = bancada.na_tabua != ""
	if bancada.cortando:
		_bt_cortar.text = Dados.t("montagem_cortando")
	elif bancada.na_tabua != "":
		_bt_cortar.text = Dados.t("montagem_cortar", {"ing": Dados.nome_ingrediente(bancada.na_tabua).to_lower()})
	_bt_cortar.disabled = bancada.cortando
	_bt_embrulhar.text = Dados.t("montagem_fechar_pastel" if bancada.prato() == "pastel" else "montagem_embrulhar")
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
	if loja != null and bancada.prato() == "pastel" and not loja.jogador.mao_vazia():
		_bt_embrulhar.disabled = true  # o pastel cru vai na mão
	_bt_lixo.disabled = bancada.montagem.is_empty() and bancada.na_tabua == "" and not bancada.palitos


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
	var feito := bancada.embrulhar()
	if str(feito.get("tipo", "")) == "pastel_cru":
		loja.jogador.segurar(feito)  # vai na mão pra fritadeira (não na bandeja)
	else:
		loja.jogador.receber_lanche(feito)
	Visuais.tocar("embrulhar_som")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


## Toque fora dos cartões e botões vai pra bancada 3D: pegar, soltar, cortar. Botão direito larga.
func _input(event: InputEvent) -> void:
	LayoutBancada.toque_na_bancada(self, _ui, modo, event)


func fechar() -> void:
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if modo != null and is_instance_valid(modo):
		modo.sair()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	super.fechar()


func _exit_tree() -> void:
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if modo != null and is_instance_valid(modo) and not modo._saindo:
		modo.sair()
