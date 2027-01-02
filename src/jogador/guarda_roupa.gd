class_name GuardaRoupa
extends RefCounted
## O guarda-roupa: roupa, avental, chapéu, rosto e acessório, cada um por si. A escolha mora em Jogo.aparencia ("roupa", "rosto",
## "extra", "avental_fora") e em Jogo.chapeu; {} é a roupa de sempre. As peças e o que libera cada uma ficam em
## data/guarda_roupa.json; o desenho, em figurino_pecas.gd.

const LUGARES := ["roupa", "avental", "chapeu", "rosto", "extra"]

static var _dados := {}


static func pecas() -> Dictionary:
	if _dados.is_empty():
		_dados = (JSON.parse_string(FileAccess.get_file_as_string("res://data/guarda_roupa.json")) as Dictionary)["pecas"]
	return _dados


static func peca(id: String) -> Dictionary:
	return pecas().get(id, {})


static func do_lugar(lugar: String) -> Array:
	return pecas().keys().filter(func(id): return str(pecas()[id]["lugar"]) == lugar)


static func nome(id: String) -> String:
	return Dados.t(("chapeu_" if str(peca(id).get("lugar", "")) == "chapeu" else "figurino_") + id)


# --- O que já é seu ---------------------------------------------------------------------------

static func liberada(id: String) -> bool:
	var p := peca(id)
	if p.is_empty():
		return false
	if p.get("lugar") == "chapeu" and not p.has("feitio"):
		return Jogo.chapeus_liberados().has(id)
	var f := falta(id)
	return f[0] >= f[1]


## [tem, precisa] do que libera a peça.
static func falta(id: String) -> Array:
	var l: Dictionary = peca(id).get("libera", {})
	if l.has("nivel"):
		return [Progressao.nivel_rede(), int(l["nivel"])]
	if l.has("contador"):
		return [int(Jogo.contadores.get(str(l["contador"]), 0)), int(l["meta"])]
	if l.has("dias"):
		return [Jogo.dia, int(l["dias"])]
	if l.has("ramo"):
		return [nivel_no_ramo(str(l["ramo"])), int(l["nivel_ramo"])]
	return [1, 1]


## O nível da melhor loja do ramo (0 = ainda não tem nenhuma).
static func nivel_no_ramo(ramo: String) -> int:
	return Progressao.nivel_do_ramo(ramo) if Jogo.ramo == ramo or Jogo.ramo_inicial == ramo or Progressao.nivel_do_ramo(ramo, false) > 0 else 0


static func como_libera(id: String) -> String:
	var l: Dictionary = peca(id).get("libera", {})
	var f := falta(id)
	if l.has("nivel") or str(peca(id).get("lugar", "")) == "chapeu" and not peca(id).has("feitio"):
		return Dados.t("roupa_libera_nivel", {"n": f[1]})
	if l.has("dias"):
		return Dados.t("roupa_libera_dias", {"n": f[1]})
	if l.has("ramo"):
		return Dados.t("roupa_libera_ramo", {"n": f[1], "ramo": Dados.t("ramo_" + str(l["ramo"]))})
	if l.has("contador"):
		return Dados.t("roupa_feito_" + str(l["contador"]), {"n": f[1], "tem": mini(int(f[0]), int(f[1]))})
	return ""


## Avisa o que foi liberado desde a última olhada. Chamado quando o dia muda de fase ou sobe de nível.
static func conferir() -> Array:
	var vistos: Dictionary = Jogo.extra("figurino")
	var primeira := vistos.is_empty()
	var novas := []
	for id: String in pecas():
		if not vistos.has(id) and liberada(id):
			vistos[id] = Jogo.dia
			if not primeira and not (peca(id).get("libera", {}) as Dictionary).is_empty():
				novas.append(id)
	if not novas.is_empty():
		var n := Jogo.extra("figurino_novas")
		for id in novas:
			n[id] = true
		Eventos.avisar(Dados.t("roupa_nova" if novas.size() == 1 else "roupa_novas", {"nome": nome(novas[0]), "n": novas.size()}), "bom")
	return novas


# --- Vestir -----------------------------------------------------------------------------------

static func atual(lugar: String) -> String:
	if lugar == "chapeu":
		return Jogo.chapeu
	if lugar == "avental":
		return "" if Jogo.aparencia.get("avental_fora", false) else "avental"
	return str(Jogo.aparencia.get(lugar, ""))


## Põe (ou tira, com "") uma peça. Falso = ainda não é sua.
static func usar(lugar: String, id: String) -> bool:
	if lugar == "avental":
		if id == "":
			Jogo.aparencia["avental_fora"] = true
		else:
			Jogo.aparencia.erase("avental_fora")
		return true
	if id != "" and not liberada(id):
		return false
	if lugar == "chapeu":
		Jogo.chapeu = id
		if id == "":
			Jogo.aparencia["sem_chapeu"] = true  # nem o do uniforme da cozinha
		else:
			Jogo.aparencia.erase("sem_chapeu")
	elif id == "":
		Jogo.aparencia.erase(lugar)
	else:
		Jogo.aparencia[lugar] = id
	Jogo.extra("figurino_novas").erase(id)
	return true


## O conjunto que combina com o ramo, só com o que já é seu. {lugar: id}
static func sugestao(ramo: String) -> Dictionary:
	var r := {"avental": "avental" if ramo in ["lanchonete", "geek", "esportes"] else ""}
	for lugar in ["roupa", "chapeu", "rosto", "extra"]:
		r[lugar] = ""
		for id: String in do_lugar(lugar):  # as últimas da lista são as mais especiais
			if ramo in (peca(id).get("combina", []) as Array) and liberada(id):
				r[lugar] = id
	if ramo == "lanchonete":
		r["roupa"] = ""
	return r


## Veste o corpo recém-pintado: as peças 3D nos ossos. As cores da roupa já entraram na pintura (`cores_da_roupa`).
static func vestir(corpo: Node3D, ap: Dictionary) -> void:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	for lugar in ["roupa", "rosto", "extra"]:
		var id := str(ap.get(lugar, ""))
		var p := peca(id)
		if p.is_empty() or str(p["lugar"]) != lugar:
			continue
		var no := FigurinoPecas.criar(id, p, tinta_da_peca(ap, id))
		Acessorios.pendurar(corpo, sks[0], no, "head" if lugar == "rosto" else "torso", Transform3D.IDENTITY)
	if ap.has("roupa") or ap.get("avental_fora", false):  # lenço e gravatinha são do uniforme com avental
		for n in Avental.ENFEITES:
			var no := corpo.find_child(n, true, false) as Node3D
			if no != null:
				no.visible = false


# Cada peça guarda só as escolhas explícitas. Saves antigos usam a cor de catálogo.
static func tinta_da_peca(ap: Dictionary, id: String) -> String:
	var parte := "camisa" if peca(id).get("lugar") == "roupa" else "tinta"
	return str(ap.get("tintas", {}).get(id, {}).get(parte, ""))


static func escolher_cor(parte: String, cor: String) -> void:
	var id := ""
	if parte in ["camisa", "calca", "sapato"]:
		id = atual("roupa")
	elif parte in ["rosto", "extra", "chapeu"]:
		id = atual(parte)
		parte = "tinta"
	if id == "":
		Jogo.aparencia[parte] = cor
	else:
		var tintas: Dictionary = Jogo.aparencia.get_or_add("tintas", {})
		var cores: Dictionary = tintas.get_or_add(id, {})
		cores[parte] = cor


static func cores_da_roupa(ap: Dictionary) -> Dictionary:
	var p := peca(str(ap.get("roupa", "")))
	if p.is_empty():
		return ap
	var r := ap.duplicate()
	r.merge(p.get("cores", {}), true)
	r.merge(ap.get("tintas", {}).get(ap["roupa"], {}), true)
	return r


## Chapéu do guarda-roupa desenhado aqui (os outros são modelos prontos: RetratoChef.chapeu). null = não é.
static func chapeu(id: String, tinta := "") -> Node3D:
	var p := peca(id)
	if not p.has("feitio"):
		return null
	var raiz := Node3D.new()
	raiz.name = "Chapeu"
	raiz.add_child(FigurinoPecas.criar(id, p, tinta))
	raiz.set_meta("escala", 0.68)
	return raiz


## A miniatura: a roupa num boneco sem avental; o resto, a peça sozinha.
static func da_foto(id: String) -> Node3D:
	var lugar := str(peca(id).get("lugar", ""))
	if lugar == "chapeu":
		return RetratoChef.chapeu(id)
	if lugar != "roupa":
		var r := Node3D.new()
		r.add_child(FigurinoPecas.criar(id, peca(id)))
		return r
	var raiz := Node3D.new()
	var ap := {"corpo": Jogo.aparencia.get("corpo", 0), "pele": Jogo.aparencia.get("pele", "#EEB993"), "roupa": id, "avental_fora": true}
	var b := Aparencia.boneco(Jogo.personagem, ap)
	b.rotation.y += PI
	raiz.add_child(b)
	raiz.set_meta("enquadra", AABB(Vector3(-0.45, 0.1, -0.2), Vector3(0.9, 1.15, 0.4)))
	return raiz
