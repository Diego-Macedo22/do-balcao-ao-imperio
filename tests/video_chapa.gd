extends "res://tests/video_sandbox.gd"
## Vídeo da cozinha nova: entra pela porta vai-e-vem, põe carne na chapa, espera o lado,
## vira (pulinho com duas voltinhas), tira no ponto, leva pra bancada. E uma que queima vai pro lixo.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = true
	var j := loja.jogador
	var ch := loja.chapa
	_mostrar_titulo("Cozinha fechada: porta vai-e-vem")
	_pos(j, Vector3(3.5, 0.05, 0.4), 0.0, -0.05)
	await _esperar(0.6)
	await _ir(j, Vector3(3.5, 0.05, -3.0), 0.0, -0.1, 2.4)
	await _ir(j, Vector3(-3.75, 0.05, -3.25), 0.1, -0.85, 2.6)
	_mostrar_titulo("Põe as carnes na chapa")
	ch.interagir(j)
	await _esperar(0.5)
	ch.interagir(j)
	await _esperar(0.6)
	# acelera a espera do primeiro lado (15 s)
	_mostrar_titulo("15 segundos de um lado... (acelerado)")
	Engine.time_scale = 6.0
	await _esperar(ch.tempo_lado() - 1.1 + 0.2)
	Engine.time_scale = 1.0
	_mostrar_titulo("Virar! Pulinho com duas voltinhas")
	await _esperar(0.6)
	ch.interagir(j)
	await _esperar(0.5)
	Engine.time_scale = 0.35  # câmera lenta na virada
	await _esperar(Chapa.TEMPO_VIRADA)
	Engine.time_scale = 1.0
	await _esperar(0.5)
	ch.interagir(j)  # vira a segunda
	await _esperar(1.0)
	_mostrar_titulo("Mais 15 do outro lado... (acelerado)")
	Engine.time_scale = 6.0
	await _esperar(ch.tempo_lado())
	Engine.time_scale = 1.0
	_mostrar_titulo("No ponto: tira e leva pra bancada")
	await _esperar(0.8)
	ch.interagir(j)
	await _esperar(0.4)
	await _ir(j, Vector3(-1.45, 0.05, -3.4), 0.0, -0.6, 1.2)
	loja.bancada.interagir(j)
	await _esperar(1.0)
	await _ir(j, Vector3(-3.75, 0.05, -3.25), 0.1, -0.85, 1.2)
	_mostrar_titulo("Esqueceu a outra... (acelerado)")
	Engine.time_scale = 6.0
	await _esperar(ch.margem() + 0.5)
	Engine.time_scale = 1.0
	_mostrar_titulo("Queimou! Vai pro lixo")
	await _esperar(1.4)
	ch.interagir(j)
	await _esperar(0.4)
	await _ir(j, Vector3(-0.45, 0.05, -3.5), 0.0, -0.75, 1.4)
	loja.lixeira.interagir(j)
	await _esperar(1.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
