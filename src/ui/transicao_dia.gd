class_name TransicaoDia
extends Control
## Passagem de um dia pro outro (pedido do Diego, 18/12; referência: Papa Louie, sem copiar).
## 1. O toldo listrado da lanchonete desce de cima com um quique e fecha a tela (som da porta enrolando).
## 2. Por trás, o dia vira (callback `meio`).
## 3. Uma folhinha de calendário pula no meio com "Dia N" e um solzinho nascendo, com uma musiquinha;
##    as novidades (o que o nível novo liberou) entram uma por uma em selinhos "Novo item desbloqueado!".
## 4. Toque (ou "Começar o dia") e o toldo sobe, devolvendo o jogo.
## Arte opcional da Marin, sem mudar código: assets/ui/transicao/toldo.png (faixa que repete na horizontal,
## borda ondulada embaixo), folhinha.png (fundo da folha), sol.png; som sfx/transicao_dia.

const PASTA := "res://assets/ui/transicao/%s.png"
const LISTRA := 90.0
const VERMELHO := Color("#D9534F")
const CREME := Color("#FFF4E0")
const MAX_NOVIDADES := 4

var loja: Node
var meio: Callable
var depois: Callable
var nivel_antes := -1
var novidades: Array = []
var _toldo: Control
var _folha: PanelContainer
var _lista: VBoxContainer
var _bt: Button
var _pode_sair := false
var _saindo := false


## Mostra a transição por cima de tudo. `meio` roda com a tela fechada; `depois` quando ela abre.
static func tocar(p_loja: Node, p_meio: Callable, p_novidades: Array = [], p_depois := Callable(), p_nivel_antes := -1) -> TransicaoDia:
	var t := TransicaoDia.new()
	t.loja = p_loja
	t.meio = p_meio
	t.depois = p_depois
	t.novidades = p_novidades
	t.nivel_antes = p_nivel_antes
	t.add_to_group("transicao_dia")
	if p_loja != null and p_loja.get("ui") != null:
		p_loja.ui.add_child(t)
	else:
		p_loja.add_child(t)
	return t


func _ready() -> void:
	name = "TransicaoDia"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Tema.criar()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bloquear(true)
	_toldo = _Toldo.new()
	_toldo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toldo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toldo)
	var alto := get_viewport_rect().size.y
	_toldo.position.y = -alto - 60.0
	Visuais.tocar("porta_enrolar")
	var tw := create_tween()
	if Acesso.calma:  # sem quique: escurece no lugar
		_toldo.position.y = 0.0
		_toldo.modulate.a = 0.0
		tw.tween_property(_toldo, "modulate:a", 1.0, 0.4)
	else:
		tw.tween_property(_toldo, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.15)
	tw.tween_callback(_virar_dia)


func _bloquear(sim: bool) -> void:
	if loja != null and loja.get("jogador") != null:
		loja.jogador.bloqueado = sim
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if sim else Input.mouse_mode


func _virar_dia() -> void:
	if meio.is_valid():
		meio.call()
	if nivel_antes > 0 and Jogo.nivel > nivel_antes:
		novidades.append_array(TransicaoDia.liberados_entre(nivel_antes, Jogo.nivel))
	_mostrar_folha()


## Nomes do que os níveis (de, ate] liberaram: ingredientes, melhorias e móveis.
static func liberados_entre(de: int, ate: int) -> Array:
	var r: Array = []
	de = maxi(de, mini(Progressao.nivel_das_outras(), ate))  # o que a empresa já tinha por outra loja não é novidade
	for n in range(de + 1, ate + 1):  # os sistemas primeiro: banco, filiais, gerente, andares...
		r.append_array(AppRede.sistemas_do_nivel(n))
	var prog: Dictionary = Dados.progressao
	for id in prog.get("ingredientes", {}):
		var n := int(prog["ingredientes"][id].get("nivel", 1))
		if n > de and n <= ate:
			r.append(Dados.nome_ingrediente(id))
	for id in prog.get("equipamentos", {}):
		var n := int(prog["equipamentos"][id].get("nivel", 1))
		if n > de and n <= ate:
			r.append(Dados.t("eq_" + id))
	for id in prog.get("moveis", {}):
		var n := int(prog["moveis"][id])
		if n > de and n <= ate:
			r.append(Dados.t("peca_" + id))
	return r


func _mostrar_folha() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	_folha = PanelContainer.new()
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = CREME
	caixa.set_corner_radius_all(28)
	caixa.border_color = Color("#E2C49C")
	caixa.set_border_width_all(6)
	caixa.shadow_color = Color(0.25, 0.12, 0.05, 0.35)
	caixa.shadow_size = 18
	caixa.shadow_offset = Vector2(0, 8)
	caixa.content_margin_left = 48
	caixa.content_margin_right = 48
	caixa.content_margin_top = 26
	caixa.content_margin_bottom = 30
	if ResourceLoader.exists(PASTA % "folhinha"):
		var st := StyleBoxTexture.new()
		st.texture = load(PASTA % "folhinha")
		# 9-slice: cantos com as folhinhas não esticam
		st.texture_margin_left = 150
		st.texture_margin_right = 150
		st.texture_margin_top = 120
		st.texture_margin_bottom = 120
		st.content_margin_left = 48
		st.content_margin_right = 48
		st.content_margin_top = 60
		st.content_margin_bottom = 40
		_folha.add_theme_stylebox_override("panel", st)
	else:
		_folha.add_theme_stylebox_override("panel", caixa)
	_folha.custom_minimum_size = Vector2(520, 0)
	centro.add_child(_folha)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	_folha.add_child(v)
	# argolinhas do calendário em cima
	if not ResourceLoader.exists(PASTA % "folhinha"):
		var argolas := _Argolas.new()  # a folhinha da Marin já tem o acabamento dela
		argolas.custom_minimum_size = Vector2(0, 26)
		v.add_child(argolas)
	var sol := _Sol.new()
	sol.custom_minimum_size = Vector2(0, 92)
	sol.clip_contents = true
	v.add_child(sol)
	var dia := Tema.titulo(Dados.t("transicao_dia", {"dia": Jogo.dia}), 92, VERMELHO)
	dia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dia)
	var sub := Tema.rotulo(Dados.t("transicao_sub_%d" % (Jogo.dia % 4)), 24, Tema.fraco(0.8))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	_noticias(v)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 8)
	v.add_child(_lista)
	_bt = Tema.botao(Dados.t("transicao_comecar"), _sair, Vector2(360, 72))
	_bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bt.modulate.a = 0.0
	v.add_child(_bt)
	_folha.pivot_offset = Vector2(260, 200)
	_folha.scale = Vector2(0.3, 0.3)
	_folha.rotation = -0.12
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_folha, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_folha, "rotation", 0.02, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(_folha, "rotation", 0.0, 0.2)
	_folha.resized.connect(func(): _folha.pivot_offset = _folha.size / 2.0)
	Visuais.tocar("transicao_dia" if Visuais.existe("sfx", "transicao_dia") else "comemoracao")
	var seq := create_tween()
	seq.tween_interval(0.55)
	var mostradas := novidades.slice(0, MAX_NOVIDADES)
	for n in mostradas:
		seq.tween_callback(_selo.bind(str(n)))
		seq.tween_interval(0.35)
	if novidades.size() > MAX_NOVIDADES:
		seq.tween_callback(_selo.bind(Dados.t("transicao_mais", {"n": novidades.size() - MAX_NOVIDADES})))
	seq.tween_callback(func():
		_pode_sair = true
		create_tween().tween_property(_bt, "modulate:a", 1.0, 0.25))


## O que a rede e o banco fizeram enquanto o jogador dormia (Imperio.fatos): até 5 linhas; o resto está em Minha Rede.
func _noticias(v: VBoxContainer) -> void:
	var fatos := Imperio.fatos().duplicate()
	if fatos.is_empty():
		return
	var ruins := fatos.filter(func(f): return str(f.get("tom", "")) == "ruim")
	var outros := fatos.filter(func(f): return str(f.get("tom", "")) != "ruim")
	var c := AppKit.cartao(v, Color("#FFF8EC"), 12)
	c.get_parent().name = "Noticias"
	c.custom_minimum_size.x = 560
	c.add_child(AppKit.rot(Dados.t("imperio_fatos_titulo"), 20, AppRede.COR))
	for f in (outros.slice(0, 3) + ruins).slice(0, 5):
		c.add_child(AppKit.paragrafo("• " + Dados.t(str(f["chave"]), f.get("args", {})), 17, {"ruim": AppKit.VERMELHO, "bom": AppKit.VERDE}.get(str(f.get("tom", "")), Tema.TEXTO)))


## Selinho de novidade: faixa verde com estrela, entra pulando.
func _selo(texto: String) -> void:
	var p := PanelContainer.new()
	var c := StyleBoxFlat.new()
	c.bg_color = Color("#4C956C")
	c.set_corner_radius_all(18)
	c.content_margin_left = 18
	c.content_margin_right = 18
	c.content_margin_top = 6
	c.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", c)
	var h := VBoxContainer.new()
	p.add_child(h)
	var t1 := Tema.rotulo("★ " + Dados.t("transicao_novo"), 16, Color("#FFE9A8"))
	h.add_child(t1)
	h.add_child(Tema.rotulo(texto, 22, Tema.TEXTO_CLARO))
	_lista.add_child(p)
	p.pivot_offset = Vector2(150, 30)
	p.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Visuais.tocar("pop_ui", -2.0)


func _gui_input(event: InputEvent) -> void:
	if _pode_sair and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		_sair()


func _unhandled_input(event: InputEvent) -> void:
	if _pode_sair and (event.is_action_pressed("interagir") or event.is_action_pressed("ui_accept")):
		_sair()


func _sair() -> void:
	if _saindo:
		return
	_saindo = true
	var alto := get_viewport_rect().size.y
	var tw := create_tween()
	tw.tween_property(_folha, "scale", Vector2(0.2, 0.2), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_folha, "modulate:a", 0.0, 0.2)
	tw.tween_property(_toldo, "position:y", -alto - 60.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_bloquear(false)
		if loja != null and loja.has_method("tem_tela_aberta") and not loja.tem_tela_aberta():
			loja.jogador.bloqueado = false
		if depois.is_valid():
			depois.call()
		queue_free())


## Toldo listrado vermelho e creme com a borda de baixo em ondinhas (desenhado; ou a arte da Marin).
class _Toldo:
	extends Control
	var tex: Texture2D = load(TransicaoDia.PASTA % "toldo") if ResourceLoader.exists(TransicaoDia.PASTA % "toldo") else null  # referência forte (senão a textura some e desenha branco)

	func _draw() -> void:
		var tam := size
		if tex != null:
			# toldo da Marin (1024 × 288, listras de 68 px, a vermelha começa em x 71) na borda de baixo,
			# um pouco mais largo que a tela pra esconder as pontas arredondadas; em cima, as mesmas listras
			var esc := tam.x * 1.08 / 1000.0
			var x0 := -tam.x * 0.04 - 12.0 * esc
			var y0 := tam.y - 284.0 * esc
			var fundo := y0 + 200.0 * esc  # as listras de cima vão até atrás da parte opaca do toldo
			var listra := 68.0 * esc
			var x: float = x0 + 71.0 * esc - 136.0 * esc * ceil((71.0 * esc + x0) / (136.0 * esc))
			while x < tam.x:
				draw_rect(Rect2(x, 0, listra + 1.0, fundo), Color("#EC8B6C"))
				draw_rect(Rect2(x + listra, 0, listra + 1.0, fundo), Color("#FFEDD5"))
				x += listra * 2.0
			draw_texture_rect(tex, Rect2(x0, y0, 1024.0 * esc, 288.0 * esc), false)
			return
		var n := int(ceil(tam.x / TransicaoDia.LISTRA)) + 1
		var onda := 34.0
		for i in n:
			var x := i * TransicaoDia.LISTRA
			var cor := TransicaoDia.VERMELHO if i % 2 == 0 else TransicaoDia.CREME
			draw_rect(Rect2(x, 0, TransicaoDia.LISTRA, tam.y - onda), cor)
			draw_circle(Vector2(x + TransicaoDia.LISTRA / 2.0, tam.y - onda), TransicaoDia.LISTRA / 2.0, cor)
		# sombrinha macia embaixo das ondas e o friso de madeira em cima
		draw_rect(Rect2(0, 0, tam.x, 22), Color("#B9794A"))
		draw_rect(Rect2(0, 22, tam.x, 6), Color(0, 0, 0, 0.12))


class _Argolas:
	extends Control

	func _draw() -> void:
		for i in 6:
			var x := size.x * (i + 0.5) / 6.0
			draw_circle(Vector2(x, 10), 9.0, Color("#B9794A"))
			draw_circle(Vector2(x, 10), 4.0, Color("#FFF4E0"))


## Solzinho nascendo atrás de um morrinho (sobe devagar enquanto a folha está na tela).
class _Sol:
	extends Control
	var t := 0.0
	var tex: Texture2D = load(TransicaoDia.PASTA % "sol") if ResourceLoader.exists(TransicaoDia.PASTA % "sol") else null

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var sobe := clampf(t / 1.2, 0.0, 1.0)
		var c := Vector2(size.x / 2.0, size.y - 6.0 - 46.0 * (1.0 - pow(1.0 - sobe, 3.0)))
		if tex != null:
			draw_texture_rect(tex, Rect2(c - Vector2(42, 42), Vector2(84, 84)), false)
		else:
			for k in 10:
				var a := TAU * k / 10.0 + t * 0.6
				draw_line(c + Vector2(cos(a), sin(a)) * 40.0, c + Vector2(cos(a), sin(a)) * 52.0, Color("#FFC94A"), 6.0, true)
			draw_circle(c, 32.0, Color("#FFC94A"))
			draw_circle(c + Vector2(-10, -4), 4.0, Color("#6B4A2B"))
			draw_circle(c + Vector2(10, -4), 4.0, Color("#6B4A2B"))
			draw_arc(c + Vector2(0, 4), 10.0, 0.3, PI - 0.3, 12, Color("#6B4A2B"), 3.0, true)
		# morrinho na frente (tapa a parte de baixo do sol)
		draw_rect(Rect2(0, size.y - 10, size.x, 10), Color("#9CC97A"))
		draw_circle(Vector2(size.x * 0.3, size.y + 30), 60.0, Color("#9CC97A"))
		draw_circle(Vector2(size.x * 0.72, size.y + 40), 70.0, Color("#8BBE6A"))
