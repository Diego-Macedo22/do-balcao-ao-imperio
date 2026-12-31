class_name AgendaBigode
extends RefCounted
## Quando o Seu Bigode aparece. Uma agenda só, da rede inteira: ele vai aonde o jogador está, seja qual for o ramo.
##   ponta     aparição curta na calçada ou no salão (PontaBigode): quase todo dia, e nunca dois dias seguidos sem ele;
##   trapaca   um plano com objetivo (Bigode): começa rara e cresce com os dias, no máximo uma por dia;
##   golpe     o grande golpe (GolpeBigode), em três dias: a pista cai no chão, o ensaio, e o golpe.
## O que é marcado não se perde: se o jogador está longe ou tem ladrão na loja, a cena espera (até `adia` do dia).
##
## Estado em Bigode.memoria(): hoje {dia, cenas: [{tipo, id, hora, feito}]}, hist (as últimas coisas que ele fez), ultima (dia da última
## vez que veio), golpe {id, dia, prevenido}, golpe_ultimo, respeito, rancor, vergonha, venceu, apanhou. Números em data/bigode.json.


static func num(chave: String) -> float:
	return float(Bigode.cfg()["agenda"][chave])


# --- Em que pé está a relação ---------------------------------------------------------------------

## olheiro (o rival ainda não abriu), inimigo, rival, respeito, socio.
static func fase() -> String:
	if Projetos.socio_do_bigode():
		return "socio"
	if not DiaEspecial.rival_aberto():
		return "olheiro"
	var r := int(Bigode.memoria()["respeito"])
	var c: Dictionary = Bigode.cfg()["respeito"]
	return "respeito" if r >= int(c["respeito"]) else ("rival" if r >= int(c["rival"]) else "inimigo")


static func com_vergonha() -> bool:
	return Jogo.dia < int(Bigode.memoria()["vergonha"]) and not Projetos.socio_do_bigode()


## Perder pra você e ser tratado com graça fazem ele respeitar. Nunca volta atrás: a graça é ele negar.
static func respeitar(n: int) -> void:
	var antes := fase()
	var m := Bigode.memoria()
	m["respeito"] = clampi(int(m["respeito"]) + n, 0, int(Bigode.cfg()["respeito"]["max"]))
	var agora := fase()
	if agora != antes and agora in ["rival", "respeito"]:
		Eventos.avisar(Dados.t("bg_aviso_fase_" + agora), "bom")
		if agora == "respeito":
			Conversas.lembrar("bigode_respeito")


static func irritar(n := 1) -> void:
	var m := Bigode.memoria()
	m["rancor"] = clampi(int(m["rancor"]) + n, 0, int(Bigode.cfg()["respeito"]["rancor_max"]))


## O que ele diz além do que está fazendo: do que lembra (ontem), de como estão as coisas, ou da loja em que entrou.
static func fala() -> String:
	var m := Bigode.memoria()
	if com_vergonha():
		return _uma("vergonha")
	if int(m["apanhou"]) == Jogo.dia - 1 and randf() < 0.7:
		return _uma("apanhou")
	if int(m["venceu"]) == Jogo.dia - 1 and randf() < 0.7:
		return _uma("venceu")
	var r := randf()
	if r < 0.3:
		var ramo := Jogo.ramo if Dados.textos.has("bg_ramo_%s_1" % Jogo.ramo) else "geral"
		return Dados.t("bg_ramo_%s_%d" % [ramo, 1 + randi() % 2])
	if r < 0.55:
		return Dados.t("bg_dit_%d" % (1 + randi() % int(Bigode.cfg()["ditados"])))
	return _uma(fase())


static func _uma(grupo: String) -> String:
	return Dados.t("bg_fase_%s_%d" % [grupo, 1 + randi() % int(Bigode.cfg()["falas_fase"][grupo])])


# --- O que tem hoje -------------------------------------------------------------------------------

static func hoje() -> Dictionary:
	var m := Bigode.memoria()
	if int((m["hoje"] as Dictionary).get("dia", -1)) != Jogo.dia:
		_planejar(m)
	return m["hoje"]


static func cenas(tipo := "") -> Array:
	return (hoje()["cenas"] as Array).filter(func(c): return tipo == "" or str(c["tipo"]) == tipo)


## Dias desde que ele veio pela última vez (com as cenas de hoje ainda por fazer).
static func _sumido(m: Dictionary) -> int:
	return Jogo.dia - int(m["ultima"])


static func _planejar(m: Dictionary) -> void:
	var lista: Array = []
	m["hoje"] = {"dia": Jogo.dia, "cenas": lista}
	if Jogo.dia - int(m["rancor_dia"]) >= int(Bigode.cfg()["respeito"]["rancor_passa"]):
		m["rancor_dia"] = Jogo.dia
		irritar(-1)
	if Jogo.dia < int(num("dia_min")) or Acesso.confusao <= 0.0:
		return
	var a: Dictionary = Bigode.cfg()["agenda"]
	var aula := Escola.ainda_aprendendo()
	var golpe := "" if aula else _golpe_de_hoje(m)
	if golpe == "golpe":
		_marcar(lista, "golpe", str(m["golpe"]["id"]), a["hora_golpe"])
	elif golpe != "":
		_marcar(lista, "ponta", "pista" if golpe == "pista" else "ensaio_" + str(m["golpe"]["id"]), a["horas"][0])
	elif _sumido(m) >= (2 if Acesso.confusao >= 1.0 else 3) or randf() < num("ponta") * lerpf(0.2, 1.0, minf(Acesso.confusao, 1.0)):
		_marcar(lista, "ponta", "", a["horas"][0])
	if golpe != "golpe" and randf() < Bigode.chance():
		_marcar(lista, "trapaca", "", a["hora_trapaca"])
	if not aula and Jogo.dia >= int(num("segunda_dia")) and randf() < num("segunda") * Acesso.confusao:
		_marcar(lista, "ponta", "", a["horas"][1])


static func _marcar(lista: Array, tipo: String, id: String, horas: Array) -> void:
	lista.append({"tipo": tipo, "id": id, "hora": snappedf(randf_range(float(horas[0]), float(horas[1])), 0.001), "feito": false})


## "" (nada), "pista", "ensaio" ou "golpe". Marca o próximo quando faz tempo que não tem um.
static func _golpe_de_hoje(m: Dictionary) -> String:
	if Projetos.socio_do_bigode() or not DiaEspecial.rival_aberto():
		m["golpe"] = {}
		return ""
	var g: Dictionary = m["golpe"]
	if g.is_empty():
		if Jogo.dia < int(num("golpe_dia")) - 2 or Progressao.nivel_rede() < int(num("golpe_nivel")) or Jogo.dia - int(m["golpe_ultimo"]) < int(num("golpe_folga")) \
				or com_vergonha() or randf() >= num("golpe") * Acesso.confusao:
			return ""
		var ids: Array = (Bigode.cfg()["golpes"] as Dictionary).keys().filter(func(i): return str(i) != str(m["golpe_id"]))
		m["golpe"] = {"id": ids.pick_random(), "dia": Jogo.dia + 2, "prevenido": false}
		return "pista"
	return "golpe" if Jogo.dia >= int(g["dia"]) else ("ensaio" if Jogo.dia == int(g["dia"]) - 1 else "pista")


# --- Na hora --------------------------------------------------------------------------------------

## A próxima cena que já pode acontecer. {} = ainda não. `longe`: o jogador saiu da loja (espera um pouco por ele).
static func na_hora(agora: float, longe: bool) -> Dictionary:
	if Acesso.confusao <= 0.0:
		return {}
	for c: Dictionary in hoje()["cenas"]:
		if bool(c["feito"]) or agora < float(c["hora"]) or (longe and agora < float(c["hora"]) + num("espera_longe")):
			continue
		if agora > num("adia"):
			c["feito"] = true  # tarde demais: o golpe passa pra amanhã, o resto ele esquece
			continue
		if str(c["tipo"]) == "golpe" and (longe or agora > 0.7):
			continue
		return c
	return {}


static func feita(c: Dictionary) -> void:
	c["feito"] = true


## Ele esteve aqui. `chave`: o que fez, pra não repetir.
static func veio(chave: String) -> void:
	var m := Bigode.memoria()
	m["ultima"] = Jogo.dia
	m["ultimo"] = Jogo.dia
	var h: Array = m["hist"]
	h.append({"k": chave, "dia": Jogo.dia})
	while h.size() > int(num("lembra")):
		h.pop_front()
	m["vezes"][chave] = int((m["vezes"] as Dictionary).get(chave, 0)) + 1


static func recente(chave: String, n := -1) -> bool:
	var h: Array = Bigode.memoria()["hist"]
	return h.slice(-(n if n > 0 else int(num("lembra")))).any(func(x): return str(x["k"]) == chave)


## A aparição da vez: serve pra fase, pro momento e não é nenhuma das últimas.
static func escolher_ponta() -> String:
	var f := fase()
	var aula := Escola.ainda_aprendendo()
	var servem: Array = []
	for id: String in Bigode.cfg()["pontas"]:
		var p: Dictionary = Bigode.cfg()["pontas"][id]
		var fases: Array = p.get("fases", [])
		if com_vergonha():
			if not fases.has("vergonha"):
				continue
		elif not (fases.has(f) if not fases.is_empty() else f != "socio"):
			continue
		if aula and not bool(p.get("aula", false)):
			continue
		servem.append(id)
	return _menos_vista(servem)


## A trapaça que cabe neste ramo: as dele valem mais; sem nenhuma, vão as que servem em qualquer porta.
static func escolher_estrago(ramo: String) -> String:
	var c := Bigode.cfg()
	var daqui: Array = (c["por_ramo"] as Dictionary).get(ramo, [])
	var novas := daqui.filter(func(e): return not recente("e:" + str(e), 2))
	if not novas.is_empty() and randf() < 0.65:
		return _menos_vista(novas, "e:")
	return _menos_vista((c["gerais"] as Array) + novas, "e:")


static func _menos_vista(lista: Array, prefixo := "") -> String:
	if lista.is_empty():
		return ""
	var boas := lista.filter(func(i): return not recente(prefixo + str(i)))
	if boas.is_empty():
		boas = lista.filter(func(i): return not recente(prefixo + str(i), 1))
	if boas.is_empty():
		boas = lista
	var v: Dictionary = Bigode.memoria()["vezes"]
	boas = boas.duplicate()
	boas.shuffle()
	boas.sort_custom(func(x, y): return int(v.get(prefixo + str(x), 0)) < int(v.get(prefixo + str(y), 0)))
	return str(boas[randi() % mini(3, boas.size())])


# --- A pista --------------------------------------------------------------------------------------

## O papel que ele deixou cair: o plano do próximo golpe, com a letra dele.
static func achou_a_pista(loja: Loja) -> void:
	var g: Dictionary = Bigode.memoria()["golpe"]
	if g.is_empty():
		return
	g["prevenido"] = true
	Progressao.ganhar("bigode_reagiu")
	TelaBigode.abrir(loja, Dados.t("bg_g_%s_carta" % g["id"]), [{"t": Dados.t("fechar"), "f": func(): Eventos.avisar(Dados.t("bg_g_prevenido"), "bom")}],
		Dados.t("bg_g_%s_nome" % g["id"]), Callable(), true)


# --- Na filial ------------------------------------------------------------------------------------

## A loja em que o jogador não está também recebe visita: vira linha no relatório do dia (só graça, sem conta).
static func na_filial(r: Dictionary, rng: RandomNumberGenerator) -> void:
	if Jogo.dia >= int(num("dia_min")) and Acesso.confusao > 0.0 and DiaEspecial.rival_aberto() and rng.randf() < 0.3 * Acesso.confusao:
		Imperio._fato(r, "bg_filial_%d" % rng.randi_range(1, 4), "info")
