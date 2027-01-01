class_name Robotica
extends RefCounted
## A oficina de robôs da loja de tecnologia: as peças que o jogador junta, os robôs montados, os atributos que saem da montagem,
## as encomendas, a marca própria, a liga do bairro e o clube secreto. Tudo no save em Jogo.extra("robotica"); os números vêm de
## data/robotica.json (fontes_dados/robotica.py). Quem anda com o robô é SimRobo/ProvaRobo; quem desenha é ModeloRobo/PalcoRobo.
##
## peça = {m: modelo, q: conservação de 0 a 1}. robô = {id, nome, cores, pecas: {lugar: peça}, provas: {prova: pontos}, vitorias}.

const ESTACAO := "est_robotica"
const RAMO := "tecnologia"
const OPCIONAIS := ["sensor", "ferramenta"]
const MAX_ROBOS := 6
const Q_MIN := 0.25
const ATRIBUTOS := ["velocidade", "forca", "resistencia", "autonomia", "precisao", "estabilidade"]
const PROVA_MIN := 50  # pontos no teste pra uma encomenda aceitar o robô
const PRAZO := 4  # dias pra entregar uma encomenda
const CORES := ["#E8643C", "#F7C548", "#1F9E8F", "#2F6FD6", "#7B4BB7", "#E07A9A", "#8BC34A", "#F5F5F5", "#3A3D45", "#C0392B"]

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string("res://data/robotica.json"))
	return _dados


static func estado() -> Dictionary:
	var e := Jogo.extra("robotica")
	if not e.has("pecas"):
		e.merge({"pecas": [], "robos": [], "prox": 1, "marca": {"nome": "", "xp": 0}, "encomendas": {}, "ofertas": {}, "liga": {"sumo": 0, "corrida": 0, "entrega": 0}, "liga_dia": {},
			"vitorias": 0, "vendas": {"dia": -1, "n": 0, "total": 0}, "clube": {"convite": false, "achou": false, "degrau": 0, "fama": 0, "revanches": 0, "dia": -1}, "sucatas": {"dia": -1, "pegas": []},
			"consertos": 0, "kit": false})
	return e


## Já existe uma oficina de robôs (ou pode existir) nesta partida?
static func ligada() -> bool:
	return Jogo.ramo == RAMO or (Jogo.extras.has("robotica") and bool(estado()["kit"]))


# --- Peças ----------------------------------------------------------------------------------------

static func comp(modelo: String) -> Dictionary:
	return dados()["componentes"].get(modelo, {})


static func nome_peca(modelo: String) -> String:
	return Dados.t("rob_p_" + modelo)


static func pecas() -> Array:
	return estado()["pecas"]


static func nova(modelo: String, q: float) -> Dictionary:
	return {"m": modelo, "q": snappedf(clampf(q, Q_MIN, 1.0), 0.01)}


static func guardar(modelo: String, q: float) -> Dictionary:
	var p := nova(modelo, q)
	pecas().append(p)
	return p


static func valor_peca(p: Dictionary) -> float:
	return snappedf(float(comp(p["m"])["preco"]) * (0.3 + 0.7 * float(p["q"])), 1.0)


static func venda_peca(p: Dictionary) -> float:
	return maxf(snappedf(valor_peca(p) * 0.5, 1.0), 1.0)


static func vender_peca(p: Dictionary) -> void:
	if _tirar(pecas(), p):
		Jogo.receber(venda_peca(p))


## Tira a peça (ela mesma, não uma igual) da lista.
static func _tirar(lista: Array, p: Dictionary) -> bool:
	for k in lista.size():
		if is_same(lista[k], p):
			lista.remove_at(k)
			return true
	return false


static func custo_reforma(p: Dictionary) -> float:
	return maxf(snappedf(float(comp(p["m"])["preco"]) * 0.18, 1.0), 2.0)


static func pode_reformar(p: Dictionary) -> bool:
	return float(p["q"]) < 0.90


## Lixa, solda e graxa: a peça volta a render, mas nunca fica zero quilômetro.
static func reformar(p: Dictionary) -> bool:
	if not pode_reformar(p) or not Jogo.gastar(custo_reforma(p)):
		return false
	p["q"] = snappedf(minf(float(p["q"]) + 0.25, 0.92), 0.01)
	return true


## As peças guardadas que servem num lugar, da melhor pra pior.
static func que_servem(lugar: String) -> Array:
	var r := pecas().filter(func(p): return str(comp(p["m"])["lugar"]) == lugar)
	r.sort_custom(func(a, b): return valor_peca(a) > valor_peca(b))
	return r


## O primeiro dia na estação: um kit pra montar o primeiro robô na hora.
static func dar_kit() -> bool:
	if bool(estado()["kit"]):
		return false
	estado()["kit"] = true
	for m: String in dados()["kit"]:
		guardar(m, 0.8)
	return true


# --- De onde as peças vêm -------------------------------------------------------------------------

static func _sorte(oque: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%s" % [oque, Jogo.dia, Imperio.atual()])
	return rng


static func comuns() -> Array:
	return dados()["componentes"].keys().filter(func(m): return not comp(m)["raro"])


static func raras() -> Array:
	return dados()["componentes"].keys().filter(func(m): return comp(m)["raro"])


## Peças usadas de hoje (6, baratas e gastas) e, pra quem não quer esperar, qualquer comum nova pelo preço cheio.
static func ofertas() -> Array:
	var o: Dictionary = estado()["ofertas"]
	if int(o.get("dia", -1)) != Jogo.dia:
		var rng := _sorte("usadas")
		var ids := comuns()
		var r := []
		for k in 6:
			var m := str(ids.pop_at(rng.randi() % ids.size()))
			r.append({"p": nova(m, rng.randf_range(0.45, 0.85)), "foi": false})
		o = {"dia": Jogo.dia, "lista": r}
		estado()["ofertas"] = o
	return o["lista"]


static func preco_usada(o: Dictionary) -> float:
	return snappedf(valor_peca(o["p"]) * 0.85, 1.0)


static func preco_nova(modelo: String) -> float:
	return snappedf(float(comp(modelo)["preco"]) * 1.15, 1.0)


static func comprar_usada(o: Dictionary) -> bool:
	if bool(o["foi"]) or not Jogo.gastar(preco_usada(o)):
		return false
	o["foi"] = true
	pecas().append(o["p"])
	return true


static func comprar_nova(modelo: String) -> bool:
	if not comp(modelo).has("preco") or comp(modelo)["raro"] or not Jogo.gastar(preco_nova(modelo)):
		return false
	guardar(modelo, 1.0)
	return true


## Um monte de sucata: quatro peças à vista, o jogador leva duas. `chave` é de qual monte (o mesmo monte mostra sempre o mesmo).
static func sucata(chave: String) -> Array:
	var rng := _sorte("sucata" + chave)
	var ids := comuns()
	var r := []
	for k in 4:
		r.append(nova(str(ids.pop_at(rng.randi() % ids.size())), rng.randf_range(0.30, 0.75)))
	if rng.randf() < 0.06:
		var raras_ := raras()
		r[3] = nova(str(raras_[rng.randi() % raras_.size()]), rng.randf_range(0.30, 0.5))
	return r


static func sucatas_de_hoje() -> Dictionary:
	var s: Dictionary = estado()["sucatas"]
	if int(s["dia"]) != Jogo.dia:
		s["dia"] = Jogo.dia
		s["pegas"] = []
	return s


static func levar_sucata(chave: String, escolhidas: Array) -> void:
	sucatas_de_hoje()["pegas"].append(chave)
	for p: Dictionary in escolhidas:
		pecas().append(p)
	Progressao.ganhar("sucata")
	Jogo.contar("sucatas")


static func _familia(u: Dictionary) -> String:
	var n := str(u["nome"])
	for par: Array in [["pc_", "pc"], ["console", "console"], ["jogo", "console"], ["celular", "portatil"], ["notebook", "portatil"], ["tablet", "portatil"]]:
		if n.contains(par[0]):
			return par[1]
	return "outro"


## O que sai de um usado da bancada: quanto mais ele vale, mais peças e em melhor estado.
static func rende(u: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d" % [u["nome"], int(float(u["vale"]) * 10.0)])
	var ids: Array = (dados()["desmanche"][_familia(u)] as Array).duplicate()
	var r := []
	for k in mini(clampi(1 + int(float(u["vale"]) / 70.0), 2, 5), ids.size()):
		r.append(nova(str(ids.pop_at(rng.randi() % ids.size())), rng.randf_range(0.60, 0.80) + (0.12 if u["novo"] else 0.0)))
	return r


static func desmontar(u: Dictionary) -> Array:
	var r := rende(u)
	if not _tirar(Servicos.usados(), u):
		return []
	pecas().append_array(r)
	return r


## De cada dois consertos sobra uma peça boa: a que foi trocada ou a que o freguês não quis levar. Serviço perfeito, peça melhor.
static func sobra_do_conserto(id: String, nota: String) -> void:
	if Jogo.ramo != RAMO or not Servicos.estacoes().has(ESTACAO):
		return
	var e := estado()
	e["consertos"] = int(e["consertos"]) + 1
	if int(e["consertos"]) % 2 == 1:
		return
	var familia := "outro"
	for par: Array in [["pc", "pc"], ["rede", "pc"], ["console", "console"], ["jogo", "console"], ["celular", "portatil"], ["notebook", "portatil"], ["tela", "portatil"]]:
		if id.contains(par[0]):
			familia = par[1]
			break
	var lista: Array = dados()["desmanche"][familia]
	var p := guardar(str(lista[randi() % lista.size()]), {"perfeito": 0.85, "bom": 0.65, "torto": 0.45}[nota])
	Eventos.avisar(Dados.t("rob_sobrou", {"peca": nome_peca(p["m"])}), "bom")


# --- Robôs ----------------------------------------------------------------------------------------

static func robos() -> Array:
	return estado()["robos"]


static func robo(id: int) -> Dictionary:
	for r: Dictionary in robos():
		if int(r["id"]) == id:
			return r
	return {}


static func novo_robo() -> Dictionary:
	if robos().size() >= MAX_ROBOS:
		return {}
	var e := estado()
	var n := int(e["prox"])
	e["prox"] = n + 1
	var r := {"id": n, "nome": Dados.t("rob_nome_padrao", {"n": n}), "cores": [CORES[n % 6], CORES[7]], "pecas": {}, "provas": {}, "vitorias": 0}
	robos().append(r)
	return r


## Encaixa a peça (e devolve pro estoque a que estava no lugar). Robô mexido tem que ser testado de novo.
static func encaixar(r: Dictionary, p: Dictionary) -> bool:
	if not _tirar(pecas(), p):
		return false
	var antes := completo(r)
	var lugar := str(comp(p["m"])["lugar"])
	soltar(r, lugar)
	r["pecas"][lugar] = p
	r["provas"] = {}
	if not antes and completo(r) and not r.has("estreou"):
		r["estreou"] = true
		Progressao.ganhar("robo_pronto")
		Jogo.contar("robos")
	return true


static func soltar(r: Dictionary, lugar: String) -> void:
	if r["pecas"].has(lugar):
		pecas().append(r["pecas"][lugar])
		(r["pecas"] as Dictionary).erase(lugar)
		r["provas"] = {}


static func desmanchar(r: Dictionary) -> void:
	for l: String in (r["pecas"] as Dictionary).keys():
		soltar(r, l)
	robos().erase(r)


static func faltam(r: Dictionary) -> Array:
	return (dados()["lugares"] as Array).filter(func(l): return not OPCIONAIS.has(l) and not r["pecas"].has(l))


static func completo(r: Dictionary) -> bool:
	return not r.is_empty() and faltam(r).is_empty()


## O que a montagem dá. Números de verdade (kg, N, m/s, segundos), que o SimRobo usa pra andar, e `pontos` de 0 a 100 pra mostrar.
static func atributos(r: Dictionary) -> Dictionary:
	var c := {}
	var q := {}
	var peso := 1.0
	for l: String in dados()["lugares"]:
		var p: Dictionary = r["pecas"].get(l, {})
		c[l] = comp(p["m"]) if not p.is_empty() else {}
		q[l] = 0.62 + 0.38 * float(p.get("q", 1.0))  # peça gasta rende até um terço a menos
		peso += float(c[l].get("peso", 0.0))
	var base: Dictionary = c["base"]
	var motor: Dictionary = c["motor"]
	var eng: Dictionary = c["engrenagem"]
	var fer: Dictionary = c["ferramenta"]
	var perda: float = float(c["cabo"].get("perda", 0.3)) / q["cabo"]
	var forca: float = float(motor.get("forca", 0.0)) * float(eng.get("forca", 0.0)) * q["motor"] * q["engrenagem"] * (1.0 - perda * 0.5)
	var aderencia: float = float(base.get("atrito", 0.1)) * (0.7 + 0.3 * q["base"]) * peso * 9.8 * 0.82
	var vel: float = float(motor.get("vel", 0.0)) * float(eng.get("vel", 0.0)) * float(base.get("vel", 0.0)) * (0.5 + 0.5 * q["motor"]) / (1.0 + maxf(peso - 4.0, 0.0) * 0.045)
	var consumo := 0.05
	var prec := 0.0
	var estab := 0.0
	for l: String in c:
		consumo += float(c[l].get("consumo", 0.0))
		prec += float(c[l].get("prec", 0.0)) * q[l]
		estab += float(c[l].get("estab", 0.0))
	prec += 12.0 * float(base.get("giro", 0.0))
	consumo *= (0.72 + 0.055 * peso) * (1.0 + perda)
	var autonomia: float = float(c["bateria"].get("carga", 0.0)) * q["bateria"] / consumo
	estab = clampf(estab + peso * 0.025 - maxf(vel - 2.5, 0.0) * 0.08, 0.05, 1.0)
	var resist: float = float(c["carcaca"].get("resist", 4.0)) * q["carcaca"] + peso * 1.2
	prec = clampf(prec, 0.0, 100.0)
	return {"peso": peso, "forca": forca, "aderencia": aderencia, "vel": vel, "consumo": consumo, "autonomia": autonomia, "precisao": prec, "estabilidade": estab, "resistencia": resist,
		"giro": (2.4 + prec * 0.05) * float(base.get("giro", 0.0)), "faz": c["sensor"].get("faz", []), "acao": str(fer.get("acao", "")), "cabe": int(fer.get("cabe", 0)), "alcance": float(fer.get("alcance", 0.0)),
		"impulso": float(fer.get("impulso", 1.0)) * (0.6 + 0.4 * q["ferramenta"]), "espera": float(fer.get("espera", 0.0)), "carga": float(c["bateria"].get("carga", 0.0)) * q["bateria"],
		"pontos": {"velocidade": _ponto(vel / 4.2), "forca": _ponto(minf(forca, aderencia) / 60.0), "resistencia": _ponto(resist / 95.0), "autonomia": _ponto(autonomia / 110.0), "precisao": _ponto(prec / 100.0), "estabilidade": _ponto(estab)}}


static func _ponto(v: float) -> int:
	return clampi(roundi(v * 100.0), 0, 100)


static func valor_pecas(r: Dictionary) -> float:
	var v := 0.0
	for p: Dictionary in (r["pecas"] as Dictionary).values():
		v += valor_peca(p)
	return v


## Cada uso gasta um pouco das peças; apanhar gasta mais. Devolve se alguma passou do ponto (pra avisar).
static func gastar_pecas(r: Dictionary, dano: float) -> bool:
	var ruim := false
	for p: Dictionary in (r["pecas"] as Dictionary).values():
		p["q"] = maxf(snappedf(float(p["q"]) - 0.01 - 0.06 * dano, 0.01), Q_MIN)
		ruim = ruim or float(p["q"]) < 0.45
	return ruim


static func guardar_prova(r: Dictionary, prova: String, pontos: int) -> void:
	r["provas"][prova] = maxi(int(r["provas"].get(prova, 0)), pontos)


# --- Robôs de casa: funções, encomendas, venda e marca --------------------------------------------

static func funcoes() -> Dictionary:
	return dados()["funcoes"]


## O que a função pede e se este robô tem: [[texto, cumpre]].
static func exigencias(r: Dictionary, funcao: String, a_mais := {}) -> Array:
	var f: Dictionary = funcoes()[funcao]
	var a := atributos(r)
	var lista := []
	if f.has("acao"):
		lista.append([Dados.t("rob_pede_acao_" + str(f["acao"])), a["acao"] == f["acao"]])
	if f.has("faz"):
		lista.append([Dados.t("rob_pede_faz_" + str(f["faz"])), (a["faz"] as Array).has(f["faz"])])
	if f.has("tipo"):
		lista.append([Dados.t("rob_pede_camera"), (r["pecas"] as Dictionary).values().any(func(p): return comp(p["m"])["tipo"] == f["tipo"])])
	var quer: Dictionary = (f["quer"] as Dictionary).duplicate()
	for k: String in a_mais:
		quer[k] = maxi(int(quer.get(k, 0)), int(a_mais[k]))
	for k: String in quer:
		lista.append(["%s %d+" % [Dados.t("rob_a_" + k), int(quer[k])], int(a["pontos"][k]) >= int(quer[k])])
	lista.append([Dados.t("rob_pede_prova", {"prova": Dados.t("rob_prova_" + str(f["prova"])), "n": PROVA_MIN}), int(r["provas"].get(f["prova"], 0)) >= PROVA_MIN])
	return lista


static func serve(r: Dictionary, funcao: String, a_mais := {}) -> bool:
	return completo(r) and exigencias(r, funcao, a_mais).all(func(x): return x[1])


static func marca() -> Dictionary:
	return estado()["marca"]


static func nome_marca() -> String:
	return str(marca()["nome"]) if str(marca()["nome"]) != "" else Dados.t("rob_marca_padrao")


static func nivel_marca() -> int:
	return (dados()["marca"] as Array).filter(func(x): return int(marca()["xp"]) >= int(x)).size()


static func falar_da_marca(n: int) -> void:
	var antes := nivel_marca()
	marca()["xp"] = int(marca()["xp"]) + n
	if nivel_marca() > antes:
		Eventos.avisar(Dados.t("rob_marca_subiu", {"marca": nome_marca(), "nivel": Dados.t("rob_marca_%d" % nivel_marca())}), "bom")
		Visuais.tocar("nivel_subiu", -4.0)
	_ver_convite()


## Três pedidos por vez; cada um vale PRAZO dias e dá lugar a outro quando é entregue ou vence.
static func encomendas() -> Array:
	var e: Dictionary = estado()["encomendas"]
	if not e.has("lista"):
		e["lista"] = []
		e["n"] = 0
	var lista: Array = e["lista"]
	for x: Dictionary in lista.duplicate():
		if int(x["ate"]) < Jogo.dia:
			lista.erase(x)
	while lista.size() < 3 and int(e.get("dia", -1)) != Jogo.dia:
		e["n"] = int(e["n"]) + 1
		lista.append(_nova_encomenda(int(e["n"])))
	e["dia"] = Jogo.dia
	return lista


static func _nova_encomenda(n: int) -> Dictionary:
	var rng := _sorte("encomenda%d" % n)
	var ids := funcoes().keys()
	var f := str(ids[n % ids.size()])
	var nivel := nivel_marca()
	var a_mais := {}
	var extra := 0
	if nivel >= 2:  # marca conhecida atrai freguês mais exigente (e que paga mais)
		var k := str(ATRIBUTOS[rng.randi() % ATRIBUTOS.size()])
		extra = rng.randi_range(0, nivel - 1) * 6
		a_mais[k] = 24 + extra
	var nomes: Array = dados()["fregueses"]
	return {"n": n, "quem": str(nomes[rng.randi() % nomes.size()]), "funcao": f, "quer": a_mais, "ate": Jogo.dia + PRAZO, "cor": str(CORES[rng.randi() % 7]) if rng.randf() < 0.4 else "",
		"paga": snappedf(float(funcoes()[f]["base"]) * rng.randf_range(1.25, 1.55) * (1.0 + 0.12 * (nivel - 1)) + extra * 4.0, 5.0)}


static func cumpre(r: Dictionary, e: Dictionary) -> bool:
	return serve(r, e["funcao"], e["quer"])


## Entregou. Na cor pedida vem uma gorjeta; robô mais bem testado, também.
static func entregar(r: Dictionary, e: Dictionary) -> float:
	if not cumpre(r, e) or not (encomendas().has(e)):
		return 0.0
	var prova := int(r["provas"][funcoes()[e["funcao"]]["prova"]])
	var paga := float(e["paga"]) * (1.0 + (prova - PROVA_MIN) / 250.0)
	if str(e["cor"]) != "" and Color(str(e["cor"])).is_equal_approx(Color(str(r["cores"][0]))):
		paga *= 1.1
	paga = snappedf(paga, 1.0)
	(estado()["encomendas"]["lista"] as Array).erase(e)
	_saiu(r, paga, 12)
	return paga


static func _saiu(r: Dictionary, paga: float, fama: int) -> void:
	robos().erase(r)
	Jogo.receber(paga)
	Jogo.contar("robos_vendidos")
	Progressao.ganhar("robo_vendido")
	estado()["vendas"]["total"] = int(estado()["vendas"]["total"]) + 1
	falar_da_marca(fama)


## As funções que este robô cumpre (testado e tudo): é o que dá pra anunciar.
static func anuncios(r: Dictionary) -> Array:
	return funcoes().keys().filter(func(f): return serve(r, f)) if completo(r) else []


static func compradores_hoje() -> int:
	var v: Dictionary = estado()["vendas"]
	if int(v["dia"]) != Jogo.dia:
		v["dia"] = Jogo.dia
		v["n"] = 0
	return maxi(1 + nivel_marca() / 2 - int(v["n"]), 0)


## Quanto um robô da marca vale pra quem entra na loja.
static func preco_justo(r: Dictionary, funcao: String) -> float:
	var f: Dictionary = funcoes()[funcao]
	return snappedf(valor_pecas(r) * 1.1 + float(f["base"]) * 0.7 * int(r["provas"].get(f["prova"], 0)) / 100.0 * (1.0 + 0.15 * (nivel_marca() - 1)), 5.0)


static func vender(r: Dictionary, valor: float) -> void:
	compradores_hoje()
	estado()["vendas"]["n"] = int(estado()["vendas"]["n"]) + 1
	_saiu(r, valor, 8)


# --- Liga do bairro -------------------------------------------------------------------------------

static func rivais(prova: String) -> Array:
	return dados()["liga"][prova]


static func venceu_ate(prova: String) -> int:
	return int(estado()["liga"].get(prova, 0))


## Quanto paga vencer agora: a primeira vez, inteiro; depois, um terço e só uma vez por dia em cada modalidade.
static func premio_da_liga(prova: String, k: int) -> float:
	var p := float(rivais(prova)[k]["premio"])
	if k >= venceu_ate(prova):
		return p
	return 0.0 if int(estado()["liga_dia"].get(prova, -1)) == Jogo.dia else snappedf(p / 3.0, 1.0)


## Fim de uma disputa da liga. Devolve {premio, peca}.
static func fim_da_liga(r: Dictionary, prova: String, k: int, venceu: bool) -> Dictionary:
	if not venceu:
		return {"premio": 0.0, "peca": ""}
	var premio := premio_da_liga(prova, k)
	var primeira := k >= venceu_ate(prova)
	var peca := ""
	estado()["liga_dia"][prova] = Jogo.dia
	estado()["vitorias"] = int(estado()["vitorias"]) + 1
	r["vitorias"] = int(r["vitorias"]) + 1
	if primeira:
		estado()["liga"][prova] = k + 1
		peca = _lembranca(rivais(prova)[k]["robo"])
		guardar(peca, 0.8)
	if premio > 0.0:
		Jogo.receber(premio, "premios")
		Progressao.ganhar("robo_torneio")
	falar_da_marca(12 if primeira else 3)
	return {"premio": premio, "peca": peca}


## A melhor peça comum do robô vencido vem de lembrança.
static func _lembranca(d: Dictionary) -> String:
	var ids := (d["pecas"] as Dictionary).values().map(func(p): return str(p["m"])).filter(func(m): return not comp(m)["raro"])
	ids.sort_custom(func(a, b): return float(comp(a)["preco"]) > float(comp(b)["preco"]))
	return ids[0]


# --- Clube do Curto-Circuito ----------------------------------------------------------------------

static func clube() -> Dictionary:
	return estado()["clube"]


static func degraus() -> Array:
	return dados()["clube"]["degraus"]


static func campeao() -> bool:
	return int(clube()["degrau"]) >= degraus().size()


## Marca falada e vitórias na liga: alguém empurra um bilhete por baixo da porta.
static func _ver_convite() -> void:
	var c: Dictionary = dados()["clube"]
	if not bool(clube()["convite"]) and nivel_marca() >= int(c["marca"]) and int(estado()["vitorias"]) >= int(c["vitorias"]):
		convidar()


static func convidar() -> void:
	clube()["convite"] = true
	Eventos.avisar(Dados.t("rob_convite_chegou"), "bom")
	Visuais.tocar("brilho", -4.0)
	if Sucatas.porta_da_arena().is_empty():  # sem cidade não tem beco pra procurar
		clube()["achou"] = true


static func achar_clube() -> void:
	clube()["convite"] = true
	clube()["achou"] = true


static func rival_do_clube() -> Dictionary:
	if not campeao():
		return degraus()[int(clube()["degrau"])]
	var d: Dictionary = degraus()[(Jogo.dia + int(clube()["revanches"])) % degraus().size()]  # campeão: cada dia um pede revanche
	return d.merged(dados()["clube"]["revanche"], true)


static func pode_desafiar() -> bool:
	return not campeao() or int(clube()["dia"]) != Jogo.dia


static func fim_do_clube(r: Dictionary, venceu: bool) -> Dictionary:
	var c := clube()
	var d := rival_do_clube()
	var revanche := campeao()
	if revanche:
		c["dia"] = Jogo.dia
	if not venceu:
		return {"premio": 0.0, "peca": "", "fama": 0}
	var peca := ""
	r["vitorias"] = int(r["vitorias"]) + 1
	c["fama"] = int(c["fama"]) + int(d["fama"])
	if revanche:
		c["revanches"] = int(c["revanches"]) + 1
		if int(c["revanches"]) % 3 == 0:
			var l: Array = dados()["clube"]["entregas"]
			peca = str(l[(int(c["revanches"]) / 3 - 1) % l.size()])
	else:
		c["degrau"] = int(c["degrau"]) + 1
		peca = str(d["peca"])
		Progressao.ganhar("robo_clube", 1, str(d["id"]))
	if peca != "":
		guardar(peca, 0.95)
	Jogo.receber(float(d["premio"]), "premios")
	falar_da_marca(10)
	return {"premio": float(d["premio"]), "peca": peca, "fama": int(d["fama"])}


## O posto no clube pela fama: de novato a lenda.
static func posto() -> String:
	return Dados.t("rob_posto_%d" % [0, 10, 45, 115, 175].filter(func(x): return int(clube()["fama"]) >= x).size())
