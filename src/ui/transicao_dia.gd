class_name TransicaoDia
extends Control
## Passagem de um dia pro outro (pedido do Diego, 18/12; referência: Papa Louie, sem copiar).
## 1. O toldo listrado da lanchonete desce de cima com um quique e fecha a tela (som da porta enrolando).
## 2. Por trás, o dia vira (callback `meio`).
## 3. Um calendário de argolas pula no meio: a lanchonete de manhã com você na calçada e o "Dia N", com uma musiquinha;
##    ao lado, as notícias da rede e as novidades do nível, que entram uma por uma em selinhos.
## 4. Toque (ou "Começar o dia") e o toldo sobe, devolvendo o jogo.
## Arte de fontes_blender/estudio/transicoes.py em assets/ui/transicao/ (toldo, argolas, manha); som sfx/transicao_dia.

const PASTA := "res://assets/ui/transicao/%s.png"
const LARGURA := 540.0  # do calendário
const VERMELHO := Color("#D9534F")
const CREME := Color("#FFF4E0")
const MAX_NOVIDADES := 4

var loja: Node
var meio: Callable
var depois: Callable
var nivel_antes := -1
var novidades: Array = []
var _toldo: Control
var _folha: HBoxContainer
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
	_toldo.position.y = -alto * 1.1 - 60.0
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


## Nomes do que os níveis (de, ate] liberaram: o do ramo, os sistemas, ingredientes, melhorias e móveis.
static func liberados_entre(de: int, ate: int) -> Array:
	var r: Array = []
	for n in range(de + 1, ate + 1):
		r.append_array(AppRede.novidades_do_nivel(n))
	return r


func _mostrar_folha() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	_folha = HBoxContainer.new()
	_folha.alignment = BoxContainer.ALIGNMENT_CENTER
	_folha.add_theme_constant_override("separation", 26)
	_folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(_folha)
	# o calendário: argolas em cima, folhas empilhadas atrás
	var calendario := VBoxContainer.new()
	calendario.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	calendario.add_theme_constant_override("separation", -22)
	calendario.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folha.add_child(calendario)
	var argolas := TextureRect.new()
	argolas.texture = load(PASTA % "argolas")
	argolas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	argolas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	argolas.custom_minimum_size = Vector2(LARGURA + 24.0, (LARGURA + 24.0) * 170.0 / 1200.0)
	argolas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	argolas.z_index = 1
	calendario.add_child(argolas)
	var pagina := PanelContainer.new()
	pagina.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pagina.custom_minimum_size.x = LARGURA
	pagina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagina.add_theme_stylebox_override("panel", _papel(CREME, 24))
	pagina.draw.connect(func():  # as folhas dos outros dias, embaixo desta
		for k: int in [2, 1]:
			pagina.draw_style_box(_papel(Color("#EAD3AE") if k == 2 else Color("#F6E4C6"), 24, k == 2), Rect2(Vector2(k * 5.0, k * 9.0), pagina.size - Vector2(k * 10.0, 0)))
		pagina.draw_style_box(_papel(CREME, 24, false), Rect2(Vector2.ZERO, pagina.size)))
	calendario.add_child(pagina)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pagina.add_child(v)
	v.add_child(CenaLoja.criar(false, LARGURA - 36.0, "acenar"))
	var dia := Tema.titulo(Dados.t("transicao_dia", {"dia": Jogo.dia}), 84, VERMELHO)
	dia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dia.add_theme_constant_override("line_spacing", 0)
	v.add_child(dia)
	var sub := Tema.rotulo(Dados.t("transicao_sub_%d" % (Jogo.dia % 4)), 24, Tema.fraco(0.8))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(HSeparator.new())
	_bt = Tema.botao(Dados.t("transicao_comecar"), _sair, Vector2(340, 68))
	Tema.pintar_botao(_bt, VERMELHO)
	_bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bt.modulate.a = 0.0
	v.add_child(_bt)
	# ao lado: o que aconteceu na rede e o que o nível liberou (só se tiver)
	var lado := VBoxContainer.new()
	lado.alignment = BoxContainer.ALIGNMENT_CENTER
	lado.add_theme_constant_override("separation", 12)
	lado.custom_minimum_size.x = 420
	lado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folha.add_child(lado)
	_noticias(lado)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 8)
	lado.add_child(_lista)
	lado.visible = lado.get_child_count() > 1 or not novidades.is_empty()
	_folha.pivot_offset = _folha.get_combined_minimum_size() / 2.0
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


static func _papel(cor: Color, raio: int, sombra := true) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = cor
	c.set_corner_radius_all(raio)
	c.border_color = Color("#D9B98C")
	c.set_border_width_all(3)
	if sombra:
		c.shadow_color = Color(0.25, 0.08, 0.03, 0.4)
		c.shadow_size = 16
		c.shadow_offset = Vector2(0, 10)
	c.set_content_margin_all(18)
	c.content_margin_top = 34
	return c


## O que a rede e o banco fizeram enquanto o jogador dormia (Imperio.fatos): até 5 linhas; o resto está em Minha Rede.
func _noticias(v: VBoxContainer) -> void:
	var fatos := Imperio.fatos().duplicate()
	if fatos.is_empty():
		return
	var ruins := fatos.filter(func(f): return str(f.get("tom", "")) == "ruim")
	var outros := fatos.filter(func(f): return str(f.get("tom", "")) != "ruim")
	var c := AppKit.cartao(v, Color("#FFF8EC"), 12)
	c.get_parent().name = "Noticias"
	c.custom_minimum_size.x = 420
	c.add_child(AppKit.rot(Dados.t("imperio_fatos_titulo"), 20, AppRede.COR))
	for f in (outros.slice(0, 3) + ruins).slice(0, 5):
		c.add_child(AppKit.paragrafo("• " + Dados.t(str(f["chave"]), f.get("args", {})), 17, {"ruim": AppKit.VERMELHO, "bom": AppKit.VERDE}.get(str(f.get("tom", "")), Tema.TEXTO)))


## Selinho de novidade: cartão creme de borda verde com estrela, entra pulando.
func _selo(texto: String) -> void:
	var p := PanelContainer.new()
	var c := Tema.cartao(12)
	c.bg_color = CREME
	c.border_color = Color("#4C956C")
	p.add_theme_stylebox_override("panel", c)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var est := PainelReceita.imagem("estrela", 46)
	est.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(est)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Tema.rotulo(Dados.t("transicao_novo"), 16, Color("#3B7A57")))
	v.add_child(Tema.rotulo(texto, 23))
	_lista.add_child(p)
	p.pivot_offset = Vector2(210, 36)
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
	tw.tween_property(_toldo, "position:y", -alto * 1.1 - 60.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_bloquear(false)
		if loja != null and loja.has_method("tem_tela_aberta") and not loja.tem_tela_aberta():
			loja.jogador.bloqueado = false
		if depois.is_valid():
			depois.call()
		queue_free())


## O toldo da lanchonete, do tamanho da tela (a ondinha de baixo passa um pouco da borda quando está fechado).
class _Toldo:
	extends Control
	var tex: Texture2D = load(TransicaoDia.PASTA % "toldo")  # referência forte (senão a textura some e desenha branco)

	func _draw() -> void:
		var arte := tex.get_size()
		var util := arte.y * 0.926  # até o vão entre as ondas: daqui pra cima é tudo lona
		var esc := maxf(size.x / arte.x, size.y / util)
		var t := arte * esc
		draw_texture_rect(tex, Rect2(Vector2((size.x - t.x) / 2.0, size.y - util * esc), t), false)
