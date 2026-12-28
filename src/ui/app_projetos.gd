class_name AppProjetos
extends RefCounted
## Minha Rede, aba Projetos: os investimentos da empresa (src/core/projetos.gd). Diz o que cada um muda, quanto custa e,
## se ainda não dá, por quê. A campanha escolhe a unidade.

static var unidade := ""


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	if not Imperio.unidades().has(unidade):
		unidade = Imperio.atual()
	area.add_child(AppKit.rot(Dados.t("projeto_topo", {"v": AppKit.dinheiro(Banco.disponivel())}), 20, Tema.fraco(0.8)))
	var v := AppKit.rolagem(area)
	for id: String in Projetos.ORDEM:
		_cartao(pc, v, id)


static func _cartao(pc: TelaComputador, pai: Control, id: String) -> void:
	var refazer := func(): pc._mostrar_aba("projetos")
	var aberto := Imperio.liberado(id)
	var feito := id != "campanha" and Projetos.tem(id)
	var fundo := Tema.LANCHONETE_CREME.lerp(AppKit.VERDE, 0.14) if feito else Tema.LANCHONETE_CREME
	var h := AppKit.linha(AppKit.cartao(pai, fundo, 14), 16)
	h.get_parent().get_parent().name = "Projeto_" + id
	if not aberto:
		h.get_parent().get_parent().modulate = Color(1, 1, 1, 0.72)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col)
	col.add_child(AppKit.rot(Dados.t("sistema_" + id) + ("  ✓" if feito else ""), 23, AppKit.VERDE if feito else AppRede.COR))
	col.add_child(AppKit.paragrafo(Dados.t("projeto_%s_desc" % id, _numeros(id)), 17))
	if id == "campanha" and aberto:
		AppKit.escolha(col, Imperio.unidades().keys().map(func(u): return [u, Imperio.nome(u)]), unidade, AppRede.COR, func(u):
			unidade = u
			refazer.call(), 150)
	var motivo := Projetos.motivo(id, unidade)
	var lado := VBoxContainer.new()
	lado.custom_minimum_size.x = 230
	lado.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(lado)
	if not feito:
		var b := AppKit.botao(lado, "%s %s" % [Dados.t("projeto_fazer_campanha" if id == "campanha" else "projeto_fazer"), AppKit.dinheiro(Projetos.preco(id))], func():
			if Projetos.fazer(id, unidade):
				Visuais.tocar("comemoracao")
				Eventos.avisar(Dados.t("projeto_%s_feito" % id, {"nome": Imperio.nome(unidade)}), "bom")
			refazer.call(), Tema.SUCESSO.darkened(0.1), Vector2(230, 54), 18)
		b.name = "Fazer_" + id
		b.disabled = motivo != ""
	if motivo != "":
		var m := AppKit.paragrafo(motivo, 16, AppKit.VERDE if feito else Tema.fraco(0.8))
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lado.add_child(m)


## Os números de imperio.json que aparecem na explicação.
static func _numeros(id: String) -> Dictionary:
	var c := Projetos.cfg(id)
	match id:
		"central": return {"p": roundi(float(c["desconto"]) * 100.0)}
		"campanha": return {"p": roundi((float(c["movimento"]) - 1.0) * 100.0), "n": int(c["dias"])}
		"academia": return {"p": roundi((1.0 - float(c["curso_preco"])) * 100.0), "g": roundi((float(c["curso_ganho"]) - 1.0) * 100.0)}
		"bigode": return {"nome": Dados.t("rival_nome"), "v": AppKit.dinheiro(float(c["por_dia"]))}
		"solar": return {"p": roundi((1.0 - float(c["luz"])) * 100.0)}
		"transportadora": return {"p": roundi(float(c["desconto"]) * 100.0)}
		"fidelidade": return {"p": roundi(float(c["paciencia"]) * 100.0), "g": roundi(float(c["gorjeta"]) * 100.0)}
		"diretoria": return {"n": int(c["gerentes"]), "p": roundi((float(c["movimento"]) - 1.0) * 100.0)}
	return {}
