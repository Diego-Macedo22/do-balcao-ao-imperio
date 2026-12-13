extends "res://tests/video_sandbox.gd"
## Vídeo: o cozinheiro contratado usa chapa e fritadeira, monta e deixa o lanche na janela de entrega;
## o jogador leva pro cliente, que só então deixa o dinheiro no balcão.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = true
	Jogo.contratar({"nome": "Tati", "trait": "cantor", "funcao": "cozinheiro", "salario": 30.0})
	var f: Funcionario = loja.funcionarios_nos[0]
	var j := loja.jogador
	_pos(j, Vector3(-0.5, 0.05, -0.6), PI, -0.1)
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	_camera()
	_cam.fov = 60
	_cam.global_position = Vector3(-1.6, 2.6, -2.1)
	_cam.look_at(Vector3(-1.9, 0.7, -4.4))
	_mostrar_titulo("Cozinheiro contratado: anota o pedido")
	var c: Cliente = null
	var t := 0.0
	while t < 60.0:
		if c == null and not loja.clientes.is_empty():
			c = loja.clientes[0]
			c.pedido.fritas = true  # pra mostrar a fritadeira
			loja._proximo_cliente = 999.0
		if f.estado == "preparando":
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	_mostrar_titulo("Carne na chapa e batata na fritadeira")
	await _esperar(5.0)
	_mostrar_titulo("Vira, tira no ponto, tira as fritas (acelerado)")
	Engine.time_scale = 3.0
	t = 0.0
	while t < 60.0 and loja.lanches_prontos.is_empty():
		if f._montar >= 0.0:
			Engine.time_scale = 1.0
			_mostrar_titulo("Monta na bancada...")
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0
	_mostrar_titulo("...e deixa na janela de entrega: #%d pronto!" % c.numero)
	var lp: LanchePronto = loja.lanches_prontos[0]
	var alvo := lp.global_position
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_cam, "global_position", Vector3(alvo.x + 0.6, 1.9, alvo.z + 1.6), 1.2)
	await _esperar(0.1)
	var t2 := 0.0
	while t2 < 1.3:
		_cam.look_at(alvo + Vector3(0, -0.1, 0))
		await get_tree().process_frame
		t2 += get_process_delta_time()
	await _esperar(1.2)
	_mostrar_titulo("Você pega e entrega: só agora o cliente paga")
	lp.interagir(j)
	await _esperar(0.5)
	c.interagir(j)
	var pc := c.global_position
	_cam.global_position = Vector3(pc.x + 1.4, 2.4, pc.z - 2.0)
	_cam.look_at(Vector3(pc.x, 0.9, pc.z - 0.3))
	await _esperar(2.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
