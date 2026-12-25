class_name Viagem
extends CanvasLayer
## A ida de uma unidade pra outra: a tela fecha, o Imperio troca a unidade, a loja velha sai da árvore e a nova é
## montada com a cidade encaixada em volta do terreno dela. O jogador aparece na calçada, de frente pra porta.
## Com o dia andando a loja de lá já está aberta (DiaUnidade) e a de cá fica com a equipe. Ir pelo computador gasta o tempo do
## caminho; quem foi a pé ou de moto já gastou.

signal chegou(loja: Loja)

var _fundo: ColorRect
var _texto: Label


## null se não dá pra ir agora (o motivo já apareceu na tela).
static func ir(loja: Loja, id: String, ja_andou := false) -> Viagem:
	var motivo := Imperio.motivo_trocar(id)
	if motivo == "":
		motivo = loja.motivo_sair()
	if motivo != "":
		Eventos.avisar(motivo, "ruim")
		return null
	var v := Viagem.new()
	v.layer = 90
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	loja.get_tree().root.add_child(v)
	v._comecar(loja, id, 0.0 if ja_andou else Imperio._sim("viagem", 0.028))
	return v


func _comecar(loja: Loja, id: String, caminho: float) -> void:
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
	for par in [[Dados.t("viagem_indo"), 24, Color("#F3BE7A")], [Imperio.nome(id), 54, Color("#FFF4E0")], [_recado(id), 22, Color("#F3E2C7")],
			[_quem_fica() if Jogo.fracao_dia > 0.0 else "", 20, Color("#D9B98E")]]:
		var l := Tema.rotulo(par[0], par[1], par[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(l)
		if par[1] == 22:
			_texto = l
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
	var ficou := loja.passar_pra_equipe()
	loja.guardar_soltos()
	if not Imperio.trocar(id, ficou, caminho):
		loja.jogador.bloqueado = false
		_sair()
		return
	var no_meio := not Jogo.retomar.is_empty()
	var aberta := bool(Jogo.retomar.get("aberta", false))
	var ate_agora := resumo(int(Jogo.registro["atendidos"]), float(Jogo.registro["vendas"]) + float(Jogo.registro["gorjetas"]))
	if no_meio:
		_texto.text = ate_agora if aberta else Dados.t("viagem_fechada")
	pai.remove_child(loja)
	loja.queue_free()
	await get_tree().process_frame
	var nova := Negocio.nova_loja()
	pai.add_child(nova)
	nova.jogador.global_position = Vector3(0.0, 0.05, nova.retangulo_lote().end.y + 2.6)
	nova.jogador.rotation.y = 0.0  # de frente pra porta
	for k in 3:
		await get_tree().process_frame
	chegou.emit(nova)
	_sair()
	if no_meio:
		Eventos.avisar(ate_agora if aberta else Dados.t("viagem_fechada"), "" if aberta else "ruim")
		var ruins := (DiaUnidade.hoje(id)["r"]["fatos"] as Array).filter(func(f): return str(f.get("tom", "")) == "ruim")
		if not ruins.is_empty():
			Eventos.avisar(Dados.t(str(ruins[0]["chave"]), ruins[0].get("args", {})), "ruim")


## "Hoje até agora: 12 clientes, R$ 230,00".
static func resumo(clientes: int, vendas: float) -> String:
	return Dados.t("viagem_hoje", {"c": clientes, "v": Dados.reais(vendas)})


## Quem fica com a loja aberta que o jogador está deixando.
static func _quem_fica() -> String:
	var aqui := Imperio.nome(Imperio.atual())
	if not DiaUnidade.tem_gente(Imperio.atual(), Jogo.fracao_dia):
		return Dados.t("viagem_ninguem", {"loja": aqui})
	var g := Imperio.gerente_em(Jogo.funcionarios)
	return Dados.t("viagem_fica_equipe", {"loja": aqui}) if g.is_empty() else Dados.t("viagem_fica", {"nome": g["nome"], "loja": aqui})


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
