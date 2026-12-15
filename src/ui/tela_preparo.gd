class_name TelaPreparo
extends CloseUp
## Preparo de perto de um prato de cozinha (feijoada, pizza, espaguete...). Primeiro escolhe o prato
## (as caixinhas embaixo); o recipiente aparece no tampo e as caixinhas viram os componentes da estação.
## Cada componente cai pelo soltador, como no lanche. O ticket mostra a receita. Terminou: "Pôr no
## forno" (vai pra um lugar do forno/fogo e tem que tirar na hora) ou "Servir" (vai direto pra mão).

var est: EstacaoPreparo
var _bt_pronto: Button
var _bt_tirar: Button
var _modo := ""  # "pratos" ou "componentes": pra só remontar as caixinhas quando mudar
var _indice_ticket := 0


func _ready() -> void:
	estacao = est
	foco = est.foco()
	olhar = Vector3(0.0, foco.y, 0.0)  # o tampo inteiro: a montagem e o forno/fogo
	distancia_camera = Vector2(0.78, 0.62)
	amplitude = 0.07
	super._ready()


func montar() -> void:
	_bt_pronto = Tema.botao(Dados.t("preparo_forno"), _on_pronto, Vector2(200, 72))
	_bt_pronto.name = "Pronto"
	Tema.pintar_botao(_bt_pronto, Tema.SUCESSO)
	_bt_pronto.add_theme_color_override("font_color", Tema.TEXTO_CLARO)
	lateral.add_child(_bt_pronto)
	_bt_tirar = Tema.botao(Dados.t("preparo_tirar"), _on_tirar, Vector2(200, 64))
	_bt_tirar.name = "Tirar"
	lateral.add_child(_bt_tirar)
	lateral.add_child(Tema.botao(Dados.t("montagem_lixo"), _on_lixo, Vector2(200, 56)))
	lateral.add_child(Tema.botao(Dados.t("montagem_sair"), fechar, Vector2(200, 56)))
	ticket.mouse_filter = Control.MOUSE_FILTER_STOP
	ticket.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_indice_ticket += 1)


func altura_topo() -> float:
	return est.altura_topo()


func _remontar() -> void:
	limpar_barra()
	if _modo == "pratos":
		for id in est.itens:
			var d := Extras.item(id)
			var cor := Color(str(d.get("cor", (d.get("cores", ["#CCCCCC"]) as Array)[0])))
			var b := caixinha(id, Extras.nome(id), _on_prato.bind(id), cor.lerp(Tema.CREME, 0.55))
			b.custom_minimum_size.x = 130
	else:
		for c in est.componentes():
			var cor := Color(str(EstacaoPreparo.dados_componente(c).get("cor", "#CCCCCC")))
			caixinha(c, Dados.t("comp_" + c), _on_componente.bind(c), cor.lerp(Tema.CREME, 0.45))


func atualizar(_delta: float) -> void:
	var modo := "pratos" if est.montando == "" else "componentes"
	if modo != _modo:
		_modo = modo
		_remontar()
	for b in barra.get_children():
		(b as Button).disabled = caindo()
	var com_fogo := est.montando != "" and EstacaoPreparo.precisa_fogo(est.montando)
	_bt_pronto.visible = est.montando != ""
	_bt_pronto.text = Dados.t("preparo_forno") if com_fogo else Dados.t("preparo_servir")
	_bt_pronto.disabled = caindo() or est.camadas.is_empty() or (com_fogo and est.lugar_livre() < 0)
	_bt_tirar.visible = est.lugar_pronto() >= 0
	_atualizar_ticket()
	if carregado() != "":
		dica.text = Dados.t("perto_dica_soltar")
	elif est.montando == "":
		dica.text = Dados.t("preparo_dica_escolher")
	else:
		dica.text = ""


## Pedido de prato desta estação que está na fila (o primeiro, ou o que o jogador escolheu tocando).
func _pedido() -> Pedido:
	var meus: Array = loja.tickets.filter(func(p: Pedido): return p.eh_prato() and est.itens.has(p.extra))
	if meus.is_empty():
		return null
	return meus[posmod(_indice_ticket, meus.size())]


func _atualizar_ticket() -> void:
	var linhas: Array = []
	var prato := est.montando
	var p := _pedido()
	if p != null:
		linhas.append("#%d %s" % [p.numero, Extras.nome(p.extra)])
		if prato == "":
			prato = p.extra
	elif prato == "":
		linhas.append(Dados.t("preparo_sem_pedido"))
	if prato != "":
		if p == null or p.extra != prato:
			linhas.append(Extras.nome(prato))
		var receita: Array = EstacaoPreparo.receita(prato).get("camadas", [])
		var marcado := false
		for i in receita.size():
			var feito: bool = est.montando == prato and i < est.camadas.size() and est.camadas[i] == receita[i]
			var marca := "✓ " if feito else "   "
			if not feito and not marcado and est.montando == prato:
				marca = "➜ "
				marcado = true
			linhas.append(marca + Dados.t("comp_" + str(receita[i])))
		if EstacaoPreparo.precisa_fogo(prato):
			linhas.append("🔥 " + Dados.t("preparo_receita_fogo", {"s": int(EstacaoPreparo.tempo_fogo(prato))}))
	# o que está no forno
	for i in est.lugares.size():
		var l = est.lugares[i]
		if l != null:
			var estado := est.ponto(i)
			var txt := Dados.t("preparo_no_fogo", {"s": ceili(float(l["tempo"]) - float(l["t"]))}) if estado == "cru" \
				else (Dados.t("preparo_pronto") if estado == "ponto" else Dados.t("preparo_queimou"))
			linhas.append("[%d] %s: %s" % [i + 1, Extras.nome(str(l["item"])), txt])
	ticket.text = "\n".join(linhas)


func _on_prato(id: String) -> void:
	est.comecar(id)


func _on_componente(c: String) -> void:
	if est.montando == "" or caindo():
		return
	carregar(PratoMontagem.camada(c, str(EstacaoPreparo.receita(est.montando).get("recipiente", "prato"))), c,
		func(d: Vector2): est.soltar_camada(c, d))


func _on_pronto() -> void:
	if est.montando == "" or caindo():
		return
	descarregar()
	if EstacaoPreparo.precisa_fogo(est.montando):
		if est.lugar_livre() < 0:
			return
		est.terminar()  # foi pro forno; dá pra montar o próximo
		return
	var item := est.terminar()
	if not item.is_empty():
		loja.jogador.segurar(item)
		fechar()


func _on_tirar() -> void:
	var i := est.lugar_pronto()
	if i < 0 or not loja.jogador.mao_vazia():
		return
	loja.jogador.segurar(est.tirar_lugar(i))
	fechar()


func _on_lixo() -> void:
	descarregar()
	est.descartar_montagem()
