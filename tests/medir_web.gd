extends Node
## A mesma medida dentro do navegador (exporte com `tests` incluído e abra com esta cena como argumento): carga por etapa e
## tempo de quadro. Tudo sai no console com o prefixo MEDIDA. Argumentos: quiosque | lanchonete, e os perfis a medir.


func _ready() -> void:
	print("MEDIDA motor pronto em %d ms" % Time.get_ticks_msec())
	await get_tree().process_frame
	Jogo.caminho_save = "user://save_web.json"
	Jogo.controles_toque = 1
	Dados.config["tutorial"] = false
	var args := OS.get_cmdline_user_args()
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	if "quiosque" in args:
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
		for c: String in ["cozinheiro", "bartender", "garcom", "auxiliar"]:
			Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
	var t0 := Time.get_ticks_msec()
	var tela := Carregamento.abrir(get_tree(), Jogo.ramo, "Medida")
	var loja := await tela.carregar_loja(self)
	var t1 := Time.get_ticks_msec()
	var te := tela.tempos
	print("MEDIDA carga total %d ms: ler %d, montar %d, aquecer %d" % [t1 - t0, te["montar"] - te["ler"], te["aquecer"] - te["montar"], t1 - te["aquecer"]])
	for l in tela.lentos:
		print("MEDIDA pedaço lento %s" % [l])
	print("MEDIDA quadros do aquecimento %s" % [tela.aquecidos])
	tela.fechar()
	loja.porta.interagir(loja.jogador)
	for i in 7:
		loja._novo_cliente()
	await get_tree().create_timer(4.0).timeout
	var vistas := {"balcao": [Vector3(-1.5, 0.05, -1.0), PI], "salao": [Vector3(4.5, 0.05, 6.0), deg_to_rad(35.0)]}
	if "quiosque" in args:
		vistas = {"balcao": [Vector3(0.4, 0.05, -1.8), PI], "da_areia": [Vector3(3.0, 0.3, 13.0), 0.2]}
	for perfil: String in Graficos.QUALIDADES.filter(func(q): return q in args):
		Graficos.definir(perfil, false)
		Graficos.detalhe.ligado = false
		for v in vistas:
			loja.jogador.global_position = vistas[v][0]
			loja.jogador.rotation.y = vistas[v][1]
			for k in 4:
				await get_tree().process_frame
			print("MEDIDA PERFIL LIGA")
			await get_tree().create_timer(0.5).timeout
			var a := Time.get_ticks_usec()
			var proc := 0.0
			var pior := 0
			var q := a
			var n := 0
			while n < 40 and Time.get_ticks_usec() - a < 6000000:
				await get_tree().process_frame
				n += 1
				proc += Performance.get_monitor(Performance.TIME_PROCESS)
				var b := Time.get_ticks_usec()
				pior = maxi(pior, b - q)
				q = b
			print("MEDIDA PERFIL DESLIGA n=%d" % n)
			await get_tree().create_timer(0.5).timeout
			print("MEDIDA %s %s: quadro %.1f ms (pior %.0f), scripts+motor %.1f ms, fisica %.1f ms, desenhos %d, triângulos %d" % [perfil, v, (q - a) / 1000.0 / n, pior / 1000.0, proc / n * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("MEDIDA fim, memória estática %d MB" % (OS.get_static_memory_usage() / 1048576))
	get_tree().quit()
