class_name TelaMods
extends TelaBase
## O Mod Menu do Demo & Testes: categorias à esquerda, busca em cima, comandos em cartões grandes. Um comando pode abrir uma lista
## (qual cliente, qual prato, pra que loja). Só existe com o Laboratorio ativo, e cada toque passa por Laboratorio.executar.

const COLUNAS := 3

static var _cat := "negocios"  # volta onde estava

var _busca: LineEdit
var _grade: GridContainer
var _lado: VBoxContainer
var _onde: Label
var _lista: Array = []
var _aberto: Dictionary = {}  # comando com sub-lista à mostra


## O botão que fica no HUD da partida de testes.
static func por_botao(loja: Loja) -> void:
	var b := Tema.botao(Dados.t("lab_botao"), func(): TelaMods.abrir(loja), Vector2(150, 60))
	b.name = "BotaoMods"
	Tema.pintar_botao(b, Color("#7B4BB7"))
	Tema.por_icone(b, "acao_mexer", 38)
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)  # entre o cartão do dia e as dicas, que cobriam o botão
	b.offset_left = 14
	b.offset_right = 164
	b.offset_top = 190
	b.offset_bottom = 250
	loja.hud.add_child(b)
	var olho := Timer.new()  # com uma tela aberta ele só atrapalharia (e não abre)
	olho.wait_time = 0.12
	olho.autostart = true
	olho.timeout.connect(func():
		b.visible = not loja.tem_tela_aberta()
		var q := loja.hud.get_node("Estado") as Control  # o quadro cresce quando a loja abre
		b.position.y = q.position.y + q.size.y + 8.0)
	b.add_child(olho)


static func abrir(loja: Loja) -> void:
	if Laboratorio.ativo() and not loja.tem_tela_aberta():
		loja.abrir_tela(_nova(loja))


func montar() -> void:
	titulo.text = Dados.t("lab_mods")
	if not Laboratorio.ativo():
		queue_free()
		return
	_lista = Laboratorio.comandos(loja)
	var h := AppKit.linha(conteudo, 16)
	_lado = AppKit.coluna(h, 6, false)
	_lado.custom_minimum_size.x = 214
	var dir := AppKit.coluna(h, 10)
	dir.custom_minimum_size = Vector2(870, 520)
	var topo := AppKit.linha(dir, 12)
	_onde = AppKit.rot("", 22, Tema.DESTAQUE)
	_onde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_onde)
	_busca = LineEdit.new()
	_busca.name = "Busca"
	_busca.placeholder_text = Dados.t("lab_buscar")
	_busca.custom_minimum_size = Vector2(340, 50)
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(func(_t):
		_aberto = {}
		_mostrar())
	topo.add_child(_busca)
	var r := AppKit.rolagem(dir)
	_grade = GridContainer.new()
	_grade.columns = COLUNAS
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	r.add_child(_grade)
	_mostrar()


static func _sem_acento(t: String) -> String:
	t = t.to_lower()
	for par in [["áàâã", "a"], ["éê", "e"], ["í", "i"], ["óôõ", "o"], ["úü", "u"], ["ç", "c"], ["ñ", "n"]]:
		for ch in par[0]:
			t = t.replace(ch, par[1])
	return t


## Os comandos que a busca (ou a categoria) mostra. Achado dentro de uma sub-lista também conta.
func achados(texto: String) -> Array:
	if texto.strip_edges() == "":
		return _lista.filter(func(c): return c["cat"] == _cat)
	var alvo := _sem_acento(texto.strip_edges())
	var r := []
	for c: Dictionary in _lista:
		if _sem_acento(Dados.t(c["nome"])).contains(alvo) or _sem_acento(Dados.t("lab_cat_" + c["cat"])).contains(alvo):
			r.append(c)
		elif c.has("opcoes"):
			for o: Array in c["opcoes"].call():
				if _sem_acento(str(o[0])).contains(alvo):
					r.append({"id": c["id"], "cat": c["cat"], "icone": o[1], "titulo": "%s: %s" % [Dados.t(c["nome"]).trim_suffix("…").trim_suffix("..."), o[0]], "acao": o[2], "fecha": c.get("fecha", false)})
	return r


func _mostrar() -> void:
	for f in _lado.get_children() + _grade.get_children():
		f.get_parent().remove_child(f)
		f.queue_free()
	for c: Array in Laboratorio.CATEGORIAS:
		var b := AppKit.botao(_lado, Dados.t("lab_cat_" + c[0]), func():
			_cat = c[0]
			_aberto = {}
			_busca.text = ""
			_mostrar(), Color(c[2]) if c[0] == _cat and _busca.text == "" else Tema.CREME, Vector2(214, 52), 18)
		b.name = "Cat_" + c[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Tema.por_icone(b, c[1], 34)
	if not _aberto.is_empty():
		_onde.text = Dados.t(_aberto["nome"])
		_cartao("fechar", Dados.t("lab_voltar"), Tema.CREME.darkened(0.08), func():
			_aberto = {}
			_mostrar())
		for o: Array in _aberto["opcoes"].call():
			_cartao(str(o[1]), str(o[0]), _cor(_aberto["cat"]), _rodar.bind({"id": _aberto["id"], "acao": o[2], "fecha": _aberto.get("fecha", false)}))
		return
	var lista := achados(_busca.text)
	_onde.text = Dados.t("lab_cat_" + _cat) if _busca.text == "" else Dados.t("lab_achou", {"n": lista.size()})
	for c: Dictionary in lista:
		var nome := str(c.get("titulo", Dados.t(str(c.get("nome", "")))))
		var b := _cartao(str(c["icone"]), nome + ("  ▸" if c.has("opcoes") else ""), _cor(c["cat"]), func():
			if c.has("opcoes"):
				_aberto = c
				_mostrar()
			else:
				_rodar(c))
		b.name = "Cmd_" + str(c["id"])


func _cor(cat: String) -> Color:
	for c: Array in Laboratorio.CATEGORIAS:
		if c[0] == cat:
			return Color(c[2])
	return Tema.DESTAQUE


func _cartao(icone: String, texto: String, cor: Color, f: Callable) -> Button:
	var b := AppKit.botao(_grade, texto, f, cor, Vector2(278, 84), 18)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if icone != "" and Visuais.icone(icone) != null:
		Tema.por_icone(b, icone, 46)
	return b


## A tela fecha antes quando o comando mexe com a loja viva: ninguém fica mirando uma tela velha.
func _rodar(c: Dictionary) -> void:
	var l := loja
	if bool(c.get("fecha", false)):
		l.fechar_tela()
	if Laboratorio.executar(l, c) and not bool(c.get("fecha", false)):
		Eventos.avisar(Dados.t("lab_feito"), "bom")
		Visuais.tocar("comprou", -6.0)


static func _nova(loja: Loja) -> TelaMods:
	var t := TelaMods.new()
	t.loja = loja
	return t
