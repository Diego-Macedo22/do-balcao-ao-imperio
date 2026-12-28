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
	for t in [_regras_da_compra, _banco, _atraso, _obra_e_unidade, _gerente_faz_diferenca, _ordens, _projetos, _palacete, _todo_nivel_tem_novidade, _dia_na_filial, _save, _aplicativos, _viagem]:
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
	checar(Banco.contratar("giro", 99999.0, 10).is_empty() and Jogo.dinheiro == 1000.0, "acima do limite o banco nega")
	var e := Banco.contratar("giro", 1000.0, 10)
	checar(not e.is_empty() and Jogo.dinheiro == 2000.0, "o empréstimo cai no cofre da empresa")
	checar(float(e["parcela"]) * 10 > 1000.0, "tem juros")
	_dias(10)
	checar(Banco.emprestimos().is_empty(), "10 parcelas quitam")
	checar(absf(Jogo.dinheiro - (2000.0 - float(e["parcela"]) * 10)) < 0.1, "pagou o que a tela prometeu (sobrou %.2f)" % Jogo.dinheiro)
	var e2 := Banco.contratar("giro", 300.0, 20)
	var economia := Banco.economia_ao_quitar(e2)
	checar(economia > 0.0 and Banco.quitar(e2) and Banco.emprestimos().is_empty(), "quitar antes economiza juros")
	checar((Banco.estado()["extrato"] as Array).size() == 13, "tudo aparece no extrato (%d)" % (Banco.estado()["extrato"] as Array).size())
	# save antigo: conta, aplicação e o caixa de cada filial viram um cofre só, uma vez
	_novo(6, 9000.0)
	var id := _filial_pronta()
	var tinha := Jogo.dinheiro
	Jogo.banco["conta"] = 150.0
	Jogo.banco["aplicado"] = 50.0
	Jogo.banco["emprestimos"] = [{"id": 9, "linha": "expansao", "valor": 500.0, "saldo": 400.0, "taxa": 0.015, "prazo": 30, "pagas": 5, "parcela": 21.0, "atrasado": 30.0, "atrasos": 2, "terreno": "", "dia": 1}]
	Imperio.estado_de(id)["dinheiro"] = 300.0
	var d := Jogo.para_dict().duplicate(true)
	Jogo.de_dict(d)
	checar(Jogo.dinheiro == tinha + 500.0, "save antigo: os caixas se juntam (%.0f → %.0f)" % [tinha, Jogo.dinheiro])
	Jogo.de_dict(Jogo.para_dict().duplicate(true))
	checar(Jogo.dinheiro == tinha + 500.0, "e só uma vez")
	checar(Banco.emprestimos().size() == 1 and is_equal_approx(Banco.divida(), 430.0) and Banco.linha(str(Banco.emprestimos()[0]["linha"])).size() > 0, "a dívida antiga continua a mesma")
	_dias(1)


func _atraso() -> void:
	_novo(6, 6000.0)
	var id := _barato()
	checar(Imperio.comprar_terreno(id, "financiar", 30), "parcela o terreno")
	checar(Banco.emprestimos().size() == 1 and str(Banco.emprestimos()[0]["terreno"]) == id, "a dívida sabe de que terreno é")
	Jogo.dinheiro = 0.0
	var deve := Banco.divida()
	_dias(1)
	checar(Banco.devendo() and is_equal_approx(Banco.divida(), deve), "sem dinheiro a parcela fica pra amanhã, sem multa")
	checar(Banco.limite("giro") == 0.0, "e não sai empréstimo novo enquanto isso")
	_dias(9)
	checar(is_equal_approx(Banco.divida(), deve) and Imperio.situacao(id) == "meu", "10 dias depois a dívida é a mesma e o terreno continua seu")
	Jogo.dinheiro = 5000.0
	_dias(1)
	checar(not Banco.devendo() and Banco.divida() < deve and Banco.limite("giro") > 0.0, "entrou dinheiro: paga e segue a vida")


func _obra_e_unidade() -> void:
	_novo(6, 9000.0)
	var id := _filial_pronta()
	checar(Imperio.unidades().size() == 2, "a rede tem duas unidades")
	Jogo.funcionarios.append(_pessoa("cozinheiro", 50.0))
	var rep := Jogo.reputacao
	var cofre := Jogo.dinheiro
	checar(Imperio.trocar(id) and Imperio.atual() == id, "o jogador vai pra filial")
	checar(Jogo.dinheiro == cofre and Jogo.funcionarios.is_empty(), "lá a equipe é outra e o dinheiro é o mesmo")
	Jogo.receber(50.0, "vendas")
	checar(Imperio.trocar(Imperio.MATRIZ) and Jogo.dinheiro == cofre + 50.0 and Jogo.reputacao == rep and Jogo.funcionarios.size() == 1, "na volta a matriz está como ficou, com a venda de lá no cofre")
	checar(float(Jogo.registro.get("vendas", 0.0)) == 0.0, "mas a venda conta pra filial, não pra matriz")
	var f: Dictionary = Jogo.funcionarios[0]
	checar(Imperio.transferir_funcionario(f, Imperio.MATRIZ, id) and Jogo.funcionarios.is_empty() and Imperio.equipe(id).size() == 1, "transfere funcionário")


## 12 dias da mesma filial com três equipes. Devolve o lucro médio por dia.
func _media(equipe: Array, dias := 12) -> float:
	_novo(6, 9000.0)
	var id := _filial_pronta()
	Jogo.dinheiro += 2000.0
	(Imperio.campo(id, "funcionarios") as Array).append_array(equipe)
	var u := Imperio.unidade(id)
	u["ordens"]["contratar"] = false
	u["ordens"]["limite"] = 300.0
	var lucro := 0.0
	var clientes := 0
	for k in dias:
		_dias(1)
		clientes += int(u["relatorios"][-1]["clientes"])
		lucro += float(u["relatorios"][-1]["lucro"]) / dias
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
	Jogo.dinheiro += 3000.0
	(Imperio.campo(id, "funcionarios") as Array).append(_pessoa("gerente", 80.0))
	_dias(6)
	checar(Imperio.equipe(id).size() > 1, "o gerente contrata quem falta (%d na equipe)" % Imperio.equipe(id).size())
	var gastos := (Imperio.unidade(id)["relatorios"] as Array).map(func(r): return float(r.get("compras", 0)))
	var teto := Imperio.negocio(id).limite_de_compra({"limite": 160.0}, 0)
	checar(gastos.max() <= teto + 0.01 and Imperio.negocio(id).limite_de_compra({"limite": 160.0}, 2) > teto * 2.0, "e respeita o limite de compras (%s)" % str(gastos))
	checar(gastos.max() > 0.0, "comprando de verdade quando precisa")
	var u := Imperio.unidade(id)
	u["ordens"]["repor"] = false
	_dias(1)
	checar(float(u["relatorios"][-1].get("compras", 0)) == 0.0, "sem a ordem de repor, não compra")
	checar(not (u["relatorios"][-1]["fatos"] as Array).is_empty(), "o relatório conta o que houve")


## O jogador fecha o dia de dentro da filial: quem trabalha sozinha é a matriz.
func _nivel(n: int) -> void:
	Jogo.xp = Jogo.xp_do_nivel(n)
	Jogo.nivel = n


## Níveis 9 a 15: cada projeto custa o que diz, uma vez só, e muda mesmo o sistema que promete.
func _projetos() -> void:
	_novo(8, 90000.0)
	Jogo.rival = {"aberto": 1, "vitorias": 0, "jogada": "promocao"}
	for id: String in Projetos.ORDEM:
		checar(not Projetos.fazer(id, "matriz") and Jogo.dinheiro == 90000.0, "%s: trancado antes do nível" % id)
	# 9: ingrediente mais barato, no pedido do jogador e no do gerente
	_nivel(9)
	var cheio := Projetos.custo_caixa("queijo")
	var antes := Banco.disponivel()
	checar(Projetos.fazer("central") and is_equal_approx(Banco.disponivel(), antes - Projetos.preco("central")), "a Central custa o preço dela")
	checar(not Projetos.fazer("central"), "e só se paga uma vez")
	var barato := Projetos.custo_caixa("queijo")
	checar(barato < cheio and absf(barato - cheio * (1.0 - float(Projetos.cfg("central")["desconto"]))) <= 0.5, "a caixa sai mais barata (%.2f → %.2f)" % [cheio, barato])
	antes = Jogo.dinheiro
	checar(Jogo.comprar_caixa("queijo") and is_equal_approx(Jogo.dinheiro, antes - barato), "o jogador paga o preço novo")
	# 10: campanha, na loja do jogador e na filial
	_nivel(10)
	var intervalo := Jogo.intervalo_clientes()
	checar(Projetos.fazer("campanha", "matriz") and Projetos.mult_movimento("matriz") > 1.2, "campanha no ar na matriz")
	checar(Jogo.intervalo_clientes() < intervalo / 1.2, "vem mais gente na loja do jogador (de %.1f s pra %.1f s)" % [intervalo, Jogo.intervalo_clientes()])
	checar(not Projetos.fazer("campanha", "matriz") and not Projetos.fazer("campanha", "nao_existe"), "uma campanha por vez em cada unidade")
	var fatos: Array = []
	var no_ar := 0
	while Projetos.mult_movimento("matriz") > 1.0 and no_ar < 9:
		no_ar += 1
		fatos = Projetos.virar_dia()
		Jogo.dia += 1
	checar(no_ar == int(Projetos.cfg("campanha")["dias"]) and fatos.any(func(f): return f["chave"] == "imperio_fato_campanha"), "dura %d dias e avisa que acabou" % no_ar)
	# 12: cursos
	_nivel(12)
	var d := _pessoa("cozinheiro", 30.0)
	var custo := Carreira.custo_curso(d, "intensivo")
	var ganho := Carreira.ganho_curso(d, "velocidade", "intensivo")
	var dias := Carreira.dias_curso("intensivo")
	checar(Projetos.fazer("academia"), "abre a Academia")
	checar(Carreira.custo_curso(d, "intensivo") < custo and Carreira.ganho_curso(d, "velocidade", "intensivo") > ganho and Carreira.dias_curso("intensivo") == dias - 1 and Carreira.dias_curso("rapido") == 1,
		"curso mais barato, mais forte e mais curto")
	# 14: o Bigode
	_nivel(14)
	checar(Projetos.fazer("bigode") and DiaEspecial.jogada_rival() == "normal", "assinou: a promoção de hoje acaba")
	for k in 25:
		Jogo.dia += 1
		DiaEspecial.sortear(Jogo.dia, rng, [])
		if DiaEspecial.jogada_rival() != "normal":
			break
	checar(DiaEspecial.jogada_rival() == "normal" and not DiaEspecial.pode_espiar(), "25 dias depois, nenhuma sabotagem")
	antes = Jogo.dinheiro
	Projetos.virar_dia()
	checar(is_equal_approx(Jogo.dinheiro, antes + float(Projetos.cfg("bigode")["por_dia"])), "a parte dele cai no cofre")
	# 20: a sede
	_nivel(20)
	checar(Projetos.bonus_gerente() == 0.0 and Projetos.fazer("diretoria") and Projetos.bonus_gerente() > 0.0, "a sede orienta os gerentes")
	Jogo.salvar()
	var feitos := Projetos.feitos().duplicate()
	Jogo.imperio = {}
	Jogo.carregar()
	checar(feitos.size() == 4 and Projetos.feitos().size() == 4 and Projetos.feitos().has_all(feitos.keys()), "o save guarda os projetos (%s)" % [Projetos.feitos().keys()])


## Os efeitos na filial simulada: mesma equipe, mesma sorte, com e sem.
func _palacete() -> void:
	_novo(14, 90000.0)
	var lote := _barato()
	checar(Imperio.comprar_terreno(lote) and not Imperio.construir(lote, "palacete"), "palacete só no nível 15")
	_nivel(15)
	checar(Imperio.construir(lote, "palacete"), "no 15, a obra começa")
	_dias(int(Imperio.porte("palacete")["dias"]))
	checar(Imperio.situacao(lote) == "filial", "e fica pronta no prazo")
	var obra: Dictionary = Imperio.campo(lote, "obra")
	checar(Obra.liberado_em(obra, "andar2") and Obra.liberado_em(obra, "andar3") and not Obra.liberado_em(obra, "andar4"), "já vem com três andares")
	checar((obra["feitas"] as Array).has("laje") and (obra["feitas"] as Array).has("terraco") and not (obra["feitas"] as Array).has("cobertura"), "as missões do que veio pronto não voltam a aparecer")
	checar((Imperio.campo(lote, "layout")["moveis"] as Array).any(func(m): return str(m["id"]) == "fonte_salao") if (Imperio.campo(lote, "layout") as Dictionary).has("moveis") else true, "com a fonte no salão")
	var time := func(por_cargo: int, valor: float) -> Array:
		var l: Array = [_pessoa("gerente", valor)]
		for c in ["cozinheiro", "atendente"]:
			for k in por_cargo:
				l.append(_pessoa(c, 80.0))
		return l
	var um := _movimento(lote, time.call(1, 60.0))
	var dois := _movimento(lote, time.call(2, 60.0))
	checar(dois > um * 1.1, "o palacete rende com equipe em dobro (%.0f → %.0f clientes por dia)" % [um, dois])
	checar(Projetos.fazer("campanha", lote), "campanha no palacete")
	Imperio.estado()["campanhas"][lote] = 9999
	var anunciado := _movimento(lote, time.call(2, 60.0))
	checar(anunciado > dois, "com a campanha vem mais gente (%.0f → %.0f)" % [dois, anunciado])
	(Imperio.estado()["campanhas"] as Dictionary).erase(lote)
	var fraco := _movimento(lote, time.call(2, 35.0))
	Projetos.feitos()["diretoria"] = 1
	for p: Array in [["lanchonete", "restaurante"], ["restaurante", "casarao"], ["casarao", "palacete"]]:
		checar(float(Imperio.porte(p[0]).get("atrai", 1.0)) < float(Imperio.porte(p[1]).get("atrai", 1.0)), "%s chama mais gente que %s" % [p[1], p[0]])
	var guiado := _movimento(lote, time.call(2, 35.0))
	checar(guiado > fraco, "com a sede, o mesmo gerente fraco rende mais (%.1f → %.1f)" % [fraco, guiado])


## Clientes atendidos por dia, em média: as mesmas quatro sortes, 12 dias cada, sempre a partir da mesma unidade.
func _movimento(id: String, equipe: Array) -> float:
	var foto := Imperio.unidade(id).duplicate(true)
	var total := 0.0
	for semente in 4:
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 21 + semente
		var u := foto.duplicate(true)
		Imperio.unidades()[id] = u
		u["ordens"]["contratar"] = false
		u["ordens"]["demitir"] = false
		u["ordens"]["limite"] = 900.0
		u["estado"]["funcionarios"] = equipe.duplicate(true)
		for k in 12:
			Jogo.dinheiro = 5000.0
			Imperio.virar_dia({}, sorte)
			Jogo.dia += 1
			total += float(u["relatorios"][-1]["clientes"])
	Imperio.unidades()[id] = foto
	return total / 48.0


## Nenhum nível de 2 a 22 abre só receita, e o Caminho mostra cada um.
func _todo_nivel_tem_novidade() -> void:
	_novo(8)
	for n in range(2, 23):
		var grupos := AppRede.do_nivel(n)
		var fora_da_cozinha := grupos.filter(func(g): return str(g["grupo"]) != "caminho_ingredientes")
		checar(not fora_da_cozinha.is_empty(), "o nível %d abre mais que receita: %s" % [n, grupos])
		if n >= 9:
			checar(not AppRede.sistemas_do_nivel(n).is_empty(), "o nível %d abre um sistema: %s" % [n, AppRede.sistemas_do_nivel(n)])
	checar(Jogo.chapeus_liberados().size() == 2, "no 8, o boné e o chapéu de chef")
	_nivel(24)
	checar(Jogo.chapeus_liberados().size() == 3, "a coroa espera o nível 25")
	_nivel(25)
	checar(Jogo.chapeus_liberados().has("coroa"), "e chega nele")
	for id in ["fonte_salao", "estatua_ouro"]:
		var v := Vitrine.modelo_peca(id)
		checar(v.find_children("*", "MeshInstance3D", true, false).size() > 3, "%s tem desenho no catálogo" % id)
		v.free()


func _dia_na_filial() -> void:
	_novo(8, 9000.0)
	var id := _filial_pronta()
	for c in ["gerente", "cozinheiro", "garcom"]:
		Jogo.funcionarios.append(_pessoa(c, 60.0))
	checar(Imperio.trocar(id), "vai pra filial")
	Jogo.registro["vendas"] = 200.0
	Jogo.registro["atendidos"] = 12
	Jogo.dinheiro += 200.0
	var antes := Jogo.dinheiro
	var dia := Jogo.dia
	Jogo.fechar_dia(Jogo.calcular_balanco())
	checar(Jogo.dia == dia + 1 and Imperio.atual() == id, "o dia vira e o jogador continua na filial")
	var daqui: Dictionary = Imperio.unidade(id)["relatorios"][-1]
	var de_la: Dictionary = Imperio.unidade(Imperio.MATRIZ)["relatorios"][-1]
	checar(int(daqui["clientes"]) == 12 and is_equal_approx(float(daqui["fixo"]), 28.0), "a filial paga as contas dela (%s)" % daqui["fixo"])
	checar(int(de_la["clientes"]) > 5 and absf(Jogo.dinheiro - antes - float(de_la["lucro"]) + float(daqui["fixo"]) + float(daqui["salarios"])) < 1.0, "a matriz trabalhou com o gerente dela (%d clientes, R$ %.0f)" % [de_la["clientes"], de_la["lucro"]])
	checar(Imperio.fatos().size() > 0, "a virada do dia conta as notícias da rede")
	Jogo.aplicar_demo(true)
	var lojas: Array = Imperio.unidades().keys().filter(func(u): return Imperio.negocio(u).eh_varejo())
	checar(lojas.size() == 1 and int(Imperio.unidade(lojas[0])["relatorios"][-1]["clientes"]) > 3, "a demo já tem uma loja de esportes vendendo")
	checar(Imperio.trocar(lojas[0]) and Mercadoria.expositores().any(func(e): return Mercadoria.vagas(e).any(func(v): return v.has("p"))), "dá pra ir pra ela, e as prateleiras têm mercadoria")
	Imperio.trocar(Imperio.MATRIZ)
	checar(Imperio.unidades().size() >= 1 and Banco.disponivel() >= 14000.0, "a demo do império monta")
	checar(Projetos.ORDEM.all(func(p): return Projetos.motivo(p, Imperio.MATRIZ) == ""), "e nela dá pra experimentar todos os projetos")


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
