class_name TelaMapa
extends TelaBase
## O mapa da cidade, grande: abre com M, tocando no minimapa, pela pausa ou falando com o entregador.
## À esquerda o mapa (VistaMapa: arrasta, aproxima, toca). À direita, o que se tocou, com "Me leva lá", e a lista dos
## lugares da categoria, do mais perto pro mais longe. A rota de verdade é do Guia: esta tela só escolhe.

const LADO := 300.0

static var filtro := ""

var vista: VistaMapa
var _ficha: VBoxContainer
var _lista: VBoxContainer
var _fichas_topo: HBoxContainer
var _legenda: Control
var _nada: Label


static func abrir(p_loja: Loja, ref := "") -> TelaMapa:
	var t := TelaMapa.new()
	t.loja = p_loja
	p_loja.get_tree().paused = true  # olhar o mapa não gasta o dia nem deixa a moto andando sozinha
	p_loja.abrir_tela(t)
	if ref != "":
		var l := LugaresMapa.achar(ref, p_loja)
		if not l.is_empty():
			t.vista.marcar(l)
			t.vista.ir_para(MapaCidade.para_o_mapa(l["pos"], p_loja), 2.0, false)
	return t


func montar() -> void:
	titulo.text = Dados.t("mapa_titulo")
	Tema.letra(titulo, 28)
	conteudo.add_theme_constant_override("separation", 8)
	Visuais.tocar("mapa_abrir")
	var tela := get_viewport_rect().size
	var corpo := Vector2(clampf(tela.x - 110.0, 900.0, 1500.0), clampf(tela.y - 190.0, 440.0, 900.0))
	_fichas_topo = AppKit.linha(conteudo, 6)
	_fichas_topo.name = "Filtros"
	_fichas_topo.alignment = BoxContainer.ALIGNMENT_CENTER
	var h := AppKit.linha(conteudo, 12)
	var moldura := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Tema.BORDA
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(3)
	moldura.add_theme_stylebox_override("panel", sb)
	h.add_child(moldura)
	vista = VistaMapa.new()
	vista.loja = loja
	vista.filtro = filtro
	vista.custom_minimum_size = Vector2(corpo.x - LADO - 12.0, corpo.y)
	vista.size = vista.custom_minimum_size
	moldura.add_child(vista)
	vista.escolheu.connect(func(_l: Dictionary): _mostrar_ficha())
	_botoes()
	var lado := AppKit.coluna(h, 8, false)
	lado.custom_minimum_size = Vector2(LADO, corpo.y)
	_ficha = AppKit.coluna(lado, 6, false)
	_ficha.name = "Ficha"
	_lista = AppKit.rolagem(lado)
	_lista.name = "Lista"
	_filtros()
	_abrir_vista()
	_mostrar_ficha()
	_mostrar_lista()


## Começa em quem joga; com destino, com os dois na tela.
func _abrir_vista() -> void:
	vista.ver_tudo()
	if loja == null or not is_instance_valid(loja.jogador):
		return
	var eu := MapaCidade.para_o_mapa(loja.jogador.global_position, loja)
	var d: Dictionary = loja.guia.destino if is_instance_valid(loja.guia) else {}
	if d.is_empty():
		vista.ir_para(eu, 1.35, false)
		return
	vista.marcado = d
	vista.enquadrar([eu, MapaCidade.para_o_mapa(d["pos"], loja)])


func _botoes() -> void:
	var col := VBoxContainer.new()
	col.name = "Zoom"
	col.add_theme_constant_override("separation", 8)
	vista.add_child(col)
	for b: Array in [["Mais", "aumentar", func(): vista.zoom(1.6)], ["Menos", "diminuir", func(): vista.zoom(1.0 / 1.6)], ["Eu", "pino_missao_visita", centrar_em_mim], ["Tudo", "obra_ver_tudo", func(): vista.ver_tudo()]]:
		var bt := Tema.botao_icone(b[1], b[2], 64.0)
		bt.name = b[0]
		bt.tooltip_text = Dados.t("mapa_bt_" + str(b[0]).to_lower())
		bt.focus_mode = Control.FOCUS_NONE
		col.add_child(bt)
	for par: Array in [["Mais", "+"], ["Menos", "−"]]:
		var bt := col.get_node(par[0]) as Button
		bt.icon = null
		bt.text = par[1]
		Tema.letra(bt, 38)
	(col.get_node("Eu") as Button).icon = PinoMapa.fazer("m_frente", PintorMapa.COR_EU, false)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	var leg := Tema.botao_icone("info", _alternar_legenda, 56.0)
	leg.name = "BotaoLegenda"
	leg.focus_mode = Control.FOCUS_NONE
	leg.tooltip_text = Dados.t("mapa_bt_legenda")
	vista.add_child(leg)
	leg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)


func centrar_em_mim() -> void:
	vista.ir_para(MapaCidade.para_o_mapa(loja.jogador.global_position, loja), maxf(vista.p.escala, 1.8))


# --- Filtros e lista --------------------------------------------------------------------------------

func _filtros() -> void:
	for c in _fichas_topo.get_children():
		_fichas_topo.remove_child(c)
		c.queue_free()
	for cat: String in [""] + LugaresMapa.CATEGORIAS:
		var b := AppKit.botao(_fichas_topo, Dados.t("mapa_cat_" + (cat if cat != "" else "tudo")), func(): filtrar(cat),
			(LugaresMapa.CORES[cat] if cat != "" else Tema.DESTAQUE) if cat == filtro else Tema.CREME, Vector2(0, 48), 15)
		b.name = "Filtro_" + (cat if cat != "" else "tudo")
		b.focus_mode = Control.FOCUS_NONE
		if cat != "":
			b.icon = PinoMapa.fazer(LugaresMapa.ICONE_CAT[cat], LugaresMapa.CORES[cat], false)
			b.add_theme_constant_override("icon_max_width", 26)
			b.add_theme_constant_override("h_separation", 5)


func filtrar(cat: String) -> void:
	filtro = cat
	vista.filtro = cat
	_filtros()
	_mostrar_lista()


func _mostrar_lista() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	if loja == null:
		return
	var d := loja.delivery
	if d != null and filtro == "":
		if d.pode_assumir():
			AppKit.botao(_lista, Dados.t("rota_aceitar"), func():
				d.assumir()
				fechar(), Tema.SUCESSO.darkened(0.15), Vector2(0, 54), 17).name = "AssumirEntrega"
		elif d.pessoal.get("estado") == "rua":
			var e := d.pessoal
			var rodou := float(e["rodou"])
			var prazo := Delivery.prazo(e) - (float(e["saiu"]) - float(e["criado"])) - rodou
			_lista.add_child(AppKit.paragrafo(Dados.t("rota_estado", {"e": e["endereco"]["nome"], "s": ceili(prazo), "p": roundi(Delivery.frescor(rodou) * 100.0)}), 17))
			AppKit.botao(_lista, Dados.t("rota_voltar"), func():
				d.seguir_pessoal()
				fechar(), Tema.SUCESSO.darkened(0.15), Vector2(0, 54), 17)
		elif not d.pessoal.is_empty():
			_lista.add_child(AppKit.paragrafo(Dados.t("rota_cozinha", {"n": d.pessoal["pedido"].numero}), 17))
	var eu := loja.jogador.global_position
	var lista := vista.lugares.filter(func(l: Dictionary) -> bool: return l["cat"] == filtro if filtro != "" else int(l["peso"]) >= 2)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return eu.distance_squared_to(a["pos"]) < eu.distance_squared_to(b["pos"]))
	if lista.is_empty():
		_lista.add_child(AppKit.paragrafo(Dados.t("mapa_lista_vazia"), 17, Tema.fraco(0.75)))
	for l: Dictionary in lista.slice(0, 40):
		var b := AppKit.botao(_lista, "", func():
			vista.marcar(l)
			vista.ir_para(MapaCidade.para_o_mapa(l["pos"], loja), maxf(vista.p.escala, 1.8)), Tema.CREME, Vector2(LADO - 18.0, 58))
		b.name = "Lugar_" + str(l["ref"]).validate_node_name()
		b.clip_contents = true
		_linha_de_lugar(b, l, eu.distance_to(l["pos"]))


func _linha_de_lugar(b: Button, l: Dictionary, metros: float) -> void:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var ic := TextureRect.new()
	ic.texture = PinoMapa.bola(l)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ic.custom_minimum_size = Vector2(34, 34)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var v := AppKit.coluna(h, 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for par: Array in [[l["nome"], 17, Tema.TEXTO], [l["sub"], 14, Tema.fraco(0.75)]]:
		if str(par[0]) == "":
			continue
		var r := AppKit.rot(str(par[0]), par[1], par[2])
		r.clip_text = true
		r.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)
	var d := AppKit.rot(Guia.distancia_curta(metros), 15, Color(l["cor"]).darkened(0.25))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(d)


# --- O que se tocou -----------------------------------------------------------------------------------

func _mostrar_ficha() -> void:
	for c in _ficha.get_children():
		_ficha.remove_child(c)
		c.queue_free()
	if loja == null or not is_instance_valid(loja.guia):
		return
	var guia := loja.guia
	var l := vista.marcado
	if l.is_empty():
		_ficha.add_child(AppKit.paragrafo(Dados.t("mapa_toque"), 17, Tema.fraco(0.8)))
		return
	var c := AppKit.cartao(_ficha, Tema.LANCHONETE_CREME, 12)
	var nome := AppKit.paragrafo(str(l["nome"]), 22, Color(l["cor"]).darkened(0.2))
	nome.name = "Nome"
	c.add_child(nome)
	var linhas := [str(l["sub"]), LugaresMapa.endereco(l, loja)]
	for s: String in linhas:
		if s != "" and not (s == linhas[0] and linhas[1].contains(s)):
			c.add_child(AppKit.paragrafo(s, 15, Tema.fraco(0.8)))
	var e_destino: bool = guia.destino.get("ref", "") == l["ref"]
	var m := guia.falta() if e_destino else _metros_ate(l)
	c.add_child(AppKit.rot(Dados.t("mapa_pelo_caminho", {"d": Guia.distancia_curta(m)}) if m > 0.0 else Dados.t("mapa_sem_caminho"), 17))
	if e_destino:
		AppKit.botao(c, Dados.t("mapa_cancelar"), func():
			guia.cancelar()
			_mostrar_ficha(), Tema.CREME, Vector2(0, 50), 18).name = "Cancelar"
	else:
		AppKit.botao(c, Dados.t("mapa_me_leva"), func(): _me_leva(l), Tema.SUCESSO.darkened(0.15), Vector2(0, 56), 20).name = "MeLeva"


func _me_leva(l: Dictionary) -> void:
	loja.guia.definir(str(l["ref"]))
	fechar()


## Quanto dá pelo caminho, sem mudar o destino de ninguém.
func _metros_ate(l: Dictionary) -> float:
	var r := RuasCidade.rota(MapaCidade.para_o_mapa(loja.guia._eu(), loja), MapaCidade.para_o_mapa(l["pos"], loja), Guia.lotes_no_mapa(loja))
	return float(r["m"]) if not r.is_empty() else 0.0


# --- Legenda ---------------------------------------------------------------------------------------------

func _alternar_legenda() -> void:
	if is_instance_valid(_legenda):
		_legenda.queue_free()
		_legenda = null
		return
	var p := PanelContainer.new()
	p.name = "Legenda"
	p.add_theme_stylebox_override("panel", Tema.cartao(12))
	_legenda = p
	vista.add_child(p)
	var v := AppKit.coluna(p, 5, false)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 5)
	v.add_child(g)
	for cat: String in LugaresMapa.CATEGORIAS:
		_item(g, PinoMapa.fazer(LugaresMapa.ICONE_CAT[cat], LugaresMapa.CORES[cat], false), Dados.t("mapa_leg_" + cat))
	_item(g, PinoMapa.fazer("moto", Color("#1F6FB5"), false), Dados.t("mapa_moto"))
	_item(g, PinoMapa.fazer("ponto", LugaresMapa.CORES["ponto"], false), Dados.t("mapa_ponto"))
	var cores := GridContainer.new()
	cores.columns = 2
	cores.add_theme_constant_override("h_separation", 16)
	v.add_child(cores)
	for par: Array in [["#F2BE8E", "casas"], ["#E4A67C", "predios"], ["#F08A5D", "comercio"], ["#E8C36A", "mansoes"]]:
		var q := ColorRect.new()
		q.color = Color(par[0])
		_item(cores, null, Dados.t("mapa_leg_" + str(par[1])), q)
	var t := AppKit.paragrafo(Dados.t("mapa_legenda"), 14, Tema.fraco(0.8))
	t.custom_minimum_size.x = 380
	v.add_child(t)
	var h := AppKit.linha(v, 8)
	_liga(h, "setas", "mapa_bt_setas", true)
	_liga(h, "norte", "mapa_bt_norte", false)
	p.reset_size()
	p.position = Vector2(10, vista.size.y - p.get_combined_minimum_size().y - 76.0)


## Liga e desliga uma preferência do guia. `certo` = o valor que acende o botão.
func _liga(pai: Control, chave: String, texto: String, certo: bool) -> void:
	var b := AppKit.botao(pai, Dados.t(texto), func(): pass, Tema.CREME, Vector2(0, 46), 14)
	b.name = "Liga_" + chave
	var pintar := func(): Tema.pintar_botao(b, Tema.SUCESSO.darkened(0.15) if bool(Guia.estado()[chave]) == certo else Tema.CREME)
	pintar.call()
	b.pressed.connect(func():
		Guia.estado()[chave] = not bool(Guia.estado()[chave])
		pintar.call())


func _item(pai: Control, tex: Texture2D, texto: String, quadro: Control = null) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pai.add_child(h)
	if quadro == null:
		quadro = TextureRect.new()
		(quadro as TextureRect).texture = tex
		(quadro as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		quadro.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quadro.custom_minimum_size = Vector2(26, 26) if tex != null else Vector2(26, 16)
	quadro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(quadro)
	h.add_child(AppKit.rot(texto, 15))


## Onde um ponto do mundo está no mapa agora (px do quadro).
func no_mapa(p: Vector3) -> Vector2:
	return vista.p.na_tela(MapaCidade.para_o_mapa(p, loja))


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("mapa") or ev.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()
