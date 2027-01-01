class_name Higiene
extends RefCounted
## Os kits de instrumentos do salão (alicate, espátula, tesourinha, pinça). Com a estação de esterilização montada, cada serviço de
## cutícula abre um kit lacrado e o deixa usado; o ciclo na autoclave (serviço "esterilizar") devolve todos pra vitrine. Sem kit limpo
## o serviço sai do mesmo jeito, mas o freguês repara. Salão sem a estação usa descartável: nem ganha, nem perde.

const ESTACAO := "est_esterilizacao"
const SERVICO := "esterilizar"
const TOTAL := 6  # kits da casa
const LACRADO := 0.25  # na nota, abrindo o envelope na frente do freguês
const SEM_KIT := -0.7


## {limpos, usados} desta loja.
static func estado() -> Dictionary:
	var e := Jogo.extra("higiene")
	var u := str(Imperio.atual())
	if not e.has(u):
		e[u] = {"limpos": TOTAL, "usados": 0}  # a estação chega com um jogo lacrado
	return e[u]


static func tem() -> bool:
	return Jogo.ramo == "salao" and Servicos.estacoes().has(ESTACAO)


static func limpos() -> int:
	return int(estado()["limpos"])


static func usados() -> int:
	return int(estado()["usados"])


## Este serviço usa instrumento de metal?
static func precisa(servico: String) -> bool:
	return ((Servicos.servico(servico, "salao").get("unhas", {}) as Dictionary).get("quesitos", []) as Array).has("cuticula")


## Terminou o serviço: gasta um kit e diz quanto isso mexe na nota do freguês.
static func usar(servico: String) -> float:
	if not tem() or not precisa(servico):
		return 0.0
	var e := estado()
	if int(e["limpos"]) <= 0:
		Eventos.avisar(Dados.t("hig_sem_kit"), "ruim")
		return SEM_KIT
	e["limpos"] = int(e["limpos"]) - 1
	e["usados"] = mini(int(e["usados"]) + 1, TOTAL)
	if int(e["limpos"]) == 1:
		Eventos.avisar(Dados.t("hig_ultimo"), "info")
	return LACRADO


## Saiu um ciclo: os usados viram kit lacrado. Quem fez de qualquer jeito vê alguns voltarem pro molho. Devolve quantos ficaram prontos.
static func esterilizou(nota: String) -> int:
	var e := estado()
	var n := int(e["usados"])
	if nota == "torto" and n > 1:
		n = ceili(n / 2.0)
	e["usados"] = int(e["usados"]) - n
	e["limpos"] = mini(int(e["limpos"]) + n, TOTAL)
	Jogo.contar("kits_esterilizados", n)
	return n


## A vitrine da estação mostra os kits que estão lacrados.
static func mostrar(movel: Node3D) -> void:
	for k in TOTAL:
		var no := movel.find_child("kit_%d" % k, true, false) as Node3D
		if no != null:
			no.visible = k < limpos()


## O recado curto da ficha do freguês ("" = este serviço não usa kit, ou a loja não tem a estação).
static func recado(servico: String) -> String:
	if not tem() or not precisa(servico):
		return ""
	return Dados.t("hig_kit_ok", {"n": limpos()}) if limpos() > 0 else Dados.t("hig_kit_falta")
