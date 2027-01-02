class_name Estilo
extends RefCounted
## A cabeça do provador de cosplay e do camarim de moda: o acervo (peças e coleções), a nota de um conjunto pra um pedido e as contas
## que dizem o que já dá pra fazer com o que a loja tem. Um conjunto (look) é {lugar: {"id", "tom"}}.
## As peças saem de fontes_dados/estilo_pecas.py; os pedidos, de estilo_cosplay.py e estilo_moda.py. O sorteio fica em pedidos_estilo.gd.

const LUGARES := ["cabelo", "cabeca", "rosto", "tronco", "pernas", "pes", "costas", "detalhe", "bracos", "maos"]
## Quanto cada lugar pesa no visual: a roupa manda, o anel não.
const PESO := {"cabelo": 0.9, "cabeca": 0.8, "rosto": 0.6, "tronco": 1.5, "pernas": 0.9, "pes": 0.6, "costas": 0.8, "detalhe": 0.5, "bracos": 0.4, "maos": 0.8}
const RAMO := {"cosplay": "c", "moda": "m"}
const PARTES := ["tema", "pistas", "cores", "conjunto", "gosto"]
const VALE := {"tema": 0.34, "pistas": 0.26, "cores": 0.14, "conjunto": 0.16, "gosto": 0.10}
const NEUTRAS := ["preto", "branco", "cinza", "bege"]

static var _dados := {}
static var _familias := {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/estilo/pecas.json"))
	return _dados


static func peca(id: String) -> Dictionary:
	return (dados()["pecas"] as Dictionary).get(id, {})


static func nome(id: String) -> String:
	return Dados.t("tj_" + id)


static func cores(x: Dictionary) -> Array:
	var t: Array = peca(str(x.get("id", ""))).get("tons", [["#FFFFFF"]])
	return t[clampi(int(x.get("tom", 0)), 0, t.size() - 1)]


## O nome da família da cor: é com isso que o cliente fala ("quero vermelho"), não com código.
static func familia(h: String) -> String:
	if not _familias.has(h):
		var c := Color(h)
		var r := "cinza"
		if c.v < 0.30:
			r = "preto"
		elif c.s < 0.14:
			r = "branco" if c.v > 0.86 else "cinza"
		else:
			var g := c.h * 360.0
			if g < 15.0 or g >= 345.0:
				r = "vermelho" if c.s > 0.5 else "rosa"
			elif g < 48.0:
				if c.s < 0.48:
					r = "bege"
				elif c.v < 0.62:
					r = "marrom"
				else:
					r = "laranja" if g < 30.0 else "amarelo"
			elif g < 68.0:
				r = "amarelo" if c.v > 0.6 and c.s > 0.3 else "verde" if c.s > 0.3 else "bege"
			elif g < 170.0:
				r = "verde"
			elif g < 245.0:
				r = "azul"
			elif g < 290.0:
				r = "roxo"
			else:
				r = "rosa" if c.v > 0.6 else "vermelho" if g > 325.0 else "roxo"
		_familias[h] = r
	return _familias[h]


## As famílias da peça: a cor principal e a do detalhe (a do avesso não conta).
static func familias(x: Dictionary) -> Array:
	var c := cores(x)
	var r := [familia(str(c[0]))]
	if c.size() > 1 and not r.has(familia(str(c[1]))):
		r.append(familia(str(c[1])))
	return r


# --- O acervo da loja -------------------------------------------------------------------------------

static func estado() -> Dictionary:
	var e := Jogo.extra("estilo")
	for k in ["colecoes", "feitos", "album", "gente"]:
		if not e.has(k):
			e[k] = {}
	if not e.has("historico"):
		e["historico"] = {}
	return e


static func colecoes(tipo: String) -> Array:
	var c: Dictionary = dados()["colecoes"]
	return c.keys().filter(func(id): return c[id]["ramo"] == RAMO[tipo])


static func colecao(id: String) -> Dictionary:
	return (dados()["colecoes"] as Dictionary).get(id, {})


static func tem_colecao(id: String) -> bool:
	return float(colecao(id).get("preco", 1)) <= 0.0 or (estado()["colecoes"] as Dictionary).has(id)


static func feitos(tipo: String) -> int:
	return int((estado()["feitos"] as Dictionary).get(tipo, 0))


## "" = dá pra comprar; senão o que falta: "tem", "nivel", "pratica", "dinheiro".
static func trava(id: String, tipo: String, nivel: int) -> String:
	var c := colecao(id)
	if tem_colecao(id):
		return "tem"
	if nivel < int(c["nivel"]):
		return "nivel"
	if feitos(tipo) < int(c["pratica"]):
		return "pratica"
	if Jogo.dinheiro < int(c["preco"]):
		return "dinheiro"
	return ""


static func pecas_da_colecao(id: String) -> Array:
	var p: Dictionary = dados()["pecas"]
	return p.keys().filter(func(x): return (p[x]["colecao"] as Array).has(id))


## As peças que a loja tem pra este serviço, por lugar ("" = todas).
static func acervo(tipo: String, lugar := "", tudo := false) -> Array:
	var p: Dictionary = dados()["pecas"]
	var r := []
	for id: String in p:
		if lugar != "" and p[id]["lugar"] != lugar:
			continue
		for c: String in p[id]["colecao"]:
			if colecao(c)["ramo"] == RAMO[tipo] and (tudo or tem_colecao(c)):
				r.append(id)
				break
	return r


## Põe ou tira uma peça do conjunto respeitando o corpo: vestido e macacão cobrem as pernas.
static func por(look: Dictionary, id: String, tom := 0) -> Dictionary:
	var r := look.duplicate(true)
	var d := peca(id)
	if d.is_empty():
		return r
	r[d["lugar"]] = {"id": id, "tom": tom}
	if d.get("inteiro", false):
		r.erase("pernas")
	elif d["lugar"] == "pernas" and r.has("tronco") and peca(str(r["tronco"]["id"])).get("inteiro", false):
		r.erase("tronco")
	return r


# --- A nota -----------------------------------------------------------------------------------------

## Quanto a peça fala a língua do pedido, 0..1.
static func combina(d: Dictionary, quer: Dictionary) -> float:
	var s := 0.0
	var temas: Dictionary = d["temas"]
	for t: String in quer:
		if temas.has(t):
			s += float(temas[t]) * float(quer[t]) / 9.0
	return minf(s, 1.0)


## A peça cumpre esta pista, em algum dos tons que ela tem?
static func cumpre(m: Dictionary, id: String) -> bool:
	var lugar := str(peca(id)["lugar"])
	return range((peca(id)["tons"] as Array).size()).any(func(t): return _marca_ok(m, {lugar: {"id": id, "tom": t}}))


static func _serve(m: Dictionary, d: Dictionary) -> bool:
	if d.is_empty() or (m.has("onde") and not (m["onde"] as Array).has(d["lugar"])):
		return false
	if m.has("e") and not (m["e"] as Array).any(func(k): return (d["e"] as Array).has(k)):
		return false
	return not m.has("tema") or (m["tema"] as Array).any(func(k): return int((d["temas"] as Dictionary).get(k, 0)) >= 2)


static func _cor_ok(m: Dictionary, tom: Array) -> bool:
	return not m.has("cor") or (m["cor"] as Array).has(familia(str(tom[0])))


static func _marca_ok(m: Dictionary, look: Dictionary) -> bool:
	for x: Dictionary in look.values():
		if _serve(m, peca(str(x["id"]))) and _cor_ok(m, cores(x)):
			return true
	return false


## Cada bit é uma pista. Uma peça pode satisfazer várias de uma vez, mas só num tom.
## Guardamos combinações de pistas, não todas as combinações de roupas (até 5 pistas no catálogo).
static func cabe_conjunto(marcas: Array, ids: Array) -> bool:
	var por_lugar := {}
	for id: String in ids:
		var d := peca(id)
		var comuns := 0
		var coloridas := []
		for i in marcas.size():
			if _serve(marcas[i], d):
				if marcas[i].has("cor"):
					coloridas.append(i)
				else:
					comuns |= 1 << i
		if comuns == 0 and coloridas.is_empty():
			continue
		var lugar := "inteiro" if d.get("inteiro", false) else str(d["lugar"])
		if not por_lugar.has(lugar):
			por_lugar[lugar] = {}
		for tom: Array in d["tons"]:
			var mascara := comuns
			for i: int in coloridas:
				if _cor_ok(marcas[i], tom):
					mascara |= 1 << i
			por_lugar[lugar][mascara] = true
			if coloridas.is_empty():
				break
	# Vestido/macacão é uma alternativa à combinação de calça e blusa.
	var alcanca := {0: true}
	for lugar: String in ["pernas", "tronco"]:
		_ampliar(alcanca, por_lugar.get(lugar, {}))
	alcanca.merge(por_lugar.get("inteiro", {}))
	for lugar: String in por_lugar:
		if lugar not in ["tronco", "pernas", "inteiro"]:
			_ampliar(alcanca, por_lugar[lugar])
	return alcanca.has((1 << marcas.size()) - 1)


static func _ampliar(alcanca: Dictionary, opcoes: Dictionary) -> void:
	# keys() fixa o estado anterior, impedindo duas peças no mesmo lugar.
	for antes: int in alcanca.keys():
		for pistas: int in opcoes:
			alcanca[antes | pistas] = true


## A nota de um conjunto pra um pedido: {tema, pistas, cores, conjunto, gosto, criatividade, satisfacao, jeito, marcas}. O pedido pode ter
## mais de um jeito certo ("alt"): vale o que ficou melhor.
static func avaliar(look: Dictionary, pedido: Dictionary) -> Dictionary:
	var melhor := _avaliar(look, pedido, pedido)
	melhor["jeito"] = 0
	var k := 1
	for a: Dictionary in pedido.get("alt", []):
		var n := _avaliar(look, pedido, a)
		if float(n["satisfacao"]) > float(melhor["satisfacao"]):
			melhor = n
			melhor["jeito"] = k
		k += 1
	return melhor


static func _avaliar(look: Dictionary, pedido: Dictionary, jeito: Dictionary) -> Dictionary:
	var quer: Dictionary = jeito.get("quer", pedido["quer"])
	var r := {}
	var soma := 0.0
	var peso := 0.0
	var cor_ok := 0.0
	var cor_peso := 0.0
	var querem: Array = jeito.get("cores", pedido.get("cores", []))
	var evita: Array = pedido.get("evita", [])
	var vivas := {}
	var origem := {}
	var rara := false
	var sils := {}
	var gosta: Dictionary = pedido.get("gosta", {})
	var gosto := 0.0
	var foge := 0.0
	for lugar: String in look:
		var d := peca(str(look[lugar]["id"]))
		if d.is_empty():
			continue
		var p: float = PESO[lugar] * (1.5 if d.get("inteiro", false) else 1.0)
		var bate := combina(d, quer)
		soma += p * minf(1.0, bate * 1.35)
		peso += p
		if bate > 0.3:
			origem[d["colecao"][0]] = true
			rara = rara or int(d.get("rar", 0)) > 0
		var fam := familias(look[lugar])
		for i in fam.size():
			var q := p * (1.0 if i == 0 else 0.45)
			cor_peso += q
			if evita.has(fam[i]):
				cor_ok -= q
			elif querem.is_empty() or querem.has(fam[i]):
				cor_ok += q
			elif NEUTRAS.has(fam[i]):
				cor_ok += q * 0.55
			if not NEUTRAS.has(fam[i]) and i == 0 and lugar != "cabelo":
				vivas[fam[i]] = true
		for s in d.get("sil", []):
			sils[s] = true
		for t: String in pedido.get("foge", []):
			if int((d["temas"] as Dictionary).get(t, 0)) >= 2:
				foge += p
		for g: String in gosta.get("temas", []):
			if (d["temas"] as Dictionary).has(g):
				gosto += 0.22
		for g: String in gosta.get("e", []):
			if (d["e"] as Array).has(g):
				gosto += 0.4
		if (gosta.get("cores", []) as Array).has(fam[0]):
			gosto += 0.22
	r["tema"] = soma / peso if peso > 0.0 else 0.0
	r["cores"] = clampf(cor_ok / cor_peso * 1.12, 0.0, 1.0) if cor_peso > 0.0 else 0.0
	# as pistas
	var feitas := []
	for m: Dictionary in jeito.get("marcas", pedido.get("marcas", [])):
		feitas.append(_marca_ok(m, look))
	r["marcas"] = feitas
	r["pistas"] = float(feitas.count(true)) / feitas.size() if feitas.size() > 0 else r["tema"]
	# o conjunto: está vestido da cabeça aos pés, com silhueta e sem virar arco-íris
	var inteiro: bool = look.has("tronco") and (look.has("pernas") or peca(str(look["tronco"]["id"])).get("inteiro", false))
	var vestido := (0.45 if inteiro else 0.2 if look.has("tronco") or look.has("pernas") else 0.0) + (0.2 if look.has("pes") else 0.0)
	var enfeites := 0
	for l in ["cabelo", "cabeca", "rosto", "costas", "detalhe", "bracos", "maos"]:
		enfeites += int(look.has(l))
	var precisa := 1 + int(pedido.get("dif", 1))
	vestido += 0.35 * minf(1.0, float(enfeites) / precisa)
	if pedido.get("simples", false):  # quem pediu discreto não quer vitrine ambulante
		vestido -= 0.13 * maxi(0, enfeites - 3)
	var conj := vestido
	var quer_sil: Array = jeito.get("sil", pedido.get("sil", []))
	if not quer_sil.is_empty():
		conj *= 1.0 if quer_sil.any(func(s): return sils.has(s)) else 0.72
	if vivas.size() > (4 if quer.has("chamativo") or quer.has("circo") or quer.has("praia") else 3):
		conj *= 0.85
	r["conjunto"] = clampf(conj, 0.0, 1.0)
	r["gosto"] = clampf((minf(1.0, 0.35 + gosto) if not gosta.is_empty() else 1.0 if peso > 0.0 else 0.0) - foge / maxf(peso, 0.01) * 2.2, 0.0, 1.0)
	r["criatividade"] = clampf((origem.size() - 1) * 0.34 + (0.33 if rara else 0.0), 0.0, 1.0) * r["tema"]
	var sat := 0.0
	for k: String in PARTES:
		sat += float(VALE[k]) * float(r[k])
	# sem o tema não tem acessório que salve; e quase nu também não
	sat *= clampf(0.35 + float(r["tema"]) * 1.1, 0.0, 1.0) * (1.0 if inteiro else 0.7)
	r["satisfacao"] = clampf(sat + 0.06 * float(r["criatividade"]), 0.0, 1.0)
	return r


static func nota(sat: float) -> String:
	return "perfeito" if sat >= 0.80 else "bom" if sat >= 0.56 else "torto"


## Monta o melhor conjunto que o acervo permite (usado pelo teste, pelo Mod Menu e pelos participantes dos campeonatos).
static func montar(pedido: Dictionary, tipo: String, tudo := false, voltas := 2) -> Dictionary:
	var look := {}
	var ids := acervo(tipo, "", tudo)
	for v in voltas:
		for lugar: String in ["tronco", "pernas", "pes", "cabelo", "costas", "cabeca", "maos", "rosto", "detalhe", "bracos"]:
			var base := look.duplicate(true)
			base.erase(lugar)
			var melhor := base if lugar not in ["tronco"] else look
			var n := float(avaliar(melhor, pedido)["satisfacao"]) if not melhor.is_empty() else -1.0
			for id: String in ids:
				var d := peca(id)
				if d["lugar"] != lugar:
					continue
				for tom in (d["tons"] as Array).size():
					var t := por(look, id, tom)
					var s := float(avaliar(t, pedido)["satisfacao"])
					if s > n + 0.0001:
						n = s
						melhor = t
			look = melhor
	return look
