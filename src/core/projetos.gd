class_name Projetos
extends RefCounted
## Os projetos da empresa: o que os níveis 9 a 22 abrem além de mais filiais. Cada um se paga uma vez e muda um sistema
## que já existe, em todas as unidades (a campanha é a única que se repete, uma unidade por vez).
## - central: ingrediente mais barato pra todo mundo (custo_caixa).
## - campanha: mais movimento numa unidade por alguns dias (mult_movimento).
## - academia: curso mais curto, mais barato e que ensina mais (Carreira).
## - bigode: sociedade com o Seu Bigode. As jogadas dele acabam e ele paga a sua parte todo dia (DiaEspecial, virar_dia).
## - diretoria: a sede orienta os gerentes e dá fama à marca, em todas as unidades (bonus_gerente, mult_movimento).
## - solar: conta de luz pela metade em todas (mult_luz).
## - transportadora: a mercadoria e os ingredientes chegam mais baratos (mult_compra).
## - fidelidade: cartão da rede, com freguês mais paciente e gorjeta maior (fidelidade).
## Preços e efeitos em data/imperio.json ("projetos"); o nível de cada um, em "sistemas". Estado em
## Jogo.imperio["projetos"] = {id: dia em que foi feito} e Jogo.imperio["campanhas"] = {unidade: último dia}.

const ORDEM := ["central", "campanha", "academia", "bigode", "diretoria", "solar", "transportadora", "fidelidade"]


static func cfg(id: String) -> Dictionary:
	return Dados.imperio.get("projetos", {}).get(id, {})


static func feitos() -> Dictionary:
	return Imperio.estado().get_or_add("projetos", {})


static func tem(id: String) -> bool:
	return feitos().has(id)


static func preco(id: String) -> float:
	return float(cfg(id).get("preco", 0))


## Por que ainda não dá ("" = dá). A campanha pede a unidade.
static func motivo(id: String, unidade := "") -> String:
	if not Imperio.liberado(id):
		return Dados.t("projeto_nivel", {"n": Imperio.nivel_do_sistema(id)})
	if id == "campanha":
		if campanha_ate(unidade) >= Jogo.dia:
			return Dados.t("projeto_campanha_ativa", {"n": campanha_ate(unidade) - Jogo.dia + 1})
	elif tem(id):
		return Dados.t("projeto_feito")
	if id == "bigode" and not DiaEspecial.rival_aberto():
		return Dados.t("projeto_sem_bigode")
	if Banco.disponivel() < preco(id):
		return Dados.t("sem_dinheiro")
	return ""


static func fazer(id: String, unidade := "") -> bool:
	if cfg(id).is_empty() or motivo(id, unidade) != "" or (id == "campanha" and not Imperio.unidades().has(unidade)):
		return false
	if not Banco.pagar(preco(id), "projeto", Dados.t("sistema_" + id)):
		return false
	if id == "campanha":
		(Imperio.estado().get_or_add("campanhas", {}) as Dictionary)[unidade] = Jogo.dia + int(cfg(id).get("dias", 3)) - 1
		Progressao.ganhar("campanha")
	else:
		feitos()[id] = Jogo.dia
		Progressao.ganhar("projeto", 1, id)
	if id == "bigode":  # assinou: a jogada de hoje já não vale
		Jogo.rival["jogada"] = "normal"
		Jogo.rival.erase("proxima")
	Jogo.salvar()
	Eventos.imperio_mudou.emit()
	return true


# --- Efeitos --------------------------------------------------------------------------------------

## Preço da caixa de um ingrediente, pro jogador e pros gerentes.
static func custo_caixa(ing: String, padrao := 0.0) -> float:
	var c := float(Dados.produtos.get(ing, {}).get("custo_caixa", padrao))
	var m := mult_compra() * (1.0 - float(cfg("central").get("desconto", 0.0)) if tem("central") else 1.0)
	return snappedf(c * m, 0.5) if m < 1.0 else c


## O que a frota própria e a casa (nível e especialidade) tiram do preço de qualquer compra.
static func mult_compra() -> float:
	return (1.0 - Progressao.bonus("compra")) * (1.0 - float(cfg("transportadora").get("desconto", 0.0)) if tem("transportadora") else 1.0)


static func mult_luz() -> float:
	return float(cfg("solar").get("luz", 1.0)) if tem("solar") else 1.0


static func fidelidade(chave: String) -> float:
	return float(cfg("fidelidade").get(chave, 0.0)) if tem("fidelidade") else 0.0


static func campanha_ate(unidade: String) -> int:
	return int(Imperio.estado().get("campanhas", {}).get(unidade, -1))


## A campanha no ar naquela unidade e a fama da sede, que vale em todas.
static func mult_movimento(unidade: String) -> float:
	var fama := float(cfg("diretoria").get("movimento", 1.0)) if tem("diretoria") else 1.0
	return fama * (float(cfg("campanha").get("movimento", 1.0)) if campanha_ate(unidade) >= Jogo.dia else 1.0)


static func socio_do_bigode() -> bool:
	return tem("bigode")


## Pontos a mais de liderança, administração e organização que a sede dá a quem gerencia.
static func bonus_gerente() -> float:
	return float(cfg("diretoria").get("gerentes", 0)) if tem("diretoria") else 0.0


## A virada do dia da empresa: a parte do Bigode entra na conta e a campanha que acabou avisa.
static func virar_dia() -> Array:
	var fatos: Array = []
	if socio_do_bigode():
		var v := float(cfg("bigode").get("por_dia", 0))
		Banco.lancar("sociedade", v, Dados.t("rival_nome"))
		fatos.append({"chave": "imperio_fato_socio", "args": {"nome": Dados.t("rival_nome"), "v": AppKit.dinheiro(v)}, "tom": "bom"})
	var campanhas: Dictionary = Imperio.estado().get("campanhas", {})
	for u: String in campanhas.keys():
		if int(campanhas[u]) <= Jogo.dia:
			campanhas.erase(u)
			fatos.append({"chave": "imperio_fato_campanha", "args": {"nome": Imperio.nome(u)}, "tom": "info"})
	return fatos
