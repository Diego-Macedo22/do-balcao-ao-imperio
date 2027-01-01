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
