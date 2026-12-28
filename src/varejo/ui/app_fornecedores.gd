class_name AppFornecedores
extends RefCounted
## Compra de mercadoria: escolher o fornecedor, pechinchar, montar o carrinho por grade e acompanhar o que está a caminho.
## "Sugestão" monta o carrinho com o que vai faltar nos próximos dias.

static var forn := ""
static var setor := ""
static var carrinhos: Dictionary = {}  # fornecedor -> {chave: n}
static var _loja := ""  # de quem são os carrinhos
static var _rng := RandomNumberGenerator.new()


static func carrinho(f: String) -> Dictionary:
	return carrinhos.get_or_add(f, {})


## `n` unidades espalhadas pelas cores e tamanhos que mais faltam.
static func por_no_carrinho(f: String, id: String, n: int) -> void:
	var c := carrinho(f)
	for k: String in Fornecedores.grade_de_compra(id, n):
		c[k] = int(c.get(k, 0)) + 1


static func no_carrinho(f: String, id: String) -> int:
	var n := 0
	for k: String in carrinho(f):
		if Mercadoria.abrir(k)[0] == id:
			n += int(carrinho(f)[k])
	return n


static func tirar_do_carrinho(f: String, id: String) -> void:
	for k: String in carrinho(f).keys():
		if Mercadoria.abrir(k)[0] == id:
			carrinho(f).erase(k)


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	_rng.randomize()
	AppVarejo.montar(pc, area, "fornecedores", func():
		if _loja != AppVarejo.escolhida():
			_loja = AppVarejo.escolhida()
			carrinhos = {}
		_tela(pc, area))


static func _tela(pc: TelaComputador, area: VBoxContainer) -> void:
	var ids: Array = Fornecedores.todos().keys()
	if not ids.has(forn):
		forn = str(ids[0])
	var h := AppKit.linha(area, 12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# --- quem vende
	var esq := AppKit.rolagem(h)
	(esq.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	(esq.get_parent() as Control).custom_minimum_size.x = 330
	AppKit.botao(esq, Dados.t("vfor_sugestao"), AppVarejo.fazer(pc, "fornecedores", _sugerir), Tema.SUCESSO, Vector2(310, 56), 18).name = "Sugestao"
	for id: String in ids:
		var f := Fornecedores.de(id)
		var livre := Fornecedores.liberado(id)
		var b := AppKit.botao(esq, "", func():
			forn = id
			pc._mostrar_aba("fornecedores"), Color(str(f["cor"])).lightened(0.55) if id == forn else Tema.CREME, Vector2(310, 92))
		b.name = "Forn_" + id
		b.disabled = not livre
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		b.add_child(v)
		v.add_child(AppKit.rot(str(f["nome"]), 19, Color(str(f["cor"])).darkened(0.25)))
		if livre:
			var n := 0
			for k in carrinho(id):
				n += int(carrinho(id)[k])
			v.add_child(AppKit.rot("★".repeat(Fornecedores.estrelas(id)) + "☆".repeat(5 - Fornecedores.estrelas(id)) + ("   🛒 %d" % n if n > 0 else ""), 16, Color("#C98A00")))
			v.add_child(AppKit.rot(Dados.t("vfor_ficha", {"d": int(f["prazo"]), "f": int(f["frete"]), "m": int(f["minimo"])}), 14, Tema.fraco(0.8)))
		else:
			v.add_child(AppKit.rot(Dados.t("vset_nivel", {"n": Jogo.na_loja(Fornecedores.nivel(id))}), 16, Tema.fraco(0.8)))
	# --- a vitrine dele
	var meio := AppKit.coluna(h, 8)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var topo := AppKit.linha(meio, 8)
	topo.add_child(AppKit.paragrafo(Dados.t("forn_desc_" + forn), 17, Tema.fraco(0.85)))
	if not Fornecedores.liberado(forn):
		return
	_pechincha(pc, topo)
	AppVarejo.filtro_setor(meio, setor, func(s):
		setor = s
		pc._mostrar_aba("fornecedores"))
	var rol := AppKit.rolagem(meio)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	rol.add_child(g)
	var lista := Mercadoria.produtos().filter(func(id): return Fornecedores.vende(forn, id) and (setor == "" or str(Mercadoria.produto(id)["setor"]) == setor))
	lista.sort_custom(func(a, b): return Mercadoria.total(a) - Mercadoria.vendas_por_dia(a) * 3.0 < Mercadoria.total(b) - Mercadoria.vendas_por_dia(b) * 3.0)
	for id: String in lista:
		_linha_produto(pc, g, id)
	if lista.is_empty():
		rol.add_child(AppKit.paragrafo(Dados.t("vfor_nada_aqui"), 19, Tema.fraco(0.8)))
	_rodape(pc, meio)


static func _pechincha(pc: TelaComputador, pai: Control) -> void:
	if Fornecedores.ja_pechinchou(forn):
		AppVarejo.selo(pai, Dados.t("vfor_desconto", {"n": roundi(Fornecedores.desconto(forn) * 100.0)}), AppKit.VERDE, 17)
		return
	var h := AppKit.linha(pai, 6)
	h.add_child(AppKit.rot(Dados.t("vfor_pechinchar"), 17))
	for p in [0.03, 0.06, 0.1, 0.15]:
		AppKit.botao(h, "−%d%%" % roundi(p * 100.0), AppVarejo.fazer(pc, "fornecedores", func():
			var foi := Fornecedores.pechinchar(forn, p, _rng)
			if foi > 0.0:
				Progressao.ganhar("pechincha")
			Eventos.avisar(Dados.t("vfor_topou", {"n": roundi(foi * 100.0)}) if foi > 0.0 else Dados.t("vfor_recusou"), "bom" if foi > 0.0 else "ruim")), Tema.CREME, Vector2(72, 44), 17).name = "Pechincha_%d" % roundi(p * 100.0)


static func _linha_produto(pc: TelaComputador, pai: Control, id: String) -> void:
	var c := AppKit.cartao(pai, Tema.LANCHONETE_CREME, 8)
	c.custom_minimum_size.x = 440
	var h := AppKit.linha(c, 8)
	h.add_child(FotoProduto.criar(id, 0, 84))
	var d := AppKit.coluna(h, 1)
	var n := AppKit.paragrafo(Mercadoria.nome(id), 17, Tema.DESTAQUE)
	n.max_lines_visible = 1
	d.add_child(n)
	var lote := Mercadoria.lote(id)
	var custa := Fornecedores.preco(forn, id)
	d.add_child(AppKit.paragrafo(Dados.t("vfor_lote" if lote > 1 else "vfor_preco", {"n": lote, "l": Dados.reais(custa * lote), "c": Dados.reais(custa), "v": Dados.reais(Mercadoria.preco(id))}), 15))
	var hs := HFlowContainer.new()
	hs.add_theme_constant_override("h_separation", 6)
	d.add_child(hs)
	hs.add_child(AppKit.rot(Dados.t("vfor_tenho", {"n": Mercadoria.total(id), "g": "%.1f" % Mercadoria.vendas_por_dia(id)}), 14, Tema.fraco(0.8)))
	var s := AppVarejo.situacao(id)
	if not s.is_empty():
		AppVarejo.selo(hs, s[0], s[1], 12)
	var hb := AppKit.linha(d, 6)
	var tem := no_carrinho(forn, id)
	for vezes in [1, 2, 3]:
		var q: int = lote * vezes
		AppKit.botao(hb, "+%d" % q, AppVarejo.fazer(pc, "fornecedores", func(): por_no_carrinho(forn, id, q)), Tema.CREME, Vector2(56, 40), 17).name = "Mais_%s_%d" % [id, q]
	if tem > 0:
		hb.add_child(AppKit.rot("🛒 %d" % tem, 18, AppKit.VERDE))
		AppKit.botao(hb, "✕", AppVarejo.fazer(pc, "fornecedores", func(): tirar_do_carrinho(forn, id)), Tema.CREME, Vector2(44, 40), 17)


static func _rodape(pc: TelaComputador, pai: Control) -> void:
	var c := AppKit.cartao(pai, Color("#E3F0DC"), 10)
	var h := AppKit.linha(c, 12)
	var itens := carrinho(forn)
	var n := 0
	for k in itens:
		n += int(itens[k])
	var m := Fornecedores.motivo(forn, itens)
	var txt := AppKit.paragrafo(Dados.t("vfor_total", {"n": n, "s": Dados.reais(Fornecedores.subtotal(forn, itens)), "f": int(Fornecedores.de(forn)["frete"]), "v": Dados.reais(Fornecedores.conta(forn, itens))}), 18)
	h.add_child(txt)
	if m != "" and m != "forn_vazio":
		h.add_child(AppKit.rot(Dados.t(m), 17, AppKit.VERMELHO))
	var b := AppKit.botao(h, Dados.t("vfor_pedir"), AppVarejo.fazer(pc, "fornecedores", func():
		if Fornecedores.pedir(forn, itens):
			carrinhos.erase(forn)
			Visuais.tocar("contratou")
			Eventos.avisar(Dados.t("vfor_pediu", {"n": int(Fornecedores.de(forn)["prazo"])}), "bom")), Tema.SUCESSO, Vector2(210, 54), 20)
	b.name = "Pedir"
	b.disabled = m != ""
	var ped: Array = Mercadoria.estado()["pedidos"]
	if not ped.is_empty():
		c.add_child(AppKit.paragrafo("🚚 " + "   ".join(ped.map(func(p): return Dados.t("vfor_a_caminho", {"forn": Fornecedores.de(p["forn"]).get("nome", ""), "n": Mercadoria.volume(p["itens"]), "d": maxi(int(p["dia"]) - Jogo.dia, 0)}))), 15, Tema.fraco(0.85)))


static func _sugerir() -> void:
	carrinhos = {}
	var s := Fornecedores.sugestao(3.0, maxf(Jogo.dinheiro * 0.7, 0.0))
	for f: String in s:
		carrinhos[f] = s[f].duplicate()
	if s.is_empty():
		Eventos.avisar(Dados.t("vfor_nada_falta"), "bom")
	else:
		forn = str(s.keys()[0])
		setor = ""
