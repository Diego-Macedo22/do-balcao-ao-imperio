extends Node
## Fotos dos campeonatos da loja geek, pra olhar antes de mandar.
## xvfb-run ... --fixed-fps 60 res://tests/prints_encontro.tscn -- <pasta> <cartas|tabuleiro|console|pc|mobile|cosplay|colecionadores|telas>

var pasta := ""
var qual := ""
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	qual = a[1]
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	if a.size() > 2:
		Dados.definir_idioma(a[2], false)
	Laboratorio.save = "user://prints_encontro_lab.json"
	RenderingServer.render_loop_enabled = false
	cam = Camera3D.new()
	add_child(cam)
	Laboratorio.comecar("geek")
	Jogo.dia = 5
	if not (Jogo.layout["pecas"] as Array).any(func(p): return p["id"] == Encontro.ESTACAO):
		Jogo.layout["pecas"].append({"id": Encontro.ESTACAO, "pos": [3.0, 0, 3.0]})
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await quadros(30)
	if qual == "telas":
		await telas(l)
	else:
		await partida(l)
	get_tree().quit()


func quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func mirar(alvo: Vector3, de: Vector3) -> void:
	cam.fov = 60
	cam.global_position = alvo + de
	cam.look_at(alvo)
	cam.make_current()


func partida(l: LojaVarejo) -> void:
	Encontro.estado()["marcado"] = {"tipo": qual, "dia": Jogo.dia, "marcou": 4, "lugares": 8, "inscricao": 10, "premio": "trofeu", "divulga": "som", "sorte": 2.0, "tema": "reino"}
	var v := EncontroVivo.abrir(l)
	await quadros(10)
	var x := v.mesas[0]
	mirar(x.global_position + Vector3.UP * 0.7, Vector3(1.8, 1.3, 2.4).rotated(Vector3.UP, x.rotation.y))
	await foto(qual + "_0_marca")
	for m in v.mesas:
		m.montar()
	await quadros(40)
	if qual != "cosplay":
		mirar(x.global_position + Vector3.UP * 0.75, Vector3(0.9, 0.75, 1.0).rotated(Vector3.UP, x.rotation.y))
		await foto(qual + "_1_mesa")
	l.abrir_loja()
	v.comecar()
	l.hud.visible = false
	for p in v.gente:
		p.pressa = 6.0  # a foto não precisa esperar a caminhada
	var t := 0
	while t < 6000 and not (v.fase == "jogando" and (x.prontos() and x.pontos[0] + x.pontos[1] >= 1 or qual == "cosplay" and not x.momento.is_empty() or qual == "colecionadores" and not x.momento.is_empty())):
		l._proximo_cliente = 9999.0
		await quadros(1)
		t += 1
	print("quadros ate jogar: ", t, " fase ", v.fase)
	mirar(x.global_position + Vector3.UP * 0.9, (Vector3(1.5, 0.95, 0.55) if qual != "cosplay" else Vector3(0.3, 0.6, 3.0)).rotated(Vector3.UP, x.rotation.y))
	await foto(qual + "_2_jogo")
	mirar(v.placar.global_position + Vector3.UP * 1.2, Vector3(0.3, 0.3, 2.4))
	await foto(qual + "_3_placar")
	var nota := 0
	while t < 20000 and is_instance_valid(v) and v.fase != "fim":
		l._proximo_cliente = 9999.0
		await quadros(1)
		t += 1
		if l._tela_aberta is TelaMomento:
			var tm := l._tela_aberta as TelaMomento
			if not has_meta("foto_" + tm.tipo) and (tm.tipo != "desempatar" or tm._t > 0.8):
				await quadros(3)
				set_meta("foto_" + tm.tipo, true)
				await foto("%s_4_%s" % [qual, tm.tipo])
			for nome in ["Voltar", "Decorei", "Opcao%d" % tm.certa]:
				var b := tm.conteudo.find_child(nome, true, false) as Button
				if b != null and not b.is_queued_for_deletion():
					b.pressed.emit()
					break
		elif not l.tem_tela_aberta():
			if v.fase == "podio":
				if v._t > 2.6 and not has_meta("podio"):
					set_meta("podio", true)
					mirar(v.campeao.global_position + Vector3.UP * 1.3, -v.campeao.global_basis.z * 3.0 + Vector3(0.3, 0.4, 0))
					await foto(qual + "_5_podio")
				continue
			for m in v.mesas:
				if not m.momento.is_empty():
					if qual == "cosplay" and nota < 3:
						nota += 1
						mirar(x.global_position + Vector3.UP * 0.9, Vector3(0.3, 0.6, 3.0).rotated(Vector3.UP, x.rotation.y))
						await foto("%s_2_desfile%d" % [qual, nota])
					m.interagir(l.jogador)
					break
	await quadros(30)
	await foto(qual + "_6_fim")


func telas(l: LojaVarejo) -> void:
	var t := TelaEncontro.new()
	t.loja = l
	Encontro.estado()["historia"] = [{"tipo": "cartas", "dia": 3, "campeao": "Duda", "animo": 80.0, "n": 8, "lucro": 20.0}]
	l.abrir_tela(t)
	await quadros(20)
	await foto("telas_planejar")
	l.fechar_tela()
	Encontro.estado()["marcado"] = {"tipo": "cosplay", "dia": Jogo.dia + 1, "marcou": 4, "lugares": 8, "inscricao": 10, "premio": "trofeu", "divulga": "som", "sorte": 2.0, "tema": "reino"}
	t = TelaEncontro.new()
	t.loja = l
	l.abrir_tela(t)
	await quadros(20)
	await foto("telas_ver")
	l.fechar_tela()
	l.bancada_servico("campeonato_cartas").abrir(null, {})
	await quadros(20)
	await foto("telas_arena")
