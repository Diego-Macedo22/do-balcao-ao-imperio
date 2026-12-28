class_name Fornecedores
extends RefCounted
## De onde vem a mercadoria: cada fornecedor trabalha com umas marcas, tem prazo, frete, pedido mínimo e o quanto aceita baixar.
## Comprar sempre do mesmo vira parceria (até 5 estrelas), que dá desconto fixo. Pechinchar vale pro próximo pedido.
## Pedido chega em caixas na calçada no dia marcado; na loja sem o jogador, a equipe guarda sozinha.

const PONTOS_ESTRELA := 900.0  # R$ em compras por estrela
const DESCONTO_ESTRELA := 0.015
const POR_CAIXA := 24  # volume de uma caixa


static func todos() -> Dictionary:
	return Mercadoria.dados().get("fornecedores", {})


static func de(id: String) -> Dictionary:
	return todos().get(id, {})


static func liberado(id: String) -> bool:
	return Jogo.nivel_aqui() >= nivel(id)


static func nivel(id: String) -> int:
	return Progressao.nivel_pedido("fornecedores_" + Jogo.ramo, id, int(de(id).get("nivel", 1)), Progressao.antes_no_ramo(Jogo.ramo))


static func vende(id: String, prod: String) -> bool:
	return (de(id).get("marcas", []) as Array).has(str(Mercadoria.produto(prod).get("marca", "")))


static func estrelas(id: String) -> int:
	return clampi(int(float(Mercadoria.estado()["parceria"].get(id, 0.0)) / PONTOS_ESTRELA), 0, 5)


static func preco(id: String, prod: String) -> float:
	return float(Mercadoria.produto(prod).get("custo", 0)) * float(de(id).get("mult", 1.0)) * (1.0 - DESCONTO_ESTRELA * estrelas(id) - desconto(id)) * Projetos.mult_compra()


# --- Pechincha ------------------------------------------------------------------------------------

static func desconto(id: String) -> float:
	var n: Dictionary = Mercadoria.estado().get("pechincha", {}).get(id, {})
	return float(n.get("desc", 0.0)) if int(n.get("dia", -1)) == Jogo.dia else 0.0


static func ja_pechinchou(id: String) -> bool:
	return int((Mercadoria.estado().get("pechincha", {}).get(id, {}) as Dictionary).get("dia", -1)) == Jogo.dia


## Uma tentativa por dia. Pedir muito além do que ele aceita azeda: sai sem desconto. Devolve o que conseguiu (0 = recusou).
static func pechinchar(id: String, pedido: float, rng: RandomNumberGenerator) -> float:
	if ja_pechinchou(id):
		return desconto(id)
	var teto := float(de(id).get("pechincha", 0.05)) * (0.7 + 0.08 * estrelas(id)) * rng.randf_range(0.75, 1.25)
	var levou := pedido if pedido <= teto else (teto * 0.6 if pedido <= teto * 1.5 else 0.0)
	var p: Dictionary = Mercadoria.estado().get("pechincha", {})
	p[id] = {"dia": Jogo.dia, "desc": snappedf(levou, 0.005)}
	Mercadoria.estado()["pechincha"] = p
	return float(p[id]["desc"])


# --- Pedido ---------------------------------------------------------------------------------------

static func subtotal(id: String, itens: Dictionary) -> float:
	var v := 0.0
	for k: String in itens:
		v += preco(id, Mercadoria.abrir(k)[0]) * int(itens[k])
	return snappedf(v, 0.01)


static func conta(id: String, itens: Dictionary) -> float:
	return subtotal(id, itens) + float(de(id).get("frete", 0))


## "" se dá; senão a chave do motivo (forn_nivel, forn_vazio, forn_minimo, forn_espaco, forn_dinheiro).
static func motivo(id: String, itens: Dictionary) -> String:
	if not liberado(id):
		return "forn_nivel"
	if itens.is_empty():
		return "forn_vazio"
	if subtotal(id, itens) < float(de(id).get("minimo", 0)):
		return "forn_minimo"
	if Mercadoria.ocupado() + _vindo() + Mercadoria.volume(itens) > Mercadoria.capacidade():
		return "forn_espaco"
	return "forn_dinheiro" if Jogo.dinheiro < conta(id, itens) else ""


static func _vindo() -> int:
	var v := 0
	for lista in [Mercadoria.estado()["pedidos"], Mercadoria.estado()["caixas"]]:
		for p: Dictionary in lista:
			v += Mercadoria.volume(p["itens"])
	return v


static func pedir(id: String, itens: Dictionary) -> bool:
	if motivo(id, itens) != "":
		return false
	var valor := conta(id, itens)
	if not Jogo.gastar(valor, "compras"):
		return false
	var m := Mercadoria.estado()
	for k: String in itens:
		var p: String = Mercadoria.abrir(k)[0]
		var tem := Mercadoria.total(p)
		var novo := preco(id, p)
		m["custo"][p] = snappedf((Mercadoria.custo(p) * tem + novo * int(itens[k])) / float(tem + int(itens[k])), 0.01)
	m["parceria"][id] = float(m["parceria"].get(id, 0.0)) + valor
	if Jogo.extra("preparo").get("abrindo", false):  # montando a primeira loja: o caminhão está na porta e a equipe dele arruma
		for k: String in itens:
			Mercadoria.por(k, int(itens[k]))
		Mercadoria.organizar()  # cada vaga ganha o seu produto; encher a prateleira é o passo seguinte dos primeiros passos
		if not Jogo.tutorial_feito and bool(Dados.cfg("tutorial", true)):
			Mercadoria.descer_da_vitrine()
			return true
		Mercadoria.repor_tudo()
		return true
	(m["pedidos"] as Array).append({"forn": id, "dia": Jogo.dia + int(de(id).get("prazo", 1)), "itens": itens.duplicate(), "total": valor})
	Progressao.ganhar("pedido_fornecedor", 1, "", Progressao.xp_do_pedido(valor))
	return true


## Os pedidos que chegam até hoje viram caixas (nas `caixas` da loja). Devolve as caixas novas.
static func chegar() -> Array:
	var m := Mercadoria.estado()
	var novas: Array = []
	for p: Dictionary in (m["pedidos"] as Array).duplicate():
		if int(p["dia"]) > Jogo.dia:
			continue
		m["pedidos"].erase(p)
		var cx := {}
		for k: String in p["itens"]:
			for n in int(p["itens"][k]):
				if Mercadoria.volume(cx) >= POR_CAIXA:
					novas.append(_caixa(cx, str(p["forn"])))
					cx = {}
				cx[k] = int(cx.get(k, 0)) + 1
		if not cx.is_empty():
			novas.append(_caixa(cx, str(p["forn"])))
	(m["caixas"] as Array).append_array(novas)
	return novas


static func _caixa(itens: Dictionary, forn: String) -> Dictionary:
	return {"id": "%d_%d" % [Jogo.dia, randi() % 1000000], "forn": forn, "itens": itens}


static func caixa(id: String) -> Dictionary:
	for c: Dictionary in Mercadoria.estado()["caixas"]:
		if str(c["id"]) == id:
			return c
	return {}


## O que estava na caixa vai pro estoque.
static func guardar(id: String) -> bool:
	var c := caixa(id)
	if c.is_empty():
		return false
	for k: String in c["itens"]:
		Mercadoria.por(k, int(c["itens"][k]))
	Mercadoria.estado()["caixas"].erase(c)
	return true


# --- Compra pronta --------------------------------------------------------------------------------

## O que falta pra aguentar `dias` de venda: {fornecedor: {chave: n}}, dentro da `verba` e do espaço. Usado pelo gerente e pelo botão "Sugestão".
## `barato`: quanto pesa ser barato (na inauguração pesa mais: prateleira cheia vale mais que uma peça cara de cada).
static func sugestao(dias: float, verba: float, barato := 0.35) -> Dictionary:
	var fila: Array = []
	for id: String in Mercadoria.produtos():
		var p := Mercadoria.produto(id)
		var sai := Mercadoria.vendas_por_dia(id) + 0.5 * int(Mercadoria.estado()["faltas"].get(id, 0))
		var tem := Mercadoria.total(id) + Mercadoria.a_caminho(id)
		var grade := Mercadoria.tamanhos(id)
		var minimo := grade.size() if grade.size() > 1 else (1 if float(p["custo"]) > 180.0 else 3)
		if barato > 0.5 and float(p["custo"]) < 75.0:
			minimo *= 3 if str(Mercadoria.tipo(id).get("categoria", "")) == "roupas" else 2
		var quer := maxi(ceili(sai * dias), minimo)
		if tem >= quer or (tem > 0 and Mercadoria.encalhado(id)):
			continue
		var lote := Mercadoria.lote(id)
		fila.append([(float(p.get("peso", 1)) * (0.3 + sai) + 0.6) / (1.0 + tem) / pow(float(p["custo"]), barato), id, ceili((quer - tem) / float(lote)) * lote])
	fila.sort_custom(func(a, b): return a[0] > b[0])
	var espaco := Mercadoria.capacidade() - Mercadoria.ocupado() - _vindo()
	var r := {}
	var gasto := 0.0
	for f in fila:
		var id: String = f[1]
		var forn := melhor_fornecedor(id)
		if forn == "":
			continue
		var frete := 0.0 if r.has(forn) else float(de(forn).get("frete", 0))
		var n := mini(int(f[2]), int((verba - gasto - frete) / preco(forn, id)))
		n = mini(n, espaco / maxi(int(Mercadoria.tipo(id).get("vol", 1)), 1))
		n -= n % Mercadoria.lote(id)  # só lote fechado
		if n <= 0:
			continue
		if not r.has(forn):
			r[forn] = {}
		for k: String in grade_de_compra(id, n):
			r[forn][k] = int(r[forn].get(k, 0)) + 1
		gasto += n * preco(forn, id) + frete
		espaco -= n * int(Mercadoria.tipo(id).get("vol", 1))
	for forn: String in r.keys():  # não juntou o mínimo: passa pra quem vende sem mínimo
		if subtotal(forn, r[forn]) >= float(de(forn).get("minimo", 0)):
			continue
		for k: String in r[forn]:
			var outro := melhor_fornecedor(Mercadoria.abrir(k)[0], true)
			if outro != "" and outro != forn:
				if not r.has(outro):
					r[outro] = {}
				r[outro][k] = int(r[outro].get(k, 0)) + int(r[forn][k])
		r.erase(forn)
	return r


static func melhor_fornecedor(prod: String, sem_minimo := false) -> String:
	var melhor := ""
	var menor := INF
	for id: String in todos():
		if not liberado(id) or not vende(id, prod) or (sem_minimo and float(de(id).get("minimo", 0)) > 0.0):
			continue
		var v := preco(id, prod) * (1.0 + 0.02 * int(de(id).get("prazo", 1)))
		if v < menor:
			menor = v
			melhor = id
	return melhor


## `n` unidades nas cores e tamanhos que mais saem e mais faltam: uma lista de chaves.
static func grade_de_compra(id: String, n: int) -> Array:
	var r: Array = []
	var tem := {}
	var grade := Mercadoria.tamanhos(id)
	var cores: int = (Mercadoria.produto(id)["cores"] as Array).size()
	for i in n:
		var melhor := ""
		var nota := -INF
		for c in cores:
			for t: String in grade:
				var k := Mercadoria.chave(id, c, t)
				if not tem.has(k):
					tem[k] = Mercadoria.reserva(k)
				var v := float(grade[t]) * (1.0 if c == 0 else 0.55) / (1.0 + float(tem[k]))
				if v > nota:
					nota = v
					melhor = k
		tem[melhor] = int(tem[melhor]) + 1
		r.append(melhor)
	return r
