extends Node
## Filial ao vivo: o dia em pedaços bate com o dia inteiro, chegar e sair no meio do dia não cria nem some com dinheiro,
## freguês ou mercadoria, e a loja viva abre com gente dentro.
## godot --headless --path . res://tests/teste_filial_viva.tscn -- [contas,rede,save,restaurante,equipe,esportes,vazia,telas]

var ok := 0
var falhas := 0
var rng := RandomNumberGenerator.new()
var lanchonete := ""
var esportes := ""


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _ready() -> void:
	Conversas.calado = true  # aqui o pedido é o que o teste manda; quem puxa assunto está em teste_conversas
	var args := OS.get_cmdline_user_args()
	var quais: PackedStringArray = args[0].split(",") if not args.is_empty() else PackedStringArray(["contas", "rede", "save", "restaurante", "equipe", "esportes", "vazia", "telas"])
	Jogo.caminho_save = "user://teste_filial_viva_%s.json" % quais[0]
	rng.seed = 21
	for q in quais:
		print(q)
		await call("_" + q)
	print("%d/%d checagens da filial ao vivo passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _novo() -> void:
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo(true)
	Jogo.tutorial_feito = true
	Jogo.evento_dia = {}
	for id: String in Imperio.unidades():
		if id == Imperio.MATRIZ:
			continue
		if Imperio.negocio(id).eh_varejo():
			esportes = id
		else:
			lanchonete = id


func _perto(a: float, b: float, folga := 0.02) -> bool:
	return absf(a - b) <= folga


func _pecas_no_estoque() -> int:
	var n := 0
	for p: String in Mercadoria.produtos():
		n += Mercadoria.total(p)
	return n


## Quanto o caixa tem que ter mudado, pelo relatório.
func _do_caixa(r: Dictionary) -> float:
	return Imperio.saldo_do_dia(r)


# --- As contas ------------------------------------------------------------------------------------

func _contas() -> void:
	var soma := {"inteiro": [0.0, 0.0], "pedacos": [0.0, 0.0]}
	for rodada in 24:
		_novo()
		for id: String in [lanchonete, esportes]:
			var k := int(id == esportes)
			for jeito: String in ["inteiro", "pedacos"]:
				_novo()
				rng.seed = 900 + rodada
				var u := Imperio.unidade(id)
				var caixa := Jogo.dinheiro
				var pecas := [0, 0]
				if k == 1:
					Imperio._dentro(u["estado"], func(): pecas[0] = _pecas_no_estoque())
				if jeito == "pedacos":
					var t := 0.0
					while t < 0.95:
						t = minf(t + rng.randf_range(0.03, 0.4), 0.97)
						DiaUnidade.avancar(id, t, rng)
						checar(_perto(float(DiaUnidade.hoje(id)["ate"]), t), "parou em %.2f" % t)
				var demanda := -1
				if jeito == "pedacos":
					demanda = int(float(DiaUnidade.hoje(id)["plano"]["demanda"]))
				var r := Imperio.simular(id, rng)
				if jeito == "pedacos":
					checar(int(r["clientes"]) + int(r["perdidos"]) == demanda, "os pedaços somam o movimento do dia (%d + %d = %d)" % [r["clientes"], r["perdidos"], demanda])
				checar(_perto(Jogo.dinheiro - caixa, _do_caixa(r)), "%s %s: o caixa mudou o que o relatório diz" % [jeito, u["ramo"]])
				checar(not u.has("hoje") and (u["estado"]["registro"] as Dictionary).is_empty(), "o dia fechou limpo")
				if k == 1:
					Imperio._dentro(u["estado"], func(): pecas[1] = _pecas_no_estoque())
					checar(pecas[0] - pecas[1] == int(r["itens"]), "saiu do estoque o que foi vendido (%d, %d)" % [pecas[0] - pecas[1], r["itens"]])
				soma[jeito][k] += float(r["vendas"]) / 24.0
	for k in 2:
		var a: float = soma["inteiro"][k]
		var b: float = soma["pedacos"][k]
		print("    %s: R$ %.0f por dia inteiro, R$ %.0f em pedaços" % [["restaurante", "esportes"][k], a, b])
		checar(absf(a - b) < a * 0.15, "em pedaços rende o mesmo que inteiro")


# --- Trocar com o dia andando, sem a loja na tela -------------------------------------------------

func _rede() -> void:
	_novo()
	# de manhã nada anda
	checar(Imperio.trocar(lanchonete) and Jogo.fase == "fechada" and Jogo.fracao_dia == 0.0 and Jogo.retomar.is_empty(), "de manhã a troca é como sempre foi")
	checar(int(Jogo.registro["atendidos"]) == 0, "e ninguém trabalhou ainda")
	Imperio.trocar(Imperio.MATRIZ)
	# o jogador trabalha na matriz até 40% do dia
	var matriz := Jogo.dinheiro
	Jogo.mudar_fase("aberta")
	Jogo.fracao_dia = 0.4
	Jogo.receber(100.0, "vendas")
	for k in 5:
		Jogo.registrar_atendimento(4.0)
	var xp := int((Imperio.campo(lanchonete, "progresso") as Dictionary).get("contas", {}).get("atendidos", 0))  # cada loja tem o seu
	var la := Jogo.dinheiro
	checar(Imperio.trocar(lanchonete, {"pendentes": 2, "sujeira": 3}, 0.03), "viaja com a loja aberta")
	checar(_perto(Jogo.fracao_dia, 0.43, 0.0001) and _perto(float(Jogo.retomar["fracao"]), 0.43, 0.0001), "o caminho gasta tempo")
	var chegou := int(Jogo.registro["atendidos"])
	checar(chegou > 0 and _perto(Jogo.dinheiro - la, float(Jogo.registro["vendas"]) + float(Jogo.registro["gorjetas"]) - float(Jogo.registro["compras"]) - float(DiaUnidade.hoje(lanchonete)["r"].get("recrutou", 0.0))),
		"a filial já tinha vendido, e o dinheiro está no caixa (%d clientes)" % chegou)
	checar((Jogo.registro["notas"] as Array).size() == chegou, "cada atendimento tem nota")
	checar(int(Jogo.retomar["fila"]) > 0 and bool(Jogo.retomar["aberta"]), "tem gente esperando lá")
	checar(int(DiaUnidade.hoje(lanchonete)["r"]["clientes"]) == 0, "o que foi pro registro não fica contado duas vezes")
	checar(Progressao.conta("atendidos") == xp, "a experiência do que a equipe fez vem no fim do dia")
	checar(_perto(float(DiaUnidade.hoje(Imperio.MATRIZ)["ate"]), 0.4, 0.0001) and int(DiaUnidade.hoje(Imperio.MATRIZ)["pendentes"]) == 2, "a matriz segue de onde parou, com quem ficou")
	# o jogador atende mais 3 aqui e volta
	Jogo.mudar_fase("aberta")
	Jogo.fracao_dia = 0.6
	for k in 3:
		Jogo.registrar_atendimento(5.0)
	Jogo.receber(60.0, "vendas")
	var vendas_la := float(Jogo.registro["vendas"])
	var na_volta := Jogo.dinheiro
	checar(Imperio.trocar(Imperio.MATRIZ, {}, 0.03), "volta")
	checar(int(Jogo.registro["atendidos"]) + int(Jogo.registro["perdidos"]) > 5, "a matriz andou sozinha nesse tempo")
	checar(_perto(Jogo.dinheiro - na_volta, float(Jogo.registro["vendas"]) - 100.0 + float(Jogo.registro["gorjetas"]) - float(Jogo.registro["compras"]) - float(DiaUnidade.hoje(Imperio.MATRIZ)["r"].get("recrutou", 0.0))), "e o caixa dela bate com o registro")
	checar(int(DiaUnidade.parcial(lanchonete)["clientes"]) == chegou + 3, "de longe dá pra ver como vai a filial")
	# o dia acaba na matriz
	Jogo.mudar_fase("aberta")
	Jogo.fracao_dia = 1.0
	var aqui := int(Jogo.registro["atendidos"])
	Jogo.fechar_dia(Jogo.calcular_balanco())
	var r_la: Dictionary = Imperio.unidade(lanchonete)["relatorios"][-1]
	var r_aqui: Dictionary = Imperio.unidade(Imperio.MATRIZ)["relatorios"][-1]
	checar(int(r_aqui["clientes"]) == aqui and bool(r_aqui["jogador"]), "o relatório da matriz tem o dia todo dela")
	checar(int(r_la["clientes"]) >= chegou + 3 and float(r_la["vendas"]) >= vendas_la, "o da filial soma o jogador e a equipe (%d)" % r_la["clientes"])
	var soma := 0.0
	for id in Imperio.unidades():
		soma += _do_caixa(Imperio.unidade(id)["relatorios"][-1])
	checar(_perto(Jogo.dinheiro - matriz, soma, 0.05), "o cofre mudou a soma das três lojas, sem pagar duas vezes o mesmo freguês (%.2f, %.2f)" % [Jogo.dinheiro - matriz, soma])
	checar(Jogo.fracao_dia == 0.0 and Jogo.fase == "fechada" and Jogo.retomar.is_empty() and Imperio.unidades().values().all(func(u): return not u.has("hoje")), "o dia novo começa do zero")
	# ficar indo e voltando não rende mais que ficar parado
	_novo()
	Jogo.mudar_fase("aberta")
	Jogo.fracao_dia = 0.1
	var viagens := 0
	while Jogo.fracao_dia < 0.99 and viagens < 60:
		Imperio.trocar(esportes if Imperio.atual() != esportes else lanchonete, {}, 0.028)
		Jogo.mudar_fase("aberta")
		viagens += 1
	checar(viagens < 40, "cada ida custa tempo (%d viagens num dia)" % viagens)
	for id in [lanchonete, esportes]:
		var veio := int(DiaUnidade.parcial(id)["clientes"]) + int(DiaUnidade.parcial(id)["perdidos"])
		var demanda := int(float(DiaUnidade.hoje(id)["plano"]["demanda"]))
		checar(veio <= demanda + 1, "ir e voltar não inventa freguês (%d de %d)" % [veio, demanda])
	# fechando não dá pra sair
	Jogo.mudar_fase("fechando")
	checar(Imperio.motivo_trocar(Imperio.MATRIZ) == Dados.t("troca_motivo_aberta"), "com a loja fechando, termina o dia primeiro")
	Jogo.mudar_fase("fechada")
	var f: Dictionary = Imperio.equipe(lanchonete)[0]
	checar(not Imperio.transferir_funcionario(f, lanchonete, esportes), "no meio do dia ninguém muda de loja")


# --- Salvar com o dia andando ---------------------------------------------------------------------

func _save() -> void:
	_novo()
	Jogo.mudar_fase("aberta")
	Jogo.fracao_dia = 0.35
	Jogo.receber(80.0, "vendas")
	Jogo.registrar_atendimento(4.0)
	Imperio.trocar(lanchonete, {}, 0.0)
	var caixa := Jogo.dinheiro
	var atendidos := int(Jogo.registro["atendidos"])
	Jogo.iniciar_dia()
	checar(Jogo.carregar(), "carrega")
	checar(_perto(Jogo.fracao_dia, 0.35, 0.0001) and bool(Jogo.retomar.get("aberta", false)), "volta na mesma hora, com a loja aberta")
	checar(Imperio.atual() == lanchonete and _perto(Jogo.dinheiro, caixa) and int(Jogo.registro["atendidos"]) == atendidos, "com o caixa e a conta do dia")
	checar(_perto(float(DiaUnidade.hoje(Imperio.MATRIZ)["ate"]), 0.35, 0.0001), "e a matriz não repete a manhã")
	Imperio.trocar(Imperio.MATRIZ, {}, 0.1)
	checar(int(Jogo.registro["atendidos"]) >= 1 and float(Jogo.registro["vendas"]) >= 80.0, "o que o jogador fez de manhã continua lá")
	Jogo.mudar_fase("aberta")
	Jogo.salvar()
	Jogo.carregar()
	Imperio.trocar(lanchonete, {}, 0.1)  # com o plano do dia vindo do arquivo
	Jogo.fechar_dia(Jogo.calcular_balanco())
	checar(Imperio.unidades().values().all(func(u): return int(u["relatorios"][-1]["clientes"]) > 0), "e o dia fecha nas três lojas")
	Jogo.salvar()
	Jogo.carregar()
	checar(Jogo.fracao_dia == 0.0 and Jogo.retomar.is_empty(), "salvo de manhã, começa de manhã")


# --- Com a loja na tela ---------------------------------------------------------------------------

func _quadros(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _abrir(id: String) -> Loja:
	if Imperio.atual() != id:
		Imperio.trocar(id)
	var loja := Negocio.nova_loja()
	add_child(loja)
	await _quadros(10)
	return loja


func _viajar(loja: Loja, id: String) -> Loja:
	var v := Viagem.ir(loja, id)
	checar(v != null, "dá pra ir com a loja aberta")
	var nova: Loja = await v.chegou
	await _quadros(12)
	return nova


func _dentro(loja: Loja, c: Node3D) -> bool:
	return loja.retangulo_lote().grow(3.0).has_point(Vector2(c.global_position.x, c.global_position.z))


func _restaurante() -> void:
	_novo()
	for c in ["cozinheiro", "garcom", "atendente"]:
		var f := Jogo.gerar_candidato(rng, c)
		Carreira.garantir(f)
		(Imperio.campo(lanchonete, "funcionarios") as Array).append(f)
	var loja: Loja = await _abrir(Imperio.MATRIZ)
	loja.abrir_loja()
	loja.tempo_dia = 0.45 * float(Dados.cfg("duracao_dia_segundos", 240))
	await _quadros(5)
	for k in 3:
		loja._novo_cliente()
	loja.anotar_pedido(loja.clientes[0], "jogador")
	loja.deixar_dinheiro(Vector3.ZERO, 30.0, 5.0)
	var pedido: Pedido = loja.clientes[0].pedido
	loja.deixar_lanche_pronto({"tipo": "lanche", "ingredientes": pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto", "bebida": pedido.bebida, "numero": loja.clientes[0].numero})
	var caixa := Jogo.dinheiro
	loja.jogador.segurar({"tipo": "caixa", "ingrediente": "pao"})
	checar(Viagem.ir(loja, lanchonete) == null, "com a mão cheia não vai")
	loja.jogador.esvaziar_mao()
	loja.chamar_fiscal()
	checar(Viagem.ir(loja, lanchonete) == null, "com o fiscal dentro também não")
	loja.fiscal.free()
	loja.fiscal = null
	var nova: Loja = await _viajar(loja, lanchonete)
	var e := Imperio.estado_de(Imperio.MATRIZ)
	var entrou := float(e["registro"]["vendas"]) + float(e["registro"]["gorjetas"])
	checar(entrou >= 35.0 + 5.0 and Jogo.dinheiro > caixa and int(e["registro"]["atendidos"]) == 1, "o dinheiro do balcão e o prato pronto entraram na conta da matriz (R$ %.2f)" % entrou)
	checar(int(DiaUnidade.hoje(Imperio.MATRIZ)["pendentes"]) == 2, "e os dois da fila ficaram com a equipe (%s)" % DiaUnidade.hoje(Imperio.MATRIZ)["pendentes"])
	checar(Jogo.fase == "aberta" and nova.fracao_do_dia() > 0.45 and nova.fracao_do_dia() < 0.52, "a filial está aberta e o relógio seguiu (%.2f)" % nova.fracao_do_dia())
	var esperando := nova.clientes.filter(func(c): return c.estado in ["balcao", "fila", "esperando"])
	var comendo := nova.clientes.filter(func(c): return c.estado == "comendo")
	checar(esperando.size() >= 2, "tem freguês esperando (%d)" % esperando.size())
	checar(comendo.size() >= 1, "e gente comendo (%d)" % comendo.size())
	checar(nova.clientes.all(func(c): return _dentro(nova, c)), "todos já dentro da loja")
	checar(nova.clientes.all(func(c): return c.assento.is_empty() or c.sentado), "quem tem mesa está sentado")
	checar(nova.funcionarios_nos.size() >= 4 and nova.funcionarios_nos.all(func(f): return f.visible), "a equipe está trabalhando")
	checar(Obra.liberado("varanda") and not esperando.is_empty(), "com a varanda da obra liberada")
	var sentados := esperando.filter(func(c): return c.sentado)
	var paciencia: Array = sentados.map(func(c): return c.paciencia)
	await _quadros(20)
	checar(not sentados.is_empty() and range(sentados.size()).all(func(k): return not is_instance_valid(sentados[k]) or sentados[k].estado != "esperando" or sentados[k].paciencia < paciencia[k]), "quem espera sentado também perde a paciência")
	var antes := int(Jogo.registro["atendidos"])
	checar(antes > 0, "o dia já tinha andado (%d atendidos)" % antes)
	var dinheiro := Jogo.dinheiro
	await _quadros(60 * 45)
	checar(int(Jogo.registro["atendidos"]) > antes, "a equipe serviu quem estava lá (%d a mais)" % (int(Jogo.registro["atendidos"]) - antes))
	for i in 60 * 40:  # o último servido ainda está comendo: paga quando termina
		if Jogo.dinheiro > dinheiro or not nova.dinheiros.is_empty():
			break
		await get_tree().physics_frame
	checar(Jogo.dinheiro > dinheiro or not nova.dinheiros.is_empty(), "e eles pagaram")
	checar(nova.clientes.filter(func(c): return comendo.has(c) and c.estado == "comendo").is_empty(), "quem comia terminou e saiu")
	# volta pra matriz: o que ela fez aparece
	var volta: Loja = await _viajar(nova, Imperio.MATRIZ)
	checar(Jogo.fase == ("aberta" if DiaUnidade.tem_gente(Imperio.MATRIZ, Jogo.fracao_dia) else "fechada"), "a matriz fica aberta se tem equipe")
	checar(float(Jogo.registro["vendas"]) >= 30.0, "e o registro da manhã está lá")
	# até o balanço
	if Jogo.fase == "fechada":
		volta.abrir_loja()
	volta.tempo_dia = float(Dados.cfg("duracao_dia_segundos", 240)) - 0.1
	for k in 60 * 70:
		await get_tree().physics_frame
		if volta.hora_da_limpeza:
			volta.encerrar_dia()
		if Jogo.fase == "balanco":
			break
	checar(Jogo.fase == "balanco", "o dia termina normalmente (%s)" % Jogo.fase)
	volta.queue_free()
	await _quadros(3)


## Sem o jogador por perto, a equipe toca a casa: um cobre o balcão do outro, e pedido sem ingrediente não segura a fila.
func _equipe() -> void:
	_novo()
	checar(Jogo.tem_peca("fogao") and Imperio._receitas_da_casa().has("cachorro_ketchup"), "matriz da demo: tem fogão, tem cachorro-quente")
	Imperio.trocar(lanchonete)
	checar(not Imperio._receitas_da_casa().has("cachorro_ketchup") and Imperio._receitas_da_casa().has("x_burger"), "a conta da filial sem fogão não vende cachorro-quente")
	var loja: Loja = await _abrir(lanchonete)
	var pratos := loja.receitas_da_loja()
	checar(not pratos.has("cachorro_ketchup") and pratos.has("x_burger") and pratos.has("pastel_queijo"), "nem o freguês pede")
	checar(not loja.tem_funcao("atendente") and loja.tem_funcao("garcom"), "a filial não tem atendente")
	loja.jogador.global_position = Vector3(0, 0.1, 14)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0  # só os fregueses do teste
	loja._novo_cliente()
	var c: Cliente = loja.clientes[0]
	c.pedido.receita = "x_burger"
	c.pedido.fritas = false  # a filial da demo pode estar sem batata
	for i in 60 * 40:
		await get_tree().physics_frame
		if c.pedido.responsavel != "":
			break
	checar(c.pedido.responsavel != "", "o garçom (ou o gerente) anotou o pedido")
	for i in 60 * 70:
		await get_tree().physics_frame
		if c.estado != "esperando":
			break
	checar(c.estado != "esperando", "e o freguês recebeu o prato")
	# falta queijo na loja toda: o cozinheiro devolve esse pedido e faz o que dá
	Jogo.estoque_estacao["queijo"] = 0
	Jogo.estoque_reserva["queijo"] = 0
	var dois: Array = []
	for r in ["x_burger", "burger"]:
		loja._novo_cliente()
		var novo: Cliente = loja.clientes[-1]
		novo.pedido.receita = r
		novo.pedido.fritas = false
		novo.pedido.sem.clear()  # "sem queijo" não sentiria a falta dele
		loja.anotar_pedido(novo, "atendente")
		dois.append(novo)
		if r == "x_burger":  # ele pega o único que tem; só depois chega o que dá pra fazer
			await _quadros(60 * 3)
	var cozinheiro: Funcionario = loja.funcionarios_nos.filter(func(f): return str(f.dados["funcao"]) == "cozinheiro")[0]
	await _quadros(60 * 3)
	checar(cozinheiro.cliente == dois[1] and cozinheiro.estado == "preparando", "o cozinheiro largou o pedido sem queijo e foi fazer o outro (%s, sem %s)" % [cozinheiro.estado, dois[0].pedido.sem])
	checar(dois[0].pedido.responsavel == "atendente" and loja.tickets.count(dois[0].pedido) == 1, "o sem queijo voltou pro quadro, uma vez só")
	Jogo.estoque_estacao["queijo"] = 9
	for i in 60 * 110:
		await get_tree().physics_frame
		if dois.all(func(x): return not is_instance_valid(x) or x.estado != "esperando"):
			break
	checar(dois.all(func(x): return not is_instance_valid(x) or x.estado != "esperando") and int(Jogo.registro["perdidos"]) == 0, "chegou queijo: os dois foram servidos")
	loja.free()


func _esportes() -> void:
	_novo()
	for c in ["vendedor", "caixa", "repositor"]:
		var f := Jogo.gerar_candidato(rng, c)
		Carreira.garantir(f)
		(Imperio.campo(esportes, "funcionarios") as Array).append(f)
	var loja: Loja = await _abrir(Imperio.MATRIZ)
	loja.abrir_loja()
	loja.tempo_dia = 0.5 * float(Dados.cfg("duracao_dia_segundos", 240))
	await _quadros(5)
	var nova: LojaVarejo = await _viajar(loja, esportes)
	checar(Jogo.fase == "aberta" and nova.clientes.size() >= 2, "a loja de esportes está aberta e com fregueses (%d)" % nova.clientes.size())
	checar(nova.clientes.all(func(c): return _dentro(nova, c)), "já na frente das prateleiras %s" % [nova.clientes.filter(func(c): return not _dentro(nova, c)).map(func(c): return [c.get_script().get_global_name(), c.estado, c.global_position])])
	checar(int(Mercadoria.hoje()["itens"]) > 0 and _perto(float(Mercadoria.hoje()["valor"]), float(Jogo.registro["vendas"]), 0.5), "o painel de vendas mostra o que saiu antes")
	var pecas := _pecas_no_estoque() + int(Mercadoria.hoje()["itens"])
	await _quadros(60 * 50)
	# alguém no meio da compra quando o jogador vai embora
	var com_sacola := nova.clientes.filter(func(c): return c.estado != "saindo").size()
	var itens := int(Mercadoria.hoje()["itens"])
	var vendas := float(Jogo.registro["vendas"])
	var volta: Loja = await _viajar(nova, Imperio.MATRIZ)
	checar(int(DiaUnidade.hoje(esportes)["pendentes"]) >= mini(com_sacola - 2, 1), "quem estava comprando fica com a equipe")
	var agora := [0, 0, 0]
	Imperio._dentro(Imperio.estado_de(esportes), func():
		agora[0] = _pecas_no_estoque() + int(Mercadoria.hoje()["itens"])
		agora[1] = (Mercadoria.estado()["na_mao"] as Dictionary).size()
		agora[2] = int(Mercadoria.hoje()["itens"]))
	checar(agora[0] == pecas, "nenhuma peça sumiu nem apareceu (%d, %d)" % [agora[0], pecas])
	checar(agora[1] == 0, "e nada ficou na mão de quem já não existe")
	checar(agora[2] >= itens and float(Imperio.estado_de(esportes)["registro"]["vendas"]) >= vendas, "as vendas continuam na conta")
	DiaUnidade.atualizar_rede()
	checar(int(DiaUnidade.hoje(esportes)["pendentes"]) == 0, "a equipe atendeu quem ficou")
	volta.queue_free()
	await _quadros(3)


## Filial sem equipe: a porta está abaixada e o jogador abre de onde o relógio está.
func _vazia() -> void:
	_novo()
	Imperio.estado_de(lanchonete)["funcionarios"] = []
	Imperio.unidade(lanchonete)["ordens"]["contratar"] = false
	var loja: Loja = await _abrir(Imperio.MATRIZ)
	loja.abrir_loja()
	loja.tempo_dia = 0.3 * float(Dados.cfg("duracao_dia_segundos", 240))
	await _quadros(5)
	var nova: Loja = await _viajar(loja, lanchonete)
	checar(Jogo.fase == "fechada" and nova.clientes.is_empty(), "sem ninguém da equipe, a filial está fechada")
	var hora := nova.fracao_do_dia()
	await _quadros(60)
	checar(hora > 0.3 and _perto(nova.fracao_do_dia(), hora, 0.0001), "e o relógio espera o jogador abrir (%.2f)" % hora)
	nova.porta.interagir(nova.jogador)
	await _quadros(60)
	checar(Jogo.fase == "aberta" and nova.fracao_do_dia() > hora, "levantou a porta: o dia segue dali")
	nova.queue_free()
	await _quadros(3)


## Minha Rede com o dia andando, nos três idiomas.
func _telas() -> void:
	_novo()
	var loja: Loja = await _abrir(Imperio.MATRIZ)
	loja.abrir_computador("rede")
	await _quadros(4)
	checar(loja.find_children("Hoje", "", true, false).is_empty(), "de manhã não tem parcial")
	loja.fechar_tela()
	loja.abrir_loja()
	loja.tempo_dia = 0.6 * float(Dados.cfg("duracao_dia_segundos", 240))
	await _quadros(5)
	var caixa := Jogo.dinheiro
	for idioma in ["ptbr", "en", "es"]:
		Dados.definir_idioma(idioma)
		for id in [Imperio.MATRIZ, lanchonete, esportes]:
			AppRede.escolhida = id
			loja.abrir_computador("rede")
			await _quadros(4)
			var hoje := loja.find_children("Hoje", "", true, false)
			checar(hoje.size() == 1, "%s: a parcial de %s aparece" % [idioma, id])
			var textos: Array = loja._tela_aberta.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
			checar(not textos.any(func(t): return "{" in t or t.begins_with("rede_") or t.begins_with("rel_")), "%s sem chave crua" % idioma)
			var visitar := loja.find_children("Visitar", "", true, false)
			checar(visitar.size() == (0 if id == Imperio.MATRIZ else 1), "e dá pra ir")
			loja.fechar_tela()
			await _quadros(2)
	Dados.definir_idioma("ptbr")
	checar(int(DiaUnidade.parcial(lanchonete)["clientes"]) > 0 and int(DiaUnidade.parcial(esportes)["clientes"]) > 0, "as duas já venderam")
	var veio := 0.0
	for id: String in [lanchonete, esportes]:
		var r: Dictionary = DiaUnidade.hoje(id)["r"]
		veio += float(r["vendas"]) + float(r["gorjetas"]) - float(r["compras"]) - float(r.get("recrutou", 0.0))
	checar(_perto(Jogo.dinheiro - caixa, veio), "no cofre só entrou o que as duas venderam (%.2f, %.2f)" % [Jogo.dinheiro - caixa, veio])
	loja.queue_free()
	await _quadros(3)
