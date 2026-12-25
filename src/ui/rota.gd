class_name Rota
extends Control
## "Me leva lá": a seta na borda da tela e a distância até um terreno ou filial, até chegar perto.

const CHEGOU := 16.0

var loja: Loja
var destino := Vector3.ZERO
var nome := ""
var _seta: Apontador
var _rotulo: Label


static func tracar(p_loja: Loja, p_nome: String, onde: Vector3) -> void:
	var velha := p_loja.ui.get_node_or_null("Rota")
	if velha != null:
		p_loja.ui.remove_child(velha)
		velha.queue_free()
	var r := Rota.new()
	r.name = "Rota"
	r.loja = p_loja
	r.destino = onde + Vector3(0, 1.5, 0)
	r.nome = p_nome
	p_loja.ui.add_child(r)
	p_loja.ui.move_child(r, 1)
	Eventos.avisar(Dados.t("rota_tracada", {"nome": p_nome}), "info")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Tema.criar()
	_seta = Apontador.new()
	_seta.alvo = destino
	add_child(_seta)
	_rotulo = Tema.rotulo("", 22, Color.WHITE)
	_rotulo.add_theme_constant_override("outline_size", 8)
	_rotulo.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05, 0.9))
	_rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	_rotulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_rotulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rotulo.offset_top = 92
	add_child(_rotulo)


func _process(_delta: float) -> void:
	if not is_instance_valid(loja) or loja.jogador == null:
		return
	visible = not loja.tem_tela_aberta()
	var d := (loja.jogador.global_position - destino) * Vector3(1, 0, 1)
	_rotulo.text = "%s · %d m" % [nome, int(d.length())]
	if d.length() < CHEGOU:
		Eventos.avisar(Dados.t("rota_chegou", {"nome": nome}), "bom")
		queue_free()
