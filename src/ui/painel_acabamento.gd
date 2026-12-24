class_name PainelAcabamento
extends VBoxContainer
## Modo obra → móvel escolhido → pincel: a cor e o material de cada parte (tampo, pés, assento...).
## Tocou, vestiu: a peça muda na hora. De graça, porque experimentar é a graça.

signal fechar

const LADO := 84.0

var loja: Loja
var peca: ObjetoLoja
var parte := ""
var iguais := false  # vale pra todas as peças iguais da loja (as 8 cadeiras de uma vez)

var _titulo: Label
var _partes: HBoxContainer
var _fila: HBoxContainer


func montar(p_loja: Loja, p_peca: ObjetoLoja) -> PainelAcabamento:
	loja = p_loja
	peca = p_peca
	add_theme_constant_override("separation", 8)
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 8)
	add_child(cab)
	_partes = HBoxContainer.new()
	_partes.add_theme_constant_override("separation", 8)
	cab.add_child(_partes)
	var lista := Acabamentos.componentes(peca.visual)
	for c in lista:
		var b := Tema.botao(str(Dados.acabamentos["componentes"][c]["nome"]), mostrar.bind(c), Vector2(112, 52))
		b.name = c
		b.toggle_mode = true
		_partes.add_child(b)
	_titulo = Tema.rotulo("", 22, Tema.DESTAQUE)
	_titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	_titulo.clip_text = true
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cab.add_child(_titulo)
	if iguais_a_ela().size() > 1:
		var todas := Tema.botao(Dados.t("obra_cor_iguais", {"n": iguais_a_ela().size()}), func(): pass, Vector2(210, 52))
		todas.toggle_mode = true
		Tema.por_icone(todas, "info", 30)
		todas.icon = null
		todas.toggled.connect(func(sim: bool):
			todas.icon = Visuais.icone("certo") if sim else null
			_ligar_iguais(sim))
		cab.add_child(todas)
	cab.add_child(Tema.botao_icone("recusar", func(): fechar.emit(), 52.0))
	var rol := ScrollContainer.new()
	rol.custom_minimum_size = Vector2(0, 128)
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rol)
	_fila = HBoxContainer.new()
	_fila.add_theme_constant_override("separation", 6)
	rol.add_child(_fila)
	if not lista.is_empty():
		mostrar(lista[0])
	return self


func iguais_a_ela() -> Array:
	return loja.pecas.filter(func(o): return is_instance_valid(o) and o.id_peca == peca.id_peca)


func atual() -> String:
	return str((peca.get_meta("dados", {}) as Dictionary).get("acabamento", {}).get(parte, ""))


func mostrar(p_parte: String) -> void:
	parte = p_parte
	for b in _partes.get_children():
		(b as Button).button_pressed = b.name == parte
	for c in _fila.get_children():
		_fila.remove_child(c)
		c.queue_free()
	_fila.add_child(_grupo(Dados.t("obra_cor_fabrica"), [""]))
	for f in Acabamentos.familias_de(parte):
		_fila.add_child(VSeparator.new())
		_fila.add_child(_grupo(str(Dados.acabamentos["nomes_familias"][f]), Acabamentos.familia(f).keys().map(func(id): return "%s/%s" % [f, id])))
	_marcar()


## Uma família: o nome em cima e as bolinhas embaixo.
func _grupo(nome: String, escolhas: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var r := Tema.rotulo(nome, 18, Color(Tema.TEXTO, 0.8))
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(r)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	v.add_child(h)
	for e in escolhas:
		h.add_child(_bolinha(str(e)))
	return v


func _bolinha(escolha: String) -> Button:
	var b := Tema.botao("", escolher.bind(escolha), Vector2(LADO, LADO))
	b.toggle_mode = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # no celular, arrastar em cima das bolinhas rola a fila
	b.set_meta("escolha", escolha)
	b.tooltip_text = _nome(escolha)
	var a := Acabamentos.dados(escolha) if escolha != "" else Acabamentos.de_fabrica(peca.visual, parte)
	var q := ColorRect.new()
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	q.offset_bottom -= 4
	q.offset_left += 2
	q.offset_right -= 2
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/ui/amostra_acabamento.gdshader")
	m.set_shader_parameter("cor", Color(a["cor"]))
	m.set_shader_parameter("metal", float(a.get("metal", 0.0)))
	m.set_shader_parameter("rug", float(a.get("rug", 0.5)))
	if a.get("textura") != null:
		m.set_shader_parameter("tex", a["textura"])
	elif str(a.get("tex", "")) != "":
		m.set_shader_parameter("tex", load(Acabamentos.PASTA + str(a["tex"]) + ".png"))
	q.material = m
	b.add_child(q)
	return b


func escolher(escolha: String) -> void:
	for o in (iguais_a_ela() if iguais else [peca]):
		loja.acabar(o, parte, escolha)
	Visuais.tocar("pop_ui", -6.0)
	Efeitos.pulinho(peca.visual, 0.06)
	_marcar()


## Ligou "todas iguais": as outras já vestem o que esta está vestindo.
func _ligar_iguais(sim: bool) -> void:
	iguais = sim
	if not sim:
		return
	var a: Dictionary = (peca.get_meta("dados", {}) as Dictionary).get("acabamento", {})
	for o in iguais_a_ela():
		for c in Acabamentos.componentes(peca.visual):
			loja.acabar(o, c, str(a.get(c, "")))


func _nome(escolha: String) -> String:
	return Dados.t("obra_cor_fabrica") if escolha == "" else str(Acabamentos.dados(escolha).get("nome", ""))


func _marcar() -> void:
	_titulo.text = _nome(atual())
	for b in _fila.find_children("*", "Button", true, false):
		(b as Button).set_pressed_no_signal(str(b.get_meta("escolha", "")) == atual())
