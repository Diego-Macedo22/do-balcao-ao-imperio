extends Node
## Desenha as figurinhas da cidade (assets/ui/figurinhas/<id>.png): o próprio modelo do marco num céu colorido.
## xvfb-run -a godot --rendering-method gl_compatibility res://tests/gerar_figurinhas.tscn

const DADOS := "res://data/cidade2/pedacos_cidade2.json"
const LOJAS := "res://assets/modelos/cidade/cidade2/cidade2_lojas.glb"
const PASTA := "res://assets/ui/figurinhas"
## id -> [modelo, giro (graus), altura da câmera (graus), céu, zoom]
const FIGURINHAS := {
	"fonte": ["fonte", 20, 24, "#8FD3E8", 0.74], "farmacia": ["predio_rival_farmacia", 28, 16, "#F7D9A8", 0.85], "shopping": ["predio_rival_shopping", 26, 20, "#F9C7B0", 0.74],
	"mercado": ["predio_rival_supermercado", 28, 18, "#CDE7B0", 0.74], "quadra": ["quadra_poli", 32, 30, "#8FD3E8", 0.78], "quiosque": ["quiosque_orla", 24, 14, "#8FE0D8", 0.85],
	"salva_vidas": ["posto_salva_vidas", 28, 12, "#FFE3A3", 1.0], "volei": ["quadra_volei", 34, 24, "#8FD3E8", 0.72], "parquinho": ["parquinho", 26, 22, "#F9C7B0", 0.72],
	"torre": ["torre_orla", 28, 8, "#C9B8EE", 1.0], "holandesa": ["casa_holandesa", 26, 14, "#F7D9A8", 1.0], "japonesa": ["casa_japonesa", 26, 16, "#F6BBD0", 1.0],
	"indiana": ["casa_indiana", 26, 14, "#FFE3A3", 1.0], "arabe": ["casa_arabe", 26, 16, "#C9B8EE", 1.0], "bavara": ["casa_bavara", 26, 14, "#CDE7B0", 1.0],
	"igreja": ["igreja_barroca", 24, 10, "#8FD3E8", 1.0], "estadio": ["estadio", 30, 32, "#CDE7B0", 0.78], "motel": ["casa_do_jogador", 26, 16, "#F9C7B0", 0.74],
	"portaria": ["guarita", 28, 16, "#F7D9A8", 0.8], "artdeco": ["predio_artdeco", 28, 10, "#8FE0D8", 1.0]}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-42, 38, 0)
	luz.light_energy = 1.15
	luz.light_color = Color("#FFF1D8")
	vp.add_child(luz)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.95, 1)
	env.ambient_light_energy = 0.7
	amb.environment = env
	vp.add_child(amb)
	var cam := Camera3D.new()
	cam.fov = 26
	cam.far = 2000
	vp.add_child(cam)
	cam.current = true
	var modelos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DADOS))["modelos"]
	var lojas: Node3D = (load(LOJAS) as PackedScene).instantiate()
	for id: String in FIGURINHAS:
		var f: Array = FIGURINHAS[id]
		var no := Node3D.new()
		if modelos.has(f[0]):
			no.add_child((load(modelos[f[0]]) as PackedScene).instantiate())
		else:
			var mi := lojas.find_child(f[0], true, false).duplicate() as MeshInstance3D
			mi.transform = Transform3D()
			no.add_child(mi)
		vp.add_child(no)
		var caixa := AABB()
		var primeiro := true
		for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			caixa = b if primeiro else caixa.merge(b)
			primeiro = false
		var chao := MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = Vector2(caixa.size.x, caixa.size.z).length() * 4.0
		disco.bottom_radius = disco.top_radius
		disco.height = 0.02
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#9CC777")
		disco.material = mat
		chao.mesh = disco
		chao.position = Vector3(caixa.get_center().x, caixa.position.y - 0.02, caixa.get_center().z)
		no.add_child(chao)
		env.background_color = Color(f[3])
		var g := deg_to_rad(f[1])
		var e := deg_to_rad(f[2])
		var dir := Vector3(sin(g) * cos(e), sin(e), cos(g) * cos(e))
		var base := Basis.looking_at(-dir)
		var tam := Vector2.ZERO  # o que o prédio ocupa visto daí
		for k in 8:
			var q := base.inverse() * (caixa.get_endpoint(k) - caixa.get_center())
			tam = tam.max(Vector2(absf(q.x), absf(q.y)))
		var raio := caixa.size.length() / 2.0
		cam.position = caixa.get_center() + dir * (maxf(tam.x, tam.y) * 1.12 / tan(deg_to_rad(13.0)) + raio * 0.35) * float(f[4])
		cam.look_at(caixa.get_center())
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [PASTA, id])
		print(id, " ", caixa.size)
		no.queue_free()
		await get_tree().process_frame
	lojas.free()
	get_tree().quit()
