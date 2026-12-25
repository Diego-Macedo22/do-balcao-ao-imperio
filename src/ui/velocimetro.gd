class_name Velocimetro
extends Control
## Velocímetro da moto: um arco com ponteiro, a velocidade de verdade em km/h, R na ré e a luz do freio.
## No grau, um arco por fora mostra o equilíbrio (verde = o ponto), com o tempo e o recorde.
## Discreto num canto; some a pé. No PC fica embaixo à esquerda; no celular, embaixo no meio (os cantos são do
## joystick e do botão de ação).

const TAM := Vector2(176, 132)
const DE := deg_to_rad(150.0)  # o arco abre embaixo
const ATE := deg_to_rad(390.0)

var loja: Loja
var _mostrado := 0.0
var _alfa := 0.0
var _grau := 0.0  # 0 a 1: o medidor do grau aparecendo


func _ready() -> void:
	name = "Velocimetro"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = TAM
	size = TAM
	visible = false


func _process(delta: float) -> void:
	var m := loja.jogador.moto if loja != null and is_instance_valid(loja.jogador) else null
	_alfa = move_toward(_alfa, 1.0 if m != null and not loja.jogador.bloqueado else 0.0, delta * 4.0)
	visible = _alfa > 0.0
	if not visible:
		_mostrado = 0.0
		return
	modulate.a = _alfa
	if m != null:
		_mostrado = lerpf(_mostrado, m.kmh(), 1.0 - exp(-14.0 * delta))
		_grau = move_toward(_grau, 1.0 if m.grau.ativo or m.tempo_recorde > 0.0 else 0.0, delta * (6.0 if m.grau.ativo else 1.2))
	var tela := get_parent_area_size()
	var k := clampf(minf(tela.x / 1280.0, tela.y / 720.0), 0.7, 1.15)
	scale = Vector2.ONE * k
	var t := TAM * k
	position = Vector2((tela.x - t.x) / 2.0, tela.y - t.y - 10.0) if Jogo.usar_toque() else Vector2(22.0, tela.y - t.y - 18.0)
	queue_redraw()


func velocidade_mostrada() -> int:
	return roundi(_mostrado)


func _draw() -> void:
	var m := loja.jogador.moto
	var c := Vector2(TAM.x / 2.0, 82.0)
	var r := 62.0
	var maximo := ceilf(float(MotoJogador.cfg().get("velocidade_max", 16.0)) * 3.6 / 20.0) * 20.0
	draw_circle(c, r + 14.0, Color(0.16, 0.10, 0.08, 0.62), true, -1.0, true)
	draw_arc(c, r + 14.0, 0.0, TAU, 48, Color(Tema.DESTAQUE, 0.85), 3.0, true)
	draw_arc(c, r, DE, ATE, 40, Color(1, 1, 1, 0.22), 7.0, true)
	var f := clampf(_mostrado / maximo, 0.0, 1.0)
	var cor := Color("#7BC96F").lerp(Color("#FFC247"), clampf(f * 1.6, 0.0, 1.0)).lerp(Color("#F2603B"), clampf(f * 2.4 - 1.5, 0.0, 1.0))
	if f > 0.005:
		draw_arc(c, r, DE, lerpf(DE, ATE, f), 40, cor, 7.0, true)
	for i in 5:
		var d := Vector2.from_angle(lerpf(DE, ATE, i / 4.0))
		draw_line(c + d * (r - 11.0), c + d * (r - 5.0), Color(1, 1, 1, 0.6), 2.0, true)
	var p := Vector2.from_angle(lerpf(DE, ATE, f))
	draw_line(c + p * 34.0, c + p * (r - 3.0), Color("#FFF6E3"), 3.0, true)
	var fonte := get_theme_default_font()
	var re := m != null and m.velocidade < -0.15
	draw_string(fonte, Vector2(c.x - 50, c.y + 12), str(velocidade_mostrada()), HORIZONTAL_ALIGNMENT_CENTER, 100, 38, Color("#FFF6E3"))
	draw_string(fonte, Vector2(c.x - 50, c.y + 32), Dados.t("velocimetro_unidade"), HORIZONTAL_ALIGNMENT_CENTER, 100, 15, Color(1, 0.96, 0.89, 0.75))
	if re:
		draw_string(fonte, Vector2(c.x - 50, c.y + 56), "R", HORIZONTAL_ALIGNMENT_CENTER, 100, 20, Color("#FFC247"))
	elif m != null and m.freando:
		draw_circle(Vector2(c.x, c.y + 49), 6.0, Color("#FF4B33"), true, -1.0, true)
	if m != null and _grau > 0.0:
		_desenhar_grau(m, c, r + 23.0, fonte)


## O arco do equilíbrio: da roda no chão (esquerda) ao tombo (direita).
func _desenhar_grau(m: MotoJogador, c: Vector2, r: float, fonte: Font) -> void:
	const A := deg_to_rad(205.0)
	const B := deg_to_rad(335.0)
	var lim := GrauMoto.limite()
	var eq := GrauMoto.equilibrio() / lim
	var no_ponto := absf(m.grau.angulo / lim - eq) < 0.13
	draw_arc(c, r, A, B, 36, Color(0.16, 0.10, 0.08, 0.62 * _grau), 14.0, true)
	draw_arc(c, r, lerpf(A, B, eq - 0.13), lerpf(A, B, eq + 0.13), 16, Color(Tema.SUCESSO.lightened(0.15), (1.0 if no_ponto else 0.7) * _grau), 8.0, true)
	draw_arc(c, r, lerpf(A, B, eq + 0.13), B, 12, Color(Tema.ALERTA, 0.85 * _grau), 8.0, true)
	var p := Vector2.from_angle(lerpf(A, B, clampf(m.grau.angulo / lim, 0.0, 1.0)))
	draw_line(c + p * (r - 9.0), c + p * (r + 9.0), Color(1, 0.96, 0.89, _grau), 5.0, true)
	var novo := m.tempo_recorde > 0.0
	var recorde := maxf(int(Jogo.contadores.get("grau_recorde", 0)) / 10.0, 0.0)
	_escrever(fonte, c.y - r - 34.0, Dados.t("grau_tempo", {"s": _segundos(m.grau.tempo)}), 26, Color(Tema.DESTAQUE if novo else Color("#FFF6E3"), _grau))
	if novo or recorde > 0.0:
		_escrever(fonte, c.y - r - 14.0, Dados.t("grau_novo_recorde") if novo else Dados.t("grau_recorde", {"s": _segundos(recorde)}), 15, Color(1, 0.96, 0.89, 0.9 * _grau))


func _segundos(s: float) -> String:
	var txt := "%.1f" % s
	return txt if Dados.idioma == "en" else txt.replace(".", ",")


func _escrever(fonte: Font, y: float, txt: String, tam: int, cor: Color) -> void:
	var onde := Vector2(TAM.x / 2.0 - 130.0, y)
	draw_string_outline(fonte, onde, txt, HORIZONTAL_ALIGNMENT_CENTER, 260, tam, 6, Color(0.16, 0.10, 0.08, 0.7 * cor.a))
	draw_string(fonte, onde, txt, HORIZONTAL_ALIGNMENT_CENTER, 260, tam, cor)
