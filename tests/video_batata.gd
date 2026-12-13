extends "res://tests/video_sandbox.gd"
## Vídeo: batata inteira na tábua, faquinha corta em palitos, palitos levados pro cesto.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = true
	var j := loja.jogador
	var fr := loja.fritadeira
	var b := loja.bancada
	Jogo.estoque_estacao["batata"] = 5
	Jogo.estoque_estacao["pao"] = 5
	Jogo.estoque_estacao["queijo"] = 5
	_pos(j, b.global_position + Vector3(0, 0.05, 1.0), 0.0, -0.6)
	_camera()
	var pb := b.global_position
	_cam.global_position = pb + Vector3(0.0, 1.45, 0.75)
	_cam.look_at(pb + Vector3(-0.1, 0.85, 0.0))
	await _esperar(0.5)
	_mostrar_titulo("Batata inteira na tábua")
	b.escolher("batata")
	await _esperar(1.3)
	_mostrar_titulo("Faquinha: corta em palitos")
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 1.2)
	_mostrar_titulo("Mão vazia: pega os palitos")
	await _esperar(0.01)
	b.adicionar("pao")
	b.adicionar("queijo")
	b.por_fritas("ponto")
	await _esperar(1.0)
	b.interagir(j)
	_cam.current = false
	j.camera.current = true
	_pos(j, b.global_position + Vector3(0, 0.05, 1.0), 0.0, -0.3)
	await _esperar(1.5)
	_pos(j, fr.global_position + Vector3(0, 0.05, 1.0), 0.0, -0.6)
	await _esperar(0.3)
	_mostrar_titulo("Palitos no cesto")
	j.camera.current = false
	_cam.current = true
	var pf := fr.global_position
	_cam.global_position = pf + Vector3(0.55, 1.75, 1.05)
	_cam.look_at(pf + Vector3(0.0, 0.85, 0.0))
	fr.interagir(j)
	await _esperar(2.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
