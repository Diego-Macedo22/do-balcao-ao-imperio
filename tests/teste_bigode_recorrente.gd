extends "res://tests/caso.gd"
## O Seu Bigode que não some mais: a agenda (30 dias, todos os ramos), as aparições, as trapaças, os golpes, o que o jogador pode fazer
## com ele e a garantia de que nada disso prende a loja.

const RAMOS := ["lanchonete", "esportes", "tecnologia", "geek", "roupas", "correios", "quiosque"]


func provas() -> Array:
	return [_dados, _trinta_dias, _aula, _aparicoes, _todos_os_ramos, _apronta, _pego_no_flagra, _estragos, _ao_alcance, _rato_e_seta, _conversa, _panfletos_de_volta, _vassourada, _voando,
		_golpe_em_tres_dias, _toupeira, _barraca, _caixas, _trofeu, _respeito, _socio, _prova, _save, _opcoes, _save_antigo, _nao_prende, _dia_de_verdade]


func _aberta(ramo := "lanchonete", nivel := 8) -> Loja:
	Jogo.extras.erase("bigode")
	var loja := await nova_loja(ramo, nivel)
	Jogo.dia = 10
	Jogo.rival = {"jogada": "normal"}
	Jogo.reputacao = 4.0
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	Seguranca.aqui()["dia"] = Jogo.dia
	Seguranca.aqui()["plano"] = []
	Bigode.memoria()["hoje"] = {"dia": Jogo.dia, "cenas": []}  # quem entra é quem a prova chama
	_some(loja)
	return loja


func _some(loja: Loja) -> void:
	loja.jogador.global_position = loja.nascer + Vector3(0, 0.05, 14)
	loja.jogador.rotation.y = PI


func _perto(loja: Loja, n: Node3D, d := 1.2) -> void:
	loja.jogador.global_position = n.global_position + Vector3(0, 0.05, d)


func _dados() -> void:
	var c := Bigode.cfg()
	var falta := []
	for idioma in ["pt", "en", "es"]:
		Dados.definir_idioma(idioma, false)
		for p in c["pontas"]:
			for k in ["_aviso", "_1", "_2", "_3"]:
				if not Dados.textos.has("bg_p_%s%s" % [p, k]):
					falta.append("%s bg_p_%s%s" % [idioma, p, k])
		for e in c["estragos"]:
			for k in ["acao", "aviso", "cli_1", "cli_2", "faz", "fim"]:
				if not Dados.textos.has("bg_e_%s_%s" % [e, k]):
					falta.append("%s bg_e_%s_%s" % [idioma, e, k])
		for f in c["conversas"]:
			for n in range(1, int(c["conversas"][f]) + 1):
				for k in ["", "_a", "_ar", "_b", "_br", "_c", "_cr"]:
					if not Dados.textos.has("bg_c_%s_%d%s" % [f, n, k]):
						falta.append("%s bg_c_%s_%d%s" % [idioma, f, n, k])
	Dados.definir_idioma("pt", false)
	checar(falta.is_empty(), "textos nos três idiomas %s" % [falta.slice(0, 5)])
	for e in c["estragos"]:
		var d := CoisasBigode.fazer("no_" + str(e))
		checar(d.mesh.get_surface_count() == 1, "desenho de uma malha só: " + str(e))
		d.free()
	var mudos := []
	for p in c["pontas"]:
		var coisa := str(c["pontas"][p].get("coisa", ""))
		if coisa != "":
			var d := CoisasBigode.fazer(coisa)
			if (d.mesh as ArrayMesh).surface_get_array_len(0) < 12:
				mudos.append(p)
			d.free()
	checar(mudos.is_empty(), "toda tralha de mão tem desenho %s" % [mudos])
	checar(c["por_ramo"].has("salao"), "o salão de beleza já tem a trapaça dele esperando")
	for a in ["bigode_reagiu", "bigode_desfez", "bigode_golpe"]:
		checar(Progressao.atividade(a).has("xp") and Dados.textos.has("evo_a_" + a), "atividade de evolução: " + a)
	checar(not Dados.peca("bigode_ouro").has("preco") and Dados.textos.has("peca_bigode_ouro"), "o Bigode de Ouro existe e não se compra")


## 30 dias em cada ramo, várias carreiras: ele aparece quase sempre, nunca some dois dias e não se repete.
func _trinta_dias() -> void:
	for ramo in RAMOS:
		var loja := await nova_loja(ramo, 1)
		loja.set_process(false)
		loja.seguranca.set_process(false)
		var veio := 0
		var buraco := 0
		var repetiu := 0
		var golpes := 0
		var por_dia := 0
		var no_ramo := {}
		for carreira in 12:
			Jogo.extras.erase("bigode")
			Jogo.rival = {}
			var vazio := 0
			var antes := ""
			for d in range(2, 31):
				Jogo.dia = d
				Jogo.nivel = 1 + d / 4
				if d >= 3:
					Jogo.rival = {"jogada": "normal"}
				var cenas := AgendaBigode.cenas()
				por_dia = maxi(por_dia, cenas.size())
				vazio = 0 if not cenas.is_empty() else vazio + 1
				buraco = maxi(buraco, vazio)
				veio += int(not cenas.is_empty())
				for x: Dictionary in cenas:
					var k := str(x["id"])
					match str(x["tipo"]):
						"ponta": k = k if k != "" else AgendaBigode.escolher_ponta()
						"trapaca":
							var e := AgendaBigode.escolher_estrago(ramo)
							no_ramo[e] = true
							k = "e:" + e
							Bigode.memoria()["ultima_trapaca"] = d
						"golpe":
							golpes += 1
							k = "g:" + k
							Bigode.memoria()["golpe_id"] = str(x["id"])
							Bigode.memoria()["golpe_ultimo"] = d
							Bigode.memoria()["golpe"] = {}
					repetiu += int(k == antes)
					antes = k
					AgendaBigode.veio(k)
		var pc := 100.0 * veio / (12 * 29)
		checar(pc >= 80.0 and buraco <= 1, "%s: aparece em %.0f%% dos dias e nunca some mais de um (maior: %d)" % [ramo, pc, buraco])
		checar(repetiu == 0 and por_dia <= 3, "%s: nunca a mesma coisa em seguida (%d) e no máximo 3 cenas por dia (%d)" % [ramo, repetiu, por_dia])
		var daqui: Array = Bigode.cfg()["por_ramo"][ramo]
		checar(daqui.all(func(e): return no_ramo.has(e)) and no_ramo.size() >= daqui.size() + 2, "%s: apronta o que é do ramo e o que serve em qualquer porta %s" % [ramo, no_ramo.keys()])
		checar(golpes >= 12, "%s: tem grande golpe (%.1f por carreira)" % [ramo, golpes / 12.0])
		loja.queue_free()
		await get_tree().process_frame
	checar(AgendaBigode.escolher_estrago("ramo_que_nao_existe") in Bigode.cfg()["gerais"], "ramo novo sem trapaça própria usa as gerais")


## Enquanto o jogador aprende ele só passa na calçada, e com pouca coisa.
func _aula() -> void:
	Jogo.extras.erase("bigode")
	var c := Bigode.cfg()["pontas"] as Dictionary
	checar(c.values().filter(func(p): return bool(p.get("aula", false))).all(func(p): return str(p["onde"]) != "dentro"), "na aula ele não entra na loja")
	Jogo.rival = {}
	checar(AgendaBigode.fase() == "olheiro" and Bigode.chance() == 0.0, "antes do rival abrir ele é só um olheiro, sem trapaça")
	for d in [2, 3]:
		Jogo.dia = d
		checar(not AgendaBigode.cenas().is_empty() or d == 3, "já no dia %d ele dá as caras" % d)
		for x in AgendaBigode.cenas():
			AgendaBigode.veio("x%d" % d)


func _aparicoes() -> void:
	var loja := await _aberta()
	Engine.time_scale = 6.0
	for id: String in Bigode.cfg()["pontas"]:
		if id == "pista":
			continue  # vem com o golpe
		loja.tempo_dia = 0.0  # o dia não acaba no meio da prova
		var b := loja.seguranca.chamar_ponta(id)
		var veio := await ate(func(): return is_instance_valid(b) and (b.estado == "cena" or b._chegou), 12.0)
		var n := b.get_instance_id()
		var falou := veio and await ate(func(): return b._balao.text != "", 5.0)
		var foi := await ate(func(): return not is_instance_id_valid(n), 25.0)
		checar(veio and falou and foi, "%s: chega, fala e vai embora" % id)
	checar(Acontecimentos.quantos("bigode_ponta", 1) >= 5, "e a rua fica sabendo")
	Engine.time_scale = 1.0


func _todos_os_ramos() -> void:
	for ramo in RAMOS:
		var loja := await _aberta(ramo)
		Engine.time_scale = 6.0
		var ok := true
		for id in ["provoca", "freguesia", "placa"]:
			var b := loja.seguranca.chamar_ponta(id)
			ok = ok and await ate(func(): return is_instance_valid(b) and b.estado == "cena", 14.0)
			b.sair(false)
			var n := b.get_instance_id()
			ok = ok and await ate(func(): return not is_instance_id_valid(n), 25.0)
		checar(ok, "%s: aparece na calçada e no salão, e sai" % ramo)
		Engine.time_scale = 1.0
		loja.queue_free()
		await get_tree().process_frame


## O plano "aprontar" do começo ao fim, sem ninguém olhando.
func _apronta() -> void:
	for ramo in RAMOS:
		var loja := await _aberta(ramo)
		Engine.time_scale = 6.0
		var daqui: Array = Bigode.cfg()["por_ramo"][ramo] + ["placa_fechado"]
		for e: String in daqui:
			var b := loja.seguranca.chamar_bigode("aprontar", ["turista", "caixa"].pick_random(), e)
			var fez := await ate(func(): return not loja.seguranca.estragos.is_empty(), 30.0)
			var n := b.get_instance_id()
			checar(fez and str(loja.seguranca.estragos[0].id) == e and Bigode.mult_intervalo(loja) > 1.0, "%s: %s fica no lugar e atrapalha" % [ramo, e])
			var foi := await ate(func(): return not is_instance_id_valid(n), 40.0)
			checar(foi and int(Bigode.memoria()["venceu"]) == Jogo.dia, "%s: ele escapa contente" % ramo)
			if fez:
				var x: EstragoBigode = loja.seguranca.estragos[0]
				for k in int(EstragoBigode.cfg(e)["toques"]):
					x.interagir(loja.jogador)
				checar(loja.seguranca.estragos.is_empty() and is_equal_approx(EstragoBigode.mult(loja), 1.0), "%s: %d toque(s) e está resolvido" % [ramo, int(EstragoBigode.cfg(e)["toques"])])
		Engine.time_scale = 1.0
		loja.queue_free()
		await get_tree().process_frame


func _pego_no_flagra() -> void:
	var loja := await _aberta()
	var b := loja.seguranca.chamar_bigode("aprontar", "vovo", "sal_acucar")
	b.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 2.0)
	b._rota.clear()
	_perto(loja, b)
	b.interagir(loja.jogador)
	checar(b.descoberto and loja.seguranca.estragos.is_empty(), "puxou o bigode a tempo: nada foi feito")
	b.segurado("jogador")
	checar(int(Bigode.memoria()["respeito"]) == 1 and AgendaBigode.com_vergonha() == true and Bigode.chance() == 0.0, "ele fica com vergonha e um pouco mais de respeito")
	Jogo.dia += 1
	checar(AgendaBigode.escolher_ponta() in ["saco", "costas"], "amanhã ele vem escondido, mas vem")
	checar(not AgendaBigode.cenas("trapaca").size() > 0, "sem trapaça enquanto a vergonha dura")
	Jogo.dia += int(Bigode.cfg()["vergonha_dias"])
	checar(not AgendaBigode.com_vergonha(), "e dois dias depois está pronto pra outra")


func _estragos() -> void:
	var loja := await _aberta()
	var c := await freguesa(loja)
	c.estado = "esperando"
	for e in ["sal_acucar", "almofada", "placa_fechado", "seta"]:
		var x := EstragoBigode.por(loja, e)
		if e == "sal_acucar":
			x.global_position = c.global_position + Vector3(0.5, 0, 0.5)
	checar(EstragoBigode.mult(loja) <= float(Bigode.cfg()["estrago_regra"]["mult_max"]) + 0.001, "o prejuízo tem teto (%.2f)" % EstragoBigode.mult(loja))
	var paciencia := c.paciencia
	checar(await ate(func(): return c._balao != null and c._balao.text != "" if "_balao" in c else true, 6.0), "o freguês comenta")
	checar(c.paciencia >= paciencia - c.paciencia_max * 0.3, "e não vai embora por causa disso")
	var n := loja.seguranca.estragos.size()
	for x in loja.seguranca.estragos.duplicate():
		if x.is_in_group(Golpe.LANCAVEL):
			x.ser_lancado(Vector3(0, 0, 1), {}, 1.0, loja.jogador)
	checar(loja.seguranca.estragos.size() == n - 2, "o que está na calçada sai na vassourada")
	loja.seguranca.limpar()
	await get_tree().physics_frame
	checar(loja.seguranca.estragos.is_empty() and Bigode.mult_intervalo(loja) == 1.0, "no fim do dia não sobra nada")


## Todo estrago cai onde o jogador chega a pé e a mão alcança.
func _ao_alcance() -> void:
	for ramo in RAMOS:
		var loja := await _aberta(ramo)
		var ruins := []
		for e: String in Bigode.cfg()["por_ramo"][ramo] + Bigode.cfg()["gerais"]:
			for k in 6:
				var l := EstragoBigode.lugar(loja, e)
				var a: Vector3 = l["agir"]
				var longe := Vector2(a.x - l["pos"].x, a.z - l["pos"].z).length()
				if longe > 2.2 or loja.caminho(loja.porta_entrada, a).is_empty():
					ruins.append([e, l["pos"], a])
		checar(ruins.is_empty(), "%s: dá pra chegar em tudo %s" % [ramo, ruins.slice(0, 3)])
		loja.queue_free()
		await get_tree().process_frame


func _rato_e_seta() -> void:
	var loja := await _aberta()
	var r := EstragoBigode.por(loja, "rato")
	var p := r.global_position
	Engine.time_scale = 4.0
	checar(await ate(func(): return r.global_position.distance_to(p) > 0.6, 6.0), "o rato de corda corre pelo salão")
	r.interagir(loja.jogador)
	Engine.time_scale = 1.0
	EstragoBigode.por(loja, "seta")
	loja.entregas.a_caminho.append({"id": "mesa", "t": 10.0})
	await esperar(1.0)
	var t := float(loja.entregas.a_caminho[0]["t"])
	checar(t > 18.0 and t < 25.0, "a seta atrasa o caminhão uma vez só (%.0f s)" % t)
	Engine.time_scale = 8.0
	checar(await ate(func(): return loja.entregas.a_caminho.is_empty(), 12.0), "e a encomenda vem do mesmo jeito")
	Engine.time_scale = 1.0


func _conversa() -> void:
	var loja := await _aberta()
	for x in ["a", "b", "c", ""]:
		var b := loja.seguranca.chamar_ponta("provoca")
		b.global_position = b._lugar()
		b._rota.clear()
		await esperar(0.2)
		_perto(loja, b)
		checar(b.acao(loja.jogador) == Dados.t("bg_acao_falar"), "dá pra falar com ele")
		var xp := Jogo.xp
		b.interagir(loja.jogador)
		var t := loja._tela_aberta as TelaBigode
		await get_tree().process_frame
		checar(t != null and t.opcoes.size() == 3 and get_tree().paused, "três respostas, e o jogo espera")
		var r := int(Bigode.memoria()["respeito"])
		if x == "":
			t._on_fechar()
			checar(not get_tree().paused and not b._conversou, "fechar sem responder não custa nada")
		else:
			t.responder("abc".find(x))
			checar(not get_tree().paused and b._conversou and b._balao.text != "" and b.acao(loja.jogador) == "", "%s: ele responde e a conversa acaba" % x)
			if x == "a":
				checar(int(Bigode.memoria()["respeito"]) == r + 1 and Jogo.xp > xp, "na boa: respeito (e experiência)")
			elif x == "c":
				checar(b.estado == "fugindo", "firme: vai embora correndo")
		await get_tree().process_frame
		loja.seguranca.limpar()


func _panfletos_de_volta() -> void:
	var loja := await _aberta()
	Engine.time_scale = 6.0
	var b := loja.seguranca.chamar_ponta("panfleto")
	checar(await ate(func(): return not loja.seguranca.estragos.is_empty(), 25.0), "ele larga os panfletos na porta")
	var n := b.get_instance_id()
	await ate(func(): return not is_instance_id_valid(n), 20.0)
	Engine.time_scale = 1.0
	var e: EstragoBigode = loja.seguranca.estragos[0]
	e.interagir(loja.jogador)
	checar(e.acao(loja.jogador).contains("1/2"), "falta um toque")
	e.interagir(loja.jogador)
	checar(int(Bigode.memoria()["panfletos"]) == 1, "guardados pra depois")
	b = loja.seguranca.chamar_ponta("pipoca")
	await get_tree().physics_frame
	_perto(loja, b)
	checar(b.acao(loja.jogador) == Dados.t("bg_acao_devolver"), "e dá pra devolver")
	b.interagir(loja.jogador)
	checar(b.estado == "fugindo" and int(Bigode.memoria()["panfletos"]) == 0, "chuva de panfleto nele")


func _vassourada() -> void:
	var loja := await _aberta()
	var b := loja.seguranca.chamar_ponta("cardapio")
	await get_tree().physics_frame
	b.levar_pancada({"tipo": "vassoura"}, Vector3(0, 0, 4), 1.0, loja.jogador)
	checar(not b._corpo.find_children("BigodeTorto*", "BoneAttachment3D", true, false).is_empty(), "o bigode entorta")
	checar(b._balao.text != "" and Acontecimentos.quantos("bigode_vassourada", 1) == 1, "ele reclama e a rua fica sabendo")
	Engine.time_scale = 4.0
	checar(await ate(func(): return b.estado == "fugindo" and b.correndo, 6.0), "e foge")
	var n := b.get_instance_id()
	checar(await ate(func(): return not is_instance_id_valid(n), 20.0), "até sumir")
	Engine.time_scale = 1.0
	b = null
	var t := loja.seguranca.chamar_bigode("aprontar", "fiscal", "almofada")
	await get_tree().physics_frame
	t.levando = {"tipo": "caixa", "saque": {}, "coisa": "x"}
	t.levando = {"tipo": "receita", "receita": "x"}
	t.levar_pancada({"tipo": "vassoura"}, Vector3(0, 0, 4), 1.0, loja.jogador)
	checar(t.descoberto and t.levando.is_empty() and AgendaBigode.com_vergonha() == true, "de disfarce: descoberto, larga o que levava e fica com vergonha")
	Jogo.dia += 1
	Bigode.memoria()["vergonha"] = 0
	loja.seguranca.limpar()
	var c := loja.seguranca.chamar_ponta("provoca")
	checar(not c._corpo.find_children("PecaDisfarce*", "BoneAttachment3D", true, false).is_empty(), "no dia seguinte ele vem de capacete")


## A vassourada de verdade (com voo): o que vale é ele acordar, fugir e sumir, em qualquer papel.
func _voando() -> void:
	var loja := await _aberta()
	Engine.time_scale = 4.0
	for k in 3:
		loja.tempo_dia = 0.0
		Bigode.memoria()["vergonha"] = 0
		var b: Intruso = loja.seguranca.chamar_ponta("provoca") if k < 2 else loja.seguranca.chamar_bigode("aprontar", "vovo", "sal_acucar")
		if k > 0:
			b.global_position = loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 2.0)
			b._rota.clear()
		await get_tree().physics_frame
		Pancada.em(loja, b, {"tipo": "vassoura"}, Vector3(0.4, 0, 1), 1.4, loja.jogador)
		checar(b.has_meta(Tombo.META) and b._balao.text != "", "%d: voa e reclama" % k)
		var n := b.get_instance_id()
		checar(await ate(func(): return not is_instance_id_valid(n), 30.0), "%d: acorda, foge e some" % k)
	loja.tempo_dia = 0.0
	var g := loja.seguranca.chamar_golpe("toupeira")
	for k in 3:
		await ate(func(): return is_instance_valid(g) and g._passo == "fora", 12.0)
		Pancada.em(loja, g._ele, {"tipo": "vassoura"}, Vector3.BACK, 1.4, loja.jogador)
	checar(int(Bigode.memoria()["frustrados"]) == 1, "toupeira na vassoura")
	checar(await ate(func(): return loja.seguranca.gente.is_empty(), 25.0) and Tombo.agora == 0, "ninguém ficou voando")
	Engine.time_scale = 1.0


func _golpe_em_tres_dias() -> void:
	var loja := await _aberta()
	seed(3)
	var m := Bigode.memoria()
	m["golpe_ultimo"] = 0
	var pista := -1
	for d in range(12, 40):
		Jogo.dia = d
		var c := AgendaBigode.cenas()
		if c.any(func(x): return str(x["id"]) == "pista"):
			pista = d
			break
	checar(pista > 0, "um dia ele deixa cair a pista")
	var b := loja.seguranca.chamar_ponta("pista")
	b._acabar()
	var e: EstragoBigode = loja.seguranca.estragos[0]
	checar(e.id == "papel", "o papel fica no chão")
	e.interagir(loja.jogador)
	var t := loja._tela_aberta as TelaBigode
	checar(t != null and t.carta and bool(m["golpe"]["prevenido"]), "ler o plano deixa você prevenido")
	t.responder(0)
	var id := str(m["golpe"]["id"])
	Jogo.dia = pista + 1
	checar(AgendaBigode.cenas("ponta").any(func(x): return str(x["id"]) == "ensaio_" + id), "na véspera ele ensaia")
	Jogo.dia = pista + 2
	checar(AgendaBigode.cenas("golpe").size() == 1 and str(AgendaBigode.cenas("golpe")[0]["id"]) == id, "e no dia marcado, o golpe")
	checar(AgendaBigode.na_hora(0.95, false).is_empty(), "tarde demais, não começa")
	Jogo.dia = pista + 3
	checar(AgendaBigode.cenas("golpe").size() == 1, "o que não coube num dia fica pro outro")
	checar(AgendaBigode.na_hora(0.5, true).is_empty(), "com o jogador longe ele espera")
	checar(not AgendaBigode.na_hora(0.5, false).is_empty(), "com o jogador na loja, começa")


func _toupeira() -> void:
	for ramo in ["lanchonete", "quiosque", "geek"]:
		var loja := await _aberta(ramo)
		var g := loja.seguranca.chamar_golpe("toupeira")
		checar(g._lugares.size() >= 3 and Bigode.mult_intervalo(loja) > 1.0, "%s: %d buracos no salão" % [ramo, g._lugares.size()])
		Engine.time_scale = 4.0
		var pegou := 0
		var antes := -1
		for k in 3:
			if not await ate(func(): return is_instance_valid(g) and g._passo == "fora", 12.0):
				break
			checar(g._qual != antes, "sai de outro buraco")
			antes = g._qual
			if k % 2 == 0:
				g._ele.interagir(loja.jogador)
			else:
				g._ele.levar_pancada({"tipo": "vassoura"}, Vector3.FORWARD, 1.0, loja.jogador)
			pegou += 1
		checar(pegou == 3 and g._acabou and Acontecimentos.quantos("bigode_frustrado", 1) == 1, "%s: três e o túnel está tampado" % ramo)
		checar(Conversas.estado()["lembrancas"].any(func(l): return str(l["k"]) == "bigode_toupeira"), "vira lembrança")
		checar(await ate(func(): return loja.seguranca.gente.is_empty(), 25.0), "ele foge e a loja volta ao normal")
		Engine.time_scale = 1.0
		loja.queue_free()
		await get_tree().process_frame
	var l := await _aberta()
	var g2 := l.seguranca.chamar_golpe("toupeira")
	g2._t = 1000.0
	await esperar(0.2)
	checar(not is_instance_valid(g2) and int(Bigode.memoria()["venceu"]) == Jogo.dia and not AgendaBigode.com_vergonha(), "ninguém pegou: ele cansa e vai embora")


func _barraca() -> void:
	var loja := await _aberta()
	var g := loja.seguranca.chamar_golpe("barraca")
	checar(Bigode.mult_intervalo(loja) >= 1.29, "a barraca desvia freguês")
	_perto(loja, g._ele)
	g._ele.interagir(loja.jogador)
	for k in 3:
		await ate(func(): return loja._tela_aberta is TelaBigode, 4.0)
		var t := loja._tela_aberta as TelaBigode
		if t == null:
			break
		var certa := -1
		for i in 3:
			if (t.opcoes[i]["f"] as Callable).get_bound_arguments()[0] == true:
				certa = i
		t.responder(certa if k > 0 else (certa + 1) % 3)
		if k == 0:
			checar(g._certas == 0 and not g._acabou, "errou a primeira: ele se acha")
		await get_tree().process_frame
	checar(not is_instance_valid(g) and int(Bigode.memoria()["frustrados"]) == 1, "duas certas: ele recolhe a barraca")
	loja.seguranca.limpar()
	g = loja.seguranca.chamar_golpe("barraca")
	for k in 3:
		(g._alvos[0] as AlvoBigode).ser_lancado(Vector3.BACK, {}, 1.0, loja.jogador)
	checar(g._acabou, "ou na vassoura")
	loja.seguranca.limpar()
	g = loja.seguranca.chamar_golpe("barraca")
	g._duelo()
	(loja._tela_aberta as TelaBigode)._on_fechar()
	checar(not get_tree().paused and not g._acabou and g._espera_duelo > 0.0, "desistir do duelo não trava nada")
	g._t = 1000.0
	await esperar(0.2)
	checar(int(Bigode.memoria()["boato_ate"]) == Jogo.dia + 1, "ele vendeu tudo: fica o boato, por um dia")


func _caixas() -> void:
	var loja := await _aberta("roupas")
	Bigode.memoria()["golpe"] = {"id": "caixas", "dia": Jogo.dia, "prevenido": true}
	var g := loja.seguranca.chamar_golpe("caixas")
	checar(g.prevenido and g._alvos.size() >= 4, "%d presentes, e quem leu o plano sabe o que procurar" % g._alvos.size())
	for a in g._alvos.duplicate():
		if a != g._ele:
			a.interagir(loja.jogador)
			break
	checar(not g._acabou, "no errado, só confete")
	g._ele.interagir(loja.jogador)
	checar(g._acabou and Acontecimentos.quantos("bigode_frustrado", 1) == 1, "no certo, o Seu Bigode")


func _trofeu() -> void:
	var loja := await _aberta()
	for k in 3:
		var g := loja.seguranca.chamar_golpe(["toupeira", "barraca", "caixas"][k])
		g._venceu()
		loja.seguranca.limpar()
	checar(Jogo.encomendas.has("bigode_ouro") and bool(Bigode.memoria()["trofeu"]), "o terceiro golpe frustrado rende o Bigode de Ouro")
	loja.seguranca.chamar_golpe("toupeira")._venceu()
	checar(Jogo.encomendas.count("bigode_ouro") == 1, "um só")
	var d := PecaSeguranca.desenho("bigode_ouro")
	checar(d.get_child_count() > 4, "e ele tem desenho")
	d.free()


func _respeito() -> void:
	await _aberta()
	var c: Dictionary = Bigode.cfg()["respeito"]
	checar(AgendaBigode.fase() == "inimigo", "começa inimigo")
	AgendaBigode.respeitar(int(c["rival"]))
	checar(AgendaBigode.fase() == "rival", "vira rival")
	var antes := Bigode.chance()
	AgendaBigode.respeitar(99)
	checar(AgendaBigode.fase() == "respeito" and int(Bigode.memoria()["respeito"]) == int(c["max"]), "e depois respeito")
	checar(Bigode.chance() < antes and Bigode.chance() > 0.1, "apronta menos, mas não para (%.2f → %.2f)" % [antes, Bigode.chance()])
	var vistas := {}
	for k in 200:
		vistas[AgendaBigode.escolher_ponta()] = true
	checar(vistas.has("coxinha") and vistas.has("elogio") and not vistas.has("socio_visita"), "as aparições acompanham")


func _socio() -> void:
	var loja := await _aberta()
	Projetos.feitos()["bigode"] = Jogo.dia
	checar(Projetos.socio_do_bigode() and AgendaBigode.fase() == "socio", "agora ele é sócio")
	Jogo.dia += 1
	Bigode.memoria()["ultima"] = 0
	checar(not AgendaBigode.cenas().is_empty() and AgendaBigode.cenas("golpe").is_empty(), "continua aparecendo, sem golpe")
	checar(AgendaBigode.escolher_ponta() in ["socio_visita", "socio_placa", "coxinha"], "do jeito de sócio")
	checar(Bigode.chance() > 0.0 and Bigode.chance() < 0.2 and Bigode.escolher_plano(loja) == "aprontar", "de vez em quando ele ainda ajuda (atrapalhando)")
	var c := await freguesa(loja)
	c.paciencia = c.paciencia_max * 0.5
	var b := loja.seguranca.chamar_ponta("socio_visita")
	b._comecar()
	checar(c.paciencia > c.paciencia_max * 0.55, "e a visita dele agrada a fila")


func _prova() -> void:
	var loja := await _aberta()
	checar(RedeVaral.motivo("prova") == "soc_nao_prova", "sem filme não tem prova")
	Bigode.memoria()["prova"] = Jogo.dia
	Bigode.memoria()["boato_ate"] = Jogo.dia + 1
	checar(Bigode.mult_intervalo(loja) > 1.0, "boato no ar")
	checar(not RedeVaral.publicar("prova").is_empty() and Bigode.mult_intervalo(loja) == 1.0, "a prova no Varal acaba com o boato")
	checar(RedeVaral.motivo("prova") != "", "e só vale uma vez")


func _save() -> void:
	await _aberta()
	Jogo.dia = 14
	var m := Bigode.memoria()
	m["golpe"] = {"id": "caixas", "dia": 15, "prevenido": true}
	m["respeito"] = 5
	m["panfletos"] = 2
	m["ultima"] = 13
	var cenas := AgendaBigode.cenas().duplicate(true)
	AgendaBigode.feita(AgendaBigode.hoje()["cenas"][0])
	var d: Dictionary = JSON.parse_string(JSON.stringify(Jogo.para_dict()))
	Jogo.extras = {}
	Jogo.de_dict(d)
	var volta := AgendaBigode.cenas()
	checar(volta.size() == cenas.size() and bool(volta[0]["feito"]), "a agenda do dia volta do save, com o que já foi feito")
	checar(AgendaBigode.fase() == "rival" and int(Bigode.memoria()["panfletos"]) == 2, "a relação também")
	Jogo.dia = 15
	checar(AgendaBigode.cenas("golpe").size() == 1 and str(AgendaBigode.cenas("golpe")[0]["id"]) == "caixas", "e o golpe marcado acontece")


func _opcoes() -> void:
	await _aberta()
	Acesso.definir("confusao", 2, false)
	var n := 0
	for d in range(20, 40):
		Jogo.dia = d
		n += AgendaBigode.cenas().size()
	checar(n == 0, "confusão desligada: nem ele")
	Acesso.definir("confusao", 1, false)
	n = 0
	for d in range(40, 70):
		Jogo.dia = d
		var c := AgendaBigode.cenas()
		n += int(not c.is_empty())
		if not c.is_empty():
			AgendaBigode.veio("x")
		if not AgendaBigode.cenas("golpe").is_empty():
			Bigode.memoria()["golpe"] = {}
	Acesso.definir("confusao", 0, false)
	checar(n >= 12 and n <= 29, "pouca confusão: aparece menos (%d de 30)" % n)


## Memória de antes da agenda: tudo que falta entra sozinho.
func _save_antigo() -> void:
	await _aberta()
	Jogo.extras["bigode"] = {"planos": {"receita": {"tentou": 2.0, "deu": 1.0}}, "disfarces": {}, "copias": [], "vergonha": 0.0, "rancor": 2.0, "ultimo": 8.0, "boato_ate": 0.0}
	Seguranca.aqui()["plano"] = [{"tipo": "bigode", "quem": "receita", "hora": 0.0}]
	checar(not AgendaBigode.cenas().is_empty(), "save antigo: a agenda começa e ele aparece")
	var loja: Loja = get_children().filter(func(x): return x is Loja)[-1]
	loja.seguranca._proximo_do_plano(Seguranca.aqui())
	checar(loja.seguranca.gente.is_empty(), "a visita marcada do jeito antigo é ignorada")


## Fechar a loja com tudo dele acontecendo: ninguém fica, nada trava, e o pedido em andamento segue inteiro.
func _nao_prende() -> void:
	for ramo in ["lanchonete", "correios", "quiosque"]:
		var loja := await _aberta(ramo)
		for g: String in Bigode.cfg()["golpes"]:
			loja.seguranca.chamar_golpe(g)
		loja.seguranca.chamar_ponta("freguesia")
		loja.seguranca.chamar_bigode("aprontar")
		for e: String in Bigode.cfg()["por_ramo"][ramo] + Bigode.cfg()["gerais"]:
			EstragoBigode.por(loja, e)
		await esperar(0.5)
		var ruim := loja.seguranca.estragos.filter(func(e): return e.collision_layer & 1 != 0)
		checar(ruim.is_empty(), "%s: nada dele fecha caminho" % ramo)
		Jogo.fase = "fechando"
		await esperar(0.6)
		checar(loja.seguranca.gente.all(func(x): return is_instance_valid(x) and not x is GolpeBigode and x.estado in ["saindo", "fugindo", "de_fininho"]), "%s: fechou, ele vai embora" % ramo)
		loja.seguranca.limpar()
		await get_tree().process_frame
		await get_tree().process_frame
		checar(loja.seguranca.gente.is_empty() and get_tree().get_nodes_in_group(Golpe.LANCAVEL).filter(func(n): return n is EstragoBigode or n is AlvoBigode).is_empty()
			and Bigode.mult_intervalo(loja) == 1.0, "%s: não sobra nada" % ramo)
		loja.queue_free()
		await get_tree().process_frame


## O relógio de verdade chama as cenas: a do dia acontece sem ninguém pedir, e só uma de cada vez.
func _dia_de_verdade() -> void:
	var loja := await _aberta()
	Bigode.memoria()["hoje"] = {"dia": Jogo.dia, "cenas": [{"tipo": "ponta", "id": "", "hora": 0.1, "feito": false}, {"tipo": "trapaca", "id": "", "hora": 0.12, "feito": false}]}
	loja.jogador.global_position = loja.ponto_pedido + loja.frente_balcao * 1.0
	loja.tempo_dia = Ritmo.duracao_dia() * 0.2
	Engine.time_scale = 6.0
	checar(await ate(func(): return loja.seguranca.gente.size() == 1 and loja.seguranca.gente[0] is PontaBigode, 3.0), "na hora marcada ele aparece")
	checar(await ate(func(): return loja.seguranca.gente.any(func(g): return is_instance_valid(g) and g is Bigode), 40.0), "e a trapaça espera ele sair pra começar")
	checar(AgendaBigode.cenas().all(func(c): return c["feito"]), "a agenda do dia se cumpriu")
	Engine.time_scale = 1.0
