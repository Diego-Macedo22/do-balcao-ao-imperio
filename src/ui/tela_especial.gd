class_name TelaEspecial
extends TelaBase
## Especial do Dia: escolhe a base, empilha os ingredientes (o prato vai crescendo em 3D do lado), dá o nome e o preço
## e publica pra hoje. Os que você já criou ficam no livro, a um toque de voltar pro quadro.

const LARGURA_FOTO := 300.0

var _nome: LineEdit
var _base := "carne"
var _escolhidos: Array = []  # na ordem em que foram postos
var _botoes := {}
var _preco: Label
var _criar: Button
var _valor := -1.0  # -1 = o preço justo
var _slider: HSlider
var _resumo: Label
var _vitrine: Vitrine
var _grade: GridContainer
var _bases: HBoxContainer
var _livro: HBoxContainer


func montar() -> void:
	titulo.text = Dados.t("especial_do_dia")
	if not EspecialDaCasa.liberado():
		conteudo.add_child(Tema.rotulo(Dados.t("especial_bloqueado", {"n": int(EspecialDaCasa.cfg().get("nivel", 3))}), 24))
		return
	conteudo.add_theme_constant_override("separation", 8)
	conteudo.add_child(Tema.rotulo(_situacao(), 19, Tema.fraco(0.85)))
	_livro = linha()
	var h := linha()
	h.add_theme_constant_override("separation", 18)
	# à esquerda, o prato de verdade; à direita, a receita
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 6)
	h.add_child(esq)
	var palco := SubViewportContainer.new()
	palco.custom_minimum_size = Vector2(LARGURA_FOTO, 250)
	palco.stretch = true
	_vitrine = Vitrine.new(Vector2i(int(LARGURA_FOTO), 250))
	_vitrine.girando = not Acesso.calma
	palco.add_child(_vitrine)
	palco.gui_input.connect(_vitrine.arrastar)
	esq.add_child(palco)
	_resumo = Tema.rotulo("", 17, Tema.fraco(0.85))
	_resumo.custom_minimum_size = Vector2(LARGURA_FOTO, 70)
	_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	esq.add_child(_resumo)
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 8)
	h.add_child(dir)
	_nome = LineEdit.new()
	_nome.placeholder_text = Dados.t("especial_nome_padrao")
	_nome.max_length = int(EspecialDaCasa.cfg().get("max_nome", 24))
	_nome.custom_minimum_size = Vector2(754, 54)
	Tema.letra(_nome, 24)
	dir.add_child(_nome)
	_bases = HBoxContainer.new()
	_bases.add_theme_constant_override("separation", 8)
	dir.add_child(_bases)
	_grade = GridContainer.new()
	_grade.columns = 5
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	dir.add_child(_grade)
	var p := HBoxContainer.new()
	p.add_theme_constant_override("separation", 12)
	dir.add_child(p)
	_preco = Tema.rotulo("", 24, Tema.TEXTO)
	_preco.custom_minimum_size.x = 270
	p.add_child(_preco)
	_slider = HSlider.new()
	_slider.step = 0.5
	_slider.custom_minimum_size = Vector2(370, 44)
	_slider.value_changed.connect(func(v: float):
		_valor = v
		_escrever_preco())
	p.add_child(_slider)
	var b := linha()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	var limpar := Tema.botao(Dados.t("especial_limpar"), func():
		_escolhidos.clear()
		_valor = -1.0
		_atualizar(), Vector2(200, 62))
	b.add_child(limpar)
	_criar = Tema.botao(Dados.t("especial_criar"), _on_criar, Vector2(360, 62))
	Tema.pintar_botao(_criar, Tema.SUCESSO)
	b.add_child(_criar)
	if EspecialDaCasa.vale_hoje():
		b.add_child(Tema.botao(Dados.t("especial_tirar"), func():
			EspecialDaCasa.tirar()
			Eventos.avisar(Dados.t("especial_saiu"), "info")
			fechar(), Vector2(220, 62)))
	_montar_livro()
	var atual: Dictionary = Jogo.especial if not Jogo.especial.is_empty() else (EspecialDaCasa.livro()[0] if not EspecialDaCasa.livro().is_empty() else {})
	if atual.is_empty():
		_montar_base()
	else:
		_abrir_receita(atual)


## Como está hoje: sem especial, vendendo (quantos já saíram) ou esgotado (o que faltou).
func _situacao() -> String:
	if not EspecialDaCasa.vale_hoje():
		return Dados.t("especial_explica")
	var falta := EspecialDaCasa.falta()
	if falta != "":
		return Dados.t("especial_faltou", {"nome": EspecialDaCasa.nome(), "ing": Dados.nome_ingrediente(falta).to_lower()})
	return Dados.t("especial_valendo", {"nome": EspecialDaCasa.nome(), "n": EspecialDaCasa.vendidos()})


func _montar_livro() -> void:
	var l := EspecialDaCasa.livro()
	_livro.visible = not l.is_empty()
	if l.is_empty():
		return
	var rot := Tema.rotulo(Dados.t("especial_livro"), 18, Tema.fraco(0.8))
	rot.autowrap_mode = TextServer.AUTOWRAP_OFF
	_livro.add_child(rot)
	for r in l:
		var b := Tema.botao(str(r["nome"]), _abrir_receita.bind(r), Vector2(138, 46))
		Tema.letra(b, 16)
		b.clip_text = true
		_livro.add_child(b)


func _abrir_receita(r: Dictionary) -> void:
	_base = str(r.get("base", "carne"))
	if not EspecialDaCasa.bases(loja).has(_base):
		_base = "carne"
	_nome.text = str(r.get("nome", ""))
	_escolhidos.clear()
	for ing in (r["ingredientes"] as Array).slice((EspecialDaCasa.BASES[_base] as Array).size()):
		if EspecialDaCasa.pode_por(ing, _base, _escolhidos):
			_escolhidos.append(ing)
	_valor = float(r.get("preco", -1.0))
	_montar_base()


func _montar_base() -> void:
	for f in _bases.get_children() + _grade.get_children():
		f.queue_free()
	_botoes.clear()
	for id in EspecialDaCasa.bases(loja):
		var b := Tema.botao(Dados.t("especial_base_" + id), func():
			if _base != id:
				_base = id
				_escolhidos.clear()
				_valor = -1.0
				_montar_base(), Vector2(124, 50))
		Tema.letra(b, 17)
		Tema.pintar_botao(b, Tema.DESTAQUE if id == _base else Tema.CREME)
		_bases.add_child(b)
	for ing in EspecialDaCasa.opcoes_com_base(_base):
		var b := Tema.botao("", _alternar.bind(ing), Vector2(146, 54))
		Tema.letra(b, 15)
		b.clip_text = true
		Tema.por_icone(b, ing, 32)
		_botoes[ing] = b
		_grade.add_child(b)
	_atualizar()


## Toque põe mais um; no limite, o toque tira todos daquele.
func _alternar(ing: String) -> void:
	if EspecialDaCasa.pode_por(ing, _base, _escolhidos):
		_escolhidos.append(ing)
	else:
		while _escolhidos.has(ing):
			_escolhidos.erase(ing)
	_atualizar()


func _atualizar() -> void:
	for ing in _botoes:
		var b := _botoes[ing] as Button
		var n := _escolhidos.count(ing)
		b.text = Dados.nome_ingrediente(ing) + (" ×%d" % n if n > 1 else "")
		Tema.pintar_botao(b, Tema.SUCESSO if n > 0 else Tema.CREME)
		b.modulate.a = 1.0 if n > 0 or EspecialDaCasa.pode_por(ing, _base, _escolhidos) else 0.45
	var f := EspecialDaCasa.faixa(_escolhidos, _base)
	var justo := EspecialDaCasa.preco(_escolhidos, _base)
	_slider.set_block_signals(true)
	_slider.min_value = f.x
	_slider.max_value = f.y
	if _valor >= 0.0:
		_valor = clampf(_valor, f.x, f.y)
	_slider.value = justo if _valor < 0.0 else _valor
	_slider.set_block_signals(false)
	_escrever_preco()
	_criar.disabled = _escolhidos.is_empty()
	var ings: Array = (EspecialDaCasa.BASES[_base] as Array) + _escolhidos
	var c := Pedido.contar(ings)
	_resumo.text = ", ".join(c.keys().map(func(i): return Dados.nome_ingrediente(i) + (" ×%d" % c[i] if c[i] > 1 else "")))
	var lanche := {"tipo": "lanche", "ingredientes": ings, "prato": "pizza" if _base == "pizza" else "", "coberturas": ings,
		"ponto": "pronto", "fatiada": true, "oregano": true, "seed": 7}
	_vitrine.mostrar_no(LancheVisual.criar_do(lanche))


func _escrever_preco() -> void:
	var justo := EspecialDaCasa.preco(_escolhidos, _base)
	var v := justo if _valor < 0.0 else _valor
	var p := EspecialDaCasa.peso(v, justo) / float(EspecialDaCasa.cfg().get("peso", 3))
	_preco.text = "R$ %s · %s" % [Dados.reais(v), Dados.t("especial_sai_muito" if p > 1.15 else ("especial_sai_pouco" if p < 0.8 else "especial_sai_bem"))]


func _on_criar() -> void:
	EspecialDaCasa.criar(_nome.text, _escolhidos, _base, _valor)
	Eventos.avisar(Dados.t("especial_no_cardapio", {"nome": EspecialDaCasa.nome()}), "bom")
	fechar()
