extends Node
## Prints das aulas de obra, passo a passo, como o jogador vê (a mão no meio do gesto) e fazendo o que a mão mostra.
## xvfb-run -s "-screen 0 2400x1200x24" godot --rendering-method gl_compatibility res://tests/prints_obra_aulas.tscn -- <pasta> [toque] [2400x1080] [es|en] [letra=2] [so=porta,mover_porta]

var base: Node
var saida := "user://prints_obra_aulas"
var n := 0


func _ready() -> void:
	var so := []
	var letra := 0
	Jogo.controles_toque = 0
	var toque := 0
	for a: String in OS.get_cmdline_user_args():
		if a == "toque":
			toque = 1
		elif a in ["es", "en"]:
			Dados.definir_idioma(a, false)
		elif a.begins_with("letra="):
			letra = int(a.get_slice("=", 1))
		elif a.begins_with("so="):
			so = Array(a.get_slice("=", 1).split(","))
		elif a.contains("x") and a.get_slice("x", 0).is_valid_int():
			get_window().size = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
		else:
			saida = a
	if letra > 0:
		Acesso.definir("texto", letra, false)
	DirAccess.make_dir_recursive_absolute(saida)
	Jogo.caminho_save = "user://save_prints_obra_aulas_%d.json" % OS.get_process_id()
	base = (load("res://tests/teste_obra.gd") as GDScript).new()
	base.so_gestos = true
	add_child(base)
	Jogo.controles_toque = toque
	await base.abrir(true, false)
	var m: ModoObra = base.m
	await get_tree().create_timer(0.8).timeout
	for a in TutorialObra.AULAS:
		var id: String = a["id"]
		if not so.is_empty() and not id in so:
			Jogo.aulas_obra[id] = true
			continue
		m.tutorial.rever(id)
		if a["f"] != "" and m.ferramenta != a["f"]:
			await foto(id + "_ferramenta")
			(m._barra.get_node("F_" + a["f"]) as Button).pressed.emit()
		for k in 12:
			if m.tutorial.aula != id or m.tutorial._fim_da_aula:
				break
			await foto("%s_%s" % [id, m.tutorial.id_passo()])
			var era := m.tutorial.passo
			await base.imitar()
			for q in 40:
				await get_tree().process_frame
				if m.tutorial._fim_da_aula or m.tutorial.aula != id or (m.tutorial.passo != era and m.tutorial._festa <= 0.0):
					break
		await foto(id + "_fim", 0.3)
		for q in 200:
			if m.tutorial._festa <= 0.0:
				break
			await get_tree().process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func foto(nome: String, espera := 1.35) -> void:
	await get_tree().create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [saida, n, nome])
