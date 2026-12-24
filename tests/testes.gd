extends Node
## Testes do Claude. Rodar: godot --headless res://tests/testes.tscn
## Só alguns: ... res://tests/testes.tscn -- so=_teste_vista_cima,_teste_moto
## Sai com código 0 se tudo passou, 1 se algo falhou.

var _falhas := 0
var _total := 0


func _ready() -> void:
	# um save por processo: duas suítes rodando juntas não podem sobrescrever o save uma da outra
	Jogo.caminho_save = "user://save_teste_%d.json" % OS.get_process_id()
	# os testes antigos são do cliente em pé (paga no balcão); a mesa tem o teste dela (_teste_mesa)
	Dados.config["comer_na_mesa"] = false
	Dados.config["tutorial"] = false  # o tutorial tem o teste dele (_teste_tutorial_e_demo)
	Dados.config["cartao_receita_nova"] = false  # o cartão "Receita nova!" tem o teste dele (_teste_mecanicas_cozinha)
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}  # a cidade tem o teste dela (_teste_cidade): sem ela, a loja monta rápido
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("so="):
			for nome in arg.substr(3).split(","):
				await call(nome)
			_acabar()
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
	await _teste_equipe_nova()
	await _teste_ferramentas()
	await _teste_zelador_ferramentas()
	await _teste_cozinha()
	_testes_negociacao()
	await _teste_vender_movel()
	await _teste_catalogo()
	await _teste_em_cima()
	await _teste_mesa()
	await _teste_progressao()
	await _teste_vinhetas()
	await _teste_reforma_e_charme()
	await _teste_coracoes()
	await _teste_clientes_fixos()
	await _teste_tutorial_e_demo()
	await _teste_pizza()
	await _teste_bancada_e_receitas()
	_teste_coberturas_novas()
	await _teste_mecanicas_cozinha()
	await _teste_telas_cabem()
	await _teste_mira()
	await _teste_pratos_novos()
	await _teste_cidade()
	await _teste_pilha_caixas()
	await _teste_delivery()
	await _teste_dia_especial()
	await _teste_especial_e_fluxo()
	_teste_carreira()
	await _teste_decoracao_local()
	await _teste_bandeja_solta()
	await _teste_obra()
	await _teste_modo_obra()
	await _teste_andar2()
	await _teste_moto()
	await _teste_vista_cima()
	await _teste_vista_estacoes()
	_teste_bairro_regras()
	_teste_bairro_mes()
	await _teste_bairro_na_loja()
	await _teste_turma()
	_teste_lousa()
	await _teste_save_seguro()
	await _teste_achados_do_qa()
	var faltando: Array = Visuais.faltando.keys()
	faltando.sort()
	print("\nVisuais faltando (%d):\n  %s" % [faltando.size(), "\n  ".join(faltando)])
	_acabar()


func _acabar() -> void:
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	for c in [Jogo.caminho_save, Jogo.copia_do_save()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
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
	checar(nota_balcao.global_position.y > Loja.ALTURA_BALCAO - 0.05 and nota_balcao.global_position.distance_to(c.global_position) < 2.5,
		"o dinheiro fica no tampo do balcão, na frente do cliente")
	checar(is_equal_approx(Jogo.dinheiro, antes), "dinheiro no balcão ainda não é do caixa")
	checar(loja.caixa.acao(loja.jogador) == Dados.t("acao_caderninho"), "caixa sem dinheiro na mão: só o caderninho")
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
	if loja.hora_da_limpeza:  # sobrou sujeira/louça: a loja espera o jogador limpar e fechar a porta
		checar(loja.porta.acao(loja.jogador) == Dados.t("acao_encerrar_dia"), "loja vazia com sujeira: a porta encerra o dia")
		loja.porta.interagir(loja.jogador)
		await _esperar(0.5)
	checar(Jogo.fase == "balanco", "dia termina e mostra balanço depois que todos saem")
	var tela := loja._tela_aberta as TelaBalanco
	checar(tela != null, "tela de balanço aberta")
	if tela != null:
		var dia := Jogo.dia
		tela._on_proximo()
		if loja._tela_aberta is TelaLousa:  # do dia 2 em diante, a lousa de amanhã vem depois das contas
			(loja._tela_aberta as TelaLousa)._on_abrir()
		await _esperar(1.3)  # o toldo da transição fecha e o dia vira por trás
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
	_por_fogao(loja)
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
	var dia_antes := Jogo.dia
	var loja := _nova_loja()
	Jogo.dia = 10  # loja cheia de verdade: os primeiros dias são calmos de propósito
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
	Jogo.dia = dia_antes
	var frac := float(grudados) / maxf(1.0, amostras)
	checar(amostras > 50, "loja ficou cheia de clientes (%d pares medidos)" % amostras)
	checar(frac < 0.003, "clientes quase nunca ficam um dentro do outro (%.1f%%)" % (frac * 100.0))
	checar(loja.clientes.size() < 30, "ninguém ficou travado acumulando")
	loja.queue_free()
	await _esperar(0.1)


## Mira a câmera do jogador num ponto (gira o corpo e inclina a cabeça).
func _mirar(j: Jogador, alvo: Vector3) -> void:
	var olho := j.camera.global_position
	var d := alvo - olho
	j.rotation.y = atan2(-d.x, -d.z)
	j.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	j._pitch = j.camera.rotation.x


func _teste_em_cima() -> void:
	print("Em cima de mesa e balcão (grade estilo The Sims)")
	var loja := _nova_loja()
	await _esperar(0.1)
	var c := loja.construcao
	var j := loja.jogador
	var mesa := _peca_em(loja, "mesa", 3.3)
	var g := Superficie.grade(mesa)
	checar(int(g["nx"]) == 3 and int(g["nz"]) == 3, "mesa de 1,10 m vira grade 3 × 3 de 0,30 m")
	checar(Superficie.celulas_do_item(Vector2(0.14, 0.1), 0) == Vector2i.ONE, "saleiro ocupa 1 quadrado")
	checar(Superficie.celulas_do_item(Vector2(0.6, 0.3), 0) == Vector2i(2, 1) and Superficie.celulas_do_item(Vector2(0.6, 0.3), 1) == Vector2i(1, 2),
		"girou 90°: largura e profundidade trocam")
	var borda := Superficie.encaixar(mesa, mesa.to_global(Vector3(0.6, 0.76, 0)), Vector2(0.6, 0.3), 0)
	checar(borda["ok"] and int(borda["i"]) == 1, "perto da borda o item anda pra dentro pra caber")
	var meio := Superficie.encaixar(mesa, mesa.to_global(Vector3(0.05, 0.76, 0.02)), Vector2(0.14, 0.1), 0)
	checar(mesa.to_local(meio["pos"]).distance_to(Vector3(0, 0.76, 0)) < 0.01, "item fica centralizado no quadrado (não em qualquer lugar)")
	# pegar o saleiro da caixa e mirar no meio da mesa
	j.global_position = mesa.global_position + Vector3(0, 0.05, -1.4)  # pelo lado sem cadeira
	await _esperar(0.05)
	checar(c.pegar_novo("saleiro_pimenteiro", j), "pegou o saleiro")
	_mirar(j, mesa.global_position + Vector3(0, 0.76, 0))
	await get_tree().physics_frame
	c.atualizar(j, 0.0, true)
	checar(c.superficie_alvo == mesa and c.motivo == "" and absf(c.transform_alvo.origin.y - 0.76) < 0.01,
		"mirando a mesa: o saleiro vai pro tampo (%s, %s, alvo %s, mesa %s)" % [c.motivo, c.transform_alvo.origin,
			c.superficie_alvo.global_position if c.superficie_alvo != null else null, mesa.global_position])
	checar(c._grade != null and c._grade.visible and c._grade.get_child_count() == 9, "aparecem os quadradinhos da mesa")
	checar(c.colocar(j), "pôs o saleiro na mesa")
	var saleiro: ObjetoLoja = loja.pecas[-1]
	checar(saleiro.id_peca == "saleiro_pimenteiro" and absf(float(loja.layout["pecas"][-1]["pos"][1]) - 0.76) < 0.01,
		"saleiro vai pro save com a altura da mesa")
	checar(c._grade == null or not c._grade.visible, "soltou: a grade some")
	# no mesmo quadrado não cabe outro
	c.pegar_novo("porta_guardanapo", j)
	_mirar(j, mesa.global_position + Vector3(0, 0.76, 0))
	await get_tree().physics_frame
	c.atualizar(j, 0.0, true)
	checar(c.motivo == "motivo_ocupado", "um item por quadrado (%s)" % c.motivo)
	_mirar(j, mesa.global_position + Vector3(-0.3, 0.76, 0.3))
	await get_tree().physics_frame
	c.atualizar(j, 0.0, true)
	checar(c.motivo == "" and c.colocar(j), "no quadrado do lado cabe")
	# mira fora de mesa: não dá
	c.pegar_novo("vaso_seco", j)
	_mirar(j, j.global_position + Vector3(0, 0, -1.2))
	await get_tree().physics_frame
	c.atualizar(j, 0.0, true)
	checar(c.motivo == "motivo_superficie", "mirando o chão: precisa de mesa, balcão ou bancada (%s)" % c.motivo)
	j.soltar_item()
	# grande demais pro tampo
	c.pegar_novo("vitrine_curva", j)
	_mirar(j, mesa.global_position + Vector3(0, 0.76, 0))
	await get_tree().physics_frame
	c.atualizar(j, 0.0, true)
	checar(c.motivo == "motivo_nao_cabe", "vitrine de 1 m não cabe na mesa de 3 quadrados (%s)" % c.motivo)
	j.soltar_item()
	# levantar a mesa leva o que está em cima
	j.global_position = mesa.global_position + Vector3(0, 0.05, -1.6)
	checar(c.levantar(mesa, j) and c.apoiados.has(saleiro), "levantar a mesa leva o saleiro junto")
	c.cancelar()
	j.esvaziar_mao()
	# a caixa registradora ocupa quadrados do balcão
	var modulo := _peca_em(loja, "balcao", 1.1)
	var ocup := Superficie.ocupadas(loja, modulo)
	checar(not ocup.is_empty(), "caixa registradora ocupa quadrados do balcão (%d)" % ocup.size())
	loja.queue_free()
	await _esperar(0.1)


func _teste_mesa() -> void:
	print("Comer na mesa: prato do pedido, louça suja e recolher")
	Dados.config["comer_na_mesa"] = true
	var tempo_antes = Dados.config.get("tempo_comer_segundos", 14.0)
	Dados.config["tempo_comer_segundos"] = 3.0
	var loja := _nova_loja()
	await _esperar(0.1)
	var mesa := _peca_em(loja, "mesa", 3.3)
	checar(mesa.visual.find_child("Sphere", true, false) == null, "mesa sem comida de enfeite")
	var cadeiras := loja.pecas.filter(func(o): return o.id_peca == "cadeira_madeira")
	checar(cadeiras.size() >= 4 and loja.mesa_do_lugar(loja.lugares_de(cadeiras[0])[0]) != null, "cadeiras do lado das mesas")
	Engine.time_scale = 8.0
	loja.porta.interagir(loja.jogador)
	var c: Cliente = null
	for i in 80:
		await _esperar(0.25)
		c = loja.cliente_aguardando_anotacao()
		if c != null:
			break
	checar(c != null, "cliente chega no balcão")
	if c == null:
		Engine.time_scale = 1.0
		loja.queue_free()
		return
	c.interagir(loja.jogador)
	checar(not c.assento.is_empty(), "anotou: o cliente reserva uma cadeira com mesa")
	for i in 60:
		await _esperar(0.25)
		if c.sentado:
			break
	await _esperar(0.5)  # termina de se ajeitar na cadeira
	checar(c.sentado and Vector2(c.global_position.x - c.assento["pos"].x, c.global_position.z - c.assento["pos"].z).length() < 0.6,
		"vai pra mesa e espera sentado (sentado %s, em %s, lugar %s, rota %s)" % [c.sentado, c.global_position, c.assento.get("pos"), c._rota])
	Engine.time_scale = 1.0
	var mesa_dele: ObjetoLoja = c.assento["mesa"]
	checar(loja.cliente_esperando_na_mesa(mesa_dele) == c, "mirando a mesa dele com o lanche: é dele")
	var lanche := {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo("lanchonete"))}
	if c.pedido.fritas:
		lanche["fritas"] = "ponto"
	if c.pedido.bebida != "":
		lanche["bebida"] = c.pedido.bebida
	loja.jogador.segurar(lanche)
	checar(c.acao(loja.jogador) == Dados.t("acao_por_na_mesa", {"n": c.numero}), "ação: pôr na mesa")
	c.interagir(loja.jogador)
	checar(c.estado == "comendo" and is_instance_valid(c.prato), "o prato do pedido vai pra mesa e ele come")
	var ms := c._corpo_sentado
	var ap_s: AnimationPlayer = null if ms == null else ms.find_children("*", "AnimationPlayer", true, false)[0]
	checar(ms != null and ms.visible and not c._corpo.visible and ap_s.is_playing() and ap_s.current_animation == "comendo"
		and ms.position.is_equal_approx(Cliente.posicao_sentado(ms, c._modelo_id, float(c.assento["altura"]), float(c.assento["fundo"]))),
		"modelo sentado da Marin, em cima do assento, animação comendo")
	var p: PratoNaMesa = c.prato
	var local := mesa_dele.to_local(p.global_position)
	checar(absf(local.y - mesa_dele.tamanho.y) < 0.01 and absf(local.x) < mesa_dele.tamanho.x / 2.0 and absf(local.z) < mesa_dele.tamanho.z / 2.0,
		"o prato fica no tampo da mesa")
	checar(loja.dinheiros.is_empty(), "ainda não pagou (paga quando termina)")
	checar(not Superficie.ocupadas(loja, mesa_dele).is_empty(), "o prato ocupa quadrados da mesa")
	await _esperar(3.6)
	checar(is_instance_valid(p) and p.sujo, "comeu: sobra a louça suja")
	checar(c.estado == "saindo" and c.assento.is_empty(), "levanta e vai embora, cadeira livre")
	checar(c._corpo.visible and (ms == null or not ms.visible), "levantou: volta o corpo de andar")
	checar(loja.dinheiros.size() == 1 and absf(mesa_dele.to_local(loja.dinheiros[0].global_position).y - mesa_dele.tamanho.y) < 0.01,
		"deixa o dinheiro na mesa")
	checar(p.acao(loja.jogador) == Dados.t("acao_recolher_louca"), "louça suja: recolher")
	var suj := loja.quantidade_sujeira()
	p.interagir(loja.jogador)
	await _esperar(0.05)
	checar(loja.pratos_na_mesa.is_empty() and loja.quantidade_sujeira() == suj - 1, "um clique e a louça vai pra cozinha")
	Dados.config["tempo_comer_segundos"] = tempo_antes
	Dados.config["comer_na_mesa"] = false
	loja.queue_free()
	await _esperar(0.1)


## Caixa das malhas do visual no espaço da peça (a escala e o "elevar" já aplicados).
func _aabb_visual(visual: Node3D) -> AABB:
	var dono := visual.get_parent() as Node3D
	var caixa := AABB()
	var primeira := true
	for mi in visual.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := dono.global_transform.affine_inverse() * m.global_transform
		var a := xf * m.mesh.get_aabb()
		caixa = a if primeira else caixa.merge(a)
		primeira = false
	return caixa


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
	var mesa := _peca_em(loja, "mesa", 3.3)
	# mirar na mesa acha o "Mover"
	j.global_position = Vector3(3.3, 0.05, 1.6)
	j.rotation.y = PI  # olhando pra +Z
	j.olhar(Vector2(0, 160), 0.0025)  # olha um pouco pra baixo
	await _esperar(0.15)
	checar(j.alvo_mover != null and j.acao_mover.begins_with(Dados.t("peca_mesa").substr(0, 0)) and j.acao_mover != "",
		"mirando na mesa aparece a ação de mover (%s)" % j.acao_mover)
	checar(c.acao_levantar(_peca_em(loja, "geladeira", -3.92)) != "", "geladeira é móvel")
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
	var outra := _peca_em(loja, "mesa", 3.3)
	for o in loja.pecas:
		if o.id_peca == "mesa" and o != mesa:
			outra = o
	j.global_position = outra.global_position + Vector3(0.3, 0.05, -2.0)  # perto (de longe não monta)
	checar(c.validar(Transform3D(Basis(), outra.global_position + Vector3(0.3, 0, 0))) == "motivo_ocupado",
		"em cima de outra mesa: não cabe")
	j.global_position = Vector3(0, 0.05, 4.3)
	checar(c.validar(Transform3D(Basis(), Vector3(0, 0, 6.3))) == "motivo_porta", "na frente da porta: não pode")
	checar(c.validar(Transform3D(Basis(), Vector3(-4.4, 0, 3))) == "motivo_fora", "atravessando a parede: fora da loja")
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
	j.global_position = Vector3(-2.74, 0.05, -2.4)
	checar(c.validar(Transform3D(Basis(Vector3.UP, PI), Vector3(-2.74, 0, -3.6))) == "",
		"chapa de frente pra parede: pode (o caminho não trava a construção)")
	j.soltar_item()
	# balcão leva a caixa registradora junto
	var modulo := _peca_em(loja, "balcao", 1.1)
	j.global_position = Vector3(0, 0.05, -3.0)
	checar(c.levantar(modulo, j) and c.apoiados.has(loja.caixa), "levantar o balcão leva o que está em cima")
	c.transform_alvo = Transform3D(Basis(), Vector3(1.1, 0, -0.5))
	checar(c.colocar(j), "coloca o balcão mais pra trás")
	checar(loja.caixa.global_position.distance_to(Vector3(1.3, Loja.ALTURA_BALCAO, -0.5)) < 0.01, "a caixa registradora foi junto")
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
	var soltos := get_tree().get_nodes_in_group(ItemSolto.GRUPO)
	checar(j.mao_vazia() and soltos.size() == 1, "soltar larga os palitos (no chão ou na bancada)")
	(soltos[0] as ItemSolto).interagir(j)
	checar(j.segura("batata_palito"), "pega os palitos de volta")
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
	checar(est != null and est.itens == ["coxinha", "pastel", "hot_dog"], "estufa expõe coxinha, pastel e hot dog")
	checar(doces != null and doces.itens.has("cupcake") and doces.itens.has("donut"), "vitrine de doces com cupcake e donut")
	checar(freezer != null and freezer.itens == ["sorvete"], "freezer com sorvete")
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
	var hd := get_tree().get_nodes_in_group(ItemSolto.GRUPO).filter(func(n): return not n.is_queued_for_deletion())
	checar(j.mao_vazia() and hd.size() == 1, "solta o hot dog")
	(hd[0] as ItemSolto).interagir(j)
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


func _teste_ferramentas() -> void:
	print("Ferramentas: painel, liberar no nível, spray, pá, taco, bandeja, bloquinho, saco de lixo")
	var loja := _nova_loja()
	var j := loja.jogador
	var painel := loja.suporte_vassoura
	checar(painel._ganchos.size() == 3 and painel._ganchos.has("vassoura") and painel._ganchos.has("balde_esfregao"), "no começo o canto de limpeza tem a vassoura e o balde com pano")
	checar(painel._ganchos.has("bandeja_garcom") and painel._ganchos["bandeja_garcom"].get_parent() is PrateleiraCozinha, "a bandeja já vem com a loja, na prateleira da cozinha")
	checar(Jogo.situacao("equipamento", "spray_limpeza") == "bloqueado", "spray trancado no nível 1")
	Jogo.nivel = 5
	Jogo.dinheiro = 5000.0
	for id in ["pa_lixo", "bloquinho_pedido", "spray_limpeza", "taco_beisebol"]:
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
	var bj: ItemSolto = null
	for n in get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		if (n as ItemSolto).eh_bandeja():
			bj = n
	checar(j.mao_vazia() and bj != null and (bj.item["itens"] as Array).size() == 2, "soltar: a bandeja fica onde largou, com os lanches")
	bj.interagir(j)
	var quatro := j.lanche_da_bandeja(4, true)
	checar(int(quatro.get("numero", 0)) == 4 and (j.segurando["itens"] as Array).size() == 1, "o cliente #4 recebe o lanche dele")
	j.lanche_da_bandeja(3, true)
	for lp in prontos:
		if is_instance_valid(lp):
			lp.queue_free()
	j.soltar_item()
	checar(j.mao_vazia(), "bandeja vazia também fica onde largou")
	for n in get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		if (n as ItemSolto).eh_bandeja():
			n.free()
	loja.ferramenta_devolvida("bandeja")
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


## O fogão saiu do layout inicial (fica pra quando frango/linguiça liberarem): os testes dele o montam.
func _por_fogao(loja: Loja) -> void:
	if loja.fogao == null:
		loja.colocar_peca({"id": "fogao", "pos": [-2.75, 0, -3.5]})
		loja.reconstruir_navegacao()


func _teste_fogao_e_dupla() -> void:
	print("Fogão (frigideiras: frango e linguiça), fritadeira dupla e peixe")
	var loja := _nova_loja()
	_por_fogao(loja)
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
	var carne_solta := get_tree().get_nodes_in_group(ItemSolto.GRUPO).filter(func(n): return not n.is_queued_for_deletion())
	checar(j.mao_vazia() and carne_solta.size() == 1, "soltar larga a carne (dá pra pegar depois)")
	(carne_solta[0] as ItemSolto).interagir(j)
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
	var cozinha := Vector3(-0.77, 0, -2.85)
	checar(not loja.nav.livre(Vector3(0.5, 0, -1.8)), "parede da cozinha bloqueia")
	checar(loja.nav.livre(Vector3(3.0, 0, -1.8)), "a porta vai-e-vem deixa passar")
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
	var mesa := _peca_em(loja, "mesa", 3.3)
	var pecas_antes := loja.pecas.size()
	var layout_antes: int = loja.layout["pecas"].size()
	j.global_position = Vector3(3.3, 0.05, 1.6)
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
	var outra := _peca_em(loja, "mesa", 3.3)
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
	var m2 := _peca_em(loja, "mesa_computador", 2.4)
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
	var fora_de_medida: Array = []
	var duet := 0
	var n := 0
	for id in pecas:
		if not pecas[id].has("preco"):
			continue
		n += 1
		if not pecas[id].get("visual_proprio", false) \
				and not Visuais.existe(str(pecas[id].get("categoria", "loja")), str(pecas[id].get("modelo", id)), Jogo.ramo):  # a prateleira monta a dela até o Duet mandar
			sem_modelo.append(id)
		if Dados.t("peca_" + id) == "peca_" + id:
			sem_nome.append(id)
		var obj := loja.colocar_peca({"id": id, "pos": [0, 0, 20], "giro": 0})  # longe, na rua
		if obj == null or obj.visual == null or obj.visual.name == "Placeholder":
			quebradas.append(id)
		elif ["restaurantes", "padaria", "pizzaria", "bar"].has(pecas[id].get("categoria")):
			duet += 1
			# modelos do Duet (medida de adulto, encolhidos pela "escala"): a caixa de colisão é o modelo
			var t: Array = pecas[id]["tamanho"]
			var caixa := _aabb_visual(obj.visual)
			var base := float(pecas[id].get("elevar", 0.0))
			if (caixa.size - Vector3(t[0], t[1], t[2])).abs().length() > 0.05 or absf(caixa.position.y - base) > 0.02:
				fora_de_medida.append("%s %s" % [id, caixa.size])
		if obj != null:
			loja.pecas.erase(obj)
			obj.queue_free()
	checar(n >= 50, "catálogo com %d peças à venda" % n)
	checar(sem_modelo.is_empty(), "toda peça à venda tem modelo %s" % [sem_modelo])
	checar(sem_nome.is_empty(), "toda peça à venda tem nome %s" % [sem_nome])
	checar(quebradas.is_empty(), "toda peça monta na loja %s" % [quebradas])
	checar(duet >= 87 and fora_de_medida.is_empty(),
		"%d móveis do Duet, modelo do tamanho da caixa e apoiado no chão %s" % [duet, fora_de_medida])
	# espresso do Duet é máquina de café de verdade: duas saídas (bico0/bico1) e a bandeja do modelo
	var esp := loja.colocar_peca({"id": "maquina_espresso", "pos": [0, 0.7, 20], "giro": 0}) as MaquinaBebida
	checar(esp != null and esp.bicos.size() == 2 and float(esp.bicos[0]["pos"].x) < -0.1
		and float(esp.bicos[1]["pos"].x) > 0.1 and absf(esp._altura_bandeja - 0.1275) < 0.01
		and esp.bico_do_sabor("cafe") == 0,
		"espresso: 2 bicos de café nas saídas do modelo, xícara na bandeja")
	if esp != null:
		loja.pecas.erase(esp)
		loja.maquinas_bebida.erase(esp)
		esp.queue_free()
	await _esperar(0.1)
	# quadro: vai pra parede mais perto, de costas pra ela, e sobe
	var c := loja.construcao
	var j := loja.jogador
	j.global_position = Vector3(-3.5, 0.05, 2.0)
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
		j.global_position = mesa.global_position + Vector3(-1.5, 0.05, 0)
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
	checar(Jogo.liberados.has("bacon") and Jogo.nivel == 1 and Jogo.equipamentos.has("cubas_p") and not Jogo.equipamentos.has("cubas_m"), "save de antes da progressão mantém o bacon")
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
	checar(hud._fila_vinhetas.size() == 2 and hud._avisos.get_child_count() >= 2,
		"bater a meta e o primeiro cliente viram cartãozinho (a faixa grande tapava os pedidos)")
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


func _teste_reforma_e_charme() -> void:
	print("Reforma (pintura e piso) e charme da decoração")
	var loja := _nova_loja()
	await _esperar(0.1)
	# charme: raiz do preço, repetida vale metade, cozinha não conta
	checar(is_equal_approx(Charme.da_peca("planta_vaso"), sqrt(float(Dados.peca("planta_vaso")["preco"]))), "planta vale raiz do preço")
	checar(Charme.da_peca("balcao") == 0.0, "balcão não dá charme")
	var um := Charme.pontos(["planta_vaso"])
	checar(is_equal_approx(Charme.pontos(["planta_vaso", "planta_vaso"]), um * 1.5), "a segunda planta igual vale metade")
	checar(Charme.estrelas(0) == 0.0 and Charme.estrelas(1000) > 4.9 and Charme.estrelas(1000) <= 5.0, "estrelas de 0 a 5")
	checar(Charme.mult_paciencia(5) > 1.15 and Charme.mult_gorjeta(5) > 1.2, "5 estrelas: mais paciência e gorjeta")
	var antes := loja.charme_pontos()
	var planta := loja.colocar_peca({"id": "planta_vaso", "pos": [4.5, 0, 5.5]})
	checar(loja.charme_pontos() > antes, "planta montada sobe o charme da loja")
	# pintura
	checar(loja.pintura_atual() == "creme_cozy" and loja.piso_atual() == "madeira_clara", "loja nasce creme + madeira clara")
	var parede: ObjetoLoja = null
	var porta_cozinha: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "parede_fundo":
			parede = o
		if o.id_peca == "parede_porta":
			porta_cozinha = o
	var visual_antigo := parede.visual
	Jogo.dinheiro = 50.0
	checar(not loja.reformar("pintura", "menta") and loja.pintura_atual() == "creme_cozy", "sem dinheiro não pinta")
	Jogo.dinheiro = 2000.0
	var pts := loja.charme_pontos()
	checar(loja.reformar("pintura", "menta"), "pinta de menta")
	checar(is_equal_approx(Jogo.dinheiro, 2000.0 - 150.0), "cobrou a pintura")
	checar(loja.layout.get("pintura") == "menta" and Jogo.layout.get("pintura") == "menta", "pintura vai pro save")
	checar(parede.visual != visual_antigo and loja.ladrilho_pintado("parede_creme_cozy") == "parede_menta", "parede trocou o desenho pra menta")
	checar(porta_cozinha == null or loja.modelo_da_peca("parede_porta") == "parede_porta_menta", "porta da cozinha na cor nova")
	checar(loja.charme_pontos() > pts, "cor nova soma charme")
	checar(not loja.reformar("pintura", "menta"), "pintar da mesma cor não cobra de novo")
	# piso
	var piso_antigo := loja.piso
	checar(loja.reformar("piso", "terracota") and loja.piso != piso_antigo and loja.piso_atual() == "terracota", "piso novo de terracota")
	checar(loja.piso.visual != null and loja.piso.visual.name != "Placeholder", "piso de terracota aparece")
	# computador
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "reforma"
	loja.abrir_tela(pc)
	await _esperar(0.1)
	var card_menta := pc.find_child("Reforma_pintura_menta", true, false) as Button
	var card_lilas := pc.find_child("Reforma_pintura_lilas", true, false) as Button
	checar(card_menta != null and card_menta.button_pressed, "aba Reforma marca a pintura atual")
	var estrela0 := pc.find_child("EstrelaCharme0", true, false) as TextureRect
	checar(estrela0 != null and estrela0.texture != null and pc.find_child("EstrelaCharme4", true, false) != null, "aba mostra o charme em 5 estrelas da Marin")
	checar(TelaComputador.amostra_reforma("pintura", "lilas") != null and TelaComputador.amostra_reforma("piso", "xadrez_suave") != null, "amostras das cores existem")
	card_lilas.emit_signal("pressed")
	checar(loja.pintura_atual() == "lilas" and card_lilas.button_pressed and not card_menta.button_pressed, "card do lilás pinta e fica marcado")
	pc.fechar()
	# save: loja nova lê pintura e piso
	var layout := loja.layout.duplicate(true)
	loja.queue_free()
	await _esperar(0.1)
	Jogo.layout = layout
	var loja2 := Loja.new()
	add_child(loja2)
	await _esperar(0.1)
	checar(loja2.pintura_atual() == "lilas" and loja2.piso_atual() == "terracota", "pintura e piso voltam do save")
	loja2.queue_free()
	await _esperar(0.1)


func _teste_coracoes() -> void:
	print("Paciência em corações (anel) e atenção devolvendo coração")
	var loja := _nova_loja()
	await _esperar(0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, false, Jogo.receitas_disponiveis(), [], [])
	var c := Cliente.new()
	loja.add_child(c)
	c.preparar(loja, 900, "normal", p, rng)
	c.set_process(false)
	c.set_physics_process(false)
	c.estado = "balcao"
	var anel := c.find_child("AnelCoracoes", true, false) as AnelCoracoes
	checar(anel != null and c.coracoes == 5, "cliente tem anel com 5 corações")
	c.paciencia = c.paciencia_max * 0.47
	c._atualizar_textos(0.0)
	checar(anel.visible and is_equal_approx(anel.cheios, 2.35) and not anel.perdendo, "47%% de paciência = 2 corações e o 3º com 35%% (%.2f)" % anel.cheios)
	c.paciencia = -c.queda * 0.4
	Cara.zangar(c._corpo, true)
	c._atualizar_textos(0.0)
	checar(anel.perdendo and is_equal_approx(anel.nota, 0.6), "acabou: anel em alerta com a nota que resta (60%)")
	# anotar devolve 1 coração, a partir do zero
	loja.fila_pedido.append(c)
	loja.anotar_pedido(c, "jogador")
	checar(is_equal_approx(c.paciencia, c.paciencia_max / 5.0) and not Cara.esta_zangado(c._corpo), "anotar devolve 1 coração e tira a cara feia")
	c.devolver_coracoes(10)
	checar(is_equal_approx(c.paciencia, c.paciencia_max), "não passa de 5 corações")
	c.estado = "comendo"
	c._atualizar_textos(0.0)
	checar(not anel.visible, "comendo: anel some")
	# bloquinho devolve um a mais
	var c2 := Cliente.new()
	loja.add_child(c2)
	c2.preparar(loja, 901, "normal", Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, false, Jogo.receitas_disponiveis(), [], []), rng)
	c2.set_process(false)
	c2.set_physics_process(false)
	c2.global_position = loja.ponto_pedido
	c2.estado = "balcao"
	c2.paciencia = 0.0
	loja.fila_pedido.append(c2)
	var j := loja.jogador
	j.segurando = {"tipo": "bloquinho"}
	if c2.chegou() and j.segura("bloquinho"):
		c2.interagir(j)
		checar(is_equal_approx(c2.paciencia, c2.paciencia_max * 2.0 / 5.0), "com o bloquinho: 2 corações de volta (%.1f)" % c2.paciencia)
	else:
		checar(false, "montar o teste do bloquinho (chegou=%s)" % c2.chegou())
	loja.queue_free()
	await _esperar(0.1)


func _teste_clientes_fixos() -> void:
	print("Clientes fixos da Marin (nome, corações, pedido favorito, falas, voz e retrato)")
	var lista := ClientesFixos.lista()
	checar(lista.size() == 6, "6 clientes fixos (%d)" % lista.size())
	var todos_ok := true
	for f in lista:
		todos_ok = todos_ok and ClientesFixos.retrato(f) != null and ResourceLoader.exists(ClientesFixos.voz(f)) \
			and ResourceLoader.exists(Visuais.caminho("personagem", str(f["modelo"])))
	checar(todos_ok, "todos têm retrato, voz e modelo")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	checar(ClientesFixos.sortear(rng, 1, 1, {}, []).is_empty(), "nível 1: nenhum fixo")
	var cfg: Dictionary = Dados.clientes["fixos"]
	var chance_antes := float(cfg["chance"])
	cfg["chance"] = 1.0
	var f1 := ClientesFixos.sortear(rng, 2, 3, {}, [])
	checar(not f1.is_empty(), "nível 2: fixo pode chegar")
	var hist := {}
	for f in lista:
		hist[f["id"]] = {"dia": 3}
	checar(ClientesFixos.sortear(rng, 2, 3, hist, []).is_empty(), "cada um vem no máximo uma vez por dia")
	checar(not ClientesFixos.sortear(rng, 2, 4, hist, []).is_empty(), "no dia seguinte voltam")
	var ramo := Dados.ramo(Jogo.ramo)
	var gabi := ClientesFixos.por_id("gabi")
	var pg := ClientesFixos.pedido(gabi, ramo, rng, true, [], [], false)
	checar(pg.receita == "x_salada_especial" and pg.fala.begins_with("Gabi: "), "Gabi pede o x-salada especial: " + pg.fala)
	checar(pg.sem == ["cebola"] or not (ramo["cardapio"]["x_salada_especial"]["ingredientes"] as Array).has("cebola"), "Gabi: sem cebola")
	var bia := ClientesFixos.por_id("bia")
	var sem_maquina := ClientesFixos.pedido(bia, ramo, rng, true, [], [], false)
	checar(sem_maquina.bebida == "" and not sem_maquina.fala.contains("hantilly"), "sem máquina de milkshake, a Bia pede outra coisa com a fala comum: " + sem_maquina.fala)
	checar(ClientesFixos.pedido(bia, ramo, rng, true, [], ["cafe", "milkshake"], false).bebida == "milkshake", "com a máquina, milkshake")
	var bruno := ClientesFixos.por_id("bruno")
	var pb := ClientesFixos.pedido(bruno, ramo, rng, true, [], ["refri"], false)
	checar(pb.combo(), "Bruno pede combo")
	checar(ClientesFixos.pedido(bia, ramo, rng, true, [], ["milkshake"], true).fala.contains(ClientesFixos.fala(bia, "voltou")), "bem atendido ontem: fala de quem voltou")
	# na loja
	var loja := _nova_loja()
	await _esperar(0.1)
	Jogo.xp = Jogo.xp_do_nivel(2)
	Jogo.nivel = 2
	loja._novo_cliente()
	var c: Cliente = loja.clientes[-1]
	var id := str(c.fixo.get("id", ""))
	checar(id != "" and Jogo.fixos.get(id, {}).get("dia", -1) == Jogo.dia, "fixo chegou e ficou anotado no dia (%s)" % id)
	checar(c._modelo_id == str(c.fixo["modelo"]) and c.coracoes == int(c.fixo["coracoes"]), "modelo e corações do fixo")
	var base := float(Dados.clientes["tipos"][c.tipo]["paciencia"]) / pow(Jogo.preco_mult, 1.2) * Charme.mult_paciencia(loja.charme_estrelas())
	checar(is_equal_approx(c.paciencia_max, base * c.coracoes / 5.0), "paciência proporcional aos corações")
	c.receber_lanche({}, 1.0)  # lanche vazio: nota baixa, mas conta a visita
	checar(int(Jogo.fixos[id].get("visitas", 0)) == 1 and Jogo.fixos[id].has("ultima_nota"), "atendimento entra no histórico")
	var salvo := Jogo.para_dict()
	Jogo.fixos = {}
	Jogo.de_dict(salvo)
	checar(Jogo.fixos.has(id), "histórico dos fixos vai pro save")
	cfg["chance"] = chance_antes
	loja.queue_free()
	await _esperar(0.1)


func _teste_tutorial_e_demo() -> void:
	print("Tutorial da primeira partida e modo demo")
	Dados.config["tutorial"] = true
	var loja := _nova_loja()
	await _esperar(0.1)
	var tut := loja.tutorial
	checar(tut != null and tut.id_passo() == "andar", "partida nova começa o tutorial pelo andar")
	checar(loja.ui.find_child("CartaoTutorial", true, false) != null, "cartão do tutorial na tela")
	loja.jogador.global_position += Vector3(2.0, 0, 0)
	await _esperar(0.1)
	checar(tut.id_passo() == "abrir", "andou: passo de abrir a loja")
	var seta := loja.find_child("SetaTutorial", true, false) as Label3D
	checar(seta != null and seta.visible and seta.global_position.distance_to(loja.porta.global_position) < 4.0, "setinha em cima da porta")
	loja.porta.interagir(loja.jogador)
	await _esperar(0.1)
	checar(tut.id_passo() == "anotar", "abriu: passo de anotar")
	tut.pular_tutorial()
	await _esperar(0.1)
	checar(Jogo.tutorial_feito and not is_instance_valid(tut) and loja.find_child("SetaTutorial", true, false) == null, "pular encerra e marca como feito")
	var salvo := Jogo.para_dict()
	Jogo.tutorial_feito = false
	Jogo.de_dict(salvo)
	checar(Jogo.tutorial_feito, "tutorial feito vai pro save")
	loja.queue_free()
	await _esperar(0.1)
	# demo
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	checar(Jogo.demo and Jogo.dinheiro >= 3000.0 and Jogo.nivel == 4 and Jogo.liberados.has("cebola"), "demo: R$ 3.000, nível 4 e cebola liberada")
	checar(not Jogo.tutorial_feito, "demo também tem tutorial")
	Jogo.demo = false
	Dados.config["tutorial"] = false


func _teste_pizza() -> void:
	print("Pizza montável (peças do Duet): bancada, forno, carretilha e entrega")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.2)
	checar(loja.tem_pizzaria(), "demo já vem com o forno a lenha e a bancada de pizza")
	var possiveis := loja.receitas_possiveis()
	checar(possiveis.has("pizza_mussarela") and possiveis.has("pizza_calabresa") and possiveis.has("pizza_marguerita"),
		"com forno, bancada e coberturas, as pizzas entram no cardápio")
	checar(not possiveis.has("pizza_champignon"), "champignon (nível 5) ainda fora")
	checar(Jogo.ingredientes_em_uso().has("massa") and not Jogo.ingredientes_nas_cubas().has("massa")
		and not Jogo.ingredientes_nas_cubas().has("calabresa"), "massa e calabresa ficam na bancada de pizza, fora das cubas do hambúrguer")
	checar(TelaPizza.ingredientes_da_tela().has("calabresa") and TelaPizza.ingredientes_da_tela().has("queijo"),
		"a tela da pizza mostra a massa, o queijo e as coberturas")
	var bp: BancadaPizza = loja.bancada_pizza
	var forno: FornoPizza = loja.forno_pizza
	var j := loja.jogador
	Engine.time_scale = 4.0
	checar(not bp.pode("molho_tomate") and bp.pode("massa"), "sem massa aberta não dá pra pôr molho")
	var massa_antes := int(Jogo.estoque_estacao.get("massa", 0))
	checar(bp.escolher("massa"), "abre a massa")
	checar(int(Jogo.estoque_estacao.get("massa", 0)) == massa_antes - 1, "gasta uma massa do estoque")
	checar(not bp.escolher("molho_tomate"), "durante a animação, espera")
	await _esperar(1.2)
	for ing in ["molho_tomate", "queijo", "calabresa"]:
		checar(bp.escolher(ing), "põe " + ing)
		await _esperar(1.4)
	checar(not bp.pode("queijo"), "queijo é uma camada só")
	checar(bp.pizza["coberturas"] == ["massa", "molho_tomate", "queijo", "calabresa"], "a pizza guarda o que entrou, na ordem")
	var rodada := bp.find_child("Rodada0", true, false) as MultiMeshInstance3D
	checar(rodada != null and rodada.visible and rodada.multimesh.instance_count == 8, "a calabresa vira 8 rodelas numa MultiMesh")
	checar(bp.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.get_parent() == bp).is_empty(),
		"os pedaços voando somem depois de pousar")
	# pá e forno
	var item := bp.para_a_pa()
	checar(item.get("tipo", "") == "pizza" and bp.pizza.is_empty(), "a pizza crua vai pra pá")
	j.segurar(item)
	checar(forno.acao(j) == Dados.t("acao_pizza_no_forno"), "forno oferece pôr a pizza")
	forno.interagir(j)
	checar(j.mao_vazia() and forno.pizzas.size() == 1, "pizza entra no forno")
	await _esperar(0.6)
	var e: Dictionary = forno.pizzas[0]
	checar(forno.ponto(e) == "cru" and forno.acao(j).begins_with(Dados.t("acao_forno_assando", {"barra": ""}).strip_edges().left(6)),
		"assando: o forno mostra quanto falta")
	e["t"] = forno.tempo() * 0.6
	await _esperar(0.1)
	checar(e["estagio"] == "assando", "no meio do caminho o queijo derrete")
	e["t"] = forno.tempo() + 0.5
	await _esperar(0.1)
	checar(forno.ponto(e) == "pronto" and forno.acao(j) == Dados.t("acao_tirar_pizza"), "assou: forno oferece tirar")
	forno.interagir(j)
	checar(j.segura("pizza") and str(j.segurando.get("ponto", "")) == "pronto" and forno.pizzas.is_empty(), "pizza assada sai na pá")
	checar(forno.acao(j) == Dados.t("acao_mao_cheia"), "pizza assada não volta pro forno")
	bp.interagir(j)
	checar(j.mao_vazia() and bp.assada(), "volta pra bancada pra finalizar")
	checar(not bp.pode("calabresa"), "assada não leva mais cobertura")
	checar(bp.por_oregano(), "orégano")
	checar(bp.cortar(), "carretilha")
	await _esperar(1.5)
	checar(bp.pizza.get("fatiada", false) and bp.find_child("Corte2", true, false) != null, "cortada em 6 (três traços)")
	var lanche := bp.servir()
	checar(lanche.get("prato", "") == "pizza" and lanche["ingredientes"] == ["massa", "molho_tomate", "queijo", "calabresa"]
		and lanche["fatiada"] and lanche["oregano"], "servir: vira lanche de pizza")
	checar(LancheVisual.criar_do(lanche).name == "Pizza", "na mão, na mesa e no balcão aparece a pizza")
	# nota
	var p := Pedido.new()
	p.receita = "pizza_calabresa"
	var ramo := Dados.ramo(Jogo.ramo)
	checar(is_equal_approx(float(p.avaliar(lanche, ramo)["nota"]), 3.5), "faltou a cebola: um erro")
	lanche["ingredientes"].append("cebola")
	checar(is_equal_approx(float(p.avaliar(lanche, ramo)["nota"]), 5.0), "calabresa completa, assada e cortada: nota 5")
	lanche["fatiada"] = false
	checar(float(p.avaliar(lanche, ramo)["nota"]) < 5.0, "sem cortar perde um pouco")
	lanche["fatiada"] = true
	lanche["ponto"] = "queimado"
	checar(float(p.avaliar(lanche, ramo)["nota"]) <= 2.5, "queimada amarga a nota")
	# queimar no forno
	j.segurar({"tipo": "pizza", "coberturas": ["massa", "queijo"], "ponto": "cru", "seed": 3, "forno_t": 0.0})
	forno.interagir(j)
	await _esperar(0.6)
	forno.pizzas[0]["t"] = forno.tempo() + forno.margem() + 1.0
	await _esperar(0.1)
	checar(forno.ponto(forno.pizzas[0]) == "queimado" and forno.acao(j) == Dados.t("acao_tirar_pizza_queimada"), "esqueceu: queimou")
	forno.interagir(j)
	checar(j.segura("pizza") and loja.lixeira.acao(j) == Dados.t("acao_jogar_lixo"), "queimada vai pro lixo")
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "jogou fora")
	# pedidos e cozinheiro
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var com_fritas := 0
	for i in 40:
		var pp := Pedido.gerar(ramo, rng, Dados.clientes, true, ["pizza_mussarela"], ["refri"], ["coxinha"])
		if pp.fritas or pp.extra != "":
			com_fritas += 1
	checar(com_fritas == 0, "pedido de pizza não vem com fritas nem salgado")
	var f := Funcionario.new()
	checar(not f.sabe_fazer(p), "o cozinheiro deixa a pizza pro jogador")
	f.free()
	Engine.time_scale = 1.0
	Jogo.demo = false
	loja.queue_free()
	await _esperar(0.1)


func _teste_bancada_e_receitas() -> void:
	print("Começo calmo, bancada por cima, livro de receitas e sujeira")
	var loja := _nova_loja()
	await _esperar(0.2)
	Jogo.dia = 1
	var calmo := Jogo.intervalo_clientes()
	var max1 := Jogo.max_clientes()
	Jogo.dia = 8
	checar(calmo > Jogo.intervalo_clientes() * 2.0, "dia 1 tem clientes bem mais espaçados que o dia 8")
	checar(max1 <= 3 and Jogo.max_clientes() > max1, "dia 1 cabe pouca gente na loja; depois enche")
	Jogo.dia = 1
	# pão sempre por baixo, mesmo se a carne chegou antes
	var b: BancadaMontagem = loja.bancada
	b.descartar()
	b.adicionar_carne("ponto")
	b.adicionar("queijo")
	b._empilhar("pao")
	checar(b.montagem.size() == 3 and b.montagem[0] == "pao", "pão entra por baixo da carne que chegou antes")
	b.descartar()
	# a bancada por cima: câmera sobe, cuba de verdade vira pote, clicar pega e soltar põe no lanche
	loja.abrir_montagem(b)
	await _esperar(0.6)
	var tela := loja._tela_aberta as TelaMontagem
	checar(tela != null and tela.modo != null and get_viewport().get_camera_3d() == tela.modo._cam,
		"entrar na bancada troca pra câmera de cima")
	var i_queijo := -1
	for k in tela.modo._potes.size():
		if tela.modo._potes[k]["ing"] == "queijo":
			i_queijo = k
	checar(i_queijo >= 0 and tela.modo._potes[i_queijo]["no"] == null, "o queijo é pego direto da cuba da bancada")
	tela.modo._pegar(i_queijo)
	checar(tela.modo.segurando() == "queijo", "clicar na cuba pega o ingrediente")
	checar(tela.modo.alvo_de("queijo") == "pilha" and tela.modo.alvo_de("tomate") == "tabua", "queijo vai pro lanche; tomate vai pra tábua")
	tela.modo._soltar_em("pilha")
	checar(b.montagem == ["queijo"] and tela.modo.segurando() == "", "soltar em cima do lanche empilha")
	tela.fechar()
	await _esperar(0.6)
	checar(get_viewport().get_camera_3d() == loja.jogador.get_viewport().get_camera_3d() and not loja.tem_tela_aberta(),
		"sair da bancada devolve a câmera do jogador")
	b.descartar()
	# livro de receitas
	loja.abrir_receitas()
	await _esperar(0.3)
	var livro := loja._tela_aberta as TelaReceitas
	checar(livro != null and get_tree().paused, "livro de receitas abre e pausa o jogo")
	checar(TelaReceitas.receitas_ordenadas()[0] in Jogo.receitas_disponiveis(), "o livro começa pelo que a loja já faz")
	checar(livro._ordem.get_child_count() >= 3 and livro._prato != null, "mostra a ordem dos ingredientes e o prato em 3D")
	livro._on_fechar()
	await _esperar(0.5)
	checar(not get_tree().paused, "fechar o livro volta o jogo")
	# sujeira: refri translúcido e guardanapo, nada de mancha preta
	var s := Sujeira.new()
	loja.add_child(s)
	s.preparar(loja, "sujeira")
	checar(s.find_child("Bagunca", true, false) != null, "sujeira do chão é guardanapo e migalha")
	var m := Sujeira.new()
	loja.add_child(m)
	m.preparar(loja, "mancha")
	var mi := m.find_child("Mancha", true, false).get_child(0) as MeshInstance3D
	var cor := (mi.material_override as StandardMaterial3D).albedo_color
	checar(cor.a < 0.7 and cor.get_luminance() > 0.25, "mancha de refri é clara e translúcida")
	s.queue_free()
	m.queue_free()
	loja.queue_free()
	await _esperar(0.1)


func _teste_coberturas_novas() -> void:
	print("Coberturas novas do Duet (milho, frango desfiado, catupiry, bacon em cubos)")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	checar(Jogo.receitas_disponiveis().has("pizza_milho"), "demo já faz a pizza de milho com catupiry")
	checar(not Jogo.receitas_disponiveis().has("pizza_frango_catupiry"), "frango desfiado (nível 5) ainda trancado na demo")
	for id in ["milho", "frango_desfiado", "catupiry", "bacon_cubo"]:
		for est in ["cru", "pronto"]:
			checar(PizzaVisual.malha(PizzaVisual.modelo_cobertura(id, est)) != null, "modelo do Duet: %s %s" % [id, est])


func _teste_mecanicas_cozinha() -> void:
	print("Mecânicas de cozinha: trilho, pia, estufa, preparo, conquistas, vestiário, receita nova")
	var loja := _nova_loja()
	await _esperar(0.3)
	var j: Jogador = loja.jogador
	var b: BancadaMontagem = loja.bancada
	# trilho de tickets em cima da bancada
	var trilho := b.find_child("TrilhoTickets", true, false) as TrilhoTickets
	checar(trilho != null, "bancada tem o trilho de comandinhas")
	var receita := str(Jogo.receitas_disponiveis()[0])
	var ped := Pedido.new()
	ped.receita = receita
	ped.numero = 7
	loja.tickets.append(ped)
	Eventos.pedidos_mudaram.emit()
	await _esperar(0.1)
	checar(trilho.find_child("Ticket0", false, false) != null, "pedido anotado vira comandinha no trilho")
	loja.tickets.clear()
	Eventos.pedidos_mudaram.emit()
	# pia: louça na mão vai pra pia; lavar tira um prato e conta
	checar(loja.pia != null, "a cozinha começa com pia")
	j.segurar({"tipo": "louca", "n": 2})
	loja.pia.interagir(j)
	checar(loja.pia.suja == 2 and j.mao_vazia(), "louça da mão vai pra pia")
	loja.pia.lavar()
	await _esperar(1.5)
	checar(loja.pia.suja == 1 and int(Jogo.contadores.get("louca_lavada", 0)) == 1, "lavar um prato tira ele da pia")
	# estufa: guarda carne no ponto; muito tempo lá dentro sai morna
	var est := loja.colocar_peca({"id": "estufa_carnes", "pos": [-4.6, 0, -2.35], "rot": 2}) as Estufa
	checar(est != null, "estufa de carnes entra na loja")
	if est != null:
		j.segurar({"tipo": "carne", "ingrediente": "carne", "ponto": "cru"})
		checar(est.acao(j) == Dados.t("acao_estufa_so_pronta"), "carne crua não vai pra estufa")
		j.esvaziar_mao()
		j.segurar({"tipo": "carne", "ingrediente": "carne", "ponto": "ponto"})
		est.interagir(j)
		checar(est.itens.size() == 1 and j.mao_vazia(), "carne no ponto vai pra estufa")
		est.itens[0]["t"] = est.tempo_quente() + 1.0
		est.interagir(j)
		checar(j.segura("carne") and str(j.segurando.get("ponto")) == "morna", "esqueceu na estufa: sai morna")
		j.esvaziar_mao()
	var pm := Pedido.new()
	pm.receita = receita
	var ings: Array = pm.esperado(Dados.ramo(Jogo.ramo))
	var n_morna := float(pm.avaliar({"ingredientes": ings, "pontos_carne": ["morna"]}, Dados.ramo(Jogo.ramo))["nota"])
	var n_pior := float(pm.avaliar({"ingredientes": ings, "pontos_carne": ["cru", "morna"]}, Dados.ramo(Jogo.ramo))["nota"])
	checar(n_morna < 5.0 and n_morna > n_pior, "carne morna perde pouco; a pior carne é a que conta")
	# preparo antes de abrir: um corte rende várias porções, que depois vão direto pro lanche
	Jogo.fase = "fechada"
	b.descartar()
	Jogo.estoque_estacao["tomate"] = 10
	var ok: bool = b.escolher("tomate")
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.4)
	checar(ok and int(Jogo.precortado.get("tomate", 0)) >= 2, "cortar com a loja fechada vira preparo do dia")
	var antes := int(Jogo.precortado["tomate"])
	Jogo.fase = "aberta"
	b.escolher("tomate")
	checar(b.montagem.has("tomate") and b.na_tabua == "" and int(Jogo.precortado["tomate"]) == antes - 1,
		"tomate do preparo vai direto pro lanche, sem tábua")
	b.descartar()
	# conquistas e chapéus
	Jogo.contar("perfeitos")
	checar(Jogo.conquistas.has("primeiro_perfeito"), "primeiro perfeito vira medalha")
	Jogo.nivel = 1
	checar(Jogo.chapeus_liberados().is_empty(), "nível 1 ainda sem chapéu")
	Jogo.nivel = 4
	checar(Jogo.chapeus_liberados().has("chef"), "nível 4 libera o chapéu de chef")
	loja.abrir_pausa()
	await _esperar(0.3)
	(loja._tela_aberta as TelaPausa)._on_conquistas()
	await _esperar(0.4)
	var tc := loja._tela_aberta as TelaConquistas
	checar(tc != null and get_tree().paused, "conquistas e vestiário abrem pela pausa")
	if tc != null:
		tc._escolher("dourado")
		checar(Jogo.chapeu == "", "chapéu trancado não veste")
		tc._escolher("chef")
		checar(Jogo.chapeu == "chef", "vestiário troca o chapéu")
		tc._on_fechar()
		await _esperar(0.4)
		checar(loja._tela_aberta is TelaPausa, "fechar volta pra pausa")
	loja.fechar_tela()
	await _esperar(0.4)
	var d := Jogo.para_dict()
	checar(d.get("chapeu") == "chef" and (d.get("conquistas", {}) as Dictionary).has("primeiro_perfeito"), "chapéu e medalhas vão pro save")
	# receita nova: primeiro pedido dela abre o cartão do livro
	get_tree().paused = false
	Dados.config["cartao_receita_nova"] = true
	Jogo.receitas_vistas = []
	loja._receita_nova(receita, "jogador")
	await _esperar(0.4)
	var cartao := loja._tela_aberta as TelaReceitas
	checar(cartao != null and cartao.nova and cartao.foco == receita, "primeiro pedido de uma receita abre o cartão dela")
	if cartao != null:
		cartao._on_fechar()
	await _esperar(0.5)
	loja._receita_nova(receita, "jogador")
	await _esperar(0.3)
	checar(not loja.tem_tela_aberta(), "a mesma receita não abre o cartão de novo")
	Dados.config["cartao_receita_nova"] = false
	get_tree().paused = false
	# louça que dorme na pia pesa na reputação
	loja.pia.suja = 3
	var rep := Jogo.reputacao
	loja._terminar_dia()
	await _esperar(0.3)
	var bal := loja._tela_aberta as TelaBalanco
	checar(Jogo.reputacao < rep and bal != null and bal.louca_deixada == 3, "louça suja no fim do dia tira reputação")
	loja.fechar_tela()
	get_tree().paused = false
	loja.queue_free()
	await _esperar(0.2)


## Celular: toda janela cabe na tela (encolhe se precisar) e tem uma saída que dá pra ver e tocar.
func _dentro_da_tela(c: Control) -> bool:
	var r := c.get_global_rect()
	var tela := get_viewport().get_visible_rect().size
	return c.is_visible_in_tree() and r.position.x >= -1.0 and r.position.y >= -1.0 \
		and r.end.x <= tela.x + 1.0 and r.end.y <= tela.y + 1.0


func _teste_telas_cabem() -> void:
	print("Janelas cabem na tela do celular e têm como sair")
	var antes := get_tree().root.size
	get_tree().root.size = Vector2i(1600, 720)  # celular 20:9
	await _esperar(0.1)
	var loja := _nova_loja()
	await _esperar(0.3)
	# pausa (mais alta que a tela): encolhe inteira e o ✕ fica à vista
	loja.abrir_pausa()
	await _esperar(0.6)
	var pausa := loja._tela_aberta as TelaBase
	var r := pausa.painel.get_global_rect()
	var tela := get_viewport().get_visible_rect().size
	print("    tela de teste: ", tela)
	checar(r.position.y >= -1.0 and r.end.y <= tela.y + 1.0, "menu de pausa cabe na altura da tela (%s)" % [r])
	checar(pausa.bt_x != null and _dentro_da_tela(pausa.bt_x), "pausa tem ✕ à vista")
	pausa._on_x()
	await _esperar(0.5)
	checar(not loja.tem_tela_aberta(), "o ✕ fecha a pausa")
	get_tree().paused = false
	# bancada: embrulhar, jogar fora e sair sempre à vista
	loja.abrir_montagem(loja.bancada)
	await _esperar(0.8)
	var tm := loja._tela_aberta as TelaMontagem
	var visiveis := 0
	for b in (tm._ui["lado"] as Control).get_children():
		if b is Button and b.visible and _dentro_da_tela(b):
			visiveis += 1
	checar(visiveis >= 3 and _dentro_da_tela(tm._bt_embrulhar) and _dentro_da_tela(tm.bt_x),
		"bancada mostra embrulhar, jogar fora, sair e ✕ dentro da tela")
	checar(_dentro_da_tela(tm._ui["topo_painel"]), "o pedido aparece em cima, dentro da tela")
	tm._on_x()
	await _esperar(0.6)
	checar(not loja.tem_tela_aberta(), "o ✕ sai da bancada")
	# fechamento do dia: o "Próximo dia" sempre alcançável
	loja._terminar_dia()
	await _esperar(0.8)
	var bal := loja._tela_aberta as TelaBase
	var r2 := bal.painel.get_global_rect()
	checar(r2.position.y >= -1.0 and r2.end.y <= tela.y + 1.0, "fechamento do dia cabe na tela")
	loja.fechar_tela()
	get_tree().paused = false
	loja.queue_free()
	get_tree().root.size = antes
	await _esperar(0.2)


func _teste_mira() -> void:
	print("Minigame de mira: soltar o ingrediente na marquinha do meio")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.fase = "aberta"
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var b: BancadaMontagem = loja.bancada
	for ing in ["queijo", "alface", "bacon", "cebola"]:
		Jogo.estoque_estacao[ing] = 5
	b.adicionar_carne("ponto")
	checar(b.aceita_mira("queijo") and not b.aceita_mira("ketchup"), "queijo é momento de mira; molho não")
	b.proximo_desvio = Vector2(0.004, 0.0)
	b.escolher("queijo")
	checar(b.miras == ["perfeito"] and b.ultima_mira == "perfeito", "soltou no meio: perfeito")
	b.proximo_desvio = Vector2(0.05, 0.02)
	b.escolher("alface")
	checar(b.miras.back() == "torto", "longe do meio: torto")
	var camada := b._pilha_visual.get_child(2) as Node3D
	checar(camada.position.x > 0.03, "a camada torta fica fora do meio")
	b.proximo_desvio = Vector2(0.0, 0.02)
	b.escolher("bacon")
	checar(b.miras.back() == "bom", "perto do meio: quase")
	checar(not b.aceita_mira("cebola"), "no máximo 3 momentos de mira por lanche")
	var centro := b.centro_mira()
	checar(centro.y > b.tamanho.y + 0.03, "a marquinha fica no topo do lanche")
	var lanche := b.embrulhar()
	checar(lanche.get("mira", []) == ["perfeito", "torto", "bom"], "o lanche leva as miras junto")
	checar(b.miras.is_empty() and b.desvios.is_empty(), "lanche novo começa sem mira")
	var limpo := Pedido.etapas({"erros": 0, "espera": 1.0})
	var torto := Pedido.etapas({"erros": 0, "espera": 1.0, "mira": ["torto", "bom"]})
	checar(limpo["montagem"] == 5.0 and torto["montagem"] <= 4.0, "torto derruba a estrela de montagem")
	var ped := Pedido.new()
	ped.receita = "x_burger"
	var r: Dictionary = Dados.ramos[Jogo.ramo]
	var a1 := ped.avaliar({"ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"]}, r)
	var a2 := ped.avaliar({"ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"], "mira": ["torto"]}, r)
	checar(float(a2["nota"]) < float(a1["nota"]) and a2["mira"] == ["torto"], "torto tira um pouco da nota do lanche")
	checar(int(Jogo.contadores.get("mira_perfeita", 0)) == 1, "acerto no meio conta pras medalhas")
	# a tela de cima: com queijo na mão em cima do lanche, a sombra e a marquinha aparecem
	b.adicionar_carne("ponto")
	loja.abrir_montagem(b)
	await _esperar(0.7)
	var tela := loja._tela_aberta as TelaMontagem
	var m := tela.modo
	checar(m != null, "a bancada abre o modo de cima")
	if m != null:
		var i := -1
		for k in m._potes.size():
			if m._potes[k]["ing"] == "queijo":
				i = k
		checar(i >= 0, "tem pote de queijo")
		if i >= 0:
			m._pegar(i)
			checar(m.mira_ativa(), "com queijo na mão, é momento de mira")
			var meio := m._cam.unproject_position(m.to_global(m.centro_mira()))
			Input.warp_mouse(meio)
			m._process(0.016)
			m.clicar(meio)
			checar(b.miras.size() == 1 and b.miras[0] in ["perfeito", "bom"], "tocar na marquinha solta no meio (%s)" % str(b.miras))
		tela.fechar()
	await _esperar(0.4)
	# pizza: molho e queijo também
	var bp: BancadaPizza = loja.bancada_pizza
	Engine.time_scale = 4.0
	bp.escolher("massa")
	await _esperar(1.2)
	checar(bp.aceita_mira("molho_tomate") and not bp.aceita_mira("calabresa"), "na pizza, mira no molho e no queijo")
	bp.proximo_desvio = Vector2(0.03, 0.0)
	bp.escolher("molho_tomate")
	checar(bp.pizza.get("mira", []) == ["bom"], "pizza tem folga maior (3 cm ainda é quase)")
	var vis := PizzaVisual.criar(bp.pizza)
	var molho := vis.find_child("Molho", true, false) as Node3D
	checar(molho != null and molho.position.x > 0.02, "o molho fora do meio aparece fora do meio")
	vis.free()
	await _esperar(1.2)
	Engine.time_scale = 1.0
	loja.queue_free()
	Jogo.demo = false
	await _esperar(0.2)


func _teste_pratos_novos() -> void:
	print("Pratos novos do Duet: cachorro-quente, balde de asinhas e pastel")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.fase = "aberta"
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var possiveis := loja.receitas_possiveis()
	checar(possiveis.has("cachorro_ketchup") and possiveis.has("balde_asinhas") and possiveis.has("pastel_queijo"),
		"na demo, cachorro-quente, asinhas e pastel entram no cardápio")
	var j: Jogador = loja.jogador
	var b: BancadaMontagem = loja.bancada
	var r: Dictionary = Dados.ramos[Jogo.ramo]
	Engine.time_scale = 4.0
	# cachorro-quente: corta o pão, salsicha espera na bancada, solta no corte, ketchup por cima
	checar(b.escolher("pao_hotdog") and b.na_tabua == "pao_hotdog", "o pão de cachorro vai pra tábua")
	b.cortar()
	await _esperar(BancadaMontagem.TEMPO_CORTE + 0.4)
	checar(b.montagem == ["pao_hotdog"] and b.prato() == "cachorro", "cortado, vira a base do cachorro-quente")
	if loja.fogao != null:
		checar(loja.fogao.colocar_carne(null, "salsicha"), "a salsicha vai pra frigideira do fogão")
	j.segurar({"tipo": "carne", "ingrediente": "salsicha", "ponto": "ponto"})
	checar(b.acao(j) == Dados.t("acao_salsicha_na_bancada"), "com a salsicha na mão, a bancada oferece guardar")
	b.interagir(j)
	checar(j.mao_vazia() and b.estoque_pote("salsicha") == 1, "a salsicha espera no potinho da bancada")
	checar(b.aceita_mira("salsicha"), "soltar a salsicha no pão é momento de mira")
	b.proximo_desvio = Vector2(0.003, 0.0)
	checar(b.escolher("salsicha") and b.miras == ["perfeito"], "salsicha no meio do corte")
	checar(b.escolher("ketchup"), "ketchup por cima")
	var cachorro := b.embrulhar()
	var ped := Pedido.new()
	ped.receita = "cachorro_ketchup"
	checar(float(ped.avaliar(cachorro, r)["nota"]) >= 4.9, "cachorro-quente certo tira nota cheia")
	var vis := LancheVisual.criar_do(cachorro)
	checar(vis.get_child_count() == 3, "o cachorro-quente aparece com pão, salsicha e molho")
	vis.free()
	# asinhas: fritadeira, porção na bancada, balde e 4 asinhas
	var fr: Fritadeira = loja.fritadeira
	checar(fr.item_para_por() == "asinha" or fr.item_para_por() == "peixe", "a fritadeira oferece as asinhas do estoque")
	checar(fr.por_asinhas(), "asinhas na fritadeira")
	var k := fr.cesto_de(null, "asinha")
	fr.cestos[k]["segundos"] = fr.tempo_fritar("asinha") + 0.5
	await _esperar(0.1)
	var porcao := fr.tirar(k)
	checar(porcao.get("tipo") == "asinhas" and int(porcao.get("n", 0)) == Pratos.ASINHAS_NO_BALDE, "sai uma porção de asinhas no ponto")
	j.segurar(porcao)
	b.interagir(j)
	checar(b.estoque_pote("asinha") == Pratos.ASINHAS_NO_BALDE, "a porção espera na bancada")
	checar(b.escolher("balde") and b.prato() == "asinhas", "o balde é a base")
	for i in Pratos.ASINHAS_NO_BALDE:
		b.escolher("asinha")
	var balde := b.embrulhar()
	ped.receita = "balde_asinhas"
	checar(float(ped.avaliar(balde, r)["nota"]) >= 4.9, "balde com 4 asinhas no ponto tira nota cheia")
	# pastel: massa, recheio, fecha, frita, entrega
	checar(b.escolher("massa_pastel") and b.prato() == "pastel", "a massa de pastel abre o pastel")
	b.proximo_desvio = Vector2(0.0, 0.05)
	b.escolher("recheio_queijo")
	checar(b.miras == ["torto"], "recheio longe do anel fica torto")
	var cru := b.embrulhar()
	checar(cru.get("tipo") == "pastel_cru", "fechar o pastel dá um pastel cru (não embrulha)")
	j.segurar(cru)
	checar(fr.acao(j) == Dados.t("acao_fritar_pastel"), "fritadeira oferece fritar o pastel")
	fr.interagir(j)
	checar(j.mao_vazia(), "o pastel vai pro cesto")
	k = fr.cesto_de(null, "pastel")
	fr.cestos[k]["segundos"] = fr.tempo_fritar("pastel") + 0.5
	await _esperar(0.1)
	var pastel := fr.tirar(k)
	checar(pastel.get("tipo") == "lanche" and pastel.get("ingredientes") == ["massa_pastel", "recheio_queijo"] and pastel.get("ponto") == "ponto",
		"frito, o pastel vira lanche pronto")
	ped.receita = "pastel_queijo"
	var av := ped.avaliar(pastel, r)
	checar(float(av["nota"]) < 5.0 and float(av["nota"]) >= 4.0 and av["mira"] == ["torto"], "o recheio torto tira um pouco da nota do pastel")
	var vp := LancheVisual.criar_do(pastel)
	checar(vp.get_child_count() == 1, "na mão, o pastel é o pastel frito")
	vp.free()
	var coz := Funcionario.new()
	ped.receita = "pastel_queijo"
	checar(coz.sabe_fazer(ped), "o cozinheiro também faz os pratos novos (na bancada)")
	coz.free()
	Engine.time_scale = 1.0
	loja.queue_free()
	Jogo.demo = false
	await _esperar(0.2)



func _teste_cidade() -> void:
	print("Cidade 2 do Duet em volta da loja")
	if not Cidade.disponivel():
		checar(false, "os modelos da cidade 2 estão no projeto")
		return
	Dados.config["cidade"] = {"ligada": true, "perto": 240.0}
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var c := loja.cidade
	checar(c != null and c.instancias > 2000, "a cidade monta as casas e árvores de perto em MultiMesh")
	checar(c.get_node("Longe").get_child_count() > 0, "e a malha leve dos pedaços pra longe")
	var porta := c.marcadores.get("loja", {}) as Dictionary
	checar(not porta.is_empty() and (porta["pos"] as Vector3).distance_to(Cidade.PORTA) < 0.01 and absf(porta["giro"]) < 0.01,
		"o marcador da loja do Duet cai na porta da nossa loja, de frente pra rua")
	checar(c.marcadores_com("endereco").size() == 24 and c.marcadores_com("terreno").size() >= 30,
		"24 endereços de entrega e os terrenos ficam marcados")
	checar(c.marcadores_com("rival_").size() >= 3 and c.marcadores.has("casa_jogador"), "lojas do rival e a casa do jogador marcadas")
	var no_lote := false
	for mmi in c.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (mmi as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var p: Vector3 = c.transform * mm.get_instance_transform(i).origin
			no_lote = no_lote or c.LIVRE.has_point(Vector2(p.x, p.z))
	checar(not no_lote, "nada da cidade nasce no lote, na calçada ou na rua da loja")
	var predio := c.find_child("predio_da_loja", true, false) as Node3D
	checar(predio != null and not predio.visible, "o prédio da loja do Duet some (a de verdade é a nossa)")
	checar(loja.rua.all(func(r): return not (r as ObjetoLoja).visual.visible), "a rua da cidade toma o lugar do asfalto da loja")
	var perto := c.perto
	var qualidade := Graficos.qualidade
	Graficos.definir("desempenho", false)
	checar(c.perto <= float(Graficos.PERFIS["desempenho"]["cidade_perto"]), "no modo desempenho, as casas de perto vêm até menos longe")
	Graficos.definir(qualidade, false)
	checar(is_equal_approx(c.perto, perto), "e voltam com a qualidade de antes")
	loja.queue_free()
	Dados.config["cidade"] = {"ligada": false, "perto": 240.0}
	await _esperar(0.2)


func _teste_pilha_caixas() -> void:
	print("Pilha de caixas na mão (só as caixas de estoque)")
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var j: Jogador = loja.jogador
	var usados := Jogo.ingredientes_em_uso()
	for ing in usados:
		Jogo.estoque_estacao[ing] = 0
		Jogo.estoque_reserva[ing] = 2
	var gel: Geladeira = null
	for o in loja.pecas:
		if o is Geladeira:
			gel = o
	checar(gel != null, "a loja tem geladeira")
	gel.interagir(j)
	var primeira := str(j.segurando.get("ingrediente", ""))
	checar(j.segura("caixa") and j.caixas().size() == 1, "pega a primeira caixa")
	checar(gel.acao(j).begins_with(Dados.t("acao_empilhar_caixa").get_slice(":", 0)), "com caixa na mão, a geladeira oferece pôr mais uma na pilha")
	gel.interagir(j)
	gel.interagir(j)
	checar(j.caixas().size() == 3, "empilha até 3 caixas")
	var tres := j.caixas().duplicate()
	checar(tres.size() == 3 and tres[0] != tres[1] and tres[1] != tres[2] and tres[0] != tres[2], "cada caixa é de uma coisa diferente")
	checar(not j.pode_empilhar_caixa() and gel.acao(j) == Dados.t("acao_guardar_caixa"), "com 3, a geladeira só aceita de volta")
	var b := loja.bancada
	var ing := j.caixa_para()
	b.interagir(j)
	checar(int(Jogo.estoque_estacao.get(ing, 0)) > 0 and j.caixas().size() == 2, "a bancada repõe uma e as outras ficam na mão")
	var reserva_antes := 0
	for k in usados:
		reserva_antes += int(Jogo.estoque_reserva.get(k, 0))
	gel.interagir(j)
	var reserva_depois := 0
	for k in usados:
		reserva_depois += int(Jogo.estoque_reserva.get(k, 0))
	checar(j.mao_vazia() and reserva_depois == reserva_antes + 2, "guardar devolve a pilha toda pra geladeira")
	checar(primeira != "", "a primeira era a mais em falta")
	loja.queue_free()
	await _esperar(0.2)


func _teste_delivery() -> void:
	print("Delivery com o entregador da loja e o mapa da cidade")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var ch := Delivery.chances("longe", 1)
	checar(is_equal_approx(ch[2], 0.35) and is_equal_approx(ch[0] + ch[1] + ch[2], 1.0), "longe, nível 1: 35% de atraso")
	var ch5 := Delivery.chances("longe", 5)
	checar(ch5[2] < 0.12 and ch5[2] >= 0.05 and ch5[0] > 0.36, "longe, nível 5: atrasa bem menos e chega mais antes")
	checar(Delivery.chances("perto", 5)[2] >= 0.05 - 0.001, "o atraso nunca passa de 5% pra baixo")
	checar(Delivery.nivel_de(0) == 1 and Delivery.nivel_de(15) == 3 and Delivery.nivel_de(80) == 5, "nível do entregador pelas entregas")
	checar(int(Dados.funcionarios["funcoes"]["entregador"]["salario_base"]) == 26 and int(Dados.cfg("nivel_funcao", {}).get("entregador", 0)) == 4,
		"entregador: nível 4 e R$ 26 por dia")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var d := loja.delivery
	checar(d != null and not d.ativo(), "sem entregador, não tem delivery")
	var cand := Jogo.gerar_candidato(RandomNumberGenerator.new(), "entregador")
	Jogo.contratar(cand)
	await _esperar(0.1)
	checar(d.ativo() and d._corpo != null and d._corpo.visible, "contratou: ele espera na calçada, do lado da moto")
	checar(d.enderecos().size() >= 9, "os endereços do mapa vêm da cidade")
	Jogo.fase = "aberta"
	var longe: Dictionary = d.enderecos().filter(func(e): return e["faixa"] == "longe")[0]
	var e := d.novo_pedido(longe)
	var p: Pedido = e["pedido"]
	checar(loja.tickets.has(p) and p.delivery != "", "o pedido de delivery vai pro trilho, sem cliente no balcão")
	var j: Jogador = loja.jogador
	checar(d.acao_entregador(j) == Dados.t("acao_delivery_mapa"), "de mão vazia, o entregador mostra o mapa")
	j.segurar({"tipo": "lanche", "ingredientes": p.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]})
	checar(d.acao_entregador(j) == Dados.t("acao_delivery_entregar"), "com o lanche, entrega pro motoboy")
	d._rng.seed = 3
	d.interagir_entregador(j)
	checar(j.mao_vazia() and not d.viagem().is_empty() and not loja.tickets.has(p), "a moto sai e o ticket sai do trilho")
	checar(not d._corpo.visible and not d.ocioso(), "o entregador some (está na rua)")
	var dinheiro_antes := loja.dinheiros.size()
	var v := d.viagem()
	d._andar(float(v["ida"]) + 0.01)
	checar(v.has("pagamento") and bool(v["pagamento"]["paga"]), "chegou: o cliente paga o lanche certo")
	checar(is_equal_approx(float(v["avaliacao"]["espera"]), 1.0), "saiu logo: chegou dentro do prazo")
	d._andar(float(v["volta"]) + 0.01)
	checar(d.viagem().is_empty() and loja.dinheiros.size() == dinheiro_antes + 1, "voltou com o dinheiro e deixou no balcão")
	checar(int(d.dados_entregador().get("entregas", 0)) == 1 and d.ocioso(), "conta uma entrega pro nível dele")
	# atrasado: prazo já estourado na saída
	var e2 := d.novo_pedido(longe)
	e2["criado"] = loja.tempo_dia - Delivery.prazo(e2) * 1.2
	j.segurar({"tipo": "lanche", "ingredientes": (e2["pedido"] as Pedido).esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]})
	d.interagir_entregador(j)
	d._andar(float(d.viagem()["ida"]) + 0.01)
	checar(float(e2["avaliacao"]["espera"]) < 0.7, "demorou na cozinha: chega atrasado e a nota cai")
	d._andar(100.0)
	var mapa := TelaMapa.new()
	mapa.loja = loja
	loja.abrir_tela(mapa)
	await _esperar(0.3)
	checar(mapa.no_mapa(Vector3(0, 0, 7)).x > 0 and mapa.no_mapa(longe["pos"]).x >= 0 and mapa.no_mapa(longe["pos"]).x <= TelaMapa.TAMANHO.x,
		"o mapa mostra a loja e os endereços longe dentro dele")
	loja.fechar_tela()
	Jogo.fase = "fechando"
	checar(d.ocioso(), "sem delivery pendente, o dia pode fechar")
	loja.queue_free()
	Jogo.demo = false
	await _esperar(0.2)


func _teste_dia_especial() -> void:
	print("Críticos e eventos (dia 5+), rival do outro lado da rua e fiscal")
	Jogo.novo_jogo("mina")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var com_evento := 0
	for i in 40:
		DiaEspecial.sortear(2, rng, ["x_burger"])
		com_evento += 1 if DiaEspecial.tipo() != "" else 0
	Jogo.rival = {}
	DiaEspecial.sortear(2, rng, ["x_burger"])
	checar(com_evento == 0 and not Jogo.rival.is_empty() and Jogo.evento_dia.has("rival_abriu") and DiaEspecial.jogada_rival() == "normal",
		"antes do dia 5 não tem evento; a filial do Bigode abre no dia 2 (e o Bigode vem falar com você)")
	var tipos := {}
	for i in 60:
		DiaEspecial.sortear(6, rng, ["x_burger"])
		tipos[DiaEspecial.tipo()] = true
	checar(tipos.has("critico") and tipos.has("rush") and tipos.has("chuva") and tipos.has("festival") and tipos.has(""),
		"do dia 5 em diante sorteia crítico, rush, chuva, festival (ou dia comum)")
	checar(DiaEspecial.rival_aberto() and DiaEspecial.jogada_rival() in DiaEspecial.JOGADAS_RIVAL, "o rival abre e faz uma jogada por dia")
	Jogo.evento_dia = {"tipo": "rush"}
	Jogo.rival = {}
	checar(DiaEspecial.mult_intervalo(0.5) < 0.6 and is_equal_approx(DiaEspecial.mult_intervalo(0.1), 1.0), "rush: clientes em dobro só no meio do dia")
	checar(DiaEspecial.mult_gorjeta("x_burger", 0.5) > 1.0, "e gorjeta maior no rush")
	Jogo.evento_dia = {"tipo": "chuva"}
	checar(DiaEspecial.mult_intervalo(0.5) > 1.0 and DiaEspecial.mult_paciencia() > 1.0 and DiaEspecial.mult_delivery() < 1.0,
		"chuva: menos gente, mais paciência, mais delivery")
	Jogo.evento_dia = {"tipo": "festival", "receita": "x_salada"}
	checar(DiaEspecial.mult_gorjeta("x_salada", 0.1) > 1.2 and is_equal_approx(DiaEspecial.mult_gorjeta("x_burger", 0.1), 1.0),
		"festival: a receita do dia dá gorjeta melhor")
	Jogo.rival = {"aberto": 4, "vitorias": 0, "jogada": "promocao"}
	Jogo.evento_dia = {}
	checar(DiaEspecial.mult_intervalo(0.5) > 1.1, "promoção do rival: vem menos gente")
	Jogo.rival["jogada"] = "boato"
	checar(DiaEspecial.mult_paciencia() < 1.0, "boato do rival: clientes com menos paciência")
	Jogo.rival["jogada"] = "normal"
	Jogo.dia = 6
	checar(DiaEspecial.placar_rival(4.9, 10) != "" and int(Jogo.rival["vitorias"]) == 1, "nota média melhor que a dele: ganha o dia do rival")
	Jogo.rival["vitorias"] = 3
	DiaEspecial.sortear(7, rng, [])
	checar(DiaEspecial.jogada_rival() == "fechado", "apanhou 3 dias seguidos: o rival fecha um dia")
	# crítico: entra no meio do dia, avalia e mexe na reputação
	Jogo.evento_dia = {"tipo": "critico"}
	Jogo.rival = {"aberto": 4, "vitorias": 0, "jogada": "promocao"}
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	if loja._tela_aberta != null:
		loja.fechar_tela()
	checar(loja.rival != null and loja.rival._placa.text == Dados.t("rival_placa_promocao"), "a Bigode Lanches aparece do outro lado da rua com a placa do dia")
	Jogo.fase = "aberta"
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos", 240)) * 0.35
	loja._eventos_do_dia()
	checar(loja._critico_vem, "chegou a hora do crítico")
	loja._novo_cliente()
	var crit: Cliente = loja.clientes.back()
	checar(crit.critico and crit.tipo == "exigente", "o próximo cliente é o crítico (exigente)")
	var rep := Jogo.reputacao
	loja.anotar_pedido(crit, "teste")
	crit.receber_lanche({"tipo": "lanche", "ingredientes": crit.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]}, 1.0)
	checar(Jogo.reputacao > rep, "lanche certinho pro crítico: reputação sobe")
	# fiscal: avisa, vem e julga
	for s in loja.sujeiras:
		s.queue_free()
	loja.sujeiras.clear()  # o crítico pode ter deixado sujeira ao sair
	var limpo := Fiscal.avaliar(loja)
	checar(bool(limpo["aprovado"]), "loja limpa: o fiscal aprova")
	loja.criar_sujeira()
	loja.criar_sujeira()
	var sujo := Fiscal.avaliar(loja)
	checar(not bool(sujo["aprovado"]) and int(sujo["problemas"]) == loja.sujeiras.size() and float(sujo["multa"]) > 0.0, "sujeira no chão vira multa")
	var din := Jogo.dinheiro
	var f := loja.chamar_fiscal()
	f._julgar()
	checar(Jogo.dinheiro < din and bool(Jogo.evento_dia.get("fiscal_veio", false)), "o fiscal multa e não volta no mesmo dia")
	loja.queue_free()
	Jogo.evento_dia = {}
	Jogo.rival = {}
	await _esperar(0.2)


func _teste_especial_e_fluxo() -> void:
	print("Especial da casa e layout da cozinha como estratégia")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	checar(EspecialDaCasa.liberado() and not EspecialDaCasa.opcoes().is_empty(), "no nível da demo dá pra criar o especial")
	var extras: Array = EspecialDaCasa.opcoes().slice(0, 3)
	EspecialDaCasa.criar("Lanchão da Mina", extras)
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo)["cardapio"]
	checar(cardapio.has("especial_casa") and Dados.nome_receita("especial_casa") == "Lanchão da Mina", "o especial entra no cardápio com o nome que você deu")
	checar((cardapio["especial_casa"]["ingredientes"] as Array) == ["pao", "carne"] + extras, "pão, carne e o que você escolheu")
	checar(Jogo.receitas_disponiveis().has("especial_casa"), "os clientes já podem pedir")
	var salvo := Jogo.para_dict()
	Jogo.novo_jogo("mina")
	checar(not cardapio.has("especial_casa"), "jogo novo: sem especial")
	Jogo.de_dict(salvo)
	checar(cardapio.has("especial_casa"), "e volta quando carrega o save")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var t := TelaEspecial.new()
	t.loja = loja
	loja.abrir_tela(t)
	await _esperar(0.3)
	checar(t._botoes.size() > 0 and not t._criar.disabled, "a tela do especial mostra os ingredientes e o botão")
	loja.fechar_tela()
	var av := FluxoCozinha.avaliar(loja)
	checar(float(av["nota"]) >= 1.0 and float(av["nota"]) <= 5.0 and not (av["ligacoes"] as Array).is_empty(), "o fluxo da cozinha tem nota de 1 a 5")
	var b := loja.bancada
	var antes := float(av["mult"])
	var pos := b.global_position
	b.global_position = pos + Vector3(0, 0, 14)  # bancada lá na rua
	var longe := FluxoCozinha.avaliar(loja)
	checar(float(longe["nota"]) < float(av["nota"]) and float(longe["mult"]) > antes, "bancada longe de tudo: nota cai e o cozinheiro demora mais")
	checar(FluxoCozinha.texto(longe).find("m") > 0, "o aviso diz qual caminho está comprido")
	b.global_position = loja.chapa.global_position + Vector3(0.9, 0, 0)
	var perto := FluxoCozinha.avaliar(loja)
	checar(float(perto["mult"]) <= antes + 0.001, "bancada colada na chapa: mais rápido")
	b.global_position = pos
	loja.queue_free()
	Jogo.especial = {}
	EspecialDaCasa.aplicar()
	Jogo.demo = false
	await _esperar(0.2)


func _teste_carreira() -> void:
	print("Carreira do funcionário (nível, felicidade, habilidades)")
	var f := {"nome": "Teste", "funcao": "cozinheiro", "trait": "cantor", "salario": 40.0}
	checar(Carreira.nivel(f) == 1 and Carreira.felicidade(f) == 70.0, "começa nível 1, felicidade 70")
	var t1 := Carreira.mult_tempo(f)
	for i in Carreira.xp_para(1):
		Carreira.ganhar(f)
	checar(Carreira.nivel(f) == 2, "6 tarefas: nível 2")
	checar(Carreira.mult_tempo(f) < t1, "nível maior: mais rápido")
	while Carreira.nivel(f) < 3:
		Carreira.ganhar(f)
	checar(Carreira.escolhas_pendentes(f) == 1, "nível 3: uma habilidade pra escolher")
	checar(Carreira.escolher(f, "agil") and not Carreira.escolher(f, "caprichoso"), "escolhe uma, a próxima só no nível 6")
	checar(Carreira.opcoes(f).size() == 2 and Carreira.tem_habilidade(f, "agil"), "ágil aprendida")
	while Carreira.nivel(f) < 8:
		Carreira.ganhar(f)
	checar(Carreira.qualidade(f) == 2 and Carreira.mult_gorjeta(f) > 1.25, "nível 8: lanche ouro, gorjeta maior")
	f["tarefas_hoje"] = 60
	checar(Carreira.variacao_do_dia(f, 0.0) < 0.0, "sobrecarga deixa chateado")
	Carreira.fim_do_dia([f], 0.0)
	checar(Carreira.felicidade(f) < 70.0 and int(f["tarefas_hoje"]) == 0, "fim do dia aplica e zera as tarefas")
	f["felicidade"] = 20.0
	var lento := Carreira.mult_tempo(f)
	checar(Carreira.mult_sono({"felicidade": 20.0}) == 2.0, "triste cochila mais")
	var antes_sal := float(f["salario"])
	checar(Carreira.dar_aumento(f) > 0.0 and float(f["salario"]) > antes_sal and Carreira.felicidade(f) == 45.0, "aumento: salário e felicidade sobem")
	checar(Carreira.dar_aumento(f) == 0.0, "um aumento por dia")
	checar(Carreira.mult_tempo(f) < lento, "menos triste, menos lento")


func _teste_decoracao_local() -> void:
	print("Decoração no lugar (mesa e balcão)")
	checar(Charme.tipo_enfeite("planta_vaso") == "planta" and Charme.tipo_enfeite("luminaria_chao") == "luz" \
		and Charme.tipo_enfeite("quadro_menu") == "arte", "tipos de enfeite")
	var loja := _nova_loja()
	await _esperar(0.1)
	var mesa: ObjetoLoja = null
	for o in loja.pecas:
		if loja.eh_mesa(o):
			mesa = o
			break
	checar(mesa != null, "achou uma mesa")
	var antes := Charme.mult_gorjeta_local(loja.decoracao_mesa(mesa))
	var p := mesa.global_position
	for id in ["planta_vaso", "luminaria_chao", "quadro_menu"]:
		loja.colocar_peca({"id": id, "pos": [p.x + 0.6, 0, p.z + 0.6]})
	var info := loja.decoracao_mesa(mesa)
	checar(bool(info["completo"]), "planta + luz + quadro: cantinho completo")
	checar(Charme.mult_gorjeta_local(info) > antes + 0.1, "mesa enfeitada dá mais gorjeta")
	var longe := Charme.local(loja.enfeites(), p + Vector3(20, 0, 0), 2.0)
	checar(float(longe["pontos"]) == 0.0, "enfeite longe não conta")
	loja.queue_free()
	await _esperar(0.1)


func _teste_bandeja_solta() -> void:
	print("Bandeja: larga onde quiser, junta as coisas e entrega")
	var loja := _nova_loja()
	await _esperar(0.1)
	var j := loja.jogador
	j.esvaziar_mao()
	j.segurar({"tipo": "bandeja", "itens": []})
	j.soltar_item()
	await _esperar(0.3)
	var solta: ItemSolto = null
	for n in get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		if (n as ItemSolto).eh_bandeja():
			solta = n
	checar(solta != null and j.mao_vazia(), "soltar: a bandeja fica no lugar, não volta pra prateleira")
	j.segurar({"tipo": "bebida", "sabor": "refri"})
	checar(solta.acao(j) == Dados.t("acao_por_na_bandeja"), "com bebida na mão: Pôr na bandeja")
	solta.interagir(j)
	checar(j.mao_vazia() and (solta.item["itens"] as Array).size() == 1, "bebida foi pra bandeja")
	j.segurar({"tipo": "lanche", "ingredientes": ["pao", "carne", "pao"], "numero": 7})
	solta.interagir(j)
	var itens: Array = solta.item["itens"]
	checar(itens.size() == 1 and str(itens[0].get("bebida", "")) == "refri", "a bebida solta grudou no lanche")
	j.segurar({"tipo": "fritas", "ponto": "pronto"})
	solta.interagir(j)
	checar(itens.size() == 1 and str(itens[0].get("fritas", "")) == "pronto", "fritas entram no lanche da bandeja")
	solta.interagir(j)
	checar(j.segura("bandeja"), "mão vazia: pega a bandeja de volta")
	var l := j.lanche_da_bandeja(7, true)
	checar(str(l.get("bebida", "")) == "refri" and str(l.get("fritas", "")) == "pronto", "entrega o combo junto")
	var cheia := []
	for k in 3:
		Bandeja.por(cheia, {"tipo": "lanche", "numero": k + 1})
	checar(not Bandeja.cabe(cheia, {"tipo": "lanche"}) and Bandeja.cabe(cheia, {"tipo": "bebida", "sabor": "suco"}), "cheia de lanche: só cabe o que gruda neles")
	loja.queue_free()
	await _esperar(0.1)


func _teste_obra() -> void:
	print("Obra: demo sem forno na parede, cozinha cresce, parede da cozinha anda")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.2)
	var r := loja.retangulo_lote()
	checar(r.position.y <= -5.9 and r.size.x >= 14.9, "demo vem ampliada (15 m, cozinha funda)")
	var dentro := true
	for o in loja.pecas:
		if o.id_peca in ["forno_cupula", "bancada_massa", "estufa_carnes", "geladeira", "chapa", "pia_simples"]:
			var meia := maxf(o.tamanho.x, o.tamanho.z) / 2.0
			var ok := o.position.z - meia > r.position.y - 0.25 and absf(o.position.x) + 0.3 < r.end.x
			if not ok:
				print("    fora: ", o.id_peca, " ", o.position)
			dentro = dentro and ok
	checar(dentro, "forno, bancada e cozinha dentro das paredes")
	checar(loja.tem_pizzaria(), "demo continua com pizzaria")
	loja.queue_free()
	await _esperar(0.1)
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	loja = _nova_loja()
	await _esperar(0.1)
	var gel: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "geladeira":
			gel = o
	var geladeira_z: float = gel.position.z
	Jogo.nivel = 6
	Jogo.dinheiro = 99999.0
	checar(loja.ampliar(), "ampliou")
	checar(is_equal_approx(loja.retangulo_lote().position.y, -5.0) and is_equal_approx(gel.position.z, geladeira_z - 1.0),
		"ampliação: a cozinha fica 1 m mais funda e a geladeira vai junto com o fundo")
	var z0 := loja.z_cozinha()
	var janela_z := -999.0
	checar(loja.motivo_mover_parede_cozinha(0.5) == "", "dá pra empurrar a parede da cozinha pro salão")
	checar(loja.mover_parede_cozinha(0.5) and is_equal_approx(loja.z_cozinha(), z0 + 0.5), "parede andou 0,5 m")
	for o in loja.pecas:
		if o.id_peca == "janela_entrega":
			janela_z = o.position.z
	checar(is_equal_approx(janela_z, z0 + 0.5), "a janela de entrega foi junto")
	checar(loja.motivo_mover_parede_cozinha(-3.0) != "", "não deixa espremer a cozinha até sumir")
	checar(bool(Dados.peca("parede").get("movel", false)) and Construcao.new().has_method("_pose_obra"), "módulo de parede é móvel")
	loja.queue_free()
	await _esperar(0.1)


func _teste_moto() -> void:
	print("Moto do jogador: sobe, anda rápido, não entra na loja, desce")
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	await _esperar(0.2)
	var j := loja.jogador
	var m := loja.moto
	checar(m != null and m.acao(j) == Dados.t("acao_subir_moto"), "moto parada na calçada: Subir na moto")
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	checar(j.moto == m and m.get_parent() == j, "subiu: a moto vai junto")
	j.rotation.y = PI / 2.0  # olhando pra -x, ao longo da calçada
	var antes := j.global_position
	j.mover_toque = Vector2(0, -1)
	await _esperar(2.0)
	j.mover_toque = Vector2.ZERO
	var andou := Vector2(j.global_position.x - antes.x, j.global_position.z - antes.z).length()
	checar(andou > 10.0, "de moto anda bem mais rápido que a pé (%.1f m em 2 s)" % andou)
	checar(j.acao_atual == Dados.t("acao_descer_moto"), "em cima da moto a ação é descer")
	# de frente pra loja: para na porta
	j.global_position = Vector3(0, 0.1, 12.0)
	j.rotation.y = 0.0
	m.velocidade = 0.0
	j.mover_toque = Vector2(0, -1)
	await _esperar(2.0)
	j.mover_toque = Vector2.ZERO
	checar(j.global_position.z > loja.retangulo_lote().end.y, "a moto não entra na loja")
	j.interagir()
	checar(j.moto == null and m.get_parent() == loja and m.acao(j) == Dados.t("acao_subir_moto"), "desceu: a moto fica onde parou")
	m.estacionar()
	checar(m.position.is_equal_approx(MotoJogador.PARADA), "de manhã volta pra vaga")
	loja.queue_free()
	await _esperar(0.1)


func _teste_modo_obra() -> void:
	print("Modo obra (visto de cima, estilo FreePlay): paredes, cômodo, tinta dupla, piso, missões, porão")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	await _esperar(0.1)
	Jogo.dinheiro = 99999.0
	Jogo.fase = "aberta"
	checar(loja.motivo_obra() == "obra_loja_aberta", "não abre com a loja aberta")
	Jogo.fase = "fechada"
	checar(loja.abrir_obra() and loja.modo_obra != null, "abre o modo obra")
	var m := loja.modo_obra
	await _esperar(0.1)
	checar(m.cam.current and loja.jogador.bloqueado and not loja.hud.visible, "câmera de cima, jogador parado, HUD some")
	checar(loja.teto == null or not loja.teto.visible, "sem teto")
	var d0 := m.distancia
	m.distancia *= 0.5
	m._atualizar_camera()
	checar(m.cam.global_position.y < d0, "zoom aproxima")
	# parede: 3 m numa linha no salão
	var antes := loja.pecas.size()
	var mods := m._linha(Vector3(-2, 0, 3), Vector3(1, 0, 3))
	checar(mods.size() == 3, "linha de 3 m = 3 módulos")
	m._construir(mods, false)
	checar(loja.pecas.size() == antes + 3 and int(Jogo.contadores.get("paredes_feitas", 0)) == 3, "levantou 3 m de parede e contou")
	var parede: ObjetoLoja = loja.pecas[loja.pecas.size() - 1]
	# cômodo ainda trancado
	m.escolher("comodo")
	checar(m.ferramenta == "parede", "cômodo trancado antes da missão")
	# tinta dupla: um lado de cada cor
	var tintas: Array = Dados.construcao["reforma"]["pinturas"].keys()
	checar(loja.pintar_lado(parede, "frente", str(tintas[0])) and loja.pintar_lado(parede, "tras", str(tintas[1])), "pintou os dois lados")
	var dados: Dictionary = parede.get_meta("dados", {})
	checar(dados.get("tinta_frente") == tintas[0] and dados.get("tinta_tras") == tintas[1], "cada lado guarda sua cor no layout")
	checar(parede.visual != null and parede.visual.get_child_count() >= 2 or parede.find_children("*", "MeshInstance3D", true, false).size() >= 2, "dois visuais (frente e trás)")
	loja.pintar_lado(parede, "frente", str(tintas[2]))
	for o in loja.pecas.slice(antes):
		if o != parede:
			loja.pintar_lado(o, "frente", str(tintas[2]))
	# piso
	var pisos: Array = Dados.construcao["reforma"]["pisos"].keys()
	checar(loja.pintar_piso(Rect2(-3, 2, 2, 2), str(pisos[1])), "pintou um pedaço do chão")
	checar((loja.layout.get("pisos_area", []) as Array).size() == 1, "área de piso salva no layout")
	# missão 1
	var m1 := Obra.atual()
	checar(str(m1.get("id")) == "maos_a_obra" and Obra.pronta(loja, m1), "missão 1 pronta (3 paredes, 4 lados, 1 piso)")
	var din := Jogo.dinheiro
	checar(Obra.concluir(loja, m1) and Obra.liberado("comodo") and Jogo.dinheiro > din, "concluiu: libera cômodo e paga")
	m.escolher("comodo")
	checar(m.ferramenta == "comodo", "agora a ferramenta cômodo funciona")
	var per := m._perimetro(Vector3(-3, 0, 0.0), Vector3(-1, 0, 2.0))
	checar(per.size() == 8, "cômodo 2x2 = 8 módulos de parede")
	# mover: escolhe uma mesa e arrasta pra fora do lote (fica vermelho e volta)
	var mesa: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "mesa":
			mesa = o
	if mesa != null:
		var pos0 := mesa.global_position
		m.escolher("mover")
		m._selecionar(mesa, false)
		m._arrastar_peca(pos0 + Vector3(40, 0, 0))
		checar(not m._sel_ok, "fora do lote não cabe")
		m._soltar_selecao(false)
		checar(mesa.global_position.is_equal_approx(pos0), "solta inválida: volta pro lugar")
	# comprar pelo catálogo
	var n := loja.pecas.size()
	checar(m.comprar("planta_vaso"), "comprou um vaso pelo catálogo")
	checar(loja.pecas.size() == n + 1, "catálogo põe a peça na loja")
	m.fechar()
	await _esperar(0.1)
	checar(loja.modo_obra == null and loja.jogador.camera.current and not loja.jogador.bloqueado and loja.hud.visible, "fechou e voltou ao normal")
	# porão: entrega vai direto pro estoque
	Jogo.obra["liberados"] = ["porao"]
	checar(Obra.liberado("porao"), "porão liberado")
	Jogo.salvar()
	var salvo := Jogo.obra.duplicate(true)
	Jogo.carregar()
	checar(Jogo.obra.get("liberados") == salvo.get("liberados"), "obra vai pro save")
	loja.queue_free()
	await _esperar(0.1)


func _teste_andar2() -> void:
	print("2º andar: escada, laje com vão, peça lá em cima, guarda-corpo")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.dinheiro = 99999.0
	checar(not Jogo.movel_liberado("escada"), "escada trancada antes da missão Laje")
	Jogo.obra = {"feitas": ["maos_a_obra", "patio", "laje"], "liberados": ["comodo", "patio", "andar2"]}
	checar(Jogo.movel_liberado("escada"), "escada liberada com o 2º andar")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.1)
	checar(loja.teto.get_node_or_null("Laje") != null, "teto virou laje andável")
	checar(loja.abrir_obra(), "abre o modo obra")
	var m := loja.modo_obra
	m.alvo = Vector3(-3.0, 0, 3.0)
	m._atualizar_camera()
	checar(m.comprar("escada"), "comprou a escada")
	var esc: ObjetoLoja = null
	for o in loja.pecas:
		if o is Escada:
			esc = o
	checar(esc != null and m._sel_ok, "escada no térreo, cabe")
	m._soltar_selecao(false)
	loja.layout_mudou()
	await _esperar(0.1)
	checar(loja._celulas_vao().size() == 4, "laje com vão de 4 m² em cima da escada (%d)" % loja._celulas_vao().size())
	# a rampa: no meio da escada o chão fica a meia altura; no topo, na altura do andar
	var espaco := loja.get_world_3d().direct_space_state
	var meio := esc.global_position
	var hit := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(meio + Vector3(0, 6, 0), meio + Vector3(0, -1, 0), 1))
	checar(not hit.is_empty() and absf(float(hit["position"].y) - Loja.ALTURA_ANDAR / 2.0) < 0.3, "meio da escada a meia altura (%.2f)" % (hit.get("position", Vector3.ZERO).y))
	m.trocar_andar()
	checar(m.andar == 1 and loja.teto.visible, "modo obra no 2º andar")
	m.alvo = Vector3(2, Loja.ALTURA_ANDAR, 0)
	m._atualizar_camera()
	checar(m.comprar("planta_vaso"), "comprou um vaso lá em cima")
	var vaso: ObjetoLoja = m._sel
	checar(vaso != null and absf(vaso.position.y - Loja.ALTURA_ANDAR) < 0.01, "vaso na altura da laje")
	m._arrastar_peca(Vector3(esc.position.x, Loja.ALTURA_ANDAR, esc.position.z))
	checar(not m._sel_ok, "não dá pra tampar o vão da escada")
	m._arrastar_peca(Vector3(2, Loja.ALTURA_ANDAR, 0))
	checar(m._sel_ok, "longe do vão, cabe")
	m._confirmar_peca()
	m._soltar_selecao(false)
	var mods := m._linha(Vector3(0, 0, -1), Vector3(2, 0, -1))
	m._construir(mods, false)
	checar(absf((loja.pecas[loja.pecas.size() - 1] as ObjetoLoja).position.y - Loja.ALTURA_ANDAR) < 0.01, "parede construída no 2º andar")
	m.trocar_andar()
	checar(not vaso.visible and vaso.collision_layer == 0, "no térreo, o andar de cima some e não pega toque")
	m.fechar()
	await _esperar(0.1)
	checar(vaso.visible and vaso.collision_layer != 0, "fechou: o 2º andar volta")
	var laje := loja.teto.get_node_or_null("Laje") as StaticBody3D
	checar(laje != null and laje.collision_layer == 1, "laje com colisão de novo")
	# jogador subindo: anda pra frente na escada e chega lá em cima
	var j := loja.jogador
	j.global_position = esc.global_position + esc.global_transform.basis.z * 2.6 + Vector3(0, 0.1, 0)
	j.rotation.y = esc.rotation.y
	j.mover_toque = Vector2(0, -1)
	for i in 200:
		await get_tree().physics_frame
	j.mover_toque = Vector2.ZERO
	checar(j.global_position.y > Loja.ALTURA_ANDAR - 0.2, "o jogador sobe a escada andando (y=%.2f)" % j.global_position.y)
	loja.queue_free()
	await _esperar(0.1)


## Põe o jogador num lugar, olhando pra um lado, e espera a mira automática da vista de cima.
func _ir_para(j: Jogador, pos: Vector3, olhar_pra: Vector3) -> void:
	j.global_position = Vector3(pos.x, pos.y + 0.03, pos.z)
	j.rotation.y = atan2(pos.x - olhar_pra.x, pos.z - olhar_pra.z)
	j.velocity = Vector3.ZERO
	for i in 7:
		await get_tree().physics_frame


func _teste_vista_cima() -> void:
	print("Vista de cima: atende um cliente inteiro sem mirar, e volta pra primeira pessoa")
	Jogo.vista = "primeira"
	var loja := _nova_loja()
	await _esperar(0.2)
	var j := loja.jogador
	checar(not j.visto_de_cima() and j.camera.current, "começa em primeira pessoa")
	var alturas := {}
	for o in loja.pecas:
		alturas[o] = o.visual.scale.y
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_C
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _esperar(0.7)
	checar(j.visto_de_cima() and loja.vista.cam.current and Jogo.vista == "cima", "a tecla C passa pra câmera de cima")
	checar(loja.vista.cam.global_position.y > 6.0 and loja.teto.visible, "câmera no alto; o teto (e as luzes dele) continua lá")
	checar(loja.vista.cam.cull_mask & VistaCima.CAMADA_TETO == 0, "a câmera de cima não desenha o teto")
	checar(j.mao.get_parent() == j and j.find_child("CorpoJogador", false, false) != null, "aparece o seu boneco, com a mão nele")
	var baixas := loja.pecas.filter(func(o): return ModoObra._eh_parede(o) and o.visual.scale.y < alturas[o] * 0.5).size()
	checar(baixas > 0, "paredes que tampam a vista ficam baixas (%d)" % baixas)
	# andar: pra cima na tela é sempre pro fundo da loja, não importa pra onde o boneco olha
	j.global_position = Vector3(0, 0.05, 4.0)
	j.rotation.y = 2.0
	j.mover_toque = Vector2(0, -1)
	await _esperar(0.5)
	j.mover_toque = Vector2.ZERO
	checar(j.global_position.z < 3.0 and absf(j.global_position.x) < 0.1 and absf(wrapf(j.rotation.y, -PI, PI)) < 0.2,
		"joystick pra cima anda pro fundo e o boneco vira")
	# atendimento inteiro só com andar e o botão de ação
	loja.abrir_loja()
	loja._novo_cliente()
	Engine.time_scale = 8.0
	for i in 60:
		if loja.cliente_aguardando_anotacao() != null:
			break
		await _esperar(1.0)
	Engine.time_scale = 1.0
	var c := loja.cliente_aguardando_anotacao()
	checar(c != null, "cliente no balcão")
	if c != null:
		var atras := Vector3(c.global_position.x, 0, c.global_position.z - 1.7)
		await _ir_para(j, atras, c.global_position)
		checar(j.alvo == c and j.acao_atual == Dados.t("acao_anotar"), "do outro lado do balcão: anotar")
		j.interagir()
		checar(loja.tickets.size() == 1, "anotou o pedido")
		var ch := loja.chapa
		await _ir_para(j, ch.global_position + Vector3(0, 0, 1.0), ch.global_position)
		checar(j.alvo == ch, "na frente da chapa, a mira é a chapa (%s)" % [j.alvo])
		j.interagir()
		checar(ch.carnes.size() == 1, "pôs a carne")
		await _ir_para(j, ch.global_position + Vector3(0, 0, 1.0), ch.global_position + Vector3(0, 0, 5))
		checar(j.alvo != ch, "de costas pra chapa, não usa ela")
		await _ir_para(j, Vector3(ch.global_position.x, 0, loja.z_cozinha() + 0.6), ch.global_position)
		checar(j.alvo != ch, "do outro lado da parede da cozinha, não usa a chapa")
		for ing in c.pedido.esperado(Dados.ramo("lanchonete")):
			if ing == "carne":
				loja.bancada.adicionar_carne("ponto")
			else:
				loja.bancada.adicionar(ing)
		if c.pedido.fritas:
			loja.bancada.por_fritas("ponto")
		j.segurar(loja.bancada.embrulhar())
		await _ir_para(j, atras, c.global_position)
		checar(j.alvo == c, "com o lanche na mão, a mira é o cliente")
		j.interagir()
		checar(c.estado == "saindo" and loja.dinheiros.size() == 1, "entregou e o dinheiro ficou no balcão")
		var nota: Node3D = loja.dinheiros[0]
		await _ir_para(j, Vector3(nota.global_position.x, 0, nota.global_position.z - 0.9), nota.global_position)
		checar(j.alvo == nota, "mira no dinheiro")
		j.interagir()
		var cx := loja.caixa.global_position
		await _ir_para(j, Vector3(cx.x, 0, cx.z - 0.9), cx)
		checar(j.alvo == loja.caixa, "mira no caixa")
		var antes := Jogo.dinheiro
		j.interagir()
		checar(Jogo.dinheiro > antes and j.mao_vazia(), "dinheiro no caixa")
	# soltar e pegar de volta
	j.segurar({"tipo": "bebida", "sabor": "refrigerante"})
	await _ir_para(j, Vector3(0, 0, 4.5), Vector3(0, 0, 2.0))
	j.soltar_item()
	await _esperar(0.4)
	checar(j.mao_vazia() and j.alvo is ItemSolto, "soltou no chão e a mira já pega de volta (mão %s, alvo %s, itens %s)" % [j.segurando, j.alvo, get_tree().get_nodes_in_group(ItemSolto.GRUPO).map(func(x): return x.global_position)])
	j.interagir()
	checar(j.segura("bebida"), "pegou de volta")
	j.esvaziar_mao()
	# móvel: levantar e colocar (sem cliente no caminho)
	loja._proximo_cliente = 9999.0
	loja.fila_pedido.clear()
	for cs in loja.clientes.duplicate():
		loja.clientes.erase(cs)
		cs.queue_free()
	var mesa: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "mesa":
			mesa = o
			break
	if mesa != null:
		var m0 := mesa.global_position
		await _ir_para(j, m0 + Vector3(0, 0, 1.0), m0)
		checar(j.alvo_mover == mesa, "perto da mesa dá pra mover ela")
		j.mover()
		await _ir_para(j, Vector3(-1.0, 0, 4.5), Vector3(-1.0, 0, 0))
		checar(j.segura("movel") and not j.acao_atual.begins_with("!"), "carregando: dá pra colocar (%s)" % j.acao_atual)
		j.interagir()
		checar(j.mao_vazia() and mesa.global_position.distance_to(m0) > 0.5, "colocou a mesa em outro lugar")
	# modo obra e moto: a vista de cima dá licença e depois volta
	Jogo.fase = "fechada"
	checar(loja.abrir_obra(), "abre o modo obra")
	checar(not j.visto_de_cima() and loja.modo_obra.cam.current, "na obra vale a câmera da obra")
	loja.modo_obra.fechar()
	await _esperar(0.2)
	checar(j.visto_de_cima() and loja.vista.cam.current, "saiu da obra: volta de cima")
	loja.moto.subir(j)
	await _esperar(0.1)
	checar(not j.visto_de_cima() and j.camera.current, "de moto é primeira pessoa")
	loja.moto.descer()
	await _esperar(0.1)
	checar(j.visto_de_cima(), "desceu da moto: volta de cima")
	# bancada: a câmera de perto entra e devolve pra de cima
	loja.abrir_montagem(loja.bancada)
	await _esperar(0.6)
	checar(not loja.vista.cam.current and not loja.vista._corpo.visible, "na bancada o boneco não fica na frente")
	(loja._tela_aberta as TelaMontagem)._on_x()
	await _esperar(0.8)
	checar(loja.vista.cam.current, "saiu da bancada: câmera de cima de novo")
	var salvo := Jogo.para_dict()
	checar(str(salvo.get("vista")) == "cima", "a escolha vai pro save")
	# de volta: tudo como era
	loja.trocar_vista()
	await _esperar(0.1)
	checar(j.camera.current and j.mao.get_parent() == j.camera and j.mao.scale.is_equal_approx(Vector3.ONE), "voltou pra primeira pessoa, com a mão no lugar")
	var tortas := loja.pecas.filter(func(o): return alturas.has(o) and o != loja.porta and not is_equal_approx(o.visual.scale.y, alturas[o])).map(func(o): return "%s %.2f/%.2f" % [o.id_peca, o.visual.scale.y, alturas[o]])
	checar(tortas.is_empty(), "paredes voltaram à altura (tortas: %s)" % [tortas])
	checar(not loja.vista._corpo.visible and loja.hud._mira.visible, "sem boneco e com o pontinho da mira")
	Jogo.vista = "primeira"
	loja.queue_free()
	await _esperar(0.1)


## Loja da demo, cheia de máquinas: parado na frente de cada uma, a mira automática acha ela.
func _teste_vista_estacoes() -> void:
	print("Vista de cima: todas as estações alcançáveis")
	Jogo.vista = "cima"
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var j := loja.jogador
	var erradas: Array = []
	var n := 0
	for o in loja.pecas:
		if not o.collision_layer & 2 or str(o.acao(j)) == "":
			continue
		n += 1
		var frente := o.global_position + o.global_transform.basis.z * (o.tamanho.z / 2.0 + 0.5)
		await _ir_para(j, Vector3(frente.x, 0, frente.z), o.global_position)
		if j.alvo != o and not (j.alvo != null and o.is_ancestor_of(j.alvo)):
			erradas.append("%s -> %s" % [o.id_peca, j.alvo.name if j.alvo != null else "nada"])
	checar(n >= 6 and erradas.is_empty(), "%d estações, erradas: %s" % [n, erradas])
	Jogo.demo = false
	Jogo.vista = "primeira"
	loja.queue_free()
	await _esperar(0.1)


# --- O bairro lembra ---------------------------------------------------------------------------

func _dado(semente := 5) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	return rng


## Um cliente pronto no balcão, com a conversa `causo` ("" = nenhuma).
func _no_balcao(loja: Loja, id: String, causo := "", receita := "x_burger") -> Cliente:
	var c := Cliente.new()
	c.fixo = ClientesFixos.por_id(id) if id != "" else {}
	loja.add_child(c)
	c.preparar(loja, 40 + loja.clientes.size(), "normal", _pedido(receita), _dado())
	if causo != "":
		c.conversa = Bairro.montar_conversa(causo, id, _dado())
	loja.clientes.append(c)
	loja.fila_pedido.append(c)
	loja._atualizar_filas()
	c._rota.clear()
	c.global_position = loja.ponto_pedido
	return c


func _teste_bairro_regras() -> void:
	print("Bairro: vínculo, fiado, apelido, boato e fama")
	Jogo.novo_jogo("mina")
	Jogo.dia = 5
	checar(Bairro.degrau("bia") == 0 and Bairro.mult_gorjeta("bia") == 1.0 and Bairro.mult_paciencia("bia") == 1.0, "desconhecido não muda nada na conta")
	Bairro.mudar_vinculo("bia", 7.5)
	checar(Bairro.degrau("bia") == 3 and Bairro.mult_gorjeta("bia") > 1.1, "de casa: gorjeta maior")
	checar(Bairro.marcado("bia", "presente"), "quem vira de casa promete um presente")
	# fiado: pendura, vence, paga
	Bairro.pendurar("bruno", 20.0)
	Bairro.pendurar("bruno", 500.0)
	checar(float(Bairro.pessoa("bruno")["deve"]) == float(Bairro.regra("fiado_teto")), "o fiado tem teto")
	checar(Bairro.devedores() == ["bruno"] and Bairro.marcado("bruno", "acerto"), "entrou no caderninho com dia de acerto")
	var antes := Jogo.dinheiro
	Bairro.cumprir({"quem": "bruno", "tipo": "pagar"}, null, null)
	checar(Jogo.dinheiro == antes + float(Bairro.regra("fiado_teto")) and Bairro.devedores().is_empty(), "pagou: dinheiro entra uma vez só")
	Bairro.cumprir({"quem": "bruno", "tipo": "pagar"}, null, null)
	checar(Jogo.dinheiro == antes + float(Bairro.regra("fiado_teto")), "quem não deve não paga de novo")
	checar(float(Jogo.registro["vendas"]) == 0.0 and float(Jogo.registro["bairro"]) > 0.0, "acerto de fiado não conta como venda do dia")
	# quem tem vergonha some e volta
	Bairro.pendurar("enzo", 10.0)
	Bairro.pessoa("enzo")["palavra"] = -100.0
	Bairro.pessoa("enzo")["falhas"] = 5
	for i in 12:
		if not Bairro.sumido("enzo"):
			Bairro._resolver_acerto({"quem": "enzo"}, _dado(i))
	checar(Bairro.sumido("enzo") and Bairro.marcado("enzo", "causo"), "sem dinheiro, passa do outro lado da rua, mas marca de voltar")
	# apelidos: 3 diferentes, tirados do que aconteceu
	Bairro.estado()["pessoas"]["fr_1"] = {"vinculo": 1.0, "palavra": 70, "deve": 0.0, "modelo": "cliente_normal_13", "tipo": "normal", "rosto": true, "pistas": ["sem:picles", "receita:x_burger"], "pedido": {}}
	Jogo.fixos["fr_1"] = {"visitas": 1, "dia": 4, "ultima_nota": 5.0}
	var nomes := Bairro.apelidos("fr_1", _dado())
	checar(nomes.size() == 3 and nomes[0] != nomes[1] and nomes[1] != nomes[2] and nomes[0] != nomes[2], "3 apelidos diferentes: %s" % [nomes])
	Bairro.aplicar({"apelido": "  Sem Picles da Silva Sauro Terceiro "}, "fr_1", "apelido")
	checar(Bairro.nome("fr_1").length() <= 18 and not Bairro.pessoa("fr_1")["rosto"], "apelido digitado é aparado e vale")
	checar(ClientesFixos.por_id("fr_1").get("modelo") == "cliente_normal_13" and ClientesFixos.retrato(ClientesFixos.por_id("fr_1")) != null, "freguês novo tem rosto e retrato próprios")
	checar(ClientesFixos.lista().size() == 6, "os 6 da Marin continuam os 6 da Marin")
	var rng := _dado()
	var iguais := 0
	for i in 200:
		var qualquer := Cliente.new()
		if Bairro.modelos_em_uso().has(qualquer._sortear_modelo(rng)):
			iguais += 1
		qualquer.free()
	checar(iguais == 0, "cliente comum nunca sai com a cara de quem tem nome")
	# todos os causos montam, e toda opção pode ser aplicada
	Jogo.dinheiro = 5000.0
	var ruins := []
	for c in Dados.bairro["causos"]:
		if not c.has("id"):
			continue
		var quem: String = {"*": "bia", "vizinho": "bia", "fixo": "gabi", "fregues": "fr_1", "rosto": "fr_1", "bigode": Bairro.BIGODE}.get(str(c["quem"]), str(c["quem"]))
		var conv := Bairro.montar_conversa(c["id"], quem, rng)
		if (conv["opcoes"] as Array).size() < 2 or str(conv["fala"]).contains("{"):
			ruins.append(c["id"])
		for o in conv["opcoes"]:
			if str(o["t"]).contains("{") or str(o["r"]).contains("{"):
				ruins.append(c["id"])
			TelaConversa.motivo(o)
			if not (o.get("precisa_estoque", {}) is Dictionary):
				ruins.append("%s: precisa_estoque" % c["id"])
			for l in Bairro.aplicar((o["ef"] as Dictionary).duplicate(true), quem, c["id"]):
				if str(l).contains("{") or str(l).begins_with("conversa_"):
					ruins.append("%s: %s" % [c["id"], l])
	checar(ruins.is_empty(), "os %d causos montam e todas as respostas funcionam %s" % [Dados.bairro["causos"].size() - 1, ruins])
	# boatos têm limite e prazo
	Bairro.estado()["boatos"] = []
	for i in 9:
		Bairro.boato("teste", 0.5, 0.5, 1)
	checar(Bairro.mult_intervalo() > 0.7 and Bairro.mult_paciencia_rua() <= 1.33, "boato empilhado não estoura o movimento")
	Jogo.dia += 2
	Bairro.novo_dia(rng)
	checar(Bairro.boatos_de(Jogo.dia).filter(func(b): return b["t"] == "teste").is_empty(), "boato de um dia vale hoje e amanhã, e acaba")
	# fama: um jeito constante vira título, e o título muda quem vem
	Jogo.novo_jogo("mina")
	for d in 8:
		var clientes := []
		for i in 8:
			clientes.append({"folga": 0.5, "etapas": {"ponto": 5.0, "montagem": 5.0}})
		Bairro.fechar_dia({"clientes": clientes})
	checar(Bairro.fama() == "caprichada" and Bairro.peso_tipo("exigente") > 1.5, "uma semana caprichando vira Casa Caprichosa e traz exigente (%s)" % [Bairro.estado()["fama"]])


## 40 dias de bairro com escolhas ao acaso: nada cresce sem fim, ninguém some pra sempre e o save aguenta.
func _teste_bairro_mes() -> void:
	print("Bairro: 40 dias de vizinhança (simulado, só as regras)")
	Jogo.novo_jogo("mina")
	Jogo.xp = Jogo.xp_do_nivel(4)
	Jogo.nivel = 4
	Jogo.dinheiro = 3000.0
	var rng := _dado(42)
	var receitas := Jogo.receitas_disponiveis()
	var conversas := 0
	var causos := {}
	var maior_dia := 0
	var presentes := 0
	for d in 40:
		Jogo.fase = "aberta"
		var no_dia := 0
		Jogo.evento_dia = {"tipo": "critico"} if d % 9 == 4 else {}
		Jogo.rival = {"aberto": 2, "jogada": ["promocao", "boato", "normal"][rng.randi() % 3]}
		if d % 9 == 4:
			Bairro.fato("critico_bom")
		if d % 7 == 2:
			Bairro.fato("queimou")
		for i in 14:
			var v := Bairro.quem_vem(rng, [])
			Jogo.registro["atendidos"] = i
			var id := str(v.get("fixo", {}).get("id", ""))
			var c := Cliente.new()
			c.pedido = _pedido(receitas[rng.randi() % receitas.size()])
			c.fixo = v.get("fixo", {})
			c.tipo = "normal"
			c._modelo_id = "cliente_normal_%d" % (11 + rng.randi() % 20)
			if id == "":
				Bairro.talvez_lembrar(c, 4.5 if rng.randf() < 0.8 else 2.0, Bairro.pistas(c, {}, 4.0), rng)
				c.free()
				continue
			if not Bairro.eh_visitante(id):
				Jogo.registrar_fixo(id)
			var causo := str(v["causo"]) if str(v["causo"]) != "" else ("" if Bairro.eh_visitante(id) else Bairro.sortear_causo(id, rng, i * 17.0))
			if causo != "":
				Bairro.hoje()["ultima"] = i * 17.0
				causos[causo] = true
				conversas += 1
				no_dia += 1
				var conv := Bairro.montar_conversa(causo, id, rng)
				var pode: Array = conv["opcoes"].filter(func(o): return TelaConversa.motivo(o) == "")
				Bairro.aplicar(pode[rng.randi() % pode.size()]["ef"], id, causo, null, c)
			if str(v.get("item", {}).get("tipo", "")) == "presente":
				presentes += 1
			Bairro.cumprir(v.get("item", {}), null, c)
			if not Bairro.eh_visitante(id):
				if c.pedido.fiado != "":
					c.pagamento = {"valor": 18.0, "gorjeta": 1.0, "paga": true}
					Bairro.fechar_conta(c)
				Jogo.registrar_fixo(id, 4.5)
				Bairro.atendeu(id, 4.5, c.pedido)
			c.free()
		maior_dia = maxi(maior_dia, no_dia)
		Bairro.fechar_dia(Jogo.registro)
		Jogo.dia += 1
		Jogo.iniciar_dia()
		Bairro.novo_dia(rng)
		if d == 20:  # no meio: vai pro arquivo e volta
			Jogo.de_dict(JSON.parse_string(JSON.stringify(Jogo.para_dict())))
	var b := Bairro.estado()
	print("    %d conversas (máx. %d por dia), %d causos diferentes, %d fregueses com nome, %d presentes, R$ %.0f na rua, agenda %d, caixa R$ %.0f" % [
		conversas, maior_dia, causos.size(), Bairro.fregueses(false).size(), presentes, Bairro.total_na_rua(), b["agenda"].size(), Jogo.dinheiro])
	print("    nunca apareceram: ", Dados.bairro["causos"].filter(func(c): return c.has("id") and not causos.has(c["id"])).map(func(c): return c["id"]))
	checar(maior_dia <= Bairro.max_conversas() + 1, "nunca passa do teto de conversas por dia")
	checar(causos.size() >= 20, "em 40 dias aparecem bem mais que meia dúzia de histórias")
	checar(Bairro.fregueses(false).size() >= 4 and Bairro.fregueses().size() <= int(Bairro.regra("max_fregueses")) + 1, "o caderninho enche, mas não transborda")
	checar(Bairro.devedores().size() <= int(Bairro.regra("fiado_abertos_max")) and Bairro.total_na_rua() <= 240.0, "o fiado na rua é limitado")
	checar(b["agenda"].size() <= 25 and b["fatos"].size() <= 40, "agenda e memória não crescem sem fim")
	checar(presentes >= 1, "alguém virou de casa e trouxe presente")
	checar(b["pessoas"].keys().all(func(id): return int(b["pessoas"][id].get("sumido", 0)) <= Jogo.dia + 5), "ninguém some pra sempre")
	Jogo.novo_jogo("mina")


func _teste_bairro_na_loja() -> void:
	print("Bairro na loja: conversa no balcão, fiado sem dinheiro na mesa, dispensar e cafezinho")
	var loja := _nova_loja()
	Jogo.dia = 5
	Jogo.dinheiro = 500.0
	Jogo.tutorial_feito = true
	if loja.tutorial != null and is_instance_valid(loja.tutorial):
		loja.tutorial.queue_free()
	Jogo.receitas_vistas = Jogo.receitas_disponiveis()
	await _esperar(0.1)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	var j := loja.jogador
	var c := _no_balcao(loja, "bruno", "fiado")
	await _esperar(0.2)
	checar(c.tem_conversa() and loja.cliente_aguardando_anotacao() == null, "quem quer falar com o dono não é atendido pela equipe")
	checar(c.acao(j) == Dados.t("acao_conversar", {"nome": "Bruno"}), "a ação vira Conversar com o Bruno")
	c.interagir(j)
	var t := loja._tela_aberta as TelaConversa
	checar(t != null and get_tree().paused, "abre o cartão e o jogo espera")
	t.escolher(0)
	checar(c.pedido.fiado == "", "o toque que abriu o cartão não escolhe junto")
	t._aberta_em = -1000
	t.escolher(0)
	checar(c.pedido.fiado == "pendura", "escolheu pendurar")
	t._on_fechar()
	await _esperar(0.5)
	checar(not loja.tem_tela_aberta() and not get_tree().paused and c.estado == "esperando", "fechou: o pedido já saiu anotado e o jogo voltou")
	var caixa_antes := Jogo.dinheiro
	c.receber_lanche({"ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]}, 1.0)
	checar(c.valor_a_pagar() == 0.0 and float(Bairro.pessoa("bruno")["deve"]) > 0.0, "comeu no fiado: foi pro caderninho")
	loja.lanche_entregue(c, bool(c.pagamento["paga"]))
	await _esperar(0.3)
	checar(loja.dinheiros.is_empty() and Jogo.dinheiro == caixa_antes, "e não deixa dinheiro no balcão")
	# dono não veio: a equipe resolve
	var g := _no_balcao(loja, "gabi", "fiado")
	loja.resolver_sem_dono(g)
	checar(not g.tem_conversa() and g.estado == "balcao", "sem o dono, a equipe resolve e o atendimento segue")
	# visitante vai embora sem pedir
	var v := _no_balcao(loja, Bairro.BIGODE, "bigode_pao")
	loja.conversa_terminada(v, v.conversa, v.conversa["opcoes"][0])
	checar(v.estado == "saindo", "o Seu Bigode fala e vai embora")
	# pedido impossível: dá pra conversar e liberar, e o dia não trava
	var p := _no_balcao(loja, "")
	loja.anotar_pedido(p, "jogador")
	checar(not p.quer_satisfacao(), "com estoque, o cliente só espera")
	var est := Jogo.estoque_estacao.duplicate()
	var res := Jogo.estoque_reserva.duplicate()
	Jogo.estoque_estacao["carne"] = 0
	Jogo.estoque_reserva["carne"] = 0
	checar(p.quer_satisfacao() and p.acao(j) != "", "acabou a carne: dá pra ir falar com o cliente")
	var rep := Jogo.reputacao
	loja.dispensar(p, "acabou")
	checar(p.estado == "saindo" and not loja.tickets.has(p.pedido) and not loja.esperando.has(p), "avisou que acabou: ele vai embora e o pedido sai da lista")
	checar(rep - Jogo.reputacao < 0.1 and int(Jogo.registro["perdidos"]) == 1, "conta como perdido e pesa pouco na reputação")
	Jogo.estoque_estacao = est
	Jogo.estoque_reserva = res
	# cafezinho
	for velho in loja.fila_pedido.duplicate():
		loja.despedir(velho)
	var k := _no_balcao(loja, "bia")
	k.paciencia = k.paciencia_max * 0.3
	k._rota.clear()
	j.segurar({"tipo": "bebida", "sabor": "cafe"})
	if k.chegou():
		k.interagir(j)
		checar(j.mao_vazia() and k.paciencia > k.paciencia_max * 0.5 and not k.aceita_cafezinho(j), "cafezinho da casa devolve paciência, um por visita")
	else:
		checar(false, "cliente do cafezinho chegou no balcão")
	j.esvaziar_mao()
	# preço que a fama não sustenta
	var bom := {"ingredientes": _pedido("x_burger").esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]}
	Jogo.reputacao = 3.0
	var notas := []
	for mult in [1.0, 1.1, 1.6]:
		Jogo.preco_mult = mult
		var q := _no_balcao(loja, "")
		q.receber_lanche(bom, 1.0)
		notas.append(float(q.avaliacao["nota_final"]))
		loja.despedir(q)
	checar(notas[0] == notas[1] and notas[2] < notas[0] - 1.0, "reputação 3 sustenta 110%%; a 160%% reclamam (%s)" % [notas])
	Jogo.reputacao = 5.0
	checar(is_equal_approx(Bairro.preco_justo(), 1.2), "reputação 5 sustenta 120%")
	Jogo.preco_mult = 1.0
	# vendeu a pia principal tendo outra: a outra assume
	var velha := loja.pia
	var dados_pia: Dictionary = (velha.get_meta("dados") as Dictionary).duplicate(true)
	dados_pia["pos"] = [float(dados_pia["pos"][0]) - 1.2, 0, dados_pia["pos"][2]]
	loja.layout["pecas"].append(dados_pia)
	loja.colocar_peca(dados_pia)
	loja.pecas.erase(velha)
	loja.layout["pecas"].erase(velha.get_meta("dados"))
	velha.queue_free()
	loja.layout_mudou()
	checar(loja.pia != null and loja.pia != velha, "vendeu a pia principal: a outra assume na hora")
	# caderninho no balcão
	checar(loja.caixa.caderninho.visible and loja.caixa.acao(j) == Dados.t("acao_caderninho"), "o caderninho fica no balcão, do lado do caixa")
	loja.caixa.interagir(j)
	checar(loja._tela_aberta is TelaCaderninho, "e abre a tela dos fregueses")
	(loja._tela_aberta as TelaCaderninho).mostrar("bruno")
	loja.fechar_tela()
	# hot dog sem fogão não entra
	for ing in ["pao_hotdog", "salsicha"]:
		Jogo.liberados.append(ing)
	checar(Jogo.receitas_disponiveis().any(func(r): return r.begins_with("cachorro")) and not loja.receitas_possiveis().any(func(r): return r.begins_with("cachorro")),
		"sem fogão, ninguém pede cachorro-quente")
	loja.queue_free()
	await _esperar(0.1)


func _teste_lousa() -> void:
	print("Lousa de amanhã: previsão, cartas e virada do dia")
	Jogo.novo_jogo("mina")
	var rng := _dado(3)
	var receitas := Jogo.receitas_disponiveis()
	Lousa.preparar(rng, receitas)
	checar(Jogo.amanha["opcoes"].size() == 3 and Jogo.amanha["opcoes"][2]["id"] == "normal", "3 cartas, e a última é sempre o dia comum")
	checar(str(Jogo.amanha["evento"].get("tipo", "")) not in ["rush", "festival"], "correria e prato do dia agora são escolha")
	var mesma: Dictionary = Jogo.amanha
	Lousa.preparar(rng, receitas)
	checar(is_same(mesma, Jogo.amanha), "abrir o fechamento de novo não sorteia de novo")
	Jogo.amanha["opcoes"][0] = {"id": "prato", "receita": "x_burger"}
	Lousa.escolher(0)
	Jogo.de_dict(JSON.parse_string(JSON.stringify(Jogo.para_dict())))
	Jogo.fechar_dia(Jogo.calcular_balanco())
	checar(Jogo.dia == 2 and DiaEspecial.receita_festival() == "x_burger" and Jogo.amanha.is_empty(), "a carta escolhida vale no dia seguinte, mesmo depois de salvar e abrir")
	checar(DiaEspecial.mult_gorjeta("x_burger", 0.1) > 1.2 and DiaEspecial.mult_gorjeta("burger", 0.1) == 1.0, "prato do dia paga mais gorjeta")
	Jogo.evento_dia = {"lousa": {"id": "amigo"}}
	var preco := Jogo.preco_receita("x_burger")
	Jogo.evento_dia = {}
	checar(preco < Jogo.preco_receita("x_burger"), "preço de amigo cobra menos")
	Jogo.evento_dia = {"lousa": {"id": "rush"}}
	checar(DiaEspecial.eh_rush(0.5) and not DiaEspecial.eh_rush(0.05), "almoço da firma traz a correria no meio do dia")
	var vistas := {}
	Jogo.evento_dia = {}
	for i in 80:
		for o in Lousa.sortear_cartas(rng, receitas):
			vistas[o["id"]] = true
	checar(vistas.size() == 6, "as 6 cartas aparecem")
	Jogo.dia = 1
	Jogo.amanha = {"dia": 2, "evento": {"tipo": "chuva"}, "placar": "", "opcoes": [], "escolha": 0}
	checar(not Lousa.previsao().any(func(p): return str(p["t"]).begins_with("previsao_")), "a previsão tem texto pra tudo")
	Jogo.novo_jogo("mina")


func _teste_save_seguro() -> void:
	print("Save: cópia de segurança, demo separada e dia que continua de onde parou")
	Jogo.novo_jogo("mina")
	Jogo.dinheiro = 777.0
	Jogo.salvar()
	Jogo.dinheiro = 778.0
	Jogo.salvar()
	var arq := FileAccess.open(Jogo.caminho_save, FileAccess.WRITE)
	arq.store_string("{\"dinheiro\": 77")  # o celular desligou no meio
	arq.close()
	checar(Jogo.carregar() and Jogo.dinheiro == 777.0, "arquivo cortado: volta pela cópia")
	Jogo.dinheiro = 900.0
	Jogo.salvar()
	Jogo.usar_save_da_demo(true)
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var arq_demo := Jogo.caminho_save
	Jogo.usar_save_da_demo(false)
	checar(arq_demo != Jogo.caminho_save and Jogo.carregar() and Jogo.dinheiro == 900.0 and not Jogo.demo, "jogar a demo não mexe no jogo salvo")
	for c in [arq_demo, arq_demo + ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	# meio do dia
	var loja := _nova_loja()
	Jogo.dia = 3
	await _esperar(0.1)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.tempo_dia = 100.0
	Jogo.receber(50.0, "vendas")
	loja.deixar_dinheiro(Vector3.ZERO, 12.0, 3.0)
	var tinha := Jogo.dinheiro
	Jogo.salvar()
	loja.queue_free()
	await _esperar(0.1)
	checar(Jogo.carregar() and not Jogo.retomar.is_empty(), "o save guarda que o dia estava no meio")
	Jogo.salvar()
	Jogo.carregar()
	checar(not Jogo.retomar.is_empty(), "salvar antes de abrir a porta não esquece disso")
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.1)
	checar(is_equal_approx(loja.tempo_dia, 100.0) and Jogo.fase == "fechada", "volta na mesma hora, de porta fechada")
	checar(is_equal_approx(Jogo.dinheiro, tinha + 15.0) and is_equal_approx(float(Jogo.registro["vendas"]), 62.0), "o dinheiro que estava no balcão entra uma vez só (R$ %.2f)" % Jogo.dinheiro)
	Jogo.salvar()
	Jogo.carregar()
	checar(is_equal_approx(Jogo.dinheiro, tinha + 15.0), "recarregar de novo não paga duas vezes")
	loja.abrir_loja()
	checar(loja.tempo_dia >= 100.0, "abrir a porta continua o dia, não recomeça")
	loja.queue_free()
	await _esperar(0.1)
	Jogo.retomar = {}
	Jogo.novo_jogo("mina")


func _teste_turma() -> void:
	print("Turma: chega junta, um pede por todos, senta junto e brinda")
	Jogo.novo_jogo("mina")
	var rng := _dado()
	checar(Turma.sortear(rng, 5, 4, true) == 0, "no dia 1 não vem turma")
	Jogo.dia = 5
	var tam := []
	for i in 200:
		Bairro.hoje()["turmas"] = 0
		tam.append(Turma.sortear(rng, 5, 4, false))
	checar(tam.has(2) and tam.has(3) and tam.max() == 3 and tam.count(0) > 140, "vem de vez em quando, de 2 ou 3 (%d de 200)" % (200 - tam.count(0)))
	checar(Turma.sortear(rng, 5, 1, true) == 0, "sem mesa pra dois, não vem")
	Bairro.hoje()["turmas"] = 9
	checar(range(50).all(func(_i): return Turma.sortear(rng, 5, 4, true) == 0), "tem limite por dia")
	Dados.config["comer_na_mesa"] = true
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	Jogo.dia = 5
	await _esperar(0.1)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	for junto in [true, false]:
		var t := loja.chegar_turma(3)
		checar(loja.fila_pedido.size() == 1 and t.membros.size() == 3, "a turma ocupa um lugar só na fila")
		for c in t.membros:
			c._rota.clear()
			c.global_position = c.global_position.lerp(loja.ponto_pedido, 0.9)
		t.lider().global_position = loja.ponto_pedido
		checar(t.lider().acao(loja.jogador) == Dados.t("acao_anotar_turma", {"n": 3}), "a ação diz que é da turma")
		t.lider().interagir(loja.jogador)
		checar(t.membros.all(func(c): return c.estado == "esperando" and loja.tickets.has(c.pedido)) and loja.fila_pedido.is_empty(), "um pede e saem 3 pedidos")
		var mesas := {}
		for c in t.membros:
			mesas[c.assento.get("mesa")] = true
		checar(not mesas.has(null) and mesas.size() <= 2, "todos com lugar, juntos quando a mesa deixa (%d mesa)" % mesas.size())
		var antes := int(Jogo.contadores.get("turmas", 0))
		for i in 3:
			if not junto and i == 2:
				loja.relogio += 60.0
			var c: Cliente = t.membros[i]
			c.receber_lanche({"ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]}, 1.0)
		checar(int(Jogo.contadores.get("turmas", 0)) == antes + (1 if junto else 0),
			"servidos juntos: brinde e gorjeta" if junto else "um minuto entre o primeiro e o último: sem brinde, sem castigo")
		for c in t.membros:
			loja.liberar_assento(c)
			c.sair()
	# quem fala foi embora antes de pedir: os outros não ficam presos
	var t2 := loja.chegar_turma(3)
	loja.despedir(t2.lider())
	checar(loja.fila_pedido.size() == 2 and loja.fila_pedido[0].estado == "balcao", "sem quem fale pela turma, cada um pede o seu")
	for c in t2.membros:
		c.queue_free()
	Dados.config["comer_na_mesa"] = false
	loja.queue_free()
	await _esperar(0.1)
	Jogo.novo_jogo("mina")


## Cada conserto que o QA pediu, pra não voltar.
func _teste_achados_do_qa() -> void:
	print("Achados do QA: cozinheiro sem ingrediente, recado que não se perde, mesa reservada, turma com equipe")
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	Jogo.dia = 5
	Jogo.tutorial_feito = true
	Dados.config["comer_na_mesa"] = true
	await _esperar(0.1)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	# 1) cozinheiro travado: dá pra conversar e liberar
	var c := _no_balcao(loja, "")
	loja.anotar_pedido(c, "funcionario")
	c.reservado = true
	var f := Funcionario.new()
	f.cliente = c
	f.estado = "sem_estoque"
	loja.funcionarios_nos.append(f)
	checar(c.quer_satisfacao() and c.acao(loja.jogador) != "", "cozinheiro sem ingrediente: o dono pode falar com o cliente")
	f.estado = "preparando"
	checar(not c.quer_satisfacao(), "com o lanche saindo, ninguém precisa pedir desculpa")
	loja.funcionarios_nos.erase(f)
	f.free()
	loja.dispensar(c, "acabou")
	checar(c.estado == "saindo", "liberou, e o dia pode fechar")
	# cliente empurrando a quina da porta: percebe, refaz o caminho e chega
	var preso := _no_balcao(loja, "")
	preso.global_position = Vector3(-0.75, 0.0, 7.53)
	preso._rota.clear()
	preso._rota.append(loja.ponto_pedido)  # linha reta que a parede corta
	Engine.time_scale = 6.0
	for i in 40:
		await _esperar(0.5)
		if preso.chegou():
			break
	Engine.time_scale = 1.0
	checar(preso.chegou() and preso.global_position.distance_to(loja.ponto_pedido) < 0.6, "cliente que travou na porta acha outro caminho e chega")
	loja.despedir(preso)
	# 7) mesa de quem ainda está andando
	var a := _no_balcao(loja, "")
	loja.anotar_pedido(a, "jogador")
	checar(not a.assento.is_empty() and loja.construcao._ocupada(a.assento["mesa"]) and loja.construcao._ocupada(a.assento["obj"]),
		"mesa e cadeira de quem está indo sentar não saem do lugar")
	# 4) quem está comendo: o dinheiro dele vai no save
	a.estado = "comendo"
	a.pagamento = {"paga": true, "valor": 20.0, "gorjeta": 2.0}
	# 2) veio pagar o fiado e o jogo fechou
	Bairro.pendurar("bruno", 22.0)
	Bairro.estado()["agenda"] = []
	var b := _no_balcao(loja, "bruno")
	b.promessa = {"quem": "bruno", "tipo": "pagar", "dia": 5}
	var tinha := Jogo.dinheiro
	Jogo.salvar()
	loja.queue_free()
	await _esperar(0.1)
	Jogo.carregar()
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.1)
	checar(is_equal_approx(Jogo.dinheiro, tinha + 22.0), "o dinheiro de quem comia não se perde")
	checar(Bairro.marcado("bruno", "pagar"), "quem veio pagar e foi interrompido volta amanhã")
	# 5) comprou com a porta fechada e recarregou
	Jogo.receber(500.0, "moveis")
	var compras := float(Jogo.registro["compras"])
	Jogo.gastar(20.0, "compras")
	Jogo.salvar()
	Jogo.carregar()
	checar(is_equal_approx(float(Jogo.registro["compras"]), compras + 20.0), "compra de porta fechada continua nas contas do dia")
	loja.queue_free()
	await _esperar(0.1)
	Jogo.novo_jogo("mina")
	Jogo.dia = 4
	Jogo.gastar(10.0, "compras")
	Jogo.salvar()
	Jogo.carregar()
	checar(is_equal_approx(float(Jogo.registro["compras"]), 10.0) and Jogo.retomar.is_empty(), "e antes de abrir um dia novo também, sem virar dia pela metade")
	# 3) ninguém fica esquecido
	Bairro.estado()["pessoas"]["fr_1"] = {"vinculo": 1.0, "palavra": 70, "deve": 0.0, "modelo": "cliente_normal_13", "tipo": "normal", "rosto": true, "pistas": [], "pedido": {}}
	Bairro.pessoa("enzo")["deve"] = 15.0
	Bairro.estado()["agenda"] = []
	Bairro.novo_dia(_dado())
	checar(Bairro.marcado("fr_1", "visita") and Bairro.marcado("enzo", "acerto"), "quem deve ou ainda não tem apelido sempre tem volta marcada")
	# 6) dez ingredientes na prateleira
	for ing in Dados.produtos:
		Jogo.estoque_reserva[ing] = 1
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.1)
	checar(is_instance_valid(loja), "prateleira com todos os ingredientes não dá erro")
	loja.queue_free()
	await _esperar(0.1)
	# 8 e 9) brinde com a equipe cozinhando e com alguém a menos
	var t := Turma.new()
	var gente := [Cliente.new(), Cliente.new(), Cliente.new()]
	t.membros = gente.duplicate()
	t.recebeu(5.0, 0.0, true)
	t.recebeu(5.0, 40.0, true)
	checar(t.recebeu(5.0, 78.0, true) > 0.0, "com o cozinheiro fazendo, o prazo do brinde é maior")
	t = Turma.new()
	t.membros = gente.duplicate()
	t.saiu(gente[1])
	t.recebeu(5.0, 0.0)
	checar(t.recebeu(5.0, 10.0) > 0.0, "um foi embora: o brinde vale pra quem ficou")
	for g in gente:
		g.free()
	# 12) placar do rival
	Jogo.rival = {"aberto": 2, "jogada": "normal"}
	Jogo.dia = 5
	checar(DiaEspecial.placar_rival(5.0, 3) == Dados.t("rival_poucos"), "com pouca gente, o Bigode não ganha no grito")
	Dados.config["comer_na_mesa"] = false
	Jogo.novo_jogo("mina")
