class_name TrajePecas
extends RefCounted
## O desenho das peças do provador de cosplay e do camarim de moda: cada feitio vira uma malha por osso (tronco, braços, pernas,
## cabeça), com a cor nos vértices e a matéria de cada pedaço no UV, igual ao FigurinoPecas (que continua dono das roupas do
## guarda-roupa; daqui ele é só chamado). Medidas do corpo adulto em repouso, braços abertos: chão em y 0, perna até 0,35 (x ±0,145),
## quadril 0,31 a 0,38 (meia largura 0,265, z de -0,285 a 0,185), ombro 0,60, braço no eixo x de 0,2 a 0,67 (y 0,503), cabeça de 0,6 a
## 1,175 com o rosto em z 0,28.

const CZ := -0.05  # o meio do tronco
const MAO := Vector3(0.60, 0.50, 0.03)
const DO_FIGURINO := ["camiseta", "polo", "xadrez", "moletom", "time", "agasalho", "social", "jaqueta", "jaleco", "havaiana", "terno", "smoking", "macacao"]  # o colete é daqui mesmo
const CHAPEUS := ["gorro", "fones", "gatinho", "boina", "quepe", "palha", "mago", "cartola"]

static var _prontas := {}

var _st := {}
var _s: SurfaceTool
var _m := Roupa.ALGODAO
var c: Array = []


## {osso: ArrayMesh} do feitio com estas cores.
static func malhas(feitio: String, cores: Array, p: Dictionary = {}) -> Dictionary:
	var k := "%s|%s|%s" % [feitio, cores, p]
	if not _prontas.has(k):
		var t := TrajePecas.new()
		t.c = cores.map(func(h): return Color(str(h)))
		while t.c.size() < 3:
			t.c.append(t.c[-1] if t.c.size() > 0 else Color.WHITE)
		t._fazer(feitio, p)
		var r := {}
		for osso: String in t._st:
			var m := (t._st[osso] as SurfaceTool).commit()
			if m.get_surface_count() > 0:
				r[osso] = FigurinoPecas._acabar(m, osso != "head")
		_prontas[k] = r
	return _prontas[k]


# --- Ferramentas ------------------------------------------------------------------------------------

func em(osso: String, materia := -1) -> void:
	if not _st.has(osso):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[osso] = st
	_s = _st[osso]
	de(materia if materia >= 0 else _m)


func de(materia: int) -> void:
	_m = materia
	if _s != null:
		_s.set_uv(Vector2(materia, 0))


func cx(x: float, y: float, z: float, w: float, h: float, d: float, cor: Color, giro := Vector3.ZERO) -> void:
	if giro == Vector3.ZERO:
		Fachada._caixa(_s, Vector3(x, y, z), Vector3(w, h, d), cor)
	else:
		Fachada._caixa(_s, Vector3.ZERO, Vector3(w, h, d), cor, Transform3D(Basis.from_euler(giro * PI / 180.0), Vector3(x, y, z)))


func bola(p: Vector3, r: float, cor: Color) -> void:
	Fachada._bolha(_s, p, r, cor)


const LADOS := 20
var canto := 0.46  # entre o círculo (1) e o quadrado (0)

## Contorno de canto redondo: meia largura hx, meia fundura hz, em volta de (x0, z0).
static func _volta(k: int, hx: float, hz: float, e := 0.46) -> Vector2:
	var a := TAU * k / LADOS
	return Vector2(signf(cos(a)) * pow(absf(cos(a)), e) * hx, signf(sin(a)) * pow(absf(sin(a)), e) * hz)


## Pano em volta de um eixo: níveis [ao longo, meia largura, meia fundura, desvio z]. eixo "y" (tronco, perna, saia) ou "x" (braço).
## `listra` pinta uma face sim, outra não (prega). `dentro` mostra o avesso (saia, manga larga).
func pano(niveis: Array, cor: Color, x0 := 0.0, eixo := "y", listra: Variant = null, dentro := true, prega := 0.0) -> void:
	for n in niveis.size() - 1:
		var a: Array = niveis[n]
		var b: Array = niveis[n + 1]
		for k in LADOS:
			var q: Array = []
			var nn: Array = []
			for par: Array in [[a, k], [b, k], [b, k + 1], [a, k + 1]]:
				var l: Array = par[0]
				var fora := 1.0 + (prega * float(n + int(par[0] == b)) / niveis.size() if int(par[1]) % 2 == 0 else 0.0)
				var v := _volta(par[1], l[1] * fora, l[2] * fora, canto)
				var cz: float = l[3] if l.size() > 3 else 0.0
				var d := Vector2(v.x / maxf(l[1], 0.01), v.y / maxf(l[2], 0.01)).normalized()
				if eixo == "y":
					q.append(Vector3(x0 + v.x, l[0], cz + v.y))
					nn.append(Vector3(d.x, 0, d.y))
				else:  # braço: a largura é a altura
					q.append(Vector3(l[0], MAO.y + x0 + v.x, cz + v.y))
					nn.append(Vector3(0, d.x, d.y))
			var tom: Color = cor if listra == null or k % 2 == 0 else listra
			_lado(q, nn, tom, 1.0)
			if dentro:
				_lado(q, nn, tom.darkened(0.25), -1.0)


func _lado(q: Array, nn: Array, cor: Color, vira: float) -> void:
	var certo: bool = (Vector3(q[1]) - q[0]).cross(Vector3(q[2]) - q[0]).dot(nn[0]) < 0.0
	for i: int in ([0, 1, 2, 0, 2, 3] if certo == (vira > 0.0) else [0, 2, 1, 0, 3, 2]):
		_s.set_color(cor)
		_s.set_normal(Vector3(nn[i]) * vira)
		_s.add_vertex(q[i])


## Tampa do pano (ombro, sola).
func tampa(y: float, hx: float, hz: float, cz: float, cor: Color, x0 := 0.0, pra_cima := true) -> void:
	var p: Array = []
	for k in LADOS:
		var v := _volta(k, hx, hz)
		p.append(Vector3(x0 + v.x, y, cz + v.y))
	if not pra_cima:
		p.reverse()
	Fachada._face(_s, p, cor)


func quad(p: Array, cor: Color) -> void:
	FigurinoPecas._quad(_s, p, cor)


func tri(a: Vector3, b: Vector3, d: Vector3, cor: Color) -> void:
	FigurinoPecas._tri(_s, a, b, d, cor)


func tira(a: Vector3, b: Vector3, larg: float, cor: Color) -> void:
	FigurinoPecas._tira(_s, a, b, larg, cor)


func estrela(p: Vector3, r: float, cor: Color) -> void:
	FigurinoPecas._estrela(_s, p, r, cor)


func disco(p: Vector3, r: float, esp: float, cor: Color, eixo := Vector3.BACK) -> void:
	FigurinoPecas._disco(_s, p, r, esp, cor, eixo)


## Haste redonda de a até b.
func haste(a: Vector3, b: Vector3, r: float, cor: Color, r2 := -1.0) -> void:
	r2 = r if r2 < 0.0 else r2
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for k in 8:
		var a1 := TAU * k / 8.0
		var a2 := TAU * (k + 1) / 8.0
		var n1 := u * cos(a1) + v * sin(a1)
		var n2 := u * cos(a2) + v * sin(a2)
		_lado([a + n1 * r, b + n1 * r2, b + n2 * r2, a + n2 * r], [n1, n1, n2, n2], cor, 1.0)


const CORTE := [[0.604, 0.19, 0.165], [0.57, 0.228, 0.200], [0.44, 0.242, 0.216], [0.38, 0.268, 0.246], [0.28, 0.276, 0.254], [0.0, 0.276, 0.254]]

## Meia largura e meia fundura do tronco na altura y.
static func corte(y: float) -> Vector2:
	for k in CORTE.size() - 1:
		if y >= float(CORTE[k + 1][0]):
			var t := clampf((y - float(CORTE[k][0])) / (float(CORTE[k + 1][0]) - float(CORTE[k][0])), 0.0, 1.0)
			return Vector2(lerpf(CORTE[k][1], CORTE[k + 1][1], t), lerpf(CORTE[k][2], CORTE[k + 1][2], t))
	return Vector2(0.276, 0.254)


## O tronco coberto até `y0`. folga: quanto passa do corpo.
func tronco(cor: Color, y0 := 0.29, folga := 0.012, abre := 0.0) -> void:
	em("torso")
	canto = 0.30
	var n := []
	for y: float in [0.604, 0.57, 0.44, 0.38, 0.28]:
		if y > y0 + 0.01:
			n.append([y, corte(y).x + folga, corte(y).y + folga, CZ])
	n.append([y0, corte(y0).x + folga + abre, corte(y0).y + folga + abre, CZ])
	pano(n, cor)
	tampa(0.604, 0.19 + folga, 0.165 + folga, CZ, cor)
	canto = 0.46


## Faixa em volta do tronco, de y1 (cima) a y0, colada no corte do corpo.
func anel(y1: float, y0: float, cor: Color, folga := 0.016, abre := 0.0) -> void:
	canto = 0.30
	var n := []
	for y: float in [y1, 0.57, 0.44, 0.38, 0.28, y0]:
		if y <= y1 and y >= y0:
			var f := folga + abre * (y1 - y) / maxf(y1 - y0, 0.001)
			n.append([y, corte(y).x + f, corte(y).y + f, CZ])
	pano(n, cor)
	canto = 0.46


## Frente do peito (z) na altura y, com folga.
func peito(y: float, folga := 0.016) -> float:
	return CZ + corte(y).y + folga


## Um lado da frente do casaco aberto: da gola até y0, entre a beirada de dentro e a lateral.
func frente(s: float, dentro: float, dentro_b: float, y0: float, cor: Color, folga := 0.026, abre := 0.0) -> void:
	var ys := [0.606, 0.57, 0.50, 0.44, 0.38, maxf(y0, 0.28)] + ([y0] if y0 < 0.27 else [])
	var ant := []
	for y: float in ys:
		var t: float = (0.606 - y) / (0.606 - y0)
		var ab := abre * clampf((0.38 - y) / maxf(0.38 - y0, 0.01), 0.0, 1.0)
		var z := peito(y, folga) + ab - (0.02 if y > 0.6 else 0.0)
		var fora: float = corte(y).x + folga + ab
		var l := [Vector3(s * lerpf(dentro, dentro_b, t), y, z), Vector3(s * (fora - 0.045), y, z - 0.006), Vector3(s * fora, y, z - 0.075)]
		if not ant.is_empty():
			for k in 2:
				quad([ant[k], ant[k + 1], l[k + 1], l[k]], cor)
		ant = l


## Mangas: "longa", "larga", "bufante", "curta" (a do corpo já serve), "punho" (longa com punho de outra cor).
func mangas(tipo: String, cor: Color, punho: Color) -> void:
	for s in [-1.0, 1.0]:
		em("arm-left" if s > 0 else "arm-right")
		match tipo:
			"longa", "punho":
				pano([[s * 0.20, 0.112, 0.112, -0.02], [s * 0.34, 0.149, 0.140], [s * 0.505, 0.150, 0.160]], cor, 0.0, "x")
				if tipo == "punho":
					pano([[s * 0.47, 0.155, 0.166], [s * 0.525, 0.157, 0.168]], punho, 0.0, "x")
			"larga":
				pano([[s * 0.19, 0.115, 0.118, -0.02], [s * 0.34, 0.165, 0.165], [s * 0.52, 0.215, 0.225]], cor, 0.0, "x")
				pano([[s * 0.50, 0.214, 0.224], [s * 0.53, 0.220, 0.230]], punho, 0.0, "x")
			"bufante":
				pano([[s * 0.19, 0.11, 0.112, -0.02], [s * 0.27, 0.185, 0.175], [s * 0.37, 0.185, 0.178], [s * 0.43, 0.150, 0.155]], cor, 0.0, "x", null, true, 0.05)
				pano([[s * 0.42, 0.153, 0.160], [s * 0.45, 0.153, 0.160]], punho, 0.0, "x")


func saia(y0: float, hx: float, cor: Color, topo := 0.385, listra: Variant = null, prega := 0.0, cintura := 0.292) -> void:
	em("torso")
	var hz := hx - 0.03
	var n := [[topo, cintura, cintura - 0.03, CZ]]
	for k in 3:
		var t := (k + 1) / 3.0
		n.append([lerpf(topo, y0, t), lerpf(cintura, hx, pow(t, 0.75)), lerpf(cintura - 0.03, hz, pow(t, 0.75)), CZ])
	canto = 0.33
	pano(n, cor, 0.0, "y", listra, true, prega)
	canto = 0.46


func cinto(cor: Color, y := 0.375, h := 0.04, fivela: Variant = null, folga := 0.030) -> void:
	em("torso")
	anel(y + h / 2, y - h / 2, cor, folga)
	if fivela != null:
		var m := _m
		de(Roupa.METAL)
		cx(0, y, peito(y, folga + 0.006), 0.075, h + 0.022, 0.018, fivela)
		de(m)


func pernas_de(cor: Color, y0: float, folga := 0.012, abre := 0.0) -> void:
	for s in [-1.0, 1.0]:
		em("leg-left" if s > 0 else "leg-right")
		pano([[0.37, 0.118 + folga, 0.190 + folga, -0.045], [0.25, 0.120 + folga, 0.180 + folga, -0.040], [y0, 0.124 + folga + abre, 0.180 + folga + abre, -0.035]], cor, s * 0.143)


## Sapato: a forma do pé, com sola.
func pe(cor: Color, sola: Color, alto := 0.11, grossa := 0.035) -> void:
	for s in [-1.0, 1.0]:
		em("leg-left" if s > 0 else "leg-right")
		pano([[alto, 0.128, 0.170, -0.045], [alto * 0.6, 0.138, 0.205, -0.02], [grossa * 0.8, 0.140, 0.212, -0.015]], cor, s * 0.145)
		tampa(alto, 0.128, 0.170, -0.045, cor.darkened(0.2), s * 0.145)
		pano([[grossa, 0.146, 0.220, -0.013], [-0.004, 0.146, 0.220, -0.013]], sola, s * 0.145)
		tampa(grossa, 0.146, 0.220, -0.013, sola, s * 0.145)


func cano(y1: float, y0: float, cor: Color, folga := 0.02) -> void:
	for s in [-1.0, 1.0]:
		em("leg-left" if s > 0 else "leg-right")
		pano([[y1, 0.128 + folga, 0.172 + folga, -0.042], [y0, 0.126 + folga, 0.166 + folga, -0.042]], cor, s * 0.145)


## Passa a desenhar nesta perna e devolve o meio dela.
func perna(s: float) -> float:
	em("leg-left" if s > 0 else "leg-right")
	return s * 0.145


## Aro em volta da cabeça, por cima do cabelo.
func aro(y1: float, y0: float, cor: Color, hx := 0.374, hz := 0.376, cz := 0.0) -> void:
	em("head")
	pano([[y1, hx, hz, cz], [y0, hx + 0.004, hz + 0.004, cz]], cor)


func gola(cor: Color) -> void:
	em("torso")
	for s in [-1.0, 1.0]:
		quad([Vector3(s * 0.005, 0.545, 0.180), Vector3(s * 0.025, 0.612, 0.135), Vector3(s * 0.150, 0.612, 0.105), Vector3(s * 0.105, 0.525, 0.184)], cor)
	pano([[0.628, 0.150, 0.125, -0.03], [0.598, 0.185, 0.160, -0.04]], cor)


func lapelas(cor: Color, folga := 0.030) -> void:
	em("torso")
	for s in [-1.0, 1.0]:
		quad([Vector3(s * 0.075, 0.612, 0.125), Vector3(s * 0.170, 0.610, 0.100), Vector3(s * 0.185, 0.505, peito(0.505, folga)), Vector3(s * 0.090, 0.530, peito(0.53, folga))], cor)
		quad([Vector3(s * 0.090, 0.530, peito(0.53, folga)), Vector3(s * 0.185, 0.505, peito(0.505, folga)), Vector3(s * 0.140, 0.475, peito(0.475, folga)), Vector3(s * 0.065, 0.36, peito(0.36, folga))], cor)
	pano([[0.632, 0.150, 0.125, -0.04], [0.598, 0.195, 0.165, -0.05]], cor)


# --- As peças ---------------------------------------------------------------------------------------

func _fazer(f: String, p: Dictionary) -> void:
	var a: Color = c[0]
	var b: Color = c[1]
	var d: Color = c[2]
	if DO_FIGURINO.has(f):
		em("torso", int(FigurinoPecas.DE_QUE.get(f, Roupa.ALGODAO)))
		var base := c.slice(1) if f not in ["jaqueta"] else [c[0], c[1], c[2]]
		FigurinoPecas._desenhar(_s, {"feitio": f, "numero": p.get("numero", 10)}, base + [d, d, d], a if f != "jaqueta" else d)
		mangas(str(p.get("manga", "")), a, b)
		return
	if CHAPEUS.has(f):  # desenhados com o zero no topo da cabeça: sobem e alargam pro cabelo caber
		em("head", int(FigurinoPecas.DE_QUE.get(f, Roupa.ALGODAO)))
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		t.set_uv(Vector2(_m, 0))
		FigurinoPecas._desenhar(t, {"feitio": f}, c, a)
		var l: float = {"gorro": 1.20, "boina": 1.22, "quepe": 1.24, "cartola": 1.26, "mago": 1.24}.get(f, 1.14)
		_s.append_from(t.commit(), 0, Transform3D(Basis.from_scale(Vector3(l, 1.0, l)), Vector3(0, {"fones": 1.21, "gatinho": 1.21, "gorro": 1.17, "boina": 1.17, "quepe": 1.18, "cartola": 1.17, "mago": 1.17}.get(f, 1.13), 0.012)))
		return
	var nome := "_f_" + f
	if has_method(nome):
		call(nome, a, b, d, p)
	else:
		push_error("TrajePecas: feitio desconhecido " + f)


# tronco -------------------------------------------------------------

func _f_camisa(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # lisa: o que muda é a manga e o enfeite
	_m = int(p.get("materia", Roupa.ALGODAO))
	tronco(a, float(p.get("y0", 0.29)))
	match str(p.get("enfeite", "")):
		"gola":
			gola(b)
		"botoes":
			for y in [0.34, 0.42, 0.50]:
				cx(0, y, peito(y), 0.022, 0.022, 0.012, b)
			gola(a.lightened(0.15))
		"listras":
			for y in [0.33, 0.40, 0.47, 0.54]:
				anel(y + 0.015, y - 0.015, b)
		"babado":
			for k in 3:
				anel(0.588 - k * 0.045, 0.535 - k * 0.045, b if k % 2 == 0 else a.darkened(0.06), 0.014, 0.022)
		"laco":
			for s in [-1.0, 1.0]:
				quad([Vector3(s * 0.01, 0.53, 0.208), Vector3(s * 0.12, 0.58, 0.200), Vector3(s * 0.12, 0.49, 0.206), Vector3(s * 0.01, 0.51, 0.208)], b)
				tira(Vector3(s * 0.015, 0.515, 0.206), Vector3(s * 0.06, 0.40, 0.222), 0.035, b.darkened(0.08))
			cx(0, 0.52, 0.205, 0.035, 0.045, 0.02, b.darkened(0.15))
		"raio":
			quad([Vector3(0.03, 0.55, 0.184), Vector3(-0.07, 0.43, 0.196), Vector3(0.0, 0.43, 0.196), Vector3(0.06, 0.55, 0.184)], b)
			quad([Vector3(0.0, 0.45, 0.196), Vector3(-0.04, 0.32, 0.228), Vector3(0.08, 0.46, 0.194), Vector3(0.05, 0.46, 0.194)], b)
		"estrela":
			estrela(Vector3(0, 0.45, 0.200), 0.085, b)
		"pixel":  # coração de blocos
			for q in [[-1, 1], [1, 1], [-2, 1], [2, 1], [-2, 0], [-1, 0], [0, 0], [1, 0], [2, 0], [-1, -1], [0, -1], [1, -1], [0, -2]]:
				cx(q[0] * 0.026, 0.455 + q[1] * 0.026, peito(0.455 + q[1] * 0.026) + 0.004, 0.026, 0.026, 0.012, b)
		"flores":
			var k := 0
			for q in [Vector2(-0.14, 0.52), Vector2(0.13, 0.49), Vector2(-0.05, 0.43), Vector2(0.17, 0.37), Vector2(-0.17, 0.36), Vector2(0.04, 0.33)]:
				FigurinoPecas._flor(_s, Vector3(q.x, q.y, peito(q.y) + 0.004), 0.030, [b, d][k % 2], Color("#FFE9A8"), 1.0)
				k += 1
		"faixa":
			tira(Vector3(-0.17, 0.585, 0.165), Vector3(0.22, 0.31, 0.215), 0.07, b)
			de(Roupa.METAL)
			disco(Vector3(0.19, 0.345, 0.222), 0.03, 0.02, d)
		"rede":
			for s in [-1.0, 1.0]:
				for k in 4:
					tira(Vector3(-0.17 * s + k * 0.075 * s, 0.57, peito(0.57)), Vector3(-0.05 * s + k * 0.075 * s, 0.42, peito(0.42, 0.018)), 0.009, b)
		"ziper":
			de(Roupa.METAL)
			for y: float in [0.33, 0.41, 0.49, 0.56]:
				cx(0, y, peito(y), 0.014, 0.085, 0.010, b)
			cx(0, 0.55, 0.176, 0.024, 0.035, 0.014, d)
	_m = int(p.get("materia", Roupa.ALGODAO))
	mangas(str(p.get("manga", "")), p.get("cor_manga", a) if p.get("cor_manga") is Color else (b if p.get("raglan", false) else a), b)


func _f_quimono(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	tronco(a, 0.25, 0.022, 0.02)
	for s in [-1.0, 1.0]:  # as golas que se cruzam
		tira(Vector3(s * 0.13, 0.608, 0.135), Vector3(s * 0.10, 0.56, peito(0.57, 0.030)), 0.055, b)
		tira(Vector3(s * 0.11, 0.575, peito(0.57, 0.030)), Vector3(-s * 0.09, 0.36, peito(0.36, 0.034 + (0.006 if s > 0 else 0.0))), 0.055, b)
	tri(Vector3(-0.085, 0.585, peito(0.57, 0.024)), Vector3(0.085, 0.585, peito(0.57, 0.024)), Vector3(0, 0.49, peito(0.49, 0.026)), b.lightened(0.25))
	cinto(d, 0.37, 0.075, null, 0.040)
	if p.get("no", true):
		cx(0, 0.37, 0.250, 0.09, 0.06, 0.03, d.darkened(0.12))
		for s in [-1.0, 1.0]:
			tira(Vector3(s * 0.02, 0.35, 0.262), Vector3(s * 0.06, 0.22, 0.276), 0.035, d.darkened(0.06))
	mangas(str(p.get("manga", "larga")), a, b)


func _f_haori(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # casaco aberto por cima de outra camisa, com barra de ondas
	tronco(d, 0.30, 0.006)
	em("torso")
	costas(0.15, a, 0.030, 0.05)
	for s in [-1.0, 1.0]:
		frente(s, 0.10, 0.13, 0.15, a, 0.030, 0.05)
		tira(Vector3(s * 0.10, 0.602, 0.145), Vector3(s * 0.118, 0.38, peito(0.38, 0.036)), 0.035, b)
		tira(Vector3(s * 0.118, 0.38, peito(0.38, 0.036)), Vector3(s * 0.135, 0.15, peito(0.28, 0.088)), 0.035, b)
		for k in 3:
			tri(Vector3(s * (0.160 + k * 0.055), 0.15, peito(0.28, 0.088)), Vector3(s * (0.215 + k * 0.055), 0.15, peito(0.28, 0.086)), Vector3(s * (0.188 + k * 0.052), 0.215, peito(0.28, 0.074)), b)
	mangas("larga", a, b)


## As costas e os lados do casaco aberto na frente.
func costas(y0: float, cor: Color, folga := 0.026, abre := 0.0) -> void:
	var n := []
	for y: float in [0.606, 0.57, 0.44, 0.38, maxf(y0, 0.28)] + ([y0] if y0 < 0.27 else []):
		var ab := abre * clampf((0.38 - y) / maxf(0.38 - y0, 0.01), 0.0, 1.0)
		n.append([y, corte(y).x + folga + ab, corte(y).y + folga + ab])
	for i in n.size() - 1:
		for k in LADOS:
			var q: Array = []
			var nn: Array = []
			for par: Array in [[n[i], k], [n[i + 1], k], [n[i + 1], k + 1], [n[i], k + 1]]:
				var v := _volta(par[1], par[0][1], par[0][2], 0.30)
				q.append(Vector3(v.x, par[0][0], minf(CZ + v.y, CZ + float(par[0][2]) - 0.072)))
				nn.append(Vector3(v.x, 0, v.y).normalized())
			if absf(Vector3(q[1]).z - Vector3(q[2]).z) < 0.0001 and Vector3(q[1]).z > 0.0:
				continue
			_lado(q, nn, cor, 1.0)
			_lado(q, nn, cor.darkened(0.25), -1.0)


func _f_marinheiro(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # blusa com gola quadrada e laço
	tronco(a)
	_gola_marinheira(b, a)
	for s in [-1.0, 1.0]:
		quad([Vector3(s * 0.01, 0.455, 0.208), Vector3(s * 0.085, 0.49, 0.206), Vector3(s * 0.085, 0.42, 0.208), Vector3(s * 0.01, 0.44, 0.210)], d)
		tira(Vector3(s * 0.012, 0.445, 0.208), Vector3(s * 0.045, 0.35, 0.230), 0.03, d.darkened(0.08))
	cx(0, 0.45, 0.205, 0.03, 0.035, 0.02, d.darkened(0.15))
	mangas(str(p.get("manga", "punho")), a, b)


func _gola_marinheira(cor: Color, risca: Color) -> void:
	em("torso")
	for s in [-1.0, 1.0]:
		quad([Vector3(s * 0.05, 0.615, 0.135), Vector3(s * 0.215, 0.612, 0.10), Vector3(s * 0.190, 0.555, peito(0.57, 0.022)), Vector3(s * 0.055, 0.565, peito(0.57, 0.022))], cor)
		quad([Vector3(s * 0.055, 0.565, peito(0.57, 0.022)), Vector3(s * 0.190, 0.555, peito(0.57, 0.022)), Vector3(s * 0.165, 0.505, peito(0.505, 0.022)), Vector3(0, 0.45, peito(0.45, 0.022))], cor)
		tira(Vector3(s * 0.160, 0.520, peito(0.52, 0.027)), Vector3(s * 0.01, 0.470, peito(0.47, 0.027)), 0.010, risca)
	quad([Vector3(-0.19, 0.609, 0.06), Vector3(0.19, 0.609, 0.06), Vector3(0.20, 0.609, -0.25), Vector3(-0.20, 0.609, -0.25)], cor)
	quad([Vector3(-0.20, 0.609, -0.25), Vector3(0.20, 0.609, -0.25), Vector3(0.20, 0.44, -0.290), Vector3(-0.20, 0.44, -0.290)], cor)
	cx(0, 0.47, -0.290, 0.36, 0.010, 0.008, risca)


func _f_vestido(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.ALGODAO))
	tronco(a, 0.36)
	var y0 := float(p.get("y0", 0.16))
	var largo := float(p.get("largo", 0.37))
	saia(y0, largo, a, 0.40, b if p.get("prega_cor", false) else null, float(p.get("prega", 0.04)), 0.290)
	match str(p.get("enfeite", "")):
		"camadas":
			saia(lerpf(y0, 0.38, 0.45), largo - 0.015, b, 0.40, null, 0.06, 0.300)
			cinto(d, 0.395, 0.035)
		"avental":
			em("torso")
			quad([Vector3(-0.14, 0.39, 0.235), Vector3(0.14, 0.39, 0.235), Vector3(0.19, y0 + 0.03, largo - 0.045), Vector3(-0.19, y0 + 0.03, largo - 0.045)], b)
			quad([Vector3(-0.10, 0.57, peito(0.57, 0.020)), Vector3(0.10, 0.57, peito(0.57, 0.020)), Vector3(0.12, 0.40, peito(0.42, 0.030)), Vector3(-0.12, 0.40, peito(0.42, 0.030))], b)
			cinto(b, 0.395, 0.035)
		"fenda":
			em("torso")
			quad([Vector3(-0.055, 0.575, peito(0.57, 0.020)), Vector3(0.055, 0.575, peito(0.57, 0.020)), Vector3(0.035, 0.40, peito(0.42, 0.026)), Vector3(-0.035, 0.40, peito(0.42, 0.026))], b)
			cinto(d, 0.395, 0.03, d)
		"brilho":
			em("torso", Roupa.METAL)
			for k in 26:
				var g := k * 2.4
				var y := lerpf(0.55, y0 + 0.05, fmod(k * 0.618, 1.0))
				var r := 0.232 if y > 0.40 else lerpf(0.262, largo - 0.03, pow((0.40 - y) / (0.40 - y0), 0.75)) + 0.012
				cx(sin(g) * (r + 0.02), y, CZ + cos(g) * r, 0.014, 0.014, 0.014, b, Vector3(0, rad_to_deg(g), 45))
			cinto(d, 0.395, 0.022)
		"flores":
			em("torso")
			for k in 9:
				var g := (k - 4) * 0.34
				FigurinoPecas._flor(_s, Vector3(sin(g) * (largo - 0.02), y0 + 0.05 + 0.03 * (k % 2), CZ + cos(g) * (largo - 0.02) + 0.012), 0.032, [b, d][k % 2], Color("#FFE9A8"), 1.0)
			cinto(b, 0.395, 0.03)
		"laco":
			cinto(b, 0.395, 0.045)
			em("torso")
			for s in [-1.0, 1.0]:  # laçarote nas costas
				quad([Vector3(s * 0.01, 0.40, -0.315), Vector3(s * 0.17, 0.46, -0.325), Vector3(s * 0.17, 0.34, -0.325), Vector3(s * 0.01, 0.38, -0.315)], b)
				tira(Vector3(s * 0.02, 0.38, -0.318), Vector3(s * 0.08, 0.20, -0.35), 0.05, b.darkened(0.06))
		"bolinhas":
			em("torso")
			for k in 22:
				var g := k * 2.1
				var y := lerpf(0.54, y0 + 0.03, fmod(k * 0.382, 1.0))
				var r := 0.222 if y > 0.40 else lerpf(0.258, largo - 0.03, pow((0.40 - y) / (0.40 - y0), 0.75)) + 0.008
				bola(Vector3(sin(g) * (r + 0.012), y, CZ + cos(g) * r), 0.014, b)
			cinto(b, 0.395, 0.03)
		_:
			cinto(b, 0.395, 0.035)
	if p.get("gola", "") == "marinheira":
		_gola_marinheira(b, a)
	elif p.get("gola", "") == "gola":
		gola(b)
	elif p.get("gola", "") == "alta":
		em("torso")
		pano([[0.655, 0.155, 0.135, -0.03], [0.59, 0.20, 0.17, -0.04]], b)
	mangas(str(p.get("manga", "")), a, b)


func _f_casaco(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # sobretudo, capa de chuva, casaco de comandante
	_m = int(p.get("materia", Roupa.LA))
	var y0 := float(p.get("y0", 0.10))
	tronco(d, 0.30, 0.004)
	em("torso")
	if p.get("fechado", false):
		tronco(a, y0, 0.026, 0.05)
		for y: float in [0.33, 0.41, 0.49, 0.56]:
			cx(0, y, peito(y, 0.028), 0.010, 0.085, 0.010, a.darkened(0.3))
		for y in [0.34, 0.42, 0.50]:
			for s in [-1.0, 1.0]:
				cx(s * 0.06, y, peito(y, 0.032), 0.026, 0.026, 0.014, b)
	else:
		costas(y0, a, 0.030, 0.05)
		for s in [-1.0, 1.0]:
			frente(s, 0.10, 0.12, y0, a, 0.030, 0.05)
			tira(Vector3(s * 0.11, 0.42, peito(0.42, 0.036)), Vector3(s * 0.115, 0.28, peito(0.28, 0.056)), 0.022, b)
			tira(Vector3(s * 0.115, 0.28, peito(0.28, 0.056)), Vector3(s * 0.125, y0, peito(0.28, 0.088)), 0.022, b)
	lapelas(a.darkened(0.18), 0.036)
	match str(p.get("gola", "")):
		"alta":
			for s in [-1.0, 1.0]:
				quad([Vector3(s * 0.10, 0.60, 0.15), Vector3(s * 0.235, 0.60, 0.02), Vector3(s * 0.275, 0.74, 0.02), Vector3(s * 0.17, 0.70, 0.17)], a.darkened(0.1))
			quad([Vector3(-0.235, 0.60, 0.02), Vector3(-0.20, 0.60, -0.23), Vector3(-0.23, 0.74, -0.26), Vector3(-0.275, 0.74, 0.02)], a.darkened(0.1))
			quad([Vector3(0.235, 0.60, 0.02), Vector3(0.20, 0.60, -0.23), Vector3(0.23, 0.74, -0.26), Vector3(0.275, 0.74, 0.02)], a.darkened(0.1))
			quad([Vector3(-0.20, 0.60, -0.23), Vector3(0.20, 0.60, -0.23), Vector3(0.23, 0.74, -0.26), Vector3(-0.23, 0.74, -0.26)], a.darkened(0.1))
		"pelo":
			for k in 11:
				var g := PI * (0.06 + 0.088 * k) + PI
				bola(Vector3(cos(g) * 0.235, 0.60, -0.02 + sin(g) * 0.20), 0.062, b)
			for s in [-1.0, 1.0]:
				bola(Vector3(s * 0.19, 0.585, 0.09), 0.058, b)
				bola(Vector3(s * 0.13, 0.545, 0.15), 0.05, b)
	if p.get("dragona", false):
		de(Roupa.METAL)
		for s in [-1.0, 1.0]:
			cx(s * 0.21, 0.615, -0.04, 0.11, 0.022, 0.16, b)
			for k in 4:
				cx(s * 0.27, 0.585, -0.10 + k * 0.04, 0.014, 0.05, 0.016, b)
		de(Roupa.LA)
	mangas("punho", a, b)


func _f_armadura(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # de espuma pintada: peitoral, ombreiras e saiote de placas
	tronco(d, 0.30, 0.006)
	em("torso", Roupa.LISO)
	anel(0.600, 0.38, a, 0.030)
	canto = 0.30
	tampa(0.600, corte(0.60).x + 0.03, corte(0.60).y + 0.03, CZ, a)
	canto = 0.46
	for y: float in [0.41, 0.46, 0.51, 0.555]:
		cx(0, y, peito(y, 0.032), 0.024, 0.052, 0.012, b)
	for s in [-1.0, 1.0]:
		tira(Vector3(s * 0.03, 0.555, peito(0.555, 0.036)), Vector3(s * 0.19, 0.50, peito(0.50, 0.036)), 0.016, b)
	match str(p.get("sinal", "")):
		"estrela": estrela(Vector3(0, 0.475, peito(0.475, 0.046)), 0.055, d)
		"gema":
			disco(Vector3(0, 0.50, peito(0.50, 0.040)), 0.042, 0.02, b)
			bola(Vector3(0, 0.50, peito(0.50, 0.050)), 0.030, d)
		"sol":
			for k in 8:
				cx(cos(TAU * k / 8.0) * 0.055, 0.485 + sin(TAU * k / 8.0) * 0.055, peito(0.485, 0.042), 0.016, 0.035, 0.012, b, Vector3(0, 0, 360.0 * k / 8.0 + 90))
			disco(Vector3(0, 0.485, peito(0.485, 0.044)), 0.035, 0.02, b)
	cinto(b, 0.375, 0.04, d, 0.042)
	for k in 7:
		var g := (k - 3) * 0.52
		cx(sin(g) * 0.302, 0.29, CZ + cos(g) * 0.276, 0.115, 0.15, 0.020, a if k % 2 == 0 else a.darkened(0.12), Vector3(-9 * cos(g), rad_to_deg(g), 9 * sin(g)))
	for s in [-1.0, 1.0]:
		em("arm-left" if s > 0 else "arm-right", Roupa.LISO)
		for k in (3 if p.get("grande", false) else 2):
			pano([[s * (0.17 + k * 0.055), 0.155 - k * 0.008, 0.160 - k * 0.006, -0.01], [s * (0.25 + k * 0.055), 0.180 - k * 0.010, 0.185 - k * 0.010, -0.01]], a if k % 2 == 0 else b, 0.01, "x")
		if p.get("grande", false):
			haste(Vector3(s * 0.22, 0.66, -0.01), Vector3(s * 0.20, 0.79, -0.01), 0.035, b, 0.004)
		pano([[s * 0.40, 0.158, 0.168], [s * 0.53, 0.152, 0.166]], a, 0.0, "x")


func _f_gibao(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # couro de aventureiro por cima da camisa
	tronco(d, 0.34, 0.006)
	mangas("longa", d, d)
	_m = Roupa.COURO
	tronco(a, 0.22, 0.024, 0.035)
	em("torso", Roupa.COURO)
	tri(Vector3(-0.09, 0.585, peito(0.57, 0.028)), Vector3(0.09, 0.585, peito(0.57, 0.028)), Vector3(0, 0.45, peito(0.45, 0.028)), d)
	for y in [0.48, 0.52, 0.56]:
		cx(0, y, peito(y, 0.032), (y - 0.42) * 0.85, 0.008, 0.008, b)
	cinto(b, 0.365, 0.05, Color("#D9B25A"), 0.045)
	tira(Vector3(-0.17, 0.60, 0.16), Vector3(0.22, 0.38, peito(0.38, 0.036)), 0.045, b)
	cx(-0.20, 0.30, 0.16, 0.09, 0.10, 0.07, b.darkened(0.08))
	for s in [-1.0, 1.0]:
		em("arm-left" if s > 0 else "arm-right", Roupa.COURO)
		pano([[s * 0.19, 0.135, 0.135, -0.015], [s * 0.28, 0.165, 0.160, -0.01]], a, 0.01, "x")
		pano([[s * 0.43, 0.157, 0.166], [s * 0.53, 0.155, 0.166]], b, 0.0, "x")


func _f_piloto(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # macacão de painéis: piloto de robô, astronauta, cyber
	_m = Roupa.MALHA
	tronco(a, 0.28, 0.014)
	em("torso")
	quad([Vector3(-0.10, 0.575, peito(0.57, 0.020)), Vector3(0.10, 0.575, peito(0.57, 0.020)), Vector3(0.065, 0.44, peito(0.44, 0.020)), Vector3(-0.065, 0.44, peito(0.44, 0.020))], b)
	quad([Vector3(-0.065, 0.44, peito(0.44, 0.020)), Vector3(0.065, 0.44, peito(0.44, 0.020)), Vector3(0.05, 0.36, peito(0.37, 0.020)), Vector3(-0.05, 0.36, peito(0.37, 0.020))], b)
	for s in [-1.0, 1.0]:
		cx(s * 0.250, 0.43, CZ, 0.030, 0.24, 0.20, b)
		de(Roupa.LISO)
		tira(Vector3(s * 0.108, 0.575, peito(0.57, 0.026)), Vector3(s * 0.068, 0.44, peito(0.44, 0.026)), 0.014, d)
		tira(Vector3(s * 0.068, 0.44, peito(0.44, 0.026)), Vector3(s * 0.052, 0.36, peito(0.37, 0.026)), 0.014, d)
		de(Roupa.MALHA)
	de(Roupa.METAL)
	pano([[0.645, 0.165, 0.145, -0.03], [0.595, 0.195, 0.170, -0.04]], b.darkened(0.15))
	de(Roupa.LISO)
	disco(Vector3(0, 0.49, 0.198), 0.038, 0.02, d)
	de(Roupa.MALHA)
	mangas("longa", a, b)
	for s in [-1.0, 1.0]:
		em("arm-left" if s > 0 else "arm-right", Roupa.LISO)
		pano([[s * 0.33, 0.155, 0.150], [s * 0.35, 0.157, 0.153]], d, 0.0, "x")
		if p.get("ombro", false):
			em("arm-left" if s > 0 else "arm-right", Roupa.METAL)
			cx(s * 0.25, 0.66, -0.01, 0.16, 0.05, 0.22, b, Vector3(0, 0, -s * 12))
			cx(s * 0.25, 0.69, -0.01, 0.10, 0.02, 0.14, d, Vector3(0, 0, -s * 12))


func _f_tunica(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # mago, curandeiro, sacerdotisa: até o chão, mangas largas
	tronco(a, 0.36, 0.016)
	saia(float(p.get("y0", 0.05)), 0.345, a, 0.40, null, 0.03, 0.294)
	em("torso")
	quad([Vector3(-0.055, 0.56, peito(0.56, 0.026)), Vector3(0.055, 0.56, peito(0.56, 0.026)), Vector3(0.055, 0.40, peito(0.40, 0.034)), Vector3(-0.055, 0.40, peito(0.40, 0.034))], b)
	quad([Vector3(-0.055, 0.40, 0.232), Vector3(0.055, 0.40, 0.232), Vector3(0.095, 0.07, 0.315), Vector3(-0.095, 0.07, 0.315)], b)
	for k in 3:
		estrela(Vector3(0, 0.33 - k * 0.09, 0.255 + k * 0.024), 0.026, d)
	anel(0.600, 0.545, b, 0.020, 0.02)
	cinto(d, 0.395, 0.03)
	mangas("larga", a, b)


func _f_corpete(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # blusa por baixo, corpete amarrado
	tronco(b, 0.36, 0.010)
	anel(0.592, 0.545, b.lightened(0.1), 0.014, 0.018)
	mangas(str(p.get("manga", "bufante")), b, a)
	em("torso", int(p.get("materia", Roupa.COURO)))
	anel(0.515, 0.32, a, 0.022)
	for k in 4:
		cx(0, 0.36 + k * 0.042, peito(0.36 + k * 0.042, 0.028), 0.075, 0.008, 0.008, d, Vector3(0, 0, 18 if k % 2 == 0 else -18))


func _f_jaqueta_couro(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.COURO))
	tronco(d, 0.30, 0.004)
	em("torso")
	costas(0.29, a)
	for s in [-1.0, 1.0]:
		frente(s, 0.085, 0.075, 0.29, a)
		cx(s * 0.15, 0.36, peito(0.36, 0.030), 0.09, 0.010, 0.012, b, Vector3(0, 0, -s * 14))
	lapelas(a.darkened(0.2), 0.040)
	de(Roupa.METAL)
	tira(Vector3(0.078, 0.44, peito(0.44, 0.034)), Vector3(0.075, 0.29, peito(0.33, 0.034)), 0.012, b)
	if p.get("tachas", false):
		for s in [-1.0, 1.0]:
			for k in 3:
				bola(Vector3(s * (0.12 + k * 0.035), 0.612, -0.02), 0.014, b)
	de(int(p.get("materia", Roupa.COURO)))
	mangas("punho", a, a.darkened(0.15))


func _f_regata(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # sem manga: ombro de fora
	em("torso", int(p.get("materia", Roupa.MALHA)))
	var y0 := float(p.get("y0", 0.29))
	anel(0.565, y0, a, 0.012)
	for s in [-1.0, 1.0]:
		tira(Vector3(s * 0.12, 0.555, peito(0.57, 0.012)), Vector3(s * 0.11, 0.612, 0.10), 0.055, a)
		cx(s * 0.11, 0.609, -0.07, 0.055, 0.012, 0.34, a)
		tira(Vector3(s * 0.11, 0.612, -0.235), Vector3(s * 0.12, 0.555, -0.262), 0.055, a)
	if p.get("risca", true):
		anel(0.40, 0.37, b, 0.017)
	if p.get("numero", 0) > 0:
		FigurinoPecas._numero(_s, int(p["numero"]), 0.475, 0.188, 1.0, d)


func _f_blazer(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = Roupa.LA
	_f_jaqueta_couro(a, d, b, {"materia": Roupa.LA})
	em("torso", Roupa.LA)
	for y in [0.35, 0.41]:
		cx(0.03, y, peito(y, 0.046), 0.024, 0.024, 0.012, d)
	cx(0.155, 0.505, 0.178, 0.06, 0.022, 0.014, d)
	if p.get("escudo", false):
		disco(Vector3(0.15, 0.47, 0.186), 0.034, 0.014, d)
		estrela(Vector3(0.15, 0.47, 0.197), 0.022, b)


func _f_colete(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # colete com relógio de corrente, por cima da camisa
	tronco(a, 0.30, 0.008)
	mangas("longa", a, a)
	gola(a)
	em("torso", Roupa.LA)
	costas(0.30, b.darkened(0.10))
	for s in [-1.0, 1.0]:
		frente(s, 0.16, 0.004, 0.44, b)
		frente(s, 0.05, 0.004, 0.30, b, 0.028)
	for y in [0.33, 0.38, 0.43]:
		cx(0.02, y, peito(y, 0.040), 0.022, 0.022, 0.012, cor4())
	for s in [-1.0, 1.0]:
		quad([Vector3(s * 0.006, 0.552, 0.205), Vector3(s * 0.070, 0.578, 0.200), Vector3(s * 0.070, 0.508, 0.202), Vector3(s * 0.006, 0.532, 0.205)], d)
	cx(0, 0.542, 0.204, 0.026, 0.034, 0.02, d.darkened(0.15))
	de(Roupa.METAL)
	for k in 6:
		cx(0.04 + k * 0.022, 0.375 - sin(PI * k / 5.0) * 0.028, peito(0.36, 0.042), 0.018, 0.011, 0.009, cor4())


func cor4() -> Color:
	return c[3] if c.size() > 3 else Color("#E0B14A")


func _f_cardiga(a: Color, b: Color, d: Color, _p: Dictionary) -> void:
	_m = Roupa.MALHA
	_f_jaqueta_couro(a, a, b, {"materia": Roupa.MALHA})
	em("torso", Roupa.MALHA)
	for y in [0.35, 0.41, 0.47]:
		cx(-0.075, y, peito(y, 0.045), 0.024, 0.024, 0.014, d)


func _f_colar_placas(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # traje de ídolo: jaquetinha com ombro e fitas
	tronco(a, 0.36, 0.014)
	mangas("bufante", a, d)
	em("torso")
	quad([Vector3(-0.09, 0.575, peito(0.57, 0.020)), Vector3(0.09, 0.575, peito(0.57, 0.020)), Vector3(0.06, 0.40, peito(0.42, 0.024)), Vector3(-0.06, 0.40, peito(0.42, 0.024))], b)
	de(Roupa.METAL)
	for k in 3:
		for s in [-1.0, 1.0]:
			cx(s * 0.075, 0.43 + k * 0.05, peito(0.43 + k * 0.05, 0.026), 0.02, 0.02, 0.014, d)
		tira(Vector3(-0.075, 0.432 + k * 0.05, peito(0.43 + k * 0.05, 0.028)), Vector3(0.075, 0.428 + k * 0.05, peito(0.43 + k * 0.05, 0.028)), 0.010, d)
	de(Roupa.ALGODAO)
	cinto(b, 0.385, 0.04, d)


# pernas -------------------------------------------------------------

func _f_calca(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.ALGODAO))
	var y0 := float(p.get("y0", 0.075))
	pernas_de(a, y0, float(p.get("folga", 0.012)), float(p.get("abre", 0.0)))
	for s: float in [-1.0, 1.0]:
		var x := perna(s)
		match str(p.get("enfeite", "")):
			"vinco": cx(x, 0.21, 0.160, 0.010, 0.26, 0.010, a.lightened(0.14))
			"bolsos":
				cx(x + s * 0.135, 0.22, -0.03, 0.035, 0.10, 0.13, a.darkened(0.1))
				cx(x + s * 0.150, 0.26, -0.03, 0.014, 0.025, 0.14, b)
			"listra":
				for k in int(p.get("n", 2)):
					cx(x + s * 0.134, 0.22, -0.06 + k * 0.035, 0.012, 0.28, 0.016, b)
			"rasgo":
				cx(x, 0.20, 0.150, 0.10, 0.045, 0.012, d)
				cx(x, 0.20, 0.158, 0.11, 0.008, 0.006, a.lightened(0.3))
			"barra": pano([[y0 + 0.045, 0.140 + float(p.get("abre", 0.0)), 0.196 + float(p.get("abre", 0.0)), -0.035], [y0 - 0.004, 0.142 + float(p.get("abre", 0.0)), 0.198 + float(p.get("abre", 0.0)), -0.035]], b, x)
			"remendo": cx(x + s * 0.02, 0.17, 0.155, 0.08, 0.07, 0.012, b if s > 0 else d)
			"luz":
				de(Roupa.LISO)
				cx(x + s * 0.132, 0.21, -0.03, 0.012, 0.25, 0.018, b)
				cx(x, 0.145, 0.158, 0.16, 0.012, 0.010, b)


func _f_hakama(a: Color, b: Color, _d: Color, _p: Dictionary) -> void:  # calça-saia larga de pregas
	pernas_de(a, 0.055, 0.02, 0.055)
	for _s2: float in [-1.0, 1.0]:
		var x := perna(_s2)
		for k in 3:
			cx(x + (k - 1) * 0.07, 0.20, 0.190 - absf(k - 1) * 0.02, 0.010, 0.28, 0.012, a.darkened(0.22), Vector3(-9, 0, 0))
	cinto(b, 0.365, 0.05, null, 0.022)


func _f_saia(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.ALGODAO))
	var y0 := float(p.get("y0", 0.19))
	var largo := float(p.get("largo", 0.35))
	saia(y0, largo, a, 0.37, a.darkened(0.14) if p.get("pregas", false) else null, float(p.get("prega", 0.03)), 0.296)
	match str(p.get("enfeite", "")):
		"barra": saia(y0 - 0.004, largo + 0.006, b, y0 + 0.035, null, float(p.get("prega", 0.03)), largo - 0.008)
		"xadrez":
			em("torso")
			canto = 0.33
			for k in 3:
				var t := (k + 0.6) / 3.0
				var r := lerpf(0.298, largo, pow(t, 0.75)) + 0.004
				pano([[lerpf(0.37, y0, t) + 0.006, r, r - 0.03, CZ], [lerpf(0.37, y0, t) - 0.006, r + 0.002, r - 0.028, CZ]], b)
			canto = 0.46
		"tule":
			saia(y0 - 0.02, largo + 0.03, b, 0.36, null, 0.10, 0.290)
	cinto(d, 0.372, 0.03, null, 0.026)


func _f_tanga(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # saiote de placas de couro com pano na frente
	_m = Roupa.COURO
	pernas_de(d, 0.08, 0.008)
	cinto(b, 0.365, 0.05, Color("#D9B25A"), 0.034)
	em("torso", Roupa.COURO)
	for k in 9:
		var g := (k - 4) * 0.62
		cx(sin(g) * 0.298, 0.265, CZ + cos(g) * 0.272, 0.11, 0.17, 0.018, a if k % 2 == 0 else a.darkened(0.14), Vector3(-7 * cos(g), rad_to_deg(g), 7 * sin(g)))


# pés ----------------------------------------------------------------

func _f_tenis(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.ALGODAO))
	pe(a, d, float(p.get("alto", 0.115)), float(p.get("sola", 0.038)))
	for s: float in [-1.0, 1.0]:
		var x := perna(s)
		cx(x, 0.078, 0.150, 0.17, 0.045, 0.09, d.darkened(0.03) if p.get("bico", false) else a.lightened(0.06))
		cx(x + s * 0.136, 0.072, -0.02, 0.014, 0.03, 0.15, b, Vector3(18, 0, 0))
		for k in 3:
			cx(x, 0.108 + k * 0.004, 0.100 - k * 0.035, 0.10, 0.010, 0.012, b)
		if p.get("luz", false):
			de(Roupa.LISO)
			cx(x, 0.020, -0.013, 0.298, 0.012, 0.446, b)
			de(Roupa.ALGODAO)


func _f_bota(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.COURO))
	var alto := float(p.get("alto", 0.20))
	pe(a, d, 0.11, float(p.get("sola", 0.035)))
	cano(alto, 0.08, a)
	for s: float in [-1.0, 1.0]:
		var x := perna(s)
		match str(p.get("enfeite", "")):
			"dobra": pano([[alto + 0.012, 0.160, 0.206, -0.042], [alto - 0.045, 0.158, 0.202, -0.042]], b, x)
			"cadarco":
				for k in 4:
					cx(x, 0.10 + k * (alto - 0.10) / 4.0, 0.158, 0.085, 0.009, 0.012, b)
			"fivela":
				for y in [0.11, alto - 0.03]:
					pano([[y + 0.014, 0.152, 0.197, -0.042], [y - 0.014, 0.152, 0.197, -0.042]], b, x)
					de(Roupa.METAL)
					cx(x + s * 0.15, y, 0.03, 0.014, 0.04, 0.045, Color("#D9B25A"))
					de(Roupa.COURO)
			"placa":
				de(Roupa.LISO)
				quad([Vector3(x - 0.10, alto + 0.03, 0.155), Vector3(x + 0.10, alto + 0.03, 0.155), Vector3(x + 0.075, 0.09, 0.175), Vector3(x - 0.075, 0.09, 0.175)], b)
				cx(x, 0.07, 0.155, 0.20, 0.05, 0.10, b)
				bola(Vector3(x, alto + 0.01, 0.160), 0.034, d.lightened(0.3))
				de(Roupa.COURO)
			"luz":
				de(Roupa.LISO)
				pano([[alto - 0.02, 0.150, 0.195, -0.042], [alto - 0.035, 0.150, 0.195, -0.042]], b, x)
				cx(x, 0.14, 0.160, 0.016, 0.10, 0.010, b)
				de(Roupa.COURO)
			"asa":
				for k in 3:
					quad([Vector3(x + s * 0.15, 0.12 + k * 0.03, -0.03), Vector3(x + s * 0.17, 0.15 + k * 0.035, -0.20 - k * 0.02), Vector3(x + s * 0.17, 0.12 + k * 0.035, -0.19 - k * 0.02), Vector3(x + s * 0.15, 0.09 + k * 0.03, -0.03)], b)


func _f_sapato(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = int(p.get("materia", Roupa.COURO))
	pe(a, d, 0.085, 0.022)
	for s: float in [-1.0, 1.0]:
		var x := perna(s)
		if p.get("salto", false):
			cx(x, 0.018, -0.17, 0.09, 0.05, 0.08, d)
		match str(p.get("enfeite", "")):
			"cadarco":
				for k in 2:
					cx(x, 0.090 + k * 0.004, 0.085 - k * 0.035, 0.07, 0.008, 0.010, b)
			"fivela":
				de(Roupa.METAL)
				cx(x, 0.090, 0.085, 0.07, 0.014, 0.05, b)
			"laco":
				for l in [-1.0, 1.0]:
					quad([Vector3(x, 0.098, 0.12), Vector3(x + l * 0.055, 0.118, 0.13), Vector3(x + l * 0.055, 0.085, 0.145), Vector3(x, 0.092, 0.135)], b)
				cx(x, 0.098, 0.13, 0.022, 0.022, 0.022, b.darkened(0.15))
			"brilho":
				de(Roupa.METAL)
				for k in 5:
					cx(x - 0.08 + k * 0.04, 0.080, 0.158 - absf(k - 2) * 0.01, 0.014, 0.014, 0.014, b, Vector3(0, 45, 45))
			"tira": cx(x, 0.095, 0.02, 0.27, 0.016, 0.04, b)


func _f_sandalia(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = Roupa.COURO
	for s: float in [-1.0, 1.0]:
		var x := perna(s)
		pano([[0.018, 0.140, 0.212, -0.013], [-0.004, 0.140, 0.212, -0.013]], a, x)
		tampa(0.018, 0.140, 0.212, -0.013, a, x)
		if p.get("dente", false):  # tamanco de madeira com dois dentes
			for z in [-0.10, 0.08]:
				cx(x, 0.012, z, 0.25, 0.034, 0.05, a.darkened(0.15))
		for l in [-1.0, 1.0]:
			tira(Vector3(x, 0.085, 0.185), Vector3(x + l * 0.125, 0.075, 0.03), 0.030, b)
			cx(x + l * 0.130, 0.055, 0.03, 0.016, 0.06, 0.035, b)
		if p.get("cano", false):
			for y in [0.13, 0.19]:
				pano([[y + 0.012, 0.136, 0.180, -0.042], [y - 0.012, 0.136, 0.180, -0.042]], b, x)
		if p.get("meia", false):
			pano([[0.16, 0.132, 0.176, -0.042], [0.03, 0.136, 0.205, -0.02]], d, x)
			tampa(0.10, 0.10, 0.16, 0.0, d, x)


# cabeça -------------------------------------------------------------

func _f_espetos(a: Color, _b: Color, _d: Color, p: Dictionary) -> void:  # a peruca de ponta de desenho animado: a base é um corte rente da mesma cor
	em("head", Roupa.LISO)
	var alto := float(p.get("alto", 0.26))
	var pra_cima := float(p.get("sobe", 0.35))
	for fila in 4:
		var n: int = [7, 10, 11, 12][fila]
		for k in n:
			var g := TAU * (k + 0.5 * (fila % 2)) / n
			if fila == 3 and sin(g) > 0.35:  # no rosto não
				continue
			var q := _volta(0, 0.0, 0.0)
			var raio: float = [0.10, 0.22, 0.31, 0.33][fila]
			q = Vector2(cos(g) * raio, sin(g) * raio)
			var y: float = [1.20, 1.19, 1.14, 0.98][fila]
			var de_ := Vector3(q.x, y, q.y - 0.01)
			var dir := Vector3(cos(g), [3.0, 1.1, 0.35, -0.15][fila] + pra_cima, sin(g) * 0.9 - 0.15).normalized()
			var l := alto * (0.85 + 0.3 * absf(sin(k * 2.3 + fila)))
			if fila == 2 and sin(g) > 0.6:  # a franja cai pra frente em pontas
				dir = Vector3(cos(g) * 0.9, -0.9, 0.55).normalized()
				l = 0.15
				de_.z = 0.30
			haste(de_, de_ + dir * l, 0.105, a.darkened(0.05 * (k % 3)), 0.004)

func _f_testeira(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # faixa na testa; placa = a chapinha lisa
	_m = Roupa.ALGODAO
	aro(1.075, 1.005, a)
	em("head")
	for s in [-1.0, 1.0]:  # as pontas do nó atrás
		quad([Vector3(s * 0.01, 1.04, -0.37), Vector3(s * 0.05, 1.05, -0.37), Vector3(s * 0.16, 0.80, -0.47), Vector3(s * 0.08, 0.78, -0.47)], a.darkened(0.08))
	if p.get("placa", false):
		de(Roupa.METAL)
		for k in 3:
			cx((k - 1) * 0.085, 1.04, 0.384 - absf(k - 1) * 0.006, 0.09, 0.066, 0.014, b, Vector3(0, (k - 1) * 9, 0))
		for s in [-1.0, 1.0]:
			bola(Vector3(s * 0.105, 1.04, 0.386), 0.010, b.darkened(0.3))
		cx(0, 1.04, 0.394, 0.05, 0.010, 0.006, d, Vector3(0, 0, 35))
		cx(0, 1.04, 0.394, 0.05, 0.010, 0.006, d, Vector3(0, 0, -35))
	elif p.get("risca", true):
		aro(1.050, 1.030, b, 0.378, 0.380)


func _f_bandana(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # pano amarrado na cabeça toda
	em("head", Roupa.ALGODAO)
	pano([[1.300, 0.140, 0.140, 0.0], [1.275, 0.300, 0.302, 0.0], [1.19, 0.385, 0.387, 0.0], [1.02, 0.408, 0.410, 0.0]], a)
	tampa(1.300, 0.140, 0.140, 0.0, a)
	aro(1.045, 1.000, b, 0.412, 0.414)
	em("head")
	for k in 7:
		var g := k * 0.9
		cx(signf(cos(g)) * 0.394, 1.10 + 0.05 * sin(k * 2.0), sin(g) * 0.24, 0.012, 0.034, 0.034, d, Vector3(45, 0, 0))
	for s in [-1.0, 1.0]:
		quad([Vector3(0.39, 1.02, -0.16), Vector3(0.43, 1.03, -0.13), Vector3(0.49 + s * 0.03, 0.80, -0.20), Vector3(0.44 + s * 0.03, 0.80, -0.24)], a.darkened(0.1))


func _f_tiara(a: Color, b: Color, _d: Color, p: Dictionary) -> void:
	em("head", Roupa.METAL)
	aro(1.065, 1.035, a)
	em("head")
	match str(p.get("tipo", "gema")):
		"gema":
			for s in [-1.0, 1.0]:
				tri(Vector3(s * 0.02, 1.05, 0.384), Vector3(s * 0.17, 1.05, 0.380), Vector3(s * 0.05, 1.12, 0.384), a)
			tri(Vector3(-0.05, 1.05, 0.388), Vector3(0.05, 1.05, 0.388), Vector3(0, 1.17, 0.386), a)
			de(Roupa.LISO)
			bola(Vector3(0, 1.065, 0.392), 0.030, b)
		"coroa":
			for k in 10:
				var q := _volta(k * 2, 0.374, 0.376)
				haste(Vector3(q.x, 1.06, q.y), Vector3(q.x * 1.02, 1.16 + 0.03 * (k % 2), q.y * 1.02), 0.042, a, 0.008)
				if k % 2 == 1:
					de(Roupa.LISO)
					bola(Vector3(q.x * 1.02, 1.19, q.y * 1.02), 0.022, b)
					de(Roupa.METAL)
		"chifre":
			for s in [-1.0, 1.0]:
				haste(Vector3(s * 0.22, 1.10, 0.08), Vector3(s * 0.32, 1.26, 0.10), 0.052, b, 0.036)
				haste(Vector3(s * 0.32, 1.26, 0.10), Vector3(s * 0.29, 1.42, 0.14), 0.036, b.lightened(0.1), 0.004)
		"antena":
			de(Roupa.LISO)
			for s in [-1.0, 1.0]:
				cx(s * 0.375, 1.06, 0.0, 0.05, 0.11, 0.14, a)
				haste(Vector3(s * 0.40, 1.08, -0.02), Vector3(s * 0.47, 1.36, -0.10), 0.014, a, 0.008)
				bola(Vector3(s * 0.47, 1.36, -0.10), 0.030, b)
		"aureola":
			em("head", Roupa.LISO)
			for k in 20:
				var g := TAU * k / 20.0
				cx(cos(g) * 0.24, 1.42, sin(g) * 0.24 - 0.02, 0.03, 0.026, 0.078, b, Vector3(0, -rad_to_deg(g), 0))


func _f_flores(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # coroa de flores
	em("head", Roupa.ALGODAO)
	aro(1.085, 1.050, Color("#5E8F4E"), 0.374, 0.376)
	em("head")
	for k in 12:
		var q := _volta(k * LADOS / 12, 0.376, 0.380)
		var cor: Color = [a, b, d][k % 3]
		for j in 5:
			bola(Vector3(q.x + cos(TAU * j / 5.0) * 0.030, 1.07 + sin(TAU * j / 5.0) * 0.030, q.y), 0.024, cor)
		bola(Vector3(q.x * 1.05, 1.07, q.y * 1.05), 0.018, Color("#FFE08A"))


func _f_elmo(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("head", Roupa.LISO)
	pano([[1.315, 0.120, 0.130, 0.0], [1.285, 0.280, 0.292, 0.0], [1.19, 0.385, 0.387, 0.0], [1.03, 0.408, 0.410, 0.0]], a)
	tampa(1.315, 0.120, 0.130, 0.0, a)
	aro(1.055, 1.005, b, 0.412, 0.414)
	em("head")
	quad([Vector3(-0.028, 1.03, 0.416), Vector3(0.028, 1.03, 0.416), Vector3(0.020, 0.86, 0.380), Vector3(-0.020, 0.86, 0.380)], b)
	for s in [-1.0, 1.0]:  # as abas do rosto
		quad([Vector3(s * 0.405, 1.02, 0.10), Vector3(s * 0.405, 1.02, -0.16), Vector3(s * 0.40, 0.74, -0.10), Vector3(s * 0.385, 0.70, 0.12)], a.darkened(0.08))
	match str(p.get("tipo", "pluma")):
		"pluma":
			em("head", Roupa.MALHA)
			for k in 7:
				bola(Vector3(0, 1.35 + 0.05 * sin(k * 0.52), 0.16 - k * 0.075), 0.072 - absf(k - 3) * 0.006, d)
		"asa":
			for s in [-1.0, 1.0]:
				for k in 3:
					quad([Vector3(s * 0.40, 1.06 + k * 0.03, 0.06), Vector3(s * 0.52, 1.20 + k * 0.07, -0.16), Vector3(s * 0.50, 1.13 + k * 0.07, -0.18), Vector3(s * 0.40, 1.00 + k * 0.03, -0.02)], d)
		"chifre":
			for s in [-1.0, 1.0]:
				haste(Vector3(s * 0.34, 1.13, 0.0), Vector3(s * 0.54, 1.22, 0.02), 0.06, d, 0.042)
				haste(Vector3(s * 0.54, 1.22, 0.02), Vector3(s * 0.57, 1.42, 0.05), 0.042, d.lightened(0.1), 0.004)


func _f_pirata(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # tricórnio com pena
	em("head", Roupa.LA)
	pano([[1.30, 0.14, 0.13, -0.02], [1.27, 0.25, 0.23, -0.02], [1.10, 0.400, 0.380, -0.02]], a)
	tampa(1.30, 0.14, 0.13, -0.02, a)
	var n := 24
	for k in n:  # a aba que levanta em três pontas
		var q: Array = []
		for par in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 1]]:
			var g: float = TAU * par[0] / n
			var ponta := 0.5 + 0.5 * cos(3.0 * (g - PI / 2.0))
			var r := 0.37 if par[1] == 0 else lerpf(0.47, 0.66, ponta)
			q.append(Vector3(cos(g) * r, 1.10 if par[1] == 0 else lerpf(1.34, 1.14, ponta), sin(g) * r - 0.02))
		quad(q, a)
		quad([q[3], q[2], Vector3(q[2]) + Vector3(0, 0.022, 0), Vector3(q[3]) + Vector3(0, 0.022, 0)], b)
	em("head", Roupa.MALHA)
	for k in 5:
		bola(Vector3(0.38 + k * 0.012, 1.26 + k * 0.055, -0.06 - k * 0.045), 0.060 - k * 0.006, d)


func _f_aba_larga(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # chapéu de praia, caubói, detetive
	em("head", int(p.get("materia", Roupa.ALGODAO)))
	var r := float(p.get("aba", 0.62))
	pano([[1.36, 0.160, 0.170, 0.0], [1.34, 0.300, 0.302, 0.0], [1.10, 0.395, 0.397, 0.0]], a)
	tampa(1.36, 0.160, 0.170, 0.0, a)
	var cai := float(p.get("cai", 0.05))
	pano([[1.115, 0.370, 0.372, 0.0], [1.10, lerpf(0.37, r, 0.6), lerpf(0.35, r, 0.6), -0.02], [1.10 - cai, r, r - 0.02, -0.02]], a)
	pano([[1.17, 0.376, 0.378, 0.0], [1.11, 0.402, 0.404, 0.0]], b)
	if p.get("flor", false):
		for k in 5:
			bola(Vector3(0.33 + cos(TAU * k / 5.0) * 0.03, 1.15 + sin(TAU * k / 5.0) * 0.04, 0.20), 0.034, d)


func _f_bone(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("head", Roupa.ALGODAO)
	pano([[1.305, 0.130, 0.130, 0.0], [1.28, 0.280, 0.282, 0.0], [1.19, 0.382, 0.384, 0.0], [1.03, 0.408, 0.410, 0.0]], a)
	tampa(1.305, 0.130, 0.130, 0.0, a)
	var vira := -1.0 if p.get("pra_tras", false) else 1.0
	for k in 8:
		var g1 := PI * (0.16 + 0.68 * k / 8.0)
		var g2 := PI * (0.16 + 0.68 * (k + 1) / 8.0)
		var q: Array = []
		for par in [[g1, 0.37], [g2, 0.37], [g2, 0.62], [g1, 0.62]]:
			q.append(Vector3(cos(par[0]) * minf(par[1], 0.42), 1.050 if par[1] < 0.5 else 0.985, vira * (sin(par[0]) * par[1]) - 0.02))
		Fachada._face(_s, q, b)
		q.reverse()
		Fachada._face(_s, q, b.darkened(0.15))
	disco(Vector3(0, 1.14, 0.372 * vira - 0.02), 0.05, 0.03, d, Vector3.BACK * vira)
	bola(Vector3(0, 1.31, -0.02), 0.022, b)


func _f_capuz(a: Color, b: Color, _d: Color, _p: Dictionary) -> void:
	em("head", Roupa.ALGODAO)
	var n := [[1.30, 0.06, 0.06, -0.10], [1.27, 0.24, 0.24, -0.06], [1.16, 0.39, 0.37, -0.04], [0.95, 0.435, 0.40, -0.05], [0.72, 0.40, 0.37, -0.07], [0.62, 0.34, 0.31, -0.08]]
	for i in n.size() - 1:
		for k in LADOS:
			var q: Array = []
			var nn: Array = []
			for par: Array in [[n[i], k], [n[i + 1], k], [n[i + 1], k + 1], [n[i], k + 1]]:
				var v := _volta(par[1], par[0][1], par[0][2])
				q.append(Vector3(v.x, par[0][0], float(par[0][3]) + v.y))
				nn.append(Vector3(v.x, 0.2, v.y).normalized())
			if (Vector3(q[0]).z + Vector3(q[3]).z) / 2.0 > 0.16 and float(n[i + 1][0]) < 1.1:
				continue  # a abertura do rosto
			_lado(q, nn, a, 1.0)
			_lado(q, nn, b, -1.0)


func _f_laco(a: Color, b: Color, _d: Color, p: Dictionary) -> void:  # laço grande no cabelo
	em("head", Roupa.ALGODAO)
	var y := 1.20
	var z := float(p.get("z", 0.05))
	for s in [-1.0, 1.0]:
		quad([Vector3(s * 0.02, y + 0.03, z), Vector3(s * 0.25, y + 0.14, z), Vector3(s * 0.25, y - 0.05, z + 0.03), Vector3(s * 0.02, y - 0.02, z + 0.01)], a)
		quad([Vector3(s * 0.04, y + 0.02, z + 0.02), Vector3(s * 0.20, y + 0.09, z + 0.02), Vector3(s * 0.20, y - 0.01, z + 0.045), Vector3(s * 0.04, y - 0.01, z + 0.03)], a.lightened(0.12))
	cx(0, y + 0.01, z + 0.01, 0.07, 0.08, 0.06, b)


func _f_presilha(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("head", Roupa.LISO)
	match str(p.get("tipo", "estrela")):
		"estrela":
			cx(0.355, 1.02, 0.17, 0.03, 0.03, 0.10, d)
			FigurinoPecas._estrela(_s, Vector3(0.30, 1.05, 0.285), 0.075, a)
		"flor":
			for k in 5:
				bola(Vector3(0.34 + 0.02 * cos(k), 1.04 + sin(TAU * k / 5.0) * 0.05, 0.16 + cos(TAU * k / 5.0) * 0.05), 0.045, a)
			bola(Vector3(0.38, 1.04, 0.16), 0.032, b)
		"palitos":
			em("head", Roupa.METAL)
			for s in [-1.0, 1.0]:
				haste(Vector3(-s * 0.20, 1.08, -0.20), Vector3(s * 0.28, 1.33, -0.24), 0.016, a)
				bola(Vector3(s * 0.28, 1.33, -0.24), 0.034, b)
			haste(Vector3(0.28, 1.34, -0.25), Vector3(0.29, 1.20, -0.22), 0.006, d)
			bola(Vector3(0.29, 1.19, -0.22), 0.020, d)


func _f_orelhas(a: Color, b: Color, _d: Color, p: Dictionary) -> void:
	em("head", Roupa.MALHA)
	match str(p.get("tipo", "coelho")):
		"coelho":
			for s in [-1.0, 1.0]:
				pano([[1.16, 0.050, 0.030, 0.0], [1.34, 0.075, 0.034, -0.01], [1.52, 0.055, 0.028, -0.03], [1.58, 0.012, 0.010, -0.04]], a, s * 0.15)
				quad([Vector3(s * 0.15 - 0.03, 1.20, 0.034), Vector3(s * 0.15 + 0.03, 1.20, 0.034), Vector3(s * 0.15 + 0.03, 1.48, 0.016), Vector3(s * 0.15 - 0.03, 1.48, 0.016)], b)
		"lobo":
			for s in [-1.0, 1.0]:
				haste(Vector3(s * 0.23, 1.10, 0.02), Vector3(s * 0.30, 1.38, 0.02), 0.11, a, 0.008)
				haste(Vector3(s * 0.24, 1.12, 0.055), Vector3(s * 0.295, 1.32, 0.045), 0.065, b, 0.006)


# rosto --------------------------------------------------------------

func _f_oculos(a: Color, _b: Color, _d: Color, p: Dictionary) -> void:
	em("head", Roupa.LISO)
	FigurinoPecas._oculos(_s, str(p.get("forma", "redondo")), a)


func _f_mascara(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("head", Roupa.ALGODAO)
	match str(p.get("tipo", "boca")):
		"boca":  # pano do nariz pra baixo
			for k in LADOS / 2:
				var q: Array = []
				for par in [[k, 0.775, 0.338, 0.300], [k + 1, 0.775, 0.338, 0.300], [k + 1, 0.625, 0.318, 0.285], [k, 0.625, 0.318, 0.285]]:
					var v := _volta(par[0], par[2], par[3])
					q.append(Vector3(v.x, par[1], v.y))
				quad(q, a if k % 2 == 0 else a.darkened(0.05))
			cx(0, 0.772, 0.302, 0.36, 0.014, 0.010, a.lightened(0.12))
		"baile":
			em("head", Roupa.METAL)
			for s in [-1.0, 1.0]:
				FigurinoPecas._quad(_s, [Vector3(s * 0.02, 0.86, 0.312), Vector3(s * 0.14, 0.895, 0.310), Vector3(s * 0.28, 0.93, 0.285), Vector3(s * 0.03, 0.90, 0.314)], a)
				quad([Vector3(s * 0.02, 0.745, 0.312), Vector3(s * 0.14, 0.715, 0.310), Vector3(s * 0.235, 0.76, 0.295), Vector3(s * 0.05, 0.77, 0.314)], a)
				quad([Vector3(s * 0.215, 0.88, 0.300), Vector3(s * 0.28, 0.93, 0.285), Vector3(s * 0.235, 0.76, 0.295), Vector3(s * 0.205, 0.77, 0.302)], a)
				bola(Vector3(s * 0.27, 0.92, 0.292), 0.020, b)
			cx(0, 0.80, 0.314, 0.045, 0.16, 0.014, a)
			bola(Vector3(0, 0.92, 0.314), 0.024, b)
			em("head", Roupa.MALHA)
			for k in 3:
				haste(Vector3(0.26, 0.93, 0.27), Vector3(0.34 + k * 0.03, 1.14 - k * 0.05, 0.22 - k * 0.03), 0.022, d, 0.006)
		"bicho":  # máscara de raposa de festival, de lado na cabeça
			var o := Transform3D((Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, -0.22)).scaled(Vector3.ONE * 1.45), Vector3(0.20, 1.10, 0.335))
			for q in [[Vector3(-0.11, 0.05, 0), Vector3(0.11, 0.05, 0), Vector3(0.0, -0.13, 0.05)]]:
				tri(o * q[0], o * q[1], o * q[2], a)
			tri(o * Vector3(-0.11, 0.05, 0), o * Vector3(-0.03, 0.05, 0.02), o * Vector3(-0.10, 0.16, 0), a)
			tri(o * Vector3(0.11, 0.05, 0), o * Vector3(0.03, 0.05, 0.02), o * Vector3(0.10, 0.16, 0), a)
			for s in [-1.0, 1.0]:
				tri(o * Vector3(s * 0.02, 0.0, 0.030), o * Vector3(s * 0.075, 0.03, 0.014), o * Vector3(s * 0.055, -0.01, 0.026), b)
				tri(o * Vector3(s * 0.02, -0.05, 0.040), o * Vector3(s * 0.06, -0.04, 0.028), o * Vector3(s * 0.05, -0.06, 0.032), b)
			bola(o * Vector3(0, -0.11, 0.055), 0.016, d)
		"gas":  # respirador de oficina
			em("head", Roupa.BORRACHA)
			pano([[0.77, 0.13, 0.05, 0.315], [0.70, 0.15, 0.085, 0.325], [0.63, 0.11, 0.05, 0.315]], a)
			for s in [-1.0, 1.0]:
				disco(Vector3(s * 0.15, 0.68, 0.345), 0.055, 0.06, b, Vector3(s * 0.5, -0.1, 0.85).normalized())


func _f_tapa_olho(a: Color, b: Color, _d: Color, _p: Dictionary) -> void:
	em("head", Roupa.COURO)
	disco(Vector3(0.13, 0.80, 0.302), 0.082, 0.02, a)
	tira(Vector3(0.10, 0.86, 0.306), Vector3(-0.30, 1.00, 0.26), 0.022, a)
	tira(Vector3(0.18, 0.84, 0.304), Vector3(0.32, 0.88, 0.16), 0.022, a)
	de(Roupa.METAL)
	estrela(Vector3(0.13, 0.80, 0.316), 0.03, b)


func _f_monoculo(a: Color, b: Color, _d: Color, _p: Dictionary) -> void:
	em("head", Roupa.METAL)
	for k in 12:
		var g := TAU * (k + 0.5) / 12.0
		cx(0.13 + cos(g) * 0.088, 0.80 + sin(g) * 0.088, 0.312, 0.018, 0.050, 0.018, a, Vector3(0, 0, rad_to_deg(g)))
	for k in 5:
		bola(Vector3(0.22 + k * 0.016, 0.76 - k * 0.035, 0.300 - k * 0.012), 0.009, b)


func _f_riscos(a: Color, b: Color, _d: Color, p: Dictionary) -> void:  # maquiagem de rosto
	em("head", Roupa.LISO)
	match str(p.get("tipo", "guerra")):
		"guerra":
			for s in [-1.0, 1.0]:
				for k in 2:
					cx(s * 0.215, 0.725 - k * 0.032, 0.284, 0.085, 0.014, 0.008, [a, b][k], Vector3(0, s * 14, 0))
		"estrelas":
			estrela(Vector3(0.20, 0.715, 0.290), 0.034, a)
			estrela(Vector3(-0.21, 0.72, 0.289), 0.022, b)
			estrela(Vector3(0.245, 0.765, 0.284), 0.016, b)
		"bigodes":
			for s in [-1.0, 1.0]:
				for k in 3:
					cx(s * 0.235, 0.745 - k * 0.030, 0.282, 0.10, 0.008, 0.008, a, Vector3(0, s * 16, s * (10 - k * 10)))
			bola(Vector3(0, 0.745, 0.290), 0.022, b)


func _f_venda(a: Color, b: Color, _d: Color, _p: Dictionary) -> void:  # pano fino sobre um olho, de pirata aposentado ou de bruxo
	em("head", Roupa.ALGODAO)
	for q in [[Vector3(-0.325, 1.00, 0.24), Vector3(-0.22, 0.95, 0.296)], [Vector3(-0.22, 0.95, 0.296), Vector3(0.235, 0.745, 0.298)], [Vector3(0.235, 0.745, 0.298), Vector3(0.335, 0.70, 0.22)]]:
		tira(q[0], q[1], 0.115, a)
		tira(Vector3(q[0]) + Vector3(0, -0.02, 0.006), Vector3(q[1]) + Vector3(0, -0.02, 0.006), 0.014, b)


# costas -------------------------------------------------------------

func _f_capa(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("torso", int(p.get("materia", Roupa.ALGODAO)))
	var y0 := float(p.get("y0", 0.06))
	var n := 10
	for k in n:
		for j in 4:
			var q: Array = []
			for par in [[k, j], [k + 1, j], [k + 1, j + 1], [k, j + 1]]:
				var u: float = par[0] / float(n) * 2.0 - 1.0
				var t: float = par[1] / 4.0
				q.append(Vector3(u * lerpf(0.225, 0.40, t), lerpf(0.605, y0, t), -0.268 - 0.06 * minf(1.0, t * 2.2) - 0.10 * t + 0.035 * u * u - 0.022 * t * cos(u * PI * 3.0)))
			Fachada._face(_s, q, b)
			q.reverse()
			Fachada._face(_s, q, a)
	if p.get("barra", false):
		for k in n:
			var u1 := k / float(n) * 2.0 - 1.0
			var u2 := (k + 1) / float(n) * 2.0 - 1.0
			var z := func(u: float) -> float: return -0.432 + 0.035 * u * u - 0.022 * cos(u * PI * 3.0)
			var q := [Vector3(u1 * 0.395, y0 + 0.035, z.call(u1) + 0.004), Vector3(u2 * 0.395, y0 + 0.035, z.call(u2) + 0.004), Vector3(u2 * 0.402, y0, z.call(u2)), Vector3(u1 * 0.402, y0, z.call(u1))]
			quad(q, d)
	canto = 0.30
	pano([[0.625, 0.17, 0.145, CZ], [0.606, 0.232, 0.205, CZ], [0.565, 0.258, 0.232, CZ]], a.darkened(0.08))
	canto = 0.46
	de(Roupa.METAL)
	for s in [-1.0, 1.0]:
		disco(Vector3(s * 0.10, 0.582, 0.186), 0.030, 0.02, d)
	tira(Vector3(-0.10, 0.580, 0.194), Vector3(0.10, 0.580, 0.194), 0.012, d)


func _f_asas(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	match str(p.get("tipo", "fada")):
		"fada":
			em("torso", Roupa.LISO)
			for s in [-1.0, 1.0]:
				for par in [[0.50, 0.30, a], [0.34, -0.24, b]]:
					var raiz := Vector3(s * 0.05, 0.47, -0.285)
					var fim := raiz + Vector3(s * par[0], par[1], -0.16)
					var lat := Vector3(-s * par[1], par[0], 0).normalized() * 0.13
					var meio := raiz.lerp(fim, 0.55)
					quad([raiz, meio + lat, fim, meio - lat], par[2])
					tira(raiz + Vector3(0, 0, 0.006), fim + Vector3(0, 0, 0.006), 0.012, d)
		"anjo":
			em("torso", Roupa.MALHA)
			for s in [-1.0, 1.0]:
				for fila in 2:
					for k in 6:
						var g := lerpf(1.10, -0.70, k / 5.0)
						var de_ := Vector3(s * 0.06, 0.47, -0.300 - 0.010 * fila)
						var d2 := Vector3(s * cos(g), sin(g), -0.18)
						var fim := de_ + d2 * ((0.60 if fila == 0 else 0.36) - 0.035 * absf(k - 1.0))
						var lat := Vector3(-s * sin(g), cos(g), 0) * 0.075
						var meio := de_.lerp(fim, 0.72)
						quad([de_ - lat * 0.3, de_ + lat * 0.3, meio + lat, meio - lat], a if (k + fila) % 2 == 0 else b)
						quad([meio - lat, meio + lat, fim + lat * 0.35, fim - lat * 0.35], a if (k + fila) % 2 == 0 else b)
		"morcego", "mecha":
			em("torso", Roupa.COURO if p.get("tipo") == "morcego" else Roupa.LISO)
			for s in [-1.0, 1.0]:
				var o := Vector3(s * 0.06, 0.50, -0.285)
				var pts := [o + Vector3(s * 0.20, 0.28, -0.08), o + Vector3(s * 0.52, 0.22, -0.18), o + Vector3(s * 0.46, -0.02, -0.16), o + Vector3(s * 0.28, -0.08, -0.12), o + Vector3(s * 0.12, -0.14, -0.05)]
				for k in 4:
					tri(o, pts[k], pts[k + 1], a if k % 2 == 0 else a.darkened(0.1))
					haste(o, pts[k], 0.014, b, 0.007)


func _f_mochila(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("torso", int(p.get("materia", Roupa.ALGODAO)))
	match str(p.get("tipo", "escola")):
		"escola":
			cx(0, 0.43, -0.39, 0.36, 0.34, 0.18, a)
			cx(0, 0.37, -0.495, 0.26, 0.17, 0.06, a.lightened(0.1))
			cx(0, 0.455, -0.53, 0.20, 0.014, 0.012, b)
			cx(0, 0.60, -0.39, 0.30, 0.04, 0.15, b)
		"viagem":
			cx(0, 0.43, -0.40, 0.38, 0.38, 0.20, a)
			haste(Vector3(-0.27, 0.66, -0.40), Vector3(0.27, 0.66, -0.40), 0.065, b)
			haste(Vector3(-0.24, 0.20, -0.40), Vector3(0.24, 0.20, -0.40), 0.05, d)
			cx(0, 0.38, -0.515, 0.26, 0.20, 0.06, a.lightened(0.08))
			haste(Vector3(0.24, 0.30, -0.40), Vector3(0.24, 0.52, -0.40), 0.035, d)
		"foguete":
			de(Roupa.LISO)
			for s in [-1.0, 1.0]:
				haste(Vector3(s * 0.10, 0.26, -0.38), Vector3(s * 0.10, 0.58, -0.38), 0.075, a)
				haste(Vector3(s * 0.10, 0.58, -0.38), Vector3(s * 0.10, 0.68, -0.38), 0.075, b, 0.012)
				haste(Vector3(s * 0.10, 0.26, -0.38), Vector3(s * 0.10, 0.20, -0.38), 0.045, b, 0.07)
				de(Roupa.LISO)
				haste(Vector3(s * 0.10, 0.20, -0.38), Vector3(s * 0.10, 0.08, -0.38), 0.05, d, 0.008)
			cx(0, 0.43, -0.31, 0.26, 0.20, 0.06, b)
		"aljava":
			em("torso", Roupa.COURO)
			haste(Vector3(0.14, 0.24, -0.34), Vector3(-0.16, 0.66, -0.36), 0.075, a, 0.085)
			for k in 4:
				var o := Vector3(-0.17 - 0.025 * (k % 2), 0.66, -0.34 - 0.025 * (k / 2))
				haste(o, o + Vector3(-0.07, 0.12, 0), 0.008, Color("#B98A54"))
				quad([o + Vector3(-0.05, 0.08, -0.03), o + Vector3(-0.05, 0.08, 0.03), o + Vector3(-0.09, 0.15, 0.03), o + Vector3(-0.09, 0.15, -0.03)], d)
			tira(Vector3(-0.18, 0.60, 0.13), Vector3(0.22, 0.36, 0.215), 0.045, a)
			return
		"espada":  # de espuma, cruzada nas costas
			em("torso", Roupa.LISO)
			var de_ := Vector3(0.26, 0.10, -0.33)
			var ate := Vector3(-0.28, 0.78, -0.33)
			haste(de_, de_.lerp(ate, 0.72), 0.038, a)
			haste(de_.lerp(ate, 0.72), ate, 0.022, b)
			cx(de_.lerp(ate, 0.72).x, de_.lerp(ate, 0.72).y, -0.33, 0.16, 0.030, 0.05, d, Vector3(0, 0, 38))
			bola(ate, 0.032, d)
			tira(Vector3(-0.18, 0.60, 0.13), Vector3(0.22, 0.36, 0.215), 0.035, b)
			return
		"espadas":  # duas
			em("torso", Roupa.LISO)
			for s in [-1.0, 1.0]:
				var d1 := Vector3(s * 0.22, 0.14, -0.33 - (0.03 if s > 0 else 0.0))
				var d2 := Vector3(-s * 0.26, 0.78, d1.z)
				haste(d1, d1.lerp(d2, 0.72), 0.028, a)
				haste(d1.lerp(d2, 0.72), d2, 0.020, b)
				cx(d1.lerp(d2, 0.72).x, d1.lerp(d2, 0.72).y, d1.z, 0.11, 0.022, 0.04, d, Vector3(0, 0, s * 36))
			return
	em("torso", Roupa.COURO)
	for s in [-1.0, 1.0]:
		tira(Vector3(s * 0.155, 0.60, 0.140), Vector3(s * 0.175, 0.33, 0.210), 0.045, b)
		cx(s * 0.155, 0.607, -0.10, 0.05, 0.016, 0.46, b)


func _f_cachecol(a: Color, b: Color, _d: Color, p: Dictionary) -> void:
	em("torso", Roupa.MALHA)
	pano([[0.655, 0.19, 0.165, -0.03], [0.62, 0.25, 0.22, -0.03], [0.575, 0.235, 0.21, -0.03]], a)
	if p.get("ao_vento", false):  # a ponta comprida que voa atrás
		var q := [Vector3(0.10, 0.62, -0.23), Vector3(0.20, 0.60, -0.24), Vector3(0.50, 0.52, -0.52), Vector3(0.42, 0.42, -0.54)]
		quad(q, a.darkened(0.06))
		quad([q[3], q[2], Vector3(0.72, 0.58, -0.70), Vector3(0.66, 0.44, -0.74)], a)
		quad([Vector3(0.66, 0.44, -0.74), Vector3(0.72, 0.58, -0.70), Vector3(0.76, 0.585, -0.73), Vector3(0.70, 0.44, -0.77)], b)
	else:
		cx(0.11, 0.47, 0.205, 0.09, 0.22, 0.035, a, Vector3(6, 0, 0))
		for y in [0.39, 0.43]:
			cx(0.11, y, 0.222, 0.092, 0.016, 0.022, b)


func _f_mala(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # bolsas: tiracolo ou na mão
	if p.get("na_mao", false):
		_m = int(p.get("materia", Roupa.COURO))
		_na_mao(_bolsa_na_mao.bind(a, b, d, p))
		return
	em("torso", int(p.get("materia", Roupa.COURO)))
	tira(Vector3(-0.17, 0.60, 0.14), Vector3(0.25, 0.32, 0.215), 0.040, b)
	tira(Vector3(0.25, 0.32, -0.285), Vector3(-0.17, 0.60, -0.245), 0.040, b)
	cx(0.335, 0.25, -0.03, 0.10, 0.20, 0.28, a)
	cx(0.388, 0.30, -0.03, 0.018, 0.11, 0.29, a.darkened(0.12))
	de(Roupa.METAL)
	cx(0.400, 0.255, -0.03, 0.012, 0.035, 0.045, d)


func _bolsa_na_mao(a: Color, b: Color, d: Color, p: Dictionary) -> void:  # pendurada pela alça: o -x é pra baixo
	var h := float(p.get("alto", 0.20))
	var w := float(p.get("largo", 0.26))
	var o := DA_MAO + Vector3(-0.10 - h / 2.0, 0.02, -0.06)
	cx(o.x, o.y, o.z, h, 0.10, w, a)
	cx(o.x + h * 0.27, o.y, o.z, h * 0.46, 0.112, w + 0.01, a.darkened(0.1))
	for s in [-1.0, 1.0]:
		tira(DA_MAO + Vector3(-0.01, 0.055, -0.06 + s * 0.02), Vector3(o.x + h / 2.0, o.y + 0.052, o.z + s * w * 0.3), 0.022, d)
		tira(DA_MAO + Vector3(-0.01, -0.02, -0.06 + s * 0.02), Vector3(o.x + h / 2.0, o.y - 0.052, o.z + s * w * 0.3), 0.022, d)
	de(Roupa.METAL)
	for s in [-1.0, 1.0]:
		cx(o.x + h * 0.06, o.y + s * 0.058, o.z, 0.035, 0.012, 0.045, b)


# pescoço e cintura --------------------------------------------------

func _f_colar(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	em("torso", Roupa.METAL)
	var n := 15
	var fundo := float(p.get("fundo", 0.07))
	for k in n:
		var g := PI * (k / float(n - 1))
		var x := cos(g) * 0.145
		var y := 0.612 - sin(g) * fundo
		var z := lerpf(0.10, peito(y, 0.030), sin(g))
		if p.get("perolas", false):
			bola(Vector3(x, y, z), 0.021, a)
		else:
			cx(x, y, z, 0.020, 0.016, 0.014, a)
	var c0 := Vector3(0, 0.612 - fundo - 0.030, peito(0.56, 0.036))
	match str(p.get("pingente", "")):
		"gema":
			de(Roupa.LISO)
			cx(c0.x, c0.y, c0.z, 0.045, 0.045, 0.022, b, Vector3(0, 0, 45))
		"estrela": estrela(c0 + Vector3(0, 0, 0.006), 0.045, b)
		"medalhao":
			disco(c0 + Vector3(0, -0.02, 0), 0.050, 0.018, b)
			disco(c0 + Vector3(0, -0.02, 0.012), 0.028, 0.012, d)
		"presa":
			de(Roupa.LISO)
			for k in 3:
				haste(c0 + Vector3((k - 1) * 0.045, 0.01, 0), c0 + Vector3((k - 1) * 0.050, -0.055 - 0.015 * (1 - absi(k - 1)), 0.006), 0.014, b, 0.002)
		"coracao":
			de(Roupa.LISO)
			for s in [-1.0, 1.0]:
				bola(c0 + Vector3(s * 0.014, 0.006, 0), 0.019, b)
			cx(c0.x, c0.y - 0.008, c0.z, 0.030, 0.030, 0.020, b, Vector3(0, 0, 45))


func _f_gravata(a: Color, b: Color, _d: Color, p: Dictionary) -> void:
	em("torso", Roupa.LA)
	if p.get("borboleta", false):
		for s in [-1.0, 1.0]:
			quad([Vector3(s * 0.008, 0.585, 0.205), Vector3(s * 0.085, 0.612, 0.198), Vector3(s * 0.085, 0.535, 0.203), Vector3(s * 0.008, 0.560, 0.206)], a)
		cx(0, 0.573, 0.205, 0.032, 0.042, 0.022, b)
	else:
		quad([Vector3(-0.034, 0.592, 0.200), Vector3(0.034, 0.592, 0.200), Vector3(0.021, 0.545, 0.208), Vector3(-0.021, 0.545, 0.208)], a.darkened(0.12))
		quad([Vector3(-0.021, 0.545, 0.206), Vector3(0.021, 0.545, 0.206), Vector3(0.045, 0.38, 0.252), Vector3(-0.045, 0.38, 0.252)], a)
		tri(Vector3(-0.045, 0.38, 0.252), Vector3(0.045, 0.38, 0.252), Vector3(0, 0.335, 0.256), a)
		for k in 3:
			tira(Vector3(-0.030, 0.42 + k * 0.045, 0.243 - k * 0.010), Vector3(0.030, 0.44 + k * 0.045, 0.239 - k * 0.010), 0.008, b)


func _f_lenco(a: Color, b: Color, _d: Color, _p: Dictionary) -> void:
	em("torso", Roupa.ALGODAO)
	pano([[0.640, 0.175, 0.155, -0.03], [0.590, 0.225, 0.200, -0.03]], a)
	tri(Vector3(-0.15, 0.615, 0.168), Vector3(0.15, 0.615, 0.168), Vector3(0, 0.475, 0.212), a)
	tri(Vector3(-0.09, 0.600, 0.178), Vector3(0.09, 0.600, 0.178), Vector3(0, 0.515, 0.208), b)


func _f_cinto(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = Roupa.COURO
	cinto(a, 0.365, 0.05, b, 0.046)
	em("torso", Roupa.COURO)
	match str(p.get("tipo", "bolsas")):
		"bolsas":
			for x in [-0.21, 0.21]:
				cx(x, 0.33, 0.175, 0.095, 0.105, 0.075, d, Vector3(0, signf(x) * 24, 0))
				cx(x, 0.37, 0.182, 0.100, 0.035, 0.080, d.darkened(0.15), Vector3(0, signf(x) * 24, 0))
		"faixa":
			pano([[0.41, 0.300, 0.274, CZ], [0.33, 0.312, 0.286, CZ]], d)
			for k in 2:
				tira(Vector3(0.21 + k * 0.03, 0.35, 0.215 - k * 0.02), Vector3(0.24 + k * 0.05, 0.13, 0.245 - k * 0.02), 0.06, d.darkened(0.06 * k))
		"frascos":
			for k in 4:
				de(Roupa.LISO)
				haste(Vector3(-0.16 + k * 0.105, 0.30, 0.222), Vector3(-0.16 + k * 0.105, 0.36, 0.228), 0.026, [b, d, a.lightened(0.4), b.lightened(0.3)][k])
				de(Roupa.COURO)
				haste(Vector3(-0.16 + k * 0.105, 0.36, 0.228), Vector3(-0.16 + k * 0.105, 0.385, 0.229), 0.014, Color("#B98A54"))


func _f_cracha(a: Color, b: Color, d: Color, _p: Dictionary) -> void:
	em("torso", Roupa.LISO)
	for s in [-1.0, 1.0]:
		tira(Vector3(s * 0.12, 0.606, 0.13), Vector3(s * 0.012, 0.43, 0.222), 0.016, a)
	cx(0, 0.385, 0.238, 0.10, 0.12, 0.014, b)
	cx(0, 0.43, 0.246, 0.10, 0.03, 0.006, a)
	cx(0, 0.375, 0.246, 0.05, 0.045, 0.006, d)


func _f_camera(a: Color, b: Color, d: Color, _p: Dictionary) -> void:  # câmera pendurada no pescoço
	em("torso", Roupa.COURO)
	for s in [-1.0, 1.0]:
		tira(Vector3(s * 0.12, 0.606, 0.13), Vector3(s * 0.075, 0.43, 0.225), 0.022, d)
	de(Roupa.LISO)
	cx(0, 0.40, 0.250, 0.17, 0.10, 0.06, a)
	cx(0, 0.455, 0.250, 0.06, 0.03, 0.05, a.lightened(0.1))
	disco(Vector3(0, 0.395, 0.295), 0.040, 0.05, b)
	disco(Vector3(0, 0.395, 0.322), 0.026, 0.006, Color("#2A3346"))


# mãos ---------------------------------------------------------------

func _f_luvas(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		em("arm-left" if s > 0 else "arm-right", int(p.get("materia", Roupa.COURO)))
		var ini := 0.40 if p.get("longa", false) else 0.50
		if p.get("sem_dedo", false):
			pano([[s * 0.47, 0.155, 0.166], [s * 0.60, 0.146, 0.172, 0.01]], a, 0.0, "x")
		else:
			canto = 0.34
			pano([[s * ini, 0.152, 0.162], [s * 0.53, 0.152, 0.184, 0.005], [s * 0.61, 0.146, 0.192, 0.010], [s * 0.690, 0.092, 0.098, 0.02]], a, 0.0, "x")
			canto = 0.46
			Fachada._caixa(_s, Vector3(s * 0.688, MAO.y, 0.02), Vector3(0.010, 0.176, 0.190), a)
		pano([[s * (ini - 0.012), 0.157, 0.166], [s * (ini + 0.022), 0.157, 0.166]], b, 0.0, "x")
		if p.get("placa", false):
			em("arm-left" if s > 0 else "arm-right", Roupa.LISO)
			cx(s * 0.50, 0.660, 0.01, 0.17, 0.022, 0.17, b)
			cx(s * 0.50, 0.676, 0.01, 0.09, 0.016, 0.09, d)
		if p.get("luz", false):
			em("arm-left" if s > 0 else "arm-right", Roupa.LISO)
			pano([[s * 0.455, 0.158, 0.168], [s * 0.470, 0.158, 0.168]], d, 0.0, "x")


func _f_pulseira(a: Color, b: Color, _d: Color, p: Dictionary) -> void:  # munhequeira, pulseiras, relógio
	match str(p.get("tipo", "munhequeira")):
		"munhequeira":
			for s in [-1.0, 1.0]:
				em("arm-left" if s > 0 else "arm-right", Roupa.MALHA)
				pano([[s * 0.47, 0.155, 0.165], [s * 0.535, 0.150, 0.166]], a, 0.0, "x")
				pano([[s * 0.495, 0.158, 0.169], [s * 0.510, 0.157, 0.169]], b, 0.0, "x")
		"argolas":
			for s in [-1.0, 1.0]:
				em("arm-left" if s > 0 else "arm-right", Roupa.METAL)
				for k in 3:
					pano([[s * (0.455 + k * 0.030), 0.157, 0.167], [s * (0.470 + k * 0.030), 0.157, 0.167]], [a, b, a][k], 0.0, "x")
		"relogio":
			em("arm-left", Roupa.COURO)
			pano([[0.475, 0.153, 0.163], [0.515, 0.152, 0.164]], a, 0.0, "x")
			em("arm-left", Roupa.METAL)
			disco(Vector3(0.495, 0.660, 0.01), 0.052, 0.03, b, Vector3.UP)
			disco(Vector3(0.495, 0.676, 0.01), 0.038, 0.010, Color("#F7F3E8"), Vector3.UP)


## O que se segura na mão direita. O braço pende: no eixo do braço (x) fica em pé, no z aponta pra frente.
const DA_MAO := Vector3(-0.63, 0.50, 0.10)

func _na_mao(desenhar: Callable) -> void:
	em("arm-right")
	var braco := _s
	_s = SurfaceTool.new()
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	de(_m)
	desenhar.call()
	var cima := Vector3(0.57, 0.82, 0.0).normalized()  # pra cima, com o braço caído ao lado do corpo
	var b := Basis(cima, Vector3.BACK.cross(cima), Vector3.BACK)
	braco.append_from(_s.commit(), 0, Transform3D(b, DA_MAO) * Transform3D(Basis.IDENTITY, -DA_MAO))
	_s = braco


func _f_segura(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	_m = Roupa.LISO
	_na_mao(_segurar.bind(a, b, d, p))


func _segurar(a: Color, b: Color, d: Color, p: Dictionary) -> void:
	var m := DA_MAO
	match str(p.get("tipo", "cajado")):
		"cajado":
			haste(m + Vector3(-0.12, 0, 0.06), m + Vector3(0.98, 0, 0.06), 0.024, a)
			var t := m + Vector3(1.03, 0, 0.06)
			bola(t, 0.065, b)
			for s in [-1.0, 1.0]:
				haste(t + Vector3(-0.10, s * 0.02, 0), t + Vector3(0.0, s * 0.10, 0), 0.018, a, 0.014)
				haste(t + Vector3(0.0, s * 0.10, 0), t + Vector3(0.09, s * 0.06, 0), 0.014, d, 0.004)
		"varinha":
			haste(m, m + Vector3(0.16, 0, 0.30), 0.016, a)
			var t := m + Vector3(0.18, 0, 0.34)
			for k in 5:
				var g := TAU * k / 5.0
				haste(t, t + Vector3(cos(g) * 0.07, sin(g) * 0.07, 0), 0.026, b, 0.004)
			bola(t, 0.026, d)
		"espada":
			haste(m + Vector3(-0.06, 0, -0.06), m + Vector3(0.06, 0, 0.08), 0.022, b)
			cx(m.x + 0.075, m.y, m.z + 0.10, 0.03, 0.15, 0.03, d, Vector3(0, -40, 0))
			haste(m + Vector3(0.09, 0, 0.12), m + Vector3(0.44, 0, 0.52), 0.034, a, 0.020)
			bola(m + Vector3(-0.07, 0, -0.07), 0.028, d)
		"luz":  # espada de tubo que acende
			de(Roupa.METAL)
			haste(m + Vector3(-0.05, 0, -0.05), m + Vector3(0.08, 0, 0.09), 0.028, b)
			de(Roupa.LISO)
			haste(m + Vector3(0.08, 0, 0.09), m + Vector3(0.48, 0, 0.54), 0.026, a, 0.022)
			bola(m + Vector3(0.48, 0, 0.54), 0.022, a.lightened(0.3))
		"escudo":
			var o := m + Vector3(0.0, 0.06, 0.10)
			disco(o, 0.19, 0.03, b)
			disco(o + Vector3(0, 0, 0.018), 0.155, 0.02, a)
			for k in 4:  # quatro folhas em volta do miolo: escudo de feira, sem brasão de ninguém
				var g := TAU * (k + 0.5) / 4.0
				var q := o + Vector3(0, 0, 0.034)
				quad([q, q + Vector3(cos(g - 0.5), sin(g - 0.5), 0) * 0.066, q + Vector3(cos(g), sin(g), 0) * 0.118, q + Vector3(cos(g + 0.5), sin(g + 0.5), 0) * 0.066], d)
			disco(o + Vector3(0, 0, 0.036), 0.036, 0.03, b)
		"leque":
			for k in 7:
				var g := lerpf(-1.0, 1.0, k / 6.0)
				var g2 := lerpf(-1.0, 1.0, (k + 1) / 6.0)
				var o := m + Vector3(0.02, 0, 0.04)
				if k < 6:
					quad([o + Vector3(cos(g) * 0.06, sin(g) * 0.06, 0.02), o + Vector3(cos(g2) * 0.06, sin(g2) * 0.06, 0.02), o + Vector3(cos(g2) * 0.27, sin(g2) * 0.27, 0.04), o + Vector3(cos(g) * 0.27, sin(g) * 0.27, 0.04)], a if k % 2 == 0 else b)
				haste(o, o + Vector3(cos(g) * 0.27, sin(g) * 0.27, 0.046), 0.006, d)
		"livro":
			cx(m.x - 0.03, m.y, m.z + 0.07, 0.21, 0.055, 0.16, a)
			cx(m.x - 0.03, m.y, m.z + 0.075, 0.195, 0.045, 0.162, Color("#F4EAD2"))
			cx(m.x - 0.03, m.y - 0.030, m.z + 0.07, 0.10, 0.006, 0.08, b)
		"microfone":
			haste(m + Vector3(-0.05, 0, 0.0), m + Vector3(0.13, 0, 0.08), 0.022, a, 0.028)
			bola(m + Vector3(0.16, 0, 0.095), 0.046, b)
		"buque":
			haste(m + Vector3(-0.08, 0, 0), m + Vector3(0.05, 0, 0.07), 0.02, Color("#5E8F4E"), 0.05)
			for k in 8:
				var g := k * 2.4
				bola(m + Vector3(0.11 + 0.03 * cos(k * 1.7), cos(g) * 0.065 * (0.4 + k * 0.09), 0.10 + sin(g) * 0.06 * (0.4 + k * 0.09)), 0.042, [a, b, d][k % 3])
		"lanterna":
			haste(m, m + Vector3(-0.10, 0, 0.02), 0.006, d)
			cx(m.x - 0.18, m.y, m.z + 0.02, 0.15, 0.11, 0.11, b)
			cx(m.x - 0.10, m.y, m.z + 0.02, 0.02, 0.13, 0.13, a)
			cx(m.x - 0.26, m.y, m.z + 0.02, 0.02, 0.13, 0.13, a)
		"controle":
			cx(m.x, m.y, m.z + 0.07, 0.07, 0.17, 0.04, a)
			for s in [-1.0, 1.0]:
				bola(Vector3(m.x - 0.03, m.y + s * 0.085, m.z + 0.07), 0.038, a)
				cx(m.x + 0.005, m.y + s * 0.050, m.z + 0.095, 0.03, 0.03, 0.012, [b, d][int(s > 0)])
		"ferramenta":  # chave inglesa de espuma
			haste(m + Vector3(-0.10, 0, -0.02), m + Vector3(0.20, 0, 0.16), 0.030, a)
			for s in [-1.0, 1.0]:
				haste(m + Vector3(0.20, 0, 0.16), m + Vector3(0.32, s * 0.055, 0.22), 0.034, b)
		"remo":
			haste(m + Vector3(-0.10, 0, 0.05), m + Vector3(0.75, 0, 0.05), 0.020, a)
			cx(m.x + 0.88, m.y, m.z + 0.05, 0.28, 0.13, 0.025, b)
		"bolsinha":
			cx(m.x - 0.13, m.y, m.z + 0.01, 0.12, 0.05, 0.20, a)
			de(Roupa.METAL)
			cx(m.x - 0.075, m.y, m.z + 0.01, 0.014, 0.055, 0.205, b)
			bola(m + Vector3(-0.065, 0, 0.01), 0.018, d)
		"guarda_sol":
			haste(m + Vector3(-0.30, 0, 0.04), m + Vector3(0.90, 0, 0.04), 0.012, d)
			for k in 10:
				var g := TAU * k / 10.0
				var g2 := TAU * (k + 1) / 10.0
				var t := m + Vector3(0.90, 0, 0.04)
				tri(t, t + Vector3(-0.15, cos(g) * 0.40, sin(g) * 0.40), t + Vector3(-0.15, cos(g2) * 0.40, sin(g2) * 0.40), a if k % 2 == 0 else b)
