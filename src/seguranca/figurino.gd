class_name Figurino
extends RefCounted
## Gorros, chapéus, óculos e perucas em código, presos na cabeça dos bonecos (que é quase um cubo: por isso a copa é "quadrada").
## Tudo em metros, com a origem no osso da cabeça: 0,30 = olhos, 0,66 = topo do crânio, +Z = rosto.

const ESCALA_OSSO := 2.0125  # quanto o osso da cabeça já vem ampliado


## Nó preso na cabeça, em metros. null = o modelo não tem cabeça com osso (placeholder).
static func na_cabeca(corpo: Node3D, nome := "PecaDisfarce") -> Node3D:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty() or (sks[0] as Skeleton3D).find_bone("head") < 0:
		return null
	var b := BoneAttachment3D.new()
	b.name = nome
	b.bone_name = "head"
	sks[0].add_child(b)
	var n := Node3D.new()
	n.scale = Vector3.ONE / ESCALA_OSSO
	b.add_child(n)
	return n


static func tirar(corpo: Node3D) -> void:
	for n in corpo.find_children("PecaDisfarce*", "BoneAttachment3D", true, false):
		n.queue_free()


## Copa: contorno de cubo arredondado que fecha em cima. `reta`: chapéu (parede reta); senão, touca.
static func copa(raio: Vector2, alto: float, reta := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const LADOS := 24
	var fil: Array = [[0.0, 1.0], [0.55, 0.98], [0.85, 0.9], [1.0, 0.72], [1.0, 0.0]] if reta else [[0.0, 1.0], [0.35, 0.99], [0.62, 0.92], [0.83, 0.76], [0.95, 0.5], [1.0, 0.0]]
	for j in fil.size() - 1:
		for i in LADOS:
			var a := _p(i, LADOS, raio, fil[j], alto)
			var b := _p(i + 1, LADOS, raio, fil[j], alto)
			var c := _p(i + 1, LADOS, raio, fil[j + 1], alto)
			var d := _p(i, LADOS, raio, fil[j + 1], alto)
			for v in [a, c, b, a, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _p(i: int, n: int, raio: Vector2, f: Array, alto: float) -> Vector3:
	var a := TAU * i / n
	var x := cos(a)
	var z := sin(a)
	return Vector3(signf(x) * pow(absf(x), 0.55) * raio.x * f[1], f[0] * alto, signf(z) * pow(absf(z), 0.55) * raio.y * f[1])


static func gorro(corpo: Node3D, cor: Color) -> void:
	var n := na_cabeca(corpo, "Gorro")
	if n == null:
		return
	var m := _mat(cor)
	_por(n, copa(Vector2(0.385, 0.39), 0.36), Vector3(0, 0.46, 0), m)
	_por(n, copa(Vector2(0.41, 0.415), 0.13, true), Vector3(0, 0.42, 0), _mat(cor.darkened(0.25)))
	PecaSeguranca._por(n, PecaSeguranca._bola(0.09), Vector3(0, 0.87, 0), _mat(cor.lightened(0.35)))


static func chapeu(pai: Node3D, cor: Color, aba: float, alto: float) -> void:
	PecaSeguranca._cil(pai, aba, 0.025, Vector3(0, 0.55, 0), _mat(cor))
	_por(pai, copa(Vector2(0.385, 0.39), alto, true), Vector3(0, 0.55, 0), _mat(cor))
	_por(pai, copa(Vector2(0.395, 0.4), 0.08, true), Vector3(0, 0.555, 0), _mat(cor.darkened(0.5)))


static func oculos(pai: Node3D, cor: Color, claro := false) -> void:
	for x in [-0.15, 0.15]:
		PecaSeguranca._cil(pai, 0.115, 0.02, Vector3(x, 0.3, 0.365), _mat(cor), Vector3(PI / 2, 0, 0))
		if claro:
			PecaSeguranca._cil(pai, 0.09, 0.024, Vector3(x, 0.3, 0.367), PecaSeguranca._mat(Color("#DCEBF2"), 0.1), Vector3(PI / 2, 0, 0))
	PecaSeguranca._caixa(pai, Vector3(0.1, 0.022, 0.02), Vector3(0, 0.31, 0.365), _mat(cor))


static func coque(pai: Node3D) -> void:
	var cinza := _mat(Color("#DCD8D2"))
	_por(pai, copa(Vector2(0.4, 0.4), 0.4), Vector3(0, 0.43, -0.03), cinza)
	PecaSeguranca._por(pai, PecaSeguranca._bola(0.16), Vector3(0, 0.88, -0.06), cinza)


## Bigode e olhos por fora de um esconderijo (vaso, caixa), virados pra -Z (a frente de quem anda).
static func cara_escondida(pai: Node3D, p: Vector3) -> void:
	var preto := _mat(Color("#2A1B14"))
	for l in [-1.0, 1.0]:
		var b := PecaSeguranca._por(pai, PecaSeguranca._bola(0.1), p + Vector3(0.085 * l, 0, 0), preto)
		b.scale = Vector3(1.25, 0.42, 0.5)
		b.rotation.z = -0.35 * l
		PecaSeguranca._por(pai, PecaSeguranca._bola(0.055), p + Vector3(0.09 * l, 0.15, 0.02), _mat(Color.WHITE))
		PecaSeguranca._por(pai, PecaSeguranca._bola(0.028), p + Vector3(0.08 * l, 0.15, -0.03), preto)


static func _mat(cor: Color) -> StandardMaterial3D:
	var m := PecaSeguranca._mat(cor, 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _por(pai: Node3D, malha: Mesh, p: Vector3, m: Material) -> void:
	PecaSeguranca._por(pai, malha, p, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
