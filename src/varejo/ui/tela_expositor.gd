class_name TelaExpositor
extends TelaBase
## Arrumar um móvel da loja: o que vai em cada vaga, a cor, o preço da etiqueta e a oferta. O que muda aqui muda na prateleira
## na hora.

var movel: Expositor
var vaga := 0
var _area: HBoxContainer


func montar() -> void:
	titulo.text = Dados.t("obj_" + movel.id_peca)
	_area = linha()
	_area.custom_minimum_size = Vector2(1130, 540)
	refazer()


func refazer() -> void:
	for x in _area.get_children():
		x.queue_free()
	_vagas()
	_detalhe()


func _vagas() -> void:
	var col := AppKit.coluna(_area, 8, false)
	col.custom_minimum_size.x = 470
	var rol := AppKit.rolagem(col)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	rol.add_child(g)
	var e := movel.entrada()
	var vs := Mercadoria.vagas(e)
	for i in vs.size():
		var v: Dictionary = vs[i]
		var b := AppKit.botao(g, "", _escolher_vaga.bind(i), Tema.DESTAQUE if i == vaga else Tema.CREME, Vector2(108, 112))
		b.name = "Vaga_%d" % i
		if not v.has("p"):
			b.text = "+"
			Tema.letra(b, 34)
			continue
		var caixa := VBoxContainer.new()
		caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_theme_constant_override("separation", 0)
		b.add_child(caixa)
		var f := FotoProduto.criar(v["p"], int(v.get("c", 0)), 76)
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		caixa.add_child(f)
		var tem := Mercadoria.total(v["p"]) if Mercadoria.so_amostra(e) else Mercadoria.na_vaga(v)
		var q := AppKit.rot(str(tem) if Mercadoria.so_amostra(e) else "%d/%d" % [tem, Mercadoria.cabe_na_vaga(e, v["p"])], 17, Tema.TEXTO if tem > 0 else AppKit.VERMELHO)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(q)
	var h := AppKit.linha(col, 8)
	AppKit.botao(h, Dados.t("vexpo_sozinho"), func():
		for i in Mercadoria.n_vagas(e):
			Mercadoria.esvaziar_vaga(e, i)
		Mercadoria.organizar()
		movel.encher(999)
		_mudou(), Tema.CREME, Vector2(230, 54)).name = "Sozinho"
	AppKit.botao(h, Dados.t("vexpo_encher"), func():
		var n := movel.encher(999)
		Eventos.avisar(Dados.t("vexpo_encheu", {"n": n}) if n > 0 else Dados.t("vexpo_nada"), "bom" if n > 0 else "")
		_mudou(), Tema.SUCESSO, Vector2(230, 54)).name = "Encher"


func _mudou() -> void:
	movel.refazer()
	Visuais.tocar("repor", -6.0)
	refazer()


func _escolher_vaga(i: int) -> void:
	vaga = i
	refazer()


func _detalhe() -> void:
	var col := AppKit.coluna(_area, 8)
	var e := movel.entrada()
	var v: Dictionary = Mercadoria.vagas(e)[vaga]
	if v.has("p"):
		_ficha(col, e, v)
	col.add_child(AppKit.rot(Dados.t("vexpo_trocar" if v.has("p") else "vexpo_por"), 20, Tema.DESTAQUE))
	var rol := AppKit.rolagem(col)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	rol.add_child(g)
	var tem := false
	for id: String in Mercadoria.produtos():
		if not Mercadoria.aceita(e, id, vaga):
			continue
		for c in (Mercadoria.produto(id)["cores"] as Array).size():
			var n := Mercadoria.na_reserva(id, c)
			if n <= 0 or (id == v.get("p", "") and c == int(v.get("c", 0))):
				continue
			tem = true
			var b := AppKit.botao(g, "", func():
				Mercadoria.arrumar_vaga(e, vaga, id, c)
				Mercadoria.repor_vaga(e, vaga)
				_mudou(), Tema.CREME, Vector2(148, 132))
			b.name = "Por_%s_%d" % [id, c]
			b.clip_contents = true
			var cx := VBoxContainer.new()
			cx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cx.add_theme_constant_override("separation", 0)
			b.add_child(cx)
			var f := FotoProduto.criar(id, c, 74)
			f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cx.add_child(f)
			var l := AppKit.paragrafo(Mercadoria.nome(id), 14)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.max_lines_visible = 2
			cx.add_child(l)
			var q := AppKit.rot("× %d" % n, 15, Tema.fraco(0.8))
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cx.add_child(q)
	if not tem:
		rol.add_child(AppKit.paragrafo(Dados.t("vexpo_sem_estoque"), 19, Tema.fraco(0.75)))
		AppKit.botao(rol, Dados.t("vexpo_ir_comprar"), func(): loja.abrir_computador("fornecedores"), Tema.DESTAQUE, Vector2(260, 54))


func _ficha(col: Control, e: Dictionary, v: Dictionary) -> void:
	var id := str(v["p"])
	var c := AppKit.cartao(col, Tema.LANCHONETE_CREME, 10)
	var h := AppKit.linha(c, 12)
	h.add_child(FotoProduto.criar(id, int(v.get("c", 0)), 120))
	var d := AppKit.coluna(h, 4)
	d.add_child(AppKit.rot(Mercadoria.nome(id), 23, Tema.DESTAQUE))
	d.add_child(AppKit.paragrafo(Mercadoria.descricao(id), 16, Tema.fraco(0.8)))
	d.add_child(AppKit.paragrafo(tamanhos_em_texto(id, int(v.get("c", 0)), v if not Mercadoria.so_amostra(e) else {}), 16))
	controle_preco(d, id, refazer)
	AppKit.botao(d, Dados.t("vexpo_esvaziar"), func():
		Mercadoria.esvaziar_vaga(e, vaga)
		_mudou(), Tema.CREME, Vector2(170, 44), 17).name = "Esvaziar"


## "36: 2 · 38: 1 ..." do estoque mais o que está na vaga.
static func tamanhos_em_texto(id: String, c: int, v := {}) -> String:
	var l: Array[String] = []
	for t: String in Mercadoria.tamanhos(id):
		var n := Mercadoria.reserva(Mercadoria.chave(id, c, t)) + int((v.get("n", {}) as Dictionary).get(t, 0))
		l.append(("%s: %d" % [t, n]) if t != "U" else Dados.t("vj_tem_n", {"n": n}))
	return "   ".join(l)


## Etiqueta: − preço + e a oferta. Serve na arrumação e no computador.
static func controle_preco(pai: Control, id: String, ao_mudar: Callable) -> void:
	var h := AppKit.linha(pai, 8)
	var passo := maxf(roundf(Mercadoria.preco_sugerido(id) * 0.05), 1.0)
	AppKit.botao(h, "−", func():
		Mercadoria.definir_preco(id, Mercadoria.preco_cheio(id) - passo)
		ao_mudar.call(), Tema.CREME, Vector2(54, 46), 24).name = "Menos"
	var p := AppKit.rot("R$ " + Dados.reais(Mercadoria.preco(id)), 22, AppKit.VERMELHO if Mercadoria.em_oferta(id) else Tema.TEXTO)
	p.name = "Preco"
	h.add_child(p)
	AppKit.botao(h, "+", func():
		Mercadoria.definir_preco(id, Mercadoria.preco_cheio(id) + passo)
		ao_mudar.call(), Tema.CREME, Vector2(54, 46), 24).name = "Mais"
	h.add_child(AppKit.rot(Dados.t("vj_margem", {"n": roundi(Mercadoria.margem(id) * 100.0)}), 17, AppKit.cor_do_valor(Mercadoria.margem(id))))
	var of := Mercadoria.em_oferta(id)
	AppKit.botao(h, Dados.t("vj_tirar_oferta" if of else "vj_por_oferta"), func():
		Mercadoria.por_em_oferta(id, not of)
		ao_mudar.call(), Tema.ALERTA if not of else Tema.CREME, Vector2(150, 46), 17).name = "Oferta"
