class_name AppVarejo
extends RefCounted
## O que os aplicativos das lojas de prateleira repetem: escolher qual loja da rede se está administrando (dá pra cuidar de
## todas de longe), rodar as contas como se estivesse nela e desenhar o cartão de um produto.

static var unidade := ""  # a loja que o computador está mostrando


## As lojas de prateleira da rede.
static func lojas() -> Array:
	return Imperio.unidades().keys().filter(func(id): return Imperio.negocio(id).eh_varejo())


static func escolhida() -> String:
	var l := lojas()
	if not l.has(unidade):
		unidade = Imperio.atual() if l.has(Imperio.atual()) else (str(l[0]) if not l.is_empty() else "")
	return unidade


## Roda `f` com os campos da loja escolhida no Jogo.
static func dentro(f: Callable) -> void:
	var id := escolhida()
	if id == "" or id == Imperio.atual():
		f.call()
		return
	Imperio._dentro(Imperio.estado_de(id), f)
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)


## Monta a tela do app dentro da loja escolhida, com o seletor em cima quando a rede tem mais de uma.
static func montar(pc: TelaComputador, area: VBoxContainer, aba: String, desenhar: Callable) -> void:
	var l := lojas()
	if l.is_empty():
		area.add_child(AppKit.paragrafo(Dados.t("vapp_sem_loja"), 22, Tema.fraco(0.8)))
		return
	var atual := escolhida()
	if l.size() > 1 or atual != Imperio.atual():
		var h := AppKit.escolha(area, l.slice(0, 6).map(func(id): return [id, Imperio.nome(id)]), atual, Color("#2F7FD6"), func(id):
			unidade = id
			pc._mostrar_aba(aba), 190.0)
		h.name = "Lojas"
	dentro(func():
		(Negocio.atual() as NegocioVarejo).preparar_unidade()
		desenhar.call())


## Botão que faz `f` na loja escolhida e redesenha a aba.
static func fazer(pc: TelaComputador, aba: String, f: Callable) -> Callable:
	return func():
		dentro(f)
		pc._mostrar_aba(aba)


static func icone(id: String, lado := 34.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Visuais.textura("icone", id) if Visuais.has_method("textura") else null
	if t.texture == null and ResourceLoader.exists("res://assets/ui/icones/%s.png" % id):
		t.texture = load("res://assets/ui/icones/%s.png" % id)
	t.custom_minimum_size = Vector2(lado, lado)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func escudo(id: String, lado := 34.0) -> TextureRect:
	var t := icone("", lado)
	var c := "res://assets/ui/escudos/%s.png" % id
	t.texture = load(c) if ResourceLoader.exists(c) else null
	return t


## Selo pequeno colorido.
static func selo(pai: Control, texto: String, cor: Color, tam := 14) -> void:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(9)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var claro := cor.get_luminance() < 0.45
	p.add_child(AppKit.rot(texto, tam, Color.WHITE if claro else Color("#2A2E3A")))
	pai.add_child(p)


## Situação do produto na loja: "" ou [texto, cor].
static func situacao(id: String) -> Array:
	var tem := Mercadoria.total(id)
	if Mercadoria.a_caminho(id) > 0:
		return [Dados.t("vsit_caminho", {"n": Mercadoria.a_caminho(id)}), Color("#2F7FD6")]
	if tem == 0:
		return [Dados.t("vsit_acabou"), AppKit.VERMELHO]
	if Mercadoria.encalhado(id):
		return [Dados.t("vsit_parado"), Color("#8A6D3B")]
	if tem < Mercadoria.vendas_por_dia(id) * 1.5 or (Mercadoria.tamanhos(id).size() > 1 and tem < Mercadoria.tamanhos(id).size()):
		return [Dados.t("vsit_acabando"), Color("#E0A020")]
	if Mercadoria.mais_vendidos(3).has(id):
		return [Dados.t("vsit_top"), AppKit.VERDE]
	return []


## Cartão clicável com foto, nome, preço e uma linha de baixo.
static func cartao_produto(pai: Control, id: String, embaixo: String, marcado: bool, ao_clicar: Callable, tam := Vector2(176, 186)) -> Button:
	var b := AppKit.botao(pai, "", ao_clicar, Tema.DESTAQUE if marcado else Tema.CREME, tam)
	b.name = "Produto_" + id
	b.clip_contents = true
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	var f := FotoProduto.criar(id, 0, 92)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(f)
	var n := AppKit.paragrafo(Mercadoria.nome(id), 15)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.max_lines_visible = 2
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var e := AppKit.rot(embaixo, 15, Tema.fraco(0.85))
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(e)
	var s := situacao(id)
	if not s.is_empty():
		var c := CenterContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(c)
		selo(c, s[0], s[1], 13)
	return b


## Filtro por setor (só os que a loja tem abertos) com o ícone de cada um.
static func filtro_setor(pai: Control, atual: String, ao_mudar: Callable) -> void:
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 6)
	pai.add_child(fl)
	for s: String in [""] + (Mercadoria.estado()["setores"] as Array):
		var b := AppKit.botao(fl, Dados.t("vapp_todos") if s == "" else Dados.t("setor_" + s), func(): ao_mudar.call(s),
			Color(str(Mercadoria.setor(s).get("cor", "#2F7FD6"))).lightened(0.15) if s == atual else Tema.CREME, Vector2(0, 44), 17)
		b.name = "Setor_" + s
		if s != "" and Visuais.existe("icone", "setor_" + s):
			Tema.por_icone(b, "setor_" + s, 30)
