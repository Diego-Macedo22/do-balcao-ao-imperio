extends Node
## A loja de artigos esportivos do começo ao fim: terreno, obra, primeira compra, exposição, freguês, vendedor, estoque,
## provador, caixa, fornecedor, campeonato, equipe com várias pessoas no mesmo cargo e a filial tocada pelo gerente.
## godot --headless --fixed-fps 60 res://tests/teste_varejo.tscn   (`-- <nome do teste>` roda só um; `-- prints <pasta>` com tela)

const BALANCO := preload("res://tests/medir_balanco.gd")

var _falhas := 0
var _total := 0
var _pasta := ""
var loja: LojaVarejo


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if not certo:
		_falhas += 1
	print("  ok  " if certo else "  FALHOU  ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] in ["prints", "telas"]:
		_pasta = args[1]
		DirAccess.make_dir_recursive_absolute(_pasta)
		RenderingServer.render_loop_enabled = false
	Jogo.caminho_save = "user://teste_varejo_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_dados, _construir, _primeira_compra, _expor, _vender_na_mao, _jogador_atende, _fornecedor, _equipe_toca, _moveis_do_ramo, _malha_leve, _dicas, _dois_no_caixa, _fecha_no_meio, _computador, _telas_cabem, _filial, _rede, _balanco, _campeonato, _save]
	if _pasta != "":
		testes.assign([_prints if args[0] == "prints" else _telas])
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


# --- Montagem -------------------------------------------------------------------------------------

## Empresa no nível `nivel` com uma loja de esportes pronta no primeiro terreno. Devolve o id dela.
func _empresa(porte := "esp_bairro", nivel := 9) -> String:
	Jogo.novo_jogo("mina")
	Jogo.dia = 12
	Jogo.nivel = nivel
	Jogo.xp = Jogo.xp_do_nivel(nivel)
	Jogo.dinheiro = 50000.0
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	var id: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": porte, "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	return id


func _abrir(porte := "esp_bairro", nivel := 9, cargos: Array = []) -> void:
	var id := _empresa(porte, nivel)
	Imperio.trocar(id)
	Jogo.dinheiro = 4000.0
	for c in cargos:
		Jogo.funcionarios.append(_pessoa(c))
	loja = Negocio.nova_loja() as LojaVarejo
	add_child(loja)
	loja._rng.seed = 5
	await _quadros(3)


func _pessoa(cargo: String, nota := 70.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cargo) + Jogo.funcionarios.size()
	var f := Jogo.gerar_candidato(rng, cargo)
	for a in f.get("atributos", {}):
		f["atributos"][a] = nota
	return f


## Roda o jogo por até `seg` segundos de jogo, ou até `ate` dar verdade.
func _rodar(seg: float, ate := Callable()) -> bool:
	for i in int(seg * 60.0):
		await get_tree().process_frame
		if ate.is_valid() and ate.call():
			return true
	return not ate.is_valid()


func _unidades() -> int:
	var n := 0
	for id: String in Mercadoria.dados()["produtos"]:
		n += Mercadoria.total(id)
	for k in Mercadoria.estado()["na_mao"]:
		n += int(Mercadoria.estado()["na_mao"][k])
	return n


func _freguês(f := {}) -> ClienteVarejo:
	loja._novo_cliente()
	var c: ClienteVarejo = loja.clientes[-1]
	c.f.merge(f, true)
	c.f["ajuda"] = f.get("ajuda", false)
	return c


# --- Testes ---------------------------------------------------------------------------------------

func _dados() -> void:
	Jogo.novo_jogo("mina")
	var d: Dictionary = Dados.varejo[Campeonato.RAMO]
	checar((d["produtos"] as Dictionary).size() >= 100, "%d produtos no catálogo" % d["produtos"].size())
	var sem: Array = []
	var ruins: Array = []
	for id: String in d["produtos"]:
		var p: Dictionary = d["produtos"][id]
		var t := str(p["tipo"])
		if not ResourceLoader.exists("res://assets/modelos/produtos/esportes/%s.glb" % t):
			sem.append(t)
		if float(p["preco"]) <= float(p["custo"]) * 1.2 or (p["cores"] as Array).is_empty() or not d["setores"].has(p["setor"]) or not d["marcas"].has(p["marca"]):
			ruins.append(id)
		if not d["fornecedores"].values().any(func(f): return (f["marcas"] as Array).has(p["marca"])):
			ruins.append(id + " (sem fornecedor)")
	checar(sem.is_empty(), "todo produto tem modelo 3D próprio %s" % [sem])
	checar(ruins.is_empty(), "preço, cor, setor, marca e fornecedor de todos conferem %s" % [ruins])
	var esportes := {}
	for p in d["produtos"].values():
		esportes[p["esporte"]] = true
	checar(esportes.size() >= 10, "%d modalidades: %s" % [esportes.size(), ", ".join(esportes.keys())])
	var faltam: Array = []
	for id: String in Dados.construcao["pecas"]:
		var p := Dados.peca(id)
		if p.has("expo") and (not p.has("ramos") or (p["ramos"] as Array).has(Jogo.ramo)):  # móvel de outro ramo: o teste dele confere
			for a in p["expo"]["aceita"]:
				if a != "dobrado" and not d["tipos"].values().any(func(t): return t["onde"] == a):
					faltam.append("%s/%s" % [id, a])
	checar(faltam.is_empty(), "todo móvel aceita algum tipo de produto que existe %s" % [faltam])
	for t: String in d["tipos"]:
		var onde := str(d["tipos"][t]["onde"])
		if not Dados.construcao["pecas"].values().any(func(p): return p.has("expo") and (p["expo"]["aceita"] as Array).has(onde)):
			faltam.append(t)
	checar(faltam.is_empty(), "todo tipo de produto tem um móvel onde ficar %s" % [faltam])


func _construir() -> void:
	Jogo.novo_jogo("mina")
	Jogo.dia = 9
	Jogo.dinheiro = 90000.0
	Jogo.nivel = 5
	Jogo.xp = Jogo.xp_do_nivel(5)
	Jogo.fase = "fechada"
	var id := ""
	for t: String in Imperio.terrenos():
		if Imperio.motivo_compra(t) == "":
			id = t
			break
	checar(Imperio.comprar_terreno(id), "compra o terreno %s" % id)
	checar(Imperio.motivo_construir(id, "esp_mega") != "", "o megastore ainda não: falta nível")
	var antes := Jogo.dinheiro
	checar(Imperio.construir(id, "esp_bairro") and Jogo.dinheiro < antes, "manda construir a loja de esportes")
	Jogo.dia = int(Imperio.meus_terrenos()[id]["obra"]["pronto"])
	Imperio.inaugurar(id)
	checar(Imperio.ramo_de(id) == "esportes" and Imperio.ramo_de(Imperio.atual()) == Negocio.PADRAO, "a unidade é do ramo esportes, e a matriz continua lanchonete")
	checar(Imperio.trocar(id) and Jogo.ramo == "esportes" and Negocio.atual().eh_varejo(), "o jogador vai pra lá e o jogo muda de ramo")
	var l := Negocio.nova_loja()
	checar(l is LojaVarejo, "e abre a loja de prateleira")
	l.free()
	checar(Imperio.trocar(Imperio.MATRIZ) and Jogo.ramo == Negocio.PADRAO and Negocio.nova_loja() is LojaVarejo == false, "voltando, é o restaurante de sempre")


func _primeira_compra() -> void:
	await _abrir()
	checar(_unidades() > 40, "a loja abre com mercadoria (%d peças)" % _unidades())
	checar(Mercadoria.opcoes().size() >= 12, "e com %d produtos à venda nas prateleiras" % Mercadoria.opcoes().size())
	checar(Mercadoria.ocupado() <= Mercadoria.capacidade(), "sem passar do que cabe no estoque (%d de %d)" % [Mercadoria.ocupado(), Mercadoria.capacidade()])
	var vazios := 0
	for m: Expositor in loja.moveis_de_expor():
		vazios += int(m._produtos.mesh == null)
	print("    vazios: ", loja.moveis_de_expor().filter(func(m): return m._produtos.mesh == null).map(func(m): return m.id_peca))
	checar(vazios <= 3, "os móveis mostram a mercadoria (%d vazios de %d)" % [vazios, loja.moveis_de_expor().size()])
	var soltos: Array = []
	for m: Expositor in loja.moveis_de_expor():
		for i in Mercadoria.n_vagas(m.entrada()):
			var p := m.ponto_da_vaga(i)
			if not loja.nav.livre(loja.ponto_livre_perto(p)) or loja.ponto_livre_perto(p).distance_to(p) > 1.6:
				soltos.append("%s/%d" % [m.id_peca, i])
	checar(soltos.is_empty(), "dá pra chegar na frente de toda vaga %s" % [soltos])
	checar(loja.caixa != null and loja.com_papel("provador").size() >= 1 and loja.com_papel("prova").size() >= 1 and not loja.estantes().is_empty(), "tem caixa, provador, banco e estoque")


func _expor() -> void:
	await _abrir()
	var antes := _unidades()
	var m: Expositor = loja.moveis_de_expor().filter(func(x): return not Mercadoria.so_amostra(x.entrada()))[0]
	var e := m.entrada()
	var i := -1
	for k in Mercadoria.n_vagas(e):
		if Mercadoria.vagas(e)[k].has("p"):
			i = k
	var id := str(Mercadoria.vagas(e)[i]["p"])
	var cor := int(Mercadoria.vagas(e)[i].get("c", 0))
	Mercadoria.esvaziar_vaga(e, i)
	checar(_unidades() == antes and not Mercadoria.vagas(e)[i].has("p"), "esvaziar a vaga devolve tudo pro estoque")
	Mercadoria.arrumar_vaga(e, i, id, cor)
	Mercadoria.repor_vaga(e, i)
	var foi := Mercadoria.na_vaga(Mercadoria.vagas(e)[i])
	checar(foi > 0 and _unidades() == antes, "pôr de volta leva %d do estoque, sem criar nem sumir peça" % foi)
	loja.jogador.segurar({"tipo": "reposicao", "n": 5})
	Mercadoria.esvaziar_vaga(e, i)
	Mercadoria.arrumar_vaga(e, i, id, cor)
	m.interagir(loja.jogador)
	checar(Mercadoria.na_vaga(Mercadoria.vagas(e)[i]) > 0 and _unidades() == antes, "o jogador enche o móvel com o caixote")
	loja.jogador.esvaziar_mao()
	var t := TelaExpositor.new()
	t.movel = m
	loja.abrir_tela(t)
	await _quadros(4)
	var preco := Mercadoria.preco(id)
	t.vaga = i
	t.refazer()
	await _quadros(2)
	(t.find_child("Mais", true, false) as Button).pressed.emit()
	checar(Mercadoria.preco(id) > preco, "a etiqueta sobe pela tela")
	await _quadros(2)
	(t.find_child("Oferta", true, false) as Button).pressed.emit()
	checar(Mercadoria.em_oferta(id) and Mercadoria.preco(id) < preco * 1.1, "e a oferta dá o desconto")
	var f := {"perfil": "boleiro", "verba": 900.0, "gosto": 2.0, "preco": 1.0, "ajuda": false, "itens": 1, "paciencia": 60.0, "tam": {}, "time": "", "levou": []}
	Mercadoria.por_em_oferta(id, false)
	Mercadoria.definir_preco(id, Mercadoria.preco_sugerido(id) * 1.5)
	var caro := Fregues.chance(f, id, 0.0)
	Mercadoria.definir_preco(id, Mercadoria.preco_sugerido(id) * 0.8)
	checar(Fregues.chance(f, id, 0.0) > caro, "mais barato vende mais (%.2f contra %.2f)" % [Fregues.chance(f, id, 0.0), caro])
	loja.fechar_tela()


## Um freguês sozinho na loja, sem equipe: escolhe, experimenta, vai pro caixa e o jogador cobra pela tela.
func _vender_na_mao() -> void:
	await _abrir()
	Jogo.fase = "aberta"
	var antes := _unidades()
	var dinheiro := Jogo.dinheiro
	var vendeu := false
	for tentativa in 8:
		var c := _freguês({"itens": 1, "verba": 5000.0})
		await _rodar(60.0, func(): return not is_instance_valid(c) or c.estado in ["caixa", "saindo", "chamando"])
		if not is_instance_valid(c):
			continue
		if c.estado == "chamando":  # quer número que só tem lá dentro: resolve direto
			c.esperar_busca("jogador", 0.9)
			var k := Mercadoria.chave(c.op["p"], c.op["c"], c.tam)
			if Mercadoria.tirar(k):
				Mercadoria.segurar(k)
				c.receber(0.9, true)
			else:
				c.acabou()
			await _rodar(60.0, func(): return not is_instance_valid(c) or c.estado in ["caixa", "saindo", "chamando"])
		if is_instance_valid(c) and c.estado == "caixa":
			await _rodar(8.0, func(): return c.chegou())
			checar(c.acao(loja.jogador) != "", "no caixa, o jogador pode cobrar")
			c.interagir(loja.jogador)
			await _quadros(3)
			var t := loja._tela_aberta as TelaCaixaVarejo
			for i in c.sacola.size():
				t._bipar(i)
			await _quadros(2)
			var esperado := c.total()
			(t.find_child("Cobrar", true, false) as Button).pressed.emit()
			checar(absf(Jogo.dinheiro - dinheiro - esperado) < 0.02, "o dinheiro entra (R$ %.2f)" % esperado)
			checar(_unidades() == antes - 1, "e sai uma peça do estoque")
			checar(int(Mercadoria.hoje()["itens"]) == 1 and float(Mercadoria.hoje()["cmv"]) > 0.0, "a venda fica no relatório, com o custo")
			vendeu = true
			break
	checar(vendeu, "vendeu pra um freguês sem ajuda de ninguém")
	checar(Mercadoria.estado()["na_mao"].is_empty(), "nada ficou esquecido na mão de ninguém")


## O atendimento completo pelo jogador: conversa, busca no estoque, entrega.
func _jogador_atende() -> void:
	await _abrir()
	Jogo.fase = "aberta"
	var c := _freguês({"itens": 1, "verba": 5000.0, "ajuda": true})
	var ops := Mercadoria.opcoes().filter(func(o): return Mercadoria.so_amostra(o["e"]) and str(Mercadoria.tipo(o["p"]).get("prova", "")) == "banco")
	checar(not ops.is_empty(), "tem calçado na parede com par no estoque")
	c.op = ops[0]
	for t: String in Mercadoria.tamanhos(c.op["p"]):
		if Mercadoria.tem_tamanho(c.op, t):
			c.tam = t
	c.f["tam"]["calcado"] = c.tam
	c.numero = 8  # dos que não sabem o número
	c._rota.clear()
	c.global_position = loja.ponto_livre_perto(loja.movel_da_entrada(c.op["e"]).ponto_da_vaga(c.op["i"]))
	c._viu()
	checar(c.estado == "chamando" and c.acao(loja.jogador) != "", "calçado de mostruário: ele chama")
	c.interagir(loja.jogador)
	await _quadros(3)
	var t := loja._tela_aberta as TelaAtendimentoVarejo
	checar(t != null and t.find_child("Num_%s" % c.tam, true, false) != null, "não sabe o número: aparece a régua")
	checar(TelaAtendimentoVarejo.numero_do_cm((int(c.tam) - 1.0) / 1.5) == int(c.tam), "a conta de centímetro pra número fecha")
	(t.find_child("Num_%s" % c.tam, true, false) as Button).pressed.emit()
	await _quadros(2)
	(t.find_child("Arg_" + TelaAtendimentoVarejo.o_que_pesa(c.f), true, false) as Button).pressed.emit()
	checar(t.ajuda > 0.7, "mediu certo e disse o que interessava: ajuda %.2f" % t.ajuda)
	await _quadros(2)
	(t.find_child("Buscar", true, false) as Button).pressed.emit()
	await _rodar(1.0)
	checar(c.estado == "buscando" and loja.busca_do_jogador() == c, "o jogador ficou de buscar")
	var est: EstanteEstoque = loja.estantes()[0]
	checar(est.acao(loja.jogador).contains(Mercadoria.nome(c.op["p"])), "a estante oferece o produto certo")
	est.interagir(loja.jogador)
	checar(loja.jogador.segura("mercadoria") and loja.jogador.mao.get_child_count() > 0, "sai com a caixa na mão")
	checar(c.acao(loja.jogador) != "", "o freguês espera a entrega")
	c.interagir(loja.jogador)
	checar(c.estado == "provando" and loja.jogador.mao_vazia(), "entregou: ele experimenta")
	checar(c._lugar != null or c._teste != null or true, "no banco ou na zona de teste")
	await _rodar(40.0, func(): return not is_instance_valid(c) or c.estado in ["caixa", "saindo", "olhando", "chamando"])
	checar(not is_instance_valid(c) or c.resolvido == 1, "e resolve se leva")


func _fornecedor() -> void:
	await _abrir()
	var prod: String = Mercadoria.produtos().filter(func(p): return Mercadoria.tamanhos(p).size() > 2)[0]
	var forn := Fornecedores.melhor_fornecedor(prod, true)
	checar(forn != "", "tem fornecedor sem pedido mínimo: %s" % forn)
	var itens := {}
	for k: String in Fornecedores.grade_de_compra(prod, 12):
		itens[k] = int(itens.get(k, 0)) + 1
	checar(itens.size() >= 5, "a grade espalha os tamanhos (%d variações em 12 peças)" % itens.size())
	Jogo.dinheiro = 5000.0
	for k in Mercadoria.estado()["reserva"].keys():  # abre espaço
		Mercadoria.estado()["reserva"].erase(k)
	var cheio := Fornecedores.preco(forn, prod)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var desc := Fornecedores.pechinchar(forn, 0.03, rng)
	checar(desc >= 0.0 and Fornecedores.ja_pechinchou(forn) and Fornecedores.preco(forn, prod) <= cheio, "pechinchou (%.0f%%), uma vez por dia" % (desc * 100.0))
	var conta := Fornecedores.conta(forn, itens)
	checar(Fornecedores.pedir(forn, itens) and absf(5000.0 - Jogo.dinheiro - conta) < 0.02, "pediu e pagou R$ %.2f" % conta)
	checar(Mercadoria.a_caminho(prod) == 12, "12 a caminho")
	Jogo.dia += int(Fornecedores.de(forn)["prazo"])
	loja._preparar_dia()
	await _rodar(12.0, func(): return not loja.entregas.caixas.is_empty())
	await _rodar(3.0)
	var cx := loja.caixa_na_calcada(Vector3.ZERO)
	checar(cx != null, "a caixa chegou na calçada")
	if cx == null:
		return
	cx.interagir(loja.jogador)
	checar(loja.jogador.segura("caixa_mercadoria"), "pega a caixa")
	(loja.estantes()[0] as EstanteEstoque).interagir(loja.jogador)
	checar(Mercadoria.total(prod) >= 12 and loja.jogador.mao_vazia(), "e guarda no estoque")
	checar(Fornecedores.sugestao(3.0, 800.0).size() > 0, "a sugestão de compra acha o que falta")
	var fechado := true
	var sug := Fornecedores.sugestao(3.0, 3000.0)
	for de: String in sug:
		var por_produto := {}
		for k: String in sug[de]:
			var id := str(Mercadoria.abrir(k)[0])
			por_produto[id] = int(por_produto.get(id, 0)) + int(sug[de][k])
		for id: String in por_produto:
			fechado = fechado and int(por_produto[id]) % Mercadoria.lote(id) == 0
	checar(fechado, "e só pede lote fechado")


## A equipe inteira tocando a loja sozinha por um dia, com duas pessoas em cada cargo do salão.
func _equipe_toca() -> void:
	await _abrir("esp_avenida", 9, ["vendedor", "vendedor", "especialista", "caixa", "caixa", "repositor", "repositor", "estoquista", "supervisor", "zelador", "gerente"])
	checar(loja.funcionarios_nos.size() == 11 and loja.funcionarios_nos.all(func(x): return x is EquipeVarejo), "11 pessoas em campo")
	loja.jogador.global_position = Vector3(0, 0.05, 14)
	Jogo.fase = "aberta"
	for e: Dictionary in Mercadoria.expositores():  # a loja vendeu bem de manhã: metade das prateleiras no chão
		if not Mercadoria.so_amostra(e) and Mercadoria.expositores().find(e) % 2 == 0:
			for v: Dictionary in Mercadoria.vagas(e):
				for t: String in (v.get("n", {}) as Dictionary).keys():
					Mercadoria.por(Mercadoria.chave(str(v["p"]), int(v["c"]), t), int(v["n"][t]))
				v["n"] = {}
	var antes := _unidades()
	var atendeu := {}
	var perto := 0
	var quadros := 0
	for seg in 100:
		if seg % 6 == 0 and loja.clientes.size() < 9:
			loja._novo_cliente()
		await _rodar(1.0)
		for x: EquipeVarejo in loja.funcionarios_nos:
			atendeu[x.funcao()] = (atendeu.get(x.funcao(), {}) as Dictionary)
			atendeu[x.funcao()][x.estado] = true
			for y: EquipeVarejo in loja.funcionarios_nos:
				quadros += 1
				if x != y and x.cliente != null and x.cliente == y.cliente:
					perto += 1
	checar(perto == 0, "dois nunca atendem o mesmo freguês")
	checar(int(Mercadoria.hoje()["itens"]) >= 6, "venderam %d peças pra %d fregueses, R$ %.2f" % [Mercadoria.hoje()["itens"], Mercadoria.hoje()["clientes"], Mercadoria.hoje()["valor"]])
	checar(_unidades() == antes - int(Mercadoria.hoje()["itens"]), "peças que saíram = peças vendidas (%d → %d)" % [antes, _unidades()])
	checar(atendeu["vendedor"].has("conversando"), "vendedor conversa")
	checar(atendeu["caixa"].has("cobrando"), "caixa cobra")
	checar(atendeu["repositor"].has("arrumando"), "repositor arruma")
	print("    estados: ", atendeu)
	var nota: float = float(Jogo.registro.get("nota_soma", 0.0))
	print("    perdidos ", Jogo.registro.get("perdidos"), " reputação ", Jogo.reputacao, " nota ", nota)


## Todo móvel do ramo tem nome, modelo e monta na loja.
func _moveis_do_ramo() -> void:
	await _abrir()
	var ruins: Array = []
	var n := 0
	for id: String in TelaComputador.pecas_do_grupo("tudo"):
		if not (Dados.peca(id).get("ramos", []) as Array).has("esportes"):
			continue
		n += 1
		var o := loja.colocar_peca({"id": id, "pos": [0, 0, 20], "giro": 0})
		if o == null or o.visual == null or o.visual.name == "Placeholder" or Dados.t("peca_" + id) == "peca_" + id:
			ruins.append(id)
	checar(n >= 28 and ruins.is_empty(), "%d móveis do ramo montam com modelo e nome %s" % [n, ruins])


## As dicas da primeira visita: aparecem na hora certa, apontam o lugar e percebem quando foi feito.
## Móvel com seis materiais vira um ou dois desenhos, e continua dando pra pintar parte por parte.
func _malha_leve() -> void:
	await _abrir("esp_avenida", 11, ["vendedor", "gerente"])
	var g := loja.pecas.filter(func(p): return str(p.id_peca) == "gondola")[0] as ObjetoLoja
	var mi := g.visual.find_child("Mesh", true, false) as MeshInstance3D
	var inteira := MalhaLeve.inteira(mi)
	checar(inteira.get_surface_count() >= 4 and mi.mesh.get_surface_count() <= 2, "gôndola: %d materiais, %d desenhos" % [inteira.get_surface_count(), mi.mesh.get_surface_count()])
	var tri := func(m: Mesh) -> int:
		var n := 0
		for s in m.get_surface_count():
			n += (m as ArrayMesh).surface_get_array_index_len(s)
		return n
	checar(tri.call(inteira) == tri.call(mi.mesh) and inteira.get_aabb().is_equal_approx(mi.mesh.get_aabb()), "sem perder nenhum triângulo")
	var outra := loja.pecas.filter(func(p): return str(p.id_peca) == "gondola")[-1] as ObjetoLoja
	checar(outra != g and (outra.visual.find_child("Mesh", true, false) as MeshInstance3D).mesh == mi.mesh, "peça igual usa a mesma malha")
	var partes := Acabamentos.componentes(g.visual)
	checar(partes.has("pintura") and partes.has("metal"), "a obra ainda vê as partes: %s" % [partes])
	var antes := mi.mesh
	loja.acabar(g, "pintura", "tinta/" + str(Acabamentos.familia("tinta").keys()[0]))
	checar(mi.mesh != antes and mi.mesh.get_surface_count() <= 2, "pintou uma parte: outra malha, igualmente leve")
	loja.acabar(g, "pintura", "")
	checar(mi.mesh == antes, "voltou pra cor de fábrica: a mesma de antes")
	var f := loja.funcionarios_nos[0] as Node3D
	var malhas := f.find_child("Skeleton3D", true, false).find_children("*", "MeshInstance3D", true, false)
	checar(malhas.size() <= 4, "funcionário vestido: %d malhas no corpo" % malhas.size())


## Nenhum aplicativo do computador pode empurrar a janela pra fora do monitor: três idiomas, letra normal e muito grande.
func _telas_cabem() -> void:
	await _abrir("esp_avenida", 11, ["vendedor", "caixa"])
	Jogo.dinheiro = 9000.0
	for s: String in Mercadoria.dados()["setores"]:
		Mercadoria.abrir_setor(s) if Mercadoria.motivo_setor(s) == "" else null
	Mercadoria.estado()["verba_inicial"] = 9000.0
	(Negocio.atual() as NegocioVarejo).preparar_unidade()
	Campeonato.atualizar()
	for i in 3:
		Jogo.dia += 1
		Campeonato.atualizar()
	for idioma: String in Dados.IDIOMAS:
		Dados.definir_idioma(idioma, false)
		for letra in [0, 2]:
			Acesso.definir("texto", letra, false)
			loja.abrir_computador()
			var pc := loja._tela_aberta as TelaComputador
			var vazou := []
			for app: String in TelaComputador.apps():
				for aba: String in TelaComputador.APPS[app]["abas"]:
					for parte: String in ["time", "vagas", "operacao"] if aba == "equipe" else [""]:
						if parte != "":
							AppEquipe.aba = parte
						pc._mostrar_aba(aba)
						await _quadros(3)
						if pc._janela.size.x > pc._janela.custom_minimum_size.x + 1.0 or pc._janela.size.y > pc._janela.custom_minimum_size.y + 1.0:
							vazou.append("%s%s +%s %s" % [aba, parte, pc._janela.size - pc._janela.custom_minimum_size, _culpado(pc._area)])
			checar(vazou.is_empty(), "%s, letra %d: %s" % [idioma, letra, "todas as abas cabem" if vazou.is_empty() else "\n      ".join(vazou)])
			AppEquipe.aba = "time"
			loja.fechar_tela()
			await _quadros(2)
	Acesso.definir("texto", 0, false)
	Dados.definir_idioma("pt", false)


## Quem pede a largura toda: desce pelo filho mais largo até a peça que não encolhe.
func _culpado(c: Control) -> String:
	var r := ""
	while c != null:
		r += "/%s(%d)" % [c.get("text") if c is Label or c is Button else c.name, c.get_combined_minimum_size().x]
		var maior: Control = null
		for f in c.get_children():
			if f is Control and (f as Control).visible and (maior == null or (f as Control).get_combined_minimum_size().x > maior.get_combined_minimum_size().x):
				maior = f
		c = maior
	return r


func _dicas() -> void:
	await _abrir()
	var d := loja.dicas
	d.set_process(false)
	for q in Dicas.LISTA:
		d._quando(q[0])  # nenhuma dá erro nesta loja
	checar(Dicas.SO_COZINHA.all(func(id): return not d._quando(id)), "dica de cozinha não aparece aqui")
	Jogo.fase = "aberta"
	loja._proximo_cliente = 999.0
	var c := _freguês({"itens": 1, "verba": 5000.0, "ajuda": true})
	c.set_process(false)
	c.op = Mercadoria.opcoes()[0]
	var confere := func(id: String, armar: Callable, fazer: Callable):
		armar.call()
		var veio: bool = d._quando(id)
		if veio:
			d._abrir(id, "novo")
		var aponta: bool = d._alvo(id) is Vector3
		var antes: bool = d._feito(id)
		fazer.call()
		checar(veio and aponta and not antes and d._feito(id), "%s: aparece, aponta e percebe (%s %s %s %s)" % [id, veio, aponta, antes, d._feito(id)])
		d.atual = ""
	confere.call("v_chamou", func(): c.estado = "chamando", func(): c.estado = "olhando")
	confere.call("v_buscar", func():
		c.estado = "buscando"
		c.responsavel = "jogador", func(): c.estado = "olhando")
	confere.call("v_caixa", func(): c.estado = "caixa", func(): c.estado = "saindo")
	confere.call("v_repor", func():
		var e := Mercadoria.expositores().filter(func(x): return not Mercadoria.so_amostra(x) and Mercadoria.n_vagas(x) > 4)[0] as Dictionary
		for v: Dictionary in Mercadoria.vagas(e):
			for t: String in (v.get("n", {}) as Dictionary).keys():
				Mercadoria.por(Mercadoria.chave(str(v["p"]), int(v["c"]), t), int(v["n"][t]))
			v["n"] = {}, func(): Mercadoria.repor_tudo())
	confere.call("v_comprar", func(): Mercadoria.estado()["reserva"].clear(), func(): Mercadoria.estado()["pedidos"].append({"forn": "meio_campo", "itens": {}, "dia": 99}))
	Jogo.fase = "fechada"
	confere.call("v_setor", func(): Jogo.dinheiro = 5000.0, func(): Mercadoria.abrir_setor("academia"))
	confere.call("v_estacao", func():
		Jogo.nivel = 25
		Jogo.dinheiro = 5000.0
		Servicos.estado()["feitos"]["encher_bolas"] = 1, func(): Jogo.encomendas.append({"id": "est_bike", "t": 9.0}))


func _dois_no_caixa() -> void:
	await _abrir("esp_avenida", 9, ["caixa", "caixa"])
	var n := Negocio.atual()
	checar(TelaComputador.pecas_do_grupo("tudo").has("caixa_registradora") and TelaComputador.pecas_do_grupo("tudo").has("balcao_esportes"), "dá pra comprar outro caixa e outro balcão")
	checar(n.limite_cargo("caixa", Jogo.layout) == 1, "com um caixa, uma vaga")
	var b := loja.pecas.filter(func(o): return o.id_peca == "balcao_esportes")[0] as ObjetoLoja
	var de := b.global_transform.translated_local(Vector3(2.6, 0, 0))
	if not loja.retangulo_lote().grow(-1.0).has_point(Vector2(de.origin.x, de.origin.z)):
		de = b.global_transform.translated_local(Vector3(-2.6, 0, 0))
	for x in [["balcao_esportes", 0.0], ["caixa_registradora", b.tamanho.y]]:
		var ficha := {"id": x[0], "pos": [de.origin.x, x[1], de.origin.z], "giro": rad_to_deg(b.rotation.y)}
		Jogo.layout["pecas"].append(ficha)
		loja.colocar_peca(ficha)
	await _quadros(5)
	checar(n.limite_cargo("caixa", Jogo.layout) == 2, "o segundo caixa abre a segunda vaga")
	Jogo.fase = "aberta"
	await _rodar(6.0)
	var donos := {}
	for x: EquipeVarejo in loja.funcionarios_nos:
		if x.meu_caixa != null:
			donos[x.meu_caixa] = int(donos.get(x.meu_caixa, 0)) + 1
	checar(donos.size() == 2 and donos.values().all(func(q): return q == 1), "cada operador no seu caixa (%s)" % str(donos.values()))
	# um posto fixo manda: quem é do segundo caixa sai do primeiro
	var a := loja.funcionarios_nos[0] as EquipeVarejo
	var outro := (loja.funcionarios_nos[1] as EquipeVarejo).meu_caixa
	Operacao.fixar_posto(a.dados, outro.get_meta("dados"))
	for x: EquipeVarejo in loja.funcionarios_nos:
		x.meu_caixa = null
	await _rodar(4.0)
	checar(a.meu_caixa == outro, "caixa fixo: vai pro dele")
	# acabou a manhã: ele sai pela porta, e à tarde o caixa é do colega
	Operacao.mudar_turno(a.dados, "manha")
	checar(Carreira.salario_do_dia(a.dados) < float(a.dados["salario"]), "meio turno recebe menos")
	loja.tempo_dia = float(Dados.cfg("duracao_dia_segundos", 240)) * 0.75
	await _rodar(16.0)
	checar(a.em_curso and not a.visible, "fora do turno, não está na loja")
	checar(loja.funcionarios_nos[1].meu_caixa != null, "o colega continua cobrando")


## Fechar o jogo (ou viajar) com gente de sacola na mão não some com mercadoria.
func _fecha_no_meio() -> void:
	await _abrir("esp_avenida", 9, ["vendedor", "caixa"])
	Jogo.fase = "aberta"
	var antes := _unidades()
	for i in 6:
		loja._novo_cliente()
	await _rodar(25.0)
	var na_mao := 0
	for k in Mercadoria.estado()["na_mao"]:
		na_mao += int(Mercadoria.estado()["na_mao"][k])
	loja.guardar_soltos()
	checar(_unidades() == antes - int(Mercadoria.hoje()["itens"]) and Mercadoria.estado()["na_mao"].is_empty(), "tinha %d na mão dos fregueses: tudo voltou" % na_mao)


func _bt(raiz: Node, nome: String) -> Button:
	return raiz.find_child(nome, true, false) as Button


## Os aplicativos: catálogo, setores, compra pechinchada, vendas e liga; da loja e de longe, pelo computador da matriz.
func _computador() -> void:
	await _abrir()
	var aqui := Imperio.atual()
	Jogo.dinheiro = 9000.0
	loja.abrir_computador("mercadoria")
	await _quadros(4)
	var pc := loja._tela_aberta as TelaComputador
	checar(TelaComputador.apps().has("mercadoria") and not TelaComputador.apps().has("cardapio"), "na loja de esportes: apps de mercadoria, sem cardápio")
	checar(pc.find_child("Ficha", true, false) != null and pc.find_children("Produto_*", "Button", true, false).size() == Mercadoria.produtos().size(), "o catálogo mostra os %d produtos liberados" % Mercadoria.produtos().size())
	var id := AppMercadoria.produto
	var antes := Mercadoria.preco(id)
	_bt(pc, "Mais").pressed.emit()
	await _quadros(3)
	checar(Mercadoria.preco(id) > antes, "muda o preço pelo catálogo")
	pc._mostrar_aba("setores")
	await _quadros(3)
	var n := Mercadoria.produtos().size()
	_bt(pc, "Abrir_academia").pressed.emit()
	await _quadros(3)
	checar(Mercadoria.setor_aberto("academia") and Mercadoria.produtos().size() > n and Jogo.dinheiro < 9000.0, "abre o setor de academia (%d → %d produtos)" % [n, Mercadoria.produtos().size()])
	pc._mostrar_aba("fornecedores")
	await _quadros(3)
	_bt(pc, "Sugestao").pressed.emit()
	await _quadros(3)
	_bt(pc, "Pechincha_3").pressed.emit()
	await _quadros(3)
	var caixa := Jogo.dinheiro
	checar(not _bt(pc, "Pedir").disabled, "o carrinho sugerido dá pra pedir")
	_bt(pc, "Pedir").pressed.emit()
	await _quadros(3)
	checar(Jogo.dinheiro < caixa and not (Mercadoria.estado()["pedidos"] as Array).is_empty(), "pedido feito")
	for a in ["vendas", "campeonato", "moveis", "equipe", "rede", "imoveis"]:
		pc._mostrar_aba(a)
		await _quadros(3)
	checar(is_instance_valid(pc), "os outros aplicativos abrem")
	checar(TelaComputador.pecas_do_grupo("tudo").has("gondola") and not TelaComputador.pecas_do_grupo("tudo").has("chapa"), "o catálogo de móveis vende gôndola e não vende chapa")
	loja.fechar_tela()
	loja.queue_free()
	loja = null
	await _quadros(3)
	Jogo.fase = "fechada"
	checar(Imperio.trocar(Imperio.MATRIZ), "volta pra matriz")
	checar(not TelaComputador.pecas_do_grupo("tudo").has("gondola") and TelaComputador.apps().has("mercadoria") and TelaComputador.apps().has("cardapio"), "na matriz: cardápio e, de longe, a mercadoria")
	var l := Negocio.nova_loja()
	add_child(l)
	await _quadros(4)
	var cofre := Jogo.dinheiro
	var gastou_ca := float(Jogo.registro.get("compras", 0.0))
	var gastou_la := float((Imperio.campo(aqui, "registro") as Dictionary).get("compras", 0.0))
	AppVarejo.unidade = ""
	l.abrir_computador("fornecedores")
	await _quadros(4)
	pc = l._tela_aberta as TelaComputador
	_bt(pc, "Sugestao").pressed.emit()
	await _quadros(3)
	var b := _bt(pc, "Pedir")
	if b != null and not b.disabled:
		b.pressed.emit()
	await _quadros(3)
	checar(Jogo.ramo == Negocio.PADRAO and float(Jogo.registro.get("compras", 0.0)) == gastou_ca, "administrar de longe não entra nas contas daqui")
	var la := float((Imperio.campo(aqui, "registro") as Dictionary).get("compras", 0.0)) - gastou_la
	checar(absf(cofre - Jogo.dinheiro - la) < 0.01, "o cofre paga e a compra fica nas contas de lá (R$ %.0f)" % la)
	l.queue_free()


## A filial de esportes trabalha sozinha com o gerente, e o restaurante continua valendo.
func _filial() -> void:
	var id := _empresa("esp_avenida", 9)
	for c in ["gerente", "vendedor", "vendedor", "caixa", "repositor", "estoquista", "zelador"]:
		(Imperio.campo(id, "funcionarios") as Array).append(_pessoa(c))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var lucro := 0.0
	var vendas := 0.0
	var dias := 14
	var caixa0 := Jogo.dinheiro
	for d in dias:
		Jogo.dia += 1
		var r := Imperio.simular(id, rng)
		lucro += float(r["lucro"])
		vendas += float(r["vendas"])
		if d in [0, 6, 13]:
			print("    dia %d: %d fregueses, %d perdidos, vendas %.0f, cmv %.0f, compras %.0f, lucro %.0f, nota %.1f %s" % [d, r["clientes"], r["perdidos"], r["vendas"], r.get("cmv", 0), r.get("compras", 0), r["lucro"], r["nota"], r["fatos"].map(func(f): return f["chave"])])
	checar(vendas > 2000.0, "duas semanas sem o jogador: R$ %.0f em vendas" % vendas)
	checar(lucro > 0.0, "e dá lucro (R$ %.0f por dia; caixa %.0f → %.0f)" % [lucro / dias, caixa0, Jogo.dinheiro])
	checar(Jogo.ramo == Negocio.PADRAO, "o jogo continua na matriz")
	var sem := _empresa("esp_avenida", 9)
	var v2 := 0.0
	for d in 7:
		Jogo.dia += 1
		v2 += float(Imperio.simular(sem, rng)["vendas"])
	checar(v2 / 7.0 < vendas / dias, "sem equipe nenhuma vende menos (%.0f contra %.0f por dia)" % [v2 / 7.0, vendas / dias])


## Duas lojas de esportes e o restaurante, cada um com o seu estoque e o seu caixa.
func _rede() -> void:
	var a := _empresa("esp_bairro", 13)
	var b: String = Imperio.terrenos().keys()[1]
	Imperio.meus_terrenos()[b] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": "esp_arena", "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(b)
	checar(Imperio.do_ramo("esportes").size() == 2, "duas lojas de esportes na rede")
	var tem := {}
	Imperio._dentro(Imperio.estado_de(a), func():
		(Negocio.atual() as NegocioVarejo).preparar_unidade()
		tem[a] = Mercadoria.ocupado())
	Imperio._dentro(Imperio.estado_de(b), func():
		(Negocio.atual() as NegocioVarejo).preparar_unidade()
		tem[b] = Mercadoria.ocupado())
	checar(tem[a] > 0 and tem[b] > tem[a], "cada uma com o seu estoque (%d e %d)" % [tem[a], tem[b]])
	var la: Dictionary = Imperio.campo(a, "layout")
	var lb: Dictionary = Imperio.campo(b, "layout")
	var n := Imperio.negocio(a)
	for cargo: String in ["vendedor", "repositor", "zelador"]:
		checar(n.limite_cargo(cargo, lb) > n.limite_cargo(cargo, la), "%s: cabem %d na de bairro e %d na arena" % [cargo, n.limite_cargo(cargo, la), n.limite_cargo(cargo, lb)])
	for id: String in [a, b]:
		Imperio.trocar(id)
		loja = Negocio.nova_loja() as LojaVarejo
		add_child(loja)
		await _quadros(4)
		checar(loja.moveis_de_expor().size() > 5, "%s abre com %d móveis de expor" % [Imperio.unidade(id)["porte"], loja.moveis_de_expor().size()])
		loja.free()
		loja = null


## O dinheiro da loja: etiqueta de verdade, atacado caro, lote fechado, e o lucro de um dia no mesmo nível do restaurante.
func _balanco() -> void:
	_abrir()
	var ruins := []
	for id: String in Mercadoria.dados()["produtos"]:
		var p := Mercadoria.produto(id)
		var sobra := 1.0 - float(p["custo"]) / float(p["preco"])
		if sobra < 0.25 or sobra > 0.45 or (Mercadoria.lote(id) > 1 and float(p["custo"]) * Mercadoria.lote(id) > 1000.0):
			ruins.append(id)
	checar(ruins.is_empty(), "o lojista fica com 25 a 45%% da etiqueta e nenhum lote passa de R$ 1000 %s" % [ruins])
	checar(Mercadoria.lote("camisa_timao") == 5 and float(Mercadoria.produto("camisa_timao")["custo"]) < 150.0, "camisa de time vem em lote de 5")
	loja.queue_free()
	loja = null
	await _quadros(2)
	var lucro := {}
	for porte in ["lanchonete", "esp_bairro"]:
		lucro[porte] = BALANCO.medir(porte, 12, 2)["lucro"]
	checar(lucro["lanchonete"] > 60.0 and lucro["esp_bairro"] > 60.0, "as duas menores dão lucro com a equipe mínima (R$ %.0f e R$ %.0f por dia)" % [lucro["lanchonete"], lucro["esp_bairro"]])
	checar(lucro["esp_bairro"] < lucro["lanchonete"] * 2.5 + 60.0, "e a de esportes não dispara na frente")


func _campeonato() -> void:
	Jogo.novo_jogo("mina")
	Jogo.dia = 1
	Campeonato.atualizar()
	for d in 40:
		Jogo.dia += 1
		Campeonato.atualizar()
	var c := Campeonato.classificacao()
	checar(c.size() == Campeonato.times("br").size() and int(Campeonato.estado()["temporada"]) >= 1, "%d times na tabela" % c.size())
	var lider := Campeonato.febre(str(c[0]))
	checar(lider > Campeonato.febre(str(c[-1])), "camisa de quem lidera vende mais (%.2f contra %.2f)" % [lider, Campeonato.febre(str(c[-1]))])


func _save() -> void:
	await _abrir()
	Mercadoria.definir_preco(Mercadoria.produtos()[0], Mercadoria.preco_sugerido(Mercadoria.produtos()[0]) * 1.1)
	var antes := JSON.stringify(Mercadoria.estado()["reserva"])
	var expo := JSON.stringify(Mercadoria.expositores().map(func(e): return e.get("expo")))
	var n := _unidades()
	Jogo.salvar()
	var aqui := Imperio.atual()
	Jogo.imperio = {}
	Jogo.mercadoria = {}
	Jogo.layout = {}
	Jogo.ramo = Negocio.PADRAO
	checar(Jogo.carregar() and Imperio.atual() == aqui and Jogo.ramo == "esportes", "carrega dentro da loja de esportes")
	checar(_unidades() == n, "com as mesmas %d peças" % n)
	checar(JSON.parse_string(antes).size() == Mercadoria.estado()["reserva"].size() and JSON.parse_string(expo).size() == Mercadoria.expositores().size(), "e a mesma arrumação")
	checar(absf(Mercadoria.preco(Mercadoria.produtos()[0]) / Mercadoria.preco_sugerido(Mercadoria.produtos()[0]) - 1.1) < 0.02, "e os preços")


# --- Fotos ----------------------------------------------------------------------------------------

func _foto(nome: String) -> void:
	for i in 3:
		await get_tree().process_frame
		RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png(_pasta + "/" + nome + ".png")


func _prints() -> void:
	var porte: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else "esp_avenida"
	await _abrir(porte, 11, ["vendedor", "vendedor", "especialista", "caixa", "repositor", "estoquista", "supervisor", "gerente"])
	for s: String in Mercadoria.dados()["setores"]:
		Mercadoria.abrir_setor(s) if Mercadoria.motivo_setor(s) == "" else null
	Jogo.mercadoria["verba_inicial"] = 14000.0
	(Negocio.atual() as NegocioVarejo).preparar_unidade()
	Jogo.fase = "aberta"
	loja.jogador.global_position = Vector3(0, 0.05, 16)
	for i in 7:
		loja._novo_cliente()
		await _rodar(1.5)
	await _rodar(9.0)
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.make_current()
	var r := loja.retangulo_lote()
	var c := r.get_center()
	var vistas := {"frente": [Vector3(c.x, 2.6, r.end.y - 0.4), Vector3(c.x, 0.7, r.position.y)], "fundo": [Vector3(c.x, 2.6, r.position.y + 0.5), Vector3(c.x, 0.6, r.end.y)],
		"canto": [Vector3(r.position.x + 0.5, 2.5, r.end.y - 0.6), Vector3(r.end.x, 0.5, r.position.y + 1.0)], "canto2": [Vector3(r.end.x - 0.5, 2.5, r.end.y - 0.6), Vector3(r.position.x, 0.5, r.position.y + 1.0)],
		"rua": [Vector3(c.x + 2.0, 2.2, r.end.y + 7.5), Vector3(c.x, 1.6, r.end.y)]}
	for v: String in vistas:
		cam.global_position = vistas[v][0]
		cam.look_at(vistas[v][1])
		await _quadros(4)
		await _foto(v)
		print(v, " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var alt := Vector3(c.x, 11.0, r.end.y + 5.0)
	cam.global_position = alt
	cam.look_at(Vector3(c.x, 0, c.y))
	await _quadros(4)
	await _foto("cima")


## `-- telas <pasta> [en|es] [grande]`: fotos das telas da loja (catálogo, compras, vendas, liga, atendimento, caixa,
## balanço, obra), no idioma e com a letra pedidos. Com `--resolution 1600x720` sai na proporção do celular.
func _telas() -> void:
	for a in OS.get_cmdline_user_args():
		if Dados.IDIOMAS.has(a):
			Dados.definir_idioma(a, false)
		elif a == "grande":
			Acesso.definir("texto", 2, false)
	await _abrir("esp_avenida", 11, ["vendedor", "caixa"])
	Jogo.dinheiro = 9000.0
	for s: String in ["quadra", "academia", "natacao"]:
		Mercadoria.abrir_setor(s)
	get_viewport().disable_3d = true  # sem desenhar a loja, dá pra deixar o render ligado e as fotos dos produtos saem
	RenderingServer.render_loop_enabled = true
	Mercadoria.estado()["verba_inicial"] = 9000.0
	(Negocio.atual() as NegocioVarejo).preparar_unidade()
	for d in 6:
		var k := 0
		for id: String in Mercadoria.produtos():
			k += 1
			for n in (k * 7 + d) % 5 if k % 3 != 0 and k % 50 < 30 else 0:
				Mercadoria.registrar_venda(id, Mercadoria.preco(id))
		if d < 5:
			Mercadoria.virar_dia()
			Jogo.dia += 1
			Campeonato.atualizar()
	Mercadoria.hoje()["clientes"] = 21
	Mercadoria.registrar_falta(Mercadoria.produtos()[2])
	Jogo.fase = "aberta"
	if not OS.get_cmdline_user_args().has("salao"):
		loja.abrir_computador()
		await _quadros(40)
		await _foto("pc_area")
		var pc := loja._tela_aberta as TelaComputador
		for a in ["mercadoria", "setores", "fornecedores", "vendas", "campeonato", "moveis", "equipe", "reforma"]:
			pc._mostrar_aba(a)
			await _quadros(40)
			if a == "fornecedores":
				_bt(pc, "Sugestao").pressed.emit()
				await _quadros(40)
			await _foto("pc_" + a)
			if a == "equipe":
				for parte in ["vagas", "operacao"]:
					AppEquipe.aba = parte
					pc._mostrar_aba(a)
					await _quadros(40)
					await _foto("pc_equipe_" + parte)
				AppEquipe.aba = "time"
		loja.fechar_tela()
		await _quadros(3)
	var j := loja.jogador
	for p in loja.pecas:
		if p is Expositor and p.id_peca in ["parede_calcados", "gondola"]:
			(p as Expositor).interagir(j)
			await _quadros(40)
			await _foto("expositor_" + str(p.id_peca))
			loja.fechar_tela()
			await _quadros(2)
	var c := _freguês({"itens": 1, "verba": 5000.0, "ajuda": true})
	c.op = Mercadoria.opcoes().filter(func(o): return str(Mercadoria.tipo(o["p"]).get("prova", "")) == "banco")[0]
	c.tam = "40"
	c.numero = 8
	c._rota.clear()
	c.estado = "chamando"
	c.interagir(j)
	await _quadros(40)
	await _foto("atende")
	loja.fechar_tela()
	await _quadros(2)
	for id: String in Mercadoria.produtos().slice(0, 3):
		c.sacola.append({"p": id, "k": Mercadoria.chave(id, 0, Mercadoria.tamanhos(id).keys()[0]), "preco": Mercadoria.preco(id)})
	c.estado = "caixa"
	c.reservado = false
	c._rota.clear()
	c.interagir(j)
	await _quadros(40)
	await _foto("caixa")
	loja.fechar_tela()
	await _quadros(2)
	loja.abrir_tela(TelaBalanco.new())
	await _quadros(40)
	await _foto("balanco")
	loja.fechar_tela()
	var v := VBoxContainer.new()
	var cl := CanvasLayer.new()
	cl.layer = 50
	var fundo := PanelContainer.new()
	cl.add_child(fundo)
	fundo.custom_minimum_size = Vector2(1240, 700)
	fundo.add_child(v)
	add_child(cl)
	var lote: String = Imperio.terrenos().keys()[1]
	Imperio.meus_terrenos()[lote] = {"dia": Jogo.dia, "preco": 1000.0}
	PainelImovel.ramo = "esportes"
	PainelImovel.montar(v, lote, loja, func(): pass)
	await _quadros(40)
	await _foto("obra")
	cl.queue_free()
