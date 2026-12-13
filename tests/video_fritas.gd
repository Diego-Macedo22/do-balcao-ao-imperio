extends "res://tests/video_sandbox.gd"
## Vídeo do passo 3: batata palito no cesto, fritando no óleo, no ponto, porção na bancada junto do lanche.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = true
	var j := loja.jogador
	var fr := loja.fritadeira
	var b := loja.bancada
	_pos(j, fr.global_position + Vector3(0, 0.05, 1.0), 0.0, -0.6)
	_camera()
	var pf := fr.global_position
	_cam.global_position = pf + Vector3(0.55, 1.75, 1.05)
	_cam.look_at(pf + Vector3(0.0, 0.85, 0.0))
	await _esperar(0.5)
	_mostrar_titulo("Batata palito no cesto")
	fr.interagir(j)
	await _esperar(1.5)
	_mostrar_titulo("Fritando... (acelerado)")
	Engine.time_scale = 6.0
	await _esperar(fr.tempo_fritar() - 1.5)
	Engine.time_scale = 1.0
	_mostrar_titulo("Prontas! Luz verde: tira do óleo")
	await _esperar(1.5)
	fr.interagir(j)
	await _esperar(1.0)
	# monta um lanche rapidinho e põe as fritas do lado
	for ing in ["pao", "queijo"]:
		Jogo.estoque_estacao[ing] = 5
	b.adicionar("pao")
	b.adicionar_carne("ponto")
	b.adicionar("queijo")
	_pos(j, b.global_position + Vector3(0, 0.05, 1.0), 0.0, -0.6)
	var pb := b.global_position
	_cam.global_position = pb + Vector3(0.1, 1.6, 0.85)
	_cam.look_at(pb + Vector3(-0.05, 0.85, 0.0))
	_mostrar_titulo("Fritas na bancada, do lado do lanche")
	await _esperar(0.6)
	b.interagir(j)
	await _esperar(1.6)
	_mostrar_titulo("Embrulha: lanche + fritas")
	j.segurar(b.embrulhar())
	_cam.current = false
	j.camera.current = true
	_pos(j, b.global_position + Vector3(0, 0.05, 1.0), 0.0, -0.25)
	await _esperar(1.8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
