extends Node
## Mede draw calls e triângulos numa loja cheia (7 clientes, decoração, reforma), nos 3 perfis de gráficos.
## xvfb-run godot --rendering-method gl_compatibility res://tests/medir_desempenho.tscn
## Com `-- cheia` a cozinha leva também as seis estações das Cozinhas do Mundo (o pior caso).
## Com `-- esportes <porte>` mede a loja de artigos esportivos com 7 fregueses e 8 funcionários; `celular` = só o perfil Desempenho.
## Com `-- quiosque` mede o quiosque de Maravela com a praia em volta, 7 fregueses e a equipe.
## (FPS no xvfb não vale; o que importa aqui são draw calls e triângulos, iguais no celular.)

const DECOR := ["planta_vaso", "planta_grande", "luminaria_chao", "quadro_hamburguer", "quadro_fritas",
	"tapete", "estante", "planta_mesa", "bougainvillea", "poltrona_couro", "estante_nichos", "vaso_branco"]


func _ready() -> void:
	Jogo.caminho_save = "user://save_medir.json"
	Jogo.controles_toque = 0
	Dados.config["tutorial"] = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var args := OS.get_cmdline_user_args()
	var esportes := "esportes" in args
	var quiosque := "quiosque" in args
	if quiosque:
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
		for c: String in ["cozinheiro", "bartender", "garcom", "auxiliar"]:
			Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
	var t0 := Time.get_ticks_msec()
	if esportes:
		Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		var lote: String = Imperio.terrenos().keys()[0]
		Imperio.meus_terrenos()[lote] = {"dia": 1, "preco": 1000.0, "obra": {"porte": args[args.find("esportes") + 1], "comecou": 1, "pronto": 1}}
		Imperio.inaugurar(lote)
		Jogo.mercadoria["verba_inicial"] = 9000.0
		Imperio.trocar(lote)
		for c in ["vendedor", "vendedor", "especialista", "caixa", "repositor", "estoquista", "supervisor", "gerente"]:
			Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
	var loja: Loja = Negocio.nova_loja()
	add_child(loja)
	await get_tree().create_timer(0.4).timeout
	print("MEDIDA loja montada em %d ms" % (Time.get_ticks_msec() - t0))
	var x := -4.5
	for id in DECOR if not esportes and not quiosque else []:
		if not Dados.peca(id).is_empty():
			loja.colocar_peca({"id": id, "pos": [x, 0, 6.2]})
			x += 0.8
	if "cheia" in OS.get_cmdline_user_args():
		ModoTeste.equipar(loja)
	if not esportes and not quiosque:
		loja.reformar("pintura", "menta")
		loja.reformar("piso", "terracota")
	loja.porta.interagir(loja.jogador)
	for i in 7:
		loja._novo_cliente()
	Engine.time_scale = 4.0
	await get_tree().create_timer(6.0).timeout
	Engine.time_scale = 1.0
	var j := loja.jogador
	var vistas := {"balcao": [Vector3(-1.5, 0.05, -1.0), PI], "salao": [Vector3(4.5, 0.05, 6.0), deg_to_rad(35.0)],
		"cozinha": [Vector3(-1.5, 0.05, -1.5), 0.0]}
	if esportes:
		var l := loja.retangulo_lote()
		var c := l.get_center()
		vistas = {"balcao": [loja.jogador.global_position, loja.jogador.rotation.y], "entrada": [Vector3(c.x, 0.05, l.end.y - 1.2), 0.0],
			"canto": [Vector3(l.position.x + 1.2, 0.05, l.end.y - 1.2), deg_to_rad(-40.0)], "calcada": [Vector3(c.x, 0.05, l.end.y + 4.0), 0.0]}
	if quiosque:
		vistas = {"balcao": [Vector3(0.4, 0.05, -1.8), PI], "praia": [Vector3(0, 0.3, 3.0), PI], "da_areia": [Vector3(3.0, 0.3, 13.0), 0.2], "orla": [Vector3(-14.0, 0.5, -12.0), deg_to_rad(215.0)]}
	for perfil in ["desempenho"] if "celular" in args else ["ultra", "normal", "desempenho"]:
		Graficos.definir(perfil, false)
		for v in vistas:
			j.global_position = vistas[v][0]
			j.rotation.y = vistas[v][1]
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var tri := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var obj := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
			var video := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
			print("MEDIDA video=%d MB memoria=%d MB" % [video, OS.get_static_memory_usage() / 1048576])
			print("MEDIDA perfil=%s vista=%s draw_calls=%d triangulos=%d objetos=%d" % [perfil, v, dc, tri, obj])
	# quem mais gasta: malhas visíveis por dono (peça, cliente, jogador...)
	var por: Dictionary = {}
	for mi in loja.find_children("*", "GeometryInstance3D", true, false):
		if not (mi as GeometryInstance3D).is_visible_in_tree():
			continue
		var dono: Node = mi
		while dono.get_parent() != loja and dono.get_parent() != null:
			dono = dono.get_parent()
		var chave := str(dono.get("id_peca")) if dono.get("id_peca") != null and str(dono.get("id_peca")) != "" else dono.get_class() + ":" + str(dono.name).rstrip("0123456789")
		var n := 1
		if mi is MultiMeshInstance3D:
			n = 1
		por[chave] = int(por.get(chave, 0)) + n
	var lista := por.keys()
	lista.sort_custom(func(a, b): return por[a] > por[b])
	for k in lista.slice(0, 25):
		print("MEDIDA malhas %s = %d" % [k, por[k]])
	print("MEDIDA memoria_textura_MB=%.1f" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0))
	get_tree().quit()
