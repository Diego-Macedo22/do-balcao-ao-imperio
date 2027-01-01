extends Node
## Fotos do cabeleireiro: xvfb-run -a godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_palco.tscn -- <pasta> <serviço|modelo|semente|feitos>...

var pasta := ""
var loja: LojaVarejo
var robo: RoboOficina


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	RenderingServer.render_loop_enabled = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Laboratorio.save = "user://prints_palco_lab.json"
	Laboratorio.comecar("salao")
	Jogo.layout["pecas"] = (Dados.layout_inicial("salao")["plantas"][2] as Array).duplicate(true)
	Jogo.layout["ampliacao"] = 2
	loja = Negocio.nova_loja() as LojaVarejo
	add_child(loja)
	robo = RoboOficina.new()
	add_child(robo)
	await robo.q(20)
	for s in a.slice(1):
		await um(s.split("|"))
	get_tree().quit()


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await robo.q(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func um(s: PackedStringArray) -> void:
	var id := s[0]
	var modelo := s[1]
	Servicos.estado()["feitos"] = {"corte_cabelo": int(s[3]) if s.size() > 3 else 0}
	var b := loja.bancada_servico(id)
	var corpo := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6))
	var t0 := Time.get_ticks_usec()
	var ped := PedidoCabelo.novo(id, corpo, modelo, int(s[2]))
	print(id, " ", ped["estilo"], " ", ped["tinta"], " ", ped["onde"], " pedido em ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	corpo.free()
	var t := b.abrir(null, Servicos.criar(id))
	await robo.q(2)
	t.cabelo.sair()
	t.trabalho["cabelo"] = ped
	t.cabelo = PalcoCabelo.new()
	t.cabelo.iniciar(t, b, ped, t._camera, null)
	t.cabelo.acabou.connect(t._passou)
	robo.tela = t
	await robo.espera(1.6)
	await foto("%s_0" % id)
	var r := RoboCabelo.new(robo, t.cabelo)
	var ja := ""
	var n := 1
	var t1 := Engine.get_process_frames()
	while r.vivo():
		var f := PedidoCabelo.falta(t.cabelo.cabelo, ped)
		if f.is_empty() or Engine.get_process_frames() - t1 > 60 * 110:
			print("  fim: ", f.get("passo", "tudo certo"), " ", (f.get("pontos", []) as Variant).size(), " em ", (Engine.get_process_frames() - t1) / 60, " s ", r.passos)
			break
		if f["passo"] != ja:
			ja = f["passo"]
			if f["ferramenta"] != t.cabelo.ferramenta:
				await r.clicar(t.cabelo._botoes[f["ferramenta"]])
			await r.passo()
			robo.botao(f["passo"] != "prender")
			await robo.q(3)
			await foto("%s_%d_%s" % [id + s[1].right(3), n, ja])
			robo.botao(false)
			n += 1
		else:
			await r.passo()
	await robo.q(30)
	await foto("%s_%d_pronto" % [id, n])
	print("  satisfação ", t.cabelo.satisfacao(), " ", PedidoCabelo.notas(t.cabelo.cabelo, ped))
	t.cabelo.terminar(t.cabelo.satisfacao())
	await robo.espera(2.6)
	await foto("%s_fim" % id)
	await robo.espera(2.0)
	await foto("%s_resultado" % id)
	loja.fechar_tela()
	await robo.q(10)
