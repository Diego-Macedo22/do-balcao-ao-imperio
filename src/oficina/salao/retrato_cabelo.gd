class_name RetratoCabelo
extends SubViewportContainer
## O freguês de verdade, do peito pra cima, com um cabelo: a foto de referência do pedido e o antes e depois. Arrastar gira.

var modelo := ""
var cabelo: CabeloVivo
var girando := true
var giro := 0.45
var _corpo: Node3D
var _vp: SubViewport
var _t := 0.0


static func criar(p_modelo: String, p_cabelo: CabeloVivo, tamanho := Vector2(190, 190), roda := true) -> RetratoCabelo:
	var r := RetratoCabelo.new()
	r.modelo = p_modelo
	r.cabelo = p_cabelo.copiar()
	r.custom_minimum_size = tamanho
	r.stretch = true
	r.girando = roda
	return r


func _ready() -> void:
	_vp = SubViewport.new()
	var chao := Node3D.new()
	_vp.add_child(chao)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_corpo = Visuais.modelo("personagem", modelo if Visuais.existe("personagem", modelo) else "cliente_normal", "", Vector3(0.6, 1.6, 0.6))
	chao.add_child(_corpo)
	_corpo.rotation.y = giro
	cabelo.vestir(_corpo, true)
	var cabeca := _corpo.find_child("Fios", true, false) as Node3D
	var meio := Vector3(0, 1.0, 0)
	var e := 1.0
	if cabeca != null:
		var xf := chao.global_transform.affine_inverse() * cabeca.global_transform
		meio = xf * Vector3(0, 0.24, 0)
		e = xf.basis.get_scale().y
	meio.x = 0.0
	meio.z = 0.0
	var cam := Camera3D.new()
	cam.fov = 28.0
	_vp.add_child(cam)
	cam.look_at_from_position(meio + Vector3(0, 0.12, 2.75) * e, meio)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.5, 0)
	_vp.add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E0")
	amb.environment.ambient_light_energy = 0.6
	_vp.add_child(amb)


func _process(delta: float) -> void:
	if girando and is_visible_in_tree():
		_t += delta
		giro = 0.45 + _t * 0.55
		_corpo.rotation.y = giro
