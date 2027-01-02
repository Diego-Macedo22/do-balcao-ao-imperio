class_name Efeitos
extends RefCounted
## Efeitos visuais curtinhos e baratos (pensados pro celular): partículas de um tiro só que se apagam
## sozinhas, e um "pulinho" de escala. A quantidade de partículas segue o perfil de gráficos (Graficos).

const COR_POEIRA := Color("#E9DCC4")
const COR_CORACAO := Color("#FF5A7A")
const COR_MOEDA := Color("#FFC83D")
const COR_BRILHO := Color("#FFF3A8")
const CONFETE := [Color("#FF7A3D"), Color("#FFC83D"), Color("#4CC96F"), Color("#4FA8FF"), Color("#C77DFF"), Color("#FF5A7A")]


## Cada pai guarda até quatro emissores ociosos. Ao destruir a cena, os filhos vão junto.
class Rajada extends CPUParticles3D:
	var prazo: Tween
	var livre := false

	func devolver() -> void:
		if livre or is_queued_for_deletion():
			return
		if prazo != null:
			prazo.kill()
			prazo = null
		emitting = false
		hide()
		var fila: Array = get_parent().get_meta(&"rajadas_livres")
		if fila.size() >= 4:
			queue_free()
			return
		livre = true
		fila.append(self)


static var _material: StandardMaterial3D
static var _fade: Gradient


static func _reservar(pai: Node) -> Rajada:
	if not pai.has_meta(&"rajadas_livres"):
		pai.set_meta(&"rajadas_livres", [])
	var fila: Array = pai.get_meta(&"rajadas_livres")
	while not fila.is_empty():
		var item: Variant = fila.pop_back()
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			item.livre = false
			return item
	var p := Rajada.new()
	p.name = "Efeito"
	p.emitting = false
	p.finished.connect(p.devolver)
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_material.vertex_color_use_as_albedo = true
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fade = Gradient.new()
		_fade.set_color(0, Color.WHITE)
		_fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = _fade
	var q := QuadMesh.new()
	q.material = _material
	p.mesh = q
	pai.add_child(p)
	return p


## Rajada de bolinhas/quadradinhos subindo e caindo. Some depois de `vida` segundos.
static func rajada(pai: Node, pos: Vector3, cor: Color, quantidade := 16, tamanho := 0.07, forca := 2.5,
		gravidade := -5.0, vida := 0.7, cores: Array = []) -> CPUParticles3D:
	if pai == null or not is_instance_valid(pai) or not pai.is_inside_tree():
		return null
	var p := _reservar(pai)
	p.one_shot = true
	p.explosiveness = 0.95
	p.set_meta("quantidade_original", quantidade)
	p.amount = maxi(1, roundi(quantidade * float(Graficos.perfil()["particulas"])))
	p.lifetime = vida
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = forca * 0.6
	p.initial_velocity_max = forca
	p.gravity = Vector3(0, gravidade, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	(p.mesh as QuadMesh).size = Vector2.ONE * tamanho
	p.color = Color.WHITE
	p.color_initial_ramp = null
	if cores.is_empty():
		p.color = cor
	else:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array()
		g.colors = PackedColorArray()
		for i in cores.size():
			g.add_point(float(i) / maxf(cores.size() - 1, 1), cores[i])
		p.color_initial_ramp = g
	p.global_position = pos
	p.show()
	p.restart()
	p.prazo = p.create_tween()
	p.prazo.tween_callback(p.devolver).set_delay(vida + 1.5)
	return p


## Poeirinha no chão quando um móvel é colocado.
static func poeira(pai: Node, pos: Vector3) -> void:
	rajada(pai, pos + Vector3.UP * 0.05, COR_POEIRA, 22, 0.12, 1.8, -2.0, 0.6)


## Corações subindo do cliente feliz.
static func coracoes(pai: Node, pos: Vector3) -> void:
	var p := rajada(pai, pos, COR_CORACAO, 8, 0.14, 1.4, 1.2, 1.1)
	if p != null:
		p.spread = 35.0


## Moedinhas pulando (dinheiro guardado no caixa).
static func moedas(pai: Node, pos: Vector3) -> void:
	rajada(pai, pos, COR_MOEDA, 14, 0.08, 3.0, -9.0, 0.8)


## Estrelinhas de brilho (reforma, coisa nova).
static func brilho(pai: Node, pos: Vector3) -> void:
	var p := rajada(pai, pos, COR_BRILHO, 24, 0.1, 2.2, 0.0, 1.0)
	if p != null:
		p.spread = 180.0


## Pulinho de escala: cresce um pouco e volta, com mola (móvel recém-montado, pedido entregue).
static func pulinho(no: Node3D, forca := 0.12) -> void:
	if no == null or not is_instance_valid(no) or Acesso.calma:
		return
	var base := no.scale
	var tw := no.create_tween()
	tw.tween_property(no, "scale", base * Vector3(1.0 + forca, 1.0 - forca, 1.0 + forca), 0.08)
	tw.tween_property(no, "scale", base * Vector3(1.0 - forca * 0.5, 1.0 + forca, 1.0 - forca * 0.5), 0.1)
	tw.tween_property(no, "scale", base, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Confete 2D caindo pela tela inteira (meta batida, nível novo).
static func confete_tela(camada: CanvasItem) -> void:
	if camada == null or not is_instance_valid(camada) or Acesso.calma:
		return
	var tela := camada.get_viewport_rect().size
	var p := CPUParticles2D.new()
	p.name = "Confete"
	p.one_shot = true
	p.explosiveness = 0.8
	p.amount = int(90 * float(Graficos.perfil()["particulas"]))
	p.lifetime = 2.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(tela.x * 0.5, 10)
	p.position = Vector2(tela.x * 0.5, -20)
	p.direction = Vector2(0, 1)
	p.spread = 30.0
	p.initial_velocity_min = 150.0
	p.initial_velocity_max = 380.0
	p.gravity = Vector2(0, 260)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.scale_amount_min = 6.0
	p.scale_amount_max = 11.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array()
	g.colors = PackedColorArray()
	for i in CONFETE.size():
		g.add_point(float(i) / (CONFETE.size() - 1), CONFETE[i])
	p.color_initial_ramp = g
	camada.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
