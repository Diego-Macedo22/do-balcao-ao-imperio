class_name Viagem
extends CanvasLayer
## A ida de uma unidade pra outra: a tela fecha, o Imperio troca a unidade, a loja velha sai da árvore e a nova é
## montada com a cidade encaixada em volta do terreno dela. O jogador aparece na calçada, de frente pra porta.

signal chegou(loja: Loja)

var _fundo: ColorRect


## null se não dá pra ir agora (o motivo já apareceu na tela).
static func ir(loja: Loja, id: String) -> Viagem:
	var motivo := Imperio.motivo_trocar(id)
	if motivo == "" and not loja.jogador.mao_vazia():
		motivo = Dados.t("troca_motivo_mao")
	if motivo != "":
		Eventos.avisar(motivo, "ruim")
		return null
	var v := Viagem.new()
	v.layer = 90
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	loja.get_tree().root.add_child(v)
	v._comecar(loja, id)
	return v


func _comecar(loja: Loja, id: String) -> void:
	_fundo = ColorRect.new()
	_fundo.color = Color("#3A2418")
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo.theme = Tema.criar()
	_fundo.modulate.a = 0.0
	add_child(_fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo.add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	centro.add_child(v)
	for par in [[Dados.t("viagem_indo"), 24, Color("#F3BE7A")], [Imperio.nome(id), 54, Color("#FFF4E0")], [_recado(id), 22, Color("#F3E2C7")]]:
		var l := Tema.rotulo(par[0], par[1], par[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(l)
	loja.jogador.bloqueado = true
	Visuais.tocar("moto_ligar", -8.0)
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 1.0, 0.35)
	await tw.finished
	await get_tree().process_frame
	var pai := loja.get_parent()
	loja.fechar_tela()
	if loja.jogador.moto != null:
		loja.moto.descer()
	loja.guardar_soltos()
	if not Imperio.trocar(id):
		_sair()
		return
	pai.remove_child(loja)
	loja.queue_free()
	await get_tree().process_frame
	var nova := Loja.new()
	nova.name = "Loja"
	pai.add_child(nova)
	nova.jogador.global_position = Vector3(0.0, 0.05, nova.retangulo_lote().end.y + 2.6)
	nova.jogador.rotation.y = 0.0  # de frente pra porta
	for k in 3:
		await get_tree().process_frame
	chegou.emit(nova)
	_sair()


## O que o jogador precisa saber chegando lá.
func _recado(id: String) -> String:
	var rs: Array = Imperio.unidade(id).get("relatorios", [])
	if rs.is_empty():
		return Dados.t("viagem_nova")
	return Dados.t("viagem_ontem", {"c": int(rs[-1]["clientes"]), "v": Dados.reais(float(rs[-1]["lucro"]))})


func _sair() -> void:
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
