class_name PintorMapa
extends RefCounted
## A janela do mapa: que pedaço da cidade se vê, com que zoom e virado pra onde, e o desenho do que os dois mapas (o da HUD
## e a tela grande) têm em comum. Quem desenha é um Control, no _draw dele.

const COR_ROTA := Color("#2F7FD6")
const COR_EU := Color("#2F7FD6")

var meio := Vector2.ZERO  # px: onde fica o centro na tela
var centro := Vector2.ZERO  # metros do mapa
var escala := 1.0  # px por metro
var giro := 0.0  # rad: quanto o mapa está girado na tela (0 = norte pra cima)


func na_tela(q: Vector2) -> Vector2:
	return meio + ((q - centro) * escala).rotated(giro)


func no_mapa(p: Vector2) -> Vector2:
	return centro + (p - meio).rotated(-giro) / escala


## A cidade dentro de um contorno (px), com a textura girada e no zoom certo.
func cidade(c: CanvasItem, contorno: PackedVector2Array) -> void:
	var a := MapaCidade.area()
	var uvs := PackedVector2Array()
	for p in contorno:
		uvs.append((no_mapa(p) - a.position) / a.size)
	c.draw_polygon(contorno, PackedColorArray([Color.WHITE]), uvs, MapaCidade.textura())


## O que a foto não tem, porque muda no jogo: a nossa loja e a Bigode Lanches (só depois que abre). `corte`: não sai dele.
func predios_vivos(c: CanvasItem, loja: Loja, corte := PackedVector2Array()) -> void:
	for l: PackedVector2Array in Guia.lotes_no_mapa(loja):
		_telhado(c, l, Color("#E4572E"), corte)
	if loja.rival != null:
		for l: Dictionary in MapaCidade.dados()["lugares"]:
			if l.has("planta"):
				_telhado(c, MapaCidade.pontos(l["planta"]), Color("#8E5BB5"), corte)


func _telhado(c: CanvasItem, planta: PackedVector2Array, cor: Color, corte: PackedVector2Array) -> void:
	var pts := PackedVector2Array()
	for q in planta:
		pts.append(na_tela(q))
	var m := (pts[0] + pts[2]) / 2.0
	var claro := PackedVector2Array()
	for p in pts:
		claro.append(p.lerp(m, 0.16))
	for par: Array in [[pts, cor.darkened(0.18)], [claro, cor.lightened(0.12)]]:
		var partes := [par[0]] if corte.is_empty() else Geometry2D.intersect_polygons(par[0], corte)
		for x: PackedVector2Array in partes:
			if x.size() >= 3 and not Geometry2D.triangulate_polygon(x).is_empty():  # na borda do círculo sobra uma lasca sem área
				c.draw_colored_polygon(x, par[1])


## A linha da rota (metros do mapa), com contorno claro. `raio` > 0: só o que cai no círculo de centro `meio`.
func rota(c: CanvasItem, pts: PackedVector2Array, cor: Color, grossura: float, raio := 0.0) -> void:
	var linhas := []
	var linha := PackedVector2Array()
	for i in range(1, pts.size()):
		var a := na_tela(pts[i - 1])
		var b := na_tela(pts[i])
		if raio > 0.0:
			var s := _no_circulo(a - meio, b - meio, raio)
			if s.is_empty():
				if linha.size() > 1:
					linhas.append(linha)
				linha = PackedVector2Array()
				continue
			a = s[0] + meio
			b = s[1] + meio
		if linha.is_empty() or linha[-1].distance_to(a) > 0.5:
			if linha.size() > 1:
				linhas.append(linha)
			linha = PackedVector2Array([a])
		if b.distance_to(linha[-1]) > 0.7:
			linha.append(b)
	if linha.size() > 1:
		linhas.append(linha)
	for passo: Array in [[grossura + 4.0, Color.WHITE], [grossura, cor]]:
		for l: PackedVector2Array in linhas:
			c.draw_polyline(l, passo[1], passo[0], true)
			for p in l:
				c.draw_circle(p, passo[0] / 2.0, passo[1])


## O pedaço de a-b dentro do círculo de raio r na origem. Vazio = nada.
static func _no_circulo(a: Vector2, b: Vector2, r: float) -> PackedVector2Array:
	var d := b - a
	var k := d.length_squared()
	if k < 0.0001:
		return PackedVector2Array([a, b]) if a.length() <= r else PackedVector2Array()
	var t := -a.dot(d) / k
	var perto := a + d * t
	var h := r * r - perto.length_squared()
	if h <= 0.0:
		return PackedVector2Array()
	var dt := sqrt(h / k)
	var t0 := maxf(t - dt, 0.0)
	var t1 := minf(t + dt, 1.0)
	return PackedVector2Array([a + d * t0, a + d * t1]) if t1 > t0 else PackedVector2Array()


## Quem joga: a seta aponta pra onde o corpo (ou a moto) está virado.
func eu(c: CanvasItem, p: Vector2, rumo: float, r: float, de_moto: bool) -> void:
	var a := rumo + giro
	c.draw_circle(p, r * 1.75, Color(COR_EU, 0.20), true, -1.0, true)
	var forma := [Vector2(1.25, 0), Vector2(-0.85, 0.92), Vector2(-0.45, 0), Vector2(-0.85, -0.92)]
	for passo: Array in [[1.32, Color.WHITE], [1.0, Tema.DESTAQUE if de_moto else COR_EU]]:
		var pts := PackedVector2Array()
		for v: Vector2 in forma:
			pts.append(p + (v * r * float(passo[0]) + Vector2(0.04, 0) * r).rotated(a))
		c.draw_colored_polygon(pts, passo[1])


## Um lugar. `tam` = lado em px. `pino`: com a ponta no lugar certo (o destino).
static func lugar(c: CanvasItem, l: Dictionary, p: Vector2, tam: float, pino := false, alfa := 1.0) -> void:
	var t := PinoMapa.textura(l) if pino or str(l.get("pino", "")) != "" else PinoMapa.bola(l)
	if t == null:
		return
	var s := Vector2(tam, tam * t.get_height() / t.get_width())
	var ponta := pino or str(l.get("pino", "")) != ""
	c.draw_texture_rect(t, Rect2(p - Vector2(s.x / 2.0, s.y if ponta else s.y / 2.0), s), false, Color(1, 1, 1, alfa))


## Letra com contorno, centrada em `p` (o meio da linha), girada de `a`.
static func texto(c: CanvasItem, s: String, p: Vector2, tam: int, cor: Color, borda: Color, a := 0.0, grossa := 6) -> void:
	var f := Tema.fonte(true)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	c.draw_set_transform(p, a)
	var o := Vector2(-w / 2.0, tam * 0.35)
	c.draw_string_outline(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, grossa, borda)
	c.draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	c.draw_set_transform(Vector2.ZERO)
