class_name TelaMontagem
extends CloseUp
## Montagem do lanche de perto (inspiração: Papa's Burgeria). A câmera desce na bancada; embaixo ficam
## as caixinhas dos ingredientes (cubas da bancada + carnes prontas na chapa e no fogão). Tocou numa,
## ela aparece balançando por cima do lanche; SOLTAR (ou tocar na tela, E, espaço) e ela cai onde
## estava. Pão e tomate vão antes pra tábua: três toques no "Cortar" e o pedaço cortado vem pro
## soltador. Com o pão embaixo, aparece o pão de cima: soltar ele fecha e embrulha o lanche.
## Quanto mais centrado, mais caprichado (BancadaMontagem.capricho → nota do cliente).

const BATIDAS := 3

var bancada: BancadaMontagem
var _indice_ticket := 0
var _bt_embrulhar: Button
var _bt_cortar: Button
var _batidas := 0
var _caixas: Dictionary = {}  # id -> Button
var _assinatura := ""  # pra só remontar as caixinhas quando o que tem mudar
var _altura_cache := -1.0
var _altura_n := -1


func _ready() -> void:
	estacao = bancada
	var pilha := bancada._no_tampo(BancadaMontagem.LUGAR_PILHA)
	foco = pilha
	olhar = pilha + Vector3(0, 0.08, 0)
	distancia_camera = Vector2(0.78, 0.78)
	altura_queda = 0.2
	amplitude = 0.07
	super._ready()


func montar() -> void:
	_bt_cortar = Tema.botao(Dados.t("montagem_cortar_toque"), _on_cortar, Vector2(200, 72))
	_bt_cortar.name = "Cortar"
	Tema.pintar_botao(_bt_cortar, Tema.MADEIRA)
	lateral.add_child(_bt_cortar)
	_bt_embrulhar = Tema.botao(Dados.t("montagem_embrulhar"), _on_embrulhar, Vector2(200, 64))
	_bt_embrulhar.name = "Embrulhar"
	lateral.add_child(_bt_embrulhar)
	lateral.add_child(Tema.botao(Dados.t("montagem_lixo"), _on_lixo, Vector2(200, 56)))
	lateral.add_child(Tema.botao(Dados.t("montagem_sair"), fechar, Vector2(200, 56)))
	# tocar no ticket troca o pedido que está sendo olhado
	ticket.mouse_filter = Control.MOUSE_FILTER_STOP
	ticket.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_trocar_ticket(1))


func altura_topo() -> float:
	if _altura_n != bancada.montagem.size():
		_altura_n = bancada.montagem.size()
		_altura_cache = LancheVisual.altura(bancada.montagem, Jogo.ramo)
	return foco.y + _altura_cache


# --- O que dá pra pôr -------------------------------------------------------------------------

## Carnes prontas esperando no fogo (de ninguém): [{"fogo": Chapa, "c": carne}].
func carnes_prontas() -> Array:
	var lista: Array = []
	for fogo in [loja.chapa, loja.fogao]:
		if fogo == null or not is_instance_valid(fogo):
			continue
		for c in fogo.carnes:
			if c.get("dono") != null or c.get("virando", false):
				continue
			if fogo.ponto(c) in ["cru", "queimado"]:
				continue
			lista.append({"fogo": fogo, "c": c})
	return lista


func _ingredientes() -> Array:
	return Jogo.ingredientes_em_uso().filter(func(i): return not Proteina.eh(i))


func _remontar_caixas() -> void:
	limpar_barra()
	_caixas.clear()
	for ing in _ingredientes():
		_caixas[ing] = caixinha(ing, "", _on_ingrediente.bind(ing))
	var prontas := carnes_prontas()
	for i in prontas.size():
		var c: Dictionary = prontas[i]["c"]
		var ing := str(c.get("ing", "carne"))
		var b := caixinha("%s_%d" % [ing, i], "", _on_carne.bind(prontas[i]), Color("#F2C9A0"))
		b.icon = Visuais.icone(ing)
		b.text = "%s\n%s" % [Dados.nome_ingrediente(ing), Dados.t("ponto_" + prontas[i]["fogo"].ponto(c)).trim_suffix("!")]
	if bancada.montagem.has("pao"):
		var topo := caixinha("pao_cima", Dados.t("montagem_pao_cima"), _on_pao_cima, Tema.SUCESSO)
		topo.icon = Visuais.icone("pao")
		topo.add_theme_color_override("font_color", Tema.TEXTO_CLARO)
		_caixas["pao_cima"] = topo


func _assinatura_atual() -> String:
	var partes: Array = [str(bancada.montagem.has("pao")), ",".join(_ingredientes())]
	for p in carnes_prontas():
		partes.append("%d:%s" % [(p["c"]["no"] as Object).get_instance_id(), p["fogo"].ponto(p["c"])])
	return "|".join(partes)


# --- A cada quadro ----------------------------------------------------------------------------

func atualizar(_delta: float) -> void:
	var ass := _assinatura_atual()
	if ass != _assinatura:
		_assinatura = ass
		_remontar_caixas()
	var ocupado := caindo() or bancada.cortando or bancada.na_tabua != "" or bancada.para_soltar != ""
	for ing in _caixas:
		var b: Button = _caixas[ing]
		if ing == "pao_cima":
			b.disabled = ocupado
			continue
		var n := int(Jogo.estoque_estacao.get(ing, 0))
		b.text = "%s\n×%d" % [Dados.nome_ingrediente(ing), n]
		b.disabled = n <= 0 or ocupado or (ing == "pao" and bancada.montagem.has("pao")) \
			or (bancada.palitos and bancada.eh_de_fritar(ing))
	# pedaço cortado na tábua vem sozinho pro soltador
	if bancada.para_soltar != "" and carregado() == "" and not caindo():
		var ing := bancada.para_soltar
		carregar(LancheVisual.peca(ing, Jogo.ramo), ing, func(d: Vector2): bancada.soltar_cortado(d))
	# tábua
	_bt_cortar.visible = bancada.na_tabua != "" or bancada.cortando
	_bt_cortar.disabled = bancada.cortando
	if bancada.cortando:
		_bt_cortar.text = Dados.t("montagem_cortando")
	elif bancada.na_tabua != "":
		_bt_cortar.text = Dados.t("montagem_cortar_toque") + " (%d/%d)" % [_batidas, BATIDAS]
	# embrulhar sem o pão de cima (lanche sem pão, ou só o prato)
	var so_prato := bancada.montagem.is_empty() and Extras.eh_prato(bancada.extra)
	_bt_embrulhar.text = Dados.t("montagem_servir") if so_prato else Dados.t("montagem_embrulhar")
	_bt_embrulhar.disabled = (bancada.montagem.is_empty() and not so_prato) or bancada.na_tabua != "" \
		or bancada.cortando or caindo() or bancada.para_soltar != ""
	_atualizar_ticket()
	_atualizar_dica()


func _atualizar_ticket() -> void:
	var tickets: Array = loja.tickets
	if tickets.is_empty():
		ticket.text = Dados.t("montagem_livre")
		return
	_indice_ticket = clampi(_indice_ticket, 0, tickets.size() - 1)
	var p: Pedido = tickets[_indice_ticket]
	var linhas: Array = ["#%d %s%s" % [p.numero, p.resumo(), "  ▶" if tickets.size() > 1 else ""]]
	var esperado := p.esperado(Dados.ramo(Jogo.ramo))
	var proximo_marcado := false
	for i in esperado.size():
		var ing: String = esperado[i]
		var feito: bool = i < bancada.montagem.size() and bancada.montagem[i] == ing
		var marca := "✓ " if feito else "   "
		if not feito and not proximo_marcado:
			marca = "➜ "
			proximo_marcado = true
		linhas.append(marca + Dados.nome_ingrediente(ing))
	if p.fritas:
		linhas.append(("✓ " if bancada.fritas != "" else "   ") + Dados.t("item_fritas"))
	if p.bebida != "":
		linhas.append(("✓ " if bancada.bebida != "" else "   ") + MaquinaBebida.nome(p.bebida))
	if p.extra != "":
		linhas.append(("✓ " if bancada.extra == p.extra else "   ") + Extras.nome(p.extra))
	ticket.text = "\n".join(linhas)


func _atualizar_dica() -> void:
	if carregado() != "":
		dica.text = Dados.t("perto_dica_soltar")
	elif bancada.na_tabua != "" and not bancada.cortando:
		dica.text = Dados.t("perto_dica_cortar")
	elif bancada.montagem.is_empty():
		dica.text = Dados.t("perto_dica_comecar")
	else:
		dica.text = ""


func _trocar_ticket(d: int) -> void:
	_indice_ticket += d
	if loja.tickets.size() > 0:
		_indice_ticket = posmod(_indice_ticket, loja.tickets.size())


# --- Ações ------------------------------------------------------------------------------------

func _on_ingrediente(ing: String) -> void:
	if caindo() or bancada.cortando or bancada.na_tabua != "" or bancada.para_soltar != "":
		return
	if bancada.precisa_cortar(ing):
		# vai inteiro pra tábua; a pilha só ganha o pedaço depois da faca
		descarregar()
		if bancada.escolher(ing):
			_batidas = 0
		return
	if int(Jogo.estoque_estacao.get(ing, 0)) <= 0:
		return
	carregar(LancheVisual.peca(ing, Jogo.ramo), ing, func(d: Vector2): bancada.escolher(ing, d, false))


func _on_carne(pronta: Dictionary) -> void:
	if caindo() or bancada.para_soltar != "":
		return
	var c: Dictionary = pronta["c"]
	var ing := str(c.get("ing", "carne"))
	carregar(LancheVisual.peca(ing, Jogo.ramo), ing, func(d: Vector2):
		var fogo: Chapa = pronta["fogo"]
		if not is_instance_valid(fogo) or not fogo.carnes.has(c):
			return  # alguém levou antes (ou queimou e foi pro lixo)
		var item := fogo.tirar(c)
		bancada.adicionar_carne(str(item.get("ponto", "ponto")), str(item.get("ingrediente", ing)), d, false))


func _on_pao_cima() -> void:
	if not bancada.montagem.has("pao") or caindo():
		return
	carregar(LancheVisual.peca("pao_cima", Jogo.ramo), "pao_cima", func(d: Vector2): _entregar(bancada.embrulhar(d)))


func _on_cortar() -> void:
	if bancada.na_tabua == "" or bancada.cortando:
		return
	_batidas += 1
	if _batidas < BATIDAS:
		bancada.bater_faca()
	else:
		_batidas = 0
		bancada.cortar(false)


func _on_lixo() -> void:
	descarregar()
	_batidas = 0
	bancada.descartar()


func _on_embrulhar() -> void:
	if bancada.montagem.is_empty() and not Extras.eh_prato(bancada.extra):
		return
	_entregar(bancada.embrulhar())


func _entregar(lanche: Dictionary) -> void:
	loja.jogador.receber_lanche(lanche)
	Visuais.tocar("embrulhar")
	# um respiro pra ver o lanche fechando antes da câmera voltar
	if is_inside_tree():
		await get_tree().create_timer(0.45).timeout
	fechar()
