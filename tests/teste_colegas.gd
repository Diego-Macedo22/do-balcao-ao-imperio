extends Node
## Mais de uma pessoa por cargo: vagas por tamanho de loja, dois cozinheiros, atendentes, garçons, zeladores e
## entregadores trabalhando juntos sem se atrapalhar, e a filial que conta todos.
## godot --headless --fixed-fps 60 res://tests/teste_colegas.tscn   (`-- prints <pasta>`, com tela, tira fotos)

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
		RenderingServer.render_loop_enabled = false
	Jogo.caminho_save = "user://teste_colegas_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": _pasta != "", "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_vagas, _app, _cozinheiros, _acabou_no_meio, _atendentes, _garcons, _garcom_bandejas, _zeladores, _entregadores, _filial, _save]
	if _pasta != "":
		testes = [_cozinheiros, _atendentes, _entregadores]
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


func _vagas() -> void:
	Jogo.novo_jogo("mina")
	var antes := 0
	for amp in 3:
		Jogo.layout = Jogo.layout_ampliado(amp)
		var soma := 0
		for f in Jogo.FUNCOES:
			var n := 0
			while Jogo.tem_vaga(f) and n < 20:
				Jogo.contratar(_pessoa(f))
				n += 1
			soma += n
			checar(n == Jogo.limite_cargo(f, amp) and n >= 1, "tamanho %d: cabem %d de %s" % [amp, n, f])
		checar(soma > antes, "a loja maior comporta mais gente (%d)" % soma)
		antes = soma
		Jogo.funcionarios.clear()
	checar(Jogo.limite_cargo("cozinheiro", 0) >= 2 and Jogo.limite_cargo("gerente", 2) == 1, "dois cozinheiros já na loja pequena; gerente, um só")
	checar(Jogo.limite_cargo("cozinheiro", 9) == Jogo.limite_cargo("cozinheiro", 2), "tamanho fora da tabela usa o maior")


## Contratar pela tela de verdade: enche o cargo, trava, e demitir abre a vaga de novo.
func _app() -> void:
	_montar(0)
	Jogo.demo = true
	Jogo.dinheiro = 9000.0
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "equipe"
	Jogo.contratar(_pessoa("zelador"))
	for vez in 2:
		AppEquipe.aba = "vagas"
		AppEquipe.cargo = "cozinheiro"
		if vez == 0:
			loja.abrir_tela(pc)
		else:
			AppEquipe._refazer(pc)
		await _quadros(5)
		var b: Array = _ache(pc, "Contratar")
		checar(b.size() == 3 - vez and not b[0].disabled, "dá pra contratar o %dº cozinheiro (%d candidatos)" % [vez + 1, b.size()])
		b[0].pressed.emit()
		await _quadros(5)
	checar(Jogo.do_cargo("cozinheiro").size() == 2 and loja.funcionarios_nos.size() == 3, "os dois entram na loja")
	AppEquipe.abrir_vagas(pc, "cozinheiro")
	await _quadros(5)
	checar(_ache(pc, "Contratar").all(func(b): return b.disabled), "com as vagas cheias, não contrata mais")
	var textos: Array = pc.find_children("*", "Label", true, false).map(func(l): return l.text)
	checar(textos.any(func(t): return Jogo.do_cargo("cozinheiro").all(func(f): return t.contains(str(f["nome"])))), "e a tela diz quem ocupa as vagas")
	Jogo.demitir(Jogo.do_cargo("cozinheiro")[0])
	AppEquipe.abrir_vagas(pc, "cozinheiro")
	await _quadros(5)
	checar(Jogo.tem_vaga("cozinheiro") and _ache(pc, "Contratar").any(func(b): return not b.disabled), "saiu um: a vaga abre de novo")
	AppEquipe.aba = "time"
	AppEquipe._refazer(pc)
	await _quadros(5)
	checar(_ache(pc, "Vaga_cozinheiro").size() == 1 and _ache(pc, "Vaga_zelador").is_empty(), "a equipe mostra onde cabe mais um")
	loja.fechar_tela()
	Jogo.demo = false


func _cozinheiros() -> void:
	var tempos: Array[float] = []
	for quantos in [1, 2]:
		_montar(0)
		_estoque(30)
		Jogo.fase = "aberta"  # cozinheiro só pega pedido com a loja aberta
		loja._proximo_cliente = 9999.0
		for i in quantos:
			Jogo.contratar(_pessoa("cozinheiro"))
		await _quadros(3)
		if quantos == 2:
			checar(_separados(loja.funcionarios_nos), "parados na cozinha, cada um no seu lugar")
		for i in 6:
			_cliente(i + 1)
		var antes: Dictionary = Jogo.estoque_estacao.duplicate()
		var r := await _trabalhar(func(): return loja.lanches_prontos.size() == 6, 240.0, "cozinheiros" if quantos == 2 else "")
		tempos.append(r["t"])
		checar(loja.lanches_prontos.size() == 6, "%d na cozinha: os 6 pedidos saem (%.0f s)" % [quantos, r["t"]])
		var numeros := loja.lanches_prontos.map(func(l): return int(l.lanche["numero"]))
		numeros.sort()
		checar(numeros == [1, 2, 3, 4, 5, 6], "%d na cozinha: cada pedido uma vez só %s" % [quantos, numeros])
		var gastou := {}
		for ing in ["pao", "carne", "queijo", "alface", "tomate"]:
			gastou[ing] = int(antes[ing]) - int(Jogo.estoque_estacao[ing])
		var poupou := 0  # o cozinheiro organizado às vezes aproveita a ponta (Carreira.chance_economia)
		for f in Jogo.funcionarios:
			poupou += int(f.get("economizou", 0))
		checar(gastou["carne"] == 6 and gastou.values().max() == 6 and gastou.values().reduce(func(a, b): return a + b) + poupou == 30,
			"%d na cozinha: gastou o de 6 lanches %s (aproveitou %d)" % [quantos, gastou, poupou])
		if quantos == 2:
			checar(r["juntos"] < 0.02, "ninguém trabalha dentro do outro (%.1f%% do tempo)" % (r["juntos"] * 100.0))
			checar(Jogo.funcionarios.all(func(f): return int(f.get("tarefas_hoje", 0)) >= 2), "os dois cozinham (%s)" % [Jogo.funcionarios.map(func(f): return f.get("tarefas_hoje", 0))])
	checar(tempos[1] < tempos[0] * 0.7, "dois fazem em %.0f s o que um faz em %.0f s" % [tempos[1], tempos[0]])


## Dois cozinheiros e carne pra um: o outro espera chegar mais, sem largar nem cobrar o pão duas vezes.
func _acabou_no_meio() -> void:
	_montar(0)
	_estoque(10)
	Jogo.fase = "aberta"
	loja._proximo_cliente = 9999.0
	for i in 2:
		Jogo.contratar(_pessoa("cozinheiro"))
	_cliente(1)
	_cliente(2)
	await _ate(func(): return loja.funcionarios_nos.all(func(f): return f.estado == "preparando"), 10.0)
	Jogo.estoque_estacao["carne"] = 1
	await _ate(func(): return loja.lanches_prontos.size() == 1, 90.0)
	await _quadros(120)
	checar(loja.lanches_prontos.size() == 1 and int(Jogo.estoque_estacao["pao"]) == 8, "sai um lanche; o outro espera a carne")
	Jogo.estoque_estacao["carne"] = 5
	await _ate(func(): return loja.lanches_prontos.size() == 2, 90.0)
	checar(loja.lanches_prontos.size() == 2 and int(Jogo.estoque_estacao["pao"]) == 8 and int(Jogo.estoque_estacao["carne"]) == 4,
		"chegou carne: termina sem gastar o pão de novo (pão %d, carne %d)" % [Jogo.estoque_estacao["pao"], Jogo.estoque_estacao["carne"]])


func _atendentes() -> void:
	var tempos: Array[float] = []
	for quantos in [1, 2]:
		_montar(1)
		for i in quantos:
			Jogo.contratar(_pessoa("atendente"))
		await _quadros(3)
		checar(loja.guiches().size() == quantos, "%d atendente(s): %d guichê(s)" % [quantos, loja.guiches().size()])
		for i in 6:
			var c := _cliente(i + 1, "fila")
			c.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * (2.0 + 0.6 * i))
			loja.fila_pedido.append(c)
		loja._atualizar_filas()
		var dois := [false]
		var fila: Array = loja.fila_pedido.duplicate()
		var r := await _trabalhar(func():
			dois[0] = dois[0] or loja.funcionarios_nos.filter(func(f): return f.estado == "anotando").size() == 2
			return fila.all(func(c): return is_instance_valid(c) and c.pedido.responsavel == "atendente"), 120.0, "atendentes" if quantos == 2 else "")
		tempos.append(r["t"])
		checar(loja.fila_pedido.is_empty() and loja.esperando.size() == 6 and loja.tickets.size() == 6, "%d no balcão: os 6 anotados uma vez (%.0f s)" % [quantos, r["t"]])
		if quantos == 2:
			checar(dois[0], "os dois anotam ao mesmo tempo")
			checar(range(2).all(func(i): return range(2).any(func(k): return absf((loja.funcionarios_nos[i].global_position - loja.guiches()[k]).x) < 0.3)),
				"cada atendente na frente de um guichê")
			checar(r["juntos"] == 0.0, "cada um no seu guichê")
			var c := _cliente(9, "fila")
			loja.fila_pedido.append(c)
			var c2 := _cliente(10, "fila")
			loja.fila_pedido.append(c2)
			Carreira.treinar(Jogo.funcionarios[0], "velocidade", "rapido")
			await _quadros(3)
			loja._atualizar_filas()
			checar(loja.guiches().size() == 1 and c.estado == "balcao" and c2.estado == "fila", "um foi pro curso: o segundo guichê fecha e a fila se junta")
	checar(tempos[1] < tempos[0] * 0.85, "a fila de 6 anda em %.0f s em vez de %.0f s" % [tempos[1], tempos[0]])


func _garcons() -> void:
	var tempos: Array[float] = []
	for quantos in [1, 2]:
		_montar(0)
		for i in quantos:
			Jogo.contratar(_pessoa("garcom"))
		await _quadros(3)
		if quantos == 2:
			checar(_separados(loja.funcionarios_nos), "os dois esperam lado a lado na janela")
		var gente: Array = []
		for i in 6:
			gente.append(_cliente(i + 1))
			loja.reservar_assento(gente[-1])
		loja._atualizar_filas()
		await _ate(func(): return gente.all(func(c): return c.sentado or c.chegou()), 30.0)
		for i in 6:
			loja.deixar_lanche_pronto({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo", "alface", "tomate"], "pontos_carne": ["ponto"], "numero": i + 1})
		var r := await _trabalhar(func(): return loja.esperando.is_empty(), 120.0)
		tempos.append(r["t"])
		checar(loja.esperando.is_empty() and loja.lanches_prontos.is_empty(), "%d servindo: os 6 recebem (%.0f s)" % [quantos, r["t"]])
		if quantos == 2:
			checar(r["juntos"] < 0.02, "sem um dentro do outro (%.1f%%)" % (r["juntos"] * 100.0))
			checar(Jogo.funcionarios.all(func(f): return int(f.get("tarefas_hoje", 0)) >= 2), "os dois servem")
	checar(tempos[1] < tempos[0] * 0.7, "dois servem em %.0f s o que um serve em %.0f s" % [tempos[1], tempos[0]])


## Um garçom só: com a bandeja tripla leva até três pratos por viagem, e quem desiste no caminho não some com o prato dos outros.
func _garcom_bandejas() -> void:
	var tempos: Array[float] = []
	for bandeja in ["", "bandeja_dupla", "bandeja_tripla"]:
		_montar(0)
		if bandeja != "":
			Jogo.equipamentos.append(bandeja)
		Jogo.contratar(_pessoa("garcom"))
		await _quadros(3)
		var gente: Array = []
		for i in 6:
			gente.append(_cliente(i + 1))
			loja.reservar_assento(gente[-1])
		loja._atualizar_filas()
		await _ate(func(): return gente.all(func(c): return c.sentado or c.chegou()), 30.0)
		for i in 6:
			loja.deixar_lanche_pronto({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo", "alface", "tomate"], "pontos_carne": ["ponto"], "numero": i + 1})
		var g: Ajudante = loja.funcionarios_nos[0]
		var mais := [0]
		var r := await _trabalhar(func():
			mais[0] = maxi(mais[0], g._mais.size())
			return loja.esperando.is_empty(), 160.0)
		tempos.append(r["t"])
		checar(loja.esperando.is_empty() and loja.lanches_prontos.is_empty() and g._mais.is_empty(), "%s: os 6 recebem em %.0f s" % [bandeja if bandeja != "" else "bandeja comum", r["t"]])
		checar(mais[0] == tempos.size() - 1, "levou %d pratos de uma vez" % (mais[0] + 1))
	checar(tempos[1] < tempos[0] and tempos[2] < tempos[1], "cada andar economiza caminhada")
	# no meio da viagem ele para (demissão, curso, soneca): os pratos voltam pra janela
	_montar(0)
	Jogo.equipamentos.append("bandeja_tripla")
	Jogo.contratar(_pessoa("garcom"))
	await _quadros(3)
	for i in 3:
		loja.reservar_assento(_cliente(i + 1))
	for i in 3:
		loja.deixar_lanche_pronto({"tipo": "lanche", "ingredientes": ["pao", "carne"], "pontos_carne": ["ponto"], "numero": i + 1})
	var ga: Ajudante = loja.funcionarios_nos[0]
	await _trabalhar(func(): return ga._mais.size() == 2, 60.0)
	checar(ga._mais.size() == 2 and loja.lanches_prontos.is_empty(), "pegou os três")
	ga._parar_tudo()
	checar(loja.lanches_prontos.size() == 3 and ga._mais.is_empty(), "parou no caminho: os três pratos voltam pra janela (%d)" % loja.lanches_prontos.size())


func _zeladores() -> void:
	_montar(1)
	for i in 2:
		Jogo.contratar(_pessoa("zelador"))
	await _quadros(3)
	checar(_separados(loja.funcionarios_nos), "cada zelador no seu canto")
	for i in 6:
		loja.criar_sujeira()
	var n := loja.sujeiras.size()
	var alvos := [true]
	await _trabalhar(func():
		var s: Array = loja.funcionarios_nos.map(func(f): return f._sujeira).filter(func(x): return x != null and is_instance_valid(x))
		alvos[0] = alvos[0] and (s.size() < 2 or s[0] != s[1])
		return loja.sujeiras.is_empty(), 120.0)
	checar(n >= 4 and loja.sujeiras.is_empty() and alvos[0], "limpam as %d sujeiras sem disputar a mesma" % n)
	checar(Jogo.funcionarios.all(func(f): return int(f.get("tarefas_hoje", 0)) >= 1), "os dois limpam")


func _entregadores() -> void:
	_montar(1)
	var d := loja.delivery
	Jogo.contratar(_pessoa("entregador"))
	Jogo.contratar(_pessoa("entregador"))
	await _quadros(3)
	checar(d.motoboys.size() == 2 and d.motoboys[0].moto.position.distance_to(d.motoboys[1].moto.position) > 1.6, "duas motos na calçada, uma do lado da outra")
	await _foto("motos", Vector3(6.0, 2.4, 17.5), Vector3(6.2, 0.7, 11.0))
	Jogo.fase = "aberta"
	d._proximo = 9999.0
	var pedidos: Array = []
	for i in 2:
		var e := d.novo_pedido()
		pedidos.append(e)
		loja.jogador.segurar({"tipo": "lanche", "ingredientes": (e["pedido"] as Pedido).esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]})
		d.interagir_entregador(loja.jogador, d.motoboys[1 - i])
	checar(d.motoboys.all(func(m): return not m.viagem.is_empty()), "saem as duas entregas ao mesmo tempo")
	checar(d.motoboys[1].viagem == pedidos[0], "leva quem você escolheu")
	checar(d.motoboy_livre() == null and not d.ocioso(), "ninguém na loja, e o dia não fecha")
	var mapa := TelaMapa.new()
	mapa.loja = loja
	loja.abrir_tela(mapa)
	for m in d.motoboys:
		m.viagem["t"] = float(m.viagem["ida"]) * (0.4 + 0.4 * m.lugar)
	await _quadros(5)
	checar(is_instance_valid(mapa) and mapa.is_inside_tree(), "o mapa da cidade abre com as duas na rua")
	if _pasta != "":
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_pasta.path_join("mapa.png"))
		RenderingServer.render_loop_enabled = false
	loja.fechar_tela()
	var terceiro := d.novo_pedido()
	checar(d.sair({"tipo": "lanche", "ingredientes": []}).is_empty() and terceiro["estado"] == "cozinha", "sem moto livre, o lanche espera")
	loja.jogador.segurar({"tipo": "lanche", "ingredientes": ["pao"]})
	d.interagir_entregador(loja.jogador)
	checar(loja.jogador.segura("lanche"), "e fica na sua mão")
	loja.jogador.esvaziar_mao()
	d.pedidos.erase(terceiro)
	var fica: Dictionary = Jogo.funcionarios[0]
	var sai: Dictionary = Jogo.funcionarios[1]
	var dinheiros := loja.dinheiros.size()
	Jogo.demitir(sai)
	checar(d.motoboys.size() == 2, "demitido na rua: termina a entrega")
	await _ate(func(): return d.ocioso(), 200.0)
	await _quadros(2)
	checar(not d.motoboys[0].corpo.visible or not d.motoboys[0]._andando.visible, "na volta, ele só desce quando a moto para")
	await _ate(func(): return d.motoboys[0].corpo.visible, 6.0)
	checar(d.motoboys[0].corpo.visible and d.motoboys[0].moto.position.distance_to(d.motoboys[0].vaga_moto()) < 0.01, "e a moto para no lugar dela")
	checar(d.ocioso() and loja.dinheiros.size() > dinheiros, "as duas voltam com o dinheiro")
	checar(d.motoboys.size() == 1 and is_same(d.motoboys[0].dados, fica), "e só então ele vai embora")
	checar(int(fica.get("entregas", 0)) == 1 and int(sai.get("entregas", 0)) == 1, "cada um conta a entrega que fez")


func _filial() -> void:
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.nivel = 10
	Imperio.montar_demo("terreno05")
	var id: String = Imperio.unidades().keys().filter(func(k): return k != Imperio.MATRIZ)[0]
	var limite := Jogo.limite_cargo("cozinheiro", 0)
	for i in 4:
		Jogo.funcionarios.append(_pessoa("cozinheiro"))
	var foi := 0
	for f in Jogo.funcionarios.duplicate():
		foi += int(Imperio.transferir_funcionario(f, Imperio.MATRIZ, id))
	checar(Imperio.do_cargo(id, "cozinheiro").size() == limite and foi == limite - 1, "a transferência respeita as vagas da filial (%d)" % limite)
	# dois zeladores gastam menos o prédio que um
	var gasto: Array[float] = []
	for quantos in [1, 2]:
		var total := 0.0
		for i in 12:
			var u: Dictionary = Imperio.unidade(id)
			u["condicao"] = 100.0
			var eq: Array = Imperio.campo(id, "funcionarios")
			for f in eq.duplicate():
				if f["funcao"] == "zelador":
					eq.erase(f)
			for k in quantos:
				eq.append(_pessoa("zelador"))
			var rng := RandomNumberGenerator.new()
			rng.seed = i
			u["ordens"] = {"contratar": false, "demitir": false, "consertar": false}
			Imperio.simular(id, rng)
			total += 100.0 - float(u["condicao"])
		gasto.append(total)
	checar(gasto[1] < gasto[0], "dois zeladores conservam mais o prédio (%.0f contra %.0f)" % [gasto[1], gasto[0]])


func _save() -> void:
	_montar(1)
	for f in ["cozinheiro", "cozinheiro", "garcom", "garcom", "entregador", "entregador"]:
		Jogo.contratar(_pessoa(f))
	var ids := Jogo.funcionarios.map(func(f): return f["id"])
	Jogo.salvar()
	loja.free()
	Jogo.funcionarios = []
	checar(Jogo.carregar() and Jogo.funcionarios.map(func(f): return f["id"]) == ids, "salva e carrega todos")
	loja = Loja.new()
	add_child(loja)
	await _quadros(5)
	checar(loja.funcionarios_nos.size() == 4 and loja.delivery.motoboys.size() == 2, "e todos voltam pra loja")


# --- Apoio ------------------------------------------------------------------------------------------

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


func _estoque(n: int) -> void:
	for ing in ["pao", "carne", "queijo", "alface", "tomate"]:
		Jogo.estoque_estacao[ing] = n


## Habilidades na média e característica neutra: o tempo só muda pela quantidade de gente.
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


## Deixa trabalhar até `fim`. {t: segundos de jogo, juntos: parte do tempo com dois parados no mesmo lugar}
func _trabalhar(fim: Callable, limite: float, foto := "") -> Dictionary:
	var t := 0.0
	var n := 0
	var juntos := 0
	var tirou := false
	while t < limite and not fim.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		n += 1
		juntos += int(not _separados(loja.funcionarios_nos.filter(func(f): return f._rota.is_empty())))
		if foto != "" and not tirou and loja.funcionarios_nos.all(func(f): return f._rota.is_empty() and f.estado != "livre"):
			tirou = true
			var meio: Vector3 = (loja.funcionarios_nos[0].global_position + loja.funcionarios_nos[1].global_position) / 2.0
			if foto == "atendentes":
				await _foto(foto, meio + loja.frente_balcao * 5.4 + Vector3(1.0, 2.6, 0), meio + Vector3(0, 0.6, 0))
			else:
				await _foto(foto, meio + Vector3(2.9, 2.0, 0.6), meio + Vector3(0, 0.7, 0))
	return {"t": t, "juntos": float(juntos) / maxi(n, 1)}


func _separados(lista: Array) -> bool:
	for i in lista.size():
		for k in i:
			if lista[i].global_position.distance_to(lista[k].global_position) < 0.5:
				return false
	return true


func _ate(fim: Callable, limite: float) -> void:
	var t := 0.0
	while t < limite and not fim.call():
		await get_tree().process_frame
		t += get_process_delta_time()


func _ache(raiz: Node, nome: String) -> Array:
	return raiz.find_children("*", "Button", true, false).filter(func(b): return str(b.name).begins_with(nome) and not b.is_queued_for_deletion())


func _foto(nome: String, de: Vector3, pra: Vector3) -> void:
	if _pasta == "":
		return
	var cam := Camera3D.new()
	cam.fov = 60
	loja.add_child(cam)
	cam.global_position = de
	cam.look_at(pra)
	cam.current = true
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	print("print ", nome)
	cam.queue_free()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
