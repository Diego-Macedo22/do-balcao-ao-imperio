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
var _bts_ing: Dictionary = {}
var modo: ModoBancada  # câmera em cima da bancada de pizza e os potinhos 3D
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
	titulo.visible = false  # painel baixinho: a pizza na bancada fica à vista em cima
	painel.custom_minimum_size = Vector2(1240, 0)
	conteudo.add_theme_constant_override("separation", 6)
	_fundo.color = Color(0, 0, 0, 0.0)
	var centro := painel.get_parent() as Control
	centro.anchor_top = 0.66

	var topo := linha()
	topo.add_child(Tema.botao("◀", func(): _trocar_ticket(-1), Vector2(52, 42)))
	_rot_ticket = Tema.rotulo("", 20, Tema.DESTAQUE)
	_rot_ticket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_ticket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rot_ticket.autowrap_mode = TextServer.AUTOWRAP_WORD
	topo.add_child(_rot_ticket)
	topo.add_child(Tema.botao("▶", func(): _trocar_ticket(1), Vector2(52, 42)))

	var meio := linha()
	var grade := GridContainer.new()
	grade.columns = 5
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	meio.add_child(grade)
	grade.visible = false  # os ingredientes são potinhos 3D na bancada (ModoBancada): clica, leva e solta na pizza
	for ing in ingredientes_da_tela():
		var b := Tema.botao("", _on_ingrediente.bind(ing), Vector2(160, 46))
		b.add_theme_font_size_override("font_size", 18)
		var icone := Visuais.icone(ing)
		if icone != null:
			b.icon = icone
			b.expand_icon = true
		grade.add_child(b)
		_bts_ing[ing] = b
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(300, 0)
	meio.add_child(col)
	_rot_pizza = Tema.rotulo("", 19)
	_rot_pizza.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(_rot_pizza)
	_rot_forno = Tema.rotulo("", 18, Tema.DESTAQUE)
	_rot_forno.autowrap_mode = TextServer.AUTOWRAP_WORD
	col.add_child(_rot_forno)

	var baixo := linha()
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	_bt_lixo = Tema.botao(Dados.t("montagem_lixo"), _on_lixo, Vector2(170, 52))
	baixo.add_child(_bt_lixo)
	_bt_oregano = Tema.botao(Dados.t("pizza_oregano"), func(): bancada.por_oregano(), Vector2(160, 52))
	baixo.add_child(_bt_oregano)
	_bt_cortar = Tema.botao(Dados.t("pizza_cortar"), func(): bancada.cortar(), Vector2(160, 52))
	baixo.add_child(_bt_cortar)
	_bt_forno = Tema.botao(Dados.t("pizza_ao_forno"), _on_forno, Vector2(220, 52))
	baixo.add_child(_bt_forno)
	_bt_servir = Tema.botao(Dados.t("pizza_servir"), _on_servir, Vector2(200, 52))
	baixo.add_child(_bt_servir)
	baixo.add_child(Tema.botao(Dados.t("montagem_sair"), fechar, Vector2(150, 52)))


func _process(_delta: float) -> void:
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
	for ing in _bts_ing:
		var b: Button = _bts_ing[ing]
		b.text = "%s (%d)" % [Dados.nome_ingrediente(ing), int(Jogo.estoque_estacao.get(ing, 0))]
		b.disabled = not bancada.pode(ing)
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
		var dica := Tema.rotulo(Dados.t("bancada_dica_pizza"), 17, Color(Tema.TEXTO, 0.8))
		dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		conteudo.add_child(dica)
		conteudo.move_child(dica, 2)


## Clique fora da faixa de botões vai pra bancada 3D. Botão direito larga.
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
