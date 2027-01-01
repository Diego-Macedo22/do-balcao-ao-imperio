class_name Encontro
extends RefCounted
## Os encontros da loja geek: o dono escolhe o jogo, o dia, a inscrição, o prêmio e a divulgação; no dia monta as mesas, abre os
## portões e cuida do salão (EncontroVivo). Aqui ficam as contas e o que vai pro save:
##   Jogo.extra("encontros") = {unidade: {marcado: {tipo, dia, lugares, inscricao, premio, divulga, marcou, sorte}, historia: [...], embalo: {setor, ate}}}

const ESTACAO := "est_campeonato"
## setor que o encontro puxa; chave: tem mata-mata; momentos: o que pode pedir ajuda numa mesa; dia: o dia especial que combina
const TIPOS := {
	"cartas": {"setor": "cartas", "chave": true, "momentos": ["arbitrar", "narrar", "servir"], "dia": "torneio", "gosto": 1.0},
	"tabuleiro": {"setor": "tabuleiro", "chave": true, "momentos": ["arbitrar", "servir", "narrar"], "dia": "", "gosto": 0.0},
	"console": {"setor": "colecao", "chave": true, "momentos": ["narrar", "arbitrar", "servir"], "dia": "", "gosto": 1.0},
	"pc": {"setor": "figuras", "chave": true, "momentos": ["narrar", "arbitrar", "servir"], "dia": "", "gosto": 0.5},
	"mobile": {"setor": "mangas", "chave": true, "momentos": ["narrar", "arbitrar", "servir"], "dia": "", "gosto": 0.0},
	"cosplay": {"setor": "cosplay", "chave": false, "momentos": ["nota"], "dia": "cosplay", "gosto": 1.0},
	"colecionadores": {"setor": "miniaturas", "chave": false, "momentos": ["trocar", "servir"], "dia": "colecionadores", "gosto": 0.0}}
const INSCRICAO := [0, 10, 20, 30]
const LUGARES := [4, 8]
const PREMIOS := {"brindes": {"custo": 40, "puxa": 0.0}, "trofeu": {"custo": 90, "puxa": 1.5}, "bolada": {"custo": 220, "puxa": 3.0}}
const DIVULGA := {"cartaz": {"custo": 0, "puxa": 0.0}, "rede": {"custo": 45, "puxa": 1.5}, "som": {"custo": 120, "puxa": 3.0}}
const MESA := 15.0  # aluguel de cada mesa de dois
const ATE := 3  # marca até quantos dias antes
const EMBALO := 3  # dias que o setor fica animado depois
const ABRE_ATE := 0.72  # depois disso não dá mais tempo de começar
const TEMAS := ["bichos", "reino", "acao"]
const TRAJES := {"gato": "bichos", "raposa": "bichos", "antenas": "bichos", "mago": "reino", "cavaleiro": "reino", "heroi": "acao", "ninja": "acao"}

## Ponto de encaixe dos trajes completos (TrajeEncontro liga quando o acervo do provador existe):
##   sorteia_traje(rng, modelo, tema) -> {nome: texto pronto, tema: um de TEMAS ou "outro", detalhes: 0 a 4, ...} ou {} se não serve
##   veste_corpo(corpo: Node3D, traje: Dictionary), chamada no corpo em pé, no sentado e no retrato dos jurados
static var sorteia_traje := Callable()
static var veste_corpo := Callable()
static var _vistos: Array = []


# --- Save -----------------------------------------------------------------------------------------

static func estado() -> Dictionary:
	var e := Jogo.extra("encontros")
	var u := str(Imperio.atual())
	if not e.has(u):
		e[u] = {}
	(e[u] as Dictionary).merge({"marcado": {}, "historia": [], "embalo": {}})
	return e[u]


static func marcado() -> Dictionary:
	return estado()["marcado"]


static func tem_arena() -> bool:
	return Jogo.ramo == "geek" and Servicos.estacoes().has(ESTACAO)


static func eh_hoje() -> bool:
	return not marcado().is_empty() and int(marcado()["dia"]) == Jogo.dia


# --- Planejar -------------------------------------------------------------------------------------

static func mesas(m: Dictionary) -> int:
	return 1 if m["tipo"] == "cosplay" else int(m["lugares"]) / 2


static func custo(m: Dictionary) -> float:
	return float(PREMIOS[m["premio"]]["custo"]) + float(DIVULGA[m["divulga"]]["custo"]) + MESA * mesas(m)


## Quanta gente se interessa: sem a sorte do dia. Divulgar cedo ajuda, cobrar caro espanta, prêmio e fama da loja chamam.
static func procura(m: Dictionary) -> float:
	var v := 2.2 + 0.8 * Jogo.reputacao + float(TIPOS[m["tipo"]]["gosto"])
	v += float(PREMIOS[m["premio"]]["puxa"]) + float(DIVULGA[m["divulga"]]["puxa"])
	v += 0.6 * (int(m["dia"]) - int(m.get("marcou", Jogo.dia)) - 1) - 0.11 * float(m["inscricao"])
	if str(TIPOS[m["tipo"]]["dia"]) != "" and str(EventosRamo.do_dia(int(m["dia"])).get("id", "")) == str(TIPOS[m["tipo"]]["dia"]):
		v += 2.0
	for h: Dictionary in (estado()["historia"] as Array).slice(-2):  # o mesmo de novo cansa; encontro bom na lembrança chama
		v -= 1.2 if h["tipo"] == m["tipo"] else 0.0
		v += 0.6 if float(h["animo"]) >= 75.0 else (-0.8 if float(h["animo"]) < 40.0 else 0.0)
	return v


static func interessados(m: Dictionary) -> int:
	return clampi(roundi(procura(m) + float(m.get("sorte", 0.0))), 2, 14)


static func participantes(m: Dictionary) -> int:
	return mini(interessados(m), int(m["lugares"]))


static func marcar(m: Dictionary, rng: RandomNumberGenerator) -> bool:
	if not marcado().is_empty() or not Jogo.gastar(custo(m)):
		return false
	m["marcou"] = Jogo.dia
	m["sorte"] = rng.randf_range(-1.0, 1.0)
	m["tema"] = TEMAS[rng.randi() % TEMAS.size()]
	estado()["marcado"] = m
	Jogo.salvar()
	return true


## Desmarcar devolve o prêmio e as mesas; a divulgação já foi.
static func desmarcar() -> void:
	var m := marcado()
	if m.is_empty():
		return
	Jogo.receber(custo(m) - float(DIVULGA[m["divulga"]]["custo"]), "vendas")
	estado()["marcado"] = {}
	Jogo.salvar()


# --- O dia ----------------------------------------------------------------------------------------

static func de_manha(loja: Node) -> void:
	var m := marcado()
	if not tem_arena() or m.is_empty():
		return
	if int(m["dia"]) < Jogo.dia:
		_furou()
	elif eh_hoje():
		Eventos.avisar(Dados.t("en_manha", {"nome": nome(m["tipo"]), "n": participantes(m)}), "bom")
		EncontroVivo.abrir(loja)
	else:
		Eventos.avisar(contagem())


## Fechou a loja com o encontro marcado e não fez: quem se inscreveu conta pra todo mundo.
static func fechar_dia() -> void:
	if eh_hoje():
		_furou()


static func _furou() -> void:
	var m := marcado()
	Jogo.receber(float(PREMIOS[m["premio"]]["custo"]), "vendas")
	estado()["marcado"] = {}
	Jogo.registrar_perda()
	Jogo.registrar_perda()
	Eventos.avisar(Dados.t("en_furou", {"nome": nome(m["tipo"])}), "ruim")


static func contagem() -> String:
	var n := int(marcado()["dia"]) - Jogo.dia
	return Dados.t("en_faltam" if n > 1 else "en_e_amanha", {"nome": nome(marcado()["tipo"]), "n": n})


static func nome(tipo: String) -> String:
	return Dados.t("en_tipo_" + tipo)


## Terminou: o dinheiro já entrou pelo caminho; aqui ficam a fama, o XP, o movimento dos próximos dias e a lembrança na parede.
static func encerrar(r: Dictionary) -> void:
	var animo := float(r["animo"])
	for k in int(r["n"]):
		Jogo.registrar_atendimento(clampf(1.6 + animo / 100.0 * 3.4, 1.0, 5.0))
	Jogo.contar("encontros")
	Progressao.ganhar("servico", 1, "", 30.0 + 6.0 * int(r["n"]) + animo * 0.4)
	var e := estado()
	e["marcado"] = {}
	e["embalo"] = {"setor": TIPOS[r["tipo"]]["setor"], "ate": Jogo.dia + EMBALO, "mult": 1.0 + animo / 100.0 * 0.8}
	(e["historia"] as Array).append({"tipo": r["tipo"], "dia": Jogo.dia, "campeao": r["campeao"], "animo": animo, "n": r["n"], "lucro": r["lucro"]})
	while (e["historia"] as Array).size() > 12:
		(e["historia"] as Array).pop_front()
	Jogo.salvar()


## Quanto a procura do setor sobe por causa do último encontro (EventosRamo.puxa).
static func puxa(setor: String) -> float:
	if Jogo.ramo != "geek" or setor == "":
		return 1.0
	var b: Dictionary = estado()["embalo"]
	return float(b["mult"]) if str(b.get("setor", "")) == setor and Jogo.dia <= int(b["ate"]) else 1.0


# --- A chave --------------------------------------------------------------------------------------

## Os pares da rodada. Número ímpar: o último passa direto.
static func pares(vivos: Array) -> Array:
	var r: Array = []
	for k in range(0, vivos.size(), 2):
		r.append([vivos[k], vivos[k + 1]] if k + 1 < vivos.size() else [vivos[k]])
	return r


static func nome_da_rodada(vivos: int) -> String:
	return Dados.t("en_final" if vivos <= 2 else ("en_semi" if vivos <= 4 else "en_quartas"))


# --- Trajes ---------------------------------------------------------------------------------------

## {nome, tema, detalhes, pose: firmou a pose, ...}. Metade vem de propósito no tema do dia.
static func traje(rng: RandomNumberGenerator, modelo := "", tema := "") -> Dictionary:
	TrajeEncontro.ligar()
	var t: Dictionary = sorteia_traje.call(rng, modelo, tema) if sorteia_traje.is_valid() else {}
	if t.is_empty():
		var ids: Array = TRAJES.keys()
		if tema != "" and rng.randf() < 0.5:
			ids = ids.filter(func(x): return TRAJES[x] == tema)
		var novos := ids.filter(func(x): return not _vistos.has(x))  # ninguém vem igual ao de trás
		ids = novos if not novos.is_empty() else ids
		var id: String = ids[rng.randi() % ids.size()]
		_vistos = (_vistos + [id]).slice(-4)
		var cores: Array = Fantasia.CORES["cosplay"]
		t = {"fantasia": id, "cor": cores[rng.randi() % cores.size()], "nome": Dados.t("en_traje_" + id), "tema": TRAJES[id], "detalhes": rng.randi() % 5}
	t["pose"] = rng.randf() < 0.65
	return t


static func vestir(corpo: Node3D, t: Dictionary) -> void:
	if corpo == null or t.is_empty():
		return
	if t.has("fantasia"):
		RoupaGrupo.vestir(corpo, t)
	elif veste_corpo.is_valid():
		veste_corpo.call(corpo, t)


## A nota justa de um traje, de 1 a 5: a régua que fica à vista dos jurados.
static func nota_justa(t: Dictionary, tema: String) -> int:
	return 1 + int(t["tema"] == tema) + int(t["pose"]) + int(t["detalhes"]) / 2
