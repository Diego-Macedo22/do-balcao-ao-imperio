extends Node
## Sequência de prints de um cliente comendo (ou esperando), pra conferir os gestos do AnimadorCliente quadro a quadro.
## xvfb-run godot --fixed-fps 30 --rendering-method gl_compatibility res://tests/prints_comendo.tscn -- <saida.png> [comer|esperar|impaciente|fila|fila_brava] [cliente] [nota] [prato] [intervalo] [quadros] [mesa] [cadeira]
## `prato`: lanche (padrão), pizza ou asinhas. Sai uma folha: em cima de frente, embaixo de lado (a ação e o tempo de cada
## quadro vão no terminal).

const COLUNAS := 8
const LADO := 256


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var saida: String = a[0] if a.size() > 0 else "user://comendo.png"
	var modo: String = a[1] if a.size() > 1 else "comer"
	var quem: String = a[2] if a.size() > 2 else "cliente_normal"
	var nota := float(a[3]) if a.size() > 3 else 5.0
	var tipo: String = a[4] if a.size() > 4 else "lanche"
	var passo := float(a[5]) if a.size() > 5 else 0.3
	Jogo.caminho_save = "user://save_prints_comendo.json"
	Jogo.novo_jogo("mina")
	if a.size() > 8:  # troca as mesas e cadeiras da loja por outras do catálogo
		if Jogo.layout.is_empty():
			Jogo.layout = Dados.layout_inicial(Jogo.ramo)
		for p in Jogo.layout["pecas"]:
			if Dados.peca(p["id"]).has("assento"):
				p["id"] = a[8]
			elif str(p["id"]) == "mesa":
				p["id"] = a[7]
	get_window().size = Vector2i(LADO, LADO) * 3 / 2
	RenderingServer.render_loop_enabled = false  # só desenha na hora da foto: a espera não custa nada
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.4)
	loja.ui.visible = false
	loja.abrir_loja()
	var c: Cliente = null
	for i in 300:
		await _esperar(0.2)
		c = loja.cliente_aguardando_anotacao()
		if c != null:
			break
	if c == null:
		push_error("nenhum cliente chegou")
		get_tree().quit(1)
		return
	if quem != c._modelo_id:  # troca o modelo do corpo pelo pedido
		var novo := Visuais.modelo("personagem", quem, "", Vector3(0.6, 1.7, 0.6))
		c._corpo.queue_free()
		c._corpo = novo
		c._modelo_id = quem
		c.add_child(novo)
		Visuais.animar(novo, "parado")
	if not modo.begins_with("fila"):
		c.interagir(loja.jogador)
		for i in 200:
			get_tree().paused = false  # o cartão de receita nova pausa o jogo
			await _esperar(0.2)
			if c.sentado:
				break
		await _esperar(0.6)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 34
	cam.current = true
	var alto := 0.98 if not modo.begins_with("fila") else 0.85
	var frente := -c.global_transform.basis.z
	var lado := c.global_transform.basis.x
	var longe := 2.9 if not modo.begins_with("fila") else 3.4
	var ve := func(de_lado: bool) -> void:
		var dir := (lado * 0.98 + frente * 0.2) if de_lado else (frente * 0.95 + lado * 0.3)
		cam.global_position = c.global_position + dir * longe + Vector3(0, alto + (0.15 if de_lado else 0.45), 0)
		cam.look_at(c.global_position + frente * 0.15 + Vector3(0, alto - 0.05, 0))
		cam.near = longe - (1.15 if not modo.begins_with("fila") else 0.7)  # corta parede e cadeira que estiverem no meio do caminho
		cam.force_update_transform()
	if modo == "comer":
		var ings: Array = c.pedido.esperado(Dados.ramo("lanchonete"))
		if tipo == "asinhas":
			ings = ["balde", "asinha", "asinha", "asinha"]
		var lanche := {"tipo": "lanche", "ingredientes": ings, "bebida": "cola", "fritas": "ponto"}
		if tipo == "pizza":
			lanche = {"tipo": "lanche", "prato": "pizza", "ponto": "pronto", "ingredientes": ["queijo", "calabresa"], "coberturas": ["queijo", "queijo", "calabresa", "calabresa"], "bebida": "cola"}
		c.avaliacao = {"nota": nota, "nota_final": nota}
		c.comecar_a_comer(lanche)
	elif modo in ["impaciente", "fila_brava"]:
		c.paciencia = c.paciencia_max * 0.2
	for cl in loja.clientes:  # ninguém passa na frente da câmera
		(cl as Cliente).visible = cl == c
	loja.jogador.visible = false
	await _esperar(0.05)
	var quadros: Array[Image] = []
	var tempo := float(Dados.cfg("tempo_comer_segundos", 14.0))
	var n := int((tempo - 0.2) / passo) if modo == "comer" else 24
	if a.size() > 6:
		n = mini(n, int(a[6]))
	for i in n:
		for de_lado in [false, true]:
			ve.call(de_lado)
			RenderingServer.force_draw()
			var img := get_viewport().get_texture().get_image()
			img.resize(LADO, LADO, Image.INTERPOLATE_BILINEAR)
			img.convert(Image.FORMAT_RGB8)
			quadros.append(img)
		print("%2d  %.2fs  %s" % [i, c._comendo_t, c._animador.acao])
		await _esperar(passo)
		if not is_instance_valid(c) or modo == "comer" and c.estado != "comendo":
			break
	# linhas em par: em cima de frente, embaixo o mesmo instante de lado
	var momentos := quadros.size() / 2
	var folha := Image.create(LADO * COLUNAS, LADO * 2 * ceili(momentos / float(COLUNAS)), false, Image.FORMAT_RGB8)
	for i in quadros.size():
		var m := i / 2
		folha.blit_rect(quadros[i], Rect2i(0, 0, LADO, LADO), Vector2i(m % COLUNAS, (m / COLUNAS) * 2 + i % 2) * LADO)
	folha.save_png(saida)
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout
