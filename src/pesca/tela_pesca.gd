class_name TelaPesca
extends TelaBase
## Tudo da pesca numa tela: pescar aqui (com a vara e a isca escolhidas), as varas, as iscas e a caixa de gelo. Aberta no
## ponto de pesca ou na caixa de gelo do quiosque (aí sem o botão de pescar).

const COR := Color("#2BA6A0")

var local := ""
var ponto: Node3D
var _aba := "pescar"
var _corpo: VBoxContainer
var _abas: HBoxContainer


static func nova(p_local: String, p_ponto: Node3D) -> TelaPesca:
	var t := TelaPesca.new()
	t.local = p_local
	t.ponto = p_ponto
	t._aba = "pescar" if p_local != "" else "gelo"
	return t


func montar() -> void:
	titulo.text = Dados.t("pesca_titulo") if local == "" else Dados.t("local_" + local)
	_abas = AppKit.linha(conteudo, 8)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 8)
	_corpo.custom_minimum_size = Vector2(980, 400)
	conteudo.add_child(_corpo)
	_mostrar(_aba)


func _mostrar(aba: String) -> void:
	_aba = aba
	for n in _abas.get_children() + _corpo.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	for a: String in (["pescar"] if local != "" else []) + ["varas", "iscas", "gelo"]:
		AppKit.botao(_abas, Dados.t("pesca_aba_" + a), _mostrar.bind(a), COR.lightened(0.2) if a == aba else Tema.CREME, Vector2(200, 50)).name = "Aba_" + a
	match aba:
		"pescar": _pescar()
		"varas": _varas()
		"iscas": _iscas()
		"gelo": _gelo()


func _pescar() -> void:
	var v := str(Pesca.estado()["vara"])
	var c := AppKit.cartao(_corpo)
	AppKit.par(c, Dados.t("pesca_vara"), Dados.t("vara_" + v))
	AppKit.par(c, Dados.t("pesca_isca"), "%s × %d" % [Dados.t("isca_" + str(Pesca.estado()["isca"])), Pesca.iscas()])
	AppKit.par(c, Dados.t("pesca_aba_gelo"), "%d / %d" % [Pesca.gelo().size(), Pesca.capacidade()])
	# quem costuma morder com o arremesso cheio desta vara, do mais comum pro mais raro
	var ch := Pesca.chances(local, float(Pesca.vara()["alcance"]) * 0.9)
	var ids := ch.keys()
	ids.sort_custom(func(a, b): return ch[a] > ch[b])
	_corpo.add_child(AppKit.paragrafo(Dados.t("pesca_morde", {"l": ", ".join(ids.slice(0, 5).map(func(e): return Dados.t("peixe_" + e).to_lower()))}), 19, Tema.fraco(0.85)))
	_corpo.add_child(AppKit.paragrafo(Dados.t("covo_estado_" + Covo.situacao(local)), 17, Tema.fraco(0.75)))
	var motivo := Pesca.motivo(local)
	var b := AppKit.botao(_corpo, Dados.t("pesca_comecar"), _comecar, Tema.SUCESSO.darkened(0.15), Vector2(0, 64), 26)
	b.name = "Pescar"
	b.disabled = motivo != ""
	if motivo != "":
		_corpo.add_child(AppKit.paragrafo(motivo, 19, Tema.ALERTA))


func _comecar() -> void:
	var l := loja
	var onde := local
	var p := ponto
	var mini := MiniPesca.new()
	mini.local = onde
	var t := TelaMini.new()
	t.movel = p
	t.mini = mini
	t.ao_acabar = func(_nota: String): p.get_tree().create_timer(0.05).timeout.connect(func():
		if is_instance_valid(l) and not l.tem_tela_aberta():
			l.abrir_tela(TelaPesca.nova(onde, p)))
	l.abrir_tela(t)


func _varas() -> void:
	var g := _grade(2)
	for id: String in Pesca.cfg("varas"):
		var v: Dictionary = Pesca.cfg("varas")[id]
		var tem: bool = (Pesca.estado()["varas"] as Dictionary).has(id)
		var na_mao := str(Pesca.estado()["vara"]) == id
		var c := AppKit.cartao(g, COR.lightened(0.7) if na_mao else Tema.LANCHONETE_CREME, 10)
		c.custom_minimum_size.x = 470
		c.add_child(AppKit.rot(Dados.t("vara_" + id), 20))
		c.add_child(AppKit.rot(Dados.t("vara_ficha", {"a": int(v["alcance"]), "p": roundi((float(v["pressa"]) - 1.0) * 100.0), "c": roundi((float(v["controle"]) - 1.0) * 100.0), "f": str(v["forca"]).replace(".", ",") if Dados.idioma != "en" else str(v["forca"])}), 15, Tema.fraco(0.8)))
		if tem:
			var h := AppKit.linha(c, 8)
			if int(v["dura"]) < 900:
				h.add_child(AppKit.rot(Dados.t("vara_usos", {"n": Pesca.uso(id)}), 15, Tema.ALERTA if Pesca.uso(id) <= 5 else Tema.fraco(0.7)))
				if Pesca.uso(id) < int(v["dura"]) * 0.6:
					AppKit.botao(h, Dados.t("vara_consertar", {"v": Dados.reais(Pesca.preco_conserto(id))}), func():
						Pesca.consertar(id)
						_mostrar("varas"), Tema.CREME, Vector2(150, 44), 15)
			if not na_mao:
				AppKit.botao(h, Dados.t("vara_usar"), func():
					Pesca.estado()["vara"] = id
					_mostrar("varas"), Tema.CREME, Vector2(110, 44), 16)
		else:
			var motivo := Pesca.motivo_vara(id)
			var b := AppKit.botao(c, motivo if motivo != "" and Progressao.nivel_rede() < int(v["nivel"]) else "R$ " + Dados.reais(float(v["preco"])), func():
				if Pesca.comprar_vara(id):
					Visuais.tocar("moedas")
				_mostrar("varas"), Tema.SUCESSO.darkened(0.1), Vector2(0, 44), 17)
			b.name = "Vara_" + id
			b.disabled = motivo != ""


func _iscas() -> void:
	var g := _grade(2)
	for id: String in Pesca.cfg("iscas"):
		var i: Dictionary = Pesca.cfg("iscas")[id]
		var c := AppKit.cartao(g, COR.lightened(0.7) if str(Pesca.estado()["isca"]) == id else Tema.LANCHONETE_CREME, 10)
		c.custom_minimum_size.x = 470
		c.add_child(AppKit.rot("%s × %d" % [Dados.t("isca_" + id), Pesca.iscas(id)], 20))
		var atrai := AppKit.paragrafo(Dados.t("isca_atrai", {"l": ", ".join((i["atrai"] as Array).map(func(e): return Dados.t("peixe_" + e).to_lower()))}), 15, Tema.fraco(0.8))
		atrai.custom_minimum_size.x = 440
		c.add_child(atrai)
		var h := AppKit.linha(c, 8)
		var alto := Progressao.nivel_rede() < int(i["nivel"])
		var b := AppKit.botao(h, Dados.t("pesca_nivel", {"n": int(i["nivel"])}) if alto else Dados.t("isca_comprar", {"n": int(i["un"]), "v": Dados.reais(float(i["preco"]))}), func():
			if Pesca.comprar_isca(id):
				Visuais.tocar("moedas")
			_mostrar("iscas"), Tema.SUCESSO.darkened(0.1), Vector2(210, 44), 16)
		b.name = "Isca_" + id
		b.disabled = alto or Jogo.dinheiro < float(i["preco"])
		if Pesca.iscas(id) > 0 and str(Pesca.estado()["isca"]) != id:
			AppKit.botao(h, Dados.t("vara_usar"), func():
				Pesca.estado()["isca"] = id
				_mostrar("iscas"), Tema.CREME, Vector2(110, 44), 16)


func _gelo() -> void:
	var g := Pesca.gelo()
	_corpo.add_child(AppKit.rot(Dados.t("gelo_resumo", {"n": g.size(), "m": Pesca.capacidade(), "d": int(Pesca.cfg("gelo")["dias"])}), 18, Tema.fraco(0.85)))
	if g.is_empty():
		_corpo.add_child(AppKit.paragrafo(Dados.t("gelo_vazio"), 21))
		return
	var lista := _grade(2)
	for k in g.size():
		var p: Dictionary = g[k]
		var c := AppKit.cartao(lista, Tema.LANCHONETE_CREME, 10)
		c.custom_minimum_size.x = 470
		var kg := ("%.2f" % float(p["kg"])).replace(".", "," if Dados.idioma != "en" else ".")
		AppKit.par(c, Dados.t("pesca_peixe_kg", {"p": Dados.t("peixe_" + str(p["e"])), "kg": kg}), Dados.t("gelo_dias", {"n": int(Pesca.cfg("gelo")["dias"]) - (Jogo.dia - int(p["dia"]))}))
		var r := Pesca.rende(p)
		var h := AppKit.linha(c, 8)
		h.add_child(AppKit.rot(Dados.t("gelo_rende", {"n": r[1], "ing": Dados.nome_ingrediente(r[0]).to_lower()}), 15, Tema.fraco(0.8)))
		AppKit.botao(h, Dados.t("gelo_vender", {"v": Dados.reais(Pesca.valor(p))}), func():
			Pesca.vender(k)
			Visuais.tocar("moedas")
			_mostrar("gelo"), Tema.CREME, Vector2(170, 44), 16).name = "Vender_%d" % k


func _grade(colunas: int) -> GridContainer:
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(980, 380)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_corpo.add_child(rol)
	var g := GridContainer.new()
	g.columns = colunas
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	rol.add_child(g)
	return g
