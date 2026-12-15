class_name Pedido
extends RefCounted
## Um pedido de cliente: receita do cardápio + "sem X". Sabe se avaliar contra o lanche entregue.

var numero: int = 0
var receita: String = ""  # "" = pedido de prato de cozinha (o prato fica em `extra`, sem lanche)
var sem: Array = []
var fritas := false  # quer porção de fritas junto
var bebida := ""  # sabor da bebida que quer junto ("" = sem bebida)
var extra := ""  # salgado/doce/sorvete que quer junto ("" = nenhum; ver Extras)
var fala: String = ""
var capricho := 1.0  # anotado no bloquinho: gorjeta um pouco maior (atendimento caprichado)
var responsavel: String = ""  # "", "jogador", "funcionario"


## com_fritas: a loja tem fritadeira (sem ela, ninguém pede fritas).
## disponiveis: receitas que a loja consegue fazer agora (vazio = o cardápio todo).
## extras: o que as estações servem; os pratos de cozinha entre eles viram pedido principal
## (chance_prato de data/cozinhas.json), os outros vão junto do lanche.
static func gerar(ramo_dados: Dictionary, rng: RandomNumberGenerator, dados_clientes: Dictionary,
		com_fritas: bool = true, disponiveis: Array = [], bebidas: Array = [], extras: Array = []) -> Pedido:
	var p := Pedido.new()
	var pratos := extras.filter(Extras.eh_prato)
	var lados := extras.filter(func(id): return not Extras.eh_prato(id))
	if not pratos.is_empty() and rng.randf() < float(Dados.cozinhas.get("chance_prato", 0.4)):
		p.extra = str(pratos[rng.randi() % pratos.size()])
		var bb: Dictionary = ramo_dados.get("acompanhamentos", {}).get("bebida", {})
		if not bb.is_empty() and not bebidas.is_empty() and rng.randf() < float(bb.get("chance", 0.0)):
			p.bebida = str(bebidas[rng.randi() % bebidas.size()])
		p.fala = p._montar_fala(rng, dados_clientes)
		return p
	extras = lados
	var cardapio: Dictionary = ramo_dados.get("cardapio", {})
	if not disponiveis.is_empty():
		var so: Dictionary = {}
		for id in cardapio:
			if disponiveis.has(id):
				so[id] = cardapio[id]
		cardapio = so
	# sorteio com peso
	var total := 0.0
	for id in cardapio:
		total += float(cardapio[id].get("peso", 1))
	var sorteio := rng.randf() * total
	for id in cardapio:
		sorteio -= float(cardapio[id].get("peso", 1))
		if sorteio <= 0.0:
			p.receita = id
			break
	if p.receita == "":
		p.receita = cardapio.keys()[0]
	# modificação "sem X"
	var fixos: Array = ramo_dados.get("ingredientes_fixos", [])
	var removiveis: Array = []
	for ing in cardapio[p.receita]["ingredientes"]:
		if not fixos.has(ing):
			removiveis.append(ing)
	if not removiveis.is_empty() and rng.randf() < float(dados_clientes.get("chance_modificacao", 0.3)):
		p.sem.append(removiveis[rng.randi() % removiveis.size()])
	var acomp: Dictionary = ramo_dados.get("acompanhamentos", {}).get("fritas", {})
	if not acomp.is_empty() and com_fritas and rng.randf() < float(acomp.get("chance", 0.0)):
		p.fritas = true
	var beb: Dictionary = ramo_dados.get("acompanhamentos", {}).get("bebida", {})
	if not beb.is_empty() and not bebidas.is_empty() and rng.randf() < float(beb.get("chance", 0.0)):
		p.bebida = str(bebidas[rng.randi() % bebidas.size()])
	var ext: Dictionary = ramo_dados.get("extras", {})
	if not ext.is_empty() and not extras.is_empty() and rng.randf() < float(ext.get("chance", 0.0)):
		p.extra = str(extras[rng.randi() % extras.size()])
	p.fala = p._montar_fala(rng, dados_clientes)
	return p


func _montar_fala(rng: RandomNumberGenerator, dados_clientes: Dictionary) -> String:
	if eh_prato():
		var fp: Array = dados_clientes.get("falas_prato", ["Me vê {prato}!"])
		var tp := str(fp[rng.randi() % fp.size()]).format({"prato": Extras.com_artigo(extra)})
		if bebida != "":
			var bp: Array = dados_clientes.get("falas_bebida", ["E um {bebida}!"])
			tp += " " + str(bp[rng.randi() % bp.size()]).format({"bebida": MaquinaBebida.nome(bebida).to_lower()})
		return tp
	if combo():
		var fc: Array = dados_clientes.get("falas_combo", ["Combo {item} com {bebida}!"])
		var t := str(fc[rng.randi() % fc.size()]).format({"item": Dados.nome_receita(receita),
			"bebida": MaquinaBebida.nome(bebida).to_lower()})
		for ing in sem:
			var ms: Array = dados_clientes.get("falas_modificacao", ["Sem {ing}!"])
			t += " " + str(ms[rng.randi() % ms.size()]).format({"ing": Dados.nome_ingrediente(ing).to_lower()})
		return t + _fala_extra(rng, dados_clientes)
	var falas: Array = dados_clientes.get("falas_pedido", ["{item}"])
	var texto := str(falas[rng.randi() % falas.size()]).format({"item": Dados.nome_receita(receita)})
	for ing in sem:
		var mods: Array = dados_clientes.get("falas_modificacao", ["Sem {ing}!"])
		texto += " " + str(mods[rng.randi() % mods.size()]).format({"ing": Dados.nome_ingrediente(ing).to_lower()})
	if fritas:
		var f: Array = dados_clientes.get("falas_fritas", ["E uma fritas!"])
		texto += " " + str(f[rng.randi() % f.size()])
	if bebida != "":
		var b: Array = dados_clientes.get("falas_bebida", ["E um {bebida}!"])
		texto += " " + str(b[rng.randi() % b.size()]).format({"bebida": MaquinaBebida.nome(bebida).to_lower()})
	return texto + _fala_extra(rng, dados_clientes)


func _fala_extra(rng: RandomNumberGenerator, dados_clientes: Dictionary) -> String:
	if extra == "":
		return ""
	var f: Array = dados_clientes.get("falas_extra", ["E {extra}!"])
	return " " + str(f[rng.randi() % f.size()]).format({"extra": Extras.com_artigo(extra)})


## Pedido de prato de cozinha (feijoada, pizza...): sem lanche, o prato fica em `extra`.
func eh_prato() -> bool:
	return receita == "" and extra != ""


## Combo: lanche + fritas + bebida (desconto pequeno, gorjeta maior se vier tudo).
func combo() -> bool:
	return fritas and bebida != ""


## Veio tudo o que o combo pede (fritas e a bebida certa)?
func combo_completo(lanche: Dictionary) -> bool:
	return combo() and str(lanche.get("fritas", "")) != "" and str(lanche.get("bebida", "")) == bebida


func esperado(ramo_dados: Dictionary) -> Array:
	var lista: Array = []
	if receita == "":
		return lista  # prato de cozinha: nada de lanche
	for ing in ramo_dados["cardapio"][receita]["ingredientes"]:
		if not sem.has(ing):
			lista.append(ing)
	return lista


## Texto curto para ticket: "X-Salada s/ tomate"
func resumo() -> String:
	if eh_prato():
		var tp := Extras.nome(extra)
		if bebida != "":
			tp += " " + Dados.t("pedido_com_bebida", {"bebida": MaquinaBebida.nome(bebida).to_lower()})
		return tp
	var texto := Dados.nome_receita(receita)
	if combo():
		texto = Dados.t("pedido_combo") + " " + texto
	for ing in sem:
		texto += " s/ " + Dados.nome_ingrediente(ing).to_lower()
	if fritas:
		texto += " " + Dados.t("pedido_com_fritas")
	if bebida != "":
		texto += " " + Dados.t("pedido_com_bebida", {"bebida": MaquinaBebida.nome(bebida).to_lower()})
	if extra != "":
		texto += " + " + Extras.nome(extra).to_lower()
	return texto


static func contar(lista: Array) -> Dictionary:
	var c := {}
	for item in lista:
		c[item] = int(c.get(item, 0)) + 1
	return c


## lanche = {"ingredientes": [...], "pontos_carne": ["cru"|"ponto"|"queimado", ...], "fritas": ""|ponto}
## Devolve {"nota": 0..5, "erros": int, "carne": "ponto"|"cru"|"queimado"|"", "fritas": ""|ponto}
## Fritas: faltar quando pediu conta como erro; vir sem pedir não tira nota (só não é cobrada).
func avaliar(lanche: Dictionary, ramo_dados: Dictionary, rigoroso: bool = false) -> Dictionary:
	var quer := Pedido.contar(esperado(ramo_dados))
	var veio := Pedido.contar(lanche.get("ingredientes", []))
	var erros := 0
	var chaves := quer.keys()
	for k in veio:
		if not chaves.has(k):
			chaves.append(k)
	for k in chaves:
		erros += absi(int(quer.get(k, 0)) - int(veio.get(k, 0)))
	var nota := 5.0 - erros * (2.0 if rigoroso else 1.5)
	var pior_carne := ""
	for ponto in lanche.get("pontos_carne", []):
		if ponto != "ponto":
			pior_carne = ponto
		elif pior_carne == "":
			pior_carne = "ponto"
	if pior_carne == "cru" or pior_carne == "queimado":
		nota -= 2.0
	# montagem de perto: lanche torto perde até 1,5 (capricho 0..1; sem a chave = feito por funcionário, ok)
	var cap := float(lanche.get("capricho", 1.0))
	if receita != "" and cap < 0.8:
		nota -= minf((0.8 - cap) * 2.5, 1.5)
	var veio_fritas := str(lanche.get("fritas", ""))
	if fritas:
		if veio_fritas == "":
			erros += 1
			nota -= 2.0 if rigoroso else 1.5
		elif veio_fritas != "ponto":
			nota -= 1.0
	# bebida: faltar é erro como as fritas; sabor trocado também (cobra menos); vir sem pedir não conta
	var veio_bebida := str(lanche.get("bebida", ""))
	if bebida != "":
		if veio_bebida == "":
			erros += 1
			nota -= 2.0 if rigoroso else 1.5
		elif veio_bebida != bebida:
			erros += 1
			nota -= 1.0
	# extra (salgado/doce/sorvete): igual à bebida
	var veio_extra := str(lanche.get("extra", ""))
	if extra != "":
		if veio_extra == "":
			erros += 1
			nota -= 5.0 if eh_prato() else (2.0 if rigoroso else 1.5)  # sem o prato não tem pedido
		elif veio_extra != extra:
			erros += 1
			nota -= 3.0 if eh_prato() else 1.0  # prato trocado é bem pior que doce trocado
		elif eh_prato():
			# como foi preparado: ponto do forno/panela, ingrediente errado ou faltando, montagem torta
			var info: Dictionary = lanche.get("extra_info", {})
			var ponto_p := str(info.get("ponto", "ponto"))
			if ponto_p == "cru" or ponto_p == "queimado":
				nota -= 2.0
			var erros_p := int(info.get("erros", 0))
			erros += erros_p
			nota -= erros_p * (1.5 if rigoroso else 1.0)
			var cap_p := float(info.get("capricho", 1.0))
			if cap_p < 0.7:
				nota -= minf((0.7 - cap_p) * 2.0, 1.0)
	return {"nota": clampf(nota, 0.0, 5.0), "erros": erros, "carne": pior_carne, "fritas": veio_fritas, "capricho": cap,
		"bebida": veio_bebida, "extra": veio_extra, "combo": combo_completo(lanche)}


## Preço do pedido: a receita mais fritas e bebida, se pediu e vieram (a bebida só no sabor certo).
## Combo completo leva o desconto.
func preco(lanche: Dictionary, ramo_dados: Dictionary) -> float:
	var total := Jogo.preco_receita(receita)
	if fritas and str(lanche.get("fritas", "")) != "":
		total += float(ramo_dados.get("acompanhamentos", {}).get("fritas", {}).get("preco", 0.0))
	if bebida != "" and str(lanche.get("bebida", "")) == bebida:
		var beb: Dictionary = ramo_dados.get("acompanhamentos", {}).get("bebida", {})
		total += float(beb.get("precos", {}).get(bebida, beb.get("preco", 0.0)))
	if extra != "" and str(lanche.get("extra", "")) == extra:
		# prato principal segue o preço do cardápio (preco_mult), como o lanche
		total += snappedf(Extras.preco(extra) * Jogo.preco_mult, 0.5) if eh_prato() else Extras.preco(extra)
	if combo_completo(lanche):
		total = snappedf(total * (1.0 - float(ramo_dados.get("acompanhamentos", {}).get("combo", {}).get("desconto", 0.0))), 0.5)
	return total


## Nota final do atendimento: 75% o lanche, 25% a espera (espera 1 = dentro da paciência, 0 = demorou demais).
static func nota_final(nota: float, espera: float) -> float:
	return clampf(nota * 0.75 + 5.0 * 0.25 * clampf(espera, 0.0, 1.0), 0.0, 5.0)


## Quanto o cliente paga. Lanche ruim demais (nota < 1.5) = não paga. A gorjeta sai da nota final
## (lanche + espera) e encolhe mais ainda com a demora.
static func calcular_pagamento(preco: float, nota: float, espera: float, gorjeta_mult: float) -> Dictionary:
	if nota < 1.5:
		return {"paga": false, "valor": 0.0, "gorjeta": 0.0}
	var final := nota_final(nota, espera)
	var gorjeta := 0.0
	if final > 3.5:
		gorjeta = preco * 0.25 * ((final - 3.0) / 2.0) * gorjeta_mult * (0.5 + 0.5 * clampf(espera, 0.0, 1.0))
	return {"paga": true, "valor": preco, "gorjeta": snappedf(gorjeta, 0.5)}
