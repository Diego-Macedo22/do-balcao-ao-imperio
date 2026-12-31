extends Node
## Fotos da empresa de correios.
## xvfb-run -a godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_correios.tscn -- pasta parte[,parte]
## Partes: salao, minis, cliente, equipe, van, entrega, app, moveis, portes, mesa, carga, especiais, rastreio

var pasta := "/tmp"
var loja: LojaCorreios
var cam: Camera3D


func quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await quadros(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/cor_%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false
	print("foto ", nome, " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triângulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	Jogo.caminho_save = "user://prints_correios.json"
	Laboratorio.save = "user://prints_correios_lab.json"
	Dados.config["tutorial"] = false
	if not args.has("cidade"):
		Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	RenderingServer.render_loop_enabled = false
	for p in args[1].split(","):
		await _abrir()
		await call("_" + p)
		remove_child(loja)
		loja.free()
		Laboratorio.sair()
		await quadros(3)
	get_tree().quit()


func _abrir() -> void:
	Laboratorio.comecar("correios")
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	await quadros(260)  # a faixa do dia sobe e o confete assenta


func _olhar(de: Vector3, para: Vector3, fov := 60.0) -> void:
	if not is_instance_valid(cam):
		cam = Camera3D.new()
		loja.add_child(cam)
	cam.global_position = de
	cam.look_at(para)
	cam.fov = fov
	cam.current = true


func _soltar_camera() -> void:
	if is_instance_valid(cam):
		cam.free()
	loja.jogador.camera.current = true


func _salao() -> void:
	CmdCorreios.encher(loja._rng, 3)
	for c in ["livros", "violao"]:
		loja.por_no_balcao(Correio.receber(Correio.sortear(loja._rng, c)), loja.balcao_de(null))
	var i := 0
	for p in Correio.em("chao").filter(func(x): return x["etapa"] == "chegada"):
		loja.com_papel("retirada")[0].guardar(p, i * 2 + 1)
		i += 1
	await quadros(60)
	_olhar(Vector3(2.9, 2.5, 6.4), Vector3(-0.6, 0.5, -1.5), 68.0)
	await foto("salao")
	_olhar(Vector3(1.6, 1.9, 0.6), Vector3(-1.2, 0.6, -3.6), 62.0)
	await foto("fundo")
	_olhar(Vector3(1.4, 1.35, 0.1), Vector3(4.3, 0.8, 0.1), 60.0)
	await foto("estante")
	_olhar(Vector3(3.5, 2.6, 17.5), Vector3(0.6, 1.4, 7.0), 62.0)
	await foto("fachada")


func _minis() -> void:
	var j := loja.jogador
	loja.proximo_motivo = "enviar"
	loja.proximo_conteudo = "bule"
	loja.proximo_destino = "serra"
	loja._novo_cliente()
	var c := loja.clientes[-1] as ClienteCorreios
	for k in 1500:
		if c.estado == "caixa" and c.chegou():
			break
		await quadros(1)
	await quadros(40)
	c.interagir(j)
	await quadros(50)
	await foto("mini_pesar")
	var m: MiniCorreio = loja._tela_aberta.palco.mini
	m.ponta = m.centro() + MiniPesar.PRATO
	m._pegou = "coisa"
	m.soltar()
	await quadros(40)
	await foto("mini_pesar2")
	loja._tela_aberta.passos = ["medir"]
	loja._tela_aberta._seguir()
	await quadros(40)
	await foto("mini_medir")
	loja._tela_aberta.fechar()
	await quadros(40)
	var p := Correio.receber(c.pacote)
	loja.pegar_pacote(j, p)
	var mesa: MesaEmbalar = loja.com_papel("embalar")[0]
	mesa.interagir(j)
	for passo in ["caixa", "bolha", "fita", "carimbo"]:
		await quadros(50)
		await foto("mini_" + passo)
		var t: TelaCorreio = loja._tela_aberta
		if passo == "caixa":
			t.fez["caixa"] = p["tam"]
		t.notas.append("bom")
		if passo != "carimbo":
			t._seguir()


## Os passos novos da mesa: conferir a etiqueta e escolher o enchimento.
func _mesa() -> void:
	var j := loja.jogador
	Jogo.nivel = 8
	Jogo.xp = Jogo.xp_do_nivel(8)
	var mesa: MesaEmbalar = loja.com_papel("embalar")[0]
	var p := Correio.receber(Correio.sortear(loja._rng, "cacto", "serra"))
	p["duvida"] = true
	p["erro"] = "num"
	loja.pegar_pacote(j, p)
	mesa.interagir(j)
	var t: TelaCorreio = loja._tela_aberta
	t.passos = ["bolha"]
	t.fez["caixa"] = p["tam"]
	for q in ["", "bolha", "papel", "flocos"]:
		t.notas.clear()
		t._seguir()
		while not (t.palco != null and t.palco.mini is MiniBolha and (t.palco.mini as MiniBolha).qual == ""):
			await quadros(1)
		await quadros(50)
		var m: MiniBolha = t.palco.mini
		if q == "":
			await foto("mini_enchimento")
		else:
			m._pegou = q
			m.ponta = m._no.position
			m.soltar()
			if q == "papel":
				for k in 3:
					m.apertado = true
					m.ponta = m._cantos[k][0]
					m.andar(0.02)
			if q == "flocos":
				for k in 18:
					m.apertado = true
					m.andar(0.05)
			m.apertado = false
			await quadros(30)
			await foto("mini_enc_" + q)
	t.passos = ["etiqueta"]
	t.notas.clear()
	t._seguir()
	await quadros(60)
	await foto("mini_etiqueta")
	var e: MiniEtiqueta = t.palco.mini
	e.ponta = e._linhas[e.linha_errada()][0]
	e.apertar()
	await quadros(30)
	await foto("mini_etiqueta2")


## Despacho com rotas e o quebra-cabeça da carga.
func _carga() -> void:
	Jogo.nivel = 8
	Jogo.xp = Jogo.xp_do_nivel(8)
	Correio.estado()["cargas"] = 6
	for p in Correio.em("van"):
		Correio.tirar(p)
	var ds := ["serra", "capital", "litoral"]
	for i in 9:
		var p := Correio.receber(Correio.sortear(loja._rng, ["bule", "livros", "urso", "cacto", "violao", "meias", "queijo", "globo", "patins"][i], ds[i % 3]))
		Correio.embalar(p, p["tam"], p["fragil"], "bom", p["destino"])
		Correio.por(p, "van", p["destino"])
	loja.van.interagir(loja.jogador)
	await quadros(60)
	await foto("despacho")
	loja.arrumar_carga(loja.van)
	await quadros(70)
	await foto("mini_carga")
	var m: MiniCarga = loja._tela_aberta.palco.mini
	for k in mini(5, m.solucao.size()):
		var g := m.gesto()
		m.ponta = g[0]
		m.apertar()
		m.ponta = g[1]
		m.soltar()
	var b: MiniCarga.Bloco = m.blocos.filter(func(x): return x.pos.x < 0)[0]
	m.ponta = b.casa
	m.apertar()
	m.ponta = m._canto(0, 2)
	m.soltar()
	await quadros(30)
	await foto("mini_carga2")


## As encomendas especiais: na loja e nos trabalhos delas.
func _especiais() -> void:
	Jogo.nivel = 8
	Jogo.xp = Jogo.xp_do_nivel(8)
	var i := 0
	for c in ["caracol", "sorvete", "tapete", "mala"]:
		for pronto in [false, true]:
			var p := Correio.receber(Correio.sortear(loja._rng, c, "serra"))
			if pronto:
				Correio.embalar(p, p["tam"], false, "bom", "serra")
			Correio.por(p, "chao", "", Vector3(-1.2 + 1.15 * (i / 2), 0, 3.4 + 0.75 * (i % 2)))
			i += 1
	await quadros(40)
	_olhar(Vector3(0.6, 1.9, 6.3), Vector3(0.5, 0.0, 3.5), 50.0)
	await foto("especiais")
	_soltar_camera()
	for q in [["furos", "caracol"], ["gelo", "sorvete"], ["lacre", "mala"], ["carimbo", "tapete"], ["pesar", "tapete"], ["medir", "mala"]]:
		var t := TelaCorreio.new()
		t.loja = loja
		t.movel = loja.com_papel("embalar")[0] if not q[0] in TelaCorreio.DO_BALCAO else loja.balcao_de(null).palco_movel()
		t.pacote = Correio.sortear(loja._rng, q[1], "serra")
		t.passos = [q[0]]
		t.ao_fim = func(_f: Dictionary, _n: Array): pass
		loja.abrir_tela(t)
		await quadros(50)
		var m := t.palco.mini
		if m is MiniFuros:
			for k in 3:
				if not m.gesto().is_empty():
					m.ponta = m.gesto()[0]
					m.apertar()
				await quadros(20)
		elif m is MiniGelo:
			for k in 2:
				m.ponta = m.gesto()[0]
				m.apertar()
				m.ponta = m.gesto()[1]
				m.soltar()
			await quadros(20)
		elif m is MiniLacre:
			for k in 40:
				m.apertado = true
				m.andar(0.045)
			m.apertado = false
			m.soltar()
			await quadros(40)
		await foto("mini_%s_%s" % q)
		t.fechar()
		await quadros(40)


func _rastreio() -> void:
	Jogo.nivel = 8
	Jogo.xp = Jogo.xp_do_nivel(8)
	for k in 5:
		var p := Correio.receber(Correio.sortear(loja._rng, "", ["serra", "capital"][k % 2]))
		Correio.embalar(p, p["tam"], p["fragil"], "bom", p["destino"])
		Correio.por(p, "van", p["destino"])
	Correio.despachar()
	loja.proximo_motivo = "rastrear"
	loja._novo_cliente()
	var c := loja.clientes[-1] as ClienteCorreios
	for k in 1500:
		if c.estado == "caixa" and c.chegou():
			break
		await quadros(1)
	loja.rastrear(c)
	await quadros(30)
	var t := loja._tela_aberta as TelaRastreio
	t._abrir_ficha(c.pacote)
	await quadros(20)
	await foto("rastreio")


func _cliente() -> void:
	var j := loja.jogador
	for q in [["enviar", "gnomo"], ["enviar", "violao"], ["enviar", "cacto"], ["retirar", ""]]:
		loja.proximo_motivo = q[0]
		loja.proximo_conteudo = q[1]
		loja._novo_cliente()
		await quadros(80)
	await quadros(200)
	_olhar(Vector3(-1.4, 1.7, -0.5), Vector3(0.9, 0.8, 3.0), 62.0)
	await foto("fila")
	_soltar_camera()
	var p := Correio.receber(Correio.sortear(loja._rng, "urso", "capital"))
	Correio.embalar(p, "m", false, "bom", "capital")
	loja.pegar_pacote(j, p)
	j.global_position = Vector3(1.6, 0.05, -1.4)
	j.rotation.y = 0.0
	await quadros(30)
	await foto("na_mao")
	j.esvaziar_mao()
	Correio.por(p, "gaiola", "capital")
	await quadros(20)
	loja.gaiola_de("capital").interagir(j)
	await quadros(10)
	await foto("malote")


func _equipe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for c in ["atendente", "separador", "separador", "carteiro"]:
		var f := Jogo.gerar_candidato(rng, c)
		Jogo.funcionarios.append(f)
		loja._criar_funcionario(f)
	for c in ["livros", "queijo", "globo"]:
		loja.por_no_balcao(Correio.receber(Correio.sortear(loja._rng, c)), loja.balcao_de(null))
	CmdCorreios.encher(loja._rng, 3)
	loja._novo_cliente()
	for k in 5:
		await quadros(150)
		_olhar(Vector3(2.6, 2.7, 2.4), Vector3(-1.0, 0.4, -1.6), 66.0)
		await foto("equipe%d" % k)


func _van() -> void:
	CmdCorreios.encher(loja._rng, 4)
	for p in Correio.em("gaiola").slice(0, 9):
		Correio.por(p, "van", str(p["lugar"]))
	await quadros(40)
	_olhar(Vector3(1.6, 1.9, 10.6), Vector3(5.4, 0.4, 13.8), 58.0)
	await foto("van")
	_olhar(Vector3(8.6, 1.5, 10.6), Vector3(4.4, 0.5, 13.2), 58.0)
	await foto("van2")
	Correio.estado()["veiculo"] = "furgao"
	await quadros(40)
	await foto("furgao")


func _entrega() -> void:
	CmdCorreios.encher(loja._rng, 3)
	loja.gaiola_de("bairro").interagir(loja.jogador)
	await quadros(10)
	var no := loja.entrega_local.mais_perto()
	loja.jogador.global_position = no.global_position + Vector3(0.4, 0.1, 4.0)
	loja.jogador.rotation.y = 0.0
	await quadros(60)
	await foto("entrega")
	for x in no.get_children():
		if x is PontoToque:
			x.interagir(loja.jogador)
			break
	await quadros(25)
	await foto("entrega2")


func _app() -> void:
	loja.abrir_computador("correio")
	await quadros(40)
	await foto("app")


func _moveis() -> void:
	loja.jogador.global_position = Vector3(-7, 0.05, 11)
	var i := 0
	for id in ["balcao_postal", "mesa_embalar", "gaiola_postal", "estante_retirada", "esteira_postal", "balanca_postal", "pombo_ligeiro"]:
		var o := loja.colocar_peca({"id": id, "pos": [-3.6 + (i % 4) * 2.4, 40.0, 20.0 + (i / 4) * 2.4]})
		o.position.y = 40.0
		i += 1
	var k := 0
	for t in ["pacote_p", "pacote_m", "pacote_g", "aberta_p", "aberta_m", "aberta_g", "malote", "bolsa_carteiro"] + Correio.cfg()["conteudos"].keys().map(func(c): return "coisa_" + str(c)) + ["caixa_envio_m", "rolo_bolha", "rolo_fita", "rolo_presente", "lata_barbante", "bloco_envelopes", "cartao_postal", "cartela_selos", "caneta_pombo"]:
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloMercadoria.malha_tipo(t, Correio.PAPELAO, Color("#159A8C"))
		loja.add_child(mi)
		mi.position = Vector3(-3.6 + (k % 9) * 0.62, 40.0, 25.0 + (k / 9) * 0.7)
		k += 1
	await quadros(20)
	_olhar(Vector3(0, 43.6, 26.2), Vector3(0, 40.2, 21.0), 58.0)
	await foto("moveis")
	_olhar(Vector3(-1.1, 41.9, 28.6), Vector3(-1.1, 40.1, 25.8), 60.0)
	await foto("coisas")


## Os dois portes maiores, abertos num terreno da cidade.
func _portes() -> void:
	for porte in ["cor_avenida", "cor_central"]:
		remove_child(loja)
		loja.free()
		Laboratorio.sair()
		Jogo.novo_jogo("mina")
		Jogo.nivel = 12
		Jogo.dinheiro = 50000.0
		var id: String = Imperio.terrenos().keys()[0]
		Imperio.meus_terrenos()[id] = {"dia": 1, "preco": 1000.0, "obra": {"porte": porte, "comecou": 1, "pronto": 1}}
		Imperio.inaugurar(id)
		Imperio.trocar(id)
		loja = Negocio.nova_loja() as LojaCorreios
		add_child(loja)
		loja.abrir_loja()
		await quadros(260)
		CmdCorreios.encher(loja._rng, 3)
		await quadros(30)
		_olhar(Vector3(3.0, 2.5, 6.3), Vector3(-1.0, 0.4, -2.0), 78.0)
		await foto(porte + "_salao")
		_olhar(Vector3(1.0, 3.0, 20.5), Vector3(0.0, 1.6, 7.0), 66.0)
		await foto(porte + "_fachada")
