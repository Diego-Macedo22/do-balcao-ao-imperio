extends "res://tests/caso.gd"
## Drive-thru: instalar, o carro que pede, espera e paga, a equipe que cuida sozinha, quem desiste, o fim do dia e a Obra.
## godot --headless --fixed-fps 60 res://tests/teste_drive.tscn [-- <prova>...]


func provas() -> Array:
	return [_instala, _voce_atende, _equipe_cuida, _fila, _desiste, _fecha, _obra, _salva, _amplia, _filial, _varejo_nao, _nao_atropela, _rua]


func _pronta(equipe: Array = [], com := true, amp := 0) -> Loja:
	Jogo.funcionarios.clear()
	Cidade.definir_origem("loja")
	var loja := await nova_loja("lanchonete", 10)
	for i in amp:
		Jogo.dinheiro = 99999.0
		loja.ampliar()
	Jogo.dia = 8
	Jogo.dinheiro = 9000.0
	loja._rng.seed = 4
	loja.drive._rng.seed = 4
	for ing in Dados.produtos:
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao()
		Jogo.estoque_reserva[ing] = 30
	for f in equipe:
		Jogo.contratar({"nome": "Tati %s" % f, "trait": "cantor", "funcao": f, "salario": 30.0})
	loja.jogador.global_position = Vector3(0, 0.1, 4.0)
	if com:
		checar(loja.drive.instalar(), "instala: " + Dados.t(loja.drive.motivo_instalar()))
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.delivery._proximo = 9999.0
	loja.drive._proximo = 9999.0
	return loja


func _ate(f: Callable, t: float) -> bool:
	var passou := 0.0
	while passou < t and not f.call():
		await get_tree().process_frame
		passou += get_process_delta_time()
	return f.call()


func _pacote(q: Cliente) -> Dictionary:
	var p := q.pedido
	return {"ingredientes": p.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if p.fritas else "", "bebida": p.bebida, "extra": p.extra, "numero": q.numero}


func _instala() -> void:
	var loja := await _pronta([], false)
	checar(not loja.drive.tem() and loja.drive.chegar() == null, "sem janela não vem carro")
	Jogo.dinheiro = 100.0
	checar(not loja.drive.instalar() and not loja.drive.tem(), "sem dinheiro, não")
	Jogo.dinheiro = 3000.0
	var nivel := Jogo.xp
	checar(loja.drive.instalar() and is_equal_approx(Jogo.dinheiro, 1500.0) and nivel <= Jogo.xp, "paga R$ 1.500 (sobrou %.0f)" % Jogo.dinheiro)
	var j := loja.drive.janela
	checar(j != null and Paredes.casca_da(j) in DriveThru.LADOS, "a janela fica numa parede de fora: " + Paredes.casca_da(j))
	checar(Paredes.na_frente(loja, {"pos": j.position, "a": -0.75, "b": 0.75, "y": 0.0, "giro": j.rotation.y}, [j]) == null, "sem móvel na frente")
	checar(not loja.drive.instalar(), "uma por loja")
	checar(loja.drive.ativo() and loja.drive._totem != null, "tem pista e totem")
	var r := loja.retangulo_lote().grow(0.2)
	var p := loja.drive.pista
	var s := p.s_entra
	var perto := INF
	while s < p.s_sai:
		var tras := p.ponto(s - CarroDrive.EIXO)
		var frente := p.ponto(s + CarroDrive.EIXO)
		var f := (frente - tras).normalized()
		for x in range(-7, 8):  # o lado do motorista do carro mais comprido, com o retrovisor
			var q: Vector3 = (tras + frente) / 2.0 + f * (x * 0.25) + Vector3.UP.cross(f) * 0.86
			perto = minf(perto, Vector2(maxf(maxf(r.position.x - q.x, q.x - r.end.x), 0.0), maxf(maxf(r.position.y - q.z, q.z - r.end.y), 0.0)).length())
		s += 0.2
	checar(perto > 0.25, "o carro faz a volta sem raspar na loja (sobra %.2f m)" % perto)
	checar(ModoObra.modelos_de_janela().all(func(id): return id != DriveThru.ID), "não aparece como modelo de janela comum")
	checar(not DriveThru.ID in TelaComputador.pecas_do_grupo("tudo"), "nem na loja de móveis")
	var k := loja.construcao
	k.id = DriveThru.ID
	k.tamanho = j.tamanho
	k.sem_jogador = true
	checar(k.validar(k.pose_abertura(Vector3(loja.retangulo_lote().position.x, 0, 0), PI / 2.0, 0.0)) == "dt_ja_tem", "uma segunda, guardada na caixa, não entra")
	k.id = ""


func _voce_atende() -> void:
	var loja := await _pronta()
	var d := loja.drive
	var c := d.chegar()
	checar(c != null and c.estado == "vindo", "vem um carro")
	checar(await _ate(func(): return c.estado == "pedindo", 40.0), "para no totem")
	var j := loja.jogador
	j.global_position = d.janela.ponto_dentro() + Vector3(0, 0.1, 0)
	var f := d.janela.pra_fora()
	j.rotation.y = atan2(-f.x, -f.z)
	for i in 6:
		await get_tree().physics_frame
	checar(j.alvo == d.janela and j.acao_atual == Dados.t("dt_acao_anotar"), "a janela na mira atende o interfone: %s / %s" % [j.alvo, j.acao_atual])
	j.interagir()
	checar(loja.tickets.has(c.cliente.pedido) and c.cliente.pedido.responsavel == "jogador" and c.estado == "indo", "a comanda sai na cozinha")
	checar(loja.hud._comanda(c.cliente.pedido).find_child("Carro", true, false) != null, "e diz de que carro é")
	checar(await _ate(func(): return c.estado == "janela", 20.0), "o carro anda até a janela")
	var lado: Vector3 = c.global_position - d.janela.global_position
	checar(absf(lado.dot(d.janela.global_basis.x)) < 0.35, "e para na frente dela (%.2f m de lado)" % absf(lado.dot(d.janela.global_basis.x)))
	checar(PainelReceita.paciencia_de(loja, c.cliente.pedido) > 0.5, "a comanda mostra a paciência dele")
	checar(d.acao(j).begins_with("!"), "falta o pedido: " + d.acao(j))
	j.pegar({"tipo": "lanche"}.merged(_pacote(c.cliente))) if j.has_method("pegar") else null
	j.segurando = {"tipo": "lanche"}.merged(_pacote(c.cliente))
	checar(d.acao(j) == Dados.t("dt_acao_entregar", {"n": c.cliente.numero}), "entrega: " + d.acao(j))
	d.interagir(j)
	checar(int(Jogo.registro["atendidos"]) == 1 and j.mao_vazia(), "entregou, conta como atendido")
	checar(loja.dinheiros.size() == 1 and loja.dinheiros[0].total() > 0.0 and loja.dinheiros[0].global_position.distance_to(d.janela.global_position) < 1.2, "o dinheiro fica na prateleira")
	checar(not loja.tickets.has(c.cliente.pedido), "a comanda sai do quadro")
	checar(await _ate(func(): return d.carros.is_empty(), 50.0), "o carro vai embora")


func _equipe_cuida() -> void:
	var loja := await _pronta(["cozinheiro", "garcom"])
	loja.jogador.global_position = Vector3(-3.0, 0.1, 5.5)
	var c := loja.drive.chegar()
	checar(await _ate(func(): return c.estado in ["indo", "janela"], 50.0), "o garçom atende pelo fone")
	checar(await _ate(func(): return int(Jogo.registro["atendidos"]) >= 1, 150.0), "o cozinheiro faz e o garçom entrega na janela (%s, %s)" % [c.estado, c.cliente.pedido.responsavel])
	checar(await _ate(func(): return loja.drive.ocioso(), 20.0) and int(Jogo.registro["perdidos"]) == 0, "ninguém perdido")


func _fila() -> void:
	var loja := await _pronta()
	var d := loja.drive
	var vieram: Array[CarroDrive] = []
	for i in 6:
		var c := d.chegar()
		if c != null:
			vieram.append(c)
	checar(vieram.size() >= 1 and vieram.size() == d._cabem_atras(), "só vêm quantos cabem na fila (%d)" % vieram.size())
	await _ate(func(): return vieram[0].estado == "pedindo", 40.0)
	await _ate(func(): return false, 8.0)
	var juntos := true
	for i in range(1, d.carros.size()):
		juntos = juntos and d.carros[i - 1].s - d.carros[i].s >= (d.carros[i - 1].comp + d.carros[i].comp) / 2.0
	checar(juntos, "um atrás do outro, sem encostar")
	checar(d.carros[-1].s - d.carros[-1].comp / 2.0 > d.pista.s_entra - 1.0, "ninguém parado no meio da rua (%.1f, a guia em %.1f)" % [d.carros[-1].s, d.pista.s_entra])
	d.anotar(d.no_totem(), "jogador")
	await _ate(func(): return d.na_janela() != null, 20.0)
	var outro := d.chegar()
	checar(await _ate(func(): return d.no_totem() != null, 40.0), "com um na janela, outro pede (%s)" % outro)
	d.anotar(d.no_totem(), "jogador")
	var b := d.carros[1]
	loja.jogador.segurando = {"tipo": "lanche"}.merged(_pacote(b.cliente))
	checar(d.acao(loja.jogador) == Dados.t("dt_nao_e_deste", {"n": b.cliente.numero}), "não troca os pedidos: " + d.acao(loja.jogador))
	loja.jogador.segurando = {}
	for i in d.carros.size():
		var a := d.na_janela()
		if a != null:
			d.entregou(a, _pacote(a.cliente), 1.0, true)
		await _ate(func(): return d.na_janela() != null and d.na_janela() != a, 25.0)
	checar(int(Jogo.registro["atendidos"]) >= 2, "atende todos na ordem (%d)" % int(Jogo.registro["atendidos"]))


func _desiste() -> void:
	var loja := await _pronta()
	var c := loja.drive.chegar()
	await _ate(func(): return c.estado == "pedindo", 40.0)
	c.cliente.paciencia = -c.cliente.queda
	await _ate(func(): return c.estado == "saindo", 2.0)
	checar(c.estado == "saindo" and int(Jogo.registro["perdidos"]) == 1, "cansou no totem: vai embora e conta uma perda")
	checar(await _ate(func(): return loja.drive.carros.is_empty(), 50.0), "dá a volta e some")
	c = loja.drive.chegar()
	await _ate(func(): return c.estado == "pedindo", 40.0)
	loja.drive.anotar(c, "jogador")
	c.cliente.paciencia = -c.cliente.queda
	await _ate(func(): return c.estado == "saindo", 2.0)
	checar(loja.tickets.is_empty() and int(Jogo.registro["perdidos"]) == 2, "cansou na janela: a comanda some")


func _fecha() -> void:
	var loja := await _pronta()
	var c := loja.drive.chegar()
	await _ate(func(): return c.estado == "pedindo", 40.0)
	loja.tempo_dia = Ritmo.duracao_dia()
	await _ate(func(): return Jogo.fase == "fechando", 3.0)
	checar(loja.pendentes() == 1 and not loja.hora_da_limpeza, "fechando: ainda falta o carro")
	loja.drive._proximo = 0.0
	await _ate(func(): return false, 1.0)
	checar(loja.drive.carros.size() == 1, "não entra outro")
	loja.fechar_assim_mesmo()
	loja.fechar_assim_mesmo()
	checar(loja.pendentes() == 0 and int(Jogo.registro["perdidos"]) == 1, "fechar assim mesmo manda embora")
	checar(await _ate(func(): return loja.hora_da_limpeza or Jogo.fase in ["balanco", "fechada"], 20.0), "e o dia fecha")


func _obra() -> void:
	var loja := await _pronta()
	var d := loja.drive
	var j := d.janela
	var c := d.chegar()
	checar(RegrasObra.motivo_uso(loja, j) != "", "com carro na pista a janela não sai do lugar")
	d.limpar()
	checar(RegrasObra.motivo_uso(loja, j) == "", "sem carro, sai")
	var k := loja.construcao
	k.id = DriveThru.ID
	k.tamanho = j.tamanho
	k.objeto = j
	k.sem_jogador = true
	var xf := k.pose_abertura(Vector3(2.8, 0, 7.0), 0.0, 0.0)
	checar(k.validar(xf) == "dt_so_lados", "na frente, não: " + k.validar(xf))
	xf = k.pose_abertura(Vector3(loja.retangulo_lote().end.x, 0, 5.6), PI / 2.0, 0.0)
	checar(k.validar(xf) in ["dt_perto_da_rua", "motivo_porta_bloqueada"], "colada na rua, não: " + k.validar(xf))
	k.objeto = null
	k.id = ""
	# muda pra outra parede: a pista e o totem acompanham
	var antes := d._totem.global_position
	var r := loja.retangulo_lote()
	j.position = Vector3(r.position.x, 0, 1.0) if j.position.x > 0.0 else Vector3(r.end.x, 0, 0.0)
	j.rotation.y = PI / 2.0
	loja.layout_mudou()
	checar(d._totem.global_position.distance_to(antes) > 2.0 and d.janela == j, "mudou de parede: o totem vai junto")
	var fora := j.pra_fora()
	checar(signf(fora.x) == signf(j.position.x), "o toldo vira pra fora")
	c = d.chegar()
	checar(await _ate(func(): return c.estado == "pedindo", 60.0), "e o carro chega no lugar novo")


func _salva() -> void:
	var loja := await _pronta()
	loja.drive.limpar()
	loja.drive.interagir(loja.jogador)
	checar(not loja.drive.janela.aberta(), "falar com a janela sem carro fecha o drive-thru")
	loja.drive._proximo = 0.0
	await _ate(func(): return false, 0.5)
	checar(loja.drive.carros.is_empty(), "fechado não vem carro")
	var l: Dictionary = JSON.parse_string(JSON.stringify(Jogo.layout))
	loja.queue_free()
	await get_tree().process_frame
	l.erase(GradePatio.CHAVE)  # save da 0.15: a janela existia, a grade do pátio ainda não
	Jogo.layout = l
	var outra: Loja = Negocio.nova_loja()
	add_child(outra)
	await esperar(0.4)
	checar(outra.drive.ativo() and not outra.drive.janela.aberta(), "volta do save: janela no lugar e ainda fechada")
	checar(outra.patio.grade.faixa_pronta() and outra.layout.has(GradePatio.CHAVE), "save antigo ganha a faixa pronta, de graça")


func _amplia() -> void:
	var loja := await _pronta()
	for amp in [1, 2]:
		Jogo.dinheiro = 99999.0
		Jogo.xp = Jogo.xp_do_nivel(20)
		Jogo.nivel = 20
		checar(loja.ampliar(), "amplia %d" % amp)
		var j := loja.drive.janela
		checar(loja.drive.ativo() and Paredes.casca_da(j) in DriveThru.LADOS, "ampliada %d: a janela foi com a parede" % amp)
		var c := loja.drive.chegar()
		checar(await _ate(func(): return c.estado == "pedindo", 60.0), "e o carro acha o totem")
		loja.drive.anotar(c, "jogador")
		checar(await _ate(func(): return c.estado == "janela", 30.0), "e a janela")
		loja.drive.limpar()


func _filial() -> void:
	var loja := await _pronta([], false)
	Cidade.definir_origem("terreno05")
	checar(PistaDrive.cabe(loja), "cabe no terreno da filial")
	checar(loja.drive.instalar() and absf(loja.drive.pista.ponto(loja.drive.pista.s_entra).x) < 8.6, "a pista fica dentro do terreno")
	checar(not PistaDrive.cabe_em(Rect2(-7.5, -6, 15, 13)), "na maior ampliação não cabe entre os vizinhos")
	Cidade.definir_origem("loja")


func _varejo_nao() -> void:
	var loja := await nova_loja("roupas", 10)
	Jogo.dinheiro = 9000.0
	checar(not DriveThru.serve_pro_ramo() and not loja.drive.instalar() and not loja.drive.tem(), "loja sem cozinha não tem drive-thru")


func _nao_atropela() -> void:
	var loja := await _pronta()
	var d := loja.drive
	var c := d.chegar()
	await _ate(func(): return c.s > d.pista.s_entra, 30.0)
	loja.jogador.global_position = d.pista.ponto(c.s + 3.6) + Vector3.UP * 0.1
	var s := 0.0
	await _ate(func(): return c.v < 0.01, 3.0)
	s = c.s
	await _ate(func(): return false, 3.0)
	checar(is_equal_approx(c.s, s) and loja.jogador.global_position.distance_to(c.global_position) > c.comp / 2.0, "para e espera você sair da frente")
	loja.jogador.global_position = Vector3(0, 0.1, 4.0)
	checar(await _ate(func(): return c.estado == "pedindo", 30.0), "e segue")


func _rua() -> void:
	var loja := await _pronta(["entregador", "entregador", "entregador", "entregador"])
	var livre := loja.patio.calcada_livre().y - 0.3
	checar(loja.delivery.motoboys.size() >= 2 and loja.delivery.motoboys.all(func(m): return m.vaga_moto().x < livre and absf(m.moto.position.x - m.vaga_moto().x) < 0.1),
		"nenhuma moto do delivery na pista: %s" % [loja.delivery.motoboys.map(func(m): return snappedf(m.moto.position.x, 0.1))])
	var c := loja.drive.chegar()
	await _ate(func(): return c.global_position.x < 19.0, 20.0)  # a mão encostada na loja vai pra -x
	loja.entregas._chamar_caminhao(["vaso_branco"])
	var k: Node3D = loja.entregas.caminhoes[0]["no"]
	var menor := INF
	var t := 0.0
	while t < 20.0 and is_instance_valid(k):
		if c.global_position.z > 13.4:
			menor = minf(menor, absf(c.global_position.x - k.position.x) - 2.5 - c.comp / 2.0)
		await get_tree().process_frame
		t += get_process_delta_time()
	checar(menor > 0.0 and not is_instance_valid(k), "o caminhão da entrega não atravessa o carro (%.1f m) e segue" % menor)
