class_name Penteado
extends RefCounted
## Os cabelos do salão: as receitas de corte, o desenho dos fios e o que se prende na cabeça. Um penteado é "corte|textura":
## "chanel|liso", "comprido|cachos", "degrade|crespo"... Qualquer corte aceita qualquer textura. Quem faz a malha é o CabeloVivo.
## Medidas em "cabeças": a pele tem 0.56 de altura (queixo no 0), rosto em z = +0.28, orelhas até x = 0.40.

const CORTES := {
	# frente, lado e nuca: até onde o cabelo desce. vol: quanto ele arma (ou topo, cima e baixo: no alto da cabeça e nos lados).
	# sentido: 1 penteado pra trás, 2 de lado. faixa: meia largura da tira que fica no meio da cabeça raspada. preso: o que se faz com ele depois de cortado
	"chanel": {"frente": 0.37, "lado": 0.06, "nuca": 0.04, "vol": 0.06},
	"comprido": {"frente": 0.39, "lado": 0.30, "nuca": -0.24, "vol": 0.05},
	"curva": {"frente": 0.40, "lado": 0.30, "nuca": -0.13, "vol": 0.05, "u": 0.12},
	"bico": {"frente": 0.41, "lado": 0.24, "nuca": 0.16, "vol": 0.03, "bico": 0.20},
	"diagonal": {"frente": 0.38, "lado": 0.10, "nuca": 0.10, "vol": 0.06, "torto": 0.15},
	"repicado": {"frente": 0.38, "lado": 0.16, "nuca": 0.02, "vol": 0.07, "dente": 0.09},
	"medio": {"frente": 0.40, "lado": 0.05, "nuca": -0.06, "vol": 0.10},
	"sereia": {"frente": 0.40, "lado": -0.16, "nuca": -0.30, "vol": 0.07},
	"franjinha": {"frente": 0.345, "lado": -0.02, "nuca": -0.04, "vol": 0.055},
	"joaninha": {"frente": 0.37, "lado": 0.25, "nuca": 0.13, "vol": 0.06, "baixo": 0.02},
	"black": {"frente": 0.40, "lado": 0.20, "nuca": 0.08, "vol": 0.24},
	"coque": {"frente": 0.42, "lado": 0.28, "nuca": -0.10, "vol": 0.03, "preso": "coque"},
	"rabo": {"frente": 0.42, "lado": 0.28, "nuca": -0.16, "vol": 0.03, "preso": "rabo"},
	"marias": {"frente": 0.39, "lado": 0.28, "nuca": -0.10, "vol": 0.03, "preso": "marias"},
	"tranca": {"frente": 0.40, "lado": 0.28, "nuca": -0.22, "vol": 0.03, "preso": "tranca"},
	"duas_trancas": {"frente": 0.39, "lado": 0.28, "nuca": -0.20, "vol": 0.03, "preso": "duas_trancas"},
	"nago": {"frente": 0.42, "lado": 0.30, "nuca": -0.08, "vol": 0.03, "preso": "nago"},
	"armado": {"frente": 0.37, "lado": 0.04, "nuca": 0.02, "vol": 0.13},
	"juba": {"frente": 0.39, "lado": -0.02, "nuca": -0.20, "vol": 0.17},
	# masculinos
	"volumoso": {"frente": 0.37, "lado": 0.24, "nuca": 0.10, "topo": 0.145, "baixo": 0.06},
	"militar": {"frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.018, "cima": 0.012, "baixo": 0.006},
	"social": {"sentido": 2, "frente": 0.41, "lado": 0.30, "nuca": 0.13, "topo": 0.06, "cima": 0.032, "baixo": 0.014},
	"degrade": {"frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.075, "baixo": 0.003, "degrade": "medio"},
	"degrade_baixo": {"sentido": 2, "frente": 0.41, "lado": 0.30, "nuca": 0.13, "topo": 0.07, "baixo": 0.003, "degrade": "baixo"},
	"degrade_alto": {"sentido": 1, "frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.085, "baixo": 0.003, "degrade": "alto"},
	"undercut": {"sentido": 1, "frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.11, "cima": 0.012, "baixo": 0.006},
	"topete": {"sentido": 1, "frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.05, "cima": 0.026, "baixo": 0.008, "preso": "topete"},
	"moicano": {"frente": 0.42, "lado": 0.30, "nuca": 0.13, "vol": 0.06, "faixa": 0.075, "raspa": 0.004, "preso": "moicano"},
	"blackinho": {"frente": 0.41, "lado": 0.30, "nuca": 0.13, "vol": 0.12},
	"black_degrade": {"frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.20, "baixo": 0.003, "degrade": "baixo"},
	"topo_degrade": {"frente": 0.39, "lado": 0.30, "nuca": 0.13, "topo": 0.125, "baixo": 0.003, "degrade": "medio"},
	"surfista": {"frente": 0.37, "lado": 0.13, "nuca": 0.01, "vol": 0.065},
	"roqueiro": {"frente": 0.40, "lado": 0.02, "nuca": -0.22, "vol": 0.045},
	"samurai": {"sentido": 1, "frente": 0.42, "lado": 0.30, "nuca": 0.13, "topo": 0.10, "cima": 0.012, "baixo": 0.006, "preso": "coque"},
	"tigela": {"frente": 0.355, "lado": 0.26, "nuca": 0.16, "vol": 0.06, "baixo": 0.05},
	"careca": {"frente": 0.42, "lado": 0.30, "nuca": 0.13, "vol": 0.0},
	# o que sai quando o corte dá errado
	"errado": {"frente": 0.40, "lado": 0.14, "nuca": 0.08, "vol": 0.05, "dente": 0.11, "torto": -0.10},
}
const TEXTURAS := ["liso", "ondas", "cachos", "crespo", "trancado"]
const PELE := 220
const TOPO := 0.575

static var _desenhos := {}
static var _carecas := {}  # malha da cabeça -> a mesma sem cabelo
static var _medidas := {}  # malha -> {baixo, e, q, pele}


## Troca o cabelo deste corpo por um "corte|textura" pronto. Devolve false se não deu pra achar a cabeça (fica como estava).
static func vestir(corpo: Node3D, estilo: String) -> bool:
	var partes := estilo.split("|")
	if not CORTES.has(partes[0]) or not TEXTURAS.has(partes[1] if partes.size() > 1 else "liso"):
		return false
	var v := CabeloVivo.do_corpo(corpo)
	var cores := cores_de(corpo)
	if cores.is_empty():
		return false
	return CabeloVivo.de_estilo(estilo, v.cor_media() if v != null else cores[0], cores[1]).vestir(corpo) != null


## [cabelo, pele] com que o corpo veio. Careca de barba: o cabelo dele teria a cor da barba. [] = não deu pra saber.
static func cores_de(corpo: Node3D) -> Array:
	var mi := corpo.find_child("head-mesh", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return []
	var m := mi.get_active_material(0) as StandardMaterial3D
	var med := medida(Cara.malha_normal(mi))
	if m == null or m.albedo_texture == null or med.is_empty():
		return []
	return [_cor_do_quadrado(m, med["q"]), _cor_do_quadrado(m, med["pele"], false)]


static func material(cor: Color, textura: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = desenho(textura)
	m.roughness = {"liso": 0.45, "ondas": 0.55, "crespo": 0.95}.get(textura, 0.7)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _cor_do_quadrado(m: StandardMaterial3D, q: Vector2i, fios := true) -> Color:
	var chave := "%s|%s" % [m.albedo_texture.get_rid(), q]
	if not _desenhos.has(chave):
		var img := m.albedo_texture.get_image()
		if img.is_compressed():
			img = img.duplicate()
			img.decompress()
		_desenhos[chave] = img.get_pixel(int((q.x + 0.5) * img.get_width() / 8.0), int((q.y + 0.5) * img.get_height() / 4.0))
	var c: Color = _desenhos[chave]
	if not fios:
		return c
	# o desenho dos fios escurece um pouco, e cabelo preto sem nenhuma luz vira um borrão
	return c.lightened(0.14 if c.get_luminance() < 0.12 else 0.05)


# --- Os fios (o desenho de cada textura) ----------------------------------------------------------

## Cinza que multiplica a cor: serve no boneco e nas mechas dos minijogos.
static func desenho(textura: String) -> Texture2D:
	if _desenhos.has(textura):
		return _desenhos[textura]
	const T := 128
	var img := Image.create(T, T, false, Image.FORMAT_L8)
	for y in T:
		for x in T:
			var u := x / float(T)
			var v := y / float(T)
			var c := 1.0
			match textura:
				"liso":
					c = 0.88 + 0.07 * sin(TAU * u * 9.0) + 0.05 * sin(TAU * (u * 23.0 + 0.3))
				"ondas":
					var w := u + 0.045 * sin(TAU * v * 2.0)
					c = 0.84 + 0.11 * sin(TAU * w * 8.0) + 0.05 * sin(TAU * w * 19.0)
				"cachos":  # molinhas em pé, lado a lado
					var w := fposmod(u * 6.0, 1.0) - 0.5
					var l := int(u * 6.0)
					var f := fposmod(v * 7.0 + w * 0.9 + l * 0.37, 1.0)
					c = (1.0 - 0.34 * smoothstep(0.55, 1.0, f) - 0.10 * smoothstep(0.25, 0.0, f)) * (1.0 - 0.45 * smoothstep(0.32, 0.5, absf(w)))
				"crespo":  # bolinhas miúdas
					var l := int(v * 16.0)
					var p := Vector2(fposmod(u * 16.0 + 0.5 * (l % 2), 1.0) - 0.5, fposmod(v * 16.0, 1.0) - 0.5)
					c = 1.0 - 0.42 * smoothstep(0.12, 0.62, p.length())
				"raspado":  # pontinhos de máquina
					c = 0.88 + 0.12 * ((hash(Vector2i(x / 2, y / 2)) % 1000) / 1000.0)
				"trancado":  # espinha de peixe
					var w := absf(fposmod(u * 4.0, 1.0) - 0.5) * 2.0
					var f := fposmod(v * 8.0 + w * 0.9, 1.0)
					c = (1.0 - 0.40 * smoothstep(0.72, 1.0, f)) * (1.0 - 0.38 * smoothstep(0.80, 1.0, w))
			img.set_pixel(x, y, Color(c, c, c))
	img.generate_mipmaps()
	_desenhos[textura] = ImageTexture.create_from_image(img)
	return _desenhos[textura]


# --- A cabeça do modelo ---------------------------------------------------------------------------

## Onde começa e de que tamanho é a cabeça desta malha, e em que quadrados da paleta estão o cabelo e a pele. {} = não é de freguês.
static func medida(malha: Mesh) -> Dictionary:
	if _medidas.has(malha):
		return _medidas[malha]
	var arr := malha.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var votos := _votos(uv)
	var q := CabeloNovo.quadrado(malha, 0)
	var r := {}
	if q.x >= 0:
		var baixo := INF
		var alto := -INF
		var pele := Vector2i.ZERO
		for i in v.size():
			if votos[_quad(uv[i])] == PELE:
				pele = _quad(uv[i])
				baixo = minf(baixo, v[i].y)
				alto = maxf(alto, v[i].y)
		r = {"baixo": baixo, "e": (alto - baixo) / 0.56, "q": q, "pele": pele}
	_medidas[malha] = r
	return r


## A mesma cabeça sem o cabelo que veio nela. Os vértices ficam onde estavam: a Cara conta com a ordem.
static func careca(malha: Mesh) -> Mesh:
	if _carecas.has(malha):
		return _carecas[malha]
	var med := medida(malha)
	var arr := malha.surface_get_arrays(0)
	arr[Mesh.ARRAY_INDEX] = _sem_cabelo(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_TEX_UV], arr[Mesh.ARRAY_INDEX], _votos(arr[Mesh.ARRAY_TEX_UV]), med["q"], med["baixo"], med["e"])
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, malha.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	nova.surface_set_material(0, malha.surface_get_material(0))
	_carecas[malha] = nova
	_carecas[nova] = nova
	_medidas[nova] = med
	return nova


## A malha foi copiada (os olhos mudaram de quadrado): continua sendo a mesma cabeça.
static func herdar(nova: Mesh, velha: Mesh) -> void:
	_medidas[nova] = medida(velha)
	if _carecas.get(velha) == velha:
		_carecas[nova] = nova


static func _votos(uv: PackedVector2Array) -> Dictionary:
	var votos := {}
	for u in uv:
		var k := _quad(u)
		votos[k] = int(votos.get(k, 0)) + 1
	return votos


static func _quad(u: Vector2) -> Vector2i:
	return Vector2i(int(u.x * 8.0), int(u.y * 4.0))


## Tira o cabelo antigo, com laço, coque e boné junto. Barba, bigode, óculos e tapa-olho são peças soltas mais baixas: ficam.
static func _sem_cabelo(v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, votos: Dictionary, q: Vector2i, baixo: float, e: float) -> PackedInt32Array:
	var pai := PackedInt32Array(range(v.size()))
	var raiz := func(i: int) -> int:
		while pai[i] != i:
			pai[i] = pai[pai[i]]
			i = pai[i]
		return i
	var lugar := {}  # vértices repetidos no mesmo ponto são a mesma peça (desde que da mesma cor)
	for i in v.size():
		var k := [v[i].snapped(Vector3.ONE * 0.0005), _quad(uv[i])]
		if lugar.has(k):
			pai[raiz.call(i)] = raiz.call(lugar[k])
		else:
			lugar[k] = i
	for t in range(0, idx.size(), 3):
		for k in 2:
			pai[raiz.call(idx[t + k])] = raiz.call(idx[t + k + 1])
	var caixa := {}
	for i in v.size():
		var r: int = raiz.call(i)
		caixa[r] = (caixa[r] as AABB).expand(v[i]) if caixa.has(r) else AABB(v[i], Vector3.ZERO)
	var fica := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var quad := _quad(uv[idx[t]])
		var b: AABB = caixa[raiz.call(idx[t])]
		var sai := (b.end.y - baixo) / e > 0.50 or (quad == q and b.get_center().z < 0.10 * e)
		if votos[quad] == PELE or not sai:
			fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
	return fica


# --- O que se prende ou arma ----------------------------------------------------------------------

## Coque, rabo, tranças, topete...: a malha só do que vai por cima do cabelo.
static func pecas(qual: String, textura: String) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match qual:
		"rabo":  # o elástico; o rabo mesmo é um CachoPreso
			_gomo(st, Vector3(0, TOPO - 0.01, -0.355), Vector3(0.082, 0.082, 0.045), Vector3(0.35, 0, 0), textura)
		"marias":
			for s: float in [-1.0, 1.0]:
				_gomo(st, Vector3(s * 0.405, 0.50, -0.10), Vector3(0.04, 0.078, 0.078), Vector3.ZERO, textura)
		"tranca":
			_trancar(st, [Vector3(0, 0.34, -0.36), Vector3(0, 0.10, -0.43), Vector3(0, -0.14, -0.44), Vector3(0, -0.40, -0.42)], 0.105)
		"duas_trancas":
			for s: float in [-1.0, 1.0]:
				_trancar(st, [Vector3(s * 0.30, 0.22, -0.26), Vector3(s * 0.37, 0.05, -0.20), Vector3(s * 0.37, -0.12, -0.04), Vector3(s * 0.33, -0.28, 0.10)], 0.075)
		"nago":
			for k in 7:
				var x := (k - 3) * 0.095
				_trancar(st, [Vector3(x, 0.26, -0.33), Vector3(x * 1.05, 0.06, -0.39), Vector3(x * 1.1, -0.16, -0.40)], 0.042)
	if qual in ["coque", "moicano"]:
		return []
	st.generate_normals()
	st.index()
	return st.commit_to_arrays()


## Até onde desce em cada lado da cabeça.
static func _barra(a: float, d: Dictionary, k: int) -> float:
	var s := absf(sin(a))
	var c := cos(a)
	var g := absf(wrapf(a, -PI, PI))
	var b := lerpf(float(d["frente"]), float(d["lado"]), smoothstep(0.72, 0.98, g))
	# atrás da orelha o cabelo cai até a nuca
	b = lerpf(b, float(d["nuca"]), smoothstep(1.75, 2.25, g))
	if c < 0.0:
		var x := s / maxf(maxf(s, -c), 0.01)
		if d.has("u"):
			b += float(d["u"]) * x * x
		if d.has("bico"):
			b -= float(d["bico"]) * (0.75 - x) * smoothstep(1.9, 2.3, g)
	if g > 0.8 and d.has("torto"):
		b += float(d["torto"]) * sin(a)
	if d.has("dente"):
		b += float(d["dente"]) * (absf(fposmod(k / 4.0, 1.0) - 0.5) - 0.25) * (2.0 if g > 0.8 else 0.9)
	return b


## Bola esticada, com a textura em volta.
static func _gomo(st: SurfaceTool, pos: Vector3, r: Vector3, giro := Vector3.ZERO, textura := "liso") -> void:
	var b := Basis.from_euler(giro)
	var fino := maxf(r.x, r.y) < 0.06  # as trancinhas são dezenas de gomos miúdos
	var L := 7 if fino else 14
	var A := 4 if fino else 8
	var ponto := func(i: int, j: int) -> Vector3:
		var t := PI * j / A
		var a := TAU * (i % L) / L
		var n := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
		var f := 1.0
		if textura == "cachos" and j > 0 and j < A:
			f += 0.10 * sin(a * 5.0 + j * 1.9)
		elif textura == "crespo" and j > 0 and j < A:
			f += 0.05 * sin(a * 7.0 + j * 2.6)
		return pos + b * (n * r * f)
	for j in A:
		for i in L:
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_smooth_group(0)
				st.set_uv(Vector2(c[0] / float(L), c[1] / float(A)) * maxf(r.y, r.x) * 7.0)
				st.add_vertex(ponto.call(c[0], c[1]))


## Trança de verdade: gomos que se cruzam pra um lado e pro outro, e a pontinha solta no fim.
static func _trancar(st: SurfaceTool, pts: Array, r: float) -> void:
	var curva := Curve3D.new()
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.18
		curva.add_point(pts[i], -d, d)
	var total := curva.get_baked_length()
	var n := maxi(int(total / (r * (0.62 if r > 0.05 else 1.0))), 4)
	for k in n:
		var f := (k + 0.5) / n
		var s := 1.0 if k % 2 == 0 else -1.0
		var m := r * lerpf(1.0, 0.72, f)
		_gomo(st, curva.sample_baked(total * f) + Vector3(s * m * 0.34, 0, 0), Vector3(m * 0.68, m * 1.05, m * 0.70), Vector3(0, 0, s * 0.72))
	_gomo(st, pts[-1] - Vector3(0, r * 0.7, 0), Vector3(r * 0.42, r * 0.9, r * 0.42))
