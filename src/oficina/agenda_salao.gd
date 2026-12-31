class_name AgendaSalao
extends RefCounted
## Hora marcada no salão. Todo dia chegam pedidos de horário; o dono marca os que dá conta e a pessoa aparece na hora. Quem é atendido
## no horário paga mais e vira gente da casa (cada quatro, um pedido a mais por dia); quem espera demais ou não é chamado
## deixa uma nota ruim. A lista fica na tela de qualquer estação. Uma agenda por unidade.

const RAMO := "salao"
const NOMES := ["Ariel", "Duda", "Sasha", "Nico", "Cris", "Lu", "Alex", "Gabi", "Dani", "Rafa", "Jô", "Yuri", "Andi", "Noa", "Kim", "Val"]
const EXTRA := 0.35  # quanto paga a mais quem foi atendido no horário
const AVISO := 0.5  # horas antes


static func existe() -> bool:
	return Jogo.ramo == RAMO


static func _minha() -> Dictionary:
	var a: Dictionary = Servicos.estado()["agenda"]
	var u := str(Imperio.atual())
	if not a.has(u):
		a[u] = {"dia": -1, "lista": [], "casa": 0}
	return a[u]


## Quantos já viraram gente da casa.
static func da_casa() -> int:
	return int(_minha()["casa"])


static func por_dia() -> int:
	return 3 + mini(da_casa() / 4, 3)


## Os horários de hoje: [{hora, servico, nome, estado}]. estado: pedido, marcado, avisado, chegou, feito, furou.
static func hoje() -> Array:
	if not existe():
		return []
	var m := _minha()
	if int(m["dia"]) != Jogo.dia:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("agenda|%d|%s" % [Jogo.dia, Imperio.atual()])
		var ids := Servicos.lista("cliente")
		var r: Array = []
		if not ids.is_empty():
			var n := por_dia()
			for k in n:  # espalhados das 9h30 às 18h, em meias horas
				var hora := 9.5 + 8.5 * (k + rng.randf_range(0.1, 0.9)) / n
				r.append({"hora": snappedf(hora, 0.5), "servico": ids[rng.randi() % ids.size()], "nome": NOMES[(hash(Jogo.dia) + k * 5) % NOMES.size()], "estado": "pedido"})
		m["dia"] = Jogo.dia
		m["lista"] = r
	return m["lista"]


static func relogio(h: float) -> String:
	return "%02d:%02d" % [int(h), int(roundf(fmod(h, 1.0) * 60.0))]


static func valor(a: Dictionary) -> float:
	return snappedf(Servicos.valor(str(a["servico"])) * (1.0 + EXTRA), 0.5)


static func pode_marcar(a: Dictionary, agora: float) -> bool:
	return a["estado"] == "pedido" and float(a["hora"]) > agora


static func marcar(a: Dictionary) -> void:
	a["estado"] = "marcado"


static func desmarcar(a: Dictionary) -> void:
	if a["estado"] == "marcado":
		a["estado"] = "pedido"


## O recado da manhã.
static func avisar() -> void:
	var n := hoje().filter(func(a): return a["estado"] == "pedido").size()
	if n > 0:
		Eventos.avisar(Dados.t("agenda_manha", {"n": n}))


## A loja aberta chama de tempo em tempo: avisa quem está chegando e devolve quem deve entrar agora ({} = ninguém).
static func passar(agora: float) -> Dictionary:
	for a: Dictionary in hoje():
		var falta := float(a["hora"]) - agora
		if a["estado"] == "marcado" and falta <= AVISO and falta > 0.0:
			a["estado"] = "avisado"
			Eventos.avisar(Dados.t("agenda_chegando", {"nome": a["nome"], "servico": Servicos.nome(a["servico"]), "hora": relogio(a["hora"])}))
		elif a["estado"] in ["marcado", "avisado"] and falta <= 0.0:
			if Servicos.estacoes().has(Servicos.estacao_de(a["servico"])):
				a["estado"] = "chegou"
				return a
			furou(a)  # venderam a estação dele
	return {}


## Atendido: devolve o que paga a mais.
static func fez(a: Dictionary, nota: String, paga: float) -> float:
	if a.is_empty():
		return 0.0
	a["estado"] = "feito"
	if nota != "torto":
		_minha()["casa"] = da_casa() + 1
		if da_casa() % 4 == 0 and da_casa() <= 12:
			Eventos.avisar(Dados.t("agenda_cresceu", {"n": da_casa()}), "bom")
	return snappedf(paga * EXTRA, 0.5)


static func furou(a: Dictionary) -> void:
	if a.is_empty() or a["estado"] == "furou":
		return
	a["estado"] = "furou"
	Jogo.registrar_atendimento(1.5)
	Eventos.avisar(Dados.t("agenda_furou", {"nome": a["nome"], "hora": relogio(a["hora"])}), "ruim")


## Fim do dia: quem estava marcado e nunca foi chamado conta como furo.
static func fechar_dia() -> void:
	if existe():
		for a: Dictionary in hoje():
			if a["estado"] in ["marcado", "avisado"]:
				furou(a)
