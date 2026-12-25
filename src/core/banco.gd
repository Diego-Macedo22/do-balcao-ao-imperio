class_name Banco
extends RefCounted
## Banco Ameixa: a conta da empresa, separada do dinheiro em caixa de cada unidade (Jogo.dinheiro).
## - Conta: recebe o crédito, os depósitos e o repasse das filiais; paga terreno, obra e parcelas. Tudo no extrato.
## - Empréstimo: Tabela Price (parcela fixa por dia; no começo ela é quase só juros). A taxa cai com o score.
##   Pagar antes desconta os juros que ainda não correram. Três linhas: giro, expansão e imobiliário (este tem
##   entrada e o terreno de garantia).
## - Atraso: multa de 2%, mora de 1% ao dia e o score cai. Três atrasos seguidos: nome sujo, sem crédito novo.
##   Cinco, com garantia: o banco toma o terreno que ainda não tem filial.
## - Aplicação: rende menos que qualquer empréstimo cobra, então só vale pra dinheiro parado.
## Estado em Jogo.banco; números em data/imperio.json → banco.


static func cfg() -> Dictionary:
	return Dados.imperio.get("banco", {})


static func estado() -> Dictionary:
	var b := Jogo.banco
	if not b.has("conta"):
		b.merge({"conta": 0.0, "aplicado": 0.0, "rendeu": 0.0, "score": float(cfg().get("score_inicial", 500)), "emprestimos": [], "extrato": [], "proximo": 1})
	return b


static func conta() -> float:
	return float(estado()["conta"])


static func score() -> int:
	return int(estado()["score"])


static func emprestimos() -> Array:
	return estado()["emprestimos"]


## Tudo que dá pra gastar agora numa compra da empresa: a conta e o caixa de onde o jogador está.
static func disponivel() -> float:
	return conta() + maxf(Jogo.dinheiro, 0.0)


# --- Movimentos -----------------------------------------------------------------------------------

## `chave` é banco_mov_<chave>; `ref` completa a frase (o nome da filial, do terreno...).
static func lancar(chave: String, valor: float, ref := "") -> void:
	var b := estado()
	b["conta"] = snappedf(float(b["conta"]) + valor, 0.01)
	var ex: Array = b["extrato"]
	ex.append({"dia": Jogo.dia, "tipo": chave, "ref": ref, "valor": valor, "saldo": b["conta"]})
	while ex.size() > int(cfg().get("extrato_max", 120)):
		ex.pop_front()


## Do caixa desta unidade pra conta.
static func depositar(valor: float) -> bool:
	valor = minf(valor, Jogo.dinheiro)
	if valor <= 0.0:
		return false
	Jogo.dinheiro -= valor
	Jogo.lancar("deposito", -valor)
	lancar("deposito", valor, Imperio.nome(Imperio.atual()))
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
	return true


static func sacar(valor: float) -> bool:
	valor = minf(valor, conta())
	if valor <= 0.0:
		return false
	lancar("saque", -valor, Imperio.nome(Imperio.atual()))
	Jogo.dinheiro += valor
	Jogo.lancar("saque", valor)
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
	return true


## Entre a conta e o caixa de qualquer unidade (positivo manda pra ela, negativo traz).
static func transferir(unidade: String, valor: float) -> bool:
	if unidade == Imperio.atual():
		return sacar(valor) if valor > 0.0 else depositar(-valor)
	var e := Imperio.estado_de(unidade)
	if e.is_empty():
		return false
	valor = minf(valor, conta()) if valor > 0.0 else -minf(-valor, float(e.get("dinheiro", 0.0)))
	if is_zero_approx(valor) or (valor < 0.0 and float(e.get("dinheiro", 0.0)) <= 0.0):
		return false
	e["dinheiro"] = float(e.get("dinheiro", 0.0)) + valor
	lancar("envio" if valor > 0.0 else "repasse", -valor, Imperio.nome(unidade))
	return true


## Compra da empresa (terreno, obra): sai da conta e, se faltar, completa com o caixa de onde o jogador está.
static func pagar(valor: float, chave: String, ref := "") -> bool:
	if valor > disponivel() + 0.005:
		Eventos.avisar(Dados.t("sem_dinheiro"), "ruim")
		return false
	var falta := maxf(valor - maxf(conta(), 0.0), 0.0)
	if falta > 0.0:
		depositar(falta)
	lancar(chave, -valor, ref)
	return true


# --- Crédito --------------------------------------------------------------------------------------

static func linha(id: String) -> Dictionary:
	return cfg().get("linhas", {}).get(id, {})


static func linha_liberada(id: String) -> bool:
	return Jogo.nivel >= int(linha(id).get("nivel", 1))


## Juros ao dia já com o score: 300 paga 25% a mais, 900 paga 25% a menos.
static func taxa(id: String) -> float:
	return float(linha(id).get("taxa", 0.03)) * clampf(1.0 + (600.0 - score()) / 1200.0, 0.7, 1.4)


static func divida() -> float:
	var s := 0.0
	for e in emprestimos():
		s += float(e["saldo"]) + float(e.get("atrasado", 0.0))
	return s


static func parcelas_do_dia() -> float:
	var s := 0.0
	for e in emprestimos():
		s += minf(float(e["parcela"]), _quitar(e)) + float(e.get("atrasado", 0.0))
	return s


static func nome_sujo() -> bool:
	return emprestimos().any(func(e): return int(e.get("atrasos", 0)) >= int(cfg().get("atrasos_nome_sujo", 3)))


## Quanto o banco ainda empresta: base por nível, mais o que o império fatura por dia, tudo pesado pelo score.
static func limite(id: String) -> float:
	if nome_sujo() or not linha_liberada(id):
		return 0.0
	var l := linha(id)
	if l.get("garantia", false):
		return float(l.get("max", 0))
	var bruto := float(cfg().get("limite_base", 400)) + float(cfg().get("limite_por_nivel", 450)) * (Jogo.nivel - 1) \
		+ float(cfg().get("limite_por_receita", 9.0)) * Imperio.receita_media()
	var sem_garantia := 0.0
	for e in emprestimos():
		if str(e.get("terreno", "")) == "":
			sem_garantia += float(e["saldo"])
	return snappedf(clampf(bruto * score() / 500.0 - sem_garantia, 0.0, float(l.get("max", 0))), 10.0)


## Tabela Price: a parcela fixa que quita `valor` em `n` dias.
static func parcela(valor: float, i: float, n: int) -> float:
	if n <= 0:
		return valor
	return valor / n if i <= 0.0 else valor * i / (1.0 - pow(1.0 + i, -n))


## Contrata: o dinheiro cai na conta (menos no imobiliário, que vai direto pro vendedor: `Imperio.comprar_terreno`).
static func contratar(id: String, valor: float, prazo: int, terreno := "", credita := true) -> Dictionary:
	if valor < float(linha(id).get("minimo", 0)) or valor <= 0.0 or valor > limite(id) + 0.01 or not (linha(id).get("prazos", []) as Array).any(func(p): return int(p) == prazo):
		return {}
	var b := estado()
	var i := taxa(id)
	var e := {"id": int(b["proximo"]), "linha": id, "valor": valor, "saldo": valor, "taxa": i, "prazo": prazo, "pagas": 0,
		"parcela": snappedf(parcela(valor, i, prazo), 0.01), "atrasos": 0, "atrasado": 0.0, "terreno": terreno, "dia": Jogo.dia, "juros_pagos": 0.0}
	b["proximo"] = int(b["proximo"]) + 1
	emprestimos().append(e)
	if credita:
		lancar("emprestimo", valor, Dados.t("banco_linha_" + id))
	return e


## Quitar hoje: o que se deve mais os juros de um dia. Os juros das parcelas que faltam não são cobrados.
static func _quitar(e: Dictionary) -> float:
	return snappedf(float(e["saldo"]) * (1.0 + float(e["taxa"])), 0.01)


static func valor_pra_quitar(e: Dictionary) -> float:
	return snappedf(float(e["saldo"]) + float(e.get("atrasado", 0.0)), 0.01)


## Quanto de juros o jogador deixa de pagar quitando agora.
static func economia_ao_quitar(e: Dictionary) -> float:
	return maxf(float(e["parcela"]) * (int(e["prazo"]) - int(e["pagas"])) - float(e["saldo"]), 0.0)


static func quitar(e: Dictionary) -> bool:
	if not emprestimos().has(e) or not pagar(valor_pra_quitar(e), "quitacao", Dados.t("banco_linha_" + str(e["linha"]))):
		return false
	emprestimos().erase(e)
	_mexer_score(int(cfg().get("score_quitou", 20)))
	return true


static func _mexer_score(quanto: int) -> void:
	estado()["score"] = clampf(float(estado()["score"]) + quanto, 0.0, 1000.0)


# --- Aplicação ------------------------------------------------------------------------------------

static func aplicar(valor: float) -> bool:
	valor = minf(valor, conta())
	if valor <= 0.0 or not Imperio.liberado("investir"):
		return false
	lancar("aplicacao", -valor)
	estado()["aplicado"] = float(estado()["aplicado"]) + valor
	return true


static func resgatar(valor: float) -> bool:
	valor = minf(valor, float(estado()["aplicado"]))
	if valor <= 0.0:
		return false
	estado()["aplicado"] = float(estado()["aplicado"]) - valor
	lancar("resgate", valor)
	return true


# --- Todo fim de dia ------------------------------------------------------------------------------

## Rende a aplicação e cobra as parcelas. Devolve o que aconteceu, pro relatório: [{chave, args, tom}].
static func virar_dia() -> Array:
	var b := estado()
	var fatos: Array = []
	if float(b["aplicado"]) > 0.0:
		var r := snappedf(float(b["aplicado"]) * float(cfg().get("rendimento", 0.006)), 0.01)
		b["aplicado"] = float(b["aplicado"]) + r
		b["rendeu"] = float(b["rendeu"]) + r
	for e: Dictionary in emprestimos().duplicate():
		_cobrar(e, fatos)
	return fatos


static func _cobrar(e: Dictionary, fatos: Array) -> void:
	var nome := Dados.t("banco_linha_" + str(e["linha"]))
	var juros := float(e["saldo"]) * float(e["taxa"])
	var vence := minf(float(e["parcela"]), _quitar(e)) + float(e.get("atrasado", 0.0))
	# débito automático: conta, depois a aplicação, depois o caixa da matriz em diante
	if conta() < vence:
		resgatar(vence - conta())
	if conta() < vence:
		Imperio.cobrir_conta(vence - conta())
	if conta() + 0.005 >= vence:
		lancar("parcela", -vence, nome)
		var da_vez := vence - float(e.get("atrasado", 0.0))
		e["juros_pagos"] = float(e.get("juros_pagos", 0.0)) + juros
		e["saldo"] = maxf(float(e["saldo"]) - (da_vez - juros), 0.0)
		e["pagas"] = int(e["pagas"]) + 1
		e["atrasos"] = 0
		e["atrasado"] = 0.0
		_mexer_score(int(cfg().get("score_em_dia", 6)))
		if float(e["saldo"]) < 0.05:
			emprestimos().erase(e)
			_mexer_score(int(cfg().get("score_quitou", 20)))
			fatos.append({"chave": "banco_fato_quitou", "args": {"linha": nome}, "tom": "bom"})
		return
	# não deu: multa na parcela, mora no que já estava atrasado
	var nova := minf(float(e["parcela"]), _quitar(e))
	e["atrasado"] = snappedf(float(e.get("atrasado", 0.0)) * (1.0 + float(cfg().get("mora", 0.01))) + nova * (1.0 + float(cfg().get("multa", 0.02))), 0.01)
	e["saldo"] = maxf(float(e["saldo"]) - (nova - juros), 0.0)
	e["pagas"] = int(e["pagas"]) + 1
	e["atrasos"] = int(e.get("atrasos", 0)) + 1
	_mexer_score(int(cfg().get("score_atraso", -45)))
	fatos.append({"chave": "banco_fato_atraso", "args": {"linha": nome, "n": int(e["atrasos"]), "v": Dados.reais(float(e["atrasado"]))}, "tom": "ruim"})
	if int(e["atrasos"]) == int(cfg().get("atrasos_nome_sujo", 3)):
		fatos.append({"chave": "banco_fato_nome_sujo", "args": {}, "tom": "ruim"})
	if int(e["atrasos"]) >= int(cfg().get("atrasos_tomar", 5)) and str(e.get("terreno", "")) != "" and Imperio.tomar_terreno(str(e["terreno"])):
		emprestimos().erase(e)
		fatos.append({"chave": "banco_fato_tomou", "args": {"terreno": Imperio.nome_terreno(str(e["terreno"]))}, "tom": "ruim"})
