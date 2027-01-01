class_name TelaVenda
extends TelaBase
## Vender o móvel que está na mão: venda rápida (metade do preço, na hora) ou negociar com um comprador
## (estilo a negociação de contrato do FIFA: ele tem um teto escondido e perde a paciência). Ver Negociacao.

var construcao: Construcao
var jogador: Jogador
var negociacao: Negociacao = null
var _rng := RandomNumberGenerator.new()
var _area: VBoxContainer
var _mesa: PainelNegocio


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
	_mesa = PainelNegocio.criar(negociacao)
	_mesa.fechou.connect(_fechou)
	_mesa.desistiu.connect(func():
		if construcao.objeto != null:
			construcao.objeto.set_meta("comprador_desistiu", Jogo.dia))
	_area.add_child(_mesa)


func _chamar_comprador() -> void:
	negociacao = Negociacao.new(construcao.preco_compra(), _rng)
	_montar_negociacao()


## Você pede um valor (usado pelos testes).
func propor(valor: float) -> Dictionary:
	return _mesa.propor(valor)


func _aceitar() -> void:
	_mesa._resolver(negociacao.aceitar_oferta())


func _fechou(valor: float) -> void:
	construcao.vender(jogador, valor)
	loja.fechar_tela()


func _vender_rapido() -> void:
	construcao.vender(jogador, Negociacao.valor_rapido(construcao.preco_compra()))
	loja.fechar_tela()
