class_name PlacarVivo
extends PanelContainer
## O encontro no canto da tela: o que fazer agora, a chave e o ânimo do salão. Encolhe num toque.

var vivo: EncontroVivo
var _titulo: Label
var _linha: Label
var _chave: HBoxContainer
var _barra: ProgressBar
var _botao: Button
var _visto := ""
var _fechado := false
var _t := 0.0


func _ready() -> void:
	name = "PlacarVivo"
	theme = Tema.criar()
	mouse_filter = Control.MOUSE_FILTER_PASS
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#3A1F45", 0.90)
	s.set_corner_radius_all(18)
	s.set_content_margin_all(12)
	add_theme_stylebox_override("panel", s)
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 18
	offset_top = -96
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	_titulo = AppKit.rot("", 20, Color("#FFD23F"))
	v.add_child(_titulo)
	_linha = AppKit.rot("", 17, Color("#FFF8EE"))
	v.add_child(_linha)
	_chave = HBoxContainer.new()
	_chave.add_theme_constant_override("separation", 16)
	v.add_child(_chave)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(230, 12)
	_barra.show_percentage = false
	v.add_child(_barra)
	_botao = Tema.botao(Dados.t("en_abrir"), func(): vivo.comecar(), Vector2(230, 52))
	Tema.pintar_botao(_botao, Tema.SUCESSO)
	_botao.name = "AbrirEncontro"
	_botao.focus_mode = Control.FOCUS_NONE
	v.add_child(_botao)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_fechado = not _fechado
		_visto = ""


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not is_instance_valid(vivo):
		return
	_t = 0.25
	visible = not vivo.loja.tem_tela_aberta() and vivo.loja.modo_obra == null
	var c := vivo.colunas()
	_titulo.text = str(c[0])
	_linha.text = vivo.objetivo()
	_barra.visible = not vivo.fase in ["montar", "pronto"]
	_barra.value = vivo.animo
	_botao.visible = vivo.fase == "pronto" and vivo.falta() == ""
	var chave := "" if _fechado or vivo.fase in ["montar", "pronto", "chegando"] else str(c)
	if chave == _visto:
		return
	_visto = chave
	for f in _chave.get_children():
		f.queue_free()
	if chave != "":
		for k in range(1, 4):
			if str(c[k]) != "":
				_chave.add_child(AppKit.rot(str(c[k]), 15, Color("#FFF8EE")))
	size = Vector2.ZERO
