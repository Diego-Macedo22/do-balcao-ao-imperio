extends Node
## Quanto dura um quadro de verdade (motor + scripts, sem desenhar), desligando uma parte por vez.
## godot --headless res://tests/medir_quadro.tscn -- [quiosque|lanchonete] [perfil]

var _loja: Loja


func _ready() -> void:
	Jogo.caminho_save = "user://save_quadro_%d.json" % OS.get_process_id()
	Jogo.controles_toque = 1
	Dados.config["tutorial"] = false
	Engine.max_fps = 0
	var args := OS.get_cmdline_user_args()
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	if "quiosque" in args:
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
		for c: String in ["cozinheiro", "bartender", "garcom", "auxiliar"]:
			Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), c))
	for p in Graficos.QUALIDADES:
		if p in args:
			Graficos.definir(p, false)
	_loja = Negocio.nova_loja()
	add_child(_loja)
	await get_tree().create_timer(1.0).timeout
	_loja.porta.interagir(_loja.jogador)
	for i in 7:
		_loja._novo_cliente()
	await get_tree().create_timer(5.0).timeout
	Engine.max_fps = 0
	Engine.physics_ticks_per_second = 1
	print("MEDIDA max_fps=%d" % Engine.max_fps)
	await _medir("tudo")
	await _sem("hud", [_loja.hud])
	await _sem("vida", [_loja.vida])
	await _sem("clientes", _loja.clientes)
	await _sem("animações", _loja.find_children("*", "AnimationPlayer", true, false) + _loja.find_children("*", "AnimationTree", true, false))
	await _sem("partículas", _loja.find_children("*", "CPUParticles3D", true, false))
	await _sem("rótulos 3D", _loja.find_children("*", "Label3D", true, false))
	await _sem("subviewports", _loja.find_children("*", "SubViewport", true, false))
	var luzes := _loja.find_children("*", "Light3D", true, false)
	print("MEDIDA contagem: anim=%d part=%d label3d=%d subvp=%d luzes=%d corpos=%d sons=%d timers=%d" % [_loja.find_children("*", "AnimationPlayer", true, false).size(), _loja.find_children("*", "CPUParticles3D", true, false).size(), _loja.find_children("*", "Label3D", true, false).size(), _loja.find_children("*", "SubViewport", true, false).size(), luzes.size(), _loja.find_children("*", "CollisionObject3D", true, false).size(), _loja.find_children("*", "AudioStreamPlayer3D", true, false).size(), _loja.find_children("*", "Timer", true, false).size()])
	_loja.process_mode = Node.PROCESS_MODE_DISABLED
	await _medir("loja parada")
	remove_child(_loja)
	await _medir("sem loja")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _sem(nome: String, nos: Array) -> void:
	var antes := []
	for n in nos:
		if is_instance_valid(n):
			antes.append([n, n.process_mode])
			n.process_mode = Node.PROCESS_MODE_DISABLED
	await _medir("sem " + nome)
	for p in antes:
		if is_instance_valid(p[0]):
			p[0].process_mode = p[1]


func _medir(nome: String) -> void:
	for k in 5:
		await get_tree().process_frame
	var a := Time.get_ticks_usec()
	var pior := 0
	var q := a
	for k in 90:
		await get_tree().process_frame
		var b := Time.get_ticks_usec()
		pior = maxi(pior, b - q)
		q = b
	print("MEDIDA %-16s %6.2f ms por quadro (pior %.1f)" % [nome, (q - a) / 90000.0, pior / 1000.0])
