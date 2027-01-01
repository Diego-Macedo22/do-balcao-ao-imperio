class_name RetratoEstilo
extends SubViewportContainer
## O cliente vestido, de corpo inteiro: o resultado da bancada e as páginas do álbum.

var _p: Dictionary
var _look: Dictionary
var _corpo: Node3D
var _t := 0.0


static func criar(p: Dictionary, look: Dictionary, tamanho := Vector2(190, 260)) -> RetratoEstilo:
	var r := RetratoEstilo.new()
	r._p = p
	r._look = look
	r.custom_minimum_size = tamanho
	r.stretch = true
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _ready() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	_corpo = PalcoEstilo.boneco(_p)
	vp.add_child(_corpo)
	Traje.vestir(_corpo, _look, true)
	Visuais.animar(_corpo, "parado")
	var cam := Camera3D.new()
	cam.fov = 24.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.95, 4.3), Vector3(0, 0.76, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.5, 0)
	sol.light_energy = 0.8
	vp.add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E0")
	amb.environment.ambient_light_energy = 0.5
	vp.add_child(amb)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		_corpo.rotation.y = PI + 0.5 * sin(_t * 0.8)
