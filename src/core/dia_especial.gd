class_name DiaEspecial
extends RefCounted
## O que muda o dia (decisão do Diego, a partir do dia 5): críticos e eventos com regra especial, o rival
## do outro lado da rua e o fiscal da vigilância sanitária (raro e engraçado). O sorteio é feito no fim do
## dia, pro dia seguinte, e fica no save (Jogo.evento_dia e Jogo.rival). Números em config.json ("eventos",
## "rival", "fiscal").
##
## Eventos:
## - critico: um crítico gastronômico vem no meio do dia. Nota alta = reputação e XP; nota ruim = reputação cai.
## - rush: hora do rush no meio do dia (clientes 2× mais rápidos, gorjeta maior).
## - chuva: menos gente no balcão, mais paciência e mais delivery.
## - festival: uma receita do dia que muita gente pede e paga gorjeta melhor.

const EVENTOS := ["critico", "rush", "chuva", "festival"]
const JOGADAS_RIVAL := ["promocao", "boato", "fechado", "normal"]


static func cfg(chave: String) -> Dictionary:
	return Dados.cfg(chave, {})


## Sorteia o dia `n` (chamado no fim do dia anterior). `possiveis`: receitas que a loja faz (pro festival).
static func sortear(n: int, rng: RandomNumberGenerator, possiveis: Array) -> void:
	var ev := {}
	var c := cfg("eventos")
	if n >= int(c.get("dia", 5)) and rng.randf() < float(c.get("chance", 0.6)):
		ev["tipo"] = EVENTOS[rng.randi() % EVENTOS.size()]
		if ev["tipo"] == "festival":
			if possiveis.is_empty():
				ev = {}
			else:
				ev["receita"] = str(possiveis[rng.randi() % possiveis.size()])
	var f := cfg("fiscal")
	if n >= int(f.get("dia", 3)) and str(ev.get("tipo", "")) != "critico" and rng.randf() < float(f.get("chance", 0.1)):
		ev["fiscal"] = rng.randf_range(0.35, 0.7)  # em que parte do dia ele chega
	Jogo.evento_dia = ev
	var r := cfg("rival")
	if n >= int(r.get("dia", 4)):
		var rv: Dictionary = Jogo.rival
		if rv.is_empty():
			rv = {"aberto": n, "vitorias": 0}
			ev["rival_abriu"] = true
		var jogada: String = JOGADAS_RIVAL[rng.randi() % JOGADAS_RIVAL.size()] if not ev.has("rival_abriu") else "normal"
		if int(rv.get("vitorias", 0)) >= int(r.get("vitorias_pra_fechar", 3)):
			jogada = "fechado"  # apanhou 3 dias seguidos: fecha um dia "pra reforma"
			rv["vitorias"] = 0
		rv["jogada"] = jogada
		Jogo.rival = rv


static func tipo() -> String:
	return str(Jogo.evento_dia.get("tipo", ""))


static func rival_aberto() -> bool:
	return not Jogo.rival.is_empty()


static func jogada_rival() -> String:
	return str(Jogo.rival.get("jogada", "")) if rival_aberto() else ""


## Intervalo entre clientes × isto. `fracao`: quanto do dia já passou (0 a 1).
static func mult_intervalo(fracao: float) -> float:
	var m := 1.0
	if eh_rush(fracao):
		m *= float(cfg("eventos").get("rush_intervalo", 0.5))
	if tipo() == "chuva":
		m *= float(cfg("eventos").get("chuva_intervalo", 1.3))
	m *= float(cfg("rival").get("intervalo", {}).get(jogada_rival(), 1.0))
	m *= float(Lousa.carta().get("intervalo", 1.0)) * Bairro.mult_intervalo()
	return m


static func eh_rush(fracao: float) -> bool:
	var janela: Array = cfg("eventos").get("rush_janela", [0.4, 0.65])
	return (tipo() == "rush" or Lousa.eh("rush")) and fracao >= float(janela[0]) and fracao <= float(janela[1])


static func mult_paciencia() -> float:
	var m := 1.0
	if tipo() == "chuva":
		m *= float(cfg("eventos").get("chuva_paciencia", 1.2))
	m *= float(cfg("rival").get("paciencia", {}).get(jogada_rival(), 1.0))
	m *= float(Lousa.carta().get("paciencia", 1.0)) * Bairro.mult_paciencia_rua()
	return m


static func mult_gorjeta(receita: String, fracao: float) -> float:
	var m := 1.0
	if eh_rush(fracao):
		m *= float(cfg("eventos").get("rush_gorjeta", 1.2))
	if receita_festival() != "" and receita == receita_festival():
		m *= float(cfg("eventos").get("festival_gorjeta", 1.5))
	return m


## Delivery chega mais vezes na chuva.
static func mult_delivery() -> float:
	return float(cfg("eventos").get("chuva_delivery", 0.6)) if tipo() == "chuva" else 1.0


## Receita do festival (se o dia tem e a loja faz), pro sorteio do pedido.
static func receita_festival() -> String:
	if Lousa.eh("prato"):
		return str(Lousa.carta().get("receita", ""))
	return str(Jogo.evento_dia.get("receita", "")) if tipo() == "festival" else ""


## O crítico avaliou: nota alta dá reputação e XP, nota ruim tira reputação. Devolve o texto do aviso.
static func critico_avaliou(nota: float) -> String:
	var c := cfg("eventos")
	Jogo.evento_dia["critico_nota"] = nota
	if nota >= float(c.get("critico_bom", 4.5)):
		Jogo.reputacao = minf(Jogo.reputacao + float(c.get("critico_rep", 0.3)), 5.0)
		Jogo.ganhar_xp(int(c.get("critico_xp", 40)))
		Bairro.fato("critico_bom")
		return Dados.t("aviso_critico_bom")
	if nota < float(c.get("critico_ruim", 3.0)):
		Jogo.penalizar_reputacao(float(c.get("critico_rep_ruim", 0.2)))
		Bairro.fato("critico_ruim")
		return Dados.t("aviso_critico_ruim")
	return Dados.t("aviso_critico_ok")


## Fim do dia: a média do jogador contra a do rival (que melhora devagar com os dias).
static func placar_rival(media: float, atendidos: int) -> String:
	if not rival_aberto() or jogada_rival() == "fechado":
		return ""
	var r := cfg("rival")
	var dele := minf(float(r.get("media_base", 3.8)) + float(r.get("media_por_dia", 0.02)) * (Jogo.dia - int(Jogo.rival.get("aberto", Jogo.dia))), float(r.get("media_max", 4.4)))
	var notas := {"sua": ("%.1f" % media).replace(".", ","), "dele": ("%.1f" % dele).replace(".", ",")}
	if atendidos < int(r.get("minimo_clientes", 6)):
		Jogo.rival["vitorias"] = 0
		return Dados.t("rival_poucos")
	if notas["sua"] == notas["dele"]:
		return Dados.t("rival_empate", notas)
	if media > dele:
		Jogo.rival["vitorias"] = int(Jogo.rival.get("vitorias", 0)) + 1
		Jogo.reputacao = minf(Jogo.reputacao + float(r.get("rep_vitoria", 0.05)), 5.0)
		return Dados.t("rival_ganhou", notas)
	Jogo.rival["vitorias"] = 0
	return Dados.t("rival_perdeu", notas)


## Texto do começo do dia (popup), ou "" se o dia é comum.
static func texto_do_dia() -> String:
	var partes: Array = []
	match tipo():
		"critico": partes.append(Dados.t("evento_dia_critico"))
		"rush": partes.append(Dados.t("evento_dia_rush"))
		"chuva": partes.append(Dados.t("evento_dia_chuva"))
		"festival": partes.append(Dados.t("evento_dia_festival", {"receita": Dados.nome_receita(receita_festival())}))
	if Jogo.evento_dia.has("rival_abriu"):
		partes.append(Dados.t("rival_abriu", {"nome": Dados.t("rival_nome")}))
	elif rival_aberto():
		partes.append(Dados.t("rival_jogada_" + jogada_rival(), {"nome": Dados.t("rival_nome")}))
	if not Lousa.carta().is_empty():
		partes.push_front(Dados.t("evento_lousa", {"titulo": Lousa.titulo(Lousa.carta()), "bom": str(Lousa.carta()["bom"])}))
	if Bairro.estado().get("titulo_novo", false):
		partes.append(Dados.t("evento_fama", {"nome": str(Bairro.dados_fama().get("nome", "")), "desc": str(Bairro.dados_fama().get("desc", ""))}))
	for b in Bairro.boatos_de(Jogo.dia):
		partes.append(str(b["t"]))
	return "\n\n".join(partes)
