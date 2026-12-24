class_name SombraContato
extends RefCounted
## Sombra de contato: um tapetinho escuro e macio embaixo de cada móvel, parede e pessoa. As lâmpadas não
## fazem sombra (custaria caro no celular) e, sem isto, tudo parece flutuar. É uma malha de 16 vértices com
## a cor na ponta do vértice: sem textura, um material só pra loja inteira.

const COR := Color(0.16, 0.09, 0.05)  # marrom quente, nunca preto
const ALTURA := 0.012  # acima do piso (e das áreas de piso da obra, que sobem 3 mm cada)

static var _material: StandardMaterial3D
static var _malhas: Dictionary = {}


## Sombra de um retângulo `base` (m), que some em `borda` metros pra fora. `forca` de 0 a 1.
static func caixa(base: Vector2, borda := 0.16, forca := 0.42) -> MeshInstance3D:
	var chave := "%.2f,%.2f,%.2f,%.2f" % [base.x, base.y, borda, forca]
	if not _malhas.has(chave):
		var dentro := base / 2.0 - Vector2.ONE * minf(borda * 0.5, minf(base.x, base.y) * 0.3)
		var fora := base / 2.0 + Vector2.ONE * borda
		var xs := [-fora.x, -dentro.x, dentro.x, fora.x]
		var zs := [-fora.y, -dentro.y, dentro.y, fora.y]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 4:
			for j in 4:
				var meio: bool = i in [1, 2] and j in [1, 2]
				st.set_color(Color(COR, forca if meio else 0.0))
				st.set_normal(Vector3.UP)
				# canto puxado pra dentro: a beirada fica redonda
				var canto: float = 0.75 if i in [0, 3] and j in [0, 3] else 1.0
				st.add_vertex(Vector3(lerpf(signf(xs[i]) * dentro.x, xs[i], canto) if canto < 1.0 else xs[i], 0,
					lerpf(signf(zs[j]) * dentro.y, zs[j], canto) if canto < 1.0 else zs[j]))
		for i in 3:
			for j in 3:
				var a := i * 4 + j
				# nos cantos a diagonal sai do vértice escuro (senão a sombra faz um bico)
				var tri := [a, a + 4, a + 5, a, a + 5, a + 1] if (i + j) % 2 == 0 and not (i == 2 and j == 0) and not (i == 0 and j == 2) \
					else [a, a + 4, a + 1, a + 4, a + 5, a + 1]
				for k in tri:
					st.add_index(k)
		_malhas[chave] = st.commit()
	return _instancia(_malhas[chave])


## Sombra redonda (gente, vaso, banqueta).
static func redonda(raio: float, forca := 0.45) -> MeshInstance3D:
	var chave := "r%.2f,%.2f" % [raio, forca]
	if not _malhas.has(chave):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(Color(COR, forca))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3.ZERO)
		for anel in [[0.45, forca * 0.72], [1.0, 0.0]]:
			for i in 16:
				var t := TAU * i / 16.0
				st.set_color(Color(COR, anel[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(t), 0, sin(t)) * raio * float(anel[0]))
		for i in 16:
			var p := (i + 1) % 16
			for k in [0, 1 + i, 1 + p, 1 + i, 17 + i, 17 + p, 1 + i, 17 + p, 1 + p]:
				st.add_index(k)
		_malhas[chave] = st.commit()
	return _instancia(_malhas[chave])


static func _instancia(malha: Mesh) -> MeshInstance3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.vertex_color_use_as_albedo = true
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.render_priority = -1  # antes dos vidros
	var mi := MeshInstance3D.new()
	mi.name = "SombraContato"
	mi.mesh = malha
	mi.material_override = _material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = ALTURA
	return mi


## A sombra certa pra uma peça da loja, ou null (piso, quadro na parede, coisa pequena em cima da mesa).
static func da_peca(tamanho: Vector3, opcoes: Dictionary) -> MeshInstance3D:
	if float(opcoes.get("elevar", 0.0)) > 0.05 or tamanho.y < 0.12:
		return null
	if opcoes.has("ladrilho"):
		return caixa(Vector2(tamanho.x, tamanho.z), 0.34, 0.34) if tamanho.y > 1.0 else null  # parede
	var base := Vector2(tamanho.x, tamanho.z)
	if minf(base.x, base.y) < 0.12:
		return null
	return caixa(base * 0.94, clampf(tamanho.y * 0.16, 0.06, 0.2), 0.42)
