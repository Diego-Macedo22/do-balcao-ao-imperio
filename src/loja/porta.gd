class_name Porta
extends ObjetoLoja
## Porta de enrolar: levantar abre o dia.

var _altura_fechada := 0.0


func acao(j: Jogador) -> String:
	if j.segura("saco_lixo"):
		return Dados.t("acao_jogar_saco_fora")
	if loja.dia_zero != null:
		return loja.dia_zero.acao_porta()
	if Jogo.fase == "fechada":
		return Dados.t("acao_abrir_loja")
	if Jogo.fase == "fechando" and loja.hora_da_limpeza:
		return Dados.t("acao_encerrar_dia")
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("saco_lixo"):
		var t := j.usar_ferramenta()
		get_tree().create_timer(t).timeout.connect(func():
			if j.segura("saco_lixo"):
				j.esvaziar_mao()
				arremessar_saco(j.camera.global_position + Vector3(0, 0.2, 0)))
		return
	if loja.dia_zero != null:
		loja.dia_zero.interagir_porta()
		return
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	elif Jogo.fase == "fechando" and loja.hora_da_limpeza:
		loja.encerrar_dia()


## O saco sai voando pela porta e cai na calçada (jogador ou zelador).
func arremessar_saco(de: Vector3) -> void:
	var fora: Vector3 = (global_position - loja.ponto_pedido) * Vector3(1, 0, 1)
	fora = fora.normalized() if fora.length() > 0.01 else Vector3.FORWARD
	var saco := RigidBody3D.new()
	saco.collision_layer = 0
	saco.collision_mask = 1
	saco.mass = 2.0
	var cs := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.2
	cs.shape = esfera
	cs.position.y = 0.2
	saco.add_child(cs)
	var vis := Ferramentas.modelo("saco_lixo")
	saco.add_child(vis)
	loja.add_child(saco)
	saco.global_position = de
	saco.apply_central_impulse((fora * 4.5 + Vector3(0, 3.5, 0)) * saco.mass)
	saco.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	Visuais.tocar("whoosh")
	var tw := saco.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(vis, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(saco.queue_free)
	Eventos.avisar(Dados.t("aviso_lixo_fora"), "bom")


func abrir() -> void:
	var tw := create_tween()
	# enrola: encolhe na altura e sobe, pra não aparecer por cima da parede
	tw.set_parallel(true)
	tw.tween_property(visual, "scale:y", 0.12, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual, "position:y", 2.25, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	collision_layer = 2  # deixa passar, mas continua clicável


func fechar() -> void:
	visual.position.y = _altura_fechada
	visual.scale.y = 1.0
	collision_layer = 1 | 2
