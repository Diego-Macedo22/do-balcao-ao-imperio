class_name Arremessaveis
extends RefCounted
## O que dá pra arremessar, e onde encaixa. Números em data/arremesso.json.
##
## Um alvo novo só precisa entrar no grupo ALVO e ter:
##   aceita_arremesso(item: Dictionary) -> bool
##   ponto_de_encaixe(item: Dictionary) -> Vector3        (global)
##   receber_arremesso(item: Dictionary, quem: Node) -> bool   (true = ficou com ele)
## As estações que já existiam não têm isso: `_da_loja` diz qual aceita o quê, e quem recebe é a interação de sempre (MaoLonge).

const ALVO := "alvo_arremesso"
const GENTE := "gente_da_rua"  # Ladrao, Bigode...: gente que não é cliente nem equipe e reage a pancada

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = Dados._ler("res://data/arremesso.json")
	return _cfg


static func num(chave: String) -> float:
	return float(cfg().get(chave, 0.0))


## {} = não se arremessa (dinheiro, móvel, bloquinho...).
static func do_item(item: Dictionary) -> Dictionary:
	return (cfg()["itens"] as Dictionary).get(str(item.get("tipo", "")), {})


static func pode(item: Dictionary) -> bool:
	return not do_item(item).is_empty()


static func eh_cru(item: Dictionary) -> bool:
	return str(item.get("tipo", "")) == "carne" and str(item.get("ponto", "")) == "cru"


# --- Alvos ----------------------------------------------------------------------------------------

## Tudo na loja que aceitaria este item agora.
static func candidatos(loja: Node, item: Dictionary) -> Array:
	var r: Array = []
	for n in loja.get_tree().get_nodes_in_group(ALVO):
		if is_instance_valid(n) and n.is_inside_tree() and n.aceita_arremesso(item):
			r.append(n)
	var t := str(item.get("tipo", ""))
	for o in loja.pecas:
		if is_instance_valid(o) and o.is_inside_tree() and o.visible and not o.is_in_group(ALVO) and _da_loja(loja, o, item, t):
			r.append(o)
	if t in ["bebida", "extra"]:
		for l: LanchePronto in loja.lanches_prontos:
			if is_instance_valid(l) and str(l.lanche.get(t, "")) == "":
				r.append(l)
	if t == "lanche":
		r.append_array(_quem_espera(loja, item))
		if loja.delivery != null and _vai_de_moto(loja, item, r.is_empty()):
			for m: Motoboy in loja.delivery.motoboys:
				if m.alvo.collision_layer != 0:
					r.append(m.alvo)
	return r


static func _da_loja(loja: Node, o: Node, item: Dictionary, t: String) -> bool:
	match t:
		"carne":
			var ing := str(item.get("ingrediente", "carne"))
			var ponto := str(item.get("ponto", ""))
			if ponto == "cru":
				if o is Fogao:
					return ing != "carne" and Proteina.onde(ing) == "fogao" and o.lugar_livre() >= 0
				return o is Chapa and ing == "carne" and o.lugar_livre() >= 0 \
					and not (Escola.segura_fogo(loja) and o.carnes.any(func(m): return m.get("dono") == null))
			return _lixo(o, t) if ponto == "queimado" else o is BancadaMontagem
		"fritas":
			return _lixo(o, t) if str(item.get("ponto", "")) == "queimado" else o is BancadaMontagem and o.fritas == ""
		"bebida": return o is BancadaMontagem and o.bebida == ""
		"extra": return o is BancadaMontagem and o.extra == ""
		"asinhas": return o is BancadaMontagem
		"batata_palito", "pastel_cru": return o is Fritadeira and o.cesto_livre() >= 0
		"pizza": return o is FornoPizza and str(item.get("ponto", "cru")) == "cru" and o.lugar_livre() >= 0
		"louca": return o is Pia and not o.lavando
		"caixa_mercadoria": return o is EstanteEstoque
		"caixa":
			if o is Geladeira:
				return true
			if Jogo.estacao_cheia(str(item.get("ingrediente", ""))):
				return false
			if o is Fritadeira:
				return o._da_fritadeira(str(item.get("ingrediente", "")))
			if o is MaquinaBebida:
				return o._aceita_caixa(str(item.get("ingrediente", "")))
			return o is Chapa or o is BancadaMontagem
	return false


static func _lixo(o: Node, t: String) -> bool:
	return o is Lixeira and t in Lixeira.ACEITA and not o.cheia()


## O lanche vai pra quem pediu ele; o sem número (feito na bancada), pra quem combina com o que tem dentro.
static func _quem_espera(loja: Node, item: Dictionary) -> Array:
	var n := int(item.get("numero", 0))
	return loja.esperando.filter(func(c): return is_instance_valid(c) and c is Cliente and c.estado == "esperando" and c.chegou() \
		and (c.numero == n if n != 0 else GuiaPedido.diagnostico(c.pedido, item).is_empty()))


## O lanche é de um pedido de fora e tem entregador esperando?
static func _vai_de_moto(loja: Node, item: Dictionary, ninguem_aqui: bool) -> bool:
	if loja.delivery.motoboy_livre() == null:
		return false
	var n := int(item.get("numero", 0))
	return loja.delivery.na_cozinha().any(func(e): return int(e["pedido"].numero) == n or (n == 0 and ninguem_aqui))


## O ponto (global) em que o item encaixa.
static func ponto(no: Node, item: Dictionary) -> Vector3:
	if no.has_method("ponto_de_encaixe"):
		return no.ponto_de_encaixe(item)
	if no is Chapa and eh_cru(item):
		return no.to_global(no._posicao_lugar(maxi(no.lugar_livre(), 0)))
	if no is Cliente or no is Funcionario:
		return (no as Node3D).global_position + Vector3(0, 0.55 if no is Cliente and no.sentado else 0.95, 0)
	if no is LanchePronto:
		return no.global_position + Vector3(0, 0.12, 0)
	if no is FornoPizza:
		return no.to_global(Vector3(0, FornoPizza.CHAO + 0.05, FornoPizza.BOCA_Z))
	if no is ObjetoLoja:
		var o := no as ObjetoLoja
		# armário e prateleira recebem na frente, a meia altura; bancada, fritadeira e lixeira, por cima
		if o is Geladeira or o is EstanteEstoque:
			return o.to_global(Vector3(0, minf(o.tamanho.y * 0.6, 1.1), o.tamanho.z / 2.0))
		return o.to_global(Vector3(0, o.tamanho.y + 0.05, 0))
	return (no as Node3D).global_position + Vector3(0, 0.9, 0)


## Chegou lá: a estação fica com o item. Devolve o que sobrou ({} = ficou com tudo).
static func entregar(loja: Node, no: Node, item: Dictionary, onde: Vector3, quem: Node) -> Dictionary:
	if not is_instance_valid(no):
		return item
	if no.has_method("receber_arremesso"):
		return {} if no.aceita_arremesso(item) and no.receber_arremesso(item, quem) else item
	if no is Chapa and eh_cru(item):
		var ing := str(item.get("ingrediente", "carne"))
		if no.lugar_livre() < 0:
			return item
		Jogo.estoque_estacao[ing] = int(Jogo.estoque_estacao.get(ing, 0)) + 1  # `colocar_carne` tira do balcão da chapa: a peça já tinha saído
		if no.colocar_carne(null, ing):
			return {}
		Jogo.estoque_estacao[ing] = int(Jogo.estoque_estacao[ing]) - 1
		return item
	if no is Cliente:
		if no.estado != "esperando":
			return item
		item["conferido"] = true  # voando não dá pra conferir: chegou, é dele
	if no is Geladeira:
		item["entrega"] = true  # é pra guardar, não pra empilhar mais uma
	return MaoLonge.usar(loja, no, item, onde)


# --- Aparência ------------------------------------------------------------------------------------

## O visual da coisa solta no ar. O que está na mão é reaproveitado (`da_mao`); o resto é montado aqui.
static func visual(item: Dictionary, da_mao: Array = []) -> Node3D:
	var raiz := Node3D.new()
	match str(item.get("tipo", "")):
		"caixa":
			raiz.add_child(Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.32, 0.22, 0.26), {"cor": Color("#B08A5A")}))
			var et := Visuais.modelo_ingrediente(str(item.get("ingrediente", "")), Vector3(0.12, 0.03, 0.12))
			et.position.y = 0.22
			raiz.add_child(et)
		"lixo_praia":
			raiz.add_child(LixoAreia.visual_na_mao([str(item.get("qual", "lixo_copo"))]))
		"saco_lixo":
			raiz.add_child(Ferramentas.modelo("saco_lixo"))
		"bandeja":
			raiz.add_child(Bandeja.visual(item.get("itens", [])))
		_:
			for v in da_mao:
				if not is_instance_valid(v) or not v is Node3D:
					continue
				var n := v as Node3D
				if n.get_parent() != null:
					n.get_parent().remove_child(n)
				raiz.add_child(n)
				n.position = Vector3.ZERO
	raiz.position.y = -float(do_item(item).get("raio", 0.1))
	return raiz


static func raio(item: Dictionary) -> float:
	return float(do_item(item).get("raio", 0.1))
