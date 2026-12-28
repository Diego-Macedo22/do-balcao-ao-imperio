class_name RealceObjeto
extends Node3D
## O destaque do que usar agora: um anel pulsando no chão em volta e um brilho por cima do objeto. Quem usa troca `alvo`.

const COR := Color("#FFD23F")

var alvo: Node3D = null
var _de: Node3D = null
var _malhas: Array = []
var _aro: MeshInstance3D
var _brilho: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	name = "RealceObjeto"
	_aro = MiniJogo.anel(0.6, 0.06, Color(COR, 0.85), 2)
	var chao := (_aro.mesh as TorusMesh).material.duplicate() as StandardMaterial3D
	chao.no_depth_test = false  # é no chão: os móveis passam na frente
	(_aro.mesh as TorusMesh).material = chao
	add_child(_aro)
	_aro.visible = false
	_brilho = material()


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(COR, 0.0)
	return m


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(alvo):
		alvo = null
	if alvo != _de:
		_apagar()
		_de = alvo
		if alvo != null:
			for m: MeshInstance3D in alvo.find_children("*", "MeshInstance3D", true, false):
				if m.material_overlay == null:
					m.material_overlay = _brilho
					_malhas.append(m)
	_aro.visible = alvo != null and alvo.is_inside_tree()
	if not _aro.visible:
		return
	var onda := 0.5 if Acesso.calma else 0.5 + 0.5 * sin(_t * 4.0)
	_brilho.albedo_color.a = 0.05 + 0.13 * onda
	var largo := 0.62
	if alvo is ObjetoLoja:
		largo = maxf(maxf((alvo as ObjetoLoja).tamanho.x, (alvo as ObjetoLoja).tamanho.z) * 0.62, 0.5)
	var loja := get_parent() as Loja
	var y: float = loja.altura_do_chao(alvo.global_position) if loja != null else alvo.global_position.y
	_aro.global_position = Vector3(alvo.global_position.x, y + 0.04, alvo.global_position.z)
	_aro.scale = Vector3(largo / 0.6, 0.15, largo / 0.6) * (1.0 + 0.08 * onda)


func _apagar() -> void:
	for m in _malhas:
		if is_instance_valid(m) and m.material_overlay == _brilho:
			m.material_overlay = null
	_malhas.clear()


func _exit_tree() -> void:
	_apagar()
