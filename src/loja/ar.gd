class_name Ar
extends Node3D
## O ar lá fora: folhas que passam com o vento na cidade, grãos de areia rente ao chão na praia. Um emissor pequeno que acompanha a
## câmera (um draw call, poucas dezenas de quadradinhos), só nos perfis Alto e Máximo, só na rua, e nunca com "menos movimento".

const QUANTAS := {"maxima": 26, "ultra": 14}

var praia := false
var _p: CPUParticles3D


func _ready() -> void:
	name = "Ar"
	_p = CPUParticles3D.new()
	_p.local_coords = false
	_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_p.emission_box_extents = Vector3(9, 0.3, 9) if praia else Vector3(10, 2.2, 10)
	_p.lifetime = 2.6 if praia else 6.0
	_p.preprocess = _p.lifetime
	_p.direction = Vector3(1, 0.05, 0.35)
	_p.spread = 14.0
	_p.initial_velocity_min = 1.6 if praia else 0.7
	_p.initial_velocity_max = 2.8 if praia else 1.5
	_p.gravity = Vector3(0, 0.05 if praia else -0.28, 0)
	_p.angle_max = 360.0
	_p.angular_velocity_min = -120.0
	_p.angular_velocity_max = 120.0
	_p.scale_amount_min = 0.5
	_p.scale_amount_max = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(0.028, 0.010) if praia else Vector2(0.085, 0.045)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = mat
	_p.mesh = q
	var cores := Gradient.new()
	cores.colors = PackedColorArray([Color("#FFF0C8"), Color("#E8CF98")] if praia else [Color("#7FA845"), Color("#D9A13A"), Color("#B9652E")])
	cores.offsets = PackedFloat32Array([0.0, 1.0] if praia else [0.0, 0.55, 1.0])
	_p.color_initial_ramp = cores
	var some := Gradient.new()
	some.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	some.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_p.color_ramp = some
	_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_p)
	Graficos.mudou.connect(func(_q: String) -> void: _acertar())
	_acertar()


func _acertar() -> void:
	var n := int(QUANTAS.get(Graficos.qualidade, 0))
	set_process(n > 0)
	if n > 0 and _p.amount != n:
		_p.amount = n
	_p.emitting = n > 0
	_p.visible = n > 0


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var loja := get_parent() as Loja
	if cam == null or loja == null:
		return
	var o := cam.global_position
	# dentro da loja não entra folha; de cima, longe do chão, não se vê
	var fora := not Acesso.calma and o.y < 9.0 and (praia or not loja.area_coberta().grow(1.5).has_point(Vector2(o.x, o.z)))
	_p.emitting = fora
	if fora:
		_p.global_position = Vector3(o.x, 0.35 if praia else 2.0, o.z) - cam.global_basis.z * Vector3(6, 0, 6)
