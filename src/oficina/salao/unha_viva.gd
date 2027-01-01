class_name UnhaViva
extends RefCounted
## Uma unha que se mexe ponto a ponto. O contorno é o do Duet (fontes_blender/maos_pes_salao/unha.py), só que vivo: a beirada tem
## COLUNAS pontos que a lixa gasta um a um e o afinado tem um número por fileira. O esmalte, a francesinha, o gel e a sujeira são
## desenhados numa grade (W × H) que o shader lê. Medidas da malha: 1 de largura, 1 de comprimento, cutícula no zero, ponta em -Z.

const COLUNAS := 17
const FILEIRAS := 11
const W := 32
const H := 40
const TETA := 1.0122909661567112  # 58 graus: a curva da unha
const FORMAS := ["redonda", "quadrada", "amendoada", "bailarina", "stiletto"]
const ENFEITES := ["coracao", "estrela", "florzinha", "laco", "pedrinha", "bolinhas"]
const COR_ENFEITE := {"florzinha": "#FFFAF2", "laco": "#E8709C"}
const LONGA := 1.62  # até onde o alongamento chega
const CUT := 9  # colunas da cutícula
const AVANCO := 0.24  # o tanto de unha que a cutícula cobre quando ninguém cuidou

static var _raio := 0.5 / sin(TETA)
static var _us := PackedFloat32Array()
static var _enfeites := {}

var borda := PackedFloat32Array()  # z da ponta em cada coluna
var larg := PackedFloat32Array()  # largura em cada fileira (1 = cheia)
var cuticula := PackedFloat32Array()  # 1 = por cima da unha, 0 = no lugar
var peles := PackedFloat32Array()  # pelinhas soltas: o lado de cada uma (-1 a 1)
var tinta := PackedByteArray()  # rgba: a cor e o quanto cobriu
var mapa := PackedByteArray()  # r = francesinha, g = gel, b = sujeira
var ponta := Color.WHITE  # a cor da francesinha
var enfeite := ""
var onde := Vector2(0.0, 0.52)  # do enfeite: u de -1 a 1, t de 0 a 1
var curado := false
var brilho := 1.0  # acende a mais quando a luz seca o gel
var material := ""  # do alongamento (MaterialUnha); "" = a unha dele mesmo
var relevo := 0.0  # emenda do tip, ondas do material: some com lixa
var emenda := false  # o relevo é de tip: um degrau no meio da unha
var cura := 0.0  # quanto da luz que precisa já tomou (1 = no ponto)
var passou := 0.0  # luz demais: amarelou
var po_claro := false  # a sujeira é pó de lixa, não terra

# o que cada unha quer ser (só nos alvos)
var forma := "redonda"
var cor_nome := ""
var ponta_nome := ""
var quer_gel := false

var malha := ArrayMesh.new()
var malha_esmalte := ArrayMesh.new()
var malha_cuticula := ArrayMesh.new()
var tex_tinta: ImageTexture
var tex_mapa: ImageTexture
var _img_tinta: Image
var _img_mapa: Image
var _suja_forma := true
var _suja_tinta := true
var _suja_cut := true


static func us() -> PackedFloat32Array:
	if _us.is_empty():
		for i in COLUNAS:
			_us.append(sin(lerpf(-1.0, 1.0, i / (COLUNAS - 1.0)) * PI / 2.0 * 0.94) / sin(PI / 2.0 * 0.94))
	return _us


func _init() -> void:
	borda.resize(COLUNAS)
	larg.resize(FILEIRAS)
	cuticula.resize(CUT)
	tinta.resize(W * H * 4)
	mapa.resize(W * H * 4)
	for k in W * H:
		tinta[k * 4] = 255
		tinta[k * 4 + 1] = 235
		tinta[k * 4 + 2] = 230
		mapa[k * 4 + 3] = 255
	for c in COLUNAS:
		borda[c] = contorno("redonda", us()[c])
	for j in FILEIRAS:
		larg[j] = afinado("redonda", j / (FILEIRAS - 1.0))


func copiar() -> UnhaViva:
	var r := UnhaViva.new()
	for k in ["borda", "larg", "cuticula", "peles", "tinta", "mapa"]:
		r.set(k, get(k).duplicate())
	for k in ["ponta", "enfeite", "onde", "curado", "forma", "cor_nome", "ponta_nome", "quer_gel", "material", "relevo", "emenda", "cura", "passou", "po_claro"]:
		r.set(k, get(k))
	return r


# --- O contorno ---------------------------------------------------------------------------------------

static func inicio_z(u: float) -> float:
	return 0.32 * (1.0 - sqrt(clampf(1.0 - 0.96 * u * u, 0.0, 1.0)))


static func contorno(f: String, u: float) -> float:
	var a := absf(u)
	match f:
		"redonda": return 1.0 - 0.26 * (1.0 - sqrt(clampf(1.0 - 0.96 * a * a, 0.0, 1.0)))
		"quadrada": return 1.02 - 0.10 * pow(a, 7.0)
		"amendoada": return 1.18 - 0.40 * pow(a, 2.1)
		"bailarina": return 1.36 - 0.05 * pow(a, 5.0)
	return 1.50 - 0.12 * a * a


static func afinado(f: String, t: float) -> float:
	match f:
		"redonda": return 1.0 - 0.04 * t * t * t
		"quadrada": return 1.0 - 0.02 * t
		"amendoada": return 1.0 - 0.24 * pow(clampf((t - 0.35) / 0.65, 0.0, 1.0), 1.8)
		"bailarina": return 1.0 - 0.48 * pow(clampf((t - 0.30) / 0.70, 0.0, 1.0), 1.25)
	return 1.0 - 0.90 * pow(clampf((t - 0.22) / 0.78, 0.0, 1.0), 1.55)


func comprimento() -> float:
	return borda[COLUNAS / 2]


func largura(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) * (FILEIRAS - 1)
	var j := mini(int(x), FILEIRAS - 2)
	return lerpf(larg[j], larg[j + 1], x - j)


func beirada(u: float) -> float:
	var x := (clampf(u, -1.0, 1.0) * sin(PI / 2.0 * 0.94))
	var k := clampf((asin(x) / (PI / 2.0 * 0.94) + 1.0) * 0.5 * (COLUNAS - 1), 0.0, COLUNAS - 1.0)
	var i := mini(int(k), COLUNAS - 2)
	return lerpf(borda[i], borda[i + 1], k - i)


static func alto(x: float, z: float) -> float:
	var d := clampf(z - 0.25, 0.0, 2.0)
	return sqrt(maxf(_raio * _raio - x * x, 0.0)) - sqrt(_raio * _raio - 0.25) - 0.16 * d * d


## O ponto (u, t) em cima da unha, `sobe` acima dela.
func lugar(u: float, t: float, sobe := 0.0) -> Vector3:
	var z0 := inicio_z(u)
	var z := z0 + (beirada(u) - z0) * t
	var x := u * 0.5 * largura(t)
	var n := normal(x, z)
	return Vector3(x, alto(x, z), -z) + n * sobe


static func normal(x: float, z: float) -> Vector3:
	var nx := x / _raio
	return Vector3(nx, sqrt(maxf(1.0 - nx * nx, 0.0)), -0.32 * clampf(z - 0.25, 0.0, 2.0)).normalized()


## De x, z na malha pra (u, t). Fora da unha, u passa de 1 ou t sai de 0 a 1.
func uv_de(x: float, z: float) -> Vector2:
	var t := 0.5
	var u := 0.0
	for k in 3:
		u = x / (0.5 * maxf(largura(t), 0.06))
		var z0 := inicio_z(clampf(u, -1.0, 1.0))
		t = (z - z0) / maxf(beirada(u) - z0, 0.05)
	return Vector2(u, t)


## Onde o raio (já no espaço da unha) bate nela: x e z. Passou de lado? Vale o ponto na altura das beiradas.
static func raio(de: Vector3, dir: Vector3) -> Vector2:
	var p := de + dir * ((0.24 - de.y) / dir.y)
	for k in 4:
		var y := alto(clampf(p.x, -0.52, 0.52), clampf(-p.z, 0.0, 1.9)) if absf(p.x) < 0.7 else 0.0
		p = de + dir * ((y - de.y) / dir.y)
	return Vector2(p.x, -p.z)


# --- Ferramentas ------------------------------------------------------------------------------------------

## Passa por cima da grade num círculo de raio `r` (em larguras de unha) em volta de (x, z). `f` recebe (índice, força 0 a 1, t, u).
func _em_volta(x: float, z: float, r: float, f: Callable) -> void:
	var meio := maxf(comprimento(), 0.3)
	var de := clampi(floori((z - r - 0.30) / meio * H), 0, H - 1)
	var ate := clampi(ceili((z + r + 0.02) / (meio * 0.70) * H), 0, H - 1)
	for j in range(de, ate + 1):
		var t := (j + 0.5) / H
		var l := 0.5 * largura(t)
		for i in W:
			var u := (i + 0.5) / W * 2.0 - 1.0
			var dx := u * l - x
			if absf(dx) > r:
				continue
			var z0 := inicio_z(u)
			var dz := z0 + (beirada(u) - z0) * t - z
			var d := (dx * dx + dz * dz) / (r * r)
			if d < 1.0:
				f.call(j * W + i, minf((1.0 - d) * 2.2, 1.0), t, u)


func pintar(x: float, z: float, r: float, cor: Color, forca := 1.0) -> void:
	var c := [cor.r8, cor.g8, cor.b8]
	if cobertura() <= 0.001:  # primeira pincelada: a cor já fica por baixo, senão a beirada sai esbranquiçada
		for k in W * H:
			for q in 3:
				tinta[k * 4 + q] = c[q]
	_em_volta(x, z, r, func(k: int, g: float, _t: float, _u: float):
		var a := tinta[k * 4 + 3] / 255.0
		var novo := maxf(a, g * forca)
		var m := g if a > 0.3 else 1.0
		for q in 3:
			tinta[k * 4 + q] = int(lerpf(tinta[k * 4 + q], c[q], m))
		tinta[k * 4 + 3] = int(novo * 255.0))
	_suja_tinta = true


func marcar(canal: int, x: float, z: float, r: float, cor := Color.WHITE) -> void:  # 0 = francesinha, 1 = gel
	if canal == 0 and not ponta.is_equal_approx(cor):
		ponta = cor
	_em_volta(x, z, r, func(k: int, g: float, t: float, _u: float):
		if canal == 1 or t > 0.60:
			mapa[k * 4 + canal] = maxi(mapa[k * 4 + canal], int(g * 255.0)))
	_suja_tinta = true


func limpar(x: float, z: float, r: float, f: float) -> float:
	var tirou := [0.0]
	_em_volta(x, z, r, func(k: int, g: float, _t: float, _u: float):
		var q := mini(mapa[k * 4 + 2], int(g * f * 255.0))
		mapa[k * 4 + 2] -= q
		tirou[0] += q)
	if tirou[0] > 0.0:
		_suja_tinta = true
	return tirou[0] / (255.0 * W * H)


## O removedor leva tudo: cor, francesinha e gel.
func apagar(x: float, z: float, r: float, f: float) -> void:
	_em_volta(x, z, r, func(k: int, g: float, _t: float, _u: float):
		var q := int(g * f * 255.0)
		tinta[k * 4 + 3] = maxi(tinta[k * 4 + 3] - q, 0)
		mapa[k * 4] = maxi(mapa[k * 4] - q, 0)
		mapa[k * 4 + 1] = maxi(mapa[k * 4 + 1] - q, 0))
	if media(1) < 0.3:
		curado = false
		cura = 0.0
		passou = 0.0
	_suja_tinta = true


## Lixa pra frente e pra trás na ponta: cada coluna perto desce até o contorno de `f`. Devolve quanto saiu.
func lixar(x: float, z: float, anda: float, f: String) -> float:
	var total := contorno(f, 0.0)
	var cabe := minf(1.0, comprimento() / total)  # unha curta vira o mesmo formato, só que menor
	var saiu := 0.0
	var falta := 0.0
	for c in COLUNAS:
		var alvo := contorno(f, us()[c]) * cabe
		var xc := us()[c] * 0.5 * larg[FILEIRAS - 1]
		var perto := smoothstep(0.34, 0.10, absf(xc - x))
		if perto > 0.0 and z > borda[c] - 0.30:
			var d := clampf(borda[c] - alvo, 0.0, anda * 0.62 * perto)
			if d > 0.0:
				borda[c] -= d
				saiu += d
			elif borda[c] < alvo:
				borda[c] = minf(borda[c] + anda * 0.10, alvo)
		falta = maxf(falta, borda[c] - alvo)
	for c in range(1, COLUNAS - 1):  # lixa não deixa espeto: uma coluna não passa muito das vizinhas
		var alvo := contorno(f, us()[c]) * cabe
		var viz := maxf(borda[c - 1] - contorno(f, us()[c - 1]) * cabe, borda[c + 1] - contorno(f, us()[c + 1]) * cabe)
		borda[c] = minf(borda[c], alvo + maxf(viz, 0.0) + 0.012)
	for j in FILEIRAS:  # os lados afinam junto
		var quer := afinado(f, j / (FILEIRAS - 1.0))
		var d := quer - larg[j]
		larg[j] = move_toward(larg[j], quer, anda * 0.16 * maxf(absf(d) * 4.0, 0.15))
		saiu += minf(absf(d), 0.02) * 0.4
	_suja_forma = true
	return saiu


## Lixa no corpo da unha: some a emenda do tip e as ondas do material. Devolve quanto saiu.
func alisar(f: float) -> float:
	var q := minf(relevo, f)
	relevo -= q
	if relevo < 0.10:
		relevo = 0.0
		emenda = false
	return q


## O pó da lixa assenta em cima da unha.
func empoeirar(f: float) -> void:
	if media(2) < 0.01:
		po_claro = true
	for k in range(2, mapa.size(), 4):
		var v := 0.35 + 0.65 * fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
		mapa[k] = clampi(mapa[k] + int(f * v * 255.0 + 0.5), mapa[k], maxi(mapa[k], 190))
	_suja_tinta = true


## Faltando um fiapo pro formato `f`, a última lixada acerta tudo. Devolve se acertou agora.
func acabar_forma(f: String) -> bool:
	var cabe := minf(1.0, comprimento() / contorno(f, 0.0))
	var pior := 0.0
	for c in COLUNAS:
		pior = maxf(pior, absf(borda[c] - contorno(f, us()[c]) * cabe))
	for j in FILEIRAS:
		pior = maxf(pior, absf(larg[j] - afinado(f, j / (FILEIRAS - 1.0))))
	if pior < 0.0005 or pior > 0.055:
		return false
	for c in COLUNAS:
		borda[c] = contorno(f, us()[c]) * cabe
	for j in FILEIRAS:
		larg[j] = afinado(f, j / (FILEIRAS - 1.0))
	_suja_forma = true
	return true


## Puxa a ponta: a unha estica até `z`, reta, pronta pra ser lixada.
func esticar(z: float) -> bool:
	var ate := minf(z, LONGA)
	if ate <= comprimento() + 0.004:
		return false
	for c in COLUNAS:
		borda[c] = maxf(borda[c], ate - 0.03 * us()[c] * us()[c])
	for j in FILEIRAS:
		larg[j] = lerpf(larg[j], maxf(larg[j], 1.0 - 0.06 * j / (FILEIRAS - 1.0)), 0.15)
	_suja_forma = true
	return true


## Enche (ou zera) um canal inteiro, da fileira `de` pra cima: o fim do serviço, quando só falta um cantinho. Devolve se faltava.
func completar(onde_fica: String, canal: int, de: int, valor: int) -> bool:
	var a: PackedByteArray = get(onde_fica)
	var faltava := false
	for k in range(de * W * 4 + canal, a.size(), 4):
		if a[k] != valor:
			a[k] = valor
			faltava = true
	if faltava:
		set(onde_fica, a)
		_suja_tinta = true
	return faltava


func empurrar(x: float, f: float) -> float:
	var s := 0.0
	for k in CUT:
		var d := absf((k / (CUT - 1.0) * 2.0 - 1.0) * 0.5 - x)
		if d < 0.24:
			var q := minf(cuticula[k], f * (1.0 - d / 0.24))
			cuticula[k] -= q
			s += q
	if s > 0.0:
		_suja_cut = true
	return s


func tirar_pele(x: float) -> bool:
	for k in peles.size():
		if absf(peles[k] * 0.47 - x) < 0.30:
			peles.remove_at(k)
			_suja_cut = true
			return true
	return false


# --- Quanto falta ---------------------------------------------------------------------------------------------

func media(canal: int) -> float:
	var s := 0
	for k in range(canal, mapa.size(), 4):
		s += mapa[k]
	return s / (255.0 * W * H)


func cobertura() -> float:
	var s := 0
	for k in range(3, tinta.size(), 4):
		s += int(tinta[k] > 110)
	return s / float(W * H)


func cor_media() -> Color:
	var n := 0
	var s := Vector3.ZERO
	for k in range(0, tinta.size(), 28):
		if tinta[k + 3] > 110:
			s += Vector3(tinta[k], tinta[k + 1], tinta[k + 2])
			n += 1
	return Color(s.x / n / 255.0, s.y / n / 255.0, s.z / n / 255.0) if n * 28 > W * H * 4 * 0.25 else Color("#F6BFB8")


static func linha_da_ponta(u: float) -> float:  # onde começa a francesinha
	return 0.72 - 0.05 * u * u


func cobriu_ponta() -> float:
	var s := 0
	var n := 0
	for j in range(int(H * 0.66), H):
		for i in W:
			if (j + 0.5) / H > linha_da_ponta((i + 0.5) / W * 2.0 - 1.0) + 0.02:
				n += 1
				s += int(mapa[(j * W + i) * 4] > 120)
	return s / float(maxi(n, 1))


func nota_cor(alvo: UnhaViva) -> float:
	var so_base := alvo.ponta_nome != ""
	var bom := 0
	var n := 0
	var quer := alvo.cor_nome != ""
	var c := alvo.cor_media() if quer else Color.BLACK
	var r := c.r8
	var g := c.g8
	var b := c.b8
	for j in range(1, H - 1):
		if so_base and j > H * 0.68:
			break
		for i in W:
			var k := (j * W + i) * 4
			n += 1
			if quer:
				bom += int(tinta[k + 3] > 110 and absi(tinta[k] - r) + absi(tinta[k + 1] - g) + absi(tinta[k + 2] - b) < 40)
			else:
				bom += int(tinta[k + 3] < 90)
	return clampf(bom / float(n) * 1.04, 0.0, 1.0)


func nota_ponta(alvo: UnhaViva) -> float:
	if alvo.ponta_nome == "":
		return 1.0 - cobriu_ponta()
	return cobriu_ponta() * (1.0 if CabeloVivo.distancia(ponta, alvo.ponta) < 0.10 else 0.25)


func nota_forma(alvo: UnhaViva) -> float:
	var e := 0.0
	var pior := 0.0
	for c in COLUNAS:
		var d := absf(borda[c] - alvo.borda[c])
		e += d / COLUNAS
		pior = maxf(pior, d)
	for j in FILEIRAS:
		e += absf(larg[j] - alvo.larg[j]) / FILEIRAS * 1.5
	return (1.0 - smoothstep(0.035, 0.34, maxf(e, pior - 0.05))) * (1.0 - 0.30 * relevo)  # um espeto só já estraga


func nota_cuticula() -> float:
	var s := 0.0
	for v in cuticula:
		s += v / CUT
	return clampf(1.0 - s * 1.1 - peles.size() * 0.22, 0.0, 1.0)


# --- Receitas -----------------------------------------------------------------------------------------------------

## A unha do pedido, pronta.
static func pronta(f: String, cor: Color, nome := "", cor_ponta := Color.WHITE, nome_ponta := "", enf := "", gel := false) -> UnhaViva:
	var r := UnhaViva.new()
	r.forma = f
	for c in COLUNAS:
		r.borda[c] = contorno(f, us()[c])
	for j in FILEIRAS:
		r.larg[j] = afinado(f, j / (FILEIRAS - 1.0))
	r.cor_nome = nome
	r.ponta_nome = nome_ponta
	r.ponta = cor_ponta
	r.enfeite = enf
	r.quer_gel = gel
	r.curado = gel
	for k in W * H:
		if nome != "":
			r.tinta[k * 4] = cor.r8
			r.tinta[k * 4 + 1] = cor.g8
			r.tinta[k * 4 + 2] = cor.b8
			r.tinta[k * 4 + 3] = 255
		r.mapa[k * 4] = 255 if nome_ponta != "" else 0
		r.mapa[k * 4 + 1] = 255 if gel else 0
	return r


## Como ela chega: crescida e torta, suja, com a cutícula por cima.
func descuidar(rng: RandomNumberGenerator, comp: float, sujo: float, cut: float, n_peles := 0) -> void:
	var base := "quadrada" if rng.randf() < 0.5 else "redonda"
	var fase := rng.randf() * TAU
	for c in COLUNAS:
		var u := us()[c]
		borda[c] = contorno(base, u) * comp + 0.035 * sin(c * 1.9 + fase) * comp + 0.05 * u * sin(fase)
	for j in FILEIRAS:
		larg[j] = afinado(base, j / (FILEIRAS - 1.0))
	for k in CUT:
		cuticula[k] = cut * clampf(0.90 + 0.10 * sin(k * 1.1 + fase), 0.0, 1.0)
	peles.clear()
	for k in n_peles:
		peles.append([-0.92, 0.90][(k + int(fase)) % 2])
	if sujo > 0.0:
		for m in int(3 + sujo * 5.0):
			var cx := rng.randf_range(-0.9, 0.9)
			var ct := rng.randf_range(0.10, 0.98)
			var r := rng.randf_range(0.10, 0.24)
			for j in H:
				for i in W:
					var d := Vector2(((i + 0.5) / W * 2.0 - 1.0 - cx) * 0.5, (j + 0.5) / H - ct).length() / r
					if d < 1.0:
						var k := (j * W + i) * 4 + 2
						mapa[k] = maxi(mapa[k], int((1.0 - d * d) * 255.0))
	_suja_forma = true
	_suja_tinta = true
	_suja_cut = true


# --- Na tela -----------------------------------------------------------------------------------------------------------

func tudo_sujo() -> void:
	_suja_forma = true
	_suja_tinta = true
	_suja_cut = true


## Passa pra placa de vídeo o que mudou. Devolve se a forma mudou (o enfeite e a cutícula andam com ela).
func atualizar() -> bool:
	var mudou := _suja_forma
	if _suja_forma:
		_lamina(malha, 0.0, 0.055, 0.17, 0.0, 1.0, 0.0, 0.0)
		_lamina(malha_esmalte, 0.030, 0.046, 0.0, 0.045, 0.995, -0.02, 0.022)
	if _suja_cut or mudou:
		_fazer_cuticula()
	if _suja_tinta or tex_tinta == null:
		if tex_tinta == null:
			_img_tinta = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, tinta)
			_img_mapa = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, mapa)
			tex_tinta = ImageTexture.create_from_image(_img_tinta)
			tex_mapa = ImageTexture.create_from_image(_img_mapa)
		else:
			_img_tinta.set_data(W, H, false, Image.FORMAT_RGBA8, tinta)
			_img_mapa.set_data(W, H, false, Image.FORMAT_RGBA8, mapa)
			tex_tinta.update(_img_tinta)
			tex_mapa.update(_img_mapa)
	_suja_forma = false
	_suja_tinta = false
	_suja_cut = false
	return mudou


## A chapinha curva, com a beirada descendo até o dedo: a mesma conta da `lamina` do Duet.
func _lamina(m: ArrayMesh, sobe: float, esp: float, fundo: float, t0: float, t1: float, largo: float, domo: float) -> void:
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	var baixo := PackedVector3Array()
	for j in FILEIRAS:
		var v := j / (FILEIRAS - 1.0)
		var t := lerpf(t0, t1, v)
		var l := 0.5 * largura(t)
		for c in COLUNAS:
			var u := us()[c]
			var z0 := inicio_z(u)
			var z := z0 + (borda[c] - z0) * t
			var x := u * l
			var n := normal(x, z)
			var y := alto(x, z)
			var b := domo * clampf(1.0 - u * u, 0.0, 1.0) * sqrt(clampf(4.0 * v * (1.0 - v), 0.0, 1.0))
			P.append(Vector3(x * (1.0 + largo), y + b, -z) + n * sobe)
			baixo.append(Vector3(x * (1.0 + largo), y - maxf(fundo - esp, 0.0) * clampf((0.72 - t) / 0.25, 0.0, 1.0), -z) + n * (sobe - esp))
			N.append(n)
			T.append_array([1.0, 0.0, 0.0, 1.0])
			U.append(Vector2((u + 1.0) * 0.5, t))
	for j in FILEIRAS - 1:
		for c in COLUNAS - 1:
			var a := j * COLUNAS + c
			I.append_array([a, a + COLUNAS + 1, a + 1, a, a + COLUNAS, a + COLUNAS + 1])
	# a volta toda, com a quina própria
	var anel := PackedInt32Array()
	for c in COLUNAS:
		anel.append(c)
	for j in range(1, FILEIRAS):
		anel.append(j * COLUNAS + COLUNAS - 1)
	for c in range(COLUNAS - 2, -1, -1):
		anel.append((FILEIRAS - 1) * COLUNAS + c)
	for j in range(FILEIRAS - 2, 0, -1):
		anel.append(j * COLUNAS)
	var q := anel.size()
	var base := P.size()
	for k in q:
		var antes := P[anel[(k + q - 1) % q]]
		var depois := P[anel[(k + 1) % q]]
		var n := (depois - antes).cross(Vector3.UP).normalized()
		if n.dot(P[anel[k]] - Vector3(0, 0, -comprimento() * 0.5)) < 0.0:
			n = -n
		for lado in 2:
			P.append(P[anel[k]] if lado == 0 else baixo[anel[k]])
			N.append((n + Vector3(0, 0.7 if lado == 0 else 0.0, 0)).normalized())
			T.append_array([1.0, 0.0, 0.0, 1.0])
			U.append(U[anel[k]])
	for k in q:
		var a := base + k * 2
		var b := base + ((k + 1) % q) * 2
		I.append_array([a, b, b + 1, a, b + 1, a + 1])
	_por(m, P, N, U, I, T)


static func _por(m: ArrayMesh, P: PackedVector3Array, N: PackedVector3Array, U: PackedVector2Array, I: PackedInt32Array, T := PackedFloat32Array(), C := PackedColorArray()) -> void:
	m.clear_surfaces()
	if I.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = P
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_INDEX] = I
	if not T.is_empty():
		a[Mesh.ARRAY_TANGENT] = T
	if not C.is_empty():
		a[Mesh.ARRAY_COLOR] = C
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


## A pele por cima da base da unha, gordinha, com a beirada torta; e as pelinhas soltas dos cantos.
func _fazer_cuticula() -> void:
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	var C := PackedColorArray()  # rosada na beirada, da cor do dedo atrás
	const ROSA := Color(1.0, 0.86, 0.84)
	var tem := 0.0
	for v in cuticula:
		tem = maxf(tem, v)
	if tem > 0.04:
		const LINHAS := [[-0.24, -0.20, 0.70], [-0.13, -0.035, 0.88], [-0.04, 0.030, 0.97], [0.30, 0.060, 1.0], [0.62, 0.068, 1.0], [0.88, 0.050, 1.0], [1.0, 0.004, 1.0]]  # [o quanto avança, altura, largura]
		var w := CUT * 2 - 1
		for l: Array in LINHAS:
			for c in w:
				var k := c / 2.0
				var v := lerpf(cuticula[int(k)], cuticula[mini(int(k) + 1, CUT - 1)], smoothstep(0.0, 1.0, k - int(k)))
				var u := (c / (w - 1.0) * 2.0 - 1.0)
				v *= 1.0 - 0.62 * pow(absf(u), 3.0)  # meia-lua: nos cantos ela já some na pele
				var z0 := inicio_z(u)
				var z: float = l[0] if l[0] < 0.0 else (z0 * minf(l[0] * 2.2, 1.0) + v * AVANCO * l[0])
				var x := u * 0.525 * float(l[2])
				P.append(Vector3(x, alto(minf(absf(x), 0.5), maxf(z, 0.0)) + float(l[1]) * (1.0 if l[0] < 0.0 else smoothstep(0.0, 0.5, v)) - 0.10 * pow(absf(u), 5.0), -z))
				U.append(Vector2.ZERO)
				C.append(Color.WHITE.lerp(ROSA, smoothstep(0.0, 0.9, float(l[0]))))
		for j in LINHAS.size():
			for c in w:
				var i := j * w + c
				var du := P[j * w + mini(c + 1, w - 1)] - P[j * w + maxi(c - 1, 0)]
				var dv := P[mini(j + 1, LINHAS.size() - 1) * w + c] - P[maxi(j - 1, 0) * w + c]
				var atras := clampf(1.0 - (float(LINHAS[j][0]) + 0.04) / 0.34, 0.0, 1.0)  # lá atrás a luz é a do dedo: não aparece emenda
				N.append(du.cross(dv).normalized().lerp(normal(P[i].x, 0.0), atras).normalized())
				if j < LINHAS.size() - 1 and c < w - 1:
					I.append_array([i, i + w + 1, i + 1, i, i + w, i + w + 1])
	for lado in peles:  # cada pelinha é um cone curvo apontando pra fora
		var x := lado * 0.47
		var raiz := Vector3(x, alto(x, 0.2) + 0.02, -inicio_z(lado) - 0.02)
		var fim := raiz + Vector3(signf(lado) * 0.06, 0.13, -0.17)
		var eixo := (fim - raiz).normalized()
		var a := eixo.cross(Vector3.UP).normalized()
		var b := a.cross(eixo)
		var i0 := P.size()
		for k in 7:
			var g := TAU * k / 7.0
			var d := a * cos(g) + b * sin(g)
			P.append(raiz + d * 0.042)
			N.append(d)
			U.append(Vector2.ZERO)
			C.append(ROSA)
		P.append(fim)
		N.append(eixo)
		U.append(Vector2.ZERO)
		C.append(ROSA)
		for k in 7:
			I.append_array([i0 + k, i0 + 7, i0 + (k + 1) % 7])
			I.append_array([i0 + k, i0 + (k + 1) % 7, i0 + 7])
	_por(malha_cuticula, P, N, U, I, PackedFloat32Array(), C)


## A malha do enfeite, com os materiais dela.
static func malha_enfeite(id: String) -> Mesh:
	if _enfeites.is_empty():
		var v := Visuais.modelo("oficina", "unhas_enfeites", "", Vector3.ONE, {"cru": true})
		for e: String in ENFEITES:
			var m := (v.find_child(e, true, false) as MeshInstance3D).mesh
			if COR_ENFEITE.has(e):  # a parte pintada vem toda vermelha do modelo
				m = m.duplicate() as ArrayMesh
				var mat := m.surface_get_material(0).duplicate() as StandardMaterial3D
				mat.albedo_color = Color(COR_ENFEITE[e])
				m.surface_set_material(0, mat)
			_enfeites[e] = m
		v.free()
	return _enfeites.get(id)
