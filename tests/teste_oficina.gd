extends Node
## A bancada de serviço de ponta a ponta: cada serviço de cada ramo jogado com o mouse, cliente que traz, espera, paga e sai, usado
## examinado e negociado, encomendas do dia, prática e save.
## godot --headless --fixed-fps 60 --path . res://tests/teste_oficina.tscn [-- <ramo> [facil|mestre]|regras|cliente]
## (com --fixed-fps cada quadro vale 1/60 s e a máquina corre o que puder: o robô joga umas 10 vezes mais depressa)

var ok := 0
var falhas := 0
var robo: RoboOficina


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://teste_oficina_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://teste_oficina_lab_%d.json" % OS.get_process_id()
	Engine.max_fps = 0
	robo = RoboOficina.new()
	add_child(robo)
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args.has("regras"):
		_regras()
	if args.is_empty() or args.has("cliente"):
		await _cliente()
	if args.is_empty() or args.has("banquetas"):
		await _banquetas()
	if args.is_empty() or args.has("fantasia"):
		await _fantasia()
	if args.is_empty() or args.has("vitrine"):
		await _vitrine()
	for ramo in ["esportes", "tecnologia", "geek", "roupas", "salao"]:
		if args.has(ramo) or (args.is_empty() and Negocio.todos().has(ramo)):
			await _servicos(ramo)
	for a in [Jogo.caminho_save, Laboratorio.save]:
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(a)
	print("%d/%d checagens da bancada passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _loja(ramo: String) -> LojaVarejo:
	Laboratorio.comecar(ramo)
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await robo.q(4)
	return l


func _servicos(ramo: String) -> void:
	var l := await _loja(ramo)
	var b := l.bancada_servico()
	checar(b != null, ramo + ": a loja já vem com a bancada")
	if b == null:
		l.free()
		return
	var so := OS.get_cmdline_user_args()
	l.process_mode = Node.PROCESS_MODE_DISABLED  # só a bancada anda: o teste termina em bem menos tempo
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var balcao := b
	for id: String in Servicos.do_ramo(ramo).keys().filter(func(i): return not so.has("so") or so.has(i)):
		var est := Servicos.estacao_de(id)
		b = balcao
		if est != "bancada_servico":  # a estação dela, montada no lugar da bancada
			b = l.colocar_peca({"id": est, "pos": [balcao.position.x, 0, balcao.position.z], "giro": 0}) as BancadaServico
			checar(b != null and b.estacao() == est, "%s: a %s monta" % [id, est])
			b.process_mode = Node.PROCESS_MODE_ALWAYS
		for d in ([0.0] if OS.get_cmdline_user_args().has("facil") else ([1.0] if OS.get_cmdline_user_args().has("mestre") else [0.0, 1.0])):
			var t := Servicos.criar(id, d)
			for p: Array in t["passos"]:
				for c: String in ([str(p[1]["conjunto"])] if p[1].has("conjunto") else []):
					checar(not MontagemOficina.conjunto(c)["pecas"].is_empty(), "%s: conjunto %s existe" % [id, c])
			for k in ["", "_desc"]:
				checar(Dados.textos.has("sv_%s%s" % [id, k]), "texto sv_%s%s" % [id, k])
			var antes := Servicos.feitos(id)
			var q0 := Engine.get_process_frames()
			robo.tela = b.abrir(null, t)
			robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
			var fim: bool = await robo.jogar()
			print("  %s dif %.0f: %s em %.1f s, notas %s" % [id, d, "ok" if fim else "PAROU", (Engine.get_process_frames() - q0) / 60.0, t["notas"]])
			checar(fim, "%s (%s): chega ao fim%s" % [id, "fácil" if d == 0.0 else "mestre", "" if robo.falhou == "" else ", parou em " + robo.falhou])
			if not fim:
				robo.falhou = ""
				l.fechar_tela()
				continue
			if d == 0.0:
				checar(MiniJogo.NOTAS.find(Servicos.nota(t)) >= 1 and not (t["notas"] as Array).has("torto"), "%s: jogando bem, nota boa (%s %s)" % [id, Servicos.nota(t), t["notas"]])
			if Servicos.servico(id)["quem"] == "usado":
				checar(robo.tela._neg != null, id + ": chega na negociação")
				robo.tela._oferta = robo.tela._neg.pede
				robo.tela._oferecer()
			checar(Servicos.feitos(id) == antes + 1, id + ": conta na prática")
			l.fechar_tela()
			await robo.q(2)
			checar(get_viewport().get_camera_3d() != null and b.find_children("*", "MiniJogo", true, false).filter(func(x): return not x.is_queued_for_deletion()).is_empty(), id + ": limpa a bancada")
		if b != balcao:
			b.get_parent().remove_child(b)
			b.free()
	remove_child(l)
	l.free()
	Laboratorio.sair()


## No dia especial a rua vem a caráter e a testeira ganha bandeirinhas; em dia comum, não.
func _fantasia() -> void:
	var eventos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/eventos.json"))
	var sem := []
	for r: String in eventos:
		if eventos[r] is Array:
			sem.append_array((eventos[r] as Array).map(func(e): return e["id"]).filter(func(i): return not Fantasia.DO_DIA.has(i) or not Fantasia.CORES.has(i)))
	checar(sem.is_empty(), "todo dia especial tem fantasia e cor %s" % [sem])
	for dia: Array in Fantasia.DO_DIA.values():
		for id: String in dia:
			for tipo in ["personagem", "personagem_sentado"]:
				var c := Visuais.modelo(tipo, "cliente_normal", "", Vector3(0.6, 1.6, 0.6))
				RoupaGrupo.vestir(c, {"chapeu" if id in ["cartola", "coco"] else "fantasia": id, "cor": "#8E4FC2"})
				var n := c.find_child("RoupaGrupo", true, false)
				if n == null or n.find_children("*", "MeshInstance3D", true, false).size() < 2:
					sem.append("%s %s" % [id, tipo])
				c.free()
	checar(sem.is_empty(), "todas se vestem, em pé e sentado %s" % [sem])
	var l := await _loja("geek")
	Jogo.layout["pecas"].append({"id": "est_costura", "pos": [0, 0, 0], "giro": 0})
	for id in ["est_campeonato", "est_pintura", "est_cartas"]:
		Jogo.layout["pecas"].append({"id": id, "pos": [0, 0, 0], "giro": 0})
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var viu := {}
	for d in range(3, 40):
		Jogo.dia = d
		var hoje := EventosRamo.hoje()
		var n := 0
		for k in 60:
			var v := Fantasia.sortear(rng)
			n += int(not v.is_empty())
		if hoje.is_empty():
			checar(n == 0 and Fantasia.bandeirinhas().is_empty(), "dia %d comum: ninguém fantasiado" % d)
		elif not viu.has(hoje["id"]):
			viu[hoje["id"]] = true
			checar(n > 22 and n < 50 and Fantasia.bandeirinhas().size() == 2, "%s: %d de 60 a caráter" % [hoje["id"], n])
			Varal.atualizar(l)
			checar(l.get_node_or_null("Varal") != null, "%s: bandeirinhas na testeira" % hoje["id"])
	checar(viu.size() >= 3, "vários dias especiais em cinco semanas: %s" % [viu.keys()])
	remove_child(l)
	l.free()
	Laboratorio.sair()


## A vitrine da semana: montada, aparece no palco, puxa só o setor dela, tem prazo e some com o móvel.
func _vitrine() -> void:
	for ramo in ["roupas", "geek"]:
		var l := await _loja(ramo)
		var balcao := l.bancada_servico()
		var ficha := {"id": VitrineTema.ESTACAO, "pos": [balcao.position.x, 0, balcao.position.z], "giro": 0}
		Jogo.layout["pecas"].append(ficha)
		var b := l.colocar_peca(ficha) as BancadaServico
		checar(VitrineTema.atual().is_empty() and VitrineTema.setores().size() >= 1, ramo + ": palco vazio, com setor pra escolher")
		b._mostrar_vitrine()
		checar(b._placa.text != "" and b._palco == null, ramo + ": o palco vazio pede uma vitrine")
		b.abrir(null)
		var t := l._tela_aberta as TelaOficina
		checar(t.find_child("Fazer_" + VitrineTema.SERVICO, true, false) != null, ramo + ": o cartão da vitrine está na tela")
		l.fechar_tela()
		var antes := {}
		for s: String in VitrineTema.setores():
			antes[s] = EventosRamo.puxa(s)
		robo.tela = b.abrir(null, Servicos.criar(VitrineTema.SERVICO, 0.0))
		checar(await robo.jogar(), ramo + ": vitrine montada")
		l.fechar_tela()
		await robo.q(3)
		var v := VitrineTema.atual()
		checar(not v.is_empty() and (v["itens"] as Array).size() == 5 and v["nota"] == "perfeito", "%s: em cartaz, com cinco produtos (%s)" % [ramo, v.get("nota", "nada")])
		b._mostrar_vitrine()
		checar(b._palco != null and b._palco.get_child_count() == 5 and b._placa.text == "", ramo + ": e aparece em cima do palco")
		checar(antes.keys().all(func(s): return is_equal_approx(EventosRamo.puxa(s), antes[s] * (VitrineTema.PUXA["perfeito"] if s == v["setor"] else 1.0))), ramo + ": só o setor dela chama mais gente")
		checar(Array(v["itens"]).all(func(i): return Mercadoria.produto(i[0])["setor"] == v["setor"]), ramo + ": os produtos são do setor")
		var copia: Dictionary = JSON.parse_string(JSON.stringify(Jogo.extras))
		checar(int(copia["oficina"]["vitrines"][str(Imperio.atual())]["ate"]) == int(v["ate"]), ramo + ": vai pro save")
		var n := VitrineTema.faltam()
		Jogo.dia += n - 1
		checar(n == VitrineTema.DURA["perfeito"] and VitrineTema.faltam() == 1, ramo + ": no último dia ainda vale")
		Jogo.dia += 1
		b._mostrar_vitrine()
		checar(VitrineTema.atual().is_empty() and b._palco == null and EventosRamo.puxa(str(v["setor"])) <= EventosRamo.PUXA_MODA * EventosRamo.PUXA_DIA, ramo + ": depois sai de cartaz")
		remove_child(l)
		l.free()
		Laboratorio.sair()


func _cliente() -> void:
	var l := await _loja("esportes")
	Jogo.funcionarios.clear()
	l.abrir_loja()
	for quem in ["limpar_tenis", "skate_usado"]:
		CmdOficina.chamar(l, quem)
		var c := l.clientes[-1] as ClienteServico
		checar(c != null and c.servico == quem, quem + ": entra um cliente de bancada")
		for k in 1500:
			await robo.q()
			if c.estado == "esperando_servico" and c.chegou():
				break
		checar(c.estado == "esperando_servico" and c.chegou(), quem + ": chega na bancada")
		var b := l.bancada_servico()
		b._mostrar_item(null)
		b.livre(true)
		await robo.espera(1.0)
		checar(b._item == null, quem + ": com um serviço no tampo, o que ele trouxe espera")
		b.livre(false)
		for outro in l.clientes:  # o movimento do dia também manda gente pra bancada: aqui só interessa este
			if is_instance_valid(outro) and outro is ClienteServico and outro != c:
				outro.sair("vfala_nada")
		await robo.espera(1.0)
		checar(b.esperando() == c and b._item != null, quem + ": o que ele trouxe aparece no tampo")
		var antes: int = Jogo.registro["atendidos"]
		l.jogador.esvaziar_mao()
		b.interagir(l.jogador)
		var t := l._tela_aberta as TelaOficina
		checar(t != null and t.cliente == c and c.reservado, quem + ": a tela abre com ele")
		(t.find_child("Aceitar", true, false) as Button).pressed.emit()
		await robo.q(2)
		robo.tela = t
		checar(await robo.jogar(), quem + ": serviço feito")
		if quem == "skate_usado":
			t._oferta = 5.0
			t._oferecer()
			checar(not t._neg.fechou, "oferta de R$ 5 não cola")
			var pedia := t._neg.pede
			if t._neg.argumentos > 0:
				t._neg.mostrar_defeito()
				checar(t._neg.pede < pedia, "mostrar o defeito baixa o preço")
			t._oferta = t._neg.pede
			var caixa := Jogo.dinheiro
			var u := Servicos.usados().size()
			t._oferecer()
			checar(Jogo.dinheiro < caixa and Servicos.usados().size() == u + 1, "comprou: sai dinheiro, entra o usado")
		checar(int(Jogo.registro["atendidos"]) == antes + 1 and c.estado == "saindo", quem + ": conta como atendido e vai embora")
		l.fechar_tela()
		await robo.q(3)
	Jogo.salvar()
	var feitos := Servicos.feitos("limpar_tenis")
	Jogo.carregar()
	checar(Servicos.feitos("limpar_tenis") == feitos and Servicos.usados().size() >= 1, "prática e usados voltam do save")
	# desiste se ninguém atende
	CmdOficina.chamar(l, "encordoar")
	var d := l.clientes[-1] as ClienteServico
	d.global_position = l.bancada_servico().to_global(Vector3(0, 0, 1.4))
	d.proximo()
	d._rota.clear()
	d.paciencia = -d.queda + 0.01
	await robo.espera(0.4)
	checar(d.estado == "saindo", "cansou de esperar: vai embora")
	remove_child(l)
	l.free()
	Laboratorio.sair()


## Quem vem à bancada espera sentado: um em cada banqueta, o terceiro em pé, e ninguém senta dentro de outro móvel.
func _banquetas() -> void:
	for ramo in ["esportes", "tecnologia", "geek", "roupas"]:  # no salão se espera na cadeira da estação: teste_salao
		var l := await _loja(ramo)
		Jogo.funcionarios.clear()
		l.abrir_loja()
		for c in l.clientes.duplicate():
			l.clientes.erase(c)
			c.free()
		var b := l.bancada_servico()
		checar(b._banquetas.size() == 2 and b.cabe_banqueta(0) and b.cabe_banqueta(1), ramo + ": cabem as duas banquetas")
		var gente: Array[ClienteServico] = []
		for k in 3:
			CmdOficina.chamar(l, str(Servicos.do_ramo(ramo).keys().filter(func(i): return Servicos.servico(i)["quem"] == "cliente")[0]))
			gente.append(l.clientes[-1] as ClienteServico)
			gente[-1].paciencia = 9999.0
		for k in 1500:
			await robo.q()
			if gente.all(func(c): return c.estado == "esperando_servico" and c.chegou() and (c.sentado or c.banqueta < 0)):
				break
		await robo.espera(1.5)
		var sentados := gente.filter(func(c): return c.sentado)
		checar(sentados.size() == 2 and sentados[0].banqueta != sentados[1].banqueta, "%s: dois sentados, cada um na sua (%s)" % [ramo, gente.map(func(c): return c.banqueta)])
		for c: ClienteServico in sentados:
			checar(c._corpo_sentado != null and c._corpo_sentado.visible and c.global_position.distance_to(b.ponto_banqueta(c.banqueta)) < 0.05, ramo + ": em cima da banqueta")
			checar(absf(angle_difference(c.rotation.y, b.global_rotation.y)) < 0.05 and absf(b._banquetas[c.banqueta].position.z - b.PRA_FORA) < 0.01, ramo + ": de frente pra bancada, com a banqueta puxada")
		checar(b.esperando() != null and gente.all(func(c): return c.acao(l.jogador) != ""), ramo + ": dá pra atender qualquer um")
		var um: ClienteServico = sentados[0]
		var vaga := um.banqueta
		um.servico_pronto("bom", 10.0)
		checar(um.estado == "saindo" and not um.sentado and um._corpo.visible, ramo + ": atendido, levanta e sai")
		await robo.espera(1.0)
		checar(absf(b._banquetas[vaga].position.z - b.RECOLHIDA) < 0.01, ramo + ": a banqueta volta pra baixo")
		var outro: ClienteServico = sentados[1]
		b.position.z += 0.6
		await robo.espera(4.0)
		checar(outro.banqueta < 0 or outro.global_position.distance_to(b.ponto_banqueta(outro.banqueta)) < 0.1, ramo + ": a bancada mudou de lugar, ele vai junto")
		var estorvo := l.colocar_peca({"id": "estante_estoque", "pos": [b.ponto_banqueta(0).x, 0, b.ponto_banqueta(0).z], "giro": 0})
		checar(estorvo != null and not b.cabe_banqueta(0), ramo + ": com um móvel na frente, a banqueta não cabe")
		remove_child(l)
		l.free()
		Laboratorio.sair()


func _regras() -> void:
	Jogo.novo_jogo("mina", false, "esportes", {"preparo": "pronta"})
	var e := Servicos.encomendas()
	checar(e.size() == Servicos.POR_DIA and e == Servicos.encomendas(), "três encomendas, as mesmas o dia todo")
	checar(e.all(func(x): return Servicos.liberado(x["id"])), "só as que ele já pode fazer")
	checar(not Servicos.liberado("kit_time"), "o kit do time espera a prática")
	var fraco := Servicos.valor("encher_bolas")
	for k in 10:
		Servicos.terminar({"id": "encher_bolas", "notas": ["bom"], "passos": []})
	checar(Servicos.valor("encher_bolas") > fraco and Servicos.estrelas("encher_bolas") == 3, "prática paga mais")
	checar(Servicos.liberado("kit_time"), "e abre os outros")
	checar(Servicos.criar("encher_bolas")["passos"][0][1]["dif"] > 0.5, "e o minijogo fica mais esperto")
	Jogo.dia += 1
	checar(Servicos.encomendas().all(func(x): return not x["feito"]), "dia novo, encomendas novas")
	var rng := RandomNumberGenerator.new()
	var fechou := 0
	for k in 300:
		var n := PechinchaUsado.nova(200.0, 0.7, 2, rng)
		checar(n.minimo < n.pede, "mínimo abaixo do pedido") if n.minimo >= n.pede else null
		while not n.fechou and not n.foi_embora:
			if n.argumentos > 0:
				n.mostrar_defeito()
			n.oferecer(n.pede * 0.86)
		fechou += int(n.fechou)
	checar(fechou > 150, "oferta razoável fecha na maioria das vezes (%d de 300)" % fechou)
	_dias_especiais()


## Dias especiais, setor em alta e estações: o que destrava, quanto paga e o que chama gente.
func _dias_especiais() -> void:
	for ramo in ["esportes", "tecnologia", "geek", "roupas", "salao"]:
		Jogo.novo_jogo("mina", false, ramo, {"preparo": "pronta"})
		Jogo.nivel = 25
		var minhas := _estacoes_do(ramo)  # o salão já nasce com três: tira pra ver a lista crescer
		Jogo.layout["pecas"] = (Jogo.layout["pecas"] as Array).filter(func(p): return not minhas.has(p["id"]))
		var so_bancada := Servicos.lista("encomenda") + Servicos.lista("cliente") + Servicos.lista("usado")
		checar(so_bancada.all(func(i): return Servicos.estacao_de(i) == "bancada_servico"), ramo + ": sem estação montada, só o que a bancada faz")
		checar(minhas.size() >= 4, "%s: pelo menos quatro estações (%s)" % [ramo, minhas])
		for est: String in minhas:
			(Jogo.layout["pecas"] as Array).append({"id": est, "pos": [0, 0, 0], "giro": 0})
			checar((Servicos.da_estacao(est) as Array).size() >= 1, est + ": destrava serviço")
		var tudo := Servicos.lista("encomenda") + Servicos.lista("cliente") + Servicos.lista("usado")
		checar(tudo.size() > so_bancada.size(), ramo + ": com elas, a lista cresce")
		var tipos := {}
		var modas := {}
		for d in range(3, 40):
			Jogo.dia = d
			var e := EventosRamo.hoje()
			modas[EventosRamo.moda()] = true
			if e.is_empty():
				continue
			tipos[e["id"]] = true
			var um: String = Servicos.da_estacao(e["estacao"])[0]
			checar(EventosRamo.paga(um) > 1.2 and EventosRamo.puxa(e["setor"]) >= EventosRamo.PUXA_DIA, "%s: %s paga e vende mais" % [ramo, e["id"]])
			checar(Mercadoria.dados()["setores"].has(e["setor"]), "%s: o setor %s existe" % [e["id"], e["setor"]])
			for k in ["ev_%s" % e["id"], "ev_%s_recado" % e["id"]]:
				checar(Dados.textos.has(k), "texto " + k)
		checar(tipos.size() >= 2 and modas.size() >= 2, "%s: dias diferentes (%s) e setores em alta diferentes (%s)" % [ramo, tipos.keys(), modas.keys()])


func _estacoes_do(ramo: String) -> Array:
	return Dados.construcao["pecas"].keys().filter(func(p): return Dados.peca(p).get("script", "") == "bancada_servico" and p != "bancada_servico" and Dados.peca(p)["ramos"].has(ramo))
