class_name Turma
extends RefCounted
## Turma: 2 ou 3 clientes que chegam juntos. Um pede por todos, sentam na mesma mesa e, se todo mundo for servido quase na
## mesma hora, tem brinde e gorjeta. Regras em data/conversas.json (regras.turma); textos em cv_turma_*.

var nome := ""
var membros: Array = []  # Cliente; o primeiro é quem fala no balcão
var notas: Array = []
var _da_equipe := false  # o cozinheiro faz um por vez: o prazo do brinde é maior
var _primeiro := -1.0  # hora (Loja.relogio) em que o primeiro foi servido


static func cfg(chave: String, padrao: Variant = 0) -> Variant:
	return (Conversas.regra("turma", {}) as Dictionary).get(chave, padrao)


## Vem turma agora? `cabem`: quantos clientes a loja ainda aguenta; `lugares`: cadeiras livres na melhor mesa. 0 = não vem.
static func sortear(rng: RandomNumberGenerator, cabem: int, lugares: int, correria: bool) -> int:
	var teto := int(cfg("por_dia", 2)) + (1 if correria else 0)
	if not Bairro.ligado() or Conversas.calado or Escola.ainda_aprendendo() or Jogo.dia < int(cfg("dia", 4)) \
			or int(Conversas.hoje().get("turmas", 0)) >= teto or mini(cabem, lugares) < 2:
		return 0
	if rng.randf() > float(cfg("chance_correria" if correria else "chance", 0.12)):
		return 0
	return rng.randi_range(2, mini(int(cfg("maximo", 3)), mini(cabem, lugares)))


static func nova() -> Turma:
	var t := Turma.new()
	t.nome = Conversas.fala("turma_nome")
	Conversas.hoje()["turmas"] = int(Conversas.hoje().get("turmas", 0)) + 1
	return t


func lider() -> Cliente:
	return membros[0] if not membros.is_empty() and is_instance_valid(membros[0]) else null


func eh_lider(c: Cliente) -> bool:
	return lider() == c


## "Mesa pra 3! X-Burger, X-Salada sem picles e X-Burger com fritas."
func fala() -> String:
	var pedidos: Array = membros.map(func(c): return (c as Cliente).pedido.resumo())
	var ultimo: String = pedidos.pop_back()
	return Dados.t("cv_turma_fala", {"nome": nome, "n": membros.size(), "pedidos": ", ".join(pedidos), "ultimo": ultimo})


## Um foi embora sem comer: o brinde vale pra quem ficou.
func saiu(c: Cliente) -> void:
	membros.erase(c)


## Todo mundo já comeu?
func completa() -> bool:
	return notas.size() >= membros.size()


## Um da turma recebeu o lanche. Devolve a gorjeta do brinde (só no último, e só se comeram juntos e gostaram).
func recebeu(nota: float, agora: float, da_equipe := false) -> float:
	_da_equipe = _da_equipe or da_equipe
	notas.append(nota)
	if _primeiro < 0.0:
		_primeiro = agora
	if not completa() or notas.size() < 2:
		return 0.0
	var bom: bool = notas.all(func(n): return float(n) >= float(cfg("nota", 3.5)))
	return float(cfg("gorjeta", 2.0)) * notas.size() if agora - _primeiro <= janela() and bom else 0.0


## Quanto pode passar do primeiro ao último prato e ainda valer o brinde.
func janela() -> float:
	return float(cfg("janela_equipe", 45.0)) * notas.size() if _da_equipe else float(cfg("janela", 40.0)) * Ritmo.esticar()
