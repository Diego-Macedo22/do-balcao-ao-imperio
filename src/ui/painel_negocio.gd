class_name PainelNegocio
extends VBoxContainer
## A mesa da negociação (Negociacao) dentro de qualquer tela: quem é o comprador, a paciência, o que ele disse, o quanto pedir e os
## argumentos. Quem usa ouve `fechou` e `desistiu`.

signal fechou(valor: float)
signal desistiu

var negociacao: Negociacao
var _fala: Label
var _pedido: HSlider
var _rotulo_pedido: Label


static func criar(n: Negociacao) -> PainelNegocio:
	var p := PainelNegocio.new()
	p.name = "Negocio"
	p.negociacao = n
	p.add_theme_constant_override("separation", 10)
	p.montar()
	p.falar("neg_chegou", n.oferta)
	return p


func montar() -> void:
	for f in get_children():
		remove_child(f)
		f.queue_free()
	var n := negociacao
	var quem := Dados.t("venda_comprador", {"nome": n.comprador, "perfil": Dados.t("perfil_" + n.perfil)})
	add_child(Tema.rotulo(quem + (" · " + Dados.t("neg_amigo") if n.amigo else ""), 24, Tema.DESTAQUE))
	add_child(Tema.rotulo(Dados.t("venda_paciencia", {"pontos": "❤".repeat(n.paciencia) if n.paciencia > 0 else Dados.t("neg_acabou")})
		+ "   ·   " + Dados.t("neg_labia", {"n": 1 + int(Negociacao.labia() * 4.0)}), 22))
	_fala = Tema.rotulo("", 22, Tema.TEXTO)
	_fala.name = "Fala"
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD
	_fala.custom_minimum_size = Vector2(760, 62)
	add_child(_fala)
	if n.estado != "aberta":
		return
	var h := _linha()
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
	var a := _linha()
	for id: String in Negociacao.ARGUMENTOS:  # cada um vale uma vez
		var b := Tema.botao(Dados.t("neg_usar_" + id), func(): argumentar(id), Vector2(246, 56))
		b.name = "Argumento_" + id
		b.disabled = n.usados.has(id)
		a.add_child(b)
	var botoes := _linha()
	var bt := Tema.botao(Dados.t("venda_propor"), func(): propor(_pedido.value), Vector2(260, 60))
	bt.name = "Propor"
	botoes.add_child(bt)
	bt = Tema.botao(Dados.t("venda_aceitar", {"valor": Dados.reais(n.oferta)}), func(): _resolver(n.aceitar_oferta()), Vector2(300, 60))
	bt.name = "Aceitar"
	botoes.add_child(bt)


func _linha() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	add_child(h)
	return h


func _atualizar_pedido() -> void:
	_rotulo_pedido.text = Dados.t("venda_pedir", {"valor": Dados.reais(_pedido.value)})


func propor(valor: float) -> Dictionary:
	var r := negociacao.propor(valor)
	_resolver(r)
	return r


func argumentar(id: String) -> Dictionary:
	var r := negociacao.argumentar(id)
	Visuais.tocar({"convenceu": "encaixe_bom", "nem_ligou": "pop_ui"}.get(str(r["resultado"]), "erro"), -6.0)
	_resolver(r)
	return r


func _resolver(r: Dictionary) -> void:
	if str(r["resultado"]) == "aceitou":
		Visuais.tocar("vendeu")
		fechou.emit(float(r["valor"]))
		return
	montar()
	falar(str(r["fala"]), float(r["valor"]))
	if str(r["resultado"]) == "desistiu":
		desistiu.emit()


func falar(chave: String, valor: float) -> void:
	if chave != "":
		_fala.text = "%s: \"%s\"" % [negociacao.comprador, Dados.t(chave, {"valor": Dados.reais(valor)})]
