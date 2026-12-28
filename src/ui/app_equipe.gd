class_name AppEquipe
extends RefCounted
## O app Vagas & Cia do computador: as cartas da equipe, a ficha completa de cada um (habilidades, cursos,
## especialização, desempenho, histórico, aumento e demissão) e o recrutamento com 3 candidatos lado a lado.
## As regras estão em Carreira; as peças da carta, em CartaFuncionario.

static var aba := "time"  # "time", "vagas" ou "operacao"
static var aberto := ""  # id de quem está com a ficha aberta
static var cargo := ""  # cargo escolhido no recrutamento
static var curso_de := ""  # habilidade com a escolha de curso aberta na ficha
static var demitindo := false
static var _pc := 0  # computador que está aberto: ligou de novo, a ficha fecha

const LARGURA := 1256.0
static var _rng := RandomNumberGenerator.new()


static func montar(pc: TelaComputador, area: VBoxContainer) -> void:
	_rng.randomize()
	if _pc != pc.get_instance_id():
		_pc = pc.get_instance_id()
		aberto = ""
		curso_de = ""
		demitindo = false
	var dia_libera := 1 if Jogo.demo else int(Dados.cfg("dia_libera_contratacao", 2))
	if Jogo.dia < dia_libera and Jogo.funcionarios.is_empty():
		area.add_child(Tema.rotulo(Dados.t("pc_contratacao_bloqueada", {"dia": dia_libera}), 24, Tema.fraco(0.75)))
		return
	var foto := FotoFuncionario.new()  # mora na área: some junto com a tela
	area.add_child(foto)
	var d := _aberto()
	if not d.is_empty():
		_ficha(pc, area, foto, d)
		return
	aberto = ""
	_abas(pc, area)
	if aba == "vagas" and Jogo.dia >= dia_libera:
		_vagas(pc, area, foto)
	elif aba == "operacao":
		PainelOperacao.montar(pc, area, foto)
	else:
		_time(pc, area, foto)


static func _aberto() -> Dictionary:
	for f in Jogo.funcionarios:
		Carreira.garantir(f)
		if str(f["id"]) == aberto:
			return f
	return {}


static func _refazer(pc: TelaComputador) -> void:
	pc._mostrar_aba("equipe")


static func abrir_ficha(pc: TelaComputador, id: String) -> void:
	aberto = id
	curso_de = ""
	demitindo = false
	PainelOperacao.remanejando = false
	_refazer(pc)


static func abrir_vagas(pc: TelaComputador, funcao: String) -> void:
	aberto = ""
	aba = "vagas"
	cargo = funcao
	_refazer(pc)


static func _abas(pc: TelaComputador, area: VBoxContainer) -> void:
	var h := CartaFuncionario._fileira(8)
	area.add_child(h)
	for a in ["time", "vagas", "operacao"]:
		var b := Tema.botao(Dados.t("equipe_aba_" + a), func():
			aba = a
			_refazer(pc), Vector2(200, 46))
		b.name = "Equipe_" + a
		Tema.letra(b, 20)
		Tema.pintar_botao(b, Tema.DESTAQUE.darkened(0.1) if a == aba else Tema.CREME)
		h.add_child(b)
	if aba == "vagas":
		var preco := Carreira.custo_renovar()
		var dica := CartaFuncionario.linha(Dados.t("equipe_renova_dia"), 17, Tema.fraco(0.85))
		dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(dica)
		var outros := Tema.botao(Dados.t("equipe_renovar", {"v": "%.0f" % preco}), renovar.bind(pc), Vector2(220, 46))
		outros.name = "Renovar"
		outros.disabled = Jogo.dinheiro < preco or (cargo != "" and _trava(cargo) != "")
		Tema.letra(outros, 18)
		h.add_child(outros)
		return
	var folha := 0.0
	for f in Jogo.funcionarios:
		folha += Carreira.salario_do_dia(f)
	var l := CartaFuncionario.linha(Dados.t("equipe_folha", {"n": Jogo.funcionarios.size(), "v": "%.0f" % folha}), 20, Tema.fraco(0.85))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l)


## Trava do cargo: "" ou o texto de por que ainda não dá.
static func _trava(funcao: String) -> String:
	var n := int(Dados.cfg("nivel_funcao", {}).get(funcao, 1))
	return "" if Progressao.nivel_rede() >= n else Dados.t("equipe_nivel_loja", {"n": n})


static func _rolar(pai: Control, colunas := 3) -> GridContainer:
	var r := ScrollContainer.new()
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pai.add_child(r)
	var g := GridContainer.new()
	g.columns = colunas
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	r.add_child(g)
	return g


# --- Minha equipe -------------------------------------------------------------------

static func _time(pc: TelaComputador, area: VBoxContainer, foto: FotoFuncionario) -> void:
	var g := _rolar(area)
	var tam := Vector2(LARGURA / 3.0 - 12.0, 262.0 * Acesso.escala_texto)
	for funcao in Negocio.atual().cargos():  # os do mesmo cargo juntos
		for f in Jogo.do_cargo(funcao):
			g.add_child(CartaFuncionario.deitada(f, foto, tam, abrir_ficha.bind(pc, str(f["id"]))))
	for funcao in Negocio.atual().cargos():  # primeiro os cargos sem ninguém; depois onde cabe mais um
		if not Jogo.tem_funcionario(funcao):
			g.add_child(CartaFuncionario.vaga(funcao, tam, _trava(funcao), abrir_vagas.bind(pc, funcao)))
	for funcao in Negocio.atual().cargos():
		if Jogo.tem_funcionario(funcao) and Jogo.tem_vaga(funcao):
			g.add_child(CartaFuncionario.vaga(funcao, tam, _trava(funcao), abrir_vagas.bind(pc, funcao), _ocupadas(funcao)))


## "2 de 3": quantos tem e quantos cabem.
static func _ocupadas(funcao: String) -> String:
	return Dados.t("equipe_ocupadas", {"a": Operacao.ocupacao(Jogo.do_cargo(funcao)), "b": Negocio.atual().limite_cargo(funcao, Jogo.layout)})


# --- Recrutamento ---------------------------------------------------------------------

static func _vagas(pc: TelaComputador, area: VBoxContainer, foto: FotoFuncionario) -> void:
	if cargo == "" or _trava(cargo) != "":
		for f in Negocio.atual().cargos():  # começa por uma vaga aberta
			if _trava(f) == "" and not Jogo.tem_funcionario(f):
				cargo = f
				break
	if cargo == "":
		cargo = "zelador"
	var h := HFlowContainer.new()  # com oito cargos (ou letra grande) os que não cabem descem pra outra fileira
	h.add_theme_constant_override("h_separation", 6)
	h.add_theme_constant_override("v_separation", 6)
	area.add_child(h)
	for f in Negocio.atual().cargos():
		var trava := _trava(f)
		var b := Tema.botao("%s · %s" % [Dados.t("funcao_" + f), _ocupadas(f)] if trava == "" else trava, abrir_vagas.bind(pc, f), Vector2(150, 42))
		b.name = "Cargo_" + f
		b.disabled = trava != ""
		b.tooltip_text = "%s: %s" % [Dados.t("funcao_" + f), Dados.t("pc_dica_" + f)]
		Tema.letra(b, 16)
		Tema.pintar_botao(b, Tema.LANCHONETE_VERDE if f == cargo else Tema.CREME)
		h.add_child(b)
	if _trava(cargo) != "":
		area.add_child(Tema.rotulo(_trava(cargo), 22, Tema.fraco(0.8)))
		return
	var cheio := not Jogo.tem_vaga(cargo)
	var aviso := Dados.t("pc_dica_" + cargo)
	if cheio:
		aviso = Dados.t("equipe_cargo_max", {"cargo": Dados.t("funcao_" + cargo), "nomes": ", ".join(Jogo.do_cargo(cargo).map(func(f): return str(f.get("nome", ""))))}) \
			+ " " + Negocio.atual().motivo_limite(cargo, Jogo.layout)
	elif Jogo.turno_com_vaga(cargo) != "dia":
		aviso = Dados.t("oper_vaga_meio", {"turno": Dados.t("oper_turno_" + Jogo.turno_com_vaga(cargo)).to_lower()})
	elif Jogo.tem_funcionario(cargo):
		aviso = Dados.t("equipe_mais_" + cargo)
	area.add_child(CartaFuncionario.linha(aviso, 17, Tema.DESTAQUE if cheio else Tema.fraco(0.85)))
	var lista := Carreira.vagas(_rng, cargo)
	var melhores := {"nota": 0.0}
	for c in lista:
		melhores["nota"] = maxf(melhores["nota"], Carreira.nota(c))
		for id in Carreira.atributos_do_cargo(cargo):
			melhores[id] = maxf(float(melhores.get(id, 0.0)), Carreira.atributo(c, id))
	var g := _rolar(area, maxi(lista.size(), 1))
	for c in lista:
		var bt := Tema.botao(Dados.t("equipe_custo", {"v": "%.0f" % float(c.get("custo", 0))}), contratar.bind(pc, c), Vector2(0, 46))
		bt.name = "Contratar"
		bt.disabled = cheio or Jogo.dinheiro < float(c.get("custo", 0))
		Tema.letra(bt, 21)
		Tema.pintar_botao(bt, Tema.LANCHONETE_VERDE)
		var carta := CartaFuncionario.em_pe(c, foto, Vector2(LARGURA / 3.0 - 14.0, 440), melhores, bt)
		carta.name = "Candidato%d" % g.get_child_count()
		g.add_child(carta)


static func renovar(pc: TelaComputador) -> void:
	if Jogo.gastar(Carreira.custo_renovar(), "contratacao"):
		Carreira.renovar_vagas(_rng, cargo)
		Visuais.tocar("pop_ui", -4.0)
		Jogo.salvar()
	_refazer(pc)


static func contratar(pc: TelaComputador, c: Dictionary) -> void:
	if not Jogo.tem_vaga(str(c["funcao"])) or not Jogo.gastar(float(c.get("custo", 0)), "contratacao"):
		return
	var primeira := Jogo.funcionarios.is_empty()
	(Jogo.vagas["listas"][str(c["funcao"])] as Array).erase(c)
	Jogo.contratar(c)
	Jogo.salvar()
	Visuais.tocar("contratou")
	aba = "time"
	cargo = ""
	if not primeira or pc.loja == null:
		Eventos.avisar(Dados.t("evento_contratou", {"nome": c["nome"]}).get_slice("\n", 0), "bom")
		_refazer(pc)
		return
	var popup := TelaEvento.new()
	popup.loja = pc.loja
	popup.texto_titulo = Dados.t("evento_contratou_titulo")
	popup.texto = Dados.t("evento_contratou", {"nome": c["nome"]})
	pc.loja.abrir_tela(popup)


# --- Ficha completa ---------------------------------------------------------------------

static func _painel(pai: Control, titulo_: String, largura := 0.0) -> VBoxContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = largura
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", CartaFuncionario.caixa(Tema.LANCHONETE_CREME, Color(Tema.BORDA, 0.6), 2, 11.0))
	pai.add_child(p)
	var v := CartaFuncionario._coluna(5)
	p.add_child(v)
	if titulo_ != "":
		v.add_child(CartaFuncionario.linha(titulo_, 20, Tema.DESTAQUE))
	return v


static func _ficha(pc: TelaComputador, area: VBoxContainer, foto: FotoFuncionario, d: Dictionary) -> void:
	var h := CartaFuncionario._fileira(12)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(h)
	_ficha_esquerda(pc, h, foto, d)
	var rolar := ScrollContainer.new()  # duas características e escolha pendente passam um pouco da janela
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolar.custom_minimum_size.x = 520
	h.add_child(rolar)
	var meio := CartaFuncionario._coluna(8)
	rolar.add_child(meio)
	_ficha_habilidades(pc, meio, d)
	if demitindo:
		_ficha_demitir(pc, meio, d)
	elif curso_de != "":
		_ficha_curso(pc, meio, d)
	else:
		PainelOperacao.na_ficha(pc, meio, d)
		_ficha_especial(pc, meio, d)
	var dir := CartaFuncionario._coluna(10)
	dir.custom_minimum_size.x = 400
	h.add_child(dir)
	_ficha_desempenho(dir, d)
	_ficha_historico(dir, d)


static func _ficha_esquerda(pc: TelaComputador, pai: Control, foto: FotoFuncionario, d: Dictionary) -> void:
	var v := CartaFuncionario._coluna(6)
	v.custom_minimum_size.x = 268
	v.size_flags_horizontal = Control.SIZE_FILL
	pai.add_child(v)
	var volta := Tema.botao(Dados.t("equipe_voltar"), abrir_ficha.bind(pc, ""), Vector2(0, 42))
	volta.name = "Voltar"
	Tema.letra(volta, 18)
	Tema.por_icone(volta, "seta_esq", 26)
	v.add_child(volta)
	v.add_child(CartaFuncionario.retrato(d, foto, Vector2(268, 228)))
	v.add_child(CartaFuncionario.linha(str(d.get("nome", "")), 28, Color.TRANSPARENT, true))
	v.add_child(CartaFuncionario.linha("%s · %s" % [Dados.t("funcao_" + str(d["funcao"])), Dados.t("raridade_" + Carreira.RARIDADES[Carreira.raridade(d)])],
		17, CartaFuncionario.cor(d).darkened(0.25), true))
	var linha := CartaFuncionario._fileira(6)
	v.add_child(linha)
	linha.add_child(CartaFuncionario.humor(d, 16))
	var sal := CartaFuncionario.linha(Dados.t("equipe_salario", {"v": "%.0f" % Carreira.salario_do_dia(d)}), 19)
	sal.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	sal.size_flags_horizontal = Control.SIZE_SHRINK_END
	linha.add_child(sal)
	var estado := Tema.rotulo(_estado(d), 15, Tema.DESTAQUE if Carreira.em_treino(d) else Tema.fraco(0.85))
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.custom_minimum_size.x = 260
	v.add_child(estado)
	var mais := roundf(maxf(float(d.get("salario", 0)) * float(Carreira.cfg().get("aumento", 0.15)), 1.0))
	var aum := Tema.botao(Dados.t("pc_dar_aumento", {"v": "%.0f" % mais}), dar_aumento.bind(pc, d), Vector2(0, 46))
	aum.name = "Aumento"
	aum.disabled = not Carreira.pode_dar_aumento(d)
	Tema.letra(aum, 19)
	v.add_child(aum)
	var dem := Tema.botao(Dados.t("equipe_demitir"), func():
		demitindo = not demitindo
		curso_de = ""
		_refazer(pc), Vector2(0, 42))
	dem.name = "Demitir"
	Tema.letra(dem, 17)
	Tema.pintar_botao(dem, Tema.ALERTA.darkened(0.1))
	v.add_child(dem)


static func _estado(d: Dictionary) -> String:
	if Carreira.em_treino(d):
		return Dados.t("equipe_estado_curso", {"hab": Dados.t("atr_" + str(d["treino"]["atributo"])), "n": int(d["treino"]["falta"])})
	if Jogo.fase == "aberta" and Carreira.fora(d):
		return Dados.t("oper_fora_do_turno", {"turno": Dados.t("oper_turno_" + Operacao.turno(d)).to_lower()})
	if float(d.get("salario", 0)) < Carreira.salario_mercado(d) - 0.5:
		return Dados.t("equipe_estado_mal_pago", {"v": "%.0f" % Carreira.salario_mercado(d)})
	return Dados.t("equipe_estado_trabalhando" if Jogo.fase in ["aberta", "fechando"] else "equipe_estado_descanso")


static func _ficha_habilidades(pc: TelaComputador, pai: Control, d: Dictionary) -> void:
	var v := _painel(pai, Dados.t("equipe_habilidades"))
	for id in Carreira.atributos_do_cargo(str(d["funcao"])):
		var h := CartaFuncionario._fileira(8)
		v.add_child(h)
		var col := CartaFuncionario._coluna(0)
		h.add_child(col)
		col.add_child(CartaFuncionario.barra(str(id), Carreira.atributo(d, id), 18))
		col.add_child(CartaFuncionario.linha(Dados.t("atr_dica_" + str(id)), 14, Tema.fraco(0.75)))
		var b := Tema.botao(Dados.t("equipe_treinar"), func():
			curso_de = "" if curso_de == str(id) else str(id)
			demitindo = false
			_refazer(pc), Vector2(104, 40))
		b.name = "Treinar_" + str(id)
		b.disabled = Carreira.em_treino(d)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Tema.letra(b, 16)
		Tema.pintar_botao(b, Tema.LANCHONETE_VERDE if curso_de == str(id) else Tema.CREME)
		h.add_child(b)
	var xp := CartaFuncionario._fileira(8)
	v.add_child(xp)
	var maximo := Carreira.nivel(d) >= Carreira.nivel_max()
	var txt := CartaFuncionario.linha("★%d · %s" % [Carreira.nivel(d), Dados.t("equipe_xp_max") if maximo else
		Dados.t("equipe_xp", {"a": int(d.get("xp", 0)), "b": Carreira.xp_para(Carreira.nivel(d))})], 16)
	xp.add_child(txt)
	xp.add_child(CartaFuncionario.trilho(Carreira.progresso(d), CartaFuncionario.CORES[4], 14))


static func _ficha_especial(pc: TelaComputador, pai: Control, d: Dictionary) -> void:
	var v := _painel(pai, Dados.t("equipe_caracteristicas"))
	for tr in Carreira.traits(d):
		v.add_child(CartaFuncionario.linha(Dados.t("trait_" + tr), 17))
		var l := Tema.rotulo(Dados.t("trait_dica_" + tr), 14, Tema.fraco(0.8))
		l.custom_minimum_size.x = 460
		v.add_child(l)
	var e := _painel(pai, Dados.t("equipe_especializacao"))
	var hs := CartaFuncionario._fileira(8)
	for hab in Carreira.habilidades(d):
		hs.add_child(CartaFuncionario.etiqueta(Dados.t("hab_" + str(hab)), CartaFuncionario.CORES[4], 16, Dados.t("hab_dica_" + str(hab)), true))
	if Carreira.qualidade(d) > 0:
		hs.add_child(CartaFuncionario.etiqueta(Dados.t("qualidade_%d" % Carreira.qualidade(d)), CartaFuncionario.CORES[2], 16, "", true))
	if hs.get_child_count() > 0:
		e.add_child(hs)
	else:
		hs.free()
	if Carreira.escolhas_pendentes(d) > 0:
		e.add_child(CartaFuncionario.linha(Dados.t("equipe_especial_escolha"), 16, Tema.DESTAQUE))
		var lado := CartaFuncionario._fileira(8)
		e.add_child(lado)
		for hab in Carreira.opcoes(d):
			var h := CartaFuncionario._coluna(6)
			lado.add_child(h)
			var b := Tema.botao(Dados.t("hab_" + str(hab)), escolher.bind(pc, d, str(hab)), Vector2(0, 38))
			b.name = "Especial_" + str(hab)
			Tema.letra(b, 16)
			Tema.pintar_botao(b, CartaFuncionario.CORES[4].darkened(0.1))
			h.add_child(b)
			var l := Tema.rotulo(Dados.t("hab_dica_" + str(hab)), 13, Tema.fraco(0.85))
			l.custom_minimum_size.x = 140
			h.add_child(l)
	else:
		for marco in Carreira.cfg().get("niveis_habilidade", [3, 6, 9]):
			if Carreira.nivel(d) < int(marco):
				e.add_child(CartaFuncionario.linha(Dados.t("equipe_especial_proxima", {"n": int(marco)}), 16, Tema.fraco(0.8)))
				break


static func _ficha_curso(pc: TelaComputador, pai: Control, d: Dictionary) -> void:
	var v := _painel(pai, Dados.t("equipe_treinar_em", {"hab": Dados.t("atr_" + curso_de)}))
	var trava := ""
	if not Imperio.liberado("treino"):
		trava = Dados.t("equipe_curso_nivel", {"n": Imperio.nivel_do_sistema("treino")})
	elif Jogo.fase != "fechada":
		trava = Dados.t("equipe_curso_fechada")
	elif not Carreira.pode_treinar(d, curso_de, "rapido"):
		trava = Dados.t("equipe_curso_teto")
	for curso in Carreira.cfg().get("cursos", {}):
		var preco := Carreira.custo_curso(d, curso)
		var h := CartaFuncionario._fileira(10)
		v.add_child(h)
		var col := CartaFuncionario._coluna(0)
		h.add_child(col)
		col.add_child(CartaFuncionario.linha(Dados.t("equipe_curso_" + str(curso)), 19))
		col.add_child(CartaFuncionario.linha(Dados.t("equipe_curso_info", {"n": roundi(Carreira.ganho_curso(d, curso_de, curso)), "dias": Carreira.dias_curso(curso)}), 16, Tema.fraco(0.85)))
		var b := Tema.botao("R$ %.0f" % preco, matricular.bind(pc, d, curso_de, str(curso)), Vector2(130, 48))
		b.name = "Curso_" + str(curso)
		b.disabled = trava != "" or Jogo.dinheiro < preco
		Tema.letra(b, 20)
		Tema.pintar_botao(b, Tema.LANCHONETE_VERDE)
		h.add_child(b)
	if trava != "":
		v.add_child(CartaFuncionario.linha(trava, 16, Tema.ALERTA))
	var l := Tema.rotulo(Dados.t("equipe_curso_aviso", {"teto": roundi(Carreira.teto_treino(d)), "pratica": roundi(Carreira.teto_pratica(d))}), 15, Tema.fraco(0.85))
	l.custom_minimum_size.x = 460
	v.add_child(l)


static func custo_demissao(d: Dictionary) -> float:
	return float(d.get("salario", 0)) * 2.0


static func _ficha_demitir(pc: TelaComputador, pai: Control, d: Dictionary) -> void:
	var v := _painel(pai, Dados.t("equipe_demitir_titulo", {"nome": str(d["nome"])}))
	var l := Tema.rotulo(Dados.t("equipe_demitir_texto", {"v": "%.0f" % custo_demissao(d)}), 17)
	l.custom_minimum_size.x = 460
	v.add_child(l)
	var h := CartaFuncionario._fileira(10)
	v.add_child(h)
	var nao := Tema.botao(Dados.t("equipe_demitir_nao"), abrir_ficha.bind(pc, str(d["id"])), Vector2(210, 52))
	nao.name = "DemitirNao"
	Tema.letra(nao, 19)
	h.add_child(nao)
	var sim := Tema.botao(Dados.t("equipe_demitir_sim"), demitir.bind(pc, d), Vector2(210, 52))
	sim.name = "DemitirSim"
	sim.disabled = Jogo.dinheiro < custo_demissao(d)
	Tema.letra(sim, 19)
	Tema.pintar_botao(sim, Tema.ALERTA.darkened(0.1))
	h.add_child(sim)


static func _ficha_desempenho(pai: Control, d: Dictionary) -> void:
	var v := _painel(pai, Dados.t("equipe_desempenho"))
	v.add_child(CartaFuncionario.linha(Dados.t("equipe_tarefas", {"a": int(d.get("tarefas_hoje", 0)), "b": int(d.get("tarefas_ontem", 0)), "c": int(d.get("tarefas_total", 0))}), 16))
	v.add_child(CartaFuncionario.linha(Dados.t("equipe_ritmo", {
		"a": roundi(100.0 / (Carreira.mult_tempo(d) * Carreira.trait_mult(d, "tempo_mult"))), "b": roundi(Carreira.chance_erro(d) * 100.0),
		"c": roundi(Carreira.mult_gorjeta(d) * Carreira.trait_mult(d, "gorjeta_mult") * 100.0)}), 16))
	var extra := {"cozinheiro": "economizou", "entregador": "entregas", "gerente": "repostos"}
	if extra.has(str(d["funcao"])):
		v.add_child(CartaFuncionario.linha(Dados.t("equipe_extra_" + str(d["funcao"]), {"n": int(d.get(extra[str(d["funcao"])], 0))}), 16))
	v.add_child(CartaFuncionario.linha(Dados.t("equipe_treinos", {"n": int(d.get("treinos", 0))}), 16))
	var notas: Array = d.get("notas", [])
	if notas.is_empty():
		v.add_child(CartaFuncionario.linha(Dados.t("equipe_evolucao_vazia"), 14, Tema.fraco(0.75)))
		return
	v.add_child(CartaFuncionario.linha(Dados.t("equipe_evolucao"), 14, Tema.fraco(0.8)))
	var g := _Evolucao.new()
	g.notas = notas + [Carreira.nota(d)]
	g.cor = CartaFuncionario.cor(d)
	g.custom_minimum_size = Vector2(370, 96)
	v.add_child(g)


static func _ficha_historico(pai: Control, d: Dictionary) -> void:
	var v := _painel(pai, Dados.t("equipe_historico"))
	(v.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var g := _rolar(v, 1)
	g.add_theme_constant_override("v_separation", 3)
	var hist: Array = (d.get("historico", []) as Array).duplicate()
	hist.reverse()
	for e in hist:
		var hab := str(e.get("hab", ""))
		var nome := Dados.t(("hab_" if str(e["tipo"]) == "especial" else "atr_") + hab) if hab != "" else ""
		g.add_child(CartaFuncionario.linha(Dados.t("hist_linha", {"dia": int(e.get("dia", 0)),
			"texto": Dados.t("hist_" + str(e["tipo"]), {"n": int(e.get("n", 0)), "hab": nome})}), 16))


# --- Ações --------------------------------------------------------------------------------

static func dar_aumento(pc: TelaComputador, d: Dictionary) -> void:
	if Carreira.dar_aumento(d) > 0.0:
		Eventos.avisar(Dados.t("aviso_func_aumento", {"nome": str(d.get("nome", ""))}), "bom")
		Jogo.salvar()
	_refazer(pc)


static func escolher(pc: TelaComputador, d: Dictionary, hab: String) -> void:
	if Carreira.escolher(d, hab):
		Eventos.avisar(Dados.t("aviso_func_habilidade", {"nome": str(d.get("nome", "")), "hab": Dados.t("hab_" + hab)}), "bom")
		Jogo.salvar()
	_refazer(pc)


static func matricular(pc: TelaComputador, d: Dictionary, id: String, curso: String) -> void:
	if Jogo.fase != "fechada" or not Imperio.liberado("treino") or not Carreira.pode_treinar(d, id, curso):
		return
	if Jogo.gastar(Carreira.custo_curso(d, curso), "treino") and Carreira.treinar(d, id, curso):
		Progressao.ganhar("treinar")
		Eventos.avisar(Dados.t("aviso_func_matriculou", {"nome": str(d["nome"]), "hab": Dados.t("atr_" + id)}), "bom")
		curso_de = ""
		Jogo.salvar()
	_refazer(pc)


static func demitir(pc: TelaComputador, d: Dictionary) -> void:
	if not Jogo.gastar(custo_demissao(d), "rescisao"):
		return
	Jogo.demitir(d)
	Eventos.avisar(Dados.t("aviso_func_demitido", {"nome": str(d["nome"])}), "info")
	aba = "time"
	Jogo.salvar()
	abrir_ficha(pc, "")


## Linha da nota geral dos últimos dias, com o primeiro e o último valor escritos.
class _Evolucao:
	extends Control
	var notas: Array = []
	var cor := Color.WHITE

	func _draw() -> void:
		var r := Rect2(8, 26, size.x - 16, size.y - 36)
		draw_line(Vector2(r.position.x, r.end.y), r.end, Color(Tema.TEXTO, 0.2), 2.0)
		var menor: float = notas.min() - 2.0
		var maior: float = maxf(notas.max(), menor + 6.0) + 1.0
		var pontos := PackedVector2Array()
		for i in notas.size():
			pontos.append(Vector2(r.position.x + r.size.x * i / maxf(notas.size() - 1, 1.0), r.end.y - r.size.y * (float(notas[i]) - menor) / (maior - menor)))
		if pontos.size() > 1:
			draw_polyline(pontos, cor, 3.0, true)
		draw_circle(pontos[-1], 6.0, cor)
		var f := Tema.fonte()
		var t := Tema.tamanho(15)
		if pontos.size() > 1:
			draw_string(f, pontos[0] + Vector2(-4, -9), str(roundi(notas[0])), HORIZONTAL_ALIGNMENT_LEFT, -1, t, Tema.TEXTO)
		draw_string(f, pontos[-1] + Vector2(-36, -10), str(roundi(notas[-1])), HORIZONTAL_ALIGNMENT_RIGHT, 40, t, Tema.TEXTO)
