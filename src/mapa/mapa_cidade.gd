class_name MapaCidade
extends RefCounted
## O mapa da cidade em 2D, assado das mesmas peças que o jogo monta (fontes_dados/mapa_cidade.py), e as contas entre ele
## e o mundo. Tudo que é mapa passa por aqui: minimapa, tela do mapa, pinos do computador, rota e testes.
## - "mapa" = metros no espaço do .glb da cidade: Vector2(x, z), o norte (o mar) pra cima. Nunca muda.
## - "mundo" = o espaço da loja. Numa filial a cidade inteira anda e GIRA em volta dela: por isso a conta é sempre pela
##   transform da cidade, nunca por uma soma.

const DADOS := "res://data/cidade2/mapa.json"
const TEXTURA := "res://assets/ui/mapa/cidade.png"
const PASSAGEM := "res://assets/ui/mapa/passagem.png"
const PAREDE := 0
const RUA := 1
const CALCADA := 2
const LIVRE := 3

static var _dados: Dictionary = {}
static var _grade := PackedByteArray()
static var _bairros: Dictionary = {}  # id -> PackedVector2Array
static var _encaixes: Dictionary = {}  # marcador de origem -> Transform3D


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
		var praias: Dictionary = Imperio.cfg().get("praias", {})
		for id: String in praias:
			var p: Array = praias[id]["pos"]
			_dados["marcas"][id] = [p[0], p[1], p[2], praias[id]["giro"]]
	return _dados


static var _textura: Texture2D  # guardada: quem desenha com draw_* não segura a textura, e ela sairia branca


static func textura() -> Texture2D:
	if _textura == null:
		_textura = load(TEXTURA)
	return _textura


## O quadrado da textura, em metros do mapa.
static func area() -> Rect2:
	var o: Array = dados()["origem"]
	return Rect2(float(o[0]), float(o[1]), float(dados()["lado"]), float(dados()["lado"]))


# --- Mundo <-> mapa ---------------------------------------------------------------------------

## Onde a cidade está no espaço da loja. Sem a cidade montada (desligada nas opções, testes) sai dos marcadores assados.
static func encaixe(loja: Loja = null) -> Transform3D:
	if loja != null and is_instance_valid(loja.cidade) and loja.cidade.is_inside_tree():
		return loja.cidade.global_transform
	if not _encaixes.has(Cidade.origem):
		var m: Array = dados()["marcas"].get(Cidade.origem, dados()["marcas"]["loja"])
		var b := Basis(Vector3.UP, -float(m[3]))
		var porta := Cidade.PORTA if Cidade.origem == "loja" else Cidade.PORTA_FILIAL
		_encaixes[Cidade.origem] = Transform3D(b, porta - b * Vector3(m[0], m[1], m[2]))
	return _encaixes[Cidade.origem]


static func para_o_mapa(p: Vector3, loja: Loja = null) -> Vector2:
	var q := encaixe(loja).affine_inverse() * p
	return Vector2(q.x, q.z)


## `y` = altura no espaço da cidade (0,2 = calçada). Pra pisar de verdade, confira com Chao.altura.
static func para_o_mundo(q: Vector2, loja: Loja = null, y := 0.2) -> Vector3:
	return encaixe(loja) * Vector3(q.x, y, q.y)


## Pra que lado aponta, no mapa, uma direção do mundo: 0 = pra direita (leste), -PI/2 = pra cima (norte, o mar).
static func rumo(direcao: Vector3, loja: Loja = null) -> float:
	var d := encaixe(loja).basis.inverse() * direcao
	return Vector2(d.x, d.z).angle()


## Pra que lado o jogador (ou a moto dele) está virado, no mapa.
static func rumo_do_jogador(loja: Loja) -> float:
	var j := loja.jogador
	var quem: Node3D = loja.moto if j.moto != null else j
	return rumo(-quem.global_basis.z, loja)


## Pra que lado a câmera olha: é o "pra cima" do minimapa. De cima, vale o alto da tela.
static func rumo_da_camera(loja: Loja) -> float:
	var cam := loja.get_viewport().get_camera_3d()
	if cam == null:
		return rumo_do_jogador(loja)
	var frente := -cam.global_basis.z
	if absf(frente.y) > 0.95:
		frente = cam.global_basis.y
	return rumo(frente, loja)


# --- Uma foto parada, com pinos por cima (computador) --------------------------------------------

## O pedaço do mapa que cabe num quadro de tamanho `tam`, com a cidade inteira de lado a lado.
static func recorte(tam: Vector2) -> Rect2:
	var a := area()
	var alto := minf(a.size.y, a.size.x * tam.y / tam.x)
	return Rect2(a.position.x, 390.0 - alto / 2.0, a.size.x, alto).intersection(a) if alto < a.size.y else a


static func foto(tam: Vector2) -> TextureRect:
	var r := recorte(tam)
	var a := area()
	var t := AtlasTexture.new()
	t.atlas = textura()
	var k := t.atlas.get_size() / a.size
	t.region = Rect2((r.position - a.position) * k, r.size * k)
	var img := TextureRect.new()
	img.texture = t
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return img


static func ponto_na_foto(p: Vector3, tam: Vector2, loja: Loja = null) -> Vector2:
	var r := recorte(tam)
	return (para_o_mapa(p, loja) - r.position) / r.size * tam


# --- O que tem em cada lugar ----------------------------------------------------------------------

static func bairro_em(q: Vector2) -> String:
	if _bairros.is_empty():
		for id: String in dados()["bairros"]:
			_bairros[id] = pontos(dados()["bairros"][id]["pts"])
	var perto := ""
	var d_perto := INF
	for id: String in _bairros:
		var pts: PackedVector2Array = _bairros[id]
		if Geometry2D.is_point_in_polygon(q, pts):
			return id
		for i in pts.size():
			var d := Geometry2D.get_closest_point_to_segment(q, pts[i], pts[(i + 1) % pts.size()]).distance_to(q)
			if d < d_perto:
				d_perto = d
				perto = id
	return perto


static func pontos(l: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p: Array in l:
		r.append(Vector2(p[0], p[1]))
	return r


## A cidade em metros quadrados, linha por linha, a partir do canto de area().
static func grade() -> PackedByteArray:
	if _grade.is_empty():
		var img := load(PASSAGEM) as Image
		if img.get_format() != Image.FORMAT_L8:
			img = img.duplicate()
			img.convert(Image.FORMAT_L8)
		_grade = img.get_data().slice(0, img.get_width() * img.get_height())
	return _grade


## O que há no metro quadrado: PAREDE, RUA, CALCADA ou LIVRE.
static func chao_em(q: Vector2) -> int:
	grade()
	var a := area()
	var c := Vector2i((q - a.position).floor())
	var lado := int(a.size.x)
	if c.x < 0 or c.y < 0 or c.x >= lado or c.y >= lado:
		return PAREDE
	return _grade[c.y * lado + c.x]


static func nome_da_rua(id: String) -> String:
	return Dados.t("rua_" + id)
