extends "res://tests/caso.gd"
## Pra viagem: tamanhos de pizza, o que cabe onde, o passo a passo do balcão, nota, preço, freguês, equipe, moto e arremesso.


func provas() -> Array:
	return [_sem_balcao, _tamanhos, _passo_a_passo, _dobrada, _nota_e_preco, _outros_pratos, _fregues_leva, _equipe_embala, _moto, _arremesso, _pedido_salvo]


func _mirar(j: Jogador, est: EstacaoEmbalagem, k: String) -> void:
	est._na_pilha(j, k)


func _sem_balcao() -> void:
	var loja := await nova_loja()
	var p := Pedido.gerar(Dados.ramo("lanchonete"), loja._rng, Dados.clientes, false, ["pizza_calabresa"], [], [])
	Embalagens.ajustar(loja, p, loja._rng, true)
	checar(not p.viagem and p.tamanho == "", "sem o balcão ninguém pede pra viagem nem tamanho")
	checar(float(p.avaliar(CmdEmbalagem.pizza("m"), Dados.ramo("lanchonete"))["pacote"]["perde"]) == 0.0, "e a nota é a de sempre")
	checar(p.preco(CmdEmbalagem.pizza("m"), Dados.ramo("lanchonete")) == Jogo.preco_receita("pizza_calabresa"), "e o preço também")


func _tamanhos() -> void:
	var loja := await nova_loja()
	var b := loja.bancada_pizza as BancadaPizza
	if b == null:
		b = BancadaPizza.new()
		b.montar(loja, "loja", "bancada_pizza", Vector3(1.4, 0.85, 0.75))
		loja.add_child(b)
	CmdEmbalagem.balcao(loja)
	checar(PizzaVisual.escala({}) == PizzaVisual.ESCALA, "sem tamanho, a pizza é a de sempre")
	checar(PizzaVisual.escala({"tamanho": "p"}) < PizzaVisual.ESCALA and PizzaVisual.escala({"tamanho": "g"}) > PizzaVisual.ESCALA, "P é menor e G é maior")
	for ing in ["massa", "molho_tomate", "queijo", "calabresa"]:
		Jogo.estoque_estacao[ing] = 9
	b.por_tamanho("g")
	b.na_mao = true
	checar(b.escolher("massa") and Embalagens.tamanho(b.pizza) == "g", "a massa nasce no tamanho escolhido")
	b.animando = false
	b.por_tamanho("p")
	checar(Embalagens.tamanho(b.pizza) == "p", "massa pelada ainda troca de tamanho")
	b.animando = false
	b.por_tamanho("g")
	b.animando = false
	b.escolher("molho_tomate")
	b.animando = false
	b.por_tamanho("p")
	checar(Embalagens.tamanho(b.pizza) == "g", "depois do molho não troca mais")
	b.pizza["ponto"] = "pronto"
	checar(str(b.servir().get("tamanho", "")) == "g", "o tamanho vai junto até a mão")
	for t in Embalagens.TAMANHOS:
		var pz := CmdEmbalagem.pizza(t)
		pz["oval"] = [1.05, 0.95]
		checar(Embalagens.cabe("caixa_" + t, pz) == "", "a pizza %s mais torta cabe na caixa %s" % [t, t])
	checar(Embalagens.cabe("caixa_p", CmdEmbalagem.pizza("m")) == "dobra" and Embalagens.cabe("caixa_m", CmdEmbalagem.pizza("g")) == "dobra", "maior que a caixa: só dobrando")
	checar(Embalagens.cabe("caixa_g", CmdEmbalagem.pizza("p")) == "", "menor sempre entra")


func _passo_a_passo() -> void:
	var loja := await nova_loja()
	var est := CmdEmbalagem.balcao(loja)
	checar(est != null, "o balcão monta na loja")
	var j := loja.jogador
	checar(est.acao(j).begins_with("!"), "de mão vazia ele diz pra mirar numa pilha")
	CmdEmbalagem.na_mao(loja, CmdEmbalagem.pizza("m"))
	checar(est.acao(j).begins_with("!"), "com a pizza, manda escolher a embalagem")
	checar(est._acao_pilha("saco").begins_with("!"), "pizza não vai no saco")
	var antes := Jogo.dinheiro
	_mirar(j, est, "caixa_m")
	checar(est.aberta == "caixa_m" and j.mao_vazia() and not est.lanche.is_empty(), "mirar na pilha abre a caixa e põe a pizza dentro")
	checar(is_equal_approx(antes - Jogo.dinheiro, float(Embalagens.tipo("caixa_m")["custo"])), "a caixa custa o preço dela")
	checar(EmbalagemVisual.tampa(est._visual).rotation.x < -1.0 and est._visual.has_node("Comida"), "tampa levantada, pizza à vista")
	var cx := est._visual.get_node("Caixa")
	checar(absf((cx.find_child("aba_1", true, false) as Node3D).rotation.x) > 1.0, "a caixa sai da pilha com as abas no chão")
	await esperar(0.5)
	checar(["aba_1", "aba_2", "aba_3", "aba_4"].all(func(a): return (cx.find_child(a, true, false) as Node3D).rotation.length() < 0.01), "e se dobra sozinha")
	checar(est._acao_pilha("caixa_g").begins_with("!"), "um pacote de cada vez")
	est.interagir(j)
	await esperar(0.4)
	checar(est.fechada and absf(EmbalagemVisual.tampa(est._visual).rotation.x) < 0.01, "fecha a tampa")
	est.interagir(j)
	checar(j.segura("lanche") and str(j.segurando["embalagem"]["id"]) == "caixa_m" and est.aberta == "", "pega o pacote e o lugar fica livre")
	checar(j.mao.get_child_count() > 0 and j.mao.find_child("Tampa", true, false) != null, "e a caixa aparece na mão")
	j.esvaziar_mao()
	_mirar(j, est, "caixa_g")
	est.interagir(j)
	checar(j.segura("embalagem"), "caixa vazia também se pega")
	est.interagir(j)
	checar(est.aberta == "caixa_g" and j.mao_vazia(), "e volta pro balcão")
	_mirar(j, est, "caixa_g")
	checar(est.aberta == "", "ou pra pilha")


func _dobrada() -> void:
	var loja := await nova_loja()
	var est := CmdEmbalagem.balcao(loja)
	CmdEmbalagem.na_mao(loja, CmdEmbalagem.pizza("g"))
	_mirar(loja.jogador, est, "caixa_p")
	checar(bool(est.lanche["embalagem"]["dobrada"]), "pizza G na caixa P entra dobrada")
	var p := Pedido.new()
	p.receita = "pizza_calabresa"
	p.tamanho = "g"
	p.viagem = true
	est.fechar()
	var a := Embalagens.avaliar(p, est.lanche)
	checar("dobrada" in a["motivos"] and float(a["perde"]) >= 1.5, "e o freguês repara (−%s)" % a["perde"])
	var fatos := Acontecimentos.lista().size()
	Embalagens.recebeu(p, est.lanche, "Teste")
	checar(Acontecimentos.lista().size() == fatos + 1, "vira assunto no bairro")


func _nota_e_preco() -> void:
	var loja := await nova_loja()
	var r := Dados.ramo("lanchonete")
	var p := Pedido.new()
	p.receita = "pizza_calabresa"
	p.tamanho = "m"
	p.viagem = true
	var nu := CmdEmbalagem.pizza("m")
	var certo := CmdEmbalagem.pizza("m")
	Embalagens.por(certo, "caixa_m")
	certo["embalagem"]["fechada"] = true
	var sobra := CmdEmbalagem.pizza("m")
	Embalagens.por(sobra, "caixa_g")
	var na := float(p.avaliar(certo, r)["nota"])
	checar(na == 5.0, "embalada certinho: nota cheia")
	checar(float(p.avaliar(nu, r)["nota"]) == 4.0, "sem caixa perde uma estrela")
	checar(p.avaliar(sobra, r)["pacote"]["motivos"] == ["sobra", "aberta"], "caixa grande demais e aberta: dois motivos")
	checar(Embalagens.mult_gorjeta(p, certo) > 1.0 and Embalagens.mult_gorjeta(p, nu) == 1.0, "bem embalado rende gorjeta")
	var base := p.preco(nu, r)
	checar(is_equal_approx(p.preco(certo, r), base + float(Embalagens.cfg()["taxa"])), "e a taxa da embalagem")
	p.tamanho = "g"
	var g := CmdEmbalagem.pizza("g")
	checar(p.preco(g, r) > base and p.preco(nu, r) == base, "a G vale mais, mas só se for G mesmo")
	checar("menor" in Embalagens.avaliar(p, nu)["motivos"], "pediu G, veio M: reclama")
	checar(p.resumo().contains(Embalagens.letra("g")), "o papelzinho diz o tamanho")
	checar(loja != null, "loja de pé")


func _outros_pratos() -> void:
	var loja := await nova_loja()
	checar(Embalagens.certa(CmdEmbalagem.sanduiche()) == "caixinha", "lanche sozinho: caixinha")
	var c := CmdEmbalagem.sanduiche(true)
	checar(Embalagens.certa(c) == "saco" and Embalagens.cabe("caixinha", c) == "tudo" and Embalagens.cabe("saco", c) == "", "com fritas: saco")
	var sopa := {"tipo": "lanche", "chef": true, "prato": "sopa", "receita": "canja", "ingredientes": Dados.ramo(Jogo.ramo)["cardapio"]["canja"]["ingredientes"]}
	checar(Embalagens.certa(sopa) == "pote" and Embalagens.cabe("saco", sopa) == "outra", "sopa: pote, nunca saco")
	var est := CmdEmbalagem.balcao(loja)
	for par in [["caixinha", CmdEmbalagem.sanduiche()], ["saco", c], ["pote", sopa]]:
		CmdEmbalagem.na_mao(loja, par[1])
		_mirar(loja.jogador, est, par[0])
		var abriu := not est.lanche.is_empty()
		est.interagir(loja.jogador)
		await esperar(0.3)
		est.interagir(loja.jogador)
		checar(abriu and loja.jogador.segura("lanche") and bool(loja.jogador.segurando["embalagem"]["fechada"]), "embala em: " + str(par[0]))
	loja.jogador.esvaziar_mao()
	var x := loja.jogador
	x.segurar({"tipo": "bandeja", "itens": []})
	CmdEmbalagem.balcao(loja).abrir("caixa_m")
	est.guardar(CmdEmbalagem.pizza("m"))
	est.fechar()
	est.interagir(x)
	checar((x.segurando.get("itens", []) as Array).size() == 1, "o pacote vai na bandeja")


func _fregues_leva() -> void:
	var loja := await nova_loja()
	CmdEmbalagem.balcao(loja)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	var c := CmdEmbalagem.cliente(loja, "x_salada")
	checar(c.pedido.viagem and c.pedido.fala.length() > 5, "o freguês pede pra viagem")
	checar(await ate(func(): return c.estado == "balcao" and c.chegou(), 25.0), "chega no balcão")
	loja.anotar_pedido(c, "jogador")
	checar(c.assento.is_empty(), "e não ocupa mesa")
	c.pedido.sem = []
	var l := CmdEmbalagem.sanduiche()
	Embalagens.por(l, "caixinha")
	l["embalagem"]["fechada"] = true
	c.receber_lanche(l, 1.0)
	checar(c.estado == "saindo" and c.has_node("Pacote"), "sai com o pacote nas mãos")
	checar(float(c.avaliacao["nota"]) >= 4.5, "contente (%s)" % [c.avaliacao])


func _equipe_embala() -> void:
	var loja := await nova_loja()
	CmdEmbalagem.balcao(loja)
	var p := Pedido.new()
	p.receita = "pizza_calabresa"
	p.tamanho = "g"
	p.viagem = true
	var l := CmdEmbalagem.pizza("g")
	Embalagens.equipe(loja, l, p)
	checar(str(l["embalagem"]["id"]) == "caixa_g" and Embalagens.avaliar(p, l)["motivos"].is_empty(), "o contratado embala na caixa certa")
	p.viagem = false
	var m := CmdEmbalagem.pizza("m")
	Embalagens.equipe(loja, m, p)
	checar(not m.has("embalagem"), "quem come aqui recebe no suporte")
	l["numero"] = 3
	var pronto := loja.deixar_lanche_pronto(l)
	checar(pronto.find_child("Tampa", true, false) != null, "na janela aparece a caixa fechada")


func _moto() -> void:
	var loja := await nova_loja("lanchonete", 12)
	CmdEmbalagem.balcao(loja)
	if loja.delivery == null:
		checar(true, "sem delivery nesta loja")
		return
	var e: Dictionary = loja.delivery.novo_pedido()
	checar(not e.is_empty() and (e["pedido"] as Pedido).viagem, "pedido da moto sai sempre embalado")


func _arremesso() -> void:
	var loja := await nova_loja()
	var est := CmdEmbalagem.balcao(loja)
	var pz := CmdEmbalagem.pizza("m")
	checar(not est.aceita_arremesso(pz), "sem caixa aberta a pizza não encaixa")
	est.abrir("caixa_p")
	checar(not est.aceita_arremesso(pz), "na caixa pequena também não")
	est.abrir("caixa_m")
	checar(est in Arremessaveis.candidatos(loja, pz), "com a caixa certa aberta, é alvo")
	checar(est.receber_arremesso(pz, loja.jogador) and not est.lanche.is_empty(), "e a pizza voa pra dentro")
	est._limpar()
	checar(est.receber_arremesso({"tipo": "embalagem", "id": "caixa_g"}, loja.jogador) and est.aberta == "caixa_g", "caixa arremessada abre no balcão")


func _pedido_salvo() -> void:
	var loja := await nova_loja()
	CmdEmbalagem.balcao(loja)
	Jogo.salvar()
	var antes := Embalagens.estacao(loja).global_position
	loja.queue_free()
	await get_tree().process_frame
	Jogo.carregar()
	var outra: Loja = Negocio.nova_loja()
	add_child(outra)
	await esperar(0.2)
	checar(Embalagens.estacao(outra) != null and Embalagens.estacao(outra).global_position.distance_to(antes) < 0.05, "o balcão continua lá depois de salvar e abrir")
