extends Node
## Quem gasta o processador, script por script: desliga o _process de todo mundo e chama um por um, cronometrando.
## godot --headless --fixed-fps 60 res://tests/medir_cpu.tscn -- [quiosque|lanchonete] [perfil] [noite]
## O tempo é o da máquina que roda; o que vale é a proporção (no Safari o GDScript custa umas 3 a 5 vezes mais).


func _ready() -> void:
	Jogo.caminho_save = "user://save_cpu_%d.json" % OS.get_process_id()
	Jogo.controles_toque = 1
	Dados.config["tutorial"] = false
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
	var loja: Loja = Negocio.nova_loja()
	add_child(loja)
	await get_tree().create_timer(1.0).timeout
	loja.porta.interagir(loja.jogador)
	for i in 7:
		loja._novo_cliente()
	Engine.time_scale = 4.0
	await get_tree().create_timer(6.0).timeout
	Engine.time_scale = 1.0
	if "quiosque" in args:
		loja.jogador.global_position = Vector3(3.0, 0.3, 13.0)
	await get_tree().create_timer(1.0).timeout
	var antes := 0.0
	for k in 60:
		await get_tree().process_frame
		antes += Performance.get_monitor(Performance.TIME_PROCESS)
	print("MEDIDA process medio %.2f ms, fisica %.2f ms, nos %d, objetos %d" % [antes / 60.0 * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	_por_script("_process", 60)
	await get_tree().process_frame
	_por_script("_physics_process", 60)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _por_script(metodo: String, quadros: int) -> void:
	var fisica := metodo == "_physics_process"
	var nos: Array[Node] = []
	for n in get_tree().root.find_children("*", "", true, false):
		if n != self and n.get_script() != null and n.has_method(metodo) and (n.is_physics_processing() if fisica else n.is_processing()) and n.can_process():
			nos.append(n)
	var gasto := {}
	var quantos := {}
	var pico := {}
	for k in quadros:
		for n in nos:
			if not is_instance_valid(n) or not n.is_inside_tree():
				continue
			var a := Time.get_ticks_usec()
			n.call(metodo, 1.0 / 60.0)
			var d := Time.get_ticks_usec() - a
			if not is_instance_valid(n):
				continue
			var s := str((n.get_script() as Script).resource_path).get_file()
			gasto[s] = int(gasto.get(s, 0)) + d
			pico[s] = maxi(int(pico.get(s, 0)), d)
			if k == 0:
				quantos[s] = int(quantos.get(s, 0)) + 1
	var l := gasto.keys()
	l.sort_custom(func(a, b): return gasto[a] > gasto[b])
	var total := 0
	for s in l:
		total += gasto[s]
	print("MEDIDA %s: %.2f ms por quadro em %d nós" % [metodo, total / float(quadros) / 1000.0, nos.size()])
	for s in l.slice(0, 22):
		print("MEDIDA   %-28s %3d nós %7.3f ms  pico %.2f ms" % [s, quantos.get(s, 0), gasto[s] / float(quadros) / 1000.0, pico[s] / 1000.0])
