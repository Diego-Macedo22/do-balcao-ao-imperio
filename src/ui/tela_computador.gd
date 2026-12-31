class_name TelaComputador
extends TelaBase
## Computador da loja, em abas: estoque (caixas vão pra geladeira), móveis (chegam de caminhão) e equipe.
## Móveis é um catálogo de loja de verdade (Sims/House Flipper): filtro por grupo, cards com a foto 3D
## da peça na diagonal, nome e preço; o card escolhido aparece grande, girando, com o botão de encomendar.
## Reforma troca a pintura das paredes e o piso da loja inteira, na hora, e mostra o charme da loja.

## Ícone de cada aba e grupo (renders dos modelos, fontes_blender/estudio/icones.py).
const ICONE_ABA := {"tudo": "grupo_tudo", "cozinha": "grupo_cozinha", "salao": "grupo_salao", "decoracao": "grupo_decoracao", "seguranca": "grupo_seguranca",
	"obra": "grupo_obra", "esteiras": "grupo_esteiras", "moveis": "grupo_moveis", "reforma": "paleta", "melhorias": "estrela", "estoque": "acao_servir", "equipe": "paciencia"}
const COLUNAS := 4
const TAM_FOTO := Vector2(150, 118)

var _linhas: Dictionary = {}
var _area: VBoxContainer
var _aba := "estoque"
var _rotulo_a_caminho: Label
var aba_inicial := ""  # "" = abre na área de trabalho; uma aba abre direto o app dela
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
	fechavel = false  # o "Desligar" da barra e o ✕ de cada janela fecham
	titulo.text = Dados.t("pc_titulo")
	# fotógrafo de miniaturas: fora da tela, tira uma foto por vez
	_fotografo = Vitrine.new(Vector2i(300, 236))
	_fotografo.foto_pronta.connect(_foto_pronta)
	add_child(_fotografo)
	_montar_desktop()
	if aba_inicial != "":
		_mostrar_aba(aba_inicial)


func _com_icone(b: Button, nome: String, largura: int) -> void:
	if ICONE_ABA.has(nome):
		Tema.por_icone(b, ICONE_ABA[nome], largura)


func _mostrar_aba(aba: String) -> void:
	var app := app_da_aba(aba)
	if app == "":
		return
	_janela_do_app(app)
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
		"estoque": AppEstoque.montar(self, _area)
		"moveis": _montar_moveis()
		"melhorias": _montar_melhorias()
		"reforma":  # não cabe inteira na janela: rola
			var janela := _area
			_area = _rolavel(janela)
			_montar_reforma()
			_area = janela
		"cardapio": AppCardapio.montar_cardapio(self, _area)
		"passaporte": AppCardapio.montar_passaporte(self, _area)
		"banco", "extrato": AppBanco.montar(self, _area, aba)
		"imoveis": AppImoveis.montar(self, _area)
		"rede": AppRede.montar_rede(self, _area)
		"projetos": AppProjetos.montar(self, _area)
		"caminho": AppEvolucao.montar(_area, func(): _mostrar_aba("caminho"))
		"jogos": AppJogos.montar(self, _area)
		"navegador": AppNavegador.montar(self, _area)
		"varal": AppVaral.montar(self, _area)
		"equipe": AppEquipe.montar(self, _area)
		"mercadoria": AppMercadoria.montar(self, _area)
		"setores": AppMercadoria.montar_setores(self, _area)
		"fornecedores": AppFornecedores.montar(self, _area)
		"vendas": AppVendas.montar(self, _area)
		"campeonato": AppCampeonato.montar(self, _area)
		"correio": AppCorreio.montar(self, _area)
		"casa": AppCasa.montar(self, _area)
		"casa_moveis": AppCasa.montar_moveis(self, _area)


func _rolavel(pai: Control) -> VBoxContainer:
	var r := ScrollContainer.new()
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pai.add_child(r)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	return v


## Feira Express: a caixa vem no caminhão e cai na calçada (sem loja, como nos testes, vai direto pro estoque).
func _comprar_ingrediente(ing: String) -> void:
	if loja != null and loja.entregas != null:
		if loja.entregas.encomendar_ingrediente(ing):
			Eventos.avisar(Dados.t("aviso_ingrediente_a_caminho", {"ing": Dados.nome_ingrediente(ing)}), "info")
	else:
		Jogo.comprar_caixa(ing)


const GRUPOS_MOVEIS := ["cozinha", "varejo", "esteiras", "salao", "decoracao", "seguranca", "obra"]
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
		Tema.letra(b, 20)
		Tema.pintar_botao(b, Tema.DESTAQUE.darkened(0.1) if g == grupo_melhorias else Tema.CREME)
		filtros.add_child(b)
	var nivel := Tema.rotulo(Dados.t("balanco_nivel", {"n": Jogo.nivel, "xp": AppEvolucao.inteiro(Jogo.xp),
		"prox": AppEvolucao.inteiro(maxi(Jogo.xp_do_nivel(Jogo.nivel + 1), Jogo.xp))}), 20, Tema.DESTAQUE)
	nivel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	filtros.add_child(nivel)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_area.add_child(rolagem)
	var grade := GridContainer.new()
	grade.name = "Melhorias"
	grade.columns = 5
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	var ids: Array = tabela.keys().filter(func(i): return not tabela[i].get("com_bancada_pizza", false) and not tabela[i].get("com_estacao_chef", false) and not tabela[i].get("acompanha", false))  # vêm com a bancada
	ids.sort_custom(func(a, b):
		var ta: bool = Jogo.tem(tipo, a)
		if ta != Jogo.tem(tipo, b):
			return not ta  # o que já é seu vai pro fim: em cima fica o que dá pra liberar
		var na := Jogo.nivel_item(tipo, a)
		var nb := Jogo.nivel_item(tipo, b)
		return na < nb if na != nb else Jogo.preco_progressao(tipo, a) < Jogo.preco_progressao(tipo, b))
	return ids


## "Libera: Falafel no pita" no cartão do ingrediente.
static func pratos_do_ingrediente(ing: String) -> String:
	var lista: Array = Dados.receitas_do_ramo(Jogo.ramo).keys().filter(func(r): return Dados.mundo["receitas"][r]["ingredientes"].has(ing))
	return Dados.t("melhoria_libera", {"lista": ", ".join(lista.slice(0, 2).map(func(r): return Dados.nome_receita(r)))})


func _card_melhoria(tipo: String, id: String) -> Control:
	var situacao := Jogo.situacao(tipo, id)
	var item := Jogo.item_progressao(tipo, id)
	var card := PanelContainer.new()
	card.name = "Melhoria_" + id
	card.custom_minimum_size = CARD_MELHORIA
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
			icone.texture = Visuais.icone("grupo_cozinha")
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
		desc = pratos_do_ingrediente(id) if PratosMundo.ingrediente(id) != {} else Dados.t("pc_no_lanche", {"preco": Dados.reais(float(item.get("preco_no_lanche", 0)))})
	else:
		desc = Dados.t("eqd_" + id)
	var l_desc := Tema.rotulo(desc, 15, Tema.fraco(0.7))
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
			var txt := Dados.t("pc_em_breve") if situacao == "em_breve" else Dados.t("pc_nivel_x", {"n": Jogo.nivel_item(tipo, id)})
			var l := Tema.rotulo(txt, 18, Tema.TEXTO)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		"a_venda":
			var preco := Jogo.preco_progressao(tipo, id)
			var b := Tema.botao(Dados.t("pc_liberar", {"preco": "%.0f" % preco}), _desbloquear.bind(tipo, id), Vector2(0, 50))
			b.name = "Liberar"
			Tema.letra(b, 18)
			Tema.pintar_botao(b, Tema.SUCESSO.darkened(0.15))
			b.disabled = Jogo.dinheiro < preco
			v.add_child(b)
			var movel := Jogo.estacao_que_falta(id) if tipo == "ingrediente" else ""
			if movel != "":  # sem o móvel o ingrediente não serve pra nada: avisa antes de cobrar
				b.disabled = true
				b.text = Dados.t("melhoria_precisa_estacao", {"estacao": Dados.t("peca_" + movel)})
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				Tema.letra(b, 14)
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
	for g in ["tudo"] + GRUPOS_MOVEIS.filter(func(x): return not (Negocio.atual().dados.get("fora_grupos", []) as Array).has(x) and (x != "esteiras" or not pecas_do_grupo(x).is_empty())):
		var b := Tema.botao(Dados.t("pc_grupo_" + g), _filtrar.bind(g), Vector2(170 if g == "decoracao" else 136, 54))
		b.name = "Grupo_" + g
		Tema.letra(b, 20)
		_com_icone(b, g, 36)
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
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	moldura.gui_input.connect(func(e):
		if is_instance_valid(_detalhe):  # fechando a tela, o dedo ainda pode estar aqui
			_detalhe.arrastar(e))
	_det_caixa = moldura
	_det_nome = Tema.titulo("", 26, Tema.TEXTO)
	_det_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(_det_nome)
	_det_info = Tema.rotulo("", 18, Tema.fraco(0.75))
	_det_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(_det_info)
	_det_comprar = Tema.botao("", func(): _encomendar(escolhido), Vector2(0, 64))
	_det_comprar.name = "Encomendar"
	Tema.pintar_botao(_det_comprar, Tema.SUCESSO.darkened(0.15))
	det.add_child(_det_comprar)
	_rotulo_a_caminho = Tema.rotulo("", 18, Tema.DESTAQUE)
	_rotulo_a_caminho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(_rotulo_a_caminho)
	var dica := Tema.rotulo(Dados.t("pc_moveis_dica"), 16, Tema.fraco(0.55))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	det.add_child(dica)
	_filtrar(grupo_moveis)


## Ids à venda do grupo ("tudo" = todos), do mais barato ao mais caro.
static func pecas_do_grupo(grupo: String) -> Array:
	var pecas: Dictionary = Dados.construcao.get("pecas", {})
	var ids: Array = pecas.keys().filter(func(i): return pecas[i].has("preco") and not pecas[i].get("unica", false) and Negocio.atual().peca_serve(i) \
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
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	foto.texture = Vitrine.fotos.get(id, Visuais.icone(ICONE_ABA.get(grupo, "grupo_tudo")))  # até a foto ficar pronta
	v.add_child(foto)
	var nome := Tema.rotulo(loja.construcao.nome_peca(id), 16, Tema.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var preco := Tema.rotulo("R$ %.0f" % float(Dados.peca(id)["preco"]), 20, Tema.SUCESSO.darkened(0.35))
	if not Jogo.movel_liberado(id):  # ainda não: cadeado e o nível que libera
		preco.text = "🔒 " + Dados.t("pc_nivel_x", {"n": Jogo.nivel_movel_visto(id)})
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
		Dados.t("pc_medidas", {"x": Dados.decimal(float(t[0])), "z": Dados.decimal(float(t[2])), "y": Dados.decimal(float(t[1]))})]
	var charme := Charme.da_peca(id)
	if charme > 0.0:
		_det_info.text += "\n" + Dados.t("pc_charme_peca", {"pontos": int(round(charme))})
	if cat.get("estacao", false) and cat.get("papel", "") == "servico":  # estação de serviço: o que ela passa a oferecer aqui
		_det_info.text += "\n" + Dados.t("of_destrava", {"lista": ", ".join(Servicos.da_estacao(id, Jogo.ramo).map(func(s): return Servicos.nome(s)))})
	if EstacaoEmbalagem.eh_daqui(id):
		_det_info.text += "\n" + Dados.t("emb_dica")
	if PecaSeguranca.eh_daqui(id):
		_det_info.text += "\n%s\n%s" % [Dados.t("seg_dica_" + id), Dados.t("seg_protecao", {"n": roundi(Seguranca.protecao())})]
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
	_area.add_child(Ambiente.painel(loja))
	# ampliação: a loja começa pequena e cresce pros lados (preço e nível no layout da loja)
	var titulo_a := Tema.rotulo(Dados.t("pc_ampliacao_titulo"), 24, Tema.TEXTO)
	titulo_a.add_theme_font_override("font", Tema.fonte(true))
	_area.add_child(titulo_a)
	var prox := loja.proxima_ampliacao()
	if prox.is_empty():
		_area.add_child(Tema.rotulo(Dados.t("pc_ampliacao_max"), 18, Tema.fraco(0.7)))
	else:
		var lote: Dictionary = prox["lote"]
		var largura := float(lote["x"][1]) - float(lote["x"][0])
		var b_amp := Tema.botao(Dados.t(str(prox.get("texto", "pc_ampliar")), {"m": "%.0f" % largura, "preco": "%.0f" % float(prox.get("preco", 0))}),
			func():
				if loja.ampliar():
					_mostrar_aba("reforma"), Vector2(520, 60))
		b_amp.name = "Ampliar"
		if Progressao.nivel_de_ampliar() < int(prox.get("nivel", 1)):
			b_amp.disabled = true
			b_amp.text = Dados.t("pc_ampliar_nivel", {"n": Jogo.na_loja(int(prox.get("nivel", 1)))})
		elif Jogo.dinheiro < float(prox.get("preco", 0)):
			b_amp.disabled = true
		_area.add_child(b_amp)
		if loja.drive.tem() and PistaDrive.cabe(loja) and not PistaDrive.cabe_em(Rect2(lote["x"][0], lote["z"][0], largura, float(lote["z"][1]) - float(lote["z"][0]))):
			var perde := Tema.rotulo(Dados.t("dt_ampliar_perde"), 17, Tema.ALERTA)
			perde.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_area.add_child(perde)
	if loja is LojaQuiosque:
		return
	if DriveThru.serve_pro_ramo():
		_montar_drive()
	# obra: empurrar a parede da cozinha inteira (módulo a módulo é no modo construção, aba Obra)
	var titulo_o := Tema.rotulo(Dados.t("pc_obra_titulo" if not Negocio.atual().eh_varejo() else "pc_obra_titulo_varejo"), 24, Tema.TEXTO)
	titulo_o.add_theme_font_override("font", Tema.fonte(true))
	_area.add_child(titulo_o)
	var obra: Dictionary = Dados.construcao.get("obra", {})
	var passo := float(obra.get("passo_empurrar", 0.5))
	var preco_o := "%.0f" % float(obra.get("preco_empurrar", 100))
	var linha_o := HBoxContainer.new()
	linha_o.add_theme_constant_override("separation", 10)
	for par in [["pc_cozinha_maior", passo, "CozinhaMaior"], ["pc_cozinha_menor", -passo, "CozinhaMenor"]]:
		var dz: float = par[1]
		var b := Tema.botao(Dados.t(str(par[0]) + ("_varejo" if Negocio.atual().eh_varejo() else ""), {"p": preco_o}), func():
			if loja.mover_parede_cozinha(dz):
				Eventos.avisar(Dados.t("aviso_parede_movida"), "bom")
				_mostrar_aba("reforma"), Vector2(300, 56))
		b.name = par[2]
		var motivo := loja.motivo_mover_parede_cozinha(dz)
		if motivo != "":
			b.disabled = true
			b.tooltip_text = Dados.t(motivo)
		linha_o.add_child(b)
	_area.add_child(linha_o)
	var reforma: Dictionary = Dados.construcao.get("reforma", {})
	for tipo in ["pintura", "piso"]:
		var titulo_l := Tema.rotulo(Dados.t("pc_reforma_" + tipo), 24, Tema.TEXTO)
		titulo_l.add_theme_font_override("font", Tema.fonte(true))
		_area.add_child(titulo_l)
		var fileira := HFlowContainer.new()  # cada ramo traz a cor dele: quebra em linhas quando não cabe
		fileira.name = "Fileira_" + tipo
		fileira.add_theme_constant_override("h_separation", 10)
		fileira.add_theme_constant_override("v_separation", 10)
		_area.add_child(fileira)
		var tabela: Dictionary = reforma.get("pinturas" if tipo == "pintura" else "pisos", {})
		for id in tabela:
			fileira.add_child(_card_reforma(tipo, str(id), tabela[id]))
	var dica := Tema.rotulo(Dados.t("pc_reforma_dica"), 16, Tema.fraco(0.55))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_area.add_child(dica)
	_atualizar_reforma()


## Drive-thru: compra única, que já vem instalada na melhor parede livre. Depois a janela é uma peça como as outras.
func _montar_drive() -> void:
	var titulo := Tema.rotulo(Dados.t("dt_titulo"), 24, Tema.TEXTO)
	titulo.add_theme_font_override("font", Tema.fonte(true))
	_area.add_child(titulo)
	var tem := loja.drive.tem()
	var falta := loja.drive.motivo_instalar() if not tem else ("" if PistaDrive.cabe(loja) else "dt_sem_rua")
	var texto := Tema.rotulo(Dados.t(falta) if falta != "" else Dados.t("dt_instalado_card" if tem else "dt_explica"), 17, Tema.fraco(0.75) if falta == "" else Tema.ALERTA)
	texto.name = "DriveTexto"
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_area.add_child(texto)
	if tem:
		return
	var b := Tema.botao(Dados.t("dt_comprar", {"preco": "%.0f" % DriveThru.preco()}), func():
		if loja.drive.instalar():
			_mostrar_aba("reforma"), Vector2(520, 60))
	b.name = "ComprarDrive"
	b.disabled = falta != "" or Jogo.dinheiro < DriveThru.preco()
	if not Jogo.movel_liberado(DriveThru.ID):
		b.disabled = true
		b.text = Dados.t("dt_nivel", {"n": Jogo.nivel_movel(DriveThru.ID)})
	_area.add_child(b)


## Textura do módulo da Marin (parede_menta → a png que veio dentro do .glb), pra servir de amostra.
static func amostra_reforma(tipo: String, id: String) -> Texture2D:
	var modulo := ("parede_" if tipo == "pintura" else "piso_") + id
	var c := "res://assets/ui/reforma/amostra_%s.png" % modulo  # amostras da Marin
	if not ResourceLoader.exists(c):
		c = "res://assets/modelos/construcao/%s_%s.png" % [modulo, modulo]  # a textura do módulo
	if not ResourceLoader.exists(c) and tipo != "pintura":
		return PisosLoja.amostra(id)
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


func _process(_delta: float) -> void:
	_atualizar_barra()
	if _det_comprar != null and is_instance_valid(_det_comprar) and escolhido != "":
		var p := float(Dados.peca(escolhido).get("preco", 0))
		_det_comprar.disabled = Jogo.dinheiro < p or not Jogo.movel_liberado(escolhido)
		_det_comprar.text = Dados.t("pc_faltam", {"valor": "%.0f" % (p - Jogo.dinheiro)}) if _det_comprar.disabled \
			else Dados.t("pc_encomendar_botao", {"preco": "%.0f" % p})
		if not Jogo.movel_liberado(escolhido):
			_det_comprar.text = Dados.t("pc_nivel_x", {"n": Jogo.nivel_movel_visto(escolhido)})
	if _aba == "reforma":
		_atualizar_reforma()  # dinheiro mudou: liga/desliga os cards
	if _rotulo_a_caminho != null:
		var n := Jogo.encomendas.size()
		_rotulo_a_caminho.text = Dados.t("pc_a_caminho", {"n": n}) if n > 0 else ""
	if _aba == "estoque" and not _linhas.is_empty():
		AppEstoque.atualizar(self, _area)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		if _janela != null:
			_fechar_janela()  # Esc fecha a janela; de novo, desliga o computador
		else:
			fechar()


## Desliga como tubo: a imagem achata numa linha e some (junto com a saída da TelaBase).
func fechar() -> void:
	if _fechando:
		return
	_cursor_pc(false)
	if _tela_pc != null:
		var tw := create_tween()
		tw.tween_property(_tela_pc, "scale:y", 0.01, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_monitor, "modulate:a", 0.0, 0.2).set_delay(0.06)
		_tela_pc.pivot_offset = _tela_pc.size / 2.0
	Visuais.tocar("pc_desliga" if Visuais.existe("sfx", "pc_desliga") else "pop_ui", -8.0)
	super.fechar()


func _exit_tree() -> void:
	_cursor_pc(false)


# --- Computador de verdade (pedido do Diego, 18/12; referência: Internet Cafe Simulator, Schedule I) -----
## A tela vira o monitor de tubo da loja: moldura bege, área de trabalho com ícones, barra de tarefas
## com relógio e saldo, e cada função antiga virou um aplicativo com janela própria. O mouse vira a
## setinha do PC. Arte da Marin, sem mudar código: assets/ui/pc/app_<id>.png (ícones), papel_parede.png,
## cursor.png. Sem os arquivos, ícones e fundo são desenhados aqui.

const DESENHO := Vector2(1600, 900)  # o monitor é montado nesse tamanho e escalado pra caber na tela
const PASTA_PC := "res://assets/ui/pc/%s.png"
## Aplicativos: abas que cada um abre (as funções antigas do computador), cor da identidade e glifo.
const APPS := {
	"moveis": {"abas": ["moveis", "reforma"], "cor": Color("#E07A5F"), "glifo": "sofa"},
	"feira": {"abas": ["estoque", "melhorias"], "cor": Color("#5FA05A"), "glifo": "cesta", "motor": "restaurante"},
	"cardapio": {"abas": ["cardapio", "passaporte"], "cor": Color("#B5475A"), "glifo": "livro", "motor": "restaurante"},
	"mercadoria": {"abas": ["mercadoria", "setores"], "cor": Color("#2F7FD6"), "glifo": "cesta", "motor": "varejo"},
	"fornecedores": {"abas": ["fornecedores"], "cor": Color("#D9822B"), "glifo": "casa", "motor": "varejo"},
	"vendas": {"abas": ["vendas"], "cor": Color("#3E8A5E"), "glifo": "rede", "motor": "varejo"},
	"correio": {"abas": ["correio"], "cor": Color("#159A8C"), "glifo": "casa", "motor": "correios"},
	"campeonato": {"abas": ["campeonato"], "cor": Color("#C99A1C"), "glifo": "moeda", "motor": "varejo"},
	"equipe": {"abas": ["equipe"], "cor": Color("#3D8FC4"), "glifo": "gente"},
	"rede": {"abas": ["rede", "projetos", "caminho"], "cor": Color("#B5532E"), "glifo": "rede"},
	"imoveis": {"abas": ["imoveis"], "cor": Color("#2E8B80"), "glifo": "casa"},
	"casa": {"abas": ["casa", "casa_moveis"], "cor": Color("#D98A4B"), "glifo": "casa"},
	"banco": {"abas": ["banco", "extrato"], "cor": Color("#7B4BB7"), "glifo": "moeda"},
	"jogos": {"abas": ["jogos"], "cor": Color("#2B2F5B"), "glifo": "controle"},
	"varal": {"abas": ["varal"], "cor": Color("#7B4BB7"), "glifo": "varal"},
	"navegador": {"abas": ["navegador"], "cor": Color("#F2A541"), "glifo": "globo"},
}
const ORDEM_APPS := ["rede", "imoveis", "banco", "equipe", "feira", "mercadoria", "fornecedores", "vendas", "correio", "campeonato", "moveis", "casa", "cardapio", "varal", "navegador", "jogos"]


## Os da empresa toda (rede, banco, equipe...) aparecem sempre. Os de um tipo de negócio, só onde servem: cozinha, na loja que
## cozinha; mercadoria, em qualquer computador da empresa que já tem uma loja de prateleira (dá pra administrar de longe).
static func apps() -> Array:
	return ORDEM_APPS.filter(func(id):
		if id == "campeonato" and Jogo.ramo != Campeonato.RAMO and not AppVarejo.lojas().any(func(u): return Imperio.negocio(u).ramo == Campeonato.RAMO):
			return false  # a Liga é da loja de esportes
		match str(APPS[id].get("motor", "")):
			"varejo": return Negocio.atual().eh_varejo() or not AppVarejo.lojas().is_empty()
			"restaurante": return not Negocio.atual().eh_varejo()
			"correios": return Negocio.atual() is NegocioCorreios
		return true)


var app_aberto := ""
var _monitor: Control
var _tela_pc: Control  # a área da tela (dentro da moldura)
var _janela: PanelContainer
var _titulo_janela: Label
var _abas_janela: HBoxContainer
var _relogio_pc: Label
var _saldo_pc: Label
var _ultimo_clique := {}  # id do ícone -> tempo (duplo clique no PC; toque simples no celular)


## Rótulo de uma linha só (os do Tema quebram palavra e, numa linha horizontal, viravam coluna).
static func _rot(texto: String, tam := 24, cor: Color = Tema.TEXTO) -> Label:
	var l := Tema.rotulo(texto, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = false
	return l


static func app_da_aba(aba: String) -> String:
	for id in APPS:
		if aba in APPS[id]["abas"]:
			return id
	return ""


func _montar_desktop() -> void:
	esconder_painel()
	_fundo.color = Color(0.05, 0.03, 0.02, 0.78)
	_monitor = Control.new()
	_monitor.name = "Monitor"
	_monitor.size = DESENHO
	_monitor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_monitor)
	move_child(_monitor, 1)
	# moldura de plástico bege, cantos bem redondos, LED verde e a marquinha da loja
	var moldura := Panel.new()
	moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cm := StyleBoxFlat.new()
	cm.bg_color = Color("#E9DCC2")
	cm.set_corner_radius_all(56)
	cm.border_color = Color("#CDBB98")
	cm.set_border_width_all(8)
	cm.shadow_color = Color(0, 0, 0, 0.45)
	cm.shadow_size = 30
	moldura.add_theme_stylebox_override("panel", cm)
	_monitor.add_child(moldura)
	var marca := _rot(Dados.t("pc_marca"), 22, Color("#9C8A6A"))
	marca.position = Vector2(DESENHO.x / 2.0 - 70, DESENHO.y - 44)
	_monitor.add_child(marca)
	var led := Panel.new()
	var cl := StyleBoxFlat.new()
	cl.bg_color = Color("#7BD96A")
	cl.set_corner_radius_all(8)
	led.add_theme_stylebox_override("panel", cl)
	led.position = Vector2(DESENHO.x - 110, DESENHO.y - 36)
	led.size = Vector2(16, 16)
	_monitor.add_child(led)
	# a tela de vidro (cantos arredondados de tubo) com tudo do sistema dentro
	_tela_pc = Panel.new()
	_tela_pc.name = "TelaPC"
	_tela_pc.clip_contents = true
	_tela_pc.position = Vector2(48, 40)
	_tela_pc.size = DESENHO - Vector2(96, 104)
	var cv := StyleBoxFlat.new()
	cv.bg_color = Color("#2A2F3A")
	cv.set_corner_radius_all(30)
	_tela_pc.add_theme_stylebox_override("panel", cv)
	_monitor.add_child(_tela_pc)
	var papel := _PapelParede.new()
	papel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_pc.add_child(papel)
	var icones := GridContainer.new()
	icones.name = "Icones"
	icones.columns = 2 if apps().size() <= 10 else 3
	icones.position = Vector2(28, 24)
	icones.add_theme_constant_override("h_separation", 14)
	icones.add_theme_constant_override("v_separation", 14)
	_tela_pc.add_child(icones)
	for id in apps():
		icones.add_child(_icone_app(id))
	_barra_tarefas()
	var vidro := _VidroCRT.new()
	vidro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vidro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_pc.add_child(vidro)
	get_viewport().size_changed.connect(_encaixar_monitor)
	_encaixar_monitor()
	_cursor_pc(true)
	_ligar_crt()


func _encaixar_monitor() -> void:
	if _monitor == null or not is_inside_tree():
		return
	var tela := get_viewport_rect().size
	var f := minf(tela.x / DESENHO.x, tela.y / DESENHO.y) * 0.97
	_monitor.pivot_offset = Vector2.ZERO
	_monitor.scale = Vector2(f, f)
	_monitor.position = (tela - DESENHO * f) / 2.0


## Liga como tubo: uma linha branca que abre na vertical (e a câmera chega perto antes, no Computador).
func _ligar_crt() -> void:
	var linha := ColorRect.new()
	linha.color = Color(1, 1, 1, 0.9)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela_pc.add_child(linha)
	linha.pivot_offset = _tela_pc.size / 2.0
	linha.scale = Vector2(1.0, 0.01)
	var tw := create_tween()
	tw.tween_property(linha, "scale:y", 1.0, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(linha, "modulate:a", 0.0, 0.18)
	tw.tween_callback(linha.queue_free)
	Visuais.tocar("pc_liga" if Visuais.existe("sfx", "pc_liga") else "pop_ui", -4.0)


func _barra_tarefas() -> void:
	var barra := PanelContainer.new()
	barra.name = "BarraTarefas"
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color("#FFF4E0", 0.94)
	cb.content_margin_left = 14
	cb.content_margin_right = 14
	cb.content_margin_top = 6
	cb.content_margin_bottom = 6
	barra.add_theme_stylebox_override("panel", cb)
	barra.position = Vector2(0, _tela_pc.size.y - 62)
	barra.size = Vector2(_tela_pc.size.x, 62)
	_tela_pc.add_child(barra)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14 if apps().size() < 14 else 5)  # rede grande: todos cabem ao lado do relógio
	barra.add_child(h)
	var desligar := Tema.botao(Dados.t("pc_desligar"), fechar, Vector2(170, 48))
	desligar.name = "Fechar"
	Tema.letra(desligar, 20)
	Tema.pintar_botao(desligar, Tema.ALERTA.darkened(0.1))
	h.add_child(desligar)
	for id in apps():
		var b := Button.new()
		b.name = "Tarefa_" + id
		b.custom_minimum_size = Vector2(54, 50)
		b.tooltip_text = Dados.t("app_" + id)
		var ic := TextureRect.new()
		ic.texture = icone_app(id)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 5
		ic.offset_top = 3
		ic.offset_right = -5
		ic.offset_bottom = -7
		b.add_child(ic)
		b.pressed.connect(abrir_app.bind(id))
		h.add_child(b)
	atualizar_selo_varal()
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(vao)
	_saldo_pc = _rot("", 22, Color("#4C956C"))
	h.add_child(_saldo_pc)
	_relogio_pc = _rot("", 22)
	h.add_child(_relogio_pc)


func _icone_app(id: String) -> Control:
	var b := Button.new()
	b.name = "Icone_" + id
	b.flat = true
	b.custom_minimum_size = Vector2(132, 124)
	b.pressed.connect(_clicou_icone.bind(id))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	var ic := TextureRect.new()
	ic.texture = icone_app(id)
	ic.custom_minimum_size = Vector2(84, 84)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var l := _rot(Dados.t("app_" + id), 18, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.12, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return b


## O número de posts novos no ícone do Varal (área de trabalho e barra). É o único aviso da rede: nada interrompe o serviço.
func atualizar_selo_varal() -> void:
	var n := RedeVaral.novas()
	for nome in ["Icone_varal", "Tarefa_varal"]:
		var b := _tela_pc.find_child(nome, true, false) as Button if _tela_pc != null else null
		if b == null:
			continue
		var s := b.get_node_or_null("Selo") as Label
		if s == null:
			s = _rot("", 17, Color.WHITE)
			s.name = "Selo"
			s.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var bola := StyleBoxFlat.new()
			bola.bg_color = Tema.ALERTA
			bola.set_corner_radius_all(14)
			s.add_theme_stylebox_override("normal", bola)
			b.add_child(s)
			s.size = Vector2(28, 28)
			s.position = Vector2(88, 4) if nome == "Icone_varal" else Vector2(30, -6)
		s.text = str(n) if n < 10 else "9+"
		s.visible = n > 0


## No computador abre com dois cliques (como um PC de verdade); no celular, um toque basta.
func _clicou_icone(id: String) -> void:
	var agora := Time.get_ticks_msec()
	if Jogo.usar_toque() or agora - int(_ultimo_clique.get(id, -10000)) < 450:
		abrir_app(id)
		_ultimo_clique[id] = -10000
	else:
		_ultimo_clique[id] = agora
		Visuais.tocar("pop_ui", -5.0)


func abrir_app(id: String) -> void:
	if not APPS.has(id):
		return
	_mostrar_aba(APPS[id]["abas"][0])


## Abre (ou reaproveita) a janela do aplicativo; `_area` passa a ser o corpo dela.
func _janela_do_app(id: String) -> void:
	if _janela != null and app_aberto == id:
		return
	if _janela != null:
		_janela.queue_free()
	app_aberto = id
	var cor: Color = APPS[id]["cor"]
	_janela = PanelContainer.new()
	_janela.name = "Janela_" + id
	var cj := StyleBoxFlat.new()
	cj.bg_color = Tema.FUNDO
	cj.set_corner_radius_all(18)
	cj.border_color = cor.darkened(0.15)
	cj.set_border_width_all(4)
	cj.shadow_color = Color(0, 0, 0, 0.35)
	cj.shadow_size = 16
	_janela.add_theme_stylebox_override("panel", cj)
	_janela.position = Vector2(170, 16)
	_janela.size = Vector2(_tela_pc.size.x - 190, _tela_pc.size.y - 94)
	_janela.custom_minimum_size = _janela.size
	_janela.clip_contents = true
	_tela_pc.add_child(_janela)
	_tela_pc.move_child(_janela, _tela_pc.get_child_count() - 2)  # o vidro do tubo fica por cima
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_janela.add_child(v)
	# barra de título na cor do app: ícone, nome, abas e o ✕
	var topo := PanelContainer.new()
	var ct := StyleBoxFlat.new()
	ct.bg_color = cor
	ct.corner_radius_top_left = 14
	ct.corner_radius_top_right = 14
	ct.content_margin_left = 12
	ct.content_margin_right = 8
	ct.content_margin_top = 6
	ct.content_margin_bottom = 6
	topo.add_theme_stylebox_override("panel", ct)
	v.add_child(topo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	topo.add_child(h)
	var ic := TextureRect.new()
	ic.texture = icone_app(id)
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(ic)
	_titulo_janela = _rot(Dados.t("app_" + id), 28, Tema.TEXTO_CLARO)
	_titulo_janela.add_theme_constant_override("outline_size", 0)
	h.add_child(_titulo_janela)
	var slogan := _rot(Dados.t("app_" + id + "_slogan"), 18, Color(Tema.TEXTO_CLARO, 0.85))
	h.add_child(slogan)
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(vao)
	_abas_janela = HBoxContainer.new()
	_abas_janela.add_theme_constant_override("separation", 8)
	h.add_child(_abas_janela)
	_botoes_aba.clear()
	var abas: Array = APPS[id]["abas"]
	if abas.size() > 1:
		for aba in abas:
			var b := Tema.botao(Dados.t("pc_aba_" + aba), _mostrar_aba.bind(aba), Vector2(170 if abas.size() < 4 else 124, 48))
			b.name = "Aba_" + aba
			Tema.letra(b, 20)
			_com_icone(b, aba, 36)
			_abas_janela.add_child(b)
			_botoes_aba[aba] = b
	var x := Tema.botao_icone("fechar", _fechar_janela, 48.0)
	x.name = "FecharJanela"
	Tema.pintar_botao(x, Tema.ALERTA.darkened(0.1))
	h.add_child(x)
	var corpo := MarginContainer.new()
	corpo.add_theme_constant_override("margin_left", 14)
	corpo.add_theme_constant_override("margin_right", 14)
	corpo.add_theme_constant_override("margin_bottom", 10)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(corpo)
	_area = VBoxContainer.new()
	_area.add_theme_constant_override("separation", 10)
	corpo.add_child(_area)
	_janela.pivot_offset = _janela.size / 2.0
	_janela.scale = Vector2(0.85, 0.85)
	_janela.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_janela, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_janela, "modulate:a", 1.0, 0.12)
	Visuais.tocar("pop_ui", -3.0)


func _fechar_janela() -> void:
	if _janela == null:
		return
	var j := _janela
	_janela = null
	app_aberto = ""
	_aba = ""
	_linhas.clear()
	_cards.clear()
	_detalhe = null
	_det_comprar = null
	_rotulo_a_caminho = null
	var tw := create_tween().set_parallel(true)
	tw.tween_property(j, "scale", Vector2(0.85, 0.85), 0.12)
	tw.tween_property(j, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(j.queue_free)


func _atualizar_barra() -> void:
	if _relogio_pc != null:
		_relogio_pc.text = Dados.t("hud_dia", {"dia": Jogo.dia}) + " · " + (loja.hora_do_dia() if loja != null else "")
	if _saldo_pc != null:
		_saldo_pc.text = "R$ " + Dados.reais(Jogo.dinheiro)


## Setinha de PC antigo no lugar do mouse (só no computador; no celular o dedo é o cursor).
func _cursor_pc(sim: bool) -> void:
	if Jogo.usar_toque() or DisplayServer.get_name() == "headless":
		return
	if not sim:
		Input.set_custom_mouse_cursor(null)
		return
	var tex: Texture2D = load(PASTA_PC % "cursor") if ResourceLoader.exists(PASTA_PC % "cursor") else _seta()
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(1, 1))
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_POINTING_HAND, Vector2(1, 1))


static func _seta() -> Texture2D:
	var img := Image.create(24, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 24:
		for x in y / 1.6 + 1:
			var borda: bool = x == 0 or x >= int(y / 1.6) or y == 23
			img.set_pixel(int(x), y, Color.BLACK if borda else Color.WHITE)
	for y in range(18, 31):
		for x in range(int(5 + (y - 18) * 0.35), int(9 + (y - 18) * 0.35)):
			img.set_pixel(x, y, Color.BLACK if x == int(5 + (y - 18) * 0.35) or x == int(8 + (y - 18) * 0.35) or y == 30 else Color.WHITE)
	return ImageTexture.create_from_image(img)


## Ícone do app: o PNG da Marin, ou um quadradinho arredondado na cor do app com um desenho simples.
static var _icones_feitos := {}


static func icone_app(id: String) -> Texture2D:
	if ResourceLoader.exists(PASTA_PC % ("app_" + id)):
		return load(PASTA_PC % ("app_" + id))
	if ResourceLoader.exists("res://assets/ui/icones/app_%s.png" % id):
		return load("res://assets/ui/icones/app_%s.png" % id)
	if _icones_feitos.has(id):
		return _icones_feitos[id]
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cor: Color = APPS[id]["cor"]
	var r := 22.0
	for y in n:
		for x in n:
			var dx := maxf(maxf(r - x, x - (n - 1 - r)), 0.0)
			var dy := maxf(maxf(r - y, y - (n - 1 - r)), 0.0)
			if Vector2(dx, dy).length() <= r:
				img.set_pixel(x, y, cor.lightened(0.12 * (1.0 - float(y) / n)))
	var b := Color("#FFF8EE")
	match str(APPS[id]["glifo"]):
		"sofa":
			img.fill_rect(Rect2i(22, 40, 52, 20), b)
			img.fill_rect(Rect2i(16, 50, 64, 18), b)
			img.fill_rect(Rect2i(20, 68, 6, 8), b)
			img.fill_rect(Rect2i(70, 68, 6, 8), b)
			img.fill_rect(Rect2i(28, 52, 40, 4), cor.darkened(0.2))
		"cesta":
			for y in range(46, 76):
				var w := int(30 - (y - 46) * 0.25)
				img.fill_rect(Rect2i(48 - w, y, w * 2, 1), b)
			for x in range(30, 67):
				var yy := 46 - int(sqrt(maxf(0.0, 324.0 - pow(x - 48.0, 2))))
				img.fill_rect(Rect2i(x, yy, 1, 4), b)
			img.fill_rect(Rect2i(26, 54, 44, 3), cor.darkened(0.2))
			img.fill_rect(Rect2i(26, 64, 44, 3), cor.darkened(0.2))
		"gente":
			_circulo(img, Vector2(36, 38), 10, b)
			_circulo(img, Vector2(62, 38), 10, b)
			_circulo(img, Vector2(36, 72), 18, b)
			_circulo(img, Vector2(62, 72), 18, b)
			img.fill_rect(Rect2i(0, 76, n, 20), Color(0, 0, 0, 0))
			_cantos(img, cor, r)
		"moeda":
			_circulo(img, Vector2(48, 48), 26, b)
			_circulo(img, Vector2(48, 48), 19, cor.lightened(0.15))
			img.fill_rect(Rect2i(45, 34, 6, 28), b)
			img.fill_rect(Rect2i(38, 38, 20, 5), b)
			img.fill_rect(Rect2i(38, 53, 20, 5), b)
		"globo":
			_circulo(img, Vector2(48, 48), 27, b)
			_circulo(img, Vector2(48, 48), 22, cor.lightened(0.1))
			img.fill_rect(Rect2i(46, 22, 4, 52), b)
			img.fill_rect(Rect2i(22, 46, 52, 4), b)
			for y in range(26, 71):
				var dx2 := int(11.0 * sqrt(maxf(0.0, 1.0 - pow((y - 48.0) / 22.0, 2))))
				img.fill_rect(Rect2i(48 - dx2 - 2, y, 3, 1), b)
				img.fill_rect(Rect2i(48 + dx2, y, 3, 1), b)
		"casa":
			for y in range(22, 46):
				img.fill_rect(Rect2i(48 - (y - 20), y, (y - 20) * 2, 1), b)
			img.fill_rect(Rect2i(30, 46, 36, 28), b)
			img.fill_rect(Rect2i(42, 54, 12, 20), cor.darkened(0.2))
		"rede":
			img.fill_rect(Rect2i(45, 34, 6, 16), b)
			img.fill_rect(Rect2i(26, 48, 44, 6), b)
			for px in [26, 45, 64]:
				img.fill_rect(Rect2i(px, 50, 6, 10), b)
			img.fill_rect(Rect2i(36, 18, 24, 20), b)
			for px in [18, 39, 60]:
				img.fill_rect(Rect2i(px, 58, 18, 16), b)
		"varal":  # a corda e três folhas penduradas
			img.fill_rect(Rect2i(8, 28, 80, 4), b)
			for f: Array in [[15, 30, 18, 26], [39, 30, 18, 36], [63, 30, 18, 22]]:
				img.fill_rect(Rect2i(f[0], f[1], f[2], f[3]), b)
				img.fill_rect(Rect2i(f[0] + 7, f[1] - 7, 4, 13), Color("#FFC83D"))
				img.fill_rect(Rect2i(f[0] + 4, f[1] + 11, 10, 3), cor)
		"controle":
			_circulo(img, Vector2(32, 52), 16, b)
			_circulo(img, Vector2(64, 52), 16, b)
			img.fill_rect(Rect2i(30, 36, 36, 26), b)
			img.fill_rect(Rect2i(24, 48, 16, 5), cor)
			img.fill_rect(Rect2i(30, 42, 5, 17), cor)
			_circulo(img, Vector2(62, 54), 4, Color("#FF4FA3"))
			_circulo(img, Vector2(68, 46), 4, Color("#35E0E6"))
	var tex := ImageTexture.create_from_image(img)
	_icones_feitos[id] = tex
	return tex


static func _circulo(img: Image, c: Vector2, raio: float, cor: Color) -> void:
	for y in range(int(c.y - raio), int(c.y + raio) + 1):
		for x in range(int(c.x - raio), int(c.x + raio) + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x, y).distance_to(c) <= raio:
				img.set_pixel(x, y, cor)


## Depois de desenhar por cima, recompõe a parte de baixo do quadradinho arredondado.
static func _cantos(img: Image, cor: Color, r: float) -> void:
	var n := img.get_width()
	for y in range(76, n):
		for x in n:
			var dx := maxf(maxf(r - x, x - (n - 1 - r)), 0.0)
			var dy := maxf(maxf(r - y, y - (n - 1 - r)), 0.0)
			if Vector2(dx, dy).length() <= r and img.get_pixel(x, y).a < 0.5:
				img.set_pixel(x, y, cor.lightened(0.12 * (1.0 - float(y) / n)))

## Papel de parede: o da Marin, ou um degradê pêssego→lilás com morrinhos e a marquinha da loja.
class _PapelParede:
	extends Control
	var tex: Texture2D = load(TelaComputador.PASTA_PC % "papel_parede") if ResourceLoader.exists(TelaComputador.PASTA_PC % "papel_parede") else null

	func _draw() -> void:
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
			return
		var cima := Color("#F7C6A3")
		var baixo := Color("#B9A3D9")
		var faixas := 40
		for i in faixas:
			draw_rect(Rect2(0, size.y * i / faixas, size.x, size.y / faixas + 1), cima.lerp(baixo, float(i) / faixas))
		draw_circle(Vector2(size.x * 0.78, size.y * 0.32), 80.0, Color("#FFE7B0", 0.9))
		draw_circle(Vector2(size.x * 0.25, size.y * 1.25), size.y * 0.55, Color("#9CC97A", 0.85))
		draw_circle(Vector2(size.x * 0.75, size.y * 1.35), size.y * 0.62, Color("#86B868", 0.9))
		var fonte := Tema.fonte(true)
		draw_string(fonte, Vector2(size.x * 0.5 - 220, size.y * 0.58), Dados.t("pc_papel_titulo"), HORIZONTAL_ALIGNMENT_CENTER, 440, 44, Color(1, 1, 1, 0.75))


## Vidro de tubo por cima de tudo: linhas de varredura bem leves e cantos escurecidos.
class _VidroCRT:
	extends Control

	func _draw() -> void:
		var y := 0.0
		while y < size.y:
			draw_rect(Rect2(0, y, size.x, 1), Color(0, 0, 0, 0.05))
			y += 3.0
		for i in 6:
			var m := 6.0 + i * 7.0
			draw_rect(Rect2(Vector2(m, m) * 0.0, size), Color(0, 0, 0, 0.0), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.18), false, 18.0)
