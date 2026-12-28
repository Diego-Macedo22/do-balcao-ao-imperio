class_name AppMercadoria
extends RefCounted
## Catálogo e estoque da loja: cada produto com foto, ficha, grade de cor × tamanho, preço, margem e giro. A aba Setores
## abre modalidades novas (futebol e corrida vêm com a loja).

static var setor := ""
static var categoria := ""
static var ordem := "giro"
static var produto := ""
static var cor := 0

## "" (tudo) e as categorias dos tipos que este ramo vende, na ordem do catálogo.
static func categorias() -> Array:
	var r := [""]
	for t: Dictionary in Mercadoria.dados().get("tipos", {}).values():
		if not r.has(t["categoria"]):
			r.append(t["categoria"])
	return r


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	AppVarejo.montar(pc, area, "mercadoria", func(): _catalogo(pc, area))


static func _catalogo(pc: TelaComputador, area: VBoxContainer) -> void:
	var de_novo := func(): pc._mostrar_aba("mercadoria")
	if setor != "" and not Mercadoria.setor_aberto(setor):
		setor = ""
	AppVarejo.filtro_setor(area, setor, func(s):
		setor = s
		de_novo.call())
	var topo := AppKit.linha(area, 8)
	AppKit.escolha(topo, categorias().map(func(c): return [c, Dados.t("vapp_tudo" if c == "" else "vcat_" + c)]), categoria, Color("#F2C04A"), func(c):
		categoria = c
		de_novo.call(), 100)
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(vao)
	topo.add_child(AppKit.rot(Dados.t("vapp_ocupado", {"n": Mercadoria.ocupado(), "t": Mercadoria.capacidade(), "v": Dados.reais(Mercadoria.valor_do_estoque())}), 17, Tema.fraco(0.85)))
	AppKit.escolha(area, [["giro", Dados.t("vord_giro")], ["pouco", Dados.t("vord_pouco")], ["margem", Dados.t("vord_margem")], ["preco", Dados.t("vord_preco")]], ordem, Color("#9FD0F5"), func(o):
		ordem = o
		de_novo.call(), 140)
	var ids := Mercadoria.produtos().filter(func(id):
		return (setor == "" or str(Mercadoria.produto(id)["setor"]) == setor) and (categoria == "" or str(Mercadoria.tipo(id).get("categoria", "")) == categoria))
	var nota := {}
	for id: String in ids:
		match ordem:
			"giro": nota[id] = Mercadoria.vendas_por_dia(id) + minf(Mercadoria.total(id), 5) * 0.001
			"pouco": nota[id] = -Mercadoria.total(id) + Mercadoria.vendas_por_dia(id) * 4.0 + int(Mercadoria.estado()["faltas"].get(id, 0)) * 3.0
			"margem": nota[id] = Mercadoria.margem(id)
			_: nota[id] = Mercadoria.preco(id)
	ids.sort_custom(func(a, b): return nota[a] > nota[b])
	if not ids.has(produto):
		produto = str(ids[0]) if not ids.is_empty() else ""
		cor = 0
	var h := AppKit.linha(area, 12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rol := AppKit.rolagem(h)
	var g := GridContainer.new()
	g.columns = 4 if Acesso.escala_texto <= 1.0 else 3  # letra maior: a ficha do lado precisa do lugar
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	rol.add_child(g)
	for id: String in ids:
		AppVarejo.cartao_produto(g, id, "R$ %s · %d" % [Dados.reais(Mercadoria.preco(id)), Mercadoria.total(id)], id == produto, func():
			produto = id
			cor = 0
			de_novo.call())
	if produto != "":
		var lado := AppKit.coluna(h, 6, false)
		lado.custom_minimum_size.x = 500
		_ficha(pc, lado, produto)


static func _ficha(pc: TelaComputador, pai: Control, id: String) -> void:
	var p := Mercadoria.produto(id)
	var c := AppKit.cartao(AppKit.rolagem(pai))
	c.name = "Ficha"
	var topo := AppKit.linha(c, 12)
	topo.add_child(FotoProduto.criar(id, cor, 170))
	var d := AppKit.coluna(topo, 3)
	d.add_child(AppKit.paragrafo(Mercadoria.nome(id), 24, Tema.DESTAQUE))
	var marca := Mercadoria.marca(id)
	var hm := AppKit.linha(d, 6)
	AppVarejo.selo(hm, str(marca.get("nome", "")), Color(str(marca.get("cor", "#444444"))), 15)
	AppVarejo.selo(hm, Dados.t("setor_" + str(p["setor"])), Color(str(Mercadoria.setor(p["setor"]).get("cor", "#444444"))), 15)
	d.add_child(AppKit.paragrafo(Mercadoria.descricao(id), 16, Tema.fraco(0.85)))
	d.add_child(AppKit.paragrafo("%s · %s · %s" % [Dados.t("vqual_%d" % int(p.get("qual", 1))), Dados.t("vpublico_" + str(p.get("publico", "adulto"))),
		", ".join((p.get("tags", []) as Array).map(func(t): return Dados.t("vtag_" + str(t)).to_lower()))], 15, AppKit.VERDE))
	# cores
	var hc := AppKit.linha(c, 8)
	for k in (p["cores"] as Array).size():
		var par := Mercadoria.cor(id, k)
		var b := AppKit.botao(hc, "", func():
			cor = k
			pc._mostrar_aba("mercadoria"), par[0], Vector2(64, 40))
		b.name = "Cor_%d" % k
		var faixa := ColorRect.new()
		faixa.color = par[1]
		faixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		faixa.offset_left = 8
		faixa.offset_right = -8
		faixa.offset_top = -14
		faixa.offset_bottom = -8
		faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(faixa)
		if k == cor:
			b.text = "✓"
	# grade
	var tams := Mercadoria.tamanhos(id)
	var gr := GridContainer.new()
	gr.columns = mini(tams.size(), 9)
	gr.add_theme_constant_override("h_separation", 5)
	c.add_child(gr)
	var expostos := {}
	for e: Dictionary in Mercadoria.expositores():
		for v: Dictionary in Mercadoria.vagas(e):
			if str(v.get("p", "")) == id and int(v.get("c", 0)) == cor:
				for t in v.get("n", {}):
					expostos[t] = int(expostos.get(t, 0)) + int(v["n"][t])
	for t: String in tams:
		var n := Mercadoria.reserva(Mercadoria.chave(id, cor, t)) + int(expostos.get(t, 0))
		var q := AppKit.cartao(gr, Color("#F6D5CF") if n == 0 else Color("#E3F0DC"), 6)
		q.custom_minimum_size.x = 40
		var a := AppKit.rot(t if t != "U" else "—", 16)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.add_child(a)
		var b := AppKit.rot(str(n), 19, AppKit.VERMELHO if n == 0 else Tema.TEXTO)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.add_child(b)
	AppKit.par(c, Dados.t("vfic_onde"), Dados.t("vfic_onde_v", {"e": Mercadoria.exposto(id), "r": Mercadoria.na_reserva(id)}), Tema.TEXTO, 17)
	AppKit.par(c, Dados.t("vfic_custo"), "R$ " + Dados.reais(Mercadoria.custo(id)), Tema.TEXTO, 17)
	AppKit.par(c, Dados.t("vfic_giro"), Dados.t("vfic_giro_v", {"n": "%.1f" % Mercadoria.vendas_por_dia(id)}), Tema.TEXTO, 17)
	var faltas := int(Mercadoria.estado()["faltas"].get(id, 0))
	if faltas > 0:
		AppKit.par(c, Dados.t("vfic_faltas"), str(faltas), AppKit.VERMELHO, 17)
	if p.has("time"):
		var ht := AppKit.linha(c, 8)
		ht.add_child(AppVarejo.escudo(p["time"], 40))
		ht.add_child(AppKit.rot(Dados.t("vfic_febre", {"n": "%.1f" % Campeonato.febre(p["time"])}), 17))
	# preço: na loja escolhida
	TelaExpositor.controle_preco(c, id, func(): pc._mostrar_aba("mercadoria"))
	for b: Button in c.find_children("*", "Button", true, false):
		if b.name in ["Menos", "Mais", "Oferta"]:  # a conta roda dentro da loja escolhida, não na do jogador
			var antes: Callable = b.pressed.get_connections()[0]["callable"]
			b.pressed.disconnect(antes)
			b.pressed.connect(func(): AppVarejo.dentro(antes))
	var forn := Fornecedores.melhor_fornecedor(id)
	if forn != "":
		AppKit.botao(c, Dados.t("vfic_comprar", {"forn": Fornecedores.de(forn)["nome"], "v": Dados.reais(Fornecedores.preco(forn, id) * Mercadoria.lote(id)), "n": Mercadoria.lote(id)}), func():
			AppFornecedores.forn = forn
			AppFornecedores.setor = str(p["setor"])
			AppFornecedores.por_no_carrinho(forn, id, Mercadoria.lote(id))
			pc._mostrar_aba("fornecedores"), Tema.SUCESSO, Vector2(0, 52), 18).name = "Comprar"


# --- Setores --------------------------------------------------------------------------------------

static func montar_setores(pc: TelaComputador, area: VBoxContainer) -> void:
	AppVarejo.montar(pc, area, "setores", func():
		area.add_child(AppKit.paragrafo(Dados.t("vset_dica"), 18, Tema.fraco(0.85)))
		var rol := AppKit.rolagem(area)
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 10)
		rol.add_child(g)
		for s: String in Mercadoria.dados()["setores"]:
			var inf := Mercadoria.setor(s)
			var c := AppKit.cartao(g, Color(str(inf["cor"])).lightened(0.72))
			c.custom_minimum_size.x = 372
			var h := AppKit.linha(c, 12)
			h.add_child(AppVarejo.icone("setor_" + s, 72))
			var d := AppKit.coluna(h, 2)
			d.add_child(AppKit.rot(Dados.t("setor_" + s), 24, Color(str(inf["cor"])).darkened(0.3)))
			var n: int = Mercadoria.produtos(false).filter(func(id): return str(Mercadoria.produto(id)["setor"]) == s).size()
			d.add_child(AppKit.rot(Dados.t("vset_produtos", {"n": n}), 16, Tema.fraco(0.8)))
			var m := Mercadoria.motivo_setor(s)
			if m == "ja":
				d.add_child(AppKit.rot("✓ " + Dados.t("vset_aberto"), 18, AppKit.VERDE))
			elif m == "nivel":
				d.add_child(AppKit.rot(Dados.t("vset_nivel", {"n": Jogo.na_loja(Mercadoria.nivel_do_setor(s))}), 18, Tema.fraco(0.8)))
			else:
				var b := AppKit.botao(d, Dados.t("vset_abrir", {"v": Dados.reais(float(inf["preco"]))}), AppVarejo.fazer(pc, "setores", func():
					if Mercadoria.abrir_setor(s):
						Visuais.tocar("contratou")
						Eventos.avisar(Dados.t("vset_abriu", {"setor": Dados.t("setor_" + s)}), "bom")), Tema.SUCESSO, Vector2(0, 46), 17)
				b.name = "Abrir_" + s
				b.disabled = m != "")
