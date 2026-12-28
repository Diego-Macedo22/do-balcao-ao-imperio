extends "res://tests/caso.gd"
## Fotos da evolução da loja: HUD com a barra, "+N XP", cartão de nível, as quatro abas, balanço, computador, rede e fachada.
## Com SO=4 (o começo do nome), só salva as fotos que começam assim.
## Uso: xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --rendering-method gl_compatibility --resolution 1280x720 res://tests/prints_evolucao.tscn -- [toque] [en|es] [pasta]

var pasta := "user://prints_evolucao"


func provas() -> Array:
	return [_tudo]


func _ready() -> void:
	var idioma := "pt"
	var toque := false
	var args := OS.get_cmdline_user_args()
	for a in args:
		match a:
			"toque": toque = true
			"en", "es": idioma = a
			_: pasta = a
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://prints_evolucao_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://prints_evolucao_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma(idioma, false)
	RenderingServer.render_loop_enabled = false
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.controles_toque = 1 if toque else 0
	await _tudo()
	for c in [Jogo.caminho_save, Dados.arquivo_opcoes]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	get_tree().quit()


func foto(nome: String) -> void:
	await esperar(0.4)
	if not nome.begins_with(OS.get_environment("SO")):
		return
	RenderingServer.render_loop_enabled = true  # só desenha na hora da foto (rode com --fixed-fps 60; tire se o jogo ganhar partículas de GPU)
	for k in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func _tudo() -> void:
	var toque := Jogo.controles_toque
	var loja := await nova_loja("lanchonete", 9)
	Jogo.controles_toque = toque
	loja.hud.mostrar_controles(true)
	Jogo.dia = 38
	Progressao.conferir_obra()
	var p := Progressao.estado()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for d in range(25, 38):  # duas semanas de dias de mentira, só pro gráfico
		var cat := {}
		for k in Dados.evolucao["categorias"]:
			cat[k] = rng.randi_range(20, 160) * (3 if k == "atendimento" else 1)
			p["total"][k] = int(p["total"].get(k, 0)) + cat[k]
		p["dias"].append({"dia": d, "cat": cat})
	p["contas"].merge({"atendidos": 260, "metas": 11, "dias_bons": 14, "limpezas": 180}, true)
	for k in 12:
		p["variedade"]["r%d" % k] = 3
	Jogo.xp = 14900
	Jogo.reputacao = 4.2
	loja.abrir_loja()
	for x in ["prato", "sujeira", "louca", "missao", "pedido_fornecedor", "comprar_caixa", "anotar_pedido"]:
		Progressao.ganhar(x, 4, "", 14.0)
	await esperar(4.5)
	Progressao.ganhar("prato", 1, "", 14.0)
	await foto("1_ganho")
	Jogo.xp = Jogo.xp_do_nivel(10) + 300
	await foto("2_esperando_metas")
	p["contas"]["metas"] = 15
	Jogo.equipamentos.append_array(["chapa_rapida", "faca_aco", "cubas_m", "taco", "jarrinha", "pa_lixo"])
	Jogo.layout = Dados.layout_inicial("lanchonete").duplicate(true)
	Jogo.layout["ampliacao"] = 1
	Progressao.contar("atendidos")
	print("nivel ", Jogo.nivel, " ", Progressao.metas(10))
	await foto("3_vinheta")
	await ate(func(): return is_instance_valid(loja.hud.cartao_nivel), 8.0)
	print("cartao ", is_instance_valid(loja.hud.cartao_nivel))
	await foto("4_cartao")
	Jogo.dinheiro = 3000.0
	for k in AppEvolucao.PARTES:
		TelaEvolucao.abrir(loja, k)
		await foto("5_" + k)
		loja.fechar_tela()
	Progressao.escolher(5, "boca_a_boca")
	TelaEvolucao.abrir(loja, "escolhas")
	await foto("5b_escolhas_feita")
	loja.fechar_tela()
	loja.abrir_pausa()
	await foto("6_pausa")
	loja.fechar_tela()
	for aba in ["caminho", "rede", "projetos"]:
		var t := TelaComputador.new()
		t.loja = loja
		t.aba_inicial = aba
		loja.abrir_tela(t)
		await foto("7_" + aba)
		loja.fechar_tela()
	Jogo.registro["atendidos"] = 18
	Jogo.registro["notas"] = [4.0, 5.0]
	loja._terminar_dia()
	await foto("8_balanco")
	loja.fechar_tela()
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0.6, 2.8, loja.retangulo_lote().end.y + 7.5)
	cam.look_at(Vector3(0.6, 2.6, loja.retangulo_lote().end.y))
	cam.make_current()
	loja.hud.visible = false
	for n in [3, 10, 25]:
		Jogo.nivel = n
		loja.refazer_fachada()
		await foto("9_fachada_%02d" % n)
