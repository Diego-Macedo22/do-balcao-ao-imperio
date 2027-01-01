class_name PosePiloto
extends SkeletonModifier3D
## A pose de pilotar (modelos Kenney: braço e perna inteiros num osso só), por cima da animação: sentado no banco,
## pernas pra frente abraçando a moto, mãos nas manoplas (seguem o guidão), tronco que se joga um pouco na
## aceleração e na curva, pra trás com os braços esticados no grau, cabeça que olha pra onde a câmera olha e fica em pé quando a moto deita.

const QUADRIL := 0.176  # altura do quadril no modelo em repouso
const PERNA_FRENTE := 1.12  # rad: quase na horizontal, com o pé caindo pro assoalho
const PERNA_ABRE := 0.42
const BRACO := 0.33  # do ombro ao meio da mão, no modelo
const BRACO_ACIMA := 0.055  # a malha do braço passa um pouco acima do osso

var moto: MotoJogador = null
var ligada := false
var _peso := 0.0
var _tronco := 0.0
var _apoia := 0.0  # 1 = parado, pé esquerdo no chão
var _ultimo := 0


static func do_corpo(corpo: Node3D) -> PosePiloto:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	var p := sk.get_node_or_null("PosePiloto") as PosePiloto
	if p == null:
		p = PosePiloto.new()
		p.name = "PosePiloto"
		sk.add_child(p)
	return p


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var agora := Time.get_ticks_usec()
	var dt := clampf((agora - _ultimo) / 1000000.0, 0.0, 0.1) if _ultimo > 0 else 0.016
	_ultimo = agora
	var tem := ligada and moto != null and is_instance_valid(moto) and moto.piloto != null
	_peso = move_toward(_peso, 1.0 if tem else 0.0, dt / 0.35)
	if _peso <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, _peso)
	var gas := 0.0
	var deita := 0.0
	var olhar := 0.0
	var grau := 0.0
	if tem:
		gas = clampf(moto._gas, -1.0, 1.0)
		deita = moto.inclinacao
		grau = moto.grau.angulo
		olhar = clampf(moto.piloto.olhar_moto.x, -1.0, 1.0)
	_tronco = lerpf(_tronco, 0.30 + 0.10 * maxf(gas, 0.0) - 0.16 * maxf(-gas, 0.0) - 0.60 * grau, 1.0 - exp(-5.0 * dt))
	var parado := tem and moto.apoia_o_pe() and moto.transicao >= 1.0 and absf(moto.velocidade) < 0.7
	_apoia = lerpf(_apoia, 1.0 if parado else 0.0, 1.0 - exp(-(7.0 if parado else 11.0) * dt))
	# o corpo mole acompanha a mola da moto: a lombada e a freada passam pelas costas
	var tranco := clampf(moto.suspensao.mergulho() * -1.6, -0.12, 0.12) if tem else 0.0
	# espaço do modelo: +Z é a frente e +X a esquerda de quem está sentado; deitar pra direita = girar +Z
	_por(sk, "root", Quaternion.IDENTITY, k)
	_por(sk, "torso", Quaternion.from_euler(Vector3(_tronco + tranco, 0.0, deita * 0.18 - 0.07 * _apoia)), k)
	_por(sk, "head", Quaternion.from_euler(Vector3(-_tronco * 0.8 - tranco * 0.9 + grau * 0.45, olhar * 0.85 - deita * 0.45, -deita * 0.65)), k)
	_por(sk, "leg-left", Quaternion.from_euler(Vector3(-PERNA_FRENTE, PERNA_ABRE, 0.0).lerp(Vector3(-0.3, 0.1, 0.5), _apoia)), k)
	_por(sk, "leg-right", Quaternion.from_euler(Vector3(-PERNA_FRENTE, -PERNA_ABRE, 0.0)), k)
	if not tem:
		return
	for lado in PoseBracos.OSSOS:
		var b := sk.find_bone(PoseBracos.OSSOS[lado])
		if b < 0:
			continue
		var pai := sk.get_bone_global_pose(sk.get_bone_parent(b))
		var ombro := pai * sk.get_bone_pose_position(b)
		var alvo: Vector3 = sk.global_transform.affine_inverse() * moto.punho(lado) - Vector3(0, BRACO_ACIMA, 0)
		var dir := pai.basis.orthonormalized().inverse() * (alvo - ombro).normalized()
		var q := Quaternion(PoseBracos.EIXO[lado], dir)
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(q, k))
		# braço de boneco é curtinho: estica só o que falta pra mão fechar na manopla (vale só neste quadro)
		sk.set_bone_pose_scale(b, Vector3(lerpf(1.0, clampf(ombro.distance_to(alvo) / BRACO, 0.9, 1.35 + 0.4 * grau), k), 1, 1))


func _por(sk: Skeleton3D, osso: String, q: Quaternion, k: float) -> void:
	var b := sk.find_bone(osso)
	if b >= 0:
		sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(q, k))
