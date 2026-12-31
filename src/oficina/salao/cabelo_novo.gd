class_name CabeloNovo
extends RefCounted
## Quem pintou o cabelo no salão sai com ele da cor nova: os bonecos usam uma paleta em quadrados, então basta repintar o do cabelo
## na cabeça daquele freguês. Quem está de boné pinta só o cabelo.

const TINTAS := {"coloracao": ["#A3542E", "#C8433B", "#D9A441", "#8A2F45"], "mechas_fantasia": ["#4FA39A", "#8E5BA6", "#5B7BD0", "#E8806A"]}

const PELE := 220  # a cabeça lisa dos fregueses tem sempre este tanto de vértices

static var _cabecas := {}  # malha da cabeça -> a mesma com os olhos num quadrado só deles
static var _prontos := {}  # "textura|quadrado|cor" -> material


## Ligado pela loja do ramo: na hora em que o serviço termina, o freguês ainda está reservado na cadeira.
static func ao_terminar(id: String, nota: String, loja: LojaVarejo) -> void:
	if not TINTAS.has(id) or nota == "torto" or not is_instance_valid(loja):
		return
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteServico and c.reservado and c.servico == id:
			pintar(c, Color(str(TINTAS[id].pick_random())))
			return


static func pintar(c: Cliente, cor: Color) -> bool:
	var deu := _pintar_corpo(c._corpo, cor)
	if c._corpo_sentado != null:
		_pintar_corpo(c._corpo_sentado, cor)
	return deu


static func _pintar_corpo(corpo: Node3D, cor: Color) -> bool:
	var mi := corpo.find_child("head-mesh", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return false
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s) as StandardMaterial3D
		if m == null or m.albedo_texture == null or m.albedo_texture.get_width() != 512:
			continue
		var q := quadrado(mi.mesh, s)
		if q.x < 0:
			return false
		if q == Vector2i(3, 3):
			mi.mesh = _soltar_olhos(mi.mesh, s)
		mi.set_surface_override_material(s, _material(m, q, cor))
		return true
	return false


## O quadrado da paleta que pinta o cabelo: o maior da cabeça tirando a pele (careca de barba pinta a barba). (-1, -1) = não deu pra saber.
static func quadrado(malha: Mesh, s: int) -> Vector2i:
	var uv: PackedVector2Array = malha.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
	var votos := {}
	for u in uv:
		var q := Vector2i(int(u.x * 8.0), int(u.y * 4.0))
		votos[q] = int(votos.get(q, 0)) + 1
	var melhor := Vector2i(-1, -1)
	var pele := false
	for q: Vector2i in votos:
		if votos[q] == PELE:
			pele = true
		elif votos[q] > 100 and (melhor.x < 0 or votos[q] > votos[melhor]):
			melhor = q
	return melhor if pele else Vector2i(-1, -1)


## Cabelo preto divide o quadrado com os olhos: eles passam pro primeiro, que ninguém usa. A medida vem da pele, que muda com a idade.
static func _soltar_olhos(malha: Mesh, s: int) -> Mesh:
	if _cabecas.has(malha):
		return _cabecas[malha]
	var nova := ArrayMesh.new()
	for k in malha.get_surface_count():
		var arr := malha.surface_get_arrays(k)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		if k == s:
			var alto := -INF
			var baixo := INF
			var votos := {}
			for u in uv:
				var q := Vector2i(int(u.x * 8.0), int(u.y * 4.0))
				votos[q] = int(votos.get(q, 0)) + 1
			for i in v.size():
				if votos[Vector2i(int(uv[i].x * 8.0), int(uv[i].y * 4.0))] == PELE:
					alto = maxf(alto, v[i].y)
					baixo = minf(baixo, v[i].y)
			var e := (alto - baixo) / 0.56
			for i in v.size():
				if int(uv[i].x * 8.0) == 3 and int(uv[i].y * 4.0) == 3 and absf(v[i].z / e - 0.28) < 0.012 and absf(v[i].x / e) < 0.24 \
						and v[i].y > baixo + 0.056 * e and v[i].y < baixo + 0.32 * e:
					uv[i] = Vector2(0.06, 0.12)
			arr[Mesh.ARRAY_TEX_UV] = uv
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, malha.surface_get_format(k) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		nova.surface_set_material(k, malha.surface_get_material(k))
	_cabecas[malha] = nova
	_cabecas[nova] = nova
	return nova


static func _material(base: StandardMaterial3D, q: Vector2i, cor: Color) -> StandardMaterial3D:
	var chave := "%s|%s|%s" % [base.albedo_texture.get_rid(), q, cor.to_html()]
	if _prontos.has(chave):
		return _prontos[chave]
	var img := base.albedo_texture.get_image().duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	var lx := img.get_width() / 8
	var ly := img.get_height() / 4
	if q == Vector2i(3, 3):
		img.fill_rect(Rect2i(0, 0, lx, ly), Color("#2E2A33"))  # os olhos, que saíram do quadrado
	Aparencia._repintar(img, Rect2i(q.x * lx, q.y * ly, lx, ly), cor)
	var m := base.duplicate() as StandardMaterial3D
	m.albedo_texture = ImageTexture.create_from_image(img)
	if _prontos.size() > 12:  # cada freguês pintado custa uma textura: não junta pra sempre
		_prontos.clear()
	_prontos[chave] = m
	return m
