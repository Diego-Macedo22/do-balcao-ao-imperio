class_name PainelImovel
extends RefCounted
## A ficha de um lote, com tudo que dá pra fazer com ele: comprar, financiar, construir, visitar, vender. É a mesma na
## placa do terreno (TelaTerreno) e no computador (AppImoveis): as duas mostram os mesmos preços e as mesmas regras.

const COR := Color("#2E8B80")

static var prazo := 30
static var porte := "lanchonete"
static var ramo := Negocio.PADRAO  # que tipo de negócio vai no terreno
static var _confirmar_venda := ""


static func montar(v: VBoxContainer, id: String, loja: Loja, refazer: Callable) -> void:
	var t := Imperio.terreno(id)
	if t.is_empty():
		return
	var situacao := Imperio.situacao(id)
	v.add_child(AppKit.rot(Imperio.nome_terreno(id), 28, COR))
	v.add_child(AppKit.rot(Dados.t("imovel_sit_" + situacao), 18, Tema.fraco(0.7)))
	var b := Imperio.cfg()["bairros"].get(t["bairro"], {}) as Dictionary
	var ficha := AppKit.cartao(v)
	AppKit.par(ficha, Dados.t("imovel_area"), "%d m² (%.1f × %.1f m)" % [int(t["area"]), float(t["largura"]), float(t["fundo"])])
	AppKit.par(ficha, Dados.t("imovel_preco"), "R$ " + Dados.reais(float(t["preco"])), COR)
	for k in ["fluxo", "renda"]:
		var h := AppKit.linha(ficha)
		var l := AppKit.rot(Dados.t("imovel_" + k), 19, Tema.fraco(0.75))
		l.custom_minimum_size.x = 190
		h.add_child(l)
		AppKit.barra(h, inverse_lerp(0.6, 1.4, float(b.get(k, 1.0))), COR)
	v.add_child(AppKit.paragrafo(Dados.t("bairro_%s_desc" % t["bairro"]), 17, Tema.fraco(0.8)))
	match situacao:
		"livre": _compra(v, id, float(t["preco"]), refazer)
		"meu": _obra_nova(v, id, refazer)
		"obra":
			var o: Dictionary = Imperio.meus_terrenos()[id]["obra"]
			var total := maxi(int(o["pronto"]) - int(o["comecou"]), 1)
			var faltam := maxi(int(o["pronto"]) - Jogo.dia, 0)
			v.add_child(AppKit.rot(Dados.t("imovel_em_obra", {"porte": Dados.t("porte_" + str(o["porte"])), "n": faltam}), 20))
			AppKit.barra(v, 1.0 - float(faltam) / total, COR, 20.0)
		"filial":
			v.add_child(AppKit.paragrafo(Dados.t("imovel_e_filial", {"nome": Imperio.nome(id)}), 19))
			if loja != null and id != Imperio.atual():
				AppKit.botao(v, Dados.t("imovel_ir"), func(): Viagem.ir(loja, id), AppRede.COR, Vector2(0, 56)).name = "Ir"
	if loja != null and situacao != "filial" and loja.cidade != null and loja.cidade.marcadores.has(id):
		var onde: Vector3 = loja.cidade.marcadores[id]["pos"]
		if loja.jogador.global_position.distance_to(onde) > 25.0:
			AppKit.botao(v, Dados.t("imovel_rota", {"d": int(loja.jogador.global_position.distance_to(onde))}), func():
				Rota.tracar(loja, Imperio.nome_terreno(id), onde)
				loja.fechar_tela(), Tema.CREME, Vector2(0, 46)).name = "Rota"


static func _formas(v: VBoxContainer, preco: float, motivo: Callable, fazer: Callable, chave: String, refazer: Callable) -> void:
	var avista := AppKit.botao(v, Dados.t(chave + "_vista", {"v": Dados.reais(preco)}), func():
		if fazer.call("vista"):
			Visuais.tocar("contratou")
			refazer.call(), Tema.SUCESSO.darkened(0.15), Vector2(0, 56))
	avista.name = "AVista"
	var m1: String = motivo.call("vista")
	avista.disabled = m1 != ""
	var e := Imperio.entrada(preco)
	if Banco.linha_liberada("imobiliario"):
		var c := AppKit.cartao(v, Tema.LANCHONETE_CREME, 12)
		c.add_child(AppKit.paragrafo(Dados.t("imovel_financiar", {"e": Dados.reais(e)}), 18))
		AppKit.escolha(c, Banco.linha("imobiliario")["prazos"].map(func(p): return [int(p), Dados.t("banco_n_dias", {"n": int(p)})]), prazo, COR, func(p):
			prazo = p
			refazer.call(), 104)
		var parcela := Banco.parcela(preco - e, Banco.taxa("imobiliario"), prazo)
		c.add_child(AppKit.paragrafo(Dados.t("imovel_parcela", {"n": prazo, "v": Dados.reais(parcela), "t": Dados.reais(e + parcela * prazo)}), 17, Tema.fraco(0.8)))
		var fin := AppKit.botao(c, Dados.t(chave + "_financiar"), func():
			if fazer.call("financiar"):
				Visuais.tocar("contratou")
				refazer.call(), COR, Vector2(0, 50))
		fin.name = "Financiar"
		var m2: String = motivo.call("financiar")
		fin.disabled = m2 != ""
		if m2 != "" and m2 != m1:
			c.add_child(AppKit.paragrafo(m2, 16, Tema.ALERTA))
	if m1 != "":
		v.add_child(AppKit.paragrafo(m1, 18, Tema.ALERTA))


static func _compra(v: VBoxContainer, id: String, preco: float, refazer: Callable) -> void:
	_formas(v, preco, func(f): return Imperio.motivo_compra(id, f), func(f): return Imperio.comprar_terreno(id, f, prazo), "imovel_comprar", refazer)


static func _obra_nova(v: VBoxContainer, id: String, refazer: Callable) -> void:
	v.add_child(AppKit.rot(Dados.t("imovel_construir"), 22, COR))
	var portes: Dictionary = Imperio.cfg()["portes"]
	var ramos := AppKit.linha(v, 8)
	ramos.name = "Ramos"
	for r: String in Negocio.todos():
		var b := AppKit.botao(ramos, Dados.t("ramo_" + r), func():
			ramo = r
			porte = str(Negocio.de(r).portes()[0])
			refazer.call(), Negocio.de(r).cor().lightened(0.25) if r == ramo else Tema.CREME, Vector2(230, 60), 18)
		b.name = "Ramo_" + r
		Tema.por_icone(b, "ramo_" + r, 44)
	if not Negocio.de(ramo).portes().has(porte):
		porte = str(Negocio.de(ramo).portes()[0])
	v.add_child(AppKit.paragrafo(Dados.t("ramo_%s_desc" % ramo), 16, Tema.fraco(0.8)))
	AppKit.escolha(v, Negocio.de(ramo).portes().map(func(p): return [p, Dados.t("porte_" + str(p))]), porte, COR, func(p):
		porte = p
		refazer.call(), 130)
	var p: Dictionary = portes[porte]
	v.add_child(AppKit.paragrafo(Dados.t("porte_%s_desc" % porte), 17, Tema.fraco(0.85)))
	v.add_child(AppKit.paragrafo(Dados.t("porte_ficha", {"l": int(p["lugares"]), "d": int(p["dias"]), "m": int(p["manutencao"]) + int(p["luz"]), "a": roundi((float(p.get("atrai", 1.0)) - 1.0) * 100.0)}), 17))
	_formas(v, float(p["preco"]), func(f): return Imperio.motivo_construir(id, porte, f), func(f): return Imperio.construir(id, porte, f, prazo), "imovel_obra", refazer)
	var pergunta := _confirmar_venda == id
	var vende := AppKit.botao(v, Dados.t("imovel_vender_certeza" if pergunta else "imovel_vender", {"v": Dados.reais(float(Imperio.meus_terrenos()[id]["preco"]) * 0.8)}), func():
		if _confirmar_venda != id:
			_confirmar_venda = id
		else:
			_confirmar_venda = ""
			if not Imperio.vender_terreno(id):
				Eventos.avisar(Dados.t("imovel_venda_nao_paga"), "ruim")
		refazer.call(), Tema.ALERTA.darkened(0.1) if pergunta else Tema.CREME, Vector2(0, 42), 16)
	vende.name = "Vender"
