extends Node
## Tela de cores do modo obra. xvfb-run -a -s "-screen 0 1600x720x24" godot --rendering-method gl_compatibility res://tests/prints_cores.tscn -- <pasta>

func _ready() -> void:
	var pasta := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://save_cores_%d.json" % OS.get_process_id()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.8).timeout
	loja.abrir_obra()
	var m := loja.modo_obra
	for caso in [["mesa", {"tampo": "pedra/marmore_verde", "pes": "metal/latao"}], ["balcao", {"pintura": "tinta/marinho", "tampo": "madeira/pinho"}],
			["chapa", {"pintura": "tinta/salvia", "puxador": "metal/cobre"}]]:
		var o: ObjetoLoja = loja.pecas.filter(func(x): return x.id_peca == caso[0])[0]
		m._selecionar(o, false)
		if caso[0] == "mesa":
			await get_tree().create_timer(0.3).timeout
			get_viewport().get_texture().get_image().save_png(pasta.path_join("acoes.png"))
		m.abrir_cores()
		var p := m._painel.find_children("*", "PainelAcabamento", true, false)[-1] as PainelAcabamento
		for c in caso[1]:
			p.mostrar(c)
			p.escolher(caso[1][c])
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png(pasta.path_join(str(caso[0]) + ".png"))
		m._soltar_selecao(false)
	get_tree().quit()
