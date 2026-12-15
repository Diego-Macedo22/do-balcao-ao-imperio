extends Node
## Testes do Claude. Rodar: godot --headless res://tests/testes.tscn
## Sai com código 0 se tudo passou, 1 se algo falhou.

var _falhas := 0
var _total := 0


func _ready() -> void:
	# um save por processo: duas suítes rodando juntas não podem sobrescrever o save uma da outra
	Jogo.caminho_save = "user://save_teste_%d.json" % OS.get_process_id()
	# só um teste: godot --headless res://tests/testes.tscn -- _teste_preparo
	var so := OS.get_cmdline_user_args()
	if not so.is_empty() and has_method(so[0]):
		await call(so[0])
		_fim()
		return
	_testes_pedido()
	_testes_economia()
	_testes_save()
	await _teste_atendimento_completo()
	await _teste_funcionario()
	await _teste_funcionario_sobras()
	await _teste_funcionario_fogao_peixe()
	await _teste_layout_e_caminhos()
	await _teste_clientes_nao_se_atravessam()
	await _teste_mover_moveis()
	await _teste_entrega()
	await _teste_chapa()
	await _teste_fritadeira()
	await _teste_fogao_e_dupla()
	await _teste_bebidas_e_combo()
	await _teste_cafe_e_milkshake()
	await _teste_extras_e_decoracao()
	await _teste_cozinhas()
	await _teste_preparo()
	await _teste_montagem_de_perto()
	await _teste_equipe_nova()
	await _teste_ferramentas()
	await _teste_zelador_ferramentas()
	await _teste_cozinha()
	_testes_negociacao()
	await _teste_vender_movel()
	await _teste_catalogo()
	await _teste_progressao()
	await _teste_vinhetas()
	_fim()


func _fim() -> void:
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(condicao: bool, nome: String) -> void:
	_total += 1
	if condicao:
		print("  ok  ", nome)
	else:
		_falhas += 1
		printerr("  FALHOU  ", nome)


func _pedido(receita: String, sem: Array = []) -> Pedido:
	var p := Pedido.new()
	p.receita = receita
	p.sem = sem
	return p


func _testes_pedido() -> void:
	print("Pedido")
	var r := Dados.ramo("lanchonete")
	var p := _pedido("x_salada", ["tomate"])
	checar(p.esperado(r) == ["pao", "carne", "queijo", "alface"], "esperado tira o 'sem'")
	var perfeito := {"ingredientes": ["pao", "alface", "carne", "queijo"], "pontos_carne": ["ponto"]}
	checar(is_equal_approx(p.avaliar(perfeito, r)["nota"], 5.0), "lanche perfeito = 5 (ordem não importa)")
	var com_tomate := {"ingredientes": ["pao", "carne", "queijo", "alface", "tomate"], "pontos_carne": ["ponto"]}
	checar(is_equal_approx(p.avaliar(com_tomate, r)["nota"], 3.5), "um ingrediente a mais = 3,5")
	var cru := {"ingredientes": ["pao", "carne", "queijo", "alface"], "pontos_carne": ["cru"]}
	checar(is_equal_approx(p.avaliar(cru, r)["nota"], 3.0), "carne crua tira 2")
	checar(is_equal_approx(p.avaliar(com_tomate, r, true)["nota"], 3.0), "cliente exigente é mais rigoroso")
	var nada := {"ingredientes": ["pao"], "pontos_carne": []}
	checar(p.avaliar(nada, r)["nota"] < 1.5, "lanche muito errado tem nota de não pagar")
	checar(not Pedido.calcular_pagamento(10, 1.0, 1.0, 1.0)["paga"], "nota muito baixa não paga")
	var pg := Pedido.calcular_pagamento(10, 5.0, 1.0, 1.0)
	checar(pg["paga"] and pg["gorjeta"] > 0.0, "nota 5 paga e dá gorjeta")
	checar(Pedido.calcular_pagamento(10, 3.0, 1.0, 1.0)["gorjeta"] == 0.0, "nota 3 não dá gorjeta")
	checar(Pedido.nota_final(5.0, 1.0) == 5.0 and Pedido.nota_final(5.0, 0.0) == 3.75, "demora tira até 1,25 da nota")
	checar(Pedido.calcular_pagamento(10, 5.0, 0.0, 1.0)["gorjeta"] < pg["gorjeta"], "demora encolhe a gorjeta")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var ok := true
	for i in 50:
		var g := Pedido.gerar(r, rng, Dados.clientes)
		if not r["cardapio"].has(g.receita) or g.fala == "" or g.sem.has("pao") or g.sem.has("carne"):
			ok = false
	checar(ok, "pedidos gerados são válidos e nunca tiram pão/carne")


func _testes_economia() -> void:
	print("Economia")
	Jogo.novo_jogo("mina")
	var inicial := Jogo.dinheiro
	checar(inicial == float(Dados.cfg("dinheiro_inicial")), "começa com o dinheiro do config")
	checar(Jogo.comprar_caixa("queijo"), "compra caixa")
	checar(Jogo.dinheiro == inicial - float(Dados.produtos["queijo"]["custo_caixa"]) and Jogo.estoque_reserva["queijo"] == 1, "compra desconta e vai pra geladeira")
	Jogo.estoque_estacao["queijo"] = 15
	Jogo.tirar_caixa_da_reserva("queijo")
	Jogo.repor_estacao("queijo")
	checar(Jogo.estoque_estacao["queijo"] == 20, "repor respeita a capacidade da estação")
	Jogo.dinheiro = 5.0
	checar(not Jogo.comprar_caixa("carne"), "sem dinheiro não compra")
	Jogo.novo_jogo("mina")
	Jogo.receber(50.0, "vendas")
	Jogo.receber(5.0, "gorjetas")
	Jogo.contratar({"nome": "Tati", "trait": "cantor", "funcao": "cozinheiro", "salario": 30.0})
	var b := Jogo.calcular_balanco()
	checar(b["contas"] == 45.0 + 10.0 + 30.0, "contas = aluguel + luz + salários")
	checar(b["lucro"] == 55.0 - 85.0, "lucro = entradas - compras - contas")
	var dia := Jogo.dia
	Jogo.fechar_dia(b)
	checar(Jogo.dia == dia + 1 and is_equal_approx(Jogo.dinheiro, float(b["caixa_final"])), "fechar dia paga contas e avança")
	Jogo.preco_mult = 1.5
	var caro := Jogo.intervalo_clientes()
	Jogo.preco_mult = 1.0
	checar(caro > Jogo.intervalo_clientes(), "preço alto espaça os clientes")
	checar(Jogo.preco_receita("x_burger") == 13.0, "preço da receita vem do cardápio")
	checar(Dados.reais(1234.5) == "1.234,50" and Dados.reais(7) == "7,00" and Dados.reais(-3.25) == "-3,25", "dinheiro no formato brasileiro")


func _testes_save() -> void:
	print("Save")
	Jogo.novo_jogo("masculino")
	Jogo.dinheiro = 321.5
	Jogo.dia = 7
	Jogo.estoque_estacao["bacon"] = 3
	Jogo.funcionarios = [{"nome": "Bia", "trait": "dorme_em_pe", "funcao": "cozinheiro", "salario": 24.0}]
	Jogo.salvar()
	Jogo.dia = 1
	Jogo.dinheiro = 0.0
	Jogo.personagem = "mina"
	Jogo.estoque_estacao = {}
	Jogo.funcionarios = []
	checar(Jogo.carregar(), "carrega o save")
	checar(Jogo.dia == 7 and Jogo.dinheiro == 321.5 and Jogo.personagem == "masculino", "dia, dinheiro e personagem voltam")
	checar(Jogo.estoque_estacao["bacon"] == 3 and typeof(Jogo.estoque_estacao["bacon"]) == TYPE_INT, "estoque volta como inteiro")
	checar(Jogo.funcionarios.size() == 1 and Jogo.funcionarios[0]["nome"] == "Bia", "equipe volta")


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, false, false).timeout


func _nova_loja() -> Loja:
	Jogo.novo_jogo("mina")
	Jogo.encomendas = []  # sem a estação de brinde da cozinha inicial (testada em _teste_cozinhas)
	var loja := Loja.new()
	add_child(loja)
	return loja


func _teste_atendimento_completo() -> void:
	print("Atendimento completo (simulado)")
	Engine.time_scale = 8.0
	var loja := _nova_loja()
	checar(Jogo.fase == "fechada", "dia começa com a loja fechada")
	checar(loja.porta.acao(loja.jogador) == Dados.t("acao_abrir_loja"), "porta oferece abrir")
	loja.porta.interagir(loja.jogador)
	checar(Jogo.fase == "aberta", "porta abre o dia")
	await _esperar(40.0)
	checar(loja.clientes.size() > 0, "clientes chegam")
	var c: Cliente = loja.cliente_aguardando_anotacao()
	checar(c != null, "cliente chega no balcão")
	if c == null:
		loja.queue_free()
		return
	checar(c.acao(loja.jogador) == Dados.t("acao_anotar"), "cliente oferece anotar")
	c.interagir(loja.jogador)
	checar(loja.tickets.size() == 1 and c.estado == "esperando", "pedido vira ticket")
	# monta o lanche certo: carne frita dos dois lados na chapa, resto na bancada
	var ch := loja.chapa
	var bancada := loja.bancada
	for ing in c.pedido.esperado(Dados.ramo("lanchonete")):
		if ing == "carne":
			ch.colocar_carne()
			var carne: Dictionary = ch.carnes[-1]
			carne["lados"] = [ch.tempo_lado() + 1.0, ch.tempo_lado() + 1.0]
			bancada.adicionar_carne(str(ch.tirar(carne)["ponto"]))
		else:
			bancada.adicionar(ing)
	if c.pedido.fritas:
		bancada.por_fritas("ponto")
	loja.jogador.segurar(bancada.embrulhar())
	checar(loja.jogador.segura("lanche"), "embrulhou o lanche na mão")
	var antes := Jogo.dinheiro
	c.interagir(loja.jogador)
	checar(c.estado == "saindo" and float(c.avaliacao["nota"]) == 5.0, "entregou e o cliente adorou")
	checar(loja.dinheiros.size() == 1, "cliente deixou o dinheiro no balcão")
	var nota_balcao: DinheiroBalcao = loja.dinheiros[0]
	checar(nota_balcao.global_position.y > 0.8 and nota_balcao.global_position.distance_to(c.global_position) < 2.5,
		"o dinheiro fica no tampo do balcão, na frente do cliente")
	checar(is_equal_approx(Jogo.dinheiro, antes), "dinheiro no balcão ainda não é do caixa")
	checar(loja.caixa.acao(loja.jogador) == "", "caixa sem dinheiro na mão não faz nada")
	var segunda := loja.deixar_dinheiro(c.global_position, 5.0, 1.0)
	checar(segunda.global_position.distance_to(nota_balcao.global_position) > 0.25, "outro dinheiro não cai em cima")
	nota_balcao.interagir(loja.jogador)
	checar(loja.jogador.segura("dinheiro") and loja.dinheiros.size() == 1, "pegou o dinheiro do balcão")
	segunda.interagir(loja.jogador)
	var na_mao := float(loja.jogador.segurando["valor"]) + float(loja.jogador.segurando["gorjeta"])
	checar(is_equal_approx(na_mao, c.valor_a_pagar() + 6.0), "junta os dinheiros na mão")
	loja.jogador.soltar_item()
	checar(loja.jogador.segura("dinheiro"), "não larga o dinheiro no chão")
	checar(loja.caixa.acao(loja.jogador).begins_with("Guardar"), "caixa oferece guardar")
	loja.caixa.interagir(loja.jogador)
	checar(is_equal_approx(Jogo.dinheiro, antes + na_mao) and loja.jogador.mao_vazia(), "dinheiro entrou no caixa")
	checar(int(Jogo.registro["atendidos"]) == 1, "atendimento registrado")
	# sujeira e vassoura
	loja.criar_sujeira()
	var s: Sujeira = loja.sujeiras[-1]
	checar(s.acao(loja.jogador).begins_with("!"), "sem vassoura não varre")
	loja.suporte_vassoura.interagir(loja.jogador)
	checar(loja.jogador.segura("vassoura"), "pegou a vassoura")
	var n := loja.sujeiras.size()
	for i in Sujeira.VASSOURADAS:
		s.interagir(loja.jogador)
	checar(loja.sujeiras.size() == n - 1, "três vassouradas limpam")
	loja.jogador.soltar_item()
	checar(loja.suporte_vassoura.tem_vassoura, "soltar devolve a vassoura")
	# repor estoque
	Jogo.estoque_estacao["carne"] = 2
	var g := Geladeira.new()
	checar(Jogo.ingrediente_para_repor() == "carne", "geladeira escolhe o que mais falta")
	g.free()
	# na fila (atrás de outros) o tempo pesa só um quarto
	var cf := Cliente.new()
	cf.loja = loja
	cf.estado = "fila"
	cf.paciencia = 10.0
	cf.queda = 10.0
	cf._corpo = Node3D.new()
	cf._atualizar_paciencia(4.0)
	var na_fila := 10.0 - cf.paciencia
	cf.estado = "esperando"
	cf._atualizar_paciencia(4.0)
	var esperando := 10.0 - na_fila - cf.paciencia
	checar(na_fila < esperando * 0.5, "tempo na fila pesa menos que esperando o lanche (%.1f vs %.1f)" % [na_fila, esperando])
	cf._corpo.free()
	cf.free()
	# paciência: passou do tempo, não vai embora; a nota de espera cai até zero
	var vivos := loja.clientes.filter(func(x): return x.estado != "saindo" and x.estado != "entrando")
	checar(not vivos.is_empty(), "tem cliente esperando pra testar a paciência")
	if not vivos.is_empty():
		var cp: Cliente = vivos[0]
		cp.paciencia = 0.2
		await _esperar(cp.queda * 0.5)
		var meio := cp.nota_espera()
		checar(meio > 0.2 and meio < 0.8 and is_instance_valid(cp) and cp.estado != "saindo",
			"passou da paciência: fica e perde ponto aos poucos (%.2f)" % meio)
		await _esperar(cp.queda * 0.6)
		checar(is_instance_valid(cp) and cp.estado != "saindo" and cp.nota_espera() == 0.0,
			"nota de espera chega a zero e o cliente continua lá")
	# fim do dia
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos")) - 0.1
	await _esperar(1.0)
	checar(Jogo.fase == "fechando", "hora de fechar")
	for cs in loja.clientes.duplicate():  # ninguém desiste sozinho: manda embora pra fechar
		if cs.estado != "saindo":
			loja.cliente_desistiu(cs)
	await _esperar(60.0)
	checar(Jogo.fase == "balanco", "dia termina e mostra balanço depois que todos saem")
	var tela := loja._tela_aberta as TelaBalanco
	checar(tela != null, "tela de balanço aberta")
	if tela != null:
		var dia := Jogo.dia
		tela._on_proximo()
		checar(Jogo.dia == dia + 1 and Jogo.fase == "fechada", "próximo dia começa fechado")
	loja.queue_free()
	await _esperar(0.1)


## Só vem cliente desse tipo (devolve os pesos antigos pra restaurar). O apressado perde pontos
## com o cozinheiro lento: aqui o assunto é o preparo, não a paciência.
func _so_clientes(tipo: String) -> Dictionary:
	var antes := {}
	for k in Dados.clientes["tipos"]:
		antes[k] = Dados.clientes["tipos"][k]["peso"]
		Dados.clientes["tipos"][k]["peso"] = 1 if k == tipo else 0
	return antes


func _restaurar_clientes(antes: Dictionary) -> void:
	for k in antes:
		Dados.clientes["tipos"][k]["peso"] = antes[k]


func _teste_funcionario() -> void:
	print("Funcionário (simulado)")
	var pesos := _so_clientes("normal")
	var loja := _nova_loja()
	Jogo.contratar({"nome": "Tati", "trait": "lento_caprichoso", "funcao": "cozinheiro", "salario": 30.0})
	checar(loja.funcionarios_nos.size() == 1, "contratar coloca o funcionário na loja")
	var f: Funcionario = loja.funcionarios_nos[0]
	loja.abrir_loja()
	# espera ele anotar e pôr a carne na chapa
	var t := 0.0
	var viu_carne := false
	var viu_virar := false
	while t < 90.0 and loja.lanches_prontos.is_empty():
		for c in loja.chapa.carnes:
			if c.get("dono") == f:
				viu_carne = true
				if int(c["baixo"]) == 1:
					viu_virar = true
		await _esperar(0.25)
		t += 0.25
	checar(viu_carne, "cozinheiro põe a carne na chapa")
	checar(viu_virar, "cozinheiro vira a carne")
	checar(loja.lanches_prontos.size() >= 1, "lanche pronto na janela de entrega (%.0f s)%s" % [t,
		"" if not loja.lanches_prontos.is_empty() else " " + f.diagnostico()])
	checar(int(Jogo.registro["atendidos"]) == 0, "cliente não recebe sozinho: espera o jogador entregar")
	if not loja.lanches_prontos.is_empty():
		var lp: LanchePronto = loja.lanches_prontos[0]
		var j := loja.jogador
		checar(lp.global_position.y > 0.9, "lanche fica no balcãozinho da janela")
		lp.interagir(j)
		checar(j.segura("lanche") and str(j.segurando["pontos_carne"][0]) == "ponto", "pega o lanche com a carne no ponto")
		var dono: Cliente = null
		for c in loja.clientes:
			if c.numero == int(j.segurando["numero"]):
				dono = c
		checar(dono != null and dono.estado == "esperando", "o cliente do número está esperando")
		if dono != null:
			dono.interagir(j)
			checar(int(Jogo.registro["atendidos"]) >= 1 and loja.dinheiros.size() >= 1, "entregou: o cliente deixa o dinheiro no balcão")
			await _esperar(6.0)
			checar(float(Jogo.registro["vendas"]) > 0.0, "e o funcionário leva o dinheiro pro caixa")
	_restaurar_clientes(pesos)
	loja.queue_free()
	Engine.time_scale = 1.0


## O caminho cruza alguma célula bloqueada? (amostra a cada 10 cm)
func _caminho_atravessa_bloqueio(loja: Loja, de: Vector3, rota: Array[Vector3]) -> bool:
	var a := de
	for b in rota:
		var n := maxi(1, int(a.distance_to(b) / 0.1))
		for k in range(1, n + 1):
			if not loja.nav.livre(a.lerp(b, float(k) / n)):
				return true
		a = b
	return false


func _comprimento(de: Vector3, rota: Array[Vector3]) -> float:
	var total := 0.0
	var a := de
	for b in rota:
		total += a.distance_to(b)
		a = b
	return total


## O cozinheiro faz X-Frango (frigideira no fogão, com fritas) e X-Peixe (peixe na fritadeira).
func _teste_funcionario_fogao_peixe() -> void:
	print("Funcionário: frango no fogão e peixe na fritadeira")
	var pesos := _so_clientes("normal")
	var loja := _nova_loja()
	Jogo.liberados.append_array(["frango", "linguica", "peixe", "maionese", "mostarda", "cebola"])
	Jogo.equipamentos.append("cubas_m")
	for ing in ["frango", "peixe", "pao", "queijo", "alface", "maionese", "batata", "carne"]:
		Jogo.estoque_estacao[ing] = 10
	Jogo.contratar({"nome": "Tati", "trait": "lento_caprichoso", "funcao": "cozinheiro", "salario": 30.0})
	var f: Funcionario = loja.funcionarios_nos[0]
	var pedido_frango := Pedido.new()
	pedido_frango.receita = "x_frango"
	checar(f.sabe_fazer(pedido_frango), "com fogão, o cozinheiro faz X-Frango")
	loja.abrir_loja()
	Engine.time_scale = 4.0
	for receita in ["x_frango", "x_peixe"]:
		var t := 0.0
		var ajustado := false
		var viu_fogo := false
		var viu_virar := false
		var prontos := loja.lanches_prontos.size()
		while t < 150.0 and loja.lanches_prontos.size() == prontos:
			if not ajustado and not loja.fila_pedido.is_empty():
				var c: Cliente = loja.fila_pedido[0]
				if c.pedido.responsavel == "":
					c.pedido.receita = receita
					c.pedido.sem.clear()
					c.pedido.fritas = receita == "x_frango"
					ajustado = true
			for c in loja.fogao.carnes:
				if c.get("dono") == f:
					viu_fogo = true
					viu_virar = viu_virar or int(c["baixo"]) == 1
			for cesto in loja.fritadeira.cestos:
				if cesto["dono"] == f and cesto["item"] == "peixe":
					viu_fogo = true
			await _esperar(0.25)
			t += 0.25
		var lanche: Dictionary = loja.lanches_prontos[-1].lanche if loja.lanches_prontos.size() > prontos else {}
		var ing := "frango" if receita == "x_frango" else "peixe"
		checar(viu_fogo and (receita != "x_frango" or viu_virar),
			"cozinheiro cozinha o %s (%s)" % [ing, "fogão, e vira" if ing == "frango" else "fritadeira"])
		checar(not lanche.is_empty() and lanche["ingredientes"].has(ing) and lanche["pontos_carne"] == ["ponto"]
			and (receita != "x_frango" or str(lanche["fritas"]) == "ponto"),
			"%s pronto na janela, no ponto%s %s" % [receita, " e com fritas" if ing == "frango" else "",
			"" if not lanche.is_empty() else f.diagnostico()])
		for lp in loja.lanches_prontos.duplicate():
			lp.queue_free()
		loja.lanches_prontos.clear()
	Engine.time_scale = 1.0
	_restaurar_clientes(pesos)
	loja.queue_free()
	await get_tree().process_frame


func _teste_funcionario_sobras() -> void:
	print("Funcionário: cliente desiste no meio do preparo")
	Engine.time_scale = 4.0
	var pesos := _so_clientes("normal")
	var loja := _nova_loja()
	Jogo.contratar({"nome": "Tati", "trait": "lento_caprichoso", "funcao": "cozinheiro", "salario": 30.0})
	var f: Funcionario = loja.funcionarios_nos[0]
	loja.abrir_loja()
	var t := 0.0
	while t < 60.0 and f._carnes.is_empty():
		await _esperar(0.25)
		t += 0.25
	checar(not f._carnes.is_empty(), "cozinheiro pôs a carne na chapa")
	if f._carnes.is_empty():
		_restaurar_clientes(pesos)
		loja.queue_free()
		return
	var sobra: Dictionary = f._carnes[0]
	loja.cliente_desistiu(f.cliente)
	await _esperar(0.3)
	checar(loja.chapa.carnes.has(sobra) and sobra.get("dono") == f and f._sobras.has(sobra),
		"cliente desistiu: a carne continua do cozinheiro (sobra)")
	# o próximo pedido aproveita a sobra em vez de pôr outra carne
	t = 0.0
	var aproveitou := false
	var max_carnes := 0
	while t < 120.0 and loja.lanches_prontos.is_empty():
		aproveitou = aproveitou or f._carnes.has(sobra)
		max_carnes = maxi(max_carnes, loja.chapa.carnes.size())
		await _esperar(0.25)
		t += 0.25
	checar(aproveitou, "o próximo pedido aproveita a carne que sobrou")
	checar(max_carnes <= 2, "chapa não lota de carne largada (%d)" % max_carnes)
	checar(not loja.lanches_prontos.is_empty(), "e o lanche sai (%.0f s)%s" % [t,
		"" if not loja.lanches_prontos.is_empty() else " " + f.diagnostico()])
	_restaurar_clientes(pesos)
	loja.queue_free()
	Engine.time_scale = 1.0
	await _esperar(0.1)


func _teste_layout_e_caminhos() -> void:
	print("Layout e caminhos (fase 1 da construção)")
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	var inicial := Dados.layout_inicial("lanchonete")
	checar(loja.pecas.size() == inicial["pecas"].size(), "loja monta todas as peças do layout inicial")
	checar(loja.balcao != null and loja.chapa != null and loja.caixa != null and loja.porta != null,
		"papéis encontrados (balcão, chapa, caixa, porta)")
	checar(loja.ponto_pedido.distance_to(Vector3(-3.1, 0, 1.1)) < 0.01, "ponto do pedido sai do primeiro módulo de balcão")
	checar(loja.caixa_frente.distance_to(Vector3(1.3, 0, 1.1)) < 0.01, "frente do caixa sai da peça do caixa")
	var rota := loja.caminho(loja.nascer, loja.ponto_pedido)
	checar(not rota.is_empty() and rota[-1].distance_to(loja.ponto_pedido) < 0.01, "existe caminho da calçada até o balcão")
	checar(not _caminho_atravessa_bloqueio(loja, loja.nascer, rota), "o caminho não atravessa parede nem móvel")
	checar(rota.size() <= 6, "caminho é puxado em linha reta (%d pontos)" % rota.size())
	var ok_espera := true
	for i in 6:
		if not loja.nav.livre(loja.ponto_espera(i)):
			ok_espera = false
	checar(ok_espera, "lugares de espera ficam em células livres")
	# uma mesa no meio do caminho: o cliente desvia
	var reto := _comprimento(loja.porta_entrada, loja.caminho(loja.porta_entrada, loja.ponto_pedido))
	var meio := loja.porta_entrada.lerp(loja.ponto_pedido, 0.5)
	loja.layout["pecas"].append({"id": "mesa", "pos": [meio.x, 0, meio.z]})
	loja.colocar_peca(loja.layout["pecas"][-1])
	loja.reconstruir_navegacao()
	var desvio := loja.caminho(loja.porta_entrada, loja.ponto_pedido)
	checar(not _caminho_atravessa_bloqueio(loja, loja.porta_entrada, desvio), "com mesa no meio, o caminho desvia")
	checar(_comprimento(loja.porta_entrada, desvio) > reto, "desvio é mais comprido que o caminho reto")
	# layout vai pro save e volta
	Jogo.layout = loja.layout
	Jogo.salvar()
	Jogo.layout = {}
	Jogo.carregar()
	checar(Jogo.layout.get("pecas", []).size() == inicial["pecas"].size() + 1, "layout modificado sobrevive ao save")
	loja.queue_free()
	await _esperar(0.1)
	var loja2 := Loja.new()  # sem novo_jogo: usa o layout que veio do save
	add_child(loja2)
	checar(loja2.pecas.size() == inicial["pecas"].size() + 1, "loja carregada do save monta a mesa nova")
	# sujeira só nasce em lugar livre, do lado do cliente
	var ok_sujeira := true
	for i in 20:
		loja2.criar_sujeira()
	for s in loja2.sujeiras:
		if (s.position - loja2.balcao.global_position).dot(loja2.frente_balcao) < 0.9:
			ok_sujeira = false
	checar(ok_sujeira and loja2.sujeiras.size() > 0, "sujeira nasce no lado do cliente")
	loja2.queue_free()
	Jogo.layout = {}
	await _esperar(0.1)


func _teste_clientes_nao_se_atravessam() -> void:
	print("Colisão entre clientes")
	var loja := _nova_loja()
	loja.abrir_loja()
	Engine.time_scale = 4.0
	var amostras := 0
	var grudados := 0
	var t := 0.0
	while t < 60.0:
		loja._proximo_cliente = minf(loja._proximo_cliente, 2.0)  # loja cheia
		# atende de vez em quando, pra ter gente indo e vindo entre filas
		var c := loja.cliente_aguardando_anotacao()
		if c != null:
			loja.anotar_pedido(c, "teste")
			c.receber_lanche({"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo("lanchonete")),
				"pontos_carne": ["ponto"]}, 1.0)
		for a in loja.clientes:
			for b in loja.clientes:
				if a.get_instance_id() < b.get_instance_id():
					var d: Vector3 = a.global_position - b.global_position
					d.y = 0.0
					amostras += 1
					if d.length() < 0.4:
						grudados += 1
		await _esperar(0.5)
		t += 0.5
	Engine.time_scale = 1.0
	var frac := float(grudados) / maxf(1.0, amostras)
	checar(amostras > 50, "loja ficou cheia de clientes (%d pares medidos)" % amostras)
	checar(frac < 0.003, "clientes quase nunca ficam um dentro do outro (%.1f%%)" % (frac * 100.0))
	checar(loja.clientes.size() < 30, "ninguém ficou travado acumulando")
	loja.queue_free()
	await _esperar(0.1)


func _peca_em(loja: Loja, id: String, x: float) -> ObjetoLoja:
	for o in loja.pecas:
		if o.id_peca == id and absf(o.position.x - x) < 0.01:
			return o
	return null


func _teste_mover_moveis() -> void:
	print("Mover móveis (posicionamento livre)")
	var loja := _nova_loja()
	await _esperar(0.1)
	var j := loja.jogador
	var c := loja.construcao
	var mesa := _peca_em(loja, "mesa", 3.9)
	# mirar na mesa acha o "Mover"
	j.global_position = Vector3(3.9, 0.05, 1.6)
	j.rotation.y = PI  # olhando pra +Z
	j.olhar(Vector2(0, 160), 0.0025)  # olha um pouco pra baixo
	await _esperar(0.15)
	checar(j.alvo_mover != null and j.acao_mover.begins_with(Dados.t("peca_mesa").substr(0, 0)) and j.acao_mover != "",
		"mirando na mesa aparece a ação de mover (%s)" % j.acao_mover)
	checar(c.acao_levantar(_peca_em(loja, "geladeira", -5.35)) != "", "geladeira é móvel")
	checar(c.acao_levantar(loja.porta) == "", "porta não é móvel")
	# levantar
	checar(c.levantar(mesa, j), "levanta a mesa")
	checar(j.segura("movel") and not mesa.visible and mesa.collision_layer == 0, "mesa some do lugar e vai pra mão")
	# gira 360° acompanhando o jogador
	j.global_position = Vector3(-2.0, 0.05, 3.5)
	j.rotation.y = PI + 0.6
	c.atualizar(j, 0.0, true)
	var giro := c.transform_alvo.basis.get_euler().y
	checar(Construcao._diferenca_mod(giro, PI + 0.6, TAU) < 0.01, "móvel acompanha o giro do jogador (livre)")
	j.rotation.y = PI + 0.12
	c.atualizar(j, 0.0, true)
	giro = c.transform_alvo.basis.get_euler().y
	checar(Construcao._diferenca_mod(giro, PI, TAU) < 0.01, "perto do eixo, encaixa reto")
	var frente := -j.global_transform.basis.z
	checar((c.transform_alvo.origin - j.global_position).dot(frente) > 0.9, "fantasma fica na frente do jogador")
	# motivos de não poder
	var outra := _peca_em(loja, "mesa", 3.9)
	for o in loja.pecas:
		if o.id_peca == "mesa" and o != mesa:
			outra = o
	j.global_position = outra.global_position + Vector3(0.3, 0.05, -2.0)  # perto (de longe não monta)
	checar(c.validar(Transform3D(Basis(), outra.global_position + Vector3(0.3, 0, 0))) == "motivo_ocupado",
		"em cima de outra mesa: não cabe")
	j.global_position = Vector3(0, 0.05, 4.3)
	checar(c.validar(Transform3D(Basis(), Vector3(0, 0, 6.3))) == "motivo_porta", "na frente da porta: não pode")
	checar(c.validar(Transform3D(Basis(), Vector3(-5.8, 0, 3))) == "motivo_fora", "atravessando a parede: fora da loja")
	checar(c.validar(Transform3D(Basis(), j.global_position)) == "motivo_pessoa", "em cima do jogador: tem alguém")
	checar(c.validar(Transform3D(Basis(), Vector3(-2.0, 0, 5.0))) == "", "lugar livre: pode")
	checar(c.validar(Transform3D(Basis(), Vector3(-4.0, 0, -3.0))) == "motivo_fora", "longe do jogador: não monta")
	# colocar
	c.transform_alvo = Transform3D(Basis(Vector3.UP, 0.4), Vector3(-2.0, 0, 5.0))
	checar(c.colocar(j), "coloca a mesa")
	checar(j.mao_vazia() and mesa.visible and mesa.global_position.distance_to(Vector3(-2, 0, 5)) < 0.01, "mesa aparece no lugar novo")
	checar(not loja.nav.livre(Vector3(-2, 0, 5)), "clientes desviam da mesa no lugar novo")
	var entrada: Dictionary = mesa.get_meta("dados")
	checar(absf(float(entrada.get("giro", 0)) - rad_to_deg(0.4)) < 0.2 and Jogo.layout == loja.layout,
		"posição e giro vão pro save")
	# alinhar com outra igual
	c.levantar(mesa, j)
	j.global_position = outra.global_position + Vector3(-1.1 - j.camera.global_position.y / tan(0.4), 0.05, 0.25)
	j.rotation.y = -PI / 2.0 + 0.1  # olhando pra +X, quase reto (a mira, 0,4 rad pra baixo, toca o chão ~3 m à frente)
	c.atualizar(j, 0.0, true)
	var lado := outra.global_position + Vector3(-1.1, 0, 0)
	checar(c.transform_alvo.origin.distance_to(lado) < 0.01, "encaixa do lado da outra mesa (%s)" % c.transform_alvo.origin)
	# cancelar devolve
	j.soltar_item()
	checar(j.mao_vazia() and mesa.visible and mesa.global_position.distance_to(Vector3(-2, 0, 5)) < 0.01, "soltar cancela e a mesa volta")
	# fechar a passagem: chapa virada pra parede
	var chapa := loja.chapa
	c.levantar(chapa, j)
	j.global_position = Vector3(-3.95, 0.05, -2.6)
	checar(c.validar(Transform3D(Basis(Vector3.UP, PI), Vector3(-3.95, 0, -4.6))) == "motivo_caminho",
		"chapa de frente pra parede: fecha a passagem")
	j.soltar_item()
	# balcão leva a caixa registradora junto
	var modulo := _peca_em(loja, "balcao", 1.1)
	j.global_position = Vector3(0, 0.05, -3.0)
	checar(c.levantar(modulo, j) and c.apoiados.has(loja.caixa), "levantar o balcão leva o que está em cima")
	c.transform_alvo = Transform3D(Basis(), Vector3(1.1, 0, -0.5))
	checar(c.colocar(j), "coloca o balcão mais pra trás")
	checar(loja.caixa.global_position.distance_to(Vector3(1.3, 0.84, -0.5)) < 0.01, "a caixa registradora foi junto")
	checar(loja.caixa_frente.distance_to(Vector3(1.3, 0, 0.6)) < 0.01, "a fila do caixa acompanha")
	# ocupado: cliente usando a mesa
	loja._novo_cliente()
	var cli: Cliente = loja.clientes[-1]
	cli.global_position = mesa.global_position + Vector3(0.9, 0, 0)
	checar(c.acao_levantar(mesa).begins_with("!") and not c.levantar(mesa, j), "mesa com cliente do lado não sai")
	loja.queue_free()
	Jogo.layout = {}
	await _esperar(0.1)


func _teste_fritadeira() -> void:
	print("Fritadeira: batata no cesto, ponto, queimar, fritas no pedido")
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	var fr := loja.fritadeira
	var j := loja.jogador
	checar(fr != null, "cozinha tem fritadeira")
	var t := fr.tempo_fritar()
	var m := fr.margem()
	checar(Fritadeira.ponto_de(t - 0.1, t, m) == "cru" and Fritadeira.ponto_de(t, t, m) == "ponto"
		and Fritadeira.ponto_de(t + m + 0.1, t, m) == "queimado", "ponto da batata: cru, ponto, queimado")
	Jogo.estoque_estacao["batata"] = 3
	fr.interagir(j)
	checar(not fr.fritando_algo() and int(Jogo.estoque_estacao["batata"]) == 3, "mão vazia: a batata vem inteira, não vai direto pro cesto")
	# corta na bancada: vira palitos do lado da tábua
	var b := loja.bancada
	b.descartar()
	checar(b.escolher("batata") and b.na_tabua == "batata" and int(Jogo.estoque_estacao["batata"]) == 2,
		"batata inteira vai pra tábua")
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.2)
	checar(b.palitos and b.montagem.is_empty() and b.na_tabua == "", "faquinha: batata vira palitos (não entra no lanche)")
	checar(not b.escolher("batata"), "uma porção de palitos por vez na bancada")
	b.interagir(j)
	checar(j.segura("batata_palito") and not b.palitos, "mão vazia pega os palitos")
	j.soltar_item()
	checar(j.segura("batata_palito"), "palitos não somem no ar")
	fr.interagir(j)
	checar(fr.fritando_algo() and j.mao_vazia() and int(Jogo.estoque_estacao["batata"]) == 2, "palitos no cesto, sem gastar estoque de novo")
	checar(not fr.por_batata(), "um cesto por vez")
	fr.interagir(j)
	checar(j.mao_vazia() and fr.fritando_algo(), "crua não sai do óleo")
	fr.cestos[0]["segundos"] = t + 0.5
	fr.interagir(j)
	checar(j.segura("fritas") and str(j.segurando["ponto"]) == "ponto" and not fr.fritando_algo(), "no ponto: porção de fritas na mão")
	# na bancada, vai junto do lanche
	b.descartar()
	b.adicionar_carne("ponto")
	b.interagir(j)
	checar(j.mao_vazia() and b.fritas == "ponto", "fritas ficam na bancada, do lado do lanche")
	var lanche := b.embrulhar()
	checar(str(lanche["fritas"]) == "ponto" and b.fritas == "", "embrulha o lanche com as fritas")
	# queimar
	fr.por_batata()
	fr.cestos[0]["segundos"] = t + m - 0.05
	await _esperar(0.2)
	checar(fr.ponto() == "queimado" and fr.cestos[0]["fumaca"] != null, "passou da margem: queimou e solta fumaça")
	fr.interagir(j)
	b.interagir(j)
	checar(j.segura("fritas") and b.fritas == "", "fritas queimadas a bancada não aceita")
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "fritas queimadas vão pro lixo")
	# pedido com fritas: nota e preço
	var r := Dados.ramo(Jogo.ramo)
	var p := Pedido.new()
	p.receita = "burger"
	p.fritas = true
	var com := {"ingredientes": ["pao", "carne"], "pontos_carne": ["ponto"], "fritas": "ponto"}
	var sem := {"ingredientes": ["pao", "carne"], "pontos_carne": ["ponto"], "fritas": ""}
	checar(is_equal_approx(float(p.avaliar(com, r)["nota"]), 5.0), "pediu fritas e vieram: nota 5")
	checar(float(p.avaliar(sem, r)["nota"]) < 4.0, "pediu fritas e não vieram: perde nota")
	checar(is_equal_approx(p.preco(com, r), Jogo.preco_receita("burger") + 7.0), "fritas somam R$ 7 no preço")
	checar(is_equal_approx(p.preco(sem, r), Jogo.preco_receita("burger")), "sem fritas, só o lanche")
	checar(p.resumo().ends_with(Dados.t("pedido_com_fritas")), "ticket mostra + fritas")
	loja.queue_free()
	await get_tree().process_frame


func _teste_cafe_e_milkshake() -> void:
	print("Máquina de café e liquidificador (milkshake)")
	var loja := _nova_loja()
	var ramo := Dados.ramo(Jogo.ramo)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cafe := loja.colocar_peca({"id": "maquina_cafe", "pos": [-1.5, 0, -4.4]}) as MaquinaBebida
	var liq := loja.colocar_peca({"id": "liquidificador", "pos": [-0.6, 0, -4.4]}) as MaquinaBebida
	checar(cafe != null and liq != null and cafe.bicos.size() == 1 and liq.bicos.size() == 1, "as duas estações no catálogo, uma saída cada")
	checar(loja.sabores_disponiveis() == ["cafe", "milkshake"], "a loja serve café e milkshake (e nada de refri sem a máquina)")
	checar(loja.maquina_do_sabor("milkshake") == liq and loja.maquina_do_sabor("cola") == null, "cada sabor acha a sua estação")
	var vistos := {}
	for i in 120:
		var pg := Pedido.gerar(ramo, rng, Dados.clientes, true, [], loja.sabores_disponiveis())
		if pg.bebida != "":
			vistos[pg.bebida] = true
	checar(vistos.size() == 2 and vistos.has("cafe") and vistos.has("milkshake"), "clientes pedem café e milkshake")
	checar(cafe.servir(0) and liq.servir(0), "xícara na máquina de café, copo no liquidificador")
	await _esperar(maxf(cafe.tempo_encher, liq.tempo_encher) + 0.3)
	checar(cafe.cheio(0) and liq.cheio(0), "café passado e milkshake batido")
	checar(cafe.tirar(0) == {"tipo": "bebida", "sabor": "cafe"} and liq.tirar(0) == {"tipo": "bebida", "sabor": "milkshake"}, "pegou os dois")
	var p := Pedido.new()
	p.receita = ramo["cardapio"].keys()[0]
	p.bebida = "milkshake"
	var lanche := {"tipo": "lanche", "ingredientes": p.esperado(ramo), "bebida": "milkshake"}
	var p2 := Pedido.new()
	p2.receita = p.receita
	p2.bebida = "cafe"
	var lanche2 := lanche.duplicate()
	lanche2["bebida"] = "cafe"
	checar(p.preco(lanche, ramo) > p2.preco(lanche2, ramo), "milkshake custa mais que o café")
	loja.queue_free()


func _teste_bebidas_e_combo() -> void:
	print("Máquina de refrigerante, bebida no pedido e combo")
	var loja := _nova_loja()
	var j := loja.jogador
	var ramo := Dados.ramo(Jogo.ramo)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var sem_maquina := false
	for i in 40:
		if Pedido.gerar(ramo, rng, Dados.clientes, true, [], []).bebida != "":
			sem_maquina = true
	checar(not sem_maquina, "sem máquina, ninguém pede bebida")
	var maq := loja.colocar_peca({"id": "maquina_refrigerante", "pos": [-1.5, 0, -4.4]}) as MaquinaBebida
	checar(maq != null and loja.maquina_bebida == maq and maq.bicos.size() == 4, "máquina no catálogo, com 4 bicos")
	checar(float(maq.bicos[0]["pos"].x) < float(maq.bicos[3]["pos"].x), "bicos lidos do modelo, da esquerda pra direita")
	var pediu := 0
	var combos := 0
	for i in 200:
		var pg := Pedido.gerar(ramo, rng, Dados.clientes, true, [], loja.sabores_disponiveis())
		if pg.bebida != "":
			pediu += 1
			if pediu == 1:
				checar(MaquinaBebida.SABORES.has(pg.bebida), "sabor sorteado existe")
		if pg.combo():
			combos += 1
			if combos == 1:
				checar(pg.resumo().begins_with(Dados.t("pedido_combo")), "ticket do combo começa com Combo")
	checar(pediu > 50 and pediu < 150 and combos > 5, "com a máquina, uns metade pedem bebida e alguns viram combo (%d/%d)" % [pediu, combos])
	# servir: põe o copo, enche, pega
	var i := maq.bico_do_sabor("guarana")
	checar(maq.servir(i) and not maq.cheio(i), "copo no bico do guaraná, enchendo")
	checar(not maq.servir(i), "o bico ocupado não aceita outro copo")
	await _esperar(MaquinaBebida.TEMPO_ENCHER + 0.3)
	checar(maq.cheio(i), "encheu sozinho")
	var copo := maq.tirar(i)
	checar(copo == {"tipo": "bebida", "sabor": "guarana"} and maq.bicos[i]["no"] == null, "pegou o guaraná, bico livre")
	j.segurar(copo)
	var b := loja.bancada
	b.descartar()
	b.interagir(j)
	checar(j.mao_vazia() and b.bebida == "guarana", "guaraná vai pra bandeja da bancada")
	# combo completo: preço com desconto
	var p := Pedido.new()
	p.receita = "x_burguer" if ramo["cardapio"].has("x_burguer") else ramo["cardapio"].keys()[0]
	p.fritas = true
	p.bebida = "guarana"
	b.montagem = p.esperado(ramo).duplicate()
	b.pontos_carne = []
	for ing in b.montagem:
		if Proteina.eh(ing):
			b.pontos_carne.append("ponto")
	b.por_fritas("ponto")
	var lanche := b.embrulhar()
	checar(str(lanche.get("bebida", "")) == "guarana" and b.bebida == "", "a bebida vai junto no lanche embrulhado")
	var av := p.avaliar(lanche, ramo)
	checar(is_equal_approx(float(av["nota"]), 5.0) and bool(av["combo"]), "combo certinho: nota 5 e combo completo")
	var cheio := Jogo.preco_receita(p.receita) + float(ramo["acompanhamentos"]["fritas"]["preco"]) + float(ramo["acompanhamentos"]["bebida"]["preco"])
	checar(p.preco(lanche, ramo) < cheio and p.preco(lanche, ramo) >= cheio * 0.85, "combo sai com desconto")
	var errado := lanche.duplicate()
	errado["bebida"] = "limao"
	var av2 := p.avaliar(errado, ramo)
	checar(int(av2["erros"]) == 1 and not bool(av2["combo"]) and float(av2["nota"]) < 5.0, "bebida trocada: erro e perde o combo")
	errado["bebida"] = ""
	checar(float(p.avaliar(errado, ramo)["nota"]) <= 3.5, "sem a bebida pedida: nota cai como faltar as fritas")
	# lanche pronto do cozinheiro: o jogador põe a bebida junto
	var pronto := LanchePronto.new()
	loja.add_child(pronto)
	pronto.preparar(loja, {"tipo": "lanche", "ingredientes": ["pao"], "numero": 7})
	j.segurar({"tipo": "bebida", "sabor": "cola"})
	checar(pronto.acao(j).contains("#7"), "mirando o lanche pronto com a bebida: põe no pedido")
	pronto.interagir(j)
	checar(j.mao_vazia() and str(pronto.lanche.get("bebida", "")) == "cola", "cola entra no lanche pronto da janela")
	pronto.queue_free()
	# lixeira aceita copo
	j.segurar({"tipo": "bebida", "sabor": "limao"})
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "copo errado vai pro lixo")


func _teste_extras_e_decoracao() -> void:
	print("Extras (salgados, doces, sorvete) e decoração viva (TV, jukebox, aquário)")
	var loja := _nova_loja()
	var j := loja.jogador
	var ramo := Dados.ramo(Jogo.ramo)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var algum := false
	for i in 60:
		algum = algum or Pedido.gerar(ramo, rng, Dados.clientes, true, [], [], loja.extras_disponiveis()).extra != ""
	checar(not algum and loja.extras_disponiveis().is_empty(), "sem estação, ninguém pede salgado/doce")
	checar(Jogo.nivel_movel("estufa_salgados") > Jogo.nivel, "estufa trancada no nível 1")
	var est := loja.colocar_peca({"id": "estufa_salgados", "pos": [2.1, 0, -4.6]}) as VitrineExtras
	var doces := loja.colocar_peca({"id": "vitrine_doces", "pos": [1.5, 0, -4.4]}) as VitrineExtras
	var freezer := loja.colocar_peca({"id": "freezer_sorvete", "pos": [0.0, 0, 2.0]}) as VitrineExtras
	checar(est != null and est.itens == ["coxinha", "pastel", "hot_dog", "pao_de_queijo"],
		"estufa expõe coxinha, pastel, hot dog e o pão de queijo da cozinha brasileira")
	checar(doces != null and doces.itens.has("cupcake") and doces.itens.has("donut"), "vitrine de doces com cupcake e donut")
	checar(freezer != null and freezer.itens == ["sorvete", "acai"], "freezer com sorvete e açaí (cozinha brasileira)")
	var mi: Array = est.alvos["coxinha"].find_children("*", "MeshInstance3D", true, false)
	checar(not mi.is_empty(), "coxinha aparece com o modelo de verdade")
	var pediu := 0
	for i in 200:
		var pg := Pedido.gerar(ramo, rng, Dados.clientes, true, [], [], loja.extras_disponiveis())
		if pg.extra != "":
			pediu += 1
			if pediu == 1:
				checar(pg.fala.contains(Extras.com_artigo(pg.extra)), "o cliente fala o extra: " + pg.fala)
	checar(pediu > 30 and pediu < 100, "com as estações, uns 30%% pedem extra (%d/200)" % pediu)
	# jogador pega na estação e põe na bancada
	var item: ItemExtra = est.alvos["pastel"]
	checar(item.acao(j) == Dados.t("acao_pegar_extra", {"item": "pastel"}), "mirando o pastel: Pegar pastel")
	item.interagir(j)
	checar(j.segura("extra") and str(j.segurando.get("item", "")) == "pastel", "pegou o pastel")
	var b := loja.bancada
	b.descartar()
	b.interagir(j)
	checar(j.mao_vazia() and b.extra == "pastel" and b._extra_visual != null, "pastel vai pra bancada, junto do lanche")
	var p := Pedido.new()
	p.receita = ramo["cardapio"].keys()[0]
	p.extra = "pastel"
	b.montagem = p.esperado(ramo).duplicate()
	b.pontos_carne = []
	for ing in b.montagem:
		if Proteina.eh(ing):
			b.pontos_carne.append("ponto")
	var lanche := b.embrulhar()
	checar(str(lanche.get("extra", "")) == "pastel" and b.extra == "", "o pastel vai junto no lanche embrulhado")
	var av := p.avaliar(lanche, ramo)
	checar(is_equal_approx(float(av["nota"]), 5.0), "pedido com pastel certinho: nota 5")
	checar(is_equal_approx(p.preco(lanche, ramo), Jogo.preco_receita(p.receita) + Extras.preco("pastel")), "o pastel entra no preço")
	var errado := lanche.duplicate()
	errado["extra"] = "coxinha"
	checar(int(p.avaliar(errado, ramo)["erros"]) == 1, "extra trocado conta como erro")
	# lanche pronto do cozinheiro: o jogador põe o sorvete junto
	var pronto := LanchePronto.new()
	loja.add_child(pronto)
	pronto.preparar(loja, {"tipo": "lanche", "ingredientes": ["pao"], "numero": 9})
	freezer.interagir(j)
	checar(j.segura("extra") and str(j.segurando["item"]) == "sorvete", "pegou a casquinha no freezer")
	pronto.interagir(j)
	checar(j.mao_vazia() and str(pronto.lanche.get("extra", "")) == "sorvete", "sorvete entra no lanche pronto da janela")
	pronto.queue_free()
	j.segurar(est.tirar("hot_dog"))
	j.soltar_item()
	checar(j.segura("extra"), "não larga o hot dog no ar")
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "hot dog vai pro lixo")
	# decoração viva
	var tv := loja.colocar_peca({"id": "tv_parede", "pos": [0.0, 0, -2.0]}) as DecoracaoViva
	checar(tv != null and tv._mat_tela != null and tv._mat_tela.albedo_texture != null, "TV com o canal passando na tela")
	checar(tv.acao(j).contains(Dados.t("canal_futebol")), "TV começa no futebol")
	tv.interagir(j)
	checar(tv.canal == 1 and tv.acao(j).contains(Dados.t("canal_novela")), "trocou pra novela")
	await _esperar(0.5)
	checar(tv._mat_tela.uv1_offset.x > 0.0, "o canal anima (quadros andando)")
	var juke := loja.colocar_peca({"id": "jukebox", "pos": [2.0, 0, 1.0]}) as DecoracaoViva
	var aq := loja.colocar_peca({"id": "aquario", "pos": [-2.0, 0, 1.0]}) as DecoracaoViva
	var booth := loja.colocar_peca({"id": "booth", "pos": [0.0, 0, 3.0]})
	checar(juke != null and juke._leds.size() > 10, "jukebox com a faixa de LED (%d)" % (juke._leds.size() if juke else 0))
	checar(aq != null and aq._peixes.size() == 3, "aquário com 3 peixinhos")
	checar(booth != null and booth.visual.name != "Placeholder", "booth com o modelo da Marin")
	var antes: Vector3 = (aq._peixes[0][0] as Node3D).position
	var cor_antes: Color = (juke._leds[0][1] as StandardMaterial3D).albedo_color
	await _esperar(0.6)
	checar((aq._peixes[0][0] as Node3D).position.distance_to(antes) > 0.005, "o peixe nada")
	checar((juke._leds[0][1] as StandardMaterial3D).albedo_color != cor_antes, "o LED muda de cor")
	for id in ["booth", "tv_parede", "jukebox", "aquario", "estufa_salgados", "vitrine_doces", "freezer_sorvete"]:
		checar(Dados.t("peca_" + id) != "peca_" + id and Dados.progressao["moveis"].has(id), id + " no catálogo, com nome e nível")
	loja.queue_free()
	await get_tree().process_frame


func _teste_cozinhas() -> void:
	print("Cozinhas: escolher a inicial, liberar outra no computador, pedido de prato")
	# escolha no novo jogo
	Jogo.novo_jogo("mina", "italiana")
	checar(Jogo.cozinhas == ["italiana"] and Jogo.encomendas == ["forno_pizza"],
		"escolheu a italiana: o forno de pizza vem de brinde, na caixa")
	Jogo.novo_jogo("mina", "japonesa")
	checar(Jogo.cozinhas == ["brasileira"], "cozinha em breve não dá pra escolher: fica a padrão (brasileira)")
	Jogo.novo_jogo("mina")
	checar(Jogo.cozinhas == ["brasileira"] and Jogo.encomendas == ["balcao_panelas"], "sem escolher: brasileira, com o balcão de panelas")
	checar(Cozinhas.disponiveis() == ["brasileira", "italiana"], "brasileira e italiana disponíveis, as outras em breve")
	for id in Cozinhas.disponiveis():
		checar(Cozinhas.nome(id) != "cozinha_" + id and Cozinhas.descricao(id) != "cozinha_desc_" + id, "cozinha %s com nome e descrição" % id)
		for item in Cozinhas.itens_de(id):
			var est := Extras.estacao(item)
			checar(Extras.nome(item) != "extra_" + item and Extras.com_artigo(item) != "extra_com_" + item
				and not Dados.peca(est).is_empty() and Dados.t("peca_" + est) != "peca_" + est,
				"%s: nome, fala e estação (%s) no catálogo" % [item, est])
	# catálogo: só as estações da cozinha liberada
	var cozinha_grupo := TelaComputador.pecas_do_grupo("cozinha")
	checar(cozinha_grupo.has("balcao_panelas") and not cozinha_grupo.has("forno_pizza") and not cozinha_grupo.has("fogao_massas"),
		"catálogo mostra o balcão de panelas e esconde as estações italianas")
	checar(Jogo.movel_liberado("balcao_panelas") and not Jogo.movel_liberado("forno_pizza"), "forno de pizza não dá pra comprar antes de liberar")
	# save guarda as cozinhas; save antigo fica com a padrão
	var d := Jogo.para_dict()
	d["cozinhas"] = ["brasileira", "italiana"]
	Jogo.de_dict(d)
	checar(Jogo.cozinhas == ["brasileira", "italiana"], "save guarda as cozinhas liberadas")
	d.erase("cozinhas")
	Jogo.de_dict(d)
	checar(Jogo.cozinhas == ["brasileira"], "save antigo carrega com a brasileira")

	var loja := _nova_loja()
	var j := loja.jogador
	var ramo := Dados.ramo(Jogo.ramo)
	checar(loja.entregas.caixas.is_empty(), "loja de teste sem a caixa de brinde")
	var panelas := loja.colocar_peca({"id": "balcao_panelas", "pos": [2.1, 0, -4.6]}) as EstacaoPreparo
	checar(panelas != null and panelas.itens == Cozinhas.pratos_de("brasileira"), "balcão de panelas faz os 5 pratos brasileiros")
	checar(loja.estacao_do_extra("feijoada") == panelas, "a loja acha a estação do prato")
	# pedidos: uns 40% viram prato, com a fala do prato
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pratos := 0
	var falou := false
	var validos := true
	for i in 200:
		var pg := Pedido.gerar(ramo, rng, Dados.clientes, true, [], [], loja.extras_disponiveis())
		if pg.eh_prato():
			pratos += 1
			falou = falou or pg.fala.contains(Extras.com_artigo(pg.extra))
			validos = validos and pg.esperado(ramo).is_empty() and not pg.fritas and pg.sem.is_empty() \
				and Cozinhas.pratos_de("brasileira").has(pg.extra)
		else:
			validos = validos and ramo["cardapio"].has(pg.receita) and not Extras.eh_prato(pg.extra)
	checar(pratos > 55 and pratos < 105, "uns 40%% pedem um prato da cozinha (%d/200)" % pratos)
	checar(falou and validos, "o cliente fala o prato; pedido de prato não tem lanche, fritas nem 'sem'")
	# avaliação e preço do prato
	var p := Pedido.new()
	p.extra = "feijoada"
	checar(p.eh_prato() and p.resumo() == Extras.nome("feijoada"), "pedido de prato: resumo é o nome do prato")
	var certo := {"ingredientes": [], "pontos_carne": [], "extra": "feijoada"}
	checar(is_equal_approx(float(p.avaliar(certo, ramo)["nota"]), 5.0), "feijoada certinha: nota 5")
	Jogo.preco_mult = 1.2
	checar(is_equal_approx(p.preco(certo, ramo), snappedf(26.0 * 1.2, 0.5)), "prato segue o preço do cardápio")
	Jogo.preco_mult = 1.0
	var trocado := certo.duplicate()
	trocado["extra"] = "moqueca"
	checar(float(p.avaliar(trocado, ramo)["nota"]) <= 2.0, "prato trocado: nota baixa")
	checar(float(p.avaliar({"ingredientes": ["pao"], "pontos_carne": []}, ramo)["nota"]) < 1.5, "sem o prato: não paga")
	# bancada: prato sozinho sai em "Servir prato"
	j.segurar(panelas.tirar("prato_feito"))
	checar(j.segura("extra") and str(j.segurando["item"]) == "prato_feito", "pegou o PF no balcão de panelas")
	var b := loja.bancada
	b.descartar()
	b.interagir(j)
	checar(b.extra == "prato_feito", "PF na bancada")
	loja.abrir_montagem(b)
	var tela := loja._tela_aberta as TelaMontagem
	tela._process(0.0)
	checar(not tela._bt_embrulhar.disabled and tela._bt_embrulhar.text == Dados.t("montagem_servir"), "tela de montagem oferece Servir prato")
	tela._on_embrulhar()
	checar(j.segura("lanche") and str(j.segurando.get("extra", "")) == "prato_feito"
		and (j.segurando.get("ingredientes", []) as Array).is_empty(), "o PF vai pra mão, sem lanche")
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "PF vai pro lixo")
	# liberar a italiana no computador
	Jogo.dinheiro = 100.0
	checar(not Jogo.liberar_cozinha("italiana") and not Jogo.cozinha_liberada("italiana"), "sem dinheiro não libera")
	Jogo.dinheiro = 1000.0
	var estufa := loja.colocar_peca({"id": "estufa_salgados", "pos": [1.5, 0, -4.4]}) as VitrineExtras
	checar(not estufa.itens.has("arancini"), "estufa sem arancini antes da italiana")
	checar(Jogo.liberar_cozinha("italiana") and Jogo.cozinhas == ["brasileira", "italiana"]
		and is_equal_approx(Jogo.dinheiro, 1000.0 - Cozinhas.preco("italiana")), "liberou a italiana pagando o preço, sem precisar de nível")
	checar(not Jogo.liberar_cozinha("italiana") and not Jogo.liberar_cozinha("japonesa"), "não libera duas vezes nem cozinha em breve")
	checar(estufa.itens.has("arancini") and estufa.alvos.has("arancini"), "a estufa que já estava na loja passa a ter arancini")
	checar(Jogo.encomendas == ["forno_pizza"] and loja.entregas.a_caminho.size() == 1, "o forno de pizza vem de brinde, de caminhão (%s, %d)" % [str(Jogo.encomendas), loja.entregas.a_caminho.size()])
	checar(TelaComputador.pecas_do_grupo("cozinha").has("fogao_massas"), "o fogão de massas aparece no catálogo")
	loja.abrir_computador("cozinhas")
	var pc := loja._tela_aberta as TelaComputador
	await get_tree().process_frame
	checar(pc.find_child("Cozinha_italiana", true, false) != null and pc.find_child("Cozinha_japonesa", true, false) != null
		and pc.find_child("Liberar_italiana", true, false) == null, "aba Cozinhas: italiana liberada, japonesa com cadeado")
	loja.fechar_tela()
	var forno := loja.colocar_peca({"id": "forno_pizza", "pos": [0.0, 0, 2.0]}) as EstacaoPreparo
	checar(forno != null and forno.itens.size() == 4 and forno.itens.has("pizza_calabresa"), "forno de pizza com 3 pizzas e lasanha")
	# entrega direta: cliente que pediu prato recebe da mão do jogador
	var pesos := _so_clientes("normal")
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	Engine.time_scale = 4.0
	var alvo: Cliente = null
	var t := 0.0
	while t < 60.0:
		if alvo == null and not loja.fila_pedido.is_empty():
			alvo = loja.fila_pedido[0]
			alvo.pedido.receita = ""
			alvo.pedido.sem.clear()
			alvo.pedido.fritas = false
			alvo.pedido.bebida = ""
			alvo.pedido.extra = "pizza_calabresa"
			loja._proximo_cliente = 999.0
		if alvo != null and alvo.estado == "balcao" and alvo.chegou():
			loja.anotar_pedido(alvo, "jogador")
		if alvo != null and alvo.estado == "esperando":
			break
		await _esperar(0.25)
		t += 0.25
	checar(alvo != null and alvo.estado == "esperando", "cliente da pizza esperando")
	if alvo != null and alvo.estado == "esperando":
		checar(alvo.acao(j) == "", "mão vazia: nada pra entregar")
		j.segurar(forno.tirar("pizza_calabresa"))
		checar(alvo.acao(j) == Dados.t("acao_entregar_prato", {"prato": Extras.nome("pizza_calabresa").to_lower()}),
			"com a pizza na mão: Entregar pizza de calabresa")
		alvo.interagir(j)
		checar(j.mao_vazia() and is_equal_approx(float(alvo.avaliacao.get("nota", 0.0)), 5.0) and bool(alvo.pagamento.get("paga", false)),
			"entregou a pizza direto: nota 5 e paga (%s)" % str(alvo.avaliacao))
	Engine.time_scale = 1.0
	_restaurar_clientes(pesos)
	loja.queue_free()
	await get_tree().process_frame
	# cozinheiro busca o prato na estação e deixa na janela
	await _teste_cozinheiro_prato()


func _teste_preparo() -> void:
	print("Preparo dos pratos: montar camada por camada, forno com ponto, tela de perto")
	var loja := _nova_loja()
	var j := loja.jogador
	var ramo := Dados.ramo(Jogo.ramo)
	var panelas := loja.colocar_peca({"id": "balcao_panelas", "pos": [2.1, 0, -4.6]}) as EstacaoPreparo
	checar(panelas.acao(j) == Dados.t("acao_preparar_prato"), "mão vazia: Preparar prato")
	checar(panelas.componentes().has("arroz") and panelas.componentes().has("leite_coco"), "caixinhas com os componentes da estação")
	# PF: só monta, sem fogo
	checar(panelas.comecar("prato_feito") and panelas._mesa != null, "começou o PF: o prato aparece no tampo")
	var alt0 := panelas.altura_topo()
	panelas.soltar_camada("arroz", Vector2.ZERO)
	checar(panelas.altura_topo() > alt0 and panelas._mesa.get_child_count() == 2, "arroz caiu no prato")
	for c in ["feijao", "bife", "salada"]:
		panelas.soltar_camada(c, Vector2(0.005, 0))
	var pf := panelas.terminar()
	checar(str(pf.get("item", "")) == "prato_feito" and int(pf["erros"]) == 0 and float(pf["capricho"]) > 0.85
		and str(pf["ponto"]) == "ponto" and panelas.montando == "", "PF montado certinho sai pra mão")
	var p := Pedido.new()
	p.receita = ""
	p.extra = "prato_feito"
	var lanche := {"ingredientes": [], "pontos_carne": [], "extra": "prato_feito", "extra_info": Extras.info(pf)}
	checar(is_equal_approx(float(p.avaliar(lanche, ramo)["nota"]), 5.0), "PF caprichado: nota 5")
	# esqueceu o bife e pôs coentro: erros
	panelas.comecar("prato_feito")
	for c in ["arroz", "feijao", "coentro", "salada"]:
		panelas.soltar_camada(c)
	var errado := panelas.terminar()
	checar(int(errado["erros"]) == 2, "faltou o bife e sobrou coentro: 2 erros")
	lanche["extra_info"] = Extras.info(errado)
	checar(float(p.avaliar(lanche, ramo)["nota"]) <= 3.0, "PF errado: nota baixa")
	# torto
	panelas.comecar("prato_feito")
	for c in ["arroz", "feijao", "bife", "salada"]:
		panelas.soltar_camada(c, Vector2(0.06, 0))
	var torto := panelas.terminar()
	checar(float(torto["capricho"]) < 0.1, "tudo caído fora do prato: sem capricho")
	# moqueca: monta e vai pro fogo
	panelas.comecar("moqueca")
	for c in ["peixe_posta", "pimentao", "leite_coco", "coentro"]:
		panelas.soltar_camada(c)
	checar(panelas.terminar().is_empty() and panelas.lugares[0] != null and panelas.ponto(0) == "cru", "moqueca foi pro fogo")
	checar(panelas.acao(j) == Dados.t("acao_preparar_prato"), "no fogo ainda crua: dá pra preparar outro")
	panelas._process(EstacaoPreparo.tempo_fogo("moqueca") + 0.1)
	checar(panelas.ponto(0) == "ponto" and panelas.lugar_pronto() == 0, "moqueca no ponto")
	checar(panelas.acao(j) == Dados.t("acao_tirar_prato", {"prato": Extras.nome("moqueca").to_lower()}), "mão vazia: Tirar moqueca do fogo")
	panelas.interagir(j)
	checar(j.segura("extra") and str(j.segurando["item"]) == "moqueca" and str(j.segurando["ponto"]) == "ponto"
		and panelas.lugares[0] == null, "tirou a moqueca no ponto")
	j.esvaziar_mao()
	# queimar
	checar(panelas.colocar_auto("feijoada", null), "feijoada no fogo")
	panelas._process(EstacaoPreparo.tempo_fogo("feijoada") * (2.0 + EstacaoPreparo.MARGEM))
	checar(panelas.ponto(0) == "queimado", "esqueceu: feijoada queimou")
	var queimada := panelas.tirar_lugar(0)
	p.extra = "feijoada"
	lanche["extra"] = "feijoada"
	lanche["extra_info"] = Extras.info(queimada)
	checar(float(p.avaliar(lanche, ramo)["nota"]) <= 3.0, "feijoada queimada: nota baixa")
	# forno cheio
	checar(panelas.colocar_auto("moqueca", null) and panelas.colocar_auto("moqueca", null) and not panelas.colocar_auto("moqueca", null),
		"dois lugares no fogo")
	# tela de perto
	panelas.tirar_lugar(0)
	panelas.tirar_lugar(1)
	panelas.interagir(j)
	var tela := loja._tela_aberta as TelaPreparo
	checar(tela != null, "mão vazia abre o preparo de perto")
	await get_tree().process_frame
	tela._process(0.0)
	checar(tela.barra.get_child_count() == panelas.itens.size(), "primeiro escolhe o prato")
	tela._on_prato("strogonoff")
	await get_tree().process_frame
	tela._process(0.0)
	checar(tela.barra.get_child_count() == panelas.componentes().size(), "depois aparecem os componentes")
	for c in ["arroz", "strogonoff_molho", "batata_palha"]:
		tela._on_componente(c)
		checar(tela.carregado() == c, "%s balançando no soltador" % c)
		await tela.soltar()
	checar(panelas.camadas == ["arroz", "strogonoff_molho", "batata_palha"], "três camadas soltas pela tela")
	await get_tree().process_frame
	tela._process(0.0)
	checar(tela._bt_pronto.visible and not tela._bt_pronto.disabled and tela._bt_pronto.text == Dados.t("preparo_servir"), "Servir strogonoff (%s %s %s)" % [tela._bt_pronto.visible, tela._bt_pronto.disabled, tela._bt_pronto.text])
	tela._on_pronto()
	checar(j.segura("extra") and str(j.segurando["item"]) == "strogonoff" and int(j.segurando["erros"]) == 0, "strogonoff na mão")
	await _esperar(0.5)
	checar(not loja.tem_tela_aberta(), "a tela fecha")
	loja.queue_free()
	await get_tree().process_frame


func _teste_montagem_de_perto() -> void:
	print("Montagem de perto: soltador, faca em 3 toques, pão de cima fecha")
	var loja := _nova_loja()
	var j := loja.jogador
	var b := loja.bancada
	Jogo.estoque_estacao["pao"] = 3
	Jogo.estoque_estacao["queijo"] = 3
	Jogo.estoque_estacao["tomate"] = 3
	loja.abrir_montagem(b)
	var tela := loja._tela_aberta as TelaMontagem
	await get_tree().process_frame
	tela._process(0.0)
	checar(tela.cam != null and tela.cam.current, "a câmera desce na bancada")
	checar(tela.barra.find_child("Caixa_queijo", false, false) != null, "caixinha do queijo")
	tela._on_ingrediente("pao")
	checar(b.na_tabua == "pao" and tela.carregado() == "", "pão vai pra tábua primeiro")
	tela._on_cortar()
	tela._on_cortar()
	checar(not b.cortando and b.na_tabua == "pao", "dois toques: ainda cortando na mão")
	tela._on_cortar()
	checar(b.cortando, "terceiro toque corta")
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.1)
	tela._process(0.0)
	checar(b.para_soltar == "pao" and tela.carregado() == "pao", "pão cortado vai pro soltador")
	tela._t = 0.0  # no meio
	await tela.soltar()
	checar(b.montagem == ["pao"] and (b.desvios[0] as Vector2).length() < 0.02, "pão caiu no meio")
	await get_tree().process_frame
	tela._process(0.0)
	checar(tela.barra.find_child("Caixa_pao_cima", false, false) != null, "com o pão embaixo aparece o pão de cima")
	tela._on_ingrediente("queijo")
	checar(tela.carregado() == "queijo", "queijo balançando")
	tela._t = PI / 2.0  # na beirada
	await tela.soltar()
	checar(b.montagem == ["pao", "queijo"] and (b.desvios[1] as Vector2).length() > 0.04, "queijo caiu torto")
	# carne pronta na chapa vira caixinha
	Jogo.estoque_estacao["carne"] = 3
	var c_ok := loja.chapa.colocar_carne(null)
	checar(c_ok, "carne na chapa")
	var c: Dictionary = loja.chapa.carnes[0]
	c["lados"] = [loja.chapa.tempo_lado(), loja.chapa.tempo_lado()]
	await get_tree().process_frame
	tela._process(0.0)
	checar(tela.carnes_prontas().size() == 1, "carne no ponto aparece pra pegar")
	tela._on_carne(tela.carnes_prontas()[0])
	tela._t = 0.0
	await tela.soltar()
	checar(b.montagem == ["pao", "queijo", "carne"] and b.pontos_carne == ["ponto"] and loja.chapa.carnes.is_empty(),
		"carne saiu da chapa pro lanche")
	tela._process(0.0)
	tela._on_pao_cima()
	tela._t = 0.0
	await tela.soltar()
	checar(j.segura("lanche") and (j.segurando["ingredientes"] as Array) == ["pao", "queijo", "carne"]
		and float(j.segurando["capricho"]) < 0.9 and float(j.segurando["capricho"]) > 0.3, "pão de cima fecha: lanche na mão com o capricho")
	await _esperar(0.9)
	checar(not loja.tem_tela_aberta() and loja.jogador.camera.current, "a câmera volta pro jogador")
	loja.queue_free()
	await get_tree().process_frame


func _teste_cozinheiro_prato() -> void:
	var pesos := _so_clientes("normal")
	var loja := _nova_loja()
	loja.colocar_peca({"id": "balcao_panelas", "pos": [2.1, 0, -4.6]})
	var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), "cozinheiro")
	cand["trait"] = "cantor"
	Jogo.contratar(cand)
	var coz: Funcionario = loja.funcionarios_nos[0]
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	Engine.time_scale = 4.0
	var alvo: Cliente = null
	var t := 0.0
	while t < 120.0:
		if alvo == null and not loja.fila_pedido.is_empty():
			alvo = loja.fila_pedido[0]
			alvo.pedido.receita = ""
			alvo.pedido.sem.clear()
			alvo.pedido.fritas = false
			alvo.pedido.bebida = ""
			alvo.pedido.extra = "moqueca"
			loja._proximo_cliente = 999.0
		if not loja.lanches_prontos.is_empty():
			break
		await _esperar(0.25)
		t += 0.25
	var pronto: LanchePronto = loja.lanches_prontos[0] if not loja.lanches_prontos.is_empty() else null
	checar(pronto != null and str(pronto.lanche.get("extra", "")) == "moqueca"
		and (pronto.lanche.get("ingredientes", []) as Array).is_empty(),
		"o cozinheiro anota, pega a moqueca no balcão de panelas e deixa na janela (%s)" % coz.estado)
	Engine.time_scale = 1.0
	_restaurar_clientes(pesos)
	loja.queue_free()
	await get_tree().process_frame


func _teste_ferramentas() -> void:
	print("Ferramentas: painel, liberar no nível, spray, pá, taco, bandeja, bloquinho, saco de lixo")
	var loja := _nova_loja()
	var j := loja.jogador
	var painel := loja.suporte_vassoura
	checar(painel._ganchos.size() == 1 and painel._ganchos.has("vassoura"), "no começo o painel só tem a vassoura")
	checar(Jogo.situacao("equipamento", "spray_limpeza") == "bloqueado", "spray trancado no nível 1")
	Jogo.nivel = 5
	Jogo.dinheiro = 5000.0
	for id in ["pa_lixo", "bloquinho_pedido", "spray_limpeza", "bandeja_garcom", "taco_beisebol", "balde_esfregao"]:
		checar(Jogo.desbloquear("equipamento", id), "liberou " + id)
	await _esperar(0.1)
	checar(painel._ganchos.size() == 6, "cada ferramenta liberada ganha um gancho no painel")
	checar(painel._ganchos["vassoura"].find_child("pa_lixo", true, false) != null, "a pá fica pendurada do lado da vassoura")
	# spray e pano: mancha de refri
	painel._ganchos["spray_limpeza"].interagir(j)
	checar(j.segura("spray") and j.ferramenta_mao != null and j.ferramenta_mao.secundaria != null, "pegou o spray (e o pano na outra mão)")
	var m := Sujeira.new()
	loja.add_child(m)
	m.preparar(loja, "mancha")
	loja.sujeiras.append(m)
	checar(m.acao(j) == Dados.t("acao_borrifar"), "na mancha: primeiro borrifa")
	m.interagir(j)
	checar(m.acao(j).begins_with(Dados.t("acao_esfregar", {"n": 1, "total": 2}).left(8)), "depois esfrega")
	m.interagir(j)
	m.interagir(j)
	checar(not loja.sujeiras.has(m), "borrifou e esfregou duas vezes: limpou")
	j.soltar_item()
	checar(j.mao_vazia() and not painel.fora.has("spray_limpeza"), "soltar devolve o spray pro painel")
	# esfregão: uma passada e fica a placa de piso molhado
	painel._ganchos["balde_esfregao"].interagir(j)
	checar(j.segura("esfregao"), "pegou o esfregão")
	var m2 := Sujeira.new()
	loja.add_child(m2)
	m2.preparar(loja, "mancha")
	loja.sujeiras.append(m2)
	checar(m2.acao(j) == Dados.t("acao_passar_esfregao"), "na mancha: passar o esfregão")
	m2.interagir(j)
	await _esperar(1.2)
	checar(not loja.sujeiras.has(m2) and loja.find_child("PlacaPisoMolhado", false, false) != null,
		"uma passada limpou e deixou a placa de piso molhado")
	j.soltar_item()
	# vassoura com a pá: duas vassouradas e recolhe
	painel._ganchos["vassoura"].interagir(j)
	var s := Sujeira.new()
	loja.add_child(s)
	s.preparar(loja)
	loja.sujeiras.append(s)
	checar(s.golpes_vassoura() == 2, "com a pá são só duas vassouradas")
	s.interagir(j)
	s.interagir(j)
	checar(not loja.sujeiras.has(s), "a pá recolheu a sujeira")
	var mancha := Sujeira.new()
	loja.add_child(mancha)
	mancha.preparar(loja, "mancha")
	loja.sujeiras.append(mancha)
	checar(mancha.acao(j).begins_with("!"), "vassoura não limpa refri derramado")
	loja.sujeiras.erase(mancha)
	mancha.queue_free()
	painel.interagir(j)
	# taco: home run
	painel._ganchos["taco_beisebol"].interagir(j)
	var s2 := Sujeira.new()
	loja.add_child(s2)
	s2.preparar(loja)
	loja.sujeiras.append(s2)
	checar(s2.acao(j) == Dados.t("acao_tacada"), "com o taco: tacada")
	s2.interagir(j)
	await _esperar(0.6)
	checar(not loja.sujeiras.has(s2), "uma tacada e a sujeira foi longe")
	j.soltar_item()
	# bandeja: dois lanches de uma vez
	painel._ganchos["bandeja_garcom"].interagir(j)
	var prontos := []
	for n in [3, 4]:
		var lp := LanchePronto.new()
		loja.add_child(lp)
		lp.preparar(loja, {"tipo": "lanche", "ingredientes": ["pao"], "numero": n})
		prontos.append(lp)
		checar(lp.acao(j).contains("#%d" % n), "com a bandeja dá pra pegar o #%d" % n)
		lp.interagir(j)
	checar(j.segura("bandeja") and (j.segurando["itens"] as Array).size() == 2, "dois lanches em cima da bandeja")
	j.soltar_item()
	checar(j.segura("bandeja"), "não larga a bandeja com lanche em cima")
	var quatro := j.lanche_da_bandeja(4, true)
	checar(int(quatro.get("numero", 0)) == 4 and (j.segurando["itens"] as Array).size() == 1, "o cliente #4 recebe o lanche dele")
	j.lanche_da_bandeja(3, true)
	for lp in prontos:
		if is_instance_valid(lp):
			lp.queue_free()
	j.soltar_item()
	checar(j.mao_vazia(), "bandeja vazia volta pro painel")
	# bloquinho
	checar(is_equal_approx(Jogo.efeito("gorjeta_anotar", 1.0), 1.1), "bloquinho: gorjeta 10% maior")
	# lixeira enche, tira o saco e joga lá fora
	var lx := loja.lixeira
	for i in lx.capacidade():
		lx.jogar_fora()
	checar(lx.cheia() and lx.acao(j) == Dados.t("acao_tirar_saco"), "a lixeira encheu: tirar o saco")
	j.segurar({"tipo": "lanche", "ingredientes": ["pao"]})
	checar(lx.acao(j).begins_with("!"), "cheia não aceita mais lixo")
	j.esvaziar_mao()
	lx.interagir(j)
	checar(j.segura("saco_lixo") and lx.itens == 0 and not lx.cheia(), "pegou o saco, lixeira vazia de novo")
	checar(loja.porta.acao(j) == Dados.t("acao_jogar_saco_fora"), "a porta: jogar o lixo lá fora")
	loja.porta.interagir(j)
	await _esperar(0.6)
	checar(j.mao_vazia(), "arremessou o saco pela porta")
	loja.queue_free()
	await _esperar(0.1)


func _teste_zelador_ferramentas() -> void:
	print("Zelador com as ferramentas na mão: pá, esfregão com balde e placa, saco de lixo; garçom com a bandeja")
	var loja := _nova_loja()
	for fid in ["zelador", "garcom", "atendente"]:
		var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), fid)
		cand["trait"] = "cantor"
		Jogo.contratar(cand)
	var zelador: Ajudante = loja.funcionarios_nos[0]
	var garcom: Ajudante = loja.funcionarios_nos[1]
	var atendente: Ajudante = loja.funcionarios_nos[2]
	checar(zelador._pose != null and zelador._na_mao_id["direito"] == "vassoura", "zelador com a vassoura presa na mão")
	checar(garcom._na_mao_id["esquerdo"] == "bandeja_garcom" and atendente._na_mao_id["esquerdo"] == "bloquinho_pedido",
		"garçom com a bandeja, atendente com o bloquinho")
	var mancha := Sujeira.new()
	loja.add_child(mancha)
	mancha.preparar(loja, "mancha")
	mancha.position = loja.ponto_pedido + loja.frente_balcao * 2.0
	loja.sujeiras.append(mancha)
	Engine.time_scale = 4.0
	var viu_esfregao := false
	var viu_placa := false
	var t := 0.0
	while t < 30.0 and loja.sujeiras.has(mancha):
		viu_esfregao = viu_esfregao or zelador._na_mao_id["direito"] == "esfregao"
		viu_placa = viu_placa or is_instance_valid(zelador._placa) and is_instance_valid(zelador._balde_chao)
		await _esperar(0.25)
		t += 0.25
	checar(not loja.sujeiras.has(mancha) and viu_esfregao and viu_placa,
		"zelador pôs a placa e o balde e limpou a mancha com o esfregão")
	var levou_placa := false
	t = 0.0
	while t < 30.0 and (is_instance_valid(zelador._placa) or zelador.estado != "livre"):
		levou_placa = levou_placa or (zelador.estado == "levando_placa" and is_instance_valid(zelador._placa_mao))
		await _esperar(0.25)
		t += 0.25
	await _esperar(0.5)
	checar(levou_placa and zelador.estado == "livre" and not is_instance_valid(zelador._placa_mao)
		and loja.find_child("PlacaPisoMolhado", false, false) == null,
		"chão secou: o zelador buscou a placa e levou embora")
	var lx := loja.lixeira
	for i in lx.capacidade():
		lx.jogar_fora()
	var viu_saco := false
	t = 0.0
	while t < 40.0 and (lx.cheia() or zelador._saco):
		viu_saco = viu_saco or zelador._saco
		await _esperar(0.25)
		t += 0.25
	await _esperar(0.5)
	checar(not lx.cheia() and viu_saco and not zelador._saco and zelador._na_mao_id["direito"] == "vassoura",
		"zelador tirou o saco, jogou pela porta e voltou pra vassoura")
	Engine.time_scale = 1.0
	loja.queue_free()
	await _esperar(0.1)


func _teste_equipe_nova() -> void:
	print("Equipe nova: atendente anota, cozinheiro faz, garçom serve a bebida e entrega, zelador varre")
	var pesos := _so_clientes("normal")
	var loja := _nova_loja()
	for ing in ["pao", "queijo", "alface", "tomate", "batata", "carne"]:
		Jogo.estoque_estacao[ing] = 10
	var maq := loja.colocar_peca({"id": "maquina_refrigerante", "pos": [1.75, 0, -4.72]}) as MaquinaBebida
	loja.colocar_peca({"id": "estufa_salgados", "pos": [2.1, 0, -4.6]})
	checar(not Jogo.tem_funcionario("atendente"), "sem atendente no começo")
	for fid in ["cozinheiro", "atendente", "garcom", "zelador"]:
		var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), fid)
		cand["trait"] = "lento_caprichoso" if fid == "cozinheiro" else "cantor"
		Jogo.contratar(cand)
	checar(loja.funcionarios_nos.size() == 4 and loja.funcionarios_nos[1] is Ajudante and Jogo.tem_funcionario("garcom"),
		"quatro funcionários, um de cada função")
	var atendente: Ajudante = loja.funcionarios_nos[1]
	var garcom: Ajudante = loja.funcionarios_nos[2]
	var zelador: Ajudante = loja.funcionarios_nos[3]
	checar(atendente.funcao() == "atendente" and garcom.funcao() == "garcom" and zelador.funcao() == "zelador",
		"cada ajudante sabe a sua função")
	loja.criar_sujeira()
	var sujeira: Sujeira = loja.sujeiras[0]
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	Engine.time_scale = 4.0
	var t := 0.0
	var alvo: Cliente = null
	var anotou_atendente := false
	var cozinheiro_pegou := false
	var garcom_serviu := false
	while t < 160.0:
		if alvo == null and not loja.fila_pedido.is_empty():
			alvo = loja.fila_pedido[0]
			alvo.pedido.receita = "x_burguer" if Dados.ramo(Jogo.ramo)["cardapio"].has("x_burguer") else alvo.pedido.receita
			alvo.pedido.sem.clear()
			alvo.pedido.fritas = false
			alvo.pedido.bebida = "guarana"
			alvo.pedido.extra = "coxinha"
		if alvo != null and is_instance_valid(alvo):
			anotou_atendente = anotou_atendente or alvo.pedido.responsavel in ["atendente", "funcionario"]
			cozinheiro_pegou = cozinheiro_pegou or alvo.pedido.responsavel == "funcionario"
			garcom_serviu = garcom_serviu or garcom.estado == "servindo"
			if alvo.estado == "saindo" or not alvo.avaliacao.is_empty():
				break
		if loja._proximo_cliente < 30.0 and alvo != null:
			loja._proximo_cliente = 999.0
		await _esperar(0.25)
		t += 0.25
	checar(anotou_atendente and cozinheiro_pegou, "o atendente anota e o cozinheiro pega o pedido")
	checar(garcom_serviu, "o garçom vai na máquina servir o guaraná")
	checar(alvo != null and is_instance_valid(alvo) and not alvo.avaliacao.is_empty()
		and str(alvo.avaliacao.get("bebida", "")) == "guarana" and str(alvo.avaliacao.get("extra", "")) == "coxinha",
		"o garçom entrega o lanche com o guaraná e a coxinha pro cliente %s" % (garcom.estado + " " + str(alvo.avaliacao if alvo != null and is_instance_valid(alvo) else "")))
	checar(not loja.sujeiras.has(sujeira), "o zelador varreu a sujeira (%s)" % zelador.estado)
	checar(maq.bicos.all(func(b): return b["no"] == null), "nenhum copo esquecido na máquina")
	Engine.time_scale = 1.0
	_restaurar_clientes(pesos)
	loja.queue_free()
	await get_tree().process_frame


func _teste_fogao_e_dupla() -> void:
	print("Fogão (frigideiras: frango e linguiça), fritadeira dupla e peixe")
	var loja := _nova_loja()
	var j := loja.jogador
	var fg := loja.fogao
	checar(fg != null and fg.lugares() == 2, "o fogão da cozinha tem duas frigideiras")
	checar(fg.ingrediente_para_por() == "", "sem frango/linguiça liberados, nada vai pro fogo")
	Jogo.liberados.append_array(["frango", "linguica", "peixe", "maionese", "mostarda", "cebola"])
	Jogo.equipamentos.append("cubas_m")
	Jogo.estoque_estacao["frango"] = 3
	Jogo.estoque_estacao["linguica"] = 3
	Jogo.estoque_estacao["peixe"] = 3
	checar(not Jogo.ingredientes_nas_cubas().has("frango") and Jogo.receita_disponivel("x_frango")
		and Jogo.receita_disponivel("x_linguica") and Jogo.receita_disponivel("x_peixe"),
		"frango, linguiça e peixe ficam fora das cubas e liberam os lanches novos")
	var p := Pedido.new()
	p.receita = "x_linguica"
	loja.tickets.append(p)
	checar(fg.ingrediente_para_por() == "linguica", "o fogão põe o que o pedido anotado pede (linguiça)")
	fg.interagir(j)
	checar(fg.carnes.size() == 1 and fg.carnes[0]["ing"] == "linguica" and int(Jogo.estoque_estacao["linguica"]) == 2,
		"linguiça na frigideira, sai do estoque")
	checar(fg.ingrediente_para_por() == "frango", "a outra frigideira fica pro frango")
	loja.tickets.clear()
	var c: Dictionary = fg.carnes[0]
	c["lados"][0] = fg.tempo_lado() + 0.1
	checar(fg.precisa_virar(c), "um lado pronto: precisa virar")
	fg.interagir(j)
	await _esperar(Fogao.TEMPO_TRANCO + 0.2)
	checar(int(c["baixo"]) == 1 and not c["virando"], "tranco na frigideira: virou de lado")
	c["lados"][1] = fg.tempo_lado() + 0.1
	fg.interagir(j)
	checar(j.segura("carne") and str(j.segurando["ingrediente"]) == "linguica" and str(j.segurando["ponto"]) == "ponto",
		"linguiça no ponto vai pra mão")
	var b := loja.bancada
	b.descartar()
	b.interagir(j)
	checar(j.mao_vazia() and b.montagem == ["linguica"] and b.pontos_carne == ["ponto"], "linguiça entra na montagem")
	for ing in ["pao", "queijo", "cebola", "mostarda"]:
		b.montagem.append(ing)
	var lanche := b.embrulhar()
	checar(is_equal_approx(float(p.avaliar(lanche, Dados.ramo(Jogo.ramo))["nota"]), 5.0), "X-Linguiça certinho: nota 5")
	checar(not fg.colocar_carne(null, "carne"), "carne não vai na frigideira")
	# fritadeira dupla
	var dupla := loja.colocar_peca({"id": "fritadeira_dupla", "pos": [1.5, 0, -4.5]}) as Fritadeira
	checar(dupla.cestos.size() == 2 and loja.fritadeira == dupla, "fritadeira dupla: dois cestos e vira a principal")
	checar(dupla.find_child("Corpo", false, false) != null or dupla.visual.find_child("vao0", true, false) != null,
		"dupla com vãos fundos (modelo da Marin ou montada em código)")
	checar(dupla.por_batata(null, false) and dupla.por_peixe() and not dupla.por_batata(null, false),
		"batata num cesto, peixe no outro, o terceiro não cabe")
	checar(int(Jogo.estoque_estacao["peixe"]) == 2, "o peixe sai do estoque")
	var piv: Node3D = dupla.cestos[1]["piv"]
	await _esperar(0.6)
	checar(piv.position.y < float(dupla.cestos[1]["y0"]) - 0.12, "o cesto desce fundo no vão (%.2f)" % piv.position.y)
	dupla.cestos[1]["segundos"] = dupla.tempo_fritar("peixe") + 0.5
	dupla.cestos[0]["segundos"] = 1.0
	dupla.interagir(j)
	checar(j.segura("carne") and str(j.segurando["ingrediente"]) == "peixe" and dupla.cestos[0]["fritando"],
		"tira o peixe pronto; a batata crua continua")
	b.interagir(j)
	checar(b.montagem == ["peixe"], "peixe frito vai pro lanche")
	b.descartar()
	loja.queue_free()
	await get_tree().process_frame


func _teste_chapa() -> void:
	print("Chapa: dois lados, virar, queimar e lixeira")
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	var ch := loja.chapa
	var j := loja.jogador
	var lado := ch.tempo_lado()
	var margem := ch.margem()
	checar(Chapa.ponto_de([lado, lado], lado, margem) == "ponto", "dois lados de %ds: no ponto" % int(lado))
	checar(Chapa.ponto_de([lado, 3.0], lado, margem) == "cru", "um lado só: ainda crua")
	checar(Chapa.ponto_de([lado + margem + 0.1, 0.0], lado, margem) == "queimado", "sem virar, o lado de baixo queima")
	checar(ch.acao(j).begins_with(Dados.t("acao_por_carne", {"n": 0}).split("(")[0]), "mão vazia: pôr carne na chapa")
	ch.interagir(j)
	checar(ch.carnes.size() == 1 and j.mao_vazia(), "carne foi pra chapa")
	var c: Dictionary = ch.carnes[0]
	await _esperar(lado + 0.3)
	checar(ch.precisa_virar(c) and ch.acao(j) == Dados.t("acao_virar_carne"), "depois de %ds pede pra virar" % int(lado))
	ch.interagir(j)
	checar(c["virando"], "virar: a carne pula")
	await _esperar(Chapa.ESPATULA_ENTRA + Chapa.TEMPO_VIRADA + 0.1)
	checar(not c["virando"] and int(c["baixo"]) == 1, "caiu com o lado cru pra baixo")
	checar(ch.ponto(c) == "cru", "outro lado ainda cru")
	c["lados"][1] = lado + 0.1
	checar(ch.ponto(c) == "ponto" and ch.acao(j) == Dados.t("acao_tirar_carne"), "dois lados prontos: tirar")
	ch.interagir(j)
	checar(j.segura("carne") and str(j.segurando["ponto"]) == "ponto" and ch.carnes.is_empty(), "carne no ponto na mão")
	loja.bancada.interagir(j)
	checar(j.mao_vazia() and loja.bancada.pontos_carne == ["ponto"], "pôs a carne no lanche na bancada")
	# queimar: passa da margem
	ch.colocar_carne()
	c = ch.carnes[0]
	c["lados"] = [lado, lado + margem - 0.05]
	c["baixo"] = 1
	await _esperar(0.3)
	checar(ch.ponto(c) == "queimado" and c["fumaca"] != null, "passou %ds do ponto: queimou e solta fumaça" % int(margem))
	ch.interagir(j)
	checar(j.segura("carne") and str(j.segurando["ponto"]) == "queimado", "tirou a queimada")
	loja.bancada.interagir(j)
	checar(j.segura("carne") and loja.bancada.pontos_carne.size() == 1, "carne queimada não entra no lanche")
	j.soltar_item()
	checar(j.segura("carne"), "não some no ar: tem que ir pra lixeira")
	checar(loja.lixeira.acao(j) == Dados.t("acao_jogar_lixo"), "lixeira aceita a carne")
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "jogou no lixo")
	# 4 lugares
	Jogo.estoque_estacao["carne"] = 10
	for i in 5:
		ch.colocar_carne()
	checar(ch.carnes.size() == Chapa.LUGARES and ch.acao(j) == Dados.t("acao_chapa_cheia"), "cabem %d carnes" % Chapa.LUGARES)
	loja.queue_free()
	await get_tree().process_frame


func _teste_cozinha() -> void:
	print("Cozinha fechada e teto")
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	checar(loja.teto != null and loja.teto.visible, "loja tem teto")
	checar(loja.bancada != null and loja.lixeira != null, "bancada de montagem e lixeira na cozinha")
	var cozinha := Vector3(-1.45, 0, -3.6)
	checar(not loja.nav.livre(Vector3(0.5, 0, -1.8)), "parede da cozinha bloqueia")
	checar(loja.nav.livre(Vector3(3.5, 0, -1.8)), "a porta vai-e-vem deixa passar")
	var rota := loja.caminho(Vector3(-1.5, 0, -1.0), cozinha)
	checar(not rota.is_empty() and rota[-1].distance_to(cozinha) < 0.3 and not _caminho_atravessa_bloqueio(loja, Vector3(-1.5, 0, -1.0), rota),
		"do balcão até a bancada passando pela porta")
	# faquinha: pão e tomate entram inteiros na tábua e só vão pro lanche depois do corte
	var b := loja.bancada
	Jogo.estoque_estacao["pao"] = 3
	Jogo.estoque_estacao["tomate"] = 3
	Jogo.estoque_estacao["queijo"] = 3
	checar(b.escolher("pao") and b.na_tabua == "pao" and b.montagem.is_empty(), "pão vai inteiro pra tábua")
	checar(not b.escolher("queijo"), "com coisa na tábua, corta antes de pôr outro")
	b.cortar()
	checar(b.cortando, "faquinha cortando")
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.1)
	checar(not b.cortando and b.na_tabua == "" and b.montagem == ["pao"], "pão cortado: a base entra na pilha")
	checar(not b.escolher("pao"), "um pão só por lanche")
	checar(b.escolher("queijo") and b.montagem == ["pao", "queijo"], "queijo vai direto, sem faca")
	b.escolher("tomate")
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.1)
	checar(b.montagem == ["pao", "queijo", "tomate"] and int(Jogo.estoque_estacao["tomate"]) == 2, "tomate fatiado entra no lanche")
	b.escolher("tomate")
	b.cortar()
	b.descartar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.1)
	checar(b.montagem.is_empty() and b.na_tabua == "" and not b.cortando, "jogar fora no meio do corte limpa tudo")
	# save antigo (sem versão): volta pro layout novo
	loja.queue_free()
	Jogo.novo_jogo("mina")
	Jogo.layout = {"pecas": [{"id": "balcao", "pos": [0, 0, 0]}]}
	var loja2 := Loja.new()
	add_child(loja2)
	checar(loja2.bancada != null, "save com a loja antiga começa da cozinha nova")
	loja2.queue_free()
	await get_tree().process_frame


func _teste_entrega() -> void:
	print("Encomenda de móvel (caminhão joga a caixa)")
	var loja := _nova_loja()
	await _esperar(0.1)
	var j := loja.jogador
	var pecas_antes := loja.pecas.size()
	Jogo.dinheiro = 500.0
	checar(loja.entregas.encomendar("mesa"), "compra a mesa no computador")
	checar(is_equal_approx(Jogo.dinheiro, 380.0) and Jogo.encomendas == ["mesa"], "paga R$ 120 e a encomenda fica registrada")
	checar(absf(loja.entregas.a_caminho[0]["t"] - Entregas.ESPERA) < 0.01 and Entregas.ESPERA == 10.0, "caminhão sai em 10 s")
	Jogo.dinheiro = 10.0
	checar(not loja.entregas.encomendar("chapa"), "sem dinheiro não compra")
	loja.entregas.a_caminho[0]["t"] = 0.05  # pula a espera
	await _esperar(0.3)
	checar(loja.entregas.caminhoes.size() == 1, "caminhão aparece na rua")
	var rodas: Array = loja.entregas.caminhoes[0]["rodas"] if loja.entregas.caminhoes.size() == 1 else []
	if not rodas.is_empty():
		var roda: Node3D = rodas[0]
		var antes := roda.basis
		await _esperar(0.12)
		var eixo := roda.basis.y.normalized()  # o cilindro da roda: eixo local Y, deitado no Z do caminhão
		checar(absf(eixo.dot(Vector3(0, 0, 1))) > 0.99, "a roda gira no eixo do caminhão, não de lado")
		checar(roda.basis.x.angle_to(antes.x) > 0.3, "a roda rola enquanto o caminhão anda")
		checar(roda.basis.x.cross(antes.x).z > 0.0, "rola pra frente (o topo da roda vai pro lado que o caminhão anda)")
	await _esperar(6.68)
	checar(loja.entregas.caminhoes.is_empty(), "caminhão vai embora sem parar")
	checar(loja.entregas.caixas.size() == 1, "jogou uma caixa")
	var cx: CaixaEntrega = loja.entregas.caixas[0]
	var p := cx.global_position
	checar(p.z > 7.2 and p.z < 13.2 and absf(p.x) < 10.0 and p.y < 0.8, "caixa caiu na calçada (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z])
	# abrir, desistir, abrir de novo e montar
	j.global_position = Vector3(p.x, 0.05, p.z - 1.0)
	checar(cx.acao(j).begins_with(Dados.t("acao_abrir_caixa", {"nome": ""}).substr(0, 5)), "mirando na caixa: abrir")
	cx.interagir(j)
	await _esperar(0.05)
	j.global_position = Vector3(2.0, 0.05, 9.0)  # na calçada
	checar(loja.construcao.validar(Transform3D(Basis(), Vector3(2.0, 0, 6.0))) == "motivo_entre", "de fora da loja não monta pela parede")
	checar(j.segura("movel") and loja.construcao.id == "mesa" and loja.entregas.caixas.is_empty(), "abriu: a mesa vai pra mão")
	j.soltar_item()
	await _esperar(0.05)
	checar(j.mao_vazia() and loja.entregas.caixas.size() == 1 and Jogo.encomendas == ["mesa"], "desistiu: volta pra caixa")
	loja.entregas.caixas[0].interagir(j)
	j.global_position = Vector3(-2.0, 0.05, 3.0)
	loja.construcao.transform_alvo = Transform3D(Basis(), Vector3(-2.0, 0, 5.0))
	checar(loja.construcao.colocar(j), "monta a mesa nova")
	checar(loja.pecas.size() == pecas_antes + 1 and Jogo.encomendas.is_empty(), "mesa nova na loja e encomenda baixada")
	checar(Jogo.layout["pecas"][-1]["id"] == "mesa", "mesa nova vai pro save")
	# encomenda não montada volta do save como caixa
	Jogo.dinheiro = 500.0
	loja.entregas.encomendar("mesa")
	Jogo.salvar()
	loja.queue_free()
	await _esperar(0.1)
	Jogo.encomendas = []
	Jogo.carregar()
	var loja2 := Loja.new()
	add_child(loja2)
	checar(loja2.entregas.caixas.size() == 1 and loja2.pecas.size() == pecas_antes + 1, "carregou: caixa na calçada e mesa montada (caixas %d, peças %d de %d)" % [loja2.entregas.caixas.size(), loja2.pecas.size(), pecas_antes + 1])
	loja2.queue_free()
	Jogo.layout = {}
	Jogo.encomendas = []
	await _esperar(0.1)


func _testes_negociacao() -> void:
	print("Negociação de venda (estilo FIFA)")
	checar(Negociacao.valor_rapido(120.0) == 60.0, "venda rápida paga 50%")
	var rng := RandomNumberGenerator.new()
	var ok_teto := true
	var ok_sobe := true
	var ok_fecha_abaixo := true
	var ok_desiste := true
	var ok_ofende := true
	for semente in 200:
		rng.seed = semente
		var n := Negociacao.new(400.0, rng)
		var teto := n._teto
		if teto < 400.0 * 0.5 or teto > 400.0 * 0.95 + 5.0 or n.oferta > teto:
			ok_teto = false
		# pedir acima do teto: contraproposta sobe, nunca passa do teto
		var antes := n.oferta
		var r := n.propor(teto + 10.0)
		if r["resultado"] == "contraproposta" and (r["valor"] < antes or r["valor"] > teto):
			ok_sobe = false
		# pedir dentro do teto: fecha pelo valor pedido
		if n.estado == "aberta":
			var r2 := n.propor(teto)
			if r2["resultado"] != "aceitou" or r2["valor"] != teto:
				ok_fecha_abaixo = false
		# pedir absurdo sempre: acaba desistindo e não fecha mais
		var m := Negociacao.new(400.0, rng)
		var rodadas := 0
		while m.estado == "aberta" and rodadas < 10:
			m.propor(4000.0)
			rodadas += 1
		if m.estado != "desistiu" or m.propor(1.0)["resultado"] != "desistiu":
			ok_desiste = false
		# ofender gasta mais paciência que pedir um pouco acima
		var a := Negociacao.new(400.0, rng)
		var p0 := a.paciencia
		a.propor(4000.0)
		if p0 >= 3 and a.paciencia != p0 - 2:
			ok_ofende = false
	checar(ok_teto, "teto escondido entre 50% e 95% e primeira oferta abaixo dele")
	checar(ok_sobe, "contraproposta sobe em direção ao teto sem passar")
	checar(ok_fecha_abaixo, "pedido dentro do teto fecha no valor pedido")
	checar(ok_desiste, "pedir absurdo esgota a paciência e ele vai embora")
	checar(ok_ofende, "pedido absurdo ofende (gasta 2 de paciência)")


func _teste_vender_movel() -> void:
	print("Vender móvel")
	var loja := _nova_loja()
	await _esperar(0.1)
	var j := loja.jogador
	var c := loja.construcao
	var mesa := _peca_em(loja, "mesa", 3.9)
	var pecas_antes := loja.pecas.size()
	var layout_antes: int = loja.layout["pecas"].size()
	j.global_position = Vector3(3.9, 0.05, 1.6)
	c.levantar(mesa, j)
	checar(c.motivo_nao_vender() == "", "mesa pode ser vendida")
	var dinheiro := Jogo.dinheiro
	j.vender()
	var tela := loja._tela_aberta as TelaVenda
	checar(tela != null, "abre a tela de venda")
	tela._vender_rapido()
	await _esperar(0.05)
	checar(is_equal_approx(Jogo.dinheiro, dinheiro + 60.0), "venda rápida: +R$ 60 (metade de 120)")
	checar(loja.pecas.size() == pecas_antes - 1 and loja.layout["pecas"].size() == layout_antes - 1 and j.mao_vazia(),
		"mesa some da loja e do save")
	checar(float(Jogo.calcular_balanco()["moveis"]) == 60.0, "venda entra no balanço do dia")
	# essenciais não vendem
	c.levantar(loja.chapa, j)
	checar(c.motivo_nao_vender() == "venda_essencial", "a chapa principal não pode ser vendida")
	j.soltar_item()
	var modulo := _peca_em(loja, "balcao", 1.1)
	c.levantar(modulo, j)
	checar(c.motivo_nao_vender() == "venda_tem_coisa_em_cima", "balcão com a caixa em cima não vende")
	j.soltar_item()
	# negociar: fecha acima da venda rápida aceitando a proposta dele
	var outra := _peca_em(loja, "mesa", 3.9)
	c.levantar(outra, j)
	j.vender()
	tela = loja._tela_aberta as TelaVenda
	tela._chamar_comprador()
	var oferta := tela.negociacao.oferta
	dinheiro = Jogo.dinheiro
	tela._aceitar()
	await _esperar(0.05)
	checar(is_equal_approx(Jogo.dinheiro, dinheiro + oferta) and j.mao_vazia(), "negociação: aceitou a proposta (%s)" % oferta)
	# comprador que desiste: no mesmo dia só sobra a venda rápida
	var m2 := _peca_em(loja, "mesa_computador", 4.6)
	loja.layout["pecas"].append({"id": "geladeira", "pos": [-3.0, 0, -4.0]})
	var g2 := loja.colocar_peca(loja.layout["pecas"][-1])
	c.levantar(g2, j)
	checar(c.motivo_nao_vender() == "", "segunda geladeira pode ser vendida")
	j.vender()
	tela = loja._tela_aberta as TelaVenda
	tela._chamar_comprador()
	while tela.negociacao.estado == "aberta":
		tela.propor(99999.0)
	checar(int(g2.get_meta("comprador_desistiu", -1)) == Jogo.dia and not j.mao_vazia(), "comprador foi embora; o móvel continua na mão")
	loja.fechar_tela()
	j.soltar_item()
	checar(m2 != null, "computador continua")
	loja.queue_free()
	Jogo.layout = {}
	await _esperar(0.1)


func _teste_catalogo() -> void:
	print("Catálogo de móveis e decoração")
	var loja := _nova_loja()
	await _esperar(0.1)
	# cubas de ingredientes: o volume acompanha o estoque
	checar(EstacaoIngredientes.pecas_visiveis(0, 20) == 0 and EstacaoIngredientes.pecas_visiveis(1, 20) == 1
		and EstacaoIngredientes.pecas_visiveis(10, 20) == 4 and EstacaoIngredientes.pecas_visiveis(20, 20) == 8,
		"cuba: vazia 0, acabando 1, metade 4, cheia 8 peças")
	var est := loja.bancada.estacao
	checar(est != null and est._cubas.size() == 1 + Jogo.ingredientes_nas_cubas().size() and est._cubas.has("pao")
		and not est._cubas.has("carne") and not est._cubas.has("bacon"), "bancada tem uma cuba por ingrediente liberado (sem a carne)")
	Jogo.estoque_estacao["queijo"] = 20
	Eventos.estoque_mudou.emit()
	var cheio := int(est._cubas["queijo"]["n"])
	Jogo.estoque_estacao["queijo"] = 0
	Eventos.estoque_mudou.emit()
	checar(cheio == 8 and int(est._cubas["queijo"]["n"]) == 0, "cuba do queijo esvazia quando o estoque acaba")
	var fora := true
	for no in loja.bancada.visual.find_children("potinho*", "", true, false):
		fora = fora and not (no as Node3D).visible
	checar(fora, "potinhos coloridos do modelo escondidos")
	# comida do KayKit (teste do Diego): troca nos dois sentidos e a carne tem os três pontos
	var antes_kk := Visuais.comida_kaykit
	for kk in [true, false]:
		Visuais.comida_kaykit = kk
		var ok := true
		for ponto in ["cru", "", "queimado"]:
			var no := Visuais.carne(ponto, Chapa.TAMANHO_CARNE, Chapa.COR_CRUA, Chapa.COR_PRONTA, Chapa.COR_QUEIMADA)
			ok = ok and no.name != "Placeholder" and not no.find_children("*", "MeshInstance3D", true, false).is_empty()
			no.free()
		var pao := Visuais.modelo("produto", "pao_cima", Jogo.ramo, Vector3.ONE * 0.1)
		ok = ok and pao.name != "Placeholder" and Vitrine.caixa_de(pao).size.x < 0.5
		pao.free()
		checar(ok, "comida %s: carne crua/pronta/queimada e pão no tamanho certo" % ("KayKit" if kk else "da Marin"))
	Visuais.comida_kaykit = antes_kk
	# tela do computador: cards com foto, filtro por grupo, detalhe e encomendar
	Jogo.dinheiro = 100.0
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "moveis"
	loja.abrir_tela(pc)
	await _esperar(0.1)
	var a_venda := TelaComputador.pecas_do_grupo("tudo")
	checar(pc._cards.size() == a_venda.size() and a_venda.size() > 40, "catálogo mostra um card por peça à venda (%d)" % a_venda.size())
	checar(pc.find_child("Card_mesa", true, false) != null, "card da mesa existe")
	pc._filtrar("cozinha")
	checar(pc._cards.keys().all(func(i): return str(Dados.peca(i).get("grupo", "")) == "cozinha"), "filtro cozinha só mostra cozinha")
	checar(pc.find_child("Card_lixeira", true, false) != null, "card recriado com o mesmo nome depois de filtrar")
	pc._escolher("lixeira")
	checar(pc._det_nome.text == loja.construcao.nome_peca("lixeira") and pc._det_comprar.visible, "detalhe mostra a peça escolhida")
	await _esperar(0.05)
	checar(not pc._det_comprar.disabled, "dá pra comprar com dinheiro")
	pc._encomendar("lixeira")
	checar(Jogo.encomendas.has("lixeira") and is_equal_approx(Jogo.dinheiro, 100.0 - float(Dados.peca("lixeira")["preco"])), "encomendar pelo card")
	pc._escolher("chapa_grande")
	await _esperar(0.05)
	checar(pc._det_comprar.disabled, "sem dinheiro o botão desliga e diz quanto falta")
	loja.fechar_tela()
	Jogo.encomendas.clear()
	var pecas: Dictionary = Dados.construcao["pecas"]
	var sem_modelo: Array = []
	var sem_nome: Array = []
	var quebradas: Array = []
	var n := 0
	for id in pecas:
		if not pecas[id].has("preco"):
			continue
		n += 1
		if not Visuais.existe(str(pecas[id].get("categoria", "loja")), str(pecas[id].get("modelo", id)), Jogo.ramo):
			sem_modelo.append(id)
		if Dados.t("peca_" + id) == "peca_" + id:
			sem_nome.append(id)
		var obj := loja.colocar_peca({"id": id, "pos": [0, 0, 20], "giro": 0})  # longe, na rua
		if obj == null or obj.visual == null or obj.visual.name == "Placeholder":
			quebradas.append(id)
		if obj != null:
			loja.pecas.erase(obj)
			obj.queue_free()
	checar(n >= 50, "catálogo com %d peças à venda" % n)
	checar(sem_modelo.is_empty(), "toda peça à venda tem modelo %s" % [sem_modelo])
	checar(sem_nome.is_empty(), "toda peça à venda tem nome %s" % [sem_nome])
	checar(quebradas.is_empty(), "toda peça monta na loja %s" % [quebradas])
	await _esperar(0.1)
	# quadro: vai pra parede mais perto, de costas pra ela, e sobe
	var c := loja.construcao
	var j := loja.jogador
	j.global_position = Vector3(-5.0, 0.05, 2.0)
	j.rotation.y = PI / 2.0  # olhando pra parede da esquerda (-X)
	c.pegar_novo("quadro_hamburguer", j)
	var xf := c._pose_desejada(j)
	var r := loja.retangulo_lote()
	checar(absf(xf.origin.x - (r.position.x + 0.04)) < 0.02 and is_equal_approx(xf.basis.get_euler().y, PI / 2.0),
		"quadro encosta na parede, virado pra dentro (%.2f, %.0f°)" % [xf.origin.x, rad_to_deg(xf.basis.get_euler().y)])
	checar(c.validar(xf) == "", "quadro na parede: pode colocar (%s)" % c.validar(xf))
	c.cancelar()
	j.esvaziar_mao()
	var q := loja.colocar_peca({"id": "quadro_hamburguer", "pos": [0, 0, 20], "giro": 0})
	checar(q.visual.position.y > 1.0, "quadro fica pendurado (%.1f m)" % q.visual.position.y)
	# tapete: dá pra pôr debaixo da mesa, e não bloqueia o caminho
	var mesa: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "mesa":
			mesa = o
	if mesa != null:
		c.pegar_novo("tapete", j)
		var em_baixo := Transform3D(Basis(), Vector3(mesa.global_position.x, 0, mesa.global_position.z))
		j.global_position = mesa.global_position + Vector3(1.5, 0.05, 0)
		checar(c.validar(em_baixo) == "", "tapete vai debaixo da mesa (%s)" % c.validar(em_baixo))
		c.cancelar()
		j.esvaziar_mao()
	var t := loja.colocar_peca({"id": "tapete", "pos": [0, 0, 20], "giro": 0})
	checar(not t.bloqueia and t.collision_layer & 1 == 0, "tapete não bloqueia nem trava o jogador")
	var lum := loja.colocar_peca({"id": "luminaria_chao", "pos": [0, 0, 20], "giro": 0})
	checar(not lum.find_children("*", "OmniLight3D", false, false).is_empty(), "luminária acende")
	loja.queue_free()
	await _esperar(0.1)


func _teste_progressao() -> void:
	print("Nível, XP e desbloqueios")
	Jogo.novo_jogo("mina")
	checar(Jogo.nivel == 1 and Jogo.xp == 0 and not Jogo.liberados.has("bacon") and Jogo.liberados.has("batata"),
		"começa no nível 1 só com o básico (sem bacon)")
	var disp := Jogo.receitas_disponiveis()
	disp.sort()
	checar(disp == ["burger", "x_burger", "x_salada"], "cardápio do começo: burger, x-burger e x-salada %s" % [disp])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var so_basico := true
	for i in 60:
		var g := Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, true, Jogo.receitas_disponiveis())
		so_basico = so_basico and disp.has(g.receita)
	checar(so_basico, "cliente só pede o que a loja consegue fazer")
	checar(Jogo.nivel_de_xp(299) == 1 and Jogo.nivel_de_xp(300) == 2 and Jogo.nivel_de_xp(15000) == 10
		and Jogo.nivel_de_xp(999999) == 10, "tabela de níveis da Marin (300 = nível 2, 15000 = nível 10)")
	Jogo.registrar_atendimento(4.0)
	checar(Jogo.xp == 40, "cliente nota 4 dá 40 XP (%d)" % Jogo.xp)
	checar(Jogo.situacao("ingrediente", "bacon") == "bloqueado", "bacon bloqueado no nível 1")
	var subiu: Array = []
	var ao_subir := func(n): subiu.append(n)
	Eventos.nivel_subiu.connect(ao_subir)
	Jogo.ganhar_xp(260)
	Eventos.nivel_subiu.disconnect(ao_subir)
	checar(Jogo.nivel == 2 and subiu == [2], "300 XP: sobe pro nível 2 e avisa")
	checar(Jogo.situacao("ingrediente", "bacon") == "a_venda", "no nível 2 o bacon fica à venda")
	Jogo.dinheiro = 10.0
	checar(not Jogo.desbloquear("ingrediente", "bacon") and not Jogo.liberados.has("bacon"), "sem dinheiro não libera")
	Jogo.dinheiro = 500.0
	checar(Jogo.desbloquear("ingrediente", "bacon") and is_equal_approx(Jogo.dinheiro, 420.0)
		and Jogo.receita_disponivel("x_bacon"), "libera o bacon por R$ 80 e entra o X-Bacon")
	checar(not Jogo.desbloquear("ingrediente", "bacon"), "não compra duas vezes")
	Jogo.ganhar_xp(15000)
	checar(Jogo.nivel == 10 and Jogo.situacao("ingrediente", "frango") == "a_venda"
		and Jogo.movel_liberado("fritadeira_dupla"), "nível 10: frango à venda e fritadeira dupla no catálogo")
	# cubas: 6 vagas (o pão fica no cesto); com mais ingredientes, falta cuba até comprar as M
	Jogo.dinheiro = 99999.0
	for ing in ["cebola", "picles", "ovo", "presunto", "ketchup", "mostarda"]:
		Jogo.desbloquear("ingrediente", ing)
	checar(Jogo.ingredientes_nas_cubas().size() == 6 and Jogo.sem_cuba() == ["picles", "ovo", "presunto"],
		"6 cubas: picles, ovo e presunto ficam sem lugar %s" % [Jogo.sem_cuba()])
	checar(not Jogo.receita_disponivel("x_egg") and Jogo.receita_disponivel("x_cebola") and Jogo.ingredientes_em_uso().has("ketchup"),
		"sem cuba não sai X-Egg; molho não precisa de cuba")
	Jogo.desbloquear("equipamento", "cubas_m")
	checar(Jogo.ingredientes_nas_cubas().size() == 9 and Jogo.sem_cuba().is_empty() and Jogo.receita_disponivel("x_egg"),
		"cubas M: 9 vagas, todo mundo cabe")
	# equipamentos mudam o jogo
	checar(Jogo.efeito("gorjeta_mult", 1.0) == 1.0 and Jogo.capacidade_estacao() == 20, "sem melhoria: gorjeta normal, cuba de 20")
	Jogo.desbloquear("equipamento", "jarrinha_gorjeta")
	Jogo.desbloquear("equipamento", "cubas_refrigerada")
	Jogo.desbloquear("equipamento", "faca_aco")
	checar(Jogo.efeito("gorjeta_mult", 1.0) == 1.25 and Jogo.capacidade_estacao() == 30 and Jogo.efeito("velocidade_corte", 1.0) == 1.3,
		"jarrinha +25% gorjeta, refrigeradas guardam 30, faca 30% mais rápida")
	checar(Jogo.efeito("cubas", 6) == 9, "cubas: vale a maior (9)")
	# meta do dia e XP do fechamento
	Jogo.nivel = 1
	checar(Jogo.meta_do_dia() == 6, "meta do nível 1: 6 clientes")
	Jogo.nivel = Jogo.nivel_de_xp(Jogo.xp)
	Jogo.registro["atendidos"] = 0
	var sem_meta := Jogo.xp_do_fechamento()
	Jogo.registro["atendidos"] = 99
	checar(sem_meta == 25 and Jogo.xp_do_fechamento() == 75, "fechar o dia: 25 XP, +50 com a meta")
	# save guarda tudo; save antigo continua com o bacon
	var d := Jogo.para_dict()
	var xp_antes := Jogo.xp
	var lib_antes := Jogo.liberados.duplicate()
	Jogo.de_dict(d)
	checar(Jogo.xp == xp_antes and Jogo.liberados == lib_antes and Jogo.equipamentos.has("cubas_m"), "save guarda XP, ingredientes e melhorias")
	d.erase("liberados")
	d.erase("equipamentos")
	d.erase("xp")
	Jogo.de_dict(d)
	checar(Jogo.liberados.has("bacon") and Jogo.nivel == 1 and Jogo.equipamentos == ["cubas_p"], "save de antes da progressão mantém o bacon")
	# na loja: aba Melhorias, liberar pelo card, tela de desbloqueio e cubas remontadas
	var loja := _nova_loja()
	Jogo.ganhar_xp(300)
	Jogo.dinheiro = 200.0
	await _esperar(0.1)
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "melhorias"
	loja.abrir_tela(pc)
	await _esperar(0.1)
	var card_bacon := pc.find_child("Melhoria_bacon", true, false)
	var card_cebola := pc.find_child("Melhoria_cebola", true, false)
	checar(card_bacon != null and card_bacon.find_child("Liberar", true, false) != null
		and card_cebola != null and card_cebola.find_child("Liberar", true, false) == null,
		"melhorias: bacon com botão de liberar, cebola com cadeado")
	(card_bacon.find_child("Liberar", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	var tela := loja._tela_aberta
	checar(tela is TelaDesbloqueio and Jogo.liberados.has("bacon"), "liberar abre \"Novo ingrediente desbloqueado!\"")
	checar(loja.bancada.estacao._cubas.has("bacon"), "a cuba do bacon aparece na bancada")
	checar(TelaDesbloqueio.receitas_com("bacon") == ["x_bacon"], "a tela conta que entrou o X-Bacon")
	(tela.find_child("Legal", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	checar(loja._tela_aberta is TelaComputador and (loja._tela_aberta as TelaComputador)._aba == "melhorias", "\"Legal!\" volta pro computador")
	loja.fechar_tela()
	# molho vira bisnaga, e caída quando acaba
	Jogo.ganhar_xp(1500)
	Jogo.dinheiro = 999.0
	Jogo.desbloquear("ingrediente", "ketchup")
	checar(loja.bancada._bisnagas.has("ketchup") and not loja.bancada.estacao._cubas.has("ketchup"), "ketchup em bisnaga, fora das cubas")
	Jogo.estoque_estacao["ketchup"] = 0
	Eventos.estoque_mudou.emit()
	checar(is_equal_approx((loja.bancada._bisnagas["ketchup"] as Node3D).rotation.z, PI / 2.0), "bisnaga vazia fica caída")
	var lanche := LancheVisual.criar(["pao", "carne", "ketchup", "ovo", "picles"], Jogo.ramo, true)
	checar(lanche.get_child_count() == 6, "lanche com molho, ovo e picles monta a pilha")
	lanche.free()
	# chapa grande do catálogo: só a partir do nível 5, e com 6 lugares sem encostar
	Jogo.nivel = 4
	checar(not Jogo.movel_liberado("chapa_grande") and not loja.entregas.encomendar("chapa_grande"), "chapa grande travada antes do nível 5")
	Jogo.nivel = Jogo.nivel_de_xp(Jogo.xp)
	var ch := loja.colocar_peca({"id": "chapa_grande", "pos": [0, 0, 20], "giro": 0}) as Chapa
	Jogo.estoque_estacao["carne"] = 10
	for i in 6:
		ch.colocar_carne()
	var perto := 9.0
	for a in ch.carnes:
		for b in ch.carnes:
			if a != b:
				perto = minf(perto, ch._posicao_lugar(a["lugar"]).distance_to(ch._posicao_lugar(b["lugar"])))
	checar(ch.lugares() == 6 and ch.carnes.size() == 6 and perto >= 0.18 and loja.chapa.lugares() == 4,
		"chapa grande: 6 carnes sem encostar (%.2f m); a normal continua com 4" % perto)
	loja.queue_free()
	await _esperar(0.1)


func _teste_vinhetas() -> void:
	print("Vinhetas, avisos e janelas")
	var loja := _nova_loja()
	await _esperar(0.1)
	var hud: Hud = loja.hud
	loja.abrir_loja()
	await _esperar(0.05)
	checar(hud.vinheta_atual != null and hud.vinheta_atual.id == "abrir", "abrir a loja mostra a vinheta do dia")
	Jogo.ganhar_xp(300)
	Jogo.ganhar_xp(500)
	checar(hud._fila_vinhetas.size() == 2 and hud.vinheta_atual.id == "abrir", "vinhetas esperam na fila, uma por vez")
	for i in Jogo.meta_do_dia():
		Jogo.registrar_atendimento(4.0)
	checar(hud._fila_vinhetas.any(func(v): return v.id == "meta") and hud._fila_vinhetas.any(func(v): return v.id == "primeiro"),
		"bater a meta e o primeiro cliente viram vinheta")
	await _esperar(Vinheta.TEMPO_NA_TELA + 1.0)
	checar(hud.vinheta_atual != null and hud.vinheta_atual.id != "abrir", "quando uma sai, entra a próxima")
	Eventos.avisar("teste", "bom")
	await _esperar(0.05)
	var cartao := hud._avisos.get_child(hud._avisos.get_child_count() - 1)
	checar(cartao.name.begins_with("Aviso") and cartao is PanelContainer, "aviso vira cartãozinho")
	for i in 6:
		Eventos.avisar("muitos %d" % i, "info")
	await _esperar(0.05)
	checar(hud._avisos.get_child_count() <= 4, "no máximo 4 avisos na tela")
	# janela: abre com pop, fecha encolhendo e só então devolve o jogo
	loja.abrir_computador()
	await _esperar(0.4)
	var pc := loja._tela_aberta as TelaComputador
	checar(pc.painel.scale.is_equal_approx(Vector2.ONE), "janela termina a entrada no tamanho certo")
	pc.fechar()
	checar(loja._tela_aberta == pc and loja.jogador.bloqueado, "fechando: espera a animação")
	await _esperar(0.45)
	checar(loja._tela_aberta == null and not loja.jogador.bloqueado, "fechou: jogador solto")
	loja.queue_free()
	await _esperar(0.1)
