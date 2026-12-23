extends "res://tests/video_sandbox.gd"
## Vídeo das duas câmeras: primeira pessoa, sobe pra de cima, anda, usa a chapa, atende e volta.
## godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 24 res://tests/video_vista.tscn


func _ready() -> void:
	Jogo.caminho_save = "user://save_video_vista.json"
	Jogo.controles_toque = 0
	Jogo.vista = "primeira"
	_nova_loja()
	Jogo.tutorial_feito = true
	if loja.tutorial != null:
		loja.tutorial.pular_tutorial()
	var j := loja.jogador
	var ch := loja.chapa.global_position
	loja.abrir_loja()
	for i in 2:
		loja._novo_cliente()
	Engine.time_scale = 8.0
	await _esperar(8.0)
	Engine.time_scale = 1.0
	loja.ui.visible = true
	j.global_position = Vector3(ch.x + 1.2, 0.05, ch.z + 1.3)
	j.rotation.y = 0.55
	j.olhar(Vector2(0, 80), 0.0055)
	await _esperar(1.2)
	loja.trocar_vista()
	await _esperar(1.0)
	await _andar(Vector3(ch.x, 0, ch.z + 0.95))
	await _andar(Vector3(ch.x, 0, ch.z + 0.85))
	await _esperar(0.3)
	j.interagir()
	await _esperar(0.5)
	j.interagir()
	await _esperar(0.7)
	loja.vista.distancia = 16.0
	await _esperar(1.0)
	loja.vista.distancia = 12.0
	await _andar(Vector3(ch.x + 1.6, 0, ch.z + 1.1))
	await _esperar(0.4)
	loja.trocar_vista()
	await _esperar(1.0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _andar(ate: Vector3) -> void:
	var j := loja.jogador
	for i in 90:
		var d := Vector2(ate.x - j.global_position.x, ate.z - j.global_position.z)
		if d.length() < 0.08:
			break
		j.mover_toque = d.normalized() * minf(1.0, d.length() * 3.0)
		await get_tree().physics_frame
	j.mover_toque = Vector2.ZERO
