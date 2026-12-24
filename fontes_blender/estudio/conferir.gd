extends Node
## Confere no jogo de verdade os equipamentos do estúdio em uso (carne na chapa, cesto no óleo, tampa e gaveta abertas).
## xvfb-run -a godot --rendering-method gl_compatibility res://fontes_blender/estudio/conferir.tscn -- <pasta>

var _saida := ""
var loja: Loja
var cam: Camera3D


func _ready() -> void:
	_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_conferir.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.6).timeout
	loja.ui.visible = false
	cam = Camera3D.new()
	cam.fov = 60
	loja.add_child(cam)
	cam.current = true
	# chapa em uso
	var ch := loja.chapa
	for i in 4:
		ch.colocar_carne()
	var lado := ch.tempo_lado()
	ch.carnes[1]["lados"] = [lado + 1.0, 0.0]
	ch.carnes[2]["lados"] = [lado + 2.0, lado + 1.0]
	ch.carnes[2]["baixo"] = 1
	await _foto("chapa_uso", ch, Vector3(0.35, 1.45, 1.15), Vector3(0, 0.8, 0))
	# fritadeira: erguido, no óleo
	var fr := loja.fritadeira
	await _foto("fritadeira_livre", fr, Vector3(-0.5, 1.6, 0.95), Vector3(0, 0.85, 0))
	fr.por_batata()
	await get_tree().create_timer(1.4).timeout
	await _foto("fritadeira_oleo", fr, Vector3(-0.35, 1.6, 0.85), Vector3(0, 0.85, 0))
	# lixeira de tampa aberta
	var lx := loja.lixeira
	lx._tampa.rotation.x = -1.3
	await _foto("lixeira_aberta", lx, Vector3(0.35, 1.5, 0.95), Vector3(0, 0.5, 0))
	# balcão dos dois lados
	await _foto("balcao_cliente", loja.balcao, Vector3(1.0, 1.5, 3.0), Vector3(2.4, 0.4, 0))
	await _foto("balcao_nosso", loja.balcao, Vector3(1.2, 1.55, -1.5), Vector3(3.4, 0.35, 0))
	await _foto("salao", loja.balcao, Vector3(6.6, 1.7, 5.4), Vector3(2.0, 0.6, 0))
	await _foto("caixa", loja.caixa, Vector3(-0.5, 0.95, -0.95), Vector3(0, 0.35, 0))
	loja.caixa.visual.visible = false
	loja.caixa._aberta.visible = true
	await _foto("caixa_aberta", loja.caixa, Vector3(-0.5, 0.95, -1.05), Vector3(0, 0.3, 0))
	# os do catálogo que não vêm na loja do começo
	for d in [["fogao", Vector3(1.6, 0, 3.4)], ["chapa_grande", Vector3(-1.4, 0, 3.4)]]:
		var o := loja.colocar_peca({"id": d[0], "pos": [d[1].x, 0, d[1].z], "giro": 0})
		if o is Chapa:
			o.carnes.clear()
			Jogo.estoque_estacao["carne"] = 20
			for i in 6:
				o.colocar_carne()
		await _foto(d[0], o, Vector3(0.6, 1.6, 1.4), Vector3(0, 0.75, 0))
	get_tree().quit()


func _foto(nome: String, alvo: Node3D, de: Vector3, para: Vector3) -> void:
	cam.global_position = alvo.to_global(de)
	cam.look_at(alvo.to_global(para))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
