extends "res://tests/caso.gd"
## Ofícios: a pechincha de compra, a costura, a joalheria e os encontros geek.
## godot --headless --fixed-fps 60 --path . res://tests/teste_oficios.tscn [-- _pechincha|...]


func provas() -> Array:
	return [_pechincha, _costura, _joalheria]


## Cada jeito de comprar tem um resultado: quem lê a pessoa paga menos, quem insiste no absurdo perde o negócio.
func _pechincha() -> void:
	Jogo.novo_jogo("mina", false, "roupas", {"preparo": "pronta"})
	Jogo.reputacao = 3.8
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var visto := {}
	var media := {}
	for estilo in ["atento", "atrapalhado", "seco", "pao_duro"]:
		var pagou := 0.0
		var fechou := 0
		var voltas := 0
		for k in 400:
			var n := PechinchaUsado.nova(200.0, 0.8, 2, rng, 0.9)
			if n.minimo >= n.pede:
				checar(false, "mínimo abaixo do pedido")
			var j: Dictionary = PechinchaUsado.JEITOS[n.jeito]
			if estilo == "atento":
				for a: String in j["gosta"]:
					n.argumentar(a)
			elif estilo == "atrapalhado":
				for a: String in j["detesta"]:
					n.argumentar(a)
			if estilo in ["atento", "atrapalhado"]:
				n.mostrar_defeito()
				n.mostrar_defeito()
			var v := n.pede * (0.42 if estilo == "pao_duro" else 0.78)
			for volta in 12:
				if n.acabou():
					break
				var r := n.oferecer(v)
				visto[r] = int(visto.get(r, 0)) + 1
				voltas += 1
				v = v if estilo == "pao_duro" else (n.pede if r == "ultima" else maxf(lerpf(v, n.pede, 0.4), v + 2.0))
			if n.fechou:
				fechou += 1
				pagou += v
			elif not n.foi_embora:
				checar(false, estilo + ": a conversa não acabou")
		media[estilo] = pagou / maxi(fechou, 1)
		print("    %s: fecha %d%%, paga R$ %.0f, %.1f ofertas" % [estilo, fechou / 4, media[estilo], voltas / 400.0])
		media[estilo + "_f"] = fechou / 400.0
	checar(media["atento"] < media["seco"] * 0.9, "argumento certo e defeito mostrado baixam o preço")
	checar(media["atento_f"] > media["atrapalhado_f"] - 0.01 and media["atento"] < media["atrapalhado"], "irritar sai mais caro")
	checar(media["pao_duro_f"] < 0.5 and media["seco_f"] > 0.85, "oferta absurda repetida perde o negócio")
	for r in ["aceitou", "pede_mais", "quase", "baixa", "recusou", "ofendido", "ultima", "embora"]:
		checar(int(visto.get(r, 0)) >= 10, "acontece: %s (%d)" % [r, int(visto.get(r, 0))])
	for r in ["abre", "pista", "aceitou", "pede_mais", "quase", "baixa", "recusou", "ofendido", "ultima", "embora", "tchau", "viu"]:
		var falas := {}
		for j: String in PechinchaUsado.JEITOS:
			var n := PechinchaUsado.new()
			n.jeito = j
			for k in 30:
				falas[BalcaoCompra.fala(r, n, rng)] = true
		checar(falas.size() >= 3 and not falas.keys().any(func(f): return f.begins_with("pz_")), "%s: %d falas diferentes" % [r, falas.size()])
	# peça rara: quem não sabe vende barato; contar é caro e dá fama
	var contou := 0
	for k in 200:
		var n := PechinchaUsado.nova(200.0, 1.0, 0, rng, 1.0, true)
		var antes := n.pede
		if n.sabe_raro:
			checar(not n.contar_que_e_raro(), "ele já sabia") if k < 20 else null
		elif n.contar_que_e_raro():
			contou += 1
			if n.pede <= antes or n.pede > n.vale:
				checar(false, "contar sobe o preço, mas ainda vale a pena")
	checar(contou > 80, "peça rara com dono que não sabe (%d de 200)" % contou)
	# a lábia cresce comprando e vendendo, na mesma conta
	Jogo.extra("negocio")["fechados"] = 3
	var antes := Negociacao.labia()
	var n := PechinchaUsado.nova(100.0, 1.0, 0, rng)
	n.oferecer(n.pede)
	checar(Negociacao.labia() > antes, "comprar também ensina a negociar")


## Um minijogo da bancada sozinho, sem palco: quem joga é o teste, mexendo na ponta e no botão.
func _solto(passo: String, cfg: Dictionary) -> MiniOficina:
	var m := Servicos.mini(passo)
	m.passo = "of_" + passo
	m.cfg = cfg.duplicate(true)
	var mesa := Node3D.new()
	add_child(mesa)
	m.movel = mesa
	mesa.add_child(m)
	m._rng.seed = 5
	m.ponta = m.centro()
	m.comecar()
	return m


func _segura(m: MiniOficina, sim: bool) -> void:
	if sim != m.apertado:
		m.apertado = sim
		if sim:
			m.apertar()
		else:
			m.soltar()


## Joga a máquina com um jeito de pisar. Devolve a nota.
func _pisa(caminho: String, com_calma: bool, erra_linha := false) -> String:
	var m := _solto("maquina", {"caminho": caminho, "comp": 1.1, "roupa": "calca", "cores": ["#3E5C8A", "#F2B33D"],
		"pergunta": {"id": "jeans", "ops": [["linha_grossa", "linha", "#F2B33D"], ["linha_fina", "linha_fina", "#F2B33D"]]}}) as MiniMaquina
	var nota := [""]
	m.acabou.connect(func(n): nota[0] = n)
	m.escolher(m._ordem.find(1 if erra_linha else 0))
	var atras: Array = []  # a mão de gente chega uns quadros depois do olho
	for k in 60 * 60:
		if m.terminou:
			break
		atras.append(-m._linha(m._s + 0.004))
		var alvo: float = atras[maxi(atras.size() - 14, 0)]
		m.ponta = Vector3(m._pega + alvo if m.apertado else m.centro().x, m.plano(), 0.15)
		_segura(m, not com_calma or m._curva(m._s + 0.03) < 0.3 or m._v < 0.07)
		m.andar(1.0 / 60.0)
	await ate(func(): return nota[0] != "", 3.0)
	m.queue_free()
	return nota[0]


func _costura() -> void:
	Jogo.novo_jogo("mina", false, "roupas", {"preparo": "pronta"})
	var calma := await _pisa("curva", true)
	var pressa := await _pisa("onda", false)
	var errada := await _pisa("curva", true, true)
	checar(calma == "perfeito", "pé leve na curva: " + calma)
	checar(pressa == "torto", "pedal no fundo na onda: " + pressa)
	checar(errada == "bom", "linha errada aparece na nota: " + errada)
	# a conta da folga: certo, apertado e manco
	for caso: Array in [["na medida", 0.0, 0.0, 0], ["apertado", 3.0, 3.0, 1], ["manco", 3.0, -3.0, 1]]:
		var m := _solto("ajuste", {"roupa": "vestido", "cores": ["#8E2F4A", "#F3C6E0"], "medida": 76, "folga": 2, "sobra": 10}) as MiniAjuste
		m._lados = [5.0 + caso[1], 5.0 + caso[2]]
		m.confirmar()
		checar(mini(m.erros, 1) == caso[3], "ajuste %s: %d erro(s)" % [caso[0], m.erros])
		m.queue_free()
	# a peça sai da mesa com a forma que a tesoura deu
	var c := _solto("corte", {"roupa": "camiseta", "cores": ["#4BA3A0", "#F6F1E7"]}) as MiniCorte
	var nota := [""]
	c.acabou.connect(func(n): nota[0] = n)
	for k in 60 * 40:
		if c.terminou:
			break
		var p := c._p3(c._alvo[mini(c._i + 3, c._alvo.size() - 1)]) + Vector3(0.045 * sin(k * 0.12), 0, 0.045 * cos(k * 0.09))  # mão tremida
		c.ponta = p
		_segura(c, true)
		c.andar(1.0 / 60.0)
	await ate(func(): return nota[0] != "", 3.0)
	checar(nota[0] in ["bom", "torto"], "corte tremido não é perfeito: " + nota[0])
	c.queue_free()
	# botão: desenho trocado conta erro
	var b := _solto("botao", {"desenho": "paralelo", "cores": ["#DCE9F7", "#F7F2E6"]}) as MiniBotao
	b._passo = "furos"
	b._passar(0, 2)
	checar(b.erros == 1 and b._feitos == [0, 0], "linha no desenho errado não conta")
	b._passar(0, 1)
	checar(b._feitos == [1, 0], "no desenho certo, conta")
	b.queue_free()


func _joalheria() -> void:
	Jogo.novo_jogo("mina", false, "roupas", {"preparo": "pronta"})
	# quatro exames sempre bastam pra saber o que é; e nenhum sozinho resolve tudo
	var falsas := 0
	var ambiguas := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 400:
		var j := Joias.sortear(rng, 0.5)
		falsas += int(Joias.falsa(j))
		var servem := 0
		for m: String in Joias.MATERIAIS:
			for p: String in (Joias.opcoes_pedra(j) if str(j["pedra"]) != "" else [""]):
				var o := j.duplicate()
				o["material"] = m
				o["pedra"] = p
				var iguais := Joias.exame(o, "toque") == Joias.exame(j, "toque")
				for e in ["medidor", "luz"]:
					iguais = iguais and Joias.exame(o, e) == Joias.exame(j, e)
				if j["tipo"] == "relogio":
					iguais = iguais and Joias.exame(o, "lupa", "pedra") == Joias.exame(j, "lupa", "pedra")
				servem += int(iguais)
		ambiguas += int(servem != 1)
	checar(ambiguas == 0, "os exames separam toda peça (%d ambíguas em 400)" % ambiguas)
	checar(falsas > 120 and falsas < 260, "falsas em 400: %d" % falsas)
	# a pechincha de uma falsa: quem descobre paga pouco, quem acusa errado azeda
	var f := {"tipo": "anel", "diz_material": "ouro", "diz_pedra": "diamante", "material": "banhado", "pedra": "vidro", "peso": 3.6, "risco": false, "gasto": true, "carimbo": "tremido"}
	var certo := {"joia": f, "laudo": {"material": "banhado", "pedra": "vidro", "valor": Joias.valor(f)}}
	var bobo := {"joia": f, "laudo": {"material": "ouro", "pedra": "diamante", "valor": 920.0}}
	var n := Joias.pechincha(certo, "perfeito", rng)
	n.jeito = "apegado"
	var antes := n.pede
	checar(n.disponiveis().has("falso") and not Joias.pechincha(bobo, "torto", rng).disponiveis().has("falso"), "só quem viu a falsificação pode falar dela")
	checar(n.argumentar("falso") == "cola" and n.pede < antes * 0.2, "desmascarado, pede %d em vez de %d" % [n.pede, antes])
	var v := f.duplicate()
	v.merge({"material": "ouro", "pedra": "diamante"}, true)
	var n2 := Joias.pechincha({"joia": v, "laudo": {"material": "aco", "pedra": "vidro"}}, "torto", rng)
	checar(n2.argumentar("falso") == "azeda", "acusar peça boa azeda a conversa")
	# compra, limpa e guarda com a verdade
	Joias.guardar(certo, 900.0)
	var u: Dictionary = Servicos.usados()[-1]
	checar(u["onde"] == "est_joias" and float(u["vale"]) == Joias.valor(f), "entra nos usados pelo que vale de verdade: %d" % u["vale"])
	var vale := float(u["vale"])
	Servicos.restaurar(u, "perfeito")
	checar(float(u["vale"]) > vale * 1.2, "polida vale mais: %d" % u["vale"])
	# caderno: explica duas vezes e depois só anota
	checar(Joias.aprender("x_teste") and Joias.aprender("x_teste") and not Joias.aprender("x_teste"), "a lição se aprende")
	(Joias.caderno_guardado()["licoes"] as Dictionary).erase("x_teste")
	for e: String in ["balanca_peso", "toque_ouro", "toque_prata", "toque_verde", "toque_nada", "ima_gruda", "ima_nada", "luz_branca", "luz_arcoiris", "luz_fosca", "luz_acende", "medidor_alto", "medidor_baixo", "medidor_nada",
			"lupa_bom", "lupa_tremido", "lupa_sem", "lupa_gasto", "lupa_risco", "lupa_lisa", "lupa_limpa", "lupa_bolhas", "lupa_fiapos", "lupa_desliza", "lupa_pula"]:
		if not Dados.textos.has("jo_licao_" + e) or not Dados.textos.has("jo_r_" + e):
			checar(false, "falta texto do exame " + e)
	# mais de quatro exames o dono não deixa; sem olhar nada não há laudo
	var m := _solto("avaliar", {"joia": v.duplicate()}) as MiniAvaliarJoia
	checar(not m.pode_confirmar(), "sem exame não tem laudo")
	m._usou = ["balanca", "toque", "luz", "ima"]
	checar(not m._pode("medidor") and m.pode_confirmar(), "o quinto exame é recusado")
	var nota := [""]
	m.acabou.connect(func(q): nota[0] = q)
	m.confirmar()
	m.escolher(m._ops.find("aco"))
	m.escolher(m._ops.find("diamante"))
	m.escolher(0)
	await ate(func(): return nota[0] != "", 3.0)
	checar(nota[0] == "torto", "laudo errado: " + nota[0])
	m.queue_free()
