class_name Vinheta
extends Control
## Vinheta: placa de madeira que desce pendurada em duas cordas, balança, solta confete e sobe de volta.
## Não trava o jogo (ignora o mouse). Arte de fontes_blender/estudio/transicoes.py:
##   assets/ui/vinhetas/faixa.png  → a placa (1200 × 300)
##   assets/ui/vinhetas/{id}.png   → o desenho ao lado do título; sem ele, um ícone da interface

signal terminou

const PASTA := "res://assets/ui/vinhetas/%s.png"
const ICONE_PADRAO := {"abrir": "relogio", "fechar": "relogio", "ultima": "relogio", "fim": "estrela_xp", "nivel": "estrela_xp", "meta": "estrela_xp",
	"primeiro": "dinheiro"}
const CORES_CONFETE := [Color("#FFB3A7"), Color("#FFE08A"), Color("#A8E6CF"), Color("#B5D8FF"), Color("#E2C2FF")]
const TAMANHO := Vector2(960, 240)
const MIOLO := Rect2(72, 74, 816, 114)  # a parte clara, onde vai o texto
const CORDAS := [0.1417, 0.8583]  # onde as cordas da arte chegam no alto (fração da largura)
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
	var alto := -(_lugar.position.y / _lugar.scale.y + TAMANHO.y + 20.0)
	_faixa.position.y = alto
	_faixa.rotation = -0.05
	_faixa.modulate.a = 1.0
	# desce quicando e balança nas cordas até parar
	var tw := create_tween()
	tw.tween_property(_faixa, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_faixa, "rotation", 0.032, 0.42).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_soltar_confete)
	for g: float in [-0.018, 0.009, 0.0]:
		tw.tween_property(_faixa, "rotation", g, 0.24).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(TEMPO_NA_TELA - 0.72)
	# puxada de volta pra cima
	tw.tween_property(_faixa, "position:y", alto, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.25)  # o confete termina de cair
	tw.tween_callback(_acabar)


func _posicionar() -> void:
	if _faixa == null:
		return
	_faixa.size = tamanho()
	_faixa.pivot_offset = Vector2(tamanho().x / 2.0, -260.0)  # gira lá de cima, como quem está pendurado
	# no meio da tela; se o quadro do dia ou um cartão está na esquerda, cabe no que sobrou em vez de passar por cima
	var de: float = get_parent().esquerda_livre(size.y * 0.28 + tamanho().y / 2.0) if get_parent() is Hud else 0.0
	var f := minf((size.x - de - 12.0) / tamanho().x, 1.0)
	_lugar.scale = Vector2.ONE * f
	_lugar.position = Vector2(maxf((size.x - tamanho().x * f) / 2.0, de), size.y * 0.28 - tamanho().y * f / 2.0)


func tamanho() -> Vector2:
	return TAMANHO


func _montar_faixa() -> Control:
	var faixa := Control.new()
	faixa.name = "Faixa"
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x: float in CORDAS:
		var corda := ColorRect.new()
		corda.color = Color("#B98E5C")
		corda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		corda.size = Vector2(8, 900)
		corda.position = Vector2(TAMANHO.x * x - 4.0, -896)
		faixa.add_child(corda)
	var arte := TextureRect.new()
	arte.texture = load(PASTA % "faixa")
	arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	faixa.add_child(arte)
	var linha := HBoxContainer.new()
	linha.position = MIOLO.position
	linha.size = MIOLO.size
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 22)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.add_child(linha)
	var icone := TextureRect.new()
	icone.name = "Icone"
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(150, 114)
	icone.texture = load(PASTA % id) if ResourceLoader.exists(PASTA % id) else Visuais.icone(ICONE_PADRAO.get(id, "estrela_xp"))
	linha.add_child(icone)
	if icone.texture != null and not Acesso.calma:  # o ícone dá um pulinho contínuo
		icone.pivot_offset = Vector2(75, 57)
		var pulo := icone.create_tween().set_loops()
		pulo.tween_property(icone, "rotation", 0.06, 0.45).set_trans(Tween.TRANS_SINE)
		pulo.tween_property(icone, "rotation", -0.06, 0.45).set_trans(Tween.TRANS_SINE)
	icone.visible = icone.texture != null
	var textos := VBoxContainer.new()
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", -10)
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(textos)
	var t := Tema.titulo(texto_titulo, 56, cor_titulo)
	t.name = "Titulo"
	t.add_theme_color_override("font_outline_color", Color("#FFF7EA"))
	t.add_theme_constant_override("outline_size", 14)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	textos.add_child(t)
	if texto_sub != "":
		var s := Tema.rotulo(texto_sub, 26, Tema.TEXTO)
		s.name = "Sub"
		s.add_theme_font_override("font", Tema.fonte(true))
		s.autowrap_mode = TextServer.AUTOWRAP_OFF
		textos.add_child(s)
	return faixa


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
