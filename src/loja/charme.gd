class_name Charme
extends RefCounted
## Charme da loja: quanto a decoração deixa o lugar gostoso. Soma pontos das peças de decoração montadas
## (mais caro = mais charme, mas sem disparar: raiz do preço), da pintura e do piso escolhidos.
## Peça repetida vale cada vez menos (a 2ª metade, a 3ª um quarto...), pra decorar não virar encher de vaso.
## As estrelas (0 a 5) deixam o cliente um pouco mais paciente e a gorjeta maior. Números em
## data/construcao.json → "charme".


static func _cfg(chave: String, padrao: float) -> float:
	return float(Dados.construcao.get("charme", {}).get(chave, padrao))


## Pontos de uma peça do catálogo (0 = não conta: cozinha, mesas, paredes).
static func da_peca(id: String) -> float:
	var cat := Dados.peca(id)
	if cat.has("charme"):
		return float(cat["charme"])
	if str(cat.get("grupo", "")) != "decoracao" or not cat.has("preco"):
		return 0.0
	return sqrt(float(cat["preco"])) * _cfg("por_raiz_preco", 1.0)


## Pontos de uma lista de ids montados + a reforma (pintura e piso diferentes dos de fábrica).
static func pontos(ids: Array, pintura := "", piso := "") -> float:
	var total := 0.0
	var vistos := {}
	var repetida := _cfg("repetida", 0.5)
	for id in ids:
		var p := da_peca(str(id))
		if p <= 0.0:
			continue
		var n := int(vistos.get(id, 0))
		vistos[id] = n + 1
		total += p * pow(repetida, n)
	var reforma: Dictionary = Dados.construcao.get("reforma", {})
	if pintura != "" and pintura != str(reforma.get("pintura_inicial", "")):
		total += float(reforma.get("pinturas", {}).get(pintura, {}).get("charme", 0))
	if piso != "" and piso != str(reforma.get("piso_inicial", "")):
		total += float(reforma.get("pisos", {}).get(piso, {}).get("charme", 0))
	return total


## 0 a 5, subindo rápido no começo e devagar perto do topo.
static func estrelas(p: float) -> float:
	return 5.0 * (1.0 - exp(-maxf(p, 0.0) / maxf(_cfg("escala", 60.0), 0.01)))


static func mult_paciencia(e: float) -> float:
	return 1.0 + e * _cfg("paciencia_por_estrela", 0.04)


static func mult_gorjeta(e: float) -> float:
	return 1.0 + e * _cfg("gorjeta_por_estrela", 0.05)


static func texto_estrelas(e: float) -> String:
	var n := clampi(int(round(e)), 0, 5)
	return "★".repeat(n) + "☆".repeat(5 - n)
