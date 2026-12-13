extends "res://tests/video_sandbox.gd"
## Vídeo do passo 4: o cliente recebe o lanche, deixa o dinheiro no balcão e vai embora;
## o jogador pega e leva até a caixa registradora, que abre a gaveta e dá o pulinho.


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.controles_toque = 0
	_criar_titulo()
	_nova_loja()
	loja.ui.visible = true
	var j := loja.jogador
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	_pos(j, Vector3(-1.0, 0.05, -1.0), 0.0, -0.15)
	j.rotation.y = PI
	_mostrar_titulo("Cliente chegando")
	var c: Cliente = null
	var t := 0.0
	while t < 20.0:
		loja._proximo_cliente = maxf(loja._proximo_cliente, 50.0) if c != null else loja._proximo_cliente
		if c == null and not loja.clientes.is_empty():
			c = loja.clientes[0]
		if c != null and c.estado == "balcao" and c.chegou():
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	# encara o cliente
	var alvo := c.global_position
	var yaw := atan2(-(alvo.x - j.global_position.x), -(alvo.z - j.global_position.z))
	await _ir(j, Vector3(alvo.x, 0.05, -0.9), yaw, -0.2, 0.6)
	await _esperar(0.6)
	c.interagir(j)
	_mostrar_titulo("Anotou... (lanche pronto num corte)")
	await _esperar(1.0)
	var b := loja.bancada
	for ing in c.pedido.esperado(Dados.ramo(Jogo.ramo)):
		if ing == "carne":
			b.adicionar_carne("ponto")
		else:
			Jogo.estoque_estacao[ing] = 5
			b.adicionar(ing)
	if c.pedido.fritas:
		b.por_fritas("ponto")
	j.segurar(b.embrulhar())
	await _esperar(0.8)
	# vai até onde o cliente espera
	alvo = c.global_position
	await _ir(j, Vector3(clampf(alvo.x, -3.5, 1.5), 0.05, -0.85), 0.0, -0.2, 0.8)
	yaw = atan2(-(alvo.x - j.global_position.x), -(alvo.z - j.global_position.z))
	await _ir(j, j.global_position, yaw, -0.35, 0.4)
	_mostrar_titulo("Entregou: o cliente paga deixando o dinheiro no balcão")
	c.interagir(j)
	await _esperar(2.2)
	var d: DinheiroBalcao = loja.dinheiros[0]
	var pd := d.global_position
	yaw = atan2(-(pd.x - j.global_position.x), -(pd.z - j.global_position.z))
	await _ir(j, Vector3(pd.x, 0.05, -0.7), yaw, -0.75, 0.6)
	_mostrar_titulo("Pega o dinheiro...")
	await _esperar(0.5)
	d.interagir(j)
	await _esperar(0.8)
	_mostrar_titulo("...e leva até a caixa registradora")
	var pc := loja.caixa.global_position
	var pj := Vector3(pc.x + 0.3, 0.05, -1.3)
	yaw = atan2(-(pc.x - pj.x), -(pc.z - pj.z))
	await _ir(j, pj, yaw, -0.42, 1.2)
	await _esperar(0.4)
	loja.caixa.interagir(j)
	Engine.time_scale = 0.4
	await _esperar(0.8)
	Engine.time_scale = 1.0
	await _esperar(1.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()
