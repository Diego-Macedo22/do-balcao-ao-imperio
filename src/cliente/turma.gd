class_name Turma
extends RefCounted
## Turma: 2 ou 3 clientes que chegam juntos. Um pede por todos, sentam na mesma mesa e, se todo mundo
## for servido quase na mesma hora, tem brinde e gorjeta. Regras e falas em data/bairro.json → "turmas".

var nome := ""
var membros: Array = []  # Cliente; o primeiro é quem fala no balcão
var notas: Array = []
var _da_equipe := false  # o cozinheiro faz um por vez: o prazo do brinde é maior
var _primeiro := -1.0  # hora em que o primeiro foi servido


static func cfg(chave: String, padrao = null) -> Variant:
	return Dados.bairro.get("turmas", {}).get(chave, padrao)


## Vem turma agora? `cabem`: quantos clientes a loja ainda aguenta; `lugares`: cadeiras livres na melhor mesa.
## Devolve o tamanho (0 = não vem).
static func sortear(rng: RandomNumberGenerator, cabem: int, lugares: int, na_correria: bool) -> int:
	var quantas := int(Bairro.hoje().get("turmas", 0))
	var teto := int(cfg("por_dia", 2)) + (1 if na_correria else 0)
	if Jogo.dia < int(cfg("dia", 3)) or quantas >= teto or mini(cabem, lugares) < 2:
		return 0
	if rng.randf() > float(cfg("chance_correria" if na_correria else "chance", 0.15)):
		return 0
	return rng.randi_range(2, mini(int(cfg("maximo", 3)), mini(cabem, lugares)))


static func nova(rng: RandomNumberGenerator) -> Turma:
	var t := Turma.new()
	var nomes: Array = cfg("nomes", ["Turma"])
	t.nome = str(nomes[rng.randi() % nomes.size()])
	Bairro.hoje()["turmas"] = int(Bairro.hoje().get("turmas", 0)) + 1
	return t


func lider() -> Cliente:
	return membros[0] if not membros.is_empty() and is_instance_valid(membros[0]) else null


func eh_lider(c: Cliente) -> bool:
	return not membros.is_empty() and membros[0] == c


## "Mesa pra 3! X-Burger, X-Salada sem picles e X-Burger com fritas."
func fala() -> String:
	var pedidos: Array = membros.map(func(c): return (c as Cliente).pedido.resumo())
	var ultimo: String = pedidos.pop_back()
	return Dados.t("turma_fala", {"nome": nome, "n": membros.size(), "pedidos": ", ".join(pedidos), "ultimo": ultimo})


## Um foi embora sem comer: o brinde vale pra quem ficou.
func saiu(c: Cliente) -> void:
	membros.erase(c)


## Um da turma recebeu o lanche. Devolve a gorjeta do brinde (só no último, e só se comeram juntos).
func recebeu(nota: float, agora: float, da_equipe := false) -> float:
	_da_equipe = _da_equipe or da_equipe
	notas.append(nota)
	if _primeiro < 0.0:
		_primeiro = agora
	if notas.size() < membros.size():
		return 0.0
	var janela := float(cfg("janela_equipe", 35.0)) * membros.size() if _da_equipe else float(cfg("janela", 30.0))
	var juntos := agora - _primeiro <= janela
	var bom: bool = notas.all(func(n): return float(n) >= float(cfg("nota", 3.5)))
	return float(cfg("gorjeta", 2.0)) * membros.size() if juntos and bom else 0.0


static func fala_de(chave: String, rng: RandomNumberGenerator) -> String:
	var falas: Array = cfg(chave, ["..."])
	return str(falas[rng.randi() % falas.size()])
