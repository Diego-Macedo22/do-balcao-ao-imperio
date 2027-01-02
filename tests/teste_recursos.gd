extends Node


func _ready() -> void:
	Jogo.caminho_save = "user://recursos_%d.json" % OS.get_process_id()
	var total := 0
	var proprias := 0
	for ramo in Negocio.todos(true):
		Jogo.novo_jogo("mina", false, ramo)
		for id in TelaComputador.pecas_do_grupo("tudo"):
			var n := Vitrine.modelo_peca(id)
			if not is_instance_valid(n) or n.name == "Placeholder":
				push_error("%s / %s" % [ramo, id])
				get_tree().quit(1)
				return
			if id in ["escada", "elevador", "placa_funcionamento", "lixeira_praia"]:
				assert(n.find_children("*", "CollisionObject3D", true, false).is_empty())
				assert(n.find_children("*", "MeshInstance3D", true, false).size() > 0)
				proprias += 1
			n.free()
			total += 1
		print(ramo, " · ", total, " · ", OS.get_static_memory_usage())
	print("Prévias ", total, ", procedurais ", proprias)
	for i in 300:
		Vitrine.guardar(str(i), GradientTexture1D.new())
	assert(Vitrine.fotos.size() == Vitrine.LIMITE_FOTOS and Vitrine.fotos.has("299"))
	Vitrine.fotos.clear()
	for i in 20:
		var pai := Node3D.new()
		add_child(pai)
		for k in 10:
			var p := Efeitos.rajada(pai, Vector3.ZERO, Color.RED)
			(p as Efeitos.Rajada).devolver()
		assert(pai.get_child_count() == 1)
		var ativos := []
		for k in 10:
			ativos.append(Efeitos.rajada(pai, Vector3.ZERO, Color.BLUE, 8, 0.05, 2.0, -5.0, 0.1))
		for p in ativos:
			p.devolver()
		await get_tree().process_frame
		await get_tree().process_frame
		assert(pai.get_child_count() == 4)
		pai.free()
		await get_tree().process_frame
		if i % 5 == 4:
			print("Ciclo ", i + 1, " nós ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " RAM ", OS.get_static_memory_usage())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	print("OK recursos")
	get_tree().quit()
