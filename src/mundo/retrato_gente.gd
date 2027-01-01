class_name RetratoGente
extends SubViewportContainer
## Quem está falando, em 3D, do peito pra cima (a conversa da rua). Os clientes fixos usam o retrato desenhado deles.

var inteiro := false  # de corpo inteiro (os campeonatos mostram a roupa)
var _corpo: Node3D


static func criar(quem: String, lado := 210.0) -> Control:
	var fixo := ClientesFixos.por_id(quem)
	if not fixo.is_empty() and ClientesFixos.retrato(fixo) != null:
		return _foto(ClientesFixos.retrato(fixo), lado)
	var r := RetratoGente.new()
	r.custom_minimum_size = Vector2(lado, lado)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.stretch = true
	r._corpo = CoisaMissao.gente(quem)
	return r


## O desenho vem com uma margem branca: entra um pouco maior, num cartão de canto redondo que corta a sobra.
static func _foto(t: Texture2D, lado: float) -> Control:
	var c := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#FFE08A")
	s.set_corner_radius_all(22)
	c.add_theme_stylebox_override("panel", s)
	c.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	c.custom_minimum_size = Vector2(lado, lado)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var meio := Control.new()
	c.add_child(meio)
	var i := TextureRect.new()
	i.texture = t
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	i.size = Vector2.ONE * lado * 1.27
	i.position = Vector2.ONE * lado * -0.135
	meio.add_child(i)
	return c


func _ready() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.position = Vector3(0, 1.0, 4.5) if inteiro else Vector3(0, 1.22, 2.5)
	vp.add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.4, 0)
	vp.add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFE9D2")
	amb.environment.ambient_light_energy = 0.8
	vp.add_child(amb)
	vp.add_child(_corpo)
	Visuais.animar(_corpo, "parado")
