class_name Negocio
extends RefCounted
## Um ramo da empresa. O que é igual em toda unidade (terreno, obra, equipe, carreira, banco, relatórios, viagem) mora no
## Imperio, no Jogo e na Loja; aqui fica só o que muda de um ramo pro outro: a loja jogável, os cargos, o estado de uma
## unidade nova e como ela trabalha sem o jogador. Quem precisa saber pergunta `Negocio.de(ramo)` ou `Negocio.atual()`,
## nunca compara o nome do ramo.
##
## Dados em data/negocios.json. Motores: NegocioRestaurante e NegocioVarejo (este serve qualquer loja de prateleira).

const PADRAO := "lanchonete"

static var _feitos: Dictionary = {}

var ramo := PADRAO
var dados: Dictionary = {}


static func de(id: String) -> Negocio:
	if not Dados.negocios.has(id):
		id = PADRAO
	if not _feitos.has(id):
		var n: Negocio
		match str(Dados.negocios[id].get("motor", "")):
			"varejo": n = NegocioVarejo.new()
			"correios": n = NegocioCorreios.new()
			"quiosque": n = NegocioQuiosque.new()
			_: n = NegocioRestaurante.new()
		n.ramo = id
		n.dados = Dados.negocios[id]
		_feitos[id] = n
	return _feitos[id]


static func atual() -> Negocio:
	return de(Jogo.ramo)


## Os que se constroem em qualquer terreno (o quiosque só existe nos pontos da praia).
static func todos(com_praia := false) -> Array:
	return Dados.negocios.keys().filter(func(k): return not str(k).begins_with("_") and not Dados.negocios[k].get("em_obras", false) \
		and (com_praia or not Dados.negocios[k].get("so_na_praia", false)))


## A loja jogável da unidade em que o jogador está.
static func nova_loja() -> Loja:
	var l := atual().criar_loja()
	l.name = "Loja"
	return l


func nome() -> String:
	return Dados.t("ramo_" + ramo)


func cor() -> Color:
	return Color(str(dados.get("cor", "#FF7A3D")))


func eh_varejo() -> bool:
	return false


func cargos() -> Array:
	return dados.get("cargos", [])


## Tamanhos de prédio que o ramo constrói.
func portes() -> Array:
	return dados.get("portes", [])


## O móvel serve pra este ramo? Sem "ramos" no catálogo, vale pra todos; os de cozinha ficam só com quem cozinha.
func peca_serve(id: String) -> bool:
	var p := Dados.peca(id)
	if p.has("ramos"):
		return (p["ramos"] as Array).has(ramo)
	return not (dados.get("fora_grupos", []) as Array).has(str(p.get("grupo", "")))


# --- O que cada ramo responde ---------------------------------------------------------------------

func criar_loja() -> Loja:
	return Loja.new()


## Quantas pessoas do cargo cabem numa loja com este layout.
func limite_cargo(cargo: String, layout: Dictionary) -> int:
	var v: Array = (Dados.cfg("vagas_cargo", {}) as Dictionary).get(cargo, [1])
	return int(v[clampi(int(layout.get("ampliacao", 0)), 0, v.size() - 1)])


## Por que não cabe mais gente desse cargo, ou o que abriria vaga ("mais uma chapa abre vaga de cozinheiro").
func motivo_limite(cargo: String, _layout: Dictionary) -> String:
	return Dados.t("vaga_abre_" + cargo)


## Quantas pessoas do cargo os móveis da loja põem pra trabalhar ao mesmo tempo (-1: o cargo não depende de móvel).
func postos_de(cargo: String, layout: Dictionary) -> int:
	return limite_cargo(cargo, layout) if cargo == "caixa" else -1


## Quem o gerente contrata sozinho: {cargo: quantos}. `por_cargo` vem do porte do prédio.
func equipe_minima(por_cargo: int) -> Dictionary:
	var r := {}
	for c: String in dados.get("essenciais", []):
		r[c] = 1 if c == "zelador" else por_cargo
	return r


## Cargos que fazem o trabalho de `cargo` na conta do mínimo (garçom também atende).
func cobre(cargo: String, funcao: String) -> bool:
	return cargo == funcao


## O que uma unidade nova deste ramo tem de próprio (o Imperio completa o resto: caixa, reputação, obra).
func estado_inicial(_porte: Dictionary) -> Dictionary:
	return {}


## Uma unidade deste ramo acabou de nascer: o que a empresa passa a saber fazer.
func ao_inaugurar() -> void:
	pass


## O boneco do cargo com o uniforme da casa ("" = o de sempre, vestido pelo Funcionario.montar_corpo).
func modelo_da_equipe(_funcao: String, _sexo: String) -> String:
	return ""


## O freguês que já tem cara (conhecido, turma, gente da rua) entra aqui vestido como?
func modelo_do_fregues(modelo: String, _fixo: Dictionary) -> String:
	return modelo


## Que elenco de freguês entra aqui (assets/personagens/cliente_<tipo>_N): na areia, todo mundo de roupa de praia.
func visual_do_cliente(tipo: String) -> String:
	return tipo


# O dia sem o jogador (DiaUnidade chama, com os campos da unidade no Jogo). `ctx`: {id, u, r, plano, rng, gerente, ordens,
# lid, adm, org, lugar}. O que se decide uma vez por dia vai pro `plano`; o que acontece vai pro `r`.

## De manhã: quanta gente vem, como a equipe está hoje, as compras.
func abrir_dia(_ctx: Dictionary) -> void:
	pass


## O serviço de `de` até `ate` (frações do dia). Soma em r (clientes, perdidos, vendas, gorjetas, soma_notas) e no caixa.
## ctx["pendentes"]: quem já estava na loja; ctx["guardar"]: quantos dos últimos deixar esperando (devolve em "guardou").
func servir(_ctx: Dictionary, _de: float, _ate: float) -> void:
	pass


## O que deu errado até aqui vira linhas do relatório (uma vez só).
func resumir(_ctx: Dictionary) -> void:
	pass


## De noite: o que estraga, o pedido de amanhã.
func encerrar_dia(ctx: Dictionary) -> void:
	resumir(ctx)


## Quantos fregueses entram de `de` até `ate`, contando os pendentes e tirando os que ficam pro jogador.
func _quantos(ctx: Dictionary, demanda: float, de: float, ate: float) -> int:
	var n := int(demanda * ate) - int(demanda * de) + int(ctx.get("pendentes", 0))
	ctx["guardou"] = mini(int(ctx.get("guardar", 0)), n)
	return n - int(ctx["guardou"])


## Quanto do dia de trabalho cabe até `t`, se a manhã rende `metades[0]` e a tarde `metades[1]`.
static func _parte(metades: Array, t: float) -> float:
	var soma := float(metades[0]) + float(metades[1])
	if soma <= 0.0:
		return 0.0
	return float(metades[0]) * t * 2.0 / soma if t <= 0.5 else (float(metades[0]) + float(metades[1]) * (t - 0.5) * 2.0) / soma


## O resultado do dia de um relatório.
func lucro(r: Dictionary) -> float:
	return float(r["vendas"]) + float(r["gorjetas"]) + float(r.get("moveis", 0.0)) - float(r["compras"]) - float(r["salarios"]) - float(r["fixo"]) - float(r.get("conserto", 0.0)) - float(r.get("recrutou", 0.0))


## Cargos que atendem freguês (dividem o cansaço do dia pelo movimento).
func cargos_do_salao() -> Array:
	return []


## Custo do que foi vendido hoje na loja aberta (0 no restaurante: lá a compra já é a despesa do dia).
func custo_vendido() -> float:
	return 0.0


## Quanto o gerente pode gastar por dia repondo, na ordem "limite". Casa maior serve mais gente e a mesma ordem compra mais:
## `por_tamanho` do ramo é [vezes na loja pequena, quanto soma por ampliação].
func limite_de_compra(ordens: Dictionary, ampliacao: int) -> float:
	var t: Array = dados.get("compra_por_tamanho", [1.0, 1.0])
	return float(ordens.get("limite", 160.0)) * (float(t[0]) + float(t[1]) * ampliacao)
