class_name TelaComputador
extends TelaBase
## Computador da loja, em abas: estoque (caixas vão pra geladeira), móveis (chegam de caminhão) e equipe.
## Móveis é um catálogo de loja de verdade (Sims/House Flipper): filtro por grupo, cards com a foto 3D
## da peça na diagonal, nome e preço; o card escolhido aparece grande, girando, com o botão de encomendar.

const ICONES := "res://assets/ui/icones/menu/%s.svg"
const COLUNAS := 4
const TAM_FOTO := Vector2(150, 118)

var _rng := RandomNumberGenerator.new()
var _candidato: Dictionary = {}
var _linhas: Dictionary = {}
var _area_equipe: VBoxContainer
var _area: VBoxContainer
var _aba := "estoque"
var _rotulo_a_caminho: Label
var aba_inicial := "estoque"
var grupo_moveis := "tudo"
var escolhido := ""
var _botoes_aba: Dictionary = {}
var _botoes_grupo: Dictionary = {}
var _cards: Dictionary = {}  # id -> Button
var _fotografo: Vitrine
var _detalhe: Vitrine
var _det_nome: Label
var _det_info: Label
var _det_comprar: Button
var _det_caixa: Control


func montar() -> void:
	_rng.randomize()
	titulo.text = Dados.t("pc_titulo")
	painel.custom_minimum_size = Vector2(1180, 0)
	var abas := linha()
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	for aba in ["estoque", "moveis", "equipe"]:
		var b := Tema.botao(Dados.t("pc_aba_" + aba), _mostrar_aba.bind(aba), Vector2(230, 64))
		b.name = "Aba_" + aba
		_com_icone(b, aba, 40)
		abas.add_child(b)
		_botoes_aba[aba] = b
	# fotógrafo de miniaturas: fora da tela, tira uma foto por vez
	_fotografo = Vitrine.new(Vector2i(300, 236))
	_fotografo.foto_pronta.connect(_foto_pronta)
	add_child(_fotografo)
	_area = VBoxContainer.new()
	_area.add_theme_constant_override("separation", 10)
	_area.custom_minimum_size = Vector2(0, 520)
	conteudo.add_child(_area)
	# fechar fica na linha das abas, na ponta (sobra altura pra vitrine)
	var fechar_b := Tema.botao("✕", fechar, Vector2(64, 64))
	fechar_b.name = "Fechar"
	fechar_b.tooltip_text = Dados.t("pc_fechar")
	Tema.pintar_botao(fechar_b, Tema.ALERTA.darkened(0.2))
	abas.add_child(fechar_b)
	_mostrar_aba(aba_inicial)


func _com_icone(b: Button, nome: String, largura: int) -> void:
	var c := ICONES % nome
	if ResourceLoader.exists(c):
		b.icon = load(c)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", largura)
		b.add_theme_constant_override("h_separation", 10)


func _mostrar_aba(aba: String) -> void:
	_aba = aba
	_linhas.clear()
	_cards.clear()
	_detalhe = null
	_rotulo_a_caminho = null
	for a in _botoes_aba:
		Tema.pintar_botao(_botoes_aba[a], Tema.DESTAQUE.darkened(0.1) if a == aba else Tema.SUPERFICIE.lightened(0.12))
	for filho in _area.get_children():
		filho.queue_free()
	match aba:
		"estoque": _montar_estoque()
		"moveis": _montar_moveis()
		"equipe":
			_area_equipe = VBoxContainer.new()
			_area_equipe.add_theme_constant_override("separation", 10)
			_area.add_child(_area_equipe)
			_montar_equipe()


func _montar_estoque() -> void:
	var grade := _grade()
	for ing in Dados.ramo(Jogo.ramo).get("ingredientes", []):
		var l := Tema.rotulo("", 22)
		l.custom_minimum_size = Vector2(520, 0)
		grade.add_child(l)
		var custo := float(Dados.produtos[ing].get("custo_caixa", 0))
		grade.add_child(Tema.botao(Dados.t("pc_comprar", {"custo": "%.0f" % custo}),
			func(): Jogo.comprar_caixa(ing), Vector2(200, 56)))
		_linhas[ing] = l


const GRUPOS_MOVEIS := ["cozinha", "salao", "decoracao"]


func _montar_moveis() -> void:
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 16)
	_area.add_child(corpo)
	# esquerda: filtros + vitrine de cards
	var esquerda := VBoxContainer.new()
	esquerda.add_theme_constant_override("separation", 10)
	esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(esquerda)
	var filtros := HBoxContainer.new()
	filtros.add_theme_constant_override("separation", 8)
	esquerda.add_child(filtros)
	_botoes_grupo.clear()
	for g in ["tudo"] + GRUPOS_MOVEIS:
		var b := Tema.botao(Dados.t("pc_grupo_" + g), _filtrar.bind(g), Vector2(0, 54))
		b.name = "Grupo_" + g
		b.add_theme_font_size_override("font_size", 20)
		_com_icone(b, g, 30)
		filtros.add_child(b)
		_botoes_grupo[g] = b
	var rolagem := ScrollContainer.new()
	rolagem.name = "Rolagem"
	rolagem.custom_minimum_size = Vector2(COLUNAS * (TAM_FOTO.x + 30) + 20, 450)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esquerda.add_child(rolagem)
	var grade := GridContainer.new()
	grade.name = "Cards"
	grade.columns = COLUNAS
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	rolagem.add_child(grade)
	# direita: a peça escolhida, grande e girando
	var direita := PanelContainer.new()
	direita.custom_minimum_size = Vector2(330, 0)
	var fundo := Tema.botao_caixa(Tema.SUPERFICIE, 18, false)
	fundo.bg_color = Color(Tema.SUPERFICIE, 0.9)
	direita.add_theme_stylebox_override("panel", fundo)
	corpo.add_child(direita)
	var det := VBoxContainer.new()
	det.add_theme_constant_override("separation", 8)
	direita.add_child(det)
	var moldura := SubViewportContainer.new()
	moldura.custom_minimum_size = Vector2(300, 250)
	moldura.stretch = true
	moldura.mouse_filter = Control.MOUSE_FILTER_STOP
	det.add_child(moldura)
	_detalhe = Vitrine.new(Vector2i(300, 250))
	_detalhe.girando = true
	moldura.add_child(_detalhe)
	moldura.gui_input.connect(func(e): _detalhe.arrastar(e))
	_det_caixa = moldura
	_det_nome = Tema.titulo("", 26, Tema.TEXTO)
	_det_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(_det_nome)
	_det_info = Tema.rotulo("", 18, Color(Tema.TEXTO, 0.75))
	_det_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(_det_info)
	_det_comprar = Tema.botao("", func(): _encomendar(escolhido), Vector2(0, 64))
	_det_comprar.name = "Encomendar"
	Tema.pintar_botao(_det_comprar, Tema.SUCESSO.darkened(0.15))
	det.add_child(_det_comprar)
	_rotulo_a_caminho = Tema.rotulo("", 18, Tema.DESTAQUE)
	_rotulo_a_caminho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(_rotulo_a_caminho)
	var dica := Tema.rotulo(Dados.t("pc_moveis_dica"), 16, Color(Tema.TEXTO, 0.55))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(dica)
	_filtrar(grupo_moveis)


## Ids à venda do grupo ("tudo" = todos), do mais barato ao mais caro.
static func pecas_do_grupo(grupo: String) -> Array:
	var pecas: Dictionary = Dados.construcao.get("pecas", {})
	var ids: Array = pecas.keys().filter(func(i): return pecas[i].has("preco") \
		and (grupo == "tudo" or str(pecas[i].get("grupo", "salao")) == grupo))
	ids.sort_custom(func(a, b):
		var pa := float(pecas[a]["preco"])
		var pb := float(pecas[b]["preco"])
		return pa < pb if pa != pb else str(a) < str(b))
	return ids


func _filtrar(grupo: String) -> void:
	grupo_moveis = grupo
	for g in _botoes_grupo:
		Tema.pintar_botao(_botoes_grupo[g], Tema.DESTAQUE.darkened(0.1) if g == grupo else Tema.SUPERFICIE.lightened(0.12))
	var grade := _area.find_child("Cards", true, false) as GridContainer
	for filho in grade.get_children():
		grade.remove_child(filho)  # sai já: os cards novos têm os mesmos nomes
		filho.queue_free()
	_cards.clear()
	var ids := pecas_do_grupo(grupo)
	for id in ids:
		var card := _card(id)
		grade.add_child(card)
		_cards[id] = card
	_fotografo.fotografar(ids)
	_escolher(escolhido if ids.has(escolhido) else (ids[0] if not ids.is_empty() else ""))


func _card(id: String) -> Button:
	var b := Button.new()
	b.name = "Card_" + id
	b.custom_minimum_size = Vector2(TAM_FOTO.x + 24, TAM_FOTO.y + 86)
	b.toggle_mode = true
	b.pressed.connect(_escolher.bind(id))
	Tema.pintar_botao(b, Tema.LANCHONETE_CREME)
	# escolhido: afundado e com contorno laranja
	for estado in ["pressed", "hover_pressed"]:
		var sb := (b.get_theme_stylebox(estado) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.border_color = Tema.DESTAQUE
		sb.set_border_width_all(4)
		b.add_theme_stylebox_override(estado, sb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var foto := TextureRect.new()
	foto.name = "Foto"
	foto.custom_minimum_size = TAM_FOTO
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grupo := str(Dados.peca(id).get("grupo", "salao"))
	foto.texture = Vitrine.fotos.get(id, load(ICONES % grupo) if ResourceLoader.exists(ICONES % grupo) else null)
	v.add_child(foto)
	var nome := Tema.rotulo(loja.construcao.nome_peca(id), 16, Tema.FUNDO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var preco := Tema.rotulo("R$ %.0f" % float(Dados.peca(id)["preco"]), 20, Tema.SUCESSO.darkened(0.35))
	preco.add_theme_font_override("font", Tema.fonte(true))
	preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(preco)
	return b


func _foto_pronta(id: String, textura: Texture2D) -> void:
	if _cards.has(id) and is_instance_valid(_cards[id]):
		(_cards[id].find_child("Foto", true, false) as TextureRect).texture = textura


func _escolher(id: String) -> void:
	escolhido = id
	for i in _cards:
		(_cards[i] as Button).set_pressed_no_signal(i == id)
	if _detalhe == null:
		return
	_detalhe.mostrar(id)
	_det_caixa.visible = id != ""
	if id == "":
		_det_nome.text = ""
		_det_info.text = ""
		_det_comprar.visible = false
		return
	var cat := Dados.peca(id)
	var t: Array = cat.get("tamanho", [1, 1, 1])
	_det_nome.text = loja.construcao.nome_peca(id)
	var tipo := Dados.t("pc_funciona") if cat.has("script") else Dados.t("pc_enfeite")
	_det_info.text = "%s\n%s" % [Dados.t("pc_grupo_" + str(cat.get("grupo", "salao"))) + " · " + tipo,
		Dados.t("pc_medidas", {"x": "%.1f" % float(t[0]), "z": "%.1f" % float(t[2]), "y": "%.1f" % float(t[1])})]
	_det_comprar.visible = true
	_det_comprar.text = Dados.t("pc_encomendar_botao", {"preco": "%.0f" % float(cat["preco"])})


func _encomendar(id: String) -> void:
	if id == "":
		return
	if not loja.entregas.encomendar(id):
		Eventos.avisar(Dados.t("pc_sem_dinheiro"), "ruim")


func _grade() -> GridContainer:
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 20)
	grade.add_theme_constant_override("v_separation", 8)
	_area.add_child(grade)
	return grade


func _montar_equipe() -> void:
	for filho in _area_equipe.get_children():
		filho.queue_free()
	if not Jogo.funcionarios.is_empty():
		for f in Jogo.funcionarios:
			_area_equipe.add_child(Tema.rotulo(Dados.t("pc_ja_tem_funcionario",
				{"nome": f["nome"], "trait": Dados.t("trait_" + str(f["trait"]))}), 22))
		return
	var dia_libera := int(Dados.cfg("dia_libera_contratacao", 2))
	if Jogo.dia < dia_libera:
		_area_equipe.add_child(Tema.rotulo(Dados.t("pc_contratacao_bloqueada", {"dia": dia_libera}), 22, Color(Tema.TEXTO, 0.6)))
		return
	if _candidato.is_empty():
		_area_equipe.add_child(Tema.botao(Dados.t("pc_contratar"), _novo_candidato, Vector2(360, 64)))
		return
	_area_equipe.add_child(Tema.rotulo(Dados.t("pc_candidato", {
		"nome": _candidato["nome"], "trait": Dados.t("trait_" + str(_candidato["trait"])),
		"salario": "%.0f" % float(_candidato["salario"])}), 24, Tema.LANCHONETE_CREME))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Tema.botao(Dados.t("pc_contratar_botao"), _contratar, Vector2(240, 64)))
	h.add_child(Tema.botao(Dados.t("pc_outro_candidato"), _novo_candidato, Vector2(280, 64)))
	_area_equipe.add_child(h)


func _novo_candidato() -> void:
	_candidato = Jogo.gerar_candidato(_rng)
	_montar_equipe()


func _contratar() -> void:
	var c := _candidato
	Jogo.contratar(c)
	_candidato = {}
	var popup := TelaEvento.new()
	popup.loja = loja
	popup.texto_titulo = Dados.t("evento_contratou_titulo")
	popup.texto = Dados.t("evento_contratou", {"nome": c["nome"]})
	loja.abrir_tela(popup)
	Visuais.tocar("contratou")


func _process(_delta: float) -> void:
	if _det_comprar != null and is_instance_valid(_det_comprar) and escolhido != "":
		var p := float(Dados.peca(escolhido).get("preco", 0))
		_det_comprar.disabled = Jogo.dinheiro < p
		_det_comprar.text = Dados.t("pc_faltam", {"valor": "%.0f" % (p - Jogo.dinheiro)}) if _det_comprar.disabled \
			else Dados.t("pc_encomendar_botao", {"preco": "%.0f" % p})
	if _rotulo_a_caminho != null:
		var n := Jogo.encomendas.size()
		_rotulo_a_caminho.text = Dados.t("pc_a_caminho", {"n": n}) if n > 0 else ""
	for ing in _linhas:
		(_linhas[ing] as Label).text = Dados.t("pc_linha_estoque", {"ing": Dados.nome_ingrediente(ing),
			"est": int(Jogo.estoque_estacao.get(ing, 0)), "res": int(Jogo.estoque_reserva.get(ing, 0))})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
