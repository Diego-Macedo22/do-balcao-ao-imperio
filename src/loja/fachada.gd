class_name Fachada
extends Node3D
## A frente da loja feita das escolhas do jogador (Identidade): revestimento com janelas (ou só a moldura, na frente de vidro),
## toldo, letreiro em relevo com emblema, arandelas e o enfeite da calçada. Tudo por código, com uma malha pro que é liso, uma pro
## revestimento, uma pro que acende e uma pras letras: menos de 10 desenhos. Origem no pé da porta, frente pra +Z.

const ALTURA := 3.0
const VAO := 1.0  # meia largura do vão da porta
const TOPO_PORTA := 2.35
const LADO_TEX := 128

var ident := {}
var nome := ""
var larg_letreiro := 0.0
var vaos: Array = []  # portas e janelas de verdade na frente, [x0, x1, y0, y1, é porta]: nada passa por cima
var nivel := 0  # da casa: a medalha do lado do letreiro (0 = sem ela)
var _x_letreiro := 0.0
var _st: SurfaceTool  # o liso, com a cor no vértice
var _luz: SurfaceTool  # o que acende de noite
var _mat_luz: StandardMaterial3D
var _nome_no: Label3D
var _mat_vidro: StandardMaterial3D
static var _texturas := {}
static var _mat_liso: StandardMaterial3D


## `x0`..`x1`: a largura da frente. `vidro`: a loja já tem vitrine de vidro (não reveste).
static func criar(p_ident: Dictionary, p_nome: String, x0: float, x1: float, vidro := false, p_nivel := 0, p_vaos: Array = []) -> Fachada:
	var f := Fachada.new()
	f.name = "Fachada"
	f.ident = p_ident
	f.nome = p_nome
	f.nivel = p_nivel
	f.vaos = p_vaos
	f._montar(x0, x1, vidro)
	return f


## Só o letreiro (prédio visto na cidade): origem no meio da placa.
static func so_letreiro(p_ident: Dictionary, p_nome: String, largura: float) -> Fachada:
	var f := Fachada.new()
	f.name = "Letreiro"
	f.ident = p_ident
	f.nome = p_nome
	f._abrir()
	f._letreiro(Vector3.ZERO, largura, 0.95)
	f._fechar()
	return f


func _abrir() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_luz = SurfaceTool.new()
	_luz.begin(Mesh.PRIMITIVE_TRIANGLES)


func _montar(x0: float, x1: float, vidro: bool) -> void:
	_abrir()
	var cor2 := Color(str(ident["toldo"][1]))
	var parede := Color(str(ident["parede"][1]))
	if not vidro:
		_revestir(x0, x1, parede, cor2)
	else:
		for x in [x0 + 0.09, x1 - 0.09]:
			_caixa(_st, Vector3(x, ALTURA / 2.0, 0.06), Vector3(0.18, ALTURA, 0.16), cor2.darkened(0.15))
	# a faixa de cima, atrás do letreiro
	_caixa(_st, Vector3((x0 + x1) / 2.0, ALTURA + 0.62, 0.36), Vector3(x1 - x0 + 0.1, 1.28, 0.1), parede.darkened(0.12) if not vidro else cor2.darkened(0.25))
	_caixa(_st, Vector3((x0 + x1) / 2.0, ALTURA + 1.29, 0.38), Vector3(x1 - x0 + 0.24, 0.09, 0.2), cor2)
	_caixa(_st, Vector3((x0 + x1) / 2.0, ALTURA - 0.03, 0.38), Vector3(x1 - x0 + 0.24, 0.07, 0.2), cor2)
	_toldo(x0, x1, vidro)
	larg_letreiro = minf(x1 - x0 - 0.8, 6.6)
	_x_letreiro = clampf(0.0, x0 + larg_letreiro / 2.0 + 0.3, x1 - larg_letreiro / 2.0 - 0.3)
	_letreiro(Vector3(_x_letreiro, ALTURA + 0.63, 0.5), larg_letreiro, 1.0)
	if nivel > 0:
		_medalha(x1, _x_letreiro + larg_letreiro / 2.0)
	_arandelas(x0, x1)
	_enfeite(x0, x1)
	_fechar()


## Só as malhas que ganharam alguma coisa viram desenho.
func _fechar() -> void:
	if _mat_liso == null:
		_mat_liso = StandardMaterial3D.new()
		_mat_liso.vertex_color_use_as_albedo = true
		_mat_liso.vertex_color_is_srgb = true
		_mat_liso.roughness = 0.75
	_mat_luz = StandardMaterial3D.new()
	_mat_luz.vertex_color_use_as_albedo = true
	_mat_luz.vertex_color_is_srgb = true
	_mat_luz.emission_enabled = true
	_mat_luz.emission = Color(str(ident["luz"]))
	_mat_luz.emission_energy_multiplier = 0.1
	_mat_luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	for par in [[_st, _mat_liso, "Liso"], [_luz, _mat_luz, "Acende"]]:
		var malha: ArrayMesh = (par[0] as SurfaceTool).commit()
		if malha.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = par[2]
		mi.mesh = malha
		mi.material_override = par[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_st = null
	_luz = null


## 0 = dia, 1 = noite fechada: janelas, letreiro e arandelas acendem.
func noite(v: float) -> void:
	if _mat_luz != null:
		_mat_luz.emission_energy_multiplier = lerpf(0.1, 1.5, v)
	if _nome_no != null:
		var letra := Color(str(ident["letra"]))
		if str(ident["letreiro"]) in ["neon", "luminoso"]:  # letra escura de dia acende na cor da luz: de noite é ela que se lê
			var acesa := letra if letra.get_luminance() > 0.45 else Color(str(ident["luz"])).lightened(0.35)
			_nome_no.modulate = letra.lerp(acesa, v) * (1.2 + 0.35 * v)
		else:  # sem luz própria: só a da arandela
			_nome_no.modulate = letra * (1.2 - 0.2 * v)
	if _mat_vidro != null:
		_mat_vidro.emission_energy_multiplier = lerpf(0.0, 0.9, v)


# --- Partes ---------------------------------------------------------------------------------------

func _revestir(x0: float, x1: float, parede: Color, cor2: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 0.05
	for lado in [[x0, -VAO], [VAO, x1]]:
		var a: float = lado[0]
		var b: float = lado[1]
		if b - a < 0.2:
			continue
		# o que o jogador abriu de verdade fica à vista; a vitrine pintada só entra no que sobra
		var x := a
		for v: Array in vaos.filter(func(q): return q[0] > a - 0.2 and q[1] < b + 0.2) + [[b, b, 0.0, 0.0, true]]:
			_pano_da_frente(st, x, v[0], z, cor2)
			if v[1] > v[0]:
				_quadro(st, v[0], v[1], v[3], ALTURA, z)
				if v[2] > 0.0:
					_quadro(st, v[0], v[1], 0.0, v[2], z)
					_caixa(_st, Vector3((v[0] + v[1]) / 2.0, 0.19, z + 0.02), Vector3(v[1] - v[0], minf(0.38, v[2] * 2.0), 0.07), cor2.darkened(0.35))
				if v[4]:  # a sua porta: batente na cor da loja
					for s in [v[0] - 0.05, v[1] + 0.05]:
						_caixa(_st, Vector3(s, v[3] / 2.0, z + 0.03), Vector3(0.1, v[3], 0.1), cor2.darkened(0.2))
					_caixa(_st, Vector3((v[0] + v[1]) / 2.0, v[3] + 0.05, z + 0.03), Vector3(v[1] - v[0] + 0.2, 0.1, 0.1), cor2.darkened(0.2))
			x = v[1]
	_quadro(st, -VAO, VAO, TOPO_PORTA + 0.32, ALTURA, z)
	for s in [-1.0, 1.0]:  # batente
		_caixa(_st, Vector3(s * (VAO + 0.02), ALTURA / 2.0, z + 0.03), Vector3(0.16, ALTURA, 0.12), cor2.darkened(0.2))
	var mi := MeshInstance3D.new()
	mi.name = "Parede"
	st.generate_normals()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = parede
	m.albedo_texture = textura(str(ident["parede"][0]))
	m.roughness = 0.8
	mi.material_override = m
	add_child(mi)


## Um pedaço da frente sem nada aberto: revestimento, rodapé e janelas de vitrine, cada uma com até 2,6 m.
func _pano_da_frente(st: SurfaceTool, a: float, b: float, z: float, cor2: Color) -> void:
	if b - a < 0.02:
		return
	_quadro(st, a, b, 0.0, ALTURA, z)
	_caixa(_st, Vector3((a + b) / 2.0, 0.19, z + 0.02), Vector3(b - a, 0.38, 0.07), cor2.darkened(0.35))
	var livre := b - a - 0.5
	if livre < 0.9:
		return
	var n := maxi(int(ceilf(livre / 2.8)), 1)
	var w := livre / n - 0.24
	for k in n:
		_janela(a + 0.25 + 0.12 + w / 2.0 + k * (w + 0.24), w, z, cor2)


## Um pano de parede com UV em metros (um azulejo da textura por metro).
static func _quadro(st: SurfaceTool, a: float, b: float, y0: float, y1: float, z: float) -> void:
	for p in [[a, y0], [a, y1], [b, y1], [a, y0], [b, y1], [b, y0]]:
		st.set_uv(Vector2(p[0], -p[1]))
		st.add_vertex(Vector3(p[0], p[1], z))


func _janela(x: float, w: float, z: float, cor: Color) -> void:
	var y0 := 0.55
	var h := 1.95
	var c := Vector3(x, y0 + h / 2.0, z)
	for q in [[Vector3(0, h / 2.0 + 0.04, 0.03), Vector3(w + 0.16, 0.08, 0.1)], [Vector3(0, -h / 2.0 - 0.05, 0.06), Vector3(w + 0.24, 0.1, 0.18)],
			[Vector3(-w / 2.0 - 0.04, 0, 0.03), Vector3(0.08, h, 0.1)], [Vector3(w / 2.0 + 0.04, 0, 0.03), Vector3(0.08, h, 0.1)],
			[Vector3(0, 0, 0.02), Vector3(0.05, h, 0.06)]]:
		_caixa(_st, c + q[0], q[1], cor.darkened(0.2))
	if _mat_vidro == null:
		_mat_vidro = StandardMaterial3D.new()
		_mat_vidro.albedo_texture = textura("vidro")
		_mat_vidro.emission_enabled = true
		_mat_vidro.emission = Color("#FFC98A")
		_mat_vidro.emission_energy_multiplier = 0.0
		_mat_vidro.roughness = 0.25
	var mi := MeshInstance3D.new()
	mi.name = "Vidro"
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	mi.mesh = qm
	mi.material_override = _mat_vidro
	mi.position = c + Vector3(0, 0, 0.012)
	add_child(mi)


func _toldo(x0: float, x1: float, vidro: bool) -> void:
	var forma := str(ident["toldo"][0])
	if forma == "nenhum" and not vidro:
		return
	var cores := [Color(str(ident["toldo"][1])), Color(str(ident["toldo"][2]))]
	var y := ALTURA - 0.08
	var sai := 1.05
	var cai := 0.42
	for lado in [[x0 + 0.02, -VAO - 0.02], [VAO + 0.02, x1 - 0.02]]:
		var a: float = lado[0]
		var b: float = lado[1]
		if b - a < 0.4:
			continue
		var n := maxi(int(roundf((b - a) / 0.36)), 2)
		var w := (b - a) / n
		for k in n:
			var cor: Color = cores[k % 2] if forma in ["listrado", "ondas"] else (cores[0] if forma == "reto" else cores[0].darkened(0.1))
			var xa := a + k * w
			var xb := xa + w
			_face(_st, [Vector3(xa, y, 0.12), Vector3(xb, y, 0.12), Vector3(xb, y - cai, 0.12 + sai), Vector3(xa, y - cai, 0.12 + sai)], cor)
			_face(_st, [Vector3(xa, y - 0.02, 0.12), Vector3(xa, y - cai - 0.02, 0.12 + sai), Vector3(xb, y - cai - 0.02, 0.12 + sai), Vector3(xb, y - 0.02, 0.12)], cor.darkened(0.3))
			var barra: Color = cor if forma != "reto" else cores[1]
			var zf := 0.12 + sai
			if forma == "ondas":  # barra em meia-lua
				var passos := 6
				for i in passos:
					var t0 := PI * i / passos
					var t1 := PI * (i + 1) / passos
					var xm := (xa + xb) / 2.0
					_dupla([Vector3(xm, y - cai, zf), Vector3(xm - cos(t0) * w / 2.0, y - cai - 0.03 - sin(t0) * 0.17, zf), Vector3(xm - cos(t1) * w / 2.0, y - cai - 0.03 - sin(t1) * 0.17, zf)], barra)
			else:
				_dupla([Vector3(xa, y - cai, zf), Vector3(xb, y - cai, zf), Vector3(xb, y - cai - 0.17, zf), Vector3(xa, y - cai - 0.17, zf)], barra)
		for x in [a, b]:  # fecha os lados
			_dupla([Vector3(x, y, 0.12), Vector3(x, y - cai, 0.12 + sai), Vector3(x, y - cai, 0.12)], cores[0].darkened(0.12))


func _letreiro(c: Vector3, larg: float, alt: float) -> void:
	var estilo := str(ident["letreiro"])
	var placa := Color(str(ident["placa"]))
	var letra := Color(str(ident["letra"]))
	match estilo:
		"caixa":
			_caixa(_st, c, Vector3(larg, alt, 0.16), placa.darkened(0.3))
			_caixa(_st, c + Vector3(0, 0, 0.05), Vector3(larg - 0.12, alt - 0.12, 0.14), placa)
		"luminoso":
			_caixa(_st, c, Vector3(larg, alt, 0.18), placa)
			var n := int(larg / 0.34)
			for k in n + 1:
				for s in [-1.0, 1.0]:
					_bolha(_luz, c + Vector3(-larg / 2.0 + 0.1 + k * (larg - 0.2) / n, s * (alt / 2.0 - 0.07), 0.11), 0.045, Color("#FFF0C0"))
		"neon":
			_caixa(_st, c, Vector3(larg, alt, 0.1), placa)
			for q in [[Vector3(0, alt / 2.0 - 0.06, 0.07), Vector3(larg - 0.12, 0.035, 0.035)], [Vector3(0, -alt / 2.0 + 0.06, 0.07), Vector3(larg - 0.12, 0.035, 0.035)],
					[Vector3(-larg / 2.0 + 0.06, 0, 0.07), Vector3(0.035, alt - 0.12, 0.035)], [Vector3(larg / 2.0 - 0.06, 0, 0.07), Vector3(0.035, alt - 0.12, 0.035)]]:
				_caixa(_luz, c + q[0], q[1], Color(str(ident["luz"])))
		"madeira":
			for k in 4:
				_caixa(_st, c + Vector3((0.05 if k % 2 else -0.03), alt * (0.375 - k * 0.25), 0), Vector3(larg, alt * 0.24, 0.1), placa.lightened(0.05 * (k % 3)))
			for s in [-1.0, 1.0]:
				_caixa(_st, c + Vector3(s * (larg / 2.0 - 0.35), 0, 0.06), Vector3(0.1, alt + 0.1, 0.05), placa.darkened(0.35))
		_:
			_caixa(_st, c + Vector3(0, -alt * 0.36, 0), Vector3(larg * 0.94, 0.06, 0.08), placa)
	var forma := str(ident["marca"][0])
	var raio := alt * 0.47
	var cm := c + Vector3(-larg / 2.0 + raio + 0.16, 0, 0.13)
	_emblema(forma, cm, raio, letra, placa)
	# o nome, em camadas (a de trás escura) pra parecer letra em relevo
	var texto := nome if nome.length() > 14 else nome.to_upper()
	var livre := larg - raio * 2.0 - 0.55
	var medida := Tema.fonte(true).get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 128)
	var px := minf(livre / maxf(medida.x, 1.0), alt * 0.86 / maxf(medida.y, 1.0))
	for k in 3:
		var l := Label3D.new()
		l.name = "Nome" if k == 2 else "Relevo%d" % k
		l.font = Tema.fonte(true)
		l.font_size = 128
		l.pixel_size = px
		l.outline_size = 0
		l.text = texto
		l.modulate = letra * 1.2 if k == 2 else placa.darkened(0.55)
		l.position = c + Vector3(raio + 0.1 + (2 - k) * 0.016, (k - 2) * 0.016, 0.115 + k * 0.012)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(l)
		if k == 2:
			_nome_no = l


## O emblema: a forma em relevo, com borda, e o ícone na frente.
func _emblema(forma: String, c: Vector3, r: float, borda: Color, fundo: Color) -> void:
	var claro := fundo.lightened(0.75) if fundo.get_luminance() < 0.5 else fundo.lightened(0.35)
	_prisma(contorno(forma), c, r, 0.08, borda)
	_prisma(contorno(forma), c + Vector3(0, 0, 0.03), r * 0.88, 0.08, claro)
	var t := Visuais.icone(str(ident["marca"][1]))
	if t == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Icone"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * (1.3 if forma != "escudo" else 1.15)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.roughness = 0.7
	mi.material_override = m
	mi.position = c + Vector3(0, r * (0.06 if forma in ["escudo", "balao"] else 0.0), 0.086)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Pontos do contorno do emblema, no sentido horário, em raio 1 (o desenho 2D do painel usa o mesmo).
static func contorno(forma: String) -> PackedVector2Array:
	var p := PackedVector2Array()
	match forma:
		"escudo":
			for q in [[-0.86, 0.86], [0.0, 0.98], [0.86, 0.86], [0.88, 0.1], [0.72, -0.42], [0.4, -0.78], [0.0, -1.0], [-0.4, -0.78], [-0.72, -0.42], [-0.88, 0.1]]:
				p.append(Vector2(q[0], q[1]))
		"hexagono":
			for k in 6:
				p.append(Vector2.from_angle(PI / 2.0 - TAU * k / 6.0))
		"quadrado":
			for k in 4:
				var canto: Vector2 = [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)][k] * 0.62
				for i in 5:
					p.append(canto + Vector2.from_angle(PI / 2.0 - PI / 2.0 * k - PI / 8.0 * i) * 0.28)
		"balao":
			for k in 20:
				var a := PI / 2.0 - TAU * k / 20.0
				p.append(Vector2(cos(a), sin(a) * 0.82 + 0.12))
				if k == 11:
					p.append(Vector2(-0.62, -1.0))
		_:
			for k in 28:
				p.append(Vector2.from_angle(PI / 2.0 - TAU * k / 28.0))
	return p


func _prisma(pts: PackedVector2Array, c: Vector3, r: float, prof: float, cor: Color) -> void:
	var meio := c + Vector3(0, 0, prof / 2.0)
	for k in pts.size():
		var a := pts[k] * r
		var b := pts[(k + 1) % pts.size()] * r
		var fa := meio + Vector3(a.x, a.y, 0)
		var fb := meio + Vector3(b.x, b.y, 0)
		_face(_st, [meio, fa, fb], cor)
		_face(_st, [fa, fa - Vector3(0, 0, prof), fb - Vector3(0, 0, prof), fb], cor.darkened(0.18))


## A medalha do nível: cresce com a casa. A cor é a do título dela e cada título ganho põe mais uma estrelinha em volta.
## Do lado do letreiro se couber, senão em cima da ponta da fachada.
func _medalha(x1: float, fim_letreiro: float) -> void:
	var e := Progressao.estagio(nivel)
	var cor := Color(str(e.get("cor", "#A9714B")))
	var livre := x1 - fim_letreiro
	var r := 0.4
	var c := Vector3(fim_letreiro + livre / 2.0, ALTURA + 0.66, 0.46) if livre > 1.0 else Vector3(x1 - 0.6, ALTURA + 1.72, 0.4)
	var ouro := Color("#F2C14E")
	for s in [-1.0, 1.0]:  # as pontas da fita
		_caixa(_st, c + Vector3(s * 0.15, -r - 0.05, -0.01), Vector3(0.17, 0.3, 0.05), Color("#C0392B").darkened(0.12 if s > 0.0 else 0.0))
	_prisma(contorno(""), c, r, 0.1, cor.darkened(0.35))
	_prisma(contorno(""), c + Vector3(0, 0, 0.03), r * 0.88, 0.1, cor)
	_prisma(contorno(""), c + Vector3(0, 0, 0.05), r * 0.68, 0.1, Color("#FFF8EA"))
	var n := (Dados.evolucao.get("estagios", []) as Array).find(e)
	for k in n:  # um botão dourado por título, em arco por cima
		var a := PI / 2.0 + (k - (n - 1) / 2.0) * 0.42
		_prisma(contorno("hexagono"), c + Vector3(cos(a) * r * 1.02, sin(a) * r * 1.02, 0.09), 0.075, 0.06, ouro)
	var l := Label3D.new()
	l.name = "Nivel"
	l.font = Tema.fonte(true)
	l.font_size = 96
	l.pixel_size = r * 0.0082
	l.outline_size = 0
	l.text = str(nivel)
	l.modulate = cor.darkened(0.6)
	l.position = c + Vector3(0, 0, 0.112)
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)


func _arandelas(x0: float, x1: float) -> void:
	var n := clampi(int((x1 - x0) / 3.2), 2, 5)
	for k in n:
		var x := lerpf(x0 + 0.7, x1 - 0.7, float(k) / (n - 1))
		var topo := Vector3(x, ALTURA + 1.42, 0.5)
		_caixa(_st, topo, Vector3(0.05, 0.22, 0.05), Color("#2E2A33"))
		_caixa(_st, topo + Vector3(0, 0.1, 0.24), Vector3(0.05, 0.05, 0.5), Color("#2E2A33"))
		_caixa(_st, topo + Vector3(0, 0.06, 0.5), Vector3(0.26, 0.09, 0.2), Color("#2E2A33"))
		_caixa(_luz, topo + Vector3(0, 0.0, 0.5), Vector3(0.2, 0.04, 0.15), Color(str(ident["luz"])))


func _enfeite(x0: float, x1: float) -> void:
	var cor := Color(str(ident["toldo"][1]))
	var cor2 := Color(str(ident["toldo"][2]))
	match str(ident["enfeite"]):
		"vasos":
			for x in [-VAO - 0.42, VAO + 0.42]:
				_torre(Vector3(x, 0, 0.42), 0.2, 0.27, 0.42, cor)
				for k in 7:
					var a := TAU * k / 7.0
					_bolha(_st, Vector3(x + cos(a) * 0.14, 0.6 + (k % 3) * 0.1, 0.42 + sin(a) * 0.14), 0.17, Color("#4E9A5B").lightened(0.06 * (k % 3)))
				for k in 4:
					_bolha(_st, Vector3(x + cos(k * 1.7) * 0.2, 0.72 + (k % 2) * 0.12, 0.5 + sin(k * 1.7) * 0.12), 0.055, cor2)
		"cavalete":
			var x := VAO + 0.75
			for s in [-1.0, 1.0]:
				var xf := Transform3D(Basis(Vector3.RIGHT, 0.2 * s), Vector3(x, 0.52, 1.75 - s * 0.12))
				_caixa(_st, Vector3.ZERO, Vector3(0.62, 1.04, 0.04), Color("#8A5A3C"), xf)
				_caixa(_st, Vector3(0, 0.05, -0.012 * s), Vector3(0.5, 0.78, 0.05), Color("#2F3B36"), xf)
			for k in 3:
				var xf := Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(x, 0.52, 1.87))
				_caixa(_st, Vector3(0, 0.27 - k * 0.19, 0.03), Vector3(0.34 - 0.08 * (k % 2), 0.05, 0.02), [cor2, Color("#FFF6E6"), cor.lightened(0.3)][k], xf)
		"bandeirinhas":
			var n := int((x1 - x0) / 0.42)
			for k in n:
				var t0 := float(k) / n
				var xk := lerpf(x0, x1, t0)
				var y := 2.42 - 0.16 * absf(sin(t0 * PI * 3.0))
				_dupla([Vector3(xk, y, 1.3), Vector3(xk + 0.3, y, 1.3), Vector3(xk + 0.15, y - 0.3, 1.3)], [cor, cor2, Color("#E4572E"), Color("#3E8A5E")][k % 4])
				_caixa(_st, Vector3(xk + 0.21, y + 0.01, 1.3), Vector3(0.44, 0.015, 0.015), Color("#FFF6E6"))
		"baloes":
			for s in [-1.0, 1.0]:
				for k in 6:
					var p := Vector3(s * (VAO + 0.18) + sin(k * 2.1) * 0.14, 1.75 + (k % 3) * 0.24, 0.42 + cos(k * 2.1) * 0.12)
					_bolha(_st, p, 0.17, [cor, cor2, Color("#E4572E"), Color("#FFC93C"), Color("#2F7FD6"), Color("#D9698A")][k])
				_caixa(_st, Vector3(s * (VAO + 0.18), 0.82, 0.42), Vector3(0.012, 1.6, 0.012), Color("#FFF6E6"))


# --- Traços ---------------------------------------------------------------------------------------

static func _face(st: SurfaceTool, p: Array, cor: Color) -> void:
	var n: Vector3 = (Vector3(p[2]) - p[0]).cross(Vector3(p[1]) - p[0]).normalized()
	for t in p.size() - 2:
		for i in [0, t + 1, t + 2]:
			st.set_color(cor)
			st.set_normal(n)
			st.add_vertex(p[i])


func _dupla(p: Array, cor: Color) -> void:
	_face(_st, p, cor)
	var v := p.duplicate()
	v.reverse()
	_face(_st, v, cor.darkened(0.08))


static func _caixa(st: SurfaceTool, c: Vector3, t: Vector3, cor: Color, xf := Transform3D.IDENTITY) -> void:
	var h := t / 2.0
	for e in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[e] = s
			var u := Vector3.ZERO
			u[(e + 1) % 3] = 1.0
			var v := n.cross(u)
			var m := c + n * h[e]
			var du := u * h
			var dv := v * h
			_face(st, [xf * (m - du - dv), xf * (m - du + dv), xf * (m + du + dv), xf * (m + du - dv)], cor)


static func _bolha(st: SurfaceTool, c: Vector3, r: float, cor: Color) -> void:
	for a in 6:
		for b in 4:
			var p := func(i: int, j: int) -> Vector3:
				var la := PI * j / 4.0
				var lo := TAU * i / 6.0
				return c + Vector3(sin(la) * cos(lo), cos(la), sin(la) * sin(lo)) * r
			var q := [p.call(a, b), p.call(a + 1, b), p.call(a + 1, b + 1), p.call(a, b + 1)]
			for t in [[0, 1, 2], [0, 2, 3]]:
				for i: int in t:
					st.set_color(cor)
					st.set_normal((Vector3(q[i]) - c).normalized())
					st.add_vertex(q[i])


func _torre(c: Vector3, r0: float, r1: float, h: float, cor: Color) -> void:
	for k in 10:
		var a := Vector3(cos(TAU * k / 10.0), 0, sin(TAU * k / 10.0))
		var b := Vector3(cos(TAU * (k + 1) / 10.0), 0, sin(TAU * (k + 1) / 10.0))
		_face(_st, [c + a * r0, c + a * r1 + Vector3(0, h, 0), c + b * r1 + Vector3(0, h, 0), c + b * r0], cor)
		_face(_st, [c + Vector3(0, h - 0.04, 0), c + b * r1 + Vector3(0, h - 0.04, 0), c + a * r1 + Vector3(0, h - 0.04, 0)], Color("#5A3E2B"))


## Texturas de revestimento em tons de cinza claro (a cor vem do material), desenhadas uma vez: 1 textura = 1 m.
static func textura(id: String) -> ImageTexture:
	if _texturas.has(id):
		return _texturas[id]
	var n := LADO_TEX
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tom := {}
	for y in n:
		for x in n:
			var v := 1.0
			var cor := Color.WHITE
			match id:
				"tijolo":
					var fila := y / 16
					var xx := (x + (16 if fila % 2 else 0)) % n
					var junta := y % 16 < 2 or xx % 32 < 2
					var k := Vector2i(xx / 32, fila)
					if not tom.has(k):
						tom[k] = rng.randf_range(0.82, 1.0)
					v = 1.0 if junta else float(tom[k]) * 0.9
				"pastilha":
					var k := Vector2i(x / 16, y / 16)
					if not tom.has(k):
						tom[k] = rng.randf_range(0.88, 1.0)
					v = 0.78 if x % 16 < 1 or y % 16 < 1 else float(tom[k])
				"madeira":
					var t := x / 16
					if not tom.has(t):
						tom[t] = rng.randf_range(0.84, 1.0)
					v = 0.62 if x % 16 < 1 else float(tom[t]) * (0.96 + 0.04 * sin(y * 0.2 + t * 9.0 + sin(x * 0.7)))
				"chapa":
					v = 0.86 + 0.14 * sin(x * TAU / 16.0)
				"pedra":
					var fila := y / 32
					var xx := (x + fila * 27) % n
					var k := Vector2i(xx / 43, fila)
					if not tom.has(k):
						tom[k] = rng.randf_range(0.78, 1.0)
					v = 0.66 if y % 32 < 2 or xx % 43 < 2 else float(tom[k])
				"vidro":
					var d := x + y
					var f := 1.0 - float(y) / n
					cor = Color("#2C4358").lerp(Color("#7FB0C8"), f * 0.7)
					if d % 150 > 50 and d % 150 < 74 or d % 150 > 84 and d % 150 < 92:
						cor = cor.lightened(0.22)
				_:
					v = 0.97 + 0.03 * sin(x * 0.4 + sin(y * 0.3) * 2.0) * sin(y * 0.45)
			img.set_pixel(x, y, cor if id == "vidro" else Color(v, v, v))
	img.generate_mipmaps()
	_texturas[id] = ImageTexture.create_from_image(img)
	return _texturas[id]
