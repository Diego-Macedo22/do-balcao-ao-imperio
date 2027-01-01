extends "res://tests/caso.gd"
## O salão de beleza inteiro: catálogo, estações, minijogos próprios, um dia de trabalho do começo ao fim e o save.
## godot --headless --fixed-fps 60 res://tests/teste_salao.tscn [-- <prova>]

const MEUS := ["joia", "francesinha", "gel", "alongar"]

var robo: RoboOficina


func provas() -> Array:
	return [_catalogo, _plantas, _mao_ruim, _cadeiras, _comprar_e_atender, _movimento, _pedidos, _corte, _ferramentas, _cabelo, _agenda, _salvar]


func _loja(nivel := 25) -> LojaVarejo:
	var l := await nova_loja("salao", nivel) as LojaVarejo
	Jogo.dinheiro = 20000.0
	if robo == null:
		robo = RoboOficina.new()
		add_child(robo)
	return l


func _estacoes() -> Array:
	return Dados.construcao["pecas"].keys().filter(func(p): return Dados.peca(p).get("estacao", false) and (Dados.peca(p).get("ramos", []) as Array).has("salao"))


func _catalogo() -> void:
	Jogo.novo_jogo("mina", false, "salao")
	var d := Mercadoria.dados()
	checar((d["produtos"] as Dictionary).size() >= 20 and (d["setores"] as Dictionary).size() == 4, "%d produtos em 4 setores" % d["produtos"].size())
	var es := _estacoes()
	checar(es.size() == 11, "11 estações")
	for e: String in es:
		var dela := Servicos.da_estacao(e, "salao")
		checar(dela.size() >= 1 and Dados.textos.has("obj_" + e), "%s destrava %s" % [e, dela])
	var ruins := []
	for id: String in Servicos.do_ramo("salao"):
		var s := Servicos.servico(id, "salao")
		if not es.has(s.get("estacao", "")) or s["quem"] != "cliente" or Visuais.icone("sv_" + id) == null:
			ruins.append(id)
		for k in ["sv_" + id, "sv_%s_desc" % id, "sv_%s_fala" % id]:
			if not Dados.textos.has(k):
				ruins.append(k)
		for d2 in [0.0, 1.0]:
			for p: Array in Servicos.criar(id, d2)["passos"]:
				if p[1].has("base") and not ResourceLoader.exists("res://assets/modelos/oficina/%s.glb" % p[1]["base"]):
					ruins.append("%s: %s" % [id, p[1]["base"]])
				if str(p[1]).contains("$"):
					ruins.append("%s: sorteio sem trocar" % id)
				if not Dados.textos.has("mini_of_%s%s_dica" % [p[0], "_" + str(p[1]["txt"]) if p[1].has("txt") else ""]):
					ruins.append("%s: %s sem dica" % [id, p[0]])
	checar(ruins.is_empty(), "todo serviço tem estação, ícone, textos e modelos %s" % [ruins])
	var inicio := Servicos.do_ramo("salao").keys().filter(func(i): return int(Servicos.servico(i, "salao")["precisa"]) == 0)
	checar(inicio.size() >= 3, "três serviços já no primeiro dia: %s" % [inicio])


func _plantas() -> void:
	var l := Dados.layout_inicial("salao")
	for k in 3:
		var ids: Array = (l["plantas"][k] as Array).map(func(p): return p["id"])
		var n := ids.filter(func(i): return Dados.peca(i).get("estacao", false)).size()
		checar(n >= 3 and ids.has("caixa_registradora") and ids.has("mesa_computador"), "planta %d: %d estações, caixa e computador" % [k, n])


## Cada minijogo do salão também sabe perder: quem faz de qualquer jeito não sai com nota perfeita.
func _mao_ruim() -> void:
	var l := await _loja()
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var b := l.bancada_servico("corte_cabelo")
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	for passo: String in MEUS:
		var tela := await _um_passo(b, passo)
		var m := tela.palco.mini as MiniOficina
		match passo:
			"joia":
				var errada: Dictionary = m._band.filter(func(x): return not is_same(x, m._pedido))[0]
				await robo.arrastar(errada["casa"], m._alvo(0), 12)
				await robo.espera(0.4)
				checar(m.erros == 1 and m._vez == 0, "joia: a errada volta pra bandeja")
			"francesinha":
				var c0: Vector3 = m.ponto(0, -1.0)
				await robo.arrastar(c0, m.ponto(0, 0.0), 10)
				checar(m.erros == 1 and m._vez == 0, "francesinha: traço pela metade não vale")
				await robo.arrastar(c0, c0 + Vector3(0.11, 0, 0), 14)
				checar(m._vez == 0 or m._notas[0] < 0.8, "francesinha: risco reto não é sorriso %s" % [m._notas])
			"gel":
				await robo.ir(m.meio(0))
				robo.botao(true)
				await robo.espera(2.6)
				robo.botao(false)
				checar(m.erros == 1, "gel: demais escorre")
			"alongar":
				await robo.arrastar(m._band[(int(m._tam[0]) + 1) % 3]["casa"], m.alvo_da_vez(), 12)
				checar(m.erros == 1 and not m._posta, "alongar: ponta de outro tamanho não cola")
				await robo.arrastar(m._band[m._tam[0]]["casa"], m.alvo_da_vez(), 12)
				var b0: Vector3 = m.beirada()
				await robo.ir(b0)
				robo.botao(true)
				for k in 50:
					if m._vez == 0:
						await robo.ir(m.beirada() + Vector3(0.05 if k % 2 == 0 else -0.05, 0, 0), 4)
				robo.botao(false)
				checar(m.erros == 2 and m._vez == 1, "alongar: lixou demais, ficou curta (%d)" % m.erros)
		l.fechar_tela()
		await robo.q(4)


func _um_passo(b: BancadaServico, passo: String) -> TelaOficina:
	var t := Servicos.criar("corte_cabelo", 0.0)
	t["passos"] = [[passo, {"dif": 0.0}]]
	robo.tela = b.abrir(null, t)
	robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
	await robo.espera(0.6)
	return robo.tela


## Em cada estação o freguês senta no lugar dela (ou na banqueta), na altura e virado pro lado certo.
func _cadeiras() -> void:
	var l := await _loja()
	Jogo.funcionarios.clear()
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	await robo.q(5)
	for c in l.clientes.duplicate():
		l.clientes.erase(c)
		c.free()
	for e: String in _estacoes():
		for p in l.pecas.duplicate():  # uma estação por vez, no lugar da penteadeira
			if is_instance_valid(p) and p is BancadaServico:
				l.pecas.erase(p)
				p.get_parent().remove_child(p)
				p.free()
		Jogo.layout["pecas"] = (Jogo.layout["pecas"] as Array).filter(func(x): return not Dados.peca(x["id"]).get("estacao", false))
		var d := {"id": e, "pos": [-3.2, 0, -1.2], "giro": 0}
		(Jogo.layout["pecas"] as Array).append(d)
		var b := l.colocar_peca(d) as BancadaServico
		await robo.q(3)
		CmdOficina.chamar(l, str(Servicos.da_estacao(e)[0]))
		var c := l.clientes[-1] as ClienteServico
		c.paciencia = 9999.0
		c.paciencia_max = 9999.0
		for k in 1500:
			await robo.q()
			if c.sentado:
				break
		await robo.espera(0.4)
		var alto := b.altura_do_lugar(maxi(c.banqueta, 0))
		checar(c.sentado and c.bancada == b and absf(angle_difference(c.rotation.y, b.global_rotation.y + b.giro_do_lugar(maxi(c.banqueta, 0)))) < 0.1 and alto > 0.2, "%s: o freguês senta (%.2f m)" % [e, alto])
		l.clientes.erase(c)
		c.free()


## Compra a estação no modo Obra, chega gente pra ela, joga o serviço e recebe: dinheiro, nota, experiência e prática.
func _comprar_e_atender() -> void:
	var l := await _loja()
	Jogo.funcionarios.clear()
	Servicos.estado()["feitos"]["corte_cabelo"] = 20
	checar(not Servicos.lista("cliente").has("massagem"), "sem a maca ninguém pede massagem")
	l.abrir_obra()
	var antes := Jogo.dinheiro
	checar(l.modo_obra.comprar("maca_massagem"), "compra a maca")
	l.modo_obra.confirmar()
	l.modo_obra.fechar()
	await robo.q(5)
	checar(antes - Jogo.dinheiro >= 800.0 and Servicos.lista("cliente").has("massagem"), "pagou e a massagem entrou na lista")
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	CmdOficina.chamar(l, "massagem")
	var c := l.clientes[-1] as ClienteServico
	checar(c != null and c.servico == "massagem" and c.bancada.estacao() == "maca_massagem", "chega alguém e vai pra maca")
	for k in 2400:
		await robo.q()
		if c.estado == "esperando_servico" and c.chegou():
			break
	var caixa := Jogo.dinheiro
	var xp := Jogo.xp
	var atendidos := int(Jogo.registro["atendidos"])
	l.jogador.esvaziar_mao()
	c.interagir(l.jogador)
	var t := l._tela_aberta as TelaOficina
	checar(t != null and t.cliente == c, "a tela abre com ele")
	if t == null:
		return
	(t.find_child("Aceitar", true, false) as Button).pressed.emit()
	await robo.q(2)
	robo.tela = t
	checar(await robo.jogar(), "massagem feita")
	l.fechar_tela()
	await robo.espera(0.5)
	l.recolher_dinheiro_restante()
	checar(Jogo.dinheiro >= caixa + 70.0, "pagou (R$ %.0f)" % (Jogo.dinheiro - caixa))
	checar(Jogo.xp > xp and int(Jogo.registro["atendidos"]) == atendidos + 1, "experiência (+%d) e atendimento contado" % (Jogo.xp - xp))
	checar(float((Jogo.registro["clientes"] as Array)[-1]["nota"]) >= 3.5 and Servicos.feitos("massagem") == 1, "nota %.1f e prática" % float((Jogo.registro["clientes"] as Array)[-1]["nota"]))


## A maioria vem por serviço, e os pedidos variam.
func _movimento() -> void:
	var l := await _loja()
	Servicos.estado()["feitos"]["corte_cabelo"] = 30
	Jogo.layout["pecas"] = (Dados.layout_inicial("salao")["plantas"][2] as Array).duplicate(true)
	remove_child(l)
	l.free()
	l = Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await robo.q(5)
	var tipos := {}
	var com := 0
	for k in 300:
		var s := l._sorteia_servico()
		com += int(s != "")
		tipos[s] = true
	checar(com > 150 and com < 230, "%d de 300 vêm por serviço" % com)
	checar(tipos.size() >= 12, "%d pedidos diferentes" % (tipos.size() - 1))


func _corpo(modelo: String, tipo := "personagem") -> Node3D:
	var c := Visuais.modelo(tipo, modelo, "", Vector3(0.6, 1.6, 0.6))
	add_child(c)
	return c


static func _modelos() -> Array:
	return range(1, 31).map(func(k): return "cliente_normal" + ("" if k == 1 else "_%d" % k)) + ["cliente_apressado", "cliente_exigente"]


## Todo serviço de cabelo pede coisa possível, pra homem e pra mulher, e quem chega nunca chega pronto.
func _pedidos() -> void:
	Jogo.novo_jogo("mina", false, "salao")
	var ids := Servicos.do_ramo("salao").keys().filter(PedidoCabelo.eh)
	checar(ids.size() == 17, "%d serviços de cabelo" % ids.size())
	checar(_modelos().filter(PedidoCabelo.masculino).size() == 17, "17 fregueses pedem corte masculino")
	var ruins := []
	var vistos := {}
	var pior := 0
	var corpos := {false: _corpo("cliente_normal_4"), true: _corpo("cliente_normal_18")}
	for id: String in ids:
		for masc: bool in [false, true]:
			for k in 12:
				var t := Time.get_ticks_usec()
				var p := PedidoCabelo.novo(id, corpos[masc], "cliente_normal_18" if masc else "cliente_normal_4", k)
				pior = maxi(pior, Time.get_ticks_usec() - t)
				var e := str(p["estilo"]).split("|")
				vistos[e[0]] = true
				if not Penteado.CORTES.has(e[0]) or not Penteado.TEXTURAS.has(e[1]):
					ruins.append("%s: %s não existe" % [id, p["estilo"]])
				for q: String in PedidoCabelo.lista(p) if not p["livre"] else []:
					if PedidoCabelo.desejo(p, q).begins_with("cab_") or PedidoCabelo.desejo(p, q) == "":
						ruins.append("%s: %s sem texto" % [id, q])
				var chegou := PedidoCabelo.satisfacao(p["inicio"], p)
				if chegou > 0.84 or (PedidoCabelo.falta(p["inicio"], p).is_empty() and not p["livre"]):
					ruins.append("%s %s %s: já chega pronto (%.2f)" % [id, p["estilo"], "m" if masc else "f", chegou])
				if not p["livre"]:
					var feito := PedidoCabelo.satisfacao(p["alvo"], p)
					if feito < 0.97 or not PedidoCabelo.falta(p["alvo"], p).is_empty():
						ruins.append("%s %s %s: o pedido não passa na própria nota (%.2f %s)" % [id, p["estilo"], "m" if masc else "f", feito, PedidoCabelo.falta(p["alvo"], p).get("passo", "")])
	checar(ruins.is_empty(), "todo pedido existe, tem texto, pede mudança e vale nota cheia quando feito %s" % [ruins.slice(0, 8)])
	checar(vistos.size() >= 24, "%d cortes e penteados pedidos (o sorteio mais caro: %.1f ms)" % [vistos.size(), pior / 1000.0])
	checar(PedidoCabelo.nivel() == 0, "quem nunca cortou recebe o tutorial inteiro")
	for par: Array in [[3, 1], [8, 2], [18, 3]]:
		Servicos.estado()["feitos"]["corte_cabelo"] = par[0]
		checar(PedidoCabelo.nivel() == par[1], "com %d cabelos feitos a ajuda cai pro degrau %d" % par)
	checar(not Servicos.liberado("unha_gel") and not Servicos.da_estacao("mesa_manicure", "salao").has("unha_gel"), "unhas novas em espera: ninguém pede nem promete")


func _cadeira(id: String, modelo: String, semente: int, feitos := 0) -> Array:
	var l := await _loja()
	l.process_mode = Node.PROCESS_MODE_DISABLED
	Servicos.estado()["feitos"] = {"corte_cabelo": feitos}
	var b := l.bancada_servico(id)
	if b == null:
		b = l.bancada_servico("corte_cabelo")
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var corpo := _corpo(modelo)
	var p := PedidoCabelo.novo(id, corpo, modelo, semente)
	corpo.free()
	var t := b.abrir(null, {"id": id, "passos": [["cabelo", {}]], "notas": [], "i": 0, "dif": 0.0, "cabelo": p})
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	robo.tela = t
	await robo.q(3)
	return [l, t, RoboCabelo.new(robo, t.cabelo)]


## Um serviço inteiro com o mouse: o freguês de verdade na cadeira, guiado pelo que falta, até o resultado e de volta pra loja.
func _corte() -> void:
	for caso: Array in [["corte_cabelo", "cliente_normal_4", 2, 0], ["corte_ousado", "cliente_normal_18", 5, 9], ["mechas_fantasia", "cliente_normal_6", 1, 4]]:
		var r := await _cadeira(caso[0], caso[1], caso[2], caso[3])
		var l: LojaVarejo = r[0]
		var t: TelaOficina = r[1]
		var p: PalcoCabelo = t.cabelo
		checar(p._corpo.find_child("head-mesh", true, false) != null and p._corpo.find_child("CapaSalao", true, false) != null and p._fios.mesh == p.cabelo.malha, "%s: corpo inteiro, de capa, com o cabelo dele" % caso[0])
		var f0 := Engine.get_process_frames()
		var ok := await (r[2] as RoboCabelo).atender()
		var s := p.satisfacao()
		checar(ok and s >= 0.87, "%s: atendido em %.0f s com %.0f%% (%s)" % [caso[0], (Engine.get_process_frames() - f0) / 60.0, s * 100.0, r[2].passos])
		if not ok:
			l.fechar_tela()
			continue
		await (r[2] as RoboCabelo).clicar(p._bt_pronto)
		await robo.espera(4.5)
		checar(t.cabelo == null and t.painel_visivel() and t.find_children("*", "RetratoCabelo", true, false).size() == 2, "%s: resultado com antes e depois" % caso[0])
		var feito: int = Servicos.feitos(caso[0])
		checar(feito == 1 + (caso[3] if caso[0] == "corte_cabelo" else 0) and not PalcoCabelo.aberto, "%s: contou a prática" % caso[0])
		l.fechar_tela()
		await robo.q(3)


## Cada ferramenta faz o que promete em qualquer ordem, e errar tem conserto.
func _ferramentas() -> void:
	var r := await _cadeira("surpreenda", "cliente_normal_4", 3, 30)
	var t: TelaOficina = r[1]
	var p: PalcoCabelo = t.cabelo
	var c := p.cabelo
	var rc: RoboCabelo = r[2]
	await robo.espera(1.3)
	checar(not p._pontos.visible or p._pontos.multimesh.visible_instance_count == 0, "mestre não vê linha pontilhada")
	var varrer := func(f: String, op: int, y: float):
		p.escolher(f)
		if op >= 0:
			p.opcao(op)
		p._projetar()
		var m := p._cam.unproject_position(p._fios.to_global(Vector3(0, y, 0)))
		await rc.mover(m + Vector2(-p._px * 0.25, 0))
		robo.botao(true)
		await rc.mover(m + Vector2(p._px * 0.25, 0), 50)
		robo.botao(false)
		await robo.q(3)
	await varrer.call("xampu", -1, 0.50)
	checar(c.media(c.espuma) > 0.04, "xampu faz espuma onde passa (%.2f)" % c.media(c.espuma))
	var espuma := c.media(c.espuma)
	await varrer.call("ducha", -1, 0.50)
	checar(c.media(c.espuma) < espuma and c.media(c.agua) > 0.03, "a ducha tira a espuma e molha")
	var cor := c.cor_media()
	await varrer.call("spray", 9, 0.50)
	checar(CabeloVivo.distancia(c.cor_media(), cor) < 0.10, "cabelo molhado não pega tinta")
	var agua := c.media(c.agua)
	await varrer.call("secador", 0, 0.50)
	await varrer.call("secador", 0, 0.50)
	checar(c.media(c.agua) < agua, "o secador seca")
	c.agua.fill(0.0)
	await varrer.call("spray", 9, 0.50)
	checar(CabeloVivo.distancia(c.cor_media(), cor) > 0.02, "seco, pega")
	p.escolher("elastico")
	p.opcao(0)
	checar(c.preso == "coque", "prende em coque")
	p.opcao(CabeloVivo.PRESOS.size())
	checar(c.preso == "", "e solta")
	p.escolher("pente")
	await rc.girar(1.0)
	checar(absf(p.giro) > 0.3, "o botão gira a cadeira (%.2f)" % p.giro)
	var g := p.giro
	await rc.mover(Vector2(120, 490))
	robo.botao(true)
	await rc.mover(Vector2(290, 490), 20)
	robo.botao(false)
	checar(p.giro > g + 0.5, "arrastar fora do cabelo também")
	p.giro = PI
	await robo.q(20)
	var comp := 0.0
	for k in CabeloVivo.C:
		comp += c.comp[k]
	await varrer.call("tesoura", 0, -0.06)
	var depois := 0.0
	for k in CabeloVivo.C:
		depois += c.comp[k]
	checar(depois > comp + 0.05 and not p._mechas.is_empty(), "a tesoura corta onde passa e a mecha cai (%.2f)" % (depois - comp))
	await varrer.call("tonico", -1, 0.02)
	await varrer.call("tonico", -1, 0.02)
	var volta := 0.0
	for k in CabeloVivo.C:
		volta += c.comp[k]
	checar(volta < depois - 0.02, "cortou demais? o tônico faz crescer")
	await varrer.call("maquina", 0, 0.25)
	checar(Array(c.alt).any(func(x): return x < 0.006), "a máquina raspa")
	checar(p.satisfacao() < 0.9, "bagunça pela metade não é nota máxima (%.2f)" % p.satisfacao())
	p._pronto()
	checar(p._avisou == (p.satisfacao() < 0.72), "tentar entregar pela metade: ele avisa o que falta antes")
	r[0].fechar_tela()
	await robo.q(3)
	checar(not PalcoCabelo.aberto and r[0].pecas.all(func(x): return not is_instance_valid(x) or x.visible), "sair no meio devolve a loja")


## O cabelo do salão serve em todo freguês da cidade, em pé e sentado, pisca, zanga e sai andando com ele.
func _cabelo() -> void:
	var ruins := []
	var custo := 0
	var n := 0
	for id: String in _modelos():
		for tipo in ["personagem", "personagem_sentado"]:
			if not ResourceLoader.exists(Visuais.caminho(tipo, id)):
				continue
			var corpo := _corpo(id, tipo)
			var cores := Penteado.cores_de(corpo)
			n += 1
			var t := Time.get_ticks_usec()
			var deu := not cores.is_empty() and Penteado.vestir(corpo, "chanel|liso")
			custo = maxi(custo, Time.get_ticks_usec() - t)
			var cab := corpo.find_child("head-mesh", true, false) as MeshInstance3D
			var fios := corpo.find_child("Fios", true, false) as MeshInstance3D
			if not deu or fios == null or fios.mesh == null or fios.mesh.get_surface_count() == 0:
				ruins.append("%s %s" % [tipo, id])
				corpo.free()
				continue
			var careca := cab.mesh.get_aabb().end.y
			Cara.zangar(corpo, true)
			Cara.fechar_olhos(corpo, true)
			Cara.fechar_olhos(corpo, false)
			Cara.zangar(corpo, false)
			if absf(cab.mesh.get_aabb().end.y - careca) > 0.001 or CabeloVivo.do_corpo(corpo) == null:
				ruins.append("o cabelo velho voltou em %s %s" % [tipo, id])
			if not Penteado.vestir(corpo, "moicano|crespo") or corpo.find_children("Fios", "", true, false).size() != 1:
				ruins.append("trocar de cabelo %s %s" % [tipo, id])
			corpo.free()
	checar(ruins.is_empty() and n == 64, "%d bonecos usam os cabelos do salão (o mais lento: %.1f ms) %s" % [n, custo / 1000.0, ruins])
	var l := await _loja()
	Jogo.funcionarios.clear()
	Servicos.estado()["feitos"]["corte_cabelo"] = 9
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	CmdOficina.chamar(l, "corte_cabelo")
	var c := l.clientes[-1] as ClienteServico
	checar(not c.cabelo.is_empty() and CabeloVivo.do_corpo(c._corpo) == c.cabelo["inicio"], "quem vem cortar já entra com o cabelo crescido (%s)" % c._modelo_id)
	for k in 2400:
		await robo.q()
		if c.estado == "esperando_servico" and c.chegou() and c.sentado:
			break
	checar(c._corpo_sentado != null and CabeloVivo.do_corpo(c._corpo_sentado) == c.cabelo["inicio"], "e senta com ele")
	l.jogador.esvaziar_mao()
	c.interagir(l.jogador)
	var t := l._tela_aberta as TelaOficina
	checar(t.find_children("*", "RetratoCabelo", true, false).size() == 1, "o recado mostra a foto do que ele quer")
	(t.find_child("Aceitar", true, false) as Button).pressed.emit()
	await robo.q(3)
	checar(t.cabelo != null and is_same(t.cabelo.pedido, c.cabelo), "é ele na cadeira, com o pedido dele")
	robo.tela = t
	var rc := RoboCabelo.new(robo, t.cabelo)
	checar(await rc.atender(), "atendido")
	var p := t.cabelo
	var ficou := p.cabelo
	l.recolher_dinheiro_restante()
	var caixa := Jogo.dinheiro
	await rc.clicar(p._bt_pronto)
	await robo.espera(4.5)
	checar(CabeloVivo.do_corpo(c._corpo) == ficou and CabeloVivo.do_corpo(c._corpo_sentado) == ficou, "ele sai com o cabelo exatamente como ficou na cadeira")
	l.fechar_tela()
	await robo.espera(0.5)
	l.recolher_dinheiro_restante()
	checar(Jogo.dinheiro > caixa + 45.0 and float((Jogo.registro["clientes"] as Array)[-1]["nota"]) >= 4.5, "gostou: pagou R$ %.0f com gorjeta e deu nota %.1f" % [Jogo.dinheiro - caixa, float((Jogo.registro["clientes"] as Array)[-1]["nota"])])
	# quem não gostou diz isso na nota
	var notas := {}
	for gostou in [0.3, 0.97]:
		CmdOficina.chamar(l, "corte_cabelo")
		var d := l.clientes[-1] as ClienteServico
		d.servico_pronto("torto" if gostou < 0.5 else "perfeito", 40.0, gostou)
		notas[gostou] = float((Jogo.registro["clientes"] as Array)[-1]["nota"])
	checar(notas[0.3] < 2.8 and notas[0.97] > notas[0.3] + 1.5, "a nota segue o quanto gostou %s" % [notas])
	# a equipe também entrega o que foi pedido
	Jogo.layout["pecas"] = (Dados.layout_inicial("salao")["plantas"][2] as Array).duplicate(true)
	Jogo.layout["ampliacao"] = 2
	l.queue_free()
	await robo.q(3)
	l = Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await robo.q(20)
	l._proximo_cliente = 9999.0
	CmdOficina.chamar(l, "coloracao")
	var e := l.clientes[-1] as ClienteServico
	e.reservado = true
	CabeloNovo.ao_terminar("coloracao", "bom", l)
	var dele := CabeloVivo.do_corpo(e._corpo)
	checar(CabeloVivo.distancia(dele.cor_media(), Color(PedidoCabelo.TINTAS[e.cabelo["tinta"]])) < 0.12, "funcionário faz a cor pedida (%s)" % e.cabelo["tinta"])


## Hora marcada: marca na tela, a pessoa chega na hora, paga mais; quem fica na mão reclama; o save guarda.
func _agenda() -> void:
	var l := await _loja()
	Servicos.estado()["feitos"]["corte_cabelo"] = 30
	var lista := AgendaSalao.hoje()
	checar(lista.size() == 3 and lista.all(func(a): return a["hora"] >= 9.5 and a["hora"] <= 18.0 and a["estado"] == "pedido" and Servicos.lista("cliente").has(a["servico"])), "três pedidos de horário: %s" % [lista.map(func(a): return [AgendaSalao.relogio(a["hora"]), a["servico"]])])
	checar(AgendaSalao.hoje() == lista, "a agenda do dia não muda sozinha")
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	var b := l.bancada_servico("corte_cabelo")
	b.abrir(null)
	var t := l._tela_aberta as TelaOficina
	(t.find_child("Horario_0", true, false) as Button).pressed.emit()
	await robo.q(3)
	checar(lista[0]["estado"] == "marcado", "o botão marca")
	(t.find_child("Horario_0", true, false) as Button).pressed.emit()
	await robo.q(3)
	checar(lista[0]["estado"] == "pedido", "e desmarca")
	(t.find_child("Horario_0", true, false) as Button).pressed.emit()
	(t.find_child("Horario_1", true, false) as Button).pressed.emit()
	l.fechar_tela()
	var hora := func(h: float): l.tempo_dia = Ritmo.duracao_dia() * (h - 8.0) / 12.0
	hora.call(float(lista[0]["hora"]) - 0.3)
	l._hora_marcada()
	checar(lista[0]["estado"] == "avisado" and l.clientes.is_empty(), "um aviso pouco antes, ninguém ainda")
	hora.call(float(lista[0]["hora"]) + 0.02)
	l._hora_marcada()
	var c := l.clientes[-1] as ClienteServico if not l.clientes.is_empty() else null
	checar(c != null and c.servico == lista[0]["servico"] and c.marcado == lista[0] and lista[0]["estado"] == "chegou", "na hora marcada a pessoa entra com o serviço certo")
	checar(c != null and c.fala_do_servico().contains(str(lista[0]["nome"])), "e diz quem é")
	l._hora_marcada()
	checar(l.clientes.size() == 1, "entra uma vez só")
	var casa := AgendaSalao.da_casa()
	checar(is_equal_approx(AgendaSalao.fez(lista[0], "perfeito", 100.0), 35.0) and AgendaSalao.da_casa() == casa + 1 and lista[0]["estado"] == "feito", "atendido no horário paga 35% a mais e vira gente da casa")
	checar(AgendaSalao.fez({}, "perfeito", 100.0) == 0.0, "quem veio sem marcar não")
	var notas: int = (Jogo.registro["notas"] as Array).size()
	AgendaSalao.fechar_dia()
	checar(lista[1]["estado"] == "furou" and (Jogo.registro["notas"] as Array).size() == notas + 1 and lista[2]["estado"] == "pedido", "marcou e não atendeu: nota ruim; quem não foi marcado não reclama")
	AgendaSalao._minha()["casa"] = 8
	Jogo.dia += 1
	checar(AgendaSalao.hoje().size() == 5 and AgendaSalao.hoje() != lista, "com oito da casa, cinco pedidos no dia seguinte")
	AgendaSalao.marcar(AgendaSalao.hoje()[2])
	Jogo.salvar()
	Servicos.estado()["agenda"].clear()
	Jogo.carregar()
	checar(AgendaSalao.da_casa() == 8 and AgendaSalao.hoje()[2]["estado"] == "marcado", "o save guarda a agenda")


func _salvar() -> void:
	var l := await _loja(12)
	Servicos.estado()["feitos"]["tatuagem"] = 3
	(Jogo.layout["pecas"] as Array).append({"id": "ofuro_spa", "pos": [0, 0, 4], "giro": 0})
	Jogo.salvar()
	remove_child(l)
	l.free()
	Servicos.estado()["feitos"].clear()
	Jogo.carregar()
	checar(Jogo.ramo == "salao" and Servicos.feitos("tatuagem") == 3 and Servicos.estacoes().has("ofuro_spa"), "salvou e abriu: ramo, prática e estação")
	l = Negocio.nova_loja() as LojaVarejo
	add_child(l)
	await robo.q(10)
	checar(l.bancadas().size() == Jogo.layout["pecas"].filter(func(p): return Dados.peca(p["id"]).get("estacao", false)).size(), "as estações voltam montadas")
