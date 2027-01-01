class_name Olho
## De quantos em quantos quadros vale a pena mexer num detalhe (pose, expressão, respiração), conforme onde a câmera está olhando.
## 1 = todo quadro (perto e à vista), 2 = longe, 4 = atrás da câmera. Quem usa guarda o tempo que ficou devendo e anda tudo de uma
## vez, então nada fica mais lento: só é calculado menos vezes onde ninguém vê.

static var _quadro := -1
static var _pos := Vector3.ZERO
static var _frente := Vector3.FORWARD
static var _tem := false


static func ritmo(p: Vector3, longe := 9.0) -> int:
	var q := Engine.get_process_frames()
	if q != _quadro:
		_quadro = q
		var arvore := Engine.get_main_loop() as SceneTree
		var cam := arvore.root.get_camera_3d() if arvore != null else null
		_tem = cam != null
		if _tem:
			_pos = cam.global_position
			_frente = -cam.global_basis.z
	if not _tem:
		return 1
	var d := p + Vector3.UP * 0.8 - _pos
	var l := d.length()
	if l < 2.5:
		return 1
	if d.dot(_frente) < l * 0.25:  # fora de um cone de uns 75 graus pra cada lado
		return 4
	return 1 if l < longe else 2


## O esqueleto do boneco no mesmo ritmo. Perto, ele anda sozinho, todo quadro; longe ou atrás da câmera, a animação e a pose só
## andam no quadro da vez, com o tempo que ficaram devendo (cada esqueleto que mexe é uma textura mandada pra placa e a malha
## refeita por ela). `dt` é o tempo desde a última vez.
static func boneco(corpo: Node3D, r: int, dt: float) -> void:
	var g: Array = corpo.get_meta("ritmo", [])
	if g.is_empty():
		g = [1, null, null]  # ritmo, esqueleto, animação
		var sk := corpo.find_children("*", "Skeleton3D", true, false)
		var ap := corpo.find_children("*", "AnimationPlayer", true, false)
		g[1] = sk[0] if not sk.is_empty() else null
		g[2] = ap[0] if not ap.is_empty() else null
		corpo.set_meta("ritmo", g)
	if g[1] == null or g[2] == null or not is_instance_valid(g[1]) or not is_instance_valid(g[2]):
		return
	var sozinho := r == 1
	if sozinho != (int(g[0]) == 1):
		(g[2] as AnimationPlayer).callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE if sozinho else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		(g[1] as Skeleton3D).modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE if sozinho else Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
		g[0] = r
		return  # até agora ele andou sozinho: não deve nada
	g[0] = r
	if not sozinho:
		(g[2] as AnimationPlayer).advance(dt)
		(g[1] as Skeleton3D).advance(dt)


## Corpo escondido (o de pé, de quem sentou): para tudo até voltar.
static func parar(corpo: Node3D) -> void:
	boneco(corpo, 4, 0.0)
