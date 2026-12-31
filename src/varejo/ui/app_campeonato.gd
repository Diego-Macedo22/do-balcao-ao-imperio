class_name AppCampeonato
extends RefCounted
## A Liga: tabela, resultados da rodada e quanto a fase de cada time mexe com a venda da camisa. É daqui que sai o palpite de
## que camisa comprar antes de todo mundo querer.


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	Campeonato.atualizar()
	var e := Campeonato.estado()
	var topo := AppKit.linha(area, 14)
	topo.add_child(AppKit.rot(Dados.t("liga_titulo", {"t": int(e["temporada"]), "r": int(e["rodada"]), "n": Campeonato.total_rodadas()}), 24, Tema.DESTAQUE))
	if str(e.get("campeao", "")) != "":
		topo.add_child(AppVarejo.escudo(e["campeao"], 40))
		topo.add_child(AppKit.rot(Dados.t("liga_ultimo", {"time": Campeonato.time(e["campeao"])["nome"]}), 18, Color("#C98A00")))
	var h := AppKit.linha(area, 14)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tab := AppKit.cartao(AppKit.rolagem(h))
	tab.name = "Tabela"
	_linha(tab, "", "", Dados.t("liga_col_time"), ["P", Dados.t("liga_col_v"), Dados.t("liga_col_e"), Dados.t("liga_col_d"), Dados.t("liga_col_sg")], [], "", Tema.fraco(0.7))
	var pos := 0
	for id: String in Campeonato.classificacao():
		pos += 1
		var t: Dictionary = e["tabela"][id]
		var f := Campeonato.febre(id)
		_linha(tab, str(pos), id, str(Campeonato.time(id)["nome"]), [int(t["p"]), int(t["v"]), int(t["e"]), int(t["d"]), "%+d" % (int(t["gp"]) - int(t["gc"]))], t["fase"], "🔥 ×%.1f" % f if f > 1.05 else "×%.1f" % f, Tema.TEXTO)
	var dir := AppKit.rolagem(h)
	(dir.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	(dir.get_parent() as Control).custom_minimum_size.x = 480
	var c := AppKit.cartao(dir)
	c.add_child(AppKit.rot(Dados.t("liga_jogos"), 20, Tema.DESTAQUE))
	for j: Array in e.get("jogos", []):
		var l := AppKit.linha(c, 6)
		for lado in 2:
			var id := str(j[lado * 2])
			var n := AppKit.paragrafo(str(Campeonato.time(id)["nome"]), 15)  # nome comprido quebra em duas linhas
			n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if lado == 0 else HORIZONTAL_ALIGNMENT_LEFT
			if lado == 0:
				l.add_child(n)
				l.add_child(AppVarejo.escudo(id, 28))
				l.add_child(AppKit.rot("%d × %d" % [int(j[1]), int(j[3])], 18, Tema.DESTAQUE))
			else:
				l.add_child(AppVarejo.escudo(id, 28))
				l.add_child(n)
	if (e.get("jogos", []) as Array).is_empty():
		c.add_child(AppKit.paragrafo(Dados.t("liga_amanha"), 17, Tema.fraco(0.8)))
	if Jogo.ramo == Campeonato.RAMO and EventosRamo.moda() != "":  # não é só futebol: a modalidade da vez puxa o setor dela
		var mv := AppKit.cartao(dir, Color("#E7F0E2"))
		mv.name = "Modalidade"
		mv.add_child(AppKit.rot(Dados.t("of_moda_titulo"), 20, Tema.DESTAQUE))
		mv.add_child(AppKit.paragrafo(Dados.t("of_moda_agora", {"setor": Dados.t("setor_" + EventosRamo.moda()), "n": EventosRamo.faltam_moda()}), 17))
		if EventosRamo.moda_depois() != EventosRamo.moda():
			mv.add_child(AppKit.paragrafo(Dados.t("of_moda_depois", {"setor": Dados.t("setor_" + EventosRamo.moda_depois())}), 17, Tema.fraco(0.8)))
	var d := AppKit.cartao(dir, Color("#FFF1C9"))
	d.add_child(AppKit.paragrafo(Dados.t("liga_dica"), 17))
	if AppVarejo.lojas().is_empty():
		return
	AppKit.botao(d, Dados.t("liga_ver_camisas"), func():
		AppMercadoria.setor = ""
		AppMercadoria.categoria = "roupas"
		pc._mostrar_aba("mercadoria"), Tema.CREME, Vector2(0, 46), 17)


static func _linha(pai: Control, pos: String, id: String, nome: String, nums: Array, fase: Array, febre: String, cor: Color) -> void:
	var h := AppKit.linha(pai, 8)
	var p := AppKit.rot(pos, 17, cor)
	p.custom_minimum_size.x = 26
	h.add_child(p)
	h.add_child(AppVarejo.escudo(id, 30))
	var n := AppKit.rot(nome, 17, cor)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	for x in nums:
		var l := AppKit.rot(str(x), 17, cor)
		l.custom_minimum_size.x = 38
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	var bolas := HBoxContainer.new()
	bolas.custom_minimum_size.x = 134
	bolas.add_theme_constant_override("separation", 3)
	h.add_child(bolas)
	for r in fase:
		AppVarejo.selo(bolas, Dados.t({"V": "liga_col_v", "E": "liga_col_e", "D": "liga_col_d"}[str(r)]), {"V": AppKit.VERDE, "E": Color("#9A8F7A"), "D": AppKit.VERMELHO}[str(r)], 11)
	var f := AppKit.rot(febre, 16, AppKit.VERDE if febre.begins_with("🔥") else Tema.fraco(0.75))
	f.custom_minimum_size.x = 78
	h.add_child(f)
