class_name TelaMontagem
extends TelaBase
## Estação da lanchonete: carne na chapa (ponto certo!) + montar o lanche na ordem que quiser + embrulhar.

var chapa: Chapa
var _indice_ticket := 0
var _rot_ticket: Label
var _rot_ponto: Label
var _barra: ProgressBar
var _bt_carne: Button
var _bts_ing: Dictionary = {}
var _rot_montagem: Label
var _bt_embrulhar: Button


func montar() -> void:
	titulo.text = Dados.t("montagem_titulo")
	painel.custom_minimum_size = Vector2(1000, 0)

	var topo := linha()
	var bt_ant := Tema.botao("◀", func(): _trocar_ticket(-1), Vector2(64, 56))
	_rot_ticket = Tema.rotulo("", 26, Tema.LANCHONETE_CREME)
	_rot_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_ticket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bt_prox := Tema.botao("▶", func(): _trocar_ticket(1), Vector2(64, 56))
	topo.add_child(bt_ant)
	topo.add_child(_rot_ticket)
	topo.add_child(bt_prox)

	var meio := linha()
	# coluna da chapa
	var col_chapa := VBoxContainer.new()
	col_chapa.custom_minimum_size = Vector2(280, 0)
	meio.add_child(col_chapa)
	_rot_ponto = Tema.rotulo("", 26)
	col_chapa.add_child(_rot_ponto)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(260, 28)
	col_chapa.add_child(_barra)
	_bt_carne = Tema.botao("", _on_carne, Vector2(260, 80))
	col_chapa.add_child(_bt_carne)
	# grade de ingredientes
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	meio.add_child(grade)
	for ing in Dados.ramo(Jogo.ramo).get("ingredientes", []):
		if ing == "carne":
			continue
		var b := Tema.botao("", _on_ingrediente.bind(ing), Vector2(190, 80))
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
		_rot_ticket.text = "#%d %s\n%s" % [p.numero, p.resumo(), " + ".join(nomes)]
	# chapa
	var ponto := chapa.ponto_atual()
	var lim := chapa.limites()
	_barra.max_value = float(lim["queima_depois"]) * 1.25
	_barra.value = chapa.tempo_carne if chapa.carne_na_chapa else 0.0
	var cor := Tema.TEXTO
	match ponto:
		"cru":
			cor = Color("#E8A09A")
		"ponto":
			cor = Tema.SUCESSO
		"queimado":
			cor = Tema.ALERTA
	_rot_ponto.text = Dados.t("ponto_" + ponto) if ponto != "" else Dados.t("ponto_vazia")
	_rot_ponto.add_theme_color_override("font_color", cor)
	_barra.modulate = cor
	if chapa.carne_na_chapa:
		_bt_carne.text = Dados.t("montagem_tirar_carne")
		_bt_carne.disabled = false
	else:
		var n := int(Jogo.estoque_estacao.get("carne", 0))
		_bt_carne.text = Dados.t("montagem_colocar_carne", {"n": n})
		_bt_carne.disabled = n <= 0
	for ing in _bts_ing:
		var n := int(Jogo.estoque_estacao.get(ing, 0))
		var b: Button = _bts_ing[ing]
		b.text = "%s (%d)" % [Dados.nome_ingrediente(ing), n]
		b.disabled = n <= 0
	# montagem
	if chapa.montagem.is_empty():
		_rot_montagem.text = Dados.t("montagem_vazia")
	else:
		var linhas: Array = []
		var i_carne := 0
		for ing in chapa.montagem:
			var nome := Dados.nome_ingrediente(ing)
			if ing == "carne":
				nome += " (" + Dados.t("ponto_" + str(chapa.pontos_carne[i_carne])).to_lower().trim_suffix("!") + ")"
				i_carne += 1
			linhas.append(nome)
		linhas.reverse()
		_rot_montagem.text = "\n".join(linhas)
	_bt_embrulhar.disabled = chapa.montagem.is_empty()


func _trocar_ticket(d: int) -> void:
	_indice_ticket += d
	if loja.tickets.size() > 0:
		_indice_ticket = posmod(_indice_ticket, loja.tickets.size())


func _on_carne() -> void:
	if chapa.carne_na_chapa:
		chapa.tirar_carne()
	else:
		chapa.colocar_carne()


func _on_ingrediente(ing: String) -> void:
	chapa.adicionar(ing)


func _on_lixo() -> void:
	chapa.descartar()


func _on_embrulhar() -> void:
	if chapa.montagem.is_empty():
		return
	loja.jogador.segurar(chapa.embrulhar())
	Visuais.tocar("embrulhar")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
