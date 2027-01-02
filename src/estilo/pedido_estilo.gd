class_name PedidoEstilo
extends RefCounted
## Quem pede o quê no provador de cosplay e no camarim de moda. Os pedidos são feitos à mão (data/estilo/cosplay.json e moda.json); aqui
## mora o sorteio que não se repete, a febre da semana, os fregueses da casa e o que fica guardado depois de cada atendimento.
## O pedido pronto é {servico, tipo, qual, modelo, fem, gente, febre, perguntas, espelhos, look, ...o que está no json}.

const SERVICOS := {"montar_cosplay": "cosplay", "cosplay_palco": "cosplay", "montar_look": "moda", "look_festa": "moda"}
const RARIDADE := [10.0, 6.0, 3.0, 1.2]
## Com quantos atendimentos cada raridade começa a aparecer.
const LIBERA := [0, 2, 7, 14]
const PAGA_RAR := [1.0, 1.25, 1.6, 2.3]
const PAGA_DIF := [1.0, 1.0, 1.15, 1.35]
const DESCANSO := 20  # quantos atendimentos um pedido espera pra voltar (ou 60% do que a loja já pode receber, o que for menor)
const SEMANA := 7
## A febre da semana: as tribos que mais aparecem e pagam um pouco melhor.
const FEBRES := {
	"cosplay": [["herois", ["heroi", "luta"]], ["magia", ["magia", "natureza"]], ["estrelas", ["espaco", "cyber"]], ["lendas", ["medieval", "aventura", "pirata"]],
		["telhados", ["ninja", "samurai", "misterio"]], ["palcos", ["palco", "escola", "gamer", "animal"]], ["noites", ["noite", "steam"]]],
	"moda": [["sol", ["praia", "viagem"]], ["festas", ["festa", "encontro"]], ["frio", ["frio", "arte"]], ["rotina", ["trabalho", "escola", "dia"]],
		["arraial", ["campo", "danca"]], ["asfalto", ["rua", "esporte", "palco"]]],
}
const FEBRE_PAGA := 1.15
const ALBUM_PREMIO := 10  # a cada tantas páginas novas do álbum vem um presente
const CASA_CHEIA := 3  # visitas bem atendidas pra virar freguês da casa

static var _bancos := {}
static var _da_vez := {}  # contas do acervo, por coleções compradas


static func eh(id: String) -> bool:
	return SERVICOS.has(id)


static func tipo(id: String) -> String:
	return SERVICOS.get(id, "moda")


static func banco(t: String) -> Dictionary:
	if not _bancos.has(t):
		_bancos[t] = JSON.parse_string(FileAccess.get_file_as_string("res://data/estilo/%s.json" % t))
	return _bancos[t]


static func gente() -> Dictionary:
	return banco("gente")


static func chave(p: Dictionary, parte: String) -> String:
	return Dados.t("%s_%s_%s" % ["cos" if p["tipo"] == "cosplay" else "mod", p["qual"], parte])


static func febre(t: String, dia := -1) -> Array:
	var l: Array = FEBRES[t]
	return l[int((Jogo.dia if dia < 0 else dia) / SEMANA) % l.size()]


static func raridades(t: String) -> int:
	var n := Estilo.feitos(t)
	return LIBERA.filter(func(x): return n >= x).size() - 1


# --- O que dá pra receber ------------------------------------------------------------------------------

## Dá pra atender com o que a loja tem? Todas as pistas precisam de alguma peça (em algum dos jeitos certos).
static func possivel(qual: String, t: String, tudo := false) -> bool:
	return _possiveis(t, tudo).has(qual)


static func _possiveis(t: String, tudo := false) -> Dictionary:
	var k := t + ("*" if tudo else ",".join(Estilo.colecoes(t).filter(Estilo.tem_colecao)))
	if not _da_vez.has(k):
		var ids := Estilo.acervo(t, "", tudo)
		var r := {}
		var b := banco(t)
		for q: String in b:
			var jeitos := [b[q]] + (b[q].get("alt", []) as Array)
			var cabem := []
			for i in jeitos.size():
				if Estilo.cabe_conjunto(jeitos[i]["marcas"], ids):
					cabem.append(i)
			if not cabem.is_empty():
				r[q] = cabem
		_da_vez[k] = r
	return _da_vez[k]


## Peso de cada pedido agora: raridade × progresso × febre × dia especial × novidade × variedade. Quem está descansando fica de fora.
static func pesos(t: String, min_rar := 0) -> Dictionary:
	var b := banco(t)
	var e := Estilo.estado()
	var hist: Array = (e["historico"] as Dictionary).get(t, [])
	var feitas: Dictionary = e["album"]
	var teto := raridades(t)
	var livres := _possiveis(t).keys().filter(func(q): return int(b[q]["rar"]) <= maxi(teto, min_rar) and int(b[q]["rar"]) >= min_rar)
	if livres.is_empty():
		livres = _possiveis(t).keys()
	var descansa := hist.slice(-mini(DESCANSO, int(livres.size() * 0.6))) if livres.size() > 1 else []
	var ultimas := hist.slice(-3).map(func(q): return b.get(q, {}).get("tribo", ""))
	var moda_de_agora: Array = febre(t)[1]
	var festa := EventosRamo.hoje()
	var dia_grande := not festa.is_empty() and str(festa["estacao"]) == ("est_cosplay" if t == "cosplay" else "est_looks")
	var r := {}
	for q: String in livres:
		if descansa.has(q):
			continue
		var d: Dictionary = b[q]
		var rar := int(d["rar"])
		var p: float = RARIDADE[rar] * (1.0 + 0.04 * mini(Estilo.feitos(t), 30) * rar if rar > 0 else 1.0)
		if moda_de_agora.has(d["tribo"]):
			p *= 2.2
		if dia_grande and rar >= 1:
			p *= 1.8
		if t == "moda" and dia_grande and d["tribo"] in ["festa", "encontro"]:
			p *= 2.0
		var vezes := int((feitas.get(t + ":" + q, {}) as Dictionary).get("n", 0))
		p *= 2.0 if vezes == 0 else 1.0 / (1.0 + 0.35 * vezes)
		p *= pow(0.3, ultimas.count(d["tribo"]))
		if int(d["dif"]) == 3 and Estilo.feitos(t) < 5:
			p *= 0.15
		r[q] = p
	return r


static func sortear(t: String, rng: RandomNumberGenerator, min_rar := 0) -> String:
	var p := pesos(t, min_rar)
	var total := 0.0
	for q: String in p:
		total += p[q]
	var x := rng.randf() * total
	var achou := ""
	for q: String in p:
		achou = q
		x -= p[q]
		if x <= 0.0:
			break
	var h: Dictionary = Estilo.estado()["historico"]
	if not h.has(t):
		h[t] = []
	(h[t] as Array).append(achou)
	if (h[t] as Array).size() > 60:
		h[t] = (h[t] as Array).slice(-60)
	return achou


# --- O pedido pronto -----------------------------------------------------------------------------------

## Quem pode vir provar roupa: metade das vezes, no camarim de moda, é alguém que já é da casa.
static func modelos(servico: String, rng: RandomNumberGenerator) -> Array:
	if tipo(servico) == "moda" and rng.randf() < 0.55:
		return gente().values().map(func(g): return g["modelo"])
	return Traje.adultos()


static func avulso(servico: String, semente := -1, qual := "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente >= 0 else randi()
	var m := modelos(servico, rng)
	return novo(servico, str(m[rng.randi() % m.size()]), rng, qual)


static func novo(servico: String, modelo: String, rng: RandomNumberGenerator, qual := "") -> Dictionary:
	var t := tipo(servico)
	var min_rar := 1 if servico == "cosplay_palco" else 0
	if qual == "":
		qual = sortear(t, rng, min_rar)
	var p: Dictionary = (banco(t)[qual] as Dictionary).duplicate(true)
	p.merge({"servico": servico, "tipo": t, "qual": qual, "modelo": modelo, "fem": not PedidoCabelo.masculino(modelo), "gente": "", "look": {},
		"febre": (febre(t)[1] as Array).has(p["tribo"]), "perguntas": 0, "espelhos": 0, "inedito": not (Estilo.estado()["album"] as Dictionary).has(t + ":" + qual)})
	if t == "moda":
		for g: String in gente():
			if gente()[g]["modelo"] == modelo:
				_gosto(p, g)
	return p


## O freguês da casa traz o gosto dele por cima da ocasião. O que a ocasião exige ganha do que ele evita.
static func _gosto(p: Dictionary, g: String) -> void:
	var d := gente()[g] as Dictionary
	p["gente"] = g
	p["gosta"] = {"temas": d["temas"], "cores": d["cores"], "e": d.get("e", [])}
	var foge: Array = (p.get("foge", []) as Array).filter(func(x): return not d["temas"].has(x))
	for x: String in d.get("foge", []):
		if not p["quer"].has(x) and not foge.has(x):
			foge.append(x)
	p["foge"] = foge
	var evita: Array = p.get("evita", [])
	p["cores"] = p["cores"] + (d["cores"] as Array).filter(func(c): return not p["cores"].has(c) and not evita.has(c))


static func afinidade(g: String) -> int:
	return int(((Estilo.estado()["gente"] as Dictionary).get(g, {}) as Dictionary).get("feliz", 0))


static func quem(p: Dictionary) -> String:
	return Dados.t("mod_gente_" + str(p["gente"])) if str(p["gente"]) != "" else ""


static func minutos(p: Dictionary) -> int:
	return 1 + int(p["dif"])


# --- A conversa ----------------------------------------------------------------------------------------

## Quantas perguntas dá pra fazer e quantas vezes ele se olha no espelho antes da hora.
static func perguntas_max() -> int:
	return 3


static func espelhos_max(p: Dictionary) -> int:
	return 3 + mini(Servicos.estrelas(str(p["servico"])), 3)


static func cores_ditas(l: Array) -> String:
	return ", ".join(l.slice(0, 3).map(func(c): return Dados.t("cor_fam_" + str(c))))


## A resposta da pergunta n (0: uma dica, 1: as cores, 2: o que ainda falta).
static func resposta(p: Dictionary, n: int) -> String:
	if n >= 2:
		return falta(p)
	# Com o provador vazio, sugira só um caminho viável. Depois, siga a leitura do jogador.
	var cabem: Array = _possiveis(p["tipo"]).get(p["qual"], [0])
	var k := int(Estilo.avaliar(p["look"], p)["jeito"]) if not p["look"].is_empty() else 0
	var jeito := _jeito(p, k if k in cabem else int(cabem[0]))
	match n:
		0: return chave(p, str(jeito.get("dica", "dica")))
		1:
			var r := Dados.t("prov_r_cores", {"cores": cores_ditas(jeito["cores"])})
			if not (p.get("evita", []) as Array).is_empty():
				r += " " + Dados.t("prov_r_evita", {"cores": cores_ditas(p["evita"])})
			return r
	return falta(p)


## Onde está o que ainda não convenceu, em palavras de freguês.
static func falta(p: Dictionary) -> String:
	var n := Estilo.avaliar(p["look"], p)
	var marcas: Array = _jeito(p, int(n["jeito"]))["marcas"]
	for i in marcas.size():
		if not n["marcas"][i]:
			return Dados.t("prov_falta_" + _onde(marcas[i], p["tipo"]))
	return Dados.t("prov_falta_nada")


static func _jeito(p: Dictionary, k: int) -> Dictionary:
	return p if k == 0 else (p["alt"] as Array)[k - 1]


static func _onde(m: Dictionary, t: String) -> String:
	if m.has("onde"):
		return str(m["onde"][0])
	var conta := {}
	for id in Estilo.acervo(t):
		if Estilo.cumpre(m, id):
			conta[Estilo.peca(id)["lugar"]] = int(conta.get(Estilo.peca(id)["lugar"], 0)) + 1
	var melhor := "detalhe"
	for l: String in conta:
		if int(conta[l]) > int(conta.get(melhor, 0)):
			melhor = l
	return melhor


## O que ele diz na frente do espelho: {coracoes 0..5, fala}. Aponta a parte mais fraca, sem dar número.
static func no_espelho(p: Dictionary) -> Dictionary:
	var n := Estilo.avaliar(p["look"], p)
	var sat := float(n["satisfacao"])
	var pior := ""
	var perde := 0.0
	for k: String in Estilo.PARTES:
		var x: float = (1.0 - float(n[k])) * float(Estilo.VALE[k])
		if x > perde:
			perde = x
			pior = k
	var fala := Dados.t("prov_esp_otimo") if sat >= 0.88 else Dados.t("prov_esp_" + pior)
	return {"coracoes": clampi(roundi(sat * 5.4), 0, 5), "fala": fala, "sat": sat, "pior": pior}


## Reação na hora em que a peça entra: 1 gostou, -1 torceu o nariz, 0 nada. Pedido difícil não entrega.
static func reacao(p: Dictionary, id: String) -> int:
	var d := Estilo.peca(id)
	var dif := int(p["dif"])
	var melhor := Estilo.combina(d, p["quer"])
	for a: Dictionary in p.get("alt", []):
		melhor = maxf(melhor, Estilo.combina(d, a.get("quer", p["quer"])))
	if melhor >= [0.5, 0.5, 0.65, 0.85][dif]:
		return 1
	if dif < 3 and (p.get("foge", []) as Array).any(func(t): return int((d["temas"] as Dictionary).get(t, 0)) >= 2):
		return -1
	return 0


# --- O fim ---------------------------------------------------------------------------------------------

## Quanto a mais (ou a menos) este pedido paga.
static func fator(p: Dictionary) -> float:
	var f: float = PAGA_RAR[int(p["rar"])] * PAGA_DIF[int(p["dif"])]
	if p["febre"]:
		f *= FEBRE_PAGA
	if int(p["perguntas"]) == 0 and float(p.get("satisfacao", 0.0)) >= 0.8:
		f *= 1.10
	if str(p["gente"]) != "" and afinidade(str(p["gente"])) >= CASA_CHEIA:
		f *= 1.10
	return f


## Guarda tudo que o atendimento rendeu: prática, álbum, freguês da casa e as peças da coleção que foram usadas.
static func terminar(p: Dictionary) -> void:
	var e := Estilo.estado()
	var t := str(p["tipo"])
	var sat := float(p.get("satisfacao", 0.0))
	e["feitos"][t] = Estilo.feitos(t) + 1
	if sat >= 0.56:
		var k := "%s:%s" % [t, p["qual"]]
		var ficha: Dictionary = e["album"].get(k, {"n": 0, "melhor": 0.0})
		var nova := int(ficha["n"]) == 0
		ficha["n"] = int(ficha["n"]) + 1
		if sat > float(ficha["melhor"]):
			ficha["melhor"] = snappedf(sat, 0.01)
			ficha["look"] = p["look"].duplicate(true)
			ficha["modelo"] = p["modelo"]
		e["album"][k] = ficha
		if nova:
			var n := paginas(t)
			p["pagina_nova"] = true
			if n % ALBUM_PREMIO == 0:
				var premio := 150.0 + 50.0 * n / ALBUM_PREMIO
				Jogo.receber(premio)
				Progressao.ganhar("servico", 1, "", 60.0)
				Eventos.avisar(Dados.t("prov_album_premio", {"n": n, "v": Dados.reais(premio)}), "bom")
	if str(p["gente"]) != "":
		var g: Dictionary = e["gente"].get(p["gente"], {"vezes": 0, "feliz": 0})
		g["vezes"] = int(g["vezes"]) + 1
		g["feliz"] = int(g["feliz"]) + int(sat >= 0.7)
		e["gente"][p["gente"]] = g
		if int(g["feliz"]) == CASA_CHEIA and sat >= 0.7:
			Eventos.avisar(Dados.t("prov_da_casa", {"nome": quem(p)}), "bom")


static func paginas(t: String) -> int:
	return (Estilo.estado()["album"] as Dictionary).keys().filter(func(k): return str(k).begins_with(t + ":")).size()
