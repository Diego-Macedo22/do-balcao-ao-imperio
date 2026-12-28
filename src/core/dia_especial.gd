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
	if Escola.ainda_aprendendo():  # rival, fiscal e eventos esperam as lições da família e um pouco de prática
		Jogo.evento_dia = ev
		return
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
	if Conversas.fiscal_avisado(n):
		ev["fiscal"] = 0.5  # o Cabo Nunes avisou
	Jogo.evento_dia = ev
	var r := cfg("rival")
	if n >= int(r.get("dia", 4)):
		var rv: Dictionary = Jogo.rival
		if rv.is_empty():
			rv = {"aberto": n, "vitorias": 0}
			ev["rival_abriu"] = true
		var jogada: String = JOGADAS_RIVAL[rng.randi() % JOGADAS_RIVAL.size()] if not ev.has("rival_abriu") else "normal"
		if str(rv.get("proxima", "")) in JOGADAS_RIVAL:
			jogada = str(rv["proxima"])  # o que o jogador leu espiando o quadro do Bigode
		rv.erase("proxima")
		if Projetos.socio_do_bigode() or Conversas.em_tregua(n):  # sócio não sabota sócio; nem quem devolveu o pão
			jogada = "normal"
		elif int(rv.get("vitorias", 0)) >= int(r.get("vitorias_pra_fechar", 3)):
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


# --- Espionagem (dentro da Bigode Lanches) ---------------------------------------------------------------------

## Uma vez por dia dá pra ler o quadro de planos dele.
static func pode_espiar() -> bool:
	return rival_aberto() and not Projetos.socio_do_bigode() and int(Jogo.rival.get("espiou", 0)) != Jogo.dia


## Lê a jogada de amanhã (fica marcada) e deixa a loja prevenida: amanhã a jogada dele só pega pela metade.
static func espiar() -> String:
	if not pode_espiar():
		return ""
	Jogo.rival["espiou"] = Jogo.dia
	Jogo.rival["prevenido"] = Jogo.dia + 1
	if not Jogo.rival.has("proxima"):
		var vai_fechar := int(Jogo.rival.get("vitorias", 0)) + 1 >= int(cfg("rival").get("vitorias_pra_fechar", 3))
		Jogo.rival["proxima"] = JOGADAS_RIVAL[randi() % JOGADAS_RIVAL.size()] if not vai_fechar else "normal"
	return Dados.t("rival_espiou_" + str(Jogo.rival["proxima"]))


static func prevenido() -> bool:
	return rival_aberto() and int(Jogo.rival.get("prevenido", 0)) == Jogo.dia


## O efeito `mult` da jogada do rival; prevenido, o que é ruim pra gente cai pela metade. `ruim_se_maior`: 1,2 é pior que 1?
static func _efeito_rival(mult: float, ruim_se_maior: bool) -> float:
	if prevenido() and (mult > 1.0) == ruim_se_maior:
		return lerpf(1.0, mult, 0.5)
	return mult


## Intervalo entre clientes × isto. `fracao`: quanto do dia já passou (0 a 1).
static func mult_intervalo(fracao: float) -> float:
	var m := 1.0
	if eh_rush(fracao):
		m *= float(cfg("eventos").get("rush_intervalo", 0.5))
	if tipo() == "chuva":
		m *= float(cfg("eventos").get("chuva_intervalo", 1.3))
	m *= _efeito_rival(float(cfg("rival").get("intervalo", {}).get(jogada_rival(), 1.0)), true)
	m *= Cardapio.mult_intervalo() * float(Lousa.carta().get("intervalo", 1.0))
	return m


static func eh_rush(fracao: float) -> bool:
	var janela: Array = cfg("eventos").get("rush_janela", [0.4, 0.65])
	return (tipo() == "rush" or Lousa.eh("rush")) and fracao >= float(janela[0]) and fracao <= float(janela[1])


static func mult_paciencia() -> float:
	var m := 1.0
	if tipo() == "chuva":
		m *= float(cfg("eventos").get("chuva_paciencia", 1.2))
	m *= _efeito_rival(float(cfg("rival").get("paciencia", {}).get(jogada_rival(), 1.0)), false)
	return m * float(Lousa.carta().get("paciencia", 1.0))


static func mult_gorjeta(receita: String, fracao: float) -> float:
	var m := 1.0
	if eh_rush(fracao):
		m *= float(cfg("eventos").get("rush_gorjeta", 1.2))
	if receita_festival() != "" and receita == receita_festival():
		m *= float(cfg("eventos").get("festival_gorjeta", 1.5))
	m *= Cardapio.mult_gorjeta(receita)
	return m


## Delivery chega mais vezes na chuva.
static func mult_delivery() -> float:
	return float(cfg("eventos").get("chuva_delivery", 0.6)) if tipo() == "chuva" else 1.0


## A receita que muita gente vai pedir hoje: a que você escreveu na lousa ou a do festival.
static func receita_festival() -> String:
	if Lousa.prato() != "":
		return Lousa.prato()
	return str(Jogo.evento_dia.get("receita", "")) if tipo() == "festival" else ""


## O crítico avaliou: nota alta dá reputação e XP, nota ruim tira reputação. Devolve o texto do aviso.
static func critico_avaliou(nota: float) -> String:
	var c := cfg("eventos")
	Jogo.evento_dia["critico_nota"] = nota
	if nota >= float(c.get("critico_bom", 4.5)):
		Jogo.reputacao = minf(Jogo.reputacao + float(c.get("critico_rep", 0.3)), 5.0)
		Progressao.ganhar("dia_critico")
		Conversas.estado()["critico_bom"] = Jogo.dia  # vai virar assunto
		return Dados.t("aviso_critico_bom")
	if nota < float(c.get("critico_ruim", 3.0)):
		Jogo.penalizar_reputacao(float(c.get("critico_rep_ruim", 0.2)))
		return Dados.t("aviso_critico_ruim")
	return Dados.t("aviso_critico_ok")


## Fim do dia: a média do jogador contra a do rival (que melhora devagar com os dias).
static func placar_rival(media: float, atendidos: int) -> String:
	if not rival_aberto() or jogada_rival() == "fechado" or Projetos.socio_do_bigode():
		return ""
	var r := cfg("rival")
	var dele := minf(float(r.get("media_base", 3.8)) + float(r.get("media_por_dia", 0.02)) * (Jogo.dia - int(Jogo.rival.get("aberto", Jogo.dia))), float(r.get("media_max", 4.4)))
	if atendidos >= int(r.get("minimo_clientes", 6)) and Dados.decimal(media) == Dados.decimal(dele):
		return Dados.t("cv_rival_empate", {"sua": Dados.decimal(media)})  # empate não tira nem dá vitória
	if atendidos < int(r.get("minimo_clientes", 6)):
		Jogo.rival["vitorias"] = 0
		return Dados.t("cv_rival_poucos")
	if media > dele:
		Jogo.rival["vitorias"] = int(Jogo.rival.get("vitorias", 0)) + 1
		Jogo.reputacao = minf(Jogo.reputacao + float(r.get("rep_vitoria", 0.05)), 5.0)
		return Dados.t("rival_ganhou", {"sua": Dados.decimal(media), "dele": Dados.decimal(dele)})
	Jogo.rival["vitorias"] = 0
	return Dados.t("rival_perdeu", {"sua": Dados.decimal(media), "dele": Dados.decimal(dele)})


## Texto do começo do dia (popup), ou "" se o dia é comum.
static func texto_do_dia() -> String:
	var partes: Array = []
	match tipo():
		"critico": partes.append(Dados.t("evento_dia_critico"))
		"rush": partes.append(Dados.t("evento_dia_rush"))
		"chuva": partes.append(Dados.t("evento_dia_chuva"))
		"festival": partes.append(Dados.t("evento_dia_festival", {"receita": Dados.nome_receita(receita_festival())}))
	if Cardapio.tema() != "":
		partes.append(Dados.t("evento_dia_tema", {"cozinha": Dados.t("cozinha_" + Cardapio.tema()), "n": Cardapio.meta_tema()}))
	if Jogo.evento_dia.has("rival_abriu"):
		partes.append(Dados.t("rival_abriu", {"nome": Dados.t("rival_nome")}))
	elif rival_aberto() and not Projetos.socio_do_bigode():
		partes.append(Dados.t("rival_jogada_" + jogada_rival(), {"nome": Dados.t("rival_nome")}))
	return "\n\n".join(partes)
