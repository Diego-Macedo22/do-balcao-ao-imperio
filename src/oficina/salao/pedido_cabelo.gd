class_name PedidoCabelo
extends RefCounted
## O que o freguês quer no cabelo e como ele chegou. Um pedido = {id, estilo, tinta, onde, quesitos, livre, inicio, alvo, modelo, masc}:
## `inicio` e `alvo` são dois CabeloVivo, e o serviço é levar um até o outro. Cada serviço de cabelo diz o que sorteia na chave
## "cabelo" de data/servicos/salao.json. Também mora aqui o que falta fazer (`falta`): é dele que saem o tutorial, a dica e o robô.

const MASCULINOS := ["2", "7", "8", "9", "10", "11", "12", "14", "16", "18", "20", "22", "24", "25", "27", "29"]
const TINTAS := {"preto": "#2B2730", "castanho": "#5B3A29", "chocolate": "#7E4A2C", "cobre": "#C4622D", "ruivo": "#A3402E", "mel": "#C98F3C", "loiro": "#E8C878",
	"platinado": "#EDE6DA", "vinho": "#7A2A3F", "rosa": "#E87FA6", "roxo": "#8E5BA6", "azul": "#4A7BD0", "turquesa": "#3FA9A0", "verde": "#5FA05A"}
const NATURAIS := ["preto", "castanho", "chocolate", "cobre", "ruivo", "mel", "loiro", "platinado", "vinho"]
const FANTASIA := ["rosa", "roxo", "azul", "turquesa", "verde", "platinado"]
const FIAPO := 36  # sobrar só isto de pontos é já estar feito: ninguém caça fio escondido
const AJUDA := [3, 8, 18]  # quantos cabelos já feitos até cada degrau de ajuda sumir


static func eh(id: String) -> bool:
	return Servicos.servico(id).has("cabelo")


static func masculino(modelo: String) -> bool:
	return modelo.trim_prefix("cliente_normal_") in MASCULINOS or modelo == "cliente_apressado"


## Quantos cabelos o dono já fez (qualquer serviço de cabelo).
static func feitos() -> int:
	var n := 0
	for id: String in Servicos.do_ramo("salao"):
		if Servicos.do_ramo("salao")[id].has("cabelo"):
			n += Servicos.feitos(id)
	return n


## 0 = tutorial guiado; 1 = linhas e ferramenta marcada; 2 = só a lista do pedido; 3 = mestre, nem o que já está certo ele conta.
static func nivel() -> int:
	var n := feitos()
	return AJUDA.filter(func(x): return n >= x).size()


## Sem freguês na loja (encomenda, Demo & Testes): alguém da cidade vem só pra isso.
static func avulso(id: String, semente := -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente >= 0 else randi()
	var k := rng.randi_range(1, 30)
	var modelo := "cliente_normal" + ("" if k == 1 else "_%d" % k)
	var corpo := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6))
	var r := novo(id, corpo, modelo, semente)
	corpo.free()
	return r


static func novo(id: String, corpo: Node3D, modelo: String, semente := -1) -> Dictionary:
	var d: Dictionary = Servicos.servico(id, "salao").get("cabelo", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente >= 0 else randi()
	var masc := masculino(modelo)
	var cores := Penteado.cores_de(corpo)
	if cores.is_empty():
		cores = [Color("#5B3A29"), Color("#D9986C")]
	var lista: Array = d.get("m" if masc else "f", d.get("f", ["chanel|liso"]))
	var estilo: String = lista[rng.randi() % lista.size()]
	var quesitos: Array = d["quesitos"]
	var corte := quesitos.has("comprimento")
	var alvo := CabeloVivo.de_estilo(estilo, cores[0], cores[1])
	var r := {"id": id, "estilo": estilo, "quesitos": quesitos, "livre": bool(d.get("livre", false)), "modelo": modelo, "masc": masc, "tinta": "", "onde": "tudo"}
	# --- a cor
	if d.has("cor"):
		var nomes: Array = (NATURAIS if d["cor"] == "natural" else FANTASIA).filter(func(x): return CabeloVivo.distancia(Color(TINTAS[x]), cores[0]) > 0.34)
		r["tinta"] = nomes[rng.randi() % nomes.size()]
		r["onde"] = (d.get("onde", ["tudo"]) as Array)[rng.randi() % (d.get("onde", ["tudo"]) as Array).size()]
		if r["onde"] == "pontas" and alvo.nuca() > 0.06:  # cabelo curto não tem ponta pra pintar
			r["onde"] = "mechas"
		pintar_onde(alvo, Color(TINTAS[r["tinta"]]), r["onde"])
	# --- como ele chega
	var textura: int = alvo.tex[0]
	var outra := textura
	if quesitos.has("textura"):
		outra = [0, 1, 0, 3, 2][textura] if textura != 0 else [1, 3, 2][rng.randi() % 3]
	var ini: CabeloVivo
	if d.has("vem"):  # chega com outro cabelo: curto que quer crescer, careca arrependido
		var v: Array = d["vem"]
		ini = CabeloVivo.de_estilo(v[rng.randi() % v.size()], cores[0], cores[1])
		ini.tex.fill(outra)
	elif corte and masc:
		ini = CabeloVivo.de_estilo("blackinho" if textura >= 2 else "surfista", cores[0], cores[1])
		ini.tex.fill(outra)
		for i in ini.alt.size():
			ini.alt[i] = maxf(ini.alt[i], alvo.alt[i] + 0.03)
	else:
		ini = alvo.copiar()
		ini.cor.fill(cores[0])
		ini.tex.fill(outra)
		ini.preso = ""
		ini.sentido = 0
		if corte:
			var mais := 1.0
			for c in CabeloVivo.C:
				if CabeloVivo.giro(c) > 0.95:
					mais = minf(mais, alvo.comp[c])
			for c in CabeloVivo.C:
				if CabeloVivo.giro(c) > 0.95:
					ini.comp[c] = maxf(minf(mais, alvo.comp[c]) - 0.02, CabeloVivo.fim(c))
			for i in ini.alt.size():
				ini.alt[i] = alvo.alt[i] + 0.02 + (0.03 if i / CabeloVivo.C <= CabeloVivo.DOBRA and alvo.alt[i] < 0.05 else 0.0)
	if d.get("volume", false):  # chega murcho: o volume é o serviço
		for i in CabeloVivo.C * CabeloVivo.E:
			ini.alt[i] = minf(ini.alt[i], 0.045)
		r["volume"] = true
	ini.natural = outra
	if alvo.preso in CabeloVivo.PRESOS and not corte:  # cortar não faz parte: o comprimento de chegada já serve
		for c in CabeloVivo.C:
			alvo.comp[c] = ini.comp[c]
	ini.desarrumar(rng, 0.11 if corte and not d.has("vem") else 0.0, float(d.get("nos", 0.8)), float(d.get("poeira", 0.0)))
	r["inicio"] = ini
	r["alvo"] = alvo
	return r


## Onde a tinta vai: tudo, só as pontas, só o topo ou mechas.
static func pintar_onde(c: CabeloVivo, tinta: Color, onde: String) -> void:
	for i in CabeloVivo.N:
		if na_zona(i, onde, c):
			c.cor[i] = tinta
	c.tudo_sujo()


static func na_zona(i: int, onde: String, c: CabeloVivo) -> bool:
	var col := i % CabeloVivo.C
	var j := i / CabeloVivo.C
	match onde:
		"pontas": return j >= CabeloVivo.E + 2 and c.comp[col] < CabeloVivo.raiz(col) - 0.01
		"topo": return j <= CabeloVivo.DOBRA + 1
		"mechas": return j >= 2 and col % 16 < 5
	return true


## Nome curto do que ele pediu em cada quesito, pro cartão.
static func desejo(p: Dictionary, q: String) -> String:
	var partes := str(p["estilo"]).split("|")
	match q:
		"comprimento": return Dados.t("cab_estilo_" + partes[0])
		"textura": return Dados.t("cab_tex_" + partes[1])
		"cor": return Dados.t("cab_cor_" + str(p["tinta"])) + ("" if p["onde"] == "tudo" else " · " + Dados.t("cab_onde_" + str(p["onde"])))
		"preso": return Dados.t("cab_preso_" + str((p["alvo"] as CabeloVivo).preso))
	return Dados.t("cab_q_" + q)


## O que aparece na lista do cartão: altura e comprimento são uma coisa só pra quem pede ("o corte").
static func lista(p: Dictionary) -> Array:
	return (["volume"] if p.get("volume", false) else []) + (p["quesitos"] as Array).filter(func(q): return q != "altura" and not (q == "preso" and (p["alvo"] as CabeloVivo).preso == ""))


static func notas(c: CabeloVivo, p: Dictionary) -> Dictionary:
	if p["livre"]:
		return _notas_livres(c, p)
	var r := c.comparar(p["alvo"], p["quesitos"])
	if r.has("cor") and p["onde"] != "tudo":  # mecha é pouca coisa: conta por lugar, senão quem não pintou nada já levava quase tudo
		r["cor"] = _cor_por_lugar(c, p["alvo"], Color(TINTAS[p["tinta"]]))
	if p.get("volume", false):
		r["volume"] = r["altura"]
		r.erase("altura")
	elif r.has("altura") and r.has("comprimento"):
		r["comprimento"] = r["comprimento"] * 0.5 + r["altura"] * 0.5 if _tem_pendurado(c, p["alvo"]) else r["altura"]
		r.erase("altura")
	return r


static func _cor_por_lugar(c: CabeloVivo, alvo: CabeloVivo, tinta: Color) -> float:
	var s := [0.0, 0.0]
	var n := [0, 0]
	for i in range(CabeloVivo.C, CabeloVivo.N):
		if c.tem(i):
			var k := int(alvo.cor[i] == tinta)
			s[k] += 1.0 - smoothstep(0.10, 0.42, CabeloVivo.distancia(c.cor[i], alvo.cor[i]))
			n[k] += 1
	if n[0] == 0 or n[1] == 0:
		return clampf((s[0] + s[1]) / maxi(n[0] + n[1], 1) * 1.06, 0.0, 1.0)
	return clampf((s[1] / maxi(n[1], 1) * 0.65 + s[0] / maxi(n[0], 1) * 0.35) * 1.06, 0.0, 1.0)


static func _tem_pendurado(c: CabeloVivo, alvo: CabeloVivo) -> bool:
	for k in range(0, CabeloVivo.C, 3):
		if alvo.comp[k] < CabeloVivo.raiz(k) - 0.02 or c.comp[k] < CabeloVivo.raiz(k) - 0.02:
			return true
	return false


## "Me surpreenda": vale ter mudado de verdade, com capricho e com ideia.
static func _notas_livres(c: CabeloVivo, p: Dictionary) -> Dictionary:
	var r := c.comparar(p["alvo"], ["limpo", "seco", "penteado"])
	var ini: CabeloVivo = p["inicio"]
	var d := 0.0
	for k in CabeloVivo.C:
		d += absf(c.comp[k] - ini.comp[k]) * 2.0
	var h := 0.0
	var cor := 0.0
	var tex := 0.0
	for i in CabeloVivo.N:
		h += absf(c.alt[i] - ini.alt[i])
		cor += minf(CabeloVivo.distancia(c.cor[i], ini.cor[i]), 0.5)
		tex += 1.0 if c.tex[i] != ini.tex[i] else 0.0
	d = d / CabeloVivo.C + h / CabeloVivo.N * 6.0
	r["mudanca"] = clampf(d * 2.4, 0.0, 1.0)
	var ideias := 0
	ideias += int(cor / CabeloVivo.N > 0.04)
	ideias += int(tex / CabeloVivo.N > 0.15)
	ideias += int(c.preso != "")
	ideias += int(d > 0.25)
	r["ousadia"] = clampf(ideias / 2.0, 0.0, 1.0)
	return r


## 0 a 1: o quanto ele gostou. O pedido pesa mais que a limpeza.
static func satisfacao(c: CabeloVivo, p: Dictionary) -> float:
	var n := notas(c, p)
	var s := 0.0
	var t := 0.0
	for q: String in n:
		var peso := 1.0 if q in ["limpo", "seco", "penteado"] else 2.4
		s += float(n[q]) * peso
		t += peso
	return s / maxf(t, 1.0)


static func nota(sat: float) -> String:
	return "perfeito" if sat >= 0.87 else ("bom" if sat >= 0.62 else "torto")


## Quantos minutos este pedido leva, mais ou menos (aparece na ficha).
static func minutos(p: Dictionary) -> int:
	var s := 15.0 + (25.0 if p.get("volume", false) else 0.0)
	for q: String in p["quesitos"]:
		s += float({"limpo": 35, "seco": 12, "penteado": 14, "comprimento": 38, "altura": 20, "textura": 26, "cor": 34, "preso": 6, "mudanca": 50}.get(q, 10))
	return maxi(roundi(s / 60.0), 1)


# --- O que falta ------------------------------------------------------------------------------------

## O próximo passo sensato: {ferramenta, op, pontos, passo}. {} = está tudo certo. Ninguém é obrigado a seguir.
static func falta(c: CabeloVivo, p: Dictionary) -> Dictionary:
	var q: Array = p["quesitos"]
	var alvo: CabeloVivo = p["alvo"]
	var C := CabeloVivo.C
	var E := CabeloVivo.E
	if q.has("limpo"):
		var r := _passo("xampu", 0, "xampu", c, func(i): return c.sujo[i] > 0.15 and c.espuma[i] < 0.35)
		if (r["pontos"] as PackedInt32Array).size() > FIAPO:
			return r
	if c.media(c.espuma) > 0.03:
		return _passo("ducha", 0, "ducha", c, func(i): return c.espuma[i] > 0.05)
	if c.media(c.no) > 0.10:
		return _passo("pente", 0, "pentear", c, func(i): return c.no[i] > 0.08)
	if p["livre"]:
		if c.media(c.agua) > 0.12:
			return _passo("secador", 0, "secar", c, func(i): return c.agua[i] > 0.1)
		return {}
	if q.has("comprimento"):
		var cresce := PackedInt32Array()
		var corta := PackedInt32Array()
		for k in C:
			if alvo.comp[k] < c.comp[k] - 0.06:
				cresce.append((E - 1) * C + k)
			elif alvo.comp[k] > c.comp[k] + 0.03 and not _e_da_maquina(alvo, k):
				var j := E - 1
				while j < CabeloVivo.L - 1 and (CabeloVivo.y_solto(k, j) + CabeloVivo.y_solto(k, j + 1)) * 0.5 >= alvo.comp[k]:
					j += 1
				corta.append(j * C + k)
		for i in C * E:
			if c.alt[i] <= 0.012 and alvo.alt[i] > c.alt[i] * 1.3 + 0.02:  # curto demais até pro secador armar
				cresce.append(i)
		if cresce.size() > 6:
			return {"ferramenta": "tonico", "op": 0, "passo": "crescer", "pontos": cresce}
		if corta.size() > 4:
			return {"ferramenta": "tesoura", "op": 1 if str(p["estilo"]).begins_with("repicado") else 0, "passo": "cortar", "pontos": corta}
	if q.has("altura"):
		var lados := PackedInt32Array()
		var topo := PackedInt32Array()
		var s := 0.0
		for i in range(C, C * E):
			if c.alt[i] > alvo.alt[i] and c.nota_do_ponto(i, alvo) < 0.72:
				if alvo.alt[i] <= 0.0365:
					lados.append(i)
					s += alvo.alt[i]
				else:
					topo.append(i)
		if lados.size() > 5:
			var op := pente_mais_perto(s / lados.size())
			var fade := degrade_de(alvo)
			if fade >= 0:
				op = 5 + fade
			return {"ferramenta": "maquina", "op": op, "passo": "degrade" if op >= 5 else "maquina", "pontos": lados}
		if topo.size() > 5:
			return {"ferramenta": "tesoura", "op": 0, "passo": "aparar", "pontos": topo}
	if c.media(c.agua) > 0.08:
		return _passo("secador", 0, "secar", c, func(i): return c.agua[i] > 0.06)
	if q.has("altura") and not (alvo.preso in CabeloVivo.ARMADOS and c.preso != alvo.preso):
		var murcho := _passo("secador", 1, "volume", c, func(i): return i >= C and i < C * E and alvo.alt[i] > c.alt[i] and c.nota_do_ponto(i, alvo) < 0.72)
		if (murcho["pontos"] as PackedInt32Array).size() > FIAPO / 2:
			return murcho
	if q.has("cor"):
		var por := {}
		for i in CabeloVivo.N:
			if c.tem(i) and CabeloVivo.distancia(c.cor[i], alvo.cor[i]) > 0.13:
				if not por.has(alvo.cor[i]):
					por[alvo.cor[i]] = PackedInt32Array()
				(por[alvo.cor[i]] as PackedInt32Array).append(i)
		for t: Color in por:
			var pts := PackedInt32Array()
			for i in CabeloVivo.N:
				if c.tem(i) and alvo.cor[i] == t and CabeloVivo.distancia(c.cor[i], t) > 0.13:
					pts.append(i)
			if pts.size() > FIAPO and t == Color(TINTAS.get(p["tinta"], "#000000")):
				return {"ferramenta": "spray", "op": TINTAS.keys().find(p["tinta"]), "passo": "pintar" if p["onde"] == "tudo" else "pintar_" + str(p["onde"]), "pontos": pts}
	if q.has("textura"):
		var r := _passo("modelador", alvo.tex[0], "modelar", c, func(i): return i >= C and c.tex[i] != alvo.tex[i] and (i >= C * E or c.alt[i] > CabeloVivo.RENTE))
		if (r["pontos"] as PackedInt32Array).size() > FIAPO:
			return r
	if q.has("penteado") and alvo.sentido > 0 and c.sentido != alvo.sentido:
		return _passo("pente", alvo.sentido, "pentear_%d" % alvo.sentido, c, func(i): return i < C * (CabeloVivo.DOBRA + 1) and i >= C)
	if q.has("preso") and c.preso != alvo.preso:
		var arma: bool = alvo.preso in CabeloVivo.ARMADOS
		return {"ferramenta": "pomada" if arma else "elastico", "op": (CabeloVivo.ARMADOS if arma else CabeloVivo.PRESOS).find(alvo.preso), "passo": "prender", "pontos": PackedInt32Array()}
	return {}


const PENTES := [0.003, 0.008, 0.014, 0.022, 0.034]  # a altura que cada pente da máquina deixa: 0, 1, 2, 3 e 4


static func pente_mais_perto(alto: float) -> int:
	var melhor := 0
	for k in PENTES.size():
		if absf(PENTES[k] - alto) < absf(PENTES[melhor] - alto):
			melhor = k
	return melhor


## Que degradê é este cabelo (0 baixo, 1 médio, 2 alto), olhando a nuca; -1 = nenhum.
static func degrade_de(c: CabeloVivo) -> int:
	if c.preso == "moicano":
		return -1
	var melhor := -1
	var menor := 0.0035
	for q in 3:
		var s := 0.0
		for j in range(CabeloVivo.DOBRA + 1, CabeloVivo.E):
			s += absf(c.alt[j * CabeloVivo.C + CabeloVivo.C / 2] - CabeloVivo.degrade_em(q, j))
		s /= CabeloVivo.E - 1 - CabeloVivo.DOBRA
		if s < menor:
			menor = s
			melhor = q
	return melhor


static func _e_da_maquina(alvo: CabeloVivo, k: int) -> bool:
	return alvo.comp[k] >= CabeloVivo.raiz(k) - 0.006 and alvo.alt[(CabeloVivo.E - 1) * CabeloVivo.C + k] < 0.034


static func _passo(ferramenta: String, op: int, passo: String, c: CabeloVivo, f: Callable) -> Dictionary:
	var pts := PackedInt32Array()
	for i in CabeloVivo.N:
		if c.tem(i) and f.call(i):
			pts.append(i)
	return {"ferramenta": ferramenta, "op": op, "passo": passo, "pontos": pts}
