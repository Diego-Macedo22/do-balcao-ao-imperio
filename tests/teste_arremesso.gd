extends "res://tests/caso.gd"
## Arremesso e ferramentas absurdas: a carne na chapa, a caixa na geladeira, a pancada, a vassourada na moto.
## godot --headless res://tests/teste_arremesso.tscn


func provas() -> Array:
	return [_carne_na_chapa, _caixas_e_lixo, _erra_e_cata, _lanche_pra_quem_pediu, _pancada, _vassoura_e_taco, _moto_voa, _caminhao_voa, _botao]


func _olhar(j: Jogador, p: Vector3) -> void:
	var d := p - j.camera.global_position
	j.rotation.y = atan2(-d.x, -d.z)
	j._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	j.camera.rotation.x = j._pitch


func _chapa(loja: Loja) -> Chapa:
	for o in loja.pecas:
		if o is Chapa and not o is Fogao:
			return o
	return null


func _carne_na_chapa() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	var c := _chapa(loja)
	Jogo.estoque_estacao["carne"] = 6
	j.esvaziar_mao()
	j.alvo = c
	checar(loja.arremesso.acao() != "", "de mão vazia na frente da chapa: dá pra pegar a carne crua")
	loja.arremesso.apertar()
	checar(Arremessaveis.eh_cru(j.segurando) and int(Jogo.estoque_estacao["carne"]) == 5, "pegou uma: sai uma do estoque da chapa")
	# de longe, do outro lado da cozinha
	j.global_position = Vector3(0.9, 0.05, -2.5)
	_olhar(j, c.global_position + Vector3(0.25, 1.1, 0))
	loja.arremesso.apertar()
	checar(loja.arremesso.mirando, "segurando o botão: mira")
	await esperar(0.35)
	checar(loja.arremesso.alvo == c and loja.arremesso._anel.visible, "o anel gruda na chapa, mesmo com a mira meio torta")
	loja.arremesso.soltar()
	checar(j.mao_vazia(), "saiu da mão")
	await ate(func(): return c.carnes.size() == 1)
	checar(c.carnes.size() == 1 and int(Jogo.estoque_estacao["carne"]) == 5, "encaixou num lugar da chapa, sem gastar outra do estoque")
	checar(c.carnes[0]["dono"] == null and float(c.carnes[0]["lados"][0]) >= 0.0, "e começou a grelhar, minha")
	# de perto, com a carne crua na mão
	j.segurar({"tipo": "carne", "ponto": "cru", "ingrediente": "carne"})
	checar(c.acao(j) == Dados.t("arr_por_cru"), "de perto dá pra só pôr")
	c.interagir(j)
	checar(c.carnes.size() == 2 and j.mao_vazia() and int(Jogo.estoque_estacao["carne"]) == 5, "pôs a segunda")
	while c.lugar_livre() >= 0:
		Jogo.estoque_estacao["carne"] = 6
		c.colocar_carne()
	j.segurar({"tipo": "carne", "ponto": "cru", "ingrediente": "carne"})
	checar(not c in Arremessaveis.candidatos(loja, j.segurando), "chapa cheia não é alvo")
	c.interagir(j)
	checar(Arremessaveis.eh_cru(j.segurando), "e de perto a carne fica na mão")


func _caixas_e_lixo() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	var gel: Geladeira = null
	var lixo: Lixeira = null
	for o in loja.pecas:
		if o is Geladeira:
			gel = o
		if o is Lixeira:
			lixo = o
	var antes := int(Jogo.estoque_reserva.get("pao", 0))
	j.segurar({"tipo": "caixa", "ingrediente": "pao", "pilha": ["pao", "carne"], "entrega": true})
	j.global_position = Vector3(-0.8, 0.05, -2.4)
	loja.arremesso.jogar(gel)
	checar(j.caixas().size() == 2, "da pilha vai só a de cima")
	await ate(func(): return int(Jogo.estoque_reserva.get("pao", 0)) > antes)
	checar(int(Jogo.estoque_reserva.get("pao", 0)) == antes + 1, "a caixa arremessada entrou na geladeira")
	if lixo != null:
		j.segurar({"tipo": "carne", "ponto": "queimado", "ingrediente": "carne"})
		j.global_position = Vector3(-3.2, 0.05, -2.4)
		var n := lixo.itens
		loja.arremesso.jogar(lixo)
		await ate(func(): return lixo.itens > n)
		checar(lixo.itens == n + 1, "cesta! a carne queimada foi pro lixo")


func _erra_e_cata() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	j.global_position = Vector3(0, 0.05, 3.5)
	j.rotation.y = 0.0
	j.segurar({"tipo": "lanche", "ingredientes": ["pao", "carne", "pao"], "numero": 0})
	loja.arremesso._t = 0.1
	loja.arremesso.jogar()
	checar(loja.arremesso.ultimo.alvo == null, "sem ninguém esperando, não tem alvo")
	await ate(func(): return not get_tree().get_nodes_in_group(ItemSolto.GRUPO).is_empty())
	var s: Array = get_tree().get_nodes_in_group(ItemSolto.GRUPO)
	checar(s.size() == 1 and str(s[0].item["tipo"]) == "lanche", "errou: o lanche fica no chão, não some")
	s[0].interagir(j)
	checar(j.segura("lanche"), "e dá pra catar")
	var suj := loja.sujeiras.size()
	j.segurar({"tipo": "louca", "n": 1})
	loja.arremesso.jogar()
	await ate(func(): return loja.sujeiras.size() > suj, 4.0)
	checar(loja.sujeiras.size() == suj + 1, "prato arremessado no chão quebra e vira sujeira")


func _lanche_pra_quem_pediu() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	var c := freguesa(loja)
	loja.anotar_pedido(c, "jogador")
	await ate(func(): return c.estado == "esperando")
	c._rota.clear()
	c.assento = {}
	j.global_position = c.global_position + Vector3(0.4, 0.05, -2.2)
	var l := {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "numero": c.numero}
	j.segurar(l)
	checar(c in Arremessaveis.candidatos(loja, l), "quem pediu é o alvo do lanche dele")
	checar(not c in Arremessaveis.candidatos(loja, {"tipo": "lanche", "ingredientes": ["pao"], "numero": c.numero + 50}), "o lanche dos outros, não")
	loja.arremesso.jogar(c)
	await ate(func(): return not c.avaliacao.is_empty())
	checar(not c.avaliacao.is_empty() and float(c.avaliacao["nota"]) > 0.0, "pegou no ar e avaliou")


## Criança pula e escapa da vassoura (Pancada.em): quem leva é sempre gente grande.
func adulto(loja: Loja) -> Cliente:
	var c := freguesa(loja)
	while c.get("crianca") == true:
		c.queue_free()
		loja.clientes.erase(c)
		c = freguesa(loja)
	return c


func _pancada() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	var c := adulto(loja)
	c.fixo = {}
	var rep := Jogo.reputacao
	var pac := c.paciencia
	j.global_position = c.global_position + Vector3(0, 0.05, 3.0)
	_olhar(j, c.global_position + Vector3(0, 1.0, 0))
	j.segurar({"tipo": "caixa", "ingrediente": "pao"})
	loja.arremesso._t = 0.7
	loja.arremesso.jogar()
	await ate(func(): return c.has_meta("pancadas"))
	checar(c.has_meta("pancadas") and c.paciencia < pac - 2.0, "caixada em inocente: perde a paciência")
	checar(Jogo.reputacao < rep and Jogo.reputacao > rep - 0.1, "e a reputação cai um tiquinho")
	checar(Acontecimentos.quantos("pancada_inocente") == 1, "o fato fica registrado (a rede vai saber)")
	for k in 3:
		if is_instance_valid(c) and c.estado != "saindo":
			Pancada.em(loja, c, {"tipo": "caixa"}, Vector3(5, 0, 0), 1.0, j)
	checar(c.estado == "saindo", "insistiu: foi embora")


func _vassoura_e_taco() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	j.global_position = Vector3(0, 0.05, 4.0)
	j.rotation.y = 0.0
	var s := ItemSolto.largar(loja, {"tipo": "carne", "ponto": "ponto", "ingrediente": "carne"}, [Visuais.carne("ponto", Vector3(0.2, 0.05, 0.2), Color.RED, Color.BROWN, Color.BLACK)], Vector3(0, 0, 2.8), 0.0)
	await esperar(0.3)
	j.segurar({"tipo": "vassoura"})
	checar(loja.arremesso.acao() == Dados.t("arr_bater_vassoura"), "com a vassoura, o botão bate")
	var caixa: CaixaEntrega = loja.entregas.criar_caixa("ing:pao", Vector3(0.5, 0.3, 2.6), Vector3.ZERO)
	await esperar(0.3)
	var de := caixa.global_position
	loja.arremesso.apertar()
	await esperar(0.9)
	checar(not is_instance_valid(s), "o item saiu voando")
	checar(caixa.global_position.distance_to(de) > 1.2, "a caixa também (%.1f m)" % caixa.global_position.distance_to(de))
	var f := loja.funcionarios_nos
	j.segurar({"tipo": "taco"})
	var c := adulto(loja)
	c.global_position = j.global_position + Vector3(0, 0, -1.2)
	Golpe.acertar(j, "taco", Arremessaveis.cfg()["ferramentas"]["taco"])
	checar(c.has_meta("pancadas") and float(c.get_meta("pancadas")) >= 1.9, "a tacada empurra mais que a vassourada (%s; por perto: %s)" % [c.get_meta("pancadas", 0), loja.get_children().filter(func(x): return x is CharacterBody3D and x.global_position.distance_to(j.global_position) < 2.5).map(func(x): return x.name)])
	checar(f != null, "equipe intacta")


func _moto_voa() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	j.global_position = loja.moto.global_position + Vector3(0, 0.05, 1.6)
	j.rotation.y = 0.0
	j.segurar({"tipo": "taco"})
	Golpe.acertar(j, "taco", Arremessaveis.cfg()["ferramentas"]["taco"])
	checar(not loja.moto.has_meta("voando"), "taco não levanta moto")
	j.segurar({"tipo": "vassoura"})
	var base := loja.moto._inclina.transform
	Golpe.acertar(j, "vassoura", Arremessaveis.cfg()["ferramentas"]["vassoura"])
	checar(loja.moto.has_meta("voando") and loja.moto.collision_layer == 0, "a vassoura levanta (e ninguém monta nela no ar)")
	await esperar(0.8)
	checar(loja.moto._inclina.position.y > 3.0, "subiu %.1f m" % loja.moto._inclina.position.y)
	await ate(func(): return not loja.moto.has_meta("voando"), 11.0)
	checar(loja.moto._inclina.position.distance_to(base.origin) < 0.01 and loja.moto._inclina.basis.get_euler().length() < 0.01 and loja.moto.collision_layer == 2, "desceu de paraquedas na mesma vaga, inteira")
	j.esvaziar_mao()
	loja.moto.interagir(j)
	checar(j.moto == loja.moto, "e dá pra montar")
	loja.moto.descer()
	checar(Acontecimentos.quantos("veiculo_voou") == 1, "a rua viu")


func _caminhao_voa() -> void:
	var loja := await nova_loja()
	var j := loja.jogador
	loja.entregas._chamar_caminhao(["ing:pao", "ing:carne", "ing:pao"])
	var cam: Node3D = loja.entregas.caminhoes[0]["no"]
	cam.position.x = -1.0
	j.global_position = cam.global_position + Vector3(0.5, 0.2, -2.6)
	j.rotation.y = PI
	j.segurar({"tipo": "vassoura"})
	Golpe.acertar(j, "vassoura", Arremessaveis.cfg()["ferramentas"]["vassoura"])
	checar(loja.entregas.caminhoes.is_empty(), "o caminhão decolou")
	checar(loja.entregas.caixas.size() == 3, "e deixou as três caixas antes")
	var id := cam.get_instance_id()
	checar(await ate(func(): return not is_instance_id_valid(id), 4.0), "virou estrelinha")


func _botao() -> void:
	checar(InputMap.has_action("arremessar"), "tecla e botão do controle")
	var loja := await nova_loja()
	var t: ControlesToque = loja.hud._toque
	loja.jogador.segurar({"tipo": "bebida", "sabor": "refri"})
	await esperar(0.1)
	checar(t.texto_arremessar == Dados.t("arr_arremessar"), "o botão da tela aparece com o que dá pra jogar")
	loja.jogador.segurar({"tipo": "dinheiro", "valor": 5.0})
	await esperar(0.1)
	checar(t.texto_arremessar == "", "e some com o que não dá (dinheiro)")
