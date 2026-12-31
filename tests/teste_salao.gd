extends "res://tests/caso.gd"
## O salão de beleza inteiro: catálogo, estações, minijogos próprios, um dia de trabalho do começo ao fim e o save.
## godot --headless --fixed-fps 60 res://tests/teste_salao.tscn [-- <prova>]

const MEUS := ["corte", "lavar", "modelar", "joia"]

var robo: RoboOficina


func provas() -> Array:
	return [_catalogo, _plantas, _mao_ruim, _cadeiras, _comprar_e_atender, _movimento, _cabelo, _agenda, _salvar]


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
			"corte":  # corta tudo no meio da mecha
				var c := m.centro()
				await robo.arrastar(c + Vector3(-0.24, 0, 0.05), c + Vector3(0.24, 0, 0.05), 20)
				checar(m.erros >= 5, "corte: curto demais conta erro (%d)" % m.erros)
			"lavar":
				await robo.ir(m.centro() + Vector3(0, 0, 0.108))
				robo.botao(true)
				await robo.espera(1.5)
				robo.botao(false)
				checar(m.erros >= 1 and m.progresso() < 0.1, "lavar: espuma no rosto não vale")
			"modelar":  # desce voando
				await robo.arrastar(m.ponto(0, 0.0), m.ponto(0, 1.05), 5)
				var notas: Array = m._m[0]["notas"]
				checar(notas.size() < MiniModelar.GOMOS or notas.any(func(x): return x < 1.0), "modelar: correndo a mecha não fica boa (%d gomos)" % notas.size())
				await robo.ir(m.ponto(m._vez, float(m._m[m._vez]["i"]) / MiniModelar.GOMOS))
				robo.botao(true)
				await robo.espera(4.0)
				robo.botao(false)
				checar(m.erros >= 1, "modelar: parado queima")
			"joia":
				var errada: Dictionary = m._band.filter(func(x): return not is_same(x, m._pedido))[0]
				await robo.arrastar(errada["casa"], m._alvo(0), 12)
				await robo.espera(0.4)
				checar(m.erros == 1 and m._vez == 0, "joia: a errada volta pra bandeja")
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
	var jeitos := {}
	for k in 40:
		jeitos[str(Servicos.criar("corte_cabelo", 0.0)["sorte"])] = true
	checar(jeitos.size() >= 8, "corte: %d combinações de linha e cabelo" % jeitos.size())


## Pintou, sai de cabelo novo: todo freguês da cidade tem um quadrado de cabelo que não é a pele, em pé e sentado.
func _cabelo() -> void:
	var ruins := []
	var custo := 0
	var n := 0
	for k in range(1, 31):
		var id := "cliente_normal" + ("" if k == 1 else "_%d" % k)
		for tipo in ["personagem", "personagem_sentado"]:
			if not ResourceLoader.exists(Visuais.caminho(tipo, id)):
				continue
			var corpo := Visuais.modelo(tipo, id, "", Vector3(0.6, 1.6, 0.6))
			add_child(corpo)
			n += 1
			var t := Time.get_ticks_usec()
			if not CabeloNovo._pintar_corpo(corpo, Color("#8E5BA6")):
				ruins.append("%s %s" % [tipo, id])
			custo = maxi(custo, Time.get_ticks_usec() - t)
			corpo.queue_free()
	checar(ruins.is_empty() and n >= 30, "%d bonecos pintam o cabelo (o pior levou %.1f ms) %s" % [n, custo / 1000.0, ruins])
	var l := await _loja()
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	CmdOficina.chamar(l, "corte_cabelo")
	var c := l.clientes[-1] as ClienteServico
	c.servico = "coloracao"
	c.reservado = true
	CabeloNovo.ao_terminar("coloracao", "perfeito", l)
	var mi := c._corpo.find_child("head-mesh", true, false) as MeshInstance3D
	checar(mi.get_surface_override_material(0) != null, "quem fez coloração troca de cor (%s)" % c._modelo_id)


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
