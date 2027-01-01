class_name CabeloVivo
extends RefCounted
## Um cabelo que se mexe de verdade: a cabeça é uma grade de C colunas (em volta) por L linhas (do cocuruto pra baixo) e cada ponto
## guarda altura, textura, cor, água, espuma, sujeira e nó. Cada coluna ainda guarda até onde o cabelo desce. Tesoura, máquina, pente,
## tinta e modelador só mudam esses números; a malha sai deles. O que o freguês pede é outro CabeloVivo, feito pela mesma receita, e a
## nota é a diferença entre os dois. Medidas em "cabeças", as do Penteado: pele de 0 a 0.56, rosto em z = +0.28.

const C := 64
const E := 11  # linhas no couro: 0 é o cocuruto, E-1 a raiz de baixo
const P := 10  # linhas do que cai solto
const L := E + P
const N := C * L
const CAIDO := -0.34  # até onde cabelo cresce
const ALTO := 0.34  # até onde ele arma
const RASPADO := 0.0015  # menos que isso é pele
const DOBRA := 5  # até esta linha é o topo; depois, os lados
const CRANIO := [0.278, 0.279, 0.283, 0.29, 0.3, 0.315, 0.334, 0.347, 0.346, 0.347, 0.339, 0.319, 0.305, 0.294, 0.287, 0.283, 0.292, 0.283, 0.287, 0.294, 0.323, 0.319, 0.339, 0.353, 0.352, 0.353, 0.344, 0.324, 0.309, 0.299, 0.291, 0.287, 0.286]  # raio da pele, do rosto à nuca, uma coluna por vez (medido nos modelos)
const RENTE := 0.022  # abaixo disso o desenho é de máquina, não de fios
const PRESOS := ["coque", "rabo", "marias", "tranca", "duas_trancas", "nago"]  # recolhem o cabelo; topete e moicano só armam
const ELASTICO := Color("#C8433B")
const ARMADOS := ["topete", "moicano"]
const PRECISA := {"coque": 0.05, "rabo": 0.04, "marias": 0.05, "tranca": 0.0, "duas_trancas": 0.02, "nago": 0.08}  # a nuca tem que descer até aqui

# por coluna
var comp := PackedFloat32Array()  # até onde desce
# por ponto (linha * C + coluna)
var alt := PackedFloat32Array()
var tex := PackedInt32Array()  # índice em Penteado.TEXTURAS
var cor := PackedColorArray()
var agua := PackedFloat32Array()
var espuma := PackedFloat32Array()
var sujo := PackedFloat32Array()
var no := PackedFloat32Array()
var preso := ""
var sentido := 0  # pra onde o topo está penteado: 0 natural, 1 pra trás, 2 de lado
var natural := 0  # a textura com que ele nasceu: lavar volta pra ela
var pele := Color("#D9986C")

# a malha
var pos := PackedVector3Array()
var nor := PackedVector3Array()
var malha := ArrayMesh.new()
var vento := PackedFloat32Array()  # quanto cada coluna balança agora
var tempo := 0.0
var _cv := PackedColorArray()
var _uv := PackedVector2Array()
var _suja := PackedByteArray()  # colunas pra refazer
var _indices := []  # por textura
var _refazer_indices := true
var _pecas := []  # o que está preso: [arrays, material]
var _refazer_pecas := true
var _cachos := []  # CachoPreso: rabo, coque...
var _mudou_preso := false
var _materiais := []
var _grade := PackedFloat32Array()  # o que o fios.gdshader lê: ponto e textura; na última linha, fim e vento de cada coluna
var _andado := 0.0
var _normal8 := PackedByteArray()
var _cor8 := PackedByteArray()
var _texs := []  # as três em ImageTexture
var _fios := []  # um material de mecha por tipo
var _tem_tipo := [false, false, false, false]
var _nos: Array[WeakRef] = []  # os "Fios" que mostram este cabelo

var simples := false  # gráfico baixo: só a superfície, sem as mechas

static var _sen := PackedFloat32Array()
static var _cos := PackedFloat32Array()
static var _giro := PackedFloat32Array()  # quanto a coluna está longe do rosto (0 a PI)
static var _quadro := PackedFloat32Array()  # raio da cabeça quase cúbica
static var _quadro_simples := PackedFloat32Array()
static var _bola := PackedFloat32Array()  # o mesmo, mais redondo: black
static var _pele := PackedFloat32Array()
static var _raiz := PackedFloat32Array()
static var _fim := PackedFloat32Array()
static var _acaso := PackedFloat32Array()


static func _preparar() -> void:
	if not _sen.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for c in C:
		var a := TAU * c / C
		var s := sin(a)
		var k := cos(a)
		var g := absf(wrapf(a, -PI, PI))
		_sen.append(s)
		_cos.append(k)
		_giro.append(g)
		_quadro.append(1.0 / pow(pow(absf(s), 3.7) + pow(absf(k), 3.7), 1.0 / 3.7))
		_quadro_simples.append(1.0 / pow(pow(absf(s), 4.6) + pow(absf(k), 4.6), 1.0 / 4.6))
		_bola.append(1.0 / pow(pow(absf(s), 2.6) + pow(absf(k), 2.6), 1.0 / 2.6))
		_pele.append(CRANIO[c if c <= C / 2 else C - c])
		_raiz.append(raiz_em(g))
		_fim.append(lerpf(0.33, CAIDO, smoothstep(0.62, 0.95, g)))
	for i in N:
		_acaso.append(rng.randf_range(-1.0, 1.0))


## Onde o cabelo nasce: testa, costeleta e nuca.
static func raiz_em(g: float) -> float:
	return lerpf(lerpf(0.42, 0.30, smoothstep(0.72, 0.98, g)), 0.13, smoothstep(1.75, 2.25, g))


func _init() -> void:
	_preparar()
	comp.append_array(_raiz)
	alt.resize(N)
	agua.resize(N)
	espuma.resize(N)
	sujo.resize(N)
	no.resize(N)
	tex.resize(N)
	cor.resize(N)
	cor.fill(Color("#5B3A29"))
	vento.resize(C)
	_suja.resize(C)
	_suja.fill(1)
	var v := (C + 1) * (L + 1 + DOBRA + 1)  # o topo se repete no fim, com o desenho deitado
	pos.resize(v)
	nor.resize(v)
	_cv.resize(v)
	_uv.resize(v)
	_grade.resize(C * (L + 1) * 4)
	_normal8.resize(N * 4)
	_cor8.resize(N * 4)


func copiar() -> CabeloVivo:
	var n := CabeloVivo.new()
	n.comp = comp.duplicate()
	n.alt = alt.duplicate()
	n.tex = tex.duplicate()
	n.cor = cor.duplicate()
	n.agua = agua.duplicate()
	n.espuma = espuma.duplicate()
	n.sujo = sujo.duplicate()
	n.no = no.duplicate()
	n.preso = preso
	n.sentido = sentido
	n.natural = natural
	n.pele = pele
	return n


static func raiz(c: int) -> float:
	_preparar()
	return _raiz[c]


static func fim(c: int) -> float:
	_preparar()
	return _fim[c]


static func giro(c: int) -> float:
	_preparar()
	return _giro[c]


static func lado(c: int) -> float:
	_preparar()
	return _sen[c]


## A altura (y) de cada linha solta numa coluna.
static func y_solto(c: int, j: int) -> float:
	_preparar()
	return lerpf(_raiz[c], _fim[c], (j - E + 1) / float(P))


const DEGRADES := ["baixo", "medio", "alto"]

## Altura que o degradê deixa em cada linha do lado da cabeça: o alto sobe logo pra pele, o baixo só perto da nuca.
static func degrade_em(qual: int, j: int) -> float:
	var t := (j - DOBRA) / float(E - 1 - DOBRA)
	return lerpf(0.036, 0.003, smoothstep([0.45, 0.10, 0.0][qual], [1.0, 0.85, 0.52][qual], t))


# --- Receitas ---------------------------------------------------------------------------------------

## O cabelo de um "corte|textura" do Penteado, limpo, seco e penteado.
static func de_estilo(estilo: String, tinta: Color, p_pele := Color("#D9986C")) -> CabeloVivo:
	var partes := estilo.split("|")
	var d: Dictionary = Penteado.CORTES.get(partes[0], Penteado.CORTES["chanel"])
	var t := maxi(Penteado.TEXTURAS.find(partes[1] if partes.size() > 1 else "liso"), 0)
	var n := CabeloVivo.new()
	n.pele = p_pele
	n.natural = t
	n.tex.fill(t)
	n.cor.fill(tinta)
	n.preso = str(d.get("preso", ""))
	n.sentido = int(d.get("sentido", 0))
	n.aplicar(d)
	return n


## Comprimento e altura de uma receita (as chaves estão no Penteado.CORTES).
func aplicar(d: Dictionary) -> void:
	var vol: float = d.get("vol", 0.05)
	var topo: float = d.get("topo", vol)
	var cima: float = d.get("cima", topo)
	var baixo: float = d.get("baixo", cima)
	for c in C:
		comp[c] = clampf(Penteado._barra(TAU * c / C, d, c), _fim[c], _raiz[c])
		for j in L:
			var h := topo
			if j > DOBRA and j < E:
				var t := (j - DOBRA) / float(E - 1 - DOBRA)
				var do_lado := degrade_em(DEGRADES.find(d["degrade"]), j) if d.has("degrade") else lerpf(cima, baixo, smoothstep(0.1, 1.0, t))
				h = lerpf(topo, do_lado, smoothstep(0.55, 0.85, _giro[c]))
			elif j >= E:
				h = lerpf(topo, baixo, smoothstep(0.55, 0.85, _giro[c]))
			if d.has("faixa") and j < E:  # só uma tira no meio
				var x := absf(_sen[c]) * minf(j / float(DOBRA), 1.0) * 0.31
				h = lerpf(h, float(d.get("raspa", 0.003)), smoothstep(float(d["faixa"]), float(d["faixa"]) + 0.05, x))
			alt[j * C + c] = h
	tudo_sujo()


## A cabeleira de quem chega: cresceu, embaraçou e pegou poeira.
func desarrumar(rng: RandomNumberGenerator, cresceu: float, nos := 0.8, poeira := 0.7) -> void:
	var fase := rng.randf() * TAU
	for c in C:
		var g := _giro[c]
		var quanto := cresceu * (1.0 + 0.30 * sin(c * 0.55 + fase) + 0.20 * sin(c * 1.7 + fase * 2.0))
		if quanto > 0.0 and g > 0.95:
			comp[c] = clampf(comp[c] - quanto, _fim[c], _raiz[c])
	for i in N:
		no[i] = nos * clampf(0.75 + 0.35 * _acaso[i], 0.0, 1.0)
		sujo[i] = poeira * clampf(0.8 + 0.3 * _acaso[(i * 7) % N], 0.0, 1.0)
	tudo_sujo()


# --- Ferramentas: cada uma mexe nos pontos que recebe -------------------------------------------------

## Tesoura numa coluna: tudo abaixo de `y` cai. Devolve quanto saiu (0 = nada).
func cortar(c: int, y: float) -> float:
	y = clampf(y, _fim[c], _raiz[c])
	var saiu := maxf(y - comp[c], 0.0)
	if saiu > 0.002:
		comp[c] = y
		suja(c)
		return saiu
	return 0.0


## Baixa a altura de um ponto do couro até `ate` (nunca sobe). Quem raspa a raiz derruba o que caía dela.
func aparar(i: int, ate: float, forca := 1.0) -> float:
	var h := alt[i]
	if h <= ate + 0.0008:
		return 0.0
	alt[i] = lerpf(h, ate, clampf(forca, 0.0, 1.0))
	if alt[i] - ate < 0.0015:
		alt[i] = ate
	var c := i % C
	var j := i / C
	if (h > RASPADO) != (alt[i] > RASPADO) or (h > RENTE) != (alt[i] > RENTE):
		_refazer_indices = true
	if j >= E - 3 and alt[i] < 0.034:  # a máquina leva o comprimento junto
		if comp[c] < _raiz[c]:
			comp[c] = _raiz[c]
		for k in range(E, L):
			alt[k * C + c] = minf(alt[k * C + c], alt[i])
	suja(c)
	return h - alt[i]


## O tônico: cresce pra cima no couro e pra baixo nas pontas.
func crescer(i: int, quanto: float) -> void:
	var c := i % C
	var j := i / C
	if alt[i] <= RENTE:
		_refazer_indices = true
	if j < E:
		alt[i] = minf(alt[i] + quanto * 0.45, ALTO)
	if j >= E - 2:
		comp[c] = maxf(comp[c] - quanto * 0.9, _fim[c])
		for k in range(E, L):
			alt[k * C + c] = maxf(alt[k * C + c], 0.03)
		alt[(E - 1) * C + c] = maxf(alt[(E - 1) * C + c], 0.03)
	suja(c)


func pentear(i: int, forca: float) -> float:
	var era := no[i]
	no[i] = maxf(era - forca, 0.0)
	suja(i % C)
	return era - no[i]


func ensaboar(i: int, forca: float) -> void:
	espuma[i] = minf(espuma[i] + forca, 1.0)
	suja(i % C)


## A água tira a espuma e, com ela, a sujeira. Molhado, o cabelo volta pra textura dele.
func molhar(i: int, forca: float) -> void:
	var antes := agua[i]
	agua[i] = minf(agua[i] + forca * 1.6, 1.0)
	if espuma[i] > 0.0:
		sujo[i] = maxf(sujo[i] - forca * 2.0, 0.0)
		espuma[i] = maxf(espuma[i] - forca * 1.1, 0.0)
	if antes < 0.6 and agua[i] >= 0.6 and tex[i] != natural:
		tex[i] = natural
		_refazer_indices = true
	suja(i % C)


func secar(i: int, forca: float) -> float:
	var era := agua[i]
	agua[i] = maxf(era - forca, 0.0)
	suja(i % C)
	return era - agua[i]


func armar(i: int, quanto: float) -> void:
	if i / C < E and alt[i] > RASPADO:
		alt[i] = clampf(alt[i] + quanto, 0.004, ALTO)
		suja(i % C)


func tingir(i: int, tinta: Color, forca: float) -> void:
	cor[i] = cor[i].lerp(tinta, clampf(forca, 0.0, 1.0))
	suja(i % C)


func modelar(i: int, textura: int) -> bool:
	if tex[i] == textura:
		return false
	tex[i] = textura
	_refazer_indices = true
	suja(i % C)
	return true


## Prende (ou solta, com ""). Devolve false se o cabelo não dá pra isso.
func prender(qual: String) -> bool:
	if not da_pra(qual):
		return false
	preso = qual
	_refazer_pecas = true
	tudo_sujo()
	return true


func da_pra(qual: String) -> bool:
	if qual == "":
		return true
	if qual in ARMADOS:
		return media_alt(0, DOBRA) >= 0.018
	return nuca() <= float(PRECISA[qual]) or (qual == "coque" and media_alt(0, DOBRA) >= 0.085)  # coque samurai: só o topo


func nuca() -> float:
	var s := 0.0
	var n := 0
	for c in C:
		if _giro[c] > 2.4:
			s += comp[c]
			n += 1
	return s / n


func media_alt(de: int, ate: int) -> float:
	var s := 0.0
	for j in range(de, ate + 1):
		for c in C:
			s += alt[j * C + c]
	return s / (C * (ate - de + 1))


func suja(c: int) -> void:
	_suja[c] = 1


func tudo_sujo() -> void:
	_suja.fill(1)
	_refazer_indices = true
	_refazer_pecas = true


## Este ponto tem cabelo aparecendo?
func tem(i: int) -> bool:
	var c := i % C
	var j := i / C
	if j < E:
		return alt[i] > RASPADO
	return y_solto(c, j) > comp[c] - 0.01 and comp[c] < _raiz[c] - 0.004


func media(v: PackedFloat32Array) -> float:
	var s := 0.0
	var n := 0
	for i in N:
		if tem(i):
			s += v[i]
			n += 1
	return s / maxi(n, 1)


func cor_media() -> Color:
	var r := Vector3.ZERO
	var n := 0
	for i in range(0, N, 3):
		if tem(i):
			r += Vector3(cor[i].r, cor[i].g, cor[i].b)
			n += 1
	return Color(r.x / n, r.y / n, r.z / n) if n > 0 else cor[0]


# --- A malha ------------------------------------------------------------------------------------------

## O cabelo tem duas versões, e quem escolhe é a opção de gráficos: na Baixa ("desempenho") ele é só a superfície com o desenho dos
## fios; da Média pra cima ganha volume e as mechas do fios.gdshader. Os números (e a nota do corte) são os mesmos nas duas.
static func com_mechas() -> bool:
	return Graficos.qualidade != "desempenho"


## De perto (cabeleireiro e retratos) e com gráfico Alto ou Máximo, a malha cheia; no resto, a leve.
static func mechas_cheias() -> bool:
	return Graficos.qualidade in ["ultra", "maxima"]


func _trocou_grafico(_q: String) -> void:
	tudo_sujo()
	atualizar()
	for w in _nos:
		_mostrar_mechas(w.get_ref())


## Refaz só as colunas mexidas. Devolve true se a malha mudou.
func atualizar() -> bool:
	if simples == com_mechas():
		simples = not simples
		tudo_sujo()
	var mudou := false
	for c in C:
		if _suja[c] == 0:
			continue
		mudou = true
		for j in L + 1:
			_vertice(c, j)
	if not mudou and not _refazer_indices:
		return false
	# as normais dependem das vizinhas
	for c in C:
		if _suja[c] == 1 or _suja[(c + 1) % C] == 1 or _suja[(c + C - 1) % C] == 1:
			_normais(c)
	_suja.fill(0)
	for j in L + 1:  # a última coluna é a primeira de novo, com o desenho do outro lado
		var a := j * (C + 1)
		pos[a + C] = pos[a]
		nor[a + C] = nor[a]
		_cv[a + C] = _cv[a]
		_uv[a + C] = Vector2(3.0, _uv[a].y)
	if sentido > 0:
		for v in (C + 1) * (DOBRA + 1):
			var b := (C + 1) * (L + 1) + v
			pos[b] = pos[v]
			nor[b] = nor[v]
			_cv[b] = _cv[v]
			_uv[b] = Vector2(pos[v].x, pos[v].z + pos[v].y * 0.4) * 1.6 if sentido == 1 else Vector2(pos[v].z, pos[v].x + pos[v].y * 0.4) * 1.6
	if _refazer_indices:
		_fazer_indices()
	if _refazer_pecas:
		_fazer_pecas()
	_mandar_grade()
	if _mudou_preso:
		_mudou_preso = false
		for w in _nos:
			_mostrar_mechas(w.get_ref())
	malha.clear_surfaces()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = _cv
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _dobro()
	var molhado := media(agua) > 0.35
	for t in _indices.size():
		if (_indices[t] as PackedInt32Array).is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = _indices[t]
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		malha.surface_set_material(malha.get_surface_count() - 1, _material(t, molhado))
	for p: Array in _pecas:
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[0])
		malha.surface_set_material(malha.get_surface_count() - 1, p[1])
	return true


static var _uv2 := PackedVector2Array()

## 1 nos vértices repetidos do topo (o desenho deitado): lá a coluna não sai da UV.
static func _dobro() -> PackedVector2Array:
	if _uv2.is_empty():
		_uv2.resize((C + 1) * (L + 1 + DOBRA + 1))
		for v in range((C + 1) * (L + 1), _uv2.size()):
			_uv2[v] = Vector2.ONE
	return _uv2


## A grade vira três texturas pequenas: é tudo que a placa de vídeo precisa pra pôr as mechas no lugar.
func _mandar_grade() -> void:
	var img := [Image.create_from_data(C, L + 1, false, Image.FORMAT_RGBAF, _grade.to_byte_array()),
		Image.create_from_data(C, L, false, Image.FORMAT_RGBA8, _normal8), Image.create_from_data(C, L, false, Image.FORMAT_RGBA8, _cor8)]
	if _texs.is_empty():
		_texs = img.map(func(x): return ImageTexture.create_from_image(x))
		for t in Mechas.TIPOS:
			var m := Mechas.material(t)
			m.set_shader_parameter("grade", _texs[0])
			m.set_shader_parameter("normais", _texs[1])
			m.set_shader_parameter("cores", _texs[2])
			_fios.append(m)
	else:
		for k in 3:
			(_texs[k] as ImageTexture).update(img[k])
	var puxa := 1 if preso in ["coque", "rabo", "tranca"] else (2 if _recolhido() else 0)
	for m: ShaderMaterial in _fios:
		m.set_shader_parameter("sentido", sentido)
		m.set_shader_parameter("puxado", puxa)


## Só o vento mudou: a malha não precisa ser refeita.
func ventar() -> void:
	if _texs.is_empty():
		return
	for c in C:
		_grade[(L * C + c) * 4 + 1] = vento[c]
	(_texs[0] as ImageTexture).update(Image.create_from_data(C, L + 1, false, Image.FORMAT_RGBAF, _grade.to_byte_array()))


## Joga o que está solto pra um lado (a cadeira girou, a cabeça mexeu).
func balancar(pra_onde: Vector3, vivo := 1.0) -> void:
	for m: ShaderMaterial in _fios + _materiais + _cachos.map(func(p): return p.fio) + _cachos.map(func(p): return p.base):
		m.set_shader_parameter("balanco", pra_onde)
		m.set_shader_parameter("vivo", vivo)


func _material(t: int, molhado: bool) -> ShaderMaterial:
	if _materiais.is_empty():
		for x: String in Penteado.TEXTURAS + ["raspado"]:
			var m := Mechas.base()
			m.set_shader_parameter("grade", _texs[0])
			m.set_shader_parameter("desenho", Penteado.desenho(x))
			m.set_meta("seco", {"liso": 0.5, "ondas": 0.55, "crespo": 0.95, "raspado": 0.85}.get(x, 0.7))
			_materiais.append(m)
	var r: ShaderMaterial = _materiais[t]
	var raspado := t == Penteado.TEXTURAS.size()
	r.set_shader_parameter("recuo", 0.0 if raspado or simples else 0.010)
	r.set_shader_parameter("fundo", 1.0 if raspado or simples else 0.74)
	r.set_shader_parameter("aspero", 0.22 if molhado else float(r.get_meta("seco")))
	return r


func _recolhido() -> bool:
	return preso in PRESOS


func _vertice(c: int, j: int) -> void:
	var s := _sen[c]
	var k := _cos[c]
	var ponta := j == L  # a última volta dobra pra dentro: a ponta tem grossura
	var jj := mini(j, L - 1)
	var i := jj * C + c
	var raiz_c := _raiz[c]
	var fundo := comp[c]
	var h := alt[i] if j < E else maxf(minf(alt[(E - 1) * C + c] * 0.75 + 0.012, 0.10), 0.02)
	var molha := agua[i]
	if _recolhido():
		h = minf(h, 0.022)
		fundo = raiz_c
	h *= 1.0 - 0.30 * molha
	var aba := fundo < raiz_c - 0.004
	var vol := h
	var redondo := smoothstep(0.13, 0.24, vol) * 0.65 if simples else smoothstep(0.045, 0.22, vol) * 0.75
	var r := lerpf(_quadro_simples[c] if simples else _quadro[c], _bola[c], redondo)
	var aba_topo := vol
	if j <= DOBRA:  # o topo não faz aba por cima de lado raspado
		aba_topo = lerpf(vol, minf(vol, alt[(DOBRA + 2) * C + c] + 0.02), smoothstep(0.3, 0.9, j / float(DOBRA)))
	var raio := 0.312 + aba_topo * 0.5
	if aba_topo < 0.05:
		raio = lerpf(0.298, raio, smoothstep(0.02, 0.05, aba_topo))
	var topo := 0.595 + vol * 0.75
	var fora := 1.0
	var y := 0.0
	var f := 0.0  # do cocuruto (0) à ponta (1), como no Penteado
	if j <= DOBRA:
		f = 0.42 * j / DOBRA
		var t := j / float(DOBRA) * PI / 2.0
		fora = sin(t)
		y = topo - (0.085 + vol * 0.55) * (1.0 - cos(t))
	elif j < E:
		var t := (j - DOBRA) / float(E - 1 - DOBRA)
		f = 0.42 + 0.3 * t
		y = lerpf(topo - 0.085 - vol * 0.55, raiz_c, t)
	else:
		f = 0.72 + 0.28 * (jj - E + 1) / float(P)
		y = lerpf(raiz_c, _fim[c], (jj - E + 1) / float(P))
		if y <= fundo:
			y = fundo + (0.007 * _acaso[c] if aba else 0.0)
	var p := Vector3(s * r * raio * fora, y, k * r * raio * fora)
	var w := 1.0 if aba else smoothstep(0.012, 0.045, vol)
	if w < 1.0:  # curto: veste o crânio como ele é
		var rente := Vector3(s * _pele[c], y, k * _pele[c])
		if j <= DOBRA:
			rente = Vector3(s * _pele[c] * fora, 0.45 + 0.113 * pow(maxf(cos(j / float(DOBRA) * PI / 2.0), 0.0), 0.35), k * _pele[c] * fora)
		elif j < E:
			rente.y = lerpf(0.45, raiz_c, (j - DOBRA) / float(E - 1 - DOBRA))
		rente += Vector3(s * fora, 1.0 - fora, k * fora).normalized() * (0.007 + vol)
		p = rente.lerp(p, w)
		y = p.y
	if f > 0.2:  # a orelha sai 10 cm do crânio: quem cobre, estufa do lado
		var cobre := smoothstep(0.27, 0.19, fundo) * smoothstep(0.45, 0.95, absf(s))
		if cobre > 0.0:
			p.x += signf(s) * maxf(0.125 - vol * 0.25, 0.0) * cobre * sin(PI * clampf((0.64 - y) / 0.60, 0.0, 0.5))
	if redondo > 0.0:
		var m := Vector3(0, 0.36, -0.03)
		p = m + (p - m).normalized() * lerpf((p - m).length(), 0.23 + vol, redondo)
	if p.z > 0.0 and y < 0.36 and _giro[c] > 0.60:  # dos lados do rosto: nunca na frente dos olhos
		p.z = minf(p.z, 0.25)
	elif p.z > 0.345 + vol * 0.4:
		p.z = 0.345 + vol * 0.4
	var n := Vector3(s, 0.35 if j <= DOBRA else 0.0, k).normalized()
	var a := TAU * c / C
	var solto := smoothstep(0.15, 0.6, f) * smoothstep(0.004, 0.04, vol) * (1.0 - 0.6 * molha)
	if simples:  # sem mechas, o relevo é que diz a textura
		match tex[i]:
			1:
				p += n * (0.020 * sin(y * 30.0 + sin(a * 3.0) * 0.8) * solto + 0.006 * sin(a * 16.0) * solto)
			2:
				p += n * (0.030 * absf(sin(a * 9.0)) + 0.014 * sin(y * 44.0 + a * 9.0)) * solto
			3:
				p += n * 0.013 * sin(a * 21.0) * sin(f * 40.0) * smoothstep(0.01, 0.06, vol)
			4:
				p += n * 0.020 * (absf(cos(c * PI / 4.0)) - 0.5) * solto
			_:
				p += n * 0.007 * sin(a * 18.0) * solto
	else:
		match tex[i]:
			1:
				p += n * 0.008 * sin(y * 24.0 + sin(a * 3.0) * 0.8) * solto
			2:
				p += n * 0.010 * sin(a * 7.0 + y * 9.0) * solto
			3:
				p += n * 0.010 * sin(a * 7.0) * sin(f * 17.0) * smoothstep(0.01, 0.06, vol)
			4:  # trancinhas soltas, lado a lado
				p += n * 0.004 * solto
			_:
				p += n * 0.006 * sin(a * 6.0 + y * 2.0) * solto
	if preso == "topete" and j <= DOBRA + 2:  # a frente sobe e vira pra trás
		var q := pow(smoothstep(-0.26, 0.26, p.z), 1.4) * (1.0 - 0.45 * pow(absf(p.x) / 0.36, 2.0)) * (1.0 if j <= DOBRA else 0.75 - 0.25 * (j - DOBRA))
		p.y += q * (0.145 + 0.010 * sin(p.x * 62.0))
		p.z += q * 0.045
	if preso == "nago":
		var g := absf(cos(p.x * PI / 0.095))
		p.y += 0.018 * g * (1.0 - smoothstep(0.35, 0.60, f))
		p += n * 0.016 * g * smoothstep(0.35, 0.60, f)
	var nn := no[i] * smoothstep(0.004, 0.03, vol)
	if nn > 0.01 and j > 0:
		p += n * nn * (0.020 * _acaso[i] + 0.022 * absf(sin(a * 11.0 + j * 2.3)))
		if j >= E:
			p.x += nn * 0.016 * _acaso[(i * 3) % N]
	if ponta:
		p = Vector3(p.x * 0.84, p.y + 0.012, p.z * 0.84)
	var v := j * (C + 1) + c
	pos[v] = p
	_uv[v] = Vector2(c / float(C) * 3.0, (0.7 - p.y) * 1.5 + 0.2 * f)
	var t := cor[i]
	if vol < 0.03:  # rente deixa ver o couro
		t = pele.darkened(0.06).lerp(t, (0.16 + 0.84 * smoothstep(0.0, 0.026, vol)) * (0.55 if j == E - 1 and not aba else 1.0))
	if sujo[i] > 0.0:
		t = t.lerp(Color("#8C8272"), sujo[i] * 0.24 * (0.6 + 0.4 * _acaso[i]))
	if molha > 0.0:
		t = t.darkened(0.30 * molha)
	_cv[v] = t
	if ponta:
		var g := (L * C + c) * 4
		var todo := raiz_c - _fim[c]
		_grade[g] = E - 1 + (P * clampf((raiz_c - fundo) / todo, 0.0, 1.0) if todo > 0.02 and aba else 0.0)
		_grade[g + 1] = vento[c]
		return
	var g := i * 4
	_grade[g] = p.x
	_grade[g + 1] = p.y
	_grade[g + 2] = p.z
	if j == 0:
		_andado = 0.0
	else:
		_andado += p.distance_to(pos[v - C - 1])
	_grade[g + 3] = tex[i] + minf(_andado, 3.8) * 0.25  # textura e, na fração, o comprimento andado desde o cocuruto
	_normal8[g + 3] = clampi(int(vol / 0.4 * 255.0), 0, 255)
	_cor8[g] = t.r8
	_cor8[g + 1] = t.g8
	_cor8[g + 2] = t.b8
	_cor8[g + 3] = int(molha * 255.0)


func _normais(c: int) -> void:
	var w := C + 1
	var e := (c + C - 1) % C
	var d := (c + 1) % C
	var antes := Vector3.UP
	for j in L + 1:
		var v := j * w + c
		if j == 0:
			nor[v] = Vector3.UP
			_normal8[c * 4] = 128
			_normal8[c * 4 + 1] = 255
			_normal8[c * 4 + 2] = 128
			continue
		var baixo := pos[mini(j + 1, L) * w + c] - pos[(j - 1) * w + c]
		var n := baixo.cross(pos[j * w + d] - pos[j * w + e])
		if n.length_squared() < 0.000000001:
			n = antes
		n = n.normalized()
		if n.dot(Vector3(_sen[c], 0.4, _cos[c])) < -0.3:
			n = -n
		antes = n
		nor[v] = n
		if j < L:
			var g := (j * C + c) * 4
			_normal8[g] = int(n.x * 127.0 + 128.0)
			_normal8[g + 1] = int(n.y * 127.0 + 128.0)
			_normal8[g + 2] = int(n.z * 127.0 + 128.0)


func _fazer_indices() -> void:
	_refazer_indices = false
	_indices = []
	var w := C + 1
	var teto := (C + 1) * (L + 1)
	for t in Penteado.TEXTURAS.size() + 1:
		var idx := PackedInt32Array()
		for j in L:
			for c in C:
				var i := j * C + c
				if (tex[i] if alt[mini(j, E - 1) * C + c] >= RENTE else Penteado.TEXTURAS.size()) != t:
					continue
				if j < E:
					var d := (c + 1) % C
					var b := mini(j + 1, E - 1) * C
					if alt[i] <= RASPADO and alt[j * C + d] <= RASPADO and alt[b + c] <= RASPADO and alt[b + d] <= RASPADO:
						continue
				elif alt[(E - 1) * C + c] <= RASPADO:
					continue
				var v := j * w + c + (teto if sentido > 0 and j < DOBRA else 0)
				idx.append(v)
				idx.append(v + 1)
				idx.append(v + w + 1)
				idx.append(v)
				idx.append(v + w + 1)
				idx.append(v + w)
		_indices.append(idx)
	_tem_tipo = [not (_indices[0].is_empty() and _indices[1].is_empty()), not _indices[2].is_empty(), not _indices[3].is_empty(), not _indices[4].is_empty()]
	for w2 in _nos:
		_mostrar_mechas(w2.get_ref())


func _fazer_pecas() -> void:
	_refazer_pecas = false
	_pecas = []
	_cachos = []
	_mudou_preso = true
	if preso in ["", "topete"]:  # o topete é o próprio cabelo, levantado
		return
	var t: int = tex[DOBRA * C + C / 2]
	var textura: String = Penteado.TEXTURAS[t]
	_cachos = CachoPreso.de(preso, t, _cor_do_preso())
	for p: CachoPreso in _cachos:
		p.sem_mechas(simples)
	var arr := Penteado.pecas(preso, textura)
	if not arr.is_empty():
		_pecas.append([arr, Penteado.material(ELASTICO if preso in ["rabo", "marias"] else _cor_do_preso(), textura)])


func _cor_do_preso() -> Color:
	var j := L - 4 if preso in PRESOS and nuca() < 0.0 else 1
	var c: Color = cor[j * C + C / 2]
	return c.darkened(0.30 * agua[DOBRA * C + C / 2])


## A cor mudou com o cabelo preso: as peças acompanham.
func repintar_preso() -> void:
	for p: Array in _pecas if not preso in ["rabo", "marias"] else []:
		(p[1] as StandardMaterial3D).albedo_color = _cor_do_preso()
	for p: CachoPreso in _cachos:
		p.pintar(_cor_do_preso(), agua[DOBRA * C + C / 2])


# --- No corpo -----------------------------------------------------------------------------------------

## Põe este cabelo na cabeça do corpo (o que veio no modelo sai). Vários corpos podem dividir o mesmo.
func vestir(corpo: Node3D, perto := false) -> MeshInstance3D:
	var cabeca := corpo.find_child("head-mesh", true, false) as MeshInstance3D
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	if cabeca == null or cabeca.mesh == null or cabeca.skin == null or sks.is_empty():
		return null
	var sk := sks[0] as Skeleton3D
	var liga := -1
	for b in cabeca.skin.get_bind_count():
		var nome := str(cabeca.skin.get_bind_name(b))
		if (nome if nome != "" else sk.get_bone_name(cabeca.skin.get_bind_bone(b))) == "head":
			liga = b
	var base := Cara.malha_normal(cabeca)
	var med := Penteado.medida(base)
	if liga < 0 or med.is_empty():
		return null
	Cara.trocar_cabeca(cabeca, Penteado.careca(base))
	var no_osso := sk.get_node_or_null("CabeloSalao") as BoneAttachment3D
	if no_osso == null:
		no_osso = BoneAttachment3D.new()
		no_osso.name = "CabeloSalao"
		no_osso.bone_name = "head"
		sk.add_child(no_osso)
		no_osso.add_child(MeshInstance3D.new())
	var mi := no_osso.get_child(0) as MeshInstance3D
	mi.name = "Fios"
	mi.transform = cabeca.skin.get_bind_pose(liga) * Transform3D(Basis.from_scale(Vector3.ONE * float(med["e"])), Vector3(0, med["baixo"], 0))
	atualizar()
	mi.mesh = malha
	cabeca.set_meta("cabelo_vivo", self)
	for t in Mechas.TIPOS:
		var k := mi.get_node_or_null("Mechas%d" % t) as MeshInstance3D
		if k == null:
			k = MeshInstance3D.new()
			k.name = "Mechas%d" % t
			mi.add_child(k)
		k.material_override = _fios[t]
	mi.set_meta("perto", perto)
	if not Graficos.mudou.is_connected(_trocou_grafico):
		Graficos.mudou.connect(_trocou_grafico)
	_nos = _nos.filter(func(w): return w.get_ref() != null and w.get_ref() != mi)
	_nos.append(weakref(mi))
	_mostrar_mechas(mi)
	return mi


func _mostrar_mechas(mi: Variant) -> void:
	if mi == null or not is_instance_valid(mi) or (mi as MeshInstance3D).mesh != malha:
		return
	for f in (mi as Node).get_children():
		if f.name.begins_with("Preso"):
			(mi as Node).remove_child(f)
			f.queue_free()
	var cheia: bool = mi.get_meta("perto", false) and mechas_cheias()
	for p: CachoPreso in _cachos:
		p.mostrar(mi, cheia)
	for t in Mechas.TIPOS:
		var k := (mi as Node).get_node_or_null("Mechas%d" % t) as MeshInstance3D
		if k != null:
			k.visible = _tem_tipo[t] and not simples
			if k.visible:
				k.mesh = Mechas.malha(t, cheia)


static func do_corpo(corpo: Node3D) -> CabeloVivo:
	var cabeca := corpo.find_child("head-mesh", true, false) as MeshInstance3D
	return cabeca.get_meta("cabelo_vivo") if cabeca != null and cabeca.has_meta("cabelo_vivo") else null


# --- A nota ---------------------------------------------------------------------------------------------

## Quanto deste cabelo já está como o `alvo`, de 0 a 1 em cada quesito que o pedido olha.
func comparar(alvo: CabeloVivo, quesitos: Array) -> Dictionary:
	var r := {}
	for q: String in quesitos:
		match q:
			"limpo": r[q] = clampf(1.15 - media(sujo) * 2.5 - media(espuma) * 2.0, 0.0, 1.0)
			"seco": r[q] = clampf(1.1 - media(agua) * 1.5, 0.0, 1.0)
			"penteado": r[q] = clampf(1.12 - media(no) * 2.0, 0.0, 1.0)
			"comprimento": r[q] = _nota_comp(alvo)
			"altura": r[q] = _nota_alt(alvo)
			"textura": r[q] = _nota_pontos(func(i): return 1.0 if tex[i] == alvo.tex[i] else 0.0)
			"cor": r[q] = _nota_pontos(func(i): return 1.0 - smoothstep(0.10, 0.42, distancia(cor[i], alvo.cor[i])))
			"preso": r[q] = 1.0 if preso == alvo.preso else 0.0
	return r


static func distancia(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _nota_pontos(f: Callable) -> float:
	var s := 0.0
	var n := 0
	for i in range(C, N):
		if tem(i):
			s += f.call(i)
			n += 1
	return clampf(s / maxi(n, 1) * 1.06, 0.0, 1.0)


func nota_da_coluna(c: int, alvo: CabeloVivo) -> float:
	return 1.0 - clampf((absf(comp[c] - alvo.comp[c]) - 0.022) / 0.11, 0.0, 1.0)


func _nota_comp(alvo: CabeloVivo) -> float:
	var s := 0.0
	var n := 0
	for c in C:
		if comp[c] < _raiz[c] - 0.02 or alvo.comp[c] < _raiz[c] - 0.02:
			s += nota_da_coluna(c, alvo)
			n += 1
	return s / n if n > 0 else 1.0


func nota_do_ponto(i: int, alvo: CabeloVivo) -> float:
	var t := alvo.alt[i]
	return 1.0 - clampf((absf(alt[i] - t) - 0.006 - 0.22 * t) / (0.02 + 0.45 * t), 0.0, 1.0)


func _nota_alt(alvo: CabeloVivo) -> float:
	var s := 0.0
	for i in range(C, C * E):
		s += nota_do_ponto(i, alvo)
	return s / (C * (E - 1))
