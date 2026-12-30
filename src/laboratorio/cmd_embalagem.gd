class_name CmdEmbalagem
extends RefCounted
## Mod Menu: o Balcão de Embalagem, fregueses pra viagem e comida pronta na mão pra embalar.


static func comandos(loja: Loja) -> Array:
	if Embalagens.estacao(loja) == null and not Dados.ramo(Jogo.ramo).has("cardapio"):  # loja sem cozinha não embala comida
		return []
	var tem_lanche: bool = Dados.ramo(Jogo.ramo).get("cardapio", {}).has("x_salada")  # o quiosque não faz pizza nem sanduíche
	return [
		{"id": "emb_balcao", "cat": "construcao", "icone": "pra_viagem", "nome": "lab_emb_balcao", "fecha": true, "acao": func(): balcao(loja), "se": Embalagens.estacao(loja) == null},
		{"id": "emb_cliente", "cat": "npcs", "icone": "pra_viagem", "nome": "lab_emb_cliente", "fecha": true, "opcoes": func():
			return loja.receitas_pra_pedir().map(func(r): return [Dados.nome_receita(r), "pra_viagem", func(): cliente(loja, r)])},
		{"id": "emb_pizza", "cat": "personagem", "icone": "tam_m", "nome": "lab_emb_pizza", "fecha": true, "se": tem_lanche, "opcoes": func():
			return Embalagens.TAMANHOS.map(func(t): return [Dados.t("emb_tam_" + str(t)), "tam_" + str(t), func(): na_mao(loja, pizza(t))])},
		{"id": "emb_lanche", "cat": "personagem", "icone": "pra_viagem", "nome": "lab_emb_lanche", "fecha": true, "se": tem_lanche, "acao": func(): na_mao(loja, sanduiche(true))},
	]


## Põe o balcão no primeiro canto livre da cozinha (ou onde couber).
static func balcao(loja: Loja) -> EstacaoEmbalagem:
	var est := Embalagens.estacao(loja)
	if est != null:
		return est
	var onde := lugar(loja)
	var e := {"id": "estacao_embalagem", "pos": [onde.x, 0.0, onde.z], "rot": 0.0}
	(loja.layout["pecas"] as Array).append(e)
	loja.colocar_peca(e)
	loja.layout_mudou()
	return Embalagens.estacao(loja)


static func lugar(loja: Loja) -> Vector3:
	var l := loja.retangulo_lote()
	var melhor := loja.jogador.global_position
	var menor := INF
	var x := l.position.x + 1.0
	while x < l.end.x - 1.0:
		var z := l.position.y + 0.6
		while z < l.end.y - 1.2:
			var r := Rect2(x - 0.85, z - 0.45, 1.7, 1.5)
			var d := Vector2(x, z).distance_to(Vector2(loja.jogador.global_position.x, loja.jogador.global_position.z))
			if d < menor and d > 1.0 and not loja.pecas.any(func(o): return is_instance_valid(o) and r.has_point(Vector2(o.global_position.x, o.global_position.z)) \
					or is_instance_valid(o) and r.intersects(Rect2(o.global_position.x - o.tamanho.x / 2.0, o.global_position.z - o.tamanho.z / 2.0, o.tamanho.x, o.tamanho.z))):
				menor = d
				melhor = Vector3(x, 0, z)
			z += 0.25
		x += 0.25
	return melhor


static func cliente(loja: Loja, receita: String) -> Cliente:
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	balcao(loja)
	loja._numero_cliente += 1
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), loja._rng, Dados.clientes, false, [receita], [], [])
	Embalagens.ajustar(loja, p, loja._rng, true)
	return loja._entrar(p, "normal", {})


static func na_mao(loja: Loja, item: Dictionary) -> void:
	loja.jogador.esvaziar_mao()
	loja.jogador.segurar(item)


static func pizza(t: String, receita := "pizza_calabresa") -> Dictionary:
	var ing: Array = Dados.ramo(Jogo.ramo)["cardapio"][receita]["ingredientes"]
	return {"tipo": "lanche", "prato": "pizza", "ingredientes": ing.duplicate(), "coberturas": ing.duplicate(), "ponto": "pronto",
		"fatiada": true, "cortes": CortePizza.iguais(8), "mira": [], "desvios": {}, "oval": [1.0, 1.0], "oregano": true, "tamanho": t,
		"seed": 7, "pontos_carne": [], "fritas": "", "bebida": "", "extra": ""}


static func sanduiche(fritas := false, receita := "x_salada") -> Dictionary:
	var ing: Array = Dados.ramo(Jogo.ramo)["cardapio"][receita]["ingredientes"]
	return {"tipo": "lanche", "ingredientes": ing.duplicate(), "pontos_carne": ["ponto"], "fritas": "ponto" if fritas else "", "bebida": "", "extra": "", "mira": []}
