class_name TelaMontagem
extends TelaBase
## Bancada de montagem: monta o lanche na ordem que quiser e embrulha. A carne vem da chapa, na mão
## (aqui só aparece como anda cada carne na chapa, pra não deixar queimar).

var bancada: BancadaMontagem
var _indice_ticket := 0
var _bt_embrulhar: Button
var _bt_cortar: Button
var modo: ModoBancada  # a câmera em cima da bancada e os potinhos 3D
var _ui: Dictionary = {}  # cartões e botões em volta da bancada (LayoutBancada)
var _bt_lixo: Button
var _bt_sair: Button
var guia: GuiaBancada  # a mão que demonstra e o balão do professor
var _avisados := {}  # o que já foi avisado neste lanche: insistiu, vai assim mesmo
var palco: PalcoMini  # riscando o molho (MiniBisnaga)


func montar() -> void:
	titulo.text = Dados.t("montagem_titulo")
	_fundo.color = Color(0, 0, 0, 0.0)
	esconder_painel()  # nada de painel no meio: a bancada fica à vista e livre pro toque
	_ui = LayoutBancada.criar(self, bancada)
	(_ui["receita"] as PainelReceita).trocar.connect(_trocar_ticket)
	# ações (à direita, botões grandes)
	var lado: VBoxContainer = _ui["lado"]
	_bt_cortar = LayoutBancada.acao("", _on_cortar, Tema.DESTAQUE, lado, "acao_cortar")
	_bt_lixo = LayoutBancada.acao(Dados.t("montagem_lixo"), _on_lixo, Color(), lado, "acao_lixo")
	_bt_embrulhar = LayoutBancada.acao(Dados.t("montagem_embrulhar"), _on_embrulhar, Tema.SUCESSO.darkened(0.15), lado, "acao_servir")
	_bt_sair = LayoutBancada.acao(Dados.t("montagem_sair"), fechar, Tema.ALERTA.darkened(0.15), lado, "fechar")
	if Jogo.fase == "fechada" or loja == null or loja.professor() == null:
		LayoutBancada.explicar("bancada_dica_preparo" if Jogo.fase == "fechada" else "bancada_dica")
	var lista := Jogo.ingredientes_em_uso().filter(func(i): return not Proteina.eh(i) and not Jogo.eh_da_pizza(i) and not Jogo.eh_do_chef(i) and not Bebidas.so_bebida(i) and not Pratos.DA_ESPERA.has(i))  # carne, frango... vêm do fogo; massa e cia. são da pizza
	if bancada != null:
		for ing in bancada.espera:  # salsicha e asinhas fritas esperando no potinho
			if not (bancada.espera[ing] as Array).is_empty() and not lista.has(ing):
				lista.append(ing)
	if bancada != null and bancada.is_inside_tree():
		modo = ModoBancada.new()
		modo.iniciar(bancada, lista, _ui)
		modo.riscar.connect(_riscar_molho)
		if loja != null:
			modo.filtro = _filtro
			guia = GuiaBancada.new()
			guia.iniciar(self)
			add_child(guia)
			modo.recusou.connect(func(_i, m): guia.avisar(m))
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(false)  # o pedido já está no cartão de cima (e no trilho)


func _process(_delta: float) -> void:
	(_ui["lado"] as Control).visible = palco == null
	if modo != null and is_instance_valid(modo) and modo.mira_ativa():
		LayoutBancada.explicar("bancada_dica_mira")
	var tickets: Array = loja.tickets
	if not tickets.is_empty():
		_indice_ticket = clampi(_indice_ticket, 0, tickets.size() - 1)
	(_ui["receita"] as PainelReceita).atualizar(tickets[_indice_ticket] if not tickets.is_empty() else null, tickets.size())
	# tábua: o que espera a faquinha
	_bt_cortar.visible = bancada.na_tabua != ""
	if bancada.cortando:
		_bt_cortar.text = Dados.t("montagem_cortando")
	elif bancada.na_tabua != "":
		_bt_cortar.text = Dados.t("montagem_cortar", {"ing": Dados.nome_ingrediente(bancada.na_tabua).to_lower()})
	_bt_cortar.disabled = bancada.cortando
	_bt_embrulhar.text = Dados.t("montagem_fechar_pastel" if bancada.prato() == "pastel" else "montagem_embrulhar")
	_bt_embrulhar.disabled = bancada.montagem.is_empty() or bancada.na_tabua != "" or bancada.cortando
	if loja != null and bancada.prato() == "pastel" and not loja.jogador.mao_vazia():
		_bt_embrulhar.disabled = true  # o pastel cru vai na mão
	_bt_lixo.disabled = bancada.montagem.is_empty() and bancada.na_tabua == "" and not bancada.palitos


## Molho no cachorro-quente: a câmera desce e o jogador risca com a bisnaga.
func _riscar_molho(molho: String) -> void:
	if palco != null:
		return
	palco = PalcoMini.new()
	palco.volta = modo._cam
	palco.iniciar(self, _ui, bancada, MiniBisnaga.new().mirar(bancada, molho))
	palco.acabou.connect(func(_nota): _sair_do_palco())
	modo.visible = false


func _sair_do_palco() -> void:
	if palco != null:
		palco.sair()
		palco = null
		modo.visible = true


## ✕ no meio do risco: volta pra bancada, sem o molho.
func _on_fechar() -> void:
	if palco != null:
		_sair_do_palco()
	else:
		fechar()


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
	_avisados.clear()


func ticket_atual() -> Pedido:
	return loja.tickets[clampi(_indice_ticket, 0, loja.tickets.size() - 1)] if loja != null and not loja.tickets.is_empty() else null


## Ingrediente que não é deste pedido, ou fora de hora: volta pro pote e o motivo aparece. Numa lição, sempre; pra quem está
## aprendendo, só na primeira vez (insistiu, vai).
func _filtro(ing: String) -> String:
	var aula := loja.professor() != null
	var p := ticket_atual()
	if p == null or bancada.preparando() or not (aula or Ritmo.confere()):
		return ""
	var m := ""
	var receita: Array = p.esperado(Dados.ramo(Jogo.ramo))
	if bancada.eh_de_fritar(ing):
		m = "" if p.fritas else Dados.t("diag_errado")
	else:
		m = GuiaPedido.motivo(p, ing, bancada.montagem.count(ing))
	if m == "" and ing != "pao" and receita.has("pao") and not bancada.montagem.has("pao") and not bancada.eh_de_fritar(ing):
		m = Dados.t("diag_pao_primeiro")
	if m == "" or (_avisados.has(ing) and not aula):
		return ""
	_avisados[ing] = true
	Escola.errou("errado")
	return m


## Falta alguma coisa? O professor segura o lanche; pra quem está aprendendo, o segundo toque embrulha assim mesmo.
func _segurar_embrulho() -> bool:
	var aula := loja != null and loja.professor() != null
	var p := ticket_atual()
	if p == null or guia == null or not (aula or Ritmo.confere()) or (_avisados.has("embrulho") and not aula):
		return false
	var lanche := {"ingredientes": bancada.montagem, "pontos_carne": bancada.pontos_carne, "fritas": bancada.fritas, "bebida": bancada.bebida, "extra": bancada.extra}
	for t in loja.tickets:
		if t is Pedido and GuiaPedido.diagnostico(t, lanche).is_empty():
			return false  # está certo pra alguém
	var erros := GuiaPedido.diagnostico(p, lanche)
	if erros.is_empty() or (aula and erros.all(func(e): return e["tipo"] in ["cru", "queimado"])):
		return false
	_avisados["embrulho"] = true
	Escola.errou(str(erros[0]["tipo"]))
	guia.avisar(str(erros[0]["texto"]) + ("" if aula else " " + Dados.t("diag_embrulhar_mesmo")))
	Visuais.tocar("erro_pedido", -8.0)
	return true


func _on_embrulhar() -> void:
	if bancada.montagem.is_empty() or _segurar_embrulho():
		return
	var feito := bancada.embrulhar()
	feito["do_jogador"] = true  # o XP de quem cozinhou sai quando o prato chega no cliente
	if str(feito.get("tipo", "")) == "pastel_cru":
		loja.jogador.segurar(feito)  # vai na mão pra fritadeira (não na bandeja)
	else:
		loja.jogador.receber_lanche(feito)
	Visuais.tocar("embrulhar_som")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()


## Toque fora dos cartões e botões vai pra bancada 3D: pegar, soltar, cortar. Botão direito larga.
func _input(event: InputEvent) -> void:
	if palco != null:
		if palco.entrada(event):
			get_viewport().set_input_as_handled()
		return
	LayoutBancada.toque_na_bancada(self, _ui, modo, event)


func fechar() -> void:
	_sair_do_palco()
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
