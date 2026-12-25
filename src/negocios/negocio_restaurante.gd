class_name NegocioRestaurante
extends Negocio
## Cozinha, pratos e salão: a matriz e as filiais de comida.


func cobre(cargo: String, funcao: String) -> bool:
	return cargo == funcao or (cargo == "atendente" and funcao == "garcom")


func cargos_do_salao() -> Array:
	return ["cozinheiro", "atendente", "garcom"]


func estado_inicial(_porte: Dictionary) -> Dictionary:
	var r := Dados.ramo(ramo)
	var reserva := Jogo._para_int(r.get("estoque_inicial_reserva", {}))
	for ing in ["pao", "carne", "queijo", "alface", "tomate"]:
		reserva[ing] = int(reserva.get(ing, 0)) + 1
	return {"estoque_estacao": Jogo._para_int(r.get("estoque_inicial_estacao", {})), "estoque_reserva": reserva}


# --- Vagas: a tabela por tamanho (o que a loja de fábrica comporta) e o que a casa cresceu além dela ----------------

## Chapa, fogão, estação do chef, caixa, balcão, cadeira e andar a mais abrem vaga, até o que a área comporta.
func limite_cargo(cargo: String, layout: Dictionary) -> int:
	var base := super(cargo, layout)
	var mais := Operacao.a_mais(layout, ramo)
	return maxi(base, mini(base + _vagas_a_mais(cargo, mais), _cabe_na_area(cargo, mais)))


func _vagas_a_mais(cargo: String, mais: Dictionary) -> int:
	match cargo:
		"cozinheiro": return Operacao.frentes_a_mais(mais)
		"atendente": return int(mais.get("caixa", 0)) + int(mais.get("balcao", 0)) / 2
		"garcom": return int(mais.get("lugares", 0)) / int(Operacao.cfg("lugares_por_garcom", 8)) + int(mais["andares"])
		"zelador": return int(mais["andares"])
	return 0


func _cabe_na_area(cargo: String, mais: Dictionary) -> int:
	var area := float(mais["area"]) * (1.0 + 0.5 * int(mais["andares"]))
	return floori(area / Operacao.cfg("area_por_" + cargo, 1000.0))


func motivo_limite(cargo: String, layout: Dictionary) -> String:
	var mais := Operacao.a_mais(layout, ramo)
	if super.limite_cargo(cargo, layout) + _vagas_a_mais(cargo, mais) >= _cabe_na_area(cargo, mais) and cargo in ["cozinheiro", "atendente", "garcom", "zelador"]:
		return Dados.t("vaga_espaco")
	return super(cargo, layout)


func postos_de(cargo: String, layout: Dictionary) -> int:
	var n := Operacao.contar(layout)
	match cargo:
		"cozinheiro":
			return int(n.get("chapa", 0)) * int(Operacao.cfg("pessoas_chapa", 2)) + int(n.get("fogao", 0)) + int(n["estacoes"]) \
				+ mini(int(n.get("bancada_pizza", 0)), int(n.get("forno_pizza", 0)) * 2)
		"atendente":
			return int(n.get("caixa", 0)) + int(n.get("balcao", 0)) / 2
	return -1


## O que a cozinha e o salão dão conta em cada metade do dia (de quem trabalha nela), já com o equipamento: ninguém cozinha
## sem fogo, e com chapa sobrando cada um espera menos. {faz, serve, cabe, descoberto, sem_fogo}
func capacidade_do_dia(cozinha: Array, salao: Array, gerente: Dictionary, layout: Dictionary) -> Dictionary:
	var frentes := super.limite_cargo("cozinheiro", layout) + Operacao.frentes_a_mais(Operacao.a_mais(layout, ramo))
	var r := {"faz": 0.0, "serve": 0.0, "cabe": 0.0, "descoberto": "", "sem_fogo": false}
	for metade: String in Operacao.METADES:
		var turma := cozinha.filter(func(f): return Operacao.na_metade(f, metade) and not Carreira.em_treino(f))
		turma.sort_custom(func(a, b): return Carreira.nota(a) > Carreira.nota(b))  # sem fogo pra todos, os melhores ficam nele
		var gente := turma.size()
		var no_fogo := Imperio._capacidade(turma.slice(0, frentes), Imperio._sim("cozinheiro_base", 9), Imperio._sim("cozinheiro_por_nota", 0.26), metade)
		var faz := no_fogo + Operacao.cfg("rende_sem_fogo", 0.35) \
			* Imperio._capacidade(turma.slice(frentes), Imperio._sim("cozinheiro_base", 9), Imperio._sim("cozinheiro_por_nota", 0.26), metade)
		r["sem_fogo"] = r["sem_fogo"] or gente > frentes
		var a_mais := mini(Operacao.frentes_a_mais(Operacao.a_mais(layout, ramo)), maxi(frentes - gente, 0))
		faz *= 1.0 + Operacao.cfg("folga_por_frente", 0.12) * minf(float(a_mais) / maxi(gente, 1), 1.0)
		var serve := Imperio._capacidade(salao, Imperio._sim("salao_base", 10), Imperio._sim("salao_por_nota", 0.26), metade)
		if not gerente.is_empty() and Operacao.na_metade(gerente, metade):
			serve += Imperio._sim("gerente_atende", 7)
		r["faz"] += faz / 2.0
		r["serve"] += serve / 2.0
		r["cabe"] += minf(faz, serve) / 2.0
		if not cozinha.is_empty() and gente == 0:
			r["descoberto"] = metade
	return r


func servir_dia(ctx: Dictionary) -> void:
	var u: Dictionary = ctx["u"]
	var r: Dictionary = ctx["r"]
	var rng: RandomNumberGenerator = ctx["rng"]
	var g: Dictionary = ctx["gerente"]
	var receitas := Imperio._receitas_da_casa()
	var cozinha := Jogo.funcionarios.filter(func(f): return str(f["funcao"]) == "cozinheiro")
	var salao := Jogo.funcionarios.filter(func(f): return str(f["funcao"]) in ["atendente", "garcom"])
	# --- quanta gente vem e quanta a casa aguenta
	var demanda := Imperio.demanda_do_dia(ctx)
	var efic := Imperio.eficiencia_do_dia(ctx)
	var conta := capacidade_do_dia(cozinha, salao, g, Jogo.layout)
	var faz: float = conta["faz"]
	var serve: float = conta["serve"]
	# lugares do prédio e as cadeiras que puseram a mais
	var lugares := float(Imperio.porte(str(u["porte"])).get("lugares", 30)) \
		+ Operacao.cfg("fregueses_por_lugar", 1.5) * int(Operacao.a_mais(Jogo.layout, ramo).get("lugares", 0))
	var cabe := int(minf(float(conta["cabe"]) * efic, lugares))
	if cozinha.is_empty():
		Imperio._fato(r, "rel_sem_cozinheiro", "ruim")
	elif conta["descoberto"] != "" and demanda > cabe:
		Imperio._fato(r, "rel_turno_" + str(conta["descoberto"]), "ruim")
	elif conta["sem_fogo"] and demanda > cabe:
		Imperio._fato(r, "rel_falta_fogo", "ruim")
	elif serve < faz * 0.7 and demanda > serve * efic:
		Imperio._fato(r, "rel_falta_salao", "ruim")
	elif faz < serve * 0.7 and demanda > faz * efic:
		Imperio._fato(r, "rel_falta_cozinha", "ruim")
	# --- compras: o gerente olha o que se gasta num dia e completa só o que falta
	if not g.is_empty() and bool(ctx["ordens"]["repor"]):
		Imperio._repor(receitas, mini(cabe, int(demanda)), ctx["ordens"], r, ctx["adm"], rng)
	# --- o serviço: cada cliente pede um prato de verdade, com o estoque de verdade
	var capricho := 0.0
	for f in cozinha + salao:
		capricho += Carreira.nota(f) / maxf(cozinha.size() + salao.size(), 1)
	var cardapio: Dictionary = Dados.ramo(ramo).get("cardapio", {})
	var soma_notas := 0.0
	var sem_estoque := 0
	for n in int(demanda):
		if n >= cabe:
			r["perdidos"] += 1
			continue
		var da_pra := receitas.filter(func(x): return Imperio._tem_tudo(cardapio[x]["ingredientes"]))
		if da_pra.is_empty():
			sem_estoque += 1
			r["perdidos"] += 1
			continue
		var prato := Imperio._sortear_prato(da_pra, cardapio, rng)
		for ing in cardapio[prato]["ingredientes"]:
			Imperio._gastar_porcao(ing)
		var paga := Jogo.preco_receita(prato)
		if Imperio._porcoes("batata") > 0 and rng.randf() < 0.35:
			Imperio._gastar_porcao("batata")
			paga += 7.0
		if rng.randf() < 0.35:
			paga += 6.0
		var nota := clampf(2.2 + capricho / 100.0 * 2.6 + float(u.get("condicao", 100.0)) / 100.0 * 0.6 + rng.randf_range(-0.7, 0.5), 0.5, 5.0)
		r["clientes"] += 1
		r["vendas"] += paga * float((ctx["lugar"] as Dictionary).get("renda", 1.0))
		if nota >= 4.0:
			r["gorjetas"] += paga * rng.randf_range(0.05, 0.15)
		soma_notas += nota
		Jogo.reputacao = clampf(Jogo.reputacao * 0.985 + nota * 0.015, 0.0, 5.0)
	if sem_estoque > 0:
		Imperio._fato(r, "rel_faltou_estoque", "ruim", {"n": sem_estoque})
	if int(demanda) - cabe > 3 and not cozinha.is_empty():
		Imperio._fato(r, "rel_fila", "ruim", {"n": int(demanda) - cabe})
	Jogo.reputacao = clampf(Jogo.reputacao - int(r["perdidos"]) * 0.012, 0.3, 5.0)
	r["vendas"] = snappedf(r["vendas"], 0.5)
	r["gorjetas"] = snappedf(r["gorjetas"], 0.5)
	r["nota"] = soma_notas / maxi(r["clientes"], 1)
	Jogo.dinheiro += float(r["vendas"]) + float(r["gorjetas"])
	Imperio._desperdicio(r, ctx["org"], g.is_empty())
