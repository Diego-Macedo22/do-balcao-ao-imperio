extends Node
## Operação: várias peças do mesmo equipamento (cada cozinheiro na sua), limite de vagas que cresce com o layout, turnos,
## remanejar, posto fixo, o painel com a comparação e a filial que rende conforme o equipamento.
## godot --headless --fixed-fps 60 res://tests/teste_operacao.tscn [-- <_teste>...]   (`-- prints <pasta>`, com tela, tira fotos)

var _falhas := 0
var _total := 0
var _pasta := ""
var loja: Loja


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if not certo:
		_falhas += 1
	print("  ok  " if certo else "  FALHOU  ", nome)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "prints":
		_pasta = args[1]
		DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.caminho_save = "user://teste_operacao_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_limites, _tres_chapas, _pizza_da_equipe, _pizza_disputa, _pizza_imprevistos, _vazao, _vendeu_no_meio, _principal_vendida, _demitido_solta, _posto_fixo, _fritadeiras,
		_tres_guiches, _turnos_regras, _turnos_na_loja, _meia_vaga, _remanejar, _painel, _simulacao, _varejo, _save]
	if _pasta != "":
		testes = [_painel]
	elif args.size() > 0:
		testes = testes.filter(func(t): return args.has(t.get_method()))
	for t in testes:
		print(t.get_method())
		await t.call()
		if is_instance_valid(loja):
			loja.queue_free()
			loja = null
		await _quadros(5)
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


# --- Limites ---------------------------------------------------------------------------------------------

func _limites() -> void:
	Jogo.novo_jogo("mina")
	var n := Negocio.atual()
	for amp in 3:
		var l := Jogo.layout_ampliado(amp)
		checar(Jogo.FUNCOES.all(func(f): return n.limite_cargo(f, l) == Jogo.limite_cargo(f, amp)), "loja de fábrica %d: o limite da tabela" % amp)
	var l := Jogo.layout_ampliado(1)
	var antes := n.limite_cargo("cozinheiro", l)
	l["pecas"].append({"id": "chapa", "pos": [2, 0, -4]})
	checar(n.limite_cargo("cozinheiro", l) == antes + 1, "mais uma chapa abre vaga de cozinheiro (%d)" % n.limite_cargo("cozinheiro", l))
	l["pecas"].append({"id": "fogao", "pos": [3, 0, -4]})
	checar(n.limite_cargo("cozinheiro", l) == antes + 1, "o primeiro fogão divide o cozinheiro com a chapa")
	l["pecas"].append({"id": "estacao_wok", "pos": [4, 0, -4]})
	checar(n.limite_cargo("cozinheiro", l) == antes + 2, "a estação do chef abre outra")
	for i in 9:
		l["pecas"].append({"id": "chapa", "pos": [i, 0, 0]})
	checar(n.limite_cargo("cozinheiro", l) < antes + 11 and n.motivo_limite("cozinheiro", l) == Dados.t("vaga_espaco"), "a área segura o exagero e explica (%d)" % n.limite_cargo("cozinheiro", l))
	var grande := Jogo.layout_ampliado(2)
	for p in l["pecas"].slice(-9):
		grande["pecas"].append(p)
	checar(n.limite_cargo("cozinheiro", grande) > n.limite_cargo("cozinheiro", l), "no terreno maior cabe mais (%d)" % n.limite_cargo("cozinheiro", grande))
	var g0 := n.limite_cargo("garcom", Jogo.layout_ampliado(1))
	var mesas := Jogo.layout_ampliado(1)
	for i in 8:
		mesas["pecas"].append({"id": "cadeira_madeira", "pos": [i, 0, 3]})
	checar(n.limite_cargo("garcom", mesas) == g0 + 1, "oito lugares a mais: outro garçom")
	var alto := Jogo.layout_ampliado(1)
	alto["pecas"].append({"id": "cadeira_madeira", "pos": [0, 3.0, 3]})
	checar(n.limite_cargo("garcom", alto) == g0 + 1 and n.limite_cargo("zelador", alto) > n.limite_cargo("zelador", Jogo.layout_ampliado(1)), "o andar de cima em uso pede garçom e zelador")
	var caixas := Jogo.layout_ampliado(1)
	caixas["pecas"].append({"id": "caixa_registradora", "pos": [0, 1.05, 0]})
	checar(n.limite_cargo("atendente", caixas) == n.limite_cargo("atendente", Jogo.layout_ampliado(1)) + 1, "outro caixa, outro atendente")
	Jogo.layout = Jogo.layout_ampliado(0)
	var cap := Jogo.capacidade_estacao()
	Jogo.layout["pecas"].append({"id": "geladeira", "pos": [3, 0, -3]})
	checar(Jogo.capacidade_estacao() > cap, "outra geladeira guarda mais (%d → %d)" % [cap, Jogo.capacidade_estacao()])
	for ramo in Negocio.todos():
		for cargo in Negocio.de(ramo).cargos():
			checar(Dados.textos.has("vaga_abre_" + cargo) and Dados.textos.has("hist_cargo_" + cargo), "%s: %s tem texto do que abre vaga" % [ramo, cargo])


# --- Estações --------------------------------------------------------------------------------------------

func _tres_chapas() -> void:
	_cozinha(3, 3)
	await _quadros(3)
	checar(PostosTrabalho.de(loja, "chapa").size() == 3 and PostosTrabalho.de(loja, "chapa")[0] == loja.chapa, "três chapas na loja")
	for i in 6:
		_cliente(i + 1)
	var c := {"juntos": 0, "tres": false, "demais": false}
	await _ate(func():
		var usam: Array = loja.funcionarios_nos.map(func(f): return f.postos.get("chapa")).filter(func(p): return is_instance_valid(p))
		for i in usam.size():
			if usam.count(usam[i]) > 1:
				c["juntos"] += 1
		c["tres"] = c["tres"] or (usam.size() == 3 and usam[0] != usam[1] and usam[1] != usam[2] and usam[0] != usam[2])
		for b in PostosTrabalho.de(loja, "bancada"):
			c["demais"] = c["demais"] or PostosTrabalho.quem_usa(loja, b).size() > PostosTrabalho.pessoas(b)
		return loja.lanches_prontos.size() == 6, 240.0)
	checar(loja.lanches_prontos.size() == 6, "os 6 pedidos saem")
	checar(c["tres"], "os três no fogo ao mesmo tempo, cada um na sua chapa")
	checar(c["juntos"] == 0, "nunca dois na mesma chapa com outra livre")
	checar(not c["demais"], "ninguém passa do que a bancada comporta")
	checar(Jogo.funcionarios.all(func(f): return int(f.get("tarefas_hoje", 0)) >= 1), "os três cozinham")
	await _quadros(30)
	checar(loja.funcionarios_nos.all(func(f): return f.postos.is_empty()), "acabou: ninguém segura posto")


## Loja de pizza: uma bancada e um forno (cabem duas), `gente` na cozinha.
func _pizzaria(gente: int, bancadas := 1) -> void:
	_cozinha(gente, 1)
	for i in bancadas:
		loja.layout["pecas"].append({"id": "bancada_massa", "pos": [3.4 + 1.6 * i, 0, -2.6]})
		loja.colocar_peca(loja.layout["pecas"][-1])
	loja.layout["pecas"].append({"id": "forno_cupula", "pos": [6.0, 0, -5.4]})
	loja.colocar_peca(loja.layout["pecas"][-1])
	loja.layout_mudou()
	for ing in ["massa", "molho_tomate", "calabresa", "cebola"]:
		Jogo.estoque_estacao[ing] = 30


func _pede_pizza(n: int, receita := "pizza_calabresa", pedacos := 6) -> Cliente:
	var c := _cliente(n)
	c.pedido.receita = receita
	c.pedido.pedacos = pedacos
	return c


## O cozinheiro faz pizza do começo ao fim, na bancada e no forno de verdade.
func _pizza_da_equipe() -> void:
	_pizzaria(1)
	await _quadros(3)
	var f := loja.funcionarios_nos[0] as Funcionario
	Jogo.funcionarios[0]["atributos"]["precisao"] = 100.0
	var massa := int(Jogo.estoque_estacao["massa"])
	var c := _pede_pizza(1)
	checar(f.sabe_fazer(c.pedido), "com forno e bancada, ele aceita pizza")
	var viu := {"mao": false, "forno": false, "jogador": true}
	var t := await _ate(func():
		viu["mao"] = viu["mao"] or (f._pizza != null and not f._pizza.na_mao.is_empty())
		if not loja.forno_pizza.pizzas.is_empty():
			viu["forno"] = true
			viu["jogador"] = viu["jogador"] and loja.forno_pizza.mais_urgente().is_empty()
		return loja.lanches_prontos.size() == 1, 120.0)
	checar(loja.lanches_prontos.size() == 1, "a pizza sai na janela (%.0f s)" % t)
	if loja.lanches_prontos.size() == 1:
		var l: Dictionary = loja.lanches_prontos[0].lanche
		checar(l["prato"] == "pizza" and l["ponto"] == "pronto" and l["oregano"], "assada no ponto, com orégano")
		checar(CortePizza.contar(l["cortes"]) == 6, "cortada nos 6 pedaços que pediram")
		var nota: Dictionary = c.pedido.avaliar(l, Dados.ramo(Jogo.ramo))
		checar(float(nota["nota"]) >= 4.0, "o freguês gosta (%.1f)" % nota["nota"])
	checar(viu["mao"] and viu["forno"] and viu["jogador"], "leva na pá, assa no forno e o jogador não pega a dele")
	checar(int(Jogo.estoque_estacao["massa"]) == massa - 1, "gasta uma massa só")
	await _quadros(20)
	checar(f.postos.is_empty() and loja.bancada_pizza.cozinheiro == null and loja.bancada_pizza.pizza.is_empty(), "acabou: bancada e forno livres")


## Dois cozinheiros, uma bancada: um monta enquanto a do outro assa. E o que acontece quando dá errado.
func _pizza_disputa() -> void:
	_pizzaria(2)
	await _quadros(3)
	for i in 4:
		_pede_pizza(i + 1, "pizza_mussarela" if i % 2 == 0 else "pizza_calabresa", 0)
	var v := {"dois": false, "forno": 0}
	var t := await _ate(func():
		v["forno"] = maxi(v["forno"], loja.forno_pizza.pizzas.size())
		v["dois"] = v["dois"] or (is_instance_valid(loja.bancada_pizza.cozinheiro) and not loja.forno_pizza.pizzas.is_empty())
		return loja.lanches_prontos.size() == 4, 260.0)
	checar(loja.lanches_prontos.size() == 4, "4 pizzas com dois cozinheiros (%.0f s)" % t)
	checar(v["dois"] and v["forno"] <= 2, "um monta enquanto a outra assa (no forno: %d)" % v["forno"])


func _pizza_imprevistos() -> void:
	_pizzaria(1)
	await _quadros(3)
	var f := loja.funcionarios_nos[0] as Funcionario
	# o freguês desiste com a pizza na bancada
	var c := _pede_pizza(1)
	await _ate(func(): return loja.bancada_pizza.pizza.get("coberturas", []).size() >= 2, 40.0)
	c.estado = "saindo"
	loja.esperando.erase(c)
	await _quadros(150)
	checar(loja.bancada_pizza.pizza.is_empty() and loja.bancada_pizza.cozinheiro == null and f._pizza == null, "desistiram: a bancada fica limpa e livre")
	# desiste com ela no forno: a próxima igual aproveita
	c = _pede_pizza(2)
	await _ate(func(): return not loja.forno_pizza.pizzas.is_empty(), 60.0)
	var massa := int(Jogo.estoque_estacao["massa"])
	c.estado = "saindo"
	loja.esperando.erase(c)
	await _quadros(5)
	checar(loja.forno_pizza.pizzas.size() == 1 and loja.forno_pizza.pizzas[0].get("sobra", false), "no forno ela fica assando")
	_pede_pizza(3)
	await _ate(func(): return loja.lanches_prontos.size() == 1, 60.0)
	checar(loja.lanches_prontos.size() == 1 and int(Jogo.estoque_estacao["massa"]) == massa, "e serve pro próximo que pedir igual")
	# largada e ninguém quis: ele tira do forno e joga fora
	c = _pede_pizza(4)
	await _ate(func(): return not loja.forno_pizza.pizzas.is_empty(), 60.0)
	c.estado = "saindo"
	loja.esperando.erase(c)
	await _ate(func(): return loja.forno_pizza.pizzas.is_empty() and f._segurando == "", 60.0)
	checar(loja.forno_pizza.pizzas.is_empty(), "sem pedido, ele tira a sobra do forno")
	# queimou: joga fora e faz outra
	c = _pede_pizza(5)
	await _ate(func(): return not loja.forno_pizza.pizzas.is_empty(), 60.0)
	if not loja.forno_pizza.pizzas.is_empty():
		loja.forno_pizza.pizzas[0]["t"] = 40.0
	await _ate(func(): return loja.lanches_prontos.size() == 2, 100.0)
	checar(loja.lanches_prontos.size() == 2 and loja.lanches_prontos[1].lanche["ponto"] == "pronto", "queimou: joga fora e faz outra")
	# venderam o forno com a pizza dentro
	c = _pede_pizza(6)
	await _ate(func(): return not loja.forno_pizza.pizzas.is_empty(), 60.0)
	_tirar(loja.forno_pizza)
	await _quadros(60)
	checar(is_instance_valid(f) and f.estado in ["preparando", "sem_estoque"], "venderam o forno no meio: ele espera, sem travar")
	loja.layout["pecas"].append({"id": "forno_cupula", "pos": [6.0, 0, -5.4]})
	loja.colocar_peca(loja.layout["pecas"][-1])
	loja.layout_mudou()
	await _ate(func(): return loja.lanches_prontos.size() == 3, 100.0)
	checar(loja.lanches_prontos.size() == 3, "chegou outro forno: a pizza sai")
	# vaga e posto fixo
	var n := Negocio.atual()
	var antes := n.limite_cargo("cozinheiro", Jogo.layout_ampliado(1))
	var l := Jogo.layout_ampliado(1)
	l["pecas"].append({"id": "bancada_massa", "pos": [0, 0, 0]})
	checar(n.limite_cargo("cozinheiro", l) == antes, "bancada sem forno não abre vaga")
	l["pecas"].append({"id": "forno_cupula", "pos": [2, 0, 0]})
	checar(n.limite_cargo("cozinheiro", l) == antes + 1, "bancada com forno abre vaga de cozinheiro")
	Operacao.fixar_posto(f.dados, loja.bancada_pizza.get_meta("dados"))
	_cliente(7)
	var p := _pede_pizza(8)
	await _ate(func(): return f.cliente != null, 10.0)
	checar(f.cliente == p, "posto fixo na bancada de pizza: pega a pizza primeiro")


func _vazao() -> void:
	var tempos: Array[float] = []
	for chapas in [1, 3]:
		_cozinha(4, chapas, chapas)
		await _quadros(3)
		for i in 8:
			_cliente(i + 1)
		var passou := [false]
		var t := await _ate(func():
			passou[0] = passou[0] or PostosTrabalho.de(loja, "chapa").any(func(o): return PostosTrabalho.quem_usa(loja, o).size() > PostosTrabalho.pessoas(o))
			return loja.lanches_prontos.size() == 8, 400.0)
		checar(loja.lanches_prontos.size() == 8 and not passou[0], "%d chapa(s): 8 lanches em %.0f s, sem lotar a chapa de gente" % [chapas, t])
		tempos.append(t)
	checar(tempos[1] < tempos[0] * 0.85, "com três chapas os mesmos quatro fazem mais rápido (%.0f s contra %.0f s)" % [tempos[1], tempos[0]])


## A chapa some com carne em cima: quem usava repõe em outra e o pedido sai.
func _vendeu_no_meio() -> void:
	_cozinha(2, 2)
	await _quadros(3)
	_cliente(1)
	_cliente(2)
	await _ate(func(): return PostosTrabalho.de(loja, "chapa").all(func(o): return not o.carnes.is_empty()), 60.0)
	var outra: Chapa = PostosTrabalho.de(loja, "chapa")[1]
	checar(not outra.carnes.is_empty(), "as duas chapas com carne")
	_tirar(outra)
	await _quadros(3)
	checar(PostosTrabalho.de(loja, "chapa").size() == 1 and loja.funcionarios_nos.all(func(f): return not is_instance_valid(f.postos.get("chapa")) or f.postos["chapa"] == loja.chapa),
		"vendida: a reserva some na hora")
	await _ate(func(): return loja.lanches_prontos.size() == 2, 120.0)
	checar(loja.lanches_prontos.size() == 2, "os dois lanches saem na chapa que ficou")
	# levantada pra mudar de lugar: enquanto está na mão, ninguém conta com ela
	loja.chapa.collision_layer = 0
	checar(PostosTrabalho.de(loja, "chapa").is_empty(), "chapa na mão de quem arruma não é posto")
	loja.chapa.collision_layer = 1


func _principal_vendida() -> void:
	_cozinha(1, 2)
	await _quadros(3)
	var antiga := loja.chapa
	checar(not loja.essencial(antiga) and loja.essencial(loja.bancada), "com duas chapas dá pra vender a primeira; a única bancada, não")
	_tirar(antiga)
	await _quadros(2)
	checar(is_instance_valid(loja.chapa) and loja.chapa != antiga and loja.essencial(loja.chapa), "a outra chapa assume e vira essencial")
	_cliente(1)
	await _ate(func(): return loja.lanches_prontos.size() == 1, 90.0)
	checar(loja.lanches_prontos.size() == 1, "e a cozinha segue trabalhando")


func _demitido_solta() -> void:
	_cozinha(2, 1)
	await _quadros(3)
	_cliente(1)
	_cliente(2)
	await _ate(func(): return PostosTrabalho.quem_usa(loja, loja.chapa).size() == 2, 30.0)
	checar(PostosTrabalho.quem_usa(loja, loja.chapa).size() == 2, "dois dividem a única chapa")
	Jogo.demitir(Jogo.funcionarios[0])
	await _quadros(2)
	checar(PostosTrabalho.quem_usa(loja, loja.chapa).size() == 1, "demitido: o lugar dele fica livre")
	await _ate(func(): return loja.lanches_prontos.size() == 2, 180.0)
	checar(loja.lanches_prontos.size() == 2, "o colega pega o pedido que ficou")


func _posto_fixo() -> void:
	_cozinha(1, 3)
	await _quadros(3)
	var longe: ObjetoLoja = PostosTrabalho.de(loja, "chapa")[2]
	var d: Dictionary = Jogo.funcionarios[0]
	var entrada: Dictionary = longe.get_meta("dados")
	checar(Operacao.postos_do_cargo("cozinheiro", Jogo.layout).any(func(e): return is_same(e, entrada)), "a chapa aparece entre os postos do cargo")
	Operacao.fixar_posto(d, entrada)
	checar(loja.funcionarios_nos[0].meu_posto() == longe and Operacao.nome_do_posto(Operacao.posto_de(d, Jogo.layout), Jogo.layout).ends_with("3"), "posto fixo: %s" % Operacao.nome_do_posto(entrada, Jogo.layout))
	_cliente(1)
	await _ate(func(): return loja.funcionarios_nos[0].postos.has("chapa"), 20.0)
	checar(loja.funcionarios_nos[0].postos.get("chapa") == longe, "ele escolhe a do posto dele")
	_tirar(longe)
	await _quadros(2)
	checar(loja.funcionarios_nos[0].meu_posto() == null and Operacao.posto_de(d, Jogo.layout).is_empty(), "vendida a chapa, ele fica livre")
	await _ate(func(): return loja.lanches_prontos.size() == 1, 90.0)
	checar(loja.lanches_prontos.size() == 1, "e faz na outra")


func _fritadeiras() -> void:
	_cozinha(2, 2)
	loja.layout["pecas"].append({"id": "fritadeira", "pos": [2.2, 0, -5.4]})
	loja.colocar_peca(loja.layout["pecas"][-1])
	loja.layout_mudou()
	await _quadros(3)
	for i in 2:
		_cliente(i + 1).pedido.fritas = true
	var juntas := [false]
	await _ate(func():
		juntas[0] = juntas[0] or PostosTrabalho.de(loja, "fritadeira").all(func(fr): return fr.fritando_algo())
		return loja.lanches_prontos.size() == 2, 180.0)
	checar(loja.lanches_prontos.size() == 2 and loja.lanches_prontos.all(func(l): return str(l.lanche["fritas"]) != ""), "os dois saem com fritas")
	checar(juntas[0], "as duas fritadeiras trabalharam ao mesmo tempo")


func _tres_guiches() -> void:
	_montar(2)
	Jogo.layout["pecas"].append({"id": "caixa_registradora", "pos": [1.1, 1.05, 0]})
	loja.colocar_peca(Jogo.layout["pecas"][-1])
	loja.layout_mudou()
	checar(Negocio.atual().limite_cargo("atendente", Jogo.layout) == 3, "com dois caixas cabem três atendentes")
	for i in 3:
		Jogo.contratar(_pessoa("atendente"))
	await _quadros(3)
	checar(loja.guiches().size() == 3, "três guichês (%d)" % loja.guiches().size())
	for i in 6:
		var c := _cliente(i + 1, "fila")
		c.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * (2.0 + 0.6 * i))
		loja.fila_pedido.append(c)
	loja._atualizar_filas()
	var tres := [false]
	await _ate(func():
		tres[0] = tres[0] or loja.funcionarios_nos.filter(func(f): return f.estado == "anotando").size() == 3
		return loja.fila_pedido.is_empty(), 90.0)
	checar(loja.fila_pedido.is_empty() and tres[0], "os três anotam ao mesmo tempo")
	var p: Array = loja.funcionarios_nos.map(func(f): return f.posto())
	checar(p[0].distance_to(p[1]) > 0.5 and p[1].distance_to(p[2]) > 0.5 and p[0].distance_to(p[2]) > 0.5, "cada um no seu lugar")


# --- Turnos, vagas e cargo ----------------------------------------------------------------------------------

func _turnos_regras() -> void:
	Jogo.novo_jogo("mina")
	var d := _pessoa("cozinheiro")
	d["salario"] = 100.0
	checar(Operacao.no_turno(d, 0.0) and Operacao.no_turno(d, 1.0) and Carreira.salario_do_dia(d) == 100.0, "dia inteiro: sempre, com o salário todo")
	d["turno"] = "manha"
	checar(Operacao.no_turno(d, 0.0) and not Operacao.no_turno(d, 0.7), "manhã: abre a loja e vai embora")
	checar(Carreira.salario_do_dia(d) == 55.0 and Carreira.tarefas_confortaveis(d) < 25.0, "meio turno, salário proporcional (R$ %.0f)" % Carreira.salario_do_dia(d))
	d["turno"] = "tarde"
	checar(not Operacao.no_turno(d, 0.0) and Operacao.no_turno(d, 0.5) and Operacao.no_turno(d, 1.0), "tarde: chega no meio do dia e fecha a loja")
	Jogo.funcionarios.append(d)
	checar(float(Jogo.calcular_balanco()["salarios"]) == 55.0, "o balanço do dia cobra a parte dele")
	d["tarefas_hoje"] = 9
	Carreira.fim_do_dia([d], 2.0)
	d["tarefas_hoje"] = 5
	Carreira.fim_do_dia([d], 2.0)
	checar(is_equal_approx(Operacao.media(d), 7.0) and d["producao"] == [9, 5], "a média dos últimos dias")


func _turnos_na_loja() -> void:
	_montar(1)
	_estoque(40)
	var manha := _pessoa("cozinheiro")
	manha["turno"] = "manha"
	var tarde := _pessoa("cozinheiro")
	tarde["turno"] = "tarde"
	var garcom := _pessoa("garcom")
	garcom["turno"] = "manha"
	for d in [manha, tarde, garcom]:
		Jogo.contratar(d)
	checar(manha["turno"] == "manha" and tarde["turno"] == "tarde", "contratados cada um no seu turno")
	await _quadros(3)
	var nm: Funcionario = loja.funcionarios_nos[0]
	var nt: Funcionario = loja.funcionarios_nos[1]
	var ng: Funcionario = loja.funcionarios_nos[2]
	checar(nm.visible and not nt.visible and nt.em_curso, "de manhã só o da manhã está na loja")
	Jogo.fase = "aberta"
	loja._proximo_cliente = 9999.0
	_cliente(1)
	await _ate(func(): return nm.estado == "preparando" and not nm._carnes.is_empty(), 20.0)
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos", 240)) * 0.5
	await _ate(func(): return nt.visible, 3.0)
	checar(nt.visible and nt.global_position.distance_to(loja.porta_entrada) < 1.5 and nm.visible, "no meio do dia o da tarde entra pela porta, com o outro ainda lá")
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos", 240)) * 0.56
	await _ate(func(): return ng.em_curso, 20.0)
	checar(ng.em_curso and not ng.visible, "o garçom da manhã anda até a porta e vai embora")
	await _ate(func(): return loja.lanches_prontos.size() == 1 and nm.em_curso, 80.0)
	checar(loja.lanches_prontos.size() == 1, "o cozinheiro termina o pedido (ou passa pro colega) antes de ir")
	checar(nm.em_curso and not nm.visible and not loja.tem_funcao("garcom") and loja.tem_funcao("cozinheiro"), "de tarde, a cozinha é do outro")
	_cliente(2)
	await _ate(func(): return loja.lanches_prontos.size() == 2, 90.0)
	checar(loja.lanches_prontos.size() == 2 and int(tarde.get("tarefas_hoje", 0)) >= 1, "e ele cozinha")


func _meia_vaga() -> void:
	Jogo.novo_jogo("mina")
	Jogo.nivel = 10
	checar(Jogo.limite_cargo("atendente", 0) == 1, "uma vaga de atendente na loja pequena")
	var a := _pessoa("atendente")
	Jogo.contratar(a)
	checar(not Jogo.tem_vaga("atendente") and not Operacao.pode_mudar_turno(a, "dia"), "o dia inteiro ocupa a vaga")
	checar(Operacao.mudar_turno(a, "manha") and Jogo.turno_com_vaga("atendente") == "tarde", "só de manhã: abre a tarde")
	var b := _pessoa("atendente")
	Jogo.contratar(b)
	checar(b["turno"] == "tarde" and not Jogo.tem_vaga("atendente") and Operacao.ocupacao(Jogo.do_cargo("atendente")) == 1, "o novo entra de tarde e a vaga fecha")
	checar(not Operacao.mudar_turno(a, "dia") and not Operacao.mudar_turno(b, "manha"), "ninguém passa por cima do turno do outro")


func _remanejar() -> void:
	_montar(1)
	Jogo.contratar(_pessoa("atendente"))
	Jogo.contratar(_pessoa("atendente"))
	var d: Dictionary = Jogo.funcionarios[0]
	d["atributos"]["atendimento"] = 77.0
	d["atributos"]["velocidade"] = 66.0
	d["posto"] = "x"
	await _quadros(3)
	var previa := Operacao.nota_no_cargo(d, "garcom")
	checar(not d["atributos"].has("precisao"), "ver a nota em outro cargo não mexe na ficha")
	var id := str(d["id"])
	checar(Jogo.remanejar(d, "garcom"), "o atendente vira garçom")
	await _quadros(3)
	checar(str(d["id"]) == id and Jogo.do_cargo("garcom").size() == 1 and is_equal_approx(Carreira.nota(d), previa), "mesma pessoa, com a nota prometida (%.0f)" % previa)
	checar(d["atributos"]["atendimento"] == 77.0 and d["atributos"]["velocidade"] == 66.0 and d["atributos"].has("precisao") and not d.has("posto"), "o que já sabia vale; o que faltava começa pelo nível")
	var nos: Array = loja.funcionarios_nos.filter(func(f): return is_same(f.dados, d))
	checar(nos.size() == 1 and nos[0].funcao() == "garcom" and loja.funcionarios_nos.size() == 2, "um boneco só, na função nova")
	checar(not Jogo.remanejar(d, "gerente") or Jogo.do_cargo("gerente").size() == 1, "a vaga única continua única")
	Jogo.contratar(_pessoa("gerente"))
	checar(not Jogo.remanejar(Jogo.do_cargo("atendente")[0], "gerente"), "sem vaga não muda")
	checar(str(d["historico"][-1]["tipo"]).begins_with("cargo_"), "fica na história dele")


# --- Painel ---------------------------------------------------------------------------------------------------

func _painel() -> void:
	_montar(1)
	Jogo.demo = true
	Jogo.dinheiro = 9000.0
	var gente: Array = []
	for f in ["cozinheiro", "cozinheiro", "cozinheiro", "atendente", "garcom", "zelador"]:
		gente.append(_pessoa(f))
		Jogo.contratar(gente[-1])
	gente[0]["producao"] = [40, 44, 42]
	gente[1]["producao"] = [20, 24]
	gente[2]["producao"] = [30]
	gente[1]["atributos"]["preparo"] = 80.0
	gente[3]["producao"] = [50, 55]
	gente[4]["producao"] = [20]
	gente[4]["turno"] = "manha"
	var q := Operacao.quadro("cozinheiro")
	checar(q["estado"] == "falta_equipamento" and q["equipamento"] == 2, "três cozinheiros e uma chapa: falta equipamento")
	checar(Operacao.quadro("atendente")["estado"] == "falta_gente", "atendente no limite do cansaço: falta gente")
	checar(Operacao.quadro("garcom")["estado"] == "falta_turno" and Operacao.quadro("garcom")["dica"] == "oper_dica_sem_tarde", "salão sem ninguém de tarde")
	checar(Operacao.quadro("entregador")["estado"] == "ok", "entregador é opcional")
	gente[3]["producao"] = [3]
	Jogo.contratar(_pessoa("atendente"))
	Jogo.funcionarios[-1]["producao"] = [2]
	checar(Operacao.quadro("atendente")["estado"] == "sobra_gente", "dois atendentes sem serviço: sobra gente")
	gente[3]["producao"] = [50]
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "equipe"
	AppEquipe.aba = "operacao"
	PainelOperacao.escolhidos = []
	loja.abrir_tela(pc)
	await _quadros(6)
	for cargo in Negocio.atual().cargos():
		checar(pc.find_children("Oper_" + cargo, "PanelContainer", true, false).size() == 1, "o painel tem o cartão de %s" % cargo)
	await _foto("operacao")
	checar(_ache(pc, "Comparar")[0].disabled, "comparar pede pelo menos dois")
	for i in 3:
		_ache(pc, "Marcar")[i].pressed.emit()
		await _quadros(3)
	checar(PainelOperacao.escolhidos.size() == 3 and _ache(pc, "Marcar").filter(func(b): return not b.disabled).size() == 3, "três marcados, mais nenhum entra")
	_ache(pc, "Comparar")[0].pressed.emit()
	await _quadros(5)
	checar(pc.find_children("Comparado*", "PanelContainer", true, false).size() == 3, "os três lado a lado")
	var medias: Array = pc.find_children("Num_media", "Label", true, false).map(func(l): return l.text)
	checar(medias.size() == 3 and medias[0].contains("★") and not medias[1].contains("★"), "a melhor média com estrela %s" % [medias])
	await _foto("comparacao")
	_ache(pc, "VoltarOperacao")[0].pressed.emit()
	await _quadros(4)
	AppEquipe.abrir_ficha(pc, str(gente[3]["id"]))
	await _quadros(4)
	await _foto("ficha")
	_ache(pc, "Posto")[0].pressed.emit()
	await _quadros(4)
	checar(not Operacao.posto_de(gente[3], Jogo.layout).is_empty(), "a ficha fixa o posto")
	checar(_ache(pc, "Turno_manha").size() == 1 and not _ache(pc, "Turno_manha")[0].disabled, "e tem os turnos")
	_ache(pc, "Turno_manha")[0].pressed.emit()
	await _quadros(4)
	checar(gente[3]["turno"] == "manha", "mudou pra manhã")
	_ache(pc, "Remanejar")[0].pressed.emit()
	await _quadros(4)
	checar(_ache(pc, "Para_").size() == 5 and _ache(pc, "Para_cozinheiro")[0].disabled and not _ache(pc, "Para_zelador")[0].disabled, "a lista mostra onde tem vaga")
	await _foto("remanejar")
	_ache(pc, "Para_zelador")[0].pressed.emit()
	await _quadros(4)
	checar(gente[3]["funcao"] == "zelador" and Jogo.do_cargo("zelador").size() == 2, "e muda o cargo")
	loja.fechar_tela()
	AppEquipe.aba = "time"
	Jogo.demo = false


# --- Filial -----------------------------------------------------------------------------------------------------

func _simulacao() -> void:
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.nivel = 10
	var r: Array[float] = []
	# sem equipamento, a equipe a mais espera; com ele, rende
	for caso in [[4, 0], [4, 2], [2, 0], [2, 2]]:
		var layout := Jogo.layout_ampliado(0)
		for i in caso[1]:
			layout["pecas"].append({"id": "chapa", "pos": [i, 0, -3]})
		var c := _cap(layout, caso[0], "dia")
		r.append(c["faz"])
	checar(r[1] > r[0] * 1.3, "quatro cozinheiros: com três chapas a cozinha faz %.0f, com uma %.0f" % [r[1], r[0]])
	checar(r[3] > r[2] and r[3] < r[1], "chapa sobrando ajuda dois cozinheiros, mas a equipe é o limite (%.0f contra %.0f)" % [r[3], r[1]])
	var l0 := Jogo.layout_ampliado(0)
	var inteiro := _cap(l0, 2, "dia")
	var meio := _cap(l0, 2, "manha")
	checar(is_equal_approx(meio["faz"], inteiro["faz"] / 2.0) and meio["descoberto"] == "tarde", "só de manhã: metade do serviço, e a tarde descoberta")
	# a filial de verdade: mais chapa e mais gente vendem mais
	var vendas: Array[float] = []
	for mais in [false, true]:
		Jogo.novo_jogo("mina")
		Jogo.nivel = 13
		var id: String = Imperio.terrenos().keys()[0]
		Imperio.meus_terrenos()[id] = {"dia": 1, "preco": 1.0, "obra": {"porte": "casarao", "comecou": 1, "pronto": 1}}
		Imperio.inaugurar(id)
		var l: Dictionary = Imperio.campo(id, "layout")
		var eq: Array = Imperio.campo(id, "funcionarios")
		if mais:
			for i in 3:
				l["pecas"].append({"id": "chapa", "pos": [i, 0, -5]})
			for i in 32:
				l["pecas"].append({"id": "cadeira_madeira", "pos": [i % 8, 0, 1 + i / 8]})
		var lim := Negocio.atual().limite_cargo("cozinheiro", l)
		for i in lim:
			eq.append(_pessoa("cozinheiro"))
		for i in Negocio.atual().limite_cargo("garcom", l):
			eq.append(_pessoa("garcom"))
		for i in 2:
			eq.append(_pessoa("atendente"))
		eq.append(_pessoa("gerente"))
		Imperio.estado_de(id)["reputacao"] = 5.0
		Imperio.estado_de(id)["dinheiro"] = 9000.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		Dados.imperio["simulacao"]["demanda"] = 400
		Imperio.unidade(id)["ordens"] = {"contratar": false, "demitir": false, "limite": 5000.0, "remeter": false}
		var soma := 0.0
		for dia in 4:
			soma += float(Imperio.simular(id, rng)["clientes"])
		vendas.append(soma)
		checar(int(lim) == (7 if mais else 4), "cabem %d cozinheiros no casarão" % lim)
	Dados.imperio["simulacao"]["demanda"] = 21
	checar(vendas[1] > vendas[0] * 1.2, "com mais chapa, cadeira e gente a filial atende %.0f, sem elas %.0f" % [vendas[1], vendas[0]])
	# a transferência respeita o turno
	var id2: String = Imperio.unidades().keys().filter(func(k): return k != Imperio.MATRIZ)[0]
	Jogo.fase = "fechada"
	(Imperio.campo(id2, "funcionarios") as Array).filter(func(f): return f["funcao"] == "gerente")[0]["turno"] = "manha"
	checar(Imperio.tem_vaga(id2, "gerente", "tarde") and not Imperio.tem_vaga(id2, "gerente", "dia"), "gerente só de manhã: cabe um da tarde, não o dia inteiro")


func _cap(layout: Dictionary, quantos: int, turno: String) -> Dictionary:
	var coz: Array = range(quantos).map(func(_i): return _pessoa("cozinheiro"))
	for f in coz:
		f["turno"] = turno
	var salao: Array = range(6).map(func(_i): return _pessoa("garcom"))
	return (Negocio.de("lanchonete") as NegocioRestaurante).capacidade_do_dia(coz, salao, {}, layout)


## O mesmo painel e os mesmos turnos na loja de artigos esportivos.
func _varejo() -> void:
	Jogo.novo_jogo("mina")
	Jogo.nivel = 13
	Jogo.ramo = "esportes"
	Jogo.layout = Jogo.layout_ampliado(1)
	var cargos := Negocio.atual().cargos()
	checar(cargos.has("vendedor") and cargos.all(func(c): return Operacao.quadro(c).has("estado")), "o quadro serve os cargos do varejo")
	var a := _pessoa("vendedor")
	Jogo.contratar(a)
	checar(Operacao.mudar_turno(a, "tarde") and Operacao.quadro("vendedor")["estado"] == "falta_turno", "vendedor só de tarde: manhã descoberta")
	checar(Imperio._capacidade([a], 10, 0.0) < Imperio._capacidade([_pessoa("vendedor")], 10, 0.0), "e a simulação conta meio dia")
	checar(Jogo.remanejar(a, "repositor") and a["funcao"] == "repositor", "vendedor vira repositor")
	Jogo.ramo = "lanchonete"


func _save() -> void:
	_cozinha(2, 2)
	var entrada: Dictionary = PostosTrabalho.de(loja, "chapa")[1].get_meta("dados")
	Operacao.fixar_posto(Jogo.funcionarios[0], entrada)
	Operacao.mudar_turno(Jogo.funcionarios[1], "tarde")
	Jogo.funcionarios[0]["producao"] = [4, 6]
	Jogo.fase = "fechada"
	Jogo.salvar()
	loja.free()
	Jogo.funcionarios = []
	checar(Jogo.carregar() and Jogo.funcionarios.size() == 2, "salva e carrega")
	checar(Operacao.turno(Jogo.funcionarios[1]) == "tarde" and is_equal_approx(Operacao.media(Jogo.funcionarios[0]), 5.0), "turno e produção voltam")
	loja = Loja.new()
	add_child(loja)
	await _quadros(5)
	checar(loja.funcionarios_nos[0].meu_posto() == PostosTrabalho.de(loja, "chapa")[1], "o posto fixo é a mesma chapa")
	checar(not loja.funcionarios_nos[1].visible, "o da tarde ainda não chegou")
	# save de antes: ninguém tem turno nem produção
	var velho := _pessoa("garcom")
	for k in ["turno", "producao", "posto"]:
		velho.erase(k)
	checar(Operacao.turno(velho) == "dia" and Operacao.media(velho) == 0.0 and Carreira.salario_do_dia(velho) == float(velho["salario"]), "save antigo: dia inteiro, nada muda")


# --- Apoio -------------------------------------------------------------------------------------------------------

func _montar(ampliacao: int) -> void:
	if is_instance_valid(loja):
		loja.free()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.layout = Jogo.layout_ampliado(ampliacao)
	Jogo.nivel = 10
	loja = Loja.new()
	add_child(loja)
	loja.jogador.global_position = Vector3(0, 0.1, 15.0)


## Loja grande com `chapas` e `bancadas` (a de fábrica conta) e `gente` na cozinha, aberta e sem freguês.
func _cozinha(gente: int, chapas: int, bancadas := 1) -> void:
	_montar(2)
	for i in chapas - 1:
		loja.layout["pecas"].append({"id": "chapa", "pos": [3.6 + 1.6 * i, 0, -5.5]})
		loja.colocar_peca(loja.layout["pecas"][-1])
	for i in bancadas - 1:
		loja.layout["pecas"].append({"id": "bancada_montagem", "pos": [3.2 + 2.2 * i, 0, -2.6], "giro": 180})
		loja.colocar_peca(loja.layout["pecas"][-1])
	loja.layout_mudou()
	_estoque(60)
	Jogo.fase = "aberta"
	loja._proximo_cliente = 9999.0
	for i in gente:
		Jogo.contratar(_pessoa("cozinheiro"))


func _tirar(o: ObjetoLoja) -> void:
	loja.pecas.erase(o)
	loja.layout["pecas"].erase(o.get_meta("dados"))
	o.queue_free()
	loja.layout_mudou()


func _estoque(n: int) -> void:
	for ing in ["pao", "carne", "queijo", "alface", "tomate", "batata"]:
		Jogo.estoque_estacao[ing] = n


func _pessoa(funcao: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var d := Jogo.gerar_candidato(rng, funcao)
	d["trait"] = "cantor"
	d["trait2"] = ""
	d["nivel"] = 1
	for a in d["atributos"]:
		d["atributos"][a] = 40.0
	return d


func _cliente(n: int, estado := "esperando") -> Cliente:
	var p := Pedido.new()
	p.receita = "x_salada"
	p.responsavel = "atendente" if estado == "esperando" else ""
	var c := Cliente.new()
	loja.add_child(c)
	c.preparar(loja, n, "normal", p, RandomNumberGenerator.new())
	c.paciencia_max = 9999.0
	c.paciencia = 9999.0
	c.global_position = loja.ponto_espera(n % 8)
	c.estado = estado
	loja.clientes.append(c)
	if estado == "esperando":
		loja.esperando.append(c)
	return c


func _ate(fim: Callable, limite: float) -> float:
	var t := 0.0
	while t < limite and not fim.call():
		await get_tree().process_frame
		t += get_process_delta_time()
	return t


func _ache(raiz: Node, nome: String) -> Array:
	return raiz.find_children("*", "Button", true, false).filter(func(b): return str(b.name).begins_with(nome) and not b.is_queued_for_deletion())


func _foto(nome: String) -> void:
	if _pasta == "":
		return
	await _quadros(20)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	print("print ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
