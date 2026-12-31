class_name AppCorreio
extends RefCounted
## A central da agência no computador: como anda o dia, as rotas (abrir novas), os aparelhos e o carro.


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	var h := AppKit.linha(area, 14)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := AppKit.rolagem(h)
	var hoje := AppKit.cartao(esq)
	hoje.add_child(AppKit.rot(Dados.t("cor_app_hoje"), 22, Tema.DESTAQUE))
	var soltos := Correio.pacotes().values()
	AppKit.par(hoje, Dados.t("cor_app_recebidos"), str(Correio.hoje("recebidos")))
	AppKit.par(hoje, Dados.t("cor_app_falta_embalar"), str(soltos.filter(func(p): return p["etapa"] == "recebido").size()))
	AppKit.par(hoje, Dados.t("cor_app_prontos"), str(soltos.filter(func(p): return p["etapa"] == "pronto").size()))
	AppKit.par(hoje, Dados.t("cor_app_viajando"), str(Correio.em("viagem").size()))
	AppKit.par(hoje, Dados.t("cor_app_esperando"), str(soltos.filter(func(p): return p["etapa"] == "chegada").size()))
	AppKit.par(hoje, Dados.t("cor_app_enviados"), str(int(Correio.estado()["enviados"])))
	if Correio.liberado("rastrear"):
		_rastreio(AppKit.cartao(esq, Color("#DCEBF7")))
	var mat := AppKit.cartao(esq, Color("#E7F0E2"))
	mat.add_child(AppKit.rot(Dados.t("cor_app_material"), 22, Tema.DESTAQUE))
	for id in ["caixa_p", "caixa_m", "caixa_g", "bolha", "fita"]:
		var n := Correio.quantos_tem(id)
		AppKit.par(mat, Mercadoria.nome(id), Dados.t("cor_app_da_pra", {"n": n}), Tema.TEXTO if n > 3 else Color("#C8402F"))
	AppKit.botao(mat, Dados.t("cor_app_comprar"), func(): pc._mostrar_aba("fornecedores"), Tema.CREME, Vector2(0, 46), 17)
	var dir := AppKit.rolagem(h)
	var rotas := AppKit.cartao(dir)
	rotas.name = "Rotas"
	rotas.add_child(AppKit.rot(Dados.t("cor_app_rotas"), 22, Tema.DESTAQUE))
	for d: String in Correio.destinos():
		var q := Correio.destino(d)
		var tem := Correio.rotas().has(d)
		_item(rotas, Correio.nome_destino(d), Dados.t("cor_app_rota_sub", {"m": ("%.2f" % float(q["mult"])).trim_suffix("0"), "n": int(q["dias"]), "v": Dados.reais(float(q["combustivel"]))}), tem, q,
			"Rota_" + d, func():
				if Correio.abrir_rota(d):
					Visuais.tocar("comprou")
					pc._mostrar_aba("correio"), Correio.cor_destino(d))
	var eq := AppKit.cartao(dir, Color("#DCEBF7"))
	eq.add_child(AppKit.rot(Dados.t("cor_app_aparelhos"), 22, Tema.DESTAQUE))
	for id: String in Correio.cfg()["equipamentos"]:
		_item(eq, Dados.t("cor_eqp_" + id), Dados.t("cor_eqp_%s_desc" % id), Correio.tem_equip(id), Correio.cfg()["equipamentos"][id], "Eqp_" + id, func():
			if Correio.comprar_equip(id):
				Visuais.tocar("comprou")
				pc._mostrar_aba("correio"))
	var ve := AppKit.cartao(dir, Color("#FFF1C9"))
	ve.add_child(AppKit.rot(Dados.t("cor_app_carro"), 22, Tema.DESTAQUE))
	var achou := false
	for v: Dictionary in Correio.cfg()["veiculos"]:
		var id := str(v["id"])
		var atual := str(Correio.estado()["veiculo"]) == id
		_item(ve, Dados.t("cor_vei_" + id), Dados.t("cor_vei_sub", {"n": int(v["cabe"])}), atual or not achou and not atual and str(Correio.estado()["veiculo"]) != str(Correio.cfg()["veiculos"][0]["id"]), v, "Vei_" + id, func():
			if Correio.comprar_veiculo(id):
				Visuais.tocar("comprou")
				pc._mostrar_aba("correio"))
		achou = achou or atual


## Quem está na estrada e quando chega; o que voltou aparece primeiro.
static func _rastreio(c: Control) -> void:
	c.name = "Rastreio"
	c.add_child(AppKit.rot(Dados.t("cor_app_rastreio"), 22, Tema.DESTAQUE))
	var voltou := Correio.pacotes().values().filter(func(p): return p.has("porque"))
	for p in voltou.slice(0, 4):
		AppKit.par(c, "%s  %s" % [Correio.codigo(p), Correio.conteudo(p)], Dados.t("cor_porque_" + str(p["porque"])), Color("#C8402F"), 16)
	var fora := Correio.em("viagem")
	fora.sort_custom(func(a, b): return int(a["chega"]) < int(b["chega"]))
	for p in fora.slice(0, 8):
		AppKit.par(c, "%s  %s" % [Correio.codigo(p), Correio.conteudo(p)], Dados.t("cor_app_ras_chega", {"d": Correio.nome_destino(str(p["lugar"])), "n": int(p["chega"])}), Tema.TEXTO, 16)
	if voltou.is_empty() and fora.is_empty():
		c.add_child(AppKit.paragrafo(Dados.t("cor_app_ras_vazio"), 16, Tema.fraco(0.8)))


static func _item(pai: Control, nome: String, sub: String, tem: bool, q: Dictionary, id: String, compra: Callable, cor := Color.TRANSPARENT) -> void:
	var h := AppKit.linha(pai, 10)
	if cor.a > 0.0:
		var c := ColorRect.new()
		c.color = cor
		c.custom_minimum_size = Vector2(12, 40)
		h.add_child(c)
	var v := AppKit.coluna(h, 0)
	v.add_child(AppKit.rot(nome, 19))
	v.add_child(AppKit.paragrafo(sub, 15, Tema.fraco(0.85)))
	if tem:
		var ok := AppKit.rot("✔", 26, AppKit.VERDE)
		ok.custom_minimum_size.x = 60
		h.add_child(ok)
		return
	var falta := Correio.motivo(q)
	var b := AppKit.botao(h, "R$ " + Dados.reais(float(q["preco"])) if Jogo.nivel_aqui() >= Correio.nivel(q) else falta, compra, Tema.SUCESSO, Vector2(150, 48), 17)
	b.name = id
	b.disabled = falta != ""
