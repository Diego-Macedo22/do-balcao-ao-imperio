class_name SeloFogo
extends MeshInstance3D
## Selo redondo que flutua em cima da comida no fogo: o anel enche até o ponto e depois esvazia até queimar;
## o ícone no meio diz o que fazer (cozinhando = a comida, virar, pronto, jogar fora). Mesmo desenho do painel de receita.

const TAMANHO := 0.15

static var _malha: QuadMesh
static var _shader: Shader

var _mat: ShaderMaterial
var _icone := ""


static func novo(pos := Vector3.ZERO) -> SeloFogo:
	if _malha == null:
		_malha = QuadMesh.new()
		_malha.size = Vector2.ONE * TAMANHO
		_shader = load("res://src/ramos/cozinha/selo_fogo.gdshader")
	var s := SeloFogo.new()
	s.mesh = _malha
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._mat = ShaderMaterial.new()
	s._mat.shader = _shader
	s._mat.render_priority = 5
	s.material_override = s._mat
	s.position = pos
	return s


## e = {icone, frac, cor, passo} (PainelReceita.no_fogo).
func mostrar(e: Dictionary) -> void:
	var id: String = e["passo"] if e["passo"] != "" else e["icone"]
	if id != _icone:
		_icone = id
		_mat.set_shader_parameter("icone", Visuais.icone(id))
		_mat.set_shader_parameter("cor", e["cor"])
		_mat.set_shader_parameter("pulsa", 1.0 if id == "acao_virar" else 0.0)
	_mat.set_shader_parameter("frac", e["frac"])
