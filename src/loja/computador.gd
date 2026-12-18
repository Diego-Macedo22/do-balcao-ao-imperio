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
	var d := global_position - j.global_position
	var giro := atan2(-d.x, -d.z)
	j.bloqueado = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(j, "rotation:y", lerp_angle(j.rotation.y, giro, 1.0), TEMPO_ZOOM).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "fov", fov0 * 0.5, TEMPO_ZOOM).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		loja.abrir_computador()
		cam.fov = fov0)
