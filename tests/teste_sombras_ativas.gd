extends SceneTree
## godot --headless --script res://tests/teste_sombras_ativas.gd

var falhas := 0


func _initialize() -> void:
	_rodar.call_deferred()


func _checar(ok: bool, texto: String) -> void:
	if not ok:
		falhas += 1
		push_error(texto)


func _rodar() -> void:
	var p := SombraContato.Prancha.new()
	root.add_child(p)
	var grupo := Node3D.new()
	root.add_child(grupo)
	var com: Array[SombraContato] = []
	for i in 250:
		var s := SombraContato.redonda(0.3)
		grupo.add_child(s)
		s.position = Vector3(i % 10, 0, i / 10)
		com.append(s)
	await process_frame
	_checar(p.multimesh.visible_instance_count == 250, "crescimento sem quadro vazio")
	for n: int in [0, 10, 250]:
		var inicio := Time.get_ticks_usec()
		for i in 800:
			for k in n:
				com[k].position.x += 0.001
				com[k].force_update_transform()
		print("SOMBRAS %d/250 em movimento, média %.2f µs" % [n, (Time.get_ticks_usec() - inicio) / 800.0])
	for i in 40:
		com[i].hide()
	for i in range(40, 100):
		com[i].free()
	_checar(p.multimesh.visible_instance_count == 150, "remoções e ocultações")
	grupo.hide()
	_checar(p.multimesh.visible_instance_count == 0, "pai oculto")
	grupo.show()
	_checar(p.multimesh.visible_instance_count == 150, "pai de volta")
	for i in range(100, 250):
		_checar(p._ativas[com[i]._indice] == com[i], "índice compacto")
	for i in 20:
		root.remove_child(grupo)
		_checar(p.multimesh.visible_instance_count == 0, "saída da árvore")
		root.add_child(grupo)
		_checar(p.multimesh.visible_instance_count == 150, "retorno à árvore")
	p.free()
	var nova := SombraContato.Prancha.new()
	root.add_child(nova)
	_checar(nova.multimesh.visible_instance_count == 150, "recriação da prancha")
	grupo.free()
	_checar(nova.multimesh.visible_instance_count == 0, "liberação final")
	print("SOMBRAS falhas: ", falhas)
	quit(int(falhas != 0))
