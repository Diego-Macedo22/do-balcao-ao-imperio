class_name Apontador
extends TextureRect
## Setinha na borda da tela quando o alvo da dica está fora da vista: diz pra que lado virar.

const MARGEM := 74.0

var alvo = null  # Vector3 no mundo, ou null
var _t := 0.0


func _ready() -> void:
	name = "Apontador"
	texture = Visuais.icone("seta_baixo")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2(76, 76)
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if alvo == null or cam == null:
		visible = false
		return
	var area := get_viewport_rect().size
	var p := cam.unproject_position(alvo)
	var atras := cam.is_position_behind(alvo)
	visible = atras or not Rect2(Vector2.ZERO, area).grow(-20.0).has_point(p)
	if not visible:
		return
	var local := cam.global_transform.affine_inverse() * (alvo as Vector3)
	var dir := Vector2(local.x, -local.y * 0.4)
	if atras:  # nas costas: é virar, não olhar pra cima
		dir = Vector2(1.0 if local.x >= 0.0 else -1.0, 0.0)
	dir = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var meio := area / 2.0
	var k := minf((meio.x - MARGEM) / maxf(absf(dir.x), 0.001), (meio.y - MARGEM) / maxf(absf(dir.y), 0.001))
	position = meio + dir * (k + 8.0 * sin(_t * 5.0)) - size / 2.0
	if position.x < 440.0 and position.y > 250.0:
		position.y = maxf(position.y, 440.0)  # à esquerda ficam os cartões: a seta desce
	rotation = dir.angle() - PI / 2.0
