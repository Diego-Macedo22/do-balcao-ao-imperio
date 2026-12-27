class_name Acontecimentos
extends RefCounted
## O que aconteceu DE VERDADE no jogo (um furto, uma pizza elogiada, uma moto que voou), num lugar só. Quem faz acontecer
## chama `registrar`; quem reage (rede social, bairro, Seu Bigode, jornal) escuta `Eventos.aconteceu` ou lê a `lista`.
## Ninguém conhece ninguém: tirar um sistema não quebra os outros. Nada aqui inventa fato: sem registro, não há notícia.
##
## Cada fato: {n, tipo, dia, hora (0 a 1 do dia), loja (unidade), ...dados}. Só texto, número, lista e dicionário: vai no save.

const GUARDA := 80  # os últimos fatos; o que é importante pra sempre fica no estado de quem cuida


static func estado() -> Dictionary:
	var e := Jogo.extra("acontecimentos")
	if not e.has("lista"):
		e["lista"] = []
		e["n"] = 0
	return e


static func lista() -> Array:
	return estado()["lista"]


## `dados`: o que interessa a quem escuta (quem, receita, nota, valor...). `viram`: nomes de quem estava olhando.
static func registrar(tipo: String, dados: Dictionary = {}, viram: Array = []) -> Dictionary:
	var e := estado()
	e["n"] = int(e["n"]) + 1
	var f := dados.duplicate(true)
	f.merge({"n": e["n"], "tipo": tipo, "dia": Jogo.dia, "hora": snappedf(Jogo.fracao_dia, 0.001), "loja": Imperio.atual()}, true)
	if not viram.is_empty():
		f["viram"] = viram
	var l: Array = e["lista"]
	l.append(f)
	while l.size() > GUARDA:
		l.pop_front()
	Eventos.aconteceu.emit(f)
	return f


## Os fatos de um tipo nos últimos `dias` (1 = só hoje), do mais novo pro mais velho.
static func de(tipo: String, dias := 1) -> Array:
	var r := lista().filter(func(f): return str(f["tipo"]) == tipo and Jogo.dia - int(f["dia"]) < dias)
	r.reverse()
	return r


static func quantos(tipo: String, dias := 1) -> int:
	return de(tipo, dias).size()


## Quem está na loja perto o bastante pra ter visto: os nomes dos fregueses (os que têm nome primeiro).
static func testemunhas(loja: Node, onde: Vector3, raio := 7.0) -> Array:
	var r: Array = []
	if loja == null:
		return r
	for c in loja.clientes:
		if is_instance_valid(c) and c.is_inside_tree() and c.global_position.distance_to(onde) <= raio:
			var fixo: Dictionary = c.fixo if c.get("fixo") is Dictionary else {}
			if not fixo.is_empty():
				r.push_front(str(fixo.get("nome", "")))
			else:
				r.append("#%d" % int(c.numero))
	return r
