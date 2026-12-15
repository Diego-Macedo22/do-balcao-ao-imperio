class_name PoseBracos
extends SkeletonModifier3D
## Braços dos funcionários (modelos Kenney, braço inteiro num osso só, em T no repouso) por cima da
## animação: as pernas continuam andando e os braços seguram a ferramenta. Cada braço tem uma
## direção-alvo (no espaço do personagem, +Z pra frente) e um peso; tudo é suavizado pra não dar tranco.
## Quem anima só muda `alvo_dir`/`alvo_peso` a cada quadro (varrer, borrifar, escrever, levar a bandeja).

const OSSOS := {"direito": "arm-right", "esquerdo": "arm-left"}
const EIXO := {"direito": Vector3(-1, 0, 0), "esquerdo": Vector3(1, 0, 0)}  # pra onde o braço aponta no repouso
const SUAVE := 12.0

var alvo_dir := {"direito": Vector3.DOWN, "esquerdo": Vector3.DOWN}
var alvo_peso := {"direito": 0.0, "esquerdo": 0.0}
var _dir := {"direito": Vector3.DOWN, "esquerdo": Vector3.DOWN}
var _peso := {"direito": 0.0, "esquerdo": 0.0}
var _ultimo := 0


func segurar(lado: String, direcao: Vector3, peso := 1.0) -> void:
	alvo_dir[lado] = direcao.normalized()
	alvo_peso[lado] = peso


func soltar(lado: String) -> void:
	alvo_peso[lado] = 0.0


func soltar_tudo() -> void:
	for lado in alvo_peso:
		alvo_peso[lado] = 0.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var agora := Time.get_ticks_usec()
	var dt := clampf((agora - _ultimo) / 1000000.0, 0.0, 0.1) if _ultimo > 0 else 0.016
	_ultimo = agora
	var k := 1.0 - exp(-SUAVE * dt)
	for lado in OSSOS:
		_peso[lado] = lerpf(_peso[lado], alvo_peso[lado], k)
		_dir[lado] = (_dir[lado] as Vector3).slerp(alvo_dir[lado], k) if (_dir[lado] as Vector3).length() > 0.01 else alvo_dir[lado]
		if _peso[lado] < 0.01:
			continue
		var b := sk.find_bone(OSSOS[lado])
		if b < 0:
			continue
		var alvo := Quaternion(EIXO[lado], (_dir[lado] as Vector3).normalized())
		var atual := sk.get_bone_pose_rotation(b)
		sk.set_bone_pose_rotation(b, atual.slerp(alvo, _peso[lado]))
