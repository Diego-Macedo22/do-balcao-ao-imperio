extends "res://tests/caso.gd"
## Manicure e pedicure: os pedidos, cada serviço jogado do começo ao fim com o ponteiro de verdade, as ferramentas em qualquer ordem, a
## ajuda que some e o freguês que paga pelo que viu.
## godot --headless --fixed-fps 60 res://tests/teste_unhas.tscn [-- <prova> [<servico>]]

var robo: RoboOficina


func provas() -> Array:
	return [_pedidos, _navegar, _ferramentas, _ajuda, _toque, _servicos, _cliente]


func _das_unhas() -> Array:
	return Servicos.do_ramo("salao").keys().filter(func(i): return PedidoUnhas.eh(i))


func _loja() -> LojaVarejo:
	var l := await nova_loja("salao", 25) as LojaVarejo
	Jogo.dinheiro = 20000.0
	if robo == null:
		robo = RoboOficina.new()
		add_child(robo)
	return l


func _mesa(id: String, semente: int, feitos := 0) -> Array:
	var l := await _loja()
	l.process_mode = Node.PROCESS_MODE_DISABLED
	Servicos.estado()["feitos"] = {"manicure": feitos}
	var b := l.bancada_servico("corte_cabelo")
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var t := b.abrir(null, {"id": id, "passos": [["unhas", {}]], "notas": [], "i": 0, "dif": 0.0, "unhas": PedidoUnhas.avulso(id, semente)})
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	robo.tela = t
	await robo.q(3)
	return [l, t, RoboUnhas.new(robo, t.unhas)]


func _pedidos() -> void:
	Jogo.novo_jogo("mina", false, "salao")
	var ids := _das_unhas()
	checar(ids.size() == 8 and not ids.any(func(i): return Servicos.servico(i, "salao").get("espera", false)), "oito serviços de unha, nenhum em espera: %s" % [ids])
	var ruins := []
	var formas := {}
	var peles := {}
	for id: String in ids:
		if not Servicos.servico(id, "salao")["passos"] == [["unhas", {}]]:
			ruins.append("%s: passo velho" % id)
		for s in 12:
			var p := PedidoUnhas.avulso(id, s)
			formas[p["forma"]] = true
			peles[(p["pele"] as Color).to_html()] = true
			for q: String in p["quesitos"]:
				for k in [PedidoUnhas.desejo(p, q), Dados.t("un_q_" + q)]:
					if k == "" or k.contains("un_"):
						ruins.append("%s: %s sem texto" % [id, q])
			var chega := PedidoUnhas.satisfacao(p["inicio"], p["manchas"], p)
			if chega > 0.70 or PedidoUnhas.falta(p["inicio"], p["manchas"], p, -1).is_empty():
				ruins.append("%s: já chega pronto (%.2f)" % [id, chega])
			if p.has("spa"):
				p["spa"].merge({"feito": true, "nota": 1.0, "maciez": 1.0}, true)
			var feito := PedidoUnhas.satisfacao(p["alvo"], [], p)
			var f := PedidoUnhas.falta(p["alvo"], [], p, 0)
			if feito < 0.97 or not f.is_empty():
				ruins.append("%s: o pedido não passa na própria nota (%.2f %s)" % [id, feito, f])
	checar(ruins.is_empty(), "todo pedido tem texto, pede trabalho e vale nota cheia quando feito %s" % [ruins.slice(0, 6)])
	checar(formas.size() == 5, "os cinco formatos aparecem nos pedidos")
	checar(peles.size() >= 3, "%d tons de pele" % peles.size())
	Servicos.estado()["feitos"] = {}
	checar(PedidoUnhas.nivel() == 0, "quem nunca fez unha recebe o tutorial inteiro")
	for par: Array in [[3, 1], [8, 2], [18, 3]]:
		Servicos.estado()["feitos"]["pedicure"] = par[0]
		checar(PedidoUnhas.nivel() == par[1], "com %d feitas a ajuda cai pro degrau %d" % par)
	var faltam := []
	for k: String in Dados.textos:
		if k.begins_with("un_"):
			for lingua in ["pt", "en", "es"]:
				Dados.definir_idioma(lingua, false)
				if Dados.t(k).strip_edges() == "" or Dados.t(k) == k:
					faltam.append("%s %s" % [lingua, k])
	Dados.definir_idioma("pt", false)
	checar(faltam.is_empty(), "textos nas três línguas %s" % [faltam])


## Uma unha por vez, na ordem que quiser: botões, miniaturas, arrastar, roda do mouse e teclado.
func _navegar() -> void:
	var r := await _mesa("unhas_decoradas", 4, 30)
	var p: PalcoUnhas = r[1].unhas
	var rb: RoboUnhas = r[2]
	await robo.espera(0.5)
	checar(p.atual == -1, "começa vendo a mão inteira")
	await rb.clicar(p._bt_vai)
	checar(p.atual == 0, "a seta entra na primeira unha")
	await rb.clicar(p._minis[3])
	await robo.espera(1.0)
	var m := p.ponto_da_unha(3, 0.0, 0.5)
	var livre := p._area()
	checar(p.atual == 3 and livre.grow(-60).has_point(m), "a miniatura leva direto e a unha fica no meio da área livre (%s)" % m)
	var larga := absf(p.ponto_da_unha(3, 1.0, 0.5).x - p.ponto_da_unha(3, -1.0, 0.5).x)
	checar(larga > 150.0, "a unha aparece grande (%d px)" % larga)
	p.escolher("esmalte")
	await rb.riscar([m + Vector2(-260, 60), m + Vector2(-100, 60), m + Vector2(100, 60)], 6)
	checar(p.atual == 3 or p.atual == 2, "arrastar fora da unha não pinta a mesa")
	p.ir_para(1)
	var fora := Vector2(livre.end.x - 110, livre.position.y + 20)
	await rb.riscar([fora, fora - Vector2(160, 0)], 8)
	checar(p.atual == 2, "deslizar na mesa passa de unha (%d)" % p.atual)
	for t in [[KEY_E, 3], [KEY_Q, 2]]:
		var e := InputEventKey.new()
		e.keycode = t[0]
		e.pressed = true
		get_viewport().push_input(e)
		await robo.q(2)
		checar(p.atual == t[1], "tecla %s" % OS.get_keycode_string(t[0]))
	await rb.clicar(p._bt_inteira)
	checar(p.atual == -1, "e volta pra mão inteira")
	(r[0] as LojaVarejo).fechar_tela()
	await robo.q(3)
	checar(not get_viewport().disable_3d and not PalcoUnhas.aberto, "sair no meio devolve a loja")


## Cada ferramenta faz o que promete em qualquer ordem, e errar tem conserto.
func _ferramentas() -> void:
	var r := await _mesa("manicure", 3, 30)
	var p: PalcoUnhas = r[1].unhas
	var rb: RoboUnhas = r[2]
	p.ir_para(2)
	await robo.espera(1.0)
	var u: UnhaViva = p.unhas[2]
	checar(p._pontos.multimesh.visible_instance_count == 0, "mestre não vê linha pontilhada")
	p.escolher("esmalte")
	p.opcao(1)
	var ponto := p.ponto_da_unha(2, 0.0, 0.5)
	await rb.riscar([ponto, ponto + Vector2(3, 0)], 3)
	checar(u.cobertura() > 0.02 and u.cobertura() < 0.5, "uma pincelada pinta só onde passou (%.2f)" % u.cobertura())
	await rb.riscar(rb.zigue(2, 0.02, 1.0, 8), 7)
	checar(u.cobertura() > 0.99 and CabeloVivo.distancia(u.cor_media(), Color(PedidoUnhas.CORES["vinho"])) < 0.05, "a unha toda, na cor escolhida (%.2f)" % u.cobertura())
	p.opcao(6)
	await rb.riscar(rb.zigue(2, 0.02, 1.0, 8), 7)
	checar(CabeloVivo.distancia(u.cor_media(), Color(PedidoUnhas.CORES["dourado"])) < 0.08, "outra cor por cima cobre a primeira")
	p.escolher("algodao")
	await rb.riscar(rb.zigue(2, 0.02, 1.0, 7), 9)
	checar(u.cobertura() < 0.1, "o removedor tira (%.2f)" % u.cobertura())
	p.escolher("alongar")
	var antes := u.comprimento()
	await rb.riscar([p.ponto_da_unha(2, 0.0, 0.85), p.na_tela(p._mao_dele.nos[2].global_transform * Vector3(0, 0.1, -1.55)), p.na_tela(p._mao_dele.nos[2].global_transform * Vector3(0, 0.1, -1.55))], 20)
	checar(u.comprimento() > antes + 0.15 and u.comprimento() < UnhaViva.LONGA + 0.001, "puxar a ponta alonga (%.2f → %.2f)" % [antes, u.comprimento()])
	await robo.espera(0.5)
	p.escolher("lixa")
	for f in ["bailarina", "redonda"]:
		p.opcao(UnhaViva.FORMAS.find(f))
		var alvo := UnhaViva.pronta(f, Color.WHITE)
		var n := 0
		while u.nota_forma(alvo) < 0.88 and n < 8:
			await rb.gesto({"passo": "lixar"})
			n += 1
		checar(u.nota_forma(alvo) >= 0.88, "a lixa faz %s em %d idas" % [f, n])
	p.escolher("enfeite")
	p.opcao(1)
	await rb.gesto({"passo": "enfeite"})
	checar(u.enfeite == "estrela" and u.onde.y > 0.2 and u.onde.y < 0.8, "a estrela cola onde tocou")
	p.opcao(UnhaViva.ENFEITES.size())
	await rb.gesto({"passo": "enfeite"})
	checar(u.enfeite == "", "e sai quando se quer")
	p.escolher("cabine")
	checar(not p._ocupado, "cabine sem gel não liga")
	p.escolher("gel")
	await rb.riscar(rb.zigue(2, 0.02, 1.0, 6), 7)
	checar(u.media(1) > 0.85 and not u.curado, "gel por cima, ainda mole")
	await rb.cabine(0)
	checar(not u.curado and u.cura > 0.2 and u.cura < 0.5 and p.atual == 2, "30 s em gel construtor: ainda gruda, e a câmera voltou pra mesma unha (%.2f)" % u.cura)
	await rb.cabine(2)
	checar(u.curado and u.passou == 0.0, "mais 99 s: agora secou (%.2f)" % u.cura)
	await robo.espera(1.0)
	p.escolher("francesa")
	await rb.gesto({"passo": "francesinha"})
	checar(u.cobriu_ponta() > 0.9 and u.cobertura() < 0.1, "a francesinha pinta só a ponta (%.2f)" % u.cobriu_ponta())
	# entregar sem terminar: o freguês avisa uma vez e depois aceita, torto
	await rb.clicar(p._bt_pronto)
	checar(not p.terminou and p._balao.visible, "ele avisa que falta")
	await rb.entregar()
	checar(r[1].painel_visivel() and float(r[1].trabalho["unhas"]["satisfacao"]) < 0.6 and r[1].trabalho["notas"] == ["torto"], "entregue pela metade sai torto (%.2f)" % float(r[1].trabalho["unhas"]["satisfacao"]))
	(r[0] as LojaVarejo).fechar_tela()


func _ajuda() -> void:
	for caso: Array in [[0, true, true], [4, true, false], [9, false, false], [30, false, false]]:
		var r := await _mesa("francesinha", 2, caso[0])
		var p: PalcoUnhas = r[1].unhas
		p.ir_para(1)
		await robo.espera(1.0)
		var f := PedidoUnhas.falta(p.unhas, p.manchas, p.pedido, 1)
		await (r[2] as RoboUnhas).escolher(f)
		await (r[2] as RoboUnhas).mover(Vector2(640, 90), 3)
		await robo.espera(0.4)
		checar((p._pontos.multimesh.visible_instance_count > 0) == caso[1] and p._mao_guia.visible == caso[2], "com %d feitas: pontilhado %s, mãozinha %s (%s)" % [caso[0], caso[1], caso[2], f["passo"]])
		if caso[0] == 9:
			await (r[2] as RoboUnhas).clicar(p._botoes["_dica"])
			await robo.espera(0.4)
			checar(p._pontos.multimesh.visible_instance_count > 0, "a lâmpada acende a ajuda de volta")
		(r[0] as LojaVarejo).fechar_tela()
		r[0].queue_free()
		await robo.q(3)


## No celular a ferramenta trabalha um pouco acima do dedo e some quando ele levanta.
func _toque() -> void:
	Jogo.controles_toque = 1
	var r := await _mesa("francesinha", 5)
	var p: PalcoUnhas = r[1].unhas
	await robo.espera(0.5)
	checar(not p._mao.visible, "sem dedo na tela, sem ferramenta no ar")
	var ok := await (r[2] as RoboUnhas).atender()
	checar(ok and p.satisfacao() >= 0.90, "atendido com o dedo: %.0f%%" % (p.satisfacao() * 100.0))
	(r[0] as LojaVarejo).fechar_tela()
	Jogo.controles_toque = -1


## Os oito serviços inteiros com o mouse, guiados pelo que falta, até o resultado.
func _servicos() -> void:
	var so := Array(OS.get_cmdline_user_args())
	Jogo.novo_jogo("mina", false, "salao")
	for id: String in _das_unhas():
		if so.size() > 1 and not so.has(id):
			continue
		var r := await _mesa(id, 7)
		var l: LojaVarejo = r[0]
		var t: TelaOficina = r[1]
		var p: PalcoUnhas = t.unhas
		var f0 := Engine.get_process_frames()
		var ok := await (r[2] as RoboUnhas).atender()
		var s := p.satisfacao()
		checar(ok and s >= 0.90, "%s: atendido em %.0f s com %.0f%% (%s)" % [id, (Engine.get_process_frames() - f0) / 60.0, s * 100.0, r[2].passos])
		if ok:
			await (r[2] as RoboUnhas).entregar()
			checar(t.unhas == null and t.painel_visivel() and t.find_children("*", "RetratoUnhas", true, false).size() == 2, "%s: resultado com antes e depois" % id)
			checar(Servicos.feitos(id) == 1 and not PalcoUnhas.aberto and not get_viewport().disable_3d, "%s: contou a prática e devolveu a loja" % id)
		l.fechar_tela()
		l.queue_free()
		await robo.q(3)


## O freguês de verdade: chega, senta, mostra a foto, recebe as unhas que pediu e paga conforme gostou.
func _cliente() -> void:
	var l := await _loja()
	Jogo.funcionarios.clear()
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	await robo.q(5)
	for c in l.clientes.duplicate():
		l.clientes.erase(c)
		c.free()
	CmdOficina.chamar(l, "manicure")
	var c := l.clientes[-1] as ClienteServico
	c.paciencia = 9999.0
	checar(not c.unhas.is_empty() and c.unhas["pele"] == Penteado.cores_de(c._corpo)[1], "ele já sabe o que quer, e a mão é da cor dele")
	for k in 60 * 40:
		await robo.q()
		if c.estado == "esperando_servico" and c.chegou():
			break
	l.jogador.esvaziar_mao()
	c.interagir(l.jogador)
	var t := l._tela_aberta as TelaOficina
	checar(t != null and t.find_children("*", "RetratoUnhas", true, false).size() == 1, "o recado mostra a foto do que ele quer")
	if t == null:
		return
	(t.find_child("Aceitar", true, false) as Button).pressed.emit()
	await robo.q(3)
	checar(t.unhas != null and is_same(t.unhas.pedido, c.unhas), "é a mão dele na mesa, com o pedido dele")
	robo.tela = t
	var rb := RoboUnhas.new(robo, t.unhas)
	checar(await rb.atender(), "atendido")
	l.recolher_dinheiro_restante()
	var caixa := Jogo.dinheiro
	await rb.entregar()
	l.fechar_tela()
	await robo.espera(0.5)
	l.recolher_dinheiro_restante()
	var nota := float((Jogo.registro["clientes"] as Array)[-1]["nota"])
	checar(Jogo.dinheiro > caixa + Servicos.valor("manicure", "bom") and nota >= 4.5, "gostou: pagou R$ %.1f com gorjeta e deu nota %.1f" % [Jogo.dinheiro - caixa, nota])
