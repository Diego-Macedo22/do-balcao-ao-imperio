extends Node
## Tiras de quadros das animações: bichos, moto do jogador, motoboy e portas. Uma parte por processo.
## xvfb-run -a godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_animacao.tscn -- <pasta> <bichos|moto|motoboy|porta|video_bichos|video_motoboy|video_moto>
## Vídeo: junte --write-movie saida.avi --fixed-fps 30 e uma parte "video_*"; cada uma grava a sua cena.
## (só desenha na hora da foto: precisa do --fixed-fps)

var _pasta := "user://animacao"
var _cam: Camera3D
var l: Loja


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = args[0] if args.size() > 0 else _pasta
	DirAccess.make_dir_recursive_absolute(_pasta)
	RenderingServer.render_loop_enabled = false
	_cam = Camera3D.new()
	_cam.near = 0.02
	await call("_" + (args[1] if args.size() > 1 else "bichos"))
	get_tree().quit()


func _foto(nome: String) -> void:
	var antes := get_viewport().get_camera_3d()
	if l != null:  # senão ela esconde o corpo do piloto ao perder a vez
		l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	_cam.current = true
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_pasta, nome])
	RenderingServer.render_loop_enabled = false
	if antes != null:
		antes.current = true
	if l != null:
		l.camera_jogo.process_mode = Node.PROCESS_MODE_INHERIT


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _loja() -> void:
	Jogo.caminho_save = "user://save_prints_animacao.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.nivel = 8
	l = Loja.new()
	add_child(l)
	await _quadros(60)
	l.hud.visible = false
	l.add_child(_cam)


## Linhas: passo, galope (oito quadros da passada) e as poses. Cachorro em cima, gato embaixo.
func _bichos() -> void:
	add_child(_cam)
	_cam.fov = 30
	_cam.position = Vector3(0, 1.2, 9.5)
	_cam.look_at(Vector3(0, 0.15, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.5, 0)
	add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("#9FC4D8")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color.WHITE
	amb.environment.ambient_light_energy = 0.6
	add_child(amb)
	var n := 0
	for especie in ["cachorro", "gato"]:
		for linha in 3:
			for i in 8:
				if linha == 2 and i > 5:
					continue
				var v := BichoVivo.criar(especie, [0, 4][int(especie == "gato")])
				add_child(v)
				v.rotation.y = PI * 0.5 + 0.25
				v.position = Vector3(-3.1 + i * 0.88, 1.35 - n * 0.62, 0)
				v.scale = Vector3.ONE * 0.95
				var b := v.b
				b.fase = i * TAU / 8.0
				b.forca = 1.0 if linha < 2 else 0.0
				b.galope = 1.0 if linha == 1 else 0.0
				if linha == 2:
					b.fase = 0.5
					b.pose = i
					b.peso = 1.0
				v.multimesh.set_instance_custom_data(0, b.dados())
			n += 1
	await _foto("bichos")


func _moto() -> void:
	await _loja()
	var j := l.jogador
	var m := l.moto
	_cam.fov = 38
	_cam.global_position = m.global_position + Vector3(0.6, 0.9, 2.9)
	_cam.look_at(m.global_position + Vector3(0, 0.5, 0))
	l.camera_jogo.trocar("inclinada")
	await _quadros(60)
	await _foto("moto_0_parada")
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	await _quadros(90)
	j.global_position = Vector3(-34.0, 0.1, 14.8)
	j.rotation.y = -PI / 2.0
	await _quadros(60)
	await _lado("moto_1_pe_no_chao")
	Input.action_press("mover_frente")
	var pior := Vector2.ZERO
	for i in 150:
		await get_tree().physics_frame
		pior.y = maxf(pior.y, m.suspensao.mergulho())
		if i == 14:
			await _lado("moto_2_arrancando")
	Input.action_release("mover_frente")
	print("velocidade %.1f m/s" % m.velocidade)
	await _quadros(30)
	Input.action_press(MotoJogador.FREIO)
	for i in 60:
		await get_tree().physics_frame
		pior.x = minf(pior.x, m.suspensao.mergulho())
		if i == 16:
			await _lado("moto_3_freando")
	Input.action_release(MotoJogador.FREIO)
	print("mergulho na freada %.1f graus, traseira no gás %.1f" % [rad_to_deg(pior.x), rad_to_deg(pior.y)])


func _lado(nome: String) -> void:
	var j := l.jogador
	_cam.global_position = j.global_transform * Vector3(-2.3, 1.0, 1.5)
	_cam.look_at(j.global_transform * Vector3(0, 0.65, -0.2))
	await _foto(nome)


func _motoboy() -> void:
	await _loja()
	Jogo.funcionarios = [{"id": "m1", "nome": "Teste", "papel": "entregador", "nivel": 1}]
	var mb := Motoboy.new()
	l.delivery.add_child(mb)
	mb.preparar(l.delivery, Jogo.funcionarios[0], 0)
	_cam.fov = 50
	_cam.global_position = Vector3(-2.0, 3.2, 20.5)
	_cam.look_at(Vector3(1.5, 0.3, 12.8))
	mb.viagem = {"t": 0.0, "ida": 9.0, "volta": 9.0}
	mb.animar_saida()
	for i in 4:
		await _quadros(22)
		print("saida %s giro %.2f inclina %.2f" % [mb.moto.position, mb.moto.rotation.y, mb._andando.rotation.z])
		await _foto("motoboy_%d" % i)
	await _quadros(200)
	mb.animar_volta()
	await _quadros(150)
	for i in 2:
		await _quadros(18)
		print("volta %s giro %.2f inclina %.2f" % [mb.moto.position, mb.moto.rotation.y, mb._andando.rotation.z])
		await _foto("motoboy_volta_%d" % i)
	await _quadros(60)
	print("parou em %s (vaga %s)" % [mb.moto.position, mb.vaga_moto()])


## As três molas, em números: abrir por 1 s e soltar.
func _porta() -> void:
	for id in ["parede_porta", "porta_madeira", "porta_automatica"]:
		var p := PortaParede.new()
		p._cfg = PortaParede.dados_porta(id)
		var linha := ""
		for i in 240:
			p._alvo = 1.0 if i < 60 else 0.0
			p._balancar(1.0 / 60.0)
			if i % 12 == 0:
				linha += " %.2f" % p._abertura
		print("%s:%s" % [id, linha])
		p.free()


func _palco() -> void:
	await _loja()
	print("COMECA %d" % Engine.get_process_frames())  # antes disto é montagem: corte do vídeo
	RenderingServer.render_loop_enabled = true


## Bichos correndo, sentando e brincando.
func _video_bichos() -> void:
	await _palco()
	l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	_cam.fov = 32
	_cam.global_position = Vector3(0, 0.9, 17.6)
	_cam.look_at(Vector3(0, 0.35, 11.4))
	_cam.current = true
	var l_bichos := []
	for d in [["cachorro", 0, 4.2, 11.0, -5.0], ["gato", 4, 3.6, 11.6, -6.0], ["cachorro", 5, 1.1, 12.2, -2.6], ["gato", 1, 0.8, 12.5, -1.0]]:
		var pai := Node3D.new()
		l.add_child(pai)
		var v := BichoVivo.criar(d[0], d[1])
		pai.add_child(v)
		pai.position = Vector3(d[4], 0.0, d[3])
		pai.rotation.y = PI / 2.0
		l_bichos.append([pai, v, d[2], 0.0])
	for i in 210:
		for b: Array in l_bichos:
			var v: BichoVivo = b[1]
			var quer: float = b[2] if i < 75 else 0.0
			b[3] = move_toward(b[3], quer, 9.0 / 30.0)
			(b[0] as Node3D).position.x += b[3] / 30.0
			if i >= 75:
				v.posar(([Bicho.SENTADO, Bicho.PATA] if v.b.especie == "gato" else [Bicho.BRINCA, Bicho.SENTADO])[int(i > 145)])
			v.mover(1.0 / 30.0, b[3] / 30.0, PI / 2.0)
		await get_tree().process_frame


func _video_motoboy() -> void:
	await _palco()
	l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	_cam.current = true
	var mb := Motoboy.new()
	l.delivery.add_child(mb)
	mb.preparar(l.delivery, {"id": "m1", "nome": "Teste", "papel": "entregador", "nivel": 1}, 0)
	_cam.fov = 46
	_cam.global_position = Vector3(0.0, 2.4, 20.0)
	_cam.look_at(Vector3(2.5, 0.4, 12.8))
	mb.viagem = {"t": 0.0, "ida": 9.0, "volta": 9.0}
	mb.atualizar_presenca()
	await _quadros(12)
	mb.animar_saida()
	await _quadros(66)
	mb.animar_volta()
	await _quadros(112)


func _video_moto() -> void:
	await _palco()
	var j := l.jogador
	var m := l.moto
	l.camera_jogo.trocar("inclinada")
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	await _quadros(25)
	l.camera_jogo.process_mode = Node.PROCESS_MODE_DISABLED
	_cam.current = true
	j.global_position = Vector3(-34.0, 0.1, 14.8)
	j.rotation.y = -PI / 2.0
	for i in 170:
		if i == 30:
			Input.action_press("mover_frente")
		elif i == 95:
			Input.action_release("mover_frente")
		elif i == 102:
			Input.action_press(MotoJogador.FREIO)
		elif i == 145:
			Input.action_release(MotoJogador.FREIO)
		_cam.global_position = j.global_transform * Vector3(-2.9, 1.1, 1.9)
		_cam.look_at(j.global_transform * Vector3(0, 0.75, -0.2))
		await get_tree().process_frame
