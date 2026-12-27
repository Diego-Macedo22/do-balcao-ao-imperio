class_name DemoPasso
extends Control
## A animação do cartão do professor: mostra o gesto do passo com os desenhos do jogo e, do lado, o controle certo (tecla ou
## botão da tela) sendo apertado na hora em que a coisa acontece. Com menos movimento (Acesso.calma) fica o desenho parado.
##
## gestos: andar, ir, usar, levar (de -> para), esperar (enche com a comida de verdade), virar, varrer.

const TAM := Vector2(352, 80)
const VOLTA := 2.2  # s

var gesto := ""
var de: Texture2D
var para: Texture2D
var frac := 0.0
var toque := false
var _t := 0.0


func _init() -> void:
	custom_minimum_size = TAM
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "DemoPasso"


func mostrar(p_gesto: String, p_de: Texture2D = null, p_para: Texture2D = null) -> void:
	gesto = p_gesto
	de = p_de
	para = p_para
	toque = Jogo.usar_toque()
	visible = gesto != ""
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("#FFE3B3")
	fundo.set_corner_radius_all(16)
	draw_style_box(fundo, Rect2(Vector2.ZERO, size))
	var k := 0.5 if Acesso.calma else fmod(_t, VOLTA) / VOLTA
	var meio := size.y / 2.0
	var aperta := k > 0.42 and k < 0.6
	match gesto:
		"andar":
			_controle_andar(Vector2(size.x / 2.0 - 62.0, meio), k)
			_controle_olhar(Vector2(size.x / 2.0 + 78.0, meio), k)
			return
		"ir":
			var x := lerpf(46.0, size.x - 96.0, smoothstep(0.05, 0.75, k))
			for i in 9:
				draw_circle(Vector2(46.0 + i * (size.x - 142.0) / 8.0, meio + 26.0), 3.5, Color(0.36, 0.23, 0.14, 0.35))
			_icone(para, Vector2(size.x - 50.0, meio), 62.0 * (1.0 + (0.12 if k > 0.75 and k < 0.9 else 0.0)))
			_pegadas(Vector2(x, meio + 14.0), k)
			return
		"esperar":
			_icone(de if frac < 0.97 else para, Vector2(62, meio), 58.0)
			draw_arc(Vector2(62, meio), 37.0, 0, TAU, 40, Color(0.36, 0.23, 0.14, 0.18), 8.0, true)
			draw_arc(Vector2(62, meio), 37.0, -PI / 2.0, -PI / 2.0 + TAU * maxf(frac, 0.01), 40, Tema.DESTAQUE, 8.0, true)
			_seta(Vector2(128, meio), Vector2(200, meio))
			_icone(para, Vector2(248, meio), 58.0)
			_certo(Vector2(280, meio + 20.0))
			return
		"usar":
			_icone(de, Vector2(112, meio), 64.0 * (0.9 if aperta else 1.0))
			if aperta:
				draw_arc(Vector2(112, meio), 40.0, 0, TAU, 40, Color("#FFD23F"), 5.0, true)
		"levar":
			_icone(para, Vector2(190, meio), 60.0)
			_seta(Vector2(84, meio), Vector2(146, meio))
			var anda := smoothstep(0.1, 0.42, k)
			_icone(de, Vector2(lerpf(46.0, 190.0, anda), meio - 16.0 * sin(anda * PI)), 52.0 * (1.0 - 0.3 * smoothstep(0.55, 0.65, k)), 1.0 - smoothstep(0.66, 0.74, k))
		"virar":
			var v := smoothstep(0.42, 0.75, k)
			draw_line(Vector2(66, meio + 30.0), Vector2(158, meio + 30.0), Color("#5A4636"), 6.0, true)
			var y := meio + 4.0 - 26.0 * sin(v * PI)
			draw_set_transform(Vector2(112, y), 0.0, Vector2(1.0, cos(v * TAU)))
			if de != null:
				draw_texture_rect(de, Rect2(-28, -28, 56, 56), false)
			draw_set_transform(Vector2.ZERO)
		"varrer":
			var lado := sin(k * TAU * 2.0) * 26.0
			for i in 5:
				draw_circle(Vector2(84.0 + i * 15.0, meio + 26.0 - (i % 2) * 5.0), 4.0 * (1.0 - k), Color("#7A5A40"))
			draw_set_transform(Vector2(112 + lado, meio), lado * 0.012)
			if de != null:
				draw_texture_rect(de, Rect2(-32, -32, 64, 64), false)
			draw_set_transform(Vector2.ZERO)
	_controle(Vector2(size.x - 56.0, meio), aperta)


func _icone(t: Texture2D, centro: Vector2, lado: float, alfa := 1.0) -> void:
	if t != null and alfa > 0.01:
		draw_texture_rect(t, Rect2(centro - Vector2.ONE * lado / 2.0, Vector2.ONE * lado), false, Color(1, 1, 1, alfa))


## O botão de fazer: a tecla E ou o botão grande do canto da tela.
func _controle(c: Vector2, aperta: bool) -> void:
	if toque:
		var r := 27.0 if aperta else 31.0
		draw_circle(c, r + 5.0, Color(1, 1, 1, 0.8), true, -1.0, true)
		draw_circle(c, r, Tema.DESTAQUE, true, -1.0, true)
		_icone(Visuais.icone("mao_gesto"), c + Vector2(10, 14 if aperta else 20), 46.0)
	else:
		_tecla("E", c, aperta, 26.0)


func _tecla(letra: String, c: Vector2, aperta: bool, meia := 17.0) -> void:
	var desce := 3.0 if aperta else 0.0
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(9)
	sb.bg_color = Color("#C9B79C")
	draw_style_box(sb, Rect2(c + Vector2(-meia, -meia + 5.0), Vector2.ONE * meia * 2.0))
	sb = sb.duplicate()
	sb.bg_color = Tema.DESTAQUE if aperta else Color.WHITE
	draw_style_box(sb, Rect2(c + Vector2(-meia, -meia + desce), Vector2.ONE * meia * 2.0))
	var f := Tema.fonte(true)
	var tam := int(meia * 1.15)
	var larg := f.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, c + Vector2(-larg / 2.0, desce + tam * 0.36), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE if aperta else Tema.TEXTO)


func _controle_andar(c: Vector2, k: float) -> void:
	if toque:
		draw_circle(c, 34.0, Color(0.36, 0.23, 0.14, 0.16), true, -1.0, true)
		var a := k * TAU
		var p := c + Vector2(cos(a), sin(a)) * 16.0
		draw_circle(p, 16.0, Tema.DESTAQUE, true, -1.0, true)
		_icone(Visuais.icone("mao_gesto"), p + Vector2(8, 16), 40.0)
		return
	var qual := int(k * 4.0) % 4
	_tecla("W", c + Vector2(0, -19), qual == 0)
	_tecla("A", c + Vector2(-38, 19), qual == 1)
	_tecla("S", c + Vector2(0, 19), qual == 2)
	_tecla("D", c + Vector2(38, 19), qual == 3)


func _controle_olhar(c: Vector2, k: float) -> void:
	var dx := sin(k * TAU) * 34.0
	_icone(Visuais.icone("camera_primeira"), c + Vector2(0, -14), 46.0)
	draw_line(c + Vector2(-44, 26), c + Vector2(44, 26), Color(0.36, 0.23, 0.14, 0.25), 5.0, true)
	if toque:
		_icone(Visuais.icone("mao_gesto"), c + Vector2(dx, 26), 34.0)
	else:
		draw_circle(c + Vector2(dx, 26), 9.0, Tema.DESTAQUE, true, -1.0, true)


func _seta(a: Vector2, b: Vector2) -> void:
	var cor := Color(0.36, 0.23, 0.14, 0.45)
	draw_line(a, b, cor, 5.0, true)
	draw_colored_polygon(PackedVector2Array([b + Vector2(13, 0), b + Vector2(-3, -10), b + Vector2(-3, 10)]), cor)


func _certo(c: Vector2) -> void:
	draw_circle(c, 13.0, Tema.SUCESSO.darkened(0.2), true, -1.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 5), c + Vector2(6.5, -5)]), Color.WHITE, 3.5, true)


func _pegadas(c: Vector2, k: float) -> void:
	for i in 2:
		var alto := 5.0 * maxf(0.0, sin(k * 26.0 + i * PI)) if not Acesso.calma else 0.0
		draw_circle(c + Vector2(i * 15.0, -alto), 7.0, Color("#5A4636"), true, -1.0, true)
