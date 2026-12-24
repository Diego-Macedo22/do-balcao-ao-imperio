extends "res://tests/testes.gd"
## Fotos das Cozinhas do Mundo: joga cada prato (JogaMundo) e fotografa todo minijogo no meio e o prato na mão.
## xvfb-run -a godot --rendering-driver opengl3 res://tests/prints_mundo.tscn -- <pasta> <receita|estação> ...
## "estacao" fotografa a estação de frente; "teclado" joga nas teclas.

var _saida := ""


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	_saida = args.pop_front()
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_mundo_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.5)
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	var ids: Array = []
	for a in args:
		if a.begins_with("estacao_"):
			ids += Dados.mundo["receitas"].keys().filter(func(i): return Dados.mundo["receitas"][i]["estacao"] == a)
		elif Dados.mundo["receitas"].has(a):
			ids.append(a)
	if "estacao" in args:
		for id in loja.estacoes:
			var e: EstacaoChef = loja.estacoes[id]
			loja.jogador.global_position = e.to_global(Vector3(0, 0, 1.5))
			loja.jogador.global_position.y = 0.05
			loja.jogador.rotation.y = e.global_rotation.y
			await _esperar(0.5)
			await _foto("0_" + id)
	for id in ids:
		var est: EstacaoChef = loja.estacoes[PratosChef.estacao_da_receita(id)]
		loja.jogador.global_position = est.to_global(Vector3(0, 0, 1.1))
		loja.jogador.global_position.y = 0.05
		loja.jogador.rotation.y = est.global_rotation.y
		loja.abrir_chef(est)
		await _esperar(0.5)
		var tela := loja._tela_aberta as TelaChef
		tela._escolher(id)
		var k := 0
		for passo in est.preparo["passos"].duplicate():
			await _esperar(0.7)
			k += 1
			_no_meio(tela.palco.mini, "%s_%d_%s" % [id, k, passo])
			await JogaMundo.new().iniciar(self, tela).passo("teclado" in args)
		await _esperar(0.6)
		await _foto("%s_8_pronto" % id)
		tela._on_servir()
		await _esperar(0.7)
		await _foto("%s_9_mao" % id)
		loja.jogador.soltar_item()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _no_meio(m: MiniJogo, nome: String) -> void:
	while is_instance_valid(m) and not m.terminou and m.progresso() < 0.45:
		await get_tree().process_frame
	await _foto(nome)
	while is_instance_valid(m) and not m.terminou:
		await get_tree().process_frame
	await _esperar(0.45)
	if is_instance_valid(m):
		await _foto(nome + "_z")


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_saida.path_join(nome + ".jpg"), 0.9)
