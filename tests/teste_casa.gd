extends "res://tests/caso.gd"
## Casa do personagem: entrar e sair, decorar, salvar e carregar, comprar, mudar sem perder móvel, depósito loja e casa,
## dormir e o que cada coisa faz.  godot --headless res://tests/teste_casa.tscn [-- _nome_da_prova]

var l: Loja


func provas() -> Array:
	return [_dados, _entrar, _andar, _decorar, _toque, _salvar, _comprar, _mudar, _deposito, _dia, _telas]


func _abrir(nivel := 8) -> void:
	l = await nova_loja("lanchonete", nivel)
	Casa.esquecer()


func _dentro() -> InteriorCasa:
	l.jogador.global_position = (l.casas.portas[Casa.atual()] as Node3D).to_global(Vector3(0, 0.3, 1.5))
	await esperar(0.1)
	l.casas.entrar(l.jogador)
	await ate(func(): return l.casas.dentro() and not l.casas._passando)
	return l.casas.interior


func _ponto(no: Node, uso: String) -> PontoToque:
	for p in no.find_children("*", "StaticBody3D", true, false):
		if p is PontoToque and p.acao(l.jogador) == Dados.t("casa_acao_" + uso):
			return p
	return null


func _nomes() -> Array:
	var r: Array = Casa.estado()["moveis"].map(func(m): return str(m["id"]))
	r.append_array(Casa.deposito())
	r.sort()
	return r


## Nada dentro de parede nem de outro móvel, e tudo alcançável.
func _arrumada() -> bool:
	var ms: Array = Casa.estado()["moveis"]
	for i in ms.size():
		var fora: Array = [i]
		fora.append_array(PlantaCasa.em_cima_de(i))
		var m := PlantaCasa.motivo(str(ms[i]["id"]), ms[i], fora, false)
		if m != "":
			print("    ", ms[i], " ", m)
			return false
	return PlantaCasa.da_pra_andar()


func _dados() -> void:
	await _abrir()
	var d := Casa.dados()
	var todos: Array = d["moveis"].keys()
	for g in d["loja"].values():
		todos.append_array(g)
	todos.append_array(d["usos"].keys())
	todos.append_array(d["mobilia_inicial"].map(func(m): return m["id"]))
	var ruins := todos.filter(func(id): return Casa.peca(id).is_empty() or not Casa.aceita(id) or not Dados.textos.has("peca_" + str(id)))
	checar(ruins.is_empty(), "todo móvel citado existe, é de casa e tem nome %s" % [ruins])
	var sem_malha := []
	for id: String in d["moveis"]:
		var a := MoveisCasa.malha(id).get_aabb()
		var t: Vector3 = Casa.peca(id)["tamanho"]
		if a.size.x > t.x + 0.13 or a.size.y > t.y + 0.14 or a.size.z > t.z + 0.13 or a.position.y < -0.02:
			sem_malha.append([id, a, t])
	checar(sem_malha.is_empty(), "as malhas respeitam a medida de cada móvel %s" % [sem_malha])
	for id: String in d["ordem"]:
		Casa.estado()["tem"].append(id)
		Casa.estado()["moveis"] = []
		Casa.estado()["atual"] = id
		checar(PlantaCasa.da_pra_andar(), "%s vazia: dá pra andar em todo cômodo" % id)


func _entrar() -> void:
	await _abrir()
	checar(l.casas.portas.size() == 4 and l.casas.interior == null, "quatro portas, e o interior só existe com ele por perto")
	checar(_arrumada(), "a kitnet já vem arrumada")
	var i := await _dentro()
	var p := l.jogador.global_position
	checar(l.casas.dentro() and p.distance_to(i.global_position) < 5.0, "entrou")
	checar(Casa.estado()["conheceu"] and Acontecimentos.quantos("casa_nova") == 1, "conhecer a casa vira acontecimento")
	await esperar(0.4)
	checar(l.jogador.is_on_floor() and absf(l.jogador.global_position.y - i.global_position.y) < 0.2, "em pé no chão de casa")
	_ponto(i, "sair").interagir(l.jogador)
	await ate(func(): return not l.casas.dentro() and not l.casas._passando)
	checar(l.jogador.global_position.distance_to((l.casas.portas["kitnet"] as Node3D).global_position) < 3.0 and not l.jogador.bloqueado, "saiu na porta, solto")
	if l.moto != null:
		l.moto.subir(l.jogador)
		await ate(func(): return l.jogador.moto != null)
		l.casas.entrar(l.jogador)
		await ate(func(): return l.casas.dentro() and not l.casas._passando)
		checar(l.jogador.moto == null and l.casas.dentro() and l.moto.global_position.y < 50.0, "de moto: desce, entra, e a moto fica na rua")
		l.casas.sair(l.jogador)
		await ate(func(): return not l.casas.dentro() and not l.casas._passando)
	l.jogador.global_position = Vector3(60, 0.3, 60)
	await ate(func(): return l.casas.interior == null)
	checar(l.casas.interior == null, "longe, o interior some")


## Anda de verdade, com colisão: da porta até o fundo.
func _andar() -> void:
	await _abrir()
	var i := await _dentro()
	l.jogador.rotation.y = 0.0
	var de := l.jogador.global_position
	Input.action_press("mover_frente")
	await esperar(0.9)
	Input.action_release("mover_frente")
	checar(l.jogador.global_position.distance_to(de) > 1.0, "andou %.1f m lá dentro" % l.jogador.global_position.distance_to(de))
	l.jogador.global_position = i.to_global(Vector3(2.0, 0.1, 0))
	Input.action_press("mover_frente")
	await esperar(2.0)
	Input.action_release("mover_frente")
	checar(PlantaCasa.interior().has_point(Vector2(i.to_local(l.jogador.global_position).x, i.to_local(l.jogador.global_position).z)), "a parede segura")
	Casa.fazer("cafe")
	Casa.fazer("banho")
	checar(is_equal_approx(Casa.disposicao(), 1.06), "café e banho: anda 6% mais ligeiro")
	Jogo.dia += 1
	checar(is_equal_approx(Casa.disposicao(), 1.0), "e no dia seguinte volta ao normal")


func _abrir_decorar(i: InteriorCasa, com := "") -> ModoDecorar:
	i.decorar(com)
	await quadros(3)
	return l._tela_aberta as ModoDecorar


func quadros(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _indice(id: String) -> int:
	var ms: Array = Casa.estado()["moveis"]
	for k in ms.size():
		if ms[k]["id"] == id:
			return k
	return -1


func _decorar() -> void:
	await _abrir()
	var i := await _dentro()
	Casa.comprar_movel("casa_puff")
	Casa.comprar_movel("casa_tapete_fofo")
	Casa.comprar_movel("planta_flor")
	var t := await _abrir_decorar(i, "caixa")
	checar(t != null and t.carregando() and t._mao["id"] == "casa_puff", "a caixa abre com o puff na mão")
	checar(t.colocar() and _indice("casa_puff") >= 0 and Casa.estado()["caixas"].size() == 2, "colocou o puff")
	t.pegar_da_caixa()
	checar(t.colocar() and _indice("casa_tapete_fofo") >= 0, "o tapete pode ficar embaixo dos móveis")
	var n: int = Casa.estado()["moveis"].size()
	t.levantar(_indice("casa_puff"))
	t.levar(PlantaCasa.entrada())
	checar(t._mao["erro"] == "casa_tapa_porta" and not t.colocar(), "não deixa tapar a porta")
	t.levar(Vector2(-2.5, -2.1))
	checar(t._mao["erro"] == "casa_ocupado", "nem em cima do vaso")
	t.desistir()
	checar(Casa.estado()["moveis"].size() == n and not t.carregando(), "desistir devolve pro lugar")
	# o que está em cima do móvel anda e gira junto
	var base := -1
	for k in Casa.estado()["moveis"].size():
		if not PlantaCasa.em_cima_de(k).is_empty():
			base = k
	checar(base >= 0, "tem coisa em cima de móvel na kitnet")
	if base >= 0:
		var em_cima := PlantaCasa.em_cima_de(base)[0]
		var b: Dictionary = Casa.estado()["moveis"][base]
		var o: Dictionary = Casa.estado()["moveis"][em_cima]
		var antes := Vector2(o["x"], o["z"])
		var livre := PlantaCasa.lugar_livre(str(b["id"]), Vector2.ZERO, int(b["g"]) + 1)
		t.levantar(base)
		t._mao["lugar"] = livre
		t._conferir_lugar()
		checar(t.colocar() and Vector2(o["x"], o["z"]) != antes and PlantaCasa.em_cima_de(base).has(em_cima), "mudou a base, foi junto o que estava em cima")
	t._marcado = _indice("casa_puff")
	checar(t.guardar() and Casa.deposito().has("casa_puff") and _indice("casa_puff") < 0, "guardou no depósito")
	t.pegar_do_deposito("casa_puff")
	checar(t.carregando() and t.colocar() and Casa.deposito().is_empty(), "e trouxe de volta")
	var din := Jogo.dinheiro
	t._trocar_aba("parede")
	t._pintar("menta")
	checar(Casa.estado()["parede"] == "menta" and Jogo.dinheiro < din, "pintou a parede (pagou uma vez)")
	din = Jogo.dinheiro
	t._pintar("manteiga")
	t._pintar("menta")
	checar(Jogo.dinheiro == din, "cor comprada fica: trocar de volta é de graça")
	t.terminar()
	await quadros(2)
	checar(not l.tem_tela_aberta() and not l.jogador.bloqueado and _arrumada(), "saiu do modo e a casa continua andável")


## Dedo na tela e teclado, pelos eventos de verdade.
func _toque() -> void:
	await _abrir()
	Casa.estado()["moveis"] = [{"id": "casa_puff", "x": 0.0, "z": 0.0, "y": 0.0, "g": 0}]
	var i := await _dentro()
	var t := await _abrir_decorar(i)
	var tela := func(x: float, z: float) -> Vector2: return t._cam.unproject_position(i.to_global(Vector3(x, 0.1, z)))
	var de: Vector2 = tela.call(0.0, 0.0)
	var ate_la: Vector2 = tela.call(1.5, 0.5)
	t._gui_input(_clique(de, true))
	checar(t.carregando(), "o dedo pega o móvel")
	for k in 6:
		var m := InputEventMouseMotion.new()
		m.position = de.lerp(ate_la, (k + 1) / 6.0)
		m.relative = (ate_la - de) / 6.0
		t._gui_input(m)
	t._gui_input(_clique(ate_la, false))
	var p: Dictionary = Casa.estado()["moveis"][0]
	checar(not t.carregando() and Vector2(p["x"], p["z"]).distance_to(Vector2(1.5, 0.5)) < 0.26, "arrastou e soltou em %s" % [Vector2(p["x"], p["z"])])
	t._gui_input(_clique(ate_la, true))
	t._gui_input(_clique(ate_la, false))
	checar(not t.carregando() and t._marcado == 0, "um toque só marca")
	t._bt["girar"].pressed.emit()
	checar(int(p["g"]) == 1, "o botão girar gira")
	t._cursor = Vector2(p["x"], p["z"])
	_tecla(t, "interagir_tecla")
	checar(t.carregando(), "a tecla pega o que está no cursor")
	var x := float(p["x"])
	Input.action_press("mover_esquerda")
	await esperar(0.5)
	Input.action_release("mover_esquerda")
	_tecla(t, "interagir_tecla")
	checar(not t.carregando() and float(p["x"]) < x - 0.4, "as setas levam e a tecla coloca (%.2f -> %.2f)" % [x, p["x"]])
	_tecla(t, "vender")
	checar(Casa.deposito() == ["casa_puff"], "a tecla de vender guarda")
	_tecla(t, "receitas")
	checar(t.carregando(), "a do livro puxa do depósito")
	_tecla(t, "pausa")
	_tecla(t, "pausa")
	await quadros(2)
	checar(not l.tem_tela_aberta(), "Esc larga, Esc de novo termina")


func _clique(p: Vector2, desce: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = desce
	return e


func _tecla(t: ModoDecorar, acao: String) -> void:
	var e := InputEventAction.new()
	e.action = acao
	e.pressed = true
	t._input(e)


func _salvar() -> void:
	await _abrir()
	Casa.comprar_movel("casa_violao")
	Casa.estado()["moveis"][0]["x"] = 1.25
	Casa.pintar("piso", "carpete")
	Jogo.salvar()
	var antes := JSON.stringify(Casa.estado())
	Jogo.extras.erase("casa")
	checar(Jogo.carregar(), "carregou")
	checar(JSON.stringify(Casa.estado()) == antes or JSON.parse_string(antes) == JSON.parse_string(JSON.stringify(Casa.estado())), "a casa volta igualzinha")
	var i := await _dentro()
	checar(i != null and i.moveis().size() == Casa.estado()["moveis"].size() and _ponto(i, "sair") != null, "e monta a partir do save")


func _comprar() -> void:
	await _abrir()
	Jogo.dinheiro = 100.0
	checar(not Casa.comprar("apartamento") and Casa.atual() == "kitnet", "sem dinheiro não compra")
	checar(not Casa.comprar_movel("casa_piano") and Casa.estado()["caixas"].is_empty(), "nem o piano")
	Jogo.nivel = 1
	Jogo.dinheiro = 999999.0
	checar(Casa.motivo_comprar("mansao") == Dados.t("casa_nivel", {"n": 14}), "mansão pede nível")
	Jogo.nivel = 20
	Jogo.dinheiro = 200000.0
	var din := Jogo.dinheiro
	checar(Casa.comprar_movel("casa_piano") and is_equal_approx(din - Jogo.dinheiro, float(Casa.peca("casa_piano")["preco"])), "piano comprado pelo preço certo")
	l.abrir_computador("casa_moveis")
	await quadros(4)
	var card := l._tela_aberta.find_child("Casa_casa_puff", true, false)
	if card == null:
		AppCasa.grupo = "sala"
		(l._tela_aberta as TelaComputador)._mostrar_aba("casa_moveis")
		await quadros(3)
		card = l._tela_aberta.find_child("Casa_casa_puff", true, false)
	checar(card != null, "o app tem o cartão do puff")
	if card != null:
		(card.find_child("Comprar", true, false) as Button).pressed.emit()
		checar(Casa.estado()["caixas"] == ["casa_piano", "casa_puff"], "o botão compra e a caixa vai pra entrada")
	(l._tela_aberta as TelaComputador)._mostrar_aba("casa")
	await quadros(3)
	l._tela_aberta.find_child("Moradia_apartamento", true, false).pressed.emit()
	await quadros(3)
	din = Jogo.dinheiro
	l._tela_aberta.find_child("Comprar", true, false).pressed.emit()
	checar(Casa.atual() == "apartamento" and is_equal_approx(din - Jogo.dinheiro, 3800.0), "comprou o apartamento no computador")


func _mudar() -> void:
	await _abrir(20)
	Jogo.dinheiro = 200000.0
	for id in ["casa_piano", "casa_violao", "planta_flor", "casa_quadro_praia"]:
		var p := PlantaCasa.lugar_livre(id, Vector2(1, 0))
		if not p.is_empty():
			p["id"] = id
			Casa.estado()["moveis"].append(p)
	Casa.deposito().append("casa_puff")
	var nomes := _nomes()
	await _dentro()
	for id: String in ["apartamento", "casa", "mansao", "kitnet"]:
		var ok := Casa.comprar(id) if not Casa.tem(id) else Casa.mudar(id)
		await quadros(3)
		checar(ok and _nomes() == nomes, "%s: nenhum móvel se perdeu (%d no depósito)" % [id, Casa.deposito().size()])
		checar(_arrumada(), "%s: tudo no lugar e dá pra andar" % id)
		checar(l.casas.interior.moradia == id and l.jogador.global_position.distance_to(l.casas.interior.to_global(l.casas.interior.entrada())) < 0.5, "%s: ele acorda na casa nova" % id)
	l.casas.sair(l.jogador)
	await ate(func(): return not l.casas.dentro() and not l.casas._passando)
	checar(l.jogador.global_position.distance_to((l.casas.portas["kitnet"] as Node3D).global_position) < 3.0, "e sai na rua certa")


func _deposito() -> void:
	await _abrir()
	var objeto: ObjetoLoja
	for p in l.pecas:
		if is_instance_valid(p) and p is ObjetoLoja and not p.get_meta("dados", {}).get("gratis", false) and Casa.aceita(str(p.get_meta("dados", {}).get("id", ""))) and str(Dados.peca(str(p.get_meta("dados")["id"])).get("grupo", "")) == "decoracao":
			objeto = p
			break
	if objeto == null:
		for p in l.pecas:
			if is_instance_valid(p) and p.has_meta("dados") and str(p.get_meta("dados")["id"]).begins_with("cadeira"):
				objeto = p
				break
	checar(objeto != null, "a loja tem um móvel que serve em casa")
	if objeto == null:
		return
	var id := str(objeto.get_meta("dados")["id"])
	var na_loja: int = l.layout["pecas"].size()
	l.construcao.levantar(objeto, l.jogador)
	await quadros(2)
	checar(l.construcao.id == id, "pegou %s na loja" % id)
	var motivo := Casa.mandar_da_loja(l.construcao, l.jogador)
	checar(motivo == "" and Casa.deposito() == [id] and l.layout["pecas"].size() == na_loja - 1, "mandou pra casa %s" % motivo)
	checar(l.construcao.id == "", "a mão ficou livre")
	checar(Casa.levar_pra_loja(id, l) and Casa.deposito().is_empty() and Jogo.encomendas.has(id), "e voltou pra loja, no caminhão")
	for k in Casa.capacidade():
		Casa.deposito().append("casa_puff")
	checar(Casa.deposito_cheio() and not Casa.levar_pra_loja("casa_puff", l), "depósito cheio avisa; móvel de casa não vai pra loja")


func _dia() -> void:
	await _abrir()
	var i := await _dentro()
	Jogo.dia = 1
	checar(Casa.motivo_folga(l) != "", "no primeiro dia não tem folga")
	Jogo.dia = 4
	Jogo.fase = "aberta"
	checar(Casa.motivo_folga(l) != "" and not Casa.folgar(l), "com a loja aberta também não")
	Jogo.fase = "fechada"
	checar(Casa.motivo_folga(l) == "", "antes de abrir, pode")
	_ponto(i, "dormir").interagir(l.jogador)
	await quadros(2)
	checar(l._tela_aberta is TelaDormir, "deitar abre a escolha")
	l._tela_aberta.find_child("Cochilar", true, false).pressed.emit()
	await ate(func(): return Casa.ja_fez("cochilo") and not l.jogador.bloqueado)
	checar(Casa.ja_fez("cochilo") and Casa.disposicao() > 1.0, "cochilou")
	var din := Jogo.dinheiro
	_ponto(i, "dormir").interagir(l.jogador)
	await quadros(2)
	l._tela_aberta.find_child("Folga", true, false).pressed.emit()
	await ate(func(): return Jogo.dia == 5 and Jogo.fase == "fechada", 20.0)
	checar(Jogo.dia == 5 and Jogo.fase == "fechada", "dormiu até o dia 5")
	checar(Jogo.dinheiro <= din, "as contas do dia foram pagas")
	await ate(func(): return not l.tem_tela_aberta() or not l.jogador.bloqueado, 3.0)
	checar(l.casas.dentro() and l.jogador.global_position.distance_to(i.global_position) < 6.0, "acorda em casa")
	checar(not Casa.ja_fez("cochilo"), "dia novo, tudo de novo")
	# planta, TV, livro, música, horta
	Casa.estado()["moveis"].append({"id": "planta_flor", "x": 1.0, "z": 0.5, "y": 0.0, "g": 0})
	i.refazer_moveis()
	await quadros(2)
	for k in 4:
		var r := _ponto(i, "regar")
		if r != null:
			r.interagir(l.jogador)
		Jogo.dia += 1
		await quadros(2)
	checar(Casa.estado()["moveis"].any(func(m): return int(m.get("vico", 0)) >= 3), "planta regada quatro dias: cresce e dá flor")
	Acontecimentos.registrar("casa_decorada", {"nome": "Kitnet", "estrelas": 3})
	checar(Casa.noticias()[0].contains("3"), "a TV conta o que aconteceu: %s" % Casa.noticias()[0])
	Casa.estado()["moveis"].append_array([{"id": "casa_rack_tv", "x": 2.0, "z": 0.0, "y": 0.0, "g": 3}, {"id": "casa_violao", "x": 2.5, "z": 1.0, "y": 0.0, "g": 0}, {"id": "casa_estante_livros", "x": 0.0, "z": -2.2, "y": 0.0, "g": 0}])
	i.refazer_moveis()
	await quadros(2)
	_ponto(i, "tv").interagir(l.jogador)
	checar(i.find_child("Tela", true, false) != null, "a notícia passa na tela da TV")
	var xp := Jogo.xp
	_ponto(i, "ler").interagir(l.jogador)
	checar(Jogo.xp == xp + 5 and _ponto(i, "ler") == null, "ler dá um tiquinho de experiência, uma vez por dia")
	_ponto(i, "tocar").interagir(l.jogador)
	checar(i._tocando, "tocou o violão")
	Casa.estado()["tem"].append("casa")
	Casa.mudar("casa")
	checar(Casa.dias_da_horta() == 2 and Casa.colher() == "", "a horta demora dois dias")
	Jogo.dia += 2
	var antes := JSON.stringify(Jogo.estoque_reserva)
	checar(Casa.colher() != "" and JSON.stringify(Jogo.estoque_reserva) != antes, "a colheita vai pro estoque da loja")


## O convite e as telas da casa, nas três línguas.
func _telas() -> void:
	await _abrir(3)
	Jogo.dia = 1
	checar(not Casa.convidar(), "no dia 1 ninguém convida")
	Jogo.dia = 2
	checar(Casa.convidar() and not Casa.pino_na_porta(), "no dia 2 tem envelope")
	l.casas._ler_bilhete(l.jogador)
	checar(Casa.pino_na_porta() and l.casas._pino != null and not Casa.convidar(), "leu: o pino vai pra porta")
	for id: String in ["apartamento", "casa", "mansao"]:
		l.casas._tocar_porta(l.jogador, id)
		await quadros(2)
		checar(l._tela_aberta is TelaMoradia and (l._tela_aberta.find_child("Comprar", true, false) as Button).disabled == (Casa.motivo_comprar(id) != ""), "a porta de %s mostra a ficha" % id)
		l.fechar_tela()
	for lingua in ["en", "es", "pt"]:
		Dados.definir_idioma(lingua, false)
		l.casas.atualizar()
		checar(not (l.casas.portas["casa"].get_node("Placa") as Label3D).text.begins_with("casa_"), "placa em " + lingua)
	for c: Dictionary in CmdCasa.comandos(l):
		if c.has("acao"):
			c["acao"].call()
			await esperar(0.7)
	checar(true, "comandos do Mod Menu rodam")
	CmdCasa.dar("mansao")
	CmdCasa.encher()
	checar(_arrumada() and Casa.estado()["moveis"].size() > 45, "a mansão cheia (%d móveis) ainda dá pra andar" % Casa.estado()["moveis"].size())
