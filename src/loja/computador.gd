class_name Computador
extends ObjetoLoja
## O computador da loja. Ao usar, a câmera chega perto da tela (zoom e vira pro monitor) e o jogo
## entra no sistema do PC (TelaComputador: área de trabalho com aplicativos).

const TEMPO_ZOOM := 0.3


func acao(_j: Jogador) -> String:
	return Dados.t("acao_computador")


func interagir(j: Jogador) -> void:
	if j == null or j.camera == null or not j.is_inside_tree():
		loja.abrir_computador()
		return
	var cam := j.camera
	var fov0 := cam.fov
	# mira no vidro do monitor (Empty `tela` do modelo do Duet); sem ele, no centro do móvel
	var tela := find_child("tela", true, false) as Node3D
	var alvo := tela.global_position if tela != null else global_position
	var d := alvo - j.global_position
	var giro := atan2(-d.x, -d.z)
	j.bloqueado = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(j, "rotation:y", lerp_angle(j.rotation.y, giro, 1.0), TEMPO_ZOOM).set_trans(Tween.TRANS_SINE)
	if tela != null:
		var dc := alvo - cam.global_position
		var pitch := clampf(atan2(dc.y, Vector2(dc.x, dc.z).length()), -1.35, 1.35)
		j._pitch = pitch
		tw.tween_property(cam, "rotation:x", pitch, TEMPO_ZOOM).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "fov", fov0 * (1.0 if Acesso.calma else 0.5), TEMPO_ZOOM).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		loja.abrir_computador()
		cam.fov = fov0)
