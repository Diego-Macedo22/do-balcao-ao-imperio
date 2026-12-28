class_name Vinheta
extends Control
## Vinheta: faixa que entra no meio da tela com pop elástico e confete pastel, fica um pouquinho e
## sai encolhendo. Não trava o jogo (ignora o mouse). Arte opcional da Marin, sem mudar código:
##   assets/ui/vinhetas/faixa.svg  → fundo da faixa (esticado); sem ele, a faixa é desenhada aqui
##   assets/ui/vinhetas/{id}.svg   → ilustração ao lado do título; sem ela, um ícone da interface

signal terminou

const PASTA := "res://assets/ui/vinhetas/%s.svg"
const ICONE_PADRAO := {"abrir": "relogio", "fechar": "relogio", "ultima": "relogio", "fim": "estrela_xp", "nivel": "estrela_xp", "meta": "estrela_xp",
	"primeiro": "dinheiro"}
const CORES_CONFETE := [Color("#FFB3A7"), Color("#FFE08A"), Color("#A8E6CF"), Color("#B5D8FF"), Color("#E2C2FF")]
const TAMANHO := Vector2(780, 180)
const TAMANHO_ARTE := Vector2(960, 176)
const TEMPO_NA_TELA := 1.8

var id := ""
var texto_titulo := ""
var texto_sub := ""
var cor_titulo := Tema.LANCHONETE_VERMELHO
var _faixa: Control
var _lugar: Control  # leva e encolhe a faixa; a animação mexe só nela
var _confete: Array = []  # [{pos, vel, giro, vel_giro, cor, tam}]


## Cria e mostra (o dono — o HUD — enfileira pra não sobrepor duas).
static func criar(p_id: String, titulo: String, sub: String = "", cor: Color = Tema.LANCHONETE_VERMELHO) -> Vinheta:
	var v := Vinheta.new()
	v.id = p_id
	v.texto_titulo = titulo
	v.texto_sub = sub
	v.cor_titulo = cor
	return v


func _ready() -> void:
	name = "Vinheta_" + id
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faixa = _montar_faixa()
	_lugar = Control.new()
	_lugar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lugar)
	_lugar.add_child(_faixa)
	_posicionar()
	resized.connect(_posicionar)
	# entra: cresce passando do ponto, balança e assenta
	_faixa.modulate.a = 0.0
	if Acesso.calma:  # só aparece e some
		var c := create_tween()
		c.tween_property(_faixa, "modulate:a", 1.0, 0.25)
		c.tween_interval(TEMPO_NA_TELA + 0.4)
		c.tween_property(_faixa, "modulate:a", 0.0, 0.25)
		c.tween_callback(_acabar)
		return
	_faixa.scale = Vector2(0.3, 0.3)
	_faixa.rotation = -0.12
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_faixa, "modulate:a", 1.0, 0.12)
	tw.tween_property(_faixa, "scale", Vector2(1.08, 1.08), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_faixa, "rotation", 0.03, 0.28).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(_faixa, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(_faixa, "rotation", 0.0, 0.12)
	tw.chain().tween_callback(_soltar_confete)
	tw.chain().tween_interval(TEMPO_NA_TELA)
	# sai: achata na vertical e some
	tw.chain().tween_property(_faixa, "scale", Vector2(1.12, 0.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_faixa, "modulate:a", 0.0, 0.22)
	tw.chain().tween_interval(0.25)  # o confete termina de cair
	tw.chain().tween_callback(_acabar)


func _posicionar() -> void:
	if _faixa == null:
		return
	_faixa.size = tamanho()
	_faixa.pivot_offset = tamanho() / 2.0
	# no meio da tela; se o quadro do dia ou um cartão está na esquerda, cabe no que sobrou em vez de passar por cima
	var de: float = get_parent().esquerda_livre(size.y * 0.28 + tamanho().y / 2.0) if get_parent() is Hud else 0.0
	var f := minf((size.x - de - 12.0) / tamanho().x, 1.0)
	_lugar.scale = Vector2.ONE * f
	_lugar.position = Vector2(maxf((size.x - tamanho().x * f) / 2.0, de), size.y * 0.28 - tamanho().y * f / 2.0)


## A faixa da Marin é 1200×220: mantém a proporção dela; a desenhada aqui é mais alta.
func tamanho() -> Vector2:
	return TAMANHO_ARTE if ResourceLoader.exists(PASTA % "faixa") else TAMANHO


func _montar_faixa() -> Control:
	var faixa := Control.new()
	faixa.name = "Faixa"
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(PASTA % "faixa"):
		var arte := TextureRect.new()
		arte.texture = load(PASTA % "faixa")
		arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arte.stretch_mode = TextureRect.STRETCH_SCALE
		arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		faixa.add_child(arte)
	else:
		faixa.draw.connect(_desenhar_faixa.bind(faixa))
	var linha := HBoxContainer.new()
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 22)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.add_child(linha)
	var icone := TextureRect.new()
	icone.name = "Icone"
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(118, 118)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icone.texture = load(PASTA % id) if ResourceLoader.exists(PASTA % id) else Visuais.icone(ICONE_PADRAO.get(id, "estrela_xp"))
	linha.add_child(icone)
	if icone.texture != null and not Acesso.calma:  # o ícone dá um pulinho contínuo
		icone.pivot_offset = Vector2(59, 59)
		var pulo := icone.create_tween().set_loops()
		pulo.tween_property(icone, "rotation", 0.12, 0.35).set_trans(Tween.TRANS_SINE)
		pulo.tween_property(icone, "rotation", -0.12, 0.35).set_trans(Tween.TRANS_SINE)
	icone.visible = icone.texture != null
	var textos := VBoxContainer.new()
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", -6)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	var t := Tema.titulo(texto_titulo, 62, cor_titulo)
	t.name = "Titulo"
	t.add_theme_color_override("font_outline_color", Color("#FFF7EA"))
	t.add_theme_constant_override("outline_size", 14)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	textos.add_child(t)
	if texto_sub != "":
		var s := Tema.rotulo(texto_sub, 28, Tema.TEXTO)
		s.name = "Sub"
		s.add_theme_font_override("font", Tema.fonte(true))
		s.autowrap_mode = TextServer.AUTOWRAP_OFF
		textos.add_child(s)
	return faixa


## Faixa de fita: corpo creme arredondado, borda marrom macia, pontas dobradas em tom de tomate.
func _desenhar_faixa(faixa: Control) -> void:
	var w := TAMANHO.x
	var h := TAMANHO.y
	var ponta := Color("#E8836F")
	var ponta_escura := ponta.darkened(0.25)
	for lado: float in [-1.0, 1.0]:
		var x0 := w / 2.0 + lado * (w / 2.0 - 40.0)
		var x1 := w / 2.0 + lado * (w / 2.0 + 46.0)
		var y0 := h * 0.32
		var y1 := h * 0.98
		faixa.draw_colored_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1 - lado * 26.0, (y0 + y1) / 2.0),
			Vector2(x1, y1), Vector2(x0, y1)]), ponta)
		faixa.draw_colored_polygon(PackedVector2Array([Vector2(x0, y1), Vector2(x0 + lado * 22.0, y1 - 22.0),
			Vector2(x0 + lado * 22.0, y1)]), ponta_escura)
	var corpo := StyleBoxFlat.new()
	corpo.bg_color = Color("#FFF1D6")
	corpo.set_corner_radius_all(34)
	corpo.border_color = Color("#B07A55")
	corpo.set_border_width_all(5)
	corpo.shadow_color = Color(0.2, 0.1, 0.05, 0.3)
	corpo.shadow_size = 14
	corpo.shadow_offset = Vector2(0, 8)
	corpo.anti_aliasing = true
	faixa.draw_style_box(corpo, Rect2(Vector2(22, 0), Vector2(w - 44, h - 22)))
	# bolinhas discretas no corpo (textura, nada liso)
	for i in 18:
		var p := Vector2(60 + fmod(i * 97.0, w - 120.0), 26 + fmod(i * 53.0, h - 80.0))
		faixa.draw_circle(p, 4.0, Color("#F6DDB8"))


func _soltar_confete() -> void:
	var centro := _lugar.position + tamanho() * _lugar.scale / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id + texto_titulo)
	for i in 46:
		var ang := rng.randf_range(-PI * 0.95, -PI * 0.05)
		_confete.append({"pos": centro + Vector2(rng.randf_range(-tamanho().x * 0.4, tamanho().x * 0.4) * _lugar.scale.x, 0),
			"vel": Vector2(cos(ang), sin(ang)) * rng.randf_range(260, 620), "giro": rng.randf() * TAU,
			"vel_giro": rng.randf_range(-9, 9), "cor": CORES_CONFETE[i % CORES_CONFETE.size()],
			"tam": Vector2(rng.randf_range(8, 14), rng.randf_range(5, 9))})


func _process(delta: float) -> void:
	if _confete.is_empty():
		return
	for c in _confete:
		c["vel"] += Vector2(0, 900) * delta
		c["vel"] *= 0.985
		c["pos"] += c["vel"] * delta
		c["giro"] += c["vel_giro"] * delta
	queue_redraw()


func _draw() -> void:
	for c in _confete:
		draw_set_transform(c["pos"], c["giro"], Vector2.ONE)
		var t: Vector2 = c["tam"]
		draw_rect(Rect2(-t / 2.0, t), c["cor"])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _acabar() -> void:
	terminou.emit()
	queue_free()
