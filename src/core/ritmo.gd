class_name Ritmo
extends RefCounted
## O ritmo do jogo num lugar só: quanto dura o dia, de quanto em quanto tempo chega cliente, quanta paciência ele tem, quanto
## a comida espera no fogo e quanto um erro pesa. Três coisas mandam: o ritmo que o jogador escolheu (Relaxado, Normal,
## Desafiador), a EXPERIÊNCIA de verdade dele (clientes servidos, receitas dominadas, dias, nível: não só o calendário) e
## como foi o último dia (sufoco: foi mal, o próximo vem mais calmo). Números em config.json ("ritmo").
##
## A experiência que vale é a da manhã (Jogo.iniciar_dia): o relógio e o movimento não mudam no meio do dia.

const MODOS := ["relaxado", "normal", "desafiador"]
const REFERENCIA := 240.0  # s: o dia em que os intervalos do config foram acertados


static func cfg(chave: String, padrao: Variant = null) -> Variant:
	return Dados.cfg("ritmo", {}).get(chave, padrao)


static func estado() -> Dictionary:
	return Jogo.extra("ritmo")


static func modo() -> String:
	var m := str(Jogo.extras.get("ritmo", {}).get("modo", "normal"))
	return m if m in MODOS else "normal"


static func definir_modo(m: String) -> void:
	if m in MODOS:
		estado()["modo"] = m


static func _do_modo(chave: String, padrao := 1.0) -> float:
	return float((cfg("modos", {}) as Dictionary).get(modo(), {}).get(chave, padrao))


# --- Experiência ------------------------------------------------------------------------------------

## 0 = nunca jogou, 1 = domina. Prática pesa mais que calendário.
static func medir() -> float:
	var pesos: Dictionary = cfg("experiencia", {})
	var servidos := clampf(Escola.atendidos() / float(pesos.get("atendidos", 50)), 0.0, 1.0)
	var pratos := Jogo.maestria.values().filter(func(n): return int(n) >= 3).size()
	var dominio := clampf(pratos / float(pesos.get("receitas", 5)), 0.0, 1.0)
	var dias := clampf((Jogo.dia - 1) / float(pesos.get("dias", 10)), 0.0, 1.0)
	var nivel := clampf((Progressao.nivel_rede() - 1) / float(pesos.get("nivel", 4)), 0.0, 1.0)
	return servidos * 0.45 + dominio * 0.25 + dias * 0.15 + nivel * 0.15


## A de hoje. Quem não está na escola (já sabe jogar, save antigo, loja de prateleira) entra direto no ritmo cheio.
static func experiencia() -> float:
	if not Escola.ativa():
		return 1.0
	return float(Jogo.extras.get("ritmo", {}).get("exp", 0.0))


## De manhã: guarda a experiência do dia e o sufoco de ontem.
static func novo_dia() -> void:
	if Escola.ativa():
		estado()["exp"] = snappedf(medir(), 0.001)


## Fim do dia: foi mal (nota baixa, gente esperando demais) -> amanhã mais calmo; foi muito bem -> volta ao normal.
static func fechar_dia(registro: Dictionary) -> void:
	if not Escola.ativa():
		return
	var notas: Array = registro.get("notas", [])
	if notas.is_empty():
		return
	var media := 0.0
	for n in notas:
		media += float(n)
	media /= notas.size()
	var s := sufoco()
	if media < 3.4 or float(registro.get("esperaram_demais", 0)) / notas.size() >= 0.25:
		s += 0.35
	elif media > 4.2:
		s -= 0.25
	estado()["sufoco"] = clampf(s, 0.0, 1.0)


## 0 = tranquilo, 1 = o jogador está se afogando.
static func sufoco() -> float:
	return float(Jogo.extras.get("ritmo", {}).get("sufoco", 0.0))


# --- O dia ------------------------------------------------------------------------------------------

## Segundos de loja aberta (hora_abre às hora_fecha).
static func duracao_dia() -> float:
	var base := float(Dados.cfg("duracao_dia_segundos", 360))
	return base * _do_modo("dia") * lerpf(float(cfg("dia_iniciante", 1.2)), 1.0, minf(experiencia() * 2.0, 1.0))


## O dia ficou maior, mas a gente que passa é a mesma: tudo o que chega por relógio (clientes, entregas, sujeira) estica junto.
static func esticar() -> float:
	return duracao_dia() / REFERENCIA


## Clientes mais espaçados pra quem está começando (e pra quem se afogou ontem).
static func calma() -> float:
	return lerpf(float(cfg("calma_iniciante", 1.9)), 1.0, _curva(experiencia())) * (1.0 + 0.5 * sufoco()) / _do_modo("movimento")


## Quantos clientes ao mesmo tempo, no máximo (`teto`: o que a loja aguenta).
static func max_clientes(teto: int) -> int:
	if not Escola.ativa():
		return teto
	var n := lerpf(float(cfg("clientes_iniciante", 2)), float(teto), _curva(experiencia())) - 1.5 * sufoco()
	return clampi(roundi(n), 1, teto)


## Sobe devagar no começo: o meio do caminho chega depois da metade da prática.
static func _curva(e: float) -> float:
	return pow(clampf(e, 0.0, 1.0), 1.5)


## Perto da hora de fechar, quem está começando termina quem já entrou antes de receber mais gente.
static func porta_encostada(fracao: float) -> bool:
	return Escola.ativa() and fracao > 0.9 and experiencia() < float(cfg("confere_ate", 0.45))


# --- Cliente ----------------------------------------------------------------------------------------

## Quanto a paciência do cliente estica: iniciante tem mais, prato comprido tem mais, prato que ele nunca fez tem mais.
static func mult_paciencia(p: Pedido = null) -> float:
	var faixa: Array = cfg("paciencia", [1.5, 1.2])
	var m := lerpf(float(faixa[0]), float(faixa[1]), _curva(experiencia())) * _do_modo("paciencia") * (1.0 + Progressao.bonus("paciencia") + Projetos.fidelidade("paciencia"))
	if p == null:
		return m
	m *= 1.0 + float(cfg("paciencia_por_etapa", 0.05)) * maxi(complexidade(p) - 3, 0)
	if Escola.ativa() and not Escola.ja_fez(p.receita):
		m *= float(cfg("paciencia_receita_nova", 1.2))
	return m


## Freguês apressado só aparece depois do primeiro dia de prática.
static func aceita_pressa(paciencia_do_tipo: float) -> bool:
	return paciencia_do_tipo >= float(Dados.clientes["tipos"]["normal"]["paciencia"]) or experiencia() >= 0.2


## Quantas coisas o pedido junta: ingredientes, fritas, bebida e extra.
static func complexidade(p: Pedido) -> int:
	var receita: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {}).get(p.receita, {})
	return (receita.get("ingredientes", []) as Array).size() - p.sem.size() + p.mais.size() + int(p.fritas) + int(p.bebida != "") + int(p.extra != "")


## Quanto tempo a mais a comida pronta espera no fogo antes de queimar.
static func margem_fogo() -> float:
	return lerpf(float(cfg("fogo_iniciante", 2.0)), 1.0, _curva(experiencia())) * _do_modo("fogo")


## Quanto um erro pesa na nota (1 = o de sempre). Começa pela metade e chega ao cheio com a prática.
static func peso_do_erro() -> float:
	return lerpf(float(cfg("erro_iniciante", 0.45)), 1.0, _curva(experiencia())) * _do_modo("erro")


## A nota do lanche como o cliente de hoje sente.
static func suavizar(nota: float) -> float:
	return clampf(5.0 - (5.0 - nota) * peso_do_erro(), 0.0, 5.0)


## O jogo confere o lanche com o jogador antes de deixar errar: sempre no Relaxado, enquanto aprende no Normal, nunca no
## Desafiador (fora das lições).
static func confere() -> bool:
	match modo():
		"relaxado": return true
		"desafiador": return false
	return Escola.ativa() and experiencia() < float(cfg("confere_ate", 0.45))
