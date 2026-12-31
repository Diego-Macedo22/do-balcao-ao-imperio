extends "res://tests/caso.gd"
## XP, níveis, marcos e recompensas por estabelecimento (Progressao), do jeito que o jogador vive: as ações de verdade na loja,
## a casa e as filiais separadas, o save que vai e volta, o save antigo, quem tenta repetir pra subir e a tela no PC e no celular.
## Uso: godot --headless --fixed-fps 60 res://tests/teste_progressao.tscn [-- _nome_da_prova]

func provas() -> Array:
	return [_fichas, _categorias, _valores, _sem_repeticao, _obra, _acumula, _curva, _marcos, _marcos_possiveis, _recompensas, _distribuicao, _por_ramo, _predio_grande, _escolhas,
		_reputacao, _dia, _na_loja, _lugares, _varejo_e_correios, _filial, _equipe_sozinha, _save, _save_antigo, _nada_se_perde, _telas, _nivel_na_tela, _ritmo_e_perfis]


func _zerar(ramo := "lanchonete") -> void:
	Jogo.novo_jogo("mina", false, ramo)
	Jogo.dia = 5
	Jogo.xp = 0
	Jogo.nivel = 1
	Jogo.progresso = {}
	Jogo.dinheiro = 5000.0
	Progressao.conferir_obra()


## Quanto XP `f` deu.
func _deu(f: Callable) -> int:
	var antes := Jogo.xp
	f.call()
	return Jogo.xp - antes


func _fichas() -> void:
	var d := Dados.evolucao
	var ruins := []
	for id: String in d["atividades"]:
		var a: Dictionary = d["atividades"][id]
		if not d["categorias"].has(a["cat"]) or Dados.t("evo_a_" + id) == "evo_a_" + id:
			ruins.append(id)
	checar(ruins.is_empty() and d["atividades"].size() >= 55, "%d atividades, todas com categoria e nome %s" % [d["atividades"].size(), ruins])
	# toda atividade da tabela é paga por alguém no jogo, e ninguém paga uma que não existe
	var fonte := ""
	for c in _codigo("res://src"):
		fonte += FileAccess.get_file_as_string(c)
	var usadas := {}
	var re := RegEx.create_from_string("(?:ganhar\\(|\\[|return )\"([a-z_]+)\"")
	for m in re.search_all(fonte):
		usadas[m.get_string(1)] = true
	var mortas: Array = d["atividades"].keys().filter(func(id): return not usadas.has(id) and not fonte.contains("\"%s\"" % id))
	checar(mortas.is_empty(), "nenhuma atividade ficou só na tabela %s" % [mortas])
	var inventadas := []
	for m in RegEx.create_from_string("Progressao\\.ganhar\\(\"([a-z_]+)\"").search_all(fonte):
		if not d["atividades"].has(m.get_string(1)):
			inventadas.append(m.get_string(1))
	checar(inventadas.is_empty(), "nenhum gancho aponta pra atividade sem ficha %s" % [inventadas])
	var niveis: Array = Dados.progressao["niveis"]
	var cresce := true
	for i in range(2, niveis.size()):
		cresce = cresce and int(niveis[i]) - int(niveis[i - 1]) > int(niveis[i - 1]) - int(niveis[i - 2])
	checar(niveis.size() == 25 and cresce, "25 níveis e cada um pede mais que o anterior")


func _codigo(pasta: String) -> Array:
	var r: Array = []
	for p in DirAccess.get_directories_at(pasta):
		r.append_array(_codigo(pasta + "/" + p))
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(".gd"):
			r.append(pasta + "/" + f)
	return r


## Uma atividade de cada categoria soma XP nela e aparece no histórico.
func _categorias() -> void:
	_zerar()
	var exemplo := {"producao": "prato_perfeito", "atendimento": "anotar_pedido", "limpeza": "louca", "gestao": "pedido_fornecedor", "equipe": "treinar", "obra": "ampliar", "mundo": "evento_cidade", "conquista": "dia_fechado"}
	for cat: String in Dados.evolucao["categorias"]:
		var xp := _deu(func(): Progressao.ganhar(exemplo[cat], 1, "x"))
		checar(xp == int(Progressao.atividade(exemplo[cat])["xp"]) and int(Jogo.progresso["total"][cat]) == xp and Jogo.progresso["historico"][0]["id"] == exemplo[cat],
			"%s: %s dá %d XP" % [cat, exemplo[cat], xp])
	var antes := Jogo.xp
	Progressao.ganhar("prato", 1, "", 20.0)
	Progressao.ganhar("prato", 2, "", 20.0)
	checar(Jogo.progresso["historico"][0]["n"] == 3 and Jogo.progresso["historico"][0]["xp"] == Jogo.xp - antes, "o mesmo feito no mesmo dia vira uma linha só")


func _valores() -> void:
	_zerar()
	checar(Progressao.xp_do_prato(3) < Progressao.xp_do_prato(8) and Progressao.xp_do_prato(99) == int(Progressao.num("prato_teto")), "prato grande vale mais que prato simples, com teto (%d, %d)" % [Progressao.xp_do_prato(3), Progressao.xp_do_prato(8)])
	checar(_deu(func(): Progressao.cliente_atendido(5.0)) > _deu(func(): Progressao.cliente_atendido(2.5)), "cliente feliz vale mais que cliente morno")
	checar(_deu(func(): Progressao.cliente_atendido(1.0)) == 0 and _deu(func(): Progressao.prato_entregue(6, 1.5)) == 0, "prato e atendimento ruins não ensinam nada")
	checar(_deu(func(): Progressao.cliente_atendido(5.0, false)) < _deu(func(): Progressao.cliente_atendido(5.0)), "o que a equipe fez sozinha vale menos")
	checar(Progressao.xp_do_pedido(900.0) > Progressao.xp_do_pedido(60.0) and Progressao.xp_de_desbloquear(1500.0) > Progressao.xp_de_desbloquear(80.0), "compra grande e novidade cara valem mais")
	var v := func(id): return float(Progressao.atividade(id)["xp"])
	checar(v.call("inaugurar") > v.call("ampliar") and v.call("ampliar") > v.call("curso_concluido") and v.call("curso_concluido") > v.call("mancha") and v.call("mancha") > v.call("sujeira"),
		"a tabela segue o tamanho da coisa: filial > ampliação > curso > mancha > varrida")


func _sem_repeticao() -> void:
	_zerar()
	var n := int(Progressao.atividade("sujeira")["cheio"])
	var cheio := _deu(func(): Progressao.ganhar("sujeira", n))
	var meio := _deu(func(): Progressao.ganhar("sujeira", n))
	var fim := _deu(func(): Progressao.ganhar("sujeira", n))
	checar(meio < cheio * 0.5 and fim < cheio * 0.15 and fim > 0, "repetir a limpeza rende cada vez menos, sem zerar (%d, %d, %d)" % [cheio, meio, fim])
	Jogo.dia += 1
	checar(_deu(func(): Progressao.ganhar("sujeira", n)) == cheio, "no outro dia vale inteiro de novo")
	checar(_deu(func(): Progressao.ganhar("desbloquear", 1, "bacon", 80.0)) == 80 and _deu(func(): Progressao.ganhar("desbloquear", 1, "bacon", 80.0)) == 0, "o que é único paga uma vez só")
	Jogo.dia += 30
	checar(_deu(func(): Progressao.ganhar("desbloquear", 1, "bacon", 80.0)) == 0, "nem um mês depois")
	checar(_deu(func(): Progressao.ganhar("desbloquear", 1, "", 80.0)) == 0, "único sem dizer do quê não paga")
	checar(_deu(func(): Progressao.ganhar("prato", 0)) == 0 and _deu(func(): Progressao.ganhar("prato", -3)) == 0, "nada feito, nada ganho")
	# demitir e contratar de novo
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var primeira := _deu(func(): Jogo.contratar(Jogo.gerar_candidato(rng, "zelador")))
	Jogo.funcionarios.clear()
	Jogo.dia += 1
	var troca := _deu(func(): Jogo.contratar(Jogo.gerar_candidato(rng, "zelador")))
	checar(primeira >= 100 and troca <= 15, "demitir pra contratar de novo não é atalho (%d, depois %d)" % [primeira, troca])
	# uma hora só repetindo uma coisa rende menos que atender normal
	for x: Array in [["sujeira", 7.0], ["louca", 5.0], ["lixo", 12.0], ["repor_estacao", 8.0], ["guardar_dinheiro", 6.0], ["arremesso", 5.0], ["comprar_caixa", 4.0]]:
		Jogo.dia += 1
		var xp := _deu(func(): Progressao.ganhar(x[0], int(600.0 / float(x[1]))))
		checar(xp / 10.0 < 30.0, "%s sem parar: %.1f XP por minuto (jogando normal dá mais de 90)" % [x[0], xp / 10.0])


func _obra() -> void:
	_zerar()
	Jogo.layout = Dados.layout_inicial("lanchonete").duplicate(true)
	checar(_deu(Progressao.conferir_obra) == 0, "a loja que veio pronta não é obra do jogador")
	var pecas: Array = Jogo.layout["pecas"]
	pecas.append({"id": "planta_grande", "pos": [0, 0, 0]})
	var um := _deu(Progressao.conferir_obra)
	checar(um > 0 and _deu(Progressao.conferir_obra) == 0, "móvel novo na loja dá XP, uma vez (%d)" % um)
	var ganhou := 0
	for k in 10:  # vende e compra de novo
		pecas.pop_back()
		ganhou += _deu(Progressao.conferir_obra)
		pecas.append({"id": "planta_grande", "pos": [0, 0, 0]})
		ganhou += _deu(Progressao.conferir_obra)
	checar(ganhou == 0, "vender e comprar de volta não dá nada")
	var teto := int(Progressao.num("patrimonio_dia") + Progressao.num("patrimonio_dia_nivel") * Jogo.nivel)
	for k in 200:
		pecas.append({"id": "planta_grande", "pos": [0, 0, 0]})
	var hoje := Jogo.xp
	Progressao.conferir_obra()
	Progressao.conferir_obra()
	var obra := int(Jogo.progresso["hoje"]["feitos"]["patrimonio"][1])
	checar(obra <= teto + Jogo.nivel * 100 and Jogo.xp > hoje, "encher a loja num dia paga até o limite do dia (%d)" % obra)
	Jogo.dia += 1
	checar(_deu(Progressao.conferir_obra) > 0, "e o que sobrou entra no dia seguinte")


func _acumula() -> void:
	_zerar()
	var antes := 0
	var so_sobe := true
	for k in 40:
		Progressao.ganhar("cliente", 1, "", 17.3)
		so_sobe = so_sobe and Jogo.xp >= antes
		antes = Jogo.xp
	checar(so_sobe and Jogo.xp == int(17.3 * 40), "o XP soma e as frações não se perdem (%d)" % Jogo.xp)
	Jogo.gastar(1000.0, "compras")
	Jogo.reputacao = 1.0
	Jogo.fechar_dia(Jogo.calcular_balanco())
	checar(Jogo.xp >= antes, "gastar dinheiro, perder reputação e virar o dia não tiram XP")


func _curva() -> void:
	_zerar()
	var subiu := []
	var ao := func(n): subiu.append(n)
	Eventos.nivel_subiu.connect(ao)
	Progressao.avulso(299)
	checar(Jogo.nivel == 1, "299 XP: ainda no nível 1")
	Progressao.avulso(1)
	checar(Jogo.nivel == 2 and subiu == [2] and Jogo.progresso["subiu"].has("2"), "300 XP: nível 2, com aviso e o dia guardado")
	Progressao.avulso(Jogo.xp_do_nivel(4) - Jogo.xp)
	checar(Jogo.nivel == 4 and subiu == [2, 3, 4], "XP que dá pra dois níveis sobe os dois, um por um")
	Eventos.nivel_subiu.disconnect(ao)


func _marcos() -> void:
	_zerar()
	Progressao.avulso(Jogo.xp_do_nivel(5))
	checar(Jogo.nivel == 4 and Progressao.espera_metas(), "chegou o XP do nível 5, mas faltam as metas: espera")
	Progressao.avulso(500)
	checar(Jogo.xp == Jogo.xp_do_nivel(5) + 500, "e o XP continua entrando enquanto espera")
	for k in 60:
		Progressao.contar("atendidos")
	Progressao.contar("limpezas", 20)
	checar(Jogo.nivel == 4 and Progressao.metas(5).filter(func(m): return m["feita"]).size() == 2, "2 de 3 metas: ainda não")
	for k in 6:
		Progressao.serviu("prato%d" % k, false)
	Progressao.contar("pedidos_quaisquer")
	checar(Jogo.nivel == 5 and not Progressao.espera_metas(), "com 3 das 4 metas, sobe na hora")
	Progressao.avulso(Jogo.xp_do_nivel(7) - Jogo.xp)
	checar(Jogo.nivel == 7, "do 5 ao 7 é só XP")
	Jogo.nivel = 1
	Jogo.progresso["contas"] = {"atendidos": 9999, "metas": 999, "dias_bons": 999, "limpezas": 999}
	Jogo.xp = 100
	Progressao.conferir()
	checar(Jogo.nivel == 1, "meta feita sem XP também não sobe")


## Nenhum marco pede o que ainda não abriu: tudo tem que caber no que a casa pode ter no nível anterior.
func _marcos_possiveis() -> void:
	for ramo: String in Dados.negocios:
		if ramo.begins_with("_"):
			continue
		_zerar(ramo)
		var base := int(Dados.negocios[ramo].get("nivel", 1))
		var ruins := []
		for k: String in Dados.evolucao["marcos"]:
			var n := int(k) - 1
			var m := Progressao.marco(int(k), ramo)
			checar((m["metas"] as Array).size() >= int(m["precisa"]) and (m["metas"] as Array).size() <= 7, "%s nível %s: %d de %d metas" % [ramo, k, m["precisa"], m["metas"].size()])
			for x: Array in m["metas"]:
				var cabe := 999999.0
				match str(x[0]):
					"variedade":
						if Progressao.motor() == "varejo":
							cabe = (Dados.varejo[ramo]["produtos"] as Dictionary).values().filter(func(p): return int(p.get("nivel", 1)) <= n + base - 1).size()
						elif Progressao.motor() == "restaurante":
							Jogo.nivel = n
							Jogo.liberados.assign(Dados.progressao["ingredientes"].keys().filter(func(i): return int(Dados.progressao["ingredientes"][i].get("nivel", 1)) <= n))
							cabe = (Dados.ramo(ramo)["cardapio"] as Dictionary).values().filter(func(r): return (r.get("ingredientes", []) as Array).all(func(i): return Jogo.liberados.has(i))).size()
					"equipe": cabe = 0.0 if n < 2 else 2.0 * n
					"veteranos", "cursos": cabe = 99.0 if n >= Imperio.nivel_do_sistema("treino") else 0.0
					"melhorias": cabe = Dados.progressao["equipamentos"].values().filter(func(e): return int(e.get("nivel", 1)) <= n and not e.get("inicial", false)).size()
					"setores": cabe = (Dados.varejo[ramo]["setores"] as Dictionary).values().filter(func(s): return int(s.get("nivel", 1)) <= n + base - 1).size()
					"ampliacao": cabe = (Dados.layout_inicial(ramo).get("ampliacoes", []) as Array).filter(func(a): return int(a.get("nivel", 1)) <= n + base - 1).size() - 1
					"charme": cabe = 5.0
				if float(x[1]) > cabe:
					ruins.append("%s: %s %s > %s" % [k, x[0], x[1], cabe])
		checar(ruins.size() == 0, "%s: dá pra cumprir toda meta com o que já abriu %s" % [ramo, ruins])


func _recompensas() -> void:
	_zerar()
	var vazios := []
	var textos := []
	for n in range(2, 26):
		var r := AppEvolucao.recompensas(n)
		if r.is_empty():
			vazios.append(n)
		for g: Dictionary in r:
			for t in [g.get("texto", Dados.t(g["grupo"]))] + g["itens"]:
				if str(t).contains("_") and str(t) == str(t).to_lower() or str(t).contains("{"):
					textos.append(t)
	checar(vazios.is_empty(), "todo nível do 2 ao 25 dá alguma coisa %s" % [vazios])
	checar(textos.is_empty(), "e toda recompensa tem nome %s" % [textos])
	var antes := Progressao.bonus("gorjeta")
	Jogo.nivel = 9
	checar(antes == 0.0 and Progressao.bonus("gorjeta") > 0.04, "a vantagem do nível vale de verdade (+%.0f%% de gorjeta)" % (Progressao.bonus("gorjeta") * 100.0))
	Jogo.nivel = 15
	checar(not Imperio.liberado("solar"), "energia solar fechada no 15")
	Jogo.nivel = 16
	Jogo.dinheiro = 90000.0
	var luz := float(Imperio.custo_fixo(Imperio.atual())["luz"])
	checar(Imperio.liberado("solar") and Projetos.fazer("solar") and float(Imperio.custo_fixo(Imperio.atual())["luz"]) < luz, "no 16 ela abre, e a conta cai (R$ %.0f → %.0f)" % [luz, Imperio.custo_fixo(Imperio.atual())["luz"]])
	Jogo.nivel = 18
	checar(Projetos.fazer("transportadora") and Projetos.mult_compra() < 1.0 and Projetos.motivo("fidelidade") != "", "transportadora no 18; fidelidade ainda não")
	Jogo.nivel = 22
	checar(Projetos.fazer("fidelidade") and Projetos.fidelidade("gorjeta") > 0.0, "fidelidade no 22")
	checar(Progressao.nivel_rede() < Imperio.nivel_do_porte("imperial"), "o Imperial espera o topo")
	Jogo.nivel = 25
	checar(Progressao.nivel_rede() >= Imperio.nivel_do_porte("imperial"), "e no 25 já pode ser construído")


## Cada nível do 2 ao 25 traz novidade de verdade, prato nenhum abre antes do móvel dele e o cardápio vai até o 24.
func _distribuicao() -> void:
	_zerar()
	var pratos := {}
	for r: String in Dados.ramo("lanchonete")["cardapio"]:
		var n := AppRede.nivel_do_prato(r)
		pratos[n] = int(pratos.get(n, 0)) + 1
	checar(range(1, 25).all(func(n): return int(pratos.get(n, 0)) >= 2 and int(pratos[n]) <= 6), "do 1 ao 24, de 2 a 6 pratos por nível %s" % [pratos])
	checar(range(2, 26).all(func(n): return not AppRede.do_nivel(n).is_empty()), "e nenhum nível vem vazio")
	# de verdade: subindo e comprando tudo o que o nível deixa, o cardápio é o da tabela
	var erros := []
	Jogo.dinheiro = 9999999.0
	for n in range(1, 25):
		Jogo.nivel = n
		var subiu := 0
		var pecas: Array = Jogo.layout.get("pecas", [])
		for m: String in Dados.progressao["moveis"]:
			if Dados.peca(m).get("script", "") != "" and Jogo.movel_liberado(m) and not Jogo.tem_peca(m):
				pecas.append({"id": m, "pos": [0, 0, 0]})
		Jogo.layout["pecas"] = pecas
		if Jogo.tem_peca("bancada_massa"):
			Jogo.liberar_pizza_basica()
		if Jogo.tem_peca("estacao_chef"):
			Jogo.liberar_do_chef()
		for i: String in Dados.progressao["ingredientes"]:
			subiu = maxi(subiu, Jogo.nivel - n)
			Jogo.nivel = n  # comprar rende XP, e com dinheiro infinito a casa subia de nível no meio da compra
			Jogo.desbloquear("ingrediente", i)
		if subiu > 0:
			print("        (comprando tudo no %d ela subiria %d)" % [n, subiu])
		Jogo.nivel = n
		Jogo.liberar_acompanhamentos()
		for r: String in Dados.ramo("lanchonete")["cardapio"]:
			var abriu: bool = (Dados.ramo("lanchonete")["cardapio"][r]["ingredientes"] as Array).all(func(i): return Jogo.liberados.has(i)) and n >= int(Dados.ramo("lanchonete")["cardapio"][r].get("nivel", 1))
			if abriu != (AppRede.nivel_do_prato(r) <= n):
				erros.append("%s no %d" % [r, n])
	checar(erros.is_empty(), "comprando tudo a cada nível, os pratos abrem quando a tela promete %s" % [erros])
	Jogo.nivel = 10
	checar(Imperio.max_filiais() == 3 and Imperio.max_filiais(25) == 30, "filiais: 3 no nível 10 e 30 no 25")


## A tela Recompensas é a da loja em que se está: a de roupas mostra os setores dela, e não o pão e a carne.
func _por_ramo() -> void:
	for ramo: String in Dados.varejo:
		_zerar(ramo)
		var setores := {}
		for n in range(1, 26):
			for g: Dictionary in AppEvolucao.recompensas(n):
				if g["grupo"] in ["pc_grupo_ingredientes", "pc_grupo_equipamentos", "caminho_pratos"]:
					checar(false, "%s mostra coisa de cozinha no nível %d" % [ramo, n])
				if g["grupo"] == "caminho_setores":
					setores[n] = g["itens"]
		var total := 0
		for n: int in setores:
			total += (setores[n] as Array).size()
		checar(total == (Mercadoria.dados()["setores"] as Dictionary).size() and (ramo in ["correios", "salao"] or setores.size() >= 5), "%s: os %d setores aparecem, em %d níveis" % [ramo, total, setores.size()])
		# o que a lista promete é o que a loja vende
		Jogo.nivel = 6
		for s: String in Mercadoria.dados()["setores"]:
			var visto := Jogo.na_loja(Mercadoria.nivel_do_setor(s))
			if (Mercadoria.motivo_setor(s) == "nivel") != (visto > 6):
				checar(false, "%s: %s aparece no %d e não bate" % [ramo, s, visto])
	_zerar()
	checar(AppEvolucao.recompensas(3).any(func(g): return g["grupo"] == "caminho_pratos"), "e a lanchonete mostra os pratos")


## Prédio grande nasce com os setores dele à venda, mesmo com o nível da loja no 1.
func _predio_grande() -> void:
	for p: String in Imperio.cfg()["portes"]:
		var x := Imperio.porte(p)
		if not x.has("setores"):
			continue
		_zerar()
		Jogo.dinheiro = 999999.0
		Jogo.nivel = 25
		var id := _abrir_filial(p)
		Jogo.nivel = 1
		Imperio.trocar(id)
		var vazios: Array = (x["setores"] as Array).filter(func(s): return not Mercadoria.produtos().any(func(k): return str(Mercadoria.produto(k)["setor"]) == s))
		var sem_quem_venda: Array = Mercadoria.produtos().filter(func(k): return not Fornecedores.todos().keys().any(func(f): return Fornecedores.liberado(f) and Fornecedores.vende(f, k)))
		checar(vazios.is_empty() and sem_quem_venda.is_empty(), "%s: %d setores com mercadoria e fornecedor %s %s" % [p, x["setores"].size(), vazios, sem_quem_venda])
		Imperio.trocar(Imperio.MATRIZ)


func _escolhas() -> void:
	_zerar()
	checar(not Progressao.escolher(5, "boca_a_boca") and Progressao.escolhas_pendentes().is_empty(), "especialidade fechada antes do nível 5")
	Jogo.nivel = 5
	checar(Progressao.escolhas_pendentes() == [5], "no 5 aparece a primeira escolha")
	var antes := Progressao.bonus("movimento")
	var caixa := Jogo.dinheiro
	checar(Progressao.escolher(5, "boca_a_boca") and Progressao.bonus("movimento") > antes and Jogo.dinheiro == caixa, "escolher é de graça e vale na hora")
	checar(not Progressao.escolher(5, "boca_a_boca") and not Progressao.escolher(5, "nao_existe"), "não escolhe duas vezes a mesma nem o que não existe")
	checar(Progressao.escolher(5, "casa_acolhedora") and is_equal_approx(Jogo.dinheiro, caixa - Progressao.preco_troca(5)) and is_equal_approx(Progressao.bonus("movimento"), antes), "trocar custa e tira a de antes")
	Jogo.dinheiro = 10.0
	checar(not Progressao.escolher(5, "bom_de_compra") and Jogo.progresso["escolhas"]["5"] == "casa_acolhedora", "sem dinheiro não troca")


func _reputacao() -> void:
	_zerar()
	Jogo.reputacao = 3.0
	Progressao.avulso(5000)
	Progressao.ganhar("sujeira", 30)
	checar(is_equal_approx(Jogo.reputacao, 3.0), "ganhar XP e subir de nível não mexem na reputação")
	var xp := Jogo.xp
	var n := Jogo.nivel
	Jogo.reputacao = 5.0
	Eventos.reputacao_mudou.emit(5.0)
	Jogo.reputacao = 0.5
	Eventos.reputacao_mudou.emit(0.5)
	checar(Jogo.xp == xp and Jogo.nivel == n, "subir ou despencar a reputação não mexe no XP nem no nível")
	var rep := Jogo.reputacao
	var quanto := _deu(func(): Jogo.registrar_atendimento(1.0))
	checar(quanto == 0 and Jogo.reputacao <= maxf(rep, 1.0), "atendimento péssimo: reputação sente, XP não ganha nem perde")
	var nomes := [0.0, 2.0, 3.0, 3.5, 4.2, 4.6, 5.0].map(func(r): return Progressao.nivel_de_reputacao(r))
	checar(nomes == ["desconhecida", "fraca", "regular", "boa", "otima", "excelente", "lendaria"], "o nível de reputação tem escala própria %s" % [nomes])


func _dia() -> void:
	_zerar()
	var so_abrir := _deu(func(): Jogo.fechar_dia(Jogo.calcular_balanco()))
	checar(so_abrir <= 30, "abrir e fechar sem ninguém quase não rende (%d)" % so_abrir)
	for k in Jogo.meta_do_dia() + 2:
		Jogo.registrar_atendimento(4.5)
	Jogo.receber(400.0, "vendas")
	Progressao.ganhar("sujeira", 6)
	Progressao.ganhar("prato", 4, "", 12.0)
	Progressao.ganhar("comprar_caixa", 4)
	var b := Jogo.calcular_balanco()
	var previsto := int(b["xp_fechamento"])
	var medalhas := int(Jogo.progresso["hoje"]["feitos"].get("conquista", [0, 0])[1])
	var hoje: Dictionary = Jogo.progresso["hoje"]
	var veio := _deu(func(): Jogo.fechar_dia(b))
	veio -= int(hoje["feitos"].get("conquista", [0, 0])[1]) - medalhas  # medalha ganha na virada é à parte
	checar(absi(veio - previsto) <= 1 and previsto > so_abrir * 3, "o balanço mostra o XP que o fechamento paga (%d, veio %d)" % [previsto, veio])
	checar(int(Jogo.progresso["contas"].get("dias_bons", 0)) == 1 and int(Jogo.progresso["contas"].get("dias_limpos", 0)) == 1 and Jogo.progresso["dias"][-1]["xp"] > 0, "o dia bom e limpo conta pras metas e fica no histórico")


## Ações de verdade, com a loja montada.
func _na_loja() -> void:
	var loja := await nova_loja("lanchonete", 1)
	Jogo.progresso = {}
	Progressao.conferir_obra()
	var c := await freguesa(loja)
	c.levou_jogador = true
	var xp := _deu(func(): c.receber_lanche({}, 1.0))
	checar(Jogo.registro["notas"].size() == 1, "o cliente recebeu e avaliou (%d XP)" % xp)
	var antes := Jogo.xp
	Jogo.dinheiro = 2000.0
	loja.reformar("pintura", "menta")
	var pintou := Jogo.xp - antes
	loja.reformar("pintura", "ceu")
	antes = Jogo.xp
	loja.reformar("pintura", "menta")
	checar(pintou >= int(Progressao.atividade("reforma")["xp"]) and Jogo.xp == antes, "pintar a parede dá XP (%d); voltar pra tinta que já usou, não" % pintou)
	Jogo.dinheiro = 900.0
	Jogo.nivel = 2
	Jogo.xp = maxi(Jogo.xp, 300)
	checar(_deu(func(): Jogo.desbloquear("ingrediente", "bacon")) > 0 and _deu(func(): Jogo.desbloquear("ingrediente", "bacon")) == 0, "comprar o bacon dá XP; tentar de novo, não")
	Jogo.dinheiro = 0.0
	checar(_deu(func(): Jogo.desbloquear("equipamento", "pa_lixo")) == 0 and _deu(func(): Jogo.comprar_caixa("carne")) == 0, "compra que não saiu não dá XP")
	for modo in ["voando", "esfregada"]:
		var s := Sujeira.new()
		loja.add_child(s)
		loja.sujeiras.append(s)
		var limpou := Progressao.conta("limpezas")
		var quanto := _deu(func(): loja.sujeira_limpa(s, loja.jogador, modo))
		checar(quanto == int(Progressao.atividade("mancha" if modo == "esfregada" else "sujeira")["xp"]) and Progressao.conta("limpezas") == limpou + 1, "limpar (%s) dá %d XP e conta pra meta" % [modo, quanto])
	# a obra cancelada
	Jogo.dinheiro = 3000.0
	var pat := float(Jogo.progresso["patrimonio"])
	loja.abrir_obra()
	await esperar(0.2)
	if loja.modo_obra != null:
		loja.modo_obra.fechar()
	await esperar(0.2)
	checar(is_equal_approx(float(Jogo.progresso["patrimonio"]), pat), "abrir e fechar o modo Obra sem mexer não rende")


## A cidade ligada: chegar na porta de um lugar do mapa vale uma vez.
func _lugares() -> void:
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	var loja := await nova_loja("lanchonete", 3)
	await ate(func(): return loja.cidade != null, 20.0)
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var l: Dictionary = MapaCidade.dados()["lugares"][3]
	var q := MapaCidade.para_o_mundo(Vector2(l["entrada"][0], l["entrada"][1]), loja)
	var xp := _deu(func(): loja.mundo_vivo._passo_lugares(q))
	checar(xp == int(Progressao.atividade("lugar_novo")["xp"]) and Progressao.ja_pagou("lugar_novo", str(l["id"])), "conhecer %s dá %d XP" % [l["id"], xp])
	checar(_deu(func(): loja.mundo_vivo._passo_lugares(q)) == 0, "passar lá de novo não dá")
	checar(_deu(func(): loja.mundo_vivo._passo_lugares(Vector3(9999, 0, 9999))) == 0, "nem andar longe de tudo")


func _varejo_e_correios() -> void:
	for ramo in ["esportes", "tecnologia", "geek", "roupas", "correios", "salao"]:
		_zerar(ramo)
		var motor := Progressao.motor()
		checar(motor == ("correios" if ramo == "correios" else "varejo") and Progressao.marco(5) != {}, "%s: motor %s, com marcos próprios" % [ramo, motor])
		var outra := "balcao_postal" if ramo == "correios" else "venda_ajudada"
		checar(_deu(func(): Progressao.ganhar(outra)) > 0, "%s: atender do jeito do ramo dá XP" % ramo)
	_zerar("esportes")
	var id: String = Mercadoria.produtos()[0]
	Mercadoria.registrar_venda(id, 50.0)
	Mercadoria.registrar_venda(id, 50.0)
	checar(Progressao.valor_da_meta("variedade") == 1.0, "vender o mesmo produto duas vezes conta uma variedade")
	checar(Progressao.marco(10)["metas"].any(func(m): return m[0] == "setores") and not Progressao.marco(10, "lanchonete")["metas"].any(func(m): return m[0] == "setores"), "loja pede setores, lanchonete não")


func _abrir_filial(porte := "lanchonete") -> String:
	for id: String in Imperio.terrenos():
		if not Imperio.unidades().has(id):
			Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": porte, "comecou": Jogo.dia, "pronto": Jogo.dia}}
			Imperio.inaugurar(id)
			return id
	return ""


func _filial() -> void:
	_zerar()
	Jogo.nivel = 12
	Jogo.xp = Jogo.xp_do_nivel(12) + 777
	Jogo.progresso["escolhas"]["5"] = "boca_a_boca"
	var id := _abrir_filial()
	var xp := Jogo.xp
	checar(Imperio.nivel_unidade(id) == 1 and int(Imperio.campo(id, "xp")) == 0, "a filial começa no nível 1, com 0 XP")
	checar(Imperio.trocar(id) and Jogo.nivel == 1 and Jogo.xp == 0 and (Jogo.progresso["escolhas"] as Dictionary).is_empty(), "indo pra ela, o nível, o XP e as especialidades são os dela")
	checar(Progressao.nivel_rede() == 12 and Imperio.liberado("campanha"), "mas a empresa não esquece o que sabe (sistemas continuam abertos)")
	checar(Progressao.bonus("gorjeta") == 0.0 and Progressao.bonus("gorjeta", Imperio.MATRIZ) > 0.0, "as vantagens da matriz ficam na matriz")
	Progressao.avulso(400)
	Progressao.contar("atendidos", 7)
	checar(Jogo.nivel == 2 and int(Imperio.campo(Imperio.MATRIZ, "xp")) == xp and int((Imperio.campo(Imperio.MATRIZ, "progresso") as Dictionary)["contas"].get("atendidos", 0)) == 0, "o que se faz na filial não entra na matriz")
	Imperio.trocar(Imperio.MATRIZ)
	checar(Jogo.xp == xp and Jogo.nivel == 12 and Imperio.nivel_unidade(id) == 2, "de volta, cada uma com o seu (matriz 12, filial 2)")
	var loja_esp := _abrir_filial("esp_bairro")
	Imperio.trocar(loja_esp)
	checar(Jogo.nivel == 1 and Jogo.nivel_aqui() == 5 and Progressao.motor() == "varejo", "filial de outro ramo: nível 1 dela, com o catálogo de abertura do ramo")
	Imperio.trocar(Imperio.MATRIZ)
	var mega := _abrir_filial("tec_mega")
	Imperio.trocar(mega)
	checar(Jogo.nivel == 1 and Jogo.nivel_aqui() == int(Imperio.porte("tec_mega")["nivel"]), "prédio grande abre com o catálogo dele, mas o nível começa do 1")


func _equipe_sozinha() -> void:
	_zerar()
	Jogo.nivel = 8
	Jogo.xp = Jogo.xp_do_nivel(8)
	var id := _abrir_filial()
	var avisos := []
	var ao := func(q, _c, _a): avisos.append(q)
	Eventos.xp_ganho.connect(ao)
	var xp := Jogo.xp
	Imperio._dentro(Imperio.estado_de(id), func():
		checar(Imperio.da_vez() == id and Progressao.nivel_rede() == 8, "no dia simulado, a conta é da filial e o nível da rede continua certo")
		Progressao.dia_da_equipe(18, {"clientes": 18, "nota": 4.5}, true))
	Eventos.xp_ganho.disconnect(ao)
	var dela := int(Imperio.campo(id, "xp"))
	checar(dela > 0 and Jogo.xp == xp and avisos.is_empty(), "a filial ganha o XP dela sem piscar na tela da matriz (%d)" % dela)
	checar(dela < 18 * 5 * 5 * 0.5, "e rende bem menos que o jogador trabalhando")
	checar(Imperio.da_vez() == Imperio.atual(), "acabou a conta, volta tudo")


## Fecha o jogo e abre de novo.
func _save() -> void:
	_zerar()
	Jogo.nivel = 6
	Jogo.xp = Jogo.xp_do_nivel(6) + 321
	Progressao.ganhar("desbloquear", 1, "bacon", 77.0)
	Progressao.escolher(5, "bom_de_compra")
	Progressao.serviu("x_burger")
	var id := _abrir_filial()
	Imperio.trocar(id)
	Progressao.avulso(123)
	Imperio.trocar(Imperio.MATRIZ)
	var xp := Jogo.xp
	var hist: int = Jogo.progresso["historico"].size()
	Jogo.salvar()
	Jogo.novo_jogo("mina", false, "esportes")
	Jogo.caminho_save = Jogo.caminho_save
	# novo_jogo salvou por cima: grava de novo o que interessa pelo mesmo caminho do jogo
	_zerar()
	checar(Jogo.xp == 0, "jogo novo começa do zero")
	Jogo.nivel = 6
	Jogo.xp = xp
	Progressao.ganhar("desbloquear", 1, "bacon", 0.0)
	Progressao.escolher(5, "bom_de_compra")
	Progressao.serviu("x_burger")
	xp = Jogo.xp
	hist = Jogo.progresso["historico"].size()
	id = _abrir_filial()
	xp = Jogo.xp
	hist = Jogo.progresso["historico"].size()
	Imperio.trocar(id)
	Progressao.avulso(123)
	Imperio.trocar(Imperio.MATRIZ)
	Jogo.salvar()
	Jogo.xp = 1
	Jogo.nivel = 1
	Jogo.progresso = {}
	Jogo.extras = {}
	checar(Jogo.carregar(), "o arquivo abre")
	checar(Jogo.xp == xp and Jogo.nivel == 6 and Jogo.progresso["escolhas"]["5"] == "bom_de_compra" and Jogo.progresso["historico"].size() == hist, "XP, nível, especialidade e histórico voltam (%d XP)" % Jogo.xp)
	checar(_deu(func(): Progressao.ganhar("desbloquear", 1, "bacon", 77.0)) == 0 and _deu(func(): Progressao.serviu("x_burger")) == 0, "o que já pagou continua pago depois de reabrir")
	checar(int(Imperio.campo(id, "xp")) == 123, "e a filial guardou o XP dela")


## Um save de antes desta versão: XP único da empresa, na tabela velha, e filial sem XP próprio.
func _save_antigo() -> void:
	_zerar()
	Jogo.nivel = 10
	var id := _abrir_filial()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Jogo.para_dict()))
	for k in ["nivel", "progresso", "xp_versao"]:
		d.erase(k)
	d["xp"] = 16500  # nível 10 na tabela velha
	d["maestria"] = {"x_burger": 14, "x_salada": 3}
	d["contadores"] = {"atendidos": 900, "metas": 30, "louca_lavada": 120}
	d["reputacao"] = 4.4
	var e: Dictionary = d["imperio"]["unidades"][id]["estado"]
	for k in ["xp", "nivel", "progresso"]:
		e.erase(k)
	d["imperio"]["unidades"][id]["xp"] = 200
	Jogo.de_dict(d)
	checar(Jogo.nivel == 10 and Jogo.xp >= Jogo.xp_do_nivel(10) and Jogo.xp < Jogo.xp_do_nivel(11), "o save antigo continua no nível 10, já na tabela nova (%d XP)" % Jogo.xp)
	checar(Progressao.conta("atendidos") == 900 and Progressao.conta("metas") == 30 and Progressao.valor_da_meta("variedade") == 2.0, "o que já fez conta pras metas")
	checar(is_equal_approx(Jogo.reputacao, 4.4), "a reputação fica como estava")
	checar(Imperio.nivel_unidade(id) > 1 and Imperio.nivel_unidade(id) < 10, "a filial ganha um nível pelo que já atendeu (%d)" % Imperio.nivel_unidade(id))
	checar(Progressao.nivel_rede() == 10 and Progressao.nivel_da_casa() == 10, "nada que estava aberto fecha")
	var xp := Jogo.xp
	checar(_deu(func(): Progressao.serviu("x_burger")) == 0 and _deu(Progressao.conferir_obra) == 0, "receita e móveis antigos não pagam de novo")
	var de_novo: Dictionary = JSON.parse_string(JSON.stringify(Jogo.para_dict()))
	Jogo.de_dict(de_novo)
	checar(Jogo.xp == xp and Jogo.nivel == 10, "e a conversão acontece uma vez só")
	d["xp"] = 90000
	d["xp_versao"] = 1
	Jogo.de_dict(d)
	checar(Jogo.nivel == 15, "quem estava no máximo antigo fica no 15, com dez níveis novos pela frente")


## Os desbloqueios mudaram de lugar na 0.11.0: em qualquer nível de antes, tudo o que estava aberto continua, e o resto segue a tabela nova.
func _nada_se_perde() -> void:
	var velho := Dados.niveis_antigos
	for ramo: String in ["lanchonete", "esportes", "tecnologia", "geek", "roupas", "correios"]:
		for n in [1, 4, 7, 10, 15]:
			_zerar(ramo)
			Jogo.nivel = n
			Jogo.xp = Jogo.xp_do_nivel(n)
			var d: Dictionary = JSON.parse_string(JSON.stringify(Jogo.para_dict()))
			d["xp_versao"] = 2
			d["extras"].erase("antes")
			Jogo.de_dict(d)
			Jogo.de_dict(JSON.parse_string(JSON.stringify(Jogo.para_dict())))  # e continua assim depois de salvar de novo
			var catalogo: int = n + int(velho["negocios"][ramo]) - 1
			var perdeu := []
			var ganhou := []
			var ver := func(tipo: String, id: String, limite: int, aberto: bool, novo: int, tenho: int) -> void:
				var antes := int(velho[tipo].get(id, 1)) <= limite
				if antes and not aberto:
					perdeu.append(tipo + "/" + id)
				if not antes and aberto and novo > tenho:
					ganhou.append(tipo + "/" + id)
			for i: String in velho["ingredientes"]:
				ver.call("ingredientes", i, n, Jogo.nivel >= Jogo.nivel_item("ingrediente", i), int(Dados.progressao["ingredientes"][i]["nivel"]), n)
			for i: String in velho["equipamentos"]:
				ver.call("equipamentos", i, n, Jogo.nivel >= Jogo.nivel_item("equipamento", i), int(Dados.progressao["equipamentos"][i]["nivel"]), n)
			for i: String in velho["sistemas"]:
				ver.call("sistemas", i, n, Imperio.liberado(i), int(Imperio.cfg()["sistemas"][i]), n)
			for i: String in velho["portes"]:
				ver.call("portes", i, n, Jogo.nivel >= Imperio.nivel_do_porte(i), int(Imperio.porte(i)["nivel"]), n)
			for i: String in velho["funcoes"]:
				ver.call("funcoes", i, n, AppEquipe._trava(i) == "", int(Dados.cfg("nivel_funcao")[i]), n)
			for c: Dictionary in Dados.progressao["chapeus"]:
				ver.call("chapeus", str(c["id"]), n, Jogo.chapeus_liberados().has(c["id"]), int(c["nivel"]), n)
			for m: Dictionary in Obra.missoes():
				ver.call("obras", str(m["id"]), n, not Obra.trancada(m), int(m["nivel"]), n)
			for i: String in velho["moveis"]:
				var dela := Dados.peca(i).has("ramos")
				if Dados.peca(i).has("precisa_obra"):  # escada e elevador seguem a obra e o sistema, já conferidos
					continue
				if not dela or (Dados.peca(i)["ramos"] as Array).has(ramo):
					ver.call("moveis", i, catalogo if dela else n, Jogo.movel_liberado(i), int(Dados.progressao["moveis"][i]), Jogo.nivel_aqui() if dela else n)
			if ramo != "lanchonete":
				for s: String in velho["setores_" + ramo]:
					ver.call("setores_" + ramo, s, catalogo, Mercadoria.motivo_setor(s) != "nivel", int(Mercadoria.setor(s)["nivel"]), Jogo.nivel_aqui())
				for p: String in velho["produtos_" + ramo]:
					ver.call("produtos_" + ramo, p, catalogo, Jogo.nivel_aqui() >= Mercadoria.nivel_do_produto(p), int(Mercadoria.produto(p)["nivel"]), Jogo.nivel_aqui())
				for f: String in velho["fornecedores_" + ramo]:
					ver.call("fornecedores_" + ramo, f, catalogo, Fornecedores.liberado(f), int(Fornecedores.de(f)["nivel"]), Jogo.nivel_aqui())
			if ramo == "correios":
				for r: String in Correio.destinos():
					ver.call("correio", r, catalogo, Jogo.nivel_aqui() >= Correio.nivel(Correio.destinos()[r]), int(Correio.destinos()[r]["nivel"]), Jogo.nivel_aqui())
				for m: String in Correio.cfg()["equipamentos"]:
					ver.call("correio", m, catalogo, Jogo.nivel_aqui() >= Correio.nivel(Correio.cfg()["equipamentos"][m]), int(Correio.cfg()["equipamentos"][m]["nivel"]), Jogo.nivel_aqui())
			var vagas := 0
			for k: String in velho["max_filiais"]:
				vagas = maxi(vagas, int(velho["max_filiais"][k]) if n >= int(k) else 0)
			checar(perdeu.is_empty() and ganhou.is_empty() and Imperio.max_filiais() >= vagas, "%s no nível %d: nada se perde e nada vem de graça (%d filiais) %s %s" % [ramo, n, Imperio.max_filiais(), perdeu.slice(0, 5), ganhou.slice(0, 5)])
	# duas casas: a filial grande e o piso de cada uma
	_zerar()
	Jogo.dinheiro = 999999.0
	Jogo.nivel = 11
	var id := _abrir_filial("tec_mega" if Jogo.nivel >= int(Imperio.porte("tec_mega")["nivel"]) else "tec_bairro")
	Imperio.unidade(id)["porte"] = "tec_mega"  # como era: a megaloja abria no 9
	var d: Dictionary = JSON.parse_string(JSON.stringify(Jogo.para_dict()))
	d["xp_versao"] = 2
	d["extras"].erase("antes")
	Jogo.de_dict(d)
	checar(Progressao.antes_no_ramo("tecnologia") == 9 and Progressao.antes_no_ramo("geek") == 0, "a megaloja guarda o catálogo do nível 9 dela")
	checar(not Obra.trancada(Obra.missoes()[-1]), "a cobertura que a matriz já podia fazer continua")
	Imperio.trocar(id)
	checar(Mercadoria.motivo_setor("placas") != "nivel" and Obra.trancada(Obra.missoes()[-1]), "e a loja nova segue com o que era dela")
	Imperio.trocar(Imperio.MATRIZ)
	_zerar()
	checar(not Jogo.extras.has("antes") and Jogo.situacao("ingrediente", "ovo") == "bloqueado", "jogo novo não herda nada disso")


## As quatro abas, no PC e no celular: tudo dentro da tela, sem texto cortado, e tocar no quadro abre.
func _telas() -> void:
	var loja := await nova_loja("lanchonete", 12)
	Progressao.ganhar("prato", 5, "", 12.0)
	Progressao.ganhar("sujeira", 5)
	Jogo.fechar_dia(Jogo.calcular_balanco())
	Progressao.ganhar("prato", 5, "", 12.0)
	for toque in [0, 1]:
		Jogo.controles_toque = toque
		get_window().size = Vector2i(1280, 720) if toque == 0 else Vector2i(1560, 720)
		loja.hud.mostrar_controles(true)
		await esperar(0.1)
		for lingua in ["pt", "en", "es"]:
			Dados.definir_idioma(lingua, false)
			for p: String in AppEvolucao.PARTES:
				var t := TelaEvolucao.abrir(loja, p)
				await esperar(0.35)
				var tela := get_viewport().get_visible_rect().size
				var r := t.painel.get_global_rect()
				checar(r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= tela.x + 1.0 and r.end.y <= tela.y + 1.0, "%s, %s, %s: cabe na tela" % ["celular" if toque else "PC", lingua, p])
				var ruins := []
				for l: Label in t.find_children("*", "Label", true, false):
					if l.is_visible_in_tree() and (l.text.begins_with("evo_") or l.text.contains("{")):
						ruins.append(l.text)
				for b: Button in t.find_children("*", "Button", true, false):
					if b.is_visible_in_tree() and b.text != "" and b.size.y * t._ancora.scale.y < 40.0:
						ruins.append("botão baixo: " + b.text)
				if not ruins.is_empty():
					checar(false, "%s %s: textos e botões %s" % [lingua, p, ruins])
				loja.fechar_tela()
		Dados.definir_idioma("pt", false)
	var q := loja.hud.get_node("Estado") as Control
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	q.gui_input.emit(e)
	await esperar(0.1)
	checar(loja._tela_aberta is TelaEvolucao, "tocar no quadro do nível abre a Evolução")
	loja.fechar_tela()
	var k := InputEventAction.new()
	k.action = "evolucao"
	k.pressed = true
	loja._unhandled_input(k)
	await esperar(0.1)
	checar(loja._tela_aberta is TelaEvolucao, "a tecla N também")
	loja.fechar_tela()
	Jogo.controles_toque = -1


func _nivel_na_tela() -> void:
	var loja := await nova_loja("lanchonete", 1)
	Jogo.xp = 0
	Jogo.nivel = 1
	var g: GanhoXp = loja.hud._ganho
	Progressao.ganhar("prato", 1, "", 10.0)
	await esperar(0.05)
	checar(g.visible and g._texto.text.contains("+10 XP"), "o ganho aparece do lado da barra: " + g._texto.text)
	Progressao.ganhar("louca", 2)
	await esperar(0.05)
	checar(g._texto.text.contains("+%d XP" % (10 + 2 * int(Progressao.atividade("louca")["xp"]))), "ganhos seguidos somam na mesma etiqueta: " + g._texto.text)
	checar(g.mouse_filter == Control.MOUSE_FILTER_IGNORE, "e ela não atrapalha o toque")
	checar(await ate(func(): return not g.visible, 4.0), "some sozinha")
	Progressao.avulso(2000)
	checar(await ate(func(): return is_instance_valid(loja.hud.cartao_nivel), 9.0), "depois da vinheta vem o cartão do nível")
	var c := loja.hud.cartao_nivel
	await esperar(0.4)
	var tela := get_viewport().get_visible_rect().size
	checar(c.ate == 3 and Rect2(Vector2.ZERO, tela).encloses(c.get_global_rect()) and c.size.y < 220.0, "um cartão só pros dois níveis, inteiro na tela (%s)" % c.size)
	checar(not loja.jogador.bloqueado and not get_tree().paused, "sem travar o jogo")
	checar(not CartaoNivel.novidades(1, 3).is_empty(), "com o que ganhou: %s" % ", ".join(CartaoNivel.novidades(1, 3).slice(0, 4)))
	checar(await ate(func(): return not is_instance_valid(loja.hud.cartao_nivel), 10.0), "e sai sozinho")
	checar(loja.fachada == null or loja.fachada.nivel == 3, "a medalha da fachada mostra o nível novo")


## Uma carreira curta por perfil no motor de verdade: todo mundo evolui, ninguém dispara e ninguém fica pra trás.
func _ritmo_e_perfis() -> void:
	var s: Node = load("res://tests/simular_progressao.gd").new()
	s.set_script(load("res://tests/simular_progressao.gd"))
	var fim := {}
	for p in ["misto", "cozinha", "limpeza", "administracao", "construcao", "exploracao"]:
		s.preparar()
		s._carreira(p, s.PERFIS[p], 20.0, true)
		fim[p] = Jogo.nivel
	s.free()
	print("    nível com 20 h: ", fim)
	checar(fim.values().all(func(n): return n >= 14 and n <= 20), "com 20 h de jogo todo perfil está entre o 14 e o 20")
	checar(fim.values().max() - fim.values().min() <= 4, "a distância entre os jeitos de jogar é pequena")
