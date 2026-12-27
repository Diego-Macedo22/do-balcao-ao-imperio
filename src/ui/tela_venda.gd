class_name TelaVenda
extends TelaBase
## Vender o móvel que está na mão: venda rápida (metade do preço, na hora) ou negociar com um comprador
## (estilo a negociação de contrato do FIFA: ele tem um teto escondido e perde a paciência). Ver Negociacao.

var construcao: Construcao
var jogador: Jogador
var negociacao: Negociacao = null
var _rng := RandomNumberGenerator.new()
var _area: VBoxContainer
var _fala: Label
var _pedido: HSlider
var _rotulo_pedido: Label


func montar() -> void:
	_rng.randomize()
	painel.custom_minimum_size = Vector2(820, 0)
	titulo.text = Dados.t("venda_titulo", {"nome": construcao.nome_peca(construcao.id)})
	var preco := construcao.preco_compra()
	conteudo.add_child(Tema.rotulo(Dados.t("venda_pagou", {"valor": Dados.reais(preco)}), 22, Tema.fraco(0.7)))
	var rapida := Tema.botao(Dados.t("venda_rapida", {"valor": Dados.reais(Negociacao.valor_rapido(preco))}),
		_vender_rapido, Vector2(560, 64))
	rapida.name = "VendaRapida"
	conteudo.add_child(rapida)
	conteudo.add_child(HSeparator.new())
	_area = VBoxContainer.new()
	_area.add_theme_constant_override("separation", 10)
	conteudo.add_child(_area)
	_montar_negociacao()
	var baixo := linha()
	baixo.alignment = BoxContainer.ALIGNMENT_CENTER
	baixo.add_child(Tema.botao(Dados.t("venda_cancelar"), fechar, Vector2(240, 60)))
	if Casa.aceita(construcao.id):
		var pra_casa := Tema.botao(Dados.t("casa_mandar"), _mandar_pra_casa, Vector2(280, 60))
		pra_casa.name = "MandarPraCasa"
		baixo.add_child(pra_casa)


func _mandar_pra_casa() -> void:
	var motivo := Casa.mandar_da_loja(construcao, jogador)
	if motivo == "":
		fechar()
	else:
		Eventos.avisar(motivo, "ruim")


func _montar_negociacao() -> void:
	for f in _area.get_children():
		f.queue_free()
	if negociacao == null:
		var ninguem := construcao.objeto != null and int(construcao.objeto.get_meta("comprador_desistiu", -1)) == Jogo.dia
		if ninguem:
			_area.add_child(Tema.rotulo(Dados.t("venda_ninguem_hoje"), 22, Tema.fraco(0.6)))
			return
		var chamar := Tema.botao(Dados.t("venda_chamar"), _chamar_comprador, Vector2(560, 64))
		chamar.name = "ChamarComprador"
		_area.add_child(chamar)
		_area.add_child(Tema.rotulo(Dados.t("venda_dica"), 18, Tema.fraco(0.6)))
		return
	var n := negociacao
	_area.add_child(Tema.rotulo(Dados.t("venda_comprador", {"nome": n.comprador,
		"perfil": Dados.t("perfil_" + n.perfil)}), 24, Tema.DESTAQUE))
	_area.add_child(Tema.rotulo(Dados.t("venda_paciencia", {"pontos": "❤".repeat(n.paciencia) if n.paciencia > 0 else "acabou"}), 22))
	_fala = Tema.rotulo("", 22, Tema.TEXTO)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD
	_fala.custom_minimum_size = Vector2(760, 0)
	_area.add_child(_fala)
	if n.estado != "aberta":
		return
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_area.add_child(h)
	_pedido = HSlider.new()
	_pedido.min_value = n.oferta
	_pedido.max_value = maxf(n.oferta + 5.0, n.preco * 1.2)
	_pedido.step = 5.0
	_pedido.value = minf(_pedido.max_value, n.oferta + (n.preco - n.oferta) * 0.5)
	_pedido.custom_minimum_size = Vector2(420, 48)
	_pedido.value_changed.connect(func(_v): _atualizar_pedido())
	h.add_child(_pedido)
	_rotulo_pedido = Tema.rotulo("", 24)
	_rotulo_pedido.autowrap_mode = TextServer.AUTOWRAP_OFF
	_rotulo_pedido.custom_minimum_size = Vector2(280, 0)
	h.add_child(_rotulo_pedido)
	_atualizar_pedido()
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 12)
	_area.add_child(botoes)
	var propor := Tema.botao(Dados.t("venda_propor"), _propor, Vector2(260, 60))
	propor.name = "Propor"
	botoes.add_child(propor)
	var aceitar := Tema.botao(Dados.t("venda_aceitar", {"valor": Dados.reais(n.oferta)}), _aceitar, Vector2(300, 60))
	aceitar.name = "Aceitar"
	botoes.add_child(aceitar)


func _atualizar_pedido() -> void:
	_rotulo_pedido.text = Dados.t("venda_pedir", {"valor": Dados.reais(_pedido.value)})


func _chamar_comprador() -> void:
	negociacao = Negociacao.new(construcao.preco_compra(), _rng)
	_montar_negociacao()
	_falar("neg_chegou", negociacao.oferta)


## Você pede um valor (usado pelos botões e pelos testes).
func propor(valor: float) -> Dictionary:
	var r := negociacao.propor(valor)
	_resolver(r)
	return r


func _propor() -> void:
	propor(_pedido.value)


func _aceitar() -> void:
	_resolver(negociacao.aceitar_oferta())


func _resolver(r: Dictionary) -> void:
	match str(r["resultado"]):
		"aceitou":
			construcao.vender(jogador, float(r["valor"]))
			Visuais.tocar("vendeu")
			loja.fechar_tela()
			return
		"desistiu":
			if construcao.objeto != null:
				construcao.objeto.set_meta("comprador_desistiu", Jogo.dia)
	_montar_negociacao()
	_falar(str(r["fala"]), float(r["valor"]))


func _falar(chave: String, valor: float) -> void:
	if _fala != null and chave != "":
		_fala.text = "%s: \"%s\"" % [negociacao.comprador, Dados.t(chave, {"valor": Dados.reais(valor)})]


func _vender_rapido() -> void:
	construcao.vender(jogador, Negociacao.valor_rapido(construcao.preco_compra()))
	loja.fechar_tela()
