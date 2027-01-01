class_name RetratoUnhas
extends SubViewportContainer
## A mão (ou os pés) vista de cima, com as unhas dadas: a foto do pedido e o antes e depois.

var parte := "mao"
var unhas: Array = []
var pele := Color("#E8AC80")
var manchas: Array = []


static func criar(p_parte: String, p_unhas: Array, p_pele: Color, tamanho := Vector2(210, 170), p_manchas: Array = []) -> RetratoUnhas:
	var r := RetratoUnhas.new()
	r.parte = p_parte
	r.unhas = p_unhas.map(func(u): return u.copiar())
	r.pele = p_pele
	r.manchas = p_manchas.duplicate(true)
	r.custom_minimum_size = tamanho
	r.stretch = true
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _ready() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	vp.add_child(MaoViva.criar(parte, unhas, pele, manchas))
	luzes(vp)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	if parte == "mao":  # a mão inteira não cabe grande: a foto é dos dedos
		cam.look_at_from_position(Vector3(0.028, 0.62, 0.17), Vector3(0.028, 0, -0.012))
	else:
		cam.look_at_from_position(Vector3(0, 0.80, 0.26), Vector3(0, 0, 0.03))
	# é uma foto: desenha uns quadros (até o tamanho assentar) e para, que o celular agradece
	resized.connect(func(): vp.render_target_update_mode = SubViewport.UPDATE_ONCE)
	for k in 4:
		await get_tree().process_frame
		if not is_instance_valid(vp) or not is_inside_tree():
			return
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## A luz da mesa: uma de cima com sombra, uma rosada de lado e o ambiente claro. Igual em todo lugar que mostra a mão.
## Com `sombra`, a luz de cima entra numa passada à parte, que soma muito mais forte (gl_compatibility): por isso as forças são outras.
static func luzes(vp: Node, sombra := false) -> DirectionalLight3D:
	sombra = sombra and bool(Graficos.perfil()["sombra"])
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-1.05, -0.55, 0)
	sol.light_color = Color("#FFF4E4")
	sol.light_energy = 0.17 if sombra else 0.80
	sol.shadow_enabled = sombra
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 1.6
	sol.shadow_blur = 2.0
	sol.shadow_opacity = 0.55
	sol.shadow_bias = 0.02
	vp.add_child(sol)
	var lado := DirectionalLight3D.new()
	lado.rotation = Vector3(-0.6, 2.2, 0)
	lado.light_color = Color("#FFD9D0")
	lado.light_energy = 0.12 if sombra else 0.18
	lado.light_specular = 0.0
	vp.add_child(lado)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0, 0, 0, 0)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1E4")
	amb.environment.ambient_light_energy = 0.36 if sombra else 0.50
	amb.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY  # sem nada pra refletir, metal fica preto
	amb.environment.sky = _ceu_da_sala()
	vp.add_child(amb)
	return sol


static var _ceu: Sky


## O teto claro do salão, só pros reflexos: um degradê com duas luminárias.
static func _ceu_da_sala() -> Sky:
	if _ceu == null:
		var img := Image.create(64, 32, false, Image.FORMAT_RGB8)
		for y in 32:
			for x in 64:
				var c := Color("#FFF6EA").lerp(Color("#6F8F8A"), smoothstep(0.30, 0.75, y / 31.0))
				if y > 4 and y < 11 and (x % 32) > 10 and (x % 32) < 18:
					c = Color.WHITE
				img.set_pixel(x, y, c)
		var m := PanoramaSkyMaterial.new()
		m.panorama = ImageTexture.create_from_image(img)
		m.energy_multiplier = 0.32  # só o bastante pro metal: mais que isso desbota o esmalte
		_ceu = Sky.new()
		_ceu.sky_material = m
		_ceu.radiance_size = Sky.RADIANCE_SIZE_64
	return _ceu
