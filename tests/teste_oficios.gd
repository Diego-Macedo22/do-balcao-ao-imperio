extends "res://tests/caso.gd"
## Ofícios: a pechincha de compra, a costura, a joalheria e os encontros geek.
## godot --headless --fixed-fps 60 --path . res://tests/teste_oficios.tscn [-- _pechincha|...]


func provas() -> Array:
	return [_pechincha]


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
