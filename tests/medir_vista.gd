extends Node
## O que cada vista desenha, por dono: triângulos e nós dentro da câmera (respeitando as trocas de nível).
##   godot --headless não serve (sem malha na placa a conta é a mesma, mas a cidade usa a câmera): use xvfb.
##   Argumentos: quiosque | (lanchonete) e o perfil.


func _ready() -> void:
	Jogo.caminho_save = "user://save_vista.json"
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var args := OS.get_cmdline_user_args()
	if "quiosque" in args:
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
		for c: String in ["cozinheiro", "bartender", "garcom", "auxiliar"]:
			Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
	for q in Graficos.QUALIDADES:
		if q in args:
			Graficos.definir(q, false)
	Graficos.detalhe.ligado = false
	var loja: Loja = Negocio.nova_loja()
	add_child(loja)
	await get_tree().create_timer(0.4).timeout
	loja.porta.interagir(loja.jogador)
	for i in 7:
		loja._novo_cliente()
	Engine.time_scale = 4.0
	await get_tree().create_timer(5.0).timeout
	Engine.time_scale = 1.0
	var vistas := {"salao": [Vector3(4.5, 0.05, 6.0), deg_to_rad(35.0)], "calcada": [Vector3(0, 0.05, 11.0), PI]}
	if "quiosque" in args:
		vistas = {"balcao": [Vector3(0.4, 0.05, -1.8), PI], "da_areia": [Vector3(3.0, 0.3, 13.0), 0.2], "orla": [Vector3(-14.0, 0.5, -12.0), deg_to_rad(215.0)]}
	for v in vistas:
		loja.jogador.global_position = vistas[v][0]
		loja.jogador.rotation.y = vistas[v][1]
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("VISTA %s: %d desenhos, %d triângulos" % [v, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		_contar(loja)
	get_tree().quit()


func _contar(loja: Loja) -> void:
	var cam := get_viewport().get_camera_3d()
	var planos: Array[Plane] = []
	for p: Plane in cam.get_frustum():
		planos.append(p)
	var vistos := {}
	for id in RenderingServer.instances_cull_convex(planos, get_viewport().find_world_3d().scenario):
		vistos[id] = true
	var por := {}
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not vistos.has(g.get_instance_id()) or not g.is_visible_in_tree() or not (g.layers & cam.cull_mask):
			continue
		var d := cam.global_position.distance_to(g.global_transform * g.get_aabb().get_center())
		if g.visibility_range_end > 0.0 and d > g.visibility_range_end or d < g.visibility_range_begin:
			continue
		var malha: Mesh = null
		var n := 1
		if g is MeshInstance3D:
			malha = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh != null:
			malha = g.multimesh.mesh
			n = g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count
		var tris := 0
		var sup := 1
		if malha is ArrayMesh:
			sup = malha.get_surface_count()
			for s in sup:
				var ind: int = malha.surface_get_array_index_len(s)
				tris += (ind if ind > 0 else malha.surface_get_array_len(s)) / 3 * n
		elif malha is PrimitiveMesh:
			tris = (malha.get_mesh_arrays()[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 * n
		var dono: Node = g
		var nome := ""
		while dono != null and dono != loja:
			if dono.get_parent() == loja:
				nome = str(dono.name) + ("/" + (dono.get_script() as Script).get_global_name() if dono.get_script() != null else "")
			dono = dono.get_parent()
		if nome.begins_with("Cidade"):
			nome = "Cidade:" + str(g.name).rstrip("0123456789-_")
		elif "/ObjetoLoja" in nome:
			nome = "peca:" + nome.split("/")[0].rstrip("0123456789@")
		var a: Array = por.get_or_add(nome, [0, 0, 0, 0])
		a[0] += tris
		a[1] += sup
		a[2] += 1
		a[3] = maxi(a[3], tris)
	var ks := por.keys()
	ks.sort_custom(func(x, y): return por[x][0] > por[y][0])
	for k in ks.slice(0, 22):
		print("   %-44s %7d tri (sem LOD)  %4d desenhos  %3d nós  maior %d" % [k, por[k][0], por[k][1], por[k][2], por[k][3]])
