class_name FigurinoPecas
extends RefCounted
## Desenho das roupas e acessórios do guarda-roupa: malhas pequenas, com a cor nos vértices, presas nos ossos do boneco.
## As medidas são do corpo em repouso: chão em y 0, peito até y 0,59 com a frente em z 0,2, cabeça de 0,6 a 1,175 com 0,32 de
## meia largura e a frente em z 0,28.

## De que é feita cada peça (Roupa). O que não está aqui é algodão; corrente e medalha trocam pra metal no meio do desenho.
const DE_QUE := {"moletom": Roupa.MALHA, "time": Roupa.MALHA, "agasalho": Roupa.MALHA, "cachecol": Roupa.MALHA, "gorro": Roupa.MALHA,
	"faixa": Roupa.MALHA, "terno": Roupa.LA, "smoking": Roupa.LA, "colete": Roupa.LA, "jaqueta": Roupa.LA, "boina": Roupa.LA,
	"cartola": Roupa.LA, "mago": Roupa.LA, "quepe": Roupa.LA, "capa": Roupa.LA, "bolsa": Roupa.COURO, "oculos": Roupa.LISO,
	"fones": Roupa.LISO, "fita_metrica": Roupa.LISO, "cracha": Roupa.LISO}

static var _mat: StandardMaterial3D
static var _malhas := {}


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.82
	return _mat


## A peça pronta pra pendurar. Roupa e extra vão no osso "torso", chapéu e óculos no "head".
static func criar(id: String, p: Dictionary, tinta := "") -> MeshInstance3D:
	var chave := id + "|" + tinta
	if not _malhas.has(chave):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c: Array = (p.get("c", []) as Array).map(func(h): return Color(str(h)))
		var camisa := Color(str(p.get("cores", {}).get("camisa", "#FFF6E3")))
		if tinta != "":
			if p["lugar"] == "roupa":
				camisa = Color(tinta)
			elif not c.is_empty():
				c[0] = Color(tinta)
		var feitio := str(p.get("feitio", ""))
		st.set_uv(Vector2(DE_QUE.get(feitio, Roupa.ALGODAO), 0))  # o UV leva a matéria de cada pedaço até o _acabar
		_desenhar(st, p, c, camisa)
		_malhas[chave] = _acabar(st.commit(), str(p.get("lugar", "")) == "roupa")
	var mi := MeshInstance3D.new()
	mi.name = "Figurino_" + str(p.get("lugar", "peca"))
	mi.mesh = _malhas[chave]
	mi.add_to_group(Roupa.GRUPO)
	mi.material_override = Roupa.material(null) if Roupa.ligada() else null
	return mi


static func _acabar(m: ArrayMesh, no_corpo: bool) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	for i in v.size():
		c0.append_array([v[i].x, v[i].y, v[i].z, uv[i].x])
		c1.append_array([1.0, 0.0, 0.6, 0.8 if no_corpo else 0.0])
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_TEX_UV] = null
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Roupa.FORMATO)
	r.surface_set_material(0, material())
	return r


static func _desenhar(st: SurfaceTool, p: Dictionary, c: Array, camisa: Color) -> void:
	match str(p.get("feitio", "")):
		"camiseta":
			_casca(st, camisa, 0.3)
			_estrela(st, Vector3(0, 0.44, 0.222), 0.085, c[0])
		"polo":
			_casca(st, camisa, 0.3)
			_gola(st, c[0])
			_cx(st, 0, 0.5, 0.222, 0.05, 0.13, 0.012, c[0])
			for y in [0.47, 0.53]:
				_cx(st, 0, y, 0.23, 0.018, 0.018, 0.01, camisa.darkened(0.3))
			_cx(st, 0.13, 0.49, 0.22, 0.07, 0.05, 0.012, c[0])
		"xadrez":
			_casca(st, camisa, 0.29)
			for x in [-0.2, -0.1, 0.1, 0.2]:
				_cx(st, x, 0.44, 0.0, 0.03, 0.302, 0.442, c[0])
			for y in [0.34, 0.43, 0.52]:
				_cx(st, 0, y, 0.0, 0.542, 0.024, 0.446, c[1])
			_cx(st, 0, 0.44, 0.222, 0.05, 0.3, 0.012, camisa.lightened(0.12))
			for y in [0.35, 0.43, 0.51]:
				_cx(st, 0, y, 0.23, 0.02, 0.02, 0.01, Color("#FFF6E3"))
			_gola(st, camisa.darkened(0.12))
		"moletom":
			_casca(st, camisa, 0.27)
			_cx(st, 0, 0.29, 0.0, 0.55, 0.045, 0.45, c[0])
			_trapezio(st, 0.36, 0.33, 0.24, 0.36, 0.226, c[0])
			_cx(st, 0, 0.575, -0.15, 0.4, 0.11, 0.17, c[0])  # o capuz caído nas costas
			_cx(st, 0, 0.55, -0.24, 0.28, 0.16, 0.08, c[0].darkened(0.08))
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.055, 0.51, 0.226, 0.014, 0.12, 0.014, c[1])
				_cx(st, s * 0.055, 0.445, 0.226, 0.022, 0.024, 0.02, c[1])
		"time":
			_casca(st, camisa, 0.28)
			_gola(st, c[0])
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.262, 0.43, 0.0, 0.02, 0.3, 0.2, c[0])
			_cx(st, 0, 0.29, 0.0, 0.546, 0.02, 0.446, c[0])
			_numero(st, int(p.get("numero", 10)), 0.42, 0.225, 1.0, c[1])
			_numero(st, int(p.get("numero", 10)), 0.42, -0.225, -1.0, c[1])
		"agasalho":
			_casca(st, camisa, 0.27)
			_cx(st, 0, 0.43, 0.222, 0.02, 0.31, 0.012, c[0])
			_cx(st, 0, 0.29, 0.0, 0.55, 0.04, 0.45, c[1])
			_cx(st, 0, 0.59, 0.0, 0.34, 0.05, 0.36, camisa.darkened(0.12))
			for s in [-1.0, 1.0]:
				for k in 3:
					_cx(st, s * (0.14 + k * 0.04), 0.5, 0.222, 0.016, 0.16, 0.012, c[0])
		"social":
			_casca(st, camisa, 0.3)
			_abotoadura(st, camisa.darkened(0.12))
			_gola(st, c[1])
			_gravata(st, c[0], 0.225)
		"colete":
			_casca(st, camisa, 0.33)
			_colete(st, c[0])
			_gola(st, camisa)
			_borboleta(st, c[1])
			_corrente(st, c[2])
		"jaqueta":
			_casca(st, c[0], 0.27)
			_cx(st, 0, 0.29, 0.0, 0.55, 0.045, 0.45, c[1])
			_cx(st, 0, 0.585, 0.0, 0.36, 0.04, 0.38, c[1])
			_cx(st, 0, 0.44, 0.221, 0.09, 0.28, 0.01, camisa)
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.048, 0.44, 0.226, 0.014, 0.28, 0.012, c[1])
				_cx(st, s * 0.16, 0.35, 0.222, 0.075, 0.016, 0.012, c[1])
			_estrela(st, Vector3(0.155, 0.49, 0.226), 0.05, c[1])
		"jaleco":
			_casca(st, camisa, 0.2, 0.275)
			_cx(st, 0, 0.45, 0.224, 0.1, 0.28, 0.01, c[1])
			_cx(st, 0, 0.27, 0.224, 0.012, 0.14, 0.012, camisa.darkened(0.2))
			_lapelas(st, camisa.darkened(0.06), 0.232)
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.165, 0.29, 0.226, 0.11, 0.1, 0.014, camisa.darkened(0.07))
			_cx(st, 0.15, 0.475, 0.226, 0.09, 0.07, 0.014, camisa.darkened(0.07))
			_cx(st, 0.13, 0.52, 0.236, 0.014, 0.05, 0.014, c[0])
			_cx(st, 0.165, 0.52, 0.236, 0.014, 0.05, 0.014, Color("#E4572E"))
		"carteiro":
			_casca(st, camisa, 0.29)
			_abotoadura(st, camisa.darkened(0.2))
			_gola(st, c[0])
			_cx(st, 0, 0.36, 0.0, 0.546, 0.035, 0.446, c[0])
			_cx(st, 0.14, 0.5, 0.224, 0.1, 0.066, 0.014, c[1])
			_dobra(st, Vector3(0.14, 0.5, 0.233), 0.1, 0.066, c[0])
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.2, 0.592, 0.0, 0.12, 0.022, 0.16, c[0])
		"macacao":
			_casca(st, camisa, 0.33)
			st.set_uv(Vector2(Roupa.JEANS, 0))
			_cx(st, 0, 0.32, 0.0, 0.556, 0.1, 0.456, c[0])
			_cx(st, 0, 0.42, 0.226, 0.3, 0.2, 0.016, c[0])
			_cx(st, 0, 0.42, 0.237, 0.15, 0.1, 0.01, c[0].lightened(0.12))
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.13, 0.55, 0.223, 0.05, 0.1, 0.016, c[0])
				st.set_uv(Vector2(Roupa.METAL, 0))
				_cx(st, s * 0.13, 0.5, 0.24, 0.034, 0.034, 0.012, c[1])
				st.set_uv(Vector2(Roupa.JEANS, 0))
				_cx(st, s * 0.13, 0.592, 0.0, 0.05, 0.016, 0.44, c[0])
				_cx(st, s * 0.13, 0.45, -0.224, 0.05, 0.28, 0.016, c[0])
		"havaiana":
			_casca(st, camisa, 0.27)
			_cx(st, 0, 0.43, 0.2215, 0.08, 0.31, 0.01, c[1])
			_lapelas(st, camisa.lightened(0.1), 0.23)
			var k := 0
			for q in [Vector2(-0.17, 0.5), Vector2(0.17, 0.45), Vector2(-0.12, 0.37), Vector2(0.2, 0.33), Vector2(-0.22, 0.31), Vector2(0.11, 0.55)]:
				for lado in [1.0, -1.0]:
					_flor(st, Vector3(q.x * lado, q.y, 0.224 * lado), 0.036, c[(k % 2) * 2], c[1], lado)
				k += 1
		"terno":
			_casca(st, camisa, 0.24, 0.275)
			_peito_social(st, c[1])
			_gravata(st, c[0], 0.234)
			_lapelas(st, camisa.darkened(0.22), 0.236)
			_cx(st, 0, 0.29, 0.226, 0.012, 0.09, 0.012, camisa.darkened(0.35))
			for y in [0.33, 0.27]:
				_cx(st, 0.024, y, 0.234, 0.026, 0.026, 0.012, camisa.darkened(0.45))
			_cx(st, 0.155, 0.475, 0.228, 0.07, 0.02, 0.014, camisa.darkened(0.25))
			_cx(st, 0.155, 0.492, 0.228, 0.045, 0.026, 0.012, c[0])
		"smoking":
			_casca(st, camisa, 0.24, 0.275)
			_peito_social(st, Color("#FFFFFF"))
			_lapelas(st, c[0], 0.236)
			_borboleta(st, c[0])
			for y in [0.4, 0.45]:
				_cx(st, 0, y, 0.232, 0.018, 0.018, 0.01, c[0])
			_cx(st, 0, 0.3, 0.0, 0.556, 0.03, 0.456, c[0])
			_flor(st, Vector3(0.17, 0.52, 0.238), 0.03, Color("#C8322B"), c[1], 1.0)
		# --- extras
		"cracha":
			for s in [-1.0, 1.0]:
				_tira(st, Vector3(s * 0.13, 0.6, 0.2), Vector3(s * 0.012, 0.44, 0.247), 0.016, c[0])
			_cx(st, 0, 0.395, 0.25, 0.1, 0.12, 0.014, c[1])
			_cx(st, 0, 0.44, 0.26, 0.1, 0.03, 0.006, c[0])
			_cx(st, -0.02, 0.39, 0.26, 0.036, 0.04, 0.006, Color("#EEB993"))
			_cx(st, 0.028, 0.4, 0.26, 0.026, 0.008, 0.006, Color("#8A8F9A"))
			_cx(st, 0.028, 0.38, 0.26, 0.026, 0.008, 0.006, Color("#8A8F9A"))
		"cachecol":
			_cx(st, 0, 0.6, 0.0, 0.46, 0.075, 0.47, c[0])
			_cx(st, 0.1, 0.47, 0.245, 0.09, 0.22, 0.03, c[0])
			for y in [0.4, 0.45]:
				_cx(st, 0.1, y, 0.247, 0.092, 0.018, 0.034, c[1])
			for x in [0.07, 0.1, 0.13]:
				_cx(st, x, 0.35, 0.245, 0.014, 0.03, 0.02, c[1])
		"fita_metrica":
			for s in [-1.0, 1.0]:
				_tira(st, Vector3(s * 0.12, 0.61, 0.12), Vector3(s * 0.14, 0.56, 0.236), 0.035, c[0])
				var fim := 0.36 if s > 0 else 0.3
				_tira(st, Vector3(s * 0.14, 0.56, 0.24), Vector3(s * 0.15, fim, 0.244), 0.035, c[0])
				var y := 0.54
				while y > fim + 0.01:
					_cx(st, s * 0.145 + 0.006, y, 0.247, 0.016, 0.005, 0.006, c[1])
					y -= 0.025
			_cx(st, 0, 0.61, -0.16, 0.26, 0.012, 0.035, c[0])
		"medalha":
			for s in [-1.0, 1.0]:
				_tira(st, Vector3(s * 0.14, 0.6, 0.2), Vector3(0, 0.42, 0.246), 0.034, c[0])
			st.set_uv(Vector2(Roupa.METAL, 0))
			_disco(st, Vector3(0, 0.38, 0.252), 0.062, 0.02, c[1])
			_estrela(st, Vector3(0, 0.38, 0.268), 0.036, c[1].darkened(0.25))
		"mochila":
			_cx(st, 0, 0.44, -0.33, 0.36, 0.34, 0.18, c[0])
			_cx(st, 0, 0.38, -0.44, 0.26, 0.17, 0.06, c[0].lightened(0.1))
			_cx(st, 0, 0.6, -0.33, 0.3, 0.04, 0.15, c[1])
			_cx(st, 0, 0.45, -0.475, 0.2, 0.014, 0.012, c[1])
			for s in [-1.0, 1.0]:
				_cx(st, s * 0.165, 0.46, 0.235, 0.05, 0.27, 0.016, c[1])
				_cx(st, s * 0.165, 0.6, -0.01, 0.05, 0.016, 0.5, c[1])
		"bolsa":
			_tira(st, Vector3(-0.17, 0.6, 0.2), Vector3(0.25, 0.32, 0.24), 0.045, c[1])
			_tira(st, Vector3(0.25, 0.32, -0.235), Vector3(-0.17, 0.6, -0.235), 0.045, c[1], -1.0)
			_cx(st, 0.33, 0.24, 0.0, 0.12, 0.24, 0.32, c[0])
			_cx(st, 0.395, 0.3, 0.0, 0.02, 0.13, 0.33, c[1])
			_cx(st, 0.408, 0.25, 0.0, 0.014, 0.04, 0.05, Color("#E0B14A"))
			_cx(st, 0.32, 0.37, 0.05, 0.05, 0.08, 0.14, Color("#FFF7E8"))
		"capa":
			_cx(st, 0, 0.6, 0.0, 0.42, 0.035, 0.45, c[0].darkened(0.1))
			var a := [Vector3(-0.2, 0.6, -0.235), Vector3(0.2, 0.6, -0.235), Vector3(0.33, 0.1, -0.42), Vector3(-0.33, 0.1, -0.42)]
			Fachada._face(st, a, c[0])
			a.reverse()
			Fachada._face(st, a, c[0].darkened(0.15))
			_disco(st, Vector3(0.0, 0.575, 0.236), 0.035, 0.02, c[1])
		# --- rosto
		"oculos":
			_oculos(st, str(p.get("forma", "redondo")), c[0])
		# --- chapéus (y 0 = topo da cabeça)
		"gorro":
			_volta(st, [[0.34, -0.12], [0.355, -0.02], [0.345, 0.0]], c[1])
			_volta(st, [[0.335, 0.0], [0.31, 0.1], [0.22, 0.18], [0.0, 0.22]], c[0])
			Fachada._bolha(st, Vector3(0, 0.25, 0), 0.07, c[1])
		"faixa":
			_volta(st, [[0.0, -0.02], [0.338, -0.17], [0.342, -0.16], [0.342, -0.09], [0.33, -0.085]], c[0], true)
			_cx(st, 0, -0.125, 0.0, 0.69, 0.016, 0.02, c[1])
			_cx(st, 0, -0.125, 0.335, 0.05, 0.05, 0.02, c[1])
		"fones":
			for k in 9:
				var a1 := PI * k / 9.0
				var a2 := PI * (k + 1) / 9.0
				var r := 0.355
				var m := Vector3(cos((a1 + a2) / 2.0) * r, sin((a1 + a2) / 2.0) * 0.36 - 0.3, 0)
				Fachada._caixa(st, Vector3.ZERO, Vector3(0.04, 0.14, 0.07), c[0], Transform3D(Basis(Vector3.BACK, (a1 + a2) / 2.0), m))
			for s in [-1.0, 1.0]:
				Fachada._caixa(st, Vector3(s * 0.36, -0.33, 0), Vector3(0.09, 0.19, 0.17), c[0])
				Fachada._caixa(st, Vector3(s * 0.41, -0.33, 0), Vector3(0.02, 0.1, 0.1), c[1])
			_tira(st, Vector3(-0.38, -0.4, 0.06), Vector3(-0.2, -0.46, 0.31), 0.02, c[0])
			Fachada._bolha(st, Vector3(-0.19, -0.46, 0.32), 0.03, c[1])
		"gatinho":
			for k in 9:
				var a1 := PI * (k + 0.5) / 9.0
				Fachada._caixa(st, Vector3.ZERO, Vector3(0.025, 0.13, 0.05), c[0], Transform3D(Basis(Vector3.BACK, a1), Vector3(cos(a1) * 0.34, sin(a1) * 0.33 - 0.3, 0)))
			for s in [-1.0, 1.0]:
				_orelha(st, s * 0.19, c[0], c[1])
		"boina":
			_volta(st, [[0.29, -0.06], [0.3, -0.02], [0.4, 0.03], [0.38, 0.09], [0.24, 0.13], [0.0, 0.14]], c[0])
			_cx(st, 0, -0.045, 0.32, 0.3, 0.022, 0.16, c[1])
			_disco(st, Vector3(0, 0.15, 0), 0.03, 0.03, c[1], Vector3.UP)
		"quepe":
			_volta(st, [[0.33, -0.09], [0.335, 0.0], [0.4, 0.09], [0.36, 0.13], [0.0, 0.14]], c[0])
			_volta(st, [[0.338, -0.05], [0.342, -0.045], [0.342, -0.005], [0.336, 0.0]], c[1], true)
			_cx(st, 0, -0.085, 0.36, 0.42, 0.022, 0.18, Color("#23262E"))
			_disco(st, Vector3(0, 0.045, 0.375), 0.04, 0.03, c[1])
		"palha":
			_volta(st, [[0.0, -0.05], [0.56, -0.06], [0.56, -0.04], [0.31, -0.03], [0.29, 0.13], [0.0, 0.15]], c[0])
			_volta(st, [[0.312, -0.03], [0.316, -0.02], [0.306, 0.04], [0.3, 0.045]], c[1], true)
		"mago":
			_volta(st, [[0.0, -0.06], [0.52, -0.07], [0.52, -0.05], [0.31, -0.03], [0.22, 0.2], [0.11, 0.42], [0.0, 0.62]], c[0])
			_volta(st, [[0.312, -0.03], [0.318, -0.02], [0.296, 0.05], [0.288, 0.055]], c[1], true)
			for q in [Vector3(0.12, 0.14, 0.235), Vector3(-0.1, 0.27, 0.17)]:
				_estrela(st, q, 0.05, c[1])
		"cartola":
			_volta(st, [[0.0, -0.05], [0.46, -0.05], [0.47, -0.03], [0.3, -0.02], [0.28, 0.1], [0.32, 0.36], [0.0, 0.36]], c[0])
			_volta(st, [[0.302, -0.02], [0.306, -0.015], [0.292, 0.06], [0.284, 0.065]], c[1], true)


# --- Blocos ---------------------------------------------------------------------------------

static func _cx(st: SurfaceTool, x: float, y: float, z: float, w: float, h: float, d: float, cor: Color) -> void:
	Fachada._caixa(st, Vector3(x, y, z), Vector3(w, h, d), cor)


## O pano em volta do tronco, da gola até `y0`, com a barra um pouco mais aberta.
static func _casca(st: SurfaceTool, cor: Color, y0: float, meia := 0.268) -> void:
	var topo := 0.592
	var niveis := [[y0, meia + 0.008, 0.226], [0.42, meia - 0.004, 0.219], [0.55, meia - 0.012, 0.215], [topo, meia - 0.05, 0.18]]
	for k in niveis.size() - 1:
		var a: Array = niveis[k]
		var b: Array = niveis[k + 1]
		var cc := 0.05
		var anel := func(n: Array) -> Array:
			var x: float = n[1]
			var z: float = n[2]
			return [Vector3(-x + cc, n[0], z), Vector3(x - cc, n[0], z), Vector3(x, n[0], z - cc), Vector3(x, n[0], -z + cc),
				Vector3(x - cc, n[0], -z), Vector3(-x + cc, n[0], -z), Vector3(-x, n[0], -z + cc), Vector3(-x, n[0], z - cc)]
		var p: Array = anel.call(a)
		var q: Array = anel.call(b)
		for i in 8:
			var j := (i + 1) % 8
			Fachada._face(st, [p[i], q[i], q[j], p[j]], cor if i != 4 else cor.darkened(0.04))
		if k == niveis.size() - 2:
			var tampa := q.duplicate()
			tampa.reverse()
			Fachada._face(st, tampa, cor)
		if k == 0:
			Fachada._face(st, p, cor.darkened(0.3))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	Fachada._face(st, [a, b, c], cor)
	Fachada._face(st, [c, b, a], cor)


static func _quad(st: SurfaceTool, p: Array, cor: Color) -> void:
	Fachada._face(st, p, cor)
	var v := p.duplicate()
	v.reverse()
	Fachada._face(st, v, cor)


static func _trapezio(st: SurfaceTool, larg_b: float, y0: float, larg_t: float, y1: float, z: float, cor: Color) -> void:
	_quad(st, [Vector3(-larg_b / 2, y0, z), Vector3(-larg_t / 2, y1 + 0.06, z), Vector3(larg_t / 2, y1 + 0.06, z), Vector3(larg_b / 2, y0, z)], cor)


## Uma tira reta de a até b, virada pra frente (lado -1: pras costas).
static func _tira(st: SurfaceTool, a: Vector3, b: Vector3, larg: float, cor: Color, _lado := 1.0) -> void:
	var d := (b - a).normalized()
	var lat := d.cross(Vector3.BACK).normalized() * larg / 2.0
	if lat.length() < 0.001:
		lat = Vector3.RIGHT * larg / 2.0
	_quad(st, [a - lat, a + lat, b + lat, b - lat], cor)


static func _gola(st: SurfaceTool, cor: Color) -> void:
	for s in [-1.0, 1.0]:
		_quad(st, [Vector3(s * 0.01, 0.55, 0.23), Vector3(s * 0.02, 0.6, 0.19), Vector3(s * 0.15, 0.6, 0.18), Vector3(s * 0.1, 0.535, 0.232)], cor)
	_cx(st, 0, 0.598, -0.02, 0.33, 0.03, 0.36, cor)


static func _abotoadura(st: SurfaceTool, cor: Color) -> void:
	_cx(st, 0, 0.44, 0.222, 0.012, 0.29, 0.008, cor)
	for y in [0.35, 0.42, 0.49]:
		_cx(st, 0.0, y, 0.226, 0.02, 0.02, 0.01, cor.darkened(0.25))


static func _peito_social(st: SurfaceTool, cor: Color) -> void:
	_tri(st, Vector3(-0.115, 0.595, 0.2), Vector3(0.115, 0.595, 0.2), Vector3(0, 0.345, 0.2305), cor)
	_tri(st, Vector3(-0.115, 0.56, 0.2285), Vector3(0.115, 0.56, 0.2285), Vector3(0, 0.345, 0.2305), cor)


static func _lapelas(st: SurfaceTool, cor: Color, z: float) -> void:
	for s in [-1.0, 1.0]:
		_quad(st, [Vector3(s * 0.09, 0.597, 0.2), Vector3(s * 0.165, 0.597, 0.19), Vector3(s * 0.17, 0.5, z), Vector3(s * 0.085, 0.53, z)], cor)
		_quad(st, [Vector3(s * 0.085, 0.53, z), Vector3(s * 0.17, 0.5, z), Vector3(s * 0.13, 0.475, z), Vector3(0, 0.34, z)], cor)


static func _gravata(st: SurfaceTool, cor: Color, z: float) -> void:
	_quad(st, [Vector3(-0.032, 0.578, z + 0.006), Vector3(0.032, 0.578, z + 0.006), Vector3(0.02, 0.535, z + 0.008), Vector3(-0.02, 0.535, z + 0.008)], cor.darkened(0.12))
	_quad(st, [Vector3(-0.02, 0.535, z + 0.004), Vector3(0.02, 0.535, z + 0.004), Vector3(0.042, 0.4, z + 0.005), Vector3(-0.042, 0.4, z + 0.005)], cor)
	_tri(st, Vector3(-0.042, 0.4, z + 0.005), Vector3(0.042, 0.4, z + 0.005), Vector3(0, 0.355, z + 0.005), cor)


static func _borboleta(st: SurfaceTool, cor: Color) -> void:
	for s in [-1.0, 1.0]:
		_quad(st, [Vector3(s * 0.008, 0.575, 0.245), Vector3(s * 0.075, 0.6, 0.24), Vector3(s * 0.075, 0.53, 0.24), Vector3(s * 0.008, 0.553, 0.245)], cor)
	_cx(st, 0, 0.564, 0.245, 0.028, 0.036, 0.02, cor.darkened(0.15))


static func _colete(st: SurfaceTool, cor: Color) -> void:
	for s in [-1.0, 1.0]:
		_quad(st, [Vector3(s * 0.003, 0.29, 0.236), Vector3(s * 0.21, 0.29, 0.234), Vector3(s * 0.21, 0.59, 0.21), Vector3(s * 0.11, 0.59, 0.21)], cor)
		_tri(st, Vector3(s * 0.003, 0.29, 0.236), Vector3(s * 0.11, 0.59, 0.2355), Vector3(s * 0.003, 0.42, 0.236), cor)
		_cx(st, s * 0.262, 0.4, 0.0, 0.03, 0.2, 0.446, cor.darkened(0.06))
		_cx(st, s * 0.12, 0.37, 0.238, 0.08, 0.014, 0.012, cor.darkened(0.25))
	_cx(st, 0, 0.44, -0.225, 0.44, 0.3, 0.02, cor.darkened(0.12))
	for y in [0.32, 0.37]:
		_cx(st, 0.02, y, 0.24, 0.02, 0.02, 0.012, Color("#E0A93B"))


static func _corrente(st: SurfaceTool, cor: Color) -> void:
	st.set_uv(Vector2(Roupa.METAL, 0))
	for k in 5:
		_cx(st, 0.03 + k * 0.02, 0.35 - sin(PI * k / 4.0) * 0.025, 0.245, 0.016, 0.01, 0.008, cor)


## Envelope: a aba do logotipo do carteiro.
static func _dobra(st: SurfaceTool, c: Vector3, w: float, h: float, cor: Color) -> void:
	_tri(st, c + Vector3(-w / 2, h / 2, 0), c + Vector3(w / 2, h / 2, 0), c + Vector3(0, -h * 0.05, 0), cor)


static func _estrela(st: SurfaceTool, c: Vector3, r: float, cor: Color) -> void:
	for k in 5:
		var a := PI / 2.0 + TAU * k / 5.0
		var p := c + Vector3(cos(a), sin(a), 0) * r
		var e := c + Vector3(cos(a - TAU / 10.0), sin(a - TAU / 10.0), 0) * r * 0.45
		var d := c + Vector3(cos(a + TAU / 10.0), sin(a + TAU / 10.0), 0) * r * 0.45
		_quad(st, [c, e, p, d], cor)


static func _flor(st: SurfaceTool, c: Vector3, r: float, cor: Color, miolo: Color, lado: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		var m := c + Vector3(cos(a), sin(a), 0) * r * 0.75
		var lat := Vector3(-sin(a), cos(a), 0) * r * 0.5
		_quad(st, [c, m - lat, c + Vector3(cos(a), sin(a), 0) * r * 1.3, m + lat], cor)
	Fachada._caixa(st, c + Vector3(0, 0, 0.004 * lado), Vector3(r, r, 0.006) * 0.6, miolo)


const TRACOS := {"0": [1, 1, 1, 0, 1, 1, 1], "1": [0, 0, 1, 0, 0, 1, 0], "7": [1, 0, 1, 0, 0, 1, 0], "9": [1, 1, 1, 1, 0, 1, 1]}

## Número de camisa de time, em traços grossos.
static func _numero(st: SurfaceTool, n: int, y: float, z: float, lado: float, cor: Color) -> void:
	var s := str(n)
	for i in s.length():
		var x := (i - (s.length() - 1) / 2.0) * 0.13
		var t: Array = TRACOS.get(s[i], TRACOS["0"])
		var w := 0.09
		var h := 0.075
		var g := 0.026
		for k in 7:
			if t[k] == 0:
				continue
			var c: Vector2 = [Vector2(0, h), Vector2(-w / 2, h / 2), Vector2(w / 2, h / 2), Vector2.ZERO, Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2), Vector2(0, -h)][k]
			var deitado: bool = k in [0, 3, 6]
			_cx(st, (x + c.x) * lado, y + c.y, z, w + g if deitado else g, g if deitado else h + g, 0.012, cor)


## Peça redonda feita de anéis [raio, altura], de baixo pra cima.
static func _volta(st: SurfaceTool, aneis: Array, cor: Color, aberto := false) -> void:
	var n := 14
	for k in aneis.size() - 1:
		var a: Array = aneis[k]
		var b: Array = aneis[k + 1]
		if aberto and float(a[0]) == 0.0:
			continue
		for i in n:
			var t1 := TAU * i / n
			var t2 := TAU * (i + 1) / n
			var p := [Vector3(cos(t1) * a[0], a[1], sin(t1) * a[0]), Vector3(cos(t2) * a[0], a[1], sin(t2) * a[0]),
				Vector3(cos(t2) * b[0], b[1], sin(t2) * b[0]), Vector3(cos(t1) * b[0], b[1], sin(t1) * b[0])]
			var tom := cor.darkened(0.05 * (i % 2))
			if float(a[0]) < 0.001:
				_tri(st, p[0], p[2], p[3], tom)
			elif float(b[0]) < 0.001:
				_tri(st, p[0], p[1], p[2], tom)
			else:
				_quad(st, p, tom)


static func _disco(st: SurfaceTool, c: Vector3, r: float, esp: float, cor: Color, eixo := Vector3.BACK) -> void:
	var u := Vector3.RIGHT
	var v := eixo.cross(u)
	var n := 12
	for i in n:
		var a := u * cos(TAU * i / n) * r + v * sin(TAU * i / n) * r
		var b := u * cos(TAU * (i + 1) / n) * r + v * sin(TAU * (i + 1) / n) * r
		_tri(st, c + eixo * esp / 2, c + eixo * esp / 2 + a, c + eixo * esp / 2 + b, cor)
		_quad(st, [c + eixo * esp / 2 + a, c + eixo * esp / 2 + b, c - eixo * esp / 2 + b, c - eixo * esp / 2 + a], cor.darkened(0.2))


static func _orelha(st: SurfaceTool, x: float, cor: Color, dentro: Color) -> void:
	var a := Vector3(x - 0.1, -0.03, 0.03)
	var b := Vector3(x + 0.1, -0.03, 0.03)
	var t := Vector3(x + signf(x) * 0.035, 0.2, 0.0)
	var f := Vector3(x, -0.03, -0.07)
	_tri(st, a, b, t, cor)
	_tri(st, a, f, t, cor.darkened(0.1))
	_tri(st, b, f, t, cor.darkened(0.1))
	var g := Vector3(0, 0, 0.006)
	_tri(st, a.lerp(t, 0.12) + Vector3(0.032, 0, 0) + g, b.lerp(t, 0.12) - Vector3(0.032, 0, 0) + g, a.lerp(b, 0.5).lerp(t, 0.72) + g, dentro)


## Óculos no espaço do corpo em repouso: olhos em y 0,8 e x ±0,13, na frente do rosto.
static func _oculos(st: SurfaceTool, forma: String, cor: Color) -> void:
	var z := 0.315
	var y := 0.8
	if forma == "visor":
		_cx(st, 0, y, z - 0.01, 0.56, 0.15, 0.03, Color("#23262E"))
		_cx(st, 0, y, z + 0.008, 0.5, 0.09, 0.012, cor)
		_cx(st, -0.12, y + 0.02, z + 0.015, 0.12, 0.018, 0.006, Color("#E9FFFF"))
		for s in [-1.0, 1.0]:
			_cx(st, s * 0.3, y, 0.14, 0.03, 0.05, 0.34, Color("#23262E"))
		return
	for s in [-1.0, 1.0]:
		var c := Vector3(s * 0.13, y, z)
		if forma == "redondo":
			for k in 12:
				var a := TAU * (k + 0.5) / 12.0
				Fachada._caixa(st, Vector3.ZERO, Vector3(0.02, 0.055, 0.02), cor, Transform3D(Basis(Vector3.BACK, a), c + Vector3(cos(a), sin(a), 0) * 0.093))
		else:
			var w := 0.19
			var h := 0.13
			_cx(st, c.x, y + h / 2, z, w + 0.022, 0.024, 0.022, cor)
			_cx(st, c.x, y - h / 2, z, w + 0.022, 0.018, 0.022, cor)
			for l in [-1.0, 1.0]:
				_cx(st, c.x + l * w / 2, y, z, 0.022, h, 0.022, cor)
			if forma == "escuro":
				_cx(st, c.x, y, z - 0.003, w, h, 0.012, Color("#2A3346"))
				_cx(st, c.x - 0.03, y + 0.025, z + 0.006, 0.07, 0.014, 0.004, Color("#8FA6C9"))
		_cx(st, s * 0.3, y + 0.03, 0.15, 0.016, 0.022, 0.32, cor)
		_cx(st, s * 0.265, y + 0.03, z - 0.005, 0.08, 0.022, 0.018, cor)
	_cx(st, 0, y + 0.02, z, 0.08, 0.02, 0.018, cor)
