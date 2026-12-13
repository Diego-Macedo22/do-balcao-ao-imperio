extends "res://tests/video_sandbox.gd"
## Vídeo curto do caminhão novo da Marin: fumacinha no escapamento, carroceria balançando
## e a caixa voando pela porta de trás.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = false
	Jogo.dinheiro = 600.0
	loja.entregas.encomendar("mesa")
	loja.entregas.encomendar("geladeira")
	for e in loja.entregas.a_caminho:
		e["t"] = 0.2
	_mostrar_titulo("Caminhão novo: fumacinha e balancinho")
	_camera()
	_cam.fov = 60
	var t := 0.0
	var largou := false
	while t < 9.5:
		var alvo := Vector3(-2.0, 1.0, 15.2)
		if not loja.entregas.caminhoes.is_empty():
			alvo = loja.entregas.caminhoes[0]["no"].position + Vector3(-0.6, 1.0, 0)
		if not loja.entregas.caixas.is_empty():
			largou = true
		if largou and loja.entregas.caminhoes.is_empty() or (largou and alvo.x > 9.0):
			alvo = loja.entregas.caixas[0].global_position
		# câmera na calçada, acompanhando de lado
		var cam_pos := Vector3(clampf(alvo.x - 3.5, -12.0, 2.0), 2.6, 8.0)
		_cam.global_position = _cam.global_position.lerp(cam_pos, 0.08) if t > 0.0 else cam_pos
		_cam.look_at(alvo)
		await get_tree().process_frame
		t += get_process_delta_time()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
