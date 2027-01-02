class_name TelaGuardaRoupa
extends TelaBase
## O guarda-roupa: você em 3D à esquerda, as peças à direita. Tocar numa peça veste; tocar de novo tira. O que ainda não é seu
## aparece apagado, com o que falta pra ganhar. Abre pela pausa, pelo cabideiro da loja, pelo espelho e pelo armário de casa.

signal trocou

const ABAS := ["roupa", "chapeu", "rosto", "extra", "cores"]
const COLUNAS := 4
const CORES_DE := ["avental", "camisa", "calca", "sapato", "cabelo"]

var aba := "roupa"
var _retrato: RetratoChef
var _abas := {}
var _grade: GridContainer
var _rolo: ScrollContainer
var _bt_avental: Button
var _dica: Label
var _fotografo: Vitrine
var _veio_da_pausa := false


func montar() -> void:
	_veio_da_pausa = get_tree().paused
	titulo.text = Dados.t("roupa_titulo")
	painel.custom_minimum_size = Vector2(1120, 0)
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 22)
	conteudo.add_child(corpo)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size.x = 300
	esq.add_theme_constant_override("separation", 10)
	corpo.add_child(esq)
	_retrato = RetratoChef.criar(Vector2(300, 330))
	esq.add_child(_retrato)
	_bt_avental = Tema.botao("", _por_avental, Vector2(300, 60))
	_bt_avental.name = "BotaoAvental"
	esq.add_child(_bt_avental)
	var sug := Tema.botao(Dados.t("roupa_sugestao", {"ramo": Dados.t("ramo_" + Jogo.ramo)}), _sugerir, Vector2(300, 60))
	sug.name = "Sugestao"
	sug.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	esq.add_child(sug)
	var lado := VBoxContainer.new()
	lado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lado.add_theme_constant_override("separation", 10)
	corpo.add_child(lado)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	lado.add_child(fila)
	for a in ABAS:
		var b := Tema.botao(Dados.t("roupa_aba_" + a), mostrar.bind(a), Vector2(140, 54))
		b.name = "Aba_" + a
		b.toggle_mode = true
		fila.add_child(b)
		_abas[a] = b
	_rolo = ScrollContainer.new()
	_rolo.custom_minimum_size = Vector2(752, 400)
	_rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lado.add_child(_rolo)
	_dica = Tema.rotulo("", 20, Tema.fraco(0.85))
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size = Vector2(752, 30)
	lado.add_child(_dica)
	GuardaRoupa.conferir()
	mostrar(aba)
	_atualizar_avental()


func mostrar(qual: String) -> void:
	aba = qual
	for a in _abas:
		(_abas[a] as Button).button_pressed = a == aba
	for c in _rolo.get_children():
		_rolo.remove_child(c)
		c.queue_free()
	_rolo.scroll_vertical = 0
	if aba == "cores":
		_mostrar_cores()
		return
	_grade = GridContainer.new()
	_grade.columns = COLUNAS
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 8)
	_rolo.add_child(_grade)
	var ids := GuardaRoupa.do_lugar(aba)
	var livres := ids.filter(GuardaRoupa.liberada)
	# primeiro o que já é seu; dentro disso, o que combina com esta loja
	ids.sort_custom(func(a, b): return _ordem(a, livres) < _ordem(b, livres))
	if aba == "chapeu":  # cabeça livre: tira até o chapéu do uniforme da cozinha
		var nada := Tema.botao(Dados.t("chapeu_nenhum"), func():
			GuardaRoupa.usar("chapeu", "")
			_vestiu(), Vector2(178, 190))
		nada.name = "Nada"
		_grade.add_child(nada)
	for id in ids:
		_grade.add_child(_cartao(id, livres.has(id)))
	_dica.text = Dados.t("roupa_contagem", {"n": livres.size(), "total": ids.size()})
	_fotografar(ids)


func _ordem(id: String, livres: Array) -> int:
	var combina := Jogo.ramo in (GuardaRoupa.peca(id).get("combina", []) as Array)
	return (0 if livres.has(id) else 1000) + (0 if combina else 100) + GuardaRoupa.pecas().keys().find(id)


func _cartao(id: String, ok: bool) -> Button:
	var b := Button.new()
	b.name = "Peca_" + id
	b.custom_minimum_size = Vector2(178, 190)
	b.toggle_mode = true
	b.button_pressed = GuardaRoupa.atual(aba) == id
	Tema.pintar_botao(b, Tema.LANCHONETE_CREME)
	for estado in ["pressed", "hover_pressed"]:
		var sb := (b.get_theme_stylebox(estado) as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.border_color = Tema.DESTAQUE
		sb.set_border_width_all(5)
		b.add_theme_stylebox_override(estado, sb)
	b.pressed.connect(_escolher.bind(id))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -10
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var foto := TextureRect.new()
	foto.name = "Foto"
	foto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foto.texture = Vitrine.fotos.get("roupa:" + id)
	foto.modulate = Color.WHITE if ok else Color(0.35, 0.33, 0.36, 0.6)
	v.add_child(foto)
	var nome := Tema.rotulo(GuardaRoupa.nome(id), 18, Tema.TEXTO if ok else Tema.fraco(0.7))
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nome)
	var nota := ""
	if not ok:
		var f := GuardaRoupa.falta(id)
		nota = "%d/%d" % [mini(int(f[0]), int(f[1])), int(f[1])]
	elif Jogo.extra("figurino_novas").has(id):
		nota = Dados.t("roupa_marca_nova")
	elif Jogo.ramo in (GuardaRoupa.peca(id).get("combina", []) as Array):
		nota = Dados.t("roupa_marca_combina")
	var n := Tema.rotulo(nota, 15, Tema.DESTAQUE if ok else Tema.fraco(0.7))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	return b


func _escolher(id: String) -> void:
	if not GuardaRoupa.liberada(id):
		_dica.text = GuardaRoupa.nome(id) + ": " + GuardaRoupa.como_libera(id)
		(_grade.get_node("Peca_" + id) as Button).button_pressed = false
		Visuais.tocar("moveis_ocupado", -8.0)
		return
	var tirar := GuardaRoupa.atual(aba) == id
	GuardaRoupa.usar(aba, "" if tirar else id)
	if aba == "roupa" and not tirar and not Jogo.aparencia.get("avental_fora", false) and Jogo.ramo != "lanchonete":
		GuardaRoupa.usar("avental", "")  # roupa nova embaixo do avental ninguém vê; ele volta no botão
	_vestiu()


func _por_avental() -> void:
	GuardaRoupa.usar("avental", "avental" if Jogo.aparencia.get("avental_fora", false) else "")
	_vestiu()


func _sugerir() -> void:
	var s := GuardaRoupa.sugestao(Jogo.ramo)
	for lugar in s:
		GuardaRoupa.usar(lugar, s[lugar])
	_vestiu()


func _vestiu() -> void:
	Visuais.tocar("cabide_arara")
	_retrato.vestir(Jogo.personagem, Jogo.aparencia, Jogo.chapeu)
	if _grade != null and aba != "cores":
		for b in _grade.get_children():
			if (b as Button).toggle_mode:
				(b as Button).button_pressed = b.name == "Peca_" + GuardaRoupa.atual(aba)
	_atualizar_avental()
	if loja != null:
		loja.camera_jogo.trocar_de_roupa()
	trocou.emit()


func _atualizar_avental() -> void:
	_bt_avental.text = Dados.t("roupa_por_avental" if Jogo.aparencia.get("avental_fora", false) else "roupa_tirar_avental")


func _mostrar_cores() -> void:
	_grade = null
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_rolo.add_child(v)
	var partes := CORES_DE.duplicate()
	for lugar in ["chapeu", "rosto", "extra"]:
		if GuardaRoupa.peca(GuardaRoupa.atual(lugar)).has("feitio"):
			partes.append(lugar)
	var cores := GuardaRoupa.cores_da_roupa(Jogo.aparencia)
	for parte: String in partes:
		var acessorio := not CORES_DE.has(parte)
		var atual := GuardaRoupa.tinta_da_peca(Jogo.aparencia, GuardaRoupa.atual(parte)) if acessorio else str(cores.get(parte, ""))
		v.add_child(Tema.rotulo(Dados.t(("roupa_aba_" if acessorio else "roupa_cor_") + parte), 20, Tema.TEXTO))
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 8)
		v.add_child(f)
		for h: String in Aparencia.CORES["camisa" if acessorio else parte]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(60, 54)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(h)
			sb.set_corner_radius_all(14)
			sb.set_border_width_all(5 if atual == h else 2)
			sb.border_color = Tema.DESTAQUE if atual == h else Color(0, 0, 0, 0.25)
			for e in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(e, sb)
			b.pressed.connect(func():
				GuardaRoupa.escolher_cor(parte, h)
				_vestiu()
				mostrar("cores"))
			f.add_child(b)
	_dica.text = Dados.t("roupa_dica_cores") if str(Jogo.aparencia.get("roupa", "")) != "" else ""


func _fotografar(ids: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _fotografo == null:
		_fotografo = Vitrine.new()
		add_child(_fotografo)
		_fotografo.foto_pronta.connect(func(id: String, tex: Texture2D):
			var c := _rolo.find_child("Peca_" + id.trim_prefix("roupa:"), true, false)
			if c != null:
				(c.find_child("Foto", true, false) as TextureRect).texture = tex)
	_fotografo.fotografar(ids.map(func(id): return "roupa:" + id))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()


func _on_fechar() -> void:
	Jogo.salvar()
	if loja != null and _veio_da_pausa:
		loja.abrir_pausa()
		return
	fechar()
