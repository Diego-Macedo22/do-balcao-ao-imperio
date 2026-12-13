extends Node
## Testes do Claude. Rodar: godot --headless res://tests/testes.tscn
## Sai com código 0 se tudo passou, 1 se algo falhou.

var _falhas := 0
var _total := 0


func _ready() -> void:
	Jogo.caminho_save = "user://save_teste.json"
	_testes_pedido()
	_testes_economia()
	_testes_save()
	await _teste_atendimento_completo()
	await _teste_funcionario()
	await _teste_layout_e_caminhos()
	await _teste_clientes_nao_se_atravessam()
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
	checar(Jogo.dinheiro == inicial - 14.0 and Jogo.estoque_reserva["queijo"] == 1, "compra desconta e vai pra geladeira")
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
	# monta o lanche certo na chapa
	var ch := loja.chapa
	for ing in c.pedido.esperado(Dados.ramo("lanchonete")):
		if ing == "carne":
			ch.colocar_carne()
			ch.tempo_carne = 6.0
			ch.tirar_carne()
		else:
			ch.adicionar(ing)
	loja.jogador.segurar(ch.embrulhar())
	checar(loja.jogador.segura("lanche"), "embrulhou o lanche na mão")
	var antes := Jogo.dinheiro
	c.interagir(loja.jogador)
	checar(c.estado == "pagar" and float(c.avaliacao["nota"]) == 5.0, "entregou e o cliente adorou")
	await _esperar(12.0)
	checar(loja.cliente_no_caixa() == c, "cliente foi pro caixa")
	checar(loja.caixa.acao(loja.jogador).begins_with("Cobrar"), "caixa oferece cobrar")
	loja.caixa.interagir(loja.jogador)
	checar(Jogo.dinheiro > antes, "dinheiro entrou")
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
	# fim do dia
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos")) - 0.1
	await _esperar(90.0)
	checar(Jogo.fase == "balanco", "dia termina e mostra balanço depois que todos saem")
	var tela := loja._tela_aberta as TelaBalanco
	checar(tela != null, "tela de balanço aberta")
	if tela != null:
		var dia := Jogo.dia
		tela._on_proximo()
		checar(Jogo.dia == dia + 1 and Jogo.fase == "fechada", "próximo dia começa fechado")
	loja.queue_free()
	await _esperar(0.1)


func _teste_funcionario() -> void:
	print("Funcionário (simulado)")
	var loja := _nova_loja()
	Jogo.contratar({"nome": "Tati", "trait": "lento_caprichoso", "funcao": "cozinheiro", "salario": 30.0})
	checar(loja.funcionarios_nos.size() == 1, "contratar coloca o funcionário na loja")
	loja.abrir_loja()
	await _esperar(70.0)
	checar(int(Jogo.registro["atendidos"]) >= 1, "funcionário atende sozinho (%d)" % int(Jogo.registro["atendidos"]))
	checar(float(Jogo.registro["vendas"]) > 0.0, "e o caixa cobra sozinho")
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
		var caixa := loja.cliente_no_caixa()
		if caixa != null:
			loja.cobrar()
		await _esperar(0.5)
		t += 0.5
	Engine.time_scale = 1.0
	var frac := float(grudados) / maxf(1.0, amostras)
	checar(amostras > 50, "loja ficou cheia de clientes (%d pares medidos)" % amostras)
	checar(frac < 0.003, "clientes quase nunca ficam um dentro do outro (%.1f%%)" % (frac * 100.0))
	checar(loja.clientes.size() < 30, "ninguém ficou travado acumulando")
	loja.queue_free()
	await _esperar(0.1)
