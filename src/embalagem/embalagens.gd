class_name Embalagens
extends RefCounted
## Pra viagem: tamanhos de pizza, o que cabe em quê, quanto custa e quanto pesa na nota. Números em data/embalagens.json.
##
## O lanche embalado continua sendo um "lanche" (mão, bandeja, janela, moto, arremesso), com mais uma chave:
##   lanche["embalagem"] = {"id": "caixa_m", "fechada": bool, "dobrada": bool}
## A pizza leva "tamanho" ("p", "m", "g"; sem a chave = "m"). Nada disto acontece sem a EstacaoEmbalagem na loja.

const TAMANHOS := ["p", "m", "g"]
const IDS := ["caixa_p", "caixa_m", "caixa_g", "caixinha", "saco", "pote"]
const DIAMETRO := CortePizza.RAIO * PizzaVisual.ESCALA * 2.0  # da pizza média

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = Dados._ler("res://data/embalagens.json")
	return _cfg


static func tipo(id: String) -> Dictionary:
	return (cfg()["tipos"] as Dictionary).get(id, {})


static func nome(id: String) -> String:
	return Dados.t("emb_" + id, {"t": letra(id.trim_prefix("caixa_"))}) if id.begins_with("caixa_") else Dados.t("emb_" + id)


static func letra(t: String) -> String:
	return Dados.t("emb_letra_" + (t if t in TAMANHOS else "m"))


static func tamanho(pizza: Dictionary) -> String:
	var t := str(pizza.get("tamanho", "m"))
	return t if t in TAMANHOS else "m"


## Quanto a pizza cresce ou encolhe em volta (a média é a de sempre).
static func fator(pizza: Dictionary) -> float:
	return float(cfg()["tamanhos"][tamanho(pizza)]["escala"])


static func estacao(loja: Node) -> EstacaoEmbalagem:
	if loja == null or not "pecas" in loja:
		return null
	for o in loja.pecas:
		if o is EstacaoEmbalagem and is_instance_valid(o) and not o.is_queued_for_deletion():
			return o
	return null


# --- O pedido ----------------------------------------------------------------------------------------

## Pedido novo na loja que tem o balcão: a pizza ganha tamanho e às vezes é pra levar (a moto sempre leva embalado).
static func ajustar(loja: Node, p: Pedido, rng: RandomNumberGenerator, moto := false, pode_levar := true) -> void:
	if estacao(loja) == null or p.viagem or p.tamanho != "":
		return
	if PizzaVisual.eh_receita(p.receita):
		p.tamanho = _sortear(rng)
		p.fala += " " + Dados.t("emb_fala_tam_" + p.tamanho)
	if moto or (pode_levar and rng.randf() < float(cfg()["chance_viagem"])):
		p.viagem = true
		p.fala += " " + Dados.t("emb_fala_viagem_%d" % rng.randi_range(1, 4))


static func _sortear(rng: RandomNumberGenerator) -> String:
	var t: Dictionary = cfg()["tamanhos"]
	var total := 0.0
	for k in t:
		total += float(t[k]["peso"])
	var s := rng.randf() * total
	for k in t:
		s -= float(t[k]["peso"])
		if s <= 0.0:
			return str(k)
	return "m"


## "pizza", "prato" (Estação do Chef) ou "lanche".
static func familia(lanche: Dictionary) -> String:
	if PizzaVisual.eh_lanche_pizza(lanche):
		return "pizza"
	return "prato" if PratosChef.eh_lanche(lanche) else "lanche"


## A embalagem certa pra este lanche.
static func certa(lanche: Dictionary) -> String:
	match familia(lanche):
		"pizza": return "caixa_" + tamanho(lanche)
		"prato": return "pote"
	return "saco" if _acompanhado(lanche) else "caixinha"


## A que este pedido vai precisar, antes de ficar pronto.
static func certa_do_pedido(p: Pedido) -> String:
	if PizzaVisual.eh_receita(p.receita):
		return "caixa_" + (p.tamanho if p.tamanho != "" else "m")
	if PratosChef.eh_receita(p.receita):
		return "pote"
	return "saco" if p.fritas or p.bebida != "" or p.extra != "" else "caixinha"


static func _acompanhado(lanche: Dictionary) -> bool:
	return str(lanche.get("fritas", "")) != "" or str(lanche.get("bebida", "")) != "" or str(lanche.get("extra", "")) != ""


## O maior lado da pizza de verdade, com a massa torta e tudo.
static func largura(lanche: Dictionary) -> float:
	var o: Array = lanche.get("oval", [1.0, 1.0])
	return DIAMETRO * fator(lanche) * maxf(float(o[0]), float(o[1]))


## "" = cabe; "dobra" = é maior que a caixa (só dobrando); "tudo" = o acompanhamento fica de fora; "outra" = não é pra isso.
static func cabe(id: String, lanche: Dictionary) -> String:
	var t := tipo(id)
	if t.is_empty() or str(t["familia"]) != familia(lanche):
		return "outra"
	if str(t["familia"]) == "pizza":
		return "" if largura(lanche) <= float(t["dentro"]) else "dobra"
	if str(t["familia"]) == "lanche" and _acompanhado(lanche) and not t.get("tudo", false):
		return "tudo"
	return ""


## De quantos tamanhos é a folga da pizza na caixa (0 = justa).
static func folga(lanche: Dictionary) -> int:
	var id := str(lanche.get("embalagem", {}).get("id", ""))
	if not id.begins_with("caixa_") or not PizzaVisual.eh_lanche_pizza(lanche):
		return 0
	return maxi(TAMANHOS.find(id.trim_prefix("caixa_")) - TAMANHOS.find(tamanho(lanche)), 0)


# --- Nota e preço (Pedido) --------------------------------------------------------------------------------

## Quanto a nota perde e por quê: {"perde": float, "motivos": ["dobrada", ...]}.
static func avaliar(p: Pedido, lanche: Dictionary) -> Dictionary:
	var n: Dictionary = cfg()["nota"]
	var perde := 0.0
	var m: Array = []
	if p.tamanho != "" and PizzaVisual.eh_lanche_pizza(lanche):
		var d := TAMANHOS.find(tamanho(lanche)) - TAMANHOS.find(p.tamanho)
		if d != 0:
			m.append("menor" if d < 0 else "maior")
			perde += float(n[m[-1]]) * absi(d)
	if p.viagem:
		var e: Dictionary = lanche.get("embalagem", {})
		if e.is_empty():
			m.append("sem_embalagem")
			perde += float(n["sem_embalagem"])
		else:
			if e.get("dobrada", false):
				m.append("dobrada")
				perde += float(n["dobrada"])
			elif folga(lanche) > 0:
				m.append("sobra")
				perde += float(n["sobra"]) * folga(lanche)
			if not e.get("fechada", true):
				m.append("aberta")
				perde += float(n["aberta"])
	return {"perde": perde, "motivos": m}


## Preço da pizza pelo tamanho (vale o menor entre o pedido e o que veio) e a taxa da embalagem.
static func preco(p: Pedido, lanche: Dictionary, base: float) -> float:
	if p.tamanho != "" and PizzaVisual.eh_lanche_pizza(lanche):
		var t: Dictionary = cfg()["tamanhos"]
		base *= minf(float(t[p.tamanho]["preco"]), float(t[tamanho(lanche)]["preco"]))
		base = snappedf(base, 0.5)
	if p.viagem and lanche.has("embalagem"):
		base += float(cfg()["taxa"])
	return base


static func mult_gorjeta(p: Pedido, lanche: Dictionary) -> float:
	return 1.0 + (float(cfg()["bem_embalado"]) if p.viagem and avaliar(p, lanche)["motivos"].is_empty() else 0.0)


## O freguês recebeu o pacote: o que ele achou vira fato (rede social, bairro).
static func recebeu(p: Pedido, lanche: Dictionary, quem: String) -> void:
	if not p.viagem:
		return
	var m: Array = avaliar(p, lanche)["motivos"]
	Jogo.contar("viagem")
	if "dobrada" in m:
		Acontecimentos.registrar("embalagem_dobrada", {"nome": quem, "receita": p.receita})
	elif m.is_empty() and PizzaVisual.eh_lanche_pizza(lanche):
		Acontecimentos.registrar("embalagem_nota10", {"nome": quem, "receita": p.receita})


# --- Embalar ---------------------------------------------------------------------------------------------

## Tira uma embalagem da pilha (sem dinheiro sai de graça: o pedido nunca trava por causa disso).
static func gastar(id: String) -> void:
	var c := float(tipo(id).get("custo", 0.0))
	if c > 0.0 and Jogo.dinheiro >= c:
		Jogo.gastar(c)


static func por(lanche: Dictionary, id: String) -> void:
	lanche["embalagem"] = {"id": id, "fechada": false, "dobrada": cabe(id, lanche) == "dobra"}


## O contratado embala o que ele mesmo fez, na caixa certa.
static func equipe(loja: Node, lanche: Dictionary, p: Pedido) -> void:
	var est := estacao(loja)
	if est == null or p == null or not p.viagem or lanche.has("embalagem"):
		return
	var id := certa(lanche)
	gastar(id)
	lanche["embalagem"] = {"id": id, "fechada": true, "dobrada": false}
	est.pulinho(id)
