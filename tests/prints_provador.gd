extends Node
## Fotos da tela do provador jogada com o mouse: -- <pasta> <pedido> <montar_cosplay|montar_look> [colecoes|album]

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://prints_prov_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://prints_prov_lab_%d.json" % OS.get_process_id()
	var tipo := PedidoEstilo.tipo(a[2])
	Laboratorio.comecar("geek" if tipo == "cosplay" else "roupas")
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	var robo := RoboOficina.new()
	add_child(robo)
	await robo.q(6)
	if not a.has("basico"):
		for c in Estilo.colecoes(tipo):
			Estilo.estado()["colecoes"][c] = 1
	Estilo.estado()["feitos"][tipo] = 9
	var b := l.bancada_servico()
	var t := Servicos.criar(a[2])
	t["estilo"] = PedidoEstilo.avulso(a[2], 11, a[1])
	robo.tela = b.abrir(null, t)
	await robo.q(3)
	var p: PalcoEstilo = robo.tela.estilo
	var r := RoboEstilo.new(robo, p)
	p.perguntar()
	await _fotos(p)
	await _foto(a, 1)
	p.look = Estilo.montar(p.pedido, tipo)
	p._vestiu()
	p.mostrar("costas" if a.has("costas") else "cabeca")
	p.espelho()
	await _fotos(p)
	await _foto(a, 2)
	p.abrir_colecoes()
	await robo.q(4)
	await _foto(a, 3)
	p.terminar(Estilo.avaliar(p.look, p.pedido))
	await robo.espera(2.6)
	await _foto(a, 4)
	while is_instance_valid(robo.tela) and not robo.tela.painel_visivel():
		await robo.q()
	await robo.q(4)
	await _foto(a, 5)
	robo.tela._album(tipo, 0)
	await robo.q(4)
	await _foto(a, 6)
	robo.tela._lista()
	await robo.q(4)
	await _foto(a, 7)
	get_tree().quit()


func _foto(a: PackedStringArray, n: int) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], n])
	RenderingServer.render_loop_enabled = false  # só desenha o que vira foto (precisa do --fixed-fps)


func _fotos(p: PalcoEstilo) -> void:
	RenderingServer.render_loop_enabled = true
	p._vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for k in 120:
		await get_tree().process_frame
		if p._fotografo._fila.is_empty() and not p._fotografo._tirando:
			break
	p._vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
