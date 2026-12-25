class_name Mira
extends RefCounted
## Minigame de precisão do jeito do Diego (Papa Louie, Good Pizza, Jacksmith): nada de barrinha.
## Uma silhueta clara com o formato da peça fica no lanche (ou na pizza, no balde, na massa do pastel). A peça na mão
## carrega a sombra dela, com um contorno que vai de vermelho a amarelo e a verde conforme encaixa. Soltou no verde:
## "Encaixe perfeito!". Longe: cai torto e a estrela de montagem cai junto. Até 3 momentos por prato (config "mira").

static var COR_LONGE := Color("#F2603B")
static var COR_BOM := Color("#FFC93C")
static var COR_PERFEITO := Color("#5FD068")
const COR_SOMBRA := Color(0.12, 0.08, 0.05, 0.55)
const GROSSURA := 0.009  # contorno da silhueta (m)


## Cores para daltônicos: azul, amarelo e laranja-escuro se distinguem em todos os tipos (a paleta de Okabe e Ito).
static func usar_cores(daltonico: bool) -> void:
	COR_LONGE = Color("#D55E00") if daltonico else Color("#F2603B")
	COR_BOM = Color("#F7E14A") if daltonico else Color("#FFC93C")
	COR_PERFEITO = Color("#3D9BF0") if daltonico else Color("#5FD068")


static func cfg(chave: String, padrao: float) -> float:
	return float((Dados.cfg("mira", {}) as Dictionary).get(chave, padrao))


static func por_prato() -> int:
	return int(cfg("por_prato", 3))


## "perfeito", "bom" ou "torto", pela distância do meio (m). `escala`: prato maior (pizza) tem folga maior.
static func nota(desvio: Vector2, escala := 1.0) -> String:
	var d := desvio.length() / maxf(escala, 0.01)
	if d <= cfg("perfeito", 0.012):
		return "perfeito"
	if d <= cfg("bom", 0.028):
		return "bom"
	return "torto"


static func limitar(desvio: Vector2, escala := 1.0) -> Vector2:
	return desvio.limit_length(cfg("max_desvio", 0.04) * escala)


## Quanto a nota do prato perde e quantas estrelas de montagem caem, pelas miras dele.
static func penalidade_nota(miras: Array) -> float:
	return miras.count("torto") * cfg("nota_torto", 0.3)


static func estrelas_perdidas(miras: Array) -> float:
	return miras.count("torto") * cfg("estrela_torto", 1.0) + miras.count("bom") * cfg("estrela_bom", 0.25)


## Aplica o desvio numa camada já posta: anda pro lado e, se ficou torto, inclina um pouco.
static func entortar(no: Node3D, desvio: Vector2) -> void:
	no.position.x += desvio.x
	no.position.z += desvio.y
	if nota(desvio) == "torto":
		no.rotation.z = clampf(-desvio.x * 3.0, -0.12, 0.12)
		no.rotation.x = clampf(desvio.y * 3.0, -0.12, 0.12)


## 0 em cima do meio, 1 longe: a mesma conta da nota, pra cor na tela nunca mentir.
static func cor_da(desvio: Vector2, escala := 1.0) -> Color:
	match nota(desvio, escala):
		"perfeito":
			return COR_PERFEITO
		"bom":
			return COR_BOM
	return COR_LONGE


## A peça vista de cima, em contorno: serve de alvo (tracejado: "encaixe aqui") e de sombra (cheia: "vai cair aqui").
static func silhueta(peca: Node3D, miolo: Color, borda: Color, tracejada := false, prioridade := 2) -> Node3D:
	var pts := PackedVector2Array()
	for mi in peca.find_children("*", "MeshInstance3D", true, false) + ([peca] if peca is MeshInstance3D else []):
		var xf := Transform3D.IDENTITY
		var no: Node = mi
		while no != peca:
			xf = (no as Node3D).transform * xf
			no = no.get_parent()
		xf = Transform3D(peca.basis, Vector3.ZERO) * xf
		for v in (mi as MeshInstance3D).mesh.get_faces():
			var p := xf * v
			pts.append(Vector2(p.x, p.z))
	var casco := Geometry2D.convex_hull(pts)
	if casco.size() < 4:
		casco = PackedVector2Array([Vector2(-.05, -.05), Vector2(.05, -.05), Vector2(.05, .05), Vector2(-.05, .05), Vector2(-.05, -.05)])
	return contorno(casco, miolo, borda, tracejada, prioridade)


## Polígono fechado (convexo) → miolo + borda, centrado no meio dele.
static func contorno(casco: PackedVector2Array, miolo: Color, borda: Color, tracejada := false, prioridade := 2) -> Node3D:
	var r := Rect2(casco[0], Vector2.ZERO)
	var volta := 0.0
	for i in casco.size():
		r = r.expand(casco[i])
		if i > 0:
			volta += casco[i].distance_to(casco[i - 1])
	var meio := r.get_center()
	# pontos a passos iguais no contorno: os traços saem do mesmo tamanho
	var n := 60
	var anel := PackedVector2Array()
	var seg := 1
	var andado := 0.0
	for k in n:
		var quer := volta * k / n
		while seg < casco.size() - 1 and andado + casco[seg].distance_to(casco[seg - 1]) < quer:
			andado += casco[seg].distance_to(casco[seg - 1])
			seg += 1
		var t := (quer - andado) / maxf(casco[seg].distance_to(casco[seg - 1]), 0.00001)
		anel.append(casco[seg - 1].lerp(casco[seg], clampf(t, 0.0, 1.0)) - meio)
	var dentro := PackedVector3Array()
	var fora := PackedVector3Array()
	for k in n:
		var a := anel[k]
		var b := anel[(k + 1) % n]
		dentro.append_array([Vector3.ZERO, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)])
		if tracejada and k % 5 >= 3:
			continue
		var a2 := a + a.normalized() * GROSSURA
		var b2 := b + b.normalized() * GROSSURA
		fora.append_array([Vector3(a.x, 0, a.y), Vector3(a2.x, 0, a2.y), Vector3(b2.x, 0, b2.y),
			Vector3(a.x, 0, a.y), Vector3(b2.x, 0, b2.y), Vector3(b.x, 0, b.y)])
	var raiz := Node3D.new()
	for par in [["Miolo", dentro, miolo], ["Borda", fora, borda]]:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = par[1]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = par[0]
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := _sem_luz(par[2], prioridade + (1 if par[0] == "Borda" else 0))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		raiz.add_child(mi)
	raiz.set_meta("raio", maxf(r.size.x, r.size.y) / 2.0)
	return raiz


static func pintar(sil: Node3D, nome: String, cor: Color) -> void:
	var mi := sil.get_node_or_null(nome) as MeshInstance3D
	if mi != null:
		(mi.material_override as StandardMaterial3D).albedo_color = cor


static func _sem_luz(cor: Color, prioridade := 2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if cor.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.no_depth_test = true
	m.render_priority = prioridade  # a marquinha por cima da sombra
	return m
