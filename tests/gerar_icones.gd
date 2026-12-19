extends Node
## Gera ícones PNG transparentes (256×256) a partir dos modelos 3D, pros ingredientes que ainda não
## têm ícone da Marin, e salva os sons feitos no código (SonsGerados) como .wav.
## xvfb-run godot --rendering-method gl_compatibility res://tests/gerar_icones.tscn

const ICONES := {
	"asinha": "res://assets/modelos/produtos/lanchonete/asinha_pronto.glb",
	"bacon_cubo": "res://assets/modelos/produtos/pizzaria/bacon_cubo_pronto.glb",
	"balde": "res://assets/modelos/produtos/lanchonete/balde_asinhas_vazio.glb",
	"catupiry": "res://assets/modelos/produtos/pizzaria/catupiry_cru.glb",
	"frango_desfiado": "res://assets/modelos/produtos/pizzaria/frango_pronto.glb",
	"massa_pastel": "res://assets/modelos/produtos/lanchonete/massa_pastel.glb",
	"milho": "res://assets/modelos/produtos/pizzaria/milho_cru.glb",
	"pao_hotdog": "res://assets/modelos/produtos/lanchonete/pao_hotdog.glb",
	"recheio_carne": "res://assets/modelos/produtos/lanchonete/recheio_carne.glb",
	"recheio_frango": "res://assets/modelos/produtos/lanchonete/recheio_frango.glb",
	"recheio_queijo": "res://assets/modelos/produtos/lanchonete/recheio_queijo.glb",
	"salsicha": "res://assets/modelos/produtos/lanchonete/salsicha_pronto.glb",
}
const SONS := ["buzina", "caixa_batendo", "motor", "puf"]


func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	add_child(vp)
	var mundo := Node3D.new()
	vp.add_child(mundo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, 35, 0)
	luz.light_energy = 1.1
	mundo.add_child(luz)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.97, 0.92)
	env.ambient_light_energy = 0.75
	amb.environment = env
	mundo.add_child(amb)
	var cam := Camera3D.new()
	cam.fov = 30
	mundo.add_child(cam)
	cam.current = true
	for id in ICONES:
		var no: Node3D = (load(ICONES[id]) as PackedScene).instantiate()
		mundo.add_child(no)
		var aabb := _aabb(no)
		var centro := aabb.get_center()
		var raio := aabb.size.length() / 2.0
		var dist := raio / tan(deg_to_rad(cam.fov / 2.0)) * 1.08
		var dir := Vector3(0.0, 0.75, 1.0).normalized()
		cam.global_position = centro + dir * dist
		cam.look_at(centro)
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png("res://assets/ui/icones/%s.png" % id)
		print("ícone ", id)
		no.queue_free()
		await get_tree().process_frame
	for s in SONS:
		var st := SonsGerados.som(s) as AudioStreamWAV
		if st != null:
			st.save_to_wav("res://assets/audio/sfx/%s.wav" % s)
			print("som ", s)
	get_tree().quit()


func _aabb(no: Node3D) -> AABB:
	var total := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a := m.global_transform * m.get_aabb()
		total = a if primeiro else total.merge(a)
		primeiro = false
	return total
