class_name GuiaPedido
extends RefCounted
## "O que eu faço agora?" pra um pedido, lido do estado da cozinha (mão, bancada, fogo): por isso o jogador pode fazer fora de
## ordem, errar e refazer, e a orientação acompanha. É a mesma resposta pro cartão do professor (Professor), pra mão que
## demonstra dentro da bancada (GuiaBancada) e pros avisos de erro (diagnostico). Sem interface aqui: dá pra testar.

## O próximo passo: {id, alvo (nó ou null), ing, dentro (é dentro da bancada), frac (0..1, nas esperas)}.
static func passo(loja: Loja, p: Pedido, quem: Node3D = null) -> Dictionary:
	var j := loja.jogador
	if PratosChef.eh_receita(p.receita):
		return _da_estacao(loja, p, quem)
	var b := loja.bancada
	var queimado := str(j.segurando.get("ponto", "")) == "queimado"
	match str(j.segurando.get("tipo", "")):
		"lanche": return {"id": "entregar", "alvo": quem}
		"carne":
			return {"id": "lixo", "alvo": loja.lixeira} if queimado else {"id": "levar_carne", "alvo": b, "ing": str(j.segurando.get("ingrediente", "carne"))}
		"fritas": return {"id": "lixo", "alvo": loja.lixeira} if queimado else {"id": "levar_fritas", "alvo": b}
		"batata_palito": return {"id": "fritar", "alvo": loja.fritadeira}
		"bebida", "extra": return {"id": "levar_item", "alvo": b}
		"": pass
		_: return mao_cheia(loja)
	if b == null or not is_instance_valid(b):
		return {"id": ""}
	if b.na_tabua != "" or b.cortando:
		return {"id": "cortar", "alvo": b, "ing": b.na_tabua, "dentro": true}
	var falta := ""
	for l in PainelReceita.linhas(p, b):
		if l["estado"] == "sobra":
			return {"id": "sobra", "alvo": b, "ing": l["ing"], "dentro": true}
		if falta == "" and l["estado"] in ["agora", "falta"] and not l.has("tampa"):
			falta = str(l["ing"])
	if falta != "":
		if Proteina.eh(falta):
			return _do_fogo(loja, falta)
		if b.estoque_pote(falta) <= 0:
			return {"id": "sem_estoque", "alvo": null, "ing": falta}
		return {"id": "pao" if falta == "pao" else "por", "alvo": b, "ing": falta, "dentro": true}
	if p.fritas and b.fritas == "":
		return _das_fritas(loja, b)
	if p.bebida != "" and b.bebida == "":
		return {"id": "bebida", "alvo": loja.maquina_do_sabor(p.bebida)}
	if p.extra != "" and b.extra == "":
		return {"id": "extra", "alvo": loja.estacao_do_extra(p.extra)}
	return {"id": "embrulhar", "alvo": b, "dentro": true}


static func _da_estacao(loja: Loja, p: Pedido, quem: Node3D) -> Dictionary:
	match str(loja.jogador.segurando.get("tipo", "")):
		"lanche": return {"id": "entregar", "alvo": quem}
		"":
			var est = loja.estacoes.get(PratosChef.estacao_da_receita(p.receita))
			return {"id": "estacao", "alvo": est} if is_instance_valid(est) else {"id": ""}
	return mao_cheia(loja)


static func _do_fogo(loja: Loja, ing: String) -> Dictionary:
	if Proteina.onde(ing) == "fritadeira":
		return _da_fritadeira(loja, ing)
	var f: Chapa = loja.chapa if Proteina.onde(ing) == "chapa" else loja.fogao
	if f == null or not is_instance_valid(f):
		return {"id": ""}
	var minhas := f.carnes.filter(func(c): return c.get("dono") == null and str(c.get("ing", "carne")) == ing)
	for c in minhas:
		if f.ponto(c) == "queimado":
			return {"id": "tirar_queimada", "alvo": f, "ing": ing}
	for c in minhas:
		if not c["virando"] and f.ponto(c) == "ponto":
			return {"id": "tirar", "alvo": f, "ing": ing}
	for c in minhas:
		if f.precisa_virar(c):
			return {"id": "virar", "alvo": f, "ing": ing}
	if not minhas.is_empty():
		var c: Dictionary = minhas[0]
		var segundo := float(c["lados"][1 - int(c["baixo"])]) >= f.tempo_de(c)
		return {"id": "esperar_2" if segundo else "esperar", "alvo": f, "ing": ing, "frac": clampf(float(c["lados"][c["baixo"]]) / f.tempo_de(c), 0.0, 1.0)}
	if int(Jogo.estoque_estacao.get(ing, 0)) <= 0:
		return {"id": "sem_estoque", "alvo": null, "ing": ing}
	return {"id": "chapa", "alvo": f, "ing": ing}


## O peixe vai no óleo: não tem lado pra virar.
static func _da_fritadeira(loja: Loja, ing: String) -> Dictionary:
	var f := loja.fritadeira
	if f == null or not is_instance_valid(f):
		return {"id": ""}
	var k := f.cesto_de(null, ing)
	if k < 0:
		return {"id": "chapa", "alvo": f, "ing": ing} if int(Jogo.estoque_estacao.get(ing, 0)) > 0 else {"id": "sem_estoque", "alvo": null, "ing": ing}
	match f.ponto(k):
		"queimado": return {"id": "tirar_queimada", "alvo": f, "ing": ing}
		"ponto": return {"id": "tirar", "alvo": f, "ing": ing}
	return {"id": "esperar", "alvo": f, "ing": ing, "frac": clampf(float(f.cestos[k]["segundos"]) / f.tempo_fritar(ing), 0.0, 1.0)}


## A chave do texto deste passo ("prof_chapa"): no fogão e na fritadeira a frase fala deles, não da chapa.
static func chave(passo_: Dictionary) -> String:
	var c := "prof_" + str(passo_.get("id", ""))
	var onde := Proteina.onde(str(passo_.get("ing", "")))
	return "%s_%s" % [c, onde] if Dados.textos.has("%s_%s" % [c, onde]) else c


static func _das_fritas(loja: Loja, b: BancadaMontagem) -> Dictionary:
	var f := loja.fritadeira
	if f == null or not is_instance_valid(f):
		return {"id": "embrulhar", "alvo": b, "dentro": true}
	if b.palitos:
		return {"id": "pegar_palitos", "alvo": b}
	var k := f.cesto_de(null, "batata")
	if k < 0:
		return {"id": "batata", "alvo": b, "ing": "batata", "dentro": true}
	match f.ponto(k):
		"queimado": return {"id": "tirar_queimada", "alvo": f}
		"ponto": return {"id": "tirar_fritas", "alvo": f}
	return {"id": "esperar_fritas", "alvo": f, "frac": clampf(float(f.cestos[k]["segundos"]) / f.tempo_fritar(), 0.0, 1.0)}


## Alguma coisa na mão que não é deste passo: onde ela se guarda.
static func mao_cheia(loja: Loja) -> Dictionary:
	var j := loja.jogador
	match str(j.segurando.get("tipo", "")):
		"dinheiro": return {"id": "guardar", "alvo": loja.caixa}
		"louca": return {"id": "pia", "alvo": loja.pia}
		"vassoura": return {"id": "guardar_vassoura", "alvo": loja.suporte_vassoura}
		"caixa": return {"id": "caixa", "alvo": loja.bancada}
	return {"id": "mao_cheia", "alvo": null}


# --- O que está errado ------------------------------------------------------------------------------------

## O que falta ou sobra neste lanche pra este pedido, na ordem de contar pro jogador: [{tipo, texto}]. Vazio = está certo.
## tipo: errado, falta, cru, queimado, etapa (acompanhamento que ainda falta).
static func diagnostico(p: Pedido, lanche: Dictionary) -> Array:
	var r: Array = []
	if p == null:
		return r
	var quer := Pedido.contar(p.esperado(Dados.ramo(Jogo.ramo)))
	var veio := Pedido.contar(lanche.get("ingredientes", []))
	for ing in veio:
		if int(veio[ing]) > int(quer.get(ing, 0)):
			r.append({"tipo": "errado", "texto": motivo(p, ing, int(veio[ing]) - 1)})
	for ing in quer:
		if int(veio.get(ing, 0)) < int(quer[ing]):
			r.append({"tipo": "falta", "texto": Dados.t("diag_falta", {"ing": Dados.nome_ingrediente(ing).to_lower()})})
	for ponto in lanche.get("pontos_carne", []):
		if ponto in ["cru", "queimado"]:
			r.append({"tipo": str(ponto), "texto": Dados.t("diag_" + str(ponto))})
	for par in [[p.fritas and str(lanche.get("fritas", "")) == "", "item_fritas"], [p.bebida != "" and str(lanche.get("bebida", "")) != p.bebida, ""],
			[p.extra != "" and str(lanche.get("extra", "")) != p.extra, ""]]:
		if par[0]:
			var nome := Dados.t("item_fritas") if par[1] != "" else (MaquinaBebida.nome(p.bebida) if p.bebida != "" and str(lanche.get("bebida", "")) != p.bebida else Extras.nome(p.extra))
			r.append({"tipo": "etapa", "texto": Dados.t("diag_etapa", {"ing": nome.to_lower()})})
	return r


## Por que esse ingrediente não entra no pedido ("" = entra). `tem`: quantos dele já estão no lanche.
static func motivo(p: Pedido, ing: String, tem := 0) -> String:
	var quer := int(Pedido.contar(p.esperado(Dados.ramo(Jogo.ramo))).get(ing, 0))
	if tem < quer:
		return ""
	var nome := {"ing": Dados.nome_ingrediente(ing).to_lower()}
	if p.sem.has(ing):
		return Dados.t("diag_pediu_sem", nome)
	return Dados.t("diag_ja_tem", nome) if quer > 0 else Dados.t("diag_errado")
