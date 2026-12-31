extends Node
## Testes do Claude. Rodar: tests/rodar.sh (em paralelo) ou godot --headless res://tests/testes.tscn
## Sai com código 0 se tudo passou, 1 se algo falhou.

var _falhas := 0
var _total := 0


func _ready() -> void:
	# um save por processo: duas suítes rodando juntas não podem sobrescrever o save uma da outra
	Jogo.caminho_save = "user://save_teste_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://opcoes_teste_%d.cfg" % OS.get_process_id()  # sempre em português e com as opções de fábrica
	Dados.definir_idioma("pt", false)
	Acesso.ler()
	# os testes antigos são do cliente em pé (paga no balcão); a mesa tem o teste dela (_teste_mesa)
	Dados.config["comer_na_mesa"] = false
	Dados.config["tutorial"] = false  # o tutorial tem o teste dele (_teste_tutorial_e_demo)
	Dados.config["cartao_receita_nova"] = false  # o cartão "Receita nova!" tem o teste dele (_teste_mecanicas_cozinha)
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}  # a cidade tem o teste dela (_teste_cidade): sem ela, a loja monta rápido
	# `-- parte/partes` (ex.: `-- 0/4`) roda só uma fatia: tests/rodar.sh abre as fatias em paralelo.
	# Sem argumento roda tudo num processo só, na ordem de sempre.
	var parte := 0
	var partes := 1
	for arg in OS.get_cmdline_user_args():
		if arg.contains("/"):
			parte = int(arg.get_slice("/", 0))
			partes = int(arg.get_slice("/", 1))
	var testes: Array[Callable] = [_testes_pedido,
		_testes_economia,
		_testes_save,
		_teste_atendimento_completo,
		_teste_funcionario,
		_teste_funcionario_sobras, _teste_cozinheiro_chef,
		_teste_funcionario_fogao_peixe,
		_teste_layout_e_caminhos,
		_teste_clientes_nao_se_atravessam,
		_teste_mover_moveis,
		_teste_entrega,
		_teste_chapa,
		_teste_fritadeira,
		_teste_fogao_e_dupla,
		_teste_bebidas_e_combo,
		_teste_cafe_e_milkshake,
		_teste_extras_e_decoracao,
		_teste_equipe_nova,
		_teste_ferramentas,
		_teste_zelador_ferramentas,
		_teste_cozinha,
		_testes_negociacao,
		_teste_vender_movel,
		_teste_catalogo,
		_teste_em_cima,
		_teste_mesa,
		_teste_gestos_cliente,
		_teste_progressao,
		_teste_vinhetas,
		_teste_reforma_e_charme,
		_teste_coracoes,
		_teste_clientes_fixos,
		_teste_tutorial_e_demo,
		_teste_pizza,
		_teste_corte_pizza,
		_teste_chef,
		_teste_bisnaga,
		_teste_minijogos_teclado,
		_teste_minijogos_teclado_2,
		_teste_cardapio, _teste_estoque_app, _teste_dicas, _teste_dicas_gatilhos, _teste_mao_fantasma,
		_teste_mundo_dados, _teste_mundo_doces, _teste_mundo_discos, _teste_mundo_frituras, _teste_mundo_sushi, _teste_mundo_massas, _teste_mundo_wok, _teste_mundo_chef,
		_teste_mundo_teclado_1, _teste_mundo_teclado_2, _teste_mundo_teclado_3, _teste_mundo_teclado_4, _teste_mundo_teclado_5, _teste_mundo_teclado_6, _teste_mundo_teclado_7, _teste_mundo_teclado_8, _teste_mundo_teclado_9, _teste_mundo_teclado_10, _teste_mundo_teclado_11, _teste_mundo_teclado_12, _teste_mundo_teclado_13, _teste_mundo_teclado_14, _teste_mundo_sem_nada,
		_teste_bancada_e_receitas,
		_teste_coberturas_novas,
		_teste_mecanicas_cozinha,
		_teste_telas_cabem,
		_teste_ceu_e_luz, _teste_acabamentos, _teste_painel_receita, _teste_placa_molhado, _teste_mira,
		_teste_pratos_novos,
		_teste_cidade,
		_teste_pilha_caixas,
		_teste_delivery,
		_teste_dia_especial,
		_teste_especial_e_fluxo,
		_teste_carreira,
		_teste_decoracao_local,
		_teste_bandeja_solta,
		_teste_obra,
		_teste_modo_obra,
		_teste_botao_obra,
		_teste_camera,
		_teste_luz_e_perfil,
		_teste_andar2,
		_teste_moto, _teste_perspectiva, _teste_balao,
		_teste_som,
		_teste_balcao_de_cima, _teste_acessorios, _teste_obra_aberta, _teste_limpeza_muda,
		_teste_idiomas, _teste_idioma_na_tela, _teste_acessibilidade, _teste_ajuda_e_opcoes, _teste_telas_letra_grande,
		_teste_proporcao, _teste_porta_de_aco, _teste_sem_bigode_parado]  # teste novo entra no fim: no meio ele embaralha as fatias e junta os demorados numa só
	# `-- _teste_camera` roda só esse
	var so := Array(OS.get_cmdline_user_args()).filter(func(a): return str(a).begins_with("_teste"))
	for i in testes.size():
		if i % partes != parte or (not so.is_empty() and not str(testes[i].get_method()) in so):
			continue
		var t0 := Time.get_ticks_msec()
		await testes[i].call()
		await get_tree().process_frame
		# loja que o teste esqueceu viva mexe na vista e no tamanho das coisas do teste seguinte
		for esquecida in get_children().filter(func(n): return n is Loja and not n.is_queued_for_deletion()):
			checar(false, "%s soltou a loja que abriu" % testes[i].get_method())
			esquecida.free()
		print("tempo %s %.1fs" % [testes[i].get_method(), (Time.get_ticks_msec() - t0) / 1000.0])
	var faltando: Array = Visuais.faltando.keys()
	faltando.sort()
	print("\nVisuais faltando (%d):\n  %s" % [faltando.size(), "\n  ".join(faltando)])
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dados.arquivo_opcoes))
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
	loja._novo_cliente()  # o dia é mais comprido e eles vêm mais espaçados: não conta com a sorte de já ter um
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
		await _esperar(2.0)  # a porta desce antes
	checar(Jogo.fase == "balanco", "dia termina e mostra balanço depois que todos saem")
	var tela := loja._tela_aberta as TelaBalanco
	checar(tela != null, "tela de balanço aberta")
	if tela != null:
		var dia := Jogo.dia
		tela._on_proximo()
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


## Quem anota é você: o cozinheiro pega depois (ele não anota com você na loja).
func _voce_anota(loja: Loja) -> void:
	var c := loja.cliente_aguardando_anotacao()
	if c != null:
		loja.anotar_pedido(c, "jogador")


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
		_voce_anota(loja)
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


## Com a 1ª estrela de maestria, o contratado faz o prato na estação de verdade e deixa na janela.
func _teste_cozinheiro_chef() -> void:
	print("Cozinheiro contratado nos pratos do chef e do mundo")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	Jogo.contratar({"nome": "Tati", "trait": "rapido", "funcao": "cozinheiro", "salario": 30.0})
	var f: Funcionario = loja.funcionarios_nos[0]
	f.trait_dados = {"chance_erro": 0.0}
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	Jogo.maestria = {}
	var ramo := Dados.ramo("lanchonete")
	var pede := func(id: String) -> Pedido:
		var p := Pedido.new()
		p.receita = id
		return p
	checar(not f.sabe_fazer(pede.call("ceviche")) and not f.sabe_fazer(pede.call("pho")), "sem maestria ele não faz ceviche nem phở")
	for k in 5:
		Cardapio.serviu("ceviche", 5.0)
	checar(f.sabe_fazer(pede.call("ceviche")) and not f.sabe_fazer(pede.call("pho")), "5 ceviches bem servidos: aprendeu esse, e só esse")
	Jogo.maestria["asinhas_bbq_molho"] = 30
	for id in ["yakisoba", "jollof", "souvlaki", "feijoada"]:
		Jogo.maestria[id] = 5
	var est: EstacaoChef = loja.estacoes[PratosChef.estacao_da_receita("ceviche")]
	est.em_uso = true
	checar(not f.sabe_fazer(pede.call("ceviche")), "jogador na estação: espera a vez")
	est.em_uso = false
	Engine.time_scale = 3.0
	for id in ["ceviche", "yakisoba", "jollof", "souvlaki", "feijoada"]:
		loja._novo_cliente()
		var c: Cliente = loja.clientes[-1]
		c.pedido = pede.call(id)
		c.pedido.numero = c.numero
		var t := 0.0
		while c.estado != "balcao" and t < 30.0:
			await _esperar(0.25)
			t += 0.25
		c.paciencia = 9999.0
		var antes: int = loja.lanches_prontos.size()
		var viu := false
		t = 0.0
		est = loja.estacoes[PratosChef.estacao_da_receita(id)]
		while loja.lanches_prontos.size() == antes and t < 60.0:
			_voce_anota(loja)
			viu = viu or (est.cozinheiro == f and est.preparo.get("receita", "") == id and est.acao(loja.jogador).contains("Tati"))
			c.paciencia = 9999.0
			await _esperar(0.25)
			t += 0.25
		var ok := loja.lanches_prontos.size() == antes + 1
		var nota := -1.0
		if ok:
			var lanche: Dictionary = loja.lanches_prontos[-1].lanche
			nota = float(c.pedido.avaliar(lanche, ramo)["nota"])
		checar(ok and viu and nota >= 4.0 and est.preparo.is_empty() and est.cozinheiro == null, "%s feito na estação e deixado na janela (%.0f s, nota %.1f)%s" % [id, t, nota, "" if ok else " " + f.diagnostico()])
		if ok:
			loja.lanches_prontos[-1].interagir(loja.jogador)
			c.interagir(loja.jogador)
	# desistência no meio: a estação fica livre
	loja._novo_cliente()
	var d: Cliente = loja.clientes[-1]
	d.pedido = pede.call("yakisoba")
	est = loja.estacoes["estacao_wok"]
	var t2 := 0.0
	while est.preparo.is_empty() and t2 < 40.0:
		_voce_anota(loja)
		await _esperar(0.2)
		t2 += 0.2
	checar(not est.preparo.is_empty(), "começou o prato de quem vai desistir")
	loja.cliente_desistiu(d)
	await _esperar(1.0)
	checar(est.preparo.is_empty() and est.cozinheiro == null and f.estado == "livre", "cliente desistiu: a estação volta a ficar livre")
	Engine.time_scale = 1.0
	loja.queue_free()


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
		var meu: Cliente = null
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
					meu = c
			if is_instance_valid(meu) and loja.cliente_aguardando_anotacao() == meu:  # só ele: o seguinte ainda vai ter o pedido trocado
				_voce_anota(loja)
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
			"veio %s %s" % [lanche["ingredientes"], lanche["pontos_carne"]] if not lanche.is_empty() else f.diagnostico()])
		# entrega de verdade: prato que some sem chegar no freguês volta pra fila, e ele faria o mesmo de novo
		for c in loja.esperando.duplicate():
			if not lanche.is_empty() and c.numero == int(lanche["numero"]):
				loja.lanche_pronto_retirado(loja.lanches_prontos[-1])
				c.receber_lanche(lanche, 1.0)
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
		_voce_anota(loja)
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
	# o próximo pedido aproveita a sobra em vez de pôr outra carne (chega já: esperando o próximo da rua, a sobra podia queimar antes)
	loja._novo_cliente()
	t = 0.0
	var aproveitou := false
	var max_carnes := 0
	while t < 120.0 and loja.lanches_prontos.is_empty():
		for c in loja.fila_pedido:  # o pedido é sorteado: um pastel não teria carne pra aproveitar
			if c.pedido.responsavel == "":
				c.pedido.receita = "burger"
				c.pedido.sem.clear()
		_voce_anota(loja)
		aproveitou = aproveitou or f._carnes.has(sobra)
		max_carnes = maxi(max_carnes, loja.chapa.carnes.size())
		await get_tree().process_frame  # todo quadro: de 0,25 em 0,25 s o cozinheiro às vezes pegava o pedido antes da troca
		t += get_process_delta_time()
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
	# a loja soma ao layout de fábrica o que toda fachada tem: a sua porta e a placa
	var n_pecas: int = loja.layout["pecas"].size()
	checar(n_pecas >= inicial["pecas"].size() and loja.pecas.size() == n_pecas, "loja monta todas as peças do layout inicial")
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
	checar(Jogo.layout.get("pecas", []).size() == n_pecas + 1, "layout modificado sobrevive ao save")
	loja.queue_free()
	await _esperar(0.1)
	var loja2 := Loja.new()  # sem novo_jogo: usa o layout que veio do save
	add_child(loja2)
	checar(loja2.pecas.size() == n_pecas + 1, "loja carregada do save monta a mesa nova")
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


func _teste_gestos_cliente() -> void:
	print("Gestos do cliente: esperar, comer, reagir e as expressões")
	var sem_boca: Array = []
	for arq in ResourceLoader.list_directory("res://assets/modelos/personagens"):
		if arq.begins_with("cliente_") and arq.ends_with("_sentado.glb"):
			var m := Visuais.modelo("personagem_sentado", arq.trim_suffix("_sentado.glb"), "", Vector3.ONE)
			var cab := Cara._cabeca(m)
			if cab == null or Cara.ler(cab.mesh, cab.get_active_material(0))["boca"].size() < 8:
				sem_boca.append(arq)
			m.free()
	checar(sem_boca.is_empty(), "acha a boca de todo cliente (pra zangar e ficar sério) %s" % [sem_boca])
	Dados.config["comer_na_mesa"] = true
	var tempo_antes = Dados.config.get("tempo_comer_segundos", 14.0)
	Dados.config["tempo_comer_segundos"] = 12.0
	var loja := _nova_loja()
	await _esperar(0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var c := Cliente.new()
	loja.add_child(c)
	c.preparar(loja, 901, "normal", Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, false, Jogo.receitas_disponiveis(), [], []), rng)
	c.estado = "esperando"
	var an := c._animador
	var normal := Cara._cabeca(c._corpo).mesh
	# impaciente: perde o sorriso e nunca repete o mesmo gesto em seguida
	c.paciencia = c.paciencia_max * 0.2
	var vistos: Array = []
	Engine.time_scale = 6.0
	for i in 600:
		await get_tree().process_frame
		c.paciencia = c.paciencia_max * 0.2
		if an.acao != "nada" and (vistos.is_empty() or vistos[-1] != an.acao):
			vistos.append(an.acao)
		if vistos.size() >= 5:
			break
	checar(vistos.size() >= 5, "impaciente troca de gesto (%s)" % [vistos])
	checar(str(Cara._cabeca(c._corpo).get_meta("humor", "")) == "serio" and Cara._cabeca(c._corpo).mesh != normal, "esperando demais: perde o sorriso")
	Cara.zangar(c._corpo, true)
	Cara.ficar_serio(c._corpo, true)
	checar(Cara.esta_zangado(c._corpo), "a zanga manda mais que a cara séria")
	Cara.zangar(c._corpo, false)
	Cara.fechar_olhos(c._corpo, false)
	checar(Cara._cabeca(c._corpo).mesh == normal, "de volta à cara de sempre")
	# comendo: os sinais do som saem uma vez por mordida/gole e as mãos não entram na mesa nem no rosto
	checar(loja.reservar_assento(c), "tem lugar na mesa")
	c._sentar()
	c.avaliacao = {"nota": 5.0, "nota_final": 5.0}
	var conta := {"mordeu": 0, "bebeu": 0}
	an.mordeu.connect(func(): conta["mordeu"] += 1)
	an.bebeu.connect(func(): conta["bebeu"] += 1)
	checar(an.mordeu.is_connected(c._som_mordida) and an.bebeu.is_connected(c._ao_beber), "o som sai dos sinais do animador")
	Engine.time_scale = 1.0
	await _esperar(0.6)
	checar(c.comecar_a_comer({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"], "bebida": "cola"}), "o prato chegou")
	var prato := c.prato as PratoNaMesa
	var mesa: ObjetoLoja = c.assento["mesa"]
	var topo := mesa.global_position.y + mesa.tamanho.y
	var acoes := {}
	var mao_baixa := INF
	var no_rosto := INF
	var sumiu := false
	Engine.time_scale = 2.0
	while c.estado == "comendo" and c._comendo_t < 11.7:
		await get_tree().process_frame
		acoes[an.acao] = true
		if c._comendo_t < 0.9 or an._pose == null:
			continue
		var sk := an._pose.get_skeleton()
		var cab := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))).affine_inverse()
		for l in ["d", "e"]:
			var mao := sk.to_global(an._pose.maos[l])
			mao_baixa = minf(mao_baixa, mao.y - topo)
			no_rosto = minf(no_rosto, (cab * mao).z if (cab * mao).y > 0.02 and absf((cab * mao).x) < 0.18 else INF)
		if is_instance_valid(an._comida) and prato._comida.get_child_count() > 0:
			sumiu = sumiu or not (prato._comida.get_child(0) as Node3D).visible
	Engine.time_scale = 1.0
	checar(conta["mordeu"] >= 2 and conta["bebeu"] >= 1, "morde e bebe (%s)" % [conta])
	checar(acoes.has("levar") and acoes.has("mastigar") and acoes.has("reagir") and acoes.has("fim"), "leva à boca, mastiga, reage e termina (%s)" % [acoes.keys()])
	checar(sumiu, "com o lanche na mão, ele sai do prato")
	checar(mao_baixa > -0.03, "as mãos ficam em cima da mesa (%.3f)" % mao_baixa)
	checar(no_rosto > 0.17, "a mão não entra no rosto (%.3f)" % no_rosto)
	for i in 120:
		await get_tree().process_frame
		if c.estado != "comendo":
			break
	await _esperar(0.8)
	checar(not is_instance_valid(an._comida) and not is_instance_valid(an._copo), "levantou de mãos vazias")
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
	loja.queue_free()
	await _esperar(0.1)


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
		# só os lanches de casa: pizza e prato do chef vêm só com bebida, e quanto mais deles no cardápio menor a conta
		var pg := Pedido.gerar(ramo, rng, Dados.clientes, true, ["classico", "x_burger", "x_salada"], [], loja.extras_disponiveis())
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
	# outro suporte (a amostra da obra, um segundo comprado) não mexe na prateleira: mirar na bandeja dele fechava o jogo
	var outro := SuporteVassoura.new()
	outro.loja = loja
	loja.add_child(outro)
	outro.preparar()
	outro.free()
	await get_tree().process_frame
	for g in loja.find_children("Gancho_*", "GanchoFerramenta", true, false):
		checar(is_instance_valid(g.suporte), "todo gancho tem dono: " + g.name)
	# sinal que nenhuma fonte do jogo tem vira quadrado branco no celular
	var letra := Tema.fonte()
	var sem := {}
	for txt in Dados.textos.values():
		for ch: String in str(txt):
			if ch.unicode_at(0) > 126 and not letra.has_char(ch.unicode_at(0)) and not letra.fallbacks.any(func(r: Font) -> bool: return r.has_char(ch.unicode_at(0))):
				sem[ch] = 1
	checar(sem.is_empty(), "a fonte do jogo tem todos os sinais dos textos (faltam %s)" % str(sem.keys()))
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
		loja.entregas._andar_caminhao(loja.entregas.caminhoes[0], 0.04)  # um passo certo: ela dá uma volta a cada 0,31 s, e esperar pelo relógio falhava com a máquina cheia
		var eixo := roda.basis.y.normalized()  # o cilindro da roda: eixo local Y, deitado no Z do caminhão
		checar(absf(eixo.dot(Vector3(0, 0, 1))) > 0.99, "a roda gira no eixo do caminhão, não de lado")
		checar(roda.basis.x.angle_to(antes.x) > 0.3, "a roda rola enquanto o caminhão anda")
		checar(roda.basis.x.cross(antes.x).z > 0.0, "rola pra frente (o topo da roda vai pro lado que o caminhão anda)")
	await _esperar(6.8)
	checar(loja.entregas.caminhoes.is_empty(), "caminhão vai embora sem parar")
	checar(loja.entregas.caixas.size() == 1, "jogou uma caixa")
	var cx: CaixaEntrega = loja.entregas.caixas[0]
	var p := cx.global_position
	checar(p.z > 7.2 and p.z < 13.2 and absf(p.x) < 10.0 and p.y < 0.8, "caixa caiu na calçada (%.1f, %.1f, %.1f)" % [p.x, p.y, p.z])
	# aparelho lento: num quadro só o caminhão pula muitos metros, e a caixa tem que sair do mesmo lugar da rua
	loja.entregas._chamar_caminhao(["mesa"])
	loja.entregas._andar_caminhao(loja.entregas.caminhoes[-1], (Entregas.X_ARREMESSO + 17.0 - Entregas.X_INICIO) / Entregas.VELOCIDADE)
	var lenta: CaixaEntrega = loja.entregas.caixas[-1]
	checar(loja.entregas.caixas.size() == 2 and absf(lenta.position.x + (Entregas.X_ARREMESSO - 2.6)) < 0.5, "com quadro lento a caixa sai do ponto certo (x %.1f)" % lenta.position.x)
	lenta.position = Vector3(30, -3, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	checar(lenta.position.y > 0.0 and absf(lenta.position.x) < 9.0, "caixa que cai pra fora do mundo volta pra calçada")
	loja.entregas.caixas.erase(lenta)
	lenta.queue_free()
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
		if not pecas[id].has("preco") or not Negocio.atual().peca_serve(id):  # as da loja de esportes: teste_varejo
			continue
		n += 1
		if pecas[id].get("porta", {}).has("moldura"):  # porta na parede: moldura e folhas são os modelos dela
			var partes: Array = [pecas[id]["porta"]["moldura"]] + (pecas[id]["porta"].get("folhas", []) as Array).map(func(f): return f[0])
			if not partes.all(func(m): return Visuais.existe("construcao", str(m), "")):
				sem_modelo.append(id)
		elif not pecas[id].get("visual_proprio", false) \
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
	checar(Jogo.nivel_de_xp(299) == 1 and Jogo.nivel_de_xp(300) == 2 and Jogo.nivel_de_xp(43999) == 9
		and Jogo.nivel_de_xp(44000) == 10, "tabela de níveis (300 = nível 2, 44.000 = nível 10)")
	checar(Jogo.nivel_de_xp(407999) == 24 and Jogo.nivel_de_xp(9999999) == 25, "a tabela vai até o nível 25")
	Jogo.registrar_atendimento(4.0)
	checar(Jogo.xp == 20, "cliente nota 4 dá 20 XP (%d)" % Jogo.xp)
	checar(Jogo.situacao("ingrediente", "bacon") == "bloqueado", "bacon bloqueado no nível 1")
	var subiu: Array = []
	var ao_subir := func(n): subiu.append(n)
	Eventos.nivel_subiu.connect(ao_subir)
	Jogo.ganhar_xp(280)
	Eventos.nivel_subiu.disconnect(ao_subir)
	checar(Jogo.nivel == 2 and subiu == [2], "300 XP: sobe pro nível 2 e avisa")
	checar(Jogo.situacao("ingrediente", "bacon") == "a_venda", "no nível 2 o bacon fica à venda")
	Jogo.dinheiro = 10.0
	checar(not Jogo.desbloquear("ingrediente", "bacon") and not Jogo.liberados.has("bacon"), "sem dinheiro não libera")
	Jogo.dinheiro = 500.0
	checar(Jogo.desbloquear("ingrediente", "bacon") and is_equal_approx(Jogo.dinheiro, 420.0)
		and Jogo.receita_disponivel("x_bacon"), "libera o bacon por R$ 80 e entra o X-Bacon")
	checar(not Jogo.desbloquear("ingrediente", "bacon"), "não compra duas vezes")
	Jogo.ganhar_xp(44000)
	checar(Jogo.nivel == 4 and Progressao.espera_metas(), "XP de sobra não passa do marco do nível 5 sem as metas dele")
	Jogo.nivel = 10
	checar( Jogo.situacao("ingrediente", "frango") == "a_venda"
		and Jogo.movel_liberado("fritadeira_dupla"), "nível 10: frango à venda e fritadeira dupla no catálogo")
	# cubas: 6 vagas (o pão fica no cesto); com mais ingredientes, falta cuba até comprar as M
	Jogo.dinheiro = 99999.0
	Jogo.nivel = 15  # o presunto é do 15
	for ing in ["cebola", "picles", "ovo", "presunto", "ketchup", "mostarda"]:
		Jogo.desbloquear("ingrediente", ing)
	checar(Jogo.ingredientes_nas_cubas().size() == 6 and Jogo.sem_cuba() == ["picles", "presunto"],
		"6 cubas: picles e presunto ficam sem lugar %s" % [Jogo.sem_cuba()])
	checar(not Jogo.ingredientes_em_uso().has("picles") and Jogo.receita_disponivel("x_egg") and Jogo.receita_disponivel("x_cebola") and Jogo.ingredientes_em_uso().has("ketchup"),
		"sem cuba não tem picles; ovo mora na cartela da chapa e molho na bisnaga")
	Jogo.desbloquear("equipamento", "cubas_m")
	checar(Jogo.ingredientes_nas_cubas().size() == 8 and Jogo.sem_cuba().is_empty() and Jogo.receita_disponivel("x_egg"),
		"cubas M: 9 vagas, todo mundo cabe")
	# equipamentos mudam o jogo
	var da_casa := 1.0 + Progressao.bonus("gorjeta")  # as vantagens dos níveis entram por cima do equipamento
	var guarda := 1.0 + Progressao.bonus("estoque")
	checar(is_equal_approx(Jogo.efeito("gorjeta_mult", 1.0), da_casa) and Jogo.capacidade_estacao() == roundi(20.0 * guarda), "sem melhoria: gorjeta normal, cuba de 20")
	Jogo.desbloquear("equipamento", "jarrinha_gorjeta")
	Jogo.desbloquear("equipamento", "cubas_refrigerada")
	Jogo.desbloquear("equipamento", "faca_aco")
	checar(is_equal_approx(Jogo.efeito("gorjeta_mult", 1.0), 1.25 * da_casa) and Jogo.capacidade_estacao() == roundi(30.0 * guarda) and Jogo.efeito("velocidade_corte", 1.0) == 1.3,
		"jarrinha +25% gorjeta, refrigeradas guardam 30, faca 30% mais rápida")
	checar(Jogo.efeito("cubas", 6) == 9, "cubas: vale a maior (9)")
	# meta do dia e XP do fechamento
	Jogo.nivel = 1
	checar(Jogo.meta_do_dia() == 6, "meta do nível 1: 6 clientes")
	Jogo.nivel = Jogo.nivel_de_xp(Jogo.xp)
	Jogo.registro["atendidos"] = 0
	var sem_meta := Jogo.xp_do_fechamento()
	Jogo.registro["atendidos"] = 99
	checar(sem_meta == 25 and Jogo.xp_do_fechamento() == 25 + Progressao.xp_da_meta() + 60, "fechar o dia: 25 XP, + a meta e + 60 com a casa limpa")
	# save guarda tudo; save antigo continua com o bacon
	var d := Jogo.para_dict()
	var xp_antes := Jogo.xp
	var lib_antes := Jogo.liberados.duplicate()
	Jogo.de_dict(d)
	checar(Jogo.xp == xp_antes and Jogo.liberados == lib_antes and Jogo.equipamentos.has("cubas_m"), "save guarda XP, ingredientes e melhorias")
	d.erase("liberados")
	d.erase("equipamentos")
	for k in ["xp", "nivel", "progresso", "xp_versao"]:
		d.erase(k)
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
	Jogo.nivel = 4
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
	Jogo.ganhar_xp(1500)
	checar(hud._fila_vinhetas.size() == 1 and hud._fila_vinhetas[0].id == "nivel" and hud.vinheta_atual.id == "abrir", "vinhetas esperam na fila, uma por vez, e dois níveis seguidos viram uma só")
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
	var base := float(Dados.clientes["tipos"][c.tipo]["paciencia"]) / pow(Jogo.preco_mult, 1.2) * Charme.mult_paciencia(loja.charme_estrelas()) * Ambiente.mult_paciencia(loja) * Ritmo.mult_paciencia(c.pedido)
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
	checar(tut.id_passo().begins_with("conhecer_"), "andou: conhecer a cozinha (%s)" % tut.id_passo())
	for o: String in ["bancada", "chapa", "balcao"]:
		tut._conheceu[o] = true
	await _esperar(0.1)
	checar(tut.id_passo() == "abrir", "conheceu tudo: passo de abrir a loja")
	var seta := loja.find_child("SetaTutorial", true, false) as Node3D
	checar(seta != null and seta.visible and seta.global_position.distance_to(loja.porta.global_position) < 4.0, "setinha em cima da porta")
	loja.porta.interagir(loja.jogador)
	await _esperar(0.1)
	checar(tut.id_passo() == "vem" and loja.clientes.size() == 1 and loja.clientes[0].fixo.get("familia", "") == "mae", "abriu: a primeira cliente é a mãe")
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


## Corte da pizza feito pelo jogador: contas, malhas, nota, e o minijogo com mouse e com teclado.
func _teste_corte_pizza() -> void:
	print("Pizza: corte do jogador (4, 6, 8 e 12), torto, repetido, nota e comando")
	for n in [4, 6, 8, 12]:
		var av := CortePizza.avaliar({"cortes": CortePizza.iguais(n, 0.3)}, n)
		checar(av["n"] == n and av["nota"] == "perfeito" and CortePizza.desconto(av) == 0.0, "%d pedaços iguais: perfeito" % n)
	var torto := [CortePizza.reta(Vector2(-1, 0.5), Vector2(1, 0.45)), CortePizza.reta(Vector2(0.55, -1), Vector2(0.6, 1))]
	var at := CortePizza.avaliar({"cortes": torto}, 4)
	checar(at["n"] == 4 and at["nota"] == "irregular", "4 pedaços bem desiguais: irregular (%.2f)" % at["desigual"])
	checar(CortePizza.desconto(at) > 0.0 and CortePizza.desconto(at) < 1.5, "irregular perde nota, mas a pizza vale")
	var mao := [CortePizza.reta(Vector2(-0.98, 0.06), Vector2(0.9, -0.03)), CortePizza.reta(Vector2(0.05, -0.95), Vector2(-0.04, 0.9))]
	checar(CortePizza.avaliar({"cortes": mao}, 4)["nota"] == "perfeito", "mão um pouco torta ainda é perfeito (sem precisão de milímetro)")
	checar(CortePizza.avaliar({"cortes": CortePizza.iguais(6)}, 8)["nota"] == "numero_errado", "6 quando pediu 8: número errado")
	checar(CortePizza.avaliar({"cortes": []}, 8)["nota"] == "inteira", "sem cortar: inteira")
	checar(CortePizza.contar([[-1, 0, 1, 0], [-1, 0.001, 1, 0.001]]) == 2, "corte em cima do outro não cria lasca")
	checar(CortePizza.reta(Vector2(0.9, 0.9), Vector2(1.5, 0.2)).is_empty(), "reta fora da pizza não corta")
	var soma := 0.0
	for p in CortePizza.poligonos(torto + mao):
		soma += CortePizza.area(p)
	checar(absf(soma - CortePizza.area(CortePizza.circulo())) < 0.001, "os pedaços somam a pizza inteira")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.2)
	var pizza := {"coberturas": ["massa", "molho_tomate", "queijo", "calabresa", "cebola"], "ponto": "pronto", "fatiada": false, "oregano": true, "seed": 5}
	var t0 := Time.get_ticks_msec()
	var doze := pizza.duplicate()
	doze["cortes"] = CortePizza.iguais(12, 0.1)
	var pedacos := CortePizza.pedacos(doze, "pronto")
	print("    12 pedaços em %d ms" % (Time.get_ticks_msec() - t0))
	checar(pedacos.size() == 12, "12 malhas de pedaço")
	var tri := 0
	var fora := 0
	for p in pedacos:
		var poli: PackedVector2Array = p["poli"]
		for c in p["camadas"]:
			var v: PackedVector3Array = c["v"]
			tri += v.size() / 3
			for i in range(0, v.size(), 3):
				var m := (v[i] + v[i + 1] + v[i + 2]) / 3.0 / CortePizza.RAIO
				if m.length() < 0.95 and not Geometry2D.is_point_in_polygon(Vector2(m.x, m.z), poli):
					fora += 1
	checar(fora < tri * 0.002, "cada pedaço só tem o que é dele (%d de %d fora)" % [fora, tri])
	# o minijogo de verdade, pela tela
	var bp: BancadaPizza = loja.bancada_pizza
	bp.receber(pizza.duplicate(true))
	var ped := Pedido.new()
	ped.receita = "pizza_calabresa"
	ped.pedacos = 4
	loja.tickets.append(ped)
	loja.abrir_pizza(bp)
	await _esperar(0.5)
	var tela := loja._tela_aberta as TelaPizza
	tela._on_cortar()
	await _esperar(0.6)
	var mini := tela.palco.mini as MiniCortePizza
	checar(mini != null and mini.quer == 4 and not mini.pode_confirmar(), "abre o corte sabendo que são 4; inteira não confirma")
	for par in [[Vector2(-0.95, 0.05), Vector2(0.95, 0.0)], [Vector2(0.0, -0.95), Vector2(0.03, 0.95)]]:
		var de := tela.palco._cam.unproject_position(mini.to_global(BancadaPizza.LUGAR_PIZZA + Vector3(par[0].x, 0.09, par[0].y) * MiniCortePizza.R))
		var ate := tela.palco._cam.unproject_position(mini.to_global(BancadaPizza.LUGAR_PIZZA + Vector3(par[1].x, 0.09, par[1].y) * MiniCortePizza.R))
		tela.palco.entrada(_clique(de, true))
		await _esperar(0.05)
		var mv := InputEventMouseMotion.new()
		mv.position = ate
		mv.relative = ate - de
		tela.palco.entrada(mv)
		await _esperar(0.05)
		tela.palco.entrada(_clique(ate, false))
		await _esperar(0.7)
	checar(CortePizza.contar(bp.pizza.get("cortes", [])) == 4, "arrastar duas vezes: 4 pedaços (%d)" % CortePizza.contar(bp.pizza.get("cortes", [])))
	checar(mini._nos.size() == 4 and (mini._nos[0] as Node3D).position.length() > 0.003, "os pedaços se afastam")
	mini.por_tecla = true
	tela.palco._por_mouse = false
	mini._ang = 0.8
	await _esperar(0.1)
	var tecla := InputEventAction.new()
	tecla.action = "interagir_tecla"
	tecla.pressed = true
	tela.palco.entrada(tecla)
	await _esperar(0.7)
	checar(CortePizza.contar(bp.pizza["cortes"]) == 6, "teclado: Espaço corta onde a carretilha está (%d)" % CortePizza.contar(bp.pizza["cortes"]))
	checar(mini.dica().contains("6"), "avisa que passou do pedido")
	bp.pizza["cortes"] = CortePizza.iguais(4)
	tela.palco._confirmar()
	await _esperar(1.6)
	checar(tela.palco == null and bp._visual_pizza.visible, "confirmou: volta pra bancada")
	ped.pedacos = 4
	var lanche := bp.servir()
	var ramo := Dados.ramo("lanchonete")
	lanche["ingredientes"] = ped.esperado(ramo)
	checar(is_equal_approx(float(ped.avaliar(lanche, ramo)["nota"]), 5.0), "4 de 4, iguais: nota 5")
	ped.pedacos = 8
	checar(float(ped.avaliar(lanche, ramo)["nota"]) < 4.5 and Pedido.etapas(ped.avaliar(lanche, ramo))["montagem"] < 5.0, "8 pedidos e 4 cortados: perde nota e estrela")
	checar(ped.resumo().contains("8"), "o ticket diz quantos pedaços")
	lanche["mira"] = ["torto"]
	ped.pedacos = 4
	checar(float(ped.avaliar(lanche, ramo)["nota"]) < 5.0, "a mira da pizza (molho torto) agora conta na nota")
	loja.fechar_tela()
	loja.queue_free()
	await _esperar(0.1)


## Joga um minijogo do jeito que a pessoa joga: ponteiro na tela, apertar, arrastar, soltar.
func _mao_em(palco: PalcoMini, p: Vector3) -> void:
	palco._por_mouse = true
	palco._mouse = palco._cam.unproject_position(palco.mini.to_global(p))
	palco._seguir_mouse()


func _apertar_em(palco: PalcoMini, p: Vector3, sim: bool) -> void:
	_mao_em(palco, p)
	palco.entrada(_clique(palco._mouse, sim))


func _arrastar(palco: PalcoMini, de: Vector3, ate: Vector3) -> void:
	_apertar_em(palco, de, true)
	await _esperar(0.05)
	_mao_em(palco, ate)
	await _esperar(0.05)
	_apertar_em(palco, ate, false)
	await _esperar(0.05)


## Joga o passo atual da Estação do Chef bem jogado. `pular`: ingredientes que o pedido não quer.
func _jogar_passo(tela: TelaChef, pular: Array = []) -> void:
	var est := tela.estacao
	var palco := tela.palco
	var m := palco.mini
	var y := m.plano()
	var no_plano := func(p: Vector3) -> Vector3: return Vector3(p.x, y, p.z)
	match est.passo_atual():
		"panela":
			for i in m._itens:
				if PratosChef.ingredientes(est.preparo["receita"]).has(i["ing"]) and not pular.has(i["ing"]):
					await _arrastar(palco, no_plano.call(i["base"]), no_plano.call(EstacaoChef.BOCA))
			palco._confirmar()
		"mexer":
			var a := 0.0
			_apertar_em(palco, no_plano.call(EstacaoChef.BOCA + Vector3(0.1, 0, 0)), true)
			var quadros := 0
			while not m.terminou and quadros < 3000:
				a += 3.4 * get_process_delta_time()
				_mao_em(palco, no_plano.call(EstacaoChef.BOCA + Vector3(cos(a), 0, sin(a)) * 0.1))
				quadros += 1
				await get_tree().process_frame
		"concha":
			_apertar_em(palco, no_plano.call(EstacaoChef.PRATO), true)
			var quadros := 0
			while m._nivel < 0.84 and quadros < 3000:
				quadros += 1
				await get_tree().process_frame
			_apertar_em(palco, no_plano.call(EstacaoChef.PRATO), false)
		"sal", "verde":
			if m.verde and pular.has("cheiro_verde"):
				palco._confirmar()
			else:
				for p in m._pontos.duplicate():
					if m.terminou:
						break
					var alvo: Vector3 = no_plano.call(m._alvo + p["p"])
					_apertar_em(palco, alvo, true)
					while p["q"] < 1.0 and not m.terminou:
						await get_tree().process_frame
					_apertar_em(palco, alvo, false)
		"grelha":
			for lado in 2:
				est.preparo["fogo"]["lados"][lado] = est.tempo_lado() + 0.2
				await _esperar(0.05)
				await _arrastar(palco, no_plano.call(EstacaoChef.BOCA), no_plano.call(EstacaoChef.BOCA + Vector3(0.0, 0, -0.14)))
				await _esperar(1.0)
		"crocante":
			for k in 4:
				est.preparo["tiras"][k]["t"] = est.tempo_tira() + 0.2
				_apertar_em(palco, no_plano.call(EstacaoChef.BOCA + EstacaoChef.lugar_tira(k)), true)
				_apertar_em(palco, no_plano.call(EstacaoChef.BOCA + EstacaoChef.lugar_tira(k)), false)
				await _esperar(0.05)
		"empratar":
			for i in m._itens.duplicate():
				var na_tela: Vector2 = palco._cam.unproject_position(m.to_global(i["base"]))
				checar(not palco.sobre_ui(na_tela) and get_viewport().get_visible_rect().has_point(na_tela), "%s ao alcance, fora dos cartões" % i["ing"])
				if not pular.has(i["ing"]):
					var l: Vector2 = i["lugar"]
					await _arrastar(palco, no_plano.call(i["base"]), no_plano.call(EstacaoChef.PRATO + Vector3(l.x + 0.006, 0, l.y)))
			if not m.terminou:
				palco._confirmar()
		"sacudir":
			_apertar_em(palco, no_plano.call(EstacaoChef.PRATO), true)
			var t := 0.0
			while not m.terminou and t < 12.0:
				t += get_process_delta_time()
				_mao_em(palco, no_plano.call(EstacaoChef.PRATO + Vector3(sin(t * 11.0) * 0.1, 0, 0)))
				await get_tree().process_frame
	var antes := est.preparo.get("passo", 0) as int
	var espera := 0.0
	while palco == tela.palco and espera < 4.0 and not est.pode_servir() and est.preparo.get("passo", 0) == antes:
		espera += 0.1
		await _esperar(0.1)


## Cada prato da Estação do Chef do pedido ao pagamento, pelo caminho do jogador.
func _teste_chef() -> void:
	print("Estação do Chef: sopa, canja, peixe, bacon, prato feito e asinhas, do pedido ao pagamento")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var est := loja.estacao_chef
	var j := loja.jogador
	checar(est != null, "a demo já vem com a Estação do Chef")
	Dados.config["comer_na_mesa"] = true
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	var ramo := Dados.ramo("lanchonete")
	checar(Jogo.eh_do_chef("cenoura") and not Jogo.ingredientes_nas_cubas().has("arroz"),
		"ingrediente do chef não aparece na bancada do lanche nem nas cubas")
	var todos := ramo["cardapio"].keys().filter(func(i): return PratosChef.eh_receita(i)) as Array
	todos = todos.filter(func(i): return not PratosMundo.tem(i))  # os do mundo têm os testes deles (_teste_mundo_*)
	checar(todos.size() == 6, "seis pratos do chef no cardápio (%d)" % todos.size())
	checar(todos.all(func(i): return loja.receitas_possiveis().has(i)), "com a estação, todos podem ser pedidos")
	var comeram := 0
	for id in todos:
		var c := ModoTeste.pedir(loja, id)
		loja._proximo_cliente = 9999.0
		await _esperar(0.15)
		c.interagir(j)
		checar(loja.tickets.has(c.pedido), "%s: pedido anotado" % id)
		if id == "asinhas_barbecue":
			checar(est.falta(id) != "", "asinhas: sem fritar, não começa")
			j.segurar({"tipo": "asinhas", "ponto": "ponto", "n": 4})
			est.interagir(j)
			checar(est.asinhas.size() == 4 and j.mao_vazia(), "asinhas: as fritas esperam na estação")
		est.interagir(j)
		await _esperar(0.45)
		var tela := loja._tela_aberta as TelaChef
		tela._escolher(id)
		checar(not est.preparo.is_empty(), "%s: começou" % id)
		var ordem: Array = est.preparo["passos"].duplicate()
		for passo in ordem:
			await _esperar(0.45)
			checar(est.passo_atual() == passo, "%s: passo %s na vez" % [id, passo])
			await _jogar_passo(tela)
		checar(est.pode_servir() and est.preparo["minis"].all(func(n): return n != "torto"), "%s: pronto, notas %s" % [id, est.preparo.get("minis", [])])
		tela._on_servir()
		await _esperar(0.4)
		checar(j.segura("lanche") and j.mao.find_child("PratoChef", true, false) != null, "%s: o prato montado está na mão" % id)
		var veio := Pedido.contar(j.segurando.get("ingredientes", []))
		checar(veio == Pedido.contar(PratosChef.ingredientes(id)), "%s: entrou o que a receita pede" % id)
		var antes := loja.dinheiros.size()
		c.interagir(j)
		var av := c.avaliacao
		checar(float(av.get("nota", 0.0)) >= 4.9 and j.mao_vazia(), "%s: entregue, nota %.1f" % [id, float(av.get("nota", 0.0))])
		checar(c.pagamento["paga"] and is_equal_approx(float(c.pagamento["valor"]), Jogo.preco_receita(id)), "%s: paga %.0f" % [id, float(c.pagamento["valor"])])
		if is_instance_valid(c.prato):  # senta, come e deixa o dinheiro na mesa
			comeram += 1
			c.prato.comer(0.5)
			var comida := c.prato.find_child("Comida", true, false).find_child("Comida", true, false) as Node3D
			checar(c.prato.copia_da_comida() != null and comida != null and comida.scale.y < 0.8, "%s: come a comida, a louça fica" % id)
		else:  # sem mesa: paga na hora
			checar(loja.dinheiros.size() == antes + 1, "%s: deixou o dinheiro no balcão" % id)
		loja.clientes.erase(c)
		c.queue_free()
	checar(comeram > 0, "%d dos 6 comeram na mesa" % comeram)
	Dados.config["comer_na_mesa"] = false
	# errado e desatento
	var ped := Pedido.new()
	ped.receita = "prato_feito"
	ped.sem = ["ovo"]
	est.comecar("prato_feito")
	est.preparo["montagem"] = ["arroz", "feijao", "bife", "farofa", "salada"]
	est.preparo["pontos"] = ["ponto"]
	est.preparo["minis"] = ["perfeito", "perfeito"]
	est.preparo["pronto"] = true
	var l := est.servir()
	checar(is_equal_approx(ped.avaliar(l, ramo)["nota"], 5.0), "PF sem ovo, sem ovo: nota 5")
	ped.sem = []
	checar(ped.avaliar(l, ramo)["nota"] < 4.0, "faltou o ovo: perde nota")
	l["pontos_carne"] = ["queimado"]
	l["mira"] = ["torto", "torto"]
	checar(ped.avaliar(l, ramo)["nota"] < 2.0, "bife queimado e tudo torto: nota bem baixa")
	# sair no meio guarda, e o fogo não para
	est.comecar("tilapia_grelhada")
	est.passar("bom")
	loja.abrir_chef(est)
	await _esperar(0.3)
	loja._tela_aberta.fechar()
	await _esperar(1.0)
	checar(est.passo_atual() == "grelha" and float(est.preparo["fogo"]["lados"][0]) > 0.8, "fechou a tela: o peixe segue no fogo")
	checar(BalaoCozinha.ler(est).size() == 1 and RegrasObra.cozinhando(est), "o balão mostra o peixe, e a obra não leva a estação embora")
	est.preparo["fogo"]["lados"] = [99.0, 0.0]
	checar(est.ponto_do_fogo() == "queimado", "esqueceu: queima")
	est.descartar()
	loja.queue_free()
	await _esperar(0.1)


## Cachorro-quente: o molho é riscado com a bisnaga (pontinhos), no mouse e no teclado, e vai junto com o lanche.
func _teste_bisnaga() -> void:
	print("Bisnaga: riscar o molho no cachorro-quente")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	ModoTeste.encher()
	for molho in ["ketchup", "mostarda", "maionese"]:
		var perfeito := [RiscoMolho.guia(molho, 80).map(func(p): return Vector3(p.x, p.y, RiscoMolho.GROSSO))]
		var reto := [range(40).map(func(k): return Vector3(lerpf(-0.105, 0.105, k / 39.0), 0.0, RiscoMolho.GROSSO))]
		var m := RiscoMolho.medir(perfeito, molho)
		checar(m[0] > 0.99 and m[1] > 0.95, "%s: seguir o desenho cobre tudo (%.2f %.2f)" % [molho, m[0], m[1]])
		checar(RiscoMolho.medir(reto, molho)[1] < 0.8, "%s: linha reta não é o desenho (%.2f)" % [molho, RiscoMolho.medir(reto, molho)[1]])
	checar(RiscoMolho.guia("ketchup") != RiscoMolho.guia("mostarda"), "cada molho tem o desenho dele")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	loja._proximo_cliente = 9999.0
	var b := loja.bancada
	checar(not b.quer_bisnaga("ketchup"), "sem cachorro-quente não tem risco")
	b.montagem = ["pao_hotdog"]
	b.desvios = [Vector2.ZERO]
	checar(not b.quer_bisnaga("ketchup"), "sem salsicha também não")
	b.receber_espera("salsicha", ["ponto"])
	b.escolher("salsicha")
	loja.abrir_montagem(b)
	await _esperar(0.7)
	var tela := loja._tela_aberta as TelaMontagem
	var antes := int(Jogo.estoque_estacao["ketchup"])
	tela.modo._segurando = "ketchup"
	tela.modo._soltar_em("pilha")
	checar(tela.palco != null and tela.palco.mini is MiniBisnaga, "soltar o ketchup abre a bisnaga")
	await _esperar(0.7)
	var palco := tela.palco
	var g := RiscoMolho.guia("ketchup", 90)
	_apertar_em(palco, Vector3(g[0].x, palco.mini.plano(), g[0].y), true)
	for p in g:
		_mao_em(palco, Vector3(p.x, palco.mini.plano(), p.y))
		await get_tree().process_frame
		await get_tree().process_frame
	checar(palco.mini._cobriu > 0.95 and b.montagem.size() == 2, "riscou de ponta a ponta (%.2f)" % palco.mini._cobriu)
	_apertar_em(palco, Vector3(g[-1].x, palco.mini.plano(), g[-1].y), false)
	checar(b.montagem == ["pao_hotdog", "salsicha", "ketchup"] and b.miras[-1] == "perfeito", "soltou: o ketchup está no lanche, %s" % b.miras[-1])
	checar(int(Jogo.estoque_estacao["ketchup"]) == antes - 1, "gastou uma porção")
	await _esperar(1.3)
	checar(tela.palco == null and tela.modo.visible, "volta pra bancada")
	# um molho atrás do outro, com a câmera ainda voltando: no fim ela para na bancada
	tela._riscar_molho("maionese")
	await _esperar(0.1)
	tela._on_fechar()
	await _esperar(0.05)
	tela._riscar_molho("maionese")
	await _esperar(0.1)
	tela._on_fechar()
	await _esperar(0.6)
	checar(get_viewport().get_camera_3d() == tela.modo._cam, "a câmera volta pra bancada, não pro jogador")
	# mostarda no teclado
	tela._riscar_molho("mostarda")
	await _esperar(0.7)
	palco = tela.palco
	palco._por_mouse = false
	Input.action_press("mover_direita", 0.01)
	await _esperar(0.05)
	Input.action_release("mover_direita")
	palco._apertar()
	var t := 0.0
	while palco.mini.apertado and t < 9.0:
		var alvo := 0.0
		var d := INF
		for p in RiscoMolho.guia("mostarda", 90):
			if absf(p.x - palco.mini.ponta.x - 0.003) < d:
				d = absf(p.x - palco.mini.ponta.x - 0.003)
				alvo = p.y
		var falta: float = alvo - palco.mini.ponta.z
		for a in [["mover_tras", falta > 0.001], ["mover_frente", falta < -0.001]]:
			if a[1]:
				Input.action_press(a[0], clampf(absf(falta) * 300.0, 0.3, 1.0))
			else:
				Input.action_release(a[0])
		t += get_process_delta_time()
		await get_tree().process_frame
	Input.action_release("mover_tras")
	Input.action_release("mover_frente")
	checar(b.montagem.has("mostarda") and b.miras[-1] != "torto", "no teclado a bisnaga anda e as setas guiam: %s" % b.miras[-1])
	await _esperar(1.3)
	# desistir no meio não gasta nem suja
	tela._riscar_molho("maionese")
	await _esperar(0.5)
	tela._on_fechar()
	checar(tela.palco == null and loja._tela_aberta == tela and not b.montagem.has("maionese"), "o ✕ no meio volta pra bancada sem o molho")
	b.montagem.erase("mostarda")
	b.riscos.erase("mostarda")
	b.miras = ["perfeito"]
	var lanche := b.embrulhar()
	checar(lanche["riscos"].has("ketchup") and b.riscos.is_empty(), "o risco vai com o lanche e a bancada fica limpa")
	var ped := Pedido.new()
	ped.receita = "cachorro_ketchup"
	checar(is_equal_approx(ped.avaliar(lanche, Dados.ramo("lanchonete"))["nota"], 5.0), "nota cheia")
	lanche["mira"] = ["torto"]
	checar(ped.avaliar(lanche, Dados.ramo("lanchonete"))["nota"] < 5.0, "molho tremido tira um pouco")
	var v := LancheVisual.criar_do(lanche)
	checar(v.find_child("Risco", true, false) != null and v.get_child_count() == 3, "na mão aparece o risco que o jogador fez")
	v.free()
	loja.queue_free()
	await _esperar(0.1)


# --- Cardápio, dicas e mão fantasma ---------------------------------------------------------------

func _teste_cardapio() -> void:
	print("Cardápio, maestria, passaporte e dia temático")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.equipar(loja)
	var todos: Array = loja.receitas_da_loja()
	checar(Cardapio.alternar("x_salada", todos) and not loja.receitas_possiveis().has("x_salada") and loja.receitas_da_loja().has("x_salada"), "tirou o x-salada: ninguém pede mais")
	checar(Cardapio.alternar("x_salada", todos) and loja.receitas_possiveis().has("x_salada"), "pôs de volta")
	for id in todos:
		Cardapio.alternar(id, todos)
	checar(loja.receitas_possiveis().size() == Cardapio.MINIMO, "sempre sobram %d pratos" % Cardapio.MINIMO)
	Jogo.cardapio_fora = []
	# maestria
	var antes := Jogo.preco_receita("onigiri")
	for k in 4:
		Cardapio.serviu("onigiri", 4.6)
	Cardapio.serviu("onigiri", 3.0)
	checar(Cardapio.estrelas("onigiri") == 0 and Cardapio.andamento("onigiri") == [4, 5], "nota baixa não conta pra maestria")
	Cardapio.serviu("onigiri", 5.0)
	checar(Cardapio.estrelas("onigiri") == 1 and Jogo.preco_receita("onigiri") > antes, "5 bem feitos: 1 estrela e o preço sobe (%.1f -> %.1f)" % [antes, Jogo.preco_receita("onigiri")])
	# passaporte
	var dinheiro := Jogo.dinheiro
	Cardapio.serviu("temaki_salmao", 5.0)
	checar(Cardapio.tem_selo("japao") and int(Jogo.contadores.get("selos", 0)) == 1 and Jogo.dinheiro > dinheiro, "6 pratos japoneses: selo do Japão e prêmio")
	# dia temático
	Jogo.dia = 6
	Jogo.dinheiro = 500.0
	checar(Cardapio.temas_possiveis(loja).has("italia") and not Cardapio.temas_possiveis(loja).has("india"), "tema só com dois pratos da cozinha")
	checar(Cardapio.motivo_tema("india", loja) == "tema_motivo_pratos", "Índia: faltam pratos")
	checar(Cardapio.marcar_tema("italia", loja) and is_equal_approx(Jogo.dinheiro, 500.0 - Cardapio.custo_tema()) and Cardapio.motivo_tema("japao", loja) == "tema_motivo_marcado", "marcou e pagou; não dá pra marcar outro")
	var guardado := Jogo.para_dict()
	checar(guardado["tema_amanha"] == "italia" and guardado["maestria"]["onigiri"] == 5 and guardado["selos"]["japao"] == 6, "vai no save")
	Jogo.evento_dia = {}
	Jogo.dia = 7
	Cardapio.virou_o_dia()
	checar(Cardapio.tema() == "italia" and Jogo.tema_amanha == "" and DiaEspecial.texto_do_dia().contains(Dados.t("cozinha_italia")), "no dia seguinte vale, e o jogo avisa")
	Varal.atualizar(loja)
	checar(loja.get_node_or_null("Varal") != null and loja.get_node("Varal").get_child_count() > 1, "bandeirinhas na fachada")
	checar(DiaEspecial.mult_gorjeta("carbonara", 0.1) > 1.3 and is_equal_approx(DiaEspecial.mult_gorjeta("onigiri", 0.1), 1.0), "gorjeta maior só pros pratos do tema")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var deles := range(400).filter(func(_k): return Cardapio.cozinha(Cardapio.pedido_do_tema(rng, loja.receitas_possiveis())) == "italia").size()
	checar(deles > 160 and deles < 280, "perto da metade da freguesia pede o tema (%d de 400)" % deles)
	for k in Cardapio.meta_tema():
		Cardapio.serviu("carbonara", 4.5)
	checar(int(Jogo.contadores.get("temas", 0)) == 1, "bateu a meta do tema: prêmio")
	Jogo.evento_dia = {}
	Varal.atualizar(loja)
	await _esperar(0.1)
	checar(loja.get_node_or_null("Varal") == null, "acabou o dia, o varal sai")
	# o app no computador
	loja.abrir_computador("cardapio")
	await _esperar(0.3)
	var pc := loja._tela_aberta as TelaComputador
	var card := pc.find_child("Prato_espaguete_pomodoro", true, false) as Button
	checar(card != null and pc.app_aberto == "cardapio", "app Cardápio com o espaguete")
	card.pressed.emit()
	checar(not Cardapio.ativo("espaguete_pomodoro") and (card.find_child("Estado", true, false) as Label).text == Dados.t("cardapio_desligado"), "toque no cartão tira do cardápio")
	pc._mostrar_aba("passaporte")
	await _esperar(0.1)
	checar(pc.find_child("Selo_japao", true, false) != null and pc.find_child("Selo_india", true, false) != null, "passaporte com os selos")
	loja.queue_free()
	await _esperar(0.1)


func _teste_dicas() -> void:
	print("Dicas no momento certo")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.tutorial_feito = true
	Dados.config["tutorial"] = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	loja._proximo_cliente = 9999.0
	var d := loja.dicas
	for q in Dicas.LISTA:
		if not (Dados.textos.has("dica_" + q[0]) or Dados.textos.has("dica_" + q[0] + "_teclas")) or Visuais.icone(q[1]) == null:
			checar(false, "dica %s tem texto e ícone" % q[0])
	for q in Dicas.LISTA:
		if q[0] != "sujeira":
			Jogo.dicas_vistas[q[0]] = true
	d._pausa = 0.0
	await _esperar(0.7)
	checar(d.atual == "" and not d._cartao.visible, "nada acontecendo: nenhuma dica")
	loja.criar_sujeira()
	await _esperar(0.8)
	checar(d.atual == "sujeira" and d._cartao.visible and d._seta.visible, "primeira sujeira: dica com seta (na vassoura)")
	checar(d._seta.global_position.distance_to(loja.suporte_vassoura.global_position) < 3.0, "a seta mostra a vassoura")
	loja.jogador.segurando = {"tipo": "vassoura"}
	await _esperar(0.1)
	checar(d._seta.global_position.distance_to(loja.sujeiras[0].global_position) < 1.6, "com ela na mão, mostra a sujeira")
	loja.abrir_pausa()
	await get_tree().process_frame
	get_tree().paused = false
	await _esperar(0.1)
	checar(not d._cartao.visible, "com tela aberta a dica se esconde")
	loja.fechar_tela()
	loja.jogador.segurando = {}
	var s: Node = loja.sujeiras[0]
	loja.sujeiras.erase(s)
	s.free()
	await _esperar(0.2)
	checar(Jogo.dicas_vistas.has("sujeira") and d._texto.text == Dados.t("dica_feito"), "limpou: a dica percebe sozinha")
	await _esperar(1.3)
	checar(d.atual == "" and not d._cartao.visible, "e vai embora")
	loja.criar_sujeira()
	d._pausa = 0.0
	await _esperar(0.7)
	checar(d.atual == "", "aprendida não volta")
	# pedido de estação: diz o nome dela
	Jogo.dicas_vistas.erase("estacao")
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	ModoTeste.pedir(loja, "sopa_legumes").interagir(loja.jogador)
	d._pausa = 0.0
	await _esperar(0.8)
	checar(d.atual == "estacao" and d._texto.text.contains(Dados.t("peca_estacao_chef")), "pedido de sopa: aponta a Estação do Chef (%s)" % d._texto.text)
	loja.estacao_chef.comecar("sopa_legumes")
	await _esperar(0.2)
	checar(Jogo.dicas_vistas.has("usou_estacao_chef"), "começou o prato: feito")
	await _esperar(1.3)
	Jogo.dicas_ligadas = false
	Jogo.dicas_vistas.erase("sujeira")
	d._pausa = 0.0
	await _esperar(0.7)
	checar(d.atual == "", "dá pra desligar as dicas na pausa")
	Dados.config["tutorial"] = false
	loja.queue_free()
	await _esperar(0.1)


## Cada dica: aparece na situação dela, aponta pra algum lugar que existe e percebe quando foi feita.
func _teste_dicas_gatilhos() -> void:
	print("Gatilho, alvo e conclusão de cada dica")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	loja._proximo_cliente = 9999.0
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja.colocar_peca({"id": "fogao", "pos": [-2.75, 0, 10.0]})
	loja.colocar_peca({"id": "maquina_refrigerante", "pos": [-1.5, 0, 10.0]})
	var d := loja.dicas
	d.set_process(false)
	var j := loja.jogador
	var mao := func(o): j.segurando = o
	var falta := {}
	for q in Dicas.LISTA:
		if not str(q[0]).begins_with("v_"):  # as da loja de prateleira: teste_varejo
			falta[q[0]] = true
	# [id, prepara, faz, a seta tem que existir?]
	var conferir := func(id: String, preparar: Callable, fazer: Callable, seta := true):
		falta.erase(id)
		preparar.call()
		var apareceu: bool = d._quando(id)
		d._abrir(id, "alerta")
		var alvo = d._alvo(id)
		var antes: bool = d._feito(id)
		fazer.call()
		checar(apareceu and (not seta or alvo != null) and not antes and d._feito(id), "%s (aparece %s, alvo %s, já feito %s, feito %s)" % [id, apareceu, alvo, antes, d._feito(id)])
		mao.call({})
		d._fechar(0.0)
	conferir.call("lixo", func(): mao.call({"tipo": "lanche", "ponto": "queimado"}), func(): mao.call({}))
	conferir.call("forno", func(): mao.call({"tipo": "pizza", "ponto": "cru"}), func(): mao.call({}))
	var c := ModoTeste.pedir(loja, "x_burger")
	c.interagir(j)
	c.pedido.fritas = true
	c.pedido.bebida = "cola"
	conferir.call("fritadeira", func(): pass, func():
		loja.fritadeira.por_batata())
	conferir.call("bebida", func(): pass, func(): mao.call({"tipo": "bebida", "sabor": "cola"}))
	var c2 := ModoTeste.pedir(loja, "x_frango")
	c2.interagir(j)
	conferir.call("fogao", func(): pass, func(): loja.fogao.carnes.append({"ing": "frango", "t": 0.0}))
	loja.fogao.carnes.clear()
	c2.sentado = true
	conferir.call("mesa", func(): mao.call({"tipo": "lanche", "ings": []}), func(): mao.call({}))
	c2.sentado = false
	var sujo := PratoNaMesa.new()
	loja.add_child(sujo)
	sujo.sujo = true
	loja.pratos_na_mesa.append(sujo)
	conferir.call("louca", func(): pass, func(): sujo.sujo = false)
	loja.pratos_na_mesa.erase(sujo)
	sujo.queue_free()
	var guarda: int = Jogo.estoque_estacao["queijo"]
	Jogo.fase = "aberta"
	conferir.call("reposicao", func():
		Jogo.estoque_estacao["queijo"] = 1
		Jogo.estoque_reserva["queijo"] = 0, func(): loja.entregas.encomendar_ingrediente("queijo"))
	Jogo.estoque_estacao["queijo"] = guarda
	loja.entregas.criar_caixa("ing:queijo", Vector3(0, 0.4, 9), Vector3.ZERO)
	conferir.call("caixa", func():
		for cx in loja.entregas.caixas:
			cx.linear_velocity = Vector3.ZERO, func(): mao.call({"tipo": "caixa", "ing": "queijo"}))
	Jogo.registro["atendidos"] = 3
	conferir.call("camera", func(): pass, func(): loja.camera_jogo.modo = "teste")
	loja.camera_jogo.modo = str("primeira")
	Jogo.fase = "fechada"
	Jogo.dia = 6
	Jogo.dinheiro = 3000.0
	conferir.call("cardapio", func(): pass, func(): Cardapio.alternar("x_salada", loja.receitas_da_loja()))
	conferir.call("tema", func(): pass, func(): Cardapio.marcar_tema("italia", loja))
	Jogo.funcionarios = []
	conferir.call("equipe", func(): pass, func(): Jogo.funcionarios.append({"nome": "Teste"}))
	Jogo.funcionarios = []
	checar(d._quando("obra") and d._alvo("obra") is Button, "obra: aponta o botão")
	falta.erase("obra")
	loja.esperando.clear()
	Jogo.nivel = 12
	Jogo.liberados.erase("falafel_massa")
	Jogo.liberados.erase("queijo")
	conferir.call("melhoria", func(): pass, func(): Eventos.desbloqueio.emit("ingrediente", "queijo"))
	for id in ["moto", "pilotar", "delivery", "lixo_areia"]:
		checar(d._quando(id) in [true, false] and (d._alvo(id) == null or d._alvo(id) is Vector3), "%s: confere sem erro" % id)
		falta.erase(id)
	conferir.call("charme", func(): Jogo.liberados.append("queijo"), func(): Jogo.encomendas.append({"id": "vaso", "t": 0.0}))
	Jogo.encomendas.clear()
	for id in ["lixo", "forno", "mesa"]:
		Jogo.dicas_vistas[id] = true
	conferir.call("ajuda", func(): pass, func(): TelaAjuda.abertas += 1, false)
	falta.erase("estacao")  # no teste das dicas
	falta.erase("sujeira")
	falta.erase("lixo_areia")  # em teste_quiosque_completo (_catar_e_jogar)
	checar(falta.is_empty(), "todas conferidas %s" % [falta.keys()])
	loja.queue_free()
	await _esperar(0.1)


func _teste_estoque_app() -> void:
	print("Estoque: cartões, filtro por cozinha e repor de uma vez")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	Jogo.dinheiro = 5000.0
	loja.abrir_computador("estoque")
	await _esperar(0.2)
	var pc := loja._tela_aberta as TelaComputador
	checar(pc._linhas.size() == AppEstoque.liberados().size() and pc._linhas.size() > 90, "um cartão por ingrediente liberado (%d)" % pc._linhas.size())
	var rolar := pc._area.get_node("Rolar") as ScrollContainer
	checar(rolar.size.y > 200 and rolar.get_child(0).size.y > rolar.size.y, "a lista rola em vez de sair da tela")
	checar((pc._area.get_node("Repor") as Button).disabled, "tudo cheio: nada pra repor")
	Jogo.estoque_estacao["nori"] = 2
	Jogo.estoque_estacao["queijo"] = 0
	Jogo.estoque_reserva["queijo"] = 0
	Jogo.estoque_reserva["nori"] = 0
	checar(AppEstoque.acabando(loja).has("nori") and AppEstoque.acabando(loja).has("queijo"), "nori e queijo acabando")
	for id in loja.receitas_da_loja():
		if Dados.ramo(Jogo.ramo)["cardapio"][id]["ingredientes"].has("nori"):
			Cardapio.alternar(id, loja.receitas_da_loja())
	checar(not AppEstoque.acabando(loja).has("nori"), "fora do cardápio não precisa repor")
	Jogo.cardapio_fora = []
	await _esperar(0.1)
	var antes := Jogo.dinheiro
	(pc._area.get_node("Repor") as Button).pressed.emit()
	await _esperar(0.1)
	checar(AppEstoque.acabando(loja).is_empty() and is_equal_approx(antes - Jogo.dinheiro, AppEstoque.custo("nori") + AppEstoque.custo("queijo")), "repor pede uma caixa de cada e cobra certo")
	AppEstoque.filtro = "japao"
	pc._mostrar_aba("estoque")
	checar(pc._linhas.has("nori") and not pc._linhas.has("queijo"), "filtro do Japão")
	AppEstoque.filtro = "todos"
	loja.queue_free()
	await _esperar(0.1)


## Todo passo de prato tem um gesto demonstrado, e a mão some quando o jogador começa.
func _teste_mao_fantasma() -> void:
	print("Mão fantasma: o gesto na primeira vez")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	var vistos := {}
	for id in Dados.receitas_do_ramo("lanchonete"):
		var est: EstacaoChef = loja.estacoes[PratosChef.estacao_da_receita(id)]
		var novos: Array = (Dados.mundo["receitas"][id]["passos"] as Array).filter(func(p): return not vistos.has(p))
		if novos.is_empty():
			continue
		est.comecar(id)
		for p in novos:
			vistos[p] = true
			while est.passo_atual() != p:
				est.preparo["passos"].pop_front()
			loja.abrir_chef(est)
			await _esperar(0.12)
			var tela := loja._tela_aberta as TelaChef
			var m := tela.palco.mini
			if m is MiniFritar:
				for q in m._fr()["pecas"]:
					q["lados"][0] = float(m._fr()["tempo"]) + 0.1
				await get_tree().process_frame
			elif m is MiniCozer and m._boia():
				m._cz()["t"] = 9.0
			var r: Array = m.demo()
			checar(not r.is_empty() and r.any(func(q): return q[2]), "%s: a mão mostra o gesto (%d pontos)" % [p, r.size()])
			loja.fechar_tela()
			await get_tree().process_frame
		est.descartar()
	# aparece, some quando joga, não volta na próxima
	var est: EstacaoChef = loja.estacoes["estacao_doces"]
	est.comecar("brigadeiro")
	loja.abrir_chef(est)
	await _esperar(1.6)
	var palco := (loja._tela_aberta as TelaChef).palco
	checar(palco._fantasma._ativa and palco._fantasma.modulate.a > 0.5, "primeira vez: a mão aparece")
	_apertar_em(palco, palco.mini.centro(), true)
	await _esperar(0.3)
	checar(not palco._fantasma._ativa, "começou a jogar: some")
	palco._fantasma._parado = MaoFantasma.ESPERA_AJUDA
	palco.mini.apertado = false
	await _esperar(0.1)
	palco._fantasma.aprendeu()
	checar(Jogo.gestos_vistos.has("mexer"), "fica guardado que já sabe")
	loja.queue_free()
	await _esperar(0.1)


# --- Cozinhas do Mundo ----------------------------------------------------------------------------

func _teste_mundo_dados() -> void:
	print("Cozinhas do Mundo: dados, liberação e cardápio")
	Jogo.novo_jogo("mina")
	var receitas: Dictionary = Dados.receitas_do_ramo("lanchonete")
	var ramo := Dados.ramo("lanchonete")
	checar(receitas.size() == 52, "%d pratos novos" % receitas.size())
	for id in receitas:
		var r: Dictionary = receitas[id]
		for ing in r["ingredientes"]:
			if not Dados.textos.has("ing_" + ing) or not Dados.produtos.has(ing) or not Dados.progressao["ingredientes"].has(ing):
				checar(false, "%s: ingrediente %s sem nome, produto ou progressão" % [id, ing])
		var niveis: Array = r["ingredientes"].map(func(i): return int(Dados.progressao["ingredientes"][i]["nivel"])) + [int(Jogo.nivel_movel(r["estacao"]))]
		checar(Dados.textos.has("receita_" + id) and Dados.textos.has("sobre_" + id) and Dados.textos.has("cozinha_" + str(r["cozinha"])) and Dados.peca(r["estacao"]) != {}
			and r["passos"].all(func(p): return TelaChef.ICONE_PASSO.has(p) and Dados.textos.has("mini_" + p)), "%s: textos, passos e estação (nível %d)" % [id, niveis.max()])
	# nada aparece antes da hora
	checar(receitas.keys().all(func(i): return not Jogo.receita_disponivel(i)), "começo do jogo: nenhum prato do mundo no cardápio")
	Jogo.nivel = 6
	Jogo.dinheiro = 9999.0
	checar(Jogo.estacao_que_falta("tortilha") == "estacao_discos" and Jogo.estacao_que_falta("carne") == "", "sem a chapa de discos, avisa que falta o móvel")
	Jogo.layout = {"pecas": [{"id": "estacao_sushi", "pos": [0, 0, 9]}]}
	Jogo.liberar_acompanhamentos("estacao_sushi")
	checar(Jogo.receita_disponivel("onigiri") and Jogo.receita_disponivel("hossomaki_pepino") and int(Jogo.estoque_estacao["nori"]) > 0, "o balcão de sushi já vem com onigiri e hossomaki")
	checar(not Jogo.receita_disponivel("nigiri_salmao") and not Jogo.liberados.has("gengibre"), "salmão ainda não: nem o gengibre veio")
	checar(Jogo.situacao("ingrediente", "salmao") == "bloqueado", "o salmão espera o nível 16")
	Jogo.nivel = 16
	checar(Jogo.desbloquear("ingrediente", "salmao") and Jogo.receita_disponivel("nigiri_salmao") and Jogo.receita_disponivel("sashimi_salmao"), "liberou o salmão: gengibre e shoyu vêm junto")
	checar(not Jogo.ingredientes_nas_cubas().has("salmao") and Jogo.eh_do_chef("salmao"), "nada disso ocupa as cubas do lanche")
	# o "sem X" só tira o que se põe por cima
	var rng := RandomNumberGenerator.new()
	var ok := true
	for k in 300:
		rng.seed = k
		var p := Pedido.gerar(ramo, rng, {"chance_modificacao": 1.0}, false, ["temaki_salmao", "arroz_frito", "nigiri_salmao"])
		ok = ok and p.sem.all(func(i): return i in receitas[p.receita].get("tirar", []))
	checar(ok, "ninguém pede temaki sem alga")


func _teste_mundo_doces() -> void:
	await _mundo_na_estacao("estacao_doces")


func _teste_mundo_discos() -> void:
	await _mundo_na_estacao("estacao_discos")


func _teste_mundo_frituras() -> void:
	await _mundo_na_estacao("estacao_frituras")


func _teste_mundo_sushi() -> void:
	await _mundo_na_estacao("estacao_sushi")


func _teste_mundo_massas() -> void:
	await _mundo_na_estacao("estacao_massas")


func _teste_mundo_wok() -> void:
	await _mundo_na_estacao("estacao_wok")


func _teste_mundo_chef() -> void:
	await _mundo_na_estacao("estacao_chef")


## Todo prato da estação, do pedido ao dinheiro, com o ponteiro. Um deles sai "sem" alguma coisa.
func _mundo_na_estacao(id_est: String) -> void:
	print("Cozinhas do Mundo, do pedido ao pagamento: ", Dados.t("peca_" + id_est))
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	if not is_instance_valid(loja.estacoes.get(id_est)):
		loja.colocar_peca({"id": id_est, "pos": ModoTeste.ESTACOES[id_est]})
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	var ramo := Dados.ramo("lanchonete")
	var est: EstacaoChef = loja.estacoes[id_est]
	var j := loja.jogador
	var ids: Array = Dados.receitas_do_ramo("lanchonete").keys().filter(func(i): return Dados.mundo["receitas"][i]["estacao"] == id_est)
	checar(ids.all(func(i): return loja.receitas_possiveis().has(i)), "%d pratos no cardápio" % ids.size())
	for id in ids:
		var sem: Array = []
		if ids.find(id) % 2 == 1 and not Dados.mundo["receitas"][id].get("tirar", []).is_empty():
			sem = [Dados.mundo["receitas"][id]["tirar"][0]]
		var c := ModoTeste.pedir(loja, id, {"sem": sem})
		loja._proximo_cliente = 9999.0
		await _esperar(0.15)
		c.interagir(j)
		var estoque: Dictionary = Jogo.estoque_estacao.duplicate()
		est.interagir(j)
		await _esperar(0.45)
		var tela := loja._tela_aberta as TelaChef
		tela._escolher(id)
		checar(not est.preparo.is_empty(), "%s: começou %s" % [id, est.falta(id) if est.preparo.is_empty() else ""])
		var joga := JogaMundo.new().iniciar(self, tela)
		for passo in est.preparo["passos"].duplicate():
			await _esperar(0.45)
			checar(est.passo_atual() == passo, "%s: passo %s na vez" % [id, passo])
			var n := await joga.passo(false, sem)
			checar(n in ["perfeito", "bom", "feito"], "%s, %s: %s" % [id, passo, n])
		var quer := Pedido.contar(PratosChef.ingredientes(id).filter(func(i): return not sem.has(i)))
		checar(est.pode_servir() and Pedido.contar(est.montagem) == quer, "%s%s: entrou o que o pedido quer %s" % [id, " sem " + str(sem[0]) if not sem.is_empty() else "", "" if Pedido.contar(est.montagem) == quer else str(est.montagem)])
		checar(quer.keys().all(func(i): return int(Jogo.estoque_estacao[i]) == int(estoque[i]) - 1), "%s: gastou uma porção de cada" % id)
		if not est.pode_servir():
			break
		tela._on_servir()
		await _esperar(0.3)
		checar(j.segura("lanche") and j.mao.find_child("Comida", true, false) != null, "%s: o prato está na mão" % id)
		c.interagir(j)
		var nota := float(c.avaliacao.get("nota", 0.0))
		checar(nota >= 4.5 and j.mao_vazia(), "%s: entregue, nota %.2f" % [id, nota])
		checar(c.pagamento["paga"] and is_equal_approx(float(c.pagamento["valor"]), Jogo.preco_receita(id)), "%s: paga %.0f" % [id, float(c.pagamento["valor"])])
		var g := PratosChef.garfada({"prato": id, "receita": id, "ingredientes": PratosChef.ingredientes(id)})
		checar(g.get_child_count() > 0, "%s: tem o que levar à boca" % id)
		g.free()
		loja.clientes.erase(c)
		c.queue_free()
	# errado: trocar o prato derruba a nota
	var ped := Pedido.new()
	ped.receita = ids[0]
	var ruim := {"tipo": "lanche", "chef": true, "prato": ids[0], "receita": ids[0], "ingredientes": PratosChef.ingredientes(ids[0]).slice(1), "pontos_carne": ["queimado"], "mira": ["torto", "torto"]}
	checar(float(ped.avaliar(ruim, ramo)["nota"]) < 2.0, "faltando coisa, queimado e torto: nota baixa")
	loja.queue_free()
	await _esperar(0.1)


func _teste_mundo_teclado_1() -> void:
	await _mundo_no_teclado(["brigadeiro", "acai_tigela"])


func _teste_mundo_teclado_2() -> void:
	await _mundo_no_teclado(["creme_brulee", "tiramisu"])


func _teste_mundo_teclado_3() -> void:
	await _mundo_no_teclado(["tapioca_queijo_coco", "crepe_morango", "shawarma_frango"])


func _teste_mundo_teclado_4() -> void:
	await _mundo_no_teclado(["coxinha_casa", "churros_doce_leite"])


func _teste_mundo_teclado_5() -> void:
	await _mundo_no_teclado(["tempura_camarao", "onigiri", "hossomaki_pepino"])


func _teste_mundo_teclado_6() -> void:
	await _mundo_no_teclado(["temaki_salmao", "feijoada"])


func _teste_mundo_teclado_7() -> void:
	await _mundo_no_teclado(["carbonara", "nhoque_sugo"])


func _teste_mundo_teclado_8() -> void:
	await _mundo_no_teclado(["arroz_frito", "sopa_cebola"])


func _teste_mundo_teclado_9() -> void:
	await _mundo_no_teclado(["panquecas", "empanada_saltena", "ceviche"])


func _teste_mundo_teclado_10() -> void:
	await _mundo_no_teclado(["souvlaki", "jiaozi", "pho"])


func _teste_mundo_teclado_12() -> void:
	await _mundo_no_teclado(["quesadilla", "tortilla_espanhola", "samosa"])


func _teste_mundo_teclado_13() -> void:
	await _mundo_no_teclado(["pastel_nata", "arroz_manga", "loukoumades"])


func _teste_mundo_teclado_14() -> void:
	await _mundo_no_teclado(["goi_cuon", "lomo_saltado", "mac_cheese"])


## O cliente pode pedir sem cada coisa que se põe por cima: nenhum passo pode prender quem não põe nada.
func _teste_mundo_sem_nada() -> void:
	print("Cozinhas do Mundo: passo que só leva o que veio \"sem\" deixa seguir")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	for id in Dados.receitas_do_ramo("lanchonete"):
		var r: Dictionary = Dados.mundo["receitas"][id]
		var tira: Array = r.get("tirar", [])
		if tira.is_empty():
			continue
		var est: EstacaoChef = loja.estacoes[r["estacao"]]
		ModoTeste.encher()
		loja.abrir_chef(est)
		await _esperar(0.1)
		var tela := loja._tela_aberta as TelaChef
		tela._escolher(id)
		await _esperar(0.1)
		var presos: Array = []
		var vistos := 0
		for passo in est.preparo["passos"].duplicate():
			var m: MiniJogo = tela.palco.mini
			var leva: Array = [m.cfg["ing"]] if m.cfg.has("ing") and passo in ["regar", "polvilhar", "ralar"] else (m._itens.map(func(i): return i["ing"]) if m is MiniEmpratar else [])
			if not leva.is_empty() and leva.all(func(i): return tira.has(i)):
				vistos += 1
				if not m.pode_confirmar():
					presos.append(passo)
			m.terminou = true
			m.acabou.emit("bom")
			await _esperar(0.12)
		checar(presos.is_empty(), "%s: %d passo(s) opcionais, dá pra seguir %s" % [id, vistos, "" if presos.is_empty() else "PRESO em " + str(presos)])
		est.descartar()
		loja.fechar_tela()
		await _esperar(0.1)
	loja.queue_free()


func _teste_mundo_teclado_11() -> void:
	await _mundo_no_teclado(["pad_thai", "jollof"])


func _mundo_no_teclado(ids: Array) -> void:
	print("Cozinhas do Mundo só no teclado: ", ", ".join(ids))
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	for id in ids:
		var est: EstacaoChef = loja.estacoes[PratosChef.estacao_da_receita(id)]
		loja.abrir_chef(est)
		await _esperar(0.4)
		var tela := loja._tela_aberta as TelaChef
		tela._escolher(id)
		var joga := JogaMundo.new().iniciar(self, tela)
		for passo in est.preparo["passos"].duplicate():
			await _esperar(0.45)
			var n := await joga.passo(true)
			checar(n in ["perfeito", "bom", "feito"], "%s, %s no teclado: %s" % [id, passo, n])
			if n == "":
				break
		checar(est.pode_servir(), "%s: pronto só com o teclado" % id)
		est.descartar()
		tela.fechar()
		await _esperar(0.2)
	loja.queue_free()
	await _esperar(0.1)


## Todo minijogo da Estação do Chef termina só com teclado (setas, Espaço e Enter).
func _teste_minijogos_teclado() -> void:
	await _chef_no_teclado(["sopa_legumes"])


func _teste_minijogos_teclado_2() -> void:
	await _chef_no_teclado(["tilapia_grelhada", "bacon_crocante", "asinhas_barbecue"])


func _chef_no_teclado(receitas: Array) -> void:
	print("Minijogos do chef só no teclado: ", ", ".join(receitas))
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	ModoTeste.encher()
	loja._proximo_cliente = 9999.0
	var est := loja.estacao_chef
	loja.abrir_chef(est)
	await _esperar(0.4)
	var tela := loja._tela_aberta as TelaChef
	for id in receitas:
		if id == "asinhas_barbecue":
			est.asinhas = ["ponto", "ponto", "ponto", "ponto"]
		tela._escolher(id)
		for passo in est.preparo["passos"].duplicate():
			await _esperar(0.45)
			var nota := await _passo_no_teclado(tela)
			checar(nota != "", "%s, %s no teclado: %s" % [id, passo, nota])
		checar(est.pode_servir(), "%s pronto sem mouse" % id)
		est.descartar()
		tela._seguir()
	loja.queue_free()
	await _esperar(0.1)


func _acao_mini(acao: String, sim := true) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = sim
	(get_tree().get_first_node_in_group("palco_mini") as PalcoMini).entrada(e)


## Leva o cursor até lá com as setas.
func _setas_ate(palco: PalcoMini, onde: Vector3) -> void:
	var t := 0.0
	while t < 4.0 and is_instance_valid(palco) and palco.mini != null:
		var d := Vector2(onde.x - palco.mini.ponta.x, onde.z - palco.mini.ponta.z)
		if d.length() < 0.008:
			break
		for a in [["mover_direita", d.x], ["mover_esquerda", -d.x], ["mover_tras", d.y], ["mover_frente", -d.y]]:
			if a[1] > 0.004:  # tecla: ou está apertada, ou não
				Input.action_press(a[0])
			else:
				Input.action_release(a[0])
		t += get_process_delta_time()
		await get_tree().process_frame
	for a in ["mover_direita", "mover_esquerda", "mover_tras", "mover_frente"]:
		Input.action_release(a)
	await get_tree().process_frame


func _passo_no_teclado(tela: TelaChef) -> String:
	var est := tela.estacao
	var palco := tela.palco
	var m := palco.mini
	var saiu := [""]
	m.acabou.connect(func(n): saiu[0] = n if n != "" else "feito")  # a panela não dá nota
	palco._por_mouse = false
	await get_tree().process_frame
	match est.passo_atual():
		"panela", "empratar":
			for i in m._itens.duplicate():
				if not PratosChef.ingredientes(est.preparo["receita"]).has(i["ing"]):
					continue
				await _setas_ate(palco, i["base"])
				_acao_mini("interagir_tecla")
				var alvo: Vector3 = EstacaoChef.BOCA if est.passo_atual() == "panela" else EstacaoChef.PRATO + Vector3(i["lugar"].x, 0, i["lugar"].y)
				await _setas_ate(palco, alvo)
				_acao_mini("interagir_tecla")
				await _esperar(0.05)
			_acao_mini("confirmar")
		"mexer":
			var t := 0.0
			while not m.terminou and t < 25.0:
				if m._vel < (MiniMexer.LENTO + MiniMexer.RAPIDO) / 2.0:  # olhando o anel: aperta quando vai ficando devagar
					Input.action_press("mover_direita")
				else:
					Input.action_release("mover_direita")
				t += get_process_delta_time()
				await get_tree().process_frame
			Input.action_release("mover_direita")
		"concha":
			_acao_mini("interagir_tecla")
			var t := 0.0
			while m._nivel < 0.84 and t < 6.0:
				t += get_process_delta_time()
				await get_tree().process_frame
			_acao_mini("interagir_tecla", false)
		"sal", "verde":
			for p in m._pontos.duplicate():
				if m.terminou:
					break
				await _setas_ate(palco, m._alvo + p["p"])
				if not m.apertado:
					_acao_mini("interagir_tecla")
				var t := 0.0
				while p["q"] < 1.0 and not m.terminou and t < 3.0:
					t += get_process_delta_time()
					await get_tree().process_frame
				_acao_mini("interagir_tecla", false)
				if m.apertado:
					_acao_mini("interagir_tecla")
			if not m.terminou:
				_acao_mini("confirmar")
		"grelha":
			for lado in 2:
				est.preparo["fogo"]["lados"][lado] = est.tempo_lado() + 0.2
				await _esperar(0.05)
				Input.action_press("mover_frente")
				await _esperar(0.1)
				Input.action_release("mover_frente")
				_acao_mini("interagir_tecla")
				await get_tree().process_frame
				_acao_mini("interagir_tecla", false)
				await _esperar(1.0)
		"crocante":
			for k in 4:
				await get_tree().process_frame  # tirou uma, a escolha pula sozinha pra próxima
				est.preparo["tiras"][m._sel]["t"] = est.tempo_tira() + 0.2
				_acao_mini("interagir_tecla")
				await get_tree().process_frame
				_acao_mini("interagir_tecla", false)
				await _esperar(0.05)
		"sacudir":
			_acao_mini("interagir_tecla")
			var t := 0.0
			var lado := false
			while not m.terminou and t < 15.0:
				lado = not lado
				Input.action_press("mover_direita" if lado else "mover_esquerda")
				Input.action_release("mover_esquerda" if lado else "mover_direita")
				await _esperar(0.28)
				t += 0.28
			Input.action_release("mover_direita")
			Input.action_release("mover_esquerda")
	var t := 0.0
	while saiu[0] == "" and t < 3.0:
		t += 0.1
		await _esperar(0.1)
	await get_tree().process_frame
	return saiu[0]


func _clique(pos: Vector2, apertou: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = apertou
	e.position = pos
	return e


## Espera a animação da bancada acabar (até 3 s de jogo: mais que isso ela travou, e o teste seguinte acusa).
func _bancada_parar(bp: BancadaPizza) -> void:
	var t := 0.0
	while bp.animando and t < 3.0:
		t += get_process_delta_time()
		await get_tree().process_frame
	await _esperar(0.3)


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
	await _bancada_parar(bp)
	for ing in ["molho_tomate", "queijo", "calabresa"]:
		checar(bp.escolher(ing), "põe " + ing)
		await _bancada_parar(bp)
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
	for c in CortePizza.iguais(6):
		checar(bp.cortar(c), "passada da carretilha")
	checar(bp.pizza.get("fatiada", false) and bp.find_child("Fatias", true, false) != null
		and CortePizza.contar(bp.pizza["cortes"]) == 6, "cortada em 6 pedaços de verdade")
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
	var cortes: Array = lanche["cortes"]
	lanche["cortes"] = []
	checar(float(p.avaliar(lanche, ramo)["nota"]) < 5.0, "sem cortar perde um pouco")
	lanche["fatiada"] = true
	lanche["cortes"] = cortes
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
	f.loja = loja
	checar(f.sabe_fazer(p), "o cozinheiro também sabe fazer pizza")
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
	var mi := m.find_child("Mancha", true, false) as MeshInstance3D
	checar(mi != null and mi.mesh.get_surface_count() == 1, "poça é uma malha só (1 draw call)")
	var cor: Color = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0]
	checar(cor.a < 0.9 and cor.get_luminance() > 0.25, "mancha de refri é clara e translúcida")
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
	loja.abrir_montagem(b)
	await _esperar(0.3)
	checar(not trilho.visible, "na bancada as comandinhas saem da frente (a receita está no painel)")
	loja.fechar_tela()
	await _esperar(0.8)
	checar(trilho.visible, "saiu da bancada: as comandinhas voltam")
	var moto := loja.find_children("MotoJogador*", "", true, false)[0] as Node3D
	checar(moto._rodas.size() == 2 and moto._visual.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.is_visible_in_tree()).size() == 4, "moto = corpo + frente que vira + 2 rodas que giram (4 malhas, não 45)")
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
	checar(_dentro_da_tela(tm._ui["topo_painel"]) and _dentro_da_tela(tm._ui["aba"]), "a receita aparece à esquerda, dentro da tela")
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


func _teste_acabamentos() -> void:
	print("Acabamentos: cor e material de cada parte do móvel")
	var ruins := []
	for f in Dados.acabamentos["familias"]:
		for id in Acabamentos.familia(f):
			var a := Acabamentos.dados("%s/%s" % [f, id])
			if not Color.html_is_valid(str(a["cor"])) or (str(a.get("tex", "")) != "" and not ResourceLoader.exists(Acabamentos.PASTA + str(a["tex"]) + ".png")):
				ruins.append(id)
	checar(ruins.is_empty(), "toda cor é válida e toda textura existe %s" % [ruins])
	checar(Dados.acabamentos["componentes"].keys().all(func(c): return c in Visuais.COMPONENTES) \
		and Visuais.COMPONENTES.all(func(c): return not Acabamentos.familias_de(c).is_empty()), "as partes são as mesmas do contrato dos modelos")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	await _esperar(0.1)
	var mesas: Array = loja.pecas.filter(func(o): return o.id_peca == "mesa")
	var mesa: ObjetoLoja = mesas[0]
	var cor_de := func(o: ObjetoLoja, parte: String) -> Color:
		for s in Acabamentos._superficies(o.visual):
			if Visuais.componente_do_material(s[2]) == parte:
				var mi := s[0] as MeshInstance3D
				if not mi.has_meta(MalhaLeve.META):
					return (mi.get_active_material(s[1]) as StandardMaterial3D).albedo_color
				# móvel leve: a cor da parte tem que estar nos vértices que vão pra tela
				var vestido: Material = mi.get_meta(MalhaLeve.META)[1][s[1]]
				var cor: Color = ((vestido if vestido != null else s[2]) as StandardMaterial3D).albedo_color
				for k in mi.mesh.get_surface_count():
					var tons: Variant = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_COLOR]
					for t: Color in tons if tons != null else PackedColorArray():
						if absf(t.r - cor.r) + absf(t.g - cor.g) + absf(t.b - cor.b) < 0.02:
							return cor
		return Color.BLACK
	checar(Acabamentos.componentes(mesa.visual) == ["tampo", "pes"], "a mesa tem tampo e pés")
	var fabrica: Color = cor_de.call(mesa, "tampo")
	var fabrica_pes: Color = cor_de.call(mesa, "pes")
	loja.acabar(mesa, "tampo", "pedra/marmore")
	checar(cor_de.call(mesa, "tampo").is_equal_approx(Color("#F4F1EC")) and cor_de.call(mesa, "pes").is_equal_approx(fabrica_pes), "muda o tampo e só ele")
	checar(mesas.size() < 2 or cor_de.call(mesas[1], "tampo").is_equal_approx(fabrica), "a outra mesa igual não muda junto")
	loja.acabar(mesa, "tampo", "estofado/linho_cru")
	checar(cor_de.call(mesa, "tampo").is_equal_approx(fabrica), "tampo não aceita estofado")
	loja.acabar(mesa, "tampo", "madeira/nogueira")
	# salva e volta igual
	var texto := JSON.stringify(loja.layout)
	loja.queue_free()
	await _esperar(0.05)
	Jogo.layout = JSON.parse_string(texto)
	loja = Loja.new()  # sem novo_jogo: é a loja do save
	add_child(loja)
	await _esperar(0.1)
	mesas = loja.pecas.filter(func(o): return o.id_peca == "mesa")
	checar(cor_de.call(mesas[0], "tampo").is_equal_approx(Color("#7A4B2E")), "a cor volta com o save")
	# a tela no modo obra
	Jogo.fase = "fechada"
	loja.abrir_obra()
	var m := loja.modo_obra
	m._selecionar(mesas[0], false)
	checar(m._bt_cores.visible, "mesa escolhida mostra o botão Cores")
	m.abrir_cores()
	var pa := m._painel.find_children("*", "PainelAcabamento", true, false)[0] as PainelAcabamento
	pa.mostrar("pes")
	pa.escolher("metal/latao")
	checar(cor_de.call(mesas[0], "pes").is_equal_approx(Color("#D9A845")), "tocar na bolinha veste a peça na hora")
	pa._ligar_iguais(true)
	checar(mesas.all(func(o): return cor_de.call(o, "pes").is_equal_approx(Color("#D9A845")) and cor_de.call(o, "tampo").is_equal_approx(Color("#7A4B2E"))), "\"todas iguais\" veste as %d mesas" % mesas.size())
	pa.escolher("")
	checar(mesas.all(func(o): return cor_de.call(o, "pes").is_equal_approx(fabrica_pes)), "\"original\" volta ao de fábrica")
	pa.fechar.emit()
	checar(m._sel == null and not m._painel.visible, "fechar o painel solta a peça")
	m.fechar()
	loja.queue_free()
	Jogo.novo_jogo("mina")
	await _esperar(0.1)


func _teste_ceu_e_luz() -> void:
	print("Céu e luz: o dia clareia, o sol anda, a noite tem estrelas e lâmpada")
	var loja := _nova_loja()
	await _esperar(0.2)
	var ceu := loja.ceu
	var dia := ceu.cores_da_hora(12.0)
	var noite := ceu.cores_da_hora(20.0)
	checar(float(dia["forca"]) > float(noite["forca"]) * 2.0, "a luz direta do dia é bem mais forte que a da noite")
	checar(float(noite["lamp"]) > float(dia["lamp"]) and float(noite["noite"]) > 0.7 and float(dia["noite"]) == 0.0, "à noite acendem lâmpadas e estrelas")
	checar((dia["amb"] as Color).b > (dia["amb"] as Color).r and (noite["amb"] as Color).b > (noite["amb"] as Color).r, "lá fora o ambiente é frio")
	checar(ceu.direcao_sol(8.0).x * ceu.direcao_sol(16.0).x < 0.0 and ceu.direcao_sol(12.0).y > 0.5, "o sol cruza o céu de um lado pro outro")
	# nenhum salto: de 3 em 3 minutos a luz muda pouco
	var salto := 0.0
	var h := 6.0
	ceu.definir_hora(h)
	var antes := ceu._luz.light_energy
	while h < 22.0:
		h += 0.05
		ceu.definir_hora(h)
		salto = maxf(salto, absf(ceu._luz.light_energy - antes))
		antes = ceu._luz.light_energy
	checar(salto < 0.12, "a luz direta não pula de uma hora pra outra (%.3f)" % salto)
	var c := Cliente.new()
	loja._sombra_da_pessoa(c)
	checar(c.get_node_or_null("SombraContato") != null, "gente tem sombra no pé")
	c.free()
	loja.queue_free()
	await _esperar(0.1)


func _teste_painel_receita() -> void:
	print("Painel de receita: pilha, passo de agora, etapas e ponto da comida")
	var antes := get_tree().root.size
	var aberto := PainelReceita.aberto()
	get_tree().root.size = Vector2i(1600, 720)
	var loja := _nova_loja()
	Jogo.fase = "aberta"
	await _esperar(0.3)
	var b: BancadaMontagem = loja.bancada
	var p := Pedido.new()
	p.numero = 7
	p.receita = "x_tudo"
	p.sem = ["tomate"]
	p.fritas = true
	p.bebida = "suco"
	p.extra = "coxinha"
	var estado := func(ls: Array, ing: String) -> String:
		for l in ls:
			if l["ing"] == ing and not l.has("tampa"):
				return l["estado"]
		return ""
	var ls := PainelReceita.linhas(p, b)
	checar(ls[0]["ing"] == "pao" and ls[0]["estado"] == "agora" and ls.back().get("tampa", false), "a pilha começa no pão e termina na tampa")
	checar(estado.call(ls, "tomate") == "sem", "o que o cliente não quer aparece marcado")
	b.montagem = ["pao", "carne"]
	b.pontos_carne = ["queimado"]
	ls = PainelReceita.linhas(p, b)
	checar(estado.call(ls, "carne") == "feito" and ls[1]["icone"] == "carne_queimado", "a carne posta mostra o ponto dela")
	checar(estado.call(ls, "queijo") == "agora" and ls.filter(func(l): return l["estado"] == "agora").size() == 1, "um passo de cada vez em destaque")
	b.montagem = ["pao", "carne", "tomate", "ketchup"]
	ls = PainelReceita.linhas(p, b)
	checar(estado.call(ls, "tomate") == "sobra" and estado.call(ls, "ketchup") == "sobra", "o que foi a mais aparece como erro")
	b.montagem = []
	b.pontos_carne = []
	b.bebida = "suco"
	var ac := PainelReceita.acompanhamentos(p, b)
	checar(ac.size() == 3 and not ac[0]["feito"] and ac[1]["feito"], "fritas, bebida e extra marcam o que já está na bancada")
	b.bebida = ""
	var et := PainelReceita.etapas(p, b).map(func(e): return e["icone"])
	checar(et.has("acao_chapa") and et.has("acao_cortar") and et.back() == "acao_servir", "etapas: chapa, faca e servir")
	for id in et + ls.map(func(l): return l["icone"]) + ac.map(func(a): return a["icone"]):
		checar(Visuais.icone(id) != null, "ícone existe: " + id)
	checar(PainelReceita.no_fogo("carne", "cru", 5.0, 10.0, 10.0, false)["passo"] == ""
		and PainelReceita.no_fogo("carne", "cru", 11.0, 10.0, 10.0, true)["passo"] == "acao_virar"
		and PainelReceita.no_fogo("carne", "ponto", 11.0, 10.0, 10.0, false)["passo"] == "certo"
		and PainelReceita.no_fogo("carne", "queimado", 25.0, 10.0, 10.0, false)["passo"] == "acao_lixo", "o selo diz esperar, virar, tirar ou jogar fora")
	# o maior pedido do cardápio com a chapa cheia cabe na tela, aberto e recolhido
	loja.tickets.append(p)
	for i in 4:
		loja.chapa.colocar_carne()
	loja.abrir_montagem(b)
	for v in [true, false]:
		PainelReceita.definir_aberto(v)
		await _esperar(0.3)
		var tm := loja._tela_aberta as TelaMontagem
		checar(_dentro_da_tela(tm._ui["topo_painel"]) and _dentro_da_tela(tm._ui["aba"]),
			"X-Tudo com tudo cabe na tela (%s): %s" % ["aberto" if v else "recolhido", (tm._ui["topo_painel"] as Control).get_global_rect()])
	loja.fechar_tela()
	await _esperar(0.4)
	# nada do que se usa fica embaixo do painel ou dos botões, em tela de celular, 16:9 e tablet
	for tam in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_tree().root.size = tam
		for v in [true, false]:
			PainelReceita.definir_aberto(v)
			loja.abrir_montagem(b)
			await _esperar(1.3)
			var tm := loja._tela_aberta as TelaMontagem
			var esq := (tm._ui["aba"] as Control).get_global_rect().end.x
			var dir := (tm._ui["lado"] as Control).get_global_rect().position.x
			var fora: Array = []
			var pontos := tm.modo._potes.map(func(q): return [q["ing"], q["base"]])
			for lado in [-0.14, 0.14]:  # o recado da mira ("Encaixe perfeito!") em cima do lanche montado
				pontos.append(["lanche", tm.modo._lugar_alvo("pilha") + Vector3(lado, 0.12, 0)])
			pontos.append(["tábua", tm.modo._lugar_alvo("tabua")])
			for q in pontos:
				var x := tm.modo._na_tela(q[1]).x
				if x < esq or x > dir:
					fora.append([q[0], int(x)])
			checar(fora.is_empty(), "lanche, tábua e potes livres do painel em %s (%s): %s" % [tam, "aberto" if v else "recolhido", fora])
			loja.fechar_tela()
			await _esperar(0.4)
	# fechar e reabrir na hora: a câmera fica na bancada, e na saída volta pro jogador
	loja.abrir_montagem(b)
	await _esperar(0.6)
	loja.fechar_tela()
	await _esperar(0.1)
	loja.abrir_montagem(b)
	await _esperar(0.7)
	checar(get_viewport().get_camera_3d() == (loja._tela_aberta as TelaMontagem).modo._cam, "reabrir a bancada na hora não perde a câmera de cima")
	loja.fechar_tela()
	await _esperar(0.6)
	checar(get_viewport().get_camera_3d() == loja.jogador.camera, "saindo, a câmera volta pro jogador")
	PainelReceita.definir_aberto(aberto)
	loja.queue_free()
	get_tree().root.size = antes
	await _esperar(0.2)


func _teste_placa_molhado() -> void:
	print("Placa de piso molhado: dá pra ler dos dois lados")
	var placa := Ferramentas.modelo("placa_piso_molhado")
	var faces := 0
	for mi: MeshInstance3D in placa.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if not str(mi.mesh.surface_get_material(i).resource_name).contains("arte"):
				continue
			faces += 1
			var arr := mi.mesh.surface_get_arrays(i)
			var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var frente := signf((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)[0].z)
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var certos := 0
			for k in pos.size():
				# de quem olha a face, o começo do texto (U menor) fica à esquerda
				if (uv[k].x < 0.5) == (pos[k].x * frente < 0.0):
					certos += 1
			checar(certos == pos.size(), "%s: o texto não sai espelhado" % mi.name)
	checar(faces == 2, "a placa tem arte na frente e no verso")
	placa.free()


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
	bp.proximo_desvio = Vector2(0.05, 0.0)
	bp.escolher("molho_tomate")
	checar(bp.pizza.get("mira", []) == ["bom"], "pizza tem folga maior (5 cm ainda é quase)")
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
	checar(d.ativo() and d.motoboys.size() == 1 and d.motoboys[0].corpo.visible, "contratou: ele espera na calçada, do lado da moto")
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
	checar(j.mao_vazia() and not d.motoboys[0].viagem.is_empty() and not loja.tickets.has(p), "a moto sai e o ticket sai do trilho")
	checar(not d.motoboys[0].corpo.visible and not d.ocioso(), "o entregador some (está na rua)")
	var dinheiro_antes := loja.dinheiros.size()
	var v := d.motoboys[0].viagem
	d._andar(d.motoboys[0], float(v["ida"]) + 0.01)
	checar(v.has("pagamento") and bool(v["pagamento"]["paga"]), "chegou: o cliente paga o lanche certo")
	checar(is_equal_approx(float(v["avaliacao"]["espera"]), 1.0), "saiu logo: chegou dentro do prazo")
	d._andar(d.motoboys[0], float(v["volta"]) + 0.01)
	checar(d.motoboys[0].viagem.is_empty() and loja.dinheiros.size() == dinheiro_antes + 1, "voltou com o dinheiro e deixou no balcão")
	checar(int(cand.get("entregas", 0)) == 1 and d.ocioso(), "conta uma entrega pro nível dele")
	# atrasado: prazo já estourado na saída
	var e2 := d.novo_pedido(longe)
	e2["criado"] = loja.tempo_dia - Delivery.prazo(e2) * 1.2
	j.segurar({"tipo": "lanche", "ingredientes": (e2["pedido"] as Pedido).esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]})
	d.interagir_entregador(j)
	d._andar(d.motoboys[0], float(d.motoboys[0].viagem["ida"]) + 0.01)
	checar(float(e2["avaliacao"]["espera"]) < 0.7, "demorou na cozinha: chega atrasado e a nota cai")
	d._andar(d.motoboys[0], 100.0)
	var mapa := TelaMapa.new()
	mapa.loja = loja
	loja.abrir_tela(mapa)
	await _esperar(0.3)
	mapa.vista.ver_tudo()
	var quadro := Rect2(Vector2.ZERO, mapa.vista.size)
	checar(quadro.has_point(mapa.no_mapa(Vector3(0, 0, 7))) and quadro.has_point(mapa.no_mapa(longe["pos"])),
		"o mapa mostra a loja e os endereços longe dentro dele")
	loja.fechar_tela()
	Jogo.fase = "fechando"
	checar(d.ocioso(), "sem delivery pendente, o dia pode fechar")
	loja.queue_free()
	Jogo.demo = false
	await _esperar(0.2)


## No dia em que a filial dele abre, o Seu Bigode só fala pela janela do dia: não fica um boneco plantado na frente do balcão.
func _teste_sem_bigode_parado() -> void:
	print("Dia 2: a loja abre sem ninguém parado dentro")
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 2
	Jogo.rival = {"aberto": 2, "vitorias": 0, "jogada": "normal"}
	Jogo.evento_dia = {"rival_abriu": true}
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.3)
	var dentro := loja.get_children().filter(func(n): return n is Node3D and n != loja.jogador and Rect2(-4, -1.5, 8, 7).has_point(Vector2(n.position.x, n.position.z)) \
		and str(n.scene_file_path).contains("personagens"))
	checar(dentro.is_empty(), "ninguém dentro da loja antes de abrir %s" % [dentro])
	checar(loja._tela_aberta is TelaEvento and str((loja._tela_aberta as TelaEvento).texto).contains(Dados.t("rival_abriu", {"nome": Dados.t("rival_nome")})), "a fala dele aparece na janela do dia")
	loja.queue_free()
	await _esperar(0.1)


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
	checar(bool(Dados.peca("parede").get("movel", false)) and Construcao.new().has_method("pose_abertura"), "módulo de parede é móvel")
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
	await _esperar(3.0)
	j.mover_toque = Vector2.ZERO
	var andou := Vector2(j.global_position.x - antes.x, j.global_position.z - antes.z).length()
	checar(andou > 16.0, "de moto anda bem mais rápido que a pé (%.1f m em 3 s, saindo parado)" % andou)
	checar(j.acao_atual == "", "andando não dá pra descer")
	await _moto_fisica(loja, j, m)
	# de frente pra loja: para na porta
	j.global_position = Vector3(0, 0.1, 12.0)
	j.rotation.y = 0.0
	m.velocidade = 0.0
	j.mover_toque = Vector2(0, -1)
	await _esperar(2.0)
	j.mover_toque = Vector2.ZERO
	checar(j.global_position.z > loja.retangulo_lote().end.y, "a moto não entra na loja")
	checar(j.acao_atual == Dados.t("acao_descer_moto"), "parada, a ação é descer")
	j.interagir()
	checar(j.moto == null and m.get_parent() == loja and m.acao(j) == Dados.t("acao_subir_moto"), "desceu: a moto fica onde parou")
	m.estacionar()
	checar(m.position.is_equal_approx(MotoJogador.PARADA), "de manhã volta pra vaga")
	loja.queue_free()
	await _esperar(0.1)


## Comidas maiores nas vistas de cima, sem nunca acumular; colisão e bancada não mudam.
func _teste_perspectiva() -> void:
	print("Tamanho por vista: maior de cima, de verdade nos olhos, sem acumular")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := _nova_loja()
	await _esperar(0.2)
	Jogo.estoque_estacao["carne"] = 9
	loja.chapa.colocar_carne()
	var no: Node3D = loja.chapa.carnes[0]["no"]
	var base := no.scale
	var forma := (loja.chapa.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D)
	var fx := forma.global_transform
	var maior := true
	for i in 6:
		loja.camera_jogo.trocar("cima" if i % 2 == 0 else "inclinada")
		await _esperar(0.35)
		maior = maior and is_equal_approx(no.scale.x, base.x * 1.35)
		loja.camera_jogo.trocar("primeira")
		await _esperar(0.35)
		maior = maior and no.scale.is_equal_approx(base)
	checar(maior, "seis idas e voltas: sempre 1,35x de cima e a original nos olhos")
	loja.camera_jogo.trocar("cima")
	await _esperar(0.1)
	loja.camera_jogo.trocar("primeira")  # troca no meio da transição
	await _esperar(0.4)
	checar(no.scale.is_equal_approx(base), "trocar no meio da animação não deixa resto")
	checar(forma.global_transform.is_equal_approx(fx), "a colisão do equipamento não muda")
	loja.camera_jogo.trocar("cima")
	await _esperar(0.35)
	loja.chapa.colocar_carne()  # posta já na vista de cima
	var no2: Node3D = loja.chapa.carnes[1]["no"]
	checar(is_equal_approx(no2.scale.x, base.x * 1.35), "carne posta de cima já nasce grande")
	loja.abrir_montagem(loja.bancada)
	await _esperar(0.4)
	checar(no.scale.is_equal_approx(base), "com a câmera na bancada, tamanho de verdade")
	loja.fechar_tela()
	loja.camera_jogo.trocar("primeira")
	await _esperar(0.4)
	checar(no2.scale.is_equal_approx(base), "a posta de cima volta pro tamanho original")
	loja.queue_free()
	await _esperar(0.1)


## Balão da cozinha: estados certos, aparece perto, some longe, e só lê.
func _teste_balao() -> void:
	print("Balão da cozinha: o que está no fogo, visto de cima")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var loja := _nova_loja()
	await _esperar(0.3)
	Jogo.estoque_estacao["carne"] = 9
	var ch := loja.chapa
	checar(BalaoCozinha.ler(ch).is_empty(), "chapa vazia: sem balão")
	for i in 4:
		ch.colocar_carne()
	var l := ch.tempo_lado()
	var m := ch.margem()
	ch.set_process(false)
	var casos := [[[0.5, 0.0], "cru"], [[l * 0.6, 0.0], "preparando"], [[l + 0.5, 0.0], "virar"], [[l + 0.5, l], "pronto"],
		[[l + m * 0.8, l], "quase"], [[l + m + 1.0, l], "queimado"]]
	var certos := 0
	for c in casos:
		ch.carnes[0]["lados"] = c[0]
		var antes := str(ch.carnes)
		if BalaoCozinha.ler(ch)[0]["estado"] == c[1] and str(ch.carnes) == antes:
			certos += 1
		else:
			print("     ", c, " deu ", BalaoCozinha.ler(ch)[0]["estado"])
	checar(certos == casos.size(), "cru, no fogo, virar, pronto, quase queimando e queimado (sem mexer na chapa)")
	checar(BalaoCozinha.ler(ch).size() == 4, "uma figura por carne")
	var balao := loja.hud.find_child("BalaoCozinha", true, false) as BalaoCozinha
	var j := loja.jogador
	j.global_position = ch.to_global(Vector3(0, 0.1, 1.2))
	await _esperar(0.7)
	var selo := ch.carnes[1]["etiqueta"] as SeloFogo
	checar(balao.mostrando().has(ch) and selo.layers == 0, "perto: abre o balão e o selinho some")
	j.global_position = ch.to_global(Vector3(0, 0.1, 6.5))
	await _esperar(0.7)
	checar(not balao.mostrando().has(ch) and selo.layers == 1, "longe: fecha e o selinho volta")
	if loja.forno_pizza != null:
		loja.forno_pizza.colocar({"coberturas": ["massa", "molho_tomate", "queijo"], "ponto": "cru", "seed": 1})
		loja.forno_pizza.pizzas[0]["t"] = loja.forno_pizza.tempo() + 0.5
		checar(BalaoCozinha.ler(loja.forno_pizza)[0]["estado"] == "pronto", "forno de pizza também tem balão")
	loja.fritadeira.por_batata(null, false)
	checar(BalaoCozinha.ler(loja.fritadeira)[0]["ing"] == "batata", "fritadeira também")
	loja.queue_free()
	await _esperar(0.1)


## Peso, curva, olhar, rodas, velocímetro e pose (tudo na rua, longe da loja).
func _moto_fisica(loja: Loja, j: Jogador, m: MotoJogador) -> void:
	var rua := func():
		m._zerar()
		m.inclinacao = 0.0
		j.velocity = Vector3.ZERO
		j.global_position = Vector3(-30.0, 0.1, 14.8)
		j.rotation.y = -PI / 2.0
	# ganha velocidade aos poucos, solta e rola, freia mais curto do que rola
	rua.call()
	j.mover_toque = Vector2(0, -1)
	await _esperar(0.3)
	var v1 := m.velocidade
	await _esperar(0.9)
	var v2 := m.velocidade
	checar(v1 > 0.2 and v1 < 2.6 and v2 > v1 * 2.0, "gás progressivo (%.1f m/s em 0,3 s; %.1f em 1,2 s)" % [v1, v2])
	var x0 := j.global_position.x
	var t0 := Time.get_ticks_usec()
	var q0 := Engine.get_physics_frames()
	await _esperar(0.25)
	var dt := (Engine.get_physics_frames() - q0) / float(Engine.physics_ticks_per_second)
	var media := (j.global_position.x - x0) / maxf(dt, 0.001) * 3.6
	checar(absf(m.kmh() - media) < 6.0 and m.kmh() > 15.0, "velocímetro mostra a velocidade de verdade (%.0f km/h; andou %.0f)" % [m.kmh(), media])
	# olhar pro lado não vira a moto
	var dir := j.rotation.y
	j.olhar(Vector2(400, 0), 0.003)
	await _esperar(0.15)
	checar(is_equal_approx(j.rotation.y, dir) and absf(j.olhar_moto.x) > 0.3, "olhar pro lado vira a cabeça, não a moto")
	j.mover_toque = Vector2.ZERO
	var a := m.velocidade
	await _esperar(0.4)
	var rolou := a - m.velocidade
	checar(rolou > 0.2 and m.velocidade > 3.0, "soltou o gás: ela continua rolando (perdeu %.1f m/s em 0,4 s)" % rolou)
	j.mover_toque = Vector2(0, 1)
	a = m.velocidade
	await _esperar(0.4)
	checar(a - m.velocidade > rolou * 2.0 and m.freando or m.velocidade < 0.5, "o freio segura bem mais que soltar")
	await _esperar(1.6)
	checar(m.velocidade < -0.5 and m.velocidade >= -2.7, "parada, segurando pra trás, dá ré devagar (%.1f m/s)" % m.velocidade)
	# curva: deita pro lado da curva e volta aos poucos
	rua.call()
	m.velocidade = 9.0
	j.mover_toque = Vector2(1, -0.6)
	var r0 := j.rotation.y
	await _esperar(0.12)
	var cedo := m._giro
	await _esperar(0.5)
	checar(m._giro > cedo * 1.5 and j.rotation.y < r0 - 0.1, "a moto resiste: a curva entra aos poucos")
	checar(m.inclinacao > 0.2 and m.inclinacao < 0.7 and m._inclina.rotation.z < -0.15, "deita pro lado da curva (%.0f graus)" % rad_to_deg(m.inclinacao))
	var deitada := m.inclinacao
	j.mover_toque = Vector2(0, -0.6)
	await _esperar(0.1)
	checar(m.inclinacao > deitada * 0.35, "não levanta de uma vez")
	await _esperar(1.4)
	checar(absf(m.inclinacao) < 0.03 and absf(m._giro) < 0.03, "volta sozinha pro prumo e segue reto")
	# rodas: giram no eixo delas (o X da moto), sem rodopiar
	checar(m._rodas.size() == 2, "duas rodas")
	for r: Node3D in m._rodas:
		var malha := r.get_node("Roda") as MeshInstance3D
		var cx := malha.mesh.get_aabb()
		checar(cx.size.x < cx.size.y * 0.5 and absf(cx.size.y - cx.size.z) < 0.02, "o eixo da roda é o X (%.2f x %.2f x %.2f)" % [cx.size.x, cx.size.y, cx.size.z])
		checar(r.basis.x.is_equal_approx(Vector3.RIGHT) and cx.get_center().length() < 0.01, "a roda gira no lugar")
	# pose de pilotar, nas vistas de cima
	loja.camera_jogo.trocar("inclinada")
	await _esperar(0.6)
	var corpo: Node3D = loja.camera_jogo._corpo
	var sk := corpo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var quadril: Vector3 = m._inclina.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone("torso")).origin))
	checar(quadril.y > MotoJogador.BANCO.y - 0.03 and quadril.y < MotoJogador.BANCO.y + 0.18 and absf(quadril.x) < 0.05, "sentado no banco (quadril a %.2f m)" % quadril.y)
	checar(sk.get_node_or_null("PosePiloto") != null and (sk.get_node("PosePiloto") as PosePiloto).ligada, "com a pose de pilotar")
	j.mover_toque = Vector2.ZERO
	loja.camera_jogo.trocar("primeira")
	await _esperar(0.6)


## O botão Obra com entrada de verdade (o evento passa pela tela, não chama a função direto).
func _teste_botao_obra() -> void:
	print("Botão Obra: toque, clique e tecla abrem de verdade")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	Jogo.fase = "fechada"
	var antes := Jogo.controles_toque
	for toque in [1, 0]:
		Jogo.controles_toque = toque
		loja.hud.mostrar_controles(true)
		await _esperar(0.1)
		var b: Button = loja.hud.botao_obra
		var r := b.get_global_rect()
		checar(b.is_visible_in_tree() and get_viewport().get_visible_rect().encloses(r), "botão Obra inteiro na tela (toque %d)" % toque)
		for frac in [Vector2(0.5, 0.5), Vector2(0.06, 0.1), Vector2(0.94, 0.9)]:
			var p: Vector2 = r.position + r.size * frac
			for apertado in [true, false]:
				var e: InputEvent
				if toque == 1:
					e = InputEventScreenTouch.new()
				else:
					e = InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
				e.position = p
				e.pressed = apertado
				get_viewport().push_input(e, true)
			await _esperar(0.05)
			checar(loja.modo_obra != null, "%s no botão Obra em %s abre" % ["toque" if toque == 1 else "clique", frac])
			if loja.modo_obra != null:
				loja.modo_obra.fechar()
			await _esperar(0.05)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_O
	tecla.keycode = KEY_O
	tecla.pressed = true
	get_viewport().push_input(tecla)
	checar(loja.modo_obra != null, "tecla O abre a obra (mouse preso na câmera)")
	get_viewport().push_input(tecla)
	checar(loja.modo_obra == null, "tecla O fecha")
	loja.abrir_obra()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc)
	checar(loja.modo_obra == null and not loja.tem_tela_aberta(), "Esc sai da obra sem abrir a pausa")
	# dedo no joystick ao abrir: não volta andando sozinho
	Jogo.controles_toque = 1
	loja.hud.mostrar_controles(true)
	loja.jogador.mover_toque = Vector2(0, -1)
	loja.abrir_obra()
	loja.modo_obra.fechar()
	checar(loja.jogador.mover_toque == Vector2.ZERO, "joystick solto ao voltar da obra")
	# qualquer outro botão solto na tela (ex.: Pular tutorial) também funciona no toque, e só uma vez
	var vezes := [0]
	var solto := Tema.botao("Teste", func(): vezes[0] += 1, Vector2(120, 60))
	loja.ui.add_child(solto)
	solto.position = Vector2(300, 300)
	await _esperar(0.05)
	for apertado in [true, false]:
		var dedo := InputEventScreenTouch.new()
		dedo.position = solto.get_global_rect().get_center()
		dedo.pressed = apertado
		get_viewport().push_input(dedo, true)
	checar(vezes[0] == 1, "botão solto na tela recebe o toque uma vez (%d)" % vezes[0])
	Jogo.controles_toque = antes
	loja.queue_free()
	await _esperar(0.1)


## Câmera da partida (1ª pessoa, inclinada, de cima) com entrada de verdade: dedo no botão, teclas e controle.
func _teste_camera() -> void:
	print("Câmera: o botão, C/X e o controle trocam a vista sem parar o jogo")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	Jogo.fase = "fechada"
	var antes := Jogo.controles_toque
	Jogo.controles_toque = 1
	loja.hud.mostrar_controles(true)
	await _esperar(0.2)
	var j := loja.jogador
	var c := loja.camera_jogo
	var b: Button = loja.hud.get_node("BotaoCamera")
	var volta: Button = loja.hud.get_node("BotaoPrimeira")
	var tela := get_viewport().get_visible_rect()
	checar(c.modo == "primeira" and j.camera.current and b.is_visible_in_tree() and not volta.visible, "começa nos olhos, com o botão na tela")
	checar(tela.encloses(b.get_global_rect()) and minf(b.size.x, b.size.y) >= 72.0, "botão inteiro na tela e do tamanho do dedo (%s)" % b.size)
	var toque: ControlesToque = loja.hud.find_children("*", "ControlesToque", true, false)[0]
	var tapa := false
	for r in [toque._rect_pausa(), toque._rect_livro(), toque._rect_soltar(), toque._rect_mover(), loja.hud.botao_obra.get_global_rect()]:
		tapa = tapa or b.get_global_rect().intersects(r)
	checar(not tapa and b.get_global_rect().get_center().distance_to(toque._centro_acao()) > 180.0, "não tapa pausa, livro, soltar, mover, Obra nem a ação")
	var escalas := {}
	for o in loja.pecas:
		escalas[o] = o.visual.scale if o.visual != null else Vector3.ONE
	await _tocar(b)
	checar(c.modo == "inclinada" and c.cam.current and volta.visible, "toque no botão: vista inclinada")
	var de := j.camera.global_position
	checar(c.cam.global_position.distance_to(de) < 4.0, "a passagem sai dos olhos do jogador, sem pulo")
	# andando no meio da passagem: nada para
	j.global_position = Vector3(0, 0.05, 3.0)
	var p0 := j.global_position
	j.mover_toque = Vector2(1, 0)
	await _esperar(0.25)
	checar(j.global_position.distance_to(p0) > 0.4 and not j.bloqueado, "anda durante a passagem")
	await _tocar(b)
	checar(c.modo == "cima", "outro toque: de cima")
	await _esperar(0.8)
	j.mover_toque = Vector2.ZERO
	checar(rad_to_deg(c.cam.global_rotation.x) < -80.0, "câmera olhando pra baixo (%.0f graus)" % rad_to_deg(c.cam.global_rotation.x))
	# parede continua parede: andar 3 s contra ela não atravessa
	var lote := loja.retangulo_lote()
	for lado in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
		j.global_position = Vector3(0, 0.05, 3.0) if lado.y == 0.0 else Vector3(-2.5, 0.05, 3.0)
		j.mover_toque = lado
		await _esperar(1.8)
		checar(lote.grow(0.1).has_point(Vector2(j.global_position.x, j.global_position.z)), "não atravessa a parede andando pra %s" % lado)
	j.mover_toque = Vector2.ZERO
	# ninguém perde o rumo: "pra cima" no joystick vai pra cima na tela
	j.global_position = Vector3(0, 0.05, 3.0)
	await _esperar(0.5)
	var t0 := c.cam.unproject_position(j.global_position)
	var mundo := j.global_position
	j.mover_toque = Vector2(0, -1)
	await _esperar(0.2)
	checar(c.cam.unproject_position(j.global_position).y < c.cam.unproject_position(mundo).y, "joystick pra cima anda pra cima na tela")
	checar(t0.distance_to(tela.size / 2.0) < tela.size.y * 0.25, "jogador no meio da tela")
	j.mover_toque = Vector2.ZERO
	# ação de cima: pega um item da mesma forma
	await _tocar(volta)
	checar(c.modo == "primeira", "o segundo botão volta pros olhos")
	await _esperar(0.8)
	checar(j.camera.current and loja.pecas.all(func(o): return not CameraJogo._tapa(o) or (c._inteira(o) and o.visual.scale == escalas[o])), "olhos do jogador e paredes de pé outra vez")
	for passo in [[KEY_C, "inclinada"], [KEY_C, "cima"], [KEY_C, "inclinada"], [KEY_X, "primeira"]]:
		_tecla(passo[0])
		await _esperar(0.05)
		checar(c.modo == passo[1], "tecla %s: %s" % [OS.get_keycode_string(passo[0]), passo[1]])
	for passo in [[JOY_BUTTON_RIGHT_STICK, "inclinada"], [JOY_BUTTON_RIGHT_STICK, "cima"], [JOY_BUTTON_LEFT_STICK, "primeira"]]:
		for apertado in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = passo[0]
			e.pressed = apertado
			get_viewport().push_input(e)
		await _esperar(0.05)
		checar(c.modo == passo[1], "controle, botão %d: %s" % [passo[0], passo[1]])
	# a obra abre por cima e devolve a vista de antes
	c.trocar("cima")
	await _esperar(0.1)
	loja.abrir_obra()
	var m := loja.modo_obra
	checar(m != null and m.cam.current, "obra abre com a câmera dela")
	var inclinada := m.cam.global_rotation.x
	_tecla(KEY_C)
	await _esperar(0.6)
	checar(absf(m.cam.global_rotation.x - inclinada) > 0.2, "C na obra alterna inclinada e de cima")
	m.fechar()
	await _esperar(0.1)
	checar(c.modo == "cima" and c.cam.current and not j.bloqueado, "saiu da obra: volta pra vista em que estava")
	Jogo.controles_toque = antes
	loja.queue_free()
	await _esperar(0.1)


## Vistas de cima: parede e porta no tamanho de verdade (cortadas, nunca encolhidas), gente que cabe na porta, nada solto no ar.
func _teste_proporcao() -> void:
	print("Proporção em 3ª pessoa: paredes cortadas, portas inteiras, gente menor que o vão")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _nova_loja()
	Jogo.fase = "fechada"
	await _esperar(0.2)
	var j := loja.jogador
	var c := loja.camera_jogo
	var quadro := {"id": "quadro_menu", "pos": [-3.0, 0, loja.z_cozinha() + 0.14], "giro": 0.0}
	loja.layout["pecas"].append(quadro)
	var enfeite := loja.colocar_peca(quadro)
	var portas: Array = loja.pecas.filter(func(o): return o is PortaParede)
	var porta: PortaParede = portas[0]
	var paredes: Array = loja.pecas.filter(func(o): return o.id_peca == "parede")
	var malhas := func() -> Array:
		var r := []
		for o in loja.pecas:
			if CameraJogo._tapa(o) or CameraJogo._pendurado(o):
				for n in CorteMalha.malhas(o.visual):
					r.append(CorteMalha._malha(n))
		return r
	var inteiras: Array = malhas.call()
	j.global_position = porta.global_position + Vector3(0, 0.05, 1.0)
	c.giro = 0.0
	c.trocar("inclinada")
	c.giro = 0.0
	await _esperar(1.2)
	var topo_porta := _topo_visto(porta.visual)
	checar(topo_porta > 2.2 and topo_porta < 2.6, "porta em pé do tamanho de verdade, sem a parede de cima (%.2f m)" % topo_porta)
	checar(paredes.all(func(o): return absf(_topo_visto(o.visual) - CameraJogo.CORTE) < 0.02 and o.visual.scale.y == 1.0), "parede de dentro cortada a %.1f m, sem achatar" % CameraJogo.CORTE)
	var gente := _topo_visto(c._corpo)
	checar(gente > 0.0 and c._corpo.scale.x < 1.15 * 0.95, "o corpo do jogador fica menor nas vistas de cima")
	checar(not enfeite.visual.is_visible_in_tree(), "quadro de parede cortada não fica boiando")
	var verga: ObjetoLoja = loja.pecas.filter(func(o): return o.id_peca == "parede_frente_verga")[0]
	checar(not verga.visual.is_visible_in_tree(), "a viga da entrada não fica boiando no salão")
	checar(verga.find_children("*", "SombraContato", true, false).is_empty() and not verga.get_children().any(func(n): return n is SombraContato), "nem a sombra dela")
	j.global_position = porta.global_position + Vector3(0, 0.05, -0.9)
	await _esperar(0.8)
	checar(absf(_topo_visto(porta.visual) - CameraJogo.CORTE) < 0.05, "atrás da porta: ela baixa e o jogador aparece (%.2f m)" % _topo_visto(porta.visual))
	c.giro = PI
	await _esperar(1.0)
	checar(_topo_visto(porta.visual) > 2.2 and verga.visual.is_visible_in_tree(), "girou a vista: a porta sobe e a fachada do fundo fica em pé")
	j.global_position = Vector3(1.5, 0.05, loja.retangulo_lote().end.y + 1.5)
	await _esperar(1.0)
	var fachada: ObjetoLoja = loja.pecas.filter(func(o): return o.id_peca == "parede_frente_dir")[0]
	checar(absf(_topo_visto(fachada.visual) - CameraJogo.CORTE) < 0.02 and not verga.visual.is_visible_in_tree(), "na calçada, com a câmera do lado da loja: a fachada não tapa o jogador")
	c.trocar("cima")
	await _esperar(1.0)
	checar(portas.all(func(o): return absf(_topo_visto(o.visual) - CameraJogo.CORTE) < 0.05), "de cima, porta e parede cortadas na mesma altura")
	c.trocar("primeira")
	await _esperar(1.2)
	checar(malhas.call() == inteiras and enfeite.visual.is_visible_in_tree() and verga.visual.is_visible_in_tree(), "de volta aos olhos: as mesmas malhas, inteiras")
	c.trocar("inclinada")
	await _esperar(1.0)
	loja.abrir_obra()
	await _esperar(0.2)
	checar(loja.pecas.all(func(o): return o.visual == null or CorteMalha.malhas(o.visual).all(func(n): return not n.has_meta(CorteMalha.META))), "a obra abre com as malhas inteiras")
	loja.modo_obra.fechar()
	await _esperar(1.0)
	checar(paredes.all(func(o): return absf(_topo_visto(o.visual) - CameraJogo.CORTE) < 0.02), "saiu da obra: cortadas outra vez")
	j.global_position = loja.moto.global_position + Vector3(0.8, 0.1, 0)
	loja.moto.interagir(j)
	await _esperar(1.6)
	checar(c.na_estrada() and loja.teto.visible and malhas.call() == inteiras, "de moto na rua, a loja é um prédio inteiro, com teto")
	loja.queue_free()
	await _esperar(0.1)


## A porta da frente: enrola lâmina por lâmina (não encolhe), sobe pra abrir, desce pra encerrar o dia.
func _teste_porta_de_aco() -> void:
	print("Porta de aço da frente: sobe, desce e enrola de verdade")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.dia = 3
	var loja := _nova_loja()
	Jogo.fase = "fechada"
	await _esperar(0.2)
	loja._tela_aberta = null
	var p := loja.porta
	var j := loja.jogador
	var c := loja.camera_jogo
	var pano: MultiMesh = p._pano.multimesh
	# a corrente em toda a subida: não estica, não passa do forro nem do vão, e o rolo engorda
	var pior := 0.0
	var topo := 0.0
	var solto := 0.0
	for n in 101:
		var pts := Porta.corrente(n / 100.0)
		for i in Porta.LAMINAS:
			pior = maxf(pior, absf(pts[i].distance_to(pts[i + 1]) - Porta.PASSO))
			topo = maxf(topo, pts[i].y)
		solto = maxf(solto, absf(pts[0].y - (n / 100.0 * Porta.CURSO + Porta.BARRA)))
	checar(pior < 0.012 and solto < 0.006, "as lâminas não esticam nem soltam da barra (%.4f m, %.4f m)" % [pior, solto])
	checar(topo < 2.99, "o rolo cabe embaixo do forro (%.2f m)" % topo)
	checar(Porta._raio(2.6) > Porta._raio(0.2) * 1.8, "o rolo engorda enquanto ela sobe")
	checar(p.aberta == 0.0 and p.collision_layer == 3 and p._barra.position.y == 0.0, "fechada: no chão e barrando a passagem")
	# subir
	p.abrir()
	await _esperar(0.7)
	checar(p.aberta > 0.1 and p.aberta < 0.95 and p.mexendo(), "sobe aos poucos (%.2f)" % p.aberta)
	checar(p.visual.scale == Vector3.ONE and p._pano.scale == Vector3.ONE and pano.visible_instance_count == Porta.LAMINAS, "nada encolhe nem some no caminho")
	# mudar de ideia no meio
	p.fechar()
	var no_meio := p.aberta
	await _esperar(0.15)
	checar(p.aberta <= no_meio and p.collision_layer == 2, "desce de onde estava, e só barra quando chega embaixo")
	await _esperar(1.8)
	checar(p.aberta == 0.0 and p.collision_layer == 3 and not p.mexendo(), "chegou no chão")
	p.abrir()
	await _esperar(2.0)
	checar(p.aberta == 1.0 and p._barra.position.y > 2.4 and p.collision_layer == 2, "aberta: passagem livre de %.2f m" % p._barra.position.y)
	# ninguém fica embaixo
	j.global_position = p.global_position + Vector3(0.2, 0.05, 0.1)
	p.fechar()
	await _esperar(2.0)
	checar(p.to_local(j.global_position).z < -0.35, "quem estava no vão vai pra dentro (z %.2f)" % p.to_local(j.global_position).z)
	# as câmeras de cima cortam junto com a parede, parada ou andando
	c.trocar("inclinada")
	c.giro = 0.0
	await _esperar(0.6)
	var alto := Porta.corrente(p.aberta)[pano.visible_instance_count].y  # (sem tela o Godot não guarda a posição das lâminas)
	checar(alto < CameraJogo.CORTE + 0.06 and alto > CameraJogo.CORTE - 0.1 and _topo_visto(p.trilhos) < CameraJogo.CORTE + 0.02, "cortada com a parede da frente (%.2f m)" % alto)
	p.abrir()
	await _esperar(2.0)
	checar(pano.visible_instance_count == 0 and not p._barra.visible, "aberta e cortada: nada boiando no ar")
	c.giro = PI
	await _esperar(0.6)
	checar(pano.visible_instance_count == Porta.LAMINAS and p._barra.visible and _topo_visto(p.trilhos) > 2.9, "vista por dentro: o rolo aparece inteiro")
	c.trocar("primeira")
	await _esperar(1.0)
	checar(c._inteira(p) and p.teto == INF, "nos olhos ela é inteira")
	p.fechar(true)
	checar(p.aberta == 0.0 and not p.mexendo() and p.collision_layer == 3, "de um dia pro outro ela já amanhece fechada")
	# o dia: abre subindo, encerra descendo, e o balanço só vem depois da batida
	loja.abrir_loja()
	checar(p.mexendo() and Jogo.fase == "aberta", "abrir a loja sobe a porta")
	await _esperar(1.8)
	loja._proximo_cliente = 9999.0
	Jogo.mudar_fase("fechando")
	loja.hora_da_limpeza = true
	p.interagir(j)
	await _esperar(0.5)
	checar(p.mexendo() and Jogo.fase == "fechando" and not loja._tela_aberta is TelaBalanco, "encerrar o dia: ela desce antes do balanço")
	checar(p.acao(j) == "" and not loja.hora_da_limpeza, "tocar de novo no meio não encerra duas vezes")
	await _esperar(1.6)
	checar(p.aberta == 0.0 and Jogo.fase == "balanco" and loja._tela_aberta is TelaBalanco, "bateu no chão: balanço")
	loja.queue_free()
	await _esperar(0.1)


## O ponto mais alto que se vê de um desenho, a partir do chão da peça (só os vértices que algum triângulo usa).
func _topo_visto(raiz: Node3D) -> float:
	var topo := -INF
	for no in CorteMalha.malhas(raiz):
		if not no.is_visible_in_tree():
			continue
		var m := CorteMalha._malha(no)
		var xf := CorteMalha._ate(no, raiz)
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for i in idx:
				topo = maxf(topo, (xf * v[i]).y)
	return topo


func _tocar(b: Button) -> void:
	for apertado in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = b.get_global_rect().get_center()
		e.pressed = apertado
		get_viewport().push_input(e, true)
	await get_tree().process_frame


func _tecla(codigo: Key) -> void:
	for apertado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = apertado
		get_viewport().push_input(e)


## O interruptor do Dia 0 ligava as lâmpadas por cima do perfil: era isso que derrubava os quadros com a luz acesa.
func _teste_luz_e_perfil() -> void:
	print("Luz e perfil gráfico: acender respeita o perfil, trocar o perfil não perde lâmpada")
	Jogo.demo = false
	var perfil: String = Graficos.qualidade
	var loja := _nova_loja()
	var acesas := func() -> int: return loja._luzes_teto.filter(func(p): return p[0].visible).size()
	for nome in ["desempenho", "normal", "ultra"]:
		Graficos.definir(nome, false)
		var espera: int = loja._luzes_teto.size() if Graficos.tem_lampadas() else 0
		loja.acender_luzes(false)
		checar(acesas.call() == 0, "%s: apagou tudo" % nome)
		loja.acender_luzes(true)
		checar(acesas.call() == espera, "%s: %d lâmpadas de verdade" % [nome, espera])
		checar(loja._pocas.visible == (espera == 0), "%s: o claro no chão %s" % [nome, "faz as vezes da lâmpada" if espera == 0 else "não precisa"])
	loja.acender_luzes(false)
	Graficos.definir("desempenho", false)
	Graficos.definir("ultra", false)
	checar(acesas.call() == 0, "trocar o perfil no escuro não acende sozinho")
	loja.acender_luzes(true)
	checar(acesas.call() == loja._luzes_teto.size(), "e a lâmpada não fica apagada pra sempre")
	# as duas metades da parede externa não passam da caixa de colisão: o que encosta nela aparece
	for o in loja.pecas:
		if o.id_peca in Loja.CASCA:
			checar(absf(o.recuo_da_face()) < 0.004, "face de %s rente à colisão (%.3f)" % [o.id_peca, o.recuo_da_face()])
	Graficos.definir(perfil, false)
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
	checar(loja.motivo_obra() == "", "abre também com a loja aberta")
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


# --- Som: arquivos, canais, variações, trava e ambiente -----------------------------------------

func _teste_som() -> void:
	print("\n[som]")
	# todo som pedido no código existe
	var pedidos := {}
	var re := RegEx.create_from_string("(?:tocar(?:_em)?|SonsGerados\\.som|Som\\.criar_laco)\\(\"([a-z_0-9]+)\"")
	_sons_do_codigo("res://src", re, pedidos)
	for v in ["grave", "medio", "agudo", "feliz", "bravo", "surpreso"]:
		pedidos["resmungo_" + v] = true
	for id in ["salao_leve", "salao_cheio", "rua_dia", "rua_noite", "mordida_crocante", "comendo", "chapa_chiando"]:
		pedidos[id] = true
	if pedidos.erase("encaixe_"):  # "encaixe_" + nota
		for n in MiniJogo.NOTAS:
			pedidos["encaixe_" + n] = true
	var faltam := []
	for id in pedidos:
		if Som.variacoes(str(Visuais.APELIDOS_SOM.get(id, id))).is_empty():
			faltam.append(id)
	checar(pedidos.size() > 40 and faltam.is_empty(), "todo som do código tem arquivo (%d, faltam %s)" % [pedidos.size(), faltam])
	# pico: nenhum .wav passa de -3 dBFS (lido do arquivo, 16 bits)
	var altos := []
	var medidos := 0
	for arq in DirAccess.get_files_at("res://assets/audio/sfx"):
		if not arq.ends_with(".wav"):
			continue
		var id := arq.get_basename()
		if id in ["embrulhar", "virar_carne", "sino_porta"]:
			continue  # sem uso no jogo (listados em AUDIO.md)
		var dados := FileAccess.get_file_as_bytes("res://assets/audio/sfx/" + arq)
		var pico := 0
		for i in range(44, dados.size() - 1, 2):
			pico = maxi(pico, absi(dados.decode_s16(i)))
		medidos += 1
		if linear_to_db(pico / 32768.0) > -2.9:
			altos.append(arq)
	checar(medidos > 100 and altos.is_empty(), "nenhum som passa de -3 dBFS (%d medidos, altos: %s)" % [medidos, altos])
	# ação repetida tem 3 ou mais variações e nunca repete a última
	for id in ["passos", "faca_corte_unico", "ingrediente_prato", "comendo", "mordida_crocante"]:
		checar(Som.variacoes(id).size() >= 3, "%s tem 3 ou mais variações" % id)
	var antes := ""
	var repetiu := false
	var sairam := {}
	for i in 60:
		var c := Som.sortear("passos")
		repetiu = repetiu or c == antes
		sairam[c] = true
		antes = c
	checar(not repetiu and sairam.size() == Som.variacoes("passos").size(), "sorteio usa todas as variações sem repetir a última")
	for i in 40:
		var t := Som.tom("passos")
		if t < 0.95 or t > 1.05:
			checar(false, "tom dentro de 5%%: %f" % t)
	checar(Som.tom("medalha") == 1.0, "som musical não muda de tom")
	# trava: o mesmo som duas vezes no mesmo instante toca uma vez só; e o tom volta ao normal
	await _esperar(0.2)
	for p in Visuais._sons:
		p.stop()
		p.pitch_scale = 2.0
	Visuais.tocar("medalha")
	Visuais.tocar("medalha")
	var tocando := Visuais._sons.filter(func(p): return p.playing)
	checar(tocando.size() == 1, "mesmo som no mesmo instante toca uma vez (%d)" % tocando.size())
	checar(tocando.size() == 1 and tocando[0].pitch_scale == 1.0 and str(tocando[0].bus) == "Interface", "tom restaurado e canal certo")
	# canais e volumes
	for canal in ["Efeitos", "Ambiente", "Interface", "Vozes"]:
		checar(AudioServer.get_bus_index(canal) > 0, "canal %s existe" % canal)
	checar(AudioServer.get_bus_effect_count(0) == 1 and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter, "limitador no canal geral")
	var arquivo := Som.arquivo
	Som.arquivo = "user://som_teste_%d.cfg" % OS.get_process_id()
	Som.definir_volume("Ambiente", 0.5)
	checar(is_equal_approx(Som.volume("Ambiente"), 0.5) and absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambiente")) + 6.02) < 0.1, "meio volume = -6 dB")
	Som.definir_volume("Ambiente", 0.0, false)
	checar(AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambiente")), "zero emudece o canal")
	Som.preparar()
	checar(is_equal_approx(Som.volume("Ambiente"), 0.5), "volume volta do arquivo salvo")
	DirAccess.remove_absolute(Som.arquivo)
	Som.arquivo = arquivo
	Som.preparar()
	# ambiente: laço de verdade, só com cliente, sem reiniciar a cada quadro
	for id in ["salao_leve", "salao_cheio", "rua_dia", "rua_noite"]:
		var st := Som.som(id) as AudioStreamOggVorbis
		checar(st != null and st.loop and st.get_length() >= 20.0, "%s em laço de 20 s ou mais" % id)
	var chiado := Som.som("carne_chapa") as AudioStreamWAV
	checar(chiado != null and chiado.loop_mode == AudioStreamWAV.LOOP_FORWARD and chiado.loop_end > 300000, "chiado da carne em laço sem emenda")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.1)
	loja.set_process(false)
	loja._ambiente_som(5.0)
	var leve: AudioStreamPlayer = loja._ambiente["salao_leve"]
	var cheio: AudioStreamPlayer = loja._ambiente["salao_cheio"]
	checar(not leve.playing and not cheio.playing, "sem cliente, o salão fica quieto")
	checar(loja._ambiente["rua_dia"].playing != loja._ambiente["rua_noite"].playing, "a rua toca de dia ou de noite, uma só")
	var gente := loja.clientes.duplicate()
	loja.clientes.append(null)
	for i in 5:
		loja._ambiente_som(1.0)
	checar(leve.playing and not cheio.playing and leve.volume_db > -15.0, "um cliente: conversa leve")
	await _esperar(0.4)
	var pos := leve.get_playback_position()
	for i in 20:
		loja._ambiente_som(0.016)
	checar(pos > 0.1 and leve.get_playback_position() >= pos, "chamar todo quadro não reinicia o laço (%.2f s)" % pos)
	while loja.clientes.size() < 4:
		loja.clientes.append(null)
	for i in 5:
		loja._ambiente_som(1.0)
	checar(cheio.playing and not leve.playing, "quatro clientes: salão cheio")
	loja.clientes.pop_back()
	loja._ambiente_som(1.0)
	checar(cheio.playing and not leve.playing, "saiu um: não fica trocando de som")
	loja.clientes.assign(gente)
	for i in 5:
		loja._ambiente_som(1.0)
	checar(not leve.playing and not cheio.playing, "o último saiu: o ambiente para")
	loja.queue_free()
	await _esperar(0.1)


func _sons_do_codigo(pasta: String, re: RegEx, achados: Dictionary) -> void:
	for d in DirAccess.get_directories_at(pasta):
		_sons_do_codigo(pasta + "/" + d, re, achados)
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(".gd"):
			for m in re.search_all(FileAccess.get_file_as_string(pasta + "/" + f)):
				achados[m.get_string(1)] = true


# --- Next Level ------------------------------------------------------------------------------

## Loja nova sem sobra de outro teste (duas lojas no mesmo lugar confundem raio e câmera).
func _loja_limpa() -> Loja:
	for l in get_children():
		if l is Loja:
			remove_child(l)
			l.queue_free()
	return _nova_loja()


## Um cliente parado no balcão, pedindo.
func _cliente_pedindo(loja: Loja) -> Cliente:
	loja.abrir_loja()
	loja._novo_cliente()
	loja._proximo_cliente = 999.0
	var c: Cliente = loja.clientes[-1]
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	return c


func _teste_balcao_de_cima() -> void:
	print("Atender por cima do balcão: 3 câmeras, sem dar a volta, sem pegar o que não deve")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _loja_limpa()
	await _esperar(0.1)
	var c := _cliente_pedindo(loja)
	var j := loja.jogador
	var dentro := loja.ponto_pedido - loja.frente_balcao * (loja.ponto_pedido.z + 0.85)
	for v in ["primeira", "inclinada", "cima"]:
		loja.camera_jogo.trocar(v)
		j.global_position = dentro + Vector3(0.35, 0.05, 0)
		j.rotation.y = PI
		if v != "primeira":
			j.camera.rotation.x = CameraJogo.PITCH_MIRA
		await _esperar(0.7 if v != "primeira" else 0.15)
		checar(j.alvo == c and j.acao_atual == Dados.t("acao_anotar"), "%s: do lado de dentro, a ação é anotar (%s)" % [v, j.acao_atual])
	var marca: Atendimento = loja.get_node("MarcaAtendimento")
	# criança é mais baixa: a marca desce junto com ela
	checar(marca._marca.visible and marca._marca.global_position.y > c.global_position.y + 2.0 - c._abaixo, "o cliente escolhido fica marcado em cima da cabeça (%.2f, %.2f mais baixo)" % [marca._marca.global_position.y, c._abaixo])
	# de costas, longe do balcão ou com caixa na mão: não atende
	j.rotation.y = 0.0
	await _esperar(0.1)
	checar(j.alvo != c, "de costas pro cliente não anota")
	j.rotation.y = PI
	j.global_position = dentro + Vector3(0, 0.05, -1.2)
	await _esperar(0.1)
	checar(j.alvo != c, "longe do balcão não alcança")
	j.global_position = dentro + Vector3(2.4, 0.05, 0)
	await _esperar(0.1)
	checar(j.alvo != c, "de lado, longe do cliente, não alcança")
	j.global_position = dentro + Vector3(0.35, 0.05, 0)
	j.segurar({"tipo": "caixa", "ingrediente": "queijo"})
	await _esperar(0.1)
	checar(j.alvo != c, "com caixa na mão não é hora de atender")
	j.esvaziar_mao()
	await _esperar(0.1)
	j.interagir()
	checar(c.pedido.responsavel == "jogador" and loja.tickets.has(c.pedido), "anotou por cima do balcão")
	# entrega: em pé, de volta no balcão
	c.assento = {}
	c.estado = "esperando"
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	j.segurar({"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo("lanchonete")), "pontos_carne": ["ponto"], "numero": c.numero})
	await _esperar(0.1)
	checar(j.alvo == c and j.acao_atual == Dados.t("acao_entregar"), "e entrega por cima do balcão (%s)" % j.acao_atual)
	loja.camera_jogo.trocar("primeira")
	loja.queue_free()
	await _esperar(0.1)


func _teste_acessorios() -> void:
	print("Boné, chapéu, capacete e mochila seguem o osso em toda animação; corpo 5% menor")
	for id in ["funcionario_atendente", "funcionario_atendente_m", "funcionario_zelador", "funcionario_cozinheiro", "funcionario_entregador"]:
		var corpo := Visuais.modelo("personagem", id, "", Vector3.ONE)
		add_child(corpo)
		var sk: Skeleton3D = corpo.find_children("*", "Skeleton3D", true, false)[0]
		var soltos := 0
		var rel := {}
		for nome in Acessorios.OSSO:
			var no := corpo.find_child(nome, true, false) as Node3D
			if no != null and not no.get_parent() is BoneAttachment3D:
				soltos += 1
		checar(soltos == 0, "%s: nenhum acessório solto" % id)
		var peca: Node3D = null
		for nome in ["bone", "chapeu_base", "capacete"]:
			if peca == null:
				peca = corpo.find_child(nome, true, false) as Node3D
		var pior := 0.0
		for anim in ["parado", "andando", "sentado", "pegando", "feliz"]:
			Visuais.animar(corpo, anim, "parado")
			await _esperar(0.25)
			await get_tree().process_frame
			var osso := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))
			var r: Vector3 = osso.affine_inverse() * peca.global_position
			if rel.has("r"):
				pior = maxf(pior, r.distance_to(rel["r"]))
			rel["r"] = r
		checar(pior < 0.03, "%s: a peça da cabeça não descola (%.3f)" % [id, pior])
		corpo.queue_free()
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _loja_limpa()
	await _esperar(0.1)
	loja.camera_jogo.trocar("inclinada")
	checar(is_equal_approx(loja.camera_jogo._corpo.scale.x, Visuais.ESCALA_PERSONAGEM * 0.95 * Perspectiva.GENTE), "corpo do jogador na proporção das vistas de cima")
	loja.camera_jogo.trocar("primeira")
	loja.camera_jogo.trocar("cima")
	checar(is_equal_approx(loja.camera_jogo._corpo.scale.x, Visuais.ESCALA_PERSONAGEM * 0.95 * Perspectiva.GENTE), "trocar de câmera não encolhe de novo")
	checar(is_equal_approx(loja.jogador.camera.position.y, 1.35), "os olhos ficam na mesma altura")
	loja.queue_free()
	await _esperar(0.1)


func _peca(loja: Loja, id: String, n := 0) -> ObjetoLoja:
	for o in loja.pecas:
		if is_instance_valid(o) and o.id_peca == id:
			if n == 0:
				return o
			n -= 1
	return null


func _teste_obra_aberta() -> void:
	print("Obra com a loja aberta: o jogo não para, o que está em uso não sai do lugar, não fecha passagem")
	Jogo.demo = false
	Dados.config["comer_na_mesa"] = true
	Jogo.novo_jogo("mina")
	var loja := _loja_limpa()
	await _esperar(0.1)
	var c := _cliente_pedindo(loja)
	loja.anotar_pedido(c, "jogador")
	checar(not c.assento.is_empty(), "cliente com lugar reservado")
	checar(loja.abrir_obra(), "obra abre com a loja aberta")
	var m := loja.modo_obra
	var t0 := loja.tempo_dia
	await _esperar(0.3)
	checar(loja.tempo_dia > t0 and not get_tree().paused, "a loja continua funcionando")
	var mesa: ObjetoLoja = c.assento["mesa"]
	var cadeira: ObjetoLoja = c.assento["obj"]
	checar(RegrasObra.motivo_uso(loja, mesa) == "obra_uso_cliente" and RegrasObra.motivo_uso(loja, cadeira) == "obra_uso_cliente", "mesa e cadeira reservadas estão em uso")
	m._sel = null
	var tela := m.cam.unproject_position(mesa.global_position + Vector3(0, 0.7, 0))
	m._tocar(tela)
	checar(m._sel == null, "tocar na mesa em uso não escolhe")
	checar(loja.construcao.acao_levantar(mesa).begins_with("!"), "andando, também não levanta")
	# a outra mesa anda, com prévia, confirmar e cancelar
	var outra: ObjetoLoja = null
	for o in loja.pecas:
		if o.id_peca == "mesa" and o != mesa:
			outra = o
	var p0 := outra.global_position
	m._selecionar(outra, false)
	m._arrastar_peca(Vector3(-2.5, 0, 4.5))
	checar(m._sel_ok and absf(float(outra.get_meta("dados")["pos"][0]) - p0.x) < 0.02, "a prévia ainda não foi pro save")
	m.cancelar_selecao()
	checar(outra.global_position.is_equal_approx(p0) and m._sel == null, "Cancelar volta pro lugar")
	m._selecionar(outra, false)
	m._arrastar_peca(Vector3(-2.5, 0, 4.5))
	m.confirmar_selecao()
	checar(absf(outra.global_position.x + 2.5) < 0.01 and absf(float(outra.get_meta("dados")["pos"][0]) + 2.5) < 0.01, "Confirmar guarda no layout")
	# em cima de cliente e na passagem da porta, não
	c.global_position = Vector3(-1.0, 0, 3.0)
	c._rota.clear()
	m._selecionar(outra, false)
	m._arrastar_peca(Vector3(-1.0, 0, 3.0))
	checar(not m._sel_ok, "não põe móvel em cima do cliente")
	m.cancelar_selecao()
	c.global_position = Vector3(3.0, 0, 1.4)
	# parede de ponta a ponta fecharia a loja: sobra passagem
	Jogo.dinheiro = 9999.0
	m._construir(m._linha(Vector3(-4.5, 0, 2.0), Vector3(4.5, 0, 2.0)), false)
	checar(loja.nav.ligado(loja.porta_entrada, loja.ponto_pedido), "parede de ponta a ponta não fecha o caminho da porta ao balcão")
	# equipamento cozinhando
	loja.chapa.carnes.append({"lugar": 0})
	checar(RegrasObra.motivo_uso(loja, loja.chapa) == "obra_uso_cozinhando", "chapa com comida não sai do lugar")
	loja.chapa.carnes.clear()
	checar(RegrasObra.motivo_uso(loja, loja.chapa) == "", "desocupou: pode de novo")
	# o cliente foi embora: a mesa libera
	loja.liberar_assento(c)
	checar(RegrasObra.motivo_uso(loja, mesa) == "", "cliente saiu: a mesa volta a ser editável")
	# acabou o dia com a obra aberta
	loja._terminar_dia()
	checar(loja.modo_obra == null, "fim do dia fecha a obra sozinho")
	Dados.config["comer_na_mesa"] = false
	loja.queue_free()
	await _esperar(0.1)


func _teste_limpeza_muda() -> void:
	print("Canto da limpeza: escolhe pela vassoura, muda com prévia, não atravessa parede nem fecha passagem, salva")
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	var loja := _loja_limpa()
	await _esperar(0.2)
	Jogo.fase = "fechada"
	loja.abrir_obra()
	var m := loja.modo_obra
	await _esperar(0.2)
	var s: SuporteVassoura = loja.suporte_vassoura
	var g: GanchoFerramenta = s._ganchos["vassoura"]
	var alvo := g.global_position + Vector3(0, 0.1, 0)
	for f in g.get_children():
		if f is CollisionShape3D:
			alvo = (f as CollisionShape3D).global_position
	var achou := m._peca_no(m.cam.unproject_position(alvo))
	checar(achou == s, "tocar na vassoura escolhe o canto inteiro (%s)" % [achou.id_peca if achou != null else "nada"])
	m._selecionar(s, false)
	var p0 := s.global_position
	m._arrastar_peca(Vector3(4.45, 0, 2.0))
	# encostar puxa pra dentro: ou recusa, ou fica inteiro do lado de cá
	checar(not m._sel_ok or s.global_position.x < loja.retangulo_lote().end.x, "não atravessa a parede (%.2f)" % s.global_position.x)
	m._arrastar_peca(Vector3(0.0, 0, 6.6))
	checar(not m._sel_ok, "não fica na frente da porta")
	m._arrastar_peca(Vector3(-3.5, 0, 6.5))
	checar(m._sel_ok, "cabe no canto do salão (%s)" % m._info.text)
	m.confirmar_selecao()
	checar(s.global_position.distance_to(p0) > 2.0, "mudou de lugar")
	m.fechar()
	await _esperar(1.2)
	var r := loja.retangulo_lote()
	var dentro := true
	for gg in s._ganchos.values():
		if gg.get_parent() == s._frente:
			dentro = dentro and r.has_point(Vector2(gg.global_position.x, gg.global_position.z))
	checar(dentro, "ferramentas dentro da loja, sem furar a parede")
	var salvo: Array = (Jogo.layout["pecas"] as Array).filter(func(d): return d["id"] == "suporte_vassoura")
	checar(salvo.size() == 1 and absf(float(salvo[0]["pos"][0]) + 3.5) < 0.02, "lugar novo no save")
	loja.jogador.global_position = s.global_position + Vector3(0, 0.05, -1.0)
	s.interagir(loja.jogador)
	checar(loja.jogador.segura("vassoura"), "e a vassoura continua funcionando lá")
	loja.queue_free()
	await _esperar(0.1)


# --- Idiomas, acessibilidade e ajuda ------------------------------------------------------------------

func _teste_idiomas() -> void:
	print("Português, inglês e espanhol")
	var pt: Dictionary = Dados._ler("res://data/textos_ptbr.json")
	checar(Dados.idioma == "pt" and Dados.IDIOMA_PADRAO == "pt", "começa em português")
	var marcas := RegEx.create_from_string("\\{\\w+\\}")
	for id in ["en", "es"]:
		var outro: Dictionary = Dados._ler("res://data/textos_%s.json" % id)
		var ruins := pt.keys().filter(func(k):
			if not outro.has(k) or (str(outro[k]).strip_edges() == "") != (str(pt[k]).strip_edges() == ""):
				return true
			var a := marcas.search_all(str(pt[k])).map(func(m): return m.get_string())
			var b := marcas.search_all(str(outro[k])).map(func(m): return m.get_string())
			a.sort()
			b.sort()
			return a != b or str(pt[k]).begins_with("!") != str(outro[k]).begins_with("!"))
		checar(ruins.is_empty() and outro.size() == pt.size(), "%s: %d textos, todos com os mesmos marcadores %s" % [id, outro.size(), ruins.slice(0, 5)])
		var iguais := pt.keys().filter(func(k): return str(pt[k]).length() > 24 and pt[k] == outro[k])
		checar(iguais.size() < 12, "%s: quase nada igual ao português (%s)" % [id, iguais])
	var avisos := [0]
	var conta := func(): avisos[0] += 1
	Dados.idioma_mudou.connect(conta)
	var fala_pt := str(Dados.clientes["falas_pedido"][0])
	var cor_pt := str(Dados.acabamentos["familias"].values()[0].values()[0]["nome"])
	Dados.definir_idioma("en")
	checar(avisos[0] == 1 and Dados.t("pausa_titulo") == "Paused" and Dados.nome_ingrediente("queijo") == "Cheese", "inglês na hora")
	checar(str(Dados.clientes["falas_pedido"][0]) != fala_pt, "clientes falam inglês")
	checar(Dados.reais(1234.5) == "1,234.50", "dinheiro no jeito do inglês (%s)" % Dados.reais(1234.5))
	Dados.idioma = "pt"  # como se o jogo abrisse de novo
	Dados.carregar()
	checar(Dados.idioma == "en" and Dados.t("pausa_titulo") == "Paused", "a escolha fica guardada pra próxima vez")
	Dados.definir_idioma("es")
	checar(Dados.t("pausa_titulo") == "Pausa" and Dados.nome_ingrediente("queijo") == "Queso" and Dados.reais(1234.5) == "1.234,50", "espanhol")
	Dados.textos.erase("menu_novo")
	checar(Dados.t("menu_novo") == "menu_novo", "chave que não existe mostra o nome dela")
	Dados.definir_idioma("klingon")
	checar(Dados.idioma == "pt" and str(Dados.clientes["falas_pedido"][0]) == fala_pt
		and str(Dados.acabamentos["familias"].values()[0].values()[0]["nome"]) == cor_pt, "idioma estranho cai no português, com tudo de volta")
	Dados.idioma_mudou.disconnect(conta)


## Textos que só existem em português (nenhum texto do idioma `id` é igual): na tela, são sinal de tradução esquecida.
func _so_portugues(id: String) -> Dictionary:
	var pt: Dictionary = Dados._ler("res://data/textos_ptbr.json")
	var outro: Dictionary = Dados._ler("res://data/textos_%s.json" % id)
	var fora := {}
	for k in pt:
		fora[str(pt[k]).trim_prefix("!")] = k
	for k in outro:
		fora.erase(str(outro[k]).trim_prefix("!"))
	return fora


func _em_portugues(no: Node, pt: Dictionary, achados: Array) -> void:
	if (no is Label or no is Button or no is Label3D or no is RichTextLabel) and (not no is CanvasItem or no.is_visible_in_tree()):
		for parte in str(no.text).split("\n"):
			if pt.has(parte.strip_edges()):
				achados.append("%s (%s)" % [parte, pt[parte.strip_edges()]])
	for f in no.get_children():
		_em_portugues(f, pt, achados)


func _teste_idioma_na_tela() -> void:
	print("Trocar de idioma com a loja aberta: nada fica em português")
	var loja := _nova_loja()
	await _esperar(0.3)
	loja._proximo_cliente = 9999.0
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	var c := ModoTeste.pedir(loja, "x_salada")
	var fala_antes := c.pedido.fala
	c.interagir(loja.jogador)
	await _esperar(3.5)  # a vinheta de "loja aberta" passa: ela dura menos do que trocar de idioma
	for id in ["en", "es"]:
		var pt := _so_portugues(id)
		Dados.definir_idioma(id, false)
		await _esperar(0.6)
		var achados := []
		_em_portugues(loja, pt, achados)
		checar(achados.is_empty(), "%s: HUD e loja %s" % [id, achados.slice(0, 8)])
		checar(c.pedido.fala != fala_antes and c.pedido.fala != "", "%s: o cliente que já estava lá também (%s)" % [id, c.pedido.fala])
		var telas := {"pausa": loja.abrir_pausa, "receitas": loja.abrir_receitas, "ajuda": loja.abrir_ajuda, "bancada": loja.abrir_montagem.bind(loja.bancada),
			"mapa": func(): loja.delivery.abrir_mapa()}
		for aba in ["estoque", "melhorias", "moveis", "reforma", "equipe", "cardapio", "passaporte", "banco", "navegador"]:
			telas["computador: " + aba] = loja.abrir_computador.bind(aba)
		for t in telas:
			(telas[t] as Callable).call()
			await _esperar(0.12)
			achados = []
			if loja._tela_aberta != null:
				_em_portugues(loja._tela_aberta, pt, achados)
			checar(loja._tela_aberta != null and achados.is_empty(), "%s: %s %s" % [id, t, achados.slice(0, 8)])
			loja.fechar_tela()
			get_tree().paused = false
	Dados.definir_idioma("pt", false)
	loja.queue_free()
	await _esperar(0.1)


func _teste_acessibilidade() -> void:
	print("Opções de acessibilidade: cada uma muda alguma coisa e fica guardada")
	var loja := _nova_loja()
	await _esperar(0.3)
	var l := Tema.rotulo("letra", 20)
	loja.ui.add_child(l)
	Acesso.definir("texto", 2)
	checar(l.get_theme_font_size("font_size") == 26 and Tema.tamanho(20) == 26, "texto muito grande: 20 vira 26, até no que já estava na tela")
	var tinta := Tema.TEXTO
	Acesso.definir("contraste", true)
	checar(_contraste(Tema.TEXTO, Tema.FUNDO) > 12.0 and _contraste(Tema.TEXTO, Tema.FUNDO) > _contraste(tinta, Tema.PALETA["FUNDO"]), "alto contraste: letra e fundo bem mais longe (%.1f:1)" % _contraste(Tema.TEXTO, Tema.FUNDO))
	checar(l.get_theme_color("font_color").is_equal_approx(Tema.TEXTO), "e a letra que já estava na tela troca de cor")
	checar(_contraste(Color.WHITE, Tema.DESTAQUE) >= 4.5, "botão laranja com letra branca legível (%.1f:1)" % _contraste(Color.WHITE, Tema.DESTAQUE))
	var verde := Mira.COR_PERFEITO
	Acesso.definir("cores", true)
	checar(Mira.COR_PERFEITO != verde and Mira.COR_PERFEITO.b > Mira.COR_PERFEITO.g, "cores para daltônicos: o bom fica azul")
	checar(Dados.t("mini_fritar_dica").contains("azul") and not Dados.t("mini_fritar_dica").to_lower().contains("verde"), "e a instrução diz azul (%s)" % Dados.t("mini_fritar_dica"))
	checar(Dados.t("mini_verde") == "Cheiro-verde por cima" and Dados.t("receita_caldo_verde").contains("verde"), "comida continua com o nome dela")
	checar(Dados.t("aula_mover_arrastar").contains("azul") and Dados.t("aula_retangulo_confirmar_x").contains("laranja"), "obra: azul cabe, laranja não")
	checar(loja.construcao._mat_ok.albedo_color.b > 0.8 and loja.construcao._mat_ok.albedo_color.g < 0.8, "e a peça na mão fica mesmo dessa cor")
	var anel := MiniJogo.anel(0.1, 0.01, Color.WHITE, 2)
	loja.add_child(anel)
	MiniJogo.pintar(anel, Mira.COR_PERFEITO)
	checar(anel.get_node_or_null("Sinal") != null and anel.get_node("Sinal").visible, "no ponto, o anel ganha um ✔")
	MiniJogo.pintar(anel, Mira.COR_LONGE)
	checar(not anel.get_node("Sinal").visible, "fora do ponto, o ✔ some")
	Visuais.tocar("apito_pronto")
	checar(LegendaSom._aqui._linhas.is_empty(), "legendas desligadas: nada escrito")
	Acesso.definir("legendas", true)
	await _esperar(0.3)  # o mesmo som duas vezes seguidas é engolido
	Visuais.tocar("apito_pronto")
	Visuais.tocar("moto_chegando")
	checar(LegendaSom._aqui._linhas.has("apito") and LegendaSom._aqui._linhas.has("moto"), "legendas ligadas: apito e moto aparecem escritos %s" % [LegendaSom._aqui._linhas.keys()])
	var sem_texto := LegendaSom.SONS.values().filter(func(k): return not Dados.textos.has("legenda_" + str(k)))
	checar(sem_texto.is_empty(), "todo som com legenda tem texto %s" % [sem_texto])
	await _esperar(LegendaSom.DURA + 0.4)
	checar(LegendaSom._aqui._linhas.is_empty(), "e a legenda some sozinha")
	Jogo.controles_toque = 1
	var ct: ControlesToque = null
	for n in loja.find_children("*", "Control", true, false):
		if n is ControlesToque:
			ct = n
	var antes: Rect2 = ct._rect_soltar()
	Acesso.definir("botoes", 1)
	checar(is_equal_approx(ct._rect_soltar().size.x, antes.size.x * 1.2), "botões de toque 20% maiores")
	Jogo.controles_toque = 0
	Acesso.definir("calma", true)
	Acesso.definir("olhar", 9.0)
	checar(is_equal_approx(Acesso.olhar, Acesso.OLHAR.y), "velocidade da câmera não passa do limite")
	Acesso._valores = Acesso.PADRAO.duplicate()  # como se o jogo abrisse de novo
	Acesso.ler()
	checar(Acesso.escala_texto == 1.3 and Acesso.contraste and Acesso.cores and Acesso.calma and Acesso.legendas and Acesso.escala_botoes == 1.2, "tudo fica guardado")
	Dados.definir_idioma("es")
	Acesso.ler()
	checar(Acesso.contraste, "trocar o idioma não apaga as opções (mesmo arquivo)")
	Dados.definir_idioma("pt")
	Acesso.restaurar()
	checar(Acesso._valores == Acesso.PADRAO and Mira.COR_PERFEITO == verde and Tema.TEXTO == tinta and l.get_theme_font_size("font_size") == 20, "voltar ao padrão desfaz tudo")
	loja.queue_free()
	await _esperar(0.1)


## Contraste entre duas cores, na conta da WCAG (4,5:1 é o mínimo pra texto).
func _contraste(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear().get_luminance() + 0.05
	var lb := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(la, lb) / minf(la, lb)


func _teste_ajuda_e_opcoes() -> void:
	print("Como jogar (H) e a tela de idioma e acessibilidade")
	var loja := _nova_loja()
	await _esperar(0.3)
	loja._proximo_cliente = 9999.0
	for a in TelaAjuda.ASSUNTOS:
		var falta: Array = ["", "_oque", "_onde", "_como", "_certo"].filter(func(s): return not Dados.textos.has("ajuda_%s%s" % [a[0], s]))
		checar(falta.is_empty() and Visuais.icone(a[1]) != null, "ajuda: %s completo %s" % [a[0], falta])
	var h := InputEventAction.new()
	h.action = "ajuda"
	h.pressed = true
	Input.parse_input_event(h)
	await _esperar(0.3)
	checar(loja._tela_aberta is TelaAjuda and get_tree().paused, "a tecla de ajuda abre Como jogar e para o jogo")
	var tela := loja._tela_aberta as TelaAjuda
	tela._mostrar("limpeza")
	var mostre := tela.find_child("MeMostre", true, false) as Button
	checar(mostre != null, "limpeza tem o botão Me mostre")
	mostre.pressed.emit()
	await _esperar(0.6)
	checar(not loja.tem_tela_aberta() and not get_tree().paused and loja.dicas.atual == "guia" and loja.dicas._seta.visible, "Me mostre fecha a tela e acende a seta")
	var alvo: Node3D = Dicas.lugar_de(loja, "limpeza")
	loja.jogador.global_position = alvo.global_position + Vector3(0.6, 0, 0.6)
	await _esperar(1.6)
	checar(loja.dicas.atual == "" and not Jogo.dicas_vistas.has("guia"), "chegou lá: a seta apaga")
	Jogo.dicas_vistas = {"sujeira": true}
	loja.abrir_ajuda(true)
	await _esperar(0.1)
	(loja._tela_aberta.find_child("ReverDicas", true, false) as Button).pressed.emit()
	checar(Jogo.dicas_vistas.is_empty(), "rever dicas: todas voltam a aparecer")
	(loja._tela_aberta as TelaAjuda)._on_fechar()
	await _esperar(0.3)
	checar(loja._tela_aberta is TelaPausa and get_tree().paused, "voltar leva pra pausa")
	(loja._tela_aberta.find_child("Opcoes", true, false) as Button).pressed.emit()
	await _esperar(0.3)
	var op := loja._tela_aberta as TelaOpcoes
	checar(op != null, "a pausa abre Idioma e acessibilidade")
	(op.find_child("Idioma_en", true, false) as Button).pressed.emit()
	await _esperar(0.2)
	checar(Dados.idioma == "en" and op.titulo.text == Dados.t("opcoes_titulo") and (op.find_child("Idioma_en", true, false) as Button).text.begins_with("✓"), "o botão troca o idioma e a própria tela na hora")
	for k in ["contraste", "cores", "calma", "legendas"]:
		(op.find_child("Op_" + k, true, false) as Button).pressed.emit()
		await _esperar(0.1)
		checar(Acesso.valor(k) == true and (op.find_child("Op_" + k, true, false) as Button).text.begins_with("✓"), "%s liga pelo botão e mostra ✓" % k)
	(op.find_child("Op_texto_2", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	(op.find_child("Op_olhar", true, false) as HSlider).value = 1.5
	checar(Acesso.escala_texto == 1.3 and is_equal_approx(Acesso.olhar, 1.5), "tamanho do texto e velocidade da câmera")
	(op.find_child("Padrao", true, false) as Button).pressed.emit()
	await _esperar(0.1)
	checar(Acesso._valores == Acesso.PADRAO, "voltar ao padrão")
	op._on_fechar()
	await _esperar(0.3)
	checar(loja._tela_aberta is TelaPausa, "e volta pra pausa")
	loja.fechar_tela()
	Dados.definir_idioma("pt")
	loja.queue_free()
	await _esperar(0.1)
	# do menu do começo, sem loja
	var camada := CanvasLayer.new()
	add_child(camada)
	var solta := TelaOpcoes.new()
	var fechou := [false]
	solta.fechou.connect(func(): fechou[0] = true)
	camada.add_child(solta)
	await _esperar(0.3)
	(solta.find_child("Voltar", true, false) as Button).pressed.emit()
	await _esperar(0.5)
	checar(fechou[0] and not is_instance_valid(solta), "no menu do começo ela abre e fecha sozinha")
	camada.queue_free()


## Letra muito grande, nos três idiomas e em três formatos de tela: as janelas continuam dentro.
func _teste_telas_letra_grande() -> void:
	print("Letra muito grande cabe em celular, monitor e tablet, nos três idiomas")
	var antes := get_tree().root.size
	var loja := _nova_loja()
	await _esperar(0.3)
	Acesso.definir("texto", 2, false)
	for tam in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_tree().root.size = tam
		await _esperar(0.05)
		for id in Dados.IDIOMAS:
			Dados.definir_idioma(id, false)
			var telas := {"pausa": loja.abrir_pausa, "ajuda": loja.abrir_ajuda, "opções": func():
				var t := TelaOpcoes.new()
				t.loja = loja
				loja.abrir_tela(t)}
			var fora := []
			for t in telas:
				(telas[t] as Callable).call()
				await _esperar(0.45)
				var r: Rect2 = (loja._tela_aberta as TelaBase).painel.get_global_rect()
				var v := get_viewport().get_visible_rect().size
				if r.position.x < -1.0 or r.position.y < -1.0 or r.end.x > v.x + 1.0 or r.end.y > v.y + 1.0:
					fora.append("%s %s" % [t, r])
				loja.fechar_tela()
				get_tree().paused = false
			checar(fora.is_empty(), "%s em %d×%d %s" % [id, tam.x, tam.y, fora])
	Acesso.definir("texto", 0, false)
	Dados.definir_idioma("pt", false)
	get_tree().root.size = antes
	loja.queue_free()
	await _esperar(0.1)
