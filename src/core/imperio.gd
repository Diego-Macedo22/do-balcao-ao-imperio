class_name Imperio
extends RefCounted
## A rede de estabelecimentos. O jogador está sempre em UMA unidade: os campos de `CAMPOS` no Jogo são os dela. As
## outras ficam guardadas em Jogo.imperio e trabalham sozinhas quando o dia vira, tocadas pelo gerente.
##
## - Terreno: um marcador `terrenoNN` da cidade 2. Compra-se no computador (AppImoveis) ou na placa do lote
##   (TerrenosCidade); os dois chamam `comprar_terreno`.
## - Obra: `construir` escolhe o porte e leva alguns dias; pronta, vira uma unidade com loja, caixa, estoque, equipe,
##   reputação e obra só dela.
## - `trocar`: guarda a unidade de agora e abre a outra. A loja continua na origem do mundo; é a cidade que se
##   encaixa em volta do terreno dela (Cidade.definir_origem).
## - `simular`: um dia sem o jogador. Atende com o estoque, o cardápio e a equipe de verdade daquela loja; o gerente
##   repõe, conserta, contrata e resolve (ou não) conforme as habilidades e as ordens. Tudo vira um relatório.
## Números em data/imperio.json. Estado:
##   {atual, unidades: {id: {nome, ramo, terreno, porte, dia, xp, condicao, ordens, relatorios, estado}}, terrenos: {id: {dia, preco, obra}}}
## Cada unidade tem um `ramo`. O que um ramo faz diferente do outro (cargos, loja, dia sem o jogador) está em Negocio.

const MATRIZ := "matriz"
## O que é de cada unidade. O resto do Jogo (nível, receitas, maestria, conquistas) é da empresa.
const CAMPOS := ["dinheiro", "reputacao", "preco_mult", "estoque_estacao", "estoque_reserva", "funcionarios", "ingredientes_entrega",
	"encomendas", "layout", "equipamentos", "obra", "cardapio_fora", "precortado", "extrato", "registro", "vagas", "ramo", "mercadoria"]
const ORDENS := {"repor": true, "limite": 160.0, "contratar": true, "demitir": false, "consertar": true, "remeter": false}


static func cfg() -> Dictionary:
	return Dados.imperio


static func _sim(chave: String, padrao: float) -> float:
	return float(cfg().get("simulacao", {}).get(chave, padrao))


static func estado() -> Dictionary:
	var i := Jogo.imperio
	if not i.has("unidades"):
		i.merge({"atual": MATRIZ, "terrenos": {}, "unidades": {MATRIZ: _unidade("loja", "matriz")}, "fatos": []})
	return i


static func _unidade(terreno: String, porte: String) -> Dictionary:
	return {"nome": "", "ramo": str(Imperio.porte(porte).get("ramo", Negocio.PADRAO)), "terreno": terreno, "porte": porte, "dia": Jogo.dia, "xp": 0, "condicao": 100.0,
		"ordens": ORDENS.duplicate(), "relatorios": [], "estado": {}}


static func atual() -> String:
	return str(estado()["atual"])


static func unidades() -> Dictionary:
	return estado()["unidades"]


static func unidade(id: String) -> Dictionary:
	return unidades().get(id, {})


## Ramo de uma unidade (a matriz e os saves de antes dos ramos são de comida).
static func ramo_de(id: String) -> String:
	return str(unidade(id).get("ramo", Negocio.PADRAO))


static func negocio(id: String) -> Negocio:
	return Negocio.de(ramo_de(id))


static func do_ramo(ramo: String) -> Array:
	return unidades().keys().filter(func(k): return ramo_de(k) == ramo)


static func filiais() -> Array:
	return unidades().keys().filter(func(k): return k != MATRIZ)


## Estado guardado de uma unidade onde o jogador NÃO está ({} pra atual: ela vive no Jogo).
static func estado_de(id: String) -> Dictionary:
	return {} if id == atual() else unidade(id).get("estado", {})


## Um campo de qualquer unidade, esteja o jogador nela ou não.
static func campo(id: String, nome_campo: String) -> Variant:
	return Jogo.get(nome_campo) if id == atual() else estado_de(id).get(nome_campo)


static func nome(id: String) -> String:
	var u := unidade(id)
	if str(u.get("nome", "")) != "":
		return str(u["nome"])
	if id == MATRIZ:
		return Dados.t("unidade_matriz")
	var bairro := str(terreno(str(u.get("terreno", ""))).get("bairro", "centro"))
	var n := 1  # duas no mesmo bairro: "Duet Centro" e "Duet Centro 2" (na ordem em que abriram)
	for outra: String in unidades():
		if outra == id:
			break
		if outra != MATRIZ and ramo_de(outra) == ramo_de(id) and str(unidade(outra).get("nome", "")) == "" and str(terreno(str(unidade(outra)["terreno"])).get("bairro", "centro")) == bairro:
			n += 1
	return Dados.t("unidade_filial" if ramo_de(id) == Negocio.PADRAO else "unidade_filial_" + ramo_de(id), {"bairro": Dados.t("bairro_" + bairro)}) + (" %d" % n if n > 1 else "")


static func renomear(id: String, novo: String) -> void:
	if unidades().has(id):
		unidade(id)["nome"] = novo.strip_edges().left(24)


# --- Níveis ---------------------------------------------------------------------------------------

static func nivel_do_sistema(id: String) -> int:
	return int(cfg().get("sistemas", {}).get(id, 1))


static func liberado(id: String) -> bool:
	return Jogo.nivel >= nivel_do_sistema(id)


static func max_filiais(nivel := -1) -> int:
	var n := Jogo.nivel if nivel < 0 else nivel
	var m := 0
	for k in cfg().get("max_filiais", {}):
		if n >= int(k):
			m = maxi(m, int(cfg()["max_filiais"][k]))
	return m


static func nivel_unidade(id: String) -> int:
	var n := 1
	var tabela: Array = cfg().get("simulacao", {}).get("xp_nivel", [0])
	for i in tabela.size():
		if int(unidade(id).get("xp", 0)) >= int(tabela[i]):
			n = i + 1
	return n


# --- Terrenos -------------------------------------------------------------------------------------

static var _terrenos: Dictionary = {}


## Todos os lotes da cidade: id -> {id, bairro, area, largura, fundo, dist, preco, fluxo, renda}.
static func terrenos() -> Dictionary:
	if _terrenos.is_empty():
		var marcas := Cidade.marcadores_sem_montar()
		for k: String in marcas:
			if not k.begins_with("terreno"):
				continue
			var x: Dictionary = marcas[k].get("extras", {})
			var b := str(x.get("bairro", "centro"))
			var bairro: Dictionary = cfg().get("bairros", {}).get(b, {})
			var dist := float(x.get("dist_reta_m", 200.0))
			_terrenos[k] = {"id": k, "bairro": b, "area": float(x.get("area_m2", 260)), "largura": float(x.get("largura_m", 14.0)),
				"fundo": float(x.get("fundo_m", 18.0)), "dist": dist, "fluxo": float(bairro.get("fluxo", 1.0)), "renda": float(bairro.get("renda", 1.0)),
				# longe da matriz é um pouco mais barato: a entrega e a visita custam tempo
				"preco": snappedf(float(x.get("area_m2", 260)) * float(bairro.get("m2", 8.0)) * (1.12 - minf(dist, 600.0) / 2400.0), 10.0)}
	return _terrenos


static func terreno(id: String) -> Dictionary:
	return terrenos().get(id, {})


static func nome_terreno(id: String) -> String:
	return Dados.t("imovel_nome", {"bairro": Dados.t("bairro_" + str(terreno(id).get("bairro", "centro"))), "n": int(id.trim_prefix("terreno")) + 1})


static func meus_terrenos() -> Dictionary:
	return estado()["terrenos"]


## "livre", "meu" (comprado, sem nada), "obra" ou "filial".
static func situacao(id: String) -> String:
	if unidades().has(id):
		return "filial"
	if not meus_terrenos().has(id):
		return "livre"
	return "obra" if not (meus_terrenos()[id].get("obra", {}) as Dictionary).is_empty() else "meu"


static func entrada(valor: float) -> float:
	return snappedf(valor * float(Banco.linha("imobiliario").get("entrada", 0.3)), 10.0)


## Por que não dá pra comprar ("" = dá). `forma`: "vista" ou "financiar".
static func motivo_compra(id: String, forma := "vista") -> String:
	if not liberado("filiais"):
		return Dados.t("imovel_motivo_nivel", {"n": nivel_do_sistema("filiais")})
	if situacao(id) != "livre" or terreno(id).is_empty():
		return Dados.t("imovel_motivo_vendido")
	if meus_terrenos().size() >= max_filiais():
		return Dados.t("imovel_motivo_limite", {"n": max_filiais()})
	return _motivo_dinheiro(float(terreno(id)["preco"]), forma)


static func _motivo_dinheiro(preco: float, forma: String) -> String:
	if forma == "financiar" and Banco.limite("imobiliario") < preco - entrada(preco):
		return Dados.t("imovel_motivo_credito")
	var agora := entrada(preco) if forma == "financiar" else preco
	if Banco.disponivel() < agora:
		return Dados.t("imovel_motivo_dinheiro", {"v": Dados.reais(agora - Banco.disponivel())})
	return ""


## A compra, igual no computador e na placa do lote.
static func comprar_terreno(id: String, forma := "vista", prazo := 30) -> bool:
	if motivo_compra(id, forma) != "":
		return false
	var preco := float(terreno(id)["preco"])
	if not _pagar_imovel(preco, forma, prazo, id, "terreno", nome_terreno(id)):
		return false
	meus_terrenos()[id] = {"dia": Jogo.dia, "preco": preco, "obra": {}}
	Jogo.contar("terrenos")
	Eventos.imperio_mudou.emit()
	Jogo.salvar()
	return true


static func _pagar_imovel(preco: float, forma: String, prazo: int, id_terreno: String, chave: String, ref: String) -> bool:
	if forma != "financiar":
		return Banco.pagar(preco, chave, ref)
	var e := entrada(preco)
	# o crédito vai direto pro vendedor; o terreno fica de garantia
	if Banco.contratar("imobiliario", preco - e, prazo, id_terreno, false).is_empty():
		return false
	return Banco.pagar(e, chave + "_entrada", ref)


## Vende o lote vazio por 80% (quita antes o que ele deve ao banco).
static func vender_terreno(id: String) -> bool:
	if situacao(id) != "meu":
		return false
	var valor := snappedf(float(meus_terrenos()[id]["preco"]) * 0.8, 10.0)
	var preso := Banco.emprestimos().filter(func(e): return str(e.get("terreno", "")) == id)
	var deve := 0.0
	for e in preso:
		deve += Banco.valor_pra_quitar(e)
	if Banco.disponivel() + valor < deve:
		return false
	Banco.lancar("venda_terreno", valor, nome_terreno(id))
	for e in preso:
		Banco.quitar(e)
	meus_terrenos().erase(id)
	Eventos.imperio_mudou.emit()
	Jogo.salvar()
	return true


## O banco executou a garantia. Terreno com filial de pé ele não toma (a cobrança segue).
static func tomar_terreno(id: String) -> bool:
	if situacao(id) != "meu" and situacao(id) != "obra":
		return false
	meus_terrenos().erase(id)
	Eventos.imperio_mudou.emit()
	return true


# --- Obra da filial -------------------------------------------------------------------------------

## Quanto a casa chama a mais de gente: o tamanho do prédio e a campanha no ar.
static func atracao(id: String) -> float:
	return float(porte(str(unidade(id).get("porte", ""))).get("atrai", 1.0)) * Projetos.mult_movimento(id)


static func porte(id: String) -> Dictionary:
	return cfg().get("portes", {}).get(id, {})


static func motivo_construir(id: String, id_porte: String, forma := "vista") -> String:
	if situacao(id) != "meu":
		return Dados.t("imovel_motivo_sem_terreno")
	if Jogo.nivel < int(porte(id_porte).get("nivel", 1)):
		return Dados.t("imovel_motivo_nivel", {"n": int(porte(id_porte)["nivel"])})
	return _motivo_dinheiro(float(porte(id_porte).get("preco", 0)), forma)


static func construir(id: String, id_porte: String, forma := "vista", prazo := 30) -> bool:
	if motivo_construir(id, id_porte, forma) != "":
		return false
	if not _pagar_imovel(float(porte(id_porte)["preco"]), forma, prazo, id, "obra", nome_terreno(id)):
		return false
	meus_terrenos()[id]["obra"] = {"porte": id_porte, "comecou": Jogo.dia, "pronto": Jogo.dia + int(porte(id_porte).get("dias", 1))}
	Eventos.imperio_mudou.emit()
	Jogo.salvar()
	return true


## A obra acabou: nasce a unidade, com a loja montada, uma caixa de cada coisa e um dinheirinho no caixa.
static func inaugurar(id: String) -> void:
	var p := str(meus_terrenos()[id]["obra"]["porte"])
	meus_terrenos()[id]["obra"] = {}
	var u := _unidade(id, p)
	u["estado"] = _estado_novo(porte(p), filiais().size(), str(u["ramo"]))
	unidades()[id] = u
	Jogo.contar("filiais")
	Eventos.imperio_mudou.emit()


static func _estado_novo(p: Dictionary, quantas: int, ramo := Negocio.PADRAO) -> Dictionary:
	var layout := Jogo.layout_ampliado(int(p.get("ampliacao", 0)), ramo)
	for x in p.get("pecas", []):
		if not Dados.peca(str(x["id"])).is_empty():
			(layout["pecas"] as Array).append((x as Dictionary).duplicate(true))
	var tintas: Array = cfg().get("pinturas", []).filter(func(t): return Dados.construcao["reforma"]["pinturas"].has(t))
	if not tintas.is_empty() and not Negocio.de(ramo).eh_varejo():  # loja de prateleira tem a cara do ramo dela
		layout["pintura"] = tintas[quantas % tintas.size()]
	# a Dona Neide já sabe fazer tudo que aprendeu na matriz; os andares, cada prédio tem os seus
	var obra: Dictionary = (campo(MATRIZ, "obra") as Dictionary).duplicate(true)
	var livres: Array = (obra.get("liberados", []) as Array).filter(func(f): return not str(f).begins_with("andar"))
	var prontos: Array = ["andar2", "andar3", "andar4"].filter(func(a): return p.get(a, false))
	livres.append_array(prontos)
	obra["liberados"] = livres
	var de_andar := Obra.missoes().filter(func(m): return str(m.get("libera", "")).begins_with("andar") and not prontos.has(str(m["libera"]))).map(func(m): return str(m["id"]))
	obra["feitas"] = (obra.get("feitas", []) as Array).filter(func(m): return not de_andar.has(m))
	for m in Obra.missoes():  # o andar que já vem pronto conta como feito aqui
		if prontos.has(str(m.get("libera", ""))) and not (obra["feitas"] as Array).has(str(m["id"])):
			(obra["feitas"] as Array).append(str(m["id"]))
	var e := {"dinheiro": float(p.get("capital", cfg().get("unidade_capital", 400))), "reputacao": 2.4 + float(campo(MATRIZ, "reputacao")) * 0.15, "preco_mult": 1.0,
		"estoque_estacao": {}, "estoque_reserva": {}, "funcionarios": [],
		"ingredientes_entrega": [], "encomendas": [], "layout": layout, "equipamentos": (campo(MATRIZ, "equipamentos") as Array).duplicate(), "obra": obra,
		"cardapio_fora": [], "precortado": {}, "extrato": [], "registro": {}, "vagas": {}, "ramo": ramo, "mercadoria": {}}
	e.merge(Negocio.de(ramo).estado_inicial(p), true)
	return e


# --- Ir de uma unidade pra outra ------------------------------------------------------------------

static func motivo_trocar(id: String) -> String:
	if not unidades().has(id) or id == atual():
		return Dados.t("troca_motivo_aqui")
	if Jogo.dia == 0:
		return Dados.t("troca_motivo_dia0")
	if Jogo.fase != "fechada":
		return Dados.t("troca_motivo_aberta")
	return ""


## Guarda a unidade de agora e põe a outra no Jogo. Quem está na tela escuta Eventos.unidade_mudou e monta a loja dela.
static func trocar(id: String) -> bool:
	var motivo := motivo_trocar(id)
	if motivo != "":
		Eventos.avisar(motivo, "ruim")
		return false
	unidade(atual())["estado"] = _tirar()
	estado()["atual"] = id
	_por(unidade(id)["estado"])
	unidade(id)["estado"] = {}
	if Jogo.registro.is_empty():
		Jogo.iniciar_dia()
	Cidade.definir_origem(str(unidade(id)["terreno"]))
	Jogo.salvar()
	Eventos.unidade_mudou.emit(id)
	return true


static func _tirar() -> Dictionary:
	var e := {}
	for c in CAMPOS:
		e[c] = Jogo.get(c)
	return e


static func _por(e: Dictionary) -> void:
	for c in CAMPOS:
		if e.has(c):
			Jogo.set(c, e[c])
	if not e.has("ramo"):  # unidade guardada antes de existirem ramos
		Jogo.ramo = Negocio.PADRAO
		Jogo.mercadoria = {}


## Roda `f` como se o jogador estivesse na unidade: as contas do Jogo (cubas, receitas, capacidade) valem pra ela.
static func _dentro(e: Dictionary, f: Callable) -> void:
	var meu := _tirar()
	_por(e)
	f.call()
	for c in CAMPOS:
		e[c] = Jogo.get(c)
	_por(meu)


# --- Equipe entre unidades ------------------------------------------------------------------------

static func equipe(id: String) -> Array:
	var l: Variant = campo(id, "funcionarios")
	return l if l is Array else []


static func do_cargo(id: String, cargo: String) -> Array:
	return equipe(id).filter(func(f): return str(f.get("funcao", "")) == cargo)


static func gerente(id: String) -> Dictionary:
	var g := do_cargo(id, "gerente").filter(func(f): return not Carreira.em_treino(f))
	return g[0] if not g.is_empty() else {}


## Ainda cabe alguém desse cargo nessa unidade? (o tamanho do prédio é que manda)
static func tem_vaga(id: String, cargo: String, turno := "") -> bool:
	var l: Variant = campo(id, "layout")
	return negocio(id).cargos().has(cargo) and Operacao.turno_livre(do_cargo(id, cargo), negocio(id).limite_cargo(cargo, l if l is Dictionary else {})) in ([turno, "dia"] if turno != "" else Operacao.TURNOS)


## Muda alguém de unidade (só de manhã, como a troca), se lá couber mais um do cargo.
static func transferir_funcionario(f: Dictionary, de: String, para: String) -> bool:
	if Jogo.fase != "fechada" or not equipe(de).has(f) or not unidades().has(para) or not tem_vaga(para, str(f.get("funcao", "")), Operacao.turno(f)):
		return false
	f.erase("posto")  # o móvel dele ficou na outra
	equipe(de).erase(f)
	equipe(para).append(f)
	Eventos.imperio_mudou.emit()
	return true


# --- Contas ---------------------------------------------------------------------------------------

## O que o lugar custa por dia: a matriz paga aluguel; a filial é própria e paga manutenção.
static func custo_fixo(id: String) -> Dictionary:
	if id == MATRIZ:
		var r := Dados.ramo(Negocio.PADRAO)
		return {"lugar": float(r.get("aluguel_dia", 0)), "luz": float(r.get("luz_dia", 0))}
	var p := porte(str(unidade(id).get("porte", "")))
	return {"lugar": float(p.get("manutencao", 0)), "luz": float(p.get("luz", 0))}


## Vendas por dia da empresa toda, na média dos últimos dias (o banco olha isso pra dar crédito).
static func receita_media() -> float:
	var total := 0.0
	for id in unidades():
		var rs: Array = (unidade(id).get("relatorios", []) as Array).slice(-3)
		for r in rs:
			total += (float(r.get("vendas", 0)) + float(r.get("gorjetas", 0))) / rs.size()
	return total


## Débito automático sem saldo na conta: raspa o caixa das unidades, começando pela de agora.
static func cobrir_conta(falta: float) -> void:
	for id in [atual()] + unidades().keys().filter(func(k): return k != atual()):
		if falta <= 0.005:
			return
		var tem := maxf(float(campo(id, "dinheiro")), 0.0)
		var v := minf(tem, falta)
		if v > 0.0 and Banco.transferir(id, -v):
			falta -= v


static func fatos() -> Array:
	return estado().get("fatos", [])


## Fim do dia da empresa (Jogo.fechar_dia chama, já com as contas da unidade atual pagas).
static func virar_dia(balanco: Dictionary, rng: RandomNumberGenerator) -> void:
	var novos: Array = []
	var aqui := unidade(atual())
	aqui["xp"] = int(aqui.get("xp", 0)) + int(balanco.get("atendidos", 0))
	_guardar_relatorio(aqui, {"dia": Jogo.dia, "jogador": true, "clientes": int(balanco.get("atendidos", 0)), "perdidos": int(balanco.get("perdidos", 0)),
		"vendas": float(balanco.get("vendas", 0)), "gorjetas": float(balanco.get("gorjetas", 0)), "compras": float(balanco.get("compras", 0)),
		"salarios": float(balanco.get("salarios", 0)), "fixo": float(balanco.get("aluguel", 0)) + float(balanco.get("luz", 0)),
		"lucro": float(balanco.get("lucro", 0)), "nota": Jogo.reputacao, "fatos": []})
	for id: String in unidades():
		if id == atual():
			continue
		var r := simular(id, rng)
		_guardar_relatorio(unidade(id), r)
		novos.append({"chave": "imperio_fato_dia", "args": {"nome": nome(id), "c": r["clientes"], "v": Dados.reais(r["lucro"])}, "tom": "bom" if r["lucro"] >= 0.0 else "ruim"})
		for f in r["fatos"]:
			if str(f.get("tom", "")) == "ruim":
				novos.append({"chave": "imperio_fato_problema", "args": {"nome": nome(id), "o": Dados.t(str(f["chave"]), f.get("args", {}))}, "tom": "ruim"})
	for id: String in meus_terrenos().keys():
		var obra: Dictionary = meus_terrenos()[id].get("obra", {})
		if not obra.is_empty() and Jogo.dia + 1 >= int(obra["pronto"]):
			inaugurar(id)
			novos.append({"chave": "imperio_fato_inaugurou", "args": {"nome": nome(id)}, "tom": "bom"})
	novos.append_array(Projetos.virar_dia())
	novos.append_array(Banco.virar_dia())
	estado()["fatos"] = novos


static func _guardar_relatorio(u: Dictionary, r: Dictionary) -> void:
	var l: Array = u.get_or_add("relatorios", [])
	l.append(r)
	while l.size() > int(_sim("guardar_relatorios", 10)):
		l.pop_front()


# --- Um dia da filial sem o jogador ---------------------------------------------------------------

## Receitas que a unidade consegue fazer (chamar por `_dentro`): cubas, estações montadas e o que o cozinheiro sabe.
static func _receitas_da_casa() -> Array:
	var papeis := {}
	for p in Jogo.layout.get("pecas", []):
		papeis[str(Dados.peca(str(p["id"])).get("papel", ""))] = true
	var pizza := papeis.has("forno_pizza") and papeis.has("bancada_pizza")
	return Jogo.receitas_disponiveis().filter(func(r):
		if not Cardapio.ativo(r):
			return false
		if PratosChef.eh_receita(r):
			return Jogo.tem_peca(PratosChef.estacao_da_receita(r)) and Funcionario.aprendeu(r)
		return pizza or not PizzaVisual.eh_receita(r))


static func _porcoes(ing: String) -> int:
	return int(Jogo.estoque_estacao.get(ing, 0)) + int(Jogo.estoque_reserva.get(ing, 0)) * int(Dados.produtos.get(ing, {}).get("unidades_caixa", 10))


static func _gastar_porcao(ing: String) -> void:
	if int(Jogo.estoque_estacao.get(ing, 0)) <= 0:
		Jogo.estoque_reserva[ing] = int(Jogo.estoque_reserva.get(ing, 0)) - 1
		Jogo.estoque_estacao[ing] = int(Dados.produtos.get(ing, {}).get("unidades_caixa", 10))
	Jogo.estoque_estacao[ing] = int(Jogo.estoque_estacao[ing]) - 1


## O que a lista dá conta num dia. `metade`: só naquele turno, no ritmo do dia inteiro; sem ela, meio turno vale meio dia.
static func _capacidade(lista: Array, base: float, por_nota: float, metade := "") -> float:
	var s := 0.0
	for f in lista:
		if not Carreira.em_treino(f) and (metade == "" or Operacao.na_metade(f, metade)):
			s += (0.5 if metade == "" and Operacao.turno(f) != "dia" else 1.0) * (base + por_nota * Carreira.nota(f)) * (0.75 + 0.25 * clampf(Carreira.felicidade(f) / 70.0, 0.0, 1.2))
	return s


static func simular(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var u := unidade(id)
	var e: Dictionary = u["estado"]
	var de_manha: Dictionary = e.get("registro", {})  # o que o jogador comprou lá hoje, antes de sair
	var r := {"dia": Jogo.dia, "jogador": false, "clientes": 0, "perdidos": 0, "vendas": 0.0, "gorjetas": 0.0, "compras": float(de_manha.get("compras", 0.0)),
		"salarios": 0.0, "fixo": 0.0, "lucro": 0.0, "nota": 0.0, "fatos": [], "desperdicio": 0.0}
	var xp_ganho := [0]
	_dentro(e, func(): xp_ganho[0] = _dia_de_loja(id, u, r, rng))
	e["registro"] = {}
	Jogo.ganhar_xp(xp_ganho[0])
	return r


static func _fato(r: Dictionary, chave: String, tom := "info", args := {}) -> void:
	(r["fatos"] as Array).append({"chave": chave, "args": args, "tom": tom})


## O dia inteiro, com os campos da unidade no lugar dos do Jogo. Devolve o XP que a empresa ganha.
static func _dia_de_loja(id: String, u: Dictionary, r: Dictionary, rng: RandomNumberGenerator) -> int:
	var ordens: Dictionary = ORDENS.duplicate()
	ordens.merge(u.get("ordens", {}), true)
	var g := gerente_em(Jogo.funcionarios)
	var sede := Projetos.bonus_gerente()
	var lid := minf(Carreira.atributo(g, "lideranca") + sede, 100.0) if not g.is_empty() else 0.0
	var adm := minf(Carreira.atributo(g, "administracao") + sede, 100.0) if not g.is_empty() else 0.0
	var org := minf(Carreira.atributo(g, "organizacao") + sede, 100.0) if not g.is_empty() else 0.0
	var lugar := terreno(str(u["terreno"]))
	var fixo := custo_fixo(id)
	r["fixo"] = float(fixo["lugar"]) + float(fixo["luz"])
	# caixas que ainda estavam na calçada entram pro estoque
	for ing in Jogo.ingredientes_entrega:
		Jogo.estoque_reserva[ing] = int(Jogo.estoque_reserva.get(ing, 0)) + 1
	Jogo.ingredientes_entrega = []
	if g.is_empty():
		_fato(r, "rel_sem_gerente", "ruim")
	else:
		_gerente_cuida_da_equipe(ordens, r, adm, rng, int(porte(str(u["porte"])).get("equipe", 1)))
	var neg := Negocio.atual()
	var zelo := Jogo.funcionarios.filter(func(f): return str(f["funcao"]) == "zelador")
	neg.servir_dia({"id": id, "u": u, "r": r, "rng": rng, "gerente": g, "ordens": ordens, "lid": lid, "adm": adm, "org": org, "lugar": lugar})
	# --- desgaste do prédio e conserto
	var desgaste: Array = cfg().get("simulacao", {}).get("desgaste", [3.0, 7.0])
	var gasta := rng.randf_range(float(desgaste[0]), float(desgaste[1])) * (1.0 - 0.3 * org / 100.0)
	for f in zelo:  # cada zelador cuida do que o outro não alcançou
		if not Carreira.em_treino(f):
			gasta *= 1.0 - 0.6 * Carreira.nota(f) / 100.0
	u["condicao"] = clampf(float(u.get("condicao", 100.0)) - gasta, 0.0, 100.0)
	if not g.is_empty() and bool(ordens["consertar"]) and float(u["condicao"]) < 60.0 and Jogo.dinheiro > _sim("conserto", 60) * 1.5:
		consertar(u, r)
	# --- contas e equipe
	var no_salao := neg.cargos_do_salao()
	var tarefas := ceili(float(r["clientes"]) / maxf(Jogo.funcionarios.filter(func(f): return no_salao.has(str(f["funcao"]))).size(), 1.0))
	for f: Dictionary in Jogo.funcionarios:
		r["salarios"] += Carreira.salario_do_dia(f)
		if not Carreira.em_treino(f):
			Carreira.trabalhar(f, roundi((tarefas if no_salao.has(str(f["funcao"])) else 8 + int(r["clientes"]) / 4) * (1.0 if Operacao.turno(f) == "dia" else 0.5)), rng)
	Carreira.fim_do_dia(Jogo.funcionarios, 1.5 + lid / 60.0)
	Jogo.dinheiro -= float(r["salarios"]) + float(r["fixo"])
	r["lucro"] = neg.lucro(r)
	if Jogo.dinheiro < 0.0:
		_fato(r, "rel_no_vermelho", "ruim", {"v": Dados.reais(-Jogo.dinheiro)})
	elif bool(ordens["remeter"]):
		var sobra := Jogo.dinheiro - float(Banco.cfg().get("piso_padrao", 400))
		if sobra > 1.0:
			Jogo.dinheiro -= sobra
			Banco.lancar("repasse", sobra, nome(id))
			_fato(r, "rel_remeteu", "bom", {"v": Dados.reais(sobra)})
	var antes := nivel_unidade(id)
	u["xp"] = int(u.get("xp", 0)) + int(r["clientes"])
	if nivel_unidade(id) > antes:
		_fato(r, "rel_subiu", "bom", {"n": nivel_unidade(id)})
	if (r["fatos"] as Array).is_empty():
		_fato(r, "rel_tranquilo")
	return int(r["clientes"]) * int(_sim("xp_por_cliente", 6))


## Quanta gente aparece na unidade hoje: ponto, reputação, preço, prédio, campanha e nível da casa.
static func demanda_do_dia(ctx: Dictionary) -> float:
	var rng: RandomNumberGenerator = ctx["rng"]
	var id: String = ctx["id"]
	return _sim("demanda", 17) * float((ctx["lugar"] as Dictionary).get("fluxo", 1.0)) * (0.5 + Jogo.reputacao / 5.0) * pow(maxf(Jogo.preco_mult, 0.3), -1.4) \
		* atracao(id) * (1.0 + _sim("por_nivel", 0.06) * (nivel_unidade(id) - 1)) * rng.randf_range(1.0 - _sim("variacao", 0.15), 1.0 + _sim("variacao", 0.15))


## Quanto a equipe rende hoje: quem lidera, o estado do prédio e o imprevisto do dia.
static func eficiencia_do_dia(ctx: Dictionary) -> float:
	var u: Dictionary = ctx["u"]
	var lid: float = ctx["lid"]
	var efic := _sim("sem_gerente", 0.5) if (ctx["gerente"] as Dictionary).is_empty() else _sim("eficiencia_min", 0.72) + _sim("eficiencia_lideranca", 0.4) * lid / 100.0
	if float(u.get("condicao", 100.0)) < _sim("condicao_ruim", 45):
		efic *= 0.7
		_fato(ctx["r"], "rel_condicao_ruim", "ruim", {"p": int(u["condicao"])})
	return efic * _imprevisto(u, ctx["r"], lid, ctx["rng"])


static func gerente_em(lista: Array) -> Dictionary:
	for f in lista:
		if str(f.get("funcao", "")) == "gerente" and not Carreira.em_treino(f):
			return f
	return {}


static func _tem_tudo(ings: Array) -> bool:
	return ings.all(func(i): return _porcoes(i) >= ings.count(i))


static func _sortear_prato(lista: Array, cardapio: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for x in lista:
		total += float(cardapio[x].get("peso", 1))
	var k := rng.randf() * total
	for x in lista:
		k -= float(cardapio[x].get("peso", 1))
		if k <= 0.0:
			return x
	return lista[-1]


## Quanto a casa gasta por dia de cada ingrediente, servindo `clientes`.
static func consumo_previsto(receitas: Array, clientes: int) -> Dictionary:
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	var peso := 0.0
	for x in receitas:
		peso += float(cardapio[x].get("peso", 1))
	var usa := {}
	for x in receitas:
		for ing in cardapio[x]["ingredientes"]:
			usa[ing] = float(usa.get(ing, 0.0)) + clientes * float(cardapio[x].get("peso", 1)) / peso
	if Jogo.liberados.has("batata"):
		usa["batata"] = float(usa.get("batata", 0.0)) + clientes * 0.35
	return usa


static func _repor(receitas: Array, clientes: int, ordens: Dictionary, r: Dictionary, adm: float, rng: RandomNumberGenerator) -> void:
	var usa := consumo_previsto(receitas, maxi(clientes, 6))
	var limite := Negocio.atual().limite_de_compra(ordens, int(Jogo.layout.get("ampliacao", 0)))
	var desconto := 1.0 - _sim("desconto_max", 0.1) * adm / 100.0
	var caixas := 0
	var gasto := 0.0
	var faltas := usa.keys()
	faltas.sort_custom(func(a, b): return _porcoes(a) / maxf(usa[a], 0.1) < _porcoes(b) / maxf(usa[b], 0.1))  # o mais urgente primeiro
	for ing: String in faltas:
		if rng.randf() < _sim("chance_esquecer", 0.3) * (1.0 - adm / 100.0):
			if _porcoes(ing) < usa[ing]:
				_fato(r, "rel_esqueceu", "ruim", {"ing": Dados.nome_ingrediente(ing)})
			continue
		var custo := Projetos.custo_caixa(ing, 10.0) * desconto
		while _porcoes(ing) < float(usa[ing]) * _sim("dias_de_estoque", 1.6) * Operacao.mult_estoque(Jogo.layout) and gasto + custo <= limite and Jogo.dinheiro >= custo:
			Jogo.dinheiro -= custo
			gasto += custo
			caixas += 1
			Jogo.estoque_reserva[ing] = int(Jogo.estoque_reserva.get(ing, 0)) + 1
	r["compras"] = float(r["compras"]) + snappedf(gasto, 0.01)
	if caixas > 0:
		_fato(r, "rel_repos", "bom", {"n": caixas, "v": Dados.reais(gasto)})
	else:
		_fato(r, "rel_estoque_ok" if faltas.all(func(i): return _porcoes(i) >= usa[i]) else "rel_sem_verba", "info" if faltas.all(func(i): return _porcoes(i) >= usa[i]) else "ruim")


## O que estraga na geladeira de noite: sem ninguém organizando, perde-se mais.
static func _desperdicio(r: Dictionary, org: float, sem_gerente: bool) -> void:
	var taxa := _sim("desperdicio_max", 0.09) * (1.6 if sem_gerente else 1.0 - 0.85 * org / 100.0)
	var perdeu := 0.0
	for ing in Jogo.estoque_estacao:
		var n := int(float(Jogo.estoque_estacao[ing]) * taxa + 0.35)
		if n > 0 and int(Jogo.estoque_estacao[ing]) >= n:
			Jogo.estoque_estacao[ing] = int(Jogo.estoque_estacao[ing]) - n
			perdeu += n * float(Dados.produtos.get(ing, {}).get("custo_caixa", 10)) / float(Dados.produtos.get(ing, {}).get("unidades_caixa", 10))
	r["desperdicio"] = snappedf(perdeu, 0.01)
	if perdeu >= 8.0:
		_fato(r, "rel_desperdicio", "ruim", {"v": Dados.reais(perdeu)})


static func consertar(u: Dictionary, r: Dictionary) -> void:
	var v := _sim("conserto", 60)
	Jogo.dinheiro -= v
	r["conserto"] = float(r.get("conserto", 0.0)) + v
	u["condicao"] = minf(float(u["condicao"]) + _sim("conserto_ganha", 35), 100.0)
	_fato(r, "rel_consertou", "info", {"v": Dados.reais(v)})


static func preco_conserto() -> float:
	return _sim("conserto", 60)


## Manutenção paga pelo jogador, de qualquer lugar.
static func mandar_consertar(id: String) -> bool:
	if float(unidade(id).get("condicao", 100.0)) >= 99.0 or not Banco.pagar(_sim("conserto", 60), "conserto", nome(id)):
		return false
	unidade(id)["condicao"] = minf(float(unidade(id)["condicao"]) + _sim("conserto_ganha", 35), 100.0)
	Eventos.imperio_mudou.emit()
	return true


## Uma confusão por dia, às vezes. Quem lidera bem resolve; quem não lidera perde freguês. Devolve o fator do dia.
static func _imprevisto(u: Dictionary, r: Dictionary, lid: float, rng: RandomNumberGenerator) -> float:
	if rng.randf() > _sim("chance_imprevisto", 0.22):
		return 1.0
	var qual: String = ["freezer", "briga", "excursao", "chuva"][rng.randi() % 4]
	var resolveu := rng.randf() < 0.25 + lid / 130.0
	var chave := "rel_imprevisto_%s_%s" % [qual, "bom" if resolveu else "ruim"]
	if Negocio.atual().eh_varejo() and Dados.textos.has(chave + "_varejo"):  # loja de prateleira não tem freezer nem sopa
		chave += "_varejo"
	_fato(r, chave, "bom" if resolveu else "ruim")
	if qual == "freezer" and not resolveu:
		u["condicao"] = maxf(float(u.get("condicao", 100.0)) - 12.0, 0.0)
	if qual == "excursao":
		return 1.15 if resolveu else 0.85
	return 1.0 if resolveu else 0.75


## Contratar quem falta e demitir quem não rende, conforme as ordens. Sem permissão, só avisa. `por_cargo`: quantas pessoas
## o porte da casa pede na cozinha e no salão (uma contratação por cargo por dia).
static func _gerente_cuida_da_equipe(ordens: Dictionary, r: Dictionary, adm: float, rng: RandomNumberGenerator, por_cargo := 1) -> void:
	if bool(ordens["demitir"]):
		for f: Dictionary in Jogo.funcionarios.duplicate():
			if str(f["funcao"]) != "gerente" and Carreira.felicidade(f) < 18.0 and not Carreira.em_treino(f):
				Jogo.funcionarios.erase(f)
				_fato(r, "rel_demitiu", "info", {"nome": f["nome"], "cargo": Dados.t("funcao_" + str(f["funcao"]))})
	var neg := Negocio.atual()
	var minimo := neg.equipe_minima(por_cargo)
	for cargo: String in minimo:
		var ha := Jogo.funcionarios.filter(func(f): return neg.cobre(cargo, str(f["funcao"]))).size()
		if ha >= mini(int(minimo[cargo]), neg.limite_cargo(cargo, Jogo.layout)):
			continue
		if not bool(ordens["contratar"]):
			if ha == 0:
				_fato(r, "rel_precisa", "ruim", {"cargo": Dados.t("funcao_" + cargo)})
			continue
		var melhor := {}
		for k in 1 + int(adm / 30.0):  # quem administra bem entrevista mais gente
			var c := Jogo.gerar_candidato(rng, cargo)
			if melhor.is_empty() or Carreira.nota(c) > Carreira.nota(melhor):
				melhor = c
		var custo := float(melhor.get("custo", 0.0))
		if Jogo.dinheiro < custo + float(melhor.get("salario", 0)) * 2.0:
			_fato(r, "rel_sem_verba_equipe", "ruim", {"cargo": Dados.t("funcao_" + cargo)})
			continue
		Jogo.dinheiro -= custo
		r["recrutou"] = float(r.get("recrutou", 0.0)) + custo
		Jogo.funcionarios.append(melhor)
		_fato(r, "rel_contratou", "bom", {"nome": melhor["nome"], "cargo": Dados.t("funcao_" + cargo)})


# --- Demo -----------------------------------------------------------------------------------------

## Uma filial já aberta, com gerente e a equipe mínima do ramo, mercadoria e um dia de trabalho no relatório.
static func montar_demo(id: String, id_porte := "lanchonete") -> void:
	if terreno(id).is_empty() or situacao(id) != "livre":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + meus_terrenos().size()
	meus_terrenos()[id] = {"dia": Jogo.dia, "preco": float(terreno(id)["preco"]), "obra": {"porte": id_porte, "comecou": Jogo.dia, "pronto": Jogo.dia}}
	inaugurar(id)
	for cargo: String in ["gerente"] + (negocio(id).equipe_minima(1).keys() if negocio(id).eh_varejo() else ["cozinheiro", "garcom"]):
		(campo(id, "funcionarios") as Array).append(Jogo.gerar_candidato(rng, cargo))
	if negocio(id).eh_varejo():  # todos os setores abertos e as prateleiras cheias
		_dentro(estado_de(id), func():
			Mercadoria.estado()["setores"] = (Mercadoria.dados()["setores"] as Dictionary).keys()
			Mercadoria.estado()["verba_inicial"] = float(Mercadoria.estado().get("verba_inicial", 0.0)) * 1.6
			(negocio(id) as NegocioVarejo).preparar_unidade())
	_guardar_relatorio(unidade(id), simular(id, rng))
	if Jogo.rival.is_empty():  # o vizinho já abriu: dá pra propor a sociedade
		Jogo.rival = {"aberto": 2, "vitorias": 0, "jogada": "promocao"}
