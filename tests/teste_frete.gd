extends "res://tests/caso.gd"
## O pedido grande dos outros negócios no mesmo caminhão dos Correios: a festa do restaurante (pratos da cozinha pro baú) e as caixas da
## loja geek (do estoque pro baú), até a casa do freguês. Mais o dia que fecha sem entregar e o salvar no meio.
## godot --headless --fixed-fps 60 res://tests/teste_frete.tscn [-- _nome_da_prova ...]

var loja: Loja


func provas() -> Array:
	return [_negociar, _mesa, _festa, _caixas, _sem_entregar, _salvar, _parcial, _unidades, _moto_pessoal, _isolamento]


func _abrir(ramo: String) -> void:
	for l in get_children():
		if l is Loja:
			l.queue_free()
	await get_tree().process_frame
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = 12
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 9000.0
	Jogo.nivel = 9
	Jogo.xp = Jogo.xp_do_nivel(9)
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	if ramo != "lanchonete":
		var id: String = Imperio.terrenos().keys()[0]
		Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": Dados.ramo(ramo).get("portes", ["geek_bairro"])[0], "comecou": Jogo.dia, "pronto": Jogo.dia}}
		Imperio.inaugurar(id)
		Imperio.trocar(id)
	loja = Negocio.nova_loja()
	add_child(loja)
	await esperar(1.0)
	loja._proximo_cliente = 9999.0


## O prato certo do pedido, como sairia da montagem.
func _prato(p: Pedido) -> Dictionary:
	return {"tipo": "lanche", "receita": p.receita, "numero": p.numero, "ingredientes": p.esperado(Dados.ramo(Jogo.ramo)).duplicate(), "qualidade": 1.0, "do_jogador": true}


func _na_traseira(c: CaminhaoJogador) -> void:
	loja.jogador.global_position = c.to_global(Vector3(0, 0.1, c.comprimento() / 2.0 + 0.8))


func _dirigir_e_entregar() -> void:
	var j := loja.jogador
	var f := loja.frete
	var c := f.caminhao
	checar(str(c.pode_dirigir.call()) == "", "com carga, pode dirigir")
	j.global_position = c.to_global(Vector3(-1.6, 0.1, -1.5))
	c.interagir(j)
	await esperar(0.7)
	checar(j.moto == c, "entrou na cabine")
	var de := j.global_position
	Input.action_press("mover_frente")
	await esperar(1.5)
	Input.action_release("mover_frente")
	checar(j.global_position.distance_to(de) > 3.0, "anda na rua: %.1f m" % j.global_position.distance_to(de))
	j.global_position = f._dono.global_position + Vector3(3.2, 0.1, 3.2)
	c.velocidade = 0.0
	await esperar(0.5)
	c.interagir(j)
	await esperar(0.2)
	_na_traseira(c)
	c.interagir(j)
	checar(c.acao(j).begins_with("Descer"), "na porta do freguês: " + c.acao(j))
	c.interagir(j)
	checar(j.segura("frete") and Carrinho.tem(j), "as caixas descem no carrinho")
	checar(f._acao_dono() == Dados.t("fre_entregar"), "e o freguês recebe: " + f._acao_dono())
	f._entregar()


## As contas da negociação: 400 conversas de cada jeito de ser.
func _negociar() -> void:
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	var rng := RandomNumberGenerator.new()
	var falas := {}
	var certo := 0
	var errado := 0
	var maximo := true
	var irrita := true
	var perfis := {}
	for semente in 400:
		Jogo.extra("negocio").clear()
		rng.seed = semente
		var n := Negociacao.new(400.0, rng)
		perfis[n.perfil] = true
		var p: Dictionary = Negociacao.dados()["perfis"][n.perfil]
		var antes := n.oferta
		var r := n.argumentar(str(p["gosta"]))
		certo += int(r["resultado"] == "convenceu")
		if n.oferta < antes or n._teto > n._teto_de_antes * 1.15 + 0.1:
			maximo = false
		checar_calado(n.argumentar(str(p["gosta"]))["fala"] == "")
		var m := Negociacao.new(400.0, rng)
		var vidas := m.paciencia
		r = m.argumentar(str(Negociacao.dados()["perfis"][m.perfil]["detesta"]))
		errado += int(r["resultado"] == "convenceu")
		if r["resultado"] != "convenceu" and m.paciencia != vidas - 1:
			irrita = false
		for f: float in [1.03, 1.12, 1.19, 2.0]:
			var k := Negociacao.new(400.0, rng)
			while k.estado == "aberta":
				falas[k.propor(k._teto * f + 5.0)["fala"]] = true
	checar(perfis.size() == 5, "cinco jeitos de ser: %s" % ", ".join(perfis.keys()))
	checar(certo > 260 and certo < 400 and errado < 70, "o argumento certo convence %d de 400; o errado, %d" % [certo, errado])
	checar(maximo and _calados == 0, "argumento vale uma vez e não leva o teto além de 15%")
	checar(irrita, "argumento que ele detesta custa paciência")
	checar(["neg_perto", "neg_alto", "neg_ofendido", "neg_ultima", "neg_desistiu"].all(func(x): return falas.has(x)), "reações pelo tamanho do pedido: %s" % ", ".join(falas.keys()))
	for l in ["pt", "en", "es"]:
		Dados.definir_idioma(l, false)
		for x: String in falas.keys() + ["neg_estado_sim", "neg_carinho_irrita", "neg_pressa_nao", "perfil_apressado", "fre_combinar"]:
			if x != "" and Dados.t(x, {"valor": "1"}) == x:
				checar(false, "falta %s em %s" % [x, l])
	Dados.definir_idioma("pt", false)
	# quem já negociou muito convence mais, e o freguês antigo tem mais paciência
	var novato := 0
	var mestre := 0
	for semente in 400:
		for vez in 2:
			Jogo.extra("negocio").clear()
			Jogo.extra("negocio")["fechados"] = vez * 20
			rng.seed = semente
			var n := Negociacao.new(400.0, rng)
			var id: String = Negociacao.ARGUMENTOS.filter(func(a): return not a in [n.dados()["perfis"][n.perfil]["gosta"], n.dados()["perfis"][n.perfil]["detesta"]])[0]
			if n.argumentar(id)["resultado"] == "convenceu":
				novato += 1 - vez
				mestre += vez
	checar(mestre > novato + 40, "lábia cresce com os negócios: convence %d → %d de 400" % [novato, mestre])
	Jogo.extra("negocio").clear()
	rng.seed = 9
	var a := Negociacao.new(400.0, rng)
	a.aceitar_oferta()
	(Jogo.extra("negocio")["amigos"] as Dictionary)[a.comprador] = 2
	rng.seed = 9
	var b := Negociacao.new(400.0, rng)
	checar(b.amigo and b.paciencia == int(Negociacao.dados()["perfis"][b.perfil]["paciencia"]) + 1, "%s lembra de você: um coração a mais" % b.comprador)
	Jogo.extra("negocio").clear()


var _calados := 0


func checar_calado(ok: bool) -> void:
	_calados += int(not ok)


func _clicar(c: Control) -> void:
	for apertou in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertou
		e.position = c.get_global_transform_with_canvas() * (c.size / 2.0)
		e.global_position = e.position
		get_viewport().push_input(e, true)
		await get_tree().process_frame


## O pedido grande da loja geek negociado com o mouse, na tela de verdade; e quem vai embora.
func _mesa() -> void:
	await _abrir("geek")
	var j := loja.jogador
	var f := loja.frete
	var id: String = Mercadoria.produtos()[0]
	Mercadoria.por(Mercadoria.chave(id, 0, str((Mercadoria.tamanhos(id).keys() + ["U"])[0])), 60)
	f.chamar()
	_na_traseira(f.caminhao)
	f.caminhao.interagir(j)
	await esperar(0.6)
	var t := loja._tela_aberta as TelaPedidoGrande
	checar(t != null, "o freguês quer combinar o preço")
	var n: Negociacao = f.pedido["negocio"]
	var gosta := str(Negociacao.dados()["perfis"][n.perfil]["gosta"])
	await _clicar(t.find_child("Argumento_" + gosta, true, false))
	checar(n.usados == [gosta], "argumenta clicando: %s" % (t.find_child("Fala", true, false) as Label).text)
	checar((t.find_child("Argumento_" + gosta, true, false) as Button).disabled, "e o argumento já foi")
	await _clicar(t.find_child("Propor", true, false))
	if n.estado == "aberta":
		await _clicar(t.find_child("Aceitar", true, false))
	await esperar(0.5)
	checar(n.estado == "fechada" and f.pedido.has("fator"), "fechou em R$ %.2f (cheio R$ %.2f)" % [n.valor_fechado, f.valor_cheio()])
	checar(absf(f.valor_cheio() * float(f.pedido["fator"]) - n.valor_fechado) < 0.01, "e é esse o preço que vale")
	checar(f.caminhao.acao(j).begins_with("Carregar"), "agora carrega: " + f.caminhao.acao(j))
	var perdidos: int = int(Jogo.registro["perdidos"])
	f.novo_dia()
	f.chamar()
	_na_traseira(f.caminhao)
	f.caminhao.interagir(j)
	await esperar(0.5)
	t = loja._tela_aberta as TelaPedidoGrande
	var mesa := t.find_child("Negocio", true, false) as PainelNegocio
	for i in 4:
		if f.pedido.has("negocio"):
			mesa.propor(99999.0)
	checar(f.pedido.is_empty() and f.caminhao == null, "abusou: ele desiste e o caminhão vai embora")
	checar((int(Jogo.registro["perdidos"])) == perdidos, "sem contar como freguês perdido")
	await esperar(2.0)
	checar(not loja.tem_tela_aberta(), "a tela fecha sozinha")


func _festa() -> void:
	await _abrir("lanchonete")
	var j := loja.jogador
	var f := loja.frete
	checar(f != null and f.chamar(), "chega o pedido da festa")
	var n := f.total()
	checar(n >= 3 and loja.delivery.na_cozinha().size() == n, "%d pratos na cozinha, todos pro mesmo endereço" % n)
	checar(str(f.caminhao.pode_dirigir.call()) != "", "vazio ele não sai")
	checar(loja.van_correio == null, "parado na vaga não atrapalha o trânsito")
	for e: Dictionary in (f.pedido["entregas"] as Array).duplicate():
		j.segurar(_prato(e["pedido"]))
		_na_traseira(f.caminhao)
		checar(loja.delivery.quem_recebe(e["pedido"].numero) == null, "o motoboy não leva prato da festa")
		f.caminhao.interagir(j)
	checar(f.prontos() == n and j.mao_vazia() and loja.delivery.na_cozinha().is_empty(), "os pratos foram pro baú")
	checar(not loja.delivery.ocioso(), "a loja espera a entrega antes de fechar o dia")
	var antes := Jogo.dinheiro
	var xp := Jogo.xp
	await _dirigir_e_entregar()
	checar(float(f.ultima["nota"]) >= 4.0 and Jogo.dinheiro > antes and Jogo.xp > xp, "festa paga: nota %s, R$ %.2f + R$ %.2f, +%d xp" % [f.ultima["nota"], f.ultima["valor"], f.ultima["gorjeta"], Jogo.xp - xp])
	checar(f.pedido.is_empty() and j.mao_vazia() and not Carrinho.tem(j), "acabou e a mão ficou livre")
	checar(loja.delivery.ocioso(), "a loja já pode fechar o dia")


func _caixas() -> void:
	await _abrir("geek")
	var j := loja.jogador
	var f := loja.frete
	var id: String = Mercadoria.produtos()[0]
	var k := Mercadoria.chave(id, 0, str((Mercadoria.tamanhos(id).keys() + ["U"])[0]))
	Mercadoria.por(k, 60)
	checar(f != null and f.chamar(), "chega o pedido de caixas na loja geek")
	var estoque := Mercadoria.na_reserva(id)
	var quer := int(f.pedido["itens"][0][1])
	checar(str(f.pedido["itens"][0][0]) == id, "pede o que a casa mais tem: %d de %s" % [quer, Mercadoria.nome(id)])
	_na_traseira(f.caminhao)
	checar(f.caminhao.acao(j) == Dados.t("fre_combinar"), "antes de carregar: " + f.caminhao.acao(j))
	f.combinar(f.valor_cheio() * 0.9)
	for i in f.total():
		f.caminhao.interagir(j)
	checar(f.prontos() == f.total() and Mercadoria.na_reserva(id) == estoque - quer, "%d caixas saíram do estoque pro baú" % f.prontos())
	await esperar(0.1)
	checar(f._caixas.mesh != null, "e aparecem empilhadas")
	# duas batidas no caminho
	f.caminhao.tranco.emit(1.0, true)
	f.caminhao.tranco.emit(1.0, true)
	var antes := Jogo.dinheiro
	await _dirigir_e_entregar()
	checar(Jogo.dinheiro > antes and float(f.ultima["nota"]) < 4.6, "recebe menos pela carga batida: nota %s, R$ %.2f" % [f.ultima["nota"], f.ultima["valor"]])
	checar(not Jogo.mercadoria.has("frete_em_transito"), "o estoque fecha")


func _sem_entregar() -> void:
	await _abrir("lanchonete")
	var f := loja.frete
	f.chamar()
	loja.delivery.novo_dia()
	f.novo_dia()
	checar(f.pedido.is_empty() and f.caminhao == null and loja.delivery.na_cozinha().is_empty(), "o dia vira: a festa acaba e a cozinha fica limpa")
	checar(loja.delivery.ocioso(), "e nada segura o fechamento")
	f.chamar()
	for e: Dictionary in loja.delivery.na_cozinha():
		loja.delivery.cancelar(e)
	await esperar(0.2)
	checar(f.pedido.is_empty(), "cozinha fechada sem nenhum prato: a festa termina sozinha")


func _salvar() -> void:
	await _abrir("geek")
	var id: String = Mercadoria.produtos()[0]
	Mercadoria.por(Mercadoria.chave(id, 0, str((Mercadoria.tamanhos(id).keys() + ["U"])[0])), 60)
	var antes := Mercadoria.na_reserva(id)
	loja.frete.chamar()
	_na_traseira(loja.frete.caminhao)
	loja.frete.combinar(loja.frete.valor_cheio())
	for i in 3:
		loja.frete.caminhao.interagir(loja.jogador)
	checar(Mercadoria.na_reserva(id) == antes - 3, "três caixas no baú")
	Jogo.salvar()
	loja.queue_free()
	await get_tree().process_frame
	checar(Jogo.carregar(), "carrega no meio do pedido")
	loja = Negocio.nova_loja()
	add_child(loja)
	await esperar(0.5)
	checar(Mercadoria.na_reserva(id) == antes, "e o que estava no baú voltou pro estoque (%d)" % Mercadoria.na_reserva(id))


func _parcial() -> void:
	await _abrir("lanchonete")
	var j := loja.jogador
	var f := loja.frete
	checar(f.chamar(), "frete de festa")
	var e: Dictionary = f.pedido["entregas"][0]
	j.segurar(_prato(e["pedido"]))
	_na_traseira(f.caminhao)
	f.caminhao.interagir(j)
	await _dirigir_e_entregar()
	await esperar(0.2)
	checar(loja.delivery.na_cozinha().is_empty(), "sem pedidos órfãos")
	f.caminhao.tranco.emit(1.0, true)
	checar(f.pedido.is_empty(), "não reabrir frete com tranco")
	await esperar(0.1)

func _unidades() -> void:
	await _abrir("geek")
	var origem := Imperio.atual()
	var id: String = Mercadoria.produtos()[0]
	Mercadoria.por(Mercadoria.chave(id, 0, str((Mercadoria.tamanhos(id).keys() + ["U"])[0])), 60)
	var antes := Mercadoria.na_reserva(id)
	checar(loja.frete.chamar(), "pedido de caixas")
	_na_traseira(loja.frete.caminhao)
	loja.frete.combinar(loja.frete.valor_cheio())
	for i in 3:
		loja.frete.caminhao.interagir(loja.jogador)
	checar(Mercadoria.na_reserva(id) == antes - 3, "3 no baú")
	var legado := Mercadoria.chave(id, 0, str((Mercadoria.tamanhos(id).keys() + ["U"])[0]))
	var v := Viagem.ir(loja, Imperio.MATRIZ)
	checar(v != null, "viagem permitida")
	if v == null:
		return
	loja = await v.chegou
	await esperar(0.5)
	checar(Mercadoria.na_reserva(id) == 0, "matriz não recebe caixas da filial")
	Jogo.extra("frete")["fora"] = [legado]
	FreteDaCasa._devolver_estoque()
	checar(Mercadoria.na_reserva(id) == 0 and Jogo.extra("frete").has("fora"), "carga legada aguarda uma unidade do ramo certo")
	v = Viagem.ir(loja, origem)
	checar(v != null, "volta à filial")
	if v == null:
		return
	loja = await v.chegou
	await esperar(0.5)
	FreteDaCasa._devolver_estoque()
	checar(Mercadoria.na_reserva(id) == antes + 1 and not Jogo.extra("frete").has("fora"), "a filial recupera a carga e a caixa legada uma única vez")


func _moto_pessoal() -> void:
	await _abrir("lanchonete")
	Jogo.fase = "aberta"
	var j := loja.jogador
	var d := loja.delivery
	checar(not d.ativo() and d.pode_assumir(), "corrida disponível mesmo sem motoboy")
	TelaMapa.filtro = ""
	var t := TelaMapa.abrir(loja)
	await esperar(0.5)
	var b := t.find_child("AssumirEntrega", true, false) as Button
	checar(b != null, "o mapa oferece a corrida")
	if b == null:
		t.fechar()
		return
	await _clicar(b)
	await esperar(0.5)
	var e := d.pessoal
	checar(not e.is_empty() and not d.pode_assumir(), "um ticket por vez")
	if e.is_empty():
		return
	var p: Pedido = e["pedido"]
	checar(p in loja.tickets and d.pra_moto().is_empty(), "ticket na cozinha fora da fila dos motoboys")
	var prato := _prato(p)
	prato["numero"] = -1
	j.segurar(prato)
	loja.moto.interagir(j)
	checar(j.segura("lanche") and d.pessoal["estado"] == "cozinha", "não toma o prato de outra mesa")
	j.esvaziar_mao()
	j.segurar(_prato(p))
	j.global_position = loja.moto.global_position + Vector3.RIGHT
	checar(loja.moto.acao(j) == Dados.t("rota_guardar"), "pode guardar o prato")
	loja.moto.interagir(j)
	checar(j.mao_vazia() and not p in loja.tickets and not d.ocioso(), "moto carregada, entrega ainda em aberto")
	checar(loja.moto._visual.has_node("Melhorias/mochila_termica"), "bolsa no bagageiro")
	checar(d._acao_pessoal().begins_with("!"), "não entrega com a moto longe")
	loja.moto.interagir(j)
	await esperar(0.7)
	checar(j.moto == loja.moto and d.pessoal.has("ref"), "sobe na moto com rota")
	var de := j.global_position
	Input.action_press("mover_frente")
	await esperar(1.3)
	Input.action_release("mover_frente")
	checar(j.global_position.distance_to(de) > 0.5, "anda com a bolsa presa")
	loja.moto.velocidade = 0.0
	j.global_position = d._destinatario.global_position + Vector3(2.2, 0.1, 0)
	await esperar(0.2)
	loja.moto.interagir(j)
	await esperar(0.3)
	j.global_position = d._destinatario.global_position + Vector3.RIGHT
	checar(d._acao_pessoal() == Dados.t("fre_entregar"), "estacionou perto")
	var antes := Jogo.dinheiro
	var xp := Jogo.xp
	d._receber_pessoal(j)
	checar(d.pessoal.is_empty() and d.ocioso() and e["estado"] == "feito", "moto livre e atendimento encerrado")
	checar(Jogo.dinheiro > antes and Jogo.xp > xp, "venda e XP")
	var saldo := Jogo.dinheiro
	d._receber_pessoal(j)
	checar(saldo == Jogo.dinheiro, "não paga duas vezes")
	j.global_position = Vector3(0, 0.1, 0)
	d.assumir()
	checar(not d.pessoal.is_empty(), "segunda corrida")
	if d.pessoal.is_empty():
		return
	j.segurar(_prato(d.pessoal["pedido"]))
	d.carregar_moto(j)
	d.pessoal["rodou"] = 481.0
	await esperar(0.1)
	checar(d.ocioso() and d.pessoal.is_empty() and saldo == Jogo.dinheiro, "corrida abandonada libera o fechamento sem pagar")


func _isolamento() -> void:
	await _abrir("lanchonete")
	Jogo.nivel = 30
	Jogo.xp = Jogo.xp_do_nivel(30)
	var antes := Delivery.frescor(85.0)
	checar(antes < 1.0 and Delivery.frescor(30.0) == 1.0, "o tempo no baú afeta o sabor")
	checar(Jogo.desbloquear("equipamento", "forro_termico") and Delivery.frescor(85.0) == 1.0, "o forro conserva o prato")
	checar(Jogo.desbloquear("equipamento", "suspensao_carga"), "compra os amortecedores")
	Jogo.salvar()
	Jogo.equipamentos.clear()
	checar(Jogo.carregar() and Jogo.efeito("amortecimento", 0.0) == 0.45 and Delivery.frescor(85.0) == 1.0, "equipamentos persistem")
