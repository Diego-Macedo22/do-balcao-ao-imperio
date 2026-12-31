extends "res://tests/caso.gd"
## Ladrão, arruaceiro, vigia, câmera, alarme, antena e o Seu Bigode: tudo com gente andando de verdade na loja.


func provas() -> Array:
	return [_dados, _ladrao_leva, _ladrao_segurado, _pancada_derruba, _conversa_espanta, _varejo, _gravado_devolve, _antena, _pifa_e_conserta,
		_vigia_pega, _vigia_no_varejo, _arruaceiro, _taco_espanta, _bigode_receita, _bigode_pego, _bigode_planos, _bigode_boato, _plano_do_dia, _fim_do_dia]


## Longe e de costas: ninguém vê nada.
func _some(loja: Loja) -> void:
	loja.jogador.global_position = loja.nascer + Vector3(0, 0.05, 14)
	loja.jogador.rotation.y = PI


func _aberta(ramo := "lanchonete", nivel := 8) -> Loja:
	var loja := await nova_loja(ramo, nivel)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	Jogo.dia = 10
	Seguranca.aqui()["dia"] = Jogo.dia  # sem sorteio: quem entra é quem a prova chama
	Seguranca.aqui()["plano"] = []
	Bigode.memoria()["hoje"] = {"dia": Jogo.dia, "cenas": []}
	return loja


func _acelera(v := 4.0) -> void:
	Engine.time_scale = v


func _dados() -> void:
	checar(Jogo.FUNCOES.has("vigia") and Carreira.atributos_do_cargo("vigia").size() == 3, "vigia é um cargo com 3 habilidades")
	for id in PecaSeguranca.IDS:
		var c := Dados.peca(id)
		checar(not c.is_empty() and str(c["grupo"]) == "seguranca" and Dados.t("peca_" + id) != "peca_" + id and Dados.t("seg_dica_" + id) != "seg_dica_" + id, "%s: no catálogo, com nome e dica" % id)
	for p in Seguranca.cfg()["ladroes"]:
		checar(ResourceLoader.exists(Visuais.caminho("personagem", str(Seguranca.cfg()["ladroes"][p]["modelo"]))), "modelo do ladrão " + str(p))


func _ladrao_leva() -> void:
	var loja := await _aberta()
	_some(loja)
	loja.deixar_dinheiro(loja.ponto_pedido, 40.0, 0.0)
	loja.dinheiros[0].idade = -999.0
	var antes := Jogo.dinheiro
	_acelera()
	var l := loja.seguranca.chamar_ladrao("mao_leve")
	checar(await ate(func(): return l.estado == "rondando", 12.0), "entra andando e dá uma volta")
	checar(await ate(func(): return not l.saque.is_empty(), 25.0), "pega quando ninguém olha")
	var levou: Dictionary = l.saque.duplicate()
	checar(loja.dinheiros.is_empty() or Jogo.dinheiro < antes, "o que ele pegou saiu do lugar")
	var id := l.get_instance_id()
	checar(await ate(func(): return not is_instance_id_valid(id), 25.0), "vira a esquina e some")
	checar(Acontecimentos.quantos("roubo", 1) == 1 and float(Acontecimentos.de("roubo", 1)[0]["valor"]) == float(levou.get("valor", 0.0)), "o roubo fica registrado com o valor certo")
	checar(int(Seguranca.ficha("mao_leve")["escapou"]) == 1, "e na ficha dele")
	Engine.time_scale = 1.0


func _com_saque(loja: Loja, persona := "larica") -> Ladrao:
	loja.deixar_dinheiro(loja.ponto_pedido, 40.0, 0.0)
	loja.dinheiros[-1].idade = -999.0
	var l := loja.seguranca.chamar_ladrao(persona)
	l.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 1.2)
	l._rota.clear()
	l.alvo = {"tipo": "dinheiro", "no": loja.dinheiros[-1], "pos": loja.dinheiros[-1].global_position, "valor": 40.0}
	l._pegou()
	await get_tree().physics_frame
	return l


func _ladrao_segurado() -> void:
	var loja := await _aberta()
	_some(loja)
	var l := await _com_saque(loja)
	checar(loja.dinheiros.is_empty() and float(l.saque.get("valor", 0.0)) == 40.0, "o dinheiro está com ele")
	checar(l.acao(loja.jogador) == "", "de longe não dá pra segurar")
	loja.jogador.global_position = l.global_position + Vector3(0, 0.05, 1.2)
	checar(l.acao(loja.jogador) == Dados.t("seg_acao_segurar"), "de perto, dá")
	l.interagir(loja.jogador)
	checar(l.saque.is_empty() and loja.dinheiros.size() == 1 and loja.dinheiros[0].total() == 40.0, "devolve tudo, no chão")
	checar(Acontecimentos.quantos("ladrao_pego", 1) == 1 and int(Seguranca.ficha("larica")["ate"]) > Jogo.dia, "fica um tempo sem voltar")
	_acelera()
	var id := l.get_instance_id()
	checar(await ate(func(): return not is_instance_id_valid(id), 25.0), "e vai embora")
	checar(Acontecimentos.quantos("roubo", 1) == 0, "sem contar roubo")
	Engine.time_scale = 1.0


func _pancada_derruba() -> void:
	var loja := await _aberta()
	_some(loja)
	var l := await _com_saque(loja, "ze_fininho")
	var j := loja.jogador
	j.global_position = l.global_position + Vector3(0, 0.05, 3.0)
	l.sair(true)
	j.segurar({"tipo": "carne", "ponto": "cru", "ingrediente": "carne"})
	loja.arremesso.jogar(l)
	checar(await ate(func(): return l.levou > 0, 3.0), "a carne acerta o ladrão correndo")
	checar(l.saque.is_empty() and loja.dinheiros.size() == 1, "ele larga o que levou")
	checar(l.tonto > 0.0, "e fica tonto")
	checar(await ate(func(): return l.tonto <= 0.0 and l.estado == "fugindo", 5.0), "depois foge de mãos vazias")
	checar(Acontecimentos.quantos("ladrao_derrubado", 1) == 1, "todo mundo viu")


func _conversa_espanta() -> void:
	var loja := await _aberta()
	_some(loja)
	var l := loja.seguranca.chamar_ladrao("larica")
	l.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 2.0)
	l._rota.clear()
	l.mudar("pegando")
	loja.jogador.global_position = l.global_position + Vector3(0, 0.05, 1.3)
	checar(l.acao(loja.jogador) == Dados.t("seg_acao_ajudar"), "dá pra puxar conversa")
	l.interagir(loja.jogador)
	checar(l.estado == "saindo" and l.saque.is_empty(), "pego no flagra, desiste e sai")
	checar(l.acao(loja.jogador) == "", "e não tem mais o que fazer com ele")


func _varejo() -> void:
	var loja := await _aberta("esportes")
	_some(loja)
	var alvos := Saque.alvos(loja).filter(func(a): return a["tipo"] == "mercadoria")
	checar(not alvos.is_empty(), "a mercadoria exposta é um alvo")
	if alvos.is_empty():
		return
	var e: Dictionary = alvos[0]["no"].entrada()
	var conta := func() -> int: return Mercadoria.vagas(e).reduce(func(s, v): return s + Mercadoria.na_vaga(v), 0)
	var antes: int = conta.call()
	var s := Saque.pegar(loja, alvos[0])
	checar(conta.call() == antes - 1 and str(s["item"]["tipo"]) == "mercadoria", "sai uma unidade da prateleira")
	var solto := Saque.largar(loja, s, loja.ponto_pedido)
	checar(solto is ItemSolto, "largada, vira uma coisa no chão")
	var perdas := int(Mercadoria.hoje()["perdas"])
	var s2 := Saque.pegar(loja, {"tipo": "item", "no": solto})
	Saque.perder(s2)
	checar(int(Mercadoria.hoje()["perdas"]) == perdas + 1, "levada de vez, conta como perda")
	checar((Mercadoria.estado()["na_mao"] as Dictionary).is_empty(), "e ninguém fica com ela na mão")


func _kit(loja: Loja) -> void:
	CmdSeguranca.kit(loja)
	await get_tree().physics_frame


func _gravado_devolve() -> void:
	var loja := await _aberta()
	_some(loja)
	await _kit(loja)
	checar(Seguranca.protecao() > 30.0, "câmera, alarme e antena protegem (%d)" % roundi(Seguranca.protecao()))
	var cam: PecaSeguranca = loja.pecas.filter(func(o): return o is PecaSeguranca and o.id_peca == "camera_seguranca")[0]
	checar(cam.filma(cam.global_position * Vector3(1, 0, 1) + cam.global_basis.z * 3.0) and not cam.filma(cam.global_position * Vector3(1, 0, 1) - cam.global_basis.z * 3.0), "a câmera só vê pra frente")
	var l := await _com_saque(loja)
	l.gravado = true
	l.global_position = Vector3(Intruso.SOME + 1.0, 0, 11)
	l.escapou()
	l.desfazer()
	var g: Array = Seguranca.aqui()["gravacoes"]
	checar(g.size() == 1 and float(g[0]["valor"]) == 24.0, "gravado: 60% volta no outro dia")
	Jogo.dia += 1
	Seguranca.aqui()["dia"] = Jogo.dia
	loja.tempo_dia = Ritmo.duracao_dia() * 0.3
	for d in loja.dinheiros.duplicate():
		loja.dinheiros.erase(d)
		d.queue_free()
	_acelera()
	checar(await ate(func(): return loja.seguranca.gente.any(func(x): return is_instance_valid(x) and x is Arrependido), 4.0), "ele aparece")
	checar(await ate(func(): return Acontecimentos.quantos("ladrao_devolveu", 1) == 1, 20.0), "e deixa o dinheiro")
	Engine.time_scale = 1.0


func _antena() -> void:
	var loja := await _aberta()
	_some(loja)
	await _kit(loja)
	for o in loja.pecas:
		if o is PecaSeguranca and o.id_peca != "antena_porta":
			o.entrada()["pifou"] = true
	var l := await _com_saque(loja)
	l.gravado = false
	_acelera(2.0)
	checar(await ate(func(): return l.descoberto, 12.0), "a antena apita na porta e ele corre")
	checar(l.correndo and not l.saque.is_empty(), "ainda com o que pegou: dá pra correr atrás")
	Engine.time_scale = 1.0


func _pifa_e_conserta() -> void:
	var loja := await _aberta()
	await _kit(loja)
	var antes := Seguranca.protecao()
	CmdSeguranca.pifar(loja)
	checar(Seguranca.protecao() < antes and not Seguranca.tem_equipamento("camera_seguranca"), "pifado não protege")
	var cam: PecaSeguranca = loja.pecas.filter(func(o): return o is PecaSeguranca and o.id_peca == "camera_seguranca")[0]
	var tinha := Jogo.dinheiro
	checar(cam.acao(loja.jogador) != "", "aparece o conserto")
	cam.interagir(loja.jogador)
	checar(not cam.pifada() and Jogo.dinheiro == tinha - 25.0 and Seguranca.tem_equipamento("camera_seguranca"), "consertar custa e volta a funcionar")


func _contrata(loja: Loja) -> Vigia:
	CmdSeguranca.contratar(loja)
	await get_tree().physics_frame
	for f in loja.funcionarios_nos:
		if f is Vigia:
			f.visible = true
			f.global_position = f.posto()
			return f
	return null


func _vigia_pega() -> void:
	var loja := await _aberta()
	_some(loja)
	var v := await _contrata(loja)
	checar(v != null and v.is_inside_tree(), "o vigia contratado está na loja")
	if v == null:
		return
	checar(Seguranca.protecao() >= 24.0, "e protege")
	Jogo.do_cargo("vigia")[0]["trait"] = "caprichoso"
	var l := await _com_saque(loja, "dona_sacola")
	l.descobrir()
	_acelera(2.0)
	checar(await ate(func(): return Acontecimentos.quantos("ladrao_pego", 1) == 1, 14.0), "corre atrás e segura")
	checar(loja.dinheiros.size() == 1, "o dinheiro volta")
	checar(await ate(func(): return v.estado == "livre" and v._acelera == 1.0, 6.0), "e ele volta pra ronda")
	Engine.time_scale = 1.0


func _vigia_no_varejo() -> void:
	var loja := await _aberta("esportes")
	var v := await _contrata(loja)
	checar(v != null, "o vigia trabalha também na loja de prateleira")
	_acelera()
	await esperar(6.0)
	checar(is_instance_valid(v) and v.estado in ["livre", "ocupado"], "e ronda sem travar")
	Engine.time_scale = 1.0


func _arruaceiro() -> void:
	var loja := await _aberta()
	_some(loja)
	_acelera()
	var a := loja.seguranca.chamar_arruaceiro("chutador")
	checar(await ate(func(): return a._feitos >= 1, 15.0), "entra e apronta")
	checar(await ate(func(): return a.estado == "saindo", 40.0), "sozinho, cansa e sai")
	checar(Acontecimentos.de("bagunca_fim", 1)[0]["como"] == "cansou", "a loja ficou com a fama")
	Engine.time_scale = 1.0


func _taco_espanta() -> void:
	var loja := await _aberta()
	var a := loja.seguranca.chamar_arruaceiro()
	a.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 3.0)
	a._rota.clear()
	loja.jogador.segurar({"tipo": "taco"})
	loja.jogador.global_position = a.global_position + Vector3(0, 0.05, 1.8)
	loja.jogador.rotation.y = 0.0
	checar(await ate(func(): return a._espantado, 2.0), "ver o taco basta")
	checar(a.correndo and Acontecimentos.de("bagunca_fim", 1)[0]["como"] == "taco", "sai correndo")


func _rival_ligado() -> void:
	Jogo.rival = {"jogada": "normal"}
	Jogo.reputacao = 4.0


func _bigode_receita() -> void:
	var loja := await _aberta()
	_some(loja)
	_rival_ligado()
	var r := str(Dados.ramo("lanchonete")["cardapio"].keys()[0])
	Jogo.maestria[r] = 9
	checar(Bigode.melhor_receita() == r, "ele quer a receita que você faz melhor")
	_acelera()
	for d in ["vovo", "planta"]:
		Bigode.memoria()["copias"] = []
		var b := loja.seguranca.chamar_bigode("receita", d)
		checar(await ate(func(): return not b.levando.is_empty(), 35.0), "de %s: entra, espia e fotografa" % d)
		var id := b.get_instance_id()
		checar(await ate(func(): return not is_instance_id_valid(id), 40.0), "e escapa com a foto")
		checar(Bigode.copias().size() == 1 and Bigode.mult_intervalo(loja) > 1.0, "a cópia vai pra loja dele")
	checar(int(Bigode.memoria()["planos"]["receita"]["deu"]) == 2, "ele lembra que deu certo")
	Bigode.estragar_copias()
	checar(Bigode.mult_intervalo(loja) == 1.0 and int(Bigode.memoria()["rancor"]) == 1, "trocar o sal pelo açúcar acaba com a cópia")
	Engine.time_scale = 1.0


func _bigode_pego() -> void:
	var loja := await _aberta()
	_some(loja)
	_rival_ligado()
	Jogo.maestria[str(Dados.ramo("lanchonete")["cardapio"].keys()[0])] = 9
	var b := loja.seguranca.chamar_bigode("receita", "caixa")
	b.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 2.0)
	b._rota.clear()
	b.levando = {"tipo": "receita", "receita": Bigode.melhor_receita()}
	loja.jogador.global_position = b.global_position + Vector3(0, 0.05, 1.3)
	checar(b.acao(loja.jogador) == Dados.t("big_acao_levantar"), "levantar a caixa")
	b.interagir(loja.jogador)
	checar(b.descoberto and b._corpo.visible, "lá está ele")
	b.interagir(loja.jogador)
	checar(b.levando.is_empty() and Acontecimentos.quantos("bigode_pego", 1) == 1, "seguro: a foto fica")
	checar(int(Bigode.memoria()["vergonha"]) > Jogo.dia and Bigode.chance() == 0.0, "some uns dias de vergonha")
	checar(int(Bigode.memoria()["disfarces"]["caixa"]["pego"]) == 1, "e lembra que a caixa não funciona")
	_acelera()
	var id := b.get_instance_id()
	checar(await ate(func(): return not is_instance_id_valid(id), 25.0) and Bigode.copias().is_empty(), "vai embora sem nada")
	Engine.time_scale = 1.0


func _bigode_planos() -> void:
	var loja := await _aberta()
	_some(loja)
	_rival_ligado()
	await _kit(loja)
	_acelera()
	var b := loja.seguranca.chamar_bigode("sabotar", "fiscal")
	checar(await ate(func(): return not b.levando.is_empty(), 40.0), "sabota")
	checar(Seguranca.equipamentos().size() == Seguranca.equipamentos("", false).size() - 1, "uma peça ficou sem tomada")
	b.segurado("jogador")
	checar(Seguranca.equipamentos().size() == Seguranca.equipamentos("", false).size(), "pego, ele mesmo religa")
	var rng := RandomNumberGenerator.new()
	var f := Jogo.gerar_candidato(rng, "atendente")
	f["felicidade"] = 90.0
	Jogo.funcionarios.append(f)
	loja._criar_funcionario(f)
	b = loja.seguranca.chamar_bigode("recrutar", "turista")
	checar(await ate(func(): return b.descoberto, 40.0), "quem está feliz entrega ele")
	b.desfazer()
	f["felicidade"] = 30.0
	b = loja.seguranca.chamar_bigode("recrutar", "turista")
	checar(await ate(func(): return not b.levando.is_empty(), 40.0) and float(f["felicidade"]) < 30.0, "quem está triste balança")
	Engine.time_scale = 1.0


func _bigode_boato() -> void:
	var loja := await _aberta()
	_some(loja)
	_rival_ligado()
	_acelera()
	var b := loja.seguranca.chamar_bigode("boato", "turista")
	checar(await ate(func(): return b.estado == "boato", 12.0), "monta o megafone na calçada")
	checar(Bigode.mult_intervalo(loja) > 1.3, "enquanto ele grita, entra menos gente")
	b.levar_pancada({"tipo": "carne"}, Vector3(0, 0, -1), 0.8, loja.jogador)
	checar(b.descoberto and b.tonto > 0.0, "uma carne na cara resolve")
	checar(await ate(func(): return b.estado == "fugindo", 5.0) and Bigode.mult_intervalo(loja) == 1.0, "e o boato acaba")
	Engine.time_scale = 1.0


func _plano_do_dia() -> void:
	var loja := await _aberta()
	var n := 0
	for k in 60:
		Seguranca.aqui()["ultimo"] = 0
		loja.seguranca._planejar()
		n += (Seguranca.aqui()["plano"] as Array).size()
	checar(n > 3 and n < 80, "visitas dosadas: %d em 60 dias seguidos sem folga" % n)
	Acesso.definir("confusao", 2, false)
	n = 0
	for k in 30:
		Seguranca.aqui()["ultimo"] = 0
		loja.seguranca._planejar()
		n += (Seguranca.aqui()["plano"] as Array).size()
	Acesso.definir("confusao", 0, false)
	checar(n == 0, "nas opções dá pra desligar ladrões e confusão")
	Seguranca.aqui()["ultimo"] = Jogo.dia
	loja.seguranca._marcar_gente(Seguranca.aqui())
	var sem := loja.seguranca.risco()
	await _kit(loja)
	CmdSeguranca.contratar(loja)
	checar(loja.seguranca.risco() < sem * 0.7, "proteção diminui o risco (%.2f → %.2f)" % [sem, loja.seguranca.risco()])
	Jogo.dia = 2
	Seguranca.aqui()["ultimo"] = 0
	loja.seguranca._planejar()
	checar((Seguranca.aqui()["plano"] as Array).is_empty(), "nos primeiros dias, ninguém")


func _fim_do_dia() -> void:
	var loja := await _aberta()
	_some(loja)
	var l := await _com_saque(loja)
	var antes := Jogo.dinheiro
	loja.seguranca.chamar_bigode("receita", "vovo")
	loja.seguranca.limpar()
	loja.recolher_dinheiro_restante()
	await get_tree().physics_frame
	checar(not is_instance_valid(l) and loja.seguranca.gente.is_empty(), "o dia acaba e ninguém fica")
	checar(is_equal_approx(Jogo.dinheiro, antes + 40.0), "o que estava com ele volta pro caixa")
