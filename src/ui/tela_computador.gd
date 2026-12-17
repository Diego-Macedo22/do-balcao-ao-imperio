class_name TelaComputador
extends TelaBase
## Computador da loja, em abas: estoque (caixas vão pra geladeira), móveis (chegam de caminhão) e equipe.
## Móveis é um catálogo de loja de verdade (Sims/House Flipper): filtro por grupo, cards com a foto 3D
## da peça na diagonal, nome e preço; o card escolhido aparece grande, girando, com o botão de encomendar.
## Reforma troca a pintura das paredes e o piso da loja inteira, na hora, e mostra o charme da loja.

const ICONES := "res://assets/ui/icones/menu/%s.svg"
const ICONE_ABA := {"melhorias": "estrela_xp"}  # sem ícone no menu: usa um da interface
const ICONE_EQUIP := {"jarrinha_gorjeta": "dinheiro", "faca_aco": "cozinha", "chapa_grande": "cozinha",
	"fritadeira_dupla": "cozinha", "cubas_p": "estoque", "cubas_m": "estoque", "cubas_refrigerada": "estoque"}
const ICONE_MENU := {"reforma": "decoracao"}  # aba sem ícone próprio no menu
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
var _cards_ferramenta := {}  # id → TextureRect esperando a foto
var _detalhe: Vitrine
var _det_nome: Label
var _det_info: Label
var _det_comprar: Button
var _det_caixa: Control


func montar() -> void:
	fechavel = false  # o ✕ fica na linha das abas
	_rng.randomize()
	titulo.text = Dados.t("pc_titulo")
	painel.custom_minimum_size = Vector2(1180, 0)
	var abas := linha()
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	for aba in ["estoque", "melhorias", "moveis", "reforma", "equipe"]:
		var b := Tema.botao(Dados.t("pc_aba_" + aba), _mostrar_aba.bind(aba), Vector2(196, 64))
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
	var c := ICONES % ICONE_MENU.get(nome, nome)
	if ICONE_ABA.has(nome):
		c = "res://assets/ui/icones/interface/%s.svg" % ICONE_ABA[nome]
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
		Tema.pintar_botao(_botoes_aba[a], Tema.DESTAQUE.darkened(0.1) if a == aba else Tema.CREME)
	for filho in _area.get_children():
		filho.queue_free()
	match aba:
		"estoque": _montar_estoque()
		"moveis": _montar_moveis()
		"melhorias": _montar_melhorias()
		"reforma": _montar_reforma()
		"equipe":
			_area_equipe = VBoxContainer.new()
			_area_equipe.add_theme_constant_override("separation", 10)
			_area.add_child(_area_equipe)
			_montar_equipe()


func _montar_estoque() -> void:
	var grade := _grade()
	for ing in Dados.ramo(Jogo.ramo).get("ingredientes", []).filter(func(i): return Jogo.liberados.has(i)):
		var l := Tema.rotulo("", 22)
		l.custom_minimum_size = Vector2(520, 0)
		grade.add_child(l)
		var custo := float(Dados.produtos[ing].get("custo_caixa", 0))
		grade.add_child(Tema.botao(Dados.t("pc_comprar", {"custo": "%.0f" % custo}),
			func(): Jogo.comprar_caixa(ing), Vector2(200, 56)))
		_linhas[ing] = l


const GRUPOS_MOVEIS := ["cozinha", "salao", "decoracao"]
const CARD_MELHORIA := Vector2(196, 228)


# --- Melhorias: ingredientes e equipamentos que o nível libera (data/progressao.json) ------------

var grupo_melhorias := "ingredientes"


func _montar_melhorias() -> void:
	var filtros := HBoxContainer.new()
	filtros.add_theme_constant_override("separation", 8)
	_area.add_child(filtros)
	_botoes_grupo.clear()
	for g in ["ingredientes", "equipamentos"]:
		var b := Tema.botao(Dados.t("pc_grupo_" + g), _grupo_melhorias.bind(g), Vector2(220, 54))
		b.name = "Grupo_" + g
		b.add_theme_font_size_override("font_size", 20)
		Tema.pintar_botao(b, Tema.DESTAQUE.darkened(0.1) if g == grupo_melhorias else Tema.CREME)
		filtros.add_child(b)
	var nivel := Tema.rotulo(Dados.t("balanco_nivel", {"n": Jogo.nivel, "xp": Jogo.xp,
		"prox": maxi(Jogo.xp_do_nivel(Jogo.nivel + 1), Jogo.xp)}), 20, Tema.DESTAQUE)
	nivel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	filtros.add_child(nivel)
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(0, 450)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_area.add_child(rolagem)
	var grade := GridContainer.new()
	grade.name = "Melhorias"
	grade.columns = 5
	grade.add_theme_constant_override("h_separation", 14)
	grade.add_theme_constant_override("v_separation", 14)
	rolagem.add_child(grade)
	var tipo := "ingrediente" if grupo_melhorias == "ingredientes" else "equipamento"
	for id in TelaComputador.itens_melhoria(tipo):
		grade.add_child(_card_melhoria(tipo, id))


func _grupo_melhorias(g: String) -> void:
	grupo_melhorias = g
	_mostrar_aba("melhorias")


## Ids da progressão por nível (e preço), do mais cedo ao mais tarde.
static func itens_melhoria(tipo: String) -> Array:
	var tabela: Dictionary = Dados.progressao.get("ingredientes" if tipo == "ingrediente" else "equipamentos", {})
	var ids: Array = tabela.keys().filter(func(i): return not tabela[i].get("com_bancada_pizza", false))  # vêm com a bancada
	ids.sort_custom(func(a, b):
		var na := int(tabela[a].get("nivel", 1))
		var nb := int(tabela[b].get("nivel", 1))
		return na < nb if na != nb else Jogo.preco_progressao(tipo, a) < Jogo.preco_progressao(tipo, b))
	return ids


func _card_melhoria(tipo: String, id: String) -> Control:
	var situacao := Jogo.situacao(tipo, id)
	var item := Jogo.item_progressao(tipo, id)
	var card := PanelContainer.new()
	card.name = "Melhoria_" + id
	card.custom_minimum_size = CARD_MELHORIA
	var fundo := Tema.botao_caixa(Tema.LANCHONETE_CREME, 18, false)
	card.add_theme_stylebox_override("panel", fundo)
	if situacao == "bloqueado" or situacao == "em_breve":
		card.modulate = Color(1, 1, 1, 0.55)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)
	# ícone grande (com cadeado por cima quando ainda não dá)
	var topo := Control.new()
	topo.custom_minimum_size = Vector2(0, 84)
	v.add_child(topo)
	var icone := TextureRect.new()
	icone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if tipo == "ingrediente":
		icone.texture = Visuais.icone(id)
	elif Ferramentas.MEDIDA.has(id):
		# ferramenta: foto 3D do modelo da Marin (a primeira vez, tirada em segundo plano)
		icone.name = "FotoFerramenta"
		icone.texture = Vitrine.fotos.get(id, Visuais.icone("vassoura"))
		if not Vitrine.fotos.has(id):
			_fotografo.fotografar([id])
			_cards_ferramenta[id] = icone
	else:
		icone.texture = Visuais.icone(id)  # ícones de equipamento da Marin
		if icone.texture == null:
			var nome_icone: String = ICONE_EQUIP.get(id, "cozinha")
			var c := "res://assets/ui/icones/interface/%s.svg" % nome_icone
			icone.texture = load(c) if ResourceLoader.exists(c) else load(ICONES % nome_icone)
	topo.add_child(icone)
	if situacao == "bloqueado" or situacao == "em_breve":
		var cadeado := TextureRect.new()
		cadeado.texture = Visuais.icone("cadeado")
		cadeado.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cadeado.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cadeado.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		cadeado.offset_left = -44
		cadeado.offset_top = -44
		topo.add_child(cadeado)
	if situacao == "comprado" and int(Jogo.novidades.get(id, -1)) == Jogo.dia:
		var selo := TextureRect.new()
		selo.name = "Novo"
		selo.texture = Visuais.icone("novo")
		selo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		selo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		selo.size = Vector2(58, 58)
		selo.position = Vector2(-6, -8)
		selo.rotation = -0.2
		topo.add_child(selo)
	var nome_txt := Dados.nome_ingrediente(id) if tipo == "ingrediente" else Dados.t("eq_" + id)
	var nome := Tema.rotulo(nome_txt, 20, Tema.TEXTO)
	nome.add_theme_font_override("font", Tema.fonte(true))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	var desc := ""
	if tipo == "ingrediente":
		desc = Dados.t("pc_no_lanche", {"preco": Dados.reais(float(item.get("preco_no_lanche", 0)))})
	else:
		desc = Dados.t("eqd_" + id)
	var l_desc := Tema.rotulo(desc, 15, Color(Tema.TEXTO, 0.7))
	l_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_desc.custom_minimum_size = Vector2(CARD_MELHORIA.x - 24, 0)
	v.add_child(l_desc)
	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(espaco)
	match situacao:
		"comprado":
			var aviso := Dados.t("pc_sem_cuba") if Jogo.sem_cuba().has(id) else Dados.t("pc_comprado")
			var l := Tema.rotulo(aviso, 16, Tema.ALERTA if Jogo.sem_cuba().has(id) else Tema.SUCESSO.darkened(0.3))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
		"bloqueado", "em_breve":
			var txt := Dados.t("pc_em_breve") if situacao == "em_breve" else Dados.t("pc_nivel_x", {"n": int(item.get("nivel", 1))})
			var l := Tema.rotulo(txt, 18, Tema.TEXTO)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		"a_venda":
			var preco := Jogo.preco_progressao(tipo, id)
			var b := Tema.botao(Dados.t("pc_liberar", {"preco": "%.0f" % preco}), _desbloquear.bind(tipo, id), Vector2(0, 50))
			b.name = "Liberar"
			b.add_theme_font_size_override("font_size", 18)
			Tema.pintar_botao(b, Tema.SUCESSO.darkened(0.15))
			b.disabled = Jogo.dinheiro < preco
			v.add_child(b)
	# entra com um pulinho elástico (DESIGN_COZY: 0,9 → 1,05 → 1)
	card.pivot_offset = CARD_MELHORIA / 2.0
	card.scale = Vector2(0.9, 0.9)
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2(1.05, 1.05), 0.14)
	tw.tween_property(card, "scale", Vector2.ONE, 0.11)
	return card


func _desbloquear(tipo: String, id: String) -> void:
	if not Jogo.desbloquear(tipo, id):
		return
	Visuais.tocar("contratou")
	var tela := TelaDesbloqueio.new()
	tela.loja = loja
	tela.tipo = tipo
	tela.id = id
	loja.abrir_tela(tela)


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
	var fundo := Tema.botao_caixa(Tema.CREME, 18, false)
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
		Tema.pintar_botao(_botoes_grupo[g], Tema.DESTAQUE.darkened(0.1) if g == grupo else Tema.CREME)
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
	var nome := Tema.rotulo(loja.construcao.nome_peca(id), 16, Tema.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var preco := Tema.rotulo("R$ %.0f" % float(Dados.peca(id)["preco"]), 20, Tema.SUCESSO.darkened(0.35))
	if not Jogo.movel_liberado(id):  # ainda não: cadeado e o nível que libera
		preco.text = "🔒 " + Dados.t("pc_nivel_x", {"n": Jogo.nivel_movel(id)})
		preco.add_theme_color_override("font_color", Tema.TEXTO)
		foto.modulate = Color(1, 1, 1, 0.45)
	preco.add_theme_font_override("font", Tema.fonte(true))
	preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(preco)
	return b


func _foto_pronta(id: String, textura: Texture2D) -> void:
	if _cards_ferramenta.has(id) and is_instance_valid(_cards_ferramenta[id]):
		(_cards_ferramenta[id] as TextureRect).texture = textura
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
	var charme := Charme.da_peca(id)
	if charme > 0.0:
		_det_info.text += "\n" + Dados.t("pc_charme_peca", {"pontos": int(round(charme))})
	_det_comprar.visible = true
	_det_comprar.text = Dados.t("pc_encomendar_botao", {"preco": "%.0f" % float(cat["preco"])})


# --- Reforma: pintura das paredes e piso, na hora -------------------------------------------------

var _rotulo_charme: Label
var _estrelas_charme: Array = []  # TextureRect com a estrela da Marin (cheia/vazia)
const ESTRELA := "res://assets/ui/reforma/estrela_charme%s.png"


func _montar_reforma() -> void:
	var linha_charme := HBoxContainer.new()
	linha_charme.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_charme.add_theme_constant_override("separation", 6)
	_area.add_child(linha_charme)
	var titulo_c := Tema.rotulo(Dados.t("pc_charme_titulo"), 24, Tema.TEXTO)
	titulo_c.add_theme_font_override("font", Tema.fonte(true))
	titulo_c.autowrap_mode = TextServer.AUTOWRAP_OFF
	linha_charme.add_child(titulo_c)
	_estrelas_charme.clear()
	for i in 5:
		var est := TextureRect.new()
		est.name = "EstrelaCharme%d" % i
		est.custom_minimum_size = Vector2(34, 34)
		est.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		est.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		linha_charme.add_child(est)
		_estrelas_charme.append(est)
	_rotulo_charme = Tema.rotulo("", 20, Tema.TEXTO)
	_rotulo_charme.name = "Charme"
	_rotulo_charme.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_charme.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_area.add_child(_rotulo_charme)
	var reforma: Dictionary = Dados.construcao.get("reforma", {})
	for tipo in ["pintura", "piso"]:
		var titulo_l := Tema.rotulo(Dados.t("pc_reforma_" + tipo), 24, Tema.TEXTO)
		titulo_l.add_theme_font_override("font", Tema.fonte(true))
		_area.add_child(titulo_l)
		var fileira := HBoxContainer.new()
		fileira.name = "Fileira_" + tipo
		fileira.add_theme_constant_override("separation", 10)
		_area.add_child(fileira)
		var tabela: Dictionary = reforma.get("pinturas" if tipo == "pintura" else "pisos", {})
		for id in tabela:
			fileira.add_child(_card_reforma(tipo, str(id), tabela[id]))
	var dica := Tema.rotulo(Dados.t("pc_reforma_dica"), 16, Color(Tema.TEXTO, 0.55))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_area.add_child(dica)
	_atualizar_reforma()


## Textura do módulo da Marin (parede_menta → a png que veio dentro do .glb), pra servir de amostra.
static func amostra_reforma(tipo: String, id: String) -> Texture2D:
	var modulo := ("parede_" if tipo == "pintura" else "piso_") + id
	var c := "res://assets/ui/reforma/amostra_%s.png" % modulo  # amostras da Marin
	if not ResourceLoader.exists(c):
		c = "res://assets/modelos/construcao/%s_%s.png" % [modulo, modulo]  # a textura do módulo
	return load(c) if ResourceLoader.exists(c) else null


func _card_reforma(tipo: String, id: String, dados_r: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Reforma_%s_%s" % [tipo, id]
	b.custom_minimum_size = Vector2(150, 176)
	b.toggle_mode = true
	b.pressed.connect(_reformar.bind(tipo, id))
	Tema.pintar_botao(b, Tema.LANCHONETE_CREME)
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
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var amostra := TextureRect.new()
	amostra.custom_minimum_size = Vector2(134, 96)
	amostra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	amostra.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	amostra.texture = amostra_reforma(tipo, id)
	amostra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(amostra)
	var nome := Tema.rotulo(Dados.t("reforma_" + id), 16, Tema.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var preco := Tema.rotulo("", 18, Tema.SUCESSO.darkened(0.35))
	preco.name = "Preco"
	preco.set_meta("preco", float(dados_r.get("preco", 0)))
	preco.set_meta("charme", float(dados_r.get("charme", 0)))
	preco.add_theme_font_override("font", Tema.fonte(true))
	preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(preco)
	return b


func _reformar(tipo: String, id: String) -> void:
	loja.reformar(tipo, id)
	_atualizar_reforma()


func _atualizar_reforma() -> void:
	if _rotulo_charme == null or not is_instance_valid(_rotulo_charme):
		return
	var e := loja.charme_estrelas()
	_rotulo_charme.text = Dados.t("pc_charme", {
		"paciencia": int(round((Charme.mult_paciencia(e) - 1.0) * 100.0)),
		"gorjeta": int(round((Charme.mult_gorjeta(e) - 1.0) * 100.0))})
	var cheias := clampi(int(round(e)), 0, 5)
	for i in _estrelas_charme.size():
		var c := ESTRELA % ("" if i < cheias else "_vazia")
		(_estrelas_charme[i] as TextureRect).texture = load(c) if ResourceLoader.exists(c) else null
		(_estrelas_charme[i] as TextureRect).set_meta("cheia", i < cheias)
	for tipo in ["pintura", "piso"]:
		var atual: String = loja.pintura_atual() if tipo == "pintura" else loja.piso_atual()
		var fileira := _area.find_child("Fileira_" + tipo, true, false)
		if fileira == null:
			continue
		for b in fileira.get_children():
			var id := str(b.name).trim_prefix("Reforma_%s_" % tipo)
			var e_atual := id == atual
			var preco := b.find_child("Preco", true, false) as Label
			var valor := float(preco.get_meta("preco"))
			(b as Button).set_pressed_no_signal(e_atual)
			(b as Button).disabled = not e_atual and Jogo.dinheiro < valor
			preco.text = Dados.t("pc_reforma_atual") if e_atual else "R$ %.0f" % valor
			if not e_atual and float(preco.get_meta("charme")) > 0.0:
				preco.text += "  ✿%d" % int(preco.get_meta("charme"))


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
	for f in Jogo.funcionarios:
		_area_equipe.add_child(Tema.rotulo(Dados.t("pc_funcionario_linha", {"funcao": Dados.t("funcao_" + str(f.get("funcao", "cozinheiro"))),
			"nome": f["nome"], "trait": Dados.t("trait_" + str(f["trait"]))}), 22))
	var dia_libera := 1 if Jogo.demo else int(Dados.cfg("dia_libera_contratacao", 2))
	if Jogo.dia < dia_libera:
		_area_equipe.add_child(Tema.rotulo(Dados.t("pc_contratacao_bloqueada", {"dia": dia_libera}), 22, Color(Tema.TEXTO, 0.6)))
		return
	if _candidato.is_empty():
		var grade := GridContainer.new()
		grade.columns = 2
		grade.add_theme_constant_override("h_separation", 12)
		grade.add_theme_constant_override("v_separation", 8)
		for fid in Jogo.FUNCOES:
			if Jogo.tem_funcionario(fid):
				continue
			var b := Tema.botao(Dados.t("pc_contratar_funcao", {"funcao": Dados.t("funcao_" + fid)}), _novo_candidato.bind(fid), Vector2(300, 60))
			b.tooltip_text = Dados.t("pc_dica_" + fid)
			var nivel_f := int(Dados.cfg("nivel_funcao", {}).get(fid, 1))
			if Jogo.nivel < nivel_f:
				b.disabled = true
				b.text = Dados.t("pc_funcao_nivel", {"funcao": Dados.t("funcao_" + fid), "n": nivel_f})
			grade.add_child(b)
		_area_equipe.add_child(grade)
		return
	var fc := str(_candidato.get("funcao", "cozinheiro"))
	_area_equipe.add_child(Tema.rotulo(Dados.t("pc_candidato_funcao", {"funcao": Dados.t("funcao_" + fc),
		"nome": _candidato["nome"], "trait": Dados.t("trait_" + str(_candidato["trait"])),
		"salario": "%.0f" % float(_candidato["salario"])}), 24, Tema.TEXTO))
	_area_equipe.add_child(Tema.rotulo(Dados.t("pc_dica_" + fc), 18, Color(Tema.TEXTO, 0.7)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Tema.botao(Dados.t("pc_contratar_botao"), _contratar, Vector2(240, 64)))
	h.add_child(Tema.botao(Dados.t("pc_outro_candidato"), _novo_candidato.bind(fc), Vector2(280, 64)))
	_area_equipe.add_child(h)


func _novo_candidato(funcao_id := "cozinheiro") -> void:
	_candidato = Jogo.gerar_candidato(_rng, funcao_id)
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
		_det_comprar.disabled = Jogo.dinheiro < p or not Jogo.movel_liberado(escolhido)
		_det_comprar.text = Dados.t("pc_faltam", {"valor": "%.0f" % (p - Jogo.dinheiro)}) if _det_comprar.disabled \
			else Dados.t("pc_encomendar_botao", {"preco": "%.0f" % p})
		if not Jogo.movel_liberado(escolhido):
			_det_comprar.text = Dados.t("pc_nivel_x", {"n": Jogo.nivel_movel(escolhido)})
	if _aba == "reforma":
		_atualizar_reforma()  # dinheiro mudou: liga/desliga os cards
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
