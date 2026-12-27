extends Node
## Testes da equipe (habilidades, prática, curso, características, vagas, gerente, app). Roda sozinho:
## godot --headless res://tests/teste_equipe.tscn

var _falhas := 0
var _total := 0


func _ready() -> void:
	Jogo.caminho_save = "user://save_teste_equipe_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://opcoes_teste_equipe_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	for t: Callable in [_textos, _habilidades, _pratica, _curso, _caracteristicas, _candidatos, _contratar_demitir,
			_save, _filial_simulada, _tempo_de_verdade, _gerente, _app]:
		await t.call()
	for c in [Jogo.caminho_save, Dados.arquivo_opcoes]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	print("%d checagens, %d falhas" % [_total, _falhas])
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(ok: bool, nome: String) -> void:
	_total += 1
	if not ok:
		_falhas += 1
	print("  %s %s" % ["ok  " if ok else "FALHOU", nome])


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _pessoa(funcao: String, valor: float, tr := "cantor") -> Dictionary:
	var d := {"nome": "Teste", "funcao": funcao, "trait": tr, "salario": 40.0, "atributos": {}}
	for id in Carreira.atributos_do_cargo(funcao):
		d["atributos"][id] = valor
	Carreira.garantir(d)
	return d


## O "\n" que o Diego viu escrito na tela era texto com a barra escapada duas vezes: nenhum pode voltar.
func _textos() -> void:
	print("Textos sem \\n escrito")
	for arq in ["ptbr", "en", "es"]:
		var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/textos_%s.json" % arq))
		for m in DirAccess.get_files_at("res://data/textos"):  # e os dos módulos
			if m.ends_with("_%s.json" % arq):
				t.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/textos/" + m)))
		var ruins := t.keys().filter(func(k): return str(t[k]).contains("\\") or str(t[k]).to_lower().contains("/n "))
		checar(ruins.is_empty(), "%s: nenhum texto com barra-n %s" % [arq, ruins])
		var faltam: Array = []
		for f in Jogo.FUNCOES:
			faltam += ["funcao_" + f, "pc_dica_" + f].filter(func(k): return not t.has(k))
			for a in Carreira.atributos_do_cargo(f):
				faltam += ["atr_" + a, "atr_dica_" + a].filter(func(k): return not t.has(k))
		for tr in Dados.funcionarios["traits"]:
			faltam += ["trait_" + tr, "trait_dica_" + tr].filter(func(k): return not t.has(k))
		checar(faltam.is_empty(), "%s: cargo, habilidade e característica têm nome e dica %s" % [arq, faltam])


func _habilidades() -> void:
	print("Habilidades")
	for f in Jogo.FUNCOES:
		var n := Carreira.atributos_do_cargo(f).size()
		checar(n >= 3 and n <= 4, "%s tem %d habilidades" % [f, n])
	var velho := {"nome": "Antigo", "funcao": "garcom", "trait": "cantor", "salario": 22.0, "nivel": 6.0}
	checar(is_equal_approx(Carreira.atributo(velho, "atendimento"), 60.0) and str(velho["id"]) != "", "save antigo: habilidade sai do nível (6 = 60) e ganha id")
	checar(Carreira.atributo(velho, "limpeza") == 0.0, "habilidade de outro cargo é 0")
	var ruim := _pessoa("cozinheiro", 15.0)
	var bom := _pessoa("cozinheiro", 90.0)
	checar(Carreira.mult_tempo(bom) < Carreira.mult_tempo(ruim) * 0.75, "velocidade 90 x 15: bem mais rápido")
	checar(Carreira.chance_erro(bom) < Carreira.chance_erro(ruim) * 0.5, "precisão 90 x 15: erra menos da metade")
	checar(Carreira.mult_gorjeta(bom) > Carreira.mult_gorjeta(ruim), "preparo alto: gorjeta maior")
	checar(Carreira.chance_economia(bom) > 0.1 and Carreira.chance_economia(ruim) == 0.0, "organizado economiza ingrediente")
	checar(Carreira.nota(bom) > 85.0 and Carreira.raridade(bom) == 4 and Carreira.raridade(ruim) == 0, "nota e moldura: lenda x novato")


func _pratica() -> void:
	print("Experiência por ação")
	var d := _pessoa("zelador", 40.0)
	Carreira.fez(d, "varrer")
	checar(int(d["xp"]) == 1 and Carreira.atributo(d, "limpeza") > 40.0, "varrer dá experiência e melhora a limpeza")
	var limpeza := Carreira.atributo(d, "limpeza") - 40.0
	checar(limpeza > Carreira.atributo(d, "organizacao") - 40.0, "e a limpeza mais que a organização")
	var org := Carreira.atributo(d, "organizacao")
	Carreira.fez(d, "lixo")
	checar(Carreira.atributo(d, "organizacao") - org > limpeza * 0.5 and int(d["tarefas_hoje"]) == 2, "tirar o lixo melhora a organização")
	for i in 400:
		Carreira.praticar(d, "limpeza")
	checar(is_equal_approx(Carreira.atributo(d, "limpeza"), Carreira.teto_pratica(d)), "a prática para no teto do nível (%.0f)" % Carreira.teto_pratica(d))
	var r := _pessoa("zelador", 40.0, "aprende_rapido")
	for i in 5:
		Carreira.fez(r, "varrer")
	checar(int(r["xp"]) + (Carreira.xp_para(1) if Carreira.nivel(r) > 1 else 0) == 8, "aprende rápido: 5 tarefas valem 8 de experiência")


func _curso() -> void:
	print("Curso, do começo ao fim")
	var d := _pessoa("atendente", 30.0)
	checar(Carreira.treinar(d, "atendimento", "intensivo") and Carreira.em_treino(d), "matriculou")
	checar(not Carreira.treinar(d, "velocidade", "rapido"), "um curso por vez")
	Carreira.trabalhar(d, 20, RandomNumberGenerator.new())
	checar(int(d.get("tarefas_total", 0)) == 0, "em curso não trabalha")
	Carreira.fim_do_dia([d], 0.0)
	Carreira.fim_do_dia([d], 0.0)
	checar(Carreira.em_treino(d) and Carreira.atributo(d, "atendimento") == 30.0, "dois dias depois: ainda no curso, sem ganho")
	Carreira.fim_do_dia([d], 0.0)
	checar(not Carreira.em_treino(d) and Carreira.atributo(d, "atendimento") == 44.0, "terceiro dia: voltou com +14")
	checar(int(d["treinos"]) == 1 and str(d["historico"][-1]["tipo"]) == "treino" and (d["notas"] as Array).size() == 3, "ficou no histórico")
	Carreira.treinar(d, "atendimento", "intensivo")
	for i in 3:
		Carreira.virar_dia([d])
	checar(Carreira.atributo(d, "atendimento") == Carreira.teto_treino(d) and not Carreira.pode_treinar(d, "atendimento", "rapido"),
		"o curso para no teto dele (%.0f), abaixo do da prática (%.0f)" % [Carreira.teto_treino(d), Carreira.teto_pratica(d)])
	# na loja: some da cena e o serviço dele fica com os outros
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.1)
	Jogo.contratar(_pessoa("atendente", 40.0))
	await _esperar(0.1)
	checar(loja.tem_funcao("atendente"), "atendente na loja")
	Carreira.treinar(Jogo.funcionarios[0], "velocidade", "rapido")
	await _esperar(0.1)
	checar(not loja.tem_funcao("atendente") and not loja.funcionarios_nos[0].visible, "em curso: sai da loja")
	Carreira.fim_do_dia(Jogo.funcionarios, 0.0)
	await _esperar(0.1)
	checar(loja.tem_funcao("atendente") and loja.funcionarios_nos[0].visible, "terminou: volta")
	loja.queue_free()
	await _esperar(0.1)


func _caracteristicas() -> void:
	print("Características")
	var ts: Dictionary = Dados.funcionarios["traits"]
	checar(ts.size() >= 10, "%d características" % ts.size())
	var org := _pessoa("cozinheiro", 40.0, "muito_organizado")
	checar(Carreira.atributo(org, "organizacao") == 58.0 and float(org["atributos"]["organizacao"]) == 40.0, "muito organizado soma sem mexer na ficha")
	var per := _pessoa("cozinheiro", 40.0, "perfeccionista")
	per["trait2"] = "cantor"
	checar(is_equal_approx(Carreira.trait_mult(per, "gorjeta_mult"), 1.18 * 1.15), "as duas somam")
	checar(not Carreira.traits_combinam("perfeccionista", "distraido") and Carreira.traits_combinam("perfeccionista", "sociavel"), "contrárias não vêm juntas")
	var so := _pessoa("garcom", 40.0)
	var com := so.duplicate(true)
	com["id"] = "outro"
	Carreira.fim_do_dia([so], 0.0)
	Carreira.fim_do_dia([com, _pessoa("zelador", 40.0, "sociavel")], 0.0)
	checar(Carreira.felicidade(com) > Carreira.felicidade(so), "colega sociável levanta o astral")


func _candidatos() -> void:
	print("Candidatos")
	Jogo.novo_jogo("mina")
	Jogo.xp = 100000
	Jogo.nivel = 5
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ok := true
	var duas := 0
	var notas: Array = []
	for i in 300:
		var c := Jogo.gerar_candidato(rng, Jogo.FUNCOES[i % Jogo.FUNCOES.size()])
		ok = ok and str(c["id"]) != "" and float(c["custo"]) > 0.0 and float(c["salario"]) >= Carreira.salario_mercado(c) - 0.5 \
			and (c["atributos"] as Dictionary).size() == Carreira.atributos_do_cargo(c["funcao"]).size()
		if str(c["trait2"]) != "":
			duas += 1
			ok = ok and Carreira.traits_combinam(c["trait"], c["trait2"])
		notas.append(Carreira.nota(c))
	checar(ok and duas > 80 and duas < 230, "300 candidatos com ficha completa, %d com duas características" % duas)
	checar(notas.max() - notas.min() > 20.0, "notas variadas (%.0f a %.0f)" % [notas.min(), notas.max()])
	var a := Carreira.vagas(rng, "garcom")
	checar(a.size() == 3 and is_same(a, Carreira.vagas(rng, "garcom")), "3 por vez, os mesmos no mesmo dia")
	Jogo.dia += 1
	checar(not is_same(a, Carreira.vagas(rng, "garcom")), "no dia seguinte são outros")


func _contratar_demitir() -> void:
	print("Contratar e demitir na loja")
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.1)
	var rng := RandomNumberGenerator.new()
	for f in Jogo.FUNCOES:
		Jogo.contratar(Jogo.gerar_candidato(rng, f))
	checar(loja.funcionarios_nos.size() == Jogo.FUNCOES.size() - 1 and Jogo.funcionarios.size() == Jogo.FUNCOES.size() and loja.delivery.ativo(), "um de cada cargo contratado (o entregador fica lá fora)")
	await _esperar(0.2)
	for f in Jogo.funcionarios.duplicate():
		Jogo.demitir(f)
	await _esperar(0.2)
	checar(loja.funcionarios_nos.is_empty() and Jogo.funcionarios.is_empty() and not loja.delivery.ativo(), "demitidos: ninguém fica na cena")
	loja.queue_free()
	await _esperar(0.1)


func _save() -> void:
	print("Salvar e carregar")
	Jogo.novo_jogo("mina")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3  # sorteado, às vezes já nascia no teto do curso
	var c := Jogo.gerar_candidato(rng, "gerente")
	Jogo.contratar(c)
	Carreira.fez(c, "repor")
	Carreira.treinar(c, "lideranca", "intensivo")
	Carreira.vagas(rng, "zelador")
	var antes := JSON.stringify(c)
	var nota := Carreira.nota(c)
	Jogo.salvar()
	Jogo.funcionarios = []
	Jogo.vagas = {}
	checar(Jogo.carregar(), "carregou")
	var d: Dictionary = Jogo.funcionarios[0]
	checar(str(d["id"]) == str(c["id"]) and is_equal_approx(Carreira.nota(d), nota) and Carreira.em_treino(d), "mesma pessoa, mesma nota, ainda no curso")
	checar(JSON.parse_string(antes) == JSON.parse_string(JSON.stringify(d)), "ficha é JSON puro: vai e volta igual")
	checar((Jogo.vagas["listas"]["zelador"] as Array).size() == 3, "os candidatos também ficam")


func _filial_simulada() -> void:
	print("Filial simulada")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var d := _pessoa("cozinheiro", 35.0)
	for dia in 8:
		Carreira.trabalhar(d, 15, rng)
		Carreira.fim_do_dia([d], 2.0)
	checar(int(d["tarefas_total"]) == 120 and Carreira.nivel(d) > 4 and Carreira.atributo(d, "preparo") > 50.0,
		"8 dias de 15 tarefas: nível %d, preparo %.0f" % [Carreira.nivel(d), Carreira.atributo(d, "preparo")])


## Dois zeladores, a mesma sujeira: o bom termina antes, medido na cena.
func _tempo_de_verdade() -> void:
	print("Habilidade muda o tempo de verdade (cena)")
	var tempos: Array = []
	for valor in [10.0, 95.0]:
		Jogo.novo_jogo("mina")
		var loja := Loja.new()
		add_child(loja)
		await _esperar(0.1)
		Jogo.contratar(_pessoa("zelador", valor, "tranquilo"))
		var z: Ajudante = loja.funcionarios_nos[0]
		z.trait_dados["chance_erro"] = 0.0
		loja.criar_sujeira()
		var s: Sujeira = loja.sujeiras[0]
		s.global_position = loja.ponto_pedido + Vector3(0, 0, 2.0)
		var t := 0
		while loja.sujeiras.has(s) and t < 1800:
			z._process(1.0 / 30.0)
			t += 1
		tempos.append(t / 30.0)
		loja.queue_free()
		await _esperar(0.1)
	checar(tempos[1] < tempos[0] * 0.6, "mesma sujeira: limpeza 10 leva %.1f s, 95 leva %.1f s" % tempos)


func _gerente() -> void:
	print("Gerente na loja")
	Jogo.novo_jogo("mina")
	Jogo.nivel = 5
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.1)
	var coz := _pessoa("cozinheiro", 40.0)
	Jogo.contratar(coz)
	var sem: float = loja.funcionarios_nos[0]._mult_tempo()
	for ing in Jogo.ingredientes_em_uso():
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao()
		Jogo.estoque_reserva[ing] = 0
	Jogo.estoque_estacao["queijo"] = 0
	Jogo.estoque_reserva["queijo"] = 2
	var g := _pessoa("gerente", 80.0, "tranquilo")
	Jogo.contratar(g)
	var com: float = loja.funcionarios_nos[0]._mult_tempo()
	checar(com < sem * 0.9, "liderança 80: a equipe fica %.0f%% mais rápida" % (100.0 * (sem / com - 1.0)))
	checar(Jogo.nivel >= int(Dados.cfg("nivel_funcao")["gerente"]), "libera no nível 5, junto das filiais")
	var no: Ajudante = loja.funcionarios_nos[1]
	checar(not no._corpo.find_child("Avental", true, false) == null, "vestido de gerente")
	Engine.time_scale = 4.0
	var t := 0.0
	var viu_caixa := false
	while int(Jogo.estoque_estacao["queijo"]) == 0 and t < 60.0:
		viu_caixa = viu_caixa or not no._caixas.is_empty()
		await _esperar(0.1)
		t += 0.1
	checar(int(Jogo.estoque_estacao["queijo"]) > 0 and viu_caixa and int(Jogo.estoque_reserva["queijo"]) < 2, "foi na geladeira, trouxe a caixa e repôs o queijo (%.0f s)" % t)
	checar(int(g.get("repostos", 0)) >= 1 and Carreira.atributo(g, "administracao") >= 80.0 and int(g["tarefas_hoje"]) >= 1, "e ganhou experiência com isso")
	# demitido com caixa no braço: a caixa volta pra geladeira
	Jogo.estoque_estacao["queijo"] = 0
	Jogo.estoque_reserva["queijo"] = 1
	t = 0.0
	while no._caixas.is_empty() and t < 60.0:
		await _esperar(0.05)
		t += 0.05
	Jogo.demitir(g)
	checar(int(Jogo.estoque_reserva["queijo"]) == 1, "demitido no meio: a caixa volta pra geladeira")
	# cliente perdendo a paciência
	Jogo.estoque_estacao["queijo"] = 20
	var g2 := _pessoa("gerente", 80.0, "tranquilo")
	Jogo.contratar(g2)
	no = loja.funcionarios_nos[-1]
	loja.abrir_loja()
	loja._proximo_cliente = 0.1
	t = 0.0
	while loja.esperando.is_empty() and t < 60.0:
		await _esperar(0.1)
		t += 0.1
	checar(not loja.esperando.is_empty(), "um cliente esperando")
	if not loja.esperando.is_empty():
		var c: Cliente = loja.esperando[0]
		c.paciencia = c.paciencia_max * 0.2
		t = 0.0
		while is_instance_valid(c) and not c.has_meta("gerente") and t < 40.0:
			await _esperar(0.05)
			t += 0.05
		checar(is_instance_valid(c) and c.has_meta("gerente") and c.paciencia > c.paciencia_max * 0.35, "o gerente conversou e a paciência voltou")
	Engine.time_scale = 1.0
	loja.queue_free()
	await _esperar(0.1)


func _app() -> void:
	print("App Vagas & Cia: contratar, treinar, demitir clicando")
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.dia = 6
	Jogo.dinheiro = 5000.0
	Jogo.nivel = 5
	Jogo.contratar(_pessoa("zelador", 40.0))
	Jogo.funcionarios[0]["nivel"] = 3
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.1)
	for lingua in ["pt", "en", "es"]:
		Dados.definir_idioma(lingua, false)
		AppEquipe.aba = "vagas"
		AppEquipe.cargo = "gerente"
		var pc := TelaComputador.new()
		pc.loja = loja
		pc.aba_inicial = "equipe"
		loja.abrir_tela(pc)
		await _esperar(0.2)
		checar(_ache(pc, "Candidato").size() == (3 if lingua == "pt" else 2) and _textos_quebrados(pc).is_empty(), "%s: cartas de candidato lado a lado (a contratada sai da lista), sem texto quebrado %s" % [lingua, _textos_quebrados(pc)])
		if lingua == "pt":
			var antes := Jogo.dinheiro
			(_ache(pc, "Contratar")[0] as Button).pressed.emit()
			await _esperar(0.2)
			checar(Jogo.tem_funcionario("gerente") and Jogo.dinheiro < antes, "contratou o gerente e pagou")
		AppEquipe.abrir_ficha(pc, str(Jogo.funcionarios[0]["id"]))
		await _esperar(0.1)
		checar(_textos_quebrados(pc).is_empty() and _ache(pc, "Treinar_limpeza").size() == 1, "%s: ficha completa %s" % [lingua, _textos_quebrados(pc)])
		if lingua == "pt":
			(_ache(pc, "Especial_agil")[0] as Button).pressed.emit()
			await _esperar(0.1)
			checar(Carreira.tem_habilidade(Jogo.funcionarios[0], "agil"), "escolheu a especialização")
			(_ache(pc, "Treinar_limpeza")[0] as Button).pressed.emit()
			await _esperar(0.1)
			var din := Jogo.dinheiro
			(_ache(pc, "Curso_rapido")[0] as Button).pressed.emit()
			await _esperar(0.1)
			checar(Carreira.em_treino(Jogo.funcionarios[0]) and Jogo.dinheiro < din, "matriculou no curso e pagou")
		if lingua == "es":
			(_ache(pc, "Demitir")[0] as Button).pressed.emit()
			await _esperar(0.1)
			checar(Jogo.funcionarios.size() == 2, "demitir pede confirmação")
			(_ache(pc, "DemitirSim")[0] as Button).pressed.emit()
			await _esperar(0.1)
			checar(Jogo.funcionarios.size() == 1 and not Jogo.tem_funcionario("zelador"), "confirmou: saiu")
		loja.fechar_tela()
		await _esperar(0.5)
	Dados.definir_idioma("pt", false)
	loja.queue_free()
	await _esperar(0.1)


func _ache(raiz: Node, nome: String) -> Array:
	return raiz.find_children(nome + "*", "", true, false).filter(func(n): return not _saindo(n) and (str(n.name) == nome or nome == "Candidato" or nome == "Contratar"))


func _saindo(n: Node) -> bool:
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


## Rótulo com barra-n escrita, marcador sem valor ou chave crua.
func _textos_quebrados(raiz: Node) -> Array:
	var ruins: Array = []
	for n in raiz.find_children("*", "", true, false):
		if (n is Label or n is Button) and not _saindo(n):
			var t := str(n.text)
			if t.contains("\\") or t.contains("{") or t.begins_with("equipe_") or t.begins_with("trait_") or t.begins_with("atr_") or t.begins_with("funcao_") or t.begins_with("hist_"):
				ruins.append(t)
	return ruins
