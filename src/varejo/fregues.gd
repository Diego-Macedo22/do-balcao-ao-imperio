class_name Fregues
extends RefCounted
## Quem entra numa loja de prateleira: o que veio procurar, quanto quer gastar, o número que calça e quando desiste.
## As mesmas contas valem pro freguês que anda na loja (ClienteVarejo) e pro dia simulado da filial (NegocioVarejo):
## a loja que vende bem com o jogador vende bem sem ele.


## {perfil, verba, gosto, preco, ajuda, itens, paciencia, tam: {grade: tamanho}, time, usado: [tipos que já olhou]}
static func sortear(rng: RandomNumberGenerator, quem := "") -> Dictionary:
	var perfis: Dictionary = Mercadoria.dados().get("perfis", {})
	var pesos := {}
	for id: String in perfis:
		var tem := 0.0  # quem procura setor que a casa não tem quase não aparece
		var quer := 0.0
		for s: String in perfis[id]["setores"]:
			quer += float(perfis[id]["setores"][s])
			tem += float(perfis[id]["setores"][s]) if Mercadoria.setor_aberto(s) else 0.0
		pesos[id] = float(perfis[id]["peso"]) * maxf(tem / maxf(quer, 0.01), 0.03)
	var perfil: String = _sorte(pesos, rng) if quem == "" else quem
	var p: Dictionary = perfis[perfil]
	var tam := {}
	var grades: Dictionary = Mercadoria.dados().get("grades", {})
	for g: String in grades:
		tam[g] = _sorte(grades[g], rng)
	var f := {"perfil": perfil, "verba": rng.randf_range(90.0, 260.0) * float(p["gosto"]) * float(p.get("verba", 1.0)), "gosto": clampf(float(p["gosto"]) + rng.randf_range(-0.5, 0.5), 1.0, 3.0),
		"preco": float(p["preco"]), "ajuda": rng.randf() < float(p["ajuda"]), "itens": maxi(1, roundi(float(p["itens"]) + rng.randf_range(-0.7, 0.8))),
		"paciencia": float(p["paciencia"]), "tam": tam, "time": "", "levou": []}
	if bool(p.get("time", false)):
		f["time"] = Campeonato.sortear_torcedor(rng)
	return f


static func _sorte(pesos: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in pesos:
		total += float(pesos[k])
	var s := rng.randf() * total
	for k in pesos:
		s -= float(pesos[k])
		if s <= 0.0:
			return str(k)
	return str(pesos.keys()[0])


static func tamanho(f: Dictionary, id: String) -> String:
	var g := str(Mercadoria.produto(id).get("grade", Mercadoria.tipo(id).get("grade", "unico")))
	return str(f["tam"].get(g, "U"))


## O quanto este produto chama este freguês (0 = nem olha). Conta o setor, o gosto, a etiqueta, a verba e o time do coração.
static func interesse(f: Dictionary, id: String) -> float:
	var p := Mercadoria.produto(id)
	var perfil: Dictionary = Mercadoria.dados()["perfis"].get(f["perfil"], {})
	var v := float((perfil.get("setores", {}) as Dictionary).get(str(p.get("setor", "")), 0.0)) * (0.5 + float(p.get("peso", 1)) / 3.0)
	if v <= 0.0:
		return 0.0
	v *= EventosRamo.puxa(str(p.get("setor", "")))
	if p.has("time"):
		if str(f.get("time", "")) != "":
			v *= 6.0 if str(p["time"]) == str(f["time"]) else 0.03
		v *= Campeonato.febre(str(p["time"]))
	if (f["levou"] as Array).has(str(p["tipo"])):
		return 0.0  # não leva dois iguais
	v *= clampf(1.25 - 0.4 * absf(float(p.get("qual", 1)) - float(f["gosto"])), 0.3, 1.25)
	var etiqueta := Mercadoria.preco(id)
	v *= clampf(pow(etiqueta / maxf(Mercadoria.preco_sugerido(id), 0.01), -Mercadoria.num("elasticidade", 1.7) * float(f["preco"])), 0.1, 2.5)
	if etiqueta > float(f["verba"]) * 1.15:
		v *= 0.12
	return v


## Escolhe entre as opções (Mercadoria.opcoes) uma que chame. {} = nada aqui interessa.
static func escolher(f: Dictionary, opcoes: Array, rng: RandomNumberGenerator) -> Dictionary:
	var pesos: Array = []
	var total := 0.0
	for op: Dictionary in opcoes:
		var v := interesse(f, op["p"])
		pesos.append(v)
		total += v
	if total <= 0.05:
		return {}
	var s := rng.randf() * total
	for i in opcoes.size():
		s -= float(pesos[i])
		if s <= 0.0:
			return opcoes[i]
	return opcoes[-1]


## Já com o tamanho certo na mão: a chance de levar. `ajuda`: 0 (ninguém atendeu) a 1 (vendedor excelente).
static func chance(f: Dictionary, id: String, ajuda: float) -> float:
	var r := Mercadoria.preco(id) / maxf(Mercadoria.preco_sugerido(id), 0.01)
	var c := Mercadoria.num("converte", 0.42) + Mercadoria.num("converte_ajuda", 0.3) * ajuda + 0.05 * (float(Mercadoria.produto(id).get("qual", 1)) - 1.0)
	c *= clampf(1.0 - (r - 1.0) * float(f["preco"]) * 0.9, 0.15, 1.25)
	if Mercadoria.preco(id) > float(f["verba"]):
		c *= 0.5
	return clampf(c, 0.03, 0.97)


static func levou(f: Dictionary, id: String) -> void:
	(f["levou"] as Array).append(str(Mercadoria.produto(id)["tipo"]))
	f["verba"] = float(f["verba"]) - Mercadoria.preco(id) * 0.7


## O que ele queria e a casa não tem: um produto do gosto dele que não está à venda ("" = tinha de tudo).
static func faltou(f: Dictionary, rng: RandomNumberGenerator) -> String:
	var pesos := {}
	for id: String in Mercadoria.produtos():
		if Mercadoria.total(id) == 0:
			var v := interesse(f, id)
			if v > 0.0:
				pesos[id] = v
	return "" if pesos.is_empty() else _sorte(pesos, rng)


## Quanto a variedade da casa puxa de gente: setores abertos com produto exposto (1 = os dois do começo cheios).
static func movimento() -> float:
	var por_setor := {}
	for op: Dictionary in Mercadoria.opcoes():
		var s := str(Mercadoria.produto(op["p"])["setor"])
		por_setor[s] = mini(int(por_setor.get(s, 0)) + 1, 8)
	var v := 0.0
	for s in por_setor:
		v += float(por_setor[s]) / 8.0
	return clampf(0.35 + 0.65 * sqrt(v / 2.0), 0.35, 1.9)
