class_name TelaPedidoGrande
extends TelaBase
## Quem quer levar várias caixas pede desconto: aqui se combina o preço do pedido grande antes de carregar (FreteDaCasa).

var frete: FreteDaCasa


func montar() -> void:
	painel.custom_minimum_size = Vector2(840, 0)
	titulo.text = Dados.t("lab_frete")
	var p := frete.pedido
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 18)
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	conteudo.add_child(l)
	for x: Array in p["itens"]:
		var r := Tema.rotulo("%d × %s" % [int(x[1]), Mercadoria.nome(str(x[0]))], 24)
		r.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_child(r)
	conteudo.add_child(Tema.rotulo(Dados.t("fre_avulso", {"v": Dados.reais(frete.valor_cheio())}), 22, Tema.fraco(0.7)))
	conteudo.add_child(HSeparator.new())
	if not p.has("negocio"):  # fechou a tela no meio: a conversa continua de onde estava
		p["negocio"] = Negociacao.new(frete.valor_cheio(), frete._rng, true)
	var mesa := PainelNegocio.criar(p["negocio"])
	mesa.fechou.connect(func(v: float):
		frete.combinar(v)
		loja.fechar_tela())
	mesa.desistiu.connect(func():
		frete.desistiu()
		await get_tree().create_timer(1.6).timeout
		if not _fechando:
			loja.fechar_tela())
	conteudo.add_child(mesa)
