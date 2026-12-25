class_name AppImoveis
extends RefCounted
## Casa Nova Imóveis: a cidade vista de cima com um pino em cada lote, a lista filtrada por bairro e a ficha do
## escolhido (PainelImovel, a mesma da placa no terreno).

const MAPA := Vector2(560, 506)

static var filtro := "todos"
static var escolhido := ""


static func lista() -> Array:
	var ids := Imperio.terrenos().keys().filter(func(i): return filtro == "todos" or (filtro == "meus" and Imperio.situacao(i) != "livre") or str(Imperio.terreno(i)["bairro"]) == filtro)
	ids.sort_custom(func(a, b): return float(Imperio.terreno(a)["preco"]) < float(Imperio.terreno(b)["preco"]))
	return ids


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	var refazer := func(): pc._mostrar_aba("imoveis")
	var ids := lista()
	if not ids.has(escolhido):
		escolhido = "" if ids.is_empty() else ids[0]
	var topo := HFlowContainer.new()
	topo.add_theme_constant_override("h_separation", 6)
	area.add_child(topo)
	var bairros := {}
	for i in Imperio.terrenos():
		bairros[str(Imperio.terreno(i)["bairro"])] = true
	for f in ["todos", "meus"] + bairros.keys():
		AppKit.botao(topo, Dados.t("imovel_filtro_" + f) if f in ["todos", "meus"] else Dados.t("bairro_" + f), func():
			filtro = f
			refazer.call(), PainelImovel.COR if f == filtro else Tema.CREME, Vector2(96, 42), 16)
	var corpo := AppKit.linha(area, 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(_mapa(pc.loja, ids, refazer))
	var meio := AppKit.rolagem(corpo)
	meio.get_parent().custom_minimum_size.x = 230
	meio.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for i in ids:
		var t := Imperio.terreno(i)
		var b := AppKit.botao(meio, "%s\n%s" % [Imperio.nome_terreno(i), "R$ " + Dados.reais(float(t["preco"])) if Imperio.situacao(i) == "livre" else Dados.t("imovel_sit_" + Imperio.situacao(i))], func():
			escolhido = i
			refazer.call(), PainelImovel.COR if i == escolhido else Tema.CREME, Vector2(214, 62), 15)
		b.name = "Lote_" + i
		b.clip_text = true
	var ficha := AppKit.rolagem(corpo)
	ficha.name = "Ficha"
	if escolhido == "":
		ficha.add_child(AppKit.paragrafo(Dados.t("imovel_nenhum"), 20))
	else:
		PainelImovel.montar(ficha, escolhido, pc.loja, refazer)


static func _mapa(loja: Loja, ids: Array, refazer: Callable) -> Control:
	var c := Control.new()
	c.name = "Mapa"
	var tam := MAPA * (1.0 if Acesso.escala_texto <= 1.0 else 0.9)  # letra maior: a ficha do lado precisa do lugar
	c.custom_minimum_size = tam
	c.clip_contents = true
	c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var fundo := ColorRect.new()
	fundo.color = Color("#CDE7B0")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(fundo)
	if loja == null or loja.cidade == null:
		return c
	var foto := TelaMapa.fotografar(loja, tam)
	c.add_child(foto)
	var img := TextureRect.new()
	img.texture = foto.get_texture()
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(img)
	var marcas: Dictionary = loja.cidade.marcadores
	var cores := {"livre": Color("#E4572E"), "meu": Color("#2E8B80"), "obra": Color("#F2B632"), "filial": AppRede.COR}
	var pinos := Control.new()
	pinos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pinos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pinos)
	pinos.draw.connect(func():
		var eu := TelaMapa.ponto_no_mapa(loja.jogador.global_position, tam)
		pinos.draw_circle(eu, 9, Color.WHITE)
		pinos.draw_circle(eu, 6, Color("#3D8FC4")))
	for i in ids:
		if not marcas.has(i):
			continue
		var p := TelaMapa.ponto_no_mapa(marcas[i]["pos"], tam)
		var b := Button.new()
		b.name = "Pino_" + i
		b.flat = true
		b.size = Vector2(44, 44)
		b.position = p - Vector2(22, 34)
		b.tooltip_text = Imperio.nome_terreno(i)
		b.pressed.connect(func():
			escolhido = i
			refazer.call())
		var meu: bool = i == escolhido
		b.draw.connect(func():
			var r := 13.0 if meu else 9.0
			var cor: Color = cores[Imperio.situacao(i)]
			var ponta := Vector2(22, 34)
			b.draw_colored_polygon([ponta, ponta + Vector2(-r * 0.75, -r * 1.35), ponta + Vector2(r * 0.75, -r * 1.35)], Color.WHITE)
			b.draw_circle(ponta + Vector2(0, -r * 1.9), r + 2.5, Color.WHITE)
			b.draw_circle(ponta + Vector2(0, -r * 1.9), r, cor)
			b.draw_circle(ponta + Vector2(0, -r * 1.9), r * 0.38, Color.WHITE))
		c.add_child(b)
	return c
