class_name Correio
extends RefCounted
## A conta da empresa de correios: os pacotes (de verdade, um por um), pra onde vão, o que falta fazer em cada um, as rotas, a van e
## o que aconteceu com quem viajou. A loja (LojaCorreios) só mostra o que está aqui; a unidade sem o jogador usa as mesmas contas.
## Números em data/correios.json.
##
## Fica em Mercadoria.estado()["correio"] (cada unidade tem o seu e vai no save):
##   {dia, prox, pacotes: {"12": {...}}, equip: [..], rotas: [..], veiculo, resto: {bolha, fita}, hoje: {..}, noticias: [..]}
## Pacote: {id, cont, tam (p/m/g), peso, fragil, expresso, destino, preco, dia, prazo, etapa, caixa, bolha, fita, selo, onde, lugar, pos, nota}
##   duvida: etiqueta que alguém tem de conferir na mesa; erro: o que está errado nela ("nome", "num", "cidade", "cep"); protege: 0 a 1, o
##   quanto o enchimento segura a coisa; voltou / porque: devolvido, e por quê ("carimbo", "rota", "etiqueta", "ausente")
##   etapa: recebido (falta embalar) → pronto (fechado e carimbado) → viagem | chegada (alguém vem buscar)
##   onde: balcao, mesa, chao (soltos na loja, em `pos`) | mao, braco (com alguém) | esteira (em `pos`: quem anda com ele é a RedeEsteiras)
##         | gaiola, malote, van, bolsa, estante, viagem

const SOLTOS := ["balcao", "mesa", "chao"]
const NA_MAO := ["mao", "braco"]
const TAMANHOS := ["p", "m", "g"]
const MEDIDAS := {"p": Vector3(0.26, 0.18, 0.22), "m": Vector3(0.36, 0.26, 0.30), "g": Vector3(0.48, 0.36, 0.40)}
const PAPELAO := Color("#C99A63")
const ISOPOR := Color("#F1F6F8")
const RENDE := {"bolha": 5, "fita": 10}  # quantos pacotes um rolo embala

static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = Dados._ler("res://data/correios.json")
	return _cfg


static func num(chave: String, padrao := 1.0) -> float:
	return float((cfg()["numeros"] as Dictionary).get(chave, padrao))


static func estado() -> Dictionary:
	var m := Mercadoria.estado()
	if not m.has("correio"):
		m["correio"] = {}
	var e: Dictionary = m["correio"]
	for par in [["dia", 1], ["prox", 1], ["pacotes", {}], ["equip", []], ["rotas", []], ["veiculo", "van"], ["resto", {}], ["hoje", {}], ["noticias", []], ["enviados", 0]]:
		if not e.has(par[0]):
			e[par[0]] = par[1]
	if (e["rotas"] as Array).is_empty():
		e["rotas"] = destinos().keys().filter(func(d): return float(destinos()[d]["preco"]) <= 0.0)
	return e


static func hoje(chave: String, soma := 0) -> int:
	var h: Dictionary = estado()["hoje"]
	h[chave] = int(h.get(chave, 0)) + soma
	return h[chave]


static func dia() -> int:
	return int(estado()["dia"])


# --- Destinos ---------------------------------------------------------------------------------------

static func destinos() -> Dictionary:
	return cfg()["destinos"]


static func destino(d: String) -> Dictionary:
	return destinos().get(d, destinos()["bairro"])


static func rotas() -> Array:
	return destinos().keys().filter(func(d): return (estado()["rotas"] as Array).has(d))


static func nome_destino(d: String) -> String:
	return Dados.t("cor_dest_" + d)


static func cor_destino(d: String) -> Color:
	return Color(str(destino(d)["cor"]))


## O nível (de Jogo.nivel_aqui) que uma rota, uma máquina ou um veículo pede.
static func nivel(item: Dictionary) -> int:
	var id := str(item.get("id", ""))
	for tabela: Dictionary in [destinos(), cfg()["equipamentos"], cfg()["trabalhos"]]:
		for k: String in tabela:
			if is_same(tabela[k], item):
				id = k
	return Progressao.nivel_pedido("correio", id, int(item.get("nivel", 1)), Progressao.antes_no_ramo("correios"))


## Trabalho que só aparece com a loja mais rodada: "etiqueta", "protecao", "rastrear", "carga".
static func liberado(trabalho: String) -> bool:
	return Jogo.nivel_aqui() >= nivel(cfg()["trabalhos"][trabalho])


# --- Encomendas especiais -----------------------------------------------------------------------------

## "vivo" (furos na caixa, foge se dormir aqui solto), "gelado" (isopor e gelo, derrete), "gigante" (só cabe na van), "diplomatico" (não se
## abre nem se encaixota: lacre), "volume" (móvel e aparelho grande: quem cuida é o Volume) ou "" pra encomenda comum.
static func especial(p: Dictionary) -> String:
	return str((cfg()["conteudos"].get(str(p.get("cont", "")), {}) as Dictionary).get("especial", ""))


static func gigante(p: Dictionary) -> bool:
	return especial(p) in ["gigante", "volume"]


## Viaja como veio, sem caixa em volta.
static func sem_caixa(p: Dictionary) -> bool:
	return especial(p) in ["gigante", "diplomatico", "volume"]


## O que o freguês traz: quase sempre coisa comum; de vez em quando, uma especial das que a casa já aceita.
static func _o_que_vem(rng: RandomNumberGenerator, comum := false) -> String:
	var cs: Dictionary = cfg()["conteudos"]
	var normais := cs.keys().filter(func(c): return not cs[c].has("especial"))
	if not comum and rng.randf() < num("especial", 0.0):
		var especiais := cs.keys().filter(func(c): return cs[c].has("especial") and cs[c]["especial"] != "volume" and liberado(cs[c]["especial"]))
		if not especiais.is_empty():
			return especiais[rng.randi() % especiais.size()]
	return normais[rng.randi() % normais.size()]


static func motivo(item: Dictionary) -> String:
	if Jogo.nivel_aqui() < nivel(item):
		return Dados.t("vset_nivel", {"n": Jogo.na_loja(nivel(item))})
	return "" if Jogo.dinheiro >= float(item.get("preco", 0)) else Dados.t("sem_dinheiro")


static func abrir_rota(d: String) -> bool:
	if rotas().has(d) or motivo(destino(d)) != "" or not Jogo.gastar(float(destino(d)["preco"]), "melhorias"):
		return false
	estado()["rotas"].append(d)
	Progressao.ganhar("abrir_setor", 1, "rota_" + d)
	return true


# --- Equipamento e veículo --------------------------------------------------------------------------

static func tem_equip(id: String) -> bool:
	return (estado()["equip"] as Array).has(id)


static func comprar_equip(id: String) -> bool:
	var q: Dictionary = cfg()["equipamentos"][id]
	if tem_equip(id) or motivo(q) != "" or not Jogo.gastar(float(q["preco"]), "melhorias"):
		return false
	estado()["equip"].append(id)
	Progressao.ganhar("desbloquear", 1, "cor_" + id, Progressao.xp_de_desbloquear(float(q["preco"])))
	return true


static func veiculo() -> Dictionary:
	for v: Dictionary in cfg()["veiculos"]:
		if str(v["id"]) == str(estado()["veiculo"]):
			return v
	return cfg()["veiculos"][0]


static func comprar_veiculo(id: String) -> bool:
	for v: Dictionary in cfg()["veiculos"]:
		if str(v["id"]) == id and str(estado()["veiculo"]) != id and motivo(v) == "" and Jogo.gastar(float(v["preco"]), "melhorias"):
			estado()["veiculo"] = id
			Progressao.ganhar("desbloquear", 1, "veiculo_" + id, Progressao.xp_de_desbloquear(float(v["preco"])))
			return true
	return false


# --- Pacotes ----------------------------------------------------------------------------------------

static func pacotes() -> Dictionary:
	return estado()["pacotes"]


static func pacote(id: Variant) -> Dictionary:
	return pacotes().get(str(int(id)), {})


## Todos num lugar ("gaiola"), e só os de `lugar` (a rota da gaiola), do mais antigo pro mais novo.
static func em(onde: String, lugar := "") -> Array:
	return pacotes().values().filter(func(p): return p["onde"] == onde and (lugar == "" or str(p.get("lugar", "")) == lugar))


static func soltos() -> Array:
	return pacotes().values().filter(func(p): return p["onde"] in SOLTOS)


static func por(p: Dictionary, onde: String, lugar := "", pos := Vector3.INF) -> void:
	p["onde"] = onde
	p["lugar"] = lugar
	p.erase("pos")
	if pos.is_finite():
		p["pos"] = [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)]


static func pos_de(p: Dictionary) -> Vector3:
	var a: Array = p.get("pos", [0, 0, 0])
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func tirar(p: Dictionary) -> void:
	pacotes().erase(str(int(p["id"])))


## O código colado no pacote: "K-27". Duas pessoas nunca têm o mesmo.
static func codigo(p: Dictionary) -> String:
	var n := int(p["id"])
	return "%s-%02d" % ["ABCDEFGHJKLMNPRSTUVXZ"[(n * 7) % 21], n % 100]


# --- Etiqueta ---------------------------------------------------------------------------------------

## O que o freguês escreveu na ficha: {nome, rua, num, cidade, cep}. Sai do número do pacote, não precisa ir pro save.
static func ficha(p: Dictionary) -> Dictionary:
	var n := int(p.get("id", 0))
	var nomes: Array = cfg()["enderecos"]["nomes"]
	return {"nome": nomes[(n * 13 + 5) % nomes.size()], "rua": (n * 7 + 2) % int(cfg()["enderecos"]["ruas"]) + 1, "num": 12 + (n * 37 + 11) % 880,
		"cidade": str(p["destino"]), "cep": _cep(str(p["destino"]), n)}


static func _cep(d: String, n: int) -> String:
	return "%d%04d" % [int(destino(d)["cep"]), (n * 7919 + 137) % 10000]


## Outra rota aberta, sempre a mesma pro mesmo pacote.
static func _outra_rota(p: Dictionary) -> String:
	var outras := rotas().filter(func(x): return x != str(p["destino"]))
	return outras[int(p.get("id", 0)) % outras.size()] if not outras.is_empty() else str(p["destino"])


## O que está escrito na etiqueta: a ficha, com o erro que ela tiver.
static func etiqueta(p: Dictionary) -> Dictionary:
	var f := ficha(p)
	if str(p.get("erro", "")) != "":
		f[p["erro"]] = trocado(p, str(p["erro"]))
	return f


## Como fica um campo escrito errado. `jeito`: 0, 1... dão erros diferentes (as outras opções na hora de corrigir).
static func trocado(p: Dictionary, campo: String, jeito := 0) -> Variant:
	var f := ficha(p)
	match campo:
		"num":  # dedo gordo: dois algarismos trocados
			var t := str(f["num"])
			var v := t.substr(0, t.length() - 2) + t[-1] + t[-2]
			return int(v) if jeito == 0 and int(v) != int(f["num"]) and v[0] != "0" else int(f["num"]) + 10 + jeito * 7
		"nome":  # uma vogal por outra
			var t := str(f["nome"])
			var vogais := range(t.length()).filter(func(i): return i > 0 and "aeiou".contains(t[i]))
			var i: int = vogais[(int(p.get("id", 0)) + jeito * 2) % vogais.size()]
			return t.substr(0, i) + "uaoei"["aeiou".find(t[i])] + t.substr(i + 1)
		"cidade":
			var outras := rotas().filter(func(x): return x != str(p["destino"]))
			return outras[(int(p.get("id", 0)) + jeito) % outras.size()] if not outras.is_empty() else str(p["destino"])
		"cep":
			return _cep(str(trocado(p, "cidade", jeito)), int(p.get("id", 0)))
	return f.get(campo, "")


static func cep(p: Dictionary) -> String:
	return str(etiqueta(p)["cep"])


## Alguém comparou a etiqueta com a ficha. `certa`: ficou tudo no lugar (o erro, se tinha, foi achado e corrigido).
static func conferida(p: Dictionary, certa: bool) -> void:
	p.erase("duvida")
	if certa:
		p.erase("erro")


## Pra onde ele tem de ir agora, dentro da loja: "mesa" (falta embalar), "estante" (alguém vem buscar) ou o destino do carimbo.
static func rumo(p: Dictionary) -> String:
	return {"recebido": "mesa", "chegada": "estante"}.get(str(p["etapa"]), str(p["selo"]))


## Carimbo de um lugar e endereço de outro: se viajar assim, volta. É o que a triagem tem de pegar (nome e número errados não se veem ali).
static func nao_bate(p: Dictionary) -> bool:
	return p["etapa"] == "pronto" and (str(p["selo"]) != str(p["destino"]) or str(p.get("erro", "")) in ["cep", "cidade"])


## Achado na triagem: volta pra mesa, sem carimbo, pra alguém pôr o certo.
static func refazer(p: Dictionary) -> void:
	p.merge({"etapa": "recebido", "selo": ""}, true)
	if str(p.get("erro", "")) != "":
		p["duvida"] = true
	hoje("pegos", 1)


static func conteudo(p: Dictionary) -> String:
	return Dados.t("cor_cont_" + str(p["cont"]))


static func _sorteia_destino(rng: RandomNumberGenerator) -> String:
	var soma := 0.0
	for d in rotas():
		soma += float(destino(d)["peso"])
	var x := rng.randf() * soma
	for d in rotas():
		x -= float(destino(d)["peso"])
		if x <= 0.0:
			return d
	return "bairro"


## O que um freguês traz pra despachar (ainda não entrou na lista: só depois de receber).
static func sortear(rng: RandomNumberGenerator, cont := "", dest := "", comum := false) -> Dictionary:
	var cs: Dictionary = cfg()["conteudos"]
	var qualquer := cont == ""
	if not cs.has(cont):
		cont = _o_que_vem(rng, comum)
	var c: Dictionary = cs[cont]
	var p := {"cont": cont, "tam": str(c["tam"]), "peso": snappedf(rng.randf_range(float(c["peso"][0]), float(c["peso"][1])), 0.1), "fragil": bool(c["fragil"]),
		"expresso": rng.randf() < 0.22, "destino": dest if destinos().has(dest) else _sorteia_destino(rng), "etapa": "recebido", "caixa": "", "bolha": false,
		"fita": "", "selo": "", "onde": "cliente", "lugar": "", "nota": 0.0}
	if especial(p) in ["vivo", "gelado", "diplomatico"]:
		p["expresso"] = true
	p["preco"] = preco(p)
	if qualquer and not especial(p) in ["diplomatico", "volume"] and liberado("etiqueta") and rng.randf() < num("duvida", 0.3):
		p["duvida"] = true
		if rng.randf() < num("duvida_erra", 0.65):
			p["erro"] = ["cidade", "cep", "num", "nome"][mini(rng.randi() % 4, 1 + int(estado().get("conferidos", 0)) / 3)]  # os primeiros são os fáceis de ver
	return p


## Peso x distância x pressa.
static func preco(p: Dictionary) -> float:
	var t: Dictionary = cfg()["tarifa"]
	var v := (float(t["base"]) + float(t["por_kg"]) * float(p["peso"])) * float(destino(p["destino"])["mult"]) * (float(t["expresso"]) if p["expresso"] else 1.0)
	return snappedf(v * float((cfg()["conteudos"].get(str(p.get("cont", "")), {}) as Dictionary).get("extra", 1.0)) * Jogo.preco_mult, 0.5)


## Pagou: o pacote ganha número e passa a ser responsabilidade da casa.
static func receber(p: Dictionary) -> Dictionary:
	var e := estado()
	p["id"] = int(e["prox"])
	e["prox"] = int(e["prox"]) + 1
	p["dia"] = dia()
	p["prazo"] = dia() + int(destino(p["destino"])["dias"]) + (0 if p["expresso"] else 2)
	pacotes()[str(p["id"])] = p
	hoje("recebidos", 1)
	return p


## Encomenda que chegou de fora pra alguém da cidade vir buscar.
static func chegar(rng: RandomNumberGenerator) -> Dictionary:
	var p := receber(sortear(rng, "", "", true))
	p.merge({"etapa": "chegada", "caixa": p["tam"], "bolha": p["fragil"], "fita": "bom", "selo": "bairro", "destino": "bairro", "preco": 0.0, "prazo": dia() + int(num("guarda_dias", 5))}, true)
	hoje("recebidos", -1)
	for k in ["duvida", "erro"]:
		p.erase(k)
	return p


# --- Embalar ----------------------------------------------------------------------------------------

## Gasta do estoque da papelaria; acabou, compra avulsa na hora, mais cara. true = tinha.
static func gastar_material(prod: String) -> bool:
	if RENDE.has(prod):
		var r: Dictionary = estado()["resto"]
		if int(r.get(prod, 0)) > 0:
			r[prod] = int(r[prod]) - 1
			return true
		r[prod] = int(RENDE[prod]) - 1
	for c in (Mercadoria.produto(prod).get("cores", [[]]) as Array).size():
		if Mercadoria.tirar(Mercadoria.chave(prod, c, "U")):
			Mercadoria.registrar_venda(prod, 0.0)  # conta no custo do dia e no giro: é assim que a compra seguinte sabe
			return true
	var v := snappedf(float(Mercadoria.produto(prod).get("custo", 3.0)) * float(cfg()["tarifa"]["avulsa"]), 0.1)
	if Jogo.dinheiro >= v:
		Jogo.gastar(v, "compras")
	Mercadoria.registrar_falta(prod)
	return false


static func quantos_tem(prod: String) -> int:
	return Mercadoria.na_reserva(prod) * int(RENDE.get(prod, 1)) + int(estado()["resto"].get(prod, 0))


## Fecha e carimba. `caixa`: p/m/g; `fita`: nota do lacre; `selo`: o destino carimbado (pode ser o errado!).
## `enchimento`: "bolha" (do estoque), "papel" ou "flocos" (comprados por punhado); `protege`: 0 a 1.
static func embalar(p: Dictionary, caixa: String, bolha: bool, fita: String, selo: String, enchimento := "bolha", protege := 1.0) -> void:
	if str(p["caixa"]) == "" and not sem_caixa(p):  # o que voltou por endereço errado já está na caixa: só leva carimbo novo
		if especial(p) == "gelado":
			Jogo.gastar(minf(num("isopor", 2.0), maxf(Jogo.dinheiro, 0.0)), "compras")
		else:
			gastar_material("caixa_" + caixa)
		gastar_material("fita")
		if bolha and enchimento == "bolha":
			gastar_material("bolha")
		elif bolha:
			Jogo.gastar(minf(float(cfg()["protecoes"][enchimento].get("custo", 1.0)), maxf(Jogo.dinheiro, 0.0)), "compras")
		if bolha and p["fragil"]:
			p["protege"] = protege
	p.merge({"etapa": "pronto", "caixa": caixa, "bolha": bolha, "fita": fita, "selo": selo}, true)
	hoje("embalados", 1)


# --- Despachar --------------------------------------------------------------------------------------

static func na_van() -> int:
	return em("van").size()


## Em lugares; com o peso no limite, não cabe mais nada.
static func cabe_na_van() -> int:
	return maxi(int(veiculo()["cabe"]) - lugares_na_van(), 0) if peso_na_van() < float(veiculo().get("kg", 9999.0)) else 0


static func _lugares(p: Dictionary) -> int:
	return int(num("ocupa_volume" if Volume.eh(p) else "ocupa_gigante", 3)) if gigante(p) else 1


## Inclua a peça candidata tanto no peso quanto no espaço necessário.
static func ha_lugar(p: Dictionary) -> bool:
	return not p.is_empty() and cabe_na_van() >= _lugares(p) and peso_na_van() + float(p["peso"]) <= float(veiculo().get("kg", 9999.0))


## O gigante ocupa por três.
static func lugares_na_van() -> int:
	var n := 0
	for p in em("van"):
		n += _lugares(p)
	return n


static func peso_na_van() -> float:
	var v := 0.0
	for p in em("van"):
		v += float(p["peso"])
	return v


## Da primeira parada pra última: a mais perto primeiro.
static func rotas_da_van() -> Array:
	var r := {}
	for p in em("van"):
		r[p["lugar"]] = true
	var l := r.keys()
	l.sort_custom(func(a, b): return float(destino(a)["combustivel"]) < float(destino(b)["combustivel"]))
	return l


static func combustivel() -> float:
	var v := 0.0
	for d in rotas_da_van():
		v += float(destino(d)["combustivel"])
	return v


## A van sai: tudo que está nela viaja pela rota em que foi posto. `em_ordem`: carga arrumada na ordem das paradas gasta menos combustível.
static func despachar(em_ordem := false) -> int:
	var lista := em("van")
	if lista.is_empty():
		return 0
	var v := combustivel() * (num("combustivel_ordem", 0.75) if em_ordem else 1.0)
	Jogo.dinheiro -= v
	Jogo.registro["compras"] = float(Jogo.registro.get("compras", 0.0)) + v
	Jogo.lancar("compras", -v)
	Mercadoria.hoje()["cmv"] = float(Mercadoria.hoje()["cmv"]) + v
	Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
	for p: Dictionary in lista:
		_viajar(p, str(p["lugar"]))
	hoje("despachados", lista.size())
	estado()["enviados"] = int(estado()["enviados"]) + lista.size()
	return lista.size()


static func _viajar(p: Dictionary, rota: String) -> void:
	Progressao.serviu("rota_" + rota)
	por(p, "viagem", rota)
	if p.has("cobrado"):  # o dono veio perguntar e ele saiu no mesmo dia
		p["nota"] = clampf(float(p["nota"]) + 0.4, 1.0, 5.0)
	for k in ["voltou", "porque", "cobrado"]:
		p.erase(k)
	p["etapa"] = "viagem"
	p["chega"] = dia() + int(destino(rota)["dias"]) - (1 if p["expresso"] and int(destino(rota)["dias"]) > 1 else 0)


## O que está errado nele e só se descobre no fim da viagem: "carimbo", "rota" (carimbo certo, gaiola errada), "etiqueta" ou "".
static func porque_volta(p: Dictionary) -> String:
	if str(p["selo"]) != str(p["destino"]):
		return "carimbo"
	if str(p["lugar"]) != str(p["destino"]):
		return "rota"
	return "etiqueta" if str(p.get("erro", "")) != "" else ""


## Volta pra loja: carimbo e etiqueta errados passam na mesa de novo; rota errada e dono fora de casa é só pôr na gaiola certa.
static func devolver(p: Dictionary, porque: String) -> void:
	p.merge({"voltou": true, "porque": porque, "prazo": dia() + 3}, true)
	if porque in ["carimbo", "etiqueta"]:
		p.merge({"etapa": "recebido", "selo": ""}, true)
		if porque == "etiqueta":
			p["duvida"] = true
	else:
		p["etapa"] = "pronto"


## Como esse pacote se sai na viagem: "ok", "quebrou", "derreteu" ou "voltou".
static func fim_da_viagem(p: Dictionary, rng: RandomNumberGenerator) -> String:
	if Volume.eh(p):
		Volume.viagem_sozinha(p, rng)
		return "quebrou" if Volume.quebrada(p) else "ok"
	if porque_volta(p) != "":
		return "voltou" if especial(p) != "gelado" else "derreteu"  # sorvete não aguenta passear
	var risco := 0.0
	if p["fragil"]:
		risco += 0.65 * (1.0 - (float(p.get("protege", 1.0)) if p["bolha"] else 0.0))
	if p.get("caiu", false) and p["fragil"]:
		risco += 0.2
	if especial(p) == "gelado":
		risco += 0.6 * (1.0 - float(p.get("gelo", 1.0)))
	if not sem_caixa(p):
		risco += {"torto": 0.22, "": 0.3}.get(str(p["fita"]), 0.0)
	if rng.randf() < risco:
		return "quebrou" if especial(p) != "gelado" else "derreteu"
	return "voltou" if not p.has("tentou") and especial(p) != "gelado" and liberado("rastrear") and rng.randf() < num("ausente", 0.0) else "ok"


## Fim do dia: quem chegou, chegou; quem voltou, voltou; quem ficou parado além do prazo reclama. Devolve quanto saiu do caixa.
## As novidades ficam em estado()["noticias"] pra loja mostrar de manhã.
static func virar_dia(rng: RandomNumberGenerator, saudar := true) -> float:
	var e := estado()
	var devolve := 0.0
	var nov := []
	e["dia"] = dia() + 1
	for p: Dictionary in pacotes().values():
		if p["onde"] in ["malote", "bolsa"]:
			por(p, "gaiola", str(p["lugar"]) if p["onde"] == "malote" else "bairro")
		if p["etapa"] == "viagem":
			if dia() < int(p["chega"]):
				continue
			var fim := fim_da_viagem(p, rng)
			if fim != "voltou":
				anotar(p, fim)
			match fim:
				"ok":
					if saudar:
						Acontecimentos.registrar("pacote_entregue", {"cont": p["cont"], "destino": p["destino"], "cod": codigo(p)})
						if float(p["nota"]) >= 4.6 and rng.randf() < 0.15:
							Acontecimentos.registrar("correio_elogio", {"cont": p["cont"], "destino": p["destino"]})
							Jogo.reputacao = minf(Jogo.reputacao + 0.03, 5.0)
					nov.append(["ok", p["cont"], p["destino"]])
					tirar(p)
				"quebrou", "derreteu":
					devolve += float(p["preco"]) + num("multa")
					Jogo.penalizar_reputacao(0.06)
					Acontecimentos.registrar("pacote_perdido", {"cont": p["cont"], "destino": p["destino"], "como": "quebrou"})
					nov.append([fim, p["cont"], p["destino"]])
					tirar(p)
				"voltou":  # vem na van da manhã, com faixa de devolvido e o motivo escrito: cada um se conserta de um jeito
					var porque := porque_volta(p)
					if porque == "":  # não tinha ninguém em casa: não é culpa da loja, é mandar de novo
						porque = "ausente"
						p["tentou"] = true
					else:
						devolve += num("multa")
						Jogo.penalizar_reputacao(0.03)
					nov.append(["voltou_" + porque, p["cont"], p["lugar"]])
					devolver(p, porque)
					por(p, "chao", "", lugar_na_calcada(em("chao").size()))
			continue
		if p.has("cobrado"):  # prometeu pro dono e não mandou
			p.erase("cobrado")
			Jogo.penalizar_reputacao(0.03)
			nov.append(["cobrado", p["cont"], p["destino"]])
		var noite := passar_a_noite(p)
		if noite != "":
			nov.append([noite, p["cont"], p["destino"]])
			if noite == "fugiu":  # sem caixa não fica em gaiola nem van: está na calçada, a caminho
				por(p, "chao", "", lugar_na_calcada(em("chao").size()))
			if noite == "derreteu":
				devolve += float(p["preco"])
				Jogo.penalizar_reputacao(0.03)
				anotar(p, noite)
				tirar(p)
				continue
		var atraso := dia() - int(p["prazo"])
		if atraso <= 0:
			continue
		if p["etapa"] == "chegada":  # ninguém veio: volta pra quem mandou
			tirar(p)
		elif atraso >= 4:
			devolve += float(p["preco"])
			Jogo.penalizar_reputacao(0.08)
			Acontecimentos.registrar("pacote_perdido", {"cont": p["cont"], "destino": p["destino"], "como": "esquecido"})
			nov.append(["esquecido", p["cont"], p["destino"]])
			tirar(p)
		else:
			Jogo.penalizar_reputacao(0.02)
			nov.append(["atrasado", p["cont"], p["destino"]])
	var quantos := num_lista("chegadas", rng)
	if em("estante").size() + em("chao").size() < 14:
		for i in quantos:
			por(chegar(rng), "chao", "", lugar_na_calcada(em("chao").size()))
	e["noticias"] = nov
	e["hoje"] = {}
	Jogo.dinheiro -= devolve
	if devolve > 0.0:
		Jogo.lancar("compras", -devolve)
	return devolve


## A encomenda especial que dormiu na loja. Pronta, aguenta uma noite; solta, nenhuma. "fugiu" (o caracol: volta pra fazer os furos de
## novo), "derreteu" ou "".
static func passar_a_noite(p: Dictionary) -> String:
	var esp := especial(p)
	if not esp in ["vivo", "gelado"] or not p["etapa"] in ["recebido", "pronto"]:
		return ""
	p["noites"] = int(p.get("noites", 0)) + 1
	if int(p["noites"]) <= (1 if p["etapa"] == "pronto" else 0):
		return ""
	if esp == "gelado":
		return "derreteu"
	p.merge({"etapa": "recebido", "caixa": "", "selo": "", "noites": 0}, true)
	p["nota"] = maxf(float(p["nota"]) - 0.6, 1.0)
	return "fugiu"


## O que já teve fim fica um tempo no livro: é o que o rastreio responde.
static func anotar(p: Dictionary, como: String) -> void:
	var e := estado()
	if not e.has("livro"):
		e["livro"] = []
	(e["livro"] as Array).append({"id": int(p["id"]), "cont": p["cont"], "destino": p["destino"], "dia": dia(), "como": como, "expresso": false})
	while (e["livro"] as Array).size() > 24:
		(e["livro"] as Array).pop_front()


static func livro() -> Array:
	return estado().get("livro", [])


## Em que pé está: "loja", "estrada" ou "entregue".
static func pe(p: Dictionary) -> String:
	if p.has("como"):
		return "entregue"
	return "estrada" if p.get("etapa", "") == "viagem" else "loja"


## Alguém que pode vir perguntar pelo pacote que mandou: em viagem, parado aqui de um dia pro outro ou entregue há pouco.
static func perguntavel(rng: RandomNumberGenerator) -> Dictionary:
	var l := pacotes().values().filter(func(p): return p["etapa"] == "viagem" or p["etapa"] in ["recebido", "pronto"] and int(p["dia"]) < dia() and not p.has("cobrado"))
	l += livro().filter(func(p): return p["como"] == "ok")
	return l[rng.randi() % l.size()] if not l.is_empty() else {}


static func num_lista(chave: String, rng: RandomNumberGenerator) -> int:
	var a: Array = cfg()["numeros"][chave]
	return rng.randi_range(int(a[0]), int(a[1]) + int(Jogo.layout.get("ampliacao", 0)))


## Onde a van da manhã deixa as coisas: fileirinhas na calçada, do lado da porta.
static func lugar_na_calcada(i: int) -> Vector3:
	return Vector3(2.7 + (i % 5) * 0.58, 0.0, 10.4 - (i / 5) * 0.6)


## Quem estava com alguém quando a loja fechou (ou o jogo salvou no meio): volta pra um lugar de verdade.
static func recolher(lugar_solto: Vector3) -> void:
	for p: Dictionary in pacotes().values():
		for k in ["reservado", "com", "dono"]:  # o que era de alguém que não está mais aqui
			p.erase(k)
		if p["onde"] in NA_MAO:
			por(p, "chao", "", lugar_solto + Vector3(0.45 * (int(p["id"]) % 4), 0, 0) if not Volume.eh(p) else Volume.LUGARES[int(p["id"]) % 3])
		elif p["onde"] == "malote":
			por(p, "gaiola", str(p["lugar"]))
		elif p["onde"] == "bolsa":
			por(p, "gaiola", "bairro")


# --- Desenho ----------------------------------------------------------------------------------------

## O pacote como está agora: a coisa solta (bule, gnomo...) ou a caixa fechada, com a etiqueta na cor do carimbo.
static func visual(p: Dictionary) -> Node3D:
	if Volume.eh(p):
		return Volume.visual(p)
	var raiz := Node3D.new()
	raiz.name = "Pacote"
	var mi := MeshInstance3D.new()
	raiz.add_child(mi)
	var fechado := str(p.get("caixa", "")) != "" and not sem_caixa(p)
	if fechado:
		mi.mesh = ModeloMercadoria.malha_tipo("pacote_" + str(p["caixa"]), cor_da_caixa(p), cor_destino(p["selo"]) if str(p["selo"]) != "" else Color("#B9B2A6"))
	else:
		mi.mesh = ModeloMercadoria.malha_tipo("coisa_" + str(p["cont"]), Color.WHITE, cor_destino(p["selo"]) if sem_caixa(p) and str(p.get("selo", "")) != "" else Color.WHITE)
	if especial(p) == "diplomatico" and str(p.get("caixa", "")) != "":  # lacrada
		var c := CylinderMesh.new()
		c.top_radius = 0.034
		c.bottom_radius = 0.038
		c.height = 0.014
		c.radial_segments = 14
		c.material = Forma.material(Color("#E2574C"), 0.5)
		var cera := MeshInstance3D.new()
		cera.mesh = c
		cera.rotation.x = PI / 2.0
		cera.position = Vector3(0, 0.10, 0.068)
		raiz.add_child(cera)
	if p.get("voltou", false) and fechado:
		var m: Vector3 = MEDIDAS[p["caixa"]]
		var faixa := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(m.x * 0.62, 0.006, m.z * 0.16)
		b.material = Forma.material(Color("#D8433B"), 0.2)
		faixa.mesh = b
		faixa.position = Vector3(0, m.y + 0.004, -m.z * 0.18)
		faixa.rotation.y = 0.35
		raiz.add_child(faixa)
	return raiz


## Papelão, ou isopor branco pro que é gelado.
static func cor_da_caixa(p: Dictionary) -> Color:
	return ISOPOR if especial(p) == "gelado" else PAPELAO


static func medida(p: Dictionary) -> Vector3:
	if Volume.eh(p):
		return Volume.medida(p)
	if sem_caixa(p):
		return Vector3(0.96, 0.21, 0.21) if gigante(p) else Vector3(0.34, 0.28, 0.14)
	return MEDIDAS[p["caixa"]] if str(p.get("caixa", "")) != "" else Vector3(0.24, 0.24, 0.22) if p["tam"] != "g" else Vector3(0.36, 0.3, 0.3)


## Vários pacotes num desenho só. `lugares`: Transform3D de cada um.
static func juntar(lista: Array, lugares: Array) -> Mesh:
	if lista.is_empty():
		return null
	var temp := Node3D.new()
	for i in mini(lista.size(), lugares.size()):
		var v := visual(lista[i])
		v.transform = lugares[i]
		temp.add_child(v)
	var m: Mesh = Visuais._mesclar(temp)["mesh"]
	temp.free()
	return m


## "Bule da vovó · Serra · frágil"
static func resumo(p: Dictionary) -> String:
	var t := [conteudo(p)]
	if p["etapa"] == "chegada":
		t.push_front(codigo(p))
	else:
		t.append(nome_destino(p["destino"]))
	if p["fragil"]:
		t.append(Dados.t("cor_fragil"))
	if p["expresso"] and p["etapa"] != "chegada":
		t.append(Dados.t("cor_expresso"))
	if gigante(p):
		t.append(Dados.t("cor_so_van"))
	if p.has("cobrado"):
		t.append(Dados.t("cor_cobrado"))
	if p.has("porque"):
		t.append(Dados.t("cor_porque_" + str(p["porque"])))
	return " · ".join(t)
