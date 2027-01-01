class_name TelaEncontro
extends TelaBase
## A prancheta dos encontros: marcar (jogo, dia, lugares, inscrição, prêmio, divulgação, com a conta do que esperar), ver o que falta
## no dia e, no fim, o resultado e a parede dos campeões.

var resultado: Dictionary = {}
var plano := {"tipo": "cartas", "dia": 0, "lugares": 4, "inscricao": 10, "premio": "brindes", "divulga": "cartaz"}


func montar() -> void:
	conteudo.custom_minimum_size.x = 820
	plano["dia"] = Jogo.dia + 1
	if not resultado.is_empty():
		_fim()
	else:
		_abrir()


## O cartão que aparece na arena (TelaOficina).
static func cartao(pai: Control, loja: Loja) -> void:
	var c := AppKit.cartao(pai, Color("#F3E3F7"))
	c.name = "Encontro"
	var h := AppKit.linha(c, 12)
	var v := AppKit.coluna(h, 2)
	v.add_child(AppKit.rot("🏆 " + Dados.t("en_titulo"), 22, Tema.DESTAQUE))
	var m := Encontro.marcado()
	v.add_child(AppKit.paragrafo(Dados.t("en_convite") if m.is_empty() else (Dados.t("en_hoje", {"nome": Encontro.nome(m["tipo"])}) if Encontro.eh_hoje() else Encontro.contagem()), 17, Tema.fraco(0.9)))
	AppKit.botao(h, Dados.t("en_organizar" if m.is_empty() else "en_ver"), func():
		var t := TelaEncontro.new()
		t.loja = loja
		loja.abrir_tela(t), Tema.SUCESSO, Vector2(170, 60), 20).name = "AbrirEncontros"


func _abrir() -> void:
	limpar_conteudo()
	titulo.text = Dados.t("en_titulo")
	if Encontro.marcado().is_empty():
		_planejar()
	else:
		_ver()
	_campeoes()


func _linha(pai: Control, nome: String, ops: Array, chave: String, largura := 120.0) -> void:
	var h := AppKit.linha(pai, 8)
	var r := AppKit.rot(nome, 18, Tema.fraco(0.9))
	r.custom_minimum_size.x = 130
	h.add_child(r)
	var e := AppKit.escolha(h, ops, plano[chave], Color("#E3B5EC"), func(v):
		plano[chave] = v
		_abrir(), largura)
	e.name = "Plano_" + chave


func _planejar() -> void:
	var c := AppKit.coluna(conteudo, 8)
	var tipos := Encontro.TIPOS.keys()
	_linha(c, Dados.t("en_qual"), tipos.slice(0, 4).map(func(t): return [t, Encontro.nome(t)]), "tipo", 158.0)
	_linha(c, "", tipos.slice(4).map(func(t): return [t, Encontro.nome(t)]), "tipo", 213.0)
	_linha(c, Dados.t("en_quando"), range(1, Encontro.ATE + 1).map(func(n): return [Jogo.dia + n, Dados.t("en_em_dias" if n > 1 else "en_amanha", {"n": n}) + ("" if str(EventosRamo.do_dia(Jogo.dia + n).get("id", "")) == "" else " 🎉")]), "dia", 213.0)
	_linha(c, Dados.t("en_lugares"), Encontro.LUGARES.map(func(n): return [n, Dados.t("en_n_lugares", {"n": n})]), "lugares", 213.0)
	_linha(c, Dados.t("en_inscricao"), Encontro.INSCRICAO.map(func(n): return [n, "R$ %d" % n if n > 0 else Dados.t("en_gratis")]), "inscricao", 158.0)
	_linha(c, Dados.t("en_premio"), Encontro.PREMIOS.keys().map(func(p): return [p, "%s R$ %d" % [Dados.t("en_premio_" + p), Encontro.PREMIOS[p]["custo"]]]), "premio", 213.0)
	_linha(c, Dados.t("en_divulga"), Encontro.DIVULGA.keys().map(func(p): return [p, "%s R$ %d" % [Dados.t("en_divulga_" + p), Encontro.DIVULGA[p]["custo"]]]), "divulga", 213.0)
	var q := Encontro.procura(plano)
	var de := clampi(roundi(q - 1.0), 2, 14)
	var ate := clampi(roundi(q + 1.0), 2, 14)
	var r := AppKit.cartao(conteudo, Color("#E5ECF6"))
	var n := AppKit.linha(r, 20)
	var a := AppKit.coluna(n, 2)
	AppKit.par(a, Dados.t("en_esperados"), Dados.t("en_de_ate", {"a": de, "b": ate}), Tema.TEXTO, 19)
	AppKit.par(a, Dados.t("en_cabem"), str(plano["lugares"]), Tema.ALERTA if de > int(plano["lugares"]) else Tema.TEXTO, 19)
	var b := AppKit.coluna(n, 2)
	AppKit.par(b, Dados.t("en_paga_agora"), "R$ " + Dados.reais(Encontro.custo(plano)), Tema.ALERTA, 19)
	AppKit.par(b, Dados.t("en_entra"), "R$ " + Dados.reais(mini(roundi(q), int(plano["lugares"])) * float(plano["inscricao"])), AppKit.VERDE, 19)
	var aviso := "en_dica_espera"
	if de > int(plano["lugares"]):
		aviso = "en_dica_lotado"
	elif ate < int(plano["lugares"]):
		aviso = "en_dica_vazio"
	r.add_child(AppKit.paragrafo(Dados.t(aviso), 17, Tema.fraco(0.9)))
	AppKit.botao(conteudo, Dados.t("en_marcar"), func():
		if Encontro.marcar(plano.duplicate(), loja._rng):
			Visuais.tocar("carimbo", -2.0)
			Eventos.avisar(Dados.t("en_marcado", {"nome": Encontro.nome(plano["tipo"])}), "bom")
			_abrir(), Tema.SUCESSO, Vector2(0, 64), 23).name = "Marcar"


func _ver() -> void:
	var m := Encontro.marcado()
	var c := AppKit.cartao(conteudo, Color("#F3E3F7"))
	c.add_child(AppKit.rot(Encontro.nome(m["tipo"]), 26, Tema.DESTAQUE))
	AppKit.par(c, Dados.t("en_quando"), Dados.t("en_e_hoje") if Encontro.eh_hoje() else Dados.t("en_em_dias" if int(m["dia"]) - Jogo.dia > 1 else "en_amanha", {"n": int(m["dia"]) - Jogo.dia}))
	AppKit.par(c, Dados.t("en_inscritos"), "%d / %d" % [Encontro.participantes(m), m["lugares"]])
	AppKit.par(c, Dados.t("en_inscricao"), "R$ %d" % m["inscricao"] if int(m["inscricao"]) > 0 else Dados.t("en_gratis"))
	AppKit.par(c, Dados.t("en_premio"), Dados.t("en_premio_" + str(m["premio"])))
	var v := EncontroVivo.atual(loja)
	if v != null:
		c.add_child(AppKit.paragrafo("👉 " + v.objetivo(), 20, Tema.DESTAQUE))
		if v.fase == "pronto" and v.falta() == "":
			AppKit.botao(conteudo, Dados.t("en_abrir"), func():
				v.comecar()
				loja.fechar_tela(), Tema.SUCESSO, Vector2(0, 64), 23).name = "AbrirPortoes"
	if v == null or v.fase in ["montar", "pronto"]:
		AppKit.botao(conteudo, Dados.t("en_desmarcar"), func():
			Encontro.desmarcar()
			if v != null:
				v.cancelar()
			_abrir(), Tema.CREME, Vector2(0, 52), 18).name = "Desmarcar"


func _campeoes() -> void:
	var h: Array = Encontro.estado()["historia"]
	if h.is_empty():
		return
	var c := AppKit.cartao(conteudo, Color("#FFF1C9"))
	c.add_child(AppKit.rot("🏆 " + Dados.t("en_campeoes"), 19, Tema.DESTAQUE))
	var t: Array = []
	for k in mini(h.size(), 4):
		var x: Dictionary = h[h.size() - 1 - k]
		t.append("%s (%s)" % [x["campeao"], Encontro.nome(x["tipo"])])
	c.add_child(AppKit.paragrafo(" · ".join(t), 17))


func _fim() -> void:
	titulo.text = Dados.t("en_acabou")
	var r := resultado
	var h := AppKit.linha(conteudo, 18)
	h.add_child(retrato(str(r["modelo"]), r["traje"], 230.0))
	var c := AppKit.cartao(h, Color("#F3E3F7"))
	c.add_child(AppKit.rot("🏆 " + str(r["campeao"]), 30, Tema.DESTAQUE))
	c.add_child(AppKit.rot(Encontro.nome(r["tipo"]), 20))
	AppKit.par(c, Dados.t("en_r_gente"), str(r["n"]))
	AppKit.par(c, Dados.t("en_r_resolveu"), "%d / %d" % [r["acertos"], r["momentos"]])
	AppKit.par(c, Dados.t("en_r_animo"), "%d%%" % roundi(r["animo"]), AppKit.VERDE if r["animo"] >= 60.0 else Tema.ALERTA)
	AppKit.par(c, Dados.t("en_r_caixa"), ("R$ " if r["lucro"] >= 0.0 else "− R$ ") + Dados.reais(absf(r["lucro"])), AppKit.cor_do_valor(r["lucro"]))
	var e: Dictionary = Encontro.estado()["embalo"]
	if float(e.get("mult", 1.0)) >= 1.05:
		c.add_child(AppKit.paragrafo(Dados.t("en_r_embalo", {"setor": Dados.t("setor_" + str(e.get("setor", ""))), "p": roundi((float(e.get("mult", 1.0)) - 1.0) * 100.0), "n": Encontro.EMBALO}), 18, AppKit.VERDE))
	AppKit.botao(conteudo, Dados.t("en_voltar"), loja.fechar_tela, Tema.SUCESSO, Vector2(0, 62), 22).name = "Voltar"
	Efeitos.confete_tela(self)


## Alguém de corpo inteiro, vestido como veio.
static func retrato(modelo: String, traje: Dictionary, lado: float) -> Control:
	var r := RetratoGente.new()
	r.custom_minimum_size = Vector2(lado, lado)
	r.stretch = true
	r.inteiro = true
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r._corpo = Visuais.modelo("personagem", modelo if Visuais.existe("personagem", modelo) else "cliente_normal", "", Vector3(0.6, 1.6, 0.6))
	r._corpo.rotation.y = 0.25
	Encontro.vestir(r._corpo, traje)
	return r
