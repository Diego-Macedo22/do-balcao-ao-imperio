extends "res://tests/caso.gd"
## Grupos que esperam mesa, mesa VIP e o cozinheiro que pega o que você anotou.
## godot --headless --fixed-fps 60 res://tests/teste_grupos.tscn [-- <prova>...]


func provas() -> Array:
	return [_moveis, _senta_e_pede, _limites, _mesa_so_vip, _vip_paga_mais, _equipe_recebe, _longe_sem_garcom, _desiste, _so_se_couber, _guarda_a_mesa, _sorteio, _fecha_com_turma, _cozinha_o_seu, _sem_fantasma, _cabeca_nua, _sem_bone, _visor_do_caixa, _caderninho_da_pausa]


func _pronta(equipe: Array = [], nivel := 10) -> Loja:
	Jogo.funcionarios.clear()
	var loja := await nova_loja("lanchonete", nivel)
	seed(11)
	loja._rng.seed = 11
	Jogo.dia = 8
	for ing in Dados.produtos:
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao()
		Jogo.estoque_reserva[ing] = 30
	for f in equipe:
		Jogo.contratar({"nome": "Tati %s" % f, "trait": "cantor", "funcao": f, "salario": 30.0})
	loja.jogador.global_position = Vector3(0, 0.1, 4.0)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.delivery._proximo = 9999.0
	return loja


## Mesa com `n` cadeiras em volta, no meio do salão. Tira o que a loja já tinha de mesa e cadeira.
func _por_mesa(loja: Loja, id: String, n: int, cadeira := "cadeira_madeira", pos := Vector3(1.2, 0, 3.6)) -> ObjetoLoja:
	var m: ObjetoLoja = loja.colocar_peca({"id": id, "pos": [pos.x, 0, pos.z]})
	var t: Vector3 = m.tamanho
	var lado := ceili(n / 2.0)
	for k in n:
		var cima := k >= lado
		var i := k - lado if cima else k
		var q := n - lado if cima else lado
		loja.colocar_peca({"id": cadeira, "pos": [pos.x + (i - (q - 1) / 2.0) * minf(0.62, t.x / q), 0, pos.z + (t.z / 2.0 + 0.3) * (-1.0 if cima else 1.0)], "giro": 0 if cima else 180})
	loja.reconstruir_navegacao()
	return m


func _limpar_salao(loja: Loja) -> void:
	for o in loja.pecas.duplicate():
		if is_instance_valid(o) and (o.id_peca == "mesa" or Dados.peca(o.id_peca).has("assento")):
			_tirar(loja, o)


func _s(t: float) -> void:
	var passou := 0.0
	while passou < t:
		await get_tree().process_frame
		passou += get_process_delta_time()


func _ate_s(f: Callable, t: float) -> bool:
	var passou := 0.0
	while passou < t and not f.call():
		await get_tree().process_frame
		passou += get_process_delta_time()
	return f.call()


func _moveis() -> void:
	for id in ["mesa_familia", "mesa_grande", "mesa_vip", "cadeira_vip"]:
		checar(not Dados.peca(id).is_empty() and ResourceLoader.exists("res://assets/modelos/decoracao/%s.glb" % id), id + " está no catálogo e tem modelo")
		checar(Dados.t("peca_" + id) != "peca_" + id and Dados.progressao["moveis"].has(id), id + " tem nome e nível")
	var loja := await _pronta()
	_limpar_salao(loja)
	for d in [["mesa_familia", 6], ["mesa_grande", 8]]:
		var m := _por_mesa(loja, d[0], d[1])
		checar(int(loja.recepcao.livres().get(m, 0)) == d[1], "%s senta %d (deu %d)" % [d[0], d[1], int(loja.recepcao.livres().get(m, 0))])
		_limpar_salao(loja)
		_tirar(loja, m)
	var v := _por_mesa(loja, "mesa_vip", 4, "cadeira_vip")
	checar(int(loja.recepcao.livres(true).get(v, 0)) == 4 and loja.recepcao.livres().is_empty(), "mesa VIP senta 4 e não conta pra grupo comum")


func _senta_e_pede() -> void:
	var loja := await _pronta(["cozinheiro"])
	_limpar_salao(loja)
	var m := _por_mesa(loja, "mesa_familia", 6)
	var j := loja.jogador
	var g := loja.recepcao.chegar(6, loja._rng, "familia")
	checar(g.membros.size() == 6 and loja.fila_pedido.is_empty(), "seis chegam e ninguém entope o balcão")
	checar(g.pessoas.any(func(p): return (GrupoMesa.regra("criancas") as Array).has(p["modelo"])), "família tem criança")
	checar(await _ate_s(func(): return g.fase == "esperando", 25.0), "esperam na entrada")
	checar(g.lider().acao(j).contains("6"), "ação de levar: " + g.lider().acao(j))
	g.lider().interagir(j)
	checar(g.fase == "seguindo" and loja.recepcao._marcas.size() == 1, "seguem você, e a mesa que serve fica marcada")
	j.global_position = Vector3(-2.5, 0.1, 3.0)
	await _s(4.0)
	checar(g.vivos().all(func(c): return c.global_position.distance_to(j.global_position) < 6.5), "a turma veio atrás")
	j.global_position = m.global_position + Vector3(-1.6, 0.1, 0)
	j.rotation.y = -PI / 2
	await _s(0.3)
	checar(j.alvo is Recepcao.AlvoMesa and j.acao_atual.contains("6"), "mirando a mesa: " + j.acao_atual)
	j.interagir()
	checar(g.fase == "sentando" and loja.recepcao._marcas.is_empty(), "foram sentar")
	checar(await _ate_s(func(): return g.fase == "pedir", 30.0), "todos sentados")
	checar(g.membros.all(func(c): return c.sentado and c.assento["mesa"] == m), "os seis na mesma mesa")
	await _s(0.3)
	checar(j.acao_atual == Dados.t("gr_acao_anotar", {"n": 6}), "perto da mesa dá pra anotar: " + j.acao_atual)
	j.interagir()
	checar(loja.tickets.size() == 6 and g.membros.all(func(c): return c.estado == "esperando" and c.pedido.responsavel == "jogador"), "seis comandas de uma vez")
	checar(loja.recepcao.grupos.is_empty(), "a recepção já pode receber outro grupo")
	for c: Cliente in g.membros.duplicate():
		c.levou_jogador = true
		c.receber_lanche({"ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if c.pedido.fritas else "", "bebida": c.pedido.bebida, "extra": c.pedido.extra, "numero": c.numero, "do_jogador": true}, 1.0)
	checar(g.membros.all(func(c): return c.estado == "comendo"), "cabem os seis pratos na mesa")
	checar(g.completa() and float(g.membros[-1].pagamento["gorjeta"]) >= 12.0, "comeram juntos: brinde pela mesa toda")
	checar(await _ate_s(func(): return g.membros.all(func(c): return not is_instance_valid(c) or c.estado == "saindo"), 30.0), "comem e vão embora")


func _limites() -> void:
	var loja := await _pronta()
	_limpar_salao(loja)
	var m := _por_mesa(loja, "mesa_familia", 6)
	var pequena := _por_mesa(loja, "mesa", 2, "cadeira_madeira", Vector3(-2.6, 0, 4.6))
	# quem vem sozinho senta na pequena
	var p := Pedido.new()
	p.receita = "x_burger"
	loja._numero_cliente += 1
	var so := loja._entrar(p, "normal", {})
	loja.anotar_pedido(so, "jogador")
	checar(so.assento.get("mesa") == pequena, "quem vem sozinho deixa a mesa grande livre")
	var g := loja.recepcao.chegar(4, loja._rng)
	await _ate_s(func(): return g.fase == "esperando", 25.0)
	g.lider().interagir(loja.jogador)
	checar(loja.recepcao.acao_mesa(pequena).begins_with("!"), "mesa pequena não serve: " + loja.recepcao.acao_mesa(pequena))
	checar(not loja.recepcao.sentar(g, pequena) and g.fase == "seguindo", "e não senta")
	g.membros[1].interagir(loja.jogador)
	checar(g.fase == "esperando" and loja.recepcao.conduzindo == null, "falar de novo devolve a turma pra entrada")
	loja.ocupar_assento(so, loja.lugares_livres().filter(func(l): return l["mesa"] == m)[0])
	checar(int(loja.recepcao.livres(false, g)[m]) == 5 and loja.recepcao.melhor_mesa(g) == m, "com um lugar ocupado, quatro ainda cabem")


func _mesa_so_vip() -> void:
	var loja := await _pronta()
	_limpar_salao(loja)
	var v := _por_mesa(loja, "mesa_vip", 4, "cadeira_vip")
	var p := Pedido.new()
	p.receita = "x_burger"
	loja._numero_cliente += 1
	var so := loja._entrar(p, "normal", {})
	loja.anotar_pedido(so, "jogador")
	checar(so.assento.is_empty(), "freguês comum não senta na mesa VIP")
	checar(loja.recepcao.chegar(3, loja._rng) == null, "nem grupo comum vem por causa dela")
	var comum := _por_mesa(loja, "mesa_familia", 6, "cadeira_madeira", Vector3(-2.2, 0, 4.4))
	var g := loja.recepcao.chegar(3, loja._rng)
	loja.recepcao.levar(g)
	checar(loja.recepcao.acao_mesa(v) == Dados.t("gr_nao_vip"), "grupo comum também não")
	loja.recepcao.esperar_na_entrada(g)
	loja.recepcao.desistir(g)
	var vip := loja.recepcao.chegar_vip("familia", loja._rng)
	loja.recepcao.levar(vip)
	checar(loja.recepcao.acao_mesa(comum) == Dados.t("gr_nao_quer_vip") and loja.recepcao.sentar(vip, v), "VIP só quer a mesa VIP")
	checar(vip.membros.all(func(c): return c._corpo.find_child("RoupaGrupo*", true, false) != null), "a família VIP vem arrumada")


func _vip_paga_mais() -> void:
	var loja := await _pronta()
	_limpar_salao(loja)
	var v := _por_mesa(loja, "mesa_vip", 4, "cadeira_vip")
	Jogo.reputacao = 4.0
	var g := loja.recepcao.chegar_vip("familia", loja._rng)
	checar(g.membros.all(func(c): return (c.pedido.bebida != "" or loja.sabores_disponiveis().is_empty()) and (c.pedido.fritas or loja.fritadeira == null or not Pedido.aceita_fritas(c.pedido.receita, Dados.ramo(Jogo.ramo)))), "pedem completo")
	checar(loja.recepcao.sentar(g, v), "sentam na mesa VIP")
	checar(await _ate_s(func(): return g.fase == "pedir", 40.0), "e pedem")
	loja.recepcao.anotar(g, "jogador")
	var antes := Jogo.reputacao
	var ramo := Dados.ramo(Jogo.ramo)
	var c0: Cliente = g.membros[0]
	var l0 := {"ingredientes": c0.pedido.esperado(ramo), "pontos_carne": ["ponto"], "fritas": "ponto" if c0.pedido.fritas else "", "bebida": c0.pedido.bebida, "extra": c0.pedido.extra, "numero": c0.numero}
	var normal := c0.pedido.preco(l0, ramo)
	for c: Cliente in g.membros.duplicate():
		c.receber_lanche({"ingredientes": c.pedido.esperado(ramo), "pontos_carne": ["ponto"], "fritas": "ponto" if c.pedido.fritas else "", "bebida": c.pedido.bebida, "extra": c.pedido.extra, "numero": c.numero}, 1.0)
	checar(float(c0.pagamento["valor"]) > normal * 1.5, "paga mais: R$ %.2f no lugar de R$ %.2f" % [float(c0.pagamento["valor"]), normal])
	checar(Jogo.reputacao > antes + 0.15, "e a reputação sobe (%.2f → %.2f)" % [antes, Jogo.reputacao])


func _equipe_recebe() -> void:
	var loja := await _pronta(["garcom", "cozinheiro"])
	_limpar_salao(loja)
	_por_mesa(loja, "mesa_familia", 6)
	var g := loja.recepcao.chegar(4, loja._rng)
	checar(await _ate_s(func(): return g.fase in ["sentando", "pedir", "pediu"], 50.0), "o garçom leva a turma pra mesa sem você")
	checar(await _ate_s(func(): return g.fase == "pediu", 50.0), "e anota lá")
	checar(await _ate_s(func(): return int(Jogo.registro["atendidos"]) >= 1, 90.0), "o cozinheiro faz e o garçom serve")


func _longe_sem_garcom() -> void:
	var loja := await _pronta(["cozinheiro"])
	_limpar_salao(loja)
	_por_mesa(loja, "mesa_familia", 6)
	loja.jogador.process_mode = Node.PROCESS_MODE_DISABLED
	loja.jogador.global_position = Vector3(150, 0.1, 190)
	var g := loja.recepcao.chegar(3, loja._rng)
	checar(await _ate_s(func(): return g.fase == "pediu", 70.0), "você longe, só com cozinheiro: a turma se acomoda e pede")


func _desiste() -> void:
	var loja := await _pronta()
	var g := loja.recepcao.chegar(2, loja._rng)
	await _ate_s(func(): return g.fase == "esperando", 25.0)
	for c in g.membros:
		c.paciencia = -c.queda * 0.9
	await _s(0.2)
	checar(g.fase == "foi" and int(Jogo.registro["perdidos"]) == 1, "cansaram: vão embora e conta uma perda só (%d)" % int(Jogo.registro["perdidos"]))
	checar(await _ate_s(func(): return loja.clientes.is_empty(), 40.0), "a loja esvazia")


## Tamanhos que o sorteio traz agora (cada grupo é mandado embora antes do próximo).
func _tamanhos(loja: Loja, vezes: int, cabem := 7) -> Dictionary:
	var r := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in vezes:
		Conversas.hoje().erase("grupos")
		Conversas.hoje().erase("vips")
		if loja.recepcao.sortear(rng, cabem):
			var g: GrupoMesa = loja.recepcao.grupos[0]
			r[g.pessoas.size()] = int(r.get(g.pessoas.size(), 0)) + 1
			loja.recepcao._mandar_embora(g, false)
			for c: Cliente in g.membros.duplicate():
				loja.cliente_saiu(c)
				c.queue_free()
			await get_tree().process_frame
	return r


## Pedido do Diego: só vem grupo do tamanho das cadeiras livres de uma mesa.
func _so_se_couber() -> void:
	var loja := await _pronta(["garcom"])
	_limpar_salao(loja)
	checar((await _tamanhos(loja, 60)).is_empty() and loja.recepcao.chegar(2, loja._rng) == null, "sem cadeira livre não vem grupo")
	var m := _por_mesa(loja, "mesa_familia", 4)
	var t := await _tamanhos(loja, 150)
	checar(t.keys().max() == 4 and loja.recepcao.chegar(5, loja._rng) == null, "só mesa de 4: no máximo grupos de 4 (%s)" % str(t))
	var p := Pedido.new()
	p.receita = "x_burger"
	loja._numero_cliente += 1
	var so := loja._entrar(p, "normal", {})
	loja.ocupar_assento(so, loja.lugares_livres()[0])
	t = await _tamanhos(loja, 120)
	checar(t.keys().max() == 3, "uma cadeira ocupada: no máximo 3 (%s)" % str(t))
	for i in 2:
		loja._numero_cliente += 1
		loja.ocupar_assento(loja._entrar(p, "normal", {}), loja.lugares_livres()[0])
	checar((await _tamanhos(loja, 60)).is_empty(), "sobrou uma cadeira só: ninguém")
	_por_mesa(loja, "mesa_vip", 4, "cadeira_vip", Vector3(-2.6, 0, 4.6))
	Jogo.reputacao = 5.0
	checar(loja.recepcao.maior_livre(true) == 4 and loja.recepcao.chegar_vip("realeza", loja._rng) == null, "VIP de 5 não vem com a mesa VIP de 4")
	t = await _tamanhos(loja, 80)
	checar(not t.is_empty() and t.keys().max() <= 4, "VIPs só até 4 (%s)" % str(t))
	checar(is_instance_valid(m), "a mesa continua lá")


## Quem chega sozinho não toma as cadeiras do grupo que está na porta.
func _guarda_a_mesa() -> void:
	var loja := await _pronta()
	_limpar_salao(loja)
	var m := _por_mesa(loja, "mesa_familia", 6)
	var g := loja.recepcao.chegar(4, loja._rng)
	checar(loja.recepcao.mesa_guardada(g) == m and loja.recepcao.maior_livre() == 0, "a mesa fica guardada desde a porta")
	var p := Pedido.new()
	p.receita = "x_burger"
	loja._numero_cliente += 1
	var so := loja._entrar(p, "normal", {})
	loja.anotar_pedido(so, "jogador")
	checar(so.assento.is_empty(), "quem veio sozinho espera em pé")
	var outra := _por_mesa(loja, "mesa_familia", 4, "cadeira_madeira", Vector3(-2.4, 0, 4.4))
	_tirar(loja, m)
	loja.pecas.filter(func(o): return is_instance_valid(o) and Dados.peca(o.id_peca).has("assento") and o.position.x > 0.0).map(func(o): _tirar(loja, o))
	await _s(1.3)
	checar(loja.recepcao.mesa_guardada(g) == outra, "tirou a mesa: guarda outra em que cabem")
	checar(loja.recepcao.sentar(g, outra) and loja.recepcao.mesa_guardada(g) == null, "sentaram: a guarda acaba")


func _sorteio() -> void:
	var loja := await _pronta(["garcom"])
	_limpar_salao(loja)
	_por_mesa(loja, "mesa_grande", 8)
	var rng := RandomNumberGenerator.new()
	var tamanhos := await _tamanhos(loja, 400)
	checar(tamanhos.size() >= 6 and tamanhos.keys().max() <= 8, "vêm grupos de tamanhos variados: %s" % str(tamanhos))
	Jogo.dia = 1
	checar(not range(100).any(func(_i): return loja.recepcao.sortear(rng, 7)), "no primeiro dia, não")


func _fecha_com_turma() -> void:
	var loja := await _pronta()
	var g := loja.recepcao.chegar(2, loja._rng)
	await _ate_s(func(): return g.fase == "esperando", 25.0)
	loja.tempo_dia = Ritmo.duracao_dia()
	await _s(0.3)
	checar(Jogo.fase == "fechando" and loja.pendentes() == 2, "fechando com a turma na porta")
	loja.fechar_assim_mesmo()
	loja.fechar_assim_mesmo()
	checar(loja.pendentes() == 0 and int(Jogo.registro["perdidos"]) == 1, "mandou embora: uma perda pela turma")


## O que o Diego viu: quatro pedidos no quadro e o cozinheiro parado.
func _cozinha_o_seu() -> void:
	var loja := await _pronta(["cozinheiro"])
	for i in 4:
		var p := Pedido.new()
		p.receita = "x_salada"
		loja._numero_cliente += 1
		var c := loja._entrar(p, "normal", {})
		loja.anotar_pedido(c, "jogador")
	checar(await _ate_s(func(): return loja.lanches_prontos.size() == 4, 170.0), "você anotou quatro, ele faz os quatro (%d prontos)" % loja.lanches_prontos.size())
	checar(loja.hud._linhas_cozinha.size() == 3 and loja.hud._na_cozinha(loja.esperando[0]) == Dados.t("coz_janela"), "o quadro diz o que está na janela")


func _sem_fantasma() -> void:
	var loja := await _pronta(["cozinheiro"])
	var c := freguesa(loja)
	c.pedido.receita = "x_burger"
	await _s(25.0)
	checar(c.pedido.responsavel == "" and c.estado == "balcao", "sem atendente e com você na loja, ninguém anota sozinho")


func _cabeca_nua() -> void:
	for ap in [{"corpo": 0}, {"corpo": 1}, {"corpo": 2}]:
		var corpo := Aparencia.boneco("masculino", ap)
		add_child(corpo)
		Acessorios.por_chapeu(corpo, "chef")
		Acessorios.por_chapeu(corpo, "")
		var sobrou := ["bone", "chapeu_base", "chapeu_topo"].filter(func(n):
			var no := corpo.find_child(n, true, false) as Node3D
			return no != null and no.visible)
		checar(sobrou.is_empty(), "corpo %d sem chapéu fica de cabeça nua" % ap["corpo"])
		corpo.queue_free()


## O corpo do garçom vinha com um boné modelado na cabeça: no jogador ele sai (o do funcionário fica).
func _sem_bone() -> void:
	var malha: Mesh = null
	for mi in (Visuais.modelo("personagem", "funcionario_garcom", "", Vector3(0.6, 1.7, 0.6)) as Node3D).find_children("head*", "MeshInstance3D", true, false):
		malha = (mi as MeshInstance3D).mesh
	var alto := func(m: Mesh) -> float:
		var y := -INF
		for su in m.get_surface_count():
			var arr := m.surface_get_arrays(su)
			for i in arr[Mesh.ARRAY_INDEX]:
				y = maxf(y, arr[Mesh.ARRAY_VERTEX][i].y)
		return y
	var antes: float = alto.call(malha)
	var depois: float = alto.call(Aparencia._sem_bone(malha))
	checar(antes > depois + 0.08, "o boné do garçom sai da cabeça do jogador (%.2f -> %.2f)" % [antes, depois])


## O visor em cima do caixa: saldo; entrou ou saiu, a quantia por 5 segundos; depois o saldo novo.
func _visor_do_caixa() -> void:
	var loja := await _pronta()
	Jogo.dinheiro = 1250.0
	await _s(6.0)
	var v: VisorCaixa = loja.caixa.visor
	checar(v != null and v.is_visible_in_tree() and v.texto == "1.250,00", "parado, mostra o saldo (%s)" % v.texto)
	Jogo.receber(18.0, "vendas")
	Jogo.receber(2.5, "gorjetas")
	await _s(0.2)
	checar(v.texto == "+20,50" and v.cor == VisorCaixa.COR_MAIS, "venda com gorjeta: a quantia que entrou (%s)" % v.texto)
	await _s(4.4)
	checar(v.texto == "+20,50", "fica uns 5 segundos")
	await _s(0.8)
	checar(v.texto == "1.270,50" and v.cor == VisorCaixa.COR_SALDO, "depois volta pro saldo novo (%s)" % v.texto)
	Jogo.gastar(88.0, "compras")
	await _s(0.2)
	checar(v.texto == "-88,00" and v.cor == VisorCaixa.COR_MENOS, "gastou: o que saiu (%s)" % v.texto)
	await _s(5.2)
	checar(v.texto == "1.182,50", "e volta pro saldo (%s)" % v.texto)
	# comprando no computador: soma tudo e só começa a contar quando você sai de lá
	loja.abrir_computador()
	await _s(0.6)
	Jogo.gastar(30.0, "compras")
	await _s(3.0)
	Jogo.gastar(12.5, "compras")
	await _s(6.0)
	loja._tela_aberta.fechar()
	await _s(1.0)
	checar(v.texto == "-42,50", "compras no computador: aparecem somadas quando você volta (%s)" % v.texto)
	loja.caixa.animar_cobranca()
	await _s(0.1)
	checar(v.is_visible_in_tree(), "com a gaveta aberta o visor continua lá")
	await _s(6.0)
	checar(v.texto == "1.140,00" and v.is_visible_in_tree(), "no fim, o saldo (%s)" % v.texto)


## Pausa -> caderninho: abre, e fechar volta pra pausa.
func _caderninho_da_pausa() -> void:
	var loja := await _pronta()
	loja.abrir_pausa()
	Caderninho.abrir(loja, "", true)
	checar(loja._tela_aberta is TelaCaderninho, "o caderninho abre pelo menu de pausa")
	loja._tela_aberta._on_x()
	checar(loja._tela_aberta is TelaPausa, "e o ✕ volta pra pausa")
	get_tree().paused = false


func _tirar(loja: Loja, o: ObjetoLoja) -> void:
	loja.pecas.erase(o)
	o.free()
	loja.reconstruir_navegacao()
