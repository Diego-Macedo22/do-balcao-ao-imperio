class_name Obra
extends RefCounted
## Missões da mestre de obras (Dona Neide), no jeito das missões de construção do The Sims FreePlay:
## cada uma pede umas tarefas de obra e, feita, libera uma função nova no modo construção
## (cômodo pronto, pátio na calçada, varanda, porão). Uma por vez, em ordem; sem prazo (jogo cozy).
## Dados em data/construcao.json → obra.missoes. Estado em Jogo.obra.

static func missoes() -> Array:
	return Dados.construcao.get("obra", {}).get("missoes", [])


static func liberado(funcao: String) -> bool:
	return (Jogo.obra.get("liberados", []) as Array).has(funcao)


## A mesma pergunta pra obra de outra unidade (Imperio.campo(id, "obra")).
static func liberado_em(obra: Dictionary, funcao: String) -> bool:
	return (obra.get("liberados", []) as Array).has(funcao)


static func feitas() -> Array:
	return Jogo.obra.get("feitas", [])


## A missão da vez ({} se acabaram). Pode estar trancada pelo nível (ver `trancada`).
static func atual() -> Dictionary:
	for m in missoes():
		if not feitas().has(str(m["id"])):
			return m
	return {}


static func trancada(m: Dictionary) -> bool:
	return Progressao.nivel_da_casa() < nivel_da_missao(m)


## O nível que esta casa precisa ter pra fazer a missão.
static func nivel_da_missao(m: Dictionary) -> int:
	return Progressao.nivel_pedido("obras", str(m["id"]), int(m.get("nivel", 1)), int(Progressao.estado().get("obras_antes", 0)))


## Progresso de uma tarefa: [tem, precisa].
static func progresso(loja: Node, t: Dictionary) -> Array:
	var n := int(t.get("n", 1))
	var tem := 0
	match str(t["tipo"]):
		"lados_pintados":
			for o in loja.pecas:
				if is_instance_valid(o) and o.has_meta("dados"):
					var d: Dictionary = o.get_meta("dados")
					tem += int(d.has("tinta_frente")) + int(d.has("tinta_tras"))
		"pisos":
			tem = (loja.layout.get("pisos_area", []) as Array).size()
		"enfeites":
			tem = loja.enfeites().size()
		"mesas_patio":
			for o in loja.pecas:
				if is_instance_valid(o) and loja.eh_mesa(o) and loja.retangulo_patio().has_point(Vector2(o.position.x, o.position.z)):
					tem += 1
		"dinheiro":
			tem = int(Jogo.dinheiro)
		"caixas":
			for k in Jogo.estoque_reserva:
				tem += int(Jogo.estoque_reserva[k])
		_:  # contador do Jogo (paredes_feitas, comodos_feitos...)
			tem = int(Jogo.contadores.get(str(t["tipo"]), 0))
	return [mini(tem, n), n]


static func pronta(loja: Node, m: Dictionary) -> bool:
	if m.is_empty() or trancada(m):
		return false
	for t in m.get("tarefas", []):
		var p := progresso(loja, t)
		if p[0] < p[1]:
			return false
	return true


## Entrega a missão (o jogador aperta "Concluir"): libera a função e paga a recompensa.
static func concluir(loja: Node, m: Dictionary) -> bool:
	if not pronta(loja, m):
		return false
	var f: Array = feitas().duplicate()
	f.append(str(m["id"]))
	Jogo.obra["feitas"] = f
	var lib: Array = (Jogo.obra.get("liberados", []) as Array).duplicate()
	if str(m.get("libera", "")) != "" and not lib.has(str(m["libera"])):
		lib.append(str(m["libera"]))
	Jogo.obra["liberados"] = lib
	Jogo.receber(float(m.get("recompensa", 0)), "vendas")
	Eventos.avisar(Dados.t("obra_missao_feita", {"funcao": Dados.t("obra_funcao_" + str(m.get("libera", "")))}), "bom")
	Visuais.tocar("medalha")
	Progressao.ganhar("obra_missao", 1, str(m["id"]), 250.0 + 70.0 * f.size())  # cada obra é maior que a outra
	Progressao.contar("obras")
	Jogo.salvar()
	return true
