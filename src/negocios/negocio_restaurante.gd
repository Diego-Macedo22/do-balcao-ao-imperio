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
	var faz := Imperio._capacidade(cozinha, Imperio._sim("cozinheiro_base", 9), Imperio._sim("cozinheiro_por_nota", 0.26))
	var serve := Imperio._capacidade(salao, Imperio._sim("salao_base", 10), Imperio._sim("salao_por_nota", 0.26)) \
		+ (Imperio._sim("gerente_atende", 7) if not g.is_empty() else 0.0)
	var cabe := int(minf(minf(faz, serve) * efic, float(Imperio.porte(str(u["porte"])).get("lugares", 30))))
	if cozinha.is_empty():
		Imperio._fato(r, "rel_sem_cozinheiro", "ruim")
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
		var conta := Jogo.preco_receita(prato)
		if Imperio._porcoes("batata") > 0 and rng.randf() < 0.35:
			Imperio._gastar_porcao("batata")
			conta += 7.0
		if rng.randf() < 0.35:
			conta += 6.0
		var nota := clampf(2.2 + capricho / 100.0 * 2.6 + float(u.get("condicao", 100.0)) / 100.0 * 0.6 + rng.randf_range(-0.7, 0.5), 0.5, 5.0)
		r["clientes"] += 1
		r["vendas"] += conta * float((ctx["lugar"] as Dictionary).get("renda", 1.0))
		if nota >= 4.0:
			r["gorjetas"] += conta * rng.randf_range(0.05, 0.15)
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
