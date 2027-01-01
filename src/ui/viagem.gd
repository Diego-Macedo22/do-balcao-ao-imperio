class_name Viagem
extends Node
## A ida de uma unidade pra outra: a tela de carregamento entra, o Imperio troca a unidade, a loja velha sai da árvore e a nova é
## montada com a cidade encaixada em volta do terreno dela. O jogador aparece na calçada, de frente pra porta.
## Com o dia andando a loja de lá já está aberta (DiaUnidade) e a de cá fica com a equipe. Ir pelo computador gasta o tempo do
## caminho; quem foi a pé ou de moto já gastou.

signal chegou(loja: Loja)

static var _indo: Viagem = null  # dois toques em "Ir" abriam duas viagens: a segunda pegava a loja já desmontada

## null se não dá pra ir agora (o motivo já apareceu na tela).
static func ir(loja: Loja, id: String, ja_andou := false) -> Viagem:
	var motivo := Imperio.motivo_trocar(id)
	if motivo == "":
		motivo = loja.motivo_sair()
	if motivo != "":
		Eventos.avisar(motivo, "ruim")
		return null
	if is_instance_valid(_indo) or not loja.is_inside_tree():
		return null
	var v := Viagem.new()
	_indo = v
	v.process_mode = Node.PROCESS_MODE_ALWAYS
	loja.get_tree().root.add_child(v)
	v._comecar(loja, id, 0.0 if ja_andou else Imperio._sim("viagem", 0.028))
	return v


func _comecar(loja: Loja, id: String, caminho: float) -> void:
	var linhas := [_recado(id), _quem_fica() if Jogo.fracao_dia > 0.0 else ""]
	loja.jogador.bloqueado = true
	Visuais.tocar("moto_ligar", -8.0)
	var carga := Carregamento.abrir(get_tree(), Imperio.ramo_de(id), Dados.t("carga_indo", {"nome": Imperio.nome(id)}), linhas)
	for k in 3:
		await get_tree().process_frame
	var pai := loja.get_parent()
	loja.fechar_tela()
	if loja.jogador.moto != null:
		loja.jogador.moto.descer()
	var ficou := loja.passar_pra_equipe()
	loja.guardar_soltos()
	if not Imperio.trocar(id, ficou, caminho):
		loja.jogador.bloqueado = false
		carga.fechar()
		_sair()
		return
	var no_meio := not Jogo.retomar.is_empty()
	var aberta := bool(Jogo.retomar.get("aberta", false))
	var ate_agora := resumo(int(Jogo.registro["atendidos"]), float(Jogo.registro["vendas"]) + float(Jogo.registro["gorjetas"]))
	pai.remove_child(loja)
	loja.queue_free()
	await get_tree().process_frame
	var nova: Loja = await carga.carregar_loja(pai)
	nova.jogador.global_position = Vector3(0.0, 0.05, nova.retangulo_lote().end.y + 2.6)
	nova.jogador.rotation.y = 0.0  # de frente pra porta
	carga.fechar()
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
	_indo = null
	queue_free()
