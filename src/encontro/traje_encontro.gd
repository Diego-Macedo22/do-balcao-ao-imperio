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
const NO_TEMA := 0.5  # quantos vêm de propósito no tema do dia

static var _s: Dictionary = {}  # nome -> Script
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


## {} quando o corpo desta pessoa não aceita o acervo (o Encontro põe a fantasia simples).
static func sortear(rng: RandomNumberGenerator, modelo: String, tema: String) -> Dictionary:
	if not bool(_s["traje"].serve(modelo)):
		return {}
	var banco: Dictionary = _s["pedido_estilo"].banco("cosplay")
	var livres: Array = banco.keys().filter(func(q): return not _usados.has(q))
	var no_tema: Array = livres.filter(func(q): return MUNDO.get(str(banco[q]["tribo"]), "outro") == tema)
	if rng.randf() < NO_TEMA and not no_tema.is_empty():
		livres = no_tema
	var qual: String = livres[rng.randi() % livres.size()]
	_usados.append(qual)
	while _usados.size() > 14:
		_usados.pop_front()
	var p: Dictionary = _s["pedido_estilo"].novo("montar_cosplay", modelo, rng, qual)
	var look: Dictionary = _s["estilo"].montar(p, "cosplay", true, 1)
	var tem: Array = ENFEITES.filter(func(l): return look.has(l))
	for k in rng.randi() % 3:  # nem todo mundo terminou o traje a tempo
		if tem.size() > 1:
			look.erase(tem.pop_at(rng.randi() % tem.size()))
	return {"look": look, "fem": p["fem"], "nome": _s["pedido_estilo"].chave(p, "quem"), "tema": MUNDO.get(str(p["tribo"]), "outro"), "detalhes": mini(tem.size(), 4)}


static func vestir(corpo: Node3D, t: Dictionary) -> void:
	corpo.set_meta("traje_fem", t["fem"])
	_s["traje"].vestir(corpo, t["look"])
