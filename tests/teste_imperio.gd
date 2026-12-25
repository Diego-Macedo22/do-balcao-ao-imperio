extends Node
## Rede de lojas ponta a ponta: terreno, banco, obra, inauguração, gerente, viagem, economia e save.
## godot --headless --path . res://tests/teste_imperio.tscn

var ok := 0
var falhas := 0
var rng := RandomNumberGenerator.new()


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _ready() -> void:
	Jogo.caminho_save = "user://teste_imperio.json"
	rng.seed = 7
	for t in [_regras_da_compra, _banco, _atraso, _obra_e_unidade, _gerente_faz_diferenca, _ordens, _dia_na_filial, _save, _aplicativos, _viagem]:
		print(t.get_method())
		await t.call()
	print("%d/%d checagens da rede passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _novo(nivel := 6, dinheiro := 6000.0) -> void:
	Jogo.novo_jogo("mina")
	Jogo.dia = 5
	Jogo.xp = Jogo.xp_do_nivel(nivel)
	Jogo.nivel = nivel
	Jogo.dinheiro = dinheiro


func _barato() -> String:
	var ids := Imperio.terrenos().keys()
	ids.sort_custom(func(a, b): return float(Imperio.terreno(a)["preco"]) < float(Imperio.terreno(b)["preco"]))
	return ids[0]


## Vira os dias sem jogar: só as contas da empresa.
func _dias(n: int) -> void:
	for k in n:
		Imperio.virar_dia({}, rng)
		Jogo.dia += 1


func _filial_pronta() -> String:
	var id := _barato()
	checar(Imperio.comprar_terreno(id), "compra o terreno")
	checar(Imperio.construir(id, "lanchonete"), "contrata a obra")
	_dias(1)
	checar(Imperio.situacao(id) == "filial", "a obra vira filial no dia seguinte")
	return id


func _pessoa(cargo: String, valor: float) -> Dictionary:
	var f := Jogo.gerar_candidato(rng, cargo)
	Carreira.garantir(f)
	for a in f["atributos"]:
		f["atributos"][a] = valor
	f["traits"] = []
	return f


func _regras_da_compra() -> void:
	_novo(4)
	var id := _barato()
	checar(Imperio.motivo_compra(id) != "" and not Imperio.comprar_terreno(id), "filial só no nível certo")
	_novo(5, 100.0)
	checar(not Imperio.comprar_terreno(id) and Jogo.dinheiro == 100.0, "sem dinheiro não compra e não cobra")
	_novo(5, 6000.0)
	var preco := float(Imperio.terreno(id)["preco"])
	checar(Imperio.comprar_terreno(id) and is_equal_approx(Banco.disponivel(), 6000.0 - preco), "compra cobra exatamente o preço")
	checar(Imperio.situacao(id) == "meu" and not Imperio.comprar_terreno(id), "não compra duas vezes")
	var outro: String = Imperio.terrenos().keys().filter(func(t): return t != id)[0]
	checar(not Imperio.comprar_terreno(outro), "respeita o limite de filiais do nível")
	checar(Imperio.terrenos().size() >= 20, "há terrenos à venda pela cidade (%d)" % Imperio.terrenos().size())
	checar(Imperio.vender_terreno(id) and Imperio.situacao(id) == "livre", "dá pra vender o lote vazio")


func _banco() -> void:
	_novo(5, 1000.0)
	checar(Banco.depositar(400.0) and Banco.conta() == 400.0 and Jogo.dinheiro == 600.0, "depósito sai do caixa e entra na conta")
	checar(Banco.sacar(100.0) and Banco.conta() == 300.0 and Jogo.dinheiro == 700.0, "saque volta")
	checar(Banco.contratar("giro", 99999.0, 10).is_empty(), "acima do limite o banco nega")
	var antes := Banco.conta()
	var e := Banco.contratar("giro", 1000.0, 10)
	checar(not e.is_empty() and Banco.conta() == antes + 1000.0, "o empréstimo cai na conta")
	checar(float(e["parcela"]) * 10 > 1000.0, "tem juros")
	Banco.depositar(700.0)
	var score := Banco.score()
	_dias(10)
	checar(Banco.emprestimos().is_empty() and Banco.score() > score, "10 parcelas em dia quitam e sobem o score")
	checar(absf(Banco.conta() - (antes + 1700.0 - float(e["parcela"]) * 10)) < 0.1, "pagou o que estava no contrato (sobrou %.2f)" % Banco.conta())
	var e2 := Banco.contratar("giro", 300.0, 15)
	var economia := Banco.economia_ao_quitar(e2)
	checar(economia > 0.0 and Banco.quitar(e2) and Banco.emprestimos().is_empty(), "quitar antes economiza juros")
	var c := Banco.conta()
	checar(Banco.aplicar(200.0) and Banco.conta() == c - 200.0, "aplica")
	_dias(1)
	checar(float(Banco.estado()["aplicado"]) > 200.0 or float(Banco.estado()["rendeu"]) > 0.0, "a aplicação rende na virada")
	checar(Banco.resgatar(200.0), "resgata")
	checar((Banco.estado()["extrato"] as Array).size() > 10, "tudo aparece no extrato")


func _atraso() -> void:
	_novo(6, 6000.0)
	var id := _barato()
	checar(Imperio.comprar_terreno(id, "financiar", 30), "financia o terreno")
	checar(Banco.emprestimos().size() == 1 and str(Banco.emprestimos()[0]["terreno"]) == id, "o terreno fica de garantia")
	Banco.sacar(Banco.conta())
	Jogo.dinheiro = 0.0
	var score := Banco.score()
	_dias(1)
	checar(int(Banco.emprestimos()[0]["atrasos"]) == 1 and Banco.score() < score, "sem saldo a parcela atrasa e o score cai")
	_dias(2)
	checar(Banco.nome_sujo() and Banco.limite("giro") == 0.0, "3 atrasos sujam o nome e cortam o crédito")
	_dias(3)
	checar(Imperio.situacao(id) == "livre" and Banco.emprestimos().is_empty(), "o banco toma o terreno")


func _obra_e_unidade() -> void:
	_novo(6, 9000.0)
	var id := _filial_pronta()
	checar(Imperio.unidades().size() == 2, "a rede tem duas unidades")
	var caixa_da_matriz := Jogo.dinheiro
	checar(Banco.contratar("giro", 500.0, 10).size() > 0 and Banco.transferir(id, 300.0), "manda dinheiro pra filial")
	checar(is_equal_approx(float(Imperio.campo(id, "dinheiro")), 700.0) and Jogo.dinheiro == caixa_da_matriz, "o caixa é da filial, não da matriz")
	Jogo.funcionarios.append(_pessoa("cozinheiro", 50.0))
	var rep := Jogo.reputacao
	checar(Imperio.trocar(id) and Imperio.atual() == id, "o jogador vai pra filial")
	checar(Jogo.dinheiro == 700.0 and Jogo.funcionarios.is_empty(), "lá o caixa e a equipe são outros")
	Jogo.dinheiro = 650.0
	checar(Imperio.trocar(Imperio.MATRIZ) and Jogo.dinheiro == caixa_da_matriz and Jogo.reputacao == rep and Jogo.funcionarios.size() == 1, "na volta a matriz está como ficou")
	checar(float(Imperio.campo(id, "dinheiro")) == 650.0, "e a filial guardou o dela")
	var f: Dictionary = Jogo.funcionarios[0]
	checar(Imperio.transferir_funcionario(f, Imperio.MATRIZ, id) and Jogo.funcionarios.is_empty() and Imperio.equipe(id).size() == 1, "transfere funcionário")


## 12 dias da mesma filial com três equipes. Devolve o lucro médio por dia.
func _media(equipe: Array, dias := 12) -> float:
	_novo(6, 9000.0)
	var id := _filial_pronta()
	Banco.depositar(2000.0)
	Banco.transferir(id, 800.0)
	(Imperio.campo(id, "funcionarios") as Array).append_array(equipe)
	var u := Imperio.unidade(id)
	u["ordens"]["contratar"] = false
	u["ordens"]["limite"] = 300.0
	var antes := float(Imperio.campo(id, "dinheiro"))
	var clientes := 0
	for k in dias:
		_dias(1)
		clientes += int(u["relatorios"][-1]["clientes"])
	var lucro := (float(Imperio.campo(id, "dinheiro")) - antes) / dias
	print("    %d pessoas: %.0f clientes/dia, R$ %.0f/dia, conservação %d%%" % [equipe.size(), float(clientes) / dias, lucro, int(u["condicao"])])
	return lucro


func _gerente_faz_diferenca() -> void:
	var sozinha := _media([])
	checar(sozinha < 0.0, "loja sem ninguém dá prejuízo (%.0f)" % sozinha)
	var sem := _media([_pessoa("cozinheiro", 45.0), _pessoa("atendente", 45.0)])
	var fraca := _media([_pessoa("gerente", 20.0), _pessoa("cozinheiro", 20.0), _pessoa("garcom", 20.0)])
	var boa := _media([_pessoa("gerente", 55.0), _pessoa("cozinheiro", 55.0), _pessoa("garcom", 55.0)])
	var otima := _media([_pessoa("gerente", 90.0), _pessoa("cozinheiro", 90.0), _pessoa("garcom", 90.0)])
	checar(boa > sem and boa > fraca, "gerente bom vale mais que equipe sem gerente (%.0f > %.0f, %.0f)" % [boa, sem, fraca])
	checar(boa > 40.0 and boa < 260.0, "filial boa paga, sem virar fábrica de dinheiro (%.0f)" % boa)
	checar(otima > boa and otima < 480.0, "excelência rende mais (%.0f)" % otima)
	checar(fraca < 90.0, "equipe fraca mal se paga (%.0f)" % fraca)


func _ordens() -> void:
	_novo(6, 9000.0)
	var id := _filial_pronta()
	Banco.depositar(3000.0)
	Banco.transferir(id, 1500.0)
	(Imperio.campo(id, "funcionarios") as Array).append(_pessoa("gerente", 80.0))
	_dias(6)
	checar(Imperio.equipe(id).size() > 1, "o gerente contrata quem falta (%d na equipe)" % Imperio.equipe(id).size())
	var gastos := (Imperio.unidade(id)["relatorios"] as Array).map(func(r): return float(r.get("compras", 0)))
	checar(gastos.max() <= 160.0 + 0.01, "e respeita o limite de compras (%s)" % str(gastos))
	checar(gastos.max() > 0.0, "comprando de verdade quando precisa")
	var u := Imperio.unidade(id)
	u["ordens"]["repor"] = false
	_dias(1)
	checar(float(u["relatorios"][-1].get("compras", 0)) == 0.0, "sem a ordem de repor, não compra")
	checar(not (u["relatorios"][-1]["fatos"] as Array).is_empty(), "o relatório conta o que houve")


## O jogador fecha o dia de dentro da filial: quem trabalha sozinha é a matriz.
func _dia_na_filial() -> void:
	_novo(8, 9000.0)
	var id := _filial_pronta()
	for c in ["gerente", "cozinheiro", "garcom"]:
		Jogo.funcionarios.append(_pessoa(c, 60.0))
	checar(Imperio.trocar(id), "vai pra filial")
	Jogo.registro["vendas"] = 200.0
	Jogo.registro["atendidos"] = 12
	Jogo.dinheiro += 200.0
	var antes := float(Imperio.campo(Imperio.MATRIZ, "dinheiro"))
	var dia := Jogo.dia
	Jogo.fechar_dia(Jogo.calcular_balanco())
	checar(Jogo.dia == dia + 1 and Imperio.atual() == id, "o dia vira e o jogador continua na filial")
	var daqui: Dictionary = Imperio.unidade(id)["relatorios"][-1]
	var de_la: Dictionary = Imperio.unidade(Imperio.MATRIZ)["relatorios"][-1]
	checar(int(daqui["clientes"]) == 12 and is_equal_approx(float(daqui["fixo"]), 28.0), "a filial paga as contas dela (%s)" % daqui["fixo"])
	checar(int(de_la["clientes"]) > 5 and absf(float(Imperio.campo(Imperio.MATRIZ, "dinheiro")) - antes - float(de_la["lucro"])) < 1.0, "a matriz trabalhou com o gerente dela (%d clientes, R$ %.0f)" % [de_la["clientes"], de_la["lucro"]])
	checar(Imperio.fatos().size() > 0, "a virada do dia conta as notícias da rede")
	Jogo.aplicar_demo(true)
	checar(Imperio.unidades().size() >= 1 and Banco.conta() >= 14000.0, "a demo do império monta")


func _save() -> void:
	_novo(6, 9000.0)
	var id := _filial_pronta()
	checar(Imperio.trocar(id), "vai pra filial (%s)" % Imperio.motivo_trocar(id))
	Jogo.dinheiro = 321.0
	Jogo.salvar()
	Jogo.caminho_save = "user://teste_imperio_outro.json"  # começar de novo também salva
	Jogo.novo_jogo("mina")
	checar(Imperio.atual() == Imperio.MATRIZ and Imperio.unidades().size() == 1, "jogo novo começa só com a matriz")
	Jogo.caminho_save = "user://teste_imperio.json"
	checar(Jogo.carregar(), "carrega")
	checar(Imperio.atual() == id and Jogo.dinheiro == 321.0 and Imperio.unidades().size() == 2, "volta na filial em que estava (%s, %s, %d)" % [Imperio.atual(), Jogo.dinheiro, Imperio.unidades().size()])
	checar(Cidade.origem == id, "com a cidade encaixada nela")
	Imperio.trocar(Imperio.MATRIZ)


func _aplicativos() -> void:
	_novo(9, 9000.0)
	_filial_pronta()
	_dias(2)
	var loja := Loja.new()
	loja.name = "Loja"
	add_child(loja)
	await get_tree().process_frame
	for toque in [false, true]:
		Jogo.controles_toque = int(toque)
		for app in TelaComputador.APPS:
			for aba in TelaComputador.APPS[app]["abas"]:
				loja.abrir_computador(aba)
				var pc := loja._tela_aberta
				for k in 3:
					await get_tree().process_frame
				var vazios := pc.find_children("*", "Label", true, false).filter(func(l): return (l as Label).text.contains("{") or (l as Label).text.begins_with("banco_") or (l as Label).text.begins_with("rede_") or (l as Label).text.begins_with("imovel_"))
				checar(vazios.is_empty(), "%s sem chave crua na tela %s" % [aba, "" if vazios.is_empty() else vazios[0].text])
				loja.fechar_tela()
				await get_tree().process_frame
	Jogo.controles_toque = -1
	loja.queue_free()
	await get_tree().process_frame


func _apertar(raiz: Node, nome: String) -> bool:
	var b := raiz.find_child(nome, true, false) as Button
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


## No mundo: compra na placa, visita a filial pela porta e volta.
func _viagem() -> void:
	_novo(6, 9000.0)
	var loja := Loja.new()
	loja.name = "Loja"
	add_child(loja)
	for k in 10:
		await get_tree().physics_frame
	checar(loja.terrenos != null and loja.terrenos.get_child_count() >= 20, "as placas estão nos lotes")
	var id := _barato()
	var ponto := loja.terrenos.get_node(id).find_children("*", "StaticBody3D", true, false).filter(func(n): return n is TerrenosCidade.Ponto)[0] as TerrenosCidade.Ponto
	checar(ponto.acao(loja.jogador) != "", "a placa oferece ação")
	ponto.interagir(loja.jogador)
	for k in 3:
		await get_tree().process_frame
	checar(loja.tem_tela_aberta() and _apertar(loja.ui, "AVista"), "a placa abre a corretora e o botão compra")
	checar(Imperio.situacao(id) == "meu", "comprou na placa")
	await get_tree().process_frame
	checar(_apertar(loja.ui, "AVista") and Imperio.situacao(id) == "obra", "e já contrata a obra")
	loja.fechar_tela()
	_dias(1)
	Eventos.imperio_mudou.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var porta := loja.terrenos.get_node(id).get_node("Porta") as TerrenosCidade.Ponto
	loja.jogador.global_position = porta.global_position
	porta.interagir(loja.jogador)
	var v := get_tree().root.get_children().filter(func(n): return n is Viagem)
	checar(v.size() == 1, "a porta leva pra filial")
	if v.is_empty():
		return
	var nova: Loja = await v[0].chegou
	for k in 12:
		await get_tree().physics_frame
	checar(Imperio.atual() == id and nova != loja and nova.terrenos.has_node("Matriz"), "chegou: a loja é outra e a matriz ficou no mapa")
	checar(nova.jogador.is_on_floor() and nova.jogador.global_position.y > -0.3 and nova.jogador.global_position.y < 0.5, "o jogador está em pé na calçada (%s)" % nova.jogador.global_position)
	var dist: float = nova.cidade.marcadores["loja"]["pos"].length()
	checar(dist > 20.0, "a matriz está no lugar dela, a %d m" % int(dist))
	var volta := Viagem.ir(nova, Imperio.MATRIZ)
	checar(volta != null, "dá pra voltar")
	if volta != null:
		var outra: Loja = await volta.chegou
		checar(Imperio.atual() == Imperio.MATRIZ and outra.cidade.marcadores["loja"]["pos"].length() < 12.0, "de volta na matriz")
		outra.queue_free()
		await get_tree().process_frame
