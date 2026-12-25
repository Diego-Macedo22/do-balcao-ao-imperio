class_name MaoGuia
extends Control
## A mão que demonstra um gesto na tela: um ponto = toque; dois = segura, arrasta (deixando rastro) e solta. Quando o alvo é
## um botão, um contorno pulsa em volta dele. É a irmã da MaoFantasma dos minijogos, sem depender de um palco.

const TOQUE := 1.5  # s de cada volta
const ARRASTE := 2.6

var progresso := 0.0  # do arraste, 0 a 1 (quem demonstra desenha junto)
var _t := 0.0
var _de := Vector2.ZERO
var _para := Vector2.ZERO
var _preso := false
var _arrasta := false
var _mao: TextureRect
var _anel: Panel
var _alfa := 0.0
var _quer := false


func _ready() -> void:
	name = "MaoGuia"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	_anel = Panel.new()
	_anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color("#FF7A3D")
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(20)
	sb.set_expand_margin_all(6)
	_anel.add_theme_stylebox_override("panel", sb)
	add_child(_anel)
	_mao = TextureRect.new()
	_mao.texture = Visuais.icone("mao_gesto")
	_mao.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mao.size = Vector2.ONE * MaoFantasma.TAM
	_mao.pivot_offset = _mao.size * MaoFantasma.DEDO
	_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mao)
	modulate.a = 0.0


func esconder() -> void:
	_quer = false
	progresso = 0.0
	_t = -0.25


func mostrar(pontos: Array, botao: Control, _dois: bool, delta: float) -> void:
	_quer = true
	_t += delta
	_arrasta = pontos.size() > 1
	_de = pontos[0]
	_para = pontos[-1]
	var volta := ARRASTE if _arrasta else TOQUE
	var k := fmod(maxf(_t, 0.0), volta) / volta
	if _arrasta:  # chega, aperta, arrasta, solta
		_preso = k > 0.14 and k < 0.84
		progresso = smoothstep(0.0, 1.0, clampf((k - 0.18) / 0.56, 0.0, 1.0)) if k < 0.92 else 0.0
	else:
		_preso = k > 0.35 and k < 0.6
		progresso = 0.0
	var p := _de.lerp(_para, progresso if k < 0.92 else 1.0)
	# perto da borda de baixo a mão vem de cima, senão ela sai da tela e tampa o nome do botão
	var de_cima := maxf(_de.y, _para.y) > get_viewport_rect().size.y - 125.0  # a barra de ferramentas
	var do_lado := not de_cima and maxf(_de.x, _para.x) > get_viewport_rect().size.x - 95.0  # e na borda direita, vem da esquerda
	_mao.rotation = PI if de_cima else (PI / 2.0 if do_lado else 0.0)
	_mao.position = p - _mao.pivot_offset + (Vector2.ZERO if _preso else Vector2(9, 14).rotated(_mao.rotation))
	var esc := 0.86 if _preso else 1.0
	_mao.scale = Vector2.ONE * (esc if Acesso.calma else lerpf(_mao.scale.x, esc, 1.0 - exp(-18.0 * delta)))
	_anel.visible = botao != null
	if botao != null:
		_anel.global_position = botao.global_position
		_anel.size = botao.size
		_anel.modulate.a = 1.0 if Acesso.calma else 0.55 + 0.45 * sin(_t * 5.0)
	queue_redraw()


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if _quer else 0.0, delta * 5.0)
	visible = modulate.a > 0.01


func _draw() -> void:
	if not _quer:
		return
	var cor := Color("#FFD23F")
	var p := _de.lerp(_para, progresso)
	if _arrasta:
		# o caminho pontilhado inteiro, e o rastro cheio de onde a mão já passou
		var passos := maxi(2, int(_de.distance_to(_para) / 22.0))
		for i in passos + 1:
			draw_circle(_de.lerp(_para, float(i) / passos), 4.0, Color(1, 1, 1, 0.75))
		if progresso > 0.0:
			draw_line(_de, p, Color(cor, 0.85), 9.0, true)
			draw_circle(_de, 4.5, cor)
		draw_arc(_para, 17.0, 0, TAU, 28, Color(1, 1, 1, 0.9), 4.0, true)
	if _preso:
		draw_circle(p, 24.0, Color(cor, 0.3))
		draw_arc(p, 24.0, 0, TAU, 32, cor, 5.0, true)
