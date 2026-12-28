class_name Banco
extends RefCounted
## O dinheiro da empresa. Um cofre só (Jogo.dinheiro) paga e recebe por todas as lojas: nada de transferir entre caixas.
## - Empréstimo: escolhe o valor e em quantos dias paga; a parcela é fixa e sai sozinha à noite. Pagar antes sai mais barato.
## - Terreno e obra também podem ser parcelados, com uma entrada.
## - Não deu pra pagar hoje? A parcela fica pra amanhã. Sem multa, sem nome sujo, sem perder terreno; só não sai crédito novo.
## Estado em Jogo.banco; números em data/imperio.json → banco.


static func cfg() -> Dictionary:
	return Dados.imperio.get("banco", {})


static func estado() -> Dictionary:
	var b := Jogo.banco
	for par in [["emprestimos", []], ["extrato", []], ["proximo", 1]]:
		if not b.has(par[0]):
			b[par[0]] = par[1]
	return b


## Save de quando cada loja tinha caixa próprio e a empresa tinha conta e aplicação: tudo vai pro cofre, uma vez só.
static func juntar_caixas() -> void:
	var b := Jogo.banco
	for k in ["conta", "aplicado"]:
		Jogo.dinheiro += float(b.get(k, 0.0))
	for k in ["conta", "aplicado", "rendeu", "score"]:
		b.erase(k)
	for id in Imperio.unidades():
		var e: Dictionary = Imperio.unidade(id).get("estado", {})
		Jogo.dinheiro += float(e.get("dinheiro", 0.0))
		e.erase("dinheiro")
	for e: Dictionary in b.get("emprestimos", []):
		if str(e.get("linha", "")) == "expansao":
			e["linha"] = "giro"
		e["saldo"] = float(e.get("saldo", 0.0)) + float(e.get("atrasado", 0.0))
		e.erase("atrasado")
		e.erase("atrasos")


static func emprestimos() -> Array:
	return estado()["emprestimos"]


## Quanto dá pra gastar agora.
static func disponivel() -> float:
	return maxf(Jogo.dinheiro, 0.0)


# --- Movimentos -----------------------------------------------------------------------------------

## `chave` é banco_mov_<chave>; `ref` completa a frase (o nome da filial, do terreno...).
static func lancar(chave: String, valor: float, ref := "") -> void:
	Jogo.dinheiro = snappedf(Jogo.dinheiro + valor, 0.01)
	var ex: Array = estado()["extrato"]
	ex.append({"dia": Jogo.dia, "tipo": chave, "ref": ref, "valor": valor})
	while ex.size() > int(cfg().get("extrato_max", 120)):
		ex.pop_front()
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)


## Compra da empresa (terreno, obra, projeto).
static func pagar(valor: float, chave: String, ref := "") -> bool:
	if valor > disponivel() + 0.005:
		Eventos.avisar(Dados.t("sem_dinheiro"), "ruim")
		return false
	lancar(chave, -valor, ref)
	return true


# --- Crédito --------------------------------------------------------------------------------------

static func linha(id: String) -> Dictionary:
	return cfg().get("linhas", {}).get(id, {})


static func linha_liberada(id: String) -> bool:
	return Progressao.nivel_rede() >= int(linha(id).get("nivel", 1))


static func taxa(id: String) -> float:
	return float(linha(id).get("taxa", 0.02))


static func divida() -> float:
	var s := 0.0
	for e in emprestimos():
		s += float(e["saldo"])
	return s


static func parcelas_do_dia() -> float:
	var s := 0.0
	for e in emprestimos():
		s += minf(float(e["parcela"]), _quitar(e))
	return s


## Ficou parcela de ontem pra pagar?
static func devendo() -> bool:
	return emprestimos().any(func(e): return bool(e.get("adiada", false)))


## Quanto o banco ainda empresta: cresce com o nível e com o que as lojas faturam, menos o que já se deve.
static func limite(id: String) -> float:
	if devendo() or not linha_liberada(id):
		return 0.0
	var l := linha(id)
	if id == "imobiliario":
		return float(l.get("max", 0))
	var bruto := float(cfg().get("limite_base", 400)) + float(cfg().get("limite_por_nivel", 450)) * (Progressao.nivel_rede() - 1) \
		+ float(cfg().get("limite_por_receita", 9.0)) * Imperio.receita_media()
	for e in emprestimos():
		if str(e["linha"]) != "imobiliario":
			bruto -= float(e["saldo"])
	return snappedf(clampf(bruto, 0.0, float(l.get("max", 0))), 10.0)


## A parcela fixa que quita `valor` em `n` dias.
static func parcela(valor: float, i: float, n: int) -> float:
	if n <= 0:
		return valor
	return valor / n if i <= 0.0 else valor * i / (1.0 - pow(1.0 + i, -n))


## Contrata: o dinheiro cai no cofre (menos no imobiliário, que vai direto pro vendedor: `Imperio.comprar_terreno`).
static func contratar(id: String, valor: float, prazo: int, terreno := "", credita := true) -> Dictionary:
	if valor < float(linha(id).get("minimo", 0)) or valor <= 0.0 or valor > limite(id) + 0.01 or not (linha(id).get("prazos", []) as Array).any(func(p): return int(p) == prazo):
		return {}
	var b := estado()
	var i := taxa(id)
	var e := {"id": int(b["proximo"]), "linha": id, "valor": valor, "saldo": valor, "taxa": i, "prazo": prazo, "pagas": 0,
		"parcela": snappedf(parcela(valor, i, prazo), 0.01), "adiada": false, "terreno": terreno, "dia": Jogo.dia}
	b["proximo"] = int(b["proximo"]) + 1
	emprestimos().append(e)
	if credita:
		lancar("emprestimo", valor)
	return e


## Com a parcela de hoje, quanto falta pra acabar.
static func _quitar(e: Dictionary) -> float:
	return snappedf(float(e["saldo"]) * (1.0 + float(e["taxa"])), 0.01)


static func valor_pra_quitar(e: Dictionary) -> float:
	return snappedf(float(e["saldo"]), 0.01)


## Quanto o jogador deixa de pagar quitando agora.
static func economia_ao_quitar(e: Dictionary) -> float:
	return maxf(float(e["parcela"]) * (int(e["prazo"]) - int(e["pagas"])) - float(e["saldo"]), 0.0)


static func quitar(e: Dictionary) -> bool:
	if not emprestimos().has(e) or not pagar(valor_pra_quitar(e), "quitacao", Dados.t("banco_linha_" + str(e["linha"]))):
		return false
	emprestimos().erase(e)
	return true


# --- Todo fim de dia ------------------------------------------------------------------------------

## Cobra as parcelas. Devolve o que aconteceu, pro relatório: [{chave, args, tom}].
static func virar_dia() -> Array:
	var fatos: Array = []
	for e: Dictionary in emprestimos().duplicate():
		var nome := Dados.t("banco_linha_" + str(e["linha"]))
		var juros := float(e["saldo"]) * float(e["taxa"])
		var vence := minf(float(e["parcela"]), _quitar(e))
		if disponivel() + 0.005 < vence:  # sem dinheiro: fica pra amanhã, do mesmo tamanho
			if not bool(e.get("adiada", false)):
				fatos.append({"chave": "banco_fato_adiou", "args": {"linha": nome, "v": Dados.reais(vence)}, "tom": "ruim"})
			e["adiada"] = true
			continue
		lancar("parcela", -vence, nome)
		e["adiada"] = false
		e["saldo"] = maxf(float(e["saldo"]) - (vence - juros), 0.0)
		e["pagas"] = int(e["pagas"]) + 1
		if float(e["saldo"]) < 0.05:
			emprestimos().erase(e)
			fatos.append({"chave": "banco_fato_quitou", "args": {"linha": nome}, "tom": "bom"})
	return fatos
