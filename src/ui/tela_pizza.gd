class_name TelaPizza
extends TelaBase
## Bancada de pizza: abre a massa, põe molho, queijo e coberturas (do jeito que quiser), leva pro forno;
## de volta assada, orégano, carretilha e servir. Fica na metade de baixo da tela, sem escurecer,
## pra ver a pizza sendo montada na bancada.

var bancada: BancadaPizza
var _indice_ticket := 0
var modo: ModoBancada  # câmera em cima da bancada de pizza e os potinhos 3D
var palco: PalcoMini  # cortando a pizza (MiniCortePizza)
var _ui: Dictionary = {}  # cartões e botões em volta da bancada (LayoutBancada)
var _bt_oregano: Button
var _bt_tamanho: Button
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
	_ui = LayoutBancada.criar(self, bancada, true)
	(_ui["receita"] as PainelReceita).trocar.connect(_trocar_ticket)
	var lado: VBoxContainer = _ui["lado"]
	_bt_tamanho = LayoutBancada.acao("", _on_tamanho, Tema.DESTAQUE, lado, "tam_m")
	_bt_oregano = LayoutBancada.acao(Dados.t("pizza_oregano"), func(): bancada.por_oregano(), Tema.DESTAQUE, lado, "oregano")
	_bt_cortar = LayoutBancada.acao(Dados.t("pizza_cortar"), _on_cortar, Tema.DESTAQUE, lado, "acao_cortar")
	_bt_lixo = LayoutBancada.acao(Dados.t("montagem_lixo"), _on_lixo, Color(), lado, "acao_lixo")
	_bt_forno = LayoutBancada.acao(Dados.t("pizza_ao_forno"), _on_forno, Tema.SUCESSO.darkened(0.15), lado, "acao_forno")
	_bt_servir = LayoutBancada.acao(Dados.t("pizza_servir"), _on_servir, Tema.SUCESSO.darkened(0.15), lado, "acao_servir")
	LayoutBancada.acao(Dados.t("montagem_sair"), fechar, Tema.ALERTA.darkened(0.15), lado, "fechar")
	LayoutBancada.explicar("bancada_dica_pizza")
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(false)


func _process(_delta: float) -> void:
	(_ui["lado"] as Control).visible = palco == null
	if modo != null and is_instance_valid(modo) and modo.mira_ativa():
		LayoutBancada.explicar("bancada_dica_mira")
	if bancada == null or not is_instance_valid(bancada):
		return
	# pedido selecionado (as pizzas primeiro)
	var tickets: Array = loja.tickets.filter(func(p): return PizzaVisual.eh_receita(p.receita))
	if not tickets.is_empty():
		_indice_ticket = clampi(_indice_ticket, 0, tickets.size() - 1)
	(_ui["receita"] as PainelReceita).atualizar(tickets[_indice_ticket] if not tickets.is_empty() else null, tickets.size())
	var forno: FornoPizza = loja.forno_pizza
	_bt_oregano.visible = bancada.assada()
	_bt_tamanho.visible = not bancada.assada() and Embalagens.estacao(loja) != null
	if _bt_tamanho.visible:
		var t := bancada.tamanho_massa if bancada.pizza.is_empty() else Embalagens.tamanho(bancada.pizza)
		_bt_tamanho.disabled = not bancada.pode_tamanho()
		_bt_tamanho.text = Dados.t("emb_bt_tamanho", {"t": Embalagens.letra(t)})
		Tema.por_icone(_bt_tamanho, "tam_" + t, 56)
	_bt_cortar.visible = bancada.assada()
	_bt_oregano.disabled = not bancada.pode_oregano()
	_bt_cortar.disabled = not bancada.pode_cortar()
	Tema.por_icone(_bt_cortar, "certo" if bancada.pizza.get("fatiada", false) else "acao_cortar", 56)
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


func _on_tamanho() -> void:
	var t := bancada.tamanho_massa if bancada.pizza.is_empty() else Embalagens.tamanho(bancada.pizza)
	bancada.por_tamanho(Embalagens.TAMANHOS[(Embalagens.TAMANHOS.find(t) + 1) % 3])
	Visuais.tocar("espalha_crepe", -6.0)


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


func _pedido_atual() -> Pedido:
	var tickets: Array = loja.tickets.filter(func(p): return PizzaVisual.eh_receita(p.receita))
	return tickets[clampi(_indice_ticket, 0, tickets.size() - 1)] if not tickets.is_empty() else null


## Corte na mão: a câmera desce na pizza e o jogador passa a carretilha onde quiser.
func _on_cortar() -> void:
	if palco != null or not bancada.pode_cortar():
		return
	var mini := MiniCortePizza.new()
	var p := _pedido_atual()
	mini.quer = p.pedacos if p != null else 0
	_jogar(mini, _sair_do_corte)


## Abre um minijogo em cima da bancada; `depois` roda quando ele termina (não quando o jogador sai no ✕).
func _jogar(mini: MiniJogo, depois: Callable) -> void:
	palco = PalcoMini.new()
	palco.volta = modo._cam
	palco.iniciar(self, _ui, bancada, mini)
	palco.acabou.connect(func(_nota): depois.call())
	modo.visible = false


## Soltou na bancada: a massa se abre na mão, o molho e o queijo se espalham na mão.
func _soltou(ing: String, ok: bool) -> void:
	if not ok or palco != null:
		return
	if ing == "massa":
		_jogar(MiniAbrirMassa.new(), _sair_do_corte)
	elif ing in BancadaPizza.MIRAVEIS:
		var m := MiniCobrir.new()
		m.ing = ing
		_jogar(m, _sair_do_corte)


func _sair_do_corte() -> void:
	if palco != null:
		palco.sair()
		palco = null
		modo.visible = true


## A pá tira a pizza da tábua e o jogador põe no suporte; aí ela vai pra mão.
func _on_servir() -> void:
	if palco == null and bancada.pode_servir():
		_jogar(MiniServirPizza.new(), _servir)


func _servir() -> void:
	var lanche := bancada.servir()
	if lanche.is_empty():
		return
	lanche["do_jogador"] = true
	loja.jogador.receber_lanche(lanche)
	Visuais.tocar("embrulhar_som")
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		if palco != null:
			_sair_do_corte()
		else:
			fechar()


func _ready() -> void:
	super._ready()
	if bancada != null and bancada.is_inside_tree():
		modo = ModoBancada.new()
		modo.iniciar(bancada, ingredientes_da_tela(), _ui)
		modo.soltou.connect(_soltou)
		bancada.na_mao = true


## Toque fora dos cartões e botões vai pra bancada 3D. Botão direito larga.
func _input(event: InputEvent) -> void:
	if palco != null:
		if palco.entrada(event):
			get_viewport().set_input_as_handled()
		return
	LayoutBancada.toque_na_bancada(self, _ui, modo, event)


## ✕ no meio do corte: volta pra bancada (os cortes já feitos ficam).
func _on_fechar() -> void:
	if palco != null:
		_sair_do_corte()
	else:
		fechar()


func fechar() -> void:
	_sair_do_corte()
	if is_instance_valid(bancada):
		bancada.na_mao = false
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if modo != null and is_instance_valid(modo):
		modo.sair()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	super.fechar()


func _exit_tree() -> void:
	if is_instance_valid(bancada):
		bancada.na_mao = false
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if modo != null and is_instance_valid(modo) and not modo._saindo:
		modo.sair()
