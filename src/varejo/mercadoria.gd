class_name Mercadoria
extends RefCounted
## A mercadoria de uma loja de prateleira: o que tem no estoque (por cor e tamanho), o que está exposto, preços, pedidos aos
## fornecedores e o que vendeu. Serve pra qualquer ramo de varejo; os produtos vêm de data/varejo/<ramo>.json.
##
## Fica em Jogo.mercadoria (cada unidade tem a sua):
##   {reserva: {"produto|cor|tam": n}, precos: {produto: R$}, custo: {produto: custo médio}, vendas: {produto: {n, valor, cmv, dias}},
##    pedidos: [{forn, dia, itens, total}], caixas: [{id, itens}], faltas: {produto: n}, parceria: {fornecedor: pontos},
##    setores: [...], oferta: [produto], hoje: {itens, valor, cmv, provas, perdas, setor: {}}}
## O que está exposto mora no móvel: layout["pecas"][k]["expo"] = [{p, c, n: {tam: qtd}}], uma entrada por vaga.
## Calçado é diferente: na parede fica um pé só de mostruário, e o par sai do estoque.


static func dados(ramo := "") -> Dictionary:
	return Dados.varejo.get(Jogo.ramo if ramo == "" else ramo, {})


static func num(chave: String, padrao := 1.0) -> float:
	return float((dados().get("numeros", {}) as Dictionary).get(chave, padrao))


static func produto(id: String) -> Dictionary:
	var p: Dictionary = (dados().get("produtos", {}) as Dictionary).get(id, {})
	return p if not p.is_empty() else _de_outro_ramo("produtos", id)


## Administrando de longe, a foto e o nome são da loja administrada, não da que está em volta do jogador.
static func _de_outro_ramo(grupo: String, id: String) -> Dictionary:
	for r: String in Dados.varejo:
		if (Dados.varejo[r].get(grupo, {}) as Dictionary).has(id):
			return Dados.varejo[r][grupo][id]
	return {}


static func tipo(id: String) -> Dictionary:
	var t := str(produto(id).get("tipo", ""))
	var d: Dictionary = (dados().get("tipos", {}) as Dictionary).get(t, {})
	return d if not d.is_empty() else _de_outro_ramo("tipos", t)


## Peça de roupa de time: "Timão Paulista · Camisa"; o resto já tem nome próprio.
static func nome(id: String) -> String:
	var p := produto(id)
	return Dados.t("vtime_camisa", {"time": p["nome"]}) if p.has("time") else str(p.get("nome", id))


static func nome_tipo(id: String) -> String:
	return Dados.t("vtipo_" + str(produto(id).get("tipo", "")))


static func descricao(id: String) -> String:
	return Dados.t("vdesc_" + str(produto(id).get("tipo", "")))


static func marca(id: String) -> Dictionary:
	return (dados().get("marcas", {}) as Dictionary).get(str(produto(id).get("marca", "")), {})


static func cor(id: String, c: int) -> Array:
	var cores: Array = produto(id).get("cores", [["#FFFFFF", "#888888"]])
	var par: Array = cores[clampi(c, 0, cores.size() - 1)]
	return [Color(str(par[0])), Color(str(par[1]))]


static func tamanhos(id: String) -> Dictionary:
	var g := str(produto(id).get("grade", tipo(id).get("grade", "unico")))
	return (dados().get("grades", {}) as Dictionary).get(g, {"U": 1})


## "" pra tamanho único: nas frases ele some.
static func texto_tam(tam: String) -> String:
	return "" if tam == "U" else Dados.t("vj_tam", {"t": tam})


static func chave(id: String, c: int, tam: String) -> String:
	return "%s|%d|%s" % [id, c, tam]


## [produto, cor, tamanho] de uma chave.
static func abrir(k: String) -> Array:
	var a := k.split("|")
	return [a[0], int(a[1]), a[2]]


# --- Estado ---------------------------------------------------------------------------------------

static func estado() -> Dictionary:
	var m: Dictionary = Jogo.mercadoria
	for par in [["reserva", {}], ["precos", {}], ["custo", {}], ["vendas", {}], ["pedidos", []], ["caixas", []], ["faltas", {}], ["parceria", {}],
			["setores", []], ["oferta", []], ["hoje", {}], ["na_mao", {}]]:
		if not m.has(par[0]):
			m[par[0]] = par[1]
	if (m["setores"] as Array).is_empty():
		m["setores"] = (dados().get("inicial", {}) as Dictionary).get("setores", []).duplicate()
	return m


static func hoje() -> Dictionary:
	var h: Dictionary = estado()["hoje"]
	for k in ["itens", "valor", "cmv", "provas", "perdas", "clientes"]:
		if not h.has(k):
			h[k] = 0
	if not h.has("setor"):
		h["setor"] = {}
	return h


static func setor_aberto(s: String) -> bool:
	return (estado()["setores"] as Array).has(s)


static func setor(s: String) -> Dictionary:
	return (dados().get("setores", {}) as Dictionary).get(s, {})


## O nível (de Jogo.nivel_aqui) que abre um setor.
static func nivel_do_setor(s: String) -> int:
	return Progressao.nivel_pedido("setores_" + Jogo.ramo, s, int(setor(s).get("nivel", 1)), Progressao.antes_no_ramo(Jogo.ramo))


## E o de um produto. O prédio grande já vem com alguns setores montados: a linha básica deles dá pra vender desde o primeiro dia.
static func nivel_do_produto(id: String) -> int:
	var p := produto(id)
	var s := str(p.get("setor", ""))
	var n := int(p.get("nivel", 1))
	if (Imperio.porte(str(Imperio.unidade(Imperio.da_vez()).get("porte", ""))).get("setores", []) as Array).has(s) and n <= int(setor(s).get("nivel", 1)) + 1:
		return 1
	return Progressao.nivel_pedido("produtos_" + Jogo.ramo, id, n, Progressao.antes_no_ramo(Jogo.ramo))


static func motivo_setor(s: String) -> String:
	if setor_aberto(s):
		return "ja"
	if Jogo.nivel_aqui() < nivel_do_setor(s):
		return "nivel"
	return "dinheiro" if Jogo.dinheiro < float(setor(s).get("preco", 0)) else ""


static func abrir_setor(s: String) -> bool:
	if motivo_setor(s) != "" or not Jogo.gastar(float(setor(s).get("preco", 0)), "compras"):
		return false
	(estado()["setores"] as Array).append(s)
	Progressao.ganhar("abrir_setor", 1, s)
	Eventos.imperio_mudou.emit()
	return true


## Dá pra comprar e vender: a casa trabalha com o setor e a empresa já chegou no nível dele.
static func liberado(id: String) -> bool:
	var p := produto(id)
	return not p.is_empty() and Jogo.nivel_aqui() >= nivel_do_produto(id) and setor_aberto(str(p.get("setor", "")))


static func produtos(so_liberados := true) -> Array:
	return (dados().get("produtos", {}) as Dictionary).keys().filter(func(k): return not so_liberados or liberado(k))


# --- Preço ----------------------------------------------------------------------------------------

static func preco_sugerido(id: String) -> float:
	return float(produto(id).get("preco", 0))


static func preco_cheio(id: String) -> float:
	return float((estado()["precos"] as Dictionary).get(id, snappedf(preco_sugerido(id) * Jogo.preco_mult, 1.0)))


## O da etiqueta: com a oferta, já com o desconto.
static func preco(id: String) -> float:
	return roundf(preco_cheio(id) * (1.0 - num("liquida", 0.3))) if em_oferta(id) else preco_cheio(id)


static func definir_preco(id: String, v: float) -> void:
	var base := preco_sugerido(id)
	estado()["precos"][id] = clampf(roundf(v), ceilf(base * num("margem_min", 0.6)), floorf(base * num("margem_max", 1.6)))


static func em_oferta(id: String) -> bool:
	return (estado()["oferta"] as Array).has(id)


static func por_em_oferta(id: String, sim: bool) -> void:
	(estado()["oferta"] as Array).erase(id)
	if sim:
		(estado()["oferta"] as Array).append(id)


static func custo(id: String) -> float:
	return float((estado()["custo"] as Dictionary).get(id, produto(id).get("custo", 0)))


## De quantos em quantos o fornecedor vende (5 camisas, 4 pares; bicicleta, uma).
static func lote(id: String) -> int:
	return maxi(int(produto(id).get("lote", 1)), 1)


## Quanto sobra de cada venda, de 0 a 1.
static func margem(id: String) -> float:
	return 1.0 - custo(id) / maxf(preco(id), 0.01)


# --- Estoque --------------------------------------------------------------------------------------

static func reserva(k: String) -> int:
	return int((estado()["reserva"] as Dictionary).get(k, 0))


static func por(k: String, n := 1) -> void:
	var r: Dictionary = estado()["reserva"]
	r[k] = int(r.get(k, 0)) + n
	if int(r[k]) <= 0:
		r.erase(k)
	_soma_de = null


static func tirar(k: String, n := 1) -> bool:
	if reserva(k) < n:
		return false
	por(k, -n)
	return true


## Quanto tem no estoque de um produto (de uma cor, se disser qual).
static func na_reserva(id: String, c := -1) -> int:
	var r: Dictionary = estado()["reserva"]
	if not is_same(r, _soma_de) or r.size() != _soma_n:  # soma uma vez só por mudança: a equipe pergunta isso o tempo todo
		_soma_de = r
		_soma_n = r.size()
		_soma = {}
		for k: String in r:
			var ate := k.rfind("|")
			var com_cor := k.left(ate)
			var so_id := com_cor.left(com_cor.rfind("|"))
			_soma[com_cor] = int(_soma.get(com_cor, 0)) + int(r[k])
			_soma[so_id] = int(_soma.get(so_id, 0)) + int(r[k])
	return int(_soma.get(id if c < 0 else "%s|%d" % [id, c], 0))


static var _soma: Dictionary = {}  # "id" e "id|cor" -> unidades no estoque
static var _soma_de: Variant = null
static var _soma_n := -1


static func exposto(id: String) -> int:
	var n := 0
	for e: Dictionary in expositores():
		for v: Dictionary in vagas(e):
			if str(v.get("p", "")) == id:
				n += na_vaga(v)
	return n


static func total(id: String) -> int:
	return na_reserva(id) + exposto(id)


static func a_caminho(id: String) -> int:
	var n := 0
	for lista in [estado()["pedidos"], estado()["caixas"]]:
		for p: Dictionary in lista:
			for k: String in p["itens"]:
				if k.begins_with(id + "|"):
					n += int(p["itens"][k])
	return n


static func volume(itens: Dictionary) -> int:
	var v := 0
	for k: String in itens:
		v += int(itens[k]) * int(tipo(abrir(k)[0]).get("vol", 1))
	return v


static func ocupado() -> int:
	return volume(estado()["reserva"])


## Quanto cabe no estoque: a base e cada estante montada.
static func capacidade(layout: Dictionary = Jogo.layout) -> int:
	var c := num("estoque_base", 40)
	for e in layout.get("pecas", []):
		c += float(Dados.peca(str(e.get("id", ""))).get("guarda", 0))
	return int(c * (1.0 + Progressao.bonus("estoque")))


static func valor_do_estoque() -> float:
	var v := 0.0
	for k: String in estado()["reserva"]:
		v += custo(abrir(k)[0]) * int(estado()["reserva"][k])
	for e: Dictionary in expositores():
		for x: Dictionary in vagas(e):
			v += custo(str(x.get("p", ""))) * na_vaga(x) if x.has("p") else 0.0
	return v


# --- Exposição ------------------------------------------------------------------------------------

## As entradas do layout que expõem mercadoria.
static func expositores(layout: Dictionary = Jogo.layout) -> Array:
	return layout.get("pecas", []).filter(func(e): return Dados.peca(str(e.get("id", ""))).has("expo"))


static func expo_de(e: Dictionary) -> Dictionary:
	return Dados.peca(str(e.get("id", ""))).get("expo", {})


static func n_vagas(e: Dictionary) -> int:
	return (expo_de(e).get("vagas", []) as Array).size()


static func vagas(e: Dictionary) -> Array:
	var n := n_vagas(e)
	if not e.has("expo"):
		e["expo"] = []
	var v: Array = e["expo"]
	while v.size() < n:
		v.append({})
	return v


static func na_vaga(v: Dictionary) -> int:
	var n := 0
	for t in v.get("n", {}):
		n += int(v["n"][t])
	return n


## Mostruário (calçado na parede, roupa no manequim): só a amostra; o que se vende sai do estoque.
static func so_amostra(e: Dictionary) -> bool:
	return bool(expo_de(e).get("amostra", false))


static func aceita(e: Dictionary, id: String, i := -1) -> bool:
	var t := tipo(id)
	if i >= 0:  # manequim: camisa em cima, calção embaixo
		var pt: Array = expo_de(e).get("vagas", [])[i] if i < (expo_de(e).get("vagas", []) as Array).size() else []
		if pt.size() > 4 and str(t.get("parte", "")) != str(pt[4]):
			return false
	var quer: Array = expo_de(e).get("aceita", [])
	return quer.has(str(t.get("onde", ""))) or (quer.has("dobrado") and bool(t.get("dobrado", false)))


static func cabe_na_vaga(e: Dictionary, id: String) -> int:
	return 0 if so_amostra(e) else maxi(int(float(tipo(id).get("cap", 4)) * float(expo_de(e).get("rende", 1.0))), 1)


## Dá pra vender o que está nesta vaga? (amostra: se tem no estoque)
static func a_venda(e: Dictionary, v: Dictionary) -> bool:
	if not v.has("p"):
		return false
	return na_reserva(str(v["p"]), int(v.get("c", 0))) > 0 if so_amostra(e) else na_vaga(v) > 0


## Quantas unidades dá pra levar agora do estoque pra vaga.
static func falta_na_vaga(e: Dictionary, i: int) -> int:
	var v: Dictionary = vagas(e)[i]
	if not v.has("p") or so_amostra(e):
		return 0
	return mini(cabe_na_vaga(e, str(v["p"])) - na_vaga(v), na_reserva(str(v["p"]), int(v.get("c", 0))))


## Leva do estoque pra vaga até `maximo`, um de cada tamanho por vez. Devolve quantas foram.
static func repor_vaga(e: Dictionary, i: int, maximo := 99) -> int:
	var v: Dictionary = vagas(e)[i]
	var falta := mini(falta_na_vaga(e, i), maximo)
	var foi := 0
	while foi < falta:
		var melhor := ""
		var menor := INF
		for t: String in tamanhos(str(v["p"])):  # o tamanho mais em falta pra quanto ele sai
			if reserva(chave(v["p"], v["c"], t)) > 0:
				var tem := (int((v["n"] as Dictionary).get(t, 0)) + 0.5) / float(tamanhos(str(v["p"]))[t])
				if tem < menor:
					menor = tem
					melhor = t
		if melhor == "":
			break
		tirar(chave(v["p"], v["c"], melhor))
		v["n"][melhor] = int((v["n"] as Dictionary).get(melhor, 0)) + 1
		foi += 1
	return foi


## Põe um produto na vaga (o que estava volta pro estoque). `id` "" esvazia.
static func arrumar_vaga(e: Dictionary, i: int, id: String, c := 0) -> void:
	esvaziar_vaga(e, i)
	if id != "" and aceita(e, id, i):
		vagas(e)[i] = {"p": id, "c": c, "n": {}}
		repor_vaga(e, i)


static func esvaziar_vaga(e: Dictionary, i: int) -> void:
	var v: Dictionary = vagas(e)[i]
	for t in v.get("n", {}):
		por(chave(v["p"], v["c"], t), int(v["n"][t]))
	vagas(e)[i] = {}


## Tudo que está exposto volta pro estoque, e cada vaga continua sendo do produto dela: a loja nova enche a vitrine à mão.
static func descer_da_vitrine() -> void:
	for e: Dictionary in expositores():
		for v: Dictionary in vagas(e):
			if not v.has("p"):
				continue
			for t: String in (v.get("n", {}) as Dictionary):
				por(chave(v["p"], v["c"], t), int(v["n"][t]))
			v["n"] = {}


## Tudo que o móvel mostra volta pro estoque (vai ser vendido ou guardado).
static func esvaziar(e: Dictionary) -> void:
	for i in n_vagas(e):
		esvaziar_vaga(e, i)


## Preenche as vagas vazias (e as que ficaram sem estoque, com `trocar`) com o que tem no estoque e ninguém está vendo: quem mais sai primeiro,
## e cada móvel puxando pro mesmo setor. Devolve quantas vagas mudou.
static func organizar(trocar := false) -> int:
	# uma vaga de cada móvel por vez (manequim primeiro): com pouco estoque, todo móvel mostra alguma coisa
	var vistos := {}
	var ordem: Array = []
	for e: Dictionary in expositores():
		var vs := vagas(e)
		var passo := 0.0 if vs.size() <= 2 else 1.0
		for i in vs.size():
			var v: Dictionary = vs[i]
			if v.has("p"):
				var k := "%s|%d" % [v["p"], int(v["c"])]
				vistos[k] = int(vistos.get(k, 0)) + 1
				if not trocar:
					continue
			ordem.append([passo + float(i) / vs.size(), ordem.size(), e, i])
	if ordem.is_empty():
		return 0
	var agora := [Jogo.ramo, Jogo.nivel_aqui(), estado()["setores"].hash(), estado()["reserva"].hash(), ordem.map(func(x): return [x[2].get("id", ""), x[3]]).hash()]
	if not trocar and agora == _nada_cabia:
		return 0  # as mesmas vagas vazias e o mesmo estoque da última vez, quando nada servia
	ordem.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	# quem pode entrar é só o que tem no estoque, e a parte da nota que não muda sai uma vez: a loja aberta chama isto toda hora
	var quem: Array = []  # [id, cor, chave, nota parada, setor]
	for id: String in produtos():
		if na_reserva(id) <= 0:
			continue
		var p := produto(id)
		var parada := float(p.get("peso", 1)) * (1.0 + float(vendas_por_dia(id)))
		for c in (p["cores"] as Array).size():
			if na_reserva(id, c) > 0:
				quem.append([id, c, "%s|%d" % [id, c], parada * (1.0 if c == 0 else 0.8), str(p["setor"])])
	var aceitam := {}  # "móvel|vaga" -> {id: aceita?}: dois móveis iguais aceitam as mesmas coisas
	var mudou := 0
	for x in ordem:
		var e: Dictionary = x[2]
		var i: int = x[3]
		var v: Dictionary = vagas(e)[i]
		if v.has("p") and (a_venda(e, v) or na_reserva(str(v["p"]), int(v["c"])) > 0):
			continue
		var do_movel := _setor_do_movel(e)
		var melhor: Array = []
		var nota := 0.0
		var este := "%s|%d" % [e.get("id", ""), i]
		if not aceitam.has(este):
			aceitam[este] = {}
		var cabe_aqui: Dictionary = aceitam[este]
		for q in quem:
			var id: String = q[0]
			if not cabe_aqui.has(id):
				cabe_aqui[id] = aceita(e, id, i)
			if not cabe_aqui[id]:
				continue
			var tem := na_reserva(id, q[1])
			if tem <= 0:
				continue
			var ja := int(vistos.get(q[2], 0))
			var n: float = q[3] * minf(tem / 3.0, 1.0) / pow(1.0 + 4.0 * ja, 1.5) * (1.6 if q[4] == do_movel else 1.0)
			if ja > 0 and tem < 2 * cabe_na_vaga(e, id):
				n *= 0.1
			if n > nota:
				nota = n
				melhor = q
		if melhor.is_empty():
			continue
		arrumar_vaga(e, i, melhor[0], melhor[1])
		vistos[melhor[2]] = int(vistos.get(melhor[2], 0)) + 1
		mudou += 1
	_nada_cabia = agora if mudou == 0 else []
	return mudou


static var _nada_cabia := []


static func _setor_do_movel(e: Dictionary) -> String:
	for v: Dictionary in vagas(e):
		if v.has("p"):
			return str(produto(str(v["p"])).get("setor", ""))
	return ""


## Repõe as vagas até `maximo` unidades, das mais vazias pras mais cheias. Devolve quantas levou.
static func repor_tudo(maximo := 9999) -> int:
	var fila: Array = []
	for e: Dictionary in expositores():
		for i in n_vagas(e):
			if falta_na_vaga(e, i) > 0:
				fila.append([na_vaga(vagas(e)[i]) / float(cabe_na_vaga(e, str(vagas(e)[i]["p"]))), e, i])
	fila.sort_custom(func(a, b): return a[0] < b[0])
	var foi := 0
	for f in fila:
		if foi >= maximo:
			break
		foi += repor_vaga(f[1], f[2], maximo - foi)
	return foi


## Tudo que dá pra vender agora: [{e, i, p, c}].
static func opcoes() -> Array:
	var r: Array = []
	for e: Dictionary in expositores():
		var vs := vagas(e)
		for i in vs.size():
			if a_venda(e, vs[i]):
				r.append({"e": e, "i": i, "p": str(vs[i]["p"]), "c": int(vs[i]["c"])})
	return r


## Tem o tamanho? Na amostra, no estoque; no resto, na vaga ou no estoque.
static func tem_tamanho(op: Dictionary, tam: String) -> bool:
	return onde_tem(op, tam) != ""


## "vaga", "estoque" ou "" (não tem).
static func onde_tem(op: Dictionary, tam: String) -> String:
	if not so_amostra(op["e"]) and int((vagas(op["e"])[op["i"]].get("n", {}) as Dictionary).get(tam, 0)) > 0 and str(vagas(op["e"])[op["i"]].get("p", "")) == op["p"]:
		return "vaga"
	return "estoque" if reserva(chave(op["p"], op["c"], tam)) > 0 else ""


## Tira uma unidade de onde ela está. false = acabou.
static func pegar(op: Dictionary, tam: String) -> bool:
	match onde_tem(op, tam):
		"vaga":
			var n: Dictionary = vagas(op["e"])[op["i"]]["n"]
			n[tam] = int(n[tam]) - 1
			if int(n[tam]) <= 0:
				n.erase(tam)
			return true
		"estoque":
			return tirar(chave(op["p"], op["c"], tam))
	return false


# --- Na mão ------------------------------------------------------------------------------------------
# Entre a prateleira e o caixa a mercadoria está com o freguês ou com quem foi buscar. Fica anotada: se o jogo fecha
# (ou o jogador viaja) no meio, ela volta pro estoque.

static func segurar(k: String) -> void:
	var m: Dictionary = estado()["na_mao"]
	m[k] = int(m.get(k, 0)) + 1


## Saiu da mão: `volta` = de volta pro estoque; senão foi vendida.
static func soltar(k: String, volta := true) -> void:
	var m: Dictionary = estado()["na_mao"]
	if int(m.get(k, 0)) <= 0:
		return
	m[k] = int(m[k]) - 1
	if int(m[k]) <= 0:
		m.erase(k)
	if volta:
		por(k)


static func recolher() -> void:
	for k: String in (estado()["na_mao"] as Dictionary).keys():
		por(k, int(estado()["na_mao"][k]))
	estado()["na_mao"] = {}


# --- Venda ----------------------------------------------------------------------------------------

static func registrar_venda(id: String, valor: float) -> void:
	Progressao.serviu(id)
	var v: Dictionary = estado()["vendas"]
	if not v.has(id):
		v[id] = {"n": 0, "valor": 0.0, "cmv": 0.0, "dias": []}
	var c := custo(id)
	v[id]["n"] = int(v[id]["n"]) + 1
	v[id]["valor"] = float(v[id]["valor"]) + valor
	v[id]["cmv"] = float(v[id]["cmv"]) + c
	v[id]["hoje"] = int(v[id].get("hoje", 0)) + 1
	var h := hoje()
	h["itens"] = int(h["itens"]) + 1
	h["valor"] = float(h["valor"]) + valor
	h["cmv"] = float(h["cmv"]) + c
	var s := str(produto(id).get("setor", ""))
	h["setor"][s] = float(h["setor"].get(s, 0.0)) + valor


## Veio querendo e não achou (acabou, ou falta o tamanho): conta pra compra seguinte.
static func registrar_falta(id: String) -> void:
	estado()["faltas"][id] = int(estado()["faltas"].get(id, 0)) + 1
	hoje()["perdas"] = int(hoje()["perdas"]) + 1


static func vendas_por_dia(id: String) -> float:
	var v: Dictionary = estado()["vendas"].get(id, {})
	var dias: Array = v.get("dias", [])
	if dias.is_empty():
		return float(v.get("hoje", 0))
	var s := 0.0
	for d in dias:
		s += float(d)
	return s / dias.size()


## Fecha o dia: a venda de hoje entra na média da semana e a falta vai sendo esquecida. Devolve o resumo do dia.
static func virar_dia() -> Dictionary:
	var h := hoje().duplicate(true)
	for id: String in produtos():  # o que nunca vendeu também conta os dias: é assim que se descobre o encalhado
		if total(id) > 0 and not estado()["vendas"].has(id):
			estado()["vendas"][id] = {"n": 0, "valor": 0.0, "cmv": 0.0, "dias": []}
	for id: String in estado()["vendas"]:
		var v: Dictionary = estado()["vendas"][id]
		var dias: Array = v.get("dias", [])
		dias.append(int(v.get("hoje", 0)))
		v["dias"] = dias.slice(-7)
		v["hoje"] = 0
	for id: String in (estado()["faltas"] as Dictionary).keys():
		estado()["faltas"][id] = int(estado()["faltas"][id]) / 2
		if int(estado()["faltas"][id]) <= 0:
			estado()["faltas"].erase(id)
	estado()["hoje"] = {}
	return h


## Parado: tem estoque e não vendeu nada nos últimos `dias`.
static func encalhado(id: String, dias := 4) -> bool:
	var d: Array = (estado()["vendas"].get(id, {}) as Dictionary).get("dias", [])
	return total(id) > 0 and d.size() >= dias and d.slice(-dias).all(func(x): return int(x) == 0)


## Quem mais vendeu na semana, do maior pro menor.
static func mais_vendidos(quantos := 5) -> Array:
	var ids: Array = (estado()["vendas"] as Dictionary).keys().filter(func(k): return vendas_por_dia(k) > 0.0 and not produto(k).is_empty())
	ids.sort_custom(func(a, b): return vendas_por_dia(a) > vendas_por_dia(b))
	return ids.slice(0, quantos)
