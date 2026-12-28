class_name GanhoXp
extends PanelContainer
## "+12 XP · Prato servido": a etiqueta que sai do lado da barra de XP. Ganhos seguidos somam na mesma etiqueta em vez de encher
## a tela, e ela some sozinha. Não pega toque e não cobre nada do jogo.

const FICA := 1.6

var _texto: Label
var _bola: Control
var _soma := 0
var _tipos: Array[String] = []
var _cor := Color.WHITE
var _tw: Tween


func _ready() -> void:
	name = "GanhoXp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override("panel", Tema.cartao(6))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	_bola = Control.new()
	_bola.custom_minimum_size = Vector2(12, 12)
	_bola.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bola.draw.connect(func(): _bola.draw_circle(Vector2(6, 6), 6.0, _cor, true, -1.0, true))
	h.add_child(_bola)
	_texto = Tema.rotulo("", 17, Tema.TEXTO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(_texto)
	Eventos.xp_ganho.connect(_ganhou)


func _ganhou(qtd: int, categoria: String, atividade: String) -> void:
	if not visible:
		_soma = 0
		_tipos.clear()
	_soma += qtd
	if not _tipos.has(atividade):
		_tipos.append(atividade)
	_cor = AppEvolucao.cor_da_categoria(categoria)
	_bola.queue_redraw()
	_texto.text = "+%s XP" % AppEvolucao.inteiro(_soma)
	if _tipos.size() == 1:
		_texto.text += " · " + Dados.t("evo_a_" + atividade)
	reset_size()
	if _tw != null:
		_tw.kill()
	var novo := not visible
	visible = true
	pivot_offset = Vector2(0, size.y / 2.0)
	modulate.a = 1.0
	_tw = create_tween()
	if Acesso.calma:
		scale = Vector2.ONE
	else:
		scale = Vector2(0.7, 0.7) if novo else Vector2(1.06, 1.06)
		_tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(FICA)
	_tw.tween_property(self, "modulate:a", 0.0, 0.3)
	_tw.tween_callback(hide)
