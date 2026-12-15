extends Node
## Vídeo de demonstração (Movie Maker do Godot): monta um hambúrguer de perto e faz uma pizza no forno.
## xvfb-run godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 30 res://tests/video_preparo.tscn

var loja: Loja


func _ready() -> void:
	Jogo.caminho_save = "user://save_video_preparo.json"
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina", "italiana")
	Jogo.encomendas = []
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.3)
	for ing in Jogo.ingredientes_em_uso():
		Jogo.estoque_estacao[ing] = 5
	await _hamburguer()
	await _pizza()
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Espera o soltador passar pelo meio (ou pela beirada, pra mostrar o "Torto!") e solta.
func _soltar(tela: CloseUp, no_meio := true) -> void:
	await _esperar(0.5)
	var limite := 60
	while limite > 0:
		var s := sin(tela._t)
		if (no_meio and absf(s) < 0.1 and cos(tela._t) > 0.0) or (not no_meio and absf(s) > 0.97):
			break
		await get_tree().process_frame
		limite -= 1
	await tela.soltar()
	await _esperar(0.45)


func _hamburguer() -> void:
	var b := loja.bancada
	var j := loja.jogador
	j.global_position = b.global_position + b.global_transform.basis.z * 1.1
	j.look_at(Vector3(b.global_position.x, j.global_position.y, b.global_position.z))
	loja.chapa.colocar_carne(null)
	loja.chapa.carnes[0]["lados"] = [loja.chapa.tempo_lado(), loja.chapa.tempo_lado()]
	await _esperar(0.6)
	loja.abrir_montagem(b)
	var tela := loja._tela_aberta as TelaMontagem
	await _esperar(0.9)
	# pão: tábua, três batidas de faca, soltador
	tela._on_ingrediente("pao")
	await _esperar(0.5)
	for i in 3:
		tela._on_cortar()
		await _esperar(0.35)
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.2)
	await _soltar(tela)
	tela._on_ingrediente("queijo")
	await _soltar(tela)
	var carnes := tela.carnes_prontas()
	if not carnes.is_empty():
		tela._on_carne(carnes[0])
		await _soltar(tela)
	tela._on_ingrediente("alface")
	await _soltar(tela, false)  # um torto, pra mostrar
	tela._on_ingrediente("tomate")
	await _esperar(0.4)
	for i in 3:
		tela._on_cortar()
		await _esperar(0.35)
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.2)
	await _soltar(tela)
	tela._on_pao_cima()
	await _soltar(tela)
	await _esperar(1.4)
	if j.segurando.has("tipo"):
		j.esvaziar_mao()


func _pizza() -> void:
	var forno := loja.colocar_peca({"id": "forno_pizza", "pos": [0.0, 0, 1.5]}) as EstacaoPreparo
	loja.jogador.global_position = Vector3(0.0, 0.05, 2.8)
	loja.jogador.rotation.y = 0.0
	await _esperar(0.5)
	loja.abrir_preparo(forno)
	var tp := loja._tela_aberta as TelaPreparo
	await _esperar(1.0)
	tp._on_prato("pizza_calabresa")
	await _esperar(0.6)
	for c in ["molho_tomate", "mussarela", "calabresa", "cebola_rodela"]:
		tp._on_componente(c)
		await _soltar(tp)
		await _esperar(0.2)
	await _esperar(0.4)
	tp._on_pronto()  # vai pro forno
	# o forno conta os 12 s; aqui acelerado pra caber no vídeo
	for i in 110:
		forno._process(0.075)
		await get_tree().process_frame
	await _esperar(1.6)
	tp._on_tirar()
	await _esperar(1.5)
