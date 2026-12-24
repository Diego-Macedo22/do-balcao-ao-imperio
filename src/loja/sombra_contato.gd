class_name SombraContato
extends Node3D
## Sombra de contato: um tapetinho escuro e macio embaixo de cada móvel, parede e pessoa. As lâmpadas não
## fazem sombra (custaria caro no celular) e, sem isto, tudo parece flutuar.
## Cada sombra é só um ponto com medida; quem desenha é a `Prancha` da loja, todas num draw call só.

const COR := Color(0.16, 0.09, 0.05)  # marrom quente, nunca preto
const ALTURA := 0.012  # acima do piso (e das áreas de piso da obra, que sobem 3 mm cada)
const GRUPO := "sombra_contato"

var base := Vector2.ONE  # tamanho do miolo (m)
var borda := 0.16  # em quantos metros some pra fora
var forca := 0.42  # 0 a 1


## Sombra de um retângulo `base` (m), que some em `borda` metros pra fora. `forca` de 0 a 1.
static func caixa(p_base: Vector2, p_borda := 0.16, p_forca := 0.42) -> SombraContato:
	var s := SombraContato.new()
	s.name = "SombraContato"
	s.base = p_base
	s.borda = p_borda
	s.forca = p_forca
	s.position.y = ALTURA
	s.add_to_group(GRUPO)
	return s


## Sombra redonda (gente, vaso, banqueta).
static func redonda(p_raio: float, p_forca := 0.45) -> SombraContato:
	return caixa(Vector2.ZERO, p_raio, p_forca)


## A sombra certa pra uma peça da loja, ou null (piso, quadro na parede, coisa pequena em cima da mesa).
static func da_peca(tamanho: Vector3, opcoes: Dictionary) -> SombraContato:
	if float(opcoes.get("elevar", 0.0)) > 0.05 or tamanho.y < 0.12:
		return null
	if opcoes.has("ladrilho"):
		return caixa(Vector2(tamanho.x, tamanho.z), 0.34, 0.34) if tamanho.y > 1.0 else null  # parede
	var b := Vector2(tamanho.x, tamanho.z)
	if minf(b.x, b.y) < 0.12:
		return null
	return caixa(b * 0.94, clampf(tamanho.y * 0.16, 0.06, 0.2), 0.42)


## Desenha todas as sombras da loja numa MultiMesh. A conta da borda macia fica no shader.
class Prancha extends MultiMeshInstance3D:
	const FOLGA := 32  # cresce de tanto em tanto: não refaz o buffer a cada móvel

	func _ready() -> void:
		name = "SombrasDeContato"
		var q := PlaneMesh.new()
		q.size = Vector2.ONE
		var m := ShaderMaterial.new()
		m.shader = load("res://src/loja/sombra_contato.gdshader")
		m.set_shader_parameter("cor", SombraContato.COR)
		m.render_priority = -1  # antes dos vidros
		q.material = m
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = q
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 20, 80))

	var _ultimas: Array[Transform3D] = []  # o que já está no buffer: sombra parada não é mandada de novo pra GPU

	func _process(_delta: float) -> void:
		var n := 0
		var mundo := get_world_3d()
		for s: SombraContato in get_tree().get_nodes_in_group(SombraContato.GRUPO):
			if not s.is_visible_in_tree() or s.get_world_3d() != mundo:
				continue
			if n >= multimesh.instance_count:
				multimesh.instance_count = n + FOLGA  # apaga o que havia: recomeça no próximo quadro
				multimesh.visible_instance_count = 0
				_ultimas.clear()
				return
			var tam := s.base + Vector2.ONE * s.borda * 2.0
			var t := s.global_transform
			var xf := Transform3D(t.basis * Basis.from_scale(Vector3(tam.x, 1, tam.y)), t.origin)
			if n >= _ultimas.size() or _ultimas[n] != xf:
				multimesh.set_instance_transform(n, xf)
				multimesh.set_instance_custom_data(n, Color(tam.x, tam.y, s.borda, s.forca))
				if n >= _ultimas.size():
					_ultimas.append(xf)
				else:
					_ultimas[n] = xf
			n += 1
		if multimesh.visible_instance_count != n:
			multimesh.visible_instance_count = n
