class_name Mira
extends RefCounted
## Minigame de precisão do jeito do Diego (Papa Louie, Good Pizza, Jacksmith): nada de barrinha.
## O ingrediente fica no ar em cima do lanche (ou da pizza, do balde, da massa do pastel), uma sombra
## mostra onde ele vai cair e o meio tem uma marquinha. Soltou na marquinha: "No meio!". Longe: cai
## torto e a estrela de montagem cai junto. Uns 2 ou 3 momentos assim por prato (config "mira").

const COR_MEIO := Color("#E4572E")
const COR_SOMBRA := Color(0.12, 0.08, 0.05, 0.45)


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


## Marquinha do meio: pontinho vermelho com um anel fino (desenhado por cima de tudo).
static func marca_meio() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "MarcaMeio"
	var ponto := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.008
	c.bottom_radius = 0.008
	c.height = 0.001
	c.radial_segments = 16
	c.material = _sem_luz(COR_MEIO, 4)
	ponto.mesh = c
	raiz.add_child(ponto)
	var anel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = cfg("perfeito", 0.012) + 0.004
	t.outer_radius = t.inner_radius + 0.003
	t.rings = 24
	t.ring_segments = 4
	t.material = _sem_luz(COR_MEIO, 4)
	anel.mesh = t
	raiz.add_child(anel)
	return raiz


## Sombra redonda debaixo do ingrediente no ar.
static func sombra(raio := 0.045) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "SombraMira"
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = 0.001
	c.radial_segments = 20
	c.material = _sem_luz(COR_SOMBRA)
	mi.mesh = c
	return mi


static func _sem_luz(cor: Color, prioridade := 2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if cor.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.no_depth_test = true
	m.render_priority = prioridade  # a marquinha por cima da sombra
	return m
