class_name EventosRamo
extends RefCounted
## Os dias especiais de cada loja de prateleira (campeonato de cartas, pedalada, temporada de casamentos...) e o setor em alta.
## Nada é guardado: sai do número do dia e da unidade, então no mesmo save é sempre igual. data/servicos/eventos.json diz qual estação
## trabalha mais, quanto paga e que setor vende. O dono fica sabendo de manhã, com tempo de se preparar.

const DE_QUANTO := 3  # um dia especial a cada tantos
const MODA := 4  # dias que um setor fica em alta
const PUXA_MODA := 1.5
const PUXA_DIA := 1.8

static var _lista := {}
static var _guardado := {}  # {"chave": ..., "dia": {}, "moda": ""}: a conta de quanto cada setor puxa roda por produto e por freguês


static func _conta() -> Dictionary:
	var chave := "%d|%s|%s|%d" % [Jogo.dia, Imperio.atual(), Jogo.ramo, Jogo.nivel_aqui()]
	if str(_guardado.get("chave", "")) != chave:
		_guardado = {"chave": chave, "dia": do_dia(Jogo.dia), "moda": _moda_de(Jogo.dia)}
	return _guardado


## O dia especial de hoje: {id, estacao, setor, mult} ou {}.
static func hoje() -> Dictionary:
	return _conta()["dia"]


## O dia especial de um dia qualquer (com o que a loja já abriu hoje): quem marca encontro olha os próximos.
static func do_dia(dia: int) -> Dictionary:
	if _lista.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/eventos.json"))
		_lista = j if j is Dictionary else {}
	var lista: Array = _lista.get(Jogo.ramo, [])
	var desvio := posmod(hash(str(Imperio.atual()) + Jogo.ramo), DE_QUANTO)
	if dia < 3 or (dia + desvio) % DE_QUANTO != 0:
		return {}
	var pode := lista.filter(func(e): return Jogo.nivel_aqui() >= int((Dados.progressao["moveis"] as Dictionary).get(str(e["estacao"]), 1)))
	if pode.is_empty():
		return {}
	if Jogo.ramo == Campeonato.RAMO and int(Campeonato.estado().get("festa", 0)) > 0:  # saiu campeão: todo mundo quer camisa com nome
		for e: Dictionary in pode:
			if e["estacao"] == "est_estampa":
				return e
	return pode[((dia + desvio) / DE_QUANTO) % pode.size()]


## O setor em alta nesta semana (só entre os que a loja já abriu) e quantos dias ainda faltam.
static func moda() -> String:
	return _conta()["moda"]


static func moda_depois() -> String:
	return _moda_de(Jogo.dia + faltam_moda())


static func faltam_moda() -> int:
	return MODA - Jogo.dia % MODA


static func _moda_de(dia: int) -> String:
	var abertos: Array = (Mercadoria.dados().get("setores", {}) as Dictionary).keys().filter(func(s): return Mercadoria.setor_aberto(s))
	if abertos.size() < 2:
		return ""
	return str(abertos[(dia / MODA + posmod(hash(str(Imperio.atual())), 97)) % abertos.size()])


## Quanto a procura por este setor muda hoje.
static func puxa(setor: String) -> float:
	var c := _conta()
	var v := PUXA_MODA if c["moda"] == setor and setor != "" else 1.0
	if str((c["dia"] as Dictionary).get("setor", "")) == setor and setor != "":
		v *= PUXA_DIA
	return v * VitrineTema.puxa(setor) * Encontro.puxa(setor)


## Quanto o serviço paga a mais hoje.
static func paga(id: String) -> float:
	var e := hoje()
	return float(e["mult"]) if not e.is_empty() and Servicos.estacao_de(id) == str(e["estacao"]) else 1.0


## O recado da manhã.
static func avisar() -> void:
	var e := hoje()
	if not e.is_empty():
		var nome := Dados.t("ev_" + str(e["id"]))
		if Servicos.estacoes().has(e["estacao"]):
			Eventos.avisar(Dados.t("of_evento_hoje", {"nome": nome, "recado": Dados.t("ev_%s_recado" % e["id"])}), "bom")
		else:
			Eventos.avisar(Dados.t("of_evento_sem", {"nome": nome, "movel": Dados.t("obj_" + str(e["estacao"]))}))
	if moda() != "" and Jogo.dia % MODA == 0:
		Eventos.avisar(Dados.t("of_moda", {"setor": Dados.t("setor_" + moda()), "n": faltam_moda()}))
