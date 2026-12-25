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
		var n: Negocio = NegocioVarejo.new() if str(Dados.negocios[id].get("motor", "")) == "varejo" else NegocioRestaurante.new()
		n.ramo = id
		n.dados = Dados.negocios[id]
		_feitos[id] = n
	return _feitos[id]


static func atual() -> Negocio:
	return de(Jogo.ramo)


static func todos() -> Array:
	return Dados.negocios.keys().filter(func(k): return not str(k).begins_with("_"))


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


## O dia de trabalho sem o jogador, com os campos da unidade no Jogo. `ctx`: {id, u, r, rng, gerente, ordens, lid, adm,
## org, lugar}. Preenche r (clientes, perdidos, vendas, gorjetas, compras, nota, fatos) e põe o dinheiro no caixa.
func servir_dia(_ctx: Dictionary) -> void:
	pass


## O resultado do dia de um relatório.
func lucro(r: Dictionary) -> float:
	return float(r["vendas"]) + float(r["gorjetas"]) - float(r["compras"]) - float(r["salarios"]) - float(r["fixo"]) - float(r.get("conserto", 0.0)) - float(r.get("recrutou", 0.0))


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
