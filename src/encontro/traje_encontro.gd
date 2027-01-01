class_name TrajeEncontro
extends RefCounted
## Ponte entre o desfile e o acervo do provador (src/estilo): quem participa vem com um traje completo, montado peça por peça no corpo
## de verdade. Tudo é carregado por caminho: sem o acervo no projeto, `ligar` não faz nada e o Encontro veste as fantasias simples.

const PASTA := "res://src/estilo/%s.gd"
const BANCO := "res://data/estilo/cosplay.json"
## tribo do pedido -> mundo do desfile. O que não está aqui é de "outro" mundo.
const MUNDO := {"animal": "bichos", "natureza": "bichos", "magia": "reino", "medieval": "reino", "aventura": "reino", "pirata": "reino", "lendario": "reino", "noite": "reino",
	"heroi": "acao", "luta": "acao", "ninja": "acao", "samurai": "acao", "espaco": "acao", "cyber": "acao"}
const ENFEITES := ["cabeca", "costas", "maos", "rosto", "detalhe", "bracos"]
const LUGARES := ["tronco", "pernas", "pes", "cabelo", "costas", "cabeca", "maos", "rosto", "detalhe", "bracos"]  # a ordem de vestir
const NO_TEMA := 0.5  # quantos vêm de propósito no tema do dia

static var _s: Dictionary = {}  # nome -> Script
static var _pecas: Dictionary = {}  # lugar -> ids do acervo
static var _prontos: Array = []  # [{p: pedido, look}]
static var _fazendo: Dictionary = {}
static var _usados: Array = []  # os últimos personagens: ninguém vem repetido


static func existe() -> bool:
	return ResourceLoader.exists(BANCO) or FileAccess.file_exists(BANCO) if ["estilo", "traje", "pedido_estilo"].all(func(n): return ResourceLoader.exists(PASTA % n)) else false


static func ligar() -> void:
	if not _s.is_empty() or not existe():
		return
	for n in ["estilo", "traje", "pedido_estilo"]:
		_s[n] = load(PASTA % n)
	if _s.values().any(func(x): return x == null or not x.can_instantiate()):
		_s = {}
		return
	Encontro.sorteia_traje = sortear
	Encontro.veste_corpo = vestir


static func desligar() -> void:
	_s = {}
	Encontro.sorteia_traje = Callable()
	Encontro.veste_corpo = Callable()


## Este corpo veste o acervo? Sem acervo, todo corpo serve (a fantasia simples vai em qualquer um).
static func serve(modelo: String) -> bool:
	return _s.is_empty() or bool(_s["traje"].serve(modelo))


static func modelos() -> Array:
	return _s["traje"].adultos() if not _s.is_empty() else []


## Montar um conjunto avalia milhares de combinações: o EncontroVivo chama isto a cada quadro enquanto o dono monta o palco, e os
## trajes vão ficando prontos aos poucos, sem travar a tela. `micros` é o que se pode gastar agora.
static func preparar(rng: RandomNumberGenerator, tema: String, quantos: int, micros: int) -> void:
	var fim := Time.get_ticks_usec() + micros
	while _prontos.size() < quantos and Time.get_ticks_usec() < fim:
		if _fazendo.is_empty():
			_comecar(rng, tema)
		elif _provar():
			_prontos.append({"p": _fazendo["p"], "look": _fazendo["look"]})
			_fazendo = {}


static func zerar() -> void:
	_prontos = []
	_fazendo = {}


static func _comecar(rng: RandomNumberGenerator, tema: String) -> void:
	var banco: Dictionary = _s["pedido_estilo"].banco("cosplay")
	var livres: Array = banco.keys().filter(func(q): return not _usados.has(q))
	var no_tema: Array = livres.filter(func(q): return MUNDO.get(str(banco[q]["tribo"]), "outro") == tema)
	if rng.randf() < NO_TEMA and not no_tema.is_empty():
		livres = no_tema
	var qual: String = livres[rng.randi() % livres.size()]
	_usados.append(qual)
	while _usados.size() > 14:
		_usados.pop_front()
	_fazendo = {"p": _s["pedido_estilo"].novo("montar_cosplay", "cliente_normal", rng, qual), "look": {}, "lugar": 0, "peca": -1}


## Experimenta uma peça no lugar da vez e fica com ela se o conjunto melhorou. true = o traje ficou pronto.
static func _provar() -> bool:
	var f := _fazendo
	if int(f["lugar"]) >= LUGARES.size():
		return true
	var lugar: String = LUGARES[f["lugar"]]
	if _pecas.is_empty():
		for l: String in LUGARES:
			_pecas[l] = _s["estilo"].acervo("cosplay", l, true)
	if int(f["peca"]) < 0:
		f["melhor"] = f["look"]
		f["nota"] = float(_s["estilo"].avaliar(f["look"], f["p"])["satisfacao"]) if not (f["look"] as Dictionary).is_empty() else -1.0
	f["peca"] = int(f["peca"]) + 1
	if int(f["peca"]) >= (_pecas[lugar] as Array).size():
		f["look"] = f["melhor"]
		f["lugar"] = int(f["lugar"]) + 1
		f["peca"] = -1
		return false
	var id: String = _pecas[lugar][f["peca"]]
	for tom in (_s["estilo"].peca(id)["tons"] as Array).size():
		var x: Dictionary = _s["estilo"].por(f["look"], id, tom)
		var n := float(_s["estilo"].avaliar(x, f["p"])["satisfacao"])
		if n > float(f["nota"]) + 0.0001:
			f["nota"] = n
			f["melhor"] = x
	return false


## {} quando o corpo desta pessoa não aceita o acervo (o Encontro põe a fantasia simples).
static func sortear(rng: RandomNumberGenerator, modelo: String, tema: String) -> Dictionary:
	if not bool(_s["traje"].serve(modelo)):
		return {}
	if _prontos.is_empty():  # abriu os portões correndo: este monta na hora
		preparar(rng, tema, 1, 5000000)
	if _prontos.is_empty():
		return {}
	var x: Dictionary = _prontos.pop_front()
	var look: Dictionary = (x["look"] as Dictionary).duplicate(true)
	var tem: Array = ENFEITES.filter(func(l): return look.has(l))
	for k in rng.randi() % 3:  # nem todo mundo terminou o traje a tempo
		if tem.size() > 1:
			look.erase(tem.pop_at(rng.randi() % tem.size()))
	return {"look": look, "fem": not PedidoCabelo.masculino(modelo), "nome": _s["pedido_estilo"].chave(x["p"], "quem"), "tema": MUNDO.get(str(x["p"]["tribo"]), "outro"), "detalhes": mini(tem.size(), 4)}


static func vestir(corpo: Node3D, t: Dictionary) -> void:
	corpo.set_meta("traje_fem", t["fem"])
	_s["traje"].vestir(corpo, t["look"])
