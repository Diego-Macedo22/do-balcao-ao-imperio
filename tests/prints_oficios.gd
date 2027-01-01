extends Node
## Fotos dos ofícios novos (a pechincha, a joalheria e os encontros geek), pra olhar antes de mandar.
## xvfb-run ... res://tests/prints_oficios.tscn -- <pasta> <pechincha|joia|encontro>


var pasta := ""
var robo: RoboOficina


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Laboratorio.save = "user://prints_oficios_lab.json"
	robo = RoboOficina.new()
	add_child(robo)
	RenderingServer.render_loop_enabled = false
	await call(a[1])
	get_tree().quit()


func _loja(ramo: String) -> LojaVarejo:
	Laboratorio.comecar(ramo)
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await robo.q(20)
	return l


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true  # fora das fotos nada é desenhado (precisa de --fixed-fps); tirar se o jogo ganhar partículas de GPU
	for k in 3:
		await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func pechincha() -> void:
	var l := await _loja("roupas")
	l.process_mode = Node.PROCESS_MODE_DISABLED
	Jogo.reputacao = 4.0
	var b := l.bancada_servico()
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var t := Servicos.criar("bolsa_usada", 0.5)
	t["notas"] = ["perfeito"]
	t["raro"] = true
	t["passos"][0][1]["achou"] = 2
	var tela: TelaOficina = b.abrir(null, t)
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	await robo.q(5)
	tela._tirar_palco()
	tela._negociar()
	tela._neg.jeito = "apegado"
	tela._neg.sabe_raro = false
	BalcaoCompra.abrir(tela, tela._neg)
	await robo.espera(0.4)
	await foto("pechincha_1")
	BalcaoCompra.argumentar(tela, "defeito")
	tela._oferecer()
	await robo.espera(0.3)
	await foto("pechincha_2")
	BalcaoCompra.argumentar(tela, "agora")
	BalcaoCompra.contar(tela)
	await robo.espera(0.3)
	await foto("pechincha_3")
	tela._oferta = tela._neg.pede
	tela._oferecer()
	await robo.espera(0.3)
	await foto("pechincha_4")


## O robô joga e a câmera bate de tempos em tempos: cada passo aparece no meio do trabalho e no fim.
## -- <pasta> jogo <ramo> <serviço> [a cada quantos s]
func jogo() -> void:
	var a := OS.get_cmdline_user_args()
	var l := await _loja(a[2])
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var cada := float(a[4]) if a.size() > 4 else 2.5
	for id: String in a[3].split(","):
		var est := Servicos.estacao_de(id)
		var ref := l.bancada_servico("")
		var b := ref if est == "bancada_servico" else l.colocar_peca({"id": est, "pos": [ref.position.x, 0, ref.position.z], "giro": 0}) as BancadaServico
		ref.visible = b == ref
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		robo.tela = b.abrir(null, Servicos.criar(id, 0.3))
		robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
		var n := 0
		var fim := [false]
		_jogar(fim)
		while not fim[0] and n < 40:
			await robo.espera(cada)
			await foto("%s_%02d" % [id, n])
			n += 1
		print(id, ": ", n, " fotos, notas ", robo.tela.trabalho["notas"])
		l.fechar_tela()
		await robo.q(3)
		if b != ref:
			b.get_parent().remove_child(b)
			b.free()


func _jogar(fim: Array) -> void:
	await robo.jogar()
	fim[0] = true


## A joalheria: cada tipo de peça na bandeja, a pechincha de uma falsa e o caderno.
func joia() -> void:
	var l := await _loja("roupas")
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var ref := l.bancada_servico("")
	var b := l.colocar_peca({"id": "est_joias", "pos": [ref.position.x, 0, ref.position.z], "giro": 0}) as BancadaServico
	ref.visible = false
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var tela: TelaOficina
	for tipo: String in ["colar", "relogio", "alianca", "anel"]:
		var t := Servicos.criar("joia_usada", 0.3)
		var j := Joias.sortear(rng, 0.3, tipo)
		if tipo == "anel":
			j.merge({"diz_material": "ouro", "diz_pedra": "rubi", "material": "banhado", "pedra": "vidro_vermelho", "gasto": true, "carimbo": "tremido", "peso": 3.6}, true)
		t["passos"][0][1]["joia"] = j
		tela = b.abrir(null, t)
		tela.process_mode = Node.PROCESS_MODE_ALWAYS
		await robo.q(40)
		var m := tela.palco.mini as MiniAvaliarJoia
		if tipo == "anel":
			robo.tela = tela
			m.ponta = m._moveis["lupa"].position
			m.apertado = true
			m.apertar()
			m.ponta = m._ponto("beira")
			await robo.q(36)
			await foto("joia_lupa")
			m.apertado = false
			m.soltar()
			m._usou = ["lupa", "balanca", "toque"]
			m.confirmar()
			m.escolher(m._ops.find("banhado"))
			m.escolher(m._ops.find("vidro_vermelho"))
			await robo.q(4)
			await foto("joia_valor")
			m.escolher(m._ops.find(Joias.valor(j)))
			await robo.espera(1.6)
			await foto("joia_pechincha")
			BalcaoCompra.argumentar(tela, "falso")
			await robo.espera(0.3)
			await foto("joia_desmascara")
			tela._oferta = tela._neg.pede
			tela._oferecer()
			await robo.espera(0.3)
			tela._lista()
			await robo.espera(0.3)
			await foto("joia_lista")
		else:
			await foto("joia_" + tipo)
			tela.queue_free()
			await robo.q(4)
