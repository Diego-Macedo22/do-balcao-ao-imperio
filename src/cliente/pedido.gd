class_name Pedido
extends RefCounted
## Um pedido de cliente: receita do cardápio + "sem X". Sabe se avaliar contra o lanche entregue.

var numero: int = 0
var receita: String = ""
var sem: Array = []
var mais: Array = []  # o que ele pediu a mais: ["carne", "queijo"] = dobra a carne e o queijo
var fritas := false  # quer porção de fritas junto
var bebida := ""  # sabor da bebida que quer junto ("" = sem bebida)
var extra := ""  # salgado/doce/sorvete que quer junto ("" = nenhum; ver Extras)
var pedacos := 0  # pizza: em quantos pedaços ele quer (0 = não disse)
var fala: String = ""
var capricho := 1.0  # anotado no bloquinho: gorjeta um pouco maior (atendimento caprichado)
var responsavel: String = ""  # "", "jogador", "funcionario"
var tamanho := ""  # pizza: "p", "m" ou "g" ("" = a loja não trabalha com tamanhos; ver Embalagens)
var viagem := false  # pra levar: quer embalado, não senta
var delivery := ""  # endereço, quando é pedido de delivery (sem cliente no balcão)
var drive := ""  # cor do carro, quando veio pelo drive-thru (DriveThru)


## com_fritas: a loja tem fritadeira (sem ela, ninguém pede fritas).
## disponiveis: receitas que a loja consegue fazer agora (vazio = o cardápio todo).
static func gerar(ramo_dados: Dictionary, rng: RandomNumberGenerator, dados_clientes: Dictionary,
		com_fritas: bool = true, disponiveis: Array = [], bebidas: Array = [], extras: Array = []) -> Pedido:
	var p := Pedido.new()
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
	if cardapio[p.receita].has("tirar"):  # pratos do mundo: só o que se põe à mão no fim pode ficar de fora
		removiveis = cardapio[p.receita]["tirar"]
	if not removiveis.is_empty() and rng.randf() < float(dados_clientes.get("chance_modificacao", 0.3)):
		p.sem.append(removiveis[rng.randi() % removiveis.size()])
	p.mais = sortear_mais(p.receita, p.sem, ramo_dados, rng)
	# pizza e prato da Estação do Chef vêm só com bebida
	var so_bebida := not aceita_fritas(p.receita, ramo_dados)
	if str(cardapio[p.receita].get("prato", "")) == "pizza":
		p.pedacos = sortear_pedacos(ramo_dados, rng)
	var leva := float(Lousa.carta().get("leva", 1.0))  # preço de amigo: o povo leva mais coisa
	var acomp: Dictionary = ramo_dados.get("acompanhamentos", {}).get("fritas", {})
	if not acomp.is_empty() and com_fritas and not so_bebida and rng.randf() < float(acomp.get("chance", 0.0)) * leva:
		p.fritas = true
	var beb: Dictionary = ramo_dados.get("acompanhamentos", {}).get("bebida", {})
	if not beb.is_empty() and not bebidas.is_empty() and rng.randf() < float(beb.get("chance", 0.0)) * leva:
		p.bebida = str(bebidas[rng.randi() % bebidas.size()])
	var ext: Dictionary = ramo_dados.get("extras", {})
	if not ext.is_empty() and not extras.is_empty() and not so_bebida and rng.randf() < float(ext.get("chance", 0.0)):
		p.extra = str(extras[rng.randi() % extras.size()])
	p.fala = p._montar_fala(rng, dados_clientes)
	return p


# --- "Capricha": carne, queijo, ovo e bacon a mais ------------------------------------------------------

## Só no lanche de pão (nada de pizza, cachorro ou prato), só com o que a loja usa, e nunca além do que para em pé.
static func mais_possiveis(id: String, sem_: Array, ramo_dados: Dictionary) -> Array:
	var cfg: Dictionary = ramo_dados.get("mais", {})
	var r: Dictionary = ramo_dados.get("cardapio", {}).get(id, {})
	if cfg.is_empty() or r.has("prato") or not (r.get("ingredientes", []) as Array).has("pao"):
		return []
	var ja := contar(r["ingredientes"])
	var em_uso := Jogo.ingredientes_em_uso()
	return (cfg["itens"] as Dictionary).keys().filter(func(i):
		return em_uso.has(i) and not sem_.has(i) and int(ja.get(i, 0)) < int(cfg["itens"][i]["max"]) \
			and (int(ja.get(i, 0)) > 0 or not cfg["itens"][i].get("so_se_tem", false)))


static func sortear_mais(id: String, sem_: Array, ramo_dados: Dictionary, rng: RandomNumberGenerator) -> Array:
	var cfg: Dictionary = ramo_dados.get("mais", {})
	if cfg.is_empty() or Jogo.nivel < int(cfg.get("nivel", 3)) or (ramo_dados["cardapio"][id]["ingredientes"] as Array).size() > int(cfg.get("max_receita", 6)):
		return []
	var opcoes := mais_possiveis(id, sem_, ramo_dados)
	if opcoes.is_empty() or rng.randf() >= float(cfg.get("chance", 0.15)):
		return []
	var r: Array = []
	var ja := contar(ramo_dados["cardapio"][id]["ingredientes"])
	for k in (1 if rng.randf() < 0.65 else int(cfg.get("max", 2))):
		var pode := opcoes.filter(func(i): return int(ja.get(i, 0)) + r.count(i) < int(cfg["itens"][i]["max"]))
		if pode.is_empty():
			break
		var total := 0.0
		for i in pode:
			total += float(cfg["itens"][i]["peso"])
		var s := rng.randf() * total
		for i in pode:
			s -= float(cfg["itens"][i]["peso"])
			if s <= 0.0:
				r.append(i)
				break
	return r


## O costume guardado ainda dá pra fazer? (a loja pode ter tirado o ovo do cardápio)
static func mais_que_da(lista: Array, id: String) -> Array:
	var pode := mais_possiveis(id, [], Dados.ramo(Jogo.ramo))
	return lista.filter(func(i): return pode.has(i))


func preco_mais(lanche: Dictionary = {}) -> float:
	var itens: Dictionary = Dados.ramo(Jogo.ramo).get("mais", {}).get("itens", {})
	var falta := {}
	if lanche.has("ingredientes"):  # só cobra o que veio
		var quer := contar(esperado(Dados.ramo(Jogo.ramo)))
		for i in mais:
			falta[i] = maxi(0, int(quer[i]) - (lanche["ingredientes"] as Array).count(i))
	var total := 0.0
	for i in mais:
		if int(falta.get(i, 0)) > 0:
			falta[i] -= 1
			continue
		total += float(itens.get(i, {}).get("preco", 0.0))
	return snappedf(total * Jogo.preco_mult, 0.5)


## "2 carnes e ovo a mais"
func texto_mais() -> String:
	var c := contar(mais)
	return Dados.t("lista_e").join(c.keys().map(func(i): return ("%d× " % c[i] if c[i] > 1 else "") + Dados.nome_ingrediente(i).to_lower()))


## Lanche leva fritas do lado; pizza e prato da Estação do Chef, não.
static func aceita_fritas(id: String, ramo_dados: Dictionary) -> bool:
	var prato := str(ramo_dados.get("cardapio", {}).get(id, {}).get("prato", ""))
	return prato != "pizza" and not (ramo_dados.get("chef", {}).get("passos", {}) as Dictionary).has(prato)


## Em quantos pedaços: 4, 6, 8 ou 12, com peso (ramos.json, pizza.corte.pedidos).
static func sortear_pedacos(ramo_dados: Dictionary, rng: RandomNumberGenerator) -> int:
	var opcoes: Dictionary = ramo_dados.get("pizza", {}).get("corte", {}).get("pedidos", {})
	var total := 0.0
	for n in opcoes:
		total += float(opcoes[n])
	var sorteio := rng.randf() * total
	for n in opcoes:
		sorteio -= float(opcoes[n])
		if sorteio <= 0.0:
			return int(n)
	return 0


## Ingredientes que dão a cara do lanche (sem pão, carne, queijo, massa e molho, que todo mundo tem).
func _marcantes() -> Array:
	var r: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {}).get(receita, {})
	var base := ["pao", "carne", "queijo", "massa", "molho_tomate"]
	return (r.get("ingredientes", []) as Array).filter(func(i): return not base.has(i) and not sem.has(i))


func _montar_fala(rng: RandomNumberGenerator, dados_clientes: Dictionary) -> String:
	if combo():
		var fc: Array = dados_clientes.get("falas_combo", ["Combo {item} com {bebida}!"])
		var t := str(fc[rng.randi() % fc.size()]).format({"item": Dados.nome_receita(receita),
			"bebida": MaquinaBebida.nome(bebida).to_lower()})
		for ing in sem:
			var ms: Array = dados_clientes.get("falas_modificacao", ["Sem {ing}!"])
			t += " " + str(ms[rng.randi() % ms.size()]).format({"ing": Dados.nome_ingrediente(ing).to_lower()})
		t += _fala_mais(rng, dados_clientes)
		return t + _fala_extra(rng, dados_clientes)
	var falas: Array = dados_clientes.get("falas_pedido", ["{item}"])
	var texto := str(falas[rng.randi() % falas.size()]).format({"item": Dados.nome_receita(receita)})
	# do jeito deles (Good Pizza): a partir do dia 2, às vezes o cliente descreve o lanche pelo que vai dentro
	var marcantes := _marcantes()
	if Jogo.dia >= 2 and marcantes.size() >= 1 and rng.randf() < float(dados_clientes.get("chance_descricao", 0.0)):
		var fd: Array = dados_clientes.get("falas_descricao", [])
		if not fd.is_empty():
			var nomes := marcantes.slice(0, 2).map(func(i): return Dados.nome_ingrediente(i).to_lower())
			texto = str(fd[rng.randi() % fd.size()]).format({"ings": Dados.t("lista_e").join(nomes), "ing1": nomes[0],
				"item": Dados.nome_receita(receita)})
	for ing in sem:
		var mods: Array = dados_clientes.get("falas_modificacao", ["Sem {ing}!"])
		texto += " " + str(mods[rng.randi() % mods.size()]).format({"ing": Dados.nome_ingrediente(ing).to_lower()})
	texto += _fala_mais(rng, dados_clientes)
	if pedacos > 0:
		var fp: Array = dados_clientes.get("falas_pedacos", ["Em {n} pedaços."])
		texto += " " + str(fp[rng.randi() % fp.size()]).format({"n": pedacos})
	if fritas:
		var f: Array = dados_clientes.get("falas_fritas", ["E uma fritas!"])
		texto += " " + str(f[rng.randi() % f.size()])
	if bebida != "":
		var b: Array = dados_clientes.get("falas_bebida", ["E um {bebida}!"])
		texto += " " + str(b[rng.randi() % b.size()]).format({"bebida": MaquinaBebida.nome(bebida).to_lower()})
	return texto + _fala_extra(rng, dados_clientes)


func _fala_mais(rng: RandomNumberGenerator, dados_clientes: Dictionary) -> String:
	if mais.is_empty():
		return ""
	var f: Array = dados_clientes.get("falas_mais", ["Com {ings} a mais!"])
	return " " + str(f[rng.randi() % f.size()]).format({"ings": texto_mais()})


func _fala_extra(rng: RandomNumberGenerator, dados_clientes: Dictionary) -> String:
	if extra == "":
		return ""
	var f: Array = dados_clientes.get("falas_extra", ["E {extra}!"])
	return " " + str(f[rng.randi() % f.size()]).format({"extra": Extras.com_artigo(extra)})


## Combo: lanche + fritas + bebida (desconto pequeno, gorjeta maior se vier tudo).
func combo() -> bool:
	return fritas and bebida != ""


## Veio tudo o que o combo pede (fritas e a bebida certa)?
func combo_completo(lanche: Dictionary) -> bool:
	return combo() and str(lanche.get("fritas", "")) != "" and str(lanche.get("bebida", "")) == bebida


func esperado(ramo_dados: Dictionary) -> Array:
	var lista: Array = []
	for ing in ramo_dados["cardapio"][receita]["ingredientes"]:
		if not sem.has(ing):
			lista.append(ing)
	return lista + mais


## Texto curto para ticket: "X-Salada s/ tomate"
func resumo() -> String:
	var texto := Dados.nome_receita(receita)
	if combo():
		texto = Dados.t("pedido_combo") + " " + texto
	for ing in sem:
		texto += " " + Dados.t("pedido_sem", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if not mais.is_empty():
		texto += " " + Dados.t("pedido_mais", {"ings": texto_mais()})
	if pedacos > 0:
		texto += " " + Dados.t("pedido_pedacos", {"n": pedacos})
	if fritas:
		texto += " " + Dados.t("pedido_com_fritas")
	if bebida != "":
		texto += " " + Dados.t("pedido_com_bebida", {"bebida": MaquinaBebida.nome(bebida).to_lower()})
	if extra != "":
		texto += " + " + Extras.nome(extra).to_lower()
	if tamanho != "":
		texto += " " + Embalagens.letra(tamanho)
	if viagem:
		texto += " · " + Dados.t("emb_viagem").to_lower()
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
	var gravidade := {"": 0, "ponto": 1, "morna": 2, "cru": 3, "queimado": 3}
	for ponto in lanche.get("pontos_carne", []):
		if int(gravidade.get(ponto, 3)) > int(gravidade.get(pior_carne, 0)):
			pior_carne = ponto
	if pior_carne == "cru" or pior_carne == "queimado":
		nota -= 2.0
	elif pior_carne == "morna":
		nota -= 0.75  # ficou tempo demais na estufa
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
			nota -= 2.0 if rigoroso else 1.5
		elif veio_extra != extra:
			erros += 1
			nota -= 1.0
	# pizza: queimada amarga a nota; o corte vale pelo número e pela regularidade dos pedaços
	var corte := {}
	var ponto_pizza := ""
	if str(lanche.get("prato", "")) == "pizza":
		var cfg: Dictionary = ramo_dados.get("pizza", {})
		ponto_pizza = str(lanche.get("ponto", "pronto"))
		if ponto_pizza == "queimado":
			nota -= float(cfg.get("nota_queimada", 2.5))
		elif ponto_pizza == "cru":
			nota -= 3.0
		corte = CortePizza.avaliar(lanche, pedacos)
		nota -= CortePizza.desconto(corte)
	# minigame de mira: ingrediente que caiu torto
	var miras: Array = lanche.get("mira", [])
	nota -= Mira.penalidade_nota(miras)
	var pacote := Embalagens.avaliar(self, lanche)
	nota -= float(pacote["perde"])
	return {"nota": clampf(nota, 0.0, 5.0), "erros": erros, "carne": pior_carne, "ponto_pizza": ponto_pizza, "fritas": veio_fritas,
		"bebida": veio_bebida, "extra": veio_extra, "combo": combo_completo(lanche), "mira": miras, "corte": corte,
		"pacote": pacote}


## Preço do pedido: a receita mais fritas e bebida, se pediu e vieram (a bebida só no sabor certo).
## Combo completo leva o desconto.
func preco(lanche: Dictionary, ramo_dados: Dictionary) -> float:
	var total := Embalagens.preco(self, lanche, Jogo.preco_receita(receita)) + preco_mais(lanche)
	if fritas and str(lanche.get("fritas", "")) != "":
		total += float(ramo_dados.get("acompanhamentos", {}).get("fritas", {}).get("preco", 0.0))
	if bebida != "" and str(lanche.get("bebida", "")) == bebida:
		var beb: Dictionary = ramo_dados.get("acompanhamentos", {}).get("bebida", {})
		total += Bebidas.preco(bebida, float(beb.get("preco", 0.0)))
	if extra != "" and str(lanche.get("extra", "")) == extra:
		total += Extras.preco(extra)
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



## Nota por etapa (como o Papa Louie): espera, ponto (carne/pizza) e montagem, de 0 a 5 estrelas.
static func etapas(avaliacao: Dictionary) -> Dictionary:
	var espera := clampf(float(avaliacao.get("espera", 1.0)), 0.0, 1.0) * 5.0
	var ponto := 5.0
	var pp := str(avaliacao.get("ponto_pizza", ""))
	if pp != "":
		ponto = {"pronto": 5.0, "cru": 1.0, "queimado": 1.5}.get(pp, 4.0)
	else:
		var c := str(avaliacao.get("carne", "ponto"))
		ponto = {"ponto": 5.0, "": 5.0, "morna": 3.5, "mal_passada": 3.0, "cru": 1.0, "queimada": 1.0, "queimado": 1.0}.get(c, 3.0)
	var montagem := clampf(5.0 - float(avaliacao.get("erros", 0)) * 1.5 - Mira.estrelas_perdidas(avaliacao.get("mira", []))
		- CortePizza.estrelas_perdidas(avaliacao.get("corte", {}))
		- float(avaliacao.get("pacote", {}).get("perde", 0.0)), 0.0, 5.0)
	return {"espera": snappedf(espera, 0.5), "ponto": ponto, "montagem": snappedf(montagem, 0.5)}


## "★★★★☆" com meia estrela arredondada pra cima.
static func estrelas(n: float) -> String:
	var cheias := int(round(n))
	return "★".repeat(cheias) + "☆".repeat(5 - cheias)
