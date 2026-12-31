extends Node
## O restaurante novo: bebidas com copo e xarope, ovo na chapa, duplos e "a mais", Especial do Dia.
## godot --headless --fixed-fps 60 res://tests/teste_restaurante.tscn [-- <_teste>...]
## Fotos: xvfb-run -a godot --rendering-method gl_compatibility res://tests/teste_restaurante.tscn -- prints <pasta>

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
	Jogo.caminho_save = "user://teste_restaurante_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_bebidas_dados, _maquina_na_mao, _sem_copo_sem_bebida, _refresqueira, _equipe_gasta, _filial_gasta, _bebida_no_save, _ovo_na_chapa, _ovo_no_minijogo,
		_cozinheiro_faz_ovo, _duplos, _a_mais, _especial, _especial_acaba, _especial_vira_o_dia, _especial_na_tela]
	if _pasta != "":
		testes = [_fotos]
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


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _nova_loja(nivel := 8) -> void:
	Jogo.novo_jogo("mina")
	Jogo.nivel = nivel
	Jogo.dinheiro = 5000.0
	loja = Loja.new()
	add_child(loja)
	await _quadros(3)
	loja.jogador.set_physics_process(false)
	for ing in Dados.progressao["ingredientes"]:
		if int(Dados.progressao["ingredientes"][ing]["nivel"]) <= nivel and not Jogo.liberados.has(ing) and not Dados.progressao["ingredientes"][ing].get("da_bebida", false):
			Jogo.liberados.append(ing)
	for ing in Jogo.liberados:
		Jogo.estoque_estacao[ing] = 20


# --- Bebidas ---------------------------------------------------------------------------------------------

func _bebidas_dados() -> void:
	for s in Bebidas.todas():
		checar(Dados.textos.has("bebida_" + s) and ResourceLoader.exists("res://assets/ui/icones/%s.png" % Bebidas.icone(s)), "%s tem nome e ícone" % s)
		for ing in Bebidas.gasta(s):
			checar(Dados.produtos.has(ing) and Dados.textos.has("ing_" + ing) and ResourceLoader.exists("res://assets/ui/icones/%s.png" % ing), "%s: %s se compra, tem nome e ícone" % [s, ing])
	checar(Bebidas.todas().keys().all(Bebidas.liberada), "tudo sem álcool")
	Dados.bebidas["bebidas"]["teste_alcool"] = {"familia": "drink", "alcool": "com", "usa": []}
	Acesso.definir("alcool", false, false)
	checar(not Bebidas.liberada("teste_alcool"), "bebida com álcool fica fora do jogo com a opção desligada")
	Acesso.definir("alcool", true, false)
	Dados.bebidas["bebidas"].erase("teste_alcool")


## O fluxo todo com o jogador: pega o copo, põe no bico, aperta, espera, tira.
func _maquina_na_mao() -> void:
	await _nova_loja()
	var m := loja.colocar_peca({"id": "maquina_refrigerante", "pos": [-1.0, 0, 2.4]}) as MaquinaBebida
	var j := loja.jogador
	checar(Jogo.liberados.has("copo") and Jogo.liberados.has("xarope_cola") and int(Jogo.estoque_estacao["copo"]) > 0, "a máquina chega com a primeira carga, e a Feira passa a vender")
	for i in m.bicos.size():
		var sabor := str(m.bicos[i]["sabor"])
		var x := "xarope_" + sabor
		var copos := int(Jogo.estoque_estacao["copo"])
		var dose := int(Jogo.estoque_estacao[x])
		loja.tickets.clear()
		var p := Pedido.new()
		p.receita = "burger"
		p.bebida = sabor
		loja.tickets.append(p)
		m.interagir(j)
		checar(j.segura("copo") and int(Jogo.estoque_estacao["copo"]) == copos - 1, "%s: pegou um copo (gastou 1)" % sabor)
		m.interagir(j)
		checar(j.mao_vazia() and m.esperando(i), "%s: o copo vazio foi pro bico do pedido" % sabor)
		checar(int(Jogo.estoque_estacao[x]) == dose, "%s: sem apertar não gasta xarope" % sabor)
		m.interagir(j)
		checar(not m.esperando(i) and not m.cheio(i) and int(Jogo.estoque_estacao[x]) == dose - 1, "%s: enchendo (gastou 1 dose só do sabor)" % sabor)
		m.interagir(j)
		checar(j.mao_vazia(), "%s: ainda enchendo, não sai" % sabor)
		m.bicos[i]["t"] = m.tempo_encher + 0.1
		await _quadros(2)
		m.interagir(j)
		checar(j.segurando == {"tipo": "bebida", "sabor": sabor}, "%s: copo cheio na mão" % sabor)
		j.esvaziar_mao()
	loja.tickets.clear()
	j.segurar({"tipo": "copo"})
	loja.lixeira.interagir(j)
	checar(j.mao_vazia(), "copo vazio também vai pro lixo")


func _sem_copo_sem_bebida() -> void:
	await _nova_loja()
	var m := loja.colocar_peca({"id": "maquina_refrigerante", "pos": [-1.0, 0, 2.4]}) as MaquinaBebida
	var j := loja.jogador
	Jogo.estoque_estacao["copo"] = 0
	checar(loja.sabores_disponiveis().size() == 4, "tem caixa de copo guardada: o cliente ainda pede")
	checar(m.acao(j).begins_with("!"), "sem copo na máquina: diz o que falta")
	m.interagir(j)
	checar(j.mao_vazia() and not m.servir(0), "sem copo não sai bebida")
	Jogo.estoque_reserva["copo"] = 0
	checar(loja.sabores_disponiveis().is_empty(), "acabou o copo de vez: ninguém pede bebida")
	checar(Jogo.comprar_caixa("copo") and int(Jogo.estoque_reserva["copo"]) == 1, "comprou um pacote de copos")
	j.segurar({"tipo": "caixa", "ingrediente": "copo"})
	Jogo.estoque_reserva["copo"] = 0
	m.interagir(j)
	checar(j.mao_vazia() and int(Jogo.estoque_estacao["copo"]) == int(Dados.produtos["copo"]["unidades_caixa"]), "repôs os copos na própria máquina")
	Jogo.estoque_estacao["xarope_cola"] = 0
	Jogo.estoque_reserva["xarope_cola"] = 0
	checar(not loja.sabores_disponiveis().has("cola") and loja.sabores_disponiveis().has("limao"), "acabou a cola: só ela sai do cardápio")
	m.por_copo(0)
	checar(not m.encher(0) and m.esperando(0), "copo no bico sem xarope: não enche")


func _refresqueira() -> void:
	await _nova_loja()
	var m := loja.colocar_peca({"id": "refresqueira", "pos": [-1.5, 0, -4.4]}) as MaquinaBebida
	checar(m.sabores == ["agua", "suco_laranja", "suco_uva", "suco_maracuja"] and m.bicos.size() == 4, "água e três sucos")
	for i in 4:
		var ing := str(Bebidas.dados(str(m.bicos[i]["sabor"]))["usa"][0])
		var antes := int(Jogo.estoque_estacao[ing])
		checar(m.por_copo(i) and m.encher(i) and int(Jogo.estoque_estacao[ing]) == antes - 1, "%s gasta %s" % [m.bicos[i]["sabor"], ing])
		m.bicos[i]["t"] = 9.0
		checar(m.tirar(i)["sabor"] == m.bicos[i]["sabor"], "e sai cheio")
	var nivel := m.visual.find_child("nivel1", true, false) as Node3D
	checar(nivel != null, "o tanque tem nível")
	Jogo.estoque_estacao["polpa_laranja"] = 2
	Eventos.estoque_mudou.emit()
	checar(nivel.visible and nivel.scale.y < 0.3, "pouca laranja: o tanque desce")
	Jogo.estoque_estacao["polpa_laranja"] = 0
	Eventos.estoque_mudou.emit()
	checar(not nivel.visible, "vazio: o tanque fica vazio")


func _equipe_gasta() -> void:
	await _nova_loja()
	loja.colocar_peca({"id": "maquina_refrigerante", "pos": [-1.0, 0, 2.4]})
	Jogo.estoque_estacao["copo"] = 0
	Jogo.estoque_reserva["copo"] = 1
	var dose := int(Jogo.estoque_estacao["xarope_cola"])
	checar(Bebidas.gastar_da_equipe("cola"), "a equipe abre a caixa guardada e não trava")
	checar(int(Jogo.estoque_reserva["copo"]) == 0 and int(Jogo.estoque_estacao["copo"]) == int(Dados.produtos["copo"]["unidades_caixa"]) - 1 and int(Jogo.estoque_estacao["xarope_cola"]) == dose - 1, "gastou 1 copo e 1 dose")
	Jogo.estoque_estacao["copo"] = 0
	checar(not Bebidas.gastar_da_equipe("cola"), "sem copo nenhum: não serve")


func _filial_gasta() -> void:
	await _nova_loja()
	var layout := {"pecas": [{"id": "maquina_refrigerante"}, {"id": "refresqueira"}]}
	var s := Bebidas.do_layout(layout)
	checar(s.size() == 8, "a unidade sem você serve o que as máquinas dela servem (%d sabores)" % s.size())
	Bebidas.liberar(s)
	var n := Negocio.de("lanchonete") as NegocioRestaurante
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var copos := Imperio._porcoes("copo")
	var pago := 0.0
	var vendas := 0
	for i in 40:
		var v: float = n._bebida_do_dia(rng, ["cola", "limao"])
		pago += v
		vendas += int(v > 0.0)
	checar(vendas > 5 and Imperio._porcoes("copo") == copos - vendas and is_equal_approx(pago, vendas * 6.0), "cada bebida da filial gastou um copo (%d vendidas)" % vendas)
	Jogo.estoque_estacao["copo"] = 0
	Jogo.estoque_reserva["copo"] = 0
	var sem := 0.0
	for i in 20:
		sem += n._bebida_do_dia(rng, ["cola"])
	checar(sem == 0.0, "sem copo, a filial não vende bebida")


func _bebida_no_save() -> void:
	await _nova_loja()
	loja.colocar_peca({"id": "refresqueira", "pos": [-1.5, 0, -4.4]})
	Jogo.estoque_estacao["polpa_uva"] = 7
	var d := Jogo.para_dict()
	Jogo.novo_jogo("mina")
	checar(not Jogo.liberados.has("polpa_uva") and not Jogo.liberados.has("copo"), "jogo novo não tem insumo de bebida")
	Jogo.de_dict(JSON.parse_string(JSON.stringify(d)))
	checar(int(Jogo.estoque_estacao["polpa_uva"]) == 7 and Jogo.liberados.has("copo"), "o estoque de bebida volta do save")


# --- Ovo -------------------------------------------------------------------------------------------------

func _ovo_na_chapa() -> void:
	await _nova_loja()
	var ch := loja.chapa
	var ovos := int(Jogo.estoque_estacao["ovo"])
	checar(ch.colocar_ovo("perfeito") and int(Jogo.estoque_estacao["ovo"]) == ovos - 1, "ovo na chapa gasta um")
	var c: Dictionary = ch.carnes[0]
	checar(ch.ponto(c) == "cru" and ch.tempo_de(c) < ch.tempo_lado(), "cru, e frita mais rápido que a carne")
	c["lados"] = [ch.tempo_de(c) - 0.05, ch.tempo_de(c) - 0.05]
	await _esperar(0.2)
	checar(ch.ponto(c) == "ponto" and not ch.precisa_virar(c), "ficou no ponto sem virar")
	checar(BalaoCozinha.ler(ch)[0]["estado"] == "pronto", "o balão da cozinha avisa")
	loja.jogador.segurar(ch.tirar(c))
	loja.bancada.montagem = ["pao"]
	loja.bancada.interagir(loja.jogador)
	checar(loja.bancada.montagem == ["pao", "ovo"] and loja.bancada.pontos_carne == ["ponto"] and loja.bancada.miras == ["perfeito"], "o ovo vai pro lanche com o ponto e a nota da casca")
	loja.bancada.descartar()
	ch.colocar_ovo("bom")
	c = ch.carnes[0]
	c["lados"] = [ch.tempo_de(c) + ch.margem_de(c) + 0.1, 0.0]
	await _quadros(2)
	checar(ch.ponto(c) == "queimado", "esquecido: queima")


func _ovo_no_minijogo() -> void:
	await _nova_loja()
	var ch := loja.chapa
	var p := Pedido.new()
	p.receita = "x_egg"
	loja.tickets.append(p)
	checar(not ch.quer_ovo(null), "primeiro a carne do pedido")
	ch.colocar_carne()
	checar(ch.quer_ovo(null), "com a carne na chapa, a vez é do ovo")
	for caso in [[0.57, "perfeito", false], [0.95, "torto", true]]:
		loja.abrir_ovo(ch)
		await _quadros(3)
		var t := loja._tela_aberta as TelaMini
		var mini := t.mini as MiniQuebrarOvo
		var antes := ch.carnes.size()
		mini.forca = caso[0]
		mini.soltar()
		await _esperar(0.35)
		checar(mini._fase == "abrir", "força %.2f: a casca rachou" % caso[0])
		mini.ponta = Vector3(mini.centro().x, 0, mini.centro().z)
		mini._ovo.position = Vector3(mini.centro().x, mini._ovo.position.y, mini.centro().z)
		mini._abrir()
		await _esperar(1.6)
		checar(ch.carnes.size() == antes + 1 and str(ch.carnes[-1]["ing"]) == "ovo" and str(ch.carnes[-1]["gema"]) == caso[1], "o ovo caiu na chapa: %s" % caso[1])
		checar((ch.carnes[-1]["no"] as Node3D).has_meta("estourada") == caso[2], "gema %s" % ("estourada" if caso[2] else "inteira"))
		checar(not loja.tem_tela_aberta(), "e a tela se fechou sozinha")
	var ovos := int(Jogo.estoque_estacao["ovo"])
	loja.abrir_ovo(ch)
	await _quadros(3)
	loja._tela_aberta.fechar()
	await _esperar(0.5)
	checar(int(Jogo.estoque_estacao["ovo"]) == ovos, "sair no meio não gasta ovo")


func _cozinheiro_faz_ovo() -> void:
	await _nova_loja()
	checar(Proteina.fogos(["pao", "carne", "ovo"]) == ["chapa"], "ovo é da chapa: quem tem chapa faz")
	var r: Array = Dados.ramo("lanchonete")["cardapio"]["x_egg_duplo"]["ingredientes"]
	checar(Pedido.contar(r) == {"pao": 1, "carne": 2, "queijo": 2, "ovo": 1}, "duplo com ovo: 2 carnes, 2 queijos, 1 ovo")


# --- Duplos, triplos e "a mais" -----------------------------------------------------------------------------

func _duplos() -> void:
	await _nova_loja(8)
	var ramo := Dados.ramo("lanchonete")
	var poss := loja.receitas_da_loja()
	for id in ["x_burger_duplo", "x_burger_triplo", "x_egg_duplo", "x_duplo_bacon", "x_dois_ovos", "monstro"]:
		checar(poss.has(id) and Dados.textos.has("receita_" + id) and ResourceLoader.exists("res://assets/ui/icones/prato_%s.png" % id), "%s está no cardápio, com nome e foto" % id)
		var p := Pedido.new()
		p.receita = id
		var certo := {"tipo": "lanche", "ingredientes": p.esperado(ramo), "pontos_carne": ["ponto", "ponto"]}
		checar(is_equal_approx(float(p.avaliar(certo, ramo)["nota"]), 5.0), "%s certinho: nota 5" % id)
		var menos := certo.duplicate(true)
		menos["ingredientes"].erase("ovo" if id == "x_dois_ovos" else "carne")
		checar(int(p.avaliar(menos, ramo)["erros"]) == 1, "%s com um a menos: erro" % id)
		var linha: Array = PainelReceita.linhas(p, loja.bancada).filter(func(l): return l["ing"] == ("ovo" if id == "x_dois_ovos" else "carne"))
		checar(int(linha[0]["quer"]) >= 2, "%s: o painel mostra quantas vão" % id)
	Jogo.nivel = 1
	checar(not Jogo.receita_disponivel("x_burger_duplo") and Jogo.receita_disponivel("x_burger"), "no nível 1 ninguém pede duplo")


func _a_mais() -> void:
	await _nova_loja(8)
	var ramo := Dados.ramo("lanchonete")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var poss := loja.receitas_possiveis()
	var com := 0
	var grandes := 0
	var n := 1500
	var ruins := 0
	var vistos := {}
	for i in n:
		var p := Pedido.gerar(ramo, rng, Dados.clientes, true, poss)
		var c := Pedido.contar(p.esperado(ramo))
		if not p.mais.is_empty():
			com += 1
			vistos[p.resumo()] = true
			if int(c.get("carne", 0)) > 3 or int(c.get("ovo", 0)) > 2 or p.mais.any(func(x): return p.sem.has(x) or not Jogo.ingredientes_em_uso().has(x)) or PratosChef.eh_receita(p.receita) or PizzaVisual.eh_receita(p.receita):
				ruins += 1
			if p.fala == "" or not p.resumo().contains(p.texto_mais()):
				ruins += 1
		grandes += int(int(c.get("carne", 0)) >= 2)
	checar(ruins == 0, "nenhum pedido impossível em %d" % n)
	checar(com > n * 0.02 and com < n * 0.2, "alguns pedem a mais, a maioria não (%.1f%%)" % (100.0 * com / n))
	checar(grandes > n * 0.05 and grandes < n * 0.4, "duplos e triplos aparecem sem dominar (%.1f%%)" % (100.0 * grandes / n))
	checar(vistos.size() > 12, "%d combinações diferentes" % vistos.size())
	var p := Pedido.new()
	p.receita = "x_burger"
	p.mais = ["carne", "ovo"]
	var lanche := {"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo", "carne", "ovo"], "pontos_carne": ["ponto", "ponto", "ponto"]}
	var simples := {"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"]}
	checar(is_equal_approx(float(p.avaliar(lanche, ramo)["nota"]), 5.0) and int(p.avaliar(simples, ramo)["erros"]) == 2, "a mais conta na nota")
	checar(is_equal_approx(p.preco(lanche, ramo) - Jogo.preco_receita("x_burger"), 9.0) and is_equal_approx(p.preco(simples, ramo), Jogo.preco_receita("x_burger")), "e no preço, só do que veio")
	checar(GuiaPedido.diagnostico(p, simples).size() == 2, "o guia diz o que falta")


# --- Especial do Dia -------------------------------------------------------------------------------------------

func _especial() -> void:
	await _nova_loja(8)
	checar(EspecialDaCasa.bases(loja).has("carne") and not EspecialDaCasa.bases(loja).has("pizza"), "sem forno, pizza não é base")
	EspecialDaCasa.criar("Torre do Balcão", ["queijo", "carne", "ovo", "bacon"], "carne", 999.0)
	var r: Dictionary = Dados.ramo("lanchonete")["cardapio"][EspecialDaCasa.ID]
	checar(r["ingredientes"] == ["pao", "carne", "queijo", "carne", "ovo", "bacon"], "na ordem em que foi montado")
	checar(is_equal_approx(float(r["preco"]), EspecialDaCasa.faixa(["queijo", "carne", "ovo", "bacon"]).y), "o preço não passa do limite")
	checar(float(r["preco"]) > EspecialDaCasa.custo(r["ingredientes"]), "dá lucro")
	checar(EspecialDaCasa.peso(10, 20) > EspecialDaCasa.peso(27, 20), "barato sai mais que caro")
	checar(loja.receitas_da_loja().has(EspecialDaCasa.ID), "os clientes podem pedir")
	var q := loja.caixa.get_node_or_null("QuadroEspecial") as QuadroEspecial
	checar(q != null and q.visible and q._nomes[0].text == "Torre do Balcão", "o quadro do balcão mostra o nome")
	var ch := 0
	loja._rng.seed = 20261230  # sorteio repetível: com 60 fregueses ao acaso a conta oscila
	for i in 60:
		var c := await _cliente_novo()
		ch += int(c != null and c.pedido.receita == EspecialDaCasa.ID)
		if c != null:
			loja.clientes.erase(c)
			c.queue_free()
	checar(ch >= 5, "clientes pedem o especial de verdade (%d de 60)" % ch)
	Cardapio.serviu(EspecialDaCasa.ID, 5.0)
	checar(EspecialDaCasa.vendidos() == 1, "conta quantos saíram")


func _cliente_novo() -> Cliente:
	loja._novo_cliente()
	await _quadros(1)
	return loja.clientes[-1] if not loja.clientes.is_empty() else null


func _especial_acaba() -> void:
	await _nova_loja(8)
	EspecialDaCasa.criar("Teste", ["bacon"])
	Jogo.estoque_estacao["bacon"] = 0
	Jogo.estoque_reserva["bacon"] = 0
	Eventos.estoque_mudou.emit()
	checar(EspecialDaCasa.falta() == "bacon" and not loja.receitas_da_loja().has(EspecialDaCasa.ID), "acabou o bacon: ninguém mais pede")
	var q := loja.caixa.get_node("QuadroEspecial") as QuadroEspecial
	checar(q._faixas[0].text == Dados.t("especial_esgotado"), "e o quadro diz ESGOTADO")
	Jogo.comprar_caixa("bacon")
	checar(loja.receitas_da_loja().has(EspecialDaCasa.ID) and q._faixas[0].text == "", "chegou a caixa: volta a vender")


func _especial_vira_o_dia() -> void:
	await _nova_loja(8)
	EspecialDaCasa.criar("De hoje", ["queijo"])
	var d: Dictionary = JSON.parse_string(JSON.stringify(Jogo.para_dict()))
	Jogo.de_dict(d)
	checar(EspecialDaCasa.vale_hoje() and EspecialDaCasa.nome() == "De hoje", "volta do save no mesmo dia")
	Jogo.dia += 1
	EspecialDaCasa.virou_o_dia()
	checar(not EspecialDaCasa.vale_hoje() and not Dados.ramo("lanchonete")["cardapio"].has(EspecialDaCasa.ID), "amanhã não vale mais")
	checar(EspecialDaCasa.livro().size() == 1, "mas fica guardado no livro")
	EspecialDaCasa.publicar(EspecialDaCasa.livro()[0])
	checar(EspecialDaCasa.vale_hoje() and Jogo.receita_disponivel(EspecialDaCasa.ID), "e volta com um toque")


func _especial_na_tela() -> void:
	await _nova_loja(8)
	var t := TelaEspecial.new()
	t.loja = loja
	loja.abrir_tela(t)
	await _quadros(4)
	checar(t._criar.disabled, "sem nada escolhido não publica")
	t._alternar("carne")
	t._alternar("carne")
	t._alternar("queijo")
	checar(t._escolhidos == ["carne", "carne", "queijo"] and not t._criar.disabled, "toca pra empilhar, dá pra repetir")
	t._alternar("carne")
	checar(t._escolhidos == ["queijo"], "no limite, o toque tira todas")
	t._slider.value = t._slider.min_value
	t._nome.text = "Barato"
	t._on_criar()
	checar(EspecialDaCasa.vale_hoje() and is_equal_approx(float(Jogo.especial["preco"]), EspecialDaCasa.faixa(["queijo"]).x), "publicou com o preço escolhido")
	await _esperar(0.4)


# --- Fotos -----------------------------------------------------------------------------------------------

func _foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _quadros(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_pasta, nome])
	print("foto ", nome)


func _olhar(de: Vector3, para: Vector3, fov := 50.0) -> Camera3D:
	var c := Camera3D.new()
	c.fov = fov
	loja.add_child(c)
	c.global_position = de
	c.look_at(para)
	c.current = true
	return c


func _fotos() -> void:
	await _nova_loja(8)
	var m := loja.colocar_peca({"id": "maquina_refrigerante", "pos": [-1.0, 0, 2.4]}) as MaquinaBebida
	var r := loja.colocar_peca({"id": "refresqueira", "pos": [0.0, 0, 2.4]}) as MaquinaBebida
	EspecialDaCasa.criar("Torre do Balcão", ["queijo", "carne", "ovo", "bacon"])
	var p := Pedido.new()
	p.receita = "x_egg_duplo"
	p.bebida = "guarana"
	p.mais = ["bacon"]
	loja.tickets.append(p)
	m.por_copo(0)
	m.por_copo(1)
	m.encher(1)
	r.por_copo(1)
	r.encher(1)
	await _esperar(1.4)
	var cam := _olhar(m.global_position + Vector3(0.5, 1.3, 1.25), m.global_position + Vector3(0.5, 0.66, 0), 75)
	await _foto("maquinas")
	var ch := loja.chapa
	ch.colocar_carne()
	ch.colocar_ovo("perfeito")
	ch.colocar_ovo("torto", true)
	ch.carnes[1]["lados"] = [8.5, 8.5]
	ch.carnes[2]["lados"] = [3.0, 3.0]
	await _quadros(4)
	cam.global_position = ch.global_transform * Vector3(0.1, 1.5, 0.8)
	cam.look_at(ch.global_transform * Vector3(0, 0.75, 0))
	await _foto("chapa_ovo")
	cam.global_position = loja.caixa.global_position + Vector3(0.5, 0.45, 1.1)
	cam.look_at(loja.caixa.global_position + Vector3(0.2, 0.1, 0))
	await _foto("quadro")
	cam.current = false
	loja.jogador.camera.current = true if "camera" in loja.jogador else false
	loja.abrir_ovo(ch)
	await _esperar(0.7)
	(loja._tela_aberta as TelaMini).mini.forca = 0.55
	await _foto("mini_ovo")
	loja._tela_aberta.fechar()
	await _esperar(0.5)
	var t := TelaEspecial.new()
	t.loja = loja
	loja.abrir_tela(t)
	await _esperar(0.5)
	await _foto("tela_especial")
	loja._tela_aberta.fechar()
	await _esperar(0.4)
	loja.abrir_montagem(loja.bancada)
	loja.bancada.montagem = ["pao", "carne", "queijo", "carne", "queijo", "ovo"]
	loja.bancada._atualizar_pilha()
	await _esperar(0.7)
	await _foto("montagem_duplo")
