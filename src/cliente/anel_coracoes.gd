class_name AnelCoracoes
extends MeshInstance3D
## Paciência do cliente em corações, num anel em cima da cabeça (pedido do Diego).
## Um quadrado só, desenhado pelo coracoes.gdshader: um draw call por cliente, sem textura.
## O que está acabando esvazia girando como ponteiro de relógio. Quando todos acabam, o contorno fica
## vermelho e um coração partido bate no meio, esvaziando junto com a nota de espera.

const SHADER := preload("res://src/cliente/coracoes.gdshader")
const TAMANHO := 0.56  # metros

var total := 5
var cheios := 5.0
var perdendo := false
var nota := 1.0
var _mat: ShaderMaterial
var _t := 0.0


func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(TAMANHO, TAMANHO)
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	name = "AnelCoracoes"


## frac_paciencia: 0..1 dentro da paciência; nota_espera: 0..1 depois que ela acabou.
func mostrar(p_total: int, frac_paciencia: float, p_perdendo: bool, nota_espera: float) -> void:
	total = clampi(p_total, 1, 8)
	cheios = clampf(frac_paciencia, 0.0, 1.0) * float(total)
	perdendo = p_perdendo
	nota = clampf(nota_espera, 0.0, 1.0)
	_mat.set_shader_parameter("total", total)
	_mat.set_shader_parameter("cheios", 0.0 if perdendo else cheios)
	_mat.set_shader_parameter("perdendo", 1.0 if perdendo else 0.0)
	_mat.set_shader_parameter("nota", nota)


func _process(delta: float) -> void:
	if perdendo and visible:
		_t += delta
		_mat.set_shader_parameter("pulso", 0.5 + 0.5 * sin(_t * 9.0))
