class_name Pedido
extends RefCounted
## Um pedido de cliente: receita do cardápio + "sem X". Sabe se avaliar contra o lanche entregue.

var numero: int = 0
var receita: String = ""
var sem: Array = []
var fritas := false  # quer porção de fritas junto
var fala: String = ""
var responsavel: String = ""  # "", "jogador", "funcionario"


## com_fritas: a loja tem fritadeira (sem ela, ninguém pede fritas).
## disponiveis: receitas que a loja consegue fazer agora (vazio = o cardápio todo).
static func gerar(ramo_dados: Dictionary, rng: RandomNumberGenerator, dados_clientes: Dictionary,
		com_fritas: bool = true, disponiveis: Array = []) -> Pedido:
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
	if not removiveis.is_empty() and rng.randf() < float(dados_clientes.get("chance_modificacao", 0.3)):
		p.sem.append(removiveis[rng.randi() % removiveis.size()])
	var acomp: Dictionary = ramo_dados.get("acompanhamentos", {}).get("fritas", {})
	if not acomp.is_empty() and com_fritas and rng.randf() < float(acomp.get("chance", 0.0)):
		p.fritas = true
	p.fala = p._montar_fala(rng, dados_clientes)
	return p


func _montar_fala(rng: RandomNumberGenerator, dados_clientes: Dictionary) -> String:
	var falas: Array = dados_clientes.get("falas_pedido", ["{item}"])
	var texto := str(falas[rng.randi() % falas.size()]).format({"item": Dados.nome_receita(receita)})
	for ing in sem:
		var mods: Array = dados_clientes.get("falas_modificacao", ["Sem {ing}!"])
		texto += " " + str(mods[rng.randi() % mods.size()]).format({"ing": Dados.nome_ingrediente(ing).to_lower()})
	if fritas:
		var f: Array = dados_clientes.get("falas_fritas", ["E uma fritas!"])
		texto += " " + str(f[rng.randi() % f.size()])
	return texto


func esperado(ramo_dados: Dictionary) -> Array:
	var lista: Array = []
	for ing in ramo_dados["cardapio"][receita]["ingredientes"]:
		if not sem.has(ing):
			lista.append(ing)
	return lista


## Texto curto para ticket: "X-Salada s/ tomate"
func resumo() -> String:
	var texto := Dados.nome_receita(receita)
	for ing in sem:
		texto += " s/ " + Dados.nome_ingrediente(ing).to_lower()
	if fritas:
		texto += " " + Dados.t("pedido_com_fritas")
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
	var veio_fritas := str(lanche.get("fritas", ""))
	if fritas:
		if veio_fritas == "":
			erros += 1
			nota -= 2.0 if rigoroso else 1.5
		elif veio_fritas != "ponto":
			nota -= 1.0
	return {"nota": clampf(nota, 0.0, 5.0), "erros": erros, "carne": pior_carne, "fritas": veio_fritas}


## Preço do pedido: a receita mais as fritas, se pediu e vieram.
func preco(lanche: Dictionary, ramo_dados: Dictionary) -> float:
	var total := Jogo.preco_receita(receita)
	if fritas and str(lanche.get("fritas", "")) != "":
		total += float(ramo_dados.get("acompanhamentos", {}).get("fritas", {}).get("preco", 0.0))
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
