class_name Hud
extends Control
## HUD: dinheiro, dia, hora, reputação, pedidos anotados, mira, ação atual, avisos e controles de toque.

var _balao: BalaoCozinha
var loja: Loja
var botao_obra: Button = null  # entra no modo obra (a qualquer hora, menos em cima da moto)

var _hora: Label
var _dinheiro: Label
var _meta: Label
var _linha_meta: HBoxContainer
var _estrelas: HBoxContainer
var _topo_grade: GridContainer
var _barras_pedidos: Array = []  # [[pedido, barra]]
var _tickets: VBoxContainer
var painel_patio: PainelPatio  # vagas e carros do drive-thru, em cima das comandas
var minimapa: Minimapa  # na rua
var _acao: Label
var _mover: Label
var _mira: Mira2D
var _fase: Label
var _avisos: VBoxContainer
var _toque: ControlesToque
var _dica_teclado: Label
const Medidor := preload("res://src/ui/medidor_quadro.gd")
var _medidor: Medidor
var _desempenho: Label
var _nivel: Label
var _barra_xp: ProgressBar
var _caixa_xp: HBoxContainer
var _cheio: StyleBox
var _cheio_espera: StyleBox
var _falta_meta: Label  # dentro da barra, quando o XP já deu e o nível espera as metas
var _ganho: GanhoXp
var _subiu := []  # [de, até]: níveis novos esperando a vez do cartão
var cartao_nivel: CartaoNivel
var _fila_vinhetas: Array[Vinheta] = []
var vinheta_atual: Vinheta


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Tema.criar()

	var topo_esq := PanelContainer.new()
	topo_esq.name = "Estado"
	topo_esq.position = Vector2(12, 12)
	topo_esq.add_theme_stylebox_override("panel", Tema.cartao(12))
	topo_esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topo_esq)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo_esq.add_child(coluna)
	coluna.add_theme_constant_override("separation", 4)
	_topo_grade = GridContainer.new()
	_topo_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_topo_grade.add_theme_constant_override("h_separation", 18)
	_topo_grade.add_theme_constant_override("v_separation", 4)
	coluna.add_child(_topo_grade)
	_hora = _linha_icone(_topo_grade, "relogio", 24)
	_dinheiro = _linha_icone(_topo_grade, "moeda", 28)
	_estrelas = Tema.estrelas(0.0, 28)
	coluna.add_child(_estrelas)
	_meta = _linha_icone(coluna, str(Negocio.atual().dados.get("icone", "acao_servir")), 22)
	_linha_meta = _meta.get_parent()
	# nível: "Nível N" e a barrinha de XP até o próximo
	_caixa_xp = HBoxContainer.new()
	_caixa_xp.name = "XP"
	_caixa_xp.add_theme_constant_override("separation", 6)
	_caixa_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_caixa_xp)
	_nivel = Tema.rotulo("", 22, Tema.DESTAQUE)
	_nivel.autowrap_mode = TextServer.AUTOWRAP_OFF
	_caixa_xp.add_child(_nivel)
	_barra_xp = ProgressBar.new()
	_barra_xp.name = "BarraXP"
	_barra_xp.custom_minimum_size = Vector2(150, 16)
	_barra_xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra_xp.show_percentage = false
	_barra_xp.max_value = 1.0
	_barra_xp.step = 0.0
	_barra_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var trilho := Tema.botao_caixa(Tema.CREME.darkened(0.12), 8, true)
	var cheio := Tema.botao_caixa(Tema.DESTAQUE, 8, true)
	var dourado := Tema.botao_caixa(Color("#F2C14E"), 8, true)
	_cheio = cheio
	_cheio_espera = dourado
	for sb in [trilho, cheio, dourado]:
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		sb.border_width_bottom = 0
		sb.expand_margin_top = 0
	_barra_xp.add_theme_stylebox_override("background", trilho)
	_barra_xp.add_theme_stylebox_override("fill", cheio)
	_caixa_xp.add_child(_barra_xp)
	_falta_meta = Tema.rotulo(Dados.t("evo_hud_metas"), 14, Color("#4A2A18"))
	_falta_meta.autowrap_mode = TextServer.AUTOWRAP_OFF
	_falta_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_falta_meta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_falta_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_falta_meta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_falta_meta.visible = false
	_barra_xp.add_child(_falta_meta)
	_ganho = GanhoXp.new()
	add_child(_ganho)
	# o quadro inteiro abre a Evolução (no toque; no computador é a tecla N)
	topo_esq.mouse_filter = Control.MOUSE_FILTER_STOP
	topo_esq.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and loja != null and not loja.tem_tela_aberta() and loja.modo_obra == null:
			topo_esq.accept_event()
			TelaEvolucao.abrir(loja))

	_tickets = VBoxContainer.new()
	_ancorar(_tickets, Control.PRESET_TOP_RIGHT, Rect2(-352, 126, 336, 0))
	_tickets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tickets)
	painel_patio = PainelPatio.new()
	painel_patio.loja = loja
	_tickets.add_child(painel_patio)

	_mira = Mira2D.new()
	_ancorar(_mira, Control.PRESET_CENTER, Rect2(-20, -20, 40, 40))
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mira)

	_acao = _rotulo_centro(Vector2(-400, 40), 30)
	_mover = _rotulo_centro(Vector2(-400, 84), 24)
	_fase = _rotulo_centro(Vector2(-400, -170), 26)
	_fase.add_theme_color_override("font_color", Tema.DESTAQUE)

	_avisos = VBoxContainer.new()
	_avisos.add_theme_constant_override("separation", 6)
	# entre o cartão do dinheiro e os botões de câmera, sem passar por baixo de nenhum dos dois
	_ancorar(_avisos, Control.PRESET_CENTER_TOP, Rect2(-370, 24, LARGURA_AVISO, 0))
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_avisos)

	_dica_teclado = Tema.rotulo(Dados.t("hud_teclas"), 18, Tema.fraco(0.7))
	_ancorar(_dica_teclado, Control.PRESET_BOTTOM_LEFT, Rect2(48, -50, 900, 30))
	_dica_teclado.autowrap_mode = TextServer.AUTOWRAP_OFF
	_dica_teclado.add_theme_constant_override("outline_size", 6)
	add_child(_dica_teclado)

	_desempenho = Tema.rotulo("", 18, Tema.SUCESSO)
	_desempenho.autowrap_mode = TextServer.AUTOWRAP_OFF
	_desempenho.add_theme_constant_override("outline_size", 6)
	_ancorar(_desempenho, Control.PRESET_TOP_LEFT, Rect2(260, 96, 530, 175))
	_desempenho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desempenho)

	_balao = BalaoCozinha.new()
	_balao.loja = loja
	add_child(_balao)
	move_child(_balao, 0)  # atrás de todo cartão e botão
	var velocimetro := Velocimetro.new()
	velocimetro.loja = loja
	add_child(velocimetro)

	_toque = ControlesToque.new()
	_toque.loja = loja
	add_child(_toque)

	Eventos.avisos_visiveis.connect(func(sim: bool): _avisos.visible = sim)  # no minijogo o alto da tela é da dica
	Eventos.aviso.connect(_on_aviso)
	Eventos.aviso_imagem.connect(func(texto: String, imagem: Texture2D): _on_aviso(texto, "fixo", imagem))
	Eventos.nivel_subiu.connect(_on_nivel)
	Eventos.fase_mudou.connect(_on_fase)
	Eventos.marco.connect(_on_marco)
	Eventos.pedidos_mudaram.connect(func() -> void: _pedidos_velhos = true)  # refaz uma vez só no próximo quadro
	Dados.idioma_mudou.connect(_no_idioma)
	Acesso.mudou.connect(func(k: String):
		if k in ["texto", "contraste", "cores"]:
			_esquecer_comandas()
			_atualizar_tickets())
	mostrar_controles(true)


## O que o HUD escreve uma vez só (o resto sai todo quadro, já no idioma novo).
func _no_idioma() -> void:
	_dica_teclado.text = Dados.t("hud_teclas")
	_falta_meta.text = Dados.t("evo_hud_metas")
	_esquecer_comandas()
	_atualizar_tickets()
	if _bt_camera != null:
		_nome_camera.text = _texto_camera()


## Onde começam os cartões da esquerda (tutorial e dicas): no toque, colados no quadro do dia, longe do joystick.
func topo_dos_cartoes() -> float:
	var c := get_node_or_null("CartaoMundo") as Control
	# a missão que se está seguindo fica logo embaixo do quadro
	var y := c.position.y + c.size.y if c != null and c.visible else pe_do_quadro()
	return maxf(y + 14.0, 216.0 if Jogo.usar_toque() else 318.0)


## Até onde vai o quadro do dia e do dinheiro (ele cresce com a meta), com o botão Mods da partida de testes embaixo dele.
func pe_do_quadro() -> float:
	var q := get_node("Estado") as Control
	var b := get_node_or_null("BotaoMods") as Control
	return b.position.y + b.size.y if b != null and b.visible else q.position.y + q.size.y


## Até onde a esquerda está ocupada (quadro do dia e cartão de aula ou de dica), pra quem aparece acima de `ate_y`.
func esquerda_livre(ate_y: float) -> float:
	var q := get_node("Estado") as Control
	var x := q.position.x + q.size.x if q.is_visible_in_tree() else 0.0
	for dono in [loja.tutorial, loja.dicas, loja.ajuda]:
		var c: Control = dono._cartao if is_instance_valid(dono) else null
		if c != null and c.is_visible_in_tree() and c.position.y < ate_y:
			x = maxf(x, c.position.x + c.size.x)
	return x + 12.0


## O texto da ação é largo e fica no meio: com um cartão aberto na esquerda ele anda pro lado, senão começa atrás dele.
func _desviar_dos_cartoes() -> void:
	var livre := 0.0
	for dono in [loja.tutorial, loja.dicas, loja.ajuda]:
		var c: Control = dono._cartao if is_instance_valid(dono) else null
		if c != null and c.is_visible_in_tree() and c.modulate.a > 0.3 and c.position.y + c.size.y > _acao.position.y and c.position.y < _mover.position.y + _mover.size.y:
			livre = maxf(livre, c.position.x + c.size.x + 16.0)
	for l: Label in [_acao, _mover]:
		var largo := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		var dx := maxf(0.0, livre - (size.x - largo) / 2.0) if livre > 0.0 and l.text != "" else 0.0
		l.offset_left = -400.0 + dx
		l.offset_right = 400.0 + dx


func _texto_camera() -> String:
	return Dados.t("camera_" + loja.camera_jogo.modo) + ("" if Jogo.usar_toque() else " [C]")


# --- Botão de missões --------------------------------------------------------------------

var _bt_missoes: Button


## Do lado do Obra: abre missões, desafios de hoje e álbum. O número é de quanta gente está pedindo ajuda na rua.
func montar_missoes(mundo: MundoVivo) -> void:
	_bt_missoes = Tema.botao_icone("missoes", mundo.abrir_missoes, 72.0)
	_bt_missoes.name = "BotaoMissoes"
	_bt_missoes.focus_mode = Control.FOCUS_NONE
	_ancorar(_bt_missoes, Control.PRESET_TOP_RIGHT, Rect2(-274, 128, 72, 64))
	add_child(_bt_missoes)
	var n := Tema.rotulo("", 17, Color.WHITE)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#D93A7C")
	s.set_corner_radius_all(12)
	n.add_theme_stylebox_override("normal", s)
	n.position = Vector2(50, -8)
	n.size = Vector2(26, 24)
	_bt_missoes.add_child(n)
	var tecla := Tema.rotulo("[J]", 15, Tema.fraco(0.85))
	tecla.autowrap_mode = TextServer.AUTOWRAP_OFF
	tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tecla.position = Vector2(6, 38)  # no canto de baixo: em cima fica o nome da câmera
	_bt_missoes.add_child(tecla)
	var contar := func():
		var q := Missoes.ofertas().size() if loja.cidade != null else 0
		n.text = str(q)
		n.visible = q > 0
		tecla.visible = not Jogo.usar_toque()
	Eventos.mundo_mudou.connect(contar)
	loja.montada.connect(contar)


## O mapinha da rua. Fica atrás das vinhetas e dos avisos, como o resto da HUD.
func montar_minimapa() -> void:
	minimapa = Minimapa.new()
	minimapa.loja = loja
	add_child(minimapa)
	move_child(minimapa, _toque.get_index())


## Na rua o canto direito é do mapinha: no computador as comandas descem pra baixo dele; no celular, onde embaixo é o botão
## de ação, elas ficam menores e do lado.
func _comandas_na_rua() -> void:
	var mapa := minimapa != null and minimapa.visible
	var toque := Jogo.usar_toque()
	var lado := mapa and toque
	_tickets.scale = Vector2.ONE * (0.7 if lado else 1.0)
	_tickets.offset_left = -352.0 if not lado else -(Minimapa.LARGURA + 40.0 + 336.0 * 0.7)
	_tickets.offset_right = _tickets.offset_left + 336.0
	if mapa and not toque:
		_tickets.offset_top = minimapa.pe() + 12.0


# --- Botão de câmera --------------------------------------------------------------------

var _bt_camera: Button
var _bt_primeira: Button
var _nome_camera: Label


## Em cima, do lado do livro de receitas: o desenho mostra a vista de agora, o toque troca (inclinada <-> de cima).
## Nas vistas de cima aparece o segundo botão, que volta pros olhos do jogador.
func montar_camera() -> void:
	_bt_camera = Tema.botao_icone("camera_primeira", func(): loja.camera_jogo.alternar(), 76.0)
	_bt_camera.name = "BotaoCamera"
	_bt_primeira = Tema.botao_icone("camera_primeira", func(): loja.camera_jogo.trocar(CameraJogo.PRIMEIRA), 76.0)
	_bt_primeira.name = "BotaoPrimeira"
	for par in [[_bt_camera, -330.0], [_bt_primeira, -424.0]]:
		var b: Button = par[0]
		b.focus_mode = Control.FOCUS_NONE
		_ancorar(b, Control.PRESET_TOP_RIGHT, Rect2(par[1], 20, 88, 78))
		add_child(b)
	_nome_camera = Tema.rotulo("", 17)
	_nome_camera.autowrap_mode = TextServer.AUTOWRAP_OFF
	_nome_camera.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome_camera.add_theme_constant_override("outline_size", 7)
	_nome_camera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ancorar(_nome_camera, Control.PRESET_TOP_RIGHT, Rect2(-356, 98, 140, 24))
	add_child(_nome_camera)
	loja.camera_jogo.mudou.connect(_na_camera)
	_na_camera(loja.camera_jogo.modo)


func _na_camera(modo: String) -> void:
	Tema.por_icone(_bt_camera, "camera_" + modo)
	_bt_primeira.visible = modo != CameraJogo.PRIMEIRA and _acao.visible
	_nome_camera.text = _texto_camera()
	_mira.visible = modo == CameraJogo.PRIMEIRA and _acao.visible
	# de cima o jogador fica no meio da tela: o texto da ação desce pra não tapar
	var y := 40.0 if modo == CameraJogo.PRIMEIRA else 130.0
	_ancorar(_acao, Control.PRESET_CENTER, Rect2(-400, y, 800, 50))
	_ancorar(_mover, Control.PRESET_CENTER, Rect2(-400, y + 44, 800, 50))
	_bt_camera.pivot_offset = _bt_camera.size / 2.0
	_bt_camera.scale = Vector2(0.85, 0.85)
	_bt_camera.create_tween().tween_property(_bt_camera, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _rotulo_centro(deslocamento: Vector2, fonte: int) -> Label:
	var l := Tema.rotulo("", fonte)
	_ancorar(l, Control.PRESET_CENTER, Rect2(deslocamento, Vector2(800, 50)))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Âncora + deslocamento relativo à âncora (posição direta ignora a âncora).
static func _ancorar(c: Control, preset: int, r: Rect2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.position.x + r.size.x
	c.offset_bottom = r.position.y + r.size.y


## Na bancada a receita já está à esquerda: a lista da direita sai pra dar lugar aos botões, e o cartão de
## dia e dinheiro encolhe numa linha só.
func mostrar_tickets(visivel: bool) -> void:
	if _tickets != null:
		_tickets.visible = visivel
		_topo_grade.columns = 1 if visivel else 2
		_estrelas.visible = visivel
		_caixa_xp.visible = visivel


## O cabeleireiro usa o canto do dia e do dinheiro pra foto do pedido.
func mostrar_topo(visivel: bool) -> void:
	var n: Node = _topo_grade
	while n != null and n.get_parent() != self and not n is PanelContainer:
		n = n.get_parent()
	if n is CanvasItem:
		(n as CanvasItem).visible = visivel


## Ícone + texto numa linha do cartão de cima; devolve o texto.
func _linha_icone(pai: Control, icone: String, fonte: int) -> Label:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	h.add_child(PainelReceita.imagem(icone, 32))
	var l := Tema.rotulo("", fonte)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	pai.add_child(h)
	return l


func mostrar_controles(visivel: bool) -> void:
	var toque := Jogo.usar_toque()
	_toque.ativo = visivel and toque
	_toque.visible = visivel and toque
	_dica_teclado.visible = visivel and not toque and Jogo.dia <= 1  # depois do primeiro dia já se sabe
	_mira.visible = visivel
	_acao.visible = visivel
	_mover.visible = visivel and not toque
	# nas telas a barra do dinheiro fica deitada e os botões de cima somem: o aviso vai pro vão que sobra
	_ancorar(_avisos, Control.PRESET_CENTER_TOP, Rect2(-370 if visivel else -190, 24, LARGURA_AVISO, 0))
	if _bt_camera != null:
		_bt_camera.visible = visivel
		_nome_camera.visible = visivel
		_na_camera(loja.camera_jogo.modo)


## O jogador está na casa dele (CasasCidade): nada de obra nem de "loja fechada".
func _em_casa() -> bool:
	return is_instance_valid(loja) and is_instance_valid(loja.casas) and loja.casas.dentro()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_medidor = null


func _process(_delta: float) -> void:
	if Jogo.mostrar_desempenho:
		if _medidor == null:
			_medidor = Medidor.new()
			_desempenho.text = ""
			_desempenho.show()
		_medidor.medir(_desempenho, loja)
	elif _desempenho.visible:
		_desempenho.hide()
		_medidor = null
	if _pedidos_velhos:
		_atualizar_tickets()
	var tinha := botao_obra != null and botao_obra.visible
	if botao_obra != null and loja != null:
		botao_obra.visible = Jogo.fase in ["fechada", "aberta", "fechando", "balanco"] and loja.modo_obra == null and loja.jogador.moto == null and _acao.visible and not _em_casa()
	if botao_obra != null and botao_obra.visible != tinha:
		_rever_topo = 0.0  # os vizinhos dele mudam junto
	_rever_topo -= _delta
	if _rever_topo <= 0.0 or not _acao.visible:  # hora, dinheiro, meta e botões: dez vezes por segundo
		_rever_topo = 0.1
		_atualizar_topo()
	_rever_cozinha -= _delta
	if _rever_cozinha <= 0.0:
		_rever_cozinha = 0.5
		_ver_cozinha()
	_ganho.position = _caixa_xp.global_position - global_position + Vector2(_topo_grade.get_parent().size.x + 24.0, (_caixa_xp.size.y - _ganho.size.y) / 2.0)
	_mostrar_nivel()
	_barra_xp.value = lerpf(_barra_xp.value, Jogo.progresso_nivel(), 0.15) if _barra_xp.value <= Jogo.progresso_nivel() \
		else Jogo.progresso_nivel()
	_atualizar_acao()


var _rever_topo := 0.0


func _atualizar_topo() -> void:
	if botao_obra != null and loja != null:
		_fase.visible = not _em_casa()
		if _bt_missoes != null:
			_bt_missoes.visible = botao_obra.visible and Missoes.ligado()
		_tickets.offset_top = (204.0 if _bt_missoes != null and _bt_missoes.visible else 186.0) if botao_obra.visible else 126.0  # os pedidos descem pra não ficar embaixo do botão
		_comandas_na_rua()
		_fase.visible = loja.professor() == null and loja.jogador.moto == null and not loja.jogador.bloqueado and not _balao.visible
		_dica_teclado.modulate.a = 0.0 if loja.jogador.moto != null else 1.0  # o canto é do velocímetro
		botao_obra.text = Dados.t("obra_botao") if Jogo.usar_toque() else "[O] " + Dados.t("obra_botao")
	Tema.justo(_topo_grade.get_parent().get_parent())
	_hora.text = "%s · %s" % [Dados.t("hud_dia", {"dia": Jogo.dia}), loja.hora_do_dia()]
	_dinheiro.text = "R$ " + Dados.reais(Jogo.dinheiro)
	Tema.acender(_estrelas, Jogo.reputacao)
	_linha_meta.visible = Jogo.fase == "aberta" and _estrelas.visible
	_meta.text = Dados.t("hud_meta", {"a": int(Jogo.registro.get("atendidos", 0)), "m": Jogo.meta_do_dia()})
	if Cardapio.tema() != "" and _linha_meta.visible:
		_meta.text += " · " + Dados.t("hud_tema", {"cozinha": Dados.t("cozinha_" + Cardapio.tema()), "a": int(Jogo.evento_dia.get("tema_servidos", 0)), "m": Cardapio.meta_tema()})
	for par in _barras_pedidos:
		var f := PainelReceita.paciencia_de(loja, par[0])
		par[1].visible = f >= 0.0
		par[1].value = maxf(f, 0.0)
		par[1].modulate = PainelReceita.cor_paciencia(f)
	_nivel.text = Dados.t("hud_nivel", {"n": Jogo.nivel})
	var espera := Progressao.espera_metas()
	if espera != _falta_meta.visible:  # a barra cheia fica dourada, com o recado dentro
		_falta_meta.visible = espera
		_barra_xp.add_theme_stylebox_override("fill", _cheio_espera if espera else _cheio)


func _atualizar_acao() -> void:
	var j := loja.jogador
	var a := j.acao_atual
	if a == "":
		_acao.text = ""
		_mira.definir(false)
	elif a.begins_with("!"):
		_acao.text = a.substr(1)
		_acao.modulate = Color(1, 1, 1, 0.55)
		_mira.definir(false)
	else:
		_acao.text = a if Jogo.usar_toque() else "[E] " + a
		_acao.modulate = Color.WHITE
		_mira.definir(true)
	_desviar_dos_cartoes()
	_toque.texto_acao = "" if a.begins_with("!") else a
	_toque.pode_soltar = not j.mao_vazia()
	_toque.texto_arremessar = loja.arremesso.acao() if loja.arremesso != null else ""
	_toque.texto_soltar = Dados.t("acao_cancelar") if j.segura("movel") else Dados.t("acao_soltar")
	var m := j.acao_mover
	_toque.pode_vender = j.segura("movel")
	if j.segura("movel"):
		m = Dados.t("acao_vender")
		_mover.text = "[V] " + m
		_mover.modulate = Color.WHITE
		_toque.pode_mover = false
		_fim_fase()
		return
	_toque.pode_mover = m != "" and not m.begins_with("!")
	if m == "":
		_mover.text = "" if _toque.texto_arremessar == "" else "[G] " + _toque.texto_arremessar
		_mover.modulate = Color(1, 1, 1, 0.8)
	elif m.begins_with("!"):
		_mover.text = m.substr(1)
		_mover.modulate = Color(1, 1, 1, 0.55)
	else:
		_mover.text = "[F] " + m
		_mover.modulate = Color.WHITE
	_fim_fase()


const MAX_PEDIDOS := 4
const MAX_COZINHA := 3
var _linhas_cozinha: Array = []  # [[cliente, rótulo da situação]]
var _rever_cozinha := 0.0


var _pedidos_velhos := false
var _comandas := {}  # Pedido -> [assinatura, painel, barra]


func _esquecer_comandas() -> void:
	for c: Array in _comandas.values():
		if is_instance_valid(c[1]):
			c[1].queue_free()
	_comandas.clear()


## Cada pedido é uma comanda: número, nome, a pilha em ícones (o "sem X" com o X vermelho do lado) e a paciência.
## Montar uma comanda custa caro (dezenas de ícones e textos): quem não mudou fica com a que já tem.
func _atualizar_tickets() -> void:
	_pedidos_velhos = false
	var fica := {}
	for p: Pedido in loja.tickets.slice(0, MAX_PEDIDOS):
		var assinatura := "%d|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [p.numero, p.receita, p.drive, p.sem, p.mais, p.fritas, p.pedacos, p.tamanho, p.viagem, p.bebida, p.extra]
		var c: Array = _comandas.get(p, [])
		if c.is_empty() or c[0] != assinatura or not is_instance_valid(c[1]):
			_barras_pedidos.clear()
			var painel := _comanda(p)
			c = [assinatura, painel, _barras_pedidos[-1][1]]
		fica[p] = c
	for filho in _tickets.get_children():
		if filho != painel_patio and not fica.values().any(func(c: Array) -> bool: return c[1] == filho):
			filho.queue_free()
	_comandas = fica
	_barras_pedidos.clear()
	for p: Pedido in fica:
		var painel: Control = fica[p][1]
		if painel.get_parent() == null:
			_tickets.add_child(painel)
		else:
			_tickets.move_child(painel, -1)
		_barras_pedidos.append([p, fica[p][2]])
	if loja.tickets.size() > MAX_PEDIDOS:
		var mais := Tema.rotulo("+%d" % (loja.tickets.size() - MAX_PEDIDOS), 24, Tema.DESTAQUE)
		mais.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mais.add_theme_constant_override("outline_size", 8)
		_tickets.add_child(mais)
	_linhas_cozinha.clear()
	for g: GrupoMesa in loja.recepcao.grupos if loja.recepcao != null else []:
		if g.fase in ["esperando", "seguindo", "pedir"]:
			var chave := "gr_hud_pedir" if g.fase == "pedir" else "gr_hud_esperando"
			_tickets.add_child(_linha("conquista_freguesia" if g.vip != "" else "paciencia", Dados.t(chave, {"nome": g.nome, "n": g.vivos().size()}), "", Tema.DESTAQUE if g.vip != "" else Color("#46A46B")))
	# o que já é do cozinheiro: sem isto o pedido sumia do quadro e parecia esquecido
	var dele: Array = loja.esperando.filter(func(c): return is_instance_valid(c) and c.pedido.responsavel == "funcionario")
	for c: Cliente in dele.slice(0, MAX_COZINHA):
		var l := _linha("chapeu_bone", "#%d  %s" % [c.numero, Dados.nome_receita(c.pedido.receita)], _na_cozinha(c), Color("#4A7FB5"))
		_tickets.add_child(l)
		_linhas_cozinha.append([c, l.find_child("Situacao", true, false)])


## Em que pé está o pedido que o cozinheiro pegou.
func _na_cozinha(c: Cliente) -> String:
	for l in loja.lanches_prontos:
		if is_instance_valid(l) and int(l.lanche.get("numero", 0)) == c.numero:
			return Dados.t("coz_janela")
	for f in loja.funcionarios_nos:
		if is_instance_valid(f) and f.cliente == c and str(f.dados.get("funcao", "")) == "cozinheiro":
			var falta: String = f.faltando()
			return Dados.t("coz_falta", {"quem": f.nome(), "ing": Dados.nome_ingrediente(falta).to_lower()}) if falta != "" else Dados.t("coz_fazendo", {"quem": f.nome()})
	return ""


func _ver_cozinha() -> void:
	for par in _linhas_cozinha:
		if is_instance_valid(par[0]) and is_instance_valid(par[1]):
			(par[1] as Label).text = _na_cozinha(par[0])
			(par[1] as Label).visible = (par[1] as Label).text != ""


## Linha fina embaixo das comandas: não é tarefa sua, é só pra saber.
func _linha(icone: String, texto: String, sub: String, cor: Color) -> Control:
	var painel := PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Tema.cartao(6)
	s.border_color = cor
	s.border_width_left = 6
	painel.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	painel.add_child(h)
	h.add_child(PainelReceita.imagem(icone, 30))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	for par in [["Texto", texto, 18, Tema.TEXTO], ["Situacao", sub, 15, Tema.fraco(0.85)]]:
		var l := Tema.rotulo(par[1], par[2], par[3])
		l.name = par[0]
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.visible = par[1] != ""
		v.add_child(l)
	return painel


func _comanda(p: Pedido) -> Control:
	var painel := PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_theme_stylebox_override("panel", Tema.cartao(8))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	painel.add_child(v)
	var l := Tema.rotulo("#%d  %s" % [p.numero, Dados.nome_receita(p.receita)], 21)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(l)
	if p.drive != "":  # de qual carro é
		var carro := Tema.rotulo("DRIVE-THRU · " + Dados.t("dt_hud", {"cor": Dados.t("dt_cor_" + p.drive)}), 15, Color(CarroDrive.CORES[p.drive]).darkened(0.35))
		carro.name = "Carro"
		carro.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(carro)
	var h := HFlowContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("h_separation", 2)
	h.add_theme_constant_override("v_separation", 0)
	v.add_child(h)
	for x in PainelReceita.linhas(p, null):
		if x["estado"] == "sem":
			var s := HBoxContainer.new()
			s.add_theme_constant_override("separation", -4)
			var ic := PainelReceita.imagem(x["icone"], 32)
			ic.modulate.a = 0.45
			s.add_child(ic)
			s.add_child(PainelReceita.imagem("recusar", 20))
			h.add_child(s)
		else:
			h.add_child(PainelReceita.imagem(x["icone"], 32))
	for a in PainelReceita.acompanhamentos(p, null):
		var f := PainelReceita._ficha(Color(PainelReceita.COR_OURO, 0.45))
		f.add_child(PainelReceita.imagem(a["icone"], 28))
		h.add_child(f)
	var b := PainelReceita.barra(8)
	v.add_child(b)
	_barras_pedidos.append([p, b])
	return painel


# --- Vinhetas (uma por vez, em fila) ------------------------------------------------

func vinheta(id: String, titulo: String, sub: String = "", cor: Color = Tema.LANCHONETE_VERMELHO) -> void:
	var v := Vinheta.criar(id, titulo, sub, cor)
	v.terminou.connect(_proxima_vinheta)
	_fila_vinhetas.append(v)
	if vinheta_atual == null:
		_proxima_vinheta()


func _proxima_vinheta() -> void:
	vinheta_atual = null
	if _fila_vinhetas.is_empty():
		return
	vinheta_atual = _fila_vinhetas.pop_front()
	add_child(vinheta_atual)
	Visuais.tocar("contratou")


func _on_fase(fase: String) -> void:
	match fase:
		"aberta" when Jogo.fracao_dia <= 0.0:  # chegou no meio do dia: já estava aberta
			vinheta("abrir", Dados.t("hud_dia", {"dia": Jogo.dia}), Dados.t("vinheta_abrir_sub"), Tema.LANCHONETE_VERMELHO)
		"fechando":
			vinheta("fechar", Dados.t("vinheta_fechar"), Dados.t("vinheta_fechar_sub"), Color("#8A5A9E"))


func _on_marco(id: String) -> void:
	match id:
		"meta":
			Visuais.tocar("comemoracao")
			Efeitos.confete_tela(self)
			vinheta("meta", Dados.t("vinheta_meta"), Dados.t("vinheta_meta_sub", {"xp": Progressao.xp_da_meta()}),
				Color("#3E9B62"))
		"primeiro":
			vinheta("primeiro", Dados.t("vinheta_primeiro"), Dados.t("vinheta_primeiro_sub"), Color("#D98A2B"))


func _on_nivel(n: int) -> void:
	Visuais.tocar("nivel_subiu")
	Efeitos.confete_tela(self)
	if _subiu.is_empty():
		_subiu = [n - 1, n]
	else:
		_subiu[1] = n
	for v in _fila_vinhetas.duplicate():  # vários níveis de uma vez: uma festa só, a do último
		if v.id == "nivel":
			_fila_vinhetas.erase(v)
			v.free()
	vinheta("nivel", Dados.t("vinheta_nivel", {"n": n}), AppEvolucao.titulo_da_casa(n), Color("#D98A2B"))
	if loja != null and loja.fachada != null:
		loja.refazer_fachada.call_deferred()  # a medalha da frente muda com o nível
	_caixa_xp.pivot_offset = _caixa_xp.size / 2.0
	var tw := create_tween()
	tw.tween_property(_caixa_xp, "scale", Vector2(1.25, 1.25), 0.15).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_caixa_xp, "scale", Vector2.ONE, 0.2)


## Depois da vinheta (e com a tela livre), o cartão com o que o nível deu.
func _mostrar_nivel() -> void:
	if _subiu.is_empty() or vinheta_atual != null or is_instance_valid(cartao_nivel) or loja.tem_tela_aberta() or loja.modo_obra != null \
			or not get_tree().get_nodes_in_group("transicao_dia").is_empty():
		return
	cartao_nivel = CartaoNivel.criar(loja, _subiu[0], _subiu[1])
	_subiu = []
	add_child(cartao_nivel)


const LARGURA_AVISO := 580.0
const ICONE_AVISO := {"bom": "certo", "ruim": "alerta", "info": "info"}
const COR_AVISO := {"bom": Color("#3E9B62"), "ruim": Color("#D9534F"), "info": Color("#B07A55"), "fixo": Color("#8A63D2")}


## Aviso em cartãozinho creme: faixa colorida do lado, ícone, entra com pop e sobe sumindo.
func _on_aviso(texto: String, tipo: String, imagem: Texture2D = null) -> void:
	var cor: Color = COR_AVISO.get(tipo, COR_AVISO["info"])
	var cartao := PanelContainer.new()
	cartao.name = "Aviso"
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.set_corner_radius_all(18)
	sb.border_color = cor
	sb.border_width_left = 10
	sb.border_width_bottom = 4
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 20
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	cartao.add_theme_stylebox_override("panel", sb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(linha)
	var icone := TextureRect.new()
	icone.texture = imagem if imagem != null else Visuais.icone_do_jogo(ICONE_AVISO.get(tipo, "info"))
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(64, 64) if imagem != null else Vector2(34, 34)  # retrato maior
	icone.visible = icone.texture != null
	linha.add_child(icone)
	var l := Tema.rotulo(texto, 22, Tema.TEXTO)
	l.add_theme_font_override("font", Tema.fonte(true))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	linha.add_child(l)
	var cabe := LARGURA_AVISO - 44.0 - (icone.custom_minimum_size.x + 10.0 if icone.visible else 0.0)
	if l.get_theme_font("font").get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > cabe:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = cabe
	_avisos.add_child(cartao, true)
	while _avisos.get_child_count() > 4:
		var velho := _avisos.get_child(0)
		_avisos.remove_child(velho)
		velho.queue_free()
	cartao.resized.connect(func(): cartao.pivot_offset = cartao.size / 2.0)
	cartao.scale = Vector2(0.6, 0.6)
	var tw := cartao.create_tween()
	tw.tween_property(cartao, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cartao, "scale", Vector2.ONE, 0.08)
	tw.tween_interval(2.4)
	tw.tween_property(cartao, "modulate:a", 0.0, 0.4)
	tw.tween_callback(cartao.queue_free)


func _fim_fase() -> void:
	match Jogo.fase:
		"fechada":
			_fase.text = "" if loja.dia_zero != null or loja.professor() != null else Dados.t("hud_fechada")  # o professor já diz
		"fechando":
			_fase.text = Dados.t("hud_despedida", {"s": ceili(loja.fecha_em)}) if loja.fecha_em > 0.0 \
				else Dados.t("hud_limpeza" if loja.hora_da_limpeza else "hud_fechando")
		"aberta" when loja.ultima_hora and loja.professor() == null:
			var s := ceili(maxf(Ritmo.duracao_dia() - loja.tempo_dia, 0.0))
			_fase.text = Dados.t("hud_ultima", {"t": "%d:%02d" % [s / 60, s % 60]})
		_:
			_fase.text = ""


## A mira: um pontinho com contorno; vira um anel tomate quando dá pra agir.
class Mira2D extends Control:
	var _ativa := false

	func definir(ativa: bool) -> void:
		if ativa != _ativa:
			_ativa = ativa
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		if _ativa:
			draw_arc(c, 11.0, 0, TAU, 32, Tema.FUNDO, 7.0, true)
			draw_arc(c, 11.0, 0, TAU, 32, Tema.DESTAQUE, 4.0, true)
		draw_circle(c, 5.0, Tema.fraco(0.55), true, -1.0, true)
		draw_circle(c, 3.2, Tema.FUNDO, true, -1.0, true)
