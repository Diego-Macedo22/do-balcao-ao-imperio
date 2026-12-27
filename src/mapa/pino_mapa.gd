class_name PinoMapa
extends RefCounted
## O desenho de cada lugar: o ícone branco no círculo da categoria, com a borda clara. "bola" = no meio do lugar;
## "pino" = com a pontinha embaixo, pro destino. Feito uma vez por ícone e cor, e guardado: no mapa cada um é uma textura só.

const LADO := 112

static var _feitos: Dictionary = {}


static func textura(l: Dictionary) -> Texture2D:
	if str(l.get("pino", "")) != "":
		return Visuais.icone(str(l["pino"]))
	return fazer(str(l["icone"]), l["cor"], true)


static func bola(l: Dictionary) -> Texture2D:
	return fazer(str(l["icone"]), l["cor"], false)


static func fazer(icone: String, cor: Color, com_ponta: bool) -> Texture2D:
	var chave := "%s %s %s" % [icone, cor.to_html(false), com_ponta]
	if _feitos.has(chave):
		return _feitos[chave]
	var alto := LADO + (32 if com_ponta else 0)
	var img := Image.create(LADO, alto, false, Image.FORMAT_RGBA8)
	var c := Vector2(LADO, LADO) / 2.0
	var ponta := Vector2(LADO / 2.0, alto - 3.0)
	var claro := Color("#FFFAF1")
	for y in alto:
		for x in LADO:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			if com_ponta and p.y > c.y:  # o bico: o cone que encosta no círculo
				var f := (ponta.y - p.y) / (ponta.y - c.y)
				d = minf(d, absf(p.x - c.x) - f * 44.0 + 54.0 if f < 0.72 and f >= 0.0 else INF)
			var borda := clampf(54.5 - d, 0.0, 1.0)
			if borda > 0.0:
				var q := claro.lerp(cor, clampf(47.5 - d, 0.0, 1.0))
				q.a = borda
				img.set_pixel(x, y, q)
	var tex := LugaresMapa.icone(icone)
	var ic := tex.get_image() if tex != null else null
	if ic != null:
		if ic.is_compressed():
			ic.decompress()
		ic.convert(Image.FORMAT_RGBA8)
		ic.clear_mipmaps()
		ic.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		img.blend_rect(ic, Rect2i(0, 0, 64, 64), Vector2i((LADO - 64) / 2, (LADO - 64) / 2))
	img.generate_mipmaps()
	_feitos[chave] = ImageTexture.create_from_image(img)
	return _feitos[chave]
