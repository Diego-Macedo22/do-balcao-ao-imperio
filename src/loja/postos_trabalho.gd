class_name PostosTrabalho
extends RefCounted
## Qual chapa, fogão, fritadeira ou bancada cada cozinheiro usa quando a loja tem mais de uma. Ninguém guarda reserva em
## lugar nenhum: o posto de cada um está em Funcionario.postos e vale enquanto ele trabalha ali. Quem é demitido, sai no
## fim do turno ou perde o móvel (vendido, na mão de quem arruma a loja) deixa de contar na mesma hora.

const TIPOS := ["chapa", "fogao", "fritadeira", "bancada", "bancada_pizza", "forno_pizza"]


## Está no chão da loja, dá pra usar? (vendida ou levantada pra mudar de lugar, não)
static func serve(o: Variant) -> bool:
	return is_instance_valid(o) and not (o as Node).is_queued_for_deletion() and not (o as CollisionObject3D).collision_layer == 0


static var _papeis := {}  # papel -> [peças], dos móveis que a loja tem agora
static var _de_quem := 0  # a loja e a lista de móveis do índice acima
static var _quais := 0


## Os móveis da loja com esse papel (mesmo os que estão na mão de alguém). Cada cozinheiro pergunta várias vezes por quadro:
## a loja só é varrida de novo quando entra ou sai móvel.
static func com_papel(loja: Loja, papel: String) -> Array:
	var quais := loja.pecas.hash()
	if _de_quem != loja.get_instance_id() or _quais != quais:
		_de_quem = loja.get_instance_id()
		_quais = quais
		_papeis = {}
		for o in loja.pecas:
			if is_instance_valid(o):
				var dele := str(Dados.peca((o as ObjetoLoja).id_peca).get("papel", ""))
				if not _papeis.has(dele):
					_papeis[dele] = []
				_papeis[dele].append(o)
	return _papeis.get(papel, [])


## Todas as peças desse papel que dá pra usar agora; a principal da loja vem primeiro.
static func de(loja: Loja, tipo: String) -> Array:
	var lista: Array = []
	var principal: Variant = loja.get(tipo)
	if serve(principal):
		lista.append(principal)
	for o in com_papel(loja, tipo):
		if serve(o) and not lista.has(o):
			lista.append(o)
	return lista


## Quantos cozinheiros cabem usando a peça ao mesmo tempo.
static func pessoas(o: ObjetoLoja) -> int:
	if o is Fritadeira:
		return maxi((o as Fritadeira).cestos.size(), 1)
	if o is Chapa:  # a grande tem 6 lugares e comporta três
		return maxi(int(Operacao.cfg("pessoas_chapa", 2)) * (o as Chapa).lugares() / Chapa.LUGARES, 1)
	if o is BancadaPizza:
		return 1
	if o is FornoPizza:
		return (o as FornoPizza).lugares()
	return int(Operacao.cfg("pessoas_bancada", 2))


## Quem está com a peça reservada, fora `menos`.
static func quem_usa(loja: Loja, o: ObjetoLoja, menos: Node = null) -> Array:
	return loja.funcionarios_nos.filter(func(f): return is_instance_valid(f) and f != menos and not f.em_curso \
		and (f as Funcionario).postos.values().any(func(p): return is_instance_valid(p) and p == o))


static func lugares_livres(o: ObjetoLoja) -> int:
	if o is Fritadeira:
		return (o as Fritadeira).cestos.size() - _ocupados(o)
	if o is Chapa:
		return (o as Chapa).lugares() - _ocupados(o)
	if o is FornoPizza:
		return (o as FornoPizza).lugares() - _ocupados(o)
	return 1


static func _ocupados(o: ObjetoLoja) -> int:
	if o is Fritadeira:
		return (o as Fritadeira).cestos.filter(func(c): return bool(c.get("fritando", false))).size()
	if o is FornoPizza:
		return (o as FornoPizza).pizzas.size()
	return (o as Chapa).carnes.size() if o is Chapa else 0


## A melhor peça pra `f` agora, ou null se estão todas cheias de gente. Conta a distância, quem já está lá, o que já está
## no fogo, o jogador trabalhando nela e o posto preferido; se só sobra uma e um colega espera com pedido mais velho, é dele.
static func escolher(loja: Loja, f: Funcionario, tipo: String) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var menor := INF
	var vagas := 0
	for o: ObjetoLoja in de(loja, tipo):
		var gente := quem_usa(loja, o, f).size()
		if gente >= pessoas(o):
			continue
		vagas += pessoas(o) - gente
		var ponto := f.ponto_de_uso(o)
		if not loja.liga_andares(f.global_position, ponto):
			continue
		var peso := f.global_position.distance_to(ponto) + 16.0 * gente + 0.8 * _ocupados(o)
		if absf(ponto.y - f.global_position.y) > 1.0:
			peso += 12.0  # subir escada no meio do pedido
		if lugares_livres(o) <= 0:
			peso += 15.0
		if loja.jogador != null and loja.jogador.global_position.distance_to(ponto) < 0.9:
			peso += 4.0
		if f.meu_posto() == o:
			peso -= 10.0
		if peso < menor:
			menor = peso
			melhor = o
	if melhor != null and _na_frente(loja, f, tipo) >= vagas:
		return null
	return melhor


## Quantos colegas esperam essa peça com um pedido que chegou antes do dele (ou de quem está perdendo a paciência).
static func _na_frente(loja: Loja, f: Funcionario, tipo: String) -> int:
	return loja.funcionarios_nos.filter(func(x): return is_instance_valid(x) and x != f and (x as Funcionario).aguarda == tipo \
		and _pressa(x) < _pressa(f)).size()


static func _pressa(f: Funcionario) -> float:
	if not is_instance_valid(f.cliente):
		return INF
	return f.cliente.numero + (-1000.0 if f.cliente.paciencia < f.cliente.paciencia_max * 0.25 else 0.0)
