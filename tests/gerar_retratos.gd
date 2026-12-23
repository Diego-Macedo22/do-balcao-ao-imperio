extends Node
## Tira a foto 3x4 de cada boneco de cliente (e do Seu Bigode) pra assets/ui/retratos/<modelo>.png.
## Rode de novo quando um boneco mudar:
##   godot --rendering-method gl_compatibility res://tests/gerar_retratos.tscn

const PASTA := "res://assets/ui/retratos/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#F7D9A8")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color("#FFF1DE")
	amb.environment.ambient_light_energy = 0.8
	vp.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 160, 0)
	sol.light_energy = 0.9
	vp.add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 27.0
	vp.add_child(cam)
	var ids: Array = Cliente.modelos_comuns() + ["cliente_apressado", "cliente_exigente", "seu_bigode"]
	for id in ids:
		var m := Visuais.modelo("personagem", id, "", Vector3(0.7, 1.75, 0.7))
		vp.add_child(m)
		await get_tree().process_frame
		Visuais.animar(m, "parado")
		await get_tree().create_timer(0.15).timeout
		var alvo := _cabeca(m)
		cam.position = alvo + Vector3(0.45, 0.12, -2.6)
		cam.look_at(alvo)
		for i in 4:
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(PASTA + id + ".png")
		print(id, " ", alvo)
		m.free()
	get_tree().quit()


## O meio do rosto: o osso da cabeça (a caixa da malha com esqueleto não serve, vem do repouso).
func _cabeca(n: Node) -> Vector3:
	for e: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		for i in e.get_bone_count():
			if e.get_bone_name(i).to_lower().contains("head"):
				return (e.global_transform * e.get_bone_global_pose(i)).origin + Vector3.UP * 0.24
	return Vector3(0, 1.35, 0)
