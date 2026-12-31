class_name CoisasBigode
extends RefCounted
## As tralhas do Seu Bigode desenhadas em código: o que ele carrega na mão e o que deixa pra trás. Cada uma é UMA malha com cor no
## vértice e o material é um só pra todas (celular agradece). A malha é feita na primeira vez e reaproveitada.
## Na mão: frente = -Z, medidas em metros a partir do pé dele. No chão: origem no chão, frente = +Z (de onde se lê).

const ROXO := Color("#7B3FA6")
const ROXO_E := Color("#55297A")
const OURO := Color("#F2C04A")
const PAPEL := Color("#FFF7E0")
const PRETO := Color("#2A1B14")
const MADEIRA := Color("#B9824A")
const VERM := Color("#D8412F")
const CINZA := Color("#8E939C")
const TERRA := Color("#7A5230")

static var _malhas := {}
static var _mat: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.9
	return _mat


static func fazer(id: String) -> MeshInstance3D:
	if not _malhas.has(id):
		var m := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
		_desenhar(m, id)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = m[0]
		a[Mesh.ARRAY_NORMAL] = m[1]
		a[Mesh.ARRAY_COLOR] = m[2]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_malhas[id] = malha
	var mi := MeshInstance3D.new()
	mi.name = "Coisa" + id.to_pascal_case()
	mi.mesh = _malhas[id]
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0
	return mi


static func _cx(m: Array, x: float, y: float, z: float, lx: float, ly: float, lz: float, cor: Color) -> void:
	MobiliarioCidade._caixa(m, Vector3(x, y, z), Vector3(lx, ly, lz), cor)


static func _cil(m: Array, x: float, y: float, z: float, r: float, alto: float, cor: Color, r2 := -1.0, lados := 10) -> void:
	MobiliarioCidade._tronco(m, Vector3(x, y, z), r, r if r2 < 0.0 else r2, alto, lados, cor)


## A assinatura dele: um bigode de ponta virada, de lado a lado `l`, no plano do papel (virado pra ±Z, as duas caras).
static func _bigode(m: Array, c: Vector3, l: float, cor := PRETO, d := 0.02) -> void:
	const MEIO := [Vector2(0.0, 0.05), Vector2(0.09, 0.13), Vector2(0.23, 0.1), Vector2(0.36, 0.0), Vector2(0.5, 0.14), Vector2(0.44, -0.08), Vector2(0.3, -0.14), Vector2(0.12, -0.12), Vector2(0.0, -0.03)]
	const FATIAS := [[0, 1, 8], [1, 7, 8], [1, 2, 7], [2, 6, 7], [2, 3, 6], [3, 5, 6], [3, 4, 5]]
	for s: float in [-1.0, 1.0]:
		for f: Array in FATIAS:
			var v: Array = f.map(func(k): return c + Vector3(MEIO[k].x * s * l, MEIO[k].y * l, 0))
			for z: float in [-0.5, 0.5]:
				var o := Vector3(0, 0, z * d)
				if (z > 0.0) == (s > 0.0):
					MobiliarioCidade._tri(m, v[0] + o, v[1] + o, v[2] + o, cor)
				else:
					MobiliarioCidade._tri(m, v[0] + o, v[2] + o, v[1] + o, cor)


## Um risco reto (o X da placa), virado pra ±Z.
static func _risco(m: Array, a: Vector3, b: Vector3, largo: float, cor: Color) -> void:
	var n := Vector3(-(b - a).y, (b - a).x, 0).normalized() * largo / 2.0
	for t: Array in [[a - n, b + n, b - n], [a - n, a + n, b + n]]:
		MobiliarioCidade._tri(m, t[0], t[1], t[2], cor)
		MobiliarioCidade._tri(m, t[0], t[2], t[1], cor)


static func _folhas(m: Array, n: int, raio: float, cores: Array, y := 0.012, tam := Vector2(0.15, 0.2)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		var r := raio * rng.randf_range(0.35, 1.0)
		var em_pe := i % 2 == 0
		_cx(m, cos(a) * r, y + i * 0.0015, sin(a) * r, tam.x if em_pe else tam.y, 0.008, tam.y if em_pe else tam.x, cores[i % cores.size()])


static func _desenhar(m: Array, id: String) -> void:
	match id:
		# --- Na mão
		"binoculo":
			for s: float in [-1.0, 1.0]:
				_cx(m, s * 0.13, 0.98, -0.46, 0.15, 0.15, 0.2, PRETO)
				_cx(m, s * 0.13, 0.98, -0.6, 0.19, 0.19, 0.1, Color("#3A3F4A"))
				_cx(m, s * 0.13, 0.98, -0.655, 0.14, 0.14, 0.02, Color("#9BD8F0"))
			_cx(m, 0, 1.0, -0.46, 0.12, 0.06, 0.1, OURO)
		"prancheta":
			_cx(m, 0.16, 0.62, -0.42, 0.3, 0.38, 0.025, MADEIRA)
			_cx(m, 0.16, 0.61, -0.438, 0.25, 0.32, 0.012, PAPEL)
			_cx(m, 0.16, 0.8, -0.44, 0.12, 0.04, 0.03, CINZA)
			for i in 4:
				_cx(m, 0.16, 0.7 - i * 0.06, -0.447, 0.18, 0.014, 0.006, ROXO)
			_cx(m, -0.12, 0.7, -0.44, 0.022, 0.2, 0.022, OURO)
		"placa":
			for s: float in [-1.0, 1.0]:  # na frente e nas costas, com as alças no ombro
				_cx(m, 0, 0.52, s * 0.34, 0.66, 0.68, 0.04, ROXO)
				_cx(m, 0, 0.52, s * 0.365, 0.58, 0.6, 0.012, PAPEL)
				_bigode(m, Vector3(0, 0.62, s * 0.375), 0.44)
				_cx(m, 0, 0.36, s * 0.375, 0.42, 0.06, 0.012, VERM)
				_cx(m, 0, 0.27, s * 0.375, 0.28, 0.04, 0.012, ROXO)
				_cx(m, s * 0.24, 0.85, 0, 0.07, 0.025, 0.7, ROXO_E)
		"trena":
			_cx(m, 0.2, 0.62, -0.42, 0.15, 0.15, 0.08, OURO)
			_cx(m, 0.2, 0.62, -0.42, 0.07, 0.07, 0.09, PRETO)
			_cx(m, -0.33, 0.56, -0.43, 0.95, 0.045, 0.01, Color("#FFE066"))
			for i in 9:
				_cx(m, 0.08 - i * 0.1, 0.572, -0.437, 0.01, 0.022, 0.006, PRETO)
		"pipoca":
			for i in 5:
				_cx(m, 0.14 + (i - 2) * 0.05, 0.62, -0.42, 0.05, 0.24, 0.2, VERM if i % 2 == 0 else PAPEL)
			for i in 9:
				MobiliarioCidade._bola(m, Vector3(0.14 + (i % 3 - 1) * 0.075, 0.77 + (i % 2) * 0.03, -0.42 + (i / 3 - 1) * 0.06), 0.055, Color("#FFF3C4"))
		"celular":
			_cx(m, 0.26, 0.98, -0.52, 0.2, 0.34, 0.025, PRETO)
			_cx(m, 0.26, 0.98, -0.505, 0.17, 0.29, 0.012, Color("#9BD8F0"))
			_cx(m, 0.26, 1.09, -0.535, 0.05, 0.05, 0.015, OURO)
		"violao":
			MobiliarioCidade._bola(m, Vector3(0.12, 0.5, -0.4), 0.2, MADEIRA)
			MobiliarioCidade._bola(m, Vector3(-0.06, 0.58, -0.4), 0.16, MADEIRA)
			_cx(m, 0.12, 0.5, -0.56, 0.1, 0.1, 0.02, PRETO)
			_cx(m, -0.34, 0.72, -0.44, 0.5, 0.06, 0.04, Color("#6B4326"))
			_cx(m, -0.62, 0.73, -0.44, 0.12, 0.1, 0.05, ROXO)
		"panfletos":
			_cx(m, 0.0, 0.6, -0.44, 0.32, 0.16, 0.24, PAPEL)
			_cx(m, 0.0, 0.69, -0.44, 0.3, 0.02, 0.22, ROXO)
			_cx(m, 0.0, 0.705, -0.44, 0.16, 0.01, 0.05, PRETO)
		"jornal":
			_cx(m, 0, 0.98, -0.5, 0.78, 0.5, 0.02, PAPEL)
			_cx(m, 0, 0.98, -0.5, 0.02, 0.51, 0.03, CINZA)
			for i in 5:
				for s: float in [-1.0, 1.0]:
					_cx(m, s * 0.2, 0.82 + i * 0.075, -0.513, 0.28, 0.02 if i != 4 else 0.06, 0.006, CINZA if i != 4 else PRETO)
		"marmita":
			_cx(m, 0, 0.58, -0.44, 0.38, 0.2, 0.28, VERM)
			_cx(m, 0, 0.7, -0.44, 0.4, 0.04, 0.3, PAPEL)
			_cx(m, 0, 0.72, -0.44, 0.08, 0.05, 0.31, ROXO)
			_bigode(m, Vector3(0, 0.58, -0.585), 0.22)
		"papel":
			_cx(m, 0.16, 0.66, -0.42, 0.2, 0.26, 0.015, PAPEL)
			_bigode(m, Vector3(0.16, 0.66, -0.43), 0.14, ROXO, 0.01)
		"pa":
			_cx(m, 0.28, 0.75, -0.34, 0.045, 1.1, 0.045, MADEIRA)
			_cx(m, 0.28, 1.3, -0.34, 0.18, 0.045, 0.045, MADEIRA)
			_cx(m, 0.28, 0.17, -0.34, 0.24, 0.3, 0.03, CINZA)
		"tabuas":
			for i in 3:
				_cx(m, 0.0, 0.92 + i * 0.07, -0.1 - i * 0.02, 1.5, 0.06, 0.16, ROXO if i % 2 == 0 else PAPEL)
		"presente":
			_presente(m, Vector3(0, 0.72, -0.46), 0.42, ROXO)
		"saco":  # presa na cabeça (olhos em 0,30; frente = +Z)
			_cx(m, 0, 0.33, 0, 0.86, 0.86, 0.84, Color("#C9A06A"))
			_cx(m, 0, 0.78, 0, 0.7, 0.05, 0.68, Color("#B48A55"))
			for s: float in [-1.0, 1.0]:
				_cx(m, s * 0.16, 0.36, 0.425, 0.13, 0.13, 0.02, PRETO)
				_cx(m, s * 0.16 + 0.03, 0.38, 0.437, 0.04, 0.04, 0.01, Color.WHITE)
			_bigode(m, Vector3(0, 0.16, 0.43), 0.46)
		"capacete":
			_cil(m, 0, 0.5, 0, 0.47, 0.05, OURO, 0.47, 14)
			_cil(m, 0, 0.54, 0, 0.42, 0.26, OURO, 0.3, 14)
			_cx(m, 0, 0.68, 0.38, 0.16, 0.14, 0.12, CINZA)
			_cx(m, 0, 0.68, 0.45, 0.11, 0.1, 0.02, Color("#FFF6B0"))
		# --- No lugar
		"no_panfletos":
			_cx(m, 0, 0.42, 0, 0.05, 0.84, 0.05, CINZA)
			_cx(m, 0, 0.02, 0, 0.4, 0.04, 0.3, CINZA)
			_cx(m, 0, 0.92, 0.02, 0.5, 0.5, 0.06, ROXO)
			_cx(m, 0, 0.92, 0.055, 0.42, 0.42, 0.02, PAPEL)
			_bigode(m, Vector3(0, 0.98, 0.07), 0.32)
			_cx(m, 0, 0.82, 0.07, 0.26, 0.05, 0.02, VERM)
			_folhas(m, 9, 0.8, [PAPEL, Color("#E7C9F5"), PAPEL])
		"no_papel":
			_cx(m, 0, 0.02, 0, 0.3, 0.02, 0.36, PAPEL)
			_cx(m, 0.06, 0.045, 0.05, 0.28, 0.015, 0.16, Color("#FFFDF2"))
			_cx(m, 0, 0.056, 0.05, 0.16, 0.006, 0.04, ROXO)
			_cx(m, -0.09, 0.034, -0.09, 0.05, 0.01, 0.05, VERM)
		"no_placa_fechado":
			for s: float in [-1.0, 1.0]:
				_cx(m, 0, 0.52, s * 0.14, 0.72, 0.96, 0.05, VERM)
				_cx(m, 0, 0.56, s * 0.17, 0.6, 0.76, 0.02, PAPEL)
				_risco(m, Vector3(-0.18, 0.56, s * 0.184), Vector3(0.18, 0.88, s * 0.184), 0.08, VERM)  # o X de "não entre"
				_risco(m, Vector3(-0.18, 0.88, s * 0.184), Vector3(0.18, 0.56, s * 0.184), 0.08, VERM)
				_bigode(m, Vector3(0, 0.36, s * 0.184), 0.46)
			_cx(m, 0, 1.0, 0, 0.72, 0.05, 0.3, VERM.darkened(0.2))
		"no_seta":
			_cx(m, 0, 0.6, 0, 0.07, 1.2, 0.07, MADEIRA)
			_cx(m, 0, 0.02, 0, 0.42, 0.05, 0.42, MADEIRA.darkened(0.2))
			_cx(m, 0.04, 1.15, 0.05, 0.72, 0.28, 0.05, ROXO)
			for i in 5:
				_cx(m, 0.44 + i * 0.045, 1.15, 0.05, 0.05, 0.5 - i * 0.1, 0.05, ROXO)
			_bigode(m, Vector3(0.02, 1.15, 0.085), 0.4, PAPEL)
		"no_rato":
			_cx(m, 0, 0.13, 0, 0.2, 0.17, 0.32, CINZA)
			_cx(m, 0, 0.12, -0.19, 0.14, 0.12, 0.1, CINZA.lightened(0.15))
			for s: float in [-1.0, 1.0]:
				_cx(m, s * 0.09, 0.26, -0.1, 0.1, 0.12, 0.03, Color("#E59AA8"))
				_cx(m, s * 0.05, 0.17, -0.245, 0.03, 0.03, 0.02, PRETO)
				_cil(m, s * 0.11, 0.0, 0.08, 0.05, 0.05, PRETO, -1.0, 6)
			_bigode(m, Vector3(0, 0.1, -0.25), 0.26)
			_cx(m, 0, 0.27, 0.05, 0.03, 0.14, 0.03, OURO)
			_cx(m, 0, 0.35, 0.05, 0.03, 0.08, 0.18, OURO)
			_cx(m, 0.03, 0.08, 0.26, 0.025, 0.025, 0.24, Color("#E59AA8"))
		"no_sal_acucar":
			for i in 2:
				var x := -0.13 + i * 0.26
				_cil(m, x, 0.0, 0, 0.075, 0.2, Color("#DCEBF2"), 0.065)
				_cil(m, x, 0.2, 0, 0.07, 0.05, CINZA if i == 0 else ROXO, 0.05)
				_cx(m, x, 0.1, 0.075, 0.09, 0.08, 0.01, PAPEL)
			_bigode(m, Vector3(-0.13, 0.1, 0.084), 0.08)
			_bigode(m, Vector3(0.13, 0.1, 0.084), 0.08)
			for i in 6:
				_cx(m, -0.2 + i * 0.08, 0.004 + (i % 2) * 0.003, 0.1 + (i % 3) * 0.02, 0.09, 0.008, 0.05, Color.WHITE)
		"no_almofada":
			_cil(m, 0, 0.0, 0, 0.2, 0.05, Color("#E77A9B"), 0.22, 14)
			_cil(m, 0, 0.05, 0, 0.22, 0.06, Color("#E77A9B"), 0.12, 14)
			_cx(m, 0, 0.05, 0.25, 0.1, 0.03, 0.14, Color("#C95C80"))
			_cx(m, -0.05, 0.115, -0.01, 0.12, 0.01, 0.035, PRETO)
			_cx(m, 0.05, 0.115, -0.01, 0.12, 0.01, 0.035, PRETO)
		"no_bolas_murchas":
			for i in 4:
				var p: Vector3 = [Vector3(-0.32, 0, 0.05), Vector3(0.05, 0, 0.22), Vector3(0.38, 0, -0.02), Vector3(-0.02, 0, -0.22)][i]
				var cor: Color = [Color.WHITE, Color("#F08A3C"), Color("#F4D94A"), Color.WHITE][i]
				_cil(m, p.x, 0, p.z, 0.17, 0.05, cor, 0.19, 9)
				_cil(m, p.x, 0.05, p.z, 0.19, 0.04, cor.darkened(0.08), 0.1, 9)
				_cx(m, p.x + 0.03, 0.095, p.z, 0.09, 0.012, 0.09, PRETO)
			_cil(m, 0.62, 0, 0.2, 0.05, 0.4, ROXO, -1.0, 8)
			_cx(m, 0.62, 0.46, 0.2, 0.24, 0.05, 0.05, PRETO)
		"no_cabos":
			var cores := [VERM, Color("#2F6FD0"), Color("#F2C04A"), Color("#3AA76D"), PRETO]
			for i in 5:
				var antes := Vector3.ZERO
				for k in 13:
					var a := TAU * k / 12.0
					var p := Vector3(cos(a * (1 + i % 2) + i) * (0.34 + 0.05 * i), 0.03 + 0.04 * i + 0.03 * sin(a * 3.0), sin(a + i * 1.3) * 0.28)
					if k > 0:
						_fio(m, antes, p, 0.017, cores[i])
					antes = p
			for i in 3:
				_cx(m, 0.45 - i * 0.42, 0.05, 0.36 - (i % 2) * 0.1, 0.09, 0.07, 0.14, PAPEL if i != 1 else PRETO)
			_bigode(m, Vector3(0, 0.27, 0.0), 0.3)
		"no_parafuso":
			_cil(m, 0, 0.0, 0, 0.035, 0.2, CINZA, -1.0, 8)
			_cil(m, 0, 0.2, 0, 0.1, 0.06, CINZA.lightened(0.2), -1.0, 8)
			_cx(m, 0, 0.263, 0, 0.15, 0.008, 0.03, PRETO)
			_cx(m, -0.06, 0.03, -0.17, 0.24, 0.05, 0.05, ROXO)
			_cx(m, 0.13, 0.03, -0.17, 0.14, 0.025, 0.025, CINZA)
		"no_cartas":
			_folhas(m, 16, 0.5, [PAPEL, ROXO, Color("#2F6FD0"), PAPEL, VERM, OURO], 0.012, Vector2(0.12, 0.17))
			for i in 3:
				_cx(m, -0.12 + i * 0.12, 0.13, 0.05 * i, 0.12, 0.17, 0.008, [PAPEL, VERM, PAPEL][i])
			_bigode(m, Vector3(0.12, 0.15, 0.11), 0.09)
		"no_araras":
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var pano := [ROXO, Color("#E77A9B"), Color("#2F6FD0"), PAPEL, Color("#3AA76D"), OURO, VERM]
			for i in 11:
				var a := i * 2.4
				var r := 0.36 * sqrt(i / 11.0)
				_cx(m, cos(a) * r, 0.05 + 0.22 * (1.0 - i / 11.0), sin(a) * r, rng.randf_range(0.24, 0.36), 0.08, rng.randf_range(0.2, 0.3), pano[i % 7])
			_cx(m, 0.28, 0.2, 0.2, 0.36, 0.02, 0.03, MADEIRA)
			_bigode(m, Vector3(0, 0.36, 0.1), 0.24)
		"no_etiquetas":
			_folhas(m, 12, 0.17, [PAPEL, Color("#FFE066"), PAPEL, Color("#E7C9F5")], 0.006, Vector2(0.09, 0.14))
			_cil(m, 0.02, 0.0, 0, 0.035, 0.09, MADEIRA, -1.0, 8)
			_cil(m, 0.02, 0.09, 0, 0.05, 0.03, ROXO, -1.0, 8)
		"no_panfletos_areia":
			for i in 8:
				var a := TAU * i / 8.0 + 0.3
				var r := 0.35 + 0.35 * (i % 3) / 2.0
				var p := Vector3(cos(a) * r, 0, sin(a) * r)
				_cx(m, p.x, 0.14, p.z, 0.02, 0.28, 0.02, MADEIRA)
				_cx(m, p.x, 0.32, p.z, 0.24, 0.18, 0.015, PAPEL if i % 2 == 0 else Color("#E7C9F5"))
				_bigode(m, p + Vector3(0, 0.32, 0.012), 0.17)
		"no_guarda_sol":
			for i in 10:  # caído de lado: cabo no chão, copa em pé
				var t := i / 9.0
				_cx(m, -0.7 + t * 1.3, 0.05 + t * 0.35, 0, 0.17, 0.05, 0.05, PAPEL)
			for i in 8:
				var a := TAU * i / 8.0
				var b := TAU * (i + 1) / 8.0
				var ponta := Vector3(0.75, 0.52, 0)
				var pa := Vector3(0.42, 0.5 + sin(a) * 0.5, cos(a) * 0.62)
				var pb := Vector3(0.42, 0.5 + sin(b) * 0.5, cos(b) * 0.62)
				var cor := ROXO if i % 2 == 0 else PAPEL
				MobiliarioCidade._tri(m, ponta, pa, pb, cor)
				MobiliarioCidade._tri(m, ponta, pb, pa, cor.darkened(0.15))
		"no_tintas":
			for i in 4:
				var cor: Color = [VERM, ROXO, OURO, Color("#6B4326")][i]
				_cil(m, -0.21 + i * 0.14, 0.0, (i % 2) * 0.07, 0.05, 0.17, PAPEL, -1.0, 8)
				_cx(m, -0.21 + i * 0.14, 0.09, (i % 2) * 0.07 + 0.05, 0.08, 0.07, 0.012, [ROXO, VERM, Color("#6B4326"), OURO][i])
				_cil(m, -0.21 + i * 0.14, 0.17, (i % 2) * 0.07, 0.02, 0.06, cor, -1.0, 6)
			for i in 4:
				_cx(m, -0.12 + i * 0.09, 0.004 + i * 0.001, 0.12, 0.12, 0.008, 0.06, ROXO)
		# --- Golpes
		"no_monte":
			_cil(m, 0, 0.0, 0, 0.62, 0.12, TERRA, 0.46, 12)
			_cil(m, 0, 0.12, 0, 0.46, 0.08, TERRA.lightened(0.12), 0.36, 12)
			_cil(m, 0, 0.2, 0, 0.33, 0.006, PRETO, 0.33, 12)
			for i in 6:
				var a := TAU * i / 6.0 + 0.5
				MobiliarioCidade._bola(m, Vector3(cos(a) * 0.58, 0.06, sin(a) * 0.5), 0.09 + 0.03 * (i % 2), TERRA.darkened(0.1 * (i % 3)))
		"no_barraca":
			for s: float in [-1.0, 1.0]:
				for z: float in [-0.35, 0.35]:
					_cx(m, s * 0.86, 1.05, z, 0.07, 2.1, 0.07, PAPEL)
			_cx(m, 0, 0.45, 0.32, 1.76, 0.86, 0.1, ROXO)
			_cx(m, 0, 0.9, 0.2, 1.9, 0.06, 0.6, MADEIRA)
			_bigode(m, Vector3(0, 0.5, 0.38), 0.95, PAPEL)
			for i in 8:
				_cx(m, -0.84 + i * 0.24, 2.1, 0.0, 0.24, 0.06, 1.1, ROXO if i % 2 == 0 else PAPEL)
				_cx(m, -0.84 + i * 0.24, 2.0, 0.54, 0.24, 0.18, 0.04, ROXO if i % 2 == 0 else PAPEL)
			_cx(m, 0, 2.36, 0.4, 1.2, 0.36, 0.05, OURO)
			_bigode(m, Vector3(0, 2.36, 0.44), 0.6)
			for i in 3:
				_cil(m, -0.5 + i * 0.5, 0.93, 0.25, 0.11, 0.1, [OURO, MADEIRA, VERM][i], 0.08, 8)
		"no_presente":
			_presente(m, Vector3(0, 0.45, 0), 0.86, ROXO)
		"no_presente2":
			_presente(m, Vector3(0, 0.45, 0), 0.86, Color("#2F8F83"))
		"assinatura":  # flutua em cima da trapaça: "foi ele"
			_bigode(m, Vector3.ZERO, 0.34, PRETO, 0.05)


static func _presente(m: Array, c: Vector3, l: float, cor: Color) -> void:
	_cx(m, c.x, c.y, c.z, l, l, l, cor)
	_cx(m, c.x, c.y + l * 0.46, c.z, l * 1.06, l * 0.12, l * 1.06, cor.lightened(0.15))
	_cx(m, c.x, c.y, c.z, l * 0.16, l * 1.06, l * 1.08, OURO)
	_cx(m, c.x, c.y, c.z, l * 1.08, l * 1.06, l * 0.16, OURO)
	for s: float in [-1.0, 1.0]:
		_cx(m, c.x + s * l * 0.17, c.y + l * 0.62, c.z, l * 0.28, l * 0.16, l * 0.12, OURO)


## Um pedaço de cabo entre dois pontos (três faces bastam).
static func _fio(m: Array, a: Vector3, b: Vector3, r: float, cor: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var v := d.cross(u).normalized() * r
	for i in 3:
		var p := u * cos(TAU * i / 3.0) + v * sin(TAU * i / 3.0)
		var q := u * cos(TAU * (i + 1) / 3.0) + v * sin(TAU * (i + 1) / 3.0)
		MobiliarioCidade._tri(m, a + p, b + q, a + q, cor)
		MobiliarioCidade._tri(m, a + p, b + p, b + q, cor)
