extends "res://tests/video_sandbox.gd"
## Vídeo do passo 2: espátula virando a carne na chapa e faquinha cortando pão e tomate na bancada.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = true
	var j := loja.jogador
	var ch := loja.chapa
	var b := loja.bancada
	_pos(j, Vector3(-3.95, 0.05, -3.5), 0.0, -0.6)
	_camera()
	var pc := ch.global_position
	_cam.global_position = pc + Vector3(0.25, 1.75, 0.95)
	_cam.look_at(pc + Vector3(0.0, 0.85, -0.05))
	await _esperar(0.4)
	_mostrar_titulo("Carne na chapa")
	ch.interagir(j)
	await _esperar(0.4)
	Engine.time_scale = 8.0
	await _esperar(ch.tempo_lado() + 0.2)
	Engine.time_scale = 1.0
	_mostrar_titulo("Espátula por baixo e... vira! (câmera lenta)")
	await _esperar(0.5)
	Engine.time_scale = 0.3
	ch.interagir(j)
	await _esperar(Chapa.ESPATULA_ENTRA + Chapa.TEMPO_VIRADA + 0.1)
	Engine.time_scale = 1.0
	await _esperar(0.6)
	for ing in ["pao", "tomate", "queijo"]:
		Jogo.estoque_estacao[ing] = 5
	_pos(j, Vector3(-1.5, 0.05, -3.5), 0.0, -0.6)
	var pb := b.global_position
	_cam.global_position = pb + Vector3(-0.15, 1.65, 0.85)
	_cam.look_at(pb + Vector3(-0.15, 0.85, 0.0))
	_mostrar_titulo("Pão inteiro na tábua")
	b.escolher("pao")
	await _esperar(0.9)
	_mostrar_titulo("Faquinha corta: base na pilha, topo de lado")
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.8)
	b.escolher("queijo")
	await _esperar(0.5)
	_mostrar_titulo("Tomate: picado em fatia")
	b.escolher("tomate")
	await _esperar(0.7)
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.8)
	_mostrar_titulo("Embrulha: o topo fecha o lanche")
	j.segurar(b.embrulhar())
	await _esperar(1.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
