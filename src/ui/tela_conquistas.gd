class_name TelaConquistas
extends TelaBase
## Conquistas + vestiário (pela pausa). À esquerda você de avental, com o chapéu escolhido
## (os chapéus são prêmio de nível); à direita as medalhas, ganhas e por ganhar, com o progresso.

var _retrato: RetratoChef
var _bts_chapeu: Dictionary = {}  # id -> Button ("" = sem chapéu)


func montar() -> void:
	titulo.text = Dados.t("conquistas_titulo")
	painel.custom_minimum_size = Vector2(1100, 0)
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 24)
	conteudo.add_child(corpo)
	# vestiário
	var vest := VBoxContainer.new()
	vest.add_theme_constant_override("separation", 8)
	vest.custom_minimum_size.x = 330
	corpo.add_child(vest)
	vest.add_child(Tema.rotulo(Dados.t("vestiario_titulo"), 24, Tema.DESTAQUE))
	_retrato = RetratoChef.criar(Vector2(300, 300))
	vest.add_child(_retrato)
	_bts_chapeu[""] = Tema.botao(Dados.t("chapeu_nenhum"), _escolher.bind(""), Vector2(300, 56))
	vest.add_child(_bts_chapeu[""])
	for c in Dados.progressao.get("chapeus", []):
		var id := str(c["id"])
		var b := Tema.botao("", _escolher.bind(id), Vector2(300, 56))
		var ic := Visuais.icone("chapeu_" + id)
		if ic != null:
			b.icon = ic
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 44)
		vest.add_child(b)
		_bts_chapeu[id] = b
	# medalhas
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", 6)
	lado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(lado)
	var lista: Array = Dados.progressao.get("conquistas", [])
	var ganhas := lista.filter(func(c): return Jogo.conquistas.has(str(c["id"]))).size()
	lado.add_child(Tema.rotulo(Dados.t("conquistas_contagem", {"n": ganhas, "total": lista.size()}), 24, Tema.DESTAQUE))
	var rolar := ScrollContainer.new()
	rolar.custom_minimum_size = Vector2(680, 440)
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lado.add_child(rolar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolar.add_child(col)
	for c in lista:
		col.add_child(_medalha(c))
	conteudo.add_child(Tema.botao(Dados.t("fechar"), _on_fechar, Vector2(300, 60)))
	_atualizar_chapeus()
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS


func _medalha(c: Dictionary) -> Control:
	var id := str(c["id"])
	var ganhou := Jogo.conquistas.has(id)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(52, 52)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = Visuais.icone("conquista_" + id)
	if ic.texture == null:
		ic.texture = Visuais.icone("estrela")
	ic.modulate = Color.WHITE if ganhou else Color(0.3, 0.3, 0.3, 0.7)
	h.add_child(ic)
	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(txt)
	var nome := Tema.rotulo(Dados.t("conquista_" + id), 22, Tema.TEXTO if ganhou else Color(Tema.TEXTO, 0.6))
	txt.add_child(nome)
	var meta := int(c["meta"])
	var feito := mini(int(Jogo.contadores.get(str(c["contador"]), 0)), meta)
	var desc := Dados.t("conquista_" + id + "_desc")
	if ganhou:
		desc += "  ✔ " + Dados.t("conquista_dia", {"dia": int(Jogo.conquistas[id])})
	elif meta > 1:
		desc += "  (%d/%d)" % [feito, meta]
	var d := Tema.rotulo(desc, 16, Color(Tema.TEXTO, 0.7))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.add_child(d)
	return h


func _atualizar_chapeus() -> void:
	var liberados := Jogo.chapeus_liberados()
	for c in Dados.progressao.get("chapeus", []):
		var id := str(c["id"])
		var b: Button = _bts_chapeu[id]
		var ok := liberados.has(id)
		b.disabled = not ok
		b.text = Dados.t("chapeu_" + id) if ok else "🔒 " + Dados.t("chapeu_" + id) + " · " + Dados.t("vestiario_nivel", {"n": int(c["nivel"])})
	for id in _bts_chapeu:
		(_bts_chapeu[id] as Button).modulate = Tema.DESTAQUE if id == Jogo.chapeu else Color.WHITE


func _escolher(id: String) -> void:
	if id != "" and not Jogo.chapeus_liberados().has(id):
		return
	Jogo.chapeu = id
	_retrato.mostrar(id)
	Visuais.tocar("pop_ui")
	_atualizar_chapeus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()


func _on_fechar() -> void:
	if loja != null:
		loja.abrir_pausa()
		return
	fechar()


func _exit_tree() -> void:
	if loja == null or not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false
