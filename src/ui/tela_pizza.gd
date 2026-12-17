class_name TelaPizza
extends TelaBase
## Bancada de pizza: abre a massa, põe molho, queijo e coberturas (do jeito que quiser), leva pro forno;
## de volta assada, orégano, carretilha e servir. Fica na metade de baixo da tela, sem escurecer,
## pra ver a pizza sendo montada na bancada.

var bancada: BancadaPizza
var _indice_ticket := 0
var _rot_ticket: Label
var _rot_forno: Label
var _rot_pizza: Label
var modo: ModoBancada  # câmera em cima da bancada de pizza e os potinhos 3D
var _ui: Dictionary = {}  # cartões e botões em volta da bancada (LayoutBancada)
var _bt_oregano: Button
var _bt_cortar: Button
var _bt_forno: Button
var _bt_servir: Button
var _bt_lixo: Button


static func ingredientes_da_tela() -> Array:
	var em_uso := Jogo.ingredientes_em_uso()
	var lista: Array = []
	for ing in PizzaVisual.BASE:
		if em_uso.has(ing):
			lista.append(ing)
	for ing in PizzaVisual.config().get("pedacos", {}):
		if em_uso.has(ing):
			lista.append(ing)
	return lista


func montar() -> void:
	titulo.text = Dados.t("pizza_titulo")
	_fundo.color = Color(0, 0, 0, 0.0)
	esconder_painel()  # nada de painel no meio: a pizza fica à vista e livre pro toque
	_ui = LayoutBancada.criar(self)
	var topo: VBoxContainer = _ui["topo"]
	var linha_t := HBoxContainer.new()
	topo.add_child(linha_t)
	linha_t.add_child(Tema.botao("◀", func(): _trocar_ticket(-1), Vector2(60, 56)))
	_rot_ticket = Tema.rotulo("", 19, Tema.DESTAQUE)
	_rot_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_ticket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rot_ticket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rot_ticket.max_lines_visible = 3
	linha_t.add_child(_rot_ticket)
	linha_t.add_child(Tema.botao("▶", func(): _trocar_ticket(1), Vector2(60, 56)))
	var info: VBoxContainer = _ui["info"]
	_rot_pizza = Tema.rotulo("", 17)
	_rot_pizza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rot_pizza.max_lines_visible = 8
	info.add_child(_rot_pizza)
	info.add_child(HSeparator.new())
	_rot_forno = Tema.rotulo("", 17, Tema.DESTAQUE)
	_rot_forno.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_rot_forno)
	var lado: VBoxContainer = _ui["lado"]
	_bt_oregano = LayoutBancada.acao(Dados.t("pizza_oregano"), func(): bancada.por_oregano(), Tema.DESTAQUE, lado)
	_bt_cortar = LayoutBancada.acao(Dados.t("pizza_cortar"), func(): bancada.cortar(), Tema.DESTAQUE, lado)
	_bt_lixo = LayoutBancada.acao(Dados.t("montagem_lixo"), _on_lixo, Color(), lado)
	_bt_forno = LayoutBancada.acao(Dados.t("pizza_ao_forno"), _on_forno, Tema.SUCESSO.darkened(0.15), lado)
	_bt_servir = LayoutBancada.acao(Dados.t("pizza_servir"), _on_servir, Tema.SUCESSO.darkened(0.15), lado)
	LayoutBancada.acao(Dados.t("montagem_sair"), fechar, Tema.ALERTA.darkened(0.15), lado)
	(_ui["dica"] as Label).text = Dados.t("bancada_dica_pizza")
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(false)


func _process(_delta: float) -> void:
	if modo != null and is_instance_valid(modo) and _ui.has("dica"):
		(_ui["dica"] as Label).text = Dados.t("bancada_dica_mira") if modo.mira_ativa() else Dados.t("bancada_dica_pizza")
	if bancada == null or not is_instance_valid(bancada):
		return
	# pedido selecionado (as pizzas primeiro)
	var tickets: Array = loja.tickets.filter(func(p): return PizzaVisual.eh_receita(p.receita))
	if tickets.is_empty():
		_rot_ticket.text = Dados.t("montagem_livre")
	else:
		_indice_ticket = clampi(_indice_ticket, 0, tickets.size() - 1)
		var p: Pedido = tickets[_indice_ticket]
		var nomes: Array = []
		for ing in p.esperado(Dados.ramo(Jogo.ramo)):
			nomes.append(Dados.nome_ingrediente(ing))
		if p.bebida != "":
			nomes.append(MaquinaBebida.nome(p.bebida))
		_rot_ticket.text = "#%d %s: %s" % [p.numero, p.resumo(), " + ".join(nomes)]
	# o que tem na pizza
	var pz := bancada.pizza
	if pz.is_empty():
		_rot_pizza.text = Dados.t("pizza_vazia")
	else:
		var nomes: Array = []
		for ing in PizzaVisual.ingredientes(pz.get("coberturas", [])):
			var n := (pz["coberturas"] as Array).count(ing)
			nomes.append(Dados.nome_ingrediente(ing) + (" ×%d" % n if n > 1 else ""))
		var estado := Dados.t("pizza_" + {"cru": "crua", "pronto": "assada", "queimado": "queimada"}.get(str(pz.get("ponto", "cru")), "crua"))
		var extras: Array = []
		if pz.get("oregano", false):
			extras.append(Dados.t("pizza_com_oregano"))
		if pz.get("fatiada", false):
			extras.append(Dados.t("pizza_cortada"))
		var txt := "%s: %s" % [estado, ", ".join(nomes)]
		if not extras.is_empty():
			txt += " (" + ", ".join(extras) + ")"
		if bancada.assada() and not pz.get("fatiada", false):
			txt += "\n" + Dados.t("pizza_dica_assada")
		_rot_pizza.text = txt
	if bancada.bebida != "":
		_rot_pizza.text += "\n" + Dados.t("pizza_bebida", {"bebida": MaquinaBebida.nome(bancada.bebida)})
	# forno
	var forno: FornoPizza = loja.forno_pizza
	if forno == null:
		_rot_forno.text = Dados.t("pizza_sem_forno")
	elif forno.pizzas.is_empty():
		_rot_forno.text = Dados.t("pizza_forno_vazio")
	else:
		var linhas: Array = []
		for e in forno.pizzas:
			var p := forno.ponto(e)
			var txt := Chapa._barra(float(e["t"]) / forno.tempo())
			if p == "pronto":
				txt = Dados.t("chapa_pronta")
			elif p == "queimado":
				txt = Dados.t("chapa_queimou")
			linhas.append(txt)
		_rot_forno.text = Dados.t("pizza_no_forno") + ": " + "  ".join(linhas)
	_bt_oregano.visible = bancada.assada()
	_bt_cortar.visible = bancada.assada()
	_bt_oregano.disabled = not bancada.pode_oregano()
	_bt_cortar.disabled = not bancada.pode_cortar()
	_bt_forno.visible = not bancada.assada()
	_bt_forno.disabled = not bancada.pode_levar() or not loja.jogador.mao_vazia() or forno == null
	_bt_servir.visible = bancada.assada()
	_bt_servir.disabled = not bancada.pode_servir() or not (loja.jogador.mao_vazia() or loja.jogador.bandeja_com_espaco())
	_bt_lixo.disabled = bancada.pizza.is_empty() or bancada.animando


## A câmera vira pra pizza e olha um pouco abaixo dela: a pizza fica em cima do painel.
func _enquadrar() -> void:
	if loja == null or bancada == null:
		return
	var j := loja.jogador
	var alvo := bancada.to_global(BancadaPizza.LUGAR_PIZZA)
	var olhos := j.camera.global_position
	var plano := Vector2(alvo.x - olhos.x, alvo.z - olhos.z)
	var yaw_alvo := atan2(-plano.x, -plano.y)
	var pitch_alvo := -atan2(olhos.y - alvo.y, plano.length()) - 0.3
	var yaw0 := j.rotation.y
	var dif := wrapf(yaw_alvo - yaw0, -PI, PI)
	var pitch0: float = j._pitch
	var tw := create_tween()
	tw.tween_method(func(t: float):
		j.rotation.y = yaw0 + dif * t
		j._pitch = lerpf(pitch0, pitch_alvo, t)
		j.camera.rotation.x = j._pitch, 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _trocar_ticket(d: int) -> void:
	_indice_ticket += d
	var n := loja.tickets.filter(func(p): return PizzaVisual.eh_receita(p.receita)).size()
	if n > 0:
		_indice_ticket = posmod(_indice_ticket, n)


func _on_ingrediente(ing: String) -> void:
	bancada.escolher(ing)


func _on_lixo() -> void:
	bancada.descartar()
	Visuais.tocar("lixo", -6.0)


func _on_forno() -> void:
	var item := bancada.para_a_pa()
	if item.is_empty():
		return
	loja.jogador.segurar(item)
	Visuais.tocar("whoosh", -6.0)
	fechar()


func _on_servir() -> void:
	var lanche := bancada.servir()
	if lanche.is_empty():
		return
	loja.jogador.receber_lanche(lanche)
	Visuais.tocar("embrulhar_som")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func _ready() -> void:
	super._ready()
	if bancada != null and bancada.is_inside_tree():
		modo = ModoBancada.new()
		modo.iniciar(bancada, ingredientes_da_tela())


## Toque fora dos cartões e botões vai pra bancada 3D. Botão direito larga.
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
