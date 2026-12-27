class_name TelaDormir
extends TelaBase
## Na cama: um cochilo (acorda disposto) ou o dia de folga, que só aparece liberado quando é seguro virar o dia.

var casas: CasasCidade


func montar() -> void:
	painel.custom_minimum_size = Vector2(660, 0)
	titulo.text = Dados.t("casa_dormir_titulo")
	var c1 := AppKit.cartao(conteudo)
	var b := AppKit.botao(c1, Dados.t("casa_cochilar"), _cochilar, Color("#8FC0C9"), Vector2(560, 62), 24)
	b.name = "Cochilar"
	b.disabled = Casa.ja_fez("cochilo")
	c1.add_child(AppKit.paragrafo(Dados.t("casa_cochilar_feito" if b.disabled else "casa_cochilar_sub"), 18, Tema.fraco()))
	var c2 := AppKit.cartao(conteudo)
	var motivo := Casa.motivo_folga(loja)
	var f := AppKit.botao(c2, Dados.t("casa_folga"), _folgar, Color("#B79AD6"), Vector2(560, 62), 24)
	f.name = "Folga"
	f.disabled = motivo != ""
	c2.add_child(AppKit.paragrafo(motivo if motivo != "" else Dados.t("casa_folga_sub", {"v": AppKit.dinheiro(float(Jogo.calcular_balanco()["contas"]))}), 18, Tema.fraco()))


func _cochilar() -> void:
	var c := casas
	loja.fechar_tela()
	await c.piscar(func() -> void: Casa.fazer("cochilo"), "sino_porta", 1.1)
	Eventos.avisar(Dados.t("casa_cochilo_feito"), "bom")


func _folgar() -> void:
	var l := loja
	l.fechar_tela()
	Casa.folgar(l)
