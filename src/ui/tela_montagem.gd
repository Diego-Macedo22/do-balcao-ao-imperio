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


func montar() -> void:
	titulo.text = Dados.t("montagem_titulo")
	painel.custom_minimum_size = Vector2(1000, 0)

	var topo := linha()
	var bt_ant := Tema.botao("◀", func(): _trocar_ticket(-1), Vector2(64, 56))
	_rot_ticket = Tema.rotulo("", 26, Tema.DESTAQUE)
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
	col_chapa.add_child(Tema.rotulo(Dados.t("montagem_na_chapa"), 22, Tema.DESTAQUE))
	_rot_ponto = Tema.rotulo("", 22)
	_rot_ponto.autowrap_mode = TextServer.AUTOWRAP_WORD
	col_chapa.add_child(_rot_ponto)
	# grade de ingredientes
	var grade := GridContainer.new()
	var lista := Jogo.ingredientes_em_uso().filter(func(i): return not Proteina.eh(i))  # carne, frango... vêm do fogo
	grade.columns = 2 if lista.size() <= 8 else 3
	var tam := Vector2(190, 80) if lista.size() <= 8 else Vector2(150, 62)
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	meio.add_child(grade)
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
	# prato de cozinha sozinho (feijoada, pizza) também sai: "Servir prato"
	var so_prato := bancada.montagem.is_empty() and Extras.eh_prato(bancada.extra)
	_bt_embrulhar.text = Dados.t("montagem_servir") if so_prato else Dados.t("montagem_embrulhar")
	_bt_embrulhar.disabled = (bancada.montagem.is_empty() and not so_prato) or bancada.na_tabua != "" or bancada.cortando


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
	if bancada.montagem.is_empty() and not Extras.eh_prato(bancada.extra):
		return
	loja.jogador.receber_lanche(bancada.embrulhar())
	Visuais.tocar("embrulhar")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
