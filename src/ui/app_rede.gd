class_name AppRede
extends RefCounted
## Minha Rede: cada unidade com o dia de ontem, o caixa, a equipe, o gerente e as ordens dele, e o relatório do que
## aconteceu. Dá pra mexer de longe (dinheiro, ordens, conserto, equipe) ou ir até lá (Viagem).
## A aba Caminho mostra o que cada nível libera.

const COR := Color("#B5532E")

static var escolhida := ""
static var _renomeando := false


static func montar_rede(pc: TelaComputador, area: VBoxContainer) -> void:
	var refazer := func(): pc._mostrar_aba("rede")
	DiaUnidade.atualizar_rede()
	if not Imperio.unidades().has(escolhida):
		escolhida = Imperio.atual()
	var corpo := AppKit.linha(area, 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := AppKit.rolagem(corpo)
	esq.get_parent().custom_minimum_size.x = 380
	esq.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for id: String in Imperio.unidades():
		_cartao_unidade(esq, id, refazer)
	var vagas := Imperio.max_filiais() - Imperio.meus_terrenos().size()
	if not Imperio.liberado("filiais"):
		esq.add_child(AppKit.paragrafo(Dados.t("rede_travada", {"n": Imperio.nivel_do_sistema("filiais")}), 18, Tema.fraco(0.75)))
	else:
		for t: String in Imperio.meus_terrenos():
			if Imperio.situacao(t) != "filial":
				var c := AppKit.cartao(esq, Tema.CREME, 12)
				c.add_child(AppKit.rot(Imperio.nome_terreno(t), 18))
				c.add_child(AppKit.rot(Dados.t("imovel_sit_" + Imperio.situacao(t)), 16, Tema.fraco(0.7)))
		esq.add_child(AppKit.paragrafo(Dados.t("rede_cabem", {"n": maxi(vagas, 0)}), 17, Tema.fraco(0.75)))
		AppKit.botao(esq, Dados.t("rede_procurar"), func(): pc._mostrar_aba("imoveis"), PainelImovel.COR)
	_detalhe(AppKit.rolagem(corpo), escolhida, pc, refazer)


static func _ultimo(id: String) -> Dictionary:
	var rs: Array = Imperio.unidade(id).get("relatorios", [])
	return {} if rs.is_empty() else rs[-1]


static func _cartao_unidade(pai: Control, id: String, refazer: Callable) -> void:
	var u := Imperio.unidade(id)
	var r := _ultimo(id)
	var c := AppKit.cartao(pai, Tema.LANCHONETE_CREME.lerp(COR, 0.18) if id == escolhida else Tema.LANCHONETE_CREME, 12)
	c.get_parent().name = "Unidade_" + id
	var h := AppKit.linha(c)
	var n := AppKit.rot(Imperio.nome(id), 21, COR)
	n.clip_text = true
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	h.add_child(AppKit.rot(Dados.t("rede_nivel", {"n": Imperio.nivel_unidade(id)}), 16, Tema.fraco(0.7)))
	if id == Imperio.atual():
		c.add_child(AppKit.rot(Dados.t("rede_aqui"), 16, AppKit.VERDE))
	else:
		var g := Imperio.gerente(id)
		c.add_child(AppKit.rot(Dados.t("rede_sem_gerente") if g.is_empty() else Dados.t("rede_gerente", {"nome": g["nome"]}), 16, AppKit.VERMELHO if g.is_empty() else Tema.fraco(0.75)))
	if Jogo.fracao_dia > 0.0:
		var hoje := DiaUnidade.parcial(id)
		AppKit.par(c, Dados.t("rede_hoje"), "%d · %s" % [hoje["clientes"], AppKit.dinheiro(hoje["vendas"])], AppKit.VERDE if hoje["clientes"] > 0 else Tema.TEXTO, 17)
	if not r.is_empty():
		AppKit.par(c, Dados.t("rede_ontem"), AppKit.dinheiro(float(r["lucro"])), AppKit.cor_do_valor(float(r["lucro"])), 17)
	AppKit.par(c, Dados.t("rede_caixa"), AppKit.dinheiro(float(Imperio.campo(id, "dinheiro"))), Tema.TEXTO, 17)
	var hc := AppKit.linha(c)
	hc.add_child(AppKit.rot(Dados.t("rede_condicao"), 15, Tema.fraco(0.7)))
	var p := float(u.get("condicao", 100.0))
	AppKit.barra(hc, p / 100.0, AppKit.VERDE if p > 60.0 else (Color("#E0A030") if p > 45.0 else AppKit.VERMELHO), 11.0)
	if id != escolhida:
		AppKit.botao(c, Dados.t("rede_abrir"), func():
			escolhida = id
			_renomeando = false
			refazer.call(), Tema.CREME, Vector2(0, 40), 16)


static func _detalhe(v: VBoxContainer, id: String, pc: TelaComputador, refazer: Callable) -> void:
	v.name = "Detalhe"
	var u := Imperio.unidade(id)
	var h := AppKit.linha(v)
	if _renomeando:
		var campo := LineEdit.new()
		campo.text = Imperio.nome(id)
		campo.max_length = 24
		campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(campo)
		var ok := func(_t := ""):
			Imperio.renomear(id, campo.text)
			if id == Imperio.atual() and pc.loja != null:
				pc.loja.refazer_fachada()
			_renomeando = false
			refazer.call()
		campo.text_submitted.connect(ok)
		AppKit.botao(h, "OK", ok, Tema.SUCESSO, Vector2(80, 46))
	else:
		var n := AppKit.rot(Imperio.nome(id), 30, COR)
		n.clip_text = true
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		AppKit.botao(h, Dados.t("rede_renomear"), func():
			_renomeando = true
			refazer.call(), Tema.CREME, Vector2(120, 42), 16)
		if id == Imperio.atual() and pc.loja != null:
			var marca := AppKit.botao(h, Dados.t("ident_abrir"), func(): TelaFachada.abrir(pc.loja), Tema.SUCESSO.darkened(0.15), Vector2(190, 46), 17)
			marca.name = "FachadaMarca"
		if id != Imperio.atual() and pc.loja != null:
			var ir := AppKit.botao(h, Dados.t("rede_visitar"), func(): Viagem.ir(pc.loja, id), Tema.SUCESSO.darkened(0.15), Vector2(170, 46))
			ir.name = "Visitar"
	if Jogo.fracao_dia > 0.0:
		_hoje(v, id)
	# o dinheiro do último dia
	var rs: Array = u.get("relatorios", [])
	var dois := AppKit.linha(v, 12)
	var contas := AppKit.cartao(dois)
	if rs.is_empty():
		contas.add_child(AppKit.paragrafo(Dados.t("rede_sem_relatorio"), 18, Tema.fraco(0.75)))
	else:
		var r: Dictionary = rs[-1]
		contas.add_child(AppKit.rot(Dados.t("rede_dia", {"n": int(r["dia"])}), 20, COR))
		AppKit.par(contas, Dados.t("rede_clientes"), str(int(r["clientes"])) + ("" if int(r.get("perdidos", 0)) == 0 else "  (%s)" % Dados.t("rede_perdidos", {"n": int(r["perdidos"])})), Tema.TEXTO, 17)
		AppKit.par(contas, Dados.t("rede_receita"), AppKit.dinheiro(float(r["vendas"]) + float(r.get("gorjetas", 0))), AppKit.VERDE, 17)
		for k in ["cmv" if r.has("cmv") else "compras", "salarios", "fixo"]:  # a loja de prateleira desconta o que saiu
			AppKit.par(contas, Dados.t("rede_" + k), AppKit.dinheiro(-float(r.get(k, 0))), AppKit.VERMELHO, 17)
		AppKit.par(contas, Dados.t("rede_lucro"), AppKit.dinheiro(float(r["lucro"])), AppKit.cor_do_valor(float(r["lucro"])), 21)
	var graf := AppKit.cartao(dois)
	graf.add_child(AppKit.rot(Dados.t("rede_ultimos"), 20, COR))
	AppKit.grafico(graf, rs.map(func(r): return float(r["lucro"])), 128.0)
	var est := Vector2i.ZERO
	for q in (Imperio.campo(id, "estoque_estacao") as Dictionary).values():
		est.x += int(q)
	for q in (Imperio.campo(id, "estoque_reserva") as Dictionary).values():
		est.y += int(q)
	if Imperio.negocio(id).eh_varejo():
		var contar := func():
			var n := 0
			for e: Dictionary in Mercadoria.expositores():
				for vaga: Dictionary in Mercadoria.vagas(e):
					n += Mercadoria.na_vaga(vaga)
			AppKit.par(graf, Dados.t("rede_estoque"), Dados.t("rede_estoque_pecas", {"n": n, "r": Mercadoria.ocupado()}), Tema.TEXTO, 16)
		if id == Imperio.atual():
			contar.call()
		else:
			Imperio._dentro(Imperio.estado_de(id), contar)
	else:
		AppKit.par(graf, Dados.t("rede_estoque"), Dados.t("rede_estoque_v", {"p": est.x, "c": est.y}), Tema.TEXTO, 16)
	AppKit.par(graf, Dados.t("rede_nota"), "%.1f / 5" % float(Imperio.campo(id, "reputacao")), Tema.TEXTO, 16)
	# o que o gerente contou
	if not rs.is_empty() and not (rs[-1].get("fatos", []) as Array).is_empty():
		var c := AppKit.cartao(v)
		c.name = "Relatorio"
		var g := Imperio.gerente(id)
		c.add_child(AppKit.rot(Dados.t("rede_recado") if g.is_empty() else Dados.t("rede_recado_de", {"nome": g["nome"]}), 20, COR))
		for f: Dictionary in rs[-1]["fatos"]:
			c.add_child(AppKit.paragrafo("• " + Dados.t(str(f["chave"]), f.get("args", {})), 17, {"ruim": AppKit.VERMELHO, "bom": AppKit.VERDE}.get(str(f.get("tom", "")), Tema.TEXTO)))
	if id != Imperio.atual():
		_ordens(v, u, id, refazer)
	_dinheiro(v, id, refazer)
	_equipe(v, id, refazer)


## O dia que está correndo: o que já entrou e o que está dando errado agora.
static func _hoje(v: VBoxContainer, id: String) -> void:
	var h := DiaUnidade.parcial(id)
	var c := AppKit.cartao(v)
	c.get_parent().name = "Hoje"
	c.add_child(AppKit.rot(Dados.t("rede_hoje_ate"), 20, COR))
	AppKit.par(c, Dados.t("rede_clientes"), str(h["clientes"]) + ("" if h["perdidos"] == 0 else "  (%s)" % Dados.t("rede_perdidos", {"n": h["perdidos"]})), Tema.TEXTO, 17)
	AppKit.par(c, Dados.t("rede_receita"), AppKit.dinheiro(h["vendas"]), AppKit.VERDE, 17)
	for f: Dictionary in h["fatos"]:
		if str(f.get("tom", "")) == "ruim":
			c.add_child(AppKit.paragrafo("• " + Dados.t(str(f["chave"]), f.get("args", {})), 17, AppKit.VERMELHO))


static func _ordens(v: VBoxContainer, u: Dictionary, id: String, refazer: Callable) -> void:
	var c := AppKit.cartao(v)
	c.get_parent().name = "Ordens"
	c.add_child(AppKit.rot(Dados.t("rede_ordens"), 20, COR))
	c.add_child(AppKit.paragrafo(Dados.t("rede_ordens_dica"), 16, Tema.fraco(0.75)))
	var ordens: Dictionary = u.get_or_add("ordens", Imperio.ORDENS.duplicate())
	var fluxo := HFlowContainer.new()
	fluxo.add_theme_constant_override("h_separation", 6)
	fluxo.add_theme_constant_override("v_separation", 6)
	c.add_child(fluxo)
	for k in ["repor", "contratar", "demitir", "consertar", "remeter"]:
		var ligado := bool(ordens.get(k, Imperio.ORDENS[k]))
		var b := AppKit.botao(fluxo, Dados.t("ordem_" + k) + ": " + Dados.t("ordem_sim" if ligado else "ordem_nao"), func():
			ordens[k] = not ligado
			Jogo.salvar()
			refazer.call(), Tema.SUCESSO.darkened(0.1) if ligado else Tema.CREME, Vector2(180, 44), 16)
		b.name = "Ordem_" + k
	c.add_child(AppKit.rot(Dados.t("ordem_limite"), 17, Tema.fraco(0.8)))
	AppKit.escolha(c, [80, 160, 300, 600].map(func(q): return [float(q), "R$ %d" % roundi(Imperio.negocio(id).limite_de_compra({"limite": q}, int((Imperio.campo(id, "layout") as Dictionary).get("ampliacao", 0))))]), float(ordens.get("limite", 160.0)), COR, func(q):
		ordens["limite"] = q
		Jogo.salvar()
		refazer.call(), 96)
	var falta := 100.0 - float(u.get("condicao", 100.0))
	if falta > 8.0:
		var preco := Imperio.preco_conserto()
		var b := AppKit.botao(c, Dados.t("rede_consertar", {"v": Dados.reais(preco)}), func():
			if Imperio.mandar_consertar(id):
				Visuais.tocar("contratou")
			refazer.call(), Tema.CREME, Vector2(0, 44), 17)
		b.disabled = Banco.disponivel() < preco


static func _dinheiro(v: VBoxContainer, id: String, refazer: Callable) -> void:
	var c := AppKit.cartao(v)
	c.get_parent().name = "Dinheiro"
	c.add_child(AppKit.rot(Dados.t("rede_mover", {"v": Dados.reais(Banco.conta())}), 20, COR))
	for sentido in [1.0, -1.0]:
		var h := AppKit.linha(c, 6)
		var l := AppKit.rot(Dados.t("rede_mandar" if sentido > 0.0 else "rede_buscar"), 17, Tema.fraco(0.8))
		l.custom_minimum_size.x = 230
		h.add_child(l)
		for q in [50.0, 200.0, 500.0]:
			var tem := Banco.conta() if sentido > 0.0 else float(Imperio.campo(id, "dinheiro"))
			var b := AppKit.botao(h, "R$ %d" % int(q), func():
				if Banco.transferir(id, q * sentido):
					Visuais.tocar("pop_ui")
				refazer.call(), Tema.CREME, Vector2(92, 42), 16)
			b.name = ("Mandar" if sentido > 0.0 else "Buscar") + str(int(q))
			b.disabled = tem < q


static func _equipe(v: VBoxContainer, id: String, refazer: Callable) -> void:
	var c := AppKit.cartao(v)
	c.get_parent().name = "Equipe"
	var lista := Imperio.equipe(id)
	c.add_child(AppKit.rot(Dados.t("rede_equipe", {"n": lista.size()}), 20, COR))
	if lista.is_empty():
		c.add_child(AppKit.paragrafo(Dados.t("rede_equipe_vazia"), 17, Tema.fraco(0.75)))
	var outras := Imperio.unidades().keys().filter(func(k): return k != id)
	for f: Dictionary in lista:
		var h := AppKit.linha(c, 8)
		var n := AppKit.rot("%s · %s · %d" % [f["nome"], Dados.t("funcao_" + str(f["funcao"])), int(Carreira.nota(f))], 17)
		n.clip_text = true
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		for o in outras.slice(0, 3):
			var b := AppKit.botao(h, "→ " + Imperio.nome(o), func():
				if Imperio.transferir_funcionario(f, id, o):
					Eventos.avisar(Dados.t("rede_transferiu", {"nome": f["nome"], "para": Imperio.nome(o)}), "bom")
				refazer.call(), Tema.CREME, Vector2(120, 40), 14)
			b.name = "Mover_%s_%s" % [f.get("id", f["nome"]), o]
			b.clip_text = true
			if not Imperio.tem_vaga(o, str(f["funcao"])):
				b.disabled = true
				b.tooltip_text = Dados.t("rede_sem_vaga", {"loja": Imperio.nome(o), "cargo": Dados.t("funcao_" + str(f["funcao"]))})


# --- Caminho: o que cada nível libera -------------------------------------------------------------

## Tudo que o nível `n` libera, em grupos: [{grupo, itens: [texto]}].
static func do_nivel(n: int) -> Array:
	var grupos: Array = []
	var sistemas := sistemas_do_nivel(n)
	if not sistemas.is_empty():
		grupos.append({"grupo": "caminho_sistemas", "itens": sistemas})
	var moveis: Array = Dados.progressao.get("moveis", {}).keys().filter(func(m): return Jogo.nivel_movel(m) == n and Dados.construcao["pecas"].has(m)).map(func(m): return Dados.t("peca_" + str(m)))
	var obras: Array = Obra.missoes().filter(func(m): return int(m.get("nivel", 1)) == n).map(func(m): return Dados.t("obra_m_%s_titulo" % m["id"]))
	if not obras.is_empty():
		grupos.append({"grupo": "caminho_obras", "itens": obras})
	for tipo in ["ingredientes", "equipamentos"]:
		var tabela: Dictionary = Dados.progressao.get(tipo, {})
		var itens := tabela.keys().filter(func(i): return int(tabela[i].get("nivel", 1)) == n and not tabela[i].get("acompanha", false)) \
			.map(func(i): return Dados.nome_ingrediente(i) if tipo == "ingredientes" else Dados.t("eq_" + str(i)))
		if not itens.is_empty():
			grupos.append({"grupo": "pc_grupo_" + tipo, "itens": itens})
	var chapeus: Array = Dados.progressao.get("chapeus", []).filter(func(c): return int(c["nivel"]) == n).map(func(c): return Dados.t("chapeu_" + str(c["id"])))
	if not chapeus.is_empty():
		grupos.append({"grupo": "caminho_chapeus", "itens": chapeus})
	if not moveis.is_empty():
		grupos.append({"grupo": "pc_aba_moveis", "itens": moveis})
	return grupos


## Banco, filiais, gerente, portes, cargos: os nomes do que abre no nível `n`.
static func sistemas_do_nivel(n: int) -> Array:
	var sistemas: Array = Imperio.cfg().get("sistemas", {}).keys().filter(func(s): return Imperio.nivel_do_sistema(s) == n).map(func(s): return Dados.t("sistema_" + s))
	for p in Imperio.cfg().get("portes", {}):
		if int(Imperio.porte(p).get("nivel", 1)) == n:
			sistemas.append(Dados.t("sistema_porte", {"porte": Dados.t("porte_" + p)}))
	if n > 1 and Imperio.max_filiais(n) > Imperio.max_filiais(n - 1):
		sistemas.append(Dados.t("sistema_filiais_n", {"n": Imperio.max_filiais(n)}))
	for f in Dados.cfg("nivel_funcao", {}):
		if int(Dados.cfg("nivel_funcao", {})[f]) == n:
			sistemas.append(Dados.t("sistema_cargo", {"cargo": Dados.t("funcao_" + str(f))}))
	return sistemas


static func montar_caminho(_pc: TelaComputador, area: VBoxContainer) -> void:
	var niveis: Array = Dados.progressao.get("niveis", [])
	var topo := AppKit.linha(area)
	topo.add_child(AppKit.rot(Dados.t("caminho_nivel", {"n": Jogo.nivel}), 26, COR))
	var de := Jogo.xp_do_nivel(Jogo.nivel)
	var ate := Jogo.xp_do_nivel(Jogo.nivel + 1)
	AppKit.barra(topo, float(Jogo.xp - de) / (ate - de) if ate > de else 1.0, COR, 22.0)
	topo.add_child(AppKit.rot("%d / %d XP" % [Jogo.xp, ate] if ate > de else Dados.t("caminho_topo"), 18, Tema.fraco(0.75)))
	var v := AppKit.rolagem(area)
	# o que vem pela frente primeiro; o que já é seu fica no fim
	for n: int in range(Jogo.nivel + 1, niveis.size() + 1) + range(Jogo.nivel, 0, -1):
		var grupos := do_nivel(n)
		if grupos.is_empty():
			continue
		var passou := n <= Jogo.nivel
		var c := AppKit.cartao(v, Tema.LANCHONETE_CREME.lerp(COR, 0.2) if n == Jogo.nivel + 1 else Tema.LANCHONETE_CREME, 12)
		c.get_parent().name = "Nivel_%d" % n
		if passou:
			c.get_parent().modulate = Color(1, 1, 1, 0.72)
		c.add_child(AppKit.rot(Dados.t("caminho_titulo", {"n": n}) + ("  ✓" if passou else ""), 21, AppKit.VERDE if passou else COR))
		for g in grupos:
			c.add_child(AppKit.paragrafo("%s: %s" % [Dados.t(g["grupo"]), ", ".join(g["itens"])], 17))
