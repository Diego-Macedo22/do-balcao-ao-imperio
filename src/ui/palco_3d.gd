class_name Palco3D
extends SubViewportContainer
## Um palquinho 3D dentro da tela: céu, sol, chão e câmera que desliza de um enquadramento pro outro. Serve pra criar o
## personagem, escolher o negócio e ver a fachada antes de abrir. `mundo` é onde as coisas entram.

var mundo: Node3D
var camera: Camera3D
var sol: DirectionalLight3D
var amb: Environment
var ao_girar: Callable  # recebe quanto o dedo arrastou (radianos)
var _tw: Tween
var _olha := Vector3(0, 1, 0)


static func criar(fundo_cima := Color("#8FD3F0"), chao := Color("#D9CDB8")) -> Palco3D:
	var p := Palco3D.new()
	p.stretch = true
	p.name = "Palco3D"
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X if not OS.has_feature("mobile") else Viewport.MSAA_2X
	p.add_child(vp)
	p.mundo = Node3D.new()
	vp.add_child(p.mundo)
	p.camera = Camera3D.new()
	p.camera.fov = 38.0
	vp.add_child(p.camera)
	p.sol = DirectionalLight3D.new()
	p.sol.rotation_degrees = Vector3(-46, 32, 0)
	p.sol.light_color = Color("#FFF1DC")
	p.sol.light_energy = 0.55
	p.sol.shadow_enabled = true
	p.sol.directional_shadow_max_distance = 30.0
	vp.add_child(p.sol)
	var we := WorldEnvironment.new()
	p.amb = Environment.new()
	p.amb.background_mode = Environment.BG_COLOR
	p.amb.background_color = fundo_cima
	p.amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	p.amb.ambient_light_color = Color("#FFE9D2")
	p.amb.ambient_light_energy = 0.3
	p.amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	p.amb.tonemap_white = 6.0
	we.environment = p.amb
	vp.add_child(we)
	var c := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 40.0
	d.bottom_radius = 40.0
	d.height = 0.1
	c.mesh = d
	c.position.y = -0.05
	c.material_override = Visuais.material(chao)
	vp.add_child(c)
	return p


func enquadrar(de: Vector3, olha: Vector3, tempo := 0.7) -> void:
	if _tw != null:
		_tw.kill()
	if tempo <= 0.0 or Acesso.calma:
		_olha = olha
		camera.position = de
		camera.look_at_from_position(de, olha)
		return
	var de0 := camera.position
	var ol0 := _olha
	_tw = create_tween()
	_tw.tween_method(func(t: float):
		_olha = ol0.lerp(olha, t)
		camera.look_at_from_position(de0.lerp(de, t), _olha), 0.0, 1.0, tempo).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## 0 = dia, 1 = noite (pra ver o letreiro aceso).
func anoitecer(v: float) -> void:
	amb.background_color = Color("#8FD3F0").lerp(Color("#1B2240"), v)
	amb.ambient_light_energy = lerpf(0.3, 0.2, v)
	amb.ambient_light_color = Color("#FFE9D2").lerp(Color("#8FA0E0"), v)
	sol.light_energy = lerpf(0.55, 0.06, v)


func _gui_input(e: InputEvent) -> void:
	if ao_girar.is_valid() and (e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		ao_girar.call(e.relative.x * 0.01)
