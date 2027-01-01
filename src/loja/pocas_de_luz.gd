class_name PocasDeLuz
extends MultiMeshInstance3D
## O claro das lâmpadas do teto sem calcular luz: um círculo quente no chão, outro no forro e um halo em volta
## de cada lâmpada, somados à cor do que está embaixo. Tudo num draw call só, sem custo por objeto.
## Entra nos perfis em que as luminárias não são OmniLight3D (Graficos.tem_lampadas() falso): cada uma delas
## seria mais uma conta em cada pixel da tela, e cinco derrubavam o celular.

const RAIO_CHAO := 2.5
const RAIO_FORRO := 1.5
const RAIO_HALO := 0.42
const PESO := {"chao": 0.17, "forro": 0.20, "halo": 0.75}

var acesa := true
var _mat: ShaderMaterial


## `lampadas`: posição de cada bulbo no espaço do pai. `forro`: altura do forro.
func montar(lampadas: Array, forro: float) -> void:
	name = "PocasDeLuz"
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 2.0
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/loja/pocas_de_luz.gdshader")
	q.material = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = lampadas.size() * 3
	for i in lampadas.size():
		var p: Vector3 = lampadas[i]
		_por(i * 3, Vector3(p.x, 0.02, p.z), RAIO_CHAO, PESO["chao"], 0.0)
		_por(i * 3 + 1, Vector3(p.x, forro - 0.02, p.z), RAIO_FORRO, PESO["forro"], 0.0)
		_por(i * 3 + 2, p, RAIO_HALO, PESO["halo"], 1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Graficos.mudou.connect(func(_q): _mostrar())
	_mostrar()


func _por(i: int, pos: Vector3, raio: float, peso: float, halo: float) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * raio), pos))
	multimesh.set_instance_custom_data(i, Color(peso, halo, 0, 0))


func acender(sim: bool) -> void:
	acesa = sim
	_mostrar()


## Força das lâmpadas pela hora (Ceu.lampadas): ao meio-dia quase não se nota, à noite manda.
func definir_forca(f: float) -> void:
	_mat.set_shader_parameter("forca", f)


func definir_cor(c: Color) -> void:
	_mat.set_shader_parameter("cor", c)


func _mostrar() -> void:
	visible = acesa and not Graficos.tem_lampadas()
