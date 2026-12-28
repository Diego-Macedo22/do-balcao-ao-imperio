class_name Operacao
extends RefCounted
## As contas da operação, iguais pra qualquer ramo: turnos e cobertura, quanto cada um produz, se sobra ou falta gente ou
## equipamento, e o que o layout da loja tem de posto de trabalho (vagas a mais, produção da filial, estoque).
## Quem manda no limite de cada cargo é o Negocio; aqui só se conta. Números em config.json → "operacao" e "turnos".

const TURNOS := ["dia", "manha", "tarde"]
const METADES := ["manha", "tarde"]


static func cfg(chave: String, padrao: float) -> float:
	return float((Dados.cfg("operacao", {}) as Dictionary).get(chave, padrao))


# --- Turnos ----------------------------------------------------------------------------------------

static func turno(d: Dictionary) -> String:
	var t := str(d.get("turno", "dia"))
	return t if TURNOS.has(t) else "dia"


## Parte do dia que ele trabalha (e do salário que recebe): 1 no dia inteiro.
static func parte_do_dia(d: Dictionary) -> float:
	return 1.0 if turno(d) == "dia" else cfg("salario_meio_turno", 0.55)


## Está no horário dele? `fracao` do dia aberto (0 abre, 1 fecha).
static func no_turno(d: Dictionary, fracao: float) -> bool:
	var t := turno(d)
	if t == "dia":
		return true
	var h: Array = (Dados.cfg("turnos", {}) as Dictionary).get(t, [0.0, 1.0])
	return fracao >= float(h[0]) and (fracao < float(h[1]) or float(h[1]) >= 1.0)


## Trabalha nessa metade do dia? ("manha" ou "tarde")
static func na_metade(d: Dictionary, metade: String) -> bool:
	return turno(d) in ["dia", metade]


## O mais cheio que o cargo fica: um da manhã e um da tarde dividem a mesma vaga.
static func ocupacao(lista: Array) -> int:
	return maxi(lista.filter(func(f): return na_metade(f, "manha")).size(), lista.filter(func(f): return na_metade(f, "tarde")).size())


## Em que turno ainda cabe mais um: "dia" se couber o dia todo, senão o que estiver aberto ("" = nenhum).
static func turno_livre(lista: Array, limite: int) -> String:
	var cabe := METADES.filter(func(m): return lista.filter(func(f): return na_metade(f, m)).size() < limite)
	return "dia" if cabe.size() == 2 else (str(cabe[0]) if cabe.size() == 1 else "")


## Dá pra trocar o turno dele sem passar do limite do cargo?
static func pode_mudar_turno(d: Dictionary, novo: String) -> bool:
	if novo == turno(d) or not TURNOS.has(novo):
		return false
	var cargo := str(d.get("funcao", ""))
	var lista: Array = Jogo.do_cargo(cargo).filter(func(f): return not is_same(f, d))
	return Operacao.ocupacao(lista + [{"turno": novo}]) <= maxi(Negocio.atual().limite_cargo(cargo, Jogo.layout), Operacao.ocupacao(lista + [d]))


static func mudar_turno(d: Dictionary, novo: String) -> bool:
	if not pode_mudar_turno(d, novo):
		return false
	d["turno"] = novo
	Progressao.ganhar("escala")
	Carreira.anotar(d, "turno_" + novo)
	Eventos.equipe_mudou.emit(d)
	return true


# --- O que o layout tem -----------------------------------------------------------------------------

## {papel: quantos} e mais: "lugares" (de sentar), "frio" (geladeira e congelador), "estacoes" (do chef), "andares" em uso
## além do térreo, "area" (m² do lote).
static func contar(layout: Dictionary) -> Dictionary:
	var n := {"lugares": 0, "frio": 0, "estacoes": 0, "andares": 0}
	var em_cima := {}
	for e in layout.get("pecas", []):
		var id := str((e as Dictionary).get("id", ""))
		var p := Dados.peca(id)
		var papel := str(p.get("papel", ""))
		if papel != "":
			n[papel] = int(n.get(papel, 0)) + 1
		if papel.begins_with("estacao_"):
			n["estacoes"] += 1
		if papel == "geladeira" or id.begins_with("congelador"):
			n["frio"] += 1
		var senta := 0
		if p.get("assento") is Dictionary:
			senta = ((p["assento"] as Dictionary).get("lugares", [0]) as Array).size()
			n["lugares"] += senta
		var y := float((e.get("pos", [0, 0, 0]) as Array)[1])
		if y > 2.5 and (senta > 0 or papel != ""):
			em_cima[floori(y / 2.5)] = true
	n["andares"] = em_cima.size()
	var lote: Dictionary = layout.get("lote", {"x": [-4.5, 4.5], "z": [-4, 7]})
	n["area"] = (float(lote["x"][1]) - float(lote["x"][0])) * (float(lote["z"][1]) - float(lote["z"][0]))
	return n


static var _de_fabrica := {}  # ramo:ampliação -> contar() da loja como ela vem


## O que a loja tem a mais que a do mesmo tamanho como veio de fábrica (nunca negativo).
static func a_mais(layout: Dictionary, ramo := "") -> Dictionary:
	ramo = Jogo.ramo if ramo == "" else ramo
	var amp := int(layout.get("ampliacao", 0))
	var chave := "%s:%d" % [ramo, amp]
	if not _de_fabrica.has(chave):
		_de_fabrica[chave] = contar(Jogo.layout_ampliado(amp, ramo))
	var base: Dictionary = _de_fabrica[chave]
	var n := contar(layout)
	var r := {"area": n["area"], "andares": n["andares"]}
	for k in n:
		if not r.has(k):
			r[k] = maxi(int(n[k]) - int(base.get(k, 0)), 0)
	return r


## Frentes de fogo a mais: cada chapa, fogão ou fritadeira além da primeira e cada estação do chef ocupa mais um cozinheiro.
## Bancada de pizza também, até duas por forno (cabem duas pizzas em cada).
## O primeiro fogão não conta: divide o cozinheiro com a chapa.
static func frentes_a_mais(mais: Dictionary) -> int:
	return int(mais.get("chapa", 0)) + maxi(int(mais.get("fogao", 0)) - 1, 0) + int(mais.get("fritadeira", 0)) / 2 + int(mais.get("estacoes", 0)) \
		+ mini(int(mais.get("bancada_pizza", 0)), int(mais.get("forno_pizza", 0)) * 2)


## Estoque que cabe com as geladeiras e congeladores a mais (até três contam).
static func mult_estoque(layout: Dictionary) -> float:
	return (1.0 + cfg("estoque_por_geladeira", 0.2) * mini(int(a_mais(layout).get("frio", 0)), 3) if not layout.is_empty() else 1.0) \
		+ Progressao.bonus("estoque")


# --- Posto fixo --------------------------------------------------------------------------------------

## Móveis em que esse cargo pode ter lugar fixo.
const POSTOS := {"cozinheiro": ["chapa", "fogao", "fritadeira", "bancada_pizza", "forno_pizza", "estacao_chef", "estacao_doces", "estacao_discos", "estacao_frituras",
	"estacao_sushi", "estacao_massas", "estacao_wok"], "atendente": ["caixa", "balcao"], "caixa": ["caixa"]}


static func postos_do_cargo(cargo: String, layout: Dictionary) -> Array:
	var papeis: Array = POSTOS.get(cargo, [])
	return (layout.get("pecas", []) as Array).filter(func(e): return papeis.has(str(Dados.peca(str(e.get("id", ""))).get("papel", ""))))


## O posto dele no layout de agora ({} = livre, ou o móvel foi vendido).
static func posto_de(d: Dictionary, layout: Dictionary) -> Dictionary:
	var marca := str(d.get("posto", ""))
	if marca != "":
		for e in postos_do_cargo(str(d.get("funcao", "")), layout):
			if str(e.get("marca", "")) == marca:
				return e
	return {}


## Prende num móvel ({} solta). A marca vai no móvel: ele pode mudar de lugar que o posto vai junto.
static func fixar_posto(d: Dictionary, entrada: Dictionary) -> void:
	if entrada.is_empty():
		d.erase("posto")
	else:
		if str(entrada.get("marca", "")) == "":
			entrada["marca"] = "p%08x" % randi()
		d["posto"] = str(entrada["marca"])
	Eventos.equipe_mudou.emit(d)


## "Chapa 2": com mais de um igual, numera.
static func nome_do_posto(entrada: Dictionary, layout: Dictionary) -> String:
	if entrada.is_empty():
		return Dados.t("oper_posto_livre")
	var id := str(entrada["id"])
	var iguais: Array = (layout.get("pecas", []) as Array).filter(func(e): return str(e.get("id", "")) == id)
	var n := Dados.t("peca_" + id)
	if iguais.size() < 2:
		return n
	for i in iguais.size():
		if is_same(iguais[i], entrada):
			return "%s %d" % [n, i + 1]
	return n


# --- Remanejar ---------------------------------------------------------------------------------------

## A nota que ele teria em outro cargo: o que já sabe vale; o que nunca fez começa pelo nível.
static func nota_no_cargo(d: Dictionary, cargo: String) -> float:
	var c := d.duplicate(true)
	c["funcao"] = cargo
	return Carreira.nota(c)


# --- Produção e carga ----------------------------------------------------------------------------------

## Tarefas por dia (média dos últimos dias trabalhados); sem histórico, o que fez hoje.
static func media(d: Dictionary) -> float:
	var p: Array = d.get("producao", [])
	if p.is_empty():
		return float(d.get("tarefas_hoje", 0))
	var s := 0.0
	for x in p:
		s += float(x)
	return s / p.size()


## Quanto do que ele aguenta sem cansar está usando (1 = no ponto).
static func carga(d: Dictionary) -> float:
	return maxf(media(d), float(d.get("tarefas_hoje", 0))) / maxf(Carreira.tarefas_confortaveis(d), 1.0)


## O quadro de um cargo: {cargo, tem, ocupa, limite, manha, tarde, carga, hoje, media, equipamento, estado, dica, args}
## estado: "vazio", "falta_gente", "falta_equipamento", "falta_turno", "sobra_gente", "sobra_equipamento" ou "ok".
static func quadro(cargo: String) -> Dictionary:
	var neg := Negocio.atual()
	var lista: Array = Jogo.do_cargo(cargo)
	var limite := neg.limite_cargo(cargo, Jogo.layout)
	var ativos: Array = lista.filter(func(f): return not Carreira.em_treino(f))
	var q := {"cargo": cargo, "tem": lista.size(), "ocupa": ocupacao(lista), "limite": limite, "carga": 0.0, "hoje": 0, "media": 0.0,
		"equipamento": neg.postos_de(cargo, Jogo.layout), "estado": "ok", "dica": "oper_dica_ok", "args": {}}
	for m in METADES:
		q[m] = ativos.filter(func(f): return na_metade(f, m)).size()
	for f in lista:
		q["hoje"] += int(f.get("tarefas_hoje", 0))
		q["media"] += media(f)
	for f in ativos:
		q["carga"] += carga(f) / ativos.size()
	var nome := Dados.t("funcao_" + cargo)
	q["args"] = {"cargo": nome.to_lower(), "motivo": neg.motivo_limite(cargo, Jogo.layout)}
	var tem_vaga := turno_livre(lista, limite) != ""
	if lista.is_empty():
		var precisa: bool = neg.equipe_minima(1).keys().any(func(c): return c == cargo and not Jogo.funcionarios.any(func(f): return neg.cobre(c, str(f["funcao"]))))
		q["estado"] = "vazio" if precisa else "ok"
		q["dica"] = "oper_dica_vazio" if precisa else "oper_dica_opcional"
	elif int(q["manha"]) == 0 or int(q["tarde"]) == 0:
		q["estado"] = "falta_turno"
		q["dica"] = "oper_dica_curso" if ativos.is_empty() else ("oper_dica_sem_manha" if int(q["manha"]) == 0 else "oper_dica_sem_tarde")
	elif int(q["equipamento"]) >= 0 and int(q["ocupa"]) > int(q["equipamento"]):
		q["estado"] = "falta_equipamento"
		q["dica"] = "oper_dica_falta_equipamento"
		q["args"].merge({"a": q["ocupa"], "b": q["equipamento"]})
	elif float(q["carga"]) > cfg("carga_alta", 1.15):
		q["estado"] = "falta_gente"
		q["dica"] = "oper_dica_falta_gente" if tem_vaga else "oper_dica_falta_espaco"
	elif lista.size() > 1 and float(q["media"]) > 0.0 and float(q["carga"]) < cfg("carga_baixa", 0.3):
		q["estado"] = "sobra_gente"
		q["dica"] = "oper_dica_sobra_gente"
	elif int(q["equipamento"]) >= 0 and int(q["equipamento"]) - int(q["ocupa"]) >= 2 and tem_vaga and float(q["carga"]) > 0.6:
		q["estado"] = "sobra_equipamento"
		q["dica"] = "oper_dica_sobra_equipamento"
		q["args"].merge({"n": int(q["equipamento"]) - int(q["ocupa"])})
	return q
