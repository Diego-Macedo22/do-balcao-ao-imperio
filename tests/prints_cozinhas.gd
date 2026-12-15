extends Node
## Prints das cozinhas: tela de escolha no novo jogo, aba Cozinhas do computador e as estações com os pratos.
## godot --rendering-method gl_compatibility res://tests/prints_cozinhas.tscn -- <pasta_saida>

var _saida := "user://prints"


func _ready() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		_saida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	Jogo.caminho_save = "user://save_prints_cozinhas.json"
	Jogo.controles_toque = 0
	# 1) escolha da cozinha no novo jogo
	var main: Node = load("res://src/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.4).timeout
	var caixa := main.find_child("Titulo", true, false).get_parent() as VBoxContainer
	main._escolher_cozinha(caixa, "mina")
	await get_tree().create_timer(0.6).timeout
	await _salvar("cozinhas_0_escolha")
	main.queue_free()
	await get_tree().process_frame
	# 2) loja com as duas cozinhas e as estações lado a lado
	Jogo.novo_jogo("mina", "brasileira")
	Jogo.encomendas = []
	Jogo.dinheiro = 2000.0
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.3).timeout
	Jogo.liberar_cozinha("italiana")
	loja.abrir_computador("cozinhas")
	await get_tree().create_timer(0.5).timeout
	await _salvar("cozinhas_1_computador")
	loja.fechar_tela()
	var ids := ["balcao_panelas", "forno_pizza", "fogao_massas"]
	for i in ids.size():
		loja.colocar_peca({"id": ids[i], "pos": [-1.6 + i * 1.6, 0, 0.9]})
	for i in 3:
		loja.colocar_peca({"id": ["estufa_salgados", "vitrine_doces", "freezer_sorvete"][i], "pos": [-1.6 + i * 1.6, 0, 2.9]})
	var j := loja.jogador
	j.bloqueado = true
	await get_tree().create_timer(0.3).timeout
	for p in loja.pecas:
		if p is Node3D and not (str(p.get("id_peca")) in ids or str(p.get("id_peca")) in ["estufa_salgados", "vitrine_doces", "freezer_sorvete"]) \
				and absf((p as Node3D).global_position.x) < 3.5 and (p as Node3D).global_position.z > 0.0 and (p as Node3D).global_position.z < 5.5:
			(p as Node3D).visible = false  # mesas do salão na frente da câmera
	await _foto(j, "cozinhas_2_estacoes", Vector3(0.0, 0.05, 5.6), 0.0, -0.3)
	await _foto(j, "cozinhas_3_panelas", Vector3(-1.6, 0.05, 1.95), 0.0, -0.8)
	await _foto(j, "cozinhas_4_forno", Vector3(0.0, 0.05, 1.95), 0.0, -0.8)
	await _foto(j, "cozinhas_5_massas", Vector3(1.6, 0.05, 1.95), 0.0, -0.8)
	await _foto(j, "cozinhas_6_doces", Vector3(0.0, 0.05, 3.95), 0.0, -0.8)
	get_tree().quit()


func _foto(j: Jogador, nome: String, pos: Vector3, giro: float, olhar: float) -> void:
	j.global_position = pos
	j.rotation.y = giro
	j.camera.rotation.x = olhar
	j.camera.current = true
	await get_tree().create_timer(0.3).timeout
	await _salvar(nome)


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_saida.path_join(nome + ".png"))
