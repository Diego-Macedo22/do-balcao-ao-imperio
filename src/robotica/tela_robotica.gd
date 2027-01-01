class_name TelaRobotica
extends TelaBase
## A estação de robótica: montar o robô (com o resultado na hora, em 3D e em números), cuidar das peças, atender as encomendas,
## vender com a marca própria, testar na pista e disputar a liga do bairro e o clube secreto.

const ABAS := ["montar", "pecas", "pedidos", "provas", "liga", "clube"]
const PROVAS := ["pista", "casa", "entrega", "corrida"]
const LIGAS := ["sumo", "corrida", "entrega"]
const LARGURA := 1180.0
const ALTO := 520.0

var bancada: BancadaServico
var aba := "montar"
var robo: Dictionary = {}
var lugar := "base"
var palco: PalcoRobo
var _corpo: Control
var _vista: Vitrine
var _quadro: TextureRect
var _disputa := {}  # {tipo: liga|clube, prova, k, provas, i, ganhou, dano}
var _negocio: PainelNegocio


func montar() -> void:
	_fundo.color = Color(0, 0, 0, 0.35)
	painel.custom_minimum_size.x = LARGURA
	if Robotica.dar_kit():
		Eventos.avisar(Dados.t("rob_kit"), "bom")
	if Robotica.robos().is_empty():
		Robotica.novo_robo()
	robo = Robotica.robos()[0]
	abrir(aba)


func abrir(qual: String) -> void:
	aba = qual
	_centro.visible = true
	_vista = null
	_negocio = null
	limpar_conteudo()
	titulo.text = Dados.t("rob_titulo", {"marca": Robotica.nome_marca()})
	if bt_x != null:
		bt_x.visible = true
	var fila := AppKit.linha(conteudo, 8)
	for a: String in ABAS:
		if a == "clube" and not bool(Robotica.clube()["convite"]):
			continue
		var b := AppKit.botao(fila, Dados.t("rob_aba_" + a), abrir.bind(a), Tema.DESTAQUE if a == aba else Tema.CREME, Vector2(0, 52), 20)
		b.name = "Aba_" + a
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if bancada != null:
		AppKit.botao(fila, Dados.t("rob_servicos"), _servicos, Color("#DCEBF7"), Vector2(0, 52), 20).name = "Servicos"
	_corpo = MarginContainer.new()
	_corpo.custom_minimum_size = Vector2(LARGURA, ALTO)
	conteudo.add_child(_corpo)
	call("_aba_" + aba)


func _servicos() -> void:
	var b := bancada
	var l := loja
	var t := TelaOficina.new()
	t.loja = l
	t.bancada = b
	l.abrir_tela(t)


func _rola() -> VBoxContainer:
	return AppKit.rolagem(_corpo)


## Foto, nome, tipo e conservação de uma peça, um embaixo do outro.
static func ficha_peca(pai: Control, p: Dictionary, lado: float) -> void:
	pai.add_child(FotoPeca.criar(str(p["m"]), lado))
	var n := AppKit.rot(Robotica.nome_peca(p["m"]), 19, Tema.DESTAQUE if not Robotica.comp(p["m"])["raro"] else Color("#7B2FD6"))
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 180
	pai.add_child(n)
	for x: String in [("✦ " + Dados.t("rob_rara") + " · " if Robotica.comp(p["m"])["raro"] else "") + Dados.t("rob_tipo_" + str(Robotica.comp(p["m"])["tipo"])), Dados.t("rob_conserva", {"n": roundi(float(p["q"]) * 100.0)}), "R$ " + Dados.reais(Robotica.valor_peca(p))]:
		var l := AppKit.rot(x, 16, Tema.fraco(0.8))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pai.add_child(l)


# --- Montar ---------------------------------------------------------------------------------------

func _aba_montar() -> void:
	if not Robotica.robos().any(func(r): return is_same(r, robo)):
		robo = Robotica.robos()[0] if not Robotica.robos().is_empty() else Robotica.novo_robo()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_corpo.add_child(h)
	# à esquerda o robô girando, o nome e as cores
	var esq := AppKit.coluna(h, 6, false)
	esq.custom_minimum_size.x = 360
	var troca := AppKit.linha(esq, 6)
	AppKit.botao(troca, "◀", _trocar.bind(-1), Tema.CREME, Vector2(52, 48), 20).name = "Anterior"
	var campo := LineEdit.new()
	campo.name = "NomeRobo"
	campo.text = str(robo["nome"])
	campo.max_length = 18
	campo.custom_minimum_size.y = 48
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			robo["nome"] = t.strip_edges())
	troca.add_child(campo)
	AppKit.botao(troca, "▶", _trocar.bind(1), Tema.CREME, Vector2(52, 48), 20).name = "Proximo"
	_vista = Vitrine.new(Vector2i(720, 560))
	_vista.girando = true
	_vista.velocidade_giro = 0.0 if Acesso.calma else 0.35
	esq.add_child(_vista)
	_quadro = TextureRect.new()
	_quadro.name = "Vista"
	_quadro.texture = _vista.get_texture()
	_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quadro.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_quadro.custom_minimum_size = Vector2(360, 262)
	_quadro.mouse_filter = Control.MOUSE_FILTER_STOP
	_quadro.gui_input.connect(func(e): if _vista != null: _vista.arrastar(e))
	esq.add_child(_quadro)
	_desenhar_robo()
	for k in 2:
		var l := AppKit.linha(esq, 4)
		l.alignment = BoxContainer.ALIGNMENT_CENTER
		for c: String in Robotica.CORES:
			var b := Button.new()
			b.name = "Cor_%d_%d" % [k, Robotica.CORES.find(c)]
			b.custom_minimum_size = Vector2(32, 36)
			for e: String in ["normal", "hover", "pressed", "focus"]:
				var s := StyleBoxFlat.new()
				s.bg_color = Color(c)
				s.set_corner_radius_all(10)
				s.set_border_width_all(4 if str(robo["cores"][k]) == c else 2)
				s.border_color = Tema.TEXTO if str(robo["cores"][k]) == c else Color(c).darkened(0.25)
				b.add_theme_stylebox_override(e, s)
			b.pressed.connect(func():
				robo["cores"][k] = c
				Visuais.tocar("spray", -10.0)
				abrir("montar"))
			l.add_child(b)
	var bt := AppKit.linha(esq, 6)
	AppKit.botao(bt, Dados.t("rob_novo"), _novo, Color("#DCEBF7"), Vector2(176, 48), 18).name = "Novo"
	bt.get_child(-1).disabled = Robotica.robos().size() >= Robotica.MAX_ROBOS
	AppKit.botao(bt, Dados.t("rob_desmanchar"), _desmanchar, Tema.CREME, Vector2(176, 48), 18).name = "Desmanchar"
	bt.get_child(-1).disabled = (robo["pecas"] as Dictionary).is_empty()
	# no meio, os encaixes
	var meio := AppKit.coluna(h, 5, false)
	meio.custom_minimum_size.x = 300
	for l: String in Robotica.dados()["lugares"]:
		var p: Dictionary = robo["pecas"].get(l, {})
		var texto := Robotica.nome_peca(p["m"]) if not p.is_empty() else Dados.t("rob_vazio_livre" if Robotica.OPCIONAIS.has(l) else "rob_vazio")
		var b := AppKit.botao(meio, "", func():
			lugar = l
			abrir("montar"), Color("#FFE2A8") if l == lugar else (Tema.LANCHONETE_CREME if not p.is_empty() or Robotica.OPCIONAIS.has(l) else Color("#F7D6CC")), Vector2(300, 52), 17)
		b.name = "Lugar_" + l
		_duas_linhas(b, Dados.t("rob_lugar_" + l), texto, "%d%%" % roundi(float(p["q"]) * 100.0) if not p.is_empty() else "")
	# à direita, o que dá pra encaixar ali e o que o robô é
	var dir := AppKit.coluna(h, 8)
	_ficha(dir)
	var rol := AppKit.rolagem(dir)
	_opcoes(rol)


func _duas_linhas(b: Button, a: String, c: String, d: String) -> void:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -14
	h.offset_bottom = -5
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var v := AppKit.coluna(h, -5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(AppKit.rot(a, 14, Tema.fraco(0.7)))
	v.add_child(AppKit.rot(c, 18, Tema.TEXTO))
	if d != "":
		var l := AppKit.rot(d, 16, Tema.fraco(0.75))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)


func _desenhar_robo() -> void:
	var antes := (_vista._palco as Node3D).rotation.y
	_vista.mostrar_no(ModeloRobo.criar(robo))
	(_vista._palco as Node3D).rotation.y = antes


## As seis barras do robô e o que ele sabe fazer.
func _ficha(pai: Control) -> void:
	var c := AppKit.cartao(pai, Tema.LANCHONETE_CREME, 12)
	if not Robotica.completo(robo):
		c.add_child(AppKit.paragrafo(Dados.t("rob_faltam", {"lista": ", ".join(Robotica.faltam(robo).map(func(l): return Dados.t("rob_lugar_" + str(l)).to_lower()))}), 18, Tema.ALERTA))
	var a := Robotica.atributos(robo)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 3)
	c.add_child(g)
	for k: String in Robotica.ATRIBUTOS:
		var h := AppKit.linha(g, 8)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := AppKit.rot(Dados.t("rob_a_" + k), 16, Tema.fraco(0.85))
		n.custom_minimum_size.x = 104
		h.add_child(n)
		var v := int(a["pontos"][k])
		AppKit.barra(h, v / 100.0, Color("#6FAE5E") if v >= 60 else (Color("#F2B33D") if v >= 30 else Color("#E8643C")), 14.0)
		var t := AppKit.rot(str(v), 17, Tema.TEXTO)
		t.custom_minimum_size.x = 30
		h.add_child(t)
	c.add_child(AppKit.rot(Dados.t("rob_resumo", {"kg": "%.1f" % a["peso"], "v": "%.1f" % a["vel"], "s": roundi(a["autonomia"])}), 16, Tema.fraco(0.8)))
	for f: String in a["faz"]:
		c.add_child(AppKit.paragrafo("★ " + Dados.t("rob_faz_" + f), 15, Tema.DESTAQUE))


func _opcoes(pai: Control) -> void:
	pai.add_child(AppKit.rot(Dados.t("rob_escolha", {"lugar": Dados.t("rob_lugar_" + lugar).to_lower()}), 20, Tema.DESTAQUE))
	if robo["pecas"].has(lugar):
		var p: Dictionary = robo["pecas"][lugar]
		var b := AppKit.botao(pai, Dados.t("rob_tirar", {"peca": Robotica.nome_peca(p["m"])}), func():
			Robotica.soltar(robo, lugar)
			Visuais.tocar("pegar", -6.0)
			abrir("montar"), Tema.CREME, Vector2(0, 46), 17)
		b.name = "Tirar"
	var lista := Robotica.que_servem(lugar)
	if lista.is_empty():
		pai.add_child(AppKit.paragrafo(Dados.t("rob_sem_peca"), 17, Tema.fraco(0.8)))
		AppKit.botao(pai, Dados.t("rob_ir_pecas"), abrir.bind("pecas"), Tema.SUCESSO, Vector2(0, 50), 18).name = "IrPecas"
	for k in lista.size():
		var p: Dictionary = lista[k]
		var b := AppKit.botao(pai, "", func():
			Robotica.encaixar(robo, p)
			Visuais.tocar("encaixe_perfeito" if Robotica.comp(p["m"])["raro"] else "encaixe_bom", -5.0)
			abrir("montar"), Tema.LANCHONETE_CREME, Vector2(0, 84), 17)
		b.name = "Opcao_%d" % k
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 8
		h.offset_right = -10
		h.offset_bottom = -6
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		h.add_child(FotoPeca.criar(str(p["m"]), 70.0))
		var v := AppKit.coluna(h, -3)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(AppKit.rot("%s · %d%%" % [Robotica.nome_peca(p["m"]), roundi(float(p["q"]) * 100.0)], 18, Color("#7B2FD6") if Robotica.comp(p["m"])["raro"] else Tema.TEXTO))
		var faz := _serve_pra(p)
		if faz != "":
			v.add_child(AppKit.paragrafo(faz, 14, Tema.DESTAQUE))
		var m := HBoxContainer.new()
		m.add_theme_constant_override("separation", 10)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(m)
		_diferenca(m, p)


static func _serve_pra(p: Dictionary) -> String:
	var c := Robotica.comp(p["m"])
	if c.has("acao"):
		return Dados.t("rob_acao_" + str(c["acao"]), {"n": int(c.get("cabe", 1))})
	if not (c.get("faz", []) as Array).is_empty():
		return Dados.t("rob_faz_" + str(c["faz"][0])) if c["faz"].size() == 1 else Dados.t("rob_faz_tudo")
	return ""


## Quanto cada atributo muda com esta peça no lugar da que está lá: é aqui que se vê que nada é de graça.
func _diferenca(pai: Control, p: Dictionary) -> void:
	var outro := robo.duplicate(true)
	outro["pecas"][lugar] = p
	var a: Dictionary = Robotica.atributos(robo)["pontos"]
	var b: Dictionary = Robotica.atributos(outro)["pontos"]
	var mudou := Robotica.ATRIBUTOS.filter(func(k): return int(a[k]) != int(b[k]))
	mudou.sort_custom(func(x, y): return absi(int(b[x]) - int(a[x])) > absi(int(b[y]) - int(a[y])))
	for k: String in mudou.slice(0, 3):
		var d := int(b[k]) - int(a[k])
		pai.add_child(AppKit.rot("%s %+d" % [Dados.t("rob_c_" + k), d], 15, AppKit.VERDE if d > 0 else AppKit.VERMELHO))
	if mudou.is_empty():
		pai.add_child(AppKit.rot(Dados.t("rob_igual"), 15, Tema.fraco(0.7)))


func _trocar(d: int) -> void:
	var l := Robotica.robos()
	var k := 0
	for i in l.size():
		if is_same(l[i], robo):
			k = i
	robo = l[posmod(k + d, l.size())]
	abrir("montar")


func _novo() -> void:
	var r := Robotica.novo_robo()
	if not r.is_empty():
		robo = r
		lugar = "base"
	abrir("montar")


func _desmanchar() -> void:
	if Robotica.robos().size() > 1:
		Robotica.desmanchar(robo)
	else:
		for l: String in (robo["pecas"] as Dictionary).keys():
			Robotica.soltar(robo, l)
	Visuais.tocar("lixo", -8.0)
	abrir("montar")


# --- Peças ----------------------------------------------------------------------------------------

func _aba_pecas() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_corpo.add_child(h)
	var esq := AppKit.rolagem(h)
	esq.name = "Estoque"
	esq.add_child(AppKit.rot(Dados.t("rob_estoque", {"n": Robotica.pecas().size()}), 21, Tema.DESTAQUE))
	if Robotica.pecas().is_empty():
		esq.add_child(AppKit.paragrafo(Dados.t("rob_estoque_vazio"), 17, Tema.fraco(0.8)))
	var l := Robotica.pecas().duplicate()
	var ordem: Array = Robotica.dados()["lugares"]
	l.sort_custom(func(a, b):
		var x := ordem.find(Robotica.comp(a["m"])["lugar"])
		var y := ordem.find(Robotica.comp(b["m"])["lugar"])
		return x < y if x != y else Robotica.valor_peca(a) > Robotica.valor_peca(b))
	for p: Dictionary in l:
		var c := _linha_peca(esq, p)
		var b := AppKit.botao(c, Dados.t("rob_reformar", {"v": Dados.reais(Robotica.custo_reforma(p))}), func():
			if Robotica.reformar(p):
				Visuais.tocar("esfregar", -6.0)
			else:
				Eventos.avisar(Dados.t("rob_sem_dinheiro"), "ruim")
			abrir("pecas"), Color("#DCEBF7"), Vector2(118, 50), 15)
		b.name = "Reformar"
		b.disabled = not Robotica.pode_reformar(p)
		AppKit.botao(c, Dados.t("rob_vender_por", {"v": Dados.reais(Robotica.venda_peca(p))}), func():
			Robotica.vender_peca(p)
			Visuais.tocar("moedas", -6.0)
			abrir("pecas"), Tema.CREME, Vector2(104, 50), 15).name = "Vender"
	var dir := AppKit.rolagem(h)
	dir.name = "Comprar"
	var chave := "est%s" % Imperio.atual()
	if not (Robotica.sucatas_de_hoje()["pegas"] as Array).has(chave):
		var c := AppKit.linha(AppKit.cartao(dir, Color("#FFF1C9"), 12), 10)
		var v := AppKit.coluna(c, 0)
		v.add_child(AppKit.rot(Dados.t("rob_descarte"), 19, Tema.DESTAQUE))
		v.add_child(AppKit.paragrafo(Dados.t("rob_descarte_sub"), 15, Tema.fraco(0.8)))
		AppKit.botao(c, Dados.t("rob_abrir"), _descarte.bind(chave), Tema.SUCESSO, Vector2(110, 50), 18).name = "Descarte"
	for u: Dictionary in Servicos.usados():
		var c := AppKit.linha(AppKit.cartao(dir, Color("#E7F0E2"), 12), 10)
		var v := AppKit.coluna(c, 0)
		v.add_child(AppKit.rot(Dados.t("rob_desmontar", {"nome": Dados.t(str(u["nome"]))}), 18, Tema.TEXTO))
		v.add_child(AppKit.paragrafo(Dados.t("rob_desmontar_sub", {"v": Dados.reais(float(u["vale"])), "n": Robotica.rende(u).size()}), 15, Tema.fraco(0.8)))
		AppKit.botao(c, Dados.t("rob_bt_desmontar"), func():
			var r := Robotica.desmontar(u)
			Visuais.tocar("encaixe_bom", -5.0)
			Eventos.avisar(Dados.t("rob_desmontou", {"lista": ", ".join(r.map(func(p): return Robotica.nome_peca(p["m"])))}), "bom")
			abrir("pecas"), Tema.SUCESSO, Vector2(130, 50), 17).name = "Desmontar"
	dir.add_child(AppKit.rot(Dados.t("rob_usadas"), 21, Tema.DESTAQUE))
	for o: Dictionary in Robotica.ofertas():
		var c := _linha_peca(dir, o["p"])
		var b := AppKit.botao(c, Dados.t("rob_comprada") if o["foi"] else "R$ " + Dados.reais(Robotica.preco_usada(o)), func(): _comprou(Robotica.comprar_usada(o)), Tema.SUCESSO, Vector2(110, 50), 17)
		b.name = "Usada"
		b.disabled = o["foi"]
	dir.add_child(AppKit.rot(Dados.t("rob_novas"), 21, Tema.DESTAQUE))
	for m: String in Robotica.comuns():
		var c := _linha_peca(dir, {"m": m, "q": 1.0})
		AppKit.botao(c, "R$ " + Dados.reais(Robotica.preco_nova(m)), func(): _comprou(Robotica.comprar_nova(m)), Tema.CREME, Vector2(110, 50), 17).name = "Nova_" + m


func _comprou(ok: bool) -> void:
	Visuais.tocar("caixa_dinheiro" if ok else "erro_pedido", -6.0)
	if not ok:
		Eventos.avisar(Dados.t("rob_sem_dinheiro"), "ruim")
	var rol := _corpo.find_child("Comprar", true, false)
	var onde: int = (rol.get_parent() as ScrollContainer).scroll_vertical if rol != null else 0
	abrir("pecas")
	await get_tree().process_frame
	rol = _corpo.find_child("Comprar", true, false)
	if rol != null:
		(rol.get_parent() as ScrollContainer).scroll_vertical = onde


func _linha_peca(pai: Control, p: Dictionary) -> HBoxContainer:
	var c := AppKit.linha(AppKit.cartao(pai, Tema.LANCHONETE_CREME, 8), 8)
	c.add_child(FotoPeca.criar(str(p["m"]), 56.0))
	var v := AppKit.coluna(c, -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var n := AppKit.paragrafo(Robotica.nome_peca(p["m"]), 18, Color("#7B2FD6") if Robotica.comp(p["m"])["raro"] else Tema.TEXTO)
	v.add_child(n)
	v.add_child(AppKit.rot("%s · %d%%" % [Dados.t("rob_tipo_" + str(Robotica.comp(p["m"])["tipo"])), roundi(float(p["q"]) * 100.0)], 15, Tema.fraco(0.75)))
	return c


func _descarte(chave: String) -> void:
	var t := TelaSucata.new()
	var l := loja
	var b := bancada
	t.loja = l
	t.chave = chave
	t.ao_levar = func(): _voltar.call_deferred(l, b, "pecas")
	l.abrir_tela(t)


static func _voltar(l: Loja, b: BancadaServico, qual: String) -> void:
	if not is_instance_valid(l):
		return
	var t := TelaRobotica.new()
	t.loja = l
	t.bancada = b if is_instance_valid(b) else null
	t.aba = qual
	l.abrir_tela(t)


# --- Pedidos e marca ------------------------------------------------------------------------------

func _aba_pedidos() -> void:
	var rol := _rola()
	var marca := AppKit.cartao(rol, Color("#DCEBF7"), 12)
	var h := AppKit.linha(marca, 10)
	h.add_child(AppKit.rot(Dados.t("rob_marca"), 19, Tema.DESTAQUE))
	var campo := LineEdit.new()
	campo.name = "NomeMarca"
	campo.text = str(Robotica.marca()["nome"])
	campo.placeholder_text = Dados.t("rob_marca_padrao")
	campo.max_length = 18
	campo.custom_minimum_size = Vector2(260, 46)
	campo.text_changed.connect(func(t: String):
		Robotica.marca()["nome"] = t.strip_edges()
		titulo.text = Dados.t("rob_titulo", {"marca": Robotica.nome_marca()}))
	h.add_child(campo)
	var n := Robotica.nivel_marca()
	var faixas: Array = Robotica.dados()["marca"]
	h.add_child(AppKit.rot(Dados.t("rob_marca_%d" % n), 19, Tema.TEXTO))
	var xp := float(Robotica.marca()["xp"])
	AppKit.barra(h, 1.0 if n >= faixas.size() else (xp - float(faixas[n - 1])) / (float(faixas[n]) - float(faixas[n - 1])), Color("#3FA7D6"), 16.0)
	h.add_child(AppKit.rot(Dados.t("rob_vendidos", {"n": int(Robotica.estado()["vendas"]["total"])}), 17, Tema.fraco(0.8)))
	rol.add_child(AppKit.rot(Dados.t("rob_encomendas"), 21, Tema.DESTAQUE))
	var prontos := Robotica.robos().filter(Robotica.completo)
	for e: Dictionary in Robotica.encomendas():
		var c := AppKit.linha(AppKit.cartao(rol, Tema.LANCHONETE_CREME, 12), 12)
		var v := AppKit.coluna(c, 2)
		v.add_child(AppKit.rot(Dados.t("rob_enc_titulo", {"quem": e["quem"], "funcao": Dados.t("rob_f_" + str(e["funcao"]))}), 20, Tema.TEXTO))
		v.add_child(AppKit.paragrafo("“%s”" % Dados.t("rob_f_%s_fala" % e["funcao"]), 16, Tema.fraco(0.85)))
		# o robô que mais se aproxima do pedido: dá pra ver o que falta
		var melhor := {}
		var falta := 99
		for r: Dictionary in prontos:
			var f := Robotica.exigencias(r, e["funcao"], e["quer"]).filter(func(x): return not x[1]).size()
			if f < falta:
				falta = f
				melhor = r
		var ex := Robotica.exigencias(melhor if not melhor.is_empty() else robo, e["funcao"], e["quer"])
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 14)
		v.add_child(fl)
		for x: Array in ex:
			var ok: bool = x[1] and not melhor.is_empty()
			fl.add_child(AppKit.rot(("✔ " if ok else "○ ") + str(x[0]), 16, AppKit.VERDE if ok else Tema.fraco(0.9)))
		if str(e["cor"]) != "":
			var bola := Panel.new()
			bola.custom_minimum_size = Vector2(22, 22)
			var s := StyleBoxFlat.new()
			s.bg_color = Color(str(e["cor"]))
			s.set_corner_radius_all(11)
			bola.add_theme_stylebox_override("panel", s)
			fl.add_child(bola)
			fl.add_child(AppKit.rot(Dados.t("rob_enc_cor"), 16, Tema.fraco(0.9)))
		var d := AppKit.coluna(c, 2, false)
		d.custom_minimum_size.x = 210
		d.add_child(AppKit.rot("R$ " + Dados.reais(float(e["paga"])), 22, AppKit.VERDE))
		d.add_child(AppKit.rot(Dados.t("rob_enc_prazo", {"n": int(e["ate"]) - Jogo.dia}), 15, Tema.fraco(0.75)))
		var b := AppKit.botao(d, Dados.t("rob_entregar", {"nome": melhor["nome"]}) if falta == 0 else Dados.t("rob_enc_falta"), _entregar.bind(melhor, e), Tema.SUCESSO, Vector2(210, 50), 17)
		b.name = "Entregar_%d" % int(e["n"])
		b.disabled = falta != 0
	rol.add_child(AppKit.rot(Dados.t("rob_vitrine", {"n": Robotica.compradores_hoje()}), 21, Tema.DESTAQUE))
	rol.add_child(AppKit.paragrafo(Dados.t("rob_vitrine_como"), 16, Tema.fraco(0.8)))
	for r: Dictionary in prontos:
		var a := Robotica.anuncios(r)
		var c := AppKit.linha(AppKit.cartao(rol, Tema.LANCHONETE_CREME, 12), 12)
		var v := AppKit.coluna(c, 2)
		v.add_child(AppKit.rot(str(r["nome"]), 20, Tema.TEXTO))
		v.add_child(AppKit.paragrafo(Dados.t("rob_serve_pra", {"lista": ", ".join(a.map(func(f): return Dados.t("rob_f_" + str(f))))}) if not a.is_empty() else Dados.t("rob_nao_serve"), 16, Tema.fraco(0.85)))
		if not a.is_empty():
			a.sort_custom(func(x, y): return Robotica.preco_justo(r, x) > Robotica.preco_justo(r, y))
			var b := AppKit.botao(c, Dados.t("rob_vender", {"v": Dados.reais(Robotica.preco_justo(r, a[0]))}), _vender.bind(r, str(a[0])), Tema.SUCESSO, Vector2(230, 54), 17)
			b.name = "VenderRobo_%d" % int(r["id"])
			b.disabled = Robotica.compradores_hoje() <= 0


func _entregar(r: Dictionary, e: Dictionary) -> void:
	var paga := Robotica.entregar(r, e)
	if paga > 0.0:
		_festa_da_venda(Dados.t("rob_entregou", {"quem": e["quem"], "nome": r["nome"], "v": Dados.reais(paga)}))


func _festa_da_venda(texto: String) -> void:
	Visuais.tocar("vendeu", -4.0)
	Efeitos.confete_tela(self)
	Eventos.avisar(texto, "bom")
	abrir("pedidos")


func _vender(r: Dictionary, funcao: String) -> void:
	limpar_conteudo()
	titulo.text = Dados.t("rob_f_" + funcao) + " · " + str(r["nome"])
	_negocio = PainelNegocio.criar(Negociacao.new(Robotica.preco_justo(r, funcao), loja._rng, true))
	conteudo.add_child(_negocio)
	_negocio.fechou.connect(func(v: float):
		Robotica.vender(r, v)
		_festa_da_venda(Dados.t("rob_vendeu", {"nome": r["nome"], "v": Dados.reais(v)})))
	_negocio.desistiu.connect(func(): Robotica.estado()["vendas"]["n"] = int(Robotica.estado()["vendas"]["n"]) + 1)
	AppKit.botao(conteudo, Dados.t("rob_voltar"), abrir.bind("pedidos"), Tema.CREME, Vector2(260, 54), 19).name = "Voltar"


# --- Provas ---------------------------------------------------------------------------------------

func _escolhe_robo(pai: Control) -> void:
	var h := AppKit.linha(pai, 8)
	h.add_child(AppKit.rot(Dados.t("rob_com_qual"), 18, Tema.fraco(0.85)))
	for r: Dictionary in Robotica.robos():
		var b := AppKit.botao(h, str(r["nome"]), func():
			robo = r
			abrir(aba), Color("#FFE2A8") if is_same(r, robo) else Tema.CREME, Vector2(120, 46), 17)
		b.name = "Com_%d" % int(r["id"])
		b.disabled = not Robotica.completo(r)
	if not Robotica.completo(robo):
		pai.add_child(AppKit.paragrafo(Dados.t("rob_incompleto"), 18, Tema.ALERTA))


func _aba_provas() -> void:
	var rol := _rola()
	_escolhe_robo(rol)
	for p: String in PROVAS:
		var c := AppKit.linha(AppKit.cartao(rol, Tema.LANCHONETE_CREME, 12), 12)
		var v := AppKit.coluna(c, 2)
		v.add_child(AppKit.rot(Dados.t("rob_prova_" + p), 21, Tema.DESTAQUE))
		v.add_child(AppKit.paragrafo(Dados.t("rob_prova_%s_d" % p), 17, Tema.fraco(0.85)))
		var n := int(robo["provas"].get(p, 0))
		v.add_child(AppKit.rot(Dados.t("rob_melhor", {"n": n}) if n > 0 else Dados.t("rob_sem_teste"), 16, AppKit.VERDE if n >= Robotica.PROVA_MIN else Tema.fraco(0.75)))
		var b := AppKit.botao(c, Dados.t("rob_testar"), testar.bind(p), Tema.SUCESSO, Vector2(170, 60), 20)
		b.name = "Testar_" + p
		b.disabled = not Robotica.completo(robo)


func testar(p: String) -> void:
	_disputa = {"tipo": "teste", "prova": p}
	_jogar(p, {}, false)


func _jogar(p: String, rival: Dictionary, secreto: bool) -> void:
	_centro.visible = false
	palco = PalcoRobo.new()
	palco.iniciar(self, p, robo, rival, secreto)
	palco.acabou.connect(_acabou)
	if bt_x != null:
		move_child(bt_x, -1)
		_encaixar()


func _tirar_palco() -> void:
	if palco != null and is_instance_valid(palco):
		palco.sair()
	palco = null


func _acabou(p: ProvaRobo) -> void:
	if _fechando:
		return
	_tirar_palco()
	var gastou := Robotica.gastar_pecas(robo, p.robos[0].dano)
	if gastou:
		Eventos.avisar(Dados.t("rob_peca_gasta"), "ruim")
	match str(_disputa["tipo"]):
		"teste":
			var antes := int(robo["provas"].get(p.modo, 0))
			Robotica.guardar_prova(robo, p.modo, p.resultado())
			Progressao.ganhar("robo_prova")
			_resultado(p, Dados.t("rob_fim_teste", {"n": p.resultado()}), [[Dados.t("rob_melhor", {"n": maxi(antes, p.resultado())}), ""]] + _medidas(p), testar.bind(p.modo), "provas")
		"liga":
			var k := int(_disputa["k"])
			var r := Robotica.fim_da_liga(robo, p.modo, k, p.venceu)
			_resultado(p, Dados.t("rob_venceu" if p.venceu else "rob_perdeu"), _ganhos(r, p.venceu, str(Robotica.rivais(p.modo)[k]["quem"])) + _medidas(p), desafiar.bind(p.modo, k), "liga")
		"clube":
			_disputa["ganhou"] += int(p.venceu)
			_disputa["i"] += 1
			var provas: Array = _disputa["rival"]["provas"]
			var faltam := provas.size() - int(_disputa["i"])
			var precisa := provas.size() / 2 + 1 if provas.size() != 2 else 2
			if faltam > 0 and int(_disputa["ganhou"]) < precisa and int(_disputa["ganhou"]) + faltam >= precisa:
				_entre_provas(p)
				return
			var venceu := int(_disputa["ganhou"]) >= precisa
			var r := Robotica.fim_do_clube(robo, venceu)
			_resultado(p, Dados.t("rob_venceu" if venceu else "rob_perdeu"), _ganhos(r, venceu, str(_disputa["rival"]["quem"])) + _medidas(p), abrir.bind("clube"), "clube", venceu)
	Jogo.salvar()


func _ganhos(r: Dictionary, venceu: bool, quem: String) -> Array:
	if not venceu:
		return [[Dados.t("rob_dica_perdeu", {"quem": quem}), ""]]
	var l := []
	if float(r["premio"]) > 0.0:
		l.append([Dados.t("rob_premio"), "R$ " + Dados.reais(float(r["premio"]))])
	if str(r["peca"]) != "":
		l.append([Dados.t("rob_ganhou_peca"), Robotica.nome_peca(r["peca"])])
	if int(r.get("fama", 0)) > 0:
		l.append([Dados.t("rob_fama"), "+%d" % int(r["fama"])])
	return l


func _medidas(p: ProvaRobo) -> Array:
	var r := p.robos[0]
	return [[Dados.t("rob_m_topo"), "%.1f m/s" % r.topo], [Dados.t("rob_bateria"), "%d%%" % roundi(r.bateria() * 100.0)], [Dados.t("rob_m_dano"), "%d%%" % roundi(r.dano * 100.0)]] \
		+ ([[Dados.t("rob_m_toques"), str(p.toques)]] if p.modo != "sumo" else [])


func _resultado(p: ProvaRobo, nome: String, linhas: Array, de_novo: Callable, volta: String, festa := false) -> void:
	_centro.visible = true
	limpar_conteudo()
	titulo.text = nome
	var c := AppKit.cartao(conteudo)
	c.custom_minimum_size.x = 620
	for x: Array in linhas:
		if str(x[1]) == "":
			c.add_child(AppKit.paragrafo(str(x[0]), 21, Tema.DESTAQUE))
		else:
			AppKit.par(c, str(x[0]), str(x[1]), Tema.TEXTO, 20)
	c.add_child(AppKit.paragrafo(_conselho(p), 18, Tema.fraco(0.9)))
	if festa:
		Efeitos.confete_tela(self)
	var h := AppKit.linha(conteudo, 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	AppKit.botao(h, Dados.t("rob_de_novo"), de_novo, Tema.CREME, Vector2(240, 62), 21).name = "DeNovo"
	AppKit.botao(h, Dados.t("rob_ajustar"), abrir.bind("montar"), Color("#DCEBF7"), Vector2(240, 62), 21).name = "Ajustar"
	AppKit.botao(h, Dados.t("rob_voltar"), abrir.bind(volta), Tema.SUCESSO, Vector2(240, 62), 21).name = "Pronto"


## O que mais pesou: a dica aponta o atributo que faltou.
func _conselho(p: ProvaRobo) -> String:
	var r := p.robos[0]
	if r.carga <= 0.0:
		return Dados.t("rob_c_bateria")
	if r.dano > 0.6:
		return Dados.t("rob_c_dano")
	if p.modo != "sumo" and p.toques >= 5:
		return Dados.t("rob_c_toques")
	if p.robos.size() > 1 and not p.venceu:
		if p.modo == "sumo":
			return Dados.t("rob_c_fraco" if minf(r.a["forca"], r.a["aderencia"]) < minf(p.robos[1].a["forca"], p.robos[1].a["aderencia"]) else "rob_c_empurrado")
		return Dados.t("rob_c_lento" if float(r.a["vel"]) < float(p.robos[1].a["vel"]) else "rob_c_pilotagem")
	return Dados.t("rob_c_bom")


# --- Liga -----------------------------------------------------------------------------------------

func _aba_liga() -> void:
	var rol := _rola()
	_escolhe_robo(rol)
	var h := AppKit.linha(rol, 12)
	for p: String in LIGAS:
		var col := AppKit.coluna(h, 8)
		var t := AppKit.rot(Dados.t("rob_prova_" + p), 21, Tema.DESTAQUE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
		for k in Robotica.rivais(p).size():
			_cartao_rival(col, p, k)


func _cartao_rival(pai: Control, p: String, k: int) -> void:
	var d: Dictionary = Robotica.rivais(p)[k]
	var venceu := k < Robotica.venceu_ate(p)
	var aberto := k <= Robotica.venceu_ate(p)
	var c := AppKit.cartao(pai, Color("#E7F0E2") if venceu else (Tema.LANCHONETE_CREME if aberto else Color("#E6DDD2")), 10)
	c.add_child(AppKit.rot(("✔ " if venceu else "") + str(d["quem"]), 18, Tema.TEXTO if aberto else Tema.fraco(0.5)))
	c.add_child(AppKit.rot("%s · %s" % [d["robo"]["nome"], "★".repeat(k + 1)], 15, Tema.fraco(0.8)))
	if not aberto:
		c.add_child(AppKit.rot("🔒 " + Dados.t("rob_trancado"), 15, Tema.fraco(0.6)))
		return
	c.add_child(AppKit.rot(_forte(d["robo"]), 15, Color("#3A6EA5")))
	var premio := Robotica.premio_da_liga(p, k)
	var b := AppKit.botao(c, Dados.t("rob_desafiar", {"v": Dados.reais(premio)}) if premio > 0.0 else Dados.t("rob_treino"), desafiar.bind(p, k), Tema.SUCESSO if not venceu else Tema.CREME, Vector2(0, 46), 16)
	b.name = "Desafiar_%s_%d" % [p, k]
	b.disabled = not Robotica.completo(robo)
	if int(d["taxa"]) > 0:
		c.add_child(AppKit.rot(Dados.t("rob_taxa", {"v": Dados.reais(float(d["taxa"]))}), 14, Tema.fraco(0.7)))


## Os dois pontos fortes do rival: dá pra montar o robô pensando nele.
static func _forte(r: Dictionary) -> String:
	var a: Dictionary = Robotica.atributos(r)["pontos"]
	var l := Robotica.ATRIBUTOS.duplicate()
	l.sort_custom(func(x, y): return int(a[x]) > int(a[y]))
	return "▲ %s %d  %s %d" % [Dados.t("rob_c_" + str(l[0])), a[l[0]], Dados.t("rob_c_" + str(l[1])), a[l[1]]]


func desafiar(p: String, k: int) -> void:
	var d: Dictionary = Robotica.rivais(p)[k]
	if not Robotica.completo(robo):
		return
	if int(d["taxa"]) > 0 and not Jogo.gastar(float(d["taxa"])):
		Eventos.avisar(Dados.t("rob_sem_dinheiro"), "ruim")
		return
	_disputa = {"tipo": "liga", "prova": p, "k": k}
	_jogar(p, d, false)


# --- Clube ----------------------------------------------------------------------------------------

func _aba_clube() -> void:
	var rol := _rola()
	if not bool(Robotica.clube()["achou"]):
		var c := AppKit.cartao(rol, Color("#2B2344"), 26)
		c.add_child(AppKit.rot(Dados.t("rob_convite_titulo"), 28, Color("#FFD23F")))
		c.add_child(AppKit.paragrafo(Dados.t("rob_convite"), 21, Color("#EDE6FF")))
		c.add_child(AppKit.paragrafo(Sucatas.pista_da_arena(), 21, Color("#4BE0C4")))
		return
	var topo := AppKit.cartao(rol, Color("#2B2344"), 14)
	topo.add_child(AppKit.rot(Dados.t("rob_clube_nome") + "  ·  " + Robotica.posto(), 23, Color("#FFD23F")))
	topo.add_child(AppKit.rot(Dados.t("rob_clube_fama", {"n": int(Robotica.clube()["fama"])}), 17, Color("#EDE6FF")))
	_escolhe_robo(rol)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	rol.add_child(g)
	var atual := Robotica.rival_do_clube()
	for k in Robotica.degraus().size():
		var d: Dictionary = Robotica.degraus()[k]
		var venceu := k < int(Robotica.clube()["degrau"])
		var vez: bool = d["id"] == atual["id"]
		var c := AppKit.cartao(g, Color("#4A3B7A") if vez else (Color("#35504A") if venceu else Color("#241E38")), 12)
		c.custom_minimum_size.x = 360
		if not venceu and not vez:
			c.add_child(AppKit.rot("???", 20, Color("#A79BC8")))
			c.add_child(AppKit.paragrafo(Dados.t("rob_clube_escuro"), 15, Color("#8F84AE")))
			continue
		c.add_child(AppKit.rot(("✔ " if venceu else "") + str(d["quem"]), 20, Color("#FFF3DC")))
		c.add_child(AppKit.rot(str(d["robo"]["nome"]) + "  ·  " + " + ".join((d["provas"] as Array).map(func(p): return Dados.t("rob_prova_" + str(p)))), 15, Color("#D8CCF5")))
		if not vez:
			continue
		c.add_child(AppKit.paragrafo("“%s”" % Dados.t("rob_clube_" + str(d["id"])), 16, Color("#EDE6FF")))
		c.add_child(AppKit.rot(_forte(d["robo"]), 15, Color("#8FD6FF")))
		c.add_child(AppKit.rot("R$ %s%s" % [Dados.reais(float(atual["premio"])), "  +  " + Robotica.nome_peca(d["peca"]) if not Robotica.campeao() else ""], 17, Color("#FFD23F")))
		var b := AppKit.botao(c, Dados.t("rob_clube_desafiar") if Robotica.pode_desafiar() else Dados.t("rob_clube_amanha"), desafiar_clube, Tema.DESTAQUE, Vector2(0, 50), 19)
		b.name = "DesafiarClube"
		b.disabled = not Robotica.completo(robo) or not Robotica.pode_desafiar()


func desafiar_clube() -> void:
	if not Robotica.completo(robo) or not Robotica.pode_desafiar():
		return
	var d := Robotica.rival_do_clube()
	_disputa = {"tipo": "clube", "rival": d, "i": 0, "ganhou": 0}
	_jogar(str(d["provas"][0]), d, true)


## O desafio do clube pode ter mais de uma prova: o placar e a próxima.
func _entre_provas(p: ProvaRobo) -> void:
	_centro.visible = true
	limpar_conteudo()
	titulo.text = Dados.t("rob_venceu" if p.venceu else "rob_perdeu")
	var d: Dictionary = _disputa["rival"]
	var i := int(_disputa["i"])
	conteudo.add_child(AppKit.paragrafo(Dados.t("rob_clube_placar", {"a": _disputa["ganhou"], "b": i - int(_disputa["ganhou"]), "prova": Dados.t("rob_prova_" + str(d["provas"][i]))}), 23))
	AppKit.botao(conteudo, Dados.t("rob_proxima"), func(): _jogar(str(d["provas"][i]), d, true), Tema.SUCESSO, Vector2(320, 66), 22).name = "Proxima"


# --- Sair -----------------------------------------------------------------------------------------

func _on_fechar() -> void:
	if palco != null and is_instance_valid(palco):  # largar no meio: a taxa já foi e não conta como treino
		_tirar_palco()
		abrir({"teste": "provas"}.get(_disputa["tipo"], _disputa["tipo"]))
		return
	Jogo.salvar()
	fechar()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()
