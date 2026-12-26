extends Node
## Fotos do mundo vivo: gente com pino, conversa, telas, joguinhos, eventos, figurinha e mapa.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_mundo_vivo.tscn -- pasta parte[,parte] [ramo] [toque]

var pasta := "/tmp"
var ramo := "lanchonete"
var l: Loja


func quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await quadros(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, ramo, nome])
	RenderingServer.render_loop_enabled = false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	if args.size() > 2:
		ramo = args[2]
	Jogo.caminho_save = "user://prints_mundo_%d.json" % OS.get_process_id()
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.controles_toque = 1 if args.has("toque") else 0
	RenderingServer.render_loop_enabled = false
	Jogo.novo_jogo("mina", false, ramo, {"preparo": "pronta"})
	Jogo.dia = 3
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 2450.0
	Jogo.nivel = 4
	Jogo.xp = Jogo.xp_do_nivel(4) + 40
	Jogo.dicas_vistas["mundo_vivo"] = true
	l = Negocio.nova_loja()
	add_child(l)
	await quadros(40)
	Missoes.estado()["evento"] = {"dia": 3, "id": "", "hora": 0.0, "fim": true}
	for p in args[1].split(","):
		await call("_" + p)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


## O jogador em `de` olhando pra `alvo`.
func olhar(de: Vector3, alvo: Vector3) -> void:
	l.jogador.global_position = de + Vector3(0, 0.1, 0)
	l.jogador.velocity = Vector3.ZERO
	var d := alvo - de
	l.jogador.rotation.y = atan2(-d.x, -d.z)
	l.jogador.camera.rotation.x = atan2(alvo.y - de.y - 1.5, Vector2(d.x, d.z).length())
	l.mundo_vivo.passo(0.25)
	await quadros(20)


func _coisa(papel: String) -> CoisaMissao:
	for k: String in l.mundo_vivo._coisas:
		if k.begins_with(papel + ":"):
			return l.mundo_vivo._coisas[k]
	return null


func de_frente(c: Node3D, giro: float, longe: float) -> Vector3:
	return c.global_position + Vector3(0, 0, longe).rotated(Vector3.UP, giro)


func _npc() -> void:
	l.mundo_vivo.passo(0.25)
	var c := _coisa("oferta")
	await olhar(de_frente(c, Missoes.giro(c.p), 2.6), c.global_position + Vector3(0, 1.4, 0))
	await foto("npc_perto")
	await olhar(de_frente(c, Missoes.giro(c.p), 16.0), c.global_position + Vector3(0, 1.4, 0))
	await foto("npc_longe")
	l.mundo_vivo.falar_com(c)
	await quadros(30)
	await foto("conversa")
	l.fechar_tela()


func _missoes() -> void:
	for id: String in Missoes.dados()["missoes"]:
		if Missoes.vale_aqui(Missoes.def(id)["ramos"]) and Missoes.ativas().size() < 2 and Missoes.def(id)["obj"]["tipo"] in ["atender", "vender", "entrega"]:
			CmdMundoVivo.iniciar(l, id)
	for k in 3:
		Missoes.contar("atender", {"nota": 5.0})
	for f in ["fonte", "farmacia", "shopping", "quadra", "mercado", "japonesa", "torre", "volei"]:
		Missoes.ganhar_figurinha(f)
	await quadros(300)
	l.mundo_vivo.passo(0.25)
	await quadros(5)
	await foto("hud")
	for a in ["missoes", "hoje", "album"]:
		TelaMissoes.aba = a
		l.mundo_vivo.abrir_missoes()
		await quadros(30)
		await foto("tela_" + a)
		l.fechar_tela()
		await quadros(2)


func _jogos() -> void:
	for m in ["setas", "bomba", "chaves"]:
		var t := TelaDesafio.new()
		t.loja = l
		t.modo = m
		t.nome = Dados.t("mv_ev_queda_luz") if m == "chaves" else Missoes.titulo("fonte_cheia" if Missoes.def("fonte_cheia") != {} else Missoes.dados()["missoes"].keys()[0])
		l.abrir_tela(t)
		await quadros(45)
		if m == "setas":
			t._apertou(t.ordem[0])
		elif m == "bomba":
			t.segurar(true)
			await quadros(40)
		await foto("jogo_" + m)
		l.fechar_tela()
		await quadros(2)


var _nome_alvo := ""


## Quem o jogador mirava quando sumiu (diagnóstico).
func _process(_d: float) -> void:
	if l == null or l.jogador == null:
		return
	if is_instance_valid(l.jogador.alvo):
		_nome_alvo = str(l.jogador.alvo) + " " + str(l.get_path_to(l.jogador.alvo))
	elif _nome_alvo != "" and l.jogador.acao_atual != "":
		print("SUMIU NA MIRA: ", _nome_alvo, " tela ", l.tem_tela_aberta(), " quadro ", Engine.get_process_frames())
		_nome_alvo = ""


func _eventos() -> void:
	Jogo.fase = "aberta"
	l._proximo_cliente = 9999.0
	for id: String in Missoes.dados()["eventos"]:
		olhar(l.porta_entrada + Vector3(0, 0, -0.3), Vector3(0, 1.2, 0))
		l.mundo_vivo.comecar_evento(id)
		var e := l.mundo_vivo.evento
		for k in 24:
			l.mundo_vivo.passo(0.25)
			await quadros(15)
			if id in ["cachorro", "moedas"] and k > 9:
				break
		var alvo: Variant = e.alvo()
		if alvo != null:
			var q := alvo as Vector3
			var de := l.porta_entrada
			if id == "queda_luz":
				de = q + (e._caixa as Node3D).global_basis.z * 2.2
			elif id in ["feira", "desafio_rua"]:
				de = q + Vector3(0.6, 0, 3.4)
			elif id == "influenciador":
				de = q + (e._pessoa as Node3D).global_basis.z * 2.4
			else:
				de = q + (Vector3(0, 0, 0.5) - q).limit_length(2.8)  # do meio do salão
			de.y = 0.0
			await olhar(de, q + Vector3(0, 1.1 if not id in ["queda_luz", "cachorro", "moedas"] else 0.2, 0))
		await foto("ev_" + id)
		if id == "feira":
			e._abrir()
			await quadros(30)
			await foto("ev_feira_tela")
			l.fechar_tela()
		l.mundo_vivo.terminar_evento(false)
		await quadros(80)


func _coisas() -> void:
	for id: String in Missoes.dados()["missoes"]:
		if Missoes.vale_aqui(Missoes.def(id)["ramos"]) and Missoes.def(id)["obj"].get("coisa", "") == "gato":
			CmdMundoVivo.iniciar(l, id)
			await quadros(3)
			l.mundo_vivo.passo(0.25)
			var c := _coisa("coisa")
			await olhar(de_frente(c, Missoes.giro(c.p), 3.0), c.global_position + Vector3(0, 0.4, 0))
			await foto("gato")
			await olhar(de_frente(c, Missoes.giro(c.p), 14.0), c.global_position + Vector3(0, 1.4, 0))
			await foto("gato_longe")
			Missoes.desistir(id)
			break
	for id: String in Missoes.dados()["missoes"]:
		if Missoes.def(id)["obj"]["tipo"] == "foto" and Missoes.vale_aqui(Missoes.def(id)["ramos"]):
			CmdMundoVivo.iniciar(l, id)
			await quadros(3)
			l.mundo_vivo.passo(0.25)
			var c := _coisa("foto")
			await olhar(de_frente(c, Missoes.giro(c.p), 6.0), c.global_position + Vector3(0, 1.4, 0))
			await foto("lugar_foto")
			RenderingServer.render_loop_enabled = true
			l.mundo_vivo.tirar_foto(id)
			await quadros(50)
			await foto("polaroide")
			break


func _mapa() -> void:
	l.mundo_vivo.passo(0.25)
	var t := TelaMapa.new()
	t.loja = l
	RenderingServer.render_loop_enabled = true
	l.abrir_tela(t)
	await quadros(2)
	await foto("mapa")
	l.fechar_tela()


## A mesma vista com a luz e sem ela.
func _luz() -> void:
	Jogo.fase = "aberta"
	l._proximo_cliente = 9999.0
	await olhar(l.porta_entrada + Vector3(0, 0, -0.3), Vector3(0, 1.2, 0))
	await foto("luz_antes")
	l.mundo_vivo.comecar_evento("queda_luz")
	await quadros(20)
	await foto("luz_sem")
	await quadros(60)
	await foto("luz_sem2")
	print("acesas ", l._luzes_acesas, " escuro ", l.ceu.escuro, " energia ", l.ceu._ambiente.ambient_light_energy)


func _fig() -> void:
	var f := Missoes.lugar(Missoes.pontos()["figurinhas"]["parquinho"])
	await olhar(f + Vector3(0, 0, 4.0), f + Vector3(0, 0.75, 0))
	(l.mundo_vivo._figs["parquinho"] as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
	(l.mundo_vivo._figs["parquinho"] as Node3D).rotation.y = 0.35
	await foto("figurinha")
