class_name VisualSujeira
extends RefCounted
## O que se vê da sujeira: lixo no chão, refri derramado, mancha encardida, mofo e teia.
## Regras: cada peça é UMA malha com UMA superfície (1 draw call), sem sombra projetada; as malhas saem
## de um cache (poucas variantes) e todas as peças de um tipo dividem o mesmo material.
## Leitura: toda peça junta um tom escuro e um claro, então aparece em fundo claro, escuro e sem luz.
## Texturas: fontes_blender/dia0_sujeira.py. Shader: sujeira.gdshader.

const VARIANTES := 4
## tipo -> textura, luz própria, aspereza e ordem de desenho (o que fica por cima vem depois)
const TIPOS := {
	"sujeira": {"minimo": 0.10, "aspereza": 0.75, "ordem": 0},
	"mancha_chao": {"textura": "mancha_chao", "minimo": 0.12, "aspereza": 0.55, "ordem": 1},
	"mancha": {"minimo": 0.12, "aspereza": 0.12, "ordem": 2},
	"mofo": {"textura": "mofo", "minimo": 0.12, "aspereza": 0.95, "ordem": 1},
	"teia": {"textura": "teia", "minimo": 0.30, "aspereza": 1.0, "ordem": 3},
}
const SOBRE := 0.008  # altura das peças deitadas: passa dos pisos por área, que ficam 3 mm acima um do outro
const SOLIDO := Vector2(-1, -1)  # UV que diz ao shader "sem textura, só a cor de vértice"

static var _malhas: Dictionary = {}
static var _materiais: Dictionary = {}
static var _shader_transparente: Shader
static var _shader_opaco: Shader


# ------------------------------------------------------------------ API

## Lixo caído no chão (~0,65 m): papel amassado, copo, embalagem, latinha, migalha e respingo.
static func bagunca(rng: RandomNumberGenerator) -> MeshInstance3D:
	var v := rng.randi() % VARIANTES
	return _peca("Bagunca", "sujeira", "bagunca%d" % v, _malha_bagunca.bind(v))


## Refri derramado: poça irregular com beirada alta, brilho e bolhinhas.
static func poca(cor: Color) -> MeshInstance3D:
	var v := randi() % 3
	return _peca("Mancha", "mancha", "poca%d_%s" % [v, cor.to_html(false)], _malha_poca.bind(v, cor))


## Sujeira encardida grudada no piso (a do esfregão), deitada, virada pra cima. `tam` = largura em metros.
static func mancha_chao(rng: RandomNumberGenerator, tam: float) -> MeshInstance3D:
	var t := snappedf(maxf(tam, 0.1), 0.05)
	var mi := _peca("ManchaChao", "mancha_chao", "mancha_chao%.2f" % t, _malha_mancha_chao.bind(t))
	mi.rotation.y = rng.randf() * TAU
	return mi


## Mofo de parede: frente em +Z, origem no plano da parede.
static func mofo(rng: RandomNumberGenerator, tam: Vector2) -> MeshInstance3D:
	var t := tam.max(Vector2(0.1, 0.1)).snapped(Vector2(0.05, 0.05))
	var v := rng.randi() % VARIANTES
	return _peca("Mofo", "mofo", "mofo%d_%s" % [v, t], _malha_mofo.bind(v, t))


## Teia de quina de teto: frente em +Z (pra dentro da sala). O meio recua para o canto (-Z) e os lados
## avançam (+Z) para as duas paredes; precisa de uns 0,2 m livres atrás da origem.
static func teia(rng: RandomNumberGenerator, tam: Vector2) -> MeshInstance3D:
	var t := tam.max(Vector2(0.1, 0.1)).snapped(Vector2(0.05, 0.05))
	var v := rng.randi() % 2
	return _peca("Teia", "teia", "teia%d_%s" % [v, t], _malha_teia.bind(v == 1, t))


## Transparência (0 a 1) só desta peça. Na primeira vez que `a` < 1 ela ganha um material próprio.
static func opacidade(no: MeshInstance3D, a: float) -> void:
	if no == null or not is_instance_valid(no):
		return
	var m := no.material_override as ShaderMaterial
	if m == null:
		return
	if not no.has_meta("material_proprio"):
		if a >= 1.0:
			return
		m = m.duplicate() as ShaderMaterial
		m.shader = _shader(false)  # o lixo é opaco: só vira transparente quando começa a sumir
		m.set_shader_parameter("destaque", 0.0)
		no.material_override = m
		no.set_meta("material_proprio", true)
	m.set_shader_parameter("opacidade", clampf(a, 0.0, 1.0))


## Pulso mostarda no material dividido de cada tipo ("sujeira", "mancha", "mancha_chao", "mofo", "teia").
## `forca` 0 desliga, 1 é o normal. Custo zero por peça.
static func destacar(tipos: Array, forca: float) -> void:
	for t in tipos:
		if TIPOS.has(t):
			_material(t).set_shader_parameter("destaque", maxf(forca, 0.0))


# ------------------------------------------------------------------ material e cache

static func _peca(nome: String, tipo: String, chave: String, fazer: Callable) -> MeshInstance3D:
	if not _malhas.has(chave):
		_malhas[chave] = (fazer.call() as Malha).pronta()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _malhas[chave]
	mi.material_override = _material(tipo)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _shader(opaco: bool) -> Shader:
	if _shader_transparente == null:
		_shader_transparente = load("res://src/loja/sujeira.gdshader")
		_shader_opaco = Shader.new()
		_shader_opaco.code = _shader_transparente.code.replace("shader_type spatial;", "shader_type spatial;\n#define OPACO\n")
	return _shader_opaco if opaco else _shader_transparente


static func _material(tipo: String) -> ShaderMaterial:
	if _materiais.has(tipo):
		return _materiais[tipo]
	var d: Dictionary = TIPOS[tipo]
	var m := ShaderMaterial.new()
	m.shader = _shader(tipo == "sujeira")
	m.render_priority = int(d["ordem"])
	m.set_shader_parameter("minimo", d["minimo"])
	m.set_shader_parameter("aspereza", d["aspereza"])
	if d.has("textura"):
		m.set_shader_parameter("textura", load("res://assets/texturas/dia0/%s.png" % d["textura"]))
	_materiais[tipo] = m
	return m


# ------------------------------------------------------------------ malhas

static func _malha_bagunca(v: int) -> Malha:
	var r := RandomNumberGenerator.new()
	r.seed = 40 + v
	var m := Malha.new()
	# respingo de molho seco embaixo: dá o fundo escuro que faz o papel branco saltar no piso mel
	m.gota(Vector3(0.01, SOBRE, 0.02), 0.215, 0.007, Color("#6A4229"), Color("#52301F"), 22, r, 0.17)
	for i in 3:
		var a := r.randf() * TAU
		m.gota(Vector3(cos(a) * 0.30, SOBRE, sin(a) * 0.30), r.randf_range(0.02, 0.04), 0.006, Color("#6A4229"), Color("#52301F"), 7, r, 0.2)
	match v:
		0:  # copo tombado, dois papéis e ketchup
			m.copo(Vector3(-0.13, 0, 0.09), 0.5, Color("#E4572E"), Color("#FFF6E8"))
			m.papel(Vector3(0.13, 0, 0.12), 0.085, Color("#FFF9EE"), r)
			m.papel(Vector3(0.05, 0, -0.17), 0.07, Color("#F6E7CC"), r)
			m.gota(Vector3(0.18, SOBRE + 0.004, -0.07), 0.065, 0.018, Color("#D8382B"), Color("#A8231C"), 11, r, 0.2)
			m.batatas(Vector3(-0.12, 0.014, -0.13), 3, r)
		1:  # caixinha de lanche aberta com batata espalhada
			m.caixinha(Vector3(-0.07, 0.012, -0.05), 0.35, Color("#F2B33D"), Color("#FFF1CF"))
			m.batatas(Vector3(0.14, 0.014, 0.10), 6, r)
			m.papel(Vector3(-0.14, 0, 0.18), 0.08, Color("#FFF9EE"), r)
			m.gota(Vector3(0.17, SOBRE + 0.004, -0.12), 0.055, 0.016, Color("#D8382B"), Color("#A8231C"), 10, r, 0.2)
		2:  # saco de papel pardo amassado, latinha e guardanapo
			m.papel(Vector3(-0.10, 0, -0.08), 0.12, Color("#D9A868"), r)
			m.lata(Vector3(0.13, 0, -0.10), -0.7, Color("#2F6F7E"))
			m.papel(Vector3(0.07, 0, 0.16), 0.08, Color("#FFF9EE"), r)
			m.batatas(Vector3(-0.17, 0.014, 0.13), 3, r)
		_:  # três papéis, copo e molho mostarda
			m.papel(Vector3(-0.15, 0, -0.10), 0.085, Color("#FFF9EE"), r)
			m.papel(Vector3(0.16, 0, 0.03), 0.075, Color("#F6E7CC"), r)
			m.papel(Vector3(-0.09, 0, 0.17), 0.068, Color("#F28C6B"), r)
			m.copo(Vector3(0.06, 0, -0.17), 2.6, Color("#7FA287"), Color("#FFF6E8"))
			m.gota(Vector3(0.04, SOBRE + 0.004, 0.06), 0.055, 0.016, Color("#F2B33D"), Color("#C98418"), 10, r, 0.2)
	for i in 9:  # migalhas
		var a := r.randf() * TAU
		var d := r.randf_range(0.12, 0.33)
		m.migalha(Vector3(cos(a) * d, SOBRE, sin(a) * d), r.randf_range(0.013, 0.022), Color("#E0A95C") if i % 2 else Color("#B97A3C"), r)
	return m


static func _malha_poca(v: int, cor: Color) -> Malha:
	var r := RandomNumberGenerator.new()
	r.seed = 70 + v
	var m := Malha.new()
	m.lamina(Vector3(0, SOBRE, 0), 0.31, cor, 36, r)
	for i in 4:
		var a := r.randf() * TAU
		m.lamina(Vector3(cos(a) * 0.36, SOBRE, sin(a) * 0.33), r.randf_range(0.025, 0.05), cor, 10, r)
	# reflexo pintado (meia-lua clara): brilha mesmo sem lâmpada por perto
	var claro := Color(cor.lerp(Color.WHITE, 0.85), 0.85)
	m.meia_lua(Vector3(0, SOBRE + 0.0095, 0), 0.185, 0.034, 3.5, 5.0, claro)
	m.meia_lua(Vector3(0, SOBRE + 0.0095, 0), 0.185, 0.026, 5.25, 5.55, claro)
	m.meia_lua(Vector3(0.02, SOBRE + 0.0095, 0), 0.17, 0.018, 0.5, 1.2, Color(claro, 0.55))
	for i in 7:  # gás
		var a := r.randf() * TAU
		var d := r.randf_range(0.03, 0.15)
		m.disco(Vector3(cos(a) * d, SOBRE + 0.0095, sin(a) * d), r.randf_range(0.006, 0.013), Color(claro, 0.75))
	return m


static func _malha_mancha_chao(tam: float) -> Malha:
	var m := Malha.new()
	var h := tam * 0.5
	m.quad([Vector3(-h, SOBRE, -h), Vector3(h, SOBRE, -h), Vector3(h, SOBRE, h), Vector3(-h, SOBRE, h)],
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector3.UP, Color.WHITE)
	return m


static func _malha_mofo(v: int, tam: Vector2) -> Malha:
	var m := Malha.new()
	var h := tam * 0.5
	# quatro jeitos da mesma textura: espelha e deita
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	if v & 1:
		uv = [uv[1], uv[0], uv[3], uv[2]]
	if v & 2:
		uv = [uv[2], uv[3], uv[0], uv[1]]
	var q := [Vector3(-h.x, h.y, 0.002), Vector3(h.x, h.y, 0.002), Vector3(h.x, -h.y, 0.002), Vector3(-h.x, -h.y, 0.002)]
	m.quad(q, uv, Vector3.BACK, Color.WHITE)
	# tufos em relevo por cima das colônias (posição na textura, raio): volume de verdade quando se passa do lado
	for t in [[0.42, 0.45, 0.085], [0.51, 0.55, 0.05], [0.68, 0.36, 0.062], [0.29, 0.70, 0.055], [0.62, 0.66, 0.075],
			[0.25, 0.32, 0.040], [0.47, 0.80, 0.036], [0.80, 0.55, 0.034], [0.50, 0.19, 0.032]]:
		var p := Vector2(t[0], t[1])
		if v & 2:
			p = Vector2.ONE - p
		if v & 1:
			p.x = 1.0 - p.x
		m.tufo(Vector3((p.x - 0.5) * tam.x, (0.5 - p.y) * tam.y, 0.002), t[2] * minf(tam.x, tam.y))
	return m


static func _malha_teia(espelha: bool, tam: Vector2) -> Malha:
	var m := Malha.new()
	var nx := 10
	var ny := 4
	var fundo := minf(tam.x, 1.2) * 0.23
	var ponto := func(i: int, j: int) -> Vector3:
		var s := absf(2.0 * i / nx - 1.0)
		var t := float(j) / ny
		var z := fundo * (pow(s, 1.4) - 0.62) + 0.05 * t * (1.0 - s)  # canto lá atrás; embaixo ela balança pra frente
		return Vector3((float(i) / nx - 0.5) * tam.x, (0.5 - t) * tam.y, z)
	for j in ny:
		for i in nx:
			var q := [ponto.call(i, j), ponto.call(i + 1, j), ponto.call(i + 1, j + 1), ponto.call(i, j + 1)]
			var uv := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u := float(k[0]) / nx
				uv.append(Vector2(1.0 - u if espelha else u, float(k[1]) / ny))
			m.quad(q, uv, Vector3.BACK, Color.WHITE)
	return m


# ------------------------------------------------------------------ montador de malha

## Junta triângulos (posição, normal, cor, UV) numa superfície só.
class Malha:
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()

	func pronta() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pos
		arr[Mesh.ARRAY_NORMAL] = nor
		arr[Mesh.ARRAY_COLOR] = cores
		arr[Mesh.ARRAY_TEX_UV] = uvs
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		return st.commit()

	## Triângulo virado para `fora` (o Godot mostra a face em sentido horário).
	func tri(p: Array, fora: Vector3, c: Array, uv := [SOLIDO, SOLIDO, SOLIDO], n: Array = []) -> void:
		var face: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
		if face.length_squared() < 1e-14:
			return
		var ordem := [0, 1, 2]
		if face.dot(fora) < 0.0:
			face = -face
			ordem = [0, 2, 1]
		face = face.normalized()
		for i in ordem:
			pos.append(p[i])
			nor.append(n[i] if not n.is_empty() else face)
			cores.append(c[i])
			uvs.append(uv[i])

	func quad(p: Array, uv: Array, fora: Vector3, c: Color) -> void:
		tri([p[0], p[1], p[2]], fora, [c, c, c], [uv[0], uv[1], uv[2]])
		tri([p[0], p[2], p[3]], fora, [c, c, c], [uv[0], uv[2], uv[3]])

	func face4(p: Array, fora: Vector3, c: Color) -> void:
		quad(p, [SOLIDO, SOLIDO, SOLIDO, SOLIDO], fora, c)

	func _contorno(raio: float, lados: int, r: RandomNumberGenerator, torto: float) -> PackedFloat32Array:
		var f := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
		var raios := PackedFloat32Array()
		for i in lados:
			var a := TAU * i / lados
			raios.append(raio * (1.0 + torto * (0.5 * sin(2.0 * a + f[0]) + 0.35 * sin(3.0 * a + f[1]) + 0.35 * sin(5.0 * a + f[2]))))
		return raios

	## Respingo opaco com a beirada chanfrada.
	func gota(c: Vector3, raio: float, alt: float, topo: Color, beira: Color, lados: int, r: RandomNumberGenerator, torto: float) -> void:
		var raios := _contorno(raio, lados, r, torto)
		for i in lados:
			var k := (i + 1) % lados
			var d1 := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados))
			var d2 := Vector3(cos(TAU * k / lados), 0, sin(TAU * k / lados))
			var a1 := c + d1 * raios[i]
			var a2 := c + d2 * raios[k]
			var b1 := c + d1 * raios[i] * 0.80 + Vector3.UP * alt * 0.8
			var b2 := c + d2 * raios[k] * 0.80 + Vector3.UP * alt * 0.8
			tri([b1, b2, c + Vector3.UP * alt], Vector3.UP, [topo, topo, topo])
			tri([a1, a2, b2], Vector3.UP, [beira, beira, beira])
			tri([a1, b2, b1], Vector3.UP, [beira, beira, beira])

	## Líquido: miolo translúcido, beirada alta e mais escura (é o que faz ler como poça).
	func lamina(c: Vector3, raio: float, cor: Color, lados: int, r: RandomNumberGenerator) -> void:
		var raios := _contorno(raio, lados, r, 0.26)
		var miolo := Color(cor, 0.80)
		var escuro := Color(cor.darkened(0.42), 0.96)
		var aneis := [[0.72, 0.008, miolo, 0.0], [0.90, 0.010, escuro, 0.35], [1.0, 0.0, Color(cor.darkened(0.5), 0.75), 0.9]]
		var p := func(i: int, anel: Array) -> Vector3:
			var a := TAU * i / lados
			return c + Vector3(cos(a), 0, sin(a)) * raios[i] * float(anel[0]) + Vector3.UP * float(anel[1])
		var n := func(i: int, anel: Array) -> Vector3:
			var a := TAU * i / lados
			return (Vector3.UP + Vector3(cos(a), 0, sin(a)) * float(anel[3])).normalized()
		for i in lados:
			var k := (i + 1) % lados
			tri([p.call(i, aneis[0]), p.call(k, aneis[0]), c + Vector3.UP * 0.007], Vector3.UP, [miolo, miolo, Color(cor.lightened(0.12), 0.72)],
				[SOLIDO, SOLIDO, SOLIDO], [Vector3.UP, Vector3.UP, Vector3.UP])
			for j in 2:
				var e: Array = aneis[j]
				var f: Array = aneis[j + 1]
				tri([p.call(i, e), p.call(k, e), p.call(k, f)], Vector3.UP, [e[2], e[2], f[2]], [SOLIDO, SOLIDO, SOLIDO], [n.call(i, e), n.call(k, e), n.call(k, f)])
				tri([p.call(i, e), p.call(k, f), p.call(i, f)], Vector3.UP, [e[2], f[2], f[2]], [SOLIDO, SOLIDO, SOLIDO], [n.call(i, e), n.call(k, f), n.call(i, f)])

	func meia_lua(c: Vector3, raio: float, larg: float, a0: float, a1: float, cor: Color) -> void:
		var passos := 7
		for i in passos:
			var t := [float(i) / passos, float(i + 1) / passos]
			var q := []
			for par in [[0, 1.0], [1, 1.0], [1, -1.0], [0, -1.0]]:
				var a := lerpf(a0, a1, t[par[0]])
				var l: float = larg * 0.5 * sin(PI * t[par[0]]) * float(par[1])
				q.append(c + Vector3(cos(a), 0, sin(a)) * (raio + l))
			face4(q, Vector3.UP, cor)

	func disco(c: Vector3, raio: float, cor: Color) -> void:
		for i in 6:
			var a := TAU * i / 6.0
			var b := TAU * (i + 1) / 6.0
			tri([c, c + Vector3(cos(a), 0, sin(a)) * raio, c + Vector3(cos(b), 0, sin(b)) * raio], Vector3.UP, [cor, cor, cor])

	## Papel amassado: bola de faces planas, amarrotada, com as dobras mais escuras. 80 triângulos.
	func papel(chao: Vector3, raio: float, cor: Color, r: RandomNumberGenerator) -> void:
		var f := (1.0 + sqrt(5.0)) / 2.0
		var v := [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f),
			Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]
		var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
		var giro := Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, r.randf() * TAU))
		var centro := chao + Vector3.UP * raio * 0.74
		var amassa := {}
		var lugar := func(d: Vector3) -> Vector3:
			var k := d.snapped(Vector3.ONE * 0.01)
			if not amassa.has(k):
				amassa[k] = r.randf_range(0.72, 1.18)
			var p: Vector3 = giro * d * raio * float(amassa[k])
			p.y *= 0.82
			p.y = maxf(p.y, -raio * 0.72)
			return centro + p
		for t in faces:
			var a: Vector3 = v[t[0]].normalized()
			var b: Vector3 = v[t[1]].normalized()
			var c: Vector3 = v[t[2]].normalized()
			var ab := ((a + b) / 2.0).normalized()
			var bc := ((b + c) / 2.0).normalized()
			var ca := ((c + a) / 2.0).normalized()
			for q in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
				var p := [lugar.call(q[0]), lugar.call(q[1]), lugar.call(q[2])]
				var fora: Vector3 = (p[0] + p[1] + p[2]) / 3.0 - centro
				var cinza := r.randf_range(0.0, 0.16) + (0.20 if fora.y < -raio * 0.2 else 0.0)
				var tom := cor.darkened(cinza)
				tri(p, fora, [tom, tom, tom])

	## Tronco de cone deitado (eixo em +X a partir de `base`); `faixas` = [[posição 0..1, raio, cor], ...]
	func _rolo(base: Transform3D, comp: float, faixas: Array, lados: int) -> void:
		var p := func(i: int, faixa: Array) -> Vector3:
			var a := TAU * i / lados
			return base * Vector3(comp * float(faixa[0]), cos(a) * float(faixa[1]), sin(a) * float(faixa[1]))
		for j in faixas.size() - 1:
			for i in lados:
				var a := TAU * (i + 0.5) / lados
				var fora := base.basis * Vector3(float(faixas[j][1]) - float(faixas[j + 1][1]), cos(a) * 0.05, sin(a) * 0.05)
				if is_equal_approx(faixas[j][0], faixas[j + 1][0]):
					fora = base.basis * Vector3(1.0 if float(faixas[j][0]) > 0.5 else -1.0, 0, 0)
				face4([p.call(i, faixas[j]), p.call(i + 1, faixas[j]), p.call(i + 1, faixas[j + 1]), p.call(i, faixas[j + 1])], fora, faixas[j + 1][2])

	## Copo de papel tombado, com faixa creme, boca escura e canudo.
	func copo(chao: Vector3, giro: float, cor: Color, faixa: Color) -> void:
		var b := Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.BACK, 0.07), chao + Vector3.UP * 0.05)
		b.origin -= b.basis.x * 0.09
		var escuro := Color("#4A2A1E")
		_rolo(b, 0.18, [[0.0, 0.0, faixa], [0.0, 0.043, faixa], [0.30, 0.047, cor], [0.62, 0.052, faixa], [0.96, 0.057, cor],
			[0.96, 0.063, faixa], [1.0, 0.063, faixa], [1.0, 0.052, faixa], [1.0, 0.0, escuro]], 10)
		var c := Transform3D(b.basis * Basis(Vector3.UP, 0.25), b * Vector3(0.17, -0.02, 0.0))
		_rolo(c, 0.12, [[0.0, 0.008, faixa], [0.5, 0.008, faixa], [1.0, 0.008, Color("#F2B33D")], [1.0, 0.0, escuro]], 5)

	## Latinha amassada no meio.
	func lata(chao: Vector3, giro: float, cor: Color) -> void:
		var inox := Color("#D9DEE1")
		var b := Transform3D(Basis(Vector3.UP, giro), chao + Vector3.UP * 0.052)
		b.origin -= b.basis.x * 0.08
		_rolo(b, 0.16, [[0.0, 0.0, inox], [0.0, 0.040, inox], [0.07, 0.052, inox], [0.35, 0.052, cor], [0.52, 0.036, Color("#FFF6E8")], [0.68, 0.050, cor],
			[0.93, 0.052, cor], [1.0, 0.040, inox], [1.0, 0.034, Color("#8C9499")], [1.0, 0.0, inox]], 10)

	func caixa(b: Transform3D, t: Vector3, cor: Color) -> void:
		for e in 3:
			for lado in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[e] = lado
				var u := Vector3.ZERO
				u[(e + 1) % 3] = 1.0
				var w := Vector3.ZERO
				w[(e + 2) % 3] = 1.0
				var h := t * 0.5
				face4([b * ((n + u + w) * h), b * ((n + u - w) * h), b * ((n - u - w) * h), b * ((n - u + w) * h)], b.basis * n, cor)

	## Caixinha de lanche aberta: fundo, quatro abas e a tampa virada.
	func caixinha(chao: Vector3, giro: float, cor: Color, dentro: Color) -> void:
		var g := Transform3D(Basis(Vector3.UP, giro), chao)
		for parte in [Vector3.ZERO, Vector3(0, 0, -0.165)]:
			var tampa: bool = parte.z < 0.0
			var b := g * Transform3D(Basis(Vector3.RIGHT, -0.45) if tampa else Basis(), parte + Vector3(0, 0.045 if tampa else 0.0, 0))
			caixa(b * Transform3D(Basis(), Vector3(0, 0.004, 0)), Vector3(0.15, 0.008, 0.15), dentro)
			for i in 4:
				var q := Basis(Vector3.UP, PI / 2.0 * i)
				var inclina := q * Basis(Vector3.RIGHT, 0.22)
				caixa(b * Transform3D(inclina, q * Vector3(0, 0.032, 0.084)), Vector3(0.17, 0.062, 0.007), cor if i % 2 == 0 else cor.darkened(0.12))
		caixa(g * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.01, 0.02, 0.01)), Vector3(0.07, 0.03, 0.06), Color("#B97A3C"))  # resto de pão

	func batatas(chao: Vector3, n: int, r: RandomNumberGenerator) -> void:
		for i in n:
			var p := chao + Vector3(r.randf_range(-0.07, 0.07), 0.010 + i * 0.004, r.randf_range(-0.07, 0.07))
			caixa(Transform3D(Basis.from_euler(Vector3(0, r.randf() * TAU, r.randf_range(-0.12, 0.12))), p), Vector3(r.randf_range(0.07, 0.10), 0.017, 0.017),
				Color("#F4C452") if i % 3 else Color("#E0A034"))

	## Migalha: pirâmide de 4 lados (4 triângulos).
	func migalha(chao: Vector3, t: float, cor: Color, r: RandomNumberGenerator) -> void:
		var g := r.randf() * TAU
		var p := []
		for i in 4:
			p.append(chao + Vector3(cos(g + PI / 2.0 * i), 0, sin(g + PI / 2.0 * i)) * t * r.randf_range(0.8, 1.2))
		var ponta := chao + Vector3(0, t * 1.1, 0)
		for i in 4:
			var a: Vector3 = p[i]
			var b: Vector3 = p[(i + 1) % 4]
			tri([a, b, ponta], (a + b) / 2.0 - chao + Vector3.UP * 0.001, [cor.darkened(0.2), cor.darkened(0.2), cor])

	## Tufo de mofo: calota baixa na parede, escura embaixo e clareando na ponta, beirada transparente.
	func tufo(c: Vector3, raio: float) -> void:
		var lados := 9
		var aneis := [[1.0, 0.0, Color("#1C2320", 0.0)], [0.80, 0.20, Color("#27312A", 0.95)], [0.42, 0.40, Color("#3A4734")], [0.0, 0.46, Color("#55643F")]]
		for j in 3:
			for i in lados:
				var q := []
				var cs := []
				var ns := []
				for par in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var e: Array = aneis[par[1]]
					var a: float = TAU * par[0] / lados
					var treme := 1.0 + 0.10 * sin(a * 3.0 + c.x * 40.0) + 0.07 * sin(a * 2.0 + c.y * 50.0)
					var d := Vector3(cos(a), sin(a), 0)
					q.append(c + d * raio * float(e[0]) * treme + Vector3.BACK * raio * float(e[1]))
					cs.append(e[2])
					ns.append((d * float(e[0]) * 0.7 + Vector3.BACK * (0.6 + float(e[1]))).normalized())
				var s := [SOLIDO, SOLIDO, SOLIDO]
				tri([q[0], q[1], q[2]], Vector3.BACK, [cs[0], cs[1], cs[2]], s, [ns[0], ns[1], ns[2]])
				tri([q[0], q[2], q[3]], Vector3.BACK, [cs[0], cs[2], cs[3]], s, [ns[0], ns[2], ns[3]])
