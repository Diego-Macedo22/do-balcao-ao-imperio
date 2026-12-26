class_name TelaDesafio
extends TelaBase
## Os três joguinhos da rua, com a loja parada: "setas" (repetir os passos), "bomba" (segurar e soltar na faixa verde)
## e "chaves" (ligar os disjuntores na ordem que piscou). Teclado, controle ou toque. Perdeu, tenta de novo.

const SETAS := ["ui_left", "ui_up", "ui_down", "ui_right"]
const ANGULOS := [PI, -PI / 2.0, PI / 2.0, 0.0]
const CORES := [Color("#2F7FD6"), Color("#D9822B"), Color("#7B4BB7"), Color("#D93A7C")]
const RODADAS := 3
const VERDE_CLARO := Color("#58B368")

var modo := "setas"
var dificil := false
var nome := ""
var ao_vencer := Callable()

var rodada := 0
var ordem: Array[int] = []
var feito := 0
var jogando := false
var cheio := 0.0  # bomba, de 0 a 1
var faixa := Vector2(0.6, 0.8)
var _segura := false
var _resta := 1.0
var _tempo := 6.0
var _dica: Label
var _rodada: Label
var _area: Control
var _botoes: HBoxContainer
var _rng := RandomNumberGenerator.new()
var _treme := 0.0
var _acesa := -1  # chave piscando


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	titulo.text = nome
	painel.custom_minimum_size = Vector2(760, 0)
	_rng.randomize()
	_dica = AppKit.rot(Dados.t("mv_mini_" + modo), 24)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(_dica)
	_rodada = AppKit.rot("", 19, Tema.fraco(0.7))
	_rodada.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(_rodada)
	_area = Control.new()
	_area.custom_minimum_size = Vector2(700, 190)
	_area.draw.connect(_desenhar)
	conteudo.add_child(_area)
	_botoes = linha()
	_botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	comecar()


func comecar() -> void:
	rodada = 0
	_limpar_botoes()
	match modo:
		"setas":
			for k in 4:
				var b := _botao("", _apertou.bind(k), Vector2(120, 104), CORES[k])
				b.draw.connect(func(): _seta(b, b.size / 2.0 - Vector2(0, 3), 32.0, k, Color.WHITE))
		"bomba":
			var b := _botao(Dados.t("mv_mini_bomba_botao"), func(): pass, Vector2(320, 104), Color("#D9822B"))
			b.name = "Bomba"
			b.button_down.connect(segurar.bind(true))
			b.button_up.connect(segurar.bind(false))
		"chaves":
			for k in 4:
				_botao(str(k + 1), _apertou.bind(k), Vector2(120, 92), CORES[k])
	_nova_rodada()


func _botao(texto: String, f: Callable, tam: Vector2, cor: Color) -> Button:
	var b := AppKit.botao(_botoes, texto, f, cor, tam, 32)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _limpar_botoes() -> void:
	for b in _botoes.get_children():
		_botoes.remove_child(b)
		b.queue_free()


func _nova_rodada() -> void:
	rodada += 1
	feito = 0
	_rodada.text = Dados.t("mv_mini_rodada", {"n": rodada, "m": RODADAS})
	ordem.clear()
	match modo:
		"setas":
			for k in 2 + rodada + int(dificil):
				ordem.append(_rng.randi() % 4)
			_tempo = (1.15 if dificil else 1.6) * ordem.size() + 1.5
			_resta = 1.0
			jogando = true
		"bomba":
			var largo: float = [0.24, 0.18, 0.13][rodada - 1]
			var de := _rng.randf_range(0.45, 0.95 - largo)
			faixa = Vector2(de, de + largo)
			cheio = 0.0
			jogando = true
		"chaves":
			ordem.assign([0, 1, 2, 3])
			for i in range(3, 0, -1):
				var j := _rng.randi() % (i + 1)
				var x := ordem[i]
				ordem[i] = ordem[j]
				ordem[j] = x
			ordem.resize(mini(1 + rodada, 4))
			_mostrar_ordem()
	_area.queue_redraw()


func _mostrar_ordem() -> void:
	jogando = false
	_dica.text = Dados.t("mv_mini_olhe")
	var tw := create_tween()
	tw.tween_interval(0.5)
	for k in ordem:
		tw.tween_callback(func():
			_acesa = k
			Visuais.tocar("interruptor", 0.0, 1.0 + 0.15 * k)
			_area.queue_redraw())
		tw.tween_interval(0.45)
		tw.tween_callback(func():
			_acesa = -1
			_area.queue_redraw())
		tw.tween_interval(0.18)
	tw.tween_callback(func():
		jogando = true
		_dica.text = Dados.t("mv_mini_chaves"))


func _input(event: InputEvent) -> void:
	if modo == "bomba":
		for a in ["ui_accept", "interagir"]:
			if event.is_action(a) and not event.is_echo() and jogando:
				segurar(event.is_pressed())
				get_viewport().set_input_as_handled()
		return
	if not jogando or not event.is_pressed() or event.is_echo():
		return
	var k := -1
	if modo == "setas":
		for i in 4:
			if event.is_action_pressed(SETAS[i]):
				k = i
		if k < 0 and event is InputEventKey:
			k = [KEY_A, KEY_W, KEY_S, KEY_D].find((event as InputEventKey).physical_keycode)
	elif event is InputEventKey:
		k = [KEY_1, KEY_2, KEY_3, KEY_4].find((event as InputEventKey).physical_keycode)
	if k >= 0:
		get_viewport().set_input_as_handled()
		_apertou(k)


func _apertou(k: int) -> void:
	if not jogando:
		return
	if ordem[feito] == k:
		feito += 1
		Visuais.tocar("interruptor" if modo == "chaves" else "pop_ui", 0.0, 1.0 + 0.09 * feito)
		if feito >= ordem.size():
			_passou()
	else:
		_errou()
	_area.queue_redraw()


func segurar(sim: bool) -> void:
	if not jogando:
		_segura = false
		return
	if _segura and not sim:
		_segura = false
		if cheio >= faixa.x and cheio <= faixa.y:
			_passou()
		elif cheio > 0.03:
			_errou()
	else:
		_segura = sim


func _passou() -> void:
	jogando = false
	_segura = false
	_dica.text = Dados.t("mv_mini_boa" if rodada < RODADAS else "mv_mini_venceu")
	Visuais.tocar("encaixe_perfeito")
	var tw := create_tween()
	tw.tween_interval(0.55 if rodada < RODADAS else 0.9)
	tw.tween_callback(func():
		if rodada < RODADAS:
			_dica.text = Dados.t("mv_mini_" + modo)
			_nova_rodada()
		else:
			loja.fechar_tela()
			ao_vencer.call())


## Errou: a rodada recomeça. Só o relógio das setas faz perder.
func _errou() -> void:
	_segura = false
	feito = 0
	cheio = 0.0
	_dica.text = Dados.t("mv_mini_quase")
	Visuais.tocar("encaixe_torto")
	if not Acesso.calma:
		_treme = 0.3
	if modo == "chaves":
		_mostrar_ordem()


func _perdeu() -> void:
	jogando = false
	_dica.text = Dados.t("mv_mini_perdeu")
	Visuais.tocar("encaixe_torto")
	_limpar_botoes()
	AppKit.botao(_botoes, Dados.t("mv_mini_sair"), fechar, Tema.CREME, Vector2(260, 70), 22)
	AppKit.botao(_botoes, Dados.t("mv_mini_de_novo"), func():
		_dica.text = Dados.t("mv_mini_" + modo)
		comecar(), AppKit.VERDE, Vector2(280, 70), 24)


func _on_fechar() -> void:
	fechar()


func _process(delta: float) -> void:
	_treme = maxf(0.0, _treme - delta)
	if jogando and modo == "setas":
		_resta -= delta / _tempo
		if _resta <= 0.0:
			_perdeu()
	elif jogando and modo == "bomba" and _segura:
		cheio += delta * (0.55 + 0.12 * rodada)
		if cheio >= 1.0:
			_errou()
	if modo != "chaves" or _treme > 0.0:
		_area.queue_redraw()


# --- Desenho --------------------------------------------------------------------------------------

func _desenhar() -> void:
	var tam := _area.size
	var dx := sin(_treme * 60.0) * 10.0 * _treme / 0.3
	match modo:
		"setas":
			var passo := 104.0
			var x0 := tam.x / 2.0 - passo * (ordem.size() - 1) / 2.0 + dx
			for i in ordem.size():
				var c := Vector2(x0 + passo * i, 74)
				var ok := i < feito
				_area.draw_circle(c, 44.0 if i != feito else 49.0, VERDE_CLARO if ok else CORES[ordem[i]])
				_area.draw_arc(c, 44.0 if i != feito else 49.0, 0, TAU, 40, Color.WHITE, 5.0, true)
				_seta(_area, c, 25.0, ordem[i], Color.WHITE)
			_trilho(Rect2(60, 150, tam.x - 120, 20), _resta, Color("#E8A33A") if _resta > 0.3 else Tema.ALERTA)
		"bomba":
			var r := Rect2(40 + dx, 66, tam.x - 80, 56)
			_trilho(r, 0.0, Color.WHITE)
			var g := StyleBoxFlat.new()
			g.bg_color = VERDE_CLARO
			g.border_color = Color.WHITE
			g.set_border_width_all(3)
			g.set_corner_radius_all(8)
			_area.draw_style_box(g, Rect2(r.position.x + r.size.x * faixa.x, r.position.y - 10, r.size.x * (faixa.y - faixa.x), r.size.y + 20))
			if cheio > 0.0:
				var b := Rect2(r.position + Vector2(5, 14), Vector2(maxf((r.size.x - 10) * cheio, 24.0), r.size.y - 28))
				_trilho(b, 1.0, Color("#D9822B"))
				_area.draw_circle(Vector2(r.position.x + r.size.x * cheio, r.get_center().y), 20.0, Color("#D9822B"))
				_area.draw_arc(Vector2(r.position.x + r.size.x * cheio, r.get_center().y), 20.0, 0, TAU, 32, Color.WHITE, 4.0, true)
		"chaves":
			for k in 4:
				var c := Vector2(tam.x / 2.0 + 132.0 * (k - 1.5) + dx, tam.y / 2.0)
				var ligada := ordem.slice(0, feito).has(k)
				var caixa := StyleBoxFlat.new()
				caixa.bg_color = Color("#5B4A42")
				caixa.set_corner_radius_all(14)
				if _acesa == k:
					caixa.bg_color = Color("#FFD23F")
					caixa.shadow_color = Color("#FFD23F", 0.6)
					caixa.shadow_size = 14
				_area.draw_style_box(caixa, Rect2(c - Vector2(44, 78), Vector2(88, 156)))
				var alavanca := StyleBoxFlat.new()
				alavanca.bg_color = CORES[k] if not ligada else VERDE_CLARO
				alavanca.border_color = Color.WHITE
				alavanca.set_border_width_all(3)
				alavanca.set_corner_radius_all(10)
				_area.draw_style_box(alavanca, Rect2(c + Vector2(-28, -62 if ligada else 2), Vector2(56, 60)))


func _trilho(r: Rect2, fracao: float, cor: Color) -> void:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(int(r.size.y / 2.0))
	s.bg_color = Color(0.3, 0.2, 0.15, 0.18)
	_area.draw_style_box(s, r)
	if fracao > 0.0:
		s.bg_color = cor
		_area.draw_style_box(s, Rect2(r.position, Vector2(maxf(r.size.x * clampf(fracao, 0, 1), r.size.y), r.size.y)))


func _seta(onde: Control, c: Vector2, raio: float, k: int, cor: Color) -> void:
	onde.draw_colored_polygon(CartaoMundo.seta(c, raio, ANGULOS[k]), cor)
