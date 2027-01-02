class_name TelaInicio
extends Control
## O começo da carreira, em quatro passos: quem é você, que negócio abrir, a cara da loja e como começar. O palco 3D fica à esquerda
## e mostra cada escolha na hora; nada é gravado até o último botão.

signal comecar

const PASSOS := ["pessoa", "ramo", "fachada", "preparo"]

var passo := 0
var personagem := "mina"
var aparencia := {}
var ramo := "lanchonete"
var idents := {}  # ramo -> identidade em edição
var nomes := {}  # ramo -> nome da loja
var preparo := ""
var ritmo := "normal"  # Ritmo.MODOS
var aprender := true  # false = "já sei jogar": sem as aulas do primeiro dia
var nome_jogador := ""
var palco: Palco3D
var _lado: PanelContainer
var _pontos: HBoxContainer
var _titulo: Label
var _bt_ir: Button
var _boneco: Node3D
var _angulo_anterior := INF
var _cena: Node3D  # a loja no palco
var _gira := 0.0
var _noite := false


func _ready() -> void:
	name = "TelaInicio"
	theme = Tema.criar()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palco = Palco3D.criar()
	palco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(palco)
	palco.ao_girar = func(r: float):
		if passo == 0 and _boneco != null:
			_angulo_anterior = INF
			_boneco.rotation.y += r
		else:
			_gira = clampf(_gira - r * 0.5, -0.7, 0.7)
			_enquadrar(0.15)
	_lado = PanelContainer.new()
	_lado.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_lado.offset_left = -500
	_lado.offset_right = -16
	_lado.offset_top = 16
	_lado.offset_bottom = -16
	add_child(_lado)
	var topo := VBoxContainer.new()
	topo.position = Vector2(24, 18)
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topo)
	_pontos = AppKit.linha(topo, 8)
	_titulo = Tema.titulo("", 40)
	_titulo.custom_minimum_size.x = 740
	topo.add_child(_titulo)
	var baixo := HBoxContainer.new()
	baixo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	baixo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	baixo.offset_left = 24
	baixo.offset_bottom = -22
	baixo.add_theme_constant_override("separation", 14)
	add_child(baixo)
	var volta := Tema.botao(Dados.t("menu_voltar"), voltar, Vector2(170, 72))
	volta.name = "Voltar"
	baixo.add_child(volta)
	_bt_ir = Tema.botao("", avancar, Vector2(300, 72))
	_bt_ir.name = "Avancar"
	Tema.pintar_botao(_bt_ir, Tema.SUCESSO.darkened(0.12))
	baixo.add_child(_bt_ir)
	for r: String in Negocio.todos(true):
		idents[r] = Identidade.padrao(r)
		nomes[r] = ""
	mostrar(0)


func voltar() -> void:
	if passo == 0:
		queue_free()
		return
	mostrar(passo - 1)


func avancar() -> void:
	if passo < PASSOS.size() - 1:
		mostrar(passo + 1)
		return
	var d := {"nome": nome_jogador.strip_edges(), "loja": nomes[ramo] if nomes[ramo] != "" else str(Identidade.padrao(ramo)["nomes"][0]), "aparencia": aparencia, "preparo": preparo}
	Jogo.novo_jogo(personagem, preparo == "reformar", ramo, d)
	Identidade.guardar(Imperio.MATRIZ, idents[ramo])
	Ritmo.definir_modo(ritmo)
	if not aprender:
		Jogo.tutorial_feito = true
	Jogo.salvar()
	comecar.emit()


func mostrar(n: int) -> void:
	passo = n
	_gira = 0.0
	_titulo.text = Dados.t("inicio_" + PASSOS[n])
	_bt_ir.text = Dados.t("inicio_abrir" if n == PASSOS.size() - 1 else "inicio_seguir")
	for c in _pontos.get_children():
		c.free()
	for k in PASSOS.size():
		var p := Panel.new()
		p.custom_minimum_size = Vector2(54 if k == n else 26, 12)
		p.add_theme_stylebox_override("panel", PainelIdentidade._tinta(Tema.DESTAQUE if k <= n else Tema.CREME, false))
		_pontos.add_child(p)
	for c in _lado.get_children():
		c.queue_free()
	var v := AppKit.coluna(_lado, 10)
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	call("_passo_" + PASSOS[n], v)
	_arrumar_palco()
	_enquadrar(0.8)


# --- 1. Quem é você -------------------------------------------------------------------------------

func _passo_pessoa(v: VBoxContainer) -> void:
	var h := AppKit.linha(v, 10)
	var grupo := ButtonGroup.new()
	for id in ["mina", "masculino"]:
		var b := Tema.botao(Dados.t("personagem_" + id), func():
			personagem = id
			aparencia.erase("corpo")
			mostrar(0), Vector2(0, 74))
		b.name = "Pessoa_" + id
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = id == personagem
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Tema.pintar_botao(b, Tema.CREME)
		b.add_theme_stylebox_override("pressed", PainelIdentidade._marcado(Tema.DESTAQUE))
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		h.add_child(b)
	v.add_child(AppKit.rot(Dados.t("inicio_seu_nome"), 20, Tema.DESTAQUE))
	var c := PainelIdentidade.campo(nome_jogador, Dados.t("personagem_" + personagem), 16)
	c.name = "NomeJogador"
	c.text_changed.connect(func(t): nome_jogador = t)
	v.add_child(c)
	var r := AppKit.rolagem(v)
	r.add_theme_constant_override("separation", 12)
	PainelIdentidade.fichas(r, "inicio_jeito", [0, 1, 2], str(int(aparencia.get("corpo", 0))), "inicio_jeito_", func(x):
		aparencia["corpo"] = x
		_vestir("feliz"))
	for p: String in Aparencia.ORDEM:
		PainelIdentidade.amostras(r, "inicio_cor_" + p, Aparencia.CORES[p], str(aparencia.get(p, "")), func(x):
			_mostrar_peca(p)
			aparencia[p] = x
			Aparencia.pintar(_boneco, Aparencia.corpo_id(personagem, aparencia), aparencia))
	var b := AppKit.botao(v, Dados.t("ident_sortear"), func():
		aparencia = Aparencia.sortear()
		mostrar(0), Tema.CREME, Vector2(0, 50), 19)
	b.name = "Sortear"


# O avental longo cobre toda a calça de frente. Preserve o giro manual do jogador.
func _mostrar_peca(parte: String) -> void:
	if parte == "calca":
		if cos(_boneco.rotation.y) > 0.25:
			_angulo_anterior = _boneco.rotation.y
			_boneco.rotation.y = 1.8
	elif _angulo_anterior != INF:
		_boneco.rotation.y = _angulo_anterior
		_angulo_anterior = INF


func _vestir(gesto := "parado") -> void:
	var giro := 0.0
	if _boneco != null and is_instance_valid(_boneco):
		_mostrar_peca("")
		giro = _boneco.rotation.y
		_boneco.free()
	_boneco = Aparencia.boneco(personagem, aparencia)
	_boneco.rotation.y = giro
	palco.mundo.add_child(_boneco)
	Visuais.animar(_boneco, gesto, "parado")


# --- 2. Que negócio -------------------------------------------------------------------------------

static func ordem_dos_ramos() -> Array:
	var l := Negocio.todos(true)
	l.erase("quiosque")
	l.insert(1, "quiosque")
	return l


func _passo_ramo(v: VBoxContainer) -> void:
	var r := AppKit.rolagem(v)
	for id: String in ordem_dos_ramos():
		var n := Negocio.de(id)
		var b := TelaLaboratorio._cartao(n.nome(), Dados.t("inicio_ramo_" + id), str(n.dados.get("icone", "")), n.cor() if id == ramo else Tema.CREME, "Ramo_" + id, func():
			if ramo != id:
				ramo = id
				preparo = ""
				mostrar(1))
		b.custom_minimum_size = Vector2(0, 104)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(b)
	var c := AppKit.cartao(v, Tema.LANCHONETE_CREME, 12)
	c.add_child(AppKit.paragrafo(Dados.t("ramo_%s_desc" % ramo), 18))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	c.add_child(f)
	for k in Dados.t("inicio_faz_" + ramo).split(";"):
		var l := AppKit.rot(k.strip_edges(), 16, Color.WHITE)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", PainelIdentidade._tinta(Negocio.de(ramo).cor().darkened(0.1), false, 4))
		p.add_child(l)
		f.add_child(p)


# --- 3. A cara da loja ----------------------------------------------------------------------------

func _passo_fachada(v: VBoxContainer) -> void:
	if nomes[ramo] == "":
		nomes[ramo] = str(Identidade.padrao(ramo)["nomes"][0])
	var p := PainelIdentidade.criar(ramo, idents[ramo], nomes[ramo])
	p.mudou.connect(func():
		nomes[ramo] = p.nome()
		_fachada())
	v.add_child(p)
	var b := AppKit.botao(v, Dados.t("ident_noite"), func():
		_noite = not _noite
		_fachada(), Tema.CREME, Vector2(0, 50), 19)
	b.name = "DiaNoite"


# --- 4. Como começar ------------------------------------------------------------------------------

func _passo_preparo(v: VBoxContainer) -> void:
	var ops := ["montar", "pronta"] if Negocio.de(ramo).eh_varejo() else (["pronta"] if ramo == "quiosque" else ["reformar", "pronta"])
	if not preparo in ops:
		preparo = ops[0]
	for o: String in ops:
		var b := TelaLaboratorio._cartao(Dados.t("inicio_prep_" + o), Dados.t("inicio_prep_%s_sub" % o), "acao_mexer" if o != "pronta" else "certo", Negocio.de(ramo).cor() if o == preparo else Tema.CREME, "Preparo_" + o, func():
			preparo = o
			mostrar(3))
		b.custom_minimum_size = Vector2(0, 128)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(b)
	var aulas := AppKit.linha(v, 10)
	for sim: bool in [true, false]:
		var b := TelaOpcoes._marcavel(Dados.t("ritmo_aprender" if sim else "ritmo_ja_sei"), sim == aprender, func():
			aprender = sim
			mostrar(3), Vector2(0, 58))
		b.name = "Aulas_sim" if sim else "Aulas_nao"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aulas.add_child(b)
	var dica := "ritmo_ja_sei_dica" if not aprender else ("ritmo_aprender_dica_varejo" if Negocio.de(ramo).eh_varejo() else "ritmo_aprender_dica")
	v.add_child(AppKit.paragrafo(Dados.t(dica), 17, Tema.fraco(0.85)))
	TelaOpcoes.escolha_do_ritmo(v, ritmo, func(m: String):
		ritmo = m
		mostrar(3))
	var c := AppKit.cartao(v, Tema.LANCHONETE_CREME, 14)
	AppKit.par(c, Dados.t("inicio_quem"), nome_jogador if nome_jogador != "" else Dados.t("personagem_" + personagem))
	AppKit.par(c, Dados.t("inicio_loja"), nomes[ramo])
	AppKit.par(c, Dados.t("inicio_negocio"), Negocio.de(ramo).nome())
	c.add_child(AppKit.paragrafo(Dados.t("inicio_historia"), 18, Tema.fraco(0.85)))


# --- Palco ----------------------------------------------------------------------------------------

func _arrumar_palco() -> void:
	if passo != 0 and not is_instance_valid(_boneco):
		_vestir()

	if passo == 0:
		_vestir("feliz")
		if _cena != null:
			_cena.free()
			_cena = null
	else:
		_angulo_anterior = INF
		_boneco.position = Vector3(-2.45, 0, 2.4)
		_boneco.rotation.y = 0.35
		_fachada()
	_noite = _noite and passo >= 2


func _fachada() -> void:
	if _cena != null:
		_cena.free()
	_cena = Node3D.new()
	palco.mundo.add_child(_cena)
	palco.anoitecer(1.0 if _noite else 0.0)
	var nome: String = nomes[ramo] if nomes[ramo] != "" else str(Identidade.padrao(ramo)["nomes"][0])
	if ramo == "quiosque":
		var q := LojaQuiosque.vitrine(idents[ramo], nome)
		(q.get_node("Fachada") as Fachada).noite(1.0 if _noite else 0.0)
		_cena.add_child(q)
		if passo == 1:
			_produtos()
		return
	var f := Fachada.criar(idents[ramo], nome, -4.6, 4.6)
	f.noite(1.0 if _noite else 0.0)
	_cena.add_child(f)
	var porta := MeshInstance3D.new()  # a porta e o escuro de dentro
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.7)
	porta.mesh = q
	porta.position = Vector3(0, 1.35, 0.02)
	porta.material_override = Visuais.material(Color("#5A4636") if not _noite else Color("#FFD28A"))
	_cena.add_child(porta)
	var calcada := MeshInstance3D.new()
	var cx := BoxMesh.new()
	cx.size = Vector3(13, 0.1, 4.6)
	calcada.mesh = cx
	calcada.position = Vector3(0, -0.03, 2.2)
	calcada.material_override = Visuais.material(Color("#C9C2B8"))
	_cena.add_child(calcada)
	if passo == 1:
		_produtos()


## O que o ramo vende, na calçada, chegando num pulinho.
func _produtos() -> void:
	var lista: Array = Dados.identidade["padrao"].get(ramo, {}).get("mostra", [])
	var ramo_de_antes := Jogo.ramo  # os modelos são procurados na pasta do ramo
	Jogo.ramo = ramo
	for k in lista.size():
		var no := Vitrine.modelo_peca(str(lista[k]))
		if no == null:
			continue
		var caixa := Vitrine.caixa_de(no)
		var suporte := Node3D.new()
		suporte.position = Vector3(-1.5 + k * 2.0, 0.02, 1.5 + (k % 2) * 0.5)
		suporte.rotation.y = -0.25 + k * 0.1
		suporte.scale = Vector3.ONE * minf(1.0, 1.7 / maxf(caixa.size.length() / 1.7, 0.1))
		suporte.add_child(no)
		_cena.add_child(suporte)
		if not Acesso.calma:
			var alvo := suporte.scale
			suporte.scale = alvo * 0.01
			var tw := suporte.create_tween()
			tw.tween_interval(0.12 * k)
			tw.tween_property(suporte, "scale", alvo, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Jogo.ramo = ramo_de_antes


func _enquadrar(tempo: float) -> void:
	if passo == 0:
		palco.enquadrar(Vector3(0.62, 1.15, 3.9), Vector3(0.62, 0.72, 0), tempo)
		return
	var olha := Vector3(2.75, 1.75, 0.5)
	var longe: float = [0.0, 12.0, 11.6, 12.6][passo]
	palco.enquadrar(Vector3(olha.x + sin(_gira) * longe, 2.3, cos(_gira) * longe), olha, tempo)
