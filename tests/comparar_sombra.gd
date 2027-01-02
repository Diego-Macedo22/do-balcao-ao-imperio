extends "res://tests/comparar.gd"
## Mesmo sorteio e mesmas posições nos dois lados. Mede apenas a oclusão do passe solar.
## godot --fixed-fps 30 res://tests/comparar_sombra.tscn -- /tmp/prova lanchonete normal celular rapido

func _ready() -> void:
	await _montar()
	_congelar()
	var destino := pasta
	var ocultador: Forro.OclusaoSolar
	for n in loja.teto.find_children("*", "", true, false):
		if n is Forro.OclusaoSolar:
			ocultador = n
			break
	if ocultador == null:
		push_error("A cena precisa de um forro")
		get_tree().quit(1)
		return
	var reduziu := false
	var chamadas := {}
	for estado in ["com", "sem"]:
		pasta = destino.path_join(estado)
		DirAccess.make_dir_recursive_absolute(pasta)
		if estado == "sem":
			ocultador.free()  # restaura todos os projetores e desconecta o sinal
		print("OCLUSAO ", estado)
		for v: Array in _vistas():
			if v[0] not in ["salao", "balcao", "fundo", "cima"]:
				continue
			await _foto(v[0], v[1], v[2])
			var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if estado == "com":
				chamadas[v[0]] = n
				print("OCLUSAO malhas dispensadas: ", ocultador._ocultas.size())
			elif v[0] == "salao":
				reduziu = n > chamadas[v[0]]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(0 if reduziu else 1)
