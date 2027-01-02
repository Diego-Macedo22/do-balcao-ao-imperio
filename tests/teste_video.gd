extends Node
## Executar com XDG_DATA_HOME temporário. Usa os botões reais e altera apenas as preferências dessa sessão.
var menu: Node


func apertar(id: String) -> void:
	for i in 180:
		var b := menu.find_child(id, true, false) as Button
		if b != null and b.is_visible_in_tree() and not b.disabled:
			print("UI ", id, " ", b.text)
			b.pressed.emit()
			for k in 3:
				await get_tree().process_frame
			return
		await get_tree().process_frame
	push_error("Botão ausente: " + id)
	get_tree().quit(1)


func _ready() -> void:
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/"):
		push_error("Use XDG_DATA_HOME temporário")
		get_tree().quit(1)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu = preload("res://src/main.tscn").instantiate()
	add_child(menu)
	await apertar("Opcoes")
	await apertar("Video")
	await apertar("Video_fps")
	Graficos.soltar_ritmo(true)
	assert(Engine.max_fps == 30)
	Graficos.soltar_ritmo(false)
	await apertar("Video_fps")
	await apertar("Perfil")
	assert(Graficos.modo == "minima" and Engine.max_fps == 60 and Engine.physics_ticks_per_second == 30)
	for k in Graficos.AJUSTES:
		if k != "fps":
			await apertar("Video_" + k)
	await apertar("Padrao")
	assert(Graficos.modo == "auto" and Graficos.ajustes.is_empty())
	await apertar("Voltar")
	await apertar("Demo")
	await apertar("Lab_lanchonete")
	while menu._loja == null:
		await get_tree().process_frame
	var loja: Loja = menu._loja
	loja.abrir_pausa()
	await apertar("Medidor")
	var pausa := loja.hud.find_child("Medidor", true, false)
	if pausa == null:
		pausa = menu.find_child("Medidor", true, false)
	while not pausa is TelaPausa:
		pausa = pausa.get_parent()
	(pausa as TelaPausa).fechar()
	await get_tree().create_timer(1.3).timeout
	print("HUD ", loja.hud._desempenho.text)
	assert("1% low" in loja.hud._desempenho.text)
	var pisos := 0
	for id in PisosLoja.lista():
		if ResourceLoader.exists(PisosLoja.PASTA % id):
			assert(PisosLoja.amostra(id).get_image().has_mipmaps())
			pisos += 1
	print("OK vídeo, pisos com mipmaps ", pisos)
	get_tree().quit()
