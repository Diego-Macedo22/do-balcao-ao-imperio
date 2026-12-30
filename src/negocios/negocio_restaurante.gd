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
## sem fogo, e com chapa sobrando cada um espera menos. {faz, serve, cabe, metades (cabe de manhã e de tarde), descoberto, sem_fogo}
func capacidade_do_dia(cozinha: Array, salao: Array, gerente: Dictionary, layout: Dictionary) -> Dictionary:
	var frentes := super.limite_cargo("cozinheiro", layout) + Operacao.frentes_a_mais(Operacao.a_mais(layout, ramo))
	var r := {"faz": 0.0, "serve": 0.0, "cabe": 0.0, "descoberto": "", "sem_fogo": false, "metades": []}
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
		(r["metades"] as Array).append(minf(faz, serve))
		if not cozinha.is_empty() and gente == 0:
			r["descoberto"] = metade
	return r


func _cozinha() -> Array:
	return Jogo.funcionarios.filter(func(f): return str(f["funcao"]) == "cozinheiro")


func _salao() -> Array:
	return Jogo.funcionarios.filter(func(f): return str(f["funcao"]) in ["atendente", "garcom"])


## Fregueses que a casa aguenta no dia todo: a equipe, até os lugares do prédio e as cadeiras que puseram a mais.
func _cabe(ctx: Dictionary, conta: Dictionary) -> float:
	var lugares := float(Imperio.porte(str(ctx["u"]["porte"])).get("lugares", 30)) \
		+ Operacao.cfg("fregueses_por_lugar", 1.5) * int(Operacao.a_mais(Jogo.layout, ramo).get("lugares", 0))
	return minf(float(conta["cabe"]) * float(ctx["plano"]["efic"]), lugares)


func abrir_dia(ctx: Dictionary) -> void:
	var r: Dictionary = ctx["r"]
	var g: Dictionary = ctx["gerente"]
	var cozinha := _cozinha()
	# --- quanta gente vem e quanta a casa aguenta
	var demanda := Imperio.demanda_do_dia(ctx)
	var efic := Imperio.eficiencia_do_dia(ctx)
	(ctx["plano"] as Dictionary).merge({"demanda": demanda, "efic": efic, "sem_estoque": 0, "fila": 0}, true)
	var conta := capacidade_do_dia(cozinha, _salao(), g, Jogo.layout)
	var faz: float = conta["faz"]
	var serve: float = conta["serve"]
	var cabe := int(_cabe(ctx, conta))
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
		Imperio._repor(Imperio._receitas_da_casa(), mini(cabe, int(demanda)), ctx["ordens"], r, ctx["adm"], ctx["rng"])


## Cada cliente pede um prato de verdade, com o estoque de verdade.
func servir(ctx: Dictionary, de: float, ate: float) -> void:
	var u: Dictionary = ctx["u"]
	var r: Dictionary = ctx["r"]
	var plano: Dictionary = ctx["plano"]
	var rng: RandomNumberGenerator = ctx["rng"]
	var receitas := Imperio._receitas_da_casa()
	var cozinha := _cozinha()
	var salao := _salao()
	var conta := capacidade_do_dia(cozinha, salao, ctx["gerente"], Jogo.layout)
	var no_dia := _cabe(ctx, conta)
	var cabe := int(no_dia * _parte(conta["metades"], ate)) - int(no_dia * _parte(conta["metades"], de))
	if cabe > 0:
		cabe += int(ctx.get("pendentes", 0))  # quem já estava na loja não disputa lugar
	var vem := _quantos(ctx, float(plano["demanda"]), de, ate)
	var capricho := 0.0
	for f in cozinha + salao:
		capricho += Carreira.nota(f) / maxf(cozinha.size() + salao.size(), 1)
	var cardapio: Dictionary = Dados.ramo(ramo).get("cardapio", {})
	var sabores := Bebidas.do_layout(Jogo.layout if not Jogo.layout.is_empty() else Dados.layout_inicial(ramo))
	Bebidas.liberar(sabores)
	var clientes := 0
	var perdidos := 0
	var vendas := 0.0
	var gorjetas := 0.0
	var soma_notas := 0.0
	for n in vem:
		if n >= cabe:
			perdidos += 1
			continue
		var da_pra := receitas.filter(func(x): return Imperio._tem_tudo(cardapio[x]["ingredientes"]))
		if da_pra.is_empty():
			plano["sem_estoque"] = int(plano["sem_estoque"]) + 1
			perdidos += 1
			continue
		var prato := Imperio._sortear_prato(da_pra, cardapio, rng)
		Progressao.serviu(prato, false)
		for ing in cardapio[prato]["ingredientes"]:
			Imperio._gastar_porcao(ing)
		var paga := Jogo.preco_receita(prato)
		if Imperio._porcoes("batata") > 0 and rng.randf() < 0.35:
			Imperio._gastar_porcao("batata")
			paga += 7.0
		paga += _bebida_do_dia(rng, sabores)
		var nota := clampf(2.2 + capricho / 100.0 * 2.6 + float(u.get("condicao", 100.0)) / 100.0 * 0.6 + rng.randf_range(-0.7, 0.5), 0.5, 5.0)
		clientes += 1
		vendas += paga * float((ctx["lugar"] as Dictionary).get("renda", 1.0))
		if nota >= 4.0:
			gorjetas += paga * rng.randf_range(0.05, 0.15)
		soma_notas += nota
		Jogo.reputacao = clampf(Jogo.reputacao * 0.985 + nota * 0.015, 0.0, 5.0)
	plano["fila"] = int(plano["fila"]) + maxi(vem - cabe, 0)
	Jogo.reputacao = clampf(Jogo.reputacao - perdidos * 0.012, 0.3, 5.0)
	vendas = snappedf(vendas, 0.5)
	gorjetas = snappedf(gorjetas, 0.5)
	r["clientes"] = int(r["clientes"]) + clientes
	r["perdidos"] = int(r["perdidos"]) + perdidos
	r["vendas"] = float(r["vendas"]) + vendas
	r["gorjetas"] = float(r["gorjetas"]) + gorjetas
	r["soma_notas"] = float(r["soma_notas"]) + soma_notas
	Jogo.dinheiro += vendas + gorjetas


## Quem pede bebida gasta copo e dose de verdade; sem máquina ou sem estoque, a casa não vende. Devolve o que pagou.
func _bebida_do_dia(rng: RandomNumberGenerator, sabores: Array) -> float:
	var chance := float(Dados.ramo(ramo).get("acompanhamentos", {}).get("bebida", {}).get("chance", 0.5)) * 0.7
	if sabores.is_empty() or rng.randf() >= chance:
		return 0.0
	var da_pra := sabores.filter(Bebidas.tem_guardado)
	if da_pra.is_empty():
		return 0.0
	var qual: String = da_pra[rng.randi() % da_pra.size()]
	for ing in Bebidas.gasta(qual):
		Imperio._gastar_porcao(ing)
	return Bebidas.preco(qual)


func resumir(ctx: Dictionary) -> void:
	var plano: Dictionary = ctx["plano"]
	if int(plano["sem_estoque"]) > 0:
		Imperio._fato(ctx["r"], "rel_faltou_estoque", "ruim", {"n": int(plano["sem_estoque"])})
	if int(plano["fila"]) > 3 and not _cozinha().is_empty():
		Imperio._fato(ctx["r"], "rel_fila", "ruim", {"n": int(plano["fila"])})
	plano["sem_estoque"] = 0
	plano["fila"] = 0


func encerrar_dia(ctx: Dictionary) -> void:
	super(ctx)
	Imperio._desperdicio(ctx["r"], ctx["org"], (ctx["gerente"] as Dictionary).is_empty())
