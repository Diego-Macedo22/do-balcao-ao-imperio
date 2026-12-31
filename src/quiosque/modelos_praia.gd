class_name ModelosPraia
extends RefCounted
## O que o quiosque tem de desenho próprio e não vem do Blender: garrafa, barril, tulipa, milho, caranguejo, o lixo da
## areia e a lixeira. Cada peça é UMA malha com cor de vértice (um desenho só no celular), feita uma vez e guardada.
## `Visuais.modelo` pergunta aqui quando não existe .glb com o nome: chegou o modelo de verdade, ele toma o lugar sozinho.

const IDS := ["garrafa_cachaca", "barril_chope", "barril_mate", "tulipa", "chope_pronto", "mate_pronto", "dosador", "torneira_chope",
	"milho_espeto_cru", "milho_espeto_pronto", "milho_espeto_queimado", "caranguejo", "caranguejo_pronto", "martelo_toc", "caneca_caldinho", "caldinho_cheio",
	"abanador", "pincel_manteiga", "lixo_copo", "lixo_latinha", "lixo_embalagem", "lixo_canudos", "lixo_coco", "lixo_sabugo", "lixo_espeto", "lixo_guardanapo",
	"lixeira_praia", "saco_praia", "pano_bancada", "marcas_brasa", "coleta_praia", "coleta_tampa", "escova_aco", "restos_bancada",
	"escova_copo", "copo_prateleira", "copo_agua", "luva_papel", "covo", "covo_boia", "balde_caranguejo"]
const VIDRO := Color(0.85, 0.95, 1.0, 0.28)

static var _malhas := {}
static var _mat: StandardMaterial3D
static var _mat_vidro: StandardMaterial3D


static func tem(id: String) -> bool:
	return id in IDS


static func peca(id: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = malha(id)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	return raiz


static func malha(id: String) -> ArrayMesh:
	if not _malhas.has(id):
		_malhas[id] = juntar(_partes(id))
	return _malhas[id]


# --- Uma malha só, com a cor em cada vértice ----------------------------------------------------------

## [[malha simples, cor, onde (Vector3 ou Transform3D)], ...] vira uma malha: o que é opaco numa superfície, o vidro noutra.
static func juntar(partes: Array) -> ArrayMesh:
	var r := ArrayMesh.new()
	for vidro in [false, true]:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var i := PackedInt32Array()
		for p: Array in partes:
			var cor: Color = p[1]
			if (cor.a < 1.0) != vidro:
				continue
			var t: Transform3D = p[2] if p[2] is Transform3D else Transform3D(Basis(), p[2])
			var a := (p[0] as PrimitiveMesh).get_mesh_arrays()
			var base := v.size()
			var giro := t.basis.inverse().transposed()
			for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
				v.append(t * q)
				c.append(cor)
			for q: Vector3 in a[Mesh.ARRAY_NORMAL]:
				n.append((giro * q).normalized())
			for k: int in a[Mesh.ARRAY_INDEX]:
				i.append(base + k)
		if v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = i
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		r.surface_set_material(r.get_surface_count() - 1, _vidro() if vidro else material())
	return r


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.62
	return _mat


static func _vidro() -> StandardMaterial3D:
	if _mat_vidro == null:
		_mat_vidro = StandardMaterial3D.new()
		_mat_vidro.vertex_color_use_as_albedo = true
		_mat_vidro.vertex_color_is_srgb = true
		_mat_vidro.roughness = 0.06
		_mat_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_vidro


static func cil(baixo: float, cima: float, alto: float, lados := 14) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = baixo
	m.top_radius = cima
	m.height = alto
	m.radial_segments = lados
	m.rings = 0
	return m


static func bola(raio: float, lados := 10, aneis := 6) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2.0
	m.radial_segments = lados
	m.rings = aneis
	return m


static func caixa(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func rosca(dentro: float, fora: float, lados := 20) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = dentro
	m.outer_radius = fora
	m.rings = lados
	m.ring_segments = 6
	return m


## Onde, girado (graus) e esticado.
static func em(onde: Vector3, giro := Vector3.ZERO, escala := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(giro * PI / 180.0) * Basis.from_scale(escala), onde)


# --- As peças -------------------------------------------------------------------------------------------

static func _partes(id: String) -> Array:
	match id:
		"garrafa_cachaca": return _garrafa()
		"barril_chope": return _barril(Color("#C9D2D8"), Color("#E3A72B"))
		"barril_mate": return _barril(Color("#C9D2D8"), Color("#4F8A3C"))
		"tulipa": return _tulipa()
		"chope_pronto": return _na_tulipa(Color("#E8A21D"), Color("#F2B940"))
		"mate_pronto": return _na_tulipa(Color("#7A3E16"), Color("#A85E22"))
		"dosador": return [[cil(0.024, 0.01, 0.022), Color("#C9D2D8"), Vector3(0, 0.011, 0)], [rosca(0.008, 0.014), Color("#E3A72B"), Vector3(0, 0.024, 0)],
			[cil(0.012, 0.034, 0.08, 20), VIDRO, Vector3(0, 0.066, 0)], [rosca(0.032, 0.036, 24), Color(0.92, 0.98, 1.0, 0.6), Vector3(0, 0.106, 0)]]
		"torneira_chope": return _torneira()
		"milho_espeto_cru": return _milho([Color("#F6DE7A"), Color("#F2D35E")])
		"milho_espeto_pronto": return _milho([Color("#F0B92F"), Color("#E3981E"), Color("#F4C64A"), Color("#B9701C")])
		"milho_espeto_queimado": return _milho([Color("#3A2A22"), Color("#5A3A22"), Color("#2E2018")])
		"caranguejo": return _caranguejo(Color("#7F8C6E"), Color("#A7B08C"))
		"caranguejo_pronto": return _caranguejo(Color("#D9472B"), Color("#F0805A"))
		"martelo_toc": return [[cil(0.006, 0.005, 0.15, 8), Color("#C99A5B"), Vector3(0, 0.075, 0)], [cil(0.017, 0.017, 0.05, 12), Color("#A9753F"), em(Vector3(0, 0.155, 0), Vector3(0, 0, 90))]]
		"escova_copo": return _escova_copo()
		"copo_prateleira": return [[cil(0.021, 0.018, 0.006, 10), Color(0.8, 0.93, 1.0, 0.85), Vector3(0, 0.003, 0)], [cil(0.018, 0.027, 0.1, 12), Color(0.82, 0.94, 1.0, 0.45), Vector3(0, 0.055, 0)], [rosca(0.0255, 0.0285, 12), Color(0.95, 1.0, 1.0, 0.9), Vector3(0, 0.105, 0)]]
		"copo_agua": return [[cil(0.0185, 0.0245, 0.07, 12), Color(0.62, 0.85, 0.96, 0.6), Vector3(0, 0.041, 0)]] + _partes("copo_prateleira")
		"covo": return _covo()
		"covo_boia": return [[bola(0.09, 12, 7), Color("#FF7A59"), Vector3(0, 0.02, 0)], [cil(0.091, 0.091, 0.03, 14), Color("#FFF8EE"), Vector3(0, 0.02, 0)], [cil(0.012, 0.012, 0.22, 8), Color("#A9753F"), Vector3(0, 0.18, 0)], [caixa(0.12, 0.07, 0.006), Color("#FFC24B"), Vector3(0.065, 0.25, 0)]]
		"balde_caranguejo": return [[cil(0.13, 0.17, 0.26, 18), Color("#2BA6A0"), Vector3(0, 0.13, 0)], [rosca(0.158, 0.182, 20), Color("#23918B"), Vector3(0, 0.26, 0)], [cil(0.152, 0.152, 0.01, 18), Color("#1B6F6B"), Vector3(0, 0.245, 0)], [cil(0.146, 0.152, 0.04, 18), Color("#FFC24B"), Vector3(0, 0.15, 0)]]
		"luva_papel": return [[cil(0.0335, 0.0362, 0.075, 16), Color("#FFF8EE"), Vector3(0, 0.075, 0)], [cil(0.0349, 0.0356, 0.02, 16), Color("#2BA6A0"), Vector3(0, 0.082, 0)], [cil(0.0343, 0.0347, 0.012, 16), Color("#FF7A59"), Vector3(0, 0.06, 0)]]
		"caneca_caldinho": return _caneca(false)
		"caldinho_cheio": return _caneca(true)
		"abanador": return _abanador()
		"pincel_manteiga": return [[cil(0.006, 0.005, 0.11, 8), Color("#A9753F"), Vector3(0, 0.095, 0)], [caixa(0.03, 0.016, 0.013), Color("#C9D2D8"), Vector3(0, 0.035, 0)],
			[caixa(0.028, 0.03, 0.011), Color("#F6E3A6"), Vector3(0, 0.015, 0)]]
		"lixo_copo": return [[cil(0.026, 0.036, 0.085, 12), Color("#F4F1EA"), em(Vector3(0, 0.034, 0), Vector3(0, 0, 82))], [cil(0.0305, 0.0335, 0.024, 12), Color("#E2493B"), em(Vector3(0.008, 0.034, 0), Vector3(0, 0, 82))],
			[cil(0.033, 0.033, 0.003, 12), Color("#7A4A30"), em(Vector3(-0.04, 0.039, 0), Vector3(0, 0, 82))]]
		"lixo_latinha": return [[cil(0.029, 0.027, 0.042, 12), Color("#2BA6A0"), em(Vector3(0.022, 0.029, 0), Vector3(0, 0, 90))], [cil(0.027, 0.029, 0.04, 12), Color("#37B8B1"), em(Vector3(-0.017, 0.033, 0), Vector3(0, 0, 70))],
			[cil(0.025, 0.025, 0.005, 12), Color("#DDE4E8"), em(Vector3(0.045, 0.029, 0), Vector3(0, 0, 90))], [cil(0.025, 0.025, 0.005, 12), Color("#DDE4E8"), em(Vector3(-0.037, 0.04, 0), Vector3(0, 0, 70))]]
		"lixo_embalagem": return [[caixa(0.13, 0.012, 0.1), Color("#C89B62"), em(Vector3(0, 0.012, 0), Vector3(0, 12, 4))], [caixa(0.13, 0.05, 0.008), Color("#D9B27C"), em(Vector3(0, 0.032, 0.05), Vector3(24, 12, 0))],
			[caixa(0.008, 0.045, 0.1), Color("#B98A52"), em(Vector3(0.062, 0.03, 0), Vector3(0, 12, -18))], [bola(0.018, 7, 4), Color("#FFF8EE"), Vector3(-0.02, 0.026, 0.01)]]
		"lixo_canudos": return [[cil(0.0045, 0.0045, 0.15, 6), Color("#FF7A59"), em(Vector3(0, 0.008, 0.012), Vector3(0, 25, 90))], [cil(0.0045, 0.0045, 0.14, 6), Color("#2BA6A0"), em(Vector3(0.01, 0.01, -0.01), Vector3(0, -30, 90))],
			[cil(0.0045, 0.0045, 0.12, 6), Color("#FFF8EE"), em(Vector3(-0.015, 0.009, -0.004), Vector3(0, 70, 90))], [bola(0.02, 7, 4), Color("#F4F1EA"), em(Vector3(0.03, 0.014, 0.02), Vector3.ZERO, Vector3(1, 0.7, 1))]]
		"lixo_coco": return [[bola(0.075, 12, 7), Color("#6DA544"), em(Vector3(0, 0.062, 0), Vector3(0, 0, 70), Vector3(0.9, 1.05, 0.9))], [cil(0.034, 0.03, 0.006, 12), Color("#F4FBF0"), em(Vector3(-0.071, 0.085, 0), Vector3(0, 0, 70))],
			[cil(0.004, 0.004, 0.1, 6), Color("#FF7A59"), em(Vector3(-0.1, 0.11, 0), Vector3(0, 0, 50))]]
		"lixo_sabugo": return [[cil(0.016, 0.013, 0.13, 8), Color("#E9D9A6"), em(Vector3(0, 0.016, 0), Vector3(0, 0, 90))], [cil(0.0175, 0.0165, 0.03, 8), Color("#F0B92F"), em(Vector3(0.045, 0.017, 0), Vector3(0, 0, 90))],
			[cil(0.004, 0.004, 0.06, 6), Color("#C99A5B"), em(Vector3(-0.09, 0.016, 0), Vector3(0, 0, 90))]]
		"lixo_espeto": return [[cil(0.003, 0.003, 0.19, 6), Color("#D9B27C"), em(Vector3(0, 0.006, 0.01), Vector3(0, 18, 90))], [cil(0.003, 0.003, 0.18, 6), Color("#C99A5B"), em(Vector3(0, 0.009, -0.008), Vector3(0, -22, 90))],
			[caixa(0.07, 0.004, 0.06), Color("#FFF8EE"), em(Vector3(0.03, 0.012, 0.0), Vector3(8, 30, 5))]]
		"lixo_guardanapo": return [[bola(0.036, 6, 3), Color("#FFF8EE"), em(Vector3(0, 0.026, 0), Vector3(20, 0, 10), Vector3(1.1, 0.75, 1))], [caixa(0.06, 0.004, 0.05), Color("#F4E8D2"), em(Vector3(0.03, 0.012, 0.012), Vector3(0, 35, 14))]]
		"marcas_brasa": return range(5).map(func(k): return [caixa(0.006, 0.001, 0.042), Color("#4A2A18"), em(Vector3(-0.045 + 0.023 * k, 0.0405 - 0.0016 * absf(k - 2), 0), Vector3(0, 24, 0))])
		"lixeira_praia": return _lixeira()
		"coleta_praia": return _coleta()
		"coleta_tampa": return [[caixa(1.29, 0.05, 0.84), Color("#3B8F5A"), Vector3(0, 0.025, 0.42)], [caixa(0.34, 0.035, 0.06), Color("#2A6B43"), Vector3(0, 0.065, 0.78)]]
		"escova_aco": return [[caixa(0.03, 0.014, 0.15), Color("#8A5A2E"), Vector3(0, 0.034, 0.045)], [caixa(0.046, 0.014, 0.074), Color("#2BA6A0"), Vector3(0, 0.034, -0.05)], [caixa(0.038, 0.026, 0.064), Color("#C9CED3"), Vector3(0, 0.014, -0.05)]]
		"restos_bancada": return _restos()
		"saco_praia": return [[bola(0.2, 14, 8), Color("#2F6F7E"), em(Vector3(0, 0.19, 0), Vector3.ZERO, Vector3(1.0, 0.96, 1.0))], [cil(0.07, 0.03, 0.09, 10), Color("#2A6472"), Vector3(0, 0.4, 0)], [cil(0.03, 0.075, 0.06, 10), Color("#377F90"), Vector3(0, 0.47, 0)]]
		"pano_bancada": return [[caixa(0.13, 0.012, 0.1), Color("#2BA6A0"), em(Vector3(0, 0.008, 0), Vector3(0, 8, 0))], [caixa(0.13, 0.013, 0.014), Color("#FFF8EE"), em(Vector3(0, 0.0085, 0.03), Vector3(0, 8, 0))], [caixa(0.13, 0.013, 0.014), Color("#FFF8EE"), em(Vector3(0, 0.0085, -0.03), Vector3(0, 8, 0))]]
	return []


## Contêiner da prefeitura: caixa verde de rodinhas, com a flecha da reciclagem trocada por um solzinho.
static func _coleta() -> Array:
	var v := Color("#46A56A")
	var r := [[caixa(1.25, 0.06, 0.8), v.darkened(0.25), Vector3(0, 0.12, 0)], [caixa(1.25, 0.78, 0.05), v, Vector3(0, 0.52, 0.375)], [caixa(1.25, 0.78, 0.05), v, Vector3(0, 0.52, -0.375)],
		[caixa(0.05, 0.78, 0.8), v, Vector3(0.6, 0.52, 0)], [caixa(0.05, 0.78, 0.8), v, Vector3(-0.6, 0.52, 0)], [caixa(1.31, 0.05, 0.06), v.darkened(0.15), Vector3(0, 0.9, 0.4)],
		[caixa(0.06, 0.05, 0.86), v.darkened(0.15), Vector3(0.625, 0.9, 0)], [caixa(0.06, 0.05, 0.86), v.darkened(0.15), Vector3(-0.625, 0.9, 0)],
		[cil(0.15, 0.15, 0.012, 20), Color("#FFF8EE"), em(Vector3(0, 0.55, 0.402), Vector3(90, 0, 0))], [cil(0.08, 0.08, 0.016, 16), Color("#F2A93B"), em(Vector3(0, 0.55, 0.404), Vector3(90, 0, 0))]]
	for k in 8:
		var a := k * TAU / 8.0
		r.append([caixa(0.016, 0.035, 0.012), Color("#F2A93B"), em(Vector3(cos(a) * 0.108, 0.55 + sin(a) * 0.108, 0.408), Vector3(0, 0, rad_to_deg(a) + 90.0))])
	for x in [-0.45, 0.45]:
		for z in [-0.28, 0.28]:
			r.append([cil(0.07, 0.07, 0.05, 12), Color("#33373B"), em(Vector3(x, 0.07, z), Vector3(0, 0, 90))])
	return r


## O que sobra em cima da bancada depois de uns pratos: gotas, casca, farelo.
static func _restos() -> Array:
	var r := []
	var cores := [Color("#8A5A2E"), Color("#C98A3B"), Color("#6FA04A"), Color("#D9B163"), Color("#B5482F")]
	for k in 26:
		var a := k * 2.4
		var d := sqrt((k + 0.5) / 26.0)
		var p := Vector3(cos(a) * d * 0.48, 0.0, sin(a) * d * 0.24)
		if k % 4 == 0:
			r.append([cil(0.03 + 0.004 * (k % 5), 0.032 + 0.004 * (k % 5), 0.0016, 12), Color("#7A4A22").lerp(cores[k % 5], 0.35), p + Vector3(0, 0.001 + 0.0002 * k, 0)])
		else:
			r.append([caixa(0.012 + 0.004 * (k % 3), 0.007, 0.01), cores[k % 5], em(p + Vector3(0, 0.004, 0), Vector3(0, 40.0 * k, 12.0 * (k % 3)))])
	return r


static func _garrafa() -> Array:
	var v := Color(0.93, 0.86, 0.55, 0.62)
	return [[cil(0.021, 0.021, 0.085, 16), v, Vector3(0, 0.0425, 0)], [cil(0.021, 0.0085, 0.03, 16), v, Vector3(0, 0.1, 0)], [cil(0.0085, 0.0085, 0.024, 12), v, Vector3(0, 0.127, 0)],
		[cil(0.0105, 0.0095, 0.018, 12), Color("#8A5A2E"), Vector3(0, 0.146, 0)], [cil(0.0216, 0.0216, 0.042, 16), Color("#FFF1D6"), Vector3(0, 0.042, 0)],
		[cil(0.0218, 0.0218, 0.006, 16), Color("#2BA6A0"), Vector3(0, 0.058, 0)], [cil(0.0218, 0.0218, 0.006, 16), Color("#FF7A59"), Vector3(0, 0.026, 0)],
		[cil(0.009, 0.009, 0.002, 10), Color("#4F9A3F"), em(Vector3(0, 0.042, 0.0215), Vector3(90, 0, 0))]]


static func _barril(metal: Color, faixa: Color) -> Array:
	return [[cil(0.052, 0.058, 0.045, 18), metal, Vector3(0, 0.0225, 0)], [cil(0.058, 0.058, 0.04, 18), faixa, Vector3(0, 0.065, 0)], [cil(0.058, 0.052, 0.045, 18), metal, Vector3(0, 0.1075, 0)],
		[rosca(0.052, 0.06), metal.darkened(0.15), Vector3(0, 0.045, 0)], [rosca(0.052, 0.06), metal.darkened(0.15), Vector3(0, 0.085, 0)], [cil(0.014, 0.012, 0.014, 10), metal.darkened(0.3), Vector3(0, 0.136, 0)]]


## Medidas do copo de chope: raio por altura (a mesma conta serve pro vidro, pro líquido e pro minijogo).
static func raio_tulipa(y: float) -> float:
	return lerpf(0.0215, 0.034, clampf(y / 0.15, 0.0, 1.0))


static func _tulipa() -> Array:
	return [[cil(0.026, 0.024, 0.01, 18), Color(0.85, 0.95, 1.0, 0.75), Vector3(0, 0.005, 0)], [cil(0.023, 0.0355, 0.15, 20), VIDRO, Vector3(0, 0.085, 0)], [rosca(0.034, 0.0365, 24), Color(0.92, 0.98, 1.0, 0.6), Vector3(0, 0.16, 0)]]


static func _na_tulipa(cor: Color, claro: Color) -> Array:
	var r: Array = []
	for i in 4:
		var y := 0.03 * i
		r.append([cil(raio_tulipa(y), raio_tulipa(y + 0.03), 0.03, 20), cor.lerp(claro, i / 3.0), Vector3(0, 0.026 + y, 0)])
	r.append_array(espuma(0.131, 0.028))
	return r


## Colarinho: a faixa de espuma e as bolhas em cima.
static func espuma(y: float, alto: float) -> Array:
	var r: Array = [[cil(raio_tulipa(y - 0.011), raio_tulipa(y - 0.011 + alto), alto, 20), Color("#FFF8E6"), Vector3(0, y + alto / 2.0, 0)]]
	for k in 7:
		var a := k * TAU / 7.0
		r.append([bola(0.0115, 8, 4), Color("#FFFDF4"), em(Vector3(cos(a) * 0.021, y + alto, sin(a) * 0.021), Vector3.ZERO, Vector3(1, 0.6, 1))])
	r.append([bola(0.018, 8, 4), Color("#FFFDF4"), em(Vector3(0, y + alto + 0.001, 0), Vector3.ZERO, Vector3(1, 0.6, 1))])
	return r


## Escova de lavar copo: ventosa, cabo e as cerdas em anéis.
static func _escova_copo() -> Array:
	var r: Array = [[cil(0.045, 0.04, 0.014, 16), Color("#23918B"), Vector3(0, 0.007, 0)], [cil(0.008, 0.008, 0.16, 8), Color("#FFF1D6"), Vector3(0, 0.09, 0)]]
	for k in 6:
		r.append([cil(0.026, 0.021, 0.013, 12), Color("#2BA6A0") if k % 2 == 0 else Color("#FFF8EE"), Vector3(0, 0.055 + 0.02 * k, 0)])
	r.append([bola(0.02, 10, 6), Color("#2BA6A0"), Vector3(0, 0.172, 0)])
	return r


static func _torneira() -> Array:
	var m := Color("#D5DCE0")
	return [[cil(0.03, 0.026, 0.02, 16), m.darkened(0.2), Vector3(0, 0.01, 0)], [cil(0.016, 0.016, 0.3, 14), m, Vector3(0, 0.16, 0)], [bola(0.022, 12, 7), m, Vector3(0, 0.315, 0)],
		[cil(0.009, 0.009, 0.075, 10), m, em(Vector3(0, 0.285, 0.045), Vector3(90, 0, 0))], [cil(0.006, 0.009, 0.045, 10), m, Vector3(0, 0.266, 0.082)],
		[cil(0.006, 0.0095, 0.07, 10), Color("#FF7A59"), Vector3(0, 0.33, 0.075)], [bola(0.0115, 10, 6), Color("#FFC24B"), Vector3(0, 0.37, 0.075)]]


## Deitado no X, com o palito saindo da direita (como os outros espetos).
static func _milho(cores: Array) -> Array:
	var r: Array = [[cil(0.0165, 0.013, 0.13, 10), (cores[0] as Color).darkened(0.12), em(Vector3(0, 0.02, 0), Vector3(0, 0, 90))], [cil(0.004, 0.004, 0.09, 6), Color("#C99A5B"), em(Vector3(0.105, 0.02, 0), Vector3(0, 0, 90))]]
	for i in 11:
		var x := 0.056 - 0.0112 * i
		var raio := lerpf(0.0185, 0.0135, pow(i / 10.0, 1.6))
		for j in 9:
			var a := j * TAU / 9.0 + (0.18 if i % 2 == 0 else 0.0)
			r.append([bola(0.0066, 6, 3), cores[(i * 3 + j * 5 + i * j) % cores.size()], Vector3(x, 0.02 + cos(a) * raio, sin(a) * raio)])
	return r


static func _caranguejo(cor: Color, claro: Color) -> Array:
	var r: Array = [[bola(0.045, 14, 8), cor, em(Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1.15, 0.5, 0.85))], [bola(0.038, 12, 6), claro, em(Vector3(0, 0.022, 0.003), Vector3.ZERO, Vector3(1.1, 0.45, 0.9))]]
	for l in [-1.0, 1.0]:
		for k in 4:  # quatro patas de cada lado, dobradas no joelho
			var a := -38.0 + 26.0 * k
			var fora := Vector3(l * cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
			r.append([cil(0.0055, 0.0065, 0.036, 6), cor, em(Vector3(0, 0.033, 0) + fora * 0.062, Vector3(0, -a * l, l * -72.0))])
			r.append([cil(0.0022, 0.0055, 0.034, 6), claro, em(Vector3(0, 0.017, 0) + fora * 0.088, Vector3(0, -a * l, l * 32.0))])
		r.append([cil(0.008, 0.009, 0.036, 8), cor, em(Vector3(l * 0.05, 0.034, 0.04), Vector3(70, l * 35.0, 0))])
		r.append([bola(0.02, 10, 6), cor, em(Vector3(l * 0.052, 0.036, 0.068), Vector3(0, l * -20.0, 0), Vector3(0.85, 0.62, 1.25))])
		r.append([cil(0.0085, 0.001, 0.03, 8), claro, em(Vector3(l * 0.043, 0.038, 0.094), Vector3(-90, l * 14.0, 0))])
		r.append([cil(0.0065, 0.001, 0.024, 8), claro, em(Vector3(l * 0.06, 0.036, 0.09), Vector3(-90, l * -14.0, 0))])
		r.append([cil(0.0025, 0.0025, 0.016, 6), cor, Vector3(l * 0.014, 0.052, 0.03)])
		r.append([bola(0.0055, 8, 5), Color("#2E2018"), Vector3(l * 0.014, 0.062, 0.03)])
	return r


## Gaiola de caranguejo: três aros, varetas, fundo de tela e o funil da entrada.
static func _covo() -> Array:
	var pau := Color("#C99A5B")
	var r: Array = [[cil(0.2, 0.2, 0.012, 16), Color("#7A5230"), Vector3(0, 0.01, 0)]]
	for y: float in [0.02, 0.17, 0.32]:
		r.append([rosca(0.195, 0.215, 20), pau, Vector3(0, y, 0)])
	for k in 12:
		var a := k * TAU / 12.0
		r.append([cil(0.006, 0.006, 0.31, 6), pau.darkened(0.12), Vector3(cos(a) * 0.205, 0.17, sin(a) * 0.205)])
	for k in 4:
		r.append([cil(0.005, 0.005, 0.4, 6), pau.darkened(0.12), em(Vector3(0, 0.32, 0), Vector3(90, k * 45.0, 0))])
	r.append([rosca(0.05, 0.07, 14), Color("#FF7A59"), em(Vector3(0, 0.17, 0.2), Vector3(90, 0, 0))])
	r.append([cil(0.05, 0.022, 0.09, 12), Color("#FFF1D6"), em(Vector3(0, 0.17, 0.155), Vector3(-90, 0, 0))])
	r.append([rosca(0.03, 0.042, 12), Color("#E9D9A6"), em(Vector3(0, 0.36, 0), Vector3(90, 0, 0))])
	return r


static func _caneca(cheia: bool) -> Array:
	var barro := Color("#A8552F")
	var r: Array = [[cil(0.034, 0.042, 0.07, 18), barro, Vector3(0, 0.035, 0)], [rosca(0.036, 0.0455), barro.lightened(0.12), Vector3(0, 0.07, 0)], [rosca(0.013, 0.022, 14), barro, em(Vector3(0.05, 0.037, 0), Vector3(90, 0, 0))],
		[cil(0.0395, 0.0405, 0.004, 18), Color("#5A2C18"), Vector3(0, 0.0695, 0)]]
	if cheia:
		r.append([cil(0.038, 0.038, 0.005, 18), Color("#E9A24B"), Vector3(0, 0.071, 0)])
		for k in 7:
			var a := k * 2.4
			r.append([caixa(0.006, 0.003, 0.004), Color("#4F9A3F"), em(Vector3(cos(a), 0, sin(a)) * (0.008 + 0.0032 * k) + Vector3(0, 0.0745, 0), Vector3(0, k * 47.0, 0))])
		for k in 3:
			r.append([bola(0.009, 7, 4), Color("#FBF1E4"), em(Vector3(cos(k * 2.1 + 0.5) * 0.019, 0.0735, sin(k * 2.1 + 0.5) * 0.019), Vector3(0, k * 40.0, 0), Vector3(1.2, 0.5, 0.8))])
	return r


static func _abanador() -> Array:
	var r: Array = [[cil(0.006, 0.006, 0.12, 8), Color("#A9753F"), Vector3(0, 0.06, 0)]]
	for i in 6:  # palha trançada em tiras
		var x := -0.055 + 0.022 * i
		r.append([caixa(0.021, 0.115 - absf(i - 2.5) * 0.012, 0.004), Color("#E9C98F") if i % 2 == 0 else Color("#D9B36A"), Vector3(x, 0.17, 0)])
	for i in 3:
		r.append([caixa(0.126 - 0.008 * i, 0.008, 0.006), Color("#C99A5B"), Vector3(0, 0.135 + 0.036 * i, 0)])
	return r


## Cesto de madeira com boca larga (é nele que se acerta de longe) e a placa do "jogue aqui".
static func _lixeira() -> Array:
	var r: Array = [[cil(0.2, 0.235, 0.03, 16), Color("#8A5A2E"), Vector3(0, 0.045, 0)]]
	for k in 12:
		var a := k * TAU / 12.0
		var t := Transform3D(Basis(Vector3.UP, -a + PI / 2.0) * Basis(Vector3.RIGHT, -0.1), Vector3(cos(a) * 0.255, 0.4, sin(a) * 0.255))
		r.append([caixa(0.118, 0.72, 0.022), Color("#2BA6A0") if k % 2 == 0 else Color("#FFF1D6"), t])
	r.append([rosca(0.272, 0.312, 24), Color("#FF7A59"), Vector3(0, 0.77, 0)])
	r.append([rosca(0.228, 0.258, 24), Color("#C99A5B"), Vector3(0, 0.12, 0)])
	return r
