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
