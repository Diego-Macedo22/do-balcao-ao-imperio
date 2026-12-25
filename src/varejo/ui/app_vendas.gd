class_name AppVendas
extends RefCounted
## O painel de números da loja: hoje e a semana, o que cada setor vende, os campeões, os parados, o que faltou, e as lojas da
## rede lado a lado.


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	AppVarejo.montar(pc, area, "vendas", func(): _loja(pc, area))


static func _numero(pai: Control, nome: String, valor: String, cor: Color = Tema.TEXTO) -> void:
	var c := AppKit.cartao(pai, Tema.LANCHONETE_CREME, 12)
	c.add_child(AppKit.rot(nome, 16, Tema.fraco(0.75)))
	c.add_child(AppKit.rot(valor, 27, cor))


static func _loja(pc: TelaComputador, area: VBoxContainer) -> void:
	var h := Mercadoria.hoje()
	var valor := float(h["valor"])
	var topo := AppKit.linha(area, 10)
	_numero(topo, Dados.t("vven_hoje"), "R$ " + Dados.reais(valor), AppKit.VERDE)
	_numero(topo, Dados.t("vven_pecas"), str(int(h["itens"])))
	_numero(topo, Dados.t("vven_ticket"), "R$ " + Dados.reais(valor / maxf(float(h["clientes"]), 1.0)))
	_numero(topo, Dados.t("vven_margem"), "%d%%" % roundi((1.0 - float(h["cmv"]) / maxf(valor, 0.01)) * 100.0) if valor > 0.0 else "—")
	_numero(topo, Dados.t("vven_estoque"), "R$ " + Dados.reais(Mercadoria.valor_do_estoque()))
	var meio := AppKit.linha(area, 12)
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := AppKit.rolagem(meio)
	var c := AppKit.cartao(esq)
	c.name = "Setores"
	c.add_child(AppKit.rot(Dados.t("vven_por_setor"), 21, Tema.DESTAQUE))
	var soma := por_setor()
	var maior := 0.01
	for s in soma:
		maior = maxf(maior, soma[s]["valor"])
	var ids := soma.keys()
	ids.sort_custom(func(a, b): return soma[a]["valor"] > soma[b]["valor"])
	for s: String in ids:
		var l := AppKit.linha(c, 8)
		l.add_child(AppVarejo.icone("setor_" + s, 32))
		var n := AppKit.rot(Dados.t("setor_" + s), 17)
		n.custom_minimum_size.x = 130
		l.add_child(n)
		AppKit.barra(l, soma[s]["valor"] / maior, Color(str(Mercadoria.setor(s).get("cor", "#2F7FD6"))), 18)
		var v := AppKit.rot("R$ %s · %d%%" % [Dados.reais(soma[s]["valor"]), roundi(soma[s]["margem"] * 100.0)], 16)
		v.custom_minimum_size.x = 170
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_child(v)
	if ids.is_empty():
		c.add_child(AppKit.paragrafo(Dados.t("vven_nada"), 17, Tema.fraco(0.8)))
	_comparar(esq)
	var dir := AppKit.rolagem(meio)
	_lista(pc, dir, "vven_campeoes", Mercadoria.mais_vendidos(5), func(id): return Dados.t("vfic_giro_v", {"n": "%.1f" % Mercadoria.vendas_por_dia(id)}), AppKit.VERDE)
	var parados := Mercadoria.produtos().filter(func(id): return Mercadoria.encalhado(id))
	_lista(pc, dir, "vven_parados", parados.slice(0, 5), func(id): return Dados.t("vj_tem_n", {"n": Mercadoria.total(id)}), Color("#8A6D3B"))
	var faltas: Dictionary = Mercadoria.estado()["faltas"]
	var fk := faltas.keys()
	fk.sort_custom(func(a, b): return int(faltas[a]) > int(faltas[b]))
	_lista(pc, dir, "vven_faltou", fk.slice(0, 5), func(id): return Dados.t("vven_vezes", {"n": int(faltas[id])}), AppKit.VERMELHO)


## Da inauguração até hoje, por setor: {setor: {valor, margem}}.
static func por_setor() -> Dictionary:
	var r := {}
	for id: String in Mercadoria.estado()["vendas"]:
		var p := Mercadoria.produto(id)
		if p.is_empty() or float(Mercadoria.estado()["vendas"][id]["valor"]) <= 0.0:
			continue
		var v: Dictionary = Mercadoria.estado()["vendas"][id]
		var s: Dictionary = r.get_or_add(str(p["setor"]), {"valor": 0.0, "cmv": 0.0, "margem": 0.0})
		s["valor"] += float(v["valor"])
		s["cmv"] += float(v["cmv"])
	for s in r:
		r[s]["margem"] = 1.0 - r[s]["cmv"] / maxf(r[s]["valor"], 0.01)
	return r


static func _lista(pc: TelaComputador, pai: Control, titulo: String, ids: Array, texto: Callable, cor: Color) -> void:
	var c := AppKit.cartao(pai)
	c.name = titulo
	c.add_child(AppKit.rot(Dados.t(titulo), 20, cor))
	if ids.is_empty():
		c.add_child(AppKit.rot("—", 17, Tema.fraco(0.7)))
	for id: String in ids:
		if Mercadoria.produto(id).is_empty():
			continue
		var h := AppKit.linha(c, 8)
		h.add_child(FotoProduto.criar(id, 0, 48))
		var n := AppKit.paragrafo(Mercadoria.nome(id), 16)
		h.add_child(n)
		h.add_child(AppKit.rot(texto.call(id), 16, cor))
		AppKit.botao(h, Dados.t("vven_ver"), func():
			AppMercadoria.produto = id
			AppMercadoria.setor = str(Mercadoria.dados(Campeonato.RAMO)["produtos"][id]["setor"])
			AppMercadoria.categoria = ""
			pc._mostrar_aba("mercadoria"), Tema.CREME, Vector2(64, 38), 15)


## As lojas da rede nos últimos dias, lado a lado (as outras vêm dos relatórios do gerente).
static func _comparar(pai: Control) -> void:
	var c := AppKit.cartao(pai)
	c.name = "Comparar"
	c.add_child(AppKit.rot(Dados.t("vven_rede"), 21, Tema.DESTAQUE))
	var linhas: Array = []
	var maior := 1.0
	for id: String in Imperio.unidades():
		var rs: Array = (Imperio.unidade(id).get("relatorios", []) as Array).slice(-7)
		if rs.is_empty():
			continue
		var v := 0.0
		var l := 0.0
		for r: Dictionary in rs:
			v += float(r.get("vendas", 0.0)) / rs.size()
			l += float(r.get("lucro", 0.0)) / rs.size()
		linhas.append([id, v, l])
		maior = maxf(maior, v)
	if linhas.is_empty():
		c.add_child(AppKit.paragrafo(Dados.t("vven_rede_nada"), 16, Tema.fraco(0.8)))
	linhas.sort_custom(func(a, b): return a[2] > b[2])
	for x: Array in linhas:
		var h := AppKit.linha(c, 8)
		h.add_child(AppVarejo.icone("ramo_" + Imperio.ramo_de(x[0]), 32))
		var n := AppKit.rot(Imperio.nome(x[0]), 16)
		n.custom_minimum_size.x = 170
		n.clip_text = true
		h.add_child(n)
		AppKit.barra(h, x[1] / maior, Imperio.negocio(x[0]).cor(), 16)
		var t := AppKit.rot(Dados.t("vven_por_dia", {"v": Dados.reais(x[1]), "l": Dados.reais(x[2])}), 15, AppKit.cor_do_valor(x[2]))
		h.add_child(t)
