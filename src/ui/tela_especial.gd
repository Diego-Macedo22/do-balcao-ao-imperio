class_name TelaEspecial
extends TelaBase
## Criar o especial da casa: nome, o que vai dentro (até 4, por cima do pão e da carne) e o preço.

var _nome: LineEdit
var _escolhidos: Array = []
var _botoes := {}
var _preco: Label
var _criar: Button


func montar() -> void:
	titulo.text = Dados.t("especial_titulo")
	if not EspecialDaCasa.liberado():
		conteudo.add_child(Tema.rotulo(Dados.t("especial_bloqueado", {"n": int(EspecialDaCasa.cfg().get("nivel", 3))}), 24))
		return
	conteudo.add_child(Tema.rotulo(Dados.t("especial_explica"), 20, Color(Tema.TEXTO, 0.8)))
	_nome = LineEdit.new()
	_nome.placeholder_text = Dados.t("especial_nome_padrao")
	_nome.text = str(Jogo.especial.get("nome", ""))
	_nome.max_length = int(EspecialDaCasa.cfg().get("max_nome", 24))
	_nome.custom_minimum_size = Vector2(520, 60)
	_nome.add_theme_font_size_override("font_size", 26)
	conteudo.add_child(_nome)
	if not Jogo.especial.is_empty():
		_escolhidos = (Jogo.especial["ingredientes"] as Array).filter(func(i): return not EspecialDaCasa.BASE.has(i))
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 8)
	for ing in EspecialDaCasa.opcoes():
		var b := Tema.botao(Dados.nome_ingrediente(ing), _alternar.bind(ing), Vector2(200, 56))
		b.toggle_mode = true
		b.button_pressed = _escolhidos.has(ing)
		_botoes[ing] = b
		grade.add_child(b)
	conteudo.add_child(grade)
	_preco = Tema.rotulo("", 24, Tema.TEXTO)
	conteudo.add_child(_preco)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_criar = Tema.botao(Dados.t("especial_criar"), _on_criar, Vector2(360, 68))
	h.add_child(_criar)
	_atualizar()


func _alternar(ing: String) -> void:
	if _escolhidos.has(ing):
		_escolhidos.erase(ing)
	elif _escolhidos.size() < int(EspecialDaCasa.cfg().get("max_extras", 4)):
		_escolhidos.append(ing)
	_atualizar()


func _atualizar() -> void:
	for ing in _botoes:
		var b := _botoes[ing] as Button
		b.set_pressed_no_signal(_escolhidos.has(ing))
		Tema.pintar_botao(b, Tema.SUCESSO if _escolhidos.has(ing) else Tema.CREME)
	var lista := (EspecialDaCasa.BASE + _escolhidos).map(func(i): return Dados.nome_ingrediente(i))
	_preco.text = Dados.t("especial_resumo", {"ings": ", ".join(lista), "preco": Dados.reais(EspecialDaCasa.preco(_escolhidos))})
	_criar.disabled = _escolhidos.is_empty()


func _on_criar() -> void:
	EspecialDaCasa.criar(_nome.text, _escolhidos)
	Eventos.avisar(Dados.t("especial_no_cardapio", {"nome": EspecialDaCasa.nome()}), "bom")
	fechar()
