class_name TelaMissoes
extends TelaBase
## Missões, desafios de hoje e o álbum de figurinhas. Abre pelo botão da HUD ou pela tecla J.

const ABAS := [["missoes", "missoes"], ["hoje", "desafios"], ["album", "figurinha"]]
const ROXO := Color("#7B4BB7")

static var aba := "missoes"

var _abas: HBoxContainer
var _corpo: VBoxContainer
var _pista := ""  # figurinha tocada


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	titulo.text = Dados.t("mv_titulo")
	painel.custom_minimum_size = Vector2(1020, 620)
	_abas = linha()
	_abas.alignment = BoxContainer.ALIGNMENT_CENTER
	var caixa := VBoxContainer.new()
	caixa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conteudo.add_child(caixa)
	_corpo = AppKit.rolagem(caixa)
	mostrar()


func mostrar(nova := "") -> void:
	if nova != "":
		aba = nova
		_pista = ""
	for c in _abas.get_children() + _corpo.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	for a in ABAS:
		var b := AppKit.botao(_abas, Dados.t("mv_aba_" + str(a[0])), mostrar.bind(a[0]), ROXO if a[0] == aba else Tema.CREME, Vector2(230, 60), 23)
		b.name = "Aba_" + str(a[0])
		Tema.por_icone(b, str(a[1]), 36)
	if not Missoes.ligado():
		_vazio("mv_sem_rua")
		return
	match aba:
		"missoes": _missoes()
		"hoje": _hoje()
		"album": _album()


func _on_fechar() -> void:
	fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("missoes"):
		get_viewport().set_input_as_handled()
		fechar()


func _titulo(texto: String) -> void:
	_corpo.add_child(AppKit.rot(texto, 23, Tema.DESTAQUE))


func _vazio(chave: String) -> void:
	var l := AppKit.paragrafo(Dados.t(chave), 20, Tema.fraco(0.75))
	AppKit.cartao(_corpo).add_child(l)


## Um cartão com o ícone à esquerda. Devolve [a linha, a coluna do texto].
func _cartao(icone: String, nome: String, texto: String) -> Array:
	var h := AppKit.linha(AppKit.cartao(_corpo, Tema.LANCHONETE_CREME, 12), 16)
	var i := PainelReceita.imagem(icone, 62)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(i)
	var col := AppKit.coluna(h, 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(AppKit.rot(nome, 22))
	if texto != "":
		col.add_child(AppKit.paragrafo(texto, 18, Tema.fraco(0.85)))
	return [h, col]


func _premio(pai: Control, texto: String) -> void:
	var l := AppKit.rot(texto, 18, AppKit.VERDE)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pai.add_child(l)


# --- Missões --------------------------------------------------------------------------------------

func _missoes() -> void:
	_titulo(Dados.t("mv_ativas"))
	for a: Dictionary in Missoes.ativas():
		var id := str(a["id"])
		var aqui := Missoes.vale_aqui(Missoes.def(id)["ramos"])
		var par := _cartao(Missoes.icone(id), Missoes.titulo(id), Missoes.objetivo(a) + ("" if aqui else " · " + Dados.t("mv_em_unidade")))
		_premio(par[1], Missoes.texto_premio(Missoes.def(id)["premio"]))
		if Missoes.meta(id) > 1:
			AppKit.barra(par[1], float(a["n"]) / Missoes.meta(id), Missoes.cor(id))
		var segue: bool = Missoes.estado()["seguindo"] == id
		var bs := AppKit.linha(par[0], 8)
		bs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		AppKit.botao(bs, Dados.t("mv_desistir"), func():
			Missoes.desistir(id)
			mostrar(), Tema.CREME, Vector2(130, 56), 18)
		AppKit.botao(bs, Dados.t("mv_seguindo" if segue else "mv_seguir"), func():
			Missoes.seguir(id)
			mostrar(), AppKit.VERDE if segue else Color("#2F7FD6"), Vector2(150, 56), 19)
	if Missoes.ativas().is_empty():
		_vazio("mv_nenhuma_ativa")
	_titulo(Dados.t("mv_disponiveis"))
	var ofertas := Missoes.ofertas() if loja.cidade != null else []
	for o: Dictionary in ofertas:
		var id := str(o["id"])
		var m := int(Missoes.lugar(o["p"]).distance_to(loja.jogador.global_position))
		var par := _cartao(Missoes.icone(id), Missoes.titulo(id), "%s · %s" % [Missoes.nome_de(str(Missoes.def(id)["quem"])), Dados.t("mv_a_metros", {"m": m})])
		_premio(par[1], Missoes.texto_premio(Missoes.def(id)["premio"]))
		AppKit.botao(par[0], Dados.t("mv_ir_ate"), func():
			Missoes.seguir(id)
			fechar(), Color("#2F7FD6"), Vector2(220, 56), 18).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ofertas.is_empty():
		_vazio("mv_nenhuma_disp")


# --- Hoje -----------------------------------------------------------------------------------------

func _hoje() -> void:
	var e := loja.mundo_vivo.evento
	if e != null:
		_titulo(Dados.t("mv_hoje_evento"))
		_cartao(str(e.cfg["icone"]), Dados.t("mv_ev_" + e.id), e.texto())
	_titulo(Dados.t("mv_hoje_diarios"))
	for x: Dictionary in Missoes.diarios():
		_desafio(x)
	var falta := Missoes.dias_da_semana()
	_titulo("%s · %s" % [Dados.t("mv_hoje_semanal"), Dados.t("mv_hoje_ultimo") if falta <= 1 else Dados.t("mv_hoje_faltam", {"n": falta})])
	_desafio(Missoes.semanal())


func _desafio(x: Dictionary) -> void:
	var par := _cartao("certo" if x["ok"] else ("setor_" + str(x["setor"]) if x.has("setor") else "desafios"), Missoes.nome_desafio(x), "")
	var h := AppKit.linha(par[1], 12)
	AppKit.barra(h, float(x["n"]) / float(x["m"]), Color("#58B368") if x["ok"] else ROXO, 16.0)
	h.add_child(AppKit.rot("%d/%d" % [int(x["n"]), int(x["m"])], 18))
	var p := AppKit.rot(Missoes.premio_desafio(x), 19, AppKit.VERDE)
	p.custom_minimum_size.x = 210
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(par[0] as Control).add_child(p)


# --- Álbum ----------------------------------------------------------------------------------------

func _album() -> void:
	var tem := Missoes.album()
	var topo := AppKit.linha(AppKit.cartao(_corpo, Color("#FFE9A8"), 10), 12)
	topo.add_child(PainelReceita.imagem("figurinha", 40))
	topo.add_child(AppKit.paragrafo(Dados.t("mv_album_conta", {"n": tem.size(), "m": Missoes.figurinhas().size()}) + ". "
		+ (Dados.t("mv_album_dica") if _pista == "" else "%s: %s" % [Dados.t("mv_fig_" + _pista), Dados.t("mv_fig_%s_pista" % _pista)]), 19))
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	_corpo.add_child(grade)
	for pg: Dictionary in Missoes.dados()["album"]:
		var completa: bool = (Missoes.estado()["paginas"] as Array).has(pg["id"])
		var col := AppKit.cartao(grade, Color("#E3F1D8") if completa else Tema.LANCHONETE_CREME, 12)
		var h := AppKit.linha(col)
		var nome := AppKit.rot(Dados.t("mv_pag_" + str(pg["id"])), 21)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nome)
		if completa:
			h.add_child(PainelReceita.imagem("certo", 26))
		h.add_child(AppKit.rot(Dados.t("mv_album_completa") if completa else "%d/%d" % [(pg["itens"] as Array).filter(func(i): return tem.has(i)).size(), (pg["itens"] as Array).size()], 18, Tema.fraco(0.8)))
		var fila := AppKit.linha(col, 6)
		for id: String in pg["itens"]:
			fila.add_child(_figurinha(id, tem.has(id)))
		col.add_child(AppKit.paragrafo(Dados.t("mv_album_premio", {"premio": Missoes.texto_premio(pg["premio"])}), 16, AppKit.VERDE))


func _figurinha(id: String, tem: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(84, 84)
	b.tooltip_text = Dados.t("mv_fig_" + id)
	for k in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color.WHITE if tem else Color("#D9CBB4")
		s.set_corner_radius_all(10)
		s.border_color = Color("#FFC83D") if tem else (ROXO if _pista == id else Color("#C2B196"))
		s.set_border_width_all(4 if k != "focus" else 5)
		b.add_theme_stylebox_override(k, s)
	var i := TextureRect.new()
	i.texture = Missoes.imagem(id)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(i)
	if not tem:
		i.modulate = Color(0.25, 0.2, 0.18, 0.28)
		var q := AppKit.rot("?", 40, Color("#8A7458"))
		q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(q)
	b.pressed.connect(func():
		_pista = id
		mostrar())
	return b
