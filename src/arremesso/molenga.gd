class_name Molenga
extends SkeletonModifier3D
## Braços, pernas e cabeça de boneco de pano, por cima de qualquer animação: cada membro é uma mola frouxa que persegue uma
## pose de desenho (debatendo no ar, esparramado no chão, sacudindo a cabeça). Só existe enquanto a pessoa está tombando.

enum { AR, CHAO, LEVANTA }

const MOLA := 15.0
const FROUXO := 0.32  # amortecimento: menos que 1 balança depois de chegar

var jeito := AR
var peso := 1.0  # 0 = só a animação de baixo
var _t := randf() * 5.0
var _ossos := {}
var _x := {}  # osso -> Vector3 (graus)
var _v := {}


func _init() -> void:
	name = "Molenga"


func preparar(sk: Skeleton3D) -> bool:
	for n in ["arm-left", "arm-right", "leg-left", "leg-right", "head"]:
		var b := sk.find_bone(n)
		if b < 0:
			return false
		_ossos[n] = b
		_x[n] = Vector3.ZERO
		_v[n] = Vector3.ZERO
	sk.add_child(self)
	return true


## Um tranco: os membros vão cada um pra um lado e a mola traz de volta.
func tranco(forca: float) -> void:
	for n in _v:
		_v[n] += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 900.0 * forca


func _alvo(n: String) -> Vector3:
	var s := 1.0 if n.ends_with("left") else -1.0
	var f := 0.0 if s > 0.0 else PI * 0.8
	match jeito:
		AR:
			if n == "head":
				return Vector3(sin(_t * 9.0) * 12.0, sin(_t * 7.0) * 16.0, 0)
			if n.begins_with("arm"):
				return Vector3(sin(_t * 21.0 + f) * 55.0, 0, s * (55.0 + sin(_t * 17.0 + f) * 32.0))
			return Vector3(sin(_t * 17.0 + f) * 62.0, 0, s * 16.0)
		CHAO:
			var treme := maxf(0.0, sin(_t * 26.0 + f)) * (9.0 if fmod(_t, 0.9) < 0.22 else 0.0)  # o pé que ainda treme
			if n == "head":
				return Vector3(0, 28.0 * sin(_t * 1.6), 0)
			return Vector3(treme, 0, s * 24.0) if n.begins_with("leg") else Vector3(0, 0, s * (12.0 + treme))
	if n == "head":  # levantando: sacode a cabeça pra acordar
		return Vector3(10.0, sin(_t * 24.0) * 34.0, 0)
	return Vector3.ZERO


func avancar(delta: float) -> void:
	_t += delta
	var passos := clampi(ceili(delta / 0.016), 1, 6)
	var dt := minf(delta / passos, 0.016)
	for n in _x:
		var a := _alvo(n)
		for _i in passos:
			_v[n] += ((a - _x[n]) * MOLA * MOLA - _v[n] * 2.0 * FROUXO * MOLA) * dt
			_x[n] = (_x[n] + _v[n] * dt).clamp(Vector3.ONE * -130.0, Vector3.ONE * 130.0)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or peso <= 0.0:
		return
	for n in _ossos:
		var b: int = _ossos[n]
		var g: Vector3 = _x[n]
		var mole := sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)))
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(mole, peso))
