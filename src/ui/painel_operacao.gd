class_name PainelOperacao
extends RefCounted
## A aba Operação do app da equipe: um cartão por cargo (gente e limite, cobertura da manhã e da tarde, produção, carga e o
## que fazer) e a comparação de duas ou três pessoas lado a lado. Na ficha de cada um, o turno, o posto e o cargo.
## As contas são da Operacao; serve qualquer ramo (os cargos vêm do Negocio).

const MAXIMO := 3
const COR_ESTADO := {"ok": Color("#5F9F55"), "vazio": Color("#C2452D"), "falta_gente": Color("#C2452D"), "falta_turno": Color("#C2452D"),
	"falta_equipamento": Color("#D9961E"), "sobra_gente": Color("#3D83BE"), "sobra_equipamento": Color("#3D83BE")}

static var escolhidos: Array = []  # ids de quem vai pra comparação
static var comparando := false
static var remanejando := false  # lista de cargos aberta na ficha


static func montar(pc: TelaComputador, area: VBoxContainer, foto: FotoFuncionario) -> void:
	escolhidos = escolhidos.filter(func(id): return Jogo.funcionarios.any(func(f): return str(f.get("id", "")) == id))
	if comparando and escolhidos.size() >= 2:
		_comparacao(pc, area, foto)
		return
	comparando = false
	var h := CartaFuncionario._fileira(10)
	area.add_child(h)
	h.add_child(CartaFuncionario.linha(Dados.t("oper_comparar_dica", {"n": escolhidos.size()}), 17, Tema.fraco(0.85)))
	var b := Tema.botao(Dados.t("oper_comparar"), func():
		comparando = true
		AppEquipe._refazer(pc), Vector2(200, 42))
	b.name = "Comparar"
	b.disabled = escolhidos.size() < 2
	Tema.letra(b, 18)
	Tema.pintar_botao(b, Tema.LANCHONETE_VERDE)
	h.add_child(b)
	var g := AppEquipe._rolar(area, 2)
	var cargos: Array = Negocio.atual().cargos().filter(func(c): return AppEquipe._trava(c) == "" or not Jogo.do_cargo(c).is_empty())
	for cargo: String in cargos:
		_cartao(pc, g, Operacao.quadro(cargo))


static func _cartao(pc: TelaComputador, g: Control, q: Dictionary) -> void:
	var cargo: String = q["cargo"]
	var cor: Color = COR_ESTADO.get(q["estado"], Tema.BORDA)
	var p := PanelContainer.new()
	p.name = "Oper_" + cargo
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.x = AppEquipe.LARGURA / 2.0 - 12.0
	p.add_theme_stylebox_override("panel", CartaFuncionario.caixa(Tema.LANCHONETE_CREME, cor, 3, 12.0))
	g.add_child(p)
	var v := CartaFuncionario._coluna(5)
	p.add_child(v)
	var topo := CartaFuncionario._fileira(8)
	v.add_child(topo)
	topo.add_child(CartaFuncionario.linha("%s · %s" % [Dados.t("funcao_" + cargo), Dados.t("equipe_ocupadas", {"a": q["ocupa"], "b": q["limite"]})], 21))
	topo.add_child(CartaFuncionario.etiqueta(Dados.t("oper_estado_" + str(q["estado"])), cor, 15, "", true))
	var fatos := Dados.t("oper_cobertura", {"a": q["manha"], "b": q["tarde"]})
	if int(q["equipamento"]) >= 0:
		fatos += " · " + Dados.t("oper_postos", {"n": q["equipamento"]})
	v.add_child(CartaFuncionario.linha(fatos, 15, Tema.fraco(0.85)))
	if int(q["tem"]) > 0:
		var c := CartaFuncionario._fileira(8)
		v.add_child(c)
		var nome := CartaFuncionario.linha(Dados.t("oper_carga", {"p": roundi(float(q["carga"]) * 100.0)}), 15)
		nome.custom_minimum_size.x = 150
		nome.size_flags_horizontal = Control.SIZE_FILL
		c.add_child(nome)
		c.add_child(CartaFuncionario.trilho(minf(float(q["carga"]), 1.0), Tema.ALERTA if float(q["carga"]) > 1.15 else CartaFuncionario.CORES[1], 12))
	for f: Dictionary in Jogo.do_cargo(cargo):
		v.add_child(_pessoa(pc, f))
	var dica := Tema.rotulo(Dados.t(str(q["dica"]), q["args"]), 15, cor.darkened(0.35))
	dica.name = "Dica"
	dica.custom_minimum_size.x = AppEquipe.LARGURA / 2.0 - 50.0
	v.add_child(dica)
	if str(q["estado"]) in ["vazio", "falta_gente", "sobra_equipamento"] and Jogo.tem_vaga(cargo) and AppEquipe._trava(cargo) == "":
		var b := Tema.botao(Dados.t("equipe_ver_candidatos"), AppEquipe.abrir_vagas.bind(pc, cargo), Vector2(220, 40))
		b.name = "Contratar_" + cargo
		Tema.letra(b, 17)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(b)


## Uma linha por pessoa: caixa de comparar, nome (abre a ficha), turno e produção de hoje e média.
static func _pessoa(pc: TelaComputador, f: Dictionary) -> Control:
	Carreira.garantir(f)
	var id := str(f["id"])
	var h := CartaFuncionario._fileira(6)
	var marca := escolhidos.has(id)
	var b := Tema.botao("✓" if marca else "+", func():
		if escolhidos.has(id):
			escolhidos.erase(id)
		elif escolhidos.size() < MAXIMO:
			escolhidos.append(id)
		AppEquipe._refazer(pc), Vector2(38, 34))
	b.name = "Marcar"
	b.tooltip_text = Dados.t("oper_comparar")
	b.disabled = not marca and escolhidos.size() >= MAXIMO
	Tema.letra(b, 17)
	Tema.pintar_botao(b, Tema.LANCHONETE_VERDE if marca else Tema.CREME)
	h.add_child(b)
	var n := Tema.botao(str(f.get("nome", "")), AppEquipe.abrir_ficha.bind(pc, id), Vector2(150, 34))
	n.name = "Abrir"
	Tema.letra(n, 16)
	h.add_child(n)
	h.add_child(CartaFuncionario.linha("%s · %s" % [Dados.t("oper_turno_" + Operacao.turno(f)) if not Carreira.em_treino(f) else Dados.t("oper_em_curso"),
		Dados.t("oper_producao", {"a": int(f.get("tarefas_hoje", 0)), "b": Dados.decimal(Operacao.media(f))})], 15, Tema.fraco(0.9)))
	return h


# --- Comparação ------------------------------------------------------------------------------------------

## Os números que decidem, um por linha: {chave, maior_melhor, valor, texto}
static func numeros(f: Dictionary) -> Array:
	var dia := Carreira.salario_do_dia(f)
	var media := Operacao.media(f)
	return [
		{"chave": "nota", "v": Carreira.nota(f), "maior": true, "t": str(roundi(Carreira.nota(f)))},
		{"chave": "hoje", "v": float(f.get("tarefas_hoje", 0)), "maior": true, "t": str(int(f.get("tarefas_hoje", 0)))},
		{"chave": "media", "v": media, "maior": true, "t": Dados.decimal(media)},
		{"chave": "ritmo", "v": 1.0 / _tempo(f), "maior": true, "t": "%d%%" % roundi(100.0 / _tempo(f))},
		{"chave": "erro", "v": Carreira.chance_erro(f), "maior": false, "t": "%d%%" % roundi(Carreira.chance_erro(f) * 100.0)},
		{"chave": "humor", "v": Carreira.felicidade(f), "maior": true, "t": "%d%%" % roundi(Carreira.felicidade(f))},
		{"chave": "salario", "v": dia, "maior": false, "t": "R$ " + Dados.reais(dia)},
		{"chave": "custo", "v": dia / media if media > 0.0 else INF, "maior": false, "t": "R$ " + Dados.reais(dia / media) if media > 0.0 else "–"},
	]


static func _tempo(f: Dictionary) -> float:
	return maxf(Carreira.mult_tempo(f) * Carreira.trait_mult(f, "tempo_mult"), 0.05)


static func _comparacao(pc: TelaComputador, area: VBoxContainer, foto: FotoFuncionario) -> void:
	var h := CartaFuncionario._fileira(10)
	area.add_child(h)
	var volta := Tema.botao(Dados.t("equipe_voltar"), func():
		comparando = false
		AppEquipe._refazer(pc), Vector2(200, 42))
	volta.name = "VoltarOperacao"
	Tema.letra(volta, 18)
	h.add_child(volta)
	h.add_child(CartaFuncionario.linha(Dados.t("oper_comparacao"), 20))
	var gente: Array = escolhidos.map(func(id): return Jogo.funcionarios.filter(func(f): return str(f["id"]) == id)[0])
	var mesmos: bool = gente.all(func(f): return str(f["funcao"]) == str(gente[0]["funcao"]))
	var todos: Array = gente.map(func(f): return numeros(f))
	var melhores := {}
	if mesmos:
		for f in gente:
			for a in Carreira.atributos_do_cargo(str(f["funcao"])):
				melhores[a] = maxf(float(melhores.get(a, 0.0)), Carreira.atributo(f, a))
	var g := AppEquipe._rolar(area, gente.size())
	for i in gente.size():
		var f: Dictionary = gente[i]
		var p := PanelContainer.new()
		p.name = "Comparado%d" % i
		p.custom_minimum_size = Vector2(AppEquipe.LARGURA / gente.size() - 14.0, 0)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", CartaFuncionario.caixa(Tema.LANCHONETE_CREME, CartaFuncionario.cor(f), 5, 12.0))
		g.add_child(p)
		var v := CartaFuncionario._coluna(4)
		p.add_child(v)
		var topo := CartaFuncionario._fileira(10)
		v.add_child(topo)
		topo.add_child(CartaFuncionario.retrato(f, foto, Vector2(104, 100)))
		var lado := CartaFuncionario._coluna(2)
		topo.add_child(lado)
		lado.add_child(CartaFuncionario.linha(str(f["nome"]), 23))
		lado.add_child(CartaFuncionario.linha(CartaFuncionario.cargo_e_nivel(f), 16, Tema.fraco(0.85)))
		lado.add_child(CartaFuncionario.linha(Dados.t("oper_turno_" + Operacao.turno(f)), 16, Tema.fraco(0.85)))
		v.add_child(CartaFuncionario.barras(f, 16, melhores))
		for k in (todos[i] as Array).size():
			var n: Dictionary = todos[i][k]
			var valores: Array = todos.map(func(t): return float(t[k]["v"]))
			var ganha: bool = float(n["v"]) == float(valores.max() if n["maior"] else valores.min()) and valores.max() != valores.min()
			var l := CartaFuncionario._fileira(6)
			v.add_child(l)
			l.add_child(CartaFuncionario.linha(Dados.t("oper_num_" + str(n["chave"])), 16, Tema.fraco(0.9)))
			var val := CartaFuncionario.linha(str(n["t"]) + (" ★" if ganha else ""), 17, Tema.SUCESSO.darkened(0.35) if ganha else Tema.TEXTO)
			val.name = "Num_" + str(n["chave"])
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.add_child(val)
		var b := Tema.botao(Dados.t("oper_abrir_ficha"), AppEquipe.abrir_ficha.bind(pc, str(f["id"])), Vector2(0, 40))
		b.name = "Ficha"
		Tema.letra(b, 17)
		v.add_child(b)


# --- Na ficha: turno, posto e cargo ------------------------------------------------------------------------

static func na_ficha(pc: TelaComputador, pai: Control, d: Dictionary) -> void:
	var v := AppEquipe._painel(pai, Dados.t("oper_titulo"))
	var h := CartaFuncionario._fileira(6)
	v.add_child(h)
	for t: String in Operacao.TURNOS:
		var b := Tema.botao(Dados.t("oper_turno_" + t), func():
			if Operacao.mudar_turno(d, t):
				Jogo.salvar()
			AppEquipe._refazer(pc), Vector2(0, 38))
		b.name = "Turno_" + t
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = Dados.t("oper_turno_dica_" + t, {"v": "%.0f" % roundf(float(d.get("salario", 0)) * Operacao.cfg("salario_meio_turno", 0.55))})
		var dele := t == Operacao.turno(d)
		b.disabled = not dele and not Operacao.pode_mudar_turno(d, t)
		Tema.letra(b, 16)
		Tema.pintar_botao(b, Tema.LANCHONETE_VERDE if dele else Tema.CREME)
		h.add_child(b)
	var h2 := CartaFuncionario._fileira(6)
	v.add_child(h2)
	var cargo := str(d["funcao"])
	var postos := Operacao.postos_do_cargo(cargo, Jogo.layout)
	if not postos.is_empty():
		var dele := Operacao.posto_de(d, Jogo.layout)
		var b := Tema.botao(Dados.t("oper_posto", {"nome": Operacao.nome_do_posto(dele, Jogo.layout)}), func():
			Operacao.fixar_posto(d, proximo_posto(d))
			Jogo.salvar()
			AppEquipe._refazer(pc), Vector2(0, 38))
		b.name = "Posto"
		b.tooltip_text = Dados.t("oper_posto_dica")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Tema.letra(b, 16)
		h2.add_child(b)
	var r := Tema.botao(Dados.t("oper_remanejar"), func():
		remanejando = not remanejando
		AppEquipe._refazer(pc), Vector2(0, 38))
	r.name = "Remanejar"
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.disabled = Carreira.em_treino(d)
	Tema.letra(r, 16)
	h2.add_child(r)
	if not remanejando:
		return
	for c: String in Negocio.atual().cargos():
		if c == cargo:
			continue
		var trava := AppEquipe._trava(c)
		var cheio := not Jogo.tem_vaga(c)
		var nota := roundi(Operacao.nota_no_cargo(d, c))
		var b := Tema.botao(Dados.t("oper_mudar_para", {"cargo": Dados.t("funcao_" + c), "n": nota}) + (" · " + (trava if trava != "" else Dados.t("oper_cheio")) if trava != "" or cheio else ""),
			remanejar.bind(pc, d, c), Vector2(0, 38))
		b.name = "Para_" + c
		b.disabled = trava != "" or cheio or Carreira.em_treino(d)
		Tema.letra(b, 16)
		v.add_child(b)


## O próximo da roda: livre, depois cada móvel em que o cargo dele trabalha.
static func proximo_posto(d: Dictionary) -> Dictionary:
	var postos := Operacao.postos_do_cargo(str(d["funcao"]), Jogo.layout)
	var dele := Operacao.posto_de(d, Jogo.layout)
	if dele.is_empty():
		return postos[0] if not postos.is_empty() else {}
	for i in postos.size() - 1:
		if is_same(postos[i], dele):
			return postos[i + 1]
	return {}


static func remanejar(pc: TelaComputador, d: Dictionary, cargo: String) -> void:
	if Jogo.remanejar(d, cargo):
		remanejando = false
		Eventos.avisar(Dados.t("oper_remanejou", {"nome": str(d["nome"]), "cargo": Dados.t("funcao_" + cargo).to_lower()}), "bom")
		Jogo.salvar()
	AppEquipe._refazer(pc)
