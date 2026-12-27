class_name Saque
extends RefCounted
## O que dá pra levar de uma loja: coisas que existem de verdade no lugar em que estão. `pegar` tira do mundo e devolve um pacotinho;
## `largar` põe de volta no chão (dá pra catar e guardar) e `perder` faz a conta de quem ficou sem.
##
## Pacotinho: {tipo, nome, valor (R$ pro dono), ...o que precisa pra voltar}


## Tudo que está à mostra agora: [{tipo, no, pos, valor}].
static func alvos(loja: Loja) -> Array:
	var r: Array = []
	for d in loja.dinheiros:
		if is_instance_valid(d):
			r.append({"tipo": "dinheiro", "no": d, "pos": d.global_position, "valor": d.total()})
	for l in loja.lanches_prontos:
		if is_instance_valid(l):
			r.append({"tipo": "lanche", "no": l, "pos": l.global_position, "valor": 14.0})
	for s in loja.get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		if is_instance_valid(s) and not s.is_queued_for_deletion() and str(s.item.get("tipo", "")) in ["lanche", "caixa", "pizza", "embalagem", "mercadoria"]:
			r.append({"tipo": "item", "no": s, "pos": s.global_position, "valor": 12.0})
	for c in loja.entregas.caixas:
		if is_instance_valid(c) and (Entregas.eh_ingrediente(c.id) or Entregas.eh_mercadoria(c.id)):
			r.append({"tipo": "caixa", "no": c, "pos": c.global_position, "valor": 20.0})
	for o in loja.pecas:
		if not is_instance_valid(o) or o.is_queued_for_deletion():
			continue
		if o is Expositor:
			var v := _melhor_vaga(o.entrada())
			if not v.is_empty():
				r.append({"tipo": "mercadoria", "no": o, "pos": o.to_global(Vector3(0, minf(o.tamanho.y * 0.6, 1.0), o.tamanho.z / 2.0)), "valor": Mercadoria.preco(str(v["p"]))})
		elif o is CaixaRegistradora and Jogo.dinheiro > 200.0:
			r.append({"tipo": "caixa_registradora", "no": o, "pos": o.global_position, "valor": da_gaveta()})
	return r


## Quanto cabe numa mão enfiada na gaveta.
static func da_gaveta() -> float:
	var c: Dictionary = Seguranca.cfg()["mao_na_gaveta"]
	var v := clampf(Jogo.dinheiro * float(c["fatia"]), 10.0, float(c["max"]))
	return roundf(v * (float(c["com_cofre"]) if Seguranca.tem_equipamento("cofre_loja") else 1.0))


static func _melhor_vaga(e: Dictionary) -> Dictionary:
	if Mercadoria.so_amostra(e):
		return {}
	var melhor := {}
	for v: Dictionary in Mercadoria.vagas(e):
		if v.has("p") and Mercadoria.na_vaga(v) > 0 and (melhor.is_empty() or Mercadoria.preco(str(v["p"])) > Mercadoria.preco(str(melhor["p"]))):
			melhor = v
	return melhor


static func pegar(loja: Loja, a: Dictionary) -> Dictionary:
	var no = a.get("no")
	if not is_instance_valid(no) or (no as Node).is_queued_for_deletion():
		return {}
	match str(a["tipo"]):
		"dinheiro":
			if not loja.dinheiros.has(no):
				return {}
			var r := {"tipo": "dinheiro", "nome": Dados.t("seg_saque_dinheiro"), "valor": no.total(), "v": no.valor, "g": no.gorjeta}
			loja.dinheiros.erase(no)
			no.queue_free()
			return r
		"caixa_registradora":
			var v := minf(da_gaveta(), Jogo.dinheiro)
			if v < 1.0:
				return {}
			Jogo.gastar(v, "roubo")
			Visuais.tocar_em("caixa_registradora", no.global_position, -3.0)
			return {"tipo": "dinheiro", "nome": Dados.t("seg_saque_dinheiro"), "valor": v, "v": v, "g": 0.0, "da_gaveta": true}
		"lanche":
			if not loja.lanches_prontos.has(no):
				return {}
			var l: Dictionary = no.lanche
			loja.lanche_pronto_retirado(no)
			return {"tipo": "item", "item": l, "nome": Dados.t("seg_saque_lanche"), "valor": 14.0}
		"item":
			var it: Dictionary = no.item
			no.queue_free()
			return {"tipo": "item", "item": it, "nome": nome_do_item(it), "valor": 12.0}
		"caixa":
			var id: String = no.id
			var nome := loja.entregas.nome_caixa(id)
			if Entregas.eh_ingrediente(id):
				Jogo.ingredientes_entrega.erase(id.trim_prefix(Entregas.PREFIXO_ING))
			loja.entregas.tirar_caixa(no)
			return {"tipo": "caixa", "id": id, "nome": Dados.t("seg_saque_caixa", {"nome": nome}), "valor": 20.0}
		"mercadoria":
			var v := _melhor_vaga(no.entrada())
			if v.is_empty():
				return {}
			var n: Dictionary = v["n"]
			var tam := str(n.keys().filter(func(t): return int(n[t]) > 0)[0])
			var p := str(v["p"])
			var k := Mercadoria.chave(p, int(v.get("c", 0)), tam)
			n[tam] = int(n[tam]) - 1
			if int(n[tam]) <= 0:
				n.erase(tam)
			Mercadoria.segurar(k)
			return {"tipo": "item", "item": {"tipo": "mercadoria", "chave": k}, "nome": Mercadoria.nome(p), "valor": Mercadoria.preco(p)}
	return {}


static func nome_do_item(it: Dictionary) -> String:
	match str(it.get("tipo", "")):
		"caixa": return Dados.t("seg_saque_caixa", {"nome": Dados.nome_ingrediente(str(it.get("ingrediente", "")))})
		"mercadoria": return Mercadoria.nome(Mercadoria.abrir(str(it.get("chave", "")))[0])
	return Dados.t("seg_saque_lanche")


## O que aparece nos braços de quem leva.
static func visual(s: Dictionary) -> Node3D:
	var v: Node3D
	match str(s.get("tipo", "")):
		"dinheiro":
			v = Visuais.modelo("loja", "dinheiro_balcao", "lanchonete", Vector3(0.24, 0.04, 0.12), {"cor": Color("#5FA35A")})
			v.scale *= 1.6
		"caixa":
			v = Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.32, 0.22, 0.26), {"cor": Color("#B08A5A")})
		_:
			var it: Dictionary = s.get("item", {})
			match str(it.get("tipo", "")):
				"mercadoria":
					var k := Mercadoria.abrir(str(it.get("chave", "")))
					v = ModeloMercadoria.criar(k[0], k[1], bool(Mercadoria.tipo(k[0]).get("dobrado", false)))
					v.scale *= 0.8
				"caixa":
					v = Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.32, 0.22, 0.26), {"cor": Color("#B08A5A")})
				"lanche":
					v = LancheVisual.criar_do(it)
					v.scale *= 0.6
				_:
					v = Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.3, 0.06, 0.3), {"cor": Color("#E9D9B8")})
	var raiz := Node3D.new()
	raiz.add_child(v)
	return raiz


## Caiu no chão: volta a ser uma coisa de verdade, no lugar em que caiu.
static func largar(loja: Loja, s: Dictionary, onde: Vector3) -> Node3D:
	if s.is_empty():
		return null
	var p := Vector3(onde.x, loja.altura_do_chao(onde) if not loja.retangulo_lote().has_point(Vector2(onde.x, onde.z)) else loja.chao_em(onde), onde.z)
	Visuais.tocar_em("caixa_batendo", p, -4.0, 1.2)
	match str(s["tipo"]):
		"dinheiro":
			var d := DinheiroBalcao.new()
			loja.add_child(d)
			d.global_position = p
			d.preparar(loja, float(s["v"]), float(s["g"]))
			d.idade = -90.0  # a equipe não recolhe na hora: é a chance de quem correu atrás
			loja.dinheiros.append(d)
			return d
		"caixa":
			if Entregas.eh_ingrediente(str(s["id"])):
				Jogo.ingredientes_entrega.append(str(s["id"]).trim_prefix(Entregas.PREFIXO_ING))
			return loja.entregas.criar_caixa(str(s["id"]), p + Vector3(0, 0.4, 0), Vector3.ZERO)
	return ItemSolto.largar(loja, s["item"], visual(s).get_children(), p, randf() * TAU)


## Foi embora com ele: a conta de verdade.
static func perder(s: Dictionary) -> void:
	match str(s.get("tipo", "")):
		"item":
			var it: Dictionary = s["item"]
			if str(it.get("tipo", "")) == "mercadoria":
				Mercadoria.soltar(str(it["chave"]), false)
				Mercadoria.hoje()["perdas"] = int(Mercadoria.hoje()["perdas"]) + 1
	Jogo.registro["roubado"] = float(Jogo.registro.get("roubado", 0.0)) + float(s.get("valor", 0.0))
