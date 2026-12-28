class_name Missoes
extends RefCounted
## As missões da cidade, os desafios do dia e o álbum de figurinhas: o que existe (data/missoes.json, feito por
## fontes_dados/mundo.py), o que está em andamento e o prêmio. Quem põe gente e pinos na rua é o MundoVivo.
##
## Qualquer sistema avisa o que aconteceu com `Missoes.contar(tipo, dados)`. Tipos: "atender" {nota}, "vender" {id, setor, n},
## "receber" {n}, "feito" {id, n} (tudo que passa por Jogo.contar), "limpeza", "servico" {id, ramo}, "missao", "figurinha".
##
## O estado fica em Jogo.extra("mundo"). Todo lugar é guardado no espaço da MATRIZ ([x, y, z, giro]) e só vira lugar da loja
## de agora em `lugar()`: assim a missão continua valendo quando o jogador viaja pra outra unidade.

const ARQUIVO := "res://data/missoes.json"
const PONTOS := "res://data/mundo/pontos.json"

static var _dados := {}
static var _pontos := {}
static var loja: Loja = null  # a de agora (MundoVivo)


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return _dados


static func pontos() -> Dictionary:
	if _pontos.is_empty():
		_pontos = JSON.parse_string(FileAccess.get_file_as_string(PONTOS))
	return _pontos


static func num(chave: String) -> Variant:
	return dados()["numeros"][chave]


static func estado() -> Dictionary:
	var e := Jogo.extra("mundo")
	if not e.has("ativas"):
		e.merge({"semente": randi() % 1000000, "ativas": [], "seguindo": "", "feitas": {}, "ofertas": {}, "album": [], "paginas": [], "desafios": {}, "semanal": {},
			"evento": {}, "servicos": {}, "total": 0})
	return e


## A cidade só pede ajuda depois do tutorial.
static func ligado() -> bool:
	return Jogo.dia >= 1 and Jogo.tutorial_feito


static func def(id: String) -> Dictionary:
	return dados()["missoes"].get(id, {})


static func titulo(id: String) -> String:
	return Dados.t("mv_" + id)


static func gente(id: String) -> Dictionary:
	return dados()["gente"].get(id, {})


static func nome_de(id: String) -> String:
	return str(gente(id).get("nome", ""))


static func icone(id: String) -> String:
	if str(def(id)["obj"].get("coisa", "")) == "gato":
		return "missao_gato"
	return ICONES.get(str(def(id)["cat"]), "missoes")


const ICONES := {"entrega": "missao_entrega", "achar": "missao_achar", "vender": "missao_vender", "foto": "missao_foto", "ajudar": "missao_ajudar", "pontos": "missao_visita",
	"atender": "estrela", "servico": "missao_ajudar"}
const CORES := {"entrega": Color("#D9822B"), "achar": Color("#7B4BB7"), "vender": Color("#3E8A5E"), "foto": Color("#1F8FB0"), "ajudar": Color("#D93A7C"), "pontos": Color("#2F7FD6"),
	"atender": Color("#C9302C"), "servico": Color("#D93A7C")}


static func cor(id: String) -> Color:
	return CORES.get(str(def(id)["cat"]), Tema.DESTAQUE)


# --- Lugares --------------------------------------------------------------------------------------

## Um lugar guardado, no espaço da loja de agora.
static func lugar(p: Array) -> Vector3:
	return Cidade.da_matriz() * Vector3(float(p[0]), float(p[1]), float(p[2]))


## Pra que lado olha quem está nesse lugar (o asfalto mais perto).
static func giro(p: Array) -> float:
	return (float(p[3]) if p.size() > 3 else 0.0) + Cidade.da_matriz().basis.get_euler().y


## Um ponto de `tipo` ("calcada" ou "canto") entre `de` e `ate` metros de `centro` (espaço da matriz), longe dos `evitar`.
static func sortear_ponto(tipo: String, rng: RandomNumberGenerator, centro: Vector3, de: float, ate: float, evitar: Array = [], folga := 14.0) -> Array:
	var bons := []
	var melhor := []
	var erro := INF
	for p: Array in pontos()[tipo]:
		var d := Vector2(float(p[0]) - centro.x, float(p[2]) - centro.z).length()
		var fora := maxf(maxf(de - d, d - ate), 0.0)
		if fora > 0.0 and fora >= erro or evitar.any(func(q): return Vector2(float(p[0]) - float(q[0]), float(p[2]) - float(q[2])).length() < folga):
			continue
		if fora == 0.0:
			bons.append(p)
		elif bons.is_empty():
			erro = fora
			melhor = p
	return (bons[rng.randi() % bons.size()] if not bons.is_empty() else melhor).duplicate()


static func _em(p: Array) -> Vector3:
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


# --- Quem está na rua -----------------------------------------------------------------------------

## Vale no negócio de agora?
static func vale_aqui(ramos: Array) -> bool:
	return ramos.has("todos") or ramos.has(Jogo.ramo) or (ramos.has("varejo") and Negocio.atual().eh_varejo())


## Pode aparecer hoje, nesta loja?
static func pode(id: String) -> bool:
	var m := def(id)
	if m.is_empty() or not vale_aqui(m["ramos"]) or int(m["nivel"]) > Progressao.nivel_rede() or not ativa(id).is_empty():
		return false
	var f: Dictionary = estado()["feitas"].get(id, {})
	if not f.is_empty() and Jogo.dia - int(f["dia"]) < int(num("repete_dias")):
		return false
	var o: Dictionary = m["obj"]
	match str(o["tipo"]):
		"vender": return str(o["setor"]) == "" or Mercadoria.setor_aberto(str(o["setor"]))
		"servico": return tem_servico()
	return true


## Só pede serviço de bancada quem já viu um pronto neste ramo.
static func tem_servico() -> bool:
	return int(estado()["servicos"].get(Jogo.ramo, 0)) > 0


## Quem está pedindo ajuda perto desta loja: [{id, p}]. Muda todo dia; saiu alguém, chega outro só quando a rua esvazia.
static func ofertas() -> Array:
	if not ligado():
		return []
	var un := Imperio.atual()
	var todas: Dictionary = estado()["ofertas"]
	var o: Dictionary = todas.get(un, {})
	if o.is_empty() or int(o["dia"]) != Jogo.dia:
		o = {"dia": Jogo.dia, "lista": [], "vez": 0}
		todas[un] = o
		_por_na_rua(o, int(num("ofertas_max")))
	elif (o["lista"] as Array).is_empty() and int(o["vez"]) < 3:
		_por_na_rua(o, 2)
	return o["lista"]


static func _por_na_rua(o: Dictionary, quantas: int) -> void:
	o["vez"] = int(o["vez"]) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(estado()["semente"]), Jogo.dia, Imperio.atual(), int(o["vez"])])
	var aqui := Cidade.da_matriz().affine_inverse().origin
	var evitar := lugares_ocupados()
	var gente_na_rua := {}
	for a: Dictionary in estado()["ativas"]:
		gente_na_rua[def(a["id"])["quem"]] = true
	var cidade := 0
	var ids: Array = dados()["missoes"].keys().filter(pode)
	_embaralhar(ids, rng)
	ids.sort_custom(func(a, b): return _novidade(a) < _novidade(b))  # primeiro as que nunca foram feitas
	for id: String in ids:
		if (o["lista"] as Array).size() >= quantas:
			break
		var da_cidade: bool = (def(id)["ramos"] as Array).has("todos")
		if gente_na_rua.has(def(id)["quem"]) or (da_cidade and cidade >= int(num("ofertas_cidade"))):
			continue
		var perto: Array = num("perto")
		var p := sortear_ponto("calcada", rng, aqui, float(perto[0]), float(perto[1 if (o["lista"] as Array).size() < 2 else 2]), evitar, 12.0)
		if p.is_empty():
			break
		evitar.append(p)
		gente_na_rua[def(id)["quem"]] = true
		cidade += int(da_cidade)
		(o["lista"] as Array).append({"id": id, "p": p})


static func _novidade(id: String) -> int:
	return int(estado()["feitas"].get(id, {}).get("vezes", 0))


static func _embaralhar(l: Array, rng: RandomNumberGenerator) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = l[i]
		l[i] = l[j]
		l[j] = x


static func trocar_ofertas() -> void:
	estado()["ofertas"].erase(Imperio.atual())
	Eventos.mundo_mudou.emit()


## Onde já tem alguém ou alguma coisa de missão.
static func lugares_ocupados() -> Array:
	var r := []
	for o: Dictionary in estado()["ofertas"].get(Imperio.atual(), {}).get("lista", []):
		r.append(o["p"])
	for a: Dictionary in estado()["ativas"]:
		r.append(a["p"])
		if a.has("alvo"):
			r.append(a["alvo"])
		r.append_array(a.get("pontos", []))
	return r


# --- Aceitar, andar e terminar --------------------------------------------------------------------

static func ativas() -> Array:
	return estado()["ativas"]


static func ativa(id: String) -> Dictionary:
	for a: Dictionary in estado()["ativas"]:
		if a["id"] == id:
			return a
	return {}


static func seguida() -> Dictionary:
	return ativa(str(estado()["seguindo"]))


static func seguir(id: String) -> void:
	estado()["seguindo"] = id
	Eventos.mundo_mudou.emit()


## Começa a missão com quem está no lugar `p`. {} se já tem três.
static func aceitar(id: String, p: Array) -> Dictionary:
	var e := estado()
	if not ativa(id).is_empty() or (e["ativas"] as Array).size() >= int(num("ativas_max")):
		return {}
	for o: Dictionary in e["ofertas"].values():
		o["lista"] = (o["lista"] as Array).filter(func(x): return x["id"] != id)
	var obj: Dictionary = def(id)["obj"]
	var a := {"id": id, "etapa": "fazer", "n": 0, "p": p}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(e["semente"]), Jogo.dia, id, "alvo"])
	var evitar := lugares_ocupados() + [p]
	match str(obj["tipo"]):
		"entrega":
			a["alvo"] = sortear_ponto("calcada", rng, _em(p), float(num("entrega")[0]), float(num("entrega")[1]), evitar)
			a["tempo"] = roundf(_em(a["alvo"]).distance_to(_em(p)) / Jogador.VELOCIDADE * float(num("folga_entrega")) + 25.0)
			a["resta"] = a["tempo"]
		"achar":
			a["alvo"] = sortear_ponto("canto", rng, _em(p), float(num("achar")[0]), float(num("achar")[1]), evitar)
			var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.0, 6.0)
			a["area"] = [float(a["alvo"][0]) + d.x, a["alvo"][1], float(a["alvo"][2]) + d.y]
		"foto":
			a["alvo"] = (pontos()["lugares"][obj["lugar"]] as Array).duplicate()
		"pontos":
			var l := []
			for k in int(obj["meta"]):
				l.append(sortear_ponto("calcada", rng, _em(p), float(num("pontos")[0]), float(num("pontos")[1]), evitar + l, 16.0))
			a["pontos"] = l
	(e["ativas"] as Array).append(a)
	e["seguindo"] = id
	Eventos.avisar(Dados.t("mv_nova", {"nome": titulo(id)}), "bom")
	Eventos.mundo_mudou.emit()
	return a


static func meta(id: String) -> int:
	return int(def(id)["obj"].get("meta", 1))


## O que fazer agora, numa linha.
static func objetivo(a: Dictionary) -> String:
	var m := def(a["id"])
	var o: Dictionary = m["obj"]
	var args := {"nome": nome_de(str(o.get("para", m["quem"]))), "coisa": Dados.t("mv_coisa_" + str(o.get("coisa", ""))), "n": int(a.get("n", 0)), "m": meta(a["id"]), "nota": int(o.get("nota", 1))}
	match str(o["tipo"]):
		"achar" when a.get("etapa") == "voltar": return Dados.t("mv_obj_voltar", args)
		"foto":
			args["lugar"] = Dados.t("mv_fig_" + str(o["lugar"]))
		"pontos": return Dados.t("mv_obj_pontos_" + str(o["coisa"]), args)
		"feito": return Dados.t("mv_obj_feito_" + str(o["chave"]), args)
		"vender":
			if str(o["setor"]) == "":
				return Dados.t("mv_obj_vender_tudo", args)
			args["setor"] = Dados.t("setor_" + str(o["setor"]))
	return Dados.t("mv_obj_" + str(o["tipo"]), args)


## Pra onde a missão manda ir agora (espaço da matriz). [] = é na loja mesmo.
static func destino(a: Dictionary, de := Vector3.ZERO) -> Array:
	match str(def(a["id"])["obj"]["tipo"]):
		"entrega", "foto": return a["alvo"]
		"achar": return a["p"] if a["etapa"] == "voltar" else a["area"]
		"ajudar": return a["p"]
		"pontos":
			var melhor := []
			for p: Array in a["pontos"]:
				if melhor.is_empty() or lugar(p).distance_to(de) < lugar(melhor).distance_to(de):
					melhor = p
			return melhor
	return []


## O relógio das entregas (só anda com o jogo andando). Acabou o tempo: sem castigo, a pessoa volta amanhã.
static func passar_tempo(dt: float) -> void:
	for a: Dictionary in ativas().duplicate():
		if a.has("resta"):
			a["resta"] = float(a["resta"]) - dt
			if float(a["resta"]) <= 0.0:
				_tirar(a["id"])
				estado()["feitas"][a["id"]] = {"dia": Jogo.dia - int(num("repete_dias")) + 1, "vezes": _novidade(a["id"])}
				Eventos.avisar(Dados.t("mv_tempo_acabou"), "info")
				Eventos.mundo_mudou.emit()


static func desistir(id: String) -> void:
	_tirar(id)
	estado()["feitas"][id] = {"dia": Jogo.dia - int(num("repete_dias")) + 1, "vezes": _novidade(id)}
	Eventos.mundo_mudou.emit()


static func _tirar(id: String) -> void:
	var e := estado()
	e["ativas"] = (e["ativas"] as Array).filter(func(a): return a["id"] != id)
	if e["seguindo"] == id:
		e["seguindo"] = e["ativas"][-1]["id"] if not (e["ativas"] as Array).is_empty() else ""


## Achou a coisa: agora é levar de volta.
static func achou(id: String) -> void:
	var a := ativa(id)
	if a.is_empty() or a["etapa"] == "voltar":
		return
	a["etapa"] = "voltar"
	Eventos.avisar(Dados.t("mv_achou"), "bom")
	seguir(id)


## Passou num dos pontos da missão.
static func visitou(id: String, p: Array) -> void:
	var a := ativa(id)
	if a.is_empty():
		return
	(a["pontos"] as Array).erase(p)
	a["n"] = int(a["n"]) + 1
	if (a["pontos"] as Array).is_empty():
		concluir(id)
	else:
		Eventos.avisar(Dados.t("mv_ponto_ok", {"n": a["n"], "m": meta(id)}), "bom")
		Eventos.mundo_mudou.emit()


static func concluir(id: String) -> String:
	if ativa(id).is_empty():
		return ""
	_tirar(id)
	var e := estado()
	e["feitas"][id] = {"dia": Jogo.dia, "vezes": _novidade(id) + 1}
	e["total"] = int(e["total"]) + 1
	var ganhou := pagar(def(id)["premio"])
	Eventos.avisar(Dados.t("mv_feita", {"nome": titulo(id), "premio": ganhou}), "bom")
	Visuais.tocar("comemoracao", -4.0)
	contar("missao")
	Jogo.contar("missoes")
	Eventos.mundo_mudou.emit()
	Jogo.salvar()
	return ganhou


# --- Prêmios --------------------------------------------------------------------------------------

## Quem está num nível mais alto ganha mais, pra missão nunca virar troco.
static func _valor(premio: Dictionary) -> int:
	return int(snappedf(float(premio.get("dinheiro", 0)) * (1.0 + 0.12 * (Progressao.nivel_rede() - 1)), 5.0))


static func texto_premio(premio: Dictionary) -> String:
	var r := []
	if int(premio.get("dinheiro", 0)) > 0:
		r.append(Dados.t("mv_premio_dinheiro", {"v": _valor(premio)}))
	if int(premio.get("xp", 0)) > 0:
		r.append(Dados.t("mv_premio_xp", {"v": int(premio["xp"])}))
	if premio.has("figurinha") and not figurinhas_que_faltam().is_empty():
		r.append(Dados.t("mv_premio_figurinha"))
	if premio.has("movel"):
		r.append(Dados.t("peca_" + str(premio["movel"])))
	return " + ".join(r)


static func pagar(premio: Dictionary) -> String:
	var texto := texto_premio(premio)
	if int(premio.get("dinheiro", 0)) > 0:
		Jogo.receber(float(_valor(premio)), "premios")
	Progressao.ganhar("missao", 1, "", float(premio.get("xp", 0)))
	if premio.has("figurinha"):
		var faltam := figurinhas_que_faltam()
		if not faltam.is_empty():
			ganhar_figurinha(faltam[randi() % faltam.size()])
	if premio.has("movel"):  # chega de caminhão, como tudo que se compra
		Jogo.encomendas.append(str(premio["movel"]))
		if is_instance_valid(loja) and loja.entregas != null:
			loja.entregas.a_caminho.append({"id": str(premio["movel"]), "t": Entregas.ESPERA})
	return texto


# --- O que acontece no jogo -----------------------------------------------------------------------

static func contar(tipo: String, d := {}) -> void:
	if not ligado():
		return
	var e := estado()
	if tipo == "servico":
		var r := str(d.get("ramo", Jogo.ramo))
		e["servicos"][r] = int(e["servicos"].get(r, 0)) + 1
	Eventos.mundo_contou.emit(tipo, d)
	var mudou := false
	for a: Dictionary in (e["ativas"] as Array).duplicate():
		var m := def(a["id"])
		if not vale_aqui(m["ramos"]) or not _serve(m["obj"], tipo, d):
			continue
		a["n"] = float(a["n"]) + float(d.get("n", 1))
		mudou = true
		if int(a["n"]) >= meta(a["id"]):
			concluir(a["id"])
	for x: Dictionary in desafios():
		if not bool(x["ok"]) and _conta_no(x, tipo, d):
			x["n"] = float(x["n"]) + float(d.get("n", 1))
			mudou = true
			if float(x["n"]) >= float(x["m"]):
				x["n"] = x["m"]
				x["ok"] = true
				var ganhou := pagar(_def_desafio(x)["premio"])
				Eventos.avisar(Dados.t("mv_desafio_feito", {"nome": nome_desafio(x), "premio": ganhou}), "bom")
				Visuais.tocar("comemoracao", -6.0)
	if mudou:
		Eventos.mundo_mudou.emit()


static func _serve(o: Dictionary, tipo: String, d: Dictionary) -> bool:
	if str(o["tipo"]) != tipo:
		return false
	match tipo:
		"atender": return float(d.get("nota", 0.0)) >= float(o.get("nota", 0))
		"vender": return str(o["setor"]) == "" or str(o["setor"]) == str(d.get("setor", ""))
		"feito": return str(o["chave"]) == str(d.get("id", ""))
	return tipo in ["limpeza", "servico"]


# --- Desafios do dia e da semana ------------------------------------------------------------------

static func semana() -> int:
	return (maxi(Jogo.dia, 1) - 1) / 7


static func dias_da_semana() -> int:
	return 7 - (maxi(Jogo.dia, 1) - 1) % 7


static func _meta_do_nivel(l: Array) -> int:
	var n := float(Progressao.nivel_rede())
	var m := roundi(lerpf(l[0], l[1], clampf((n - 1.0) / 4.0, 0, 1)) if n <= 5.0 else lerpf(l[1], l[2], clampf((n - 5.0) / 5.0, 0, 1)))
	return roundi(m / 10.0) * 10 if m >= 100 else (roundi(m / 5.0) * 5 if m >= 30 else m)  # meta grande é número redondo


## Os três de hoje neste ramo.
static func diarios() -> Array:
	var e := estado()
	var h: Dictionary = e["desafios"]
	if int(h.get("dia", -1)) != Jogo.dia:
		h = {"dia": Jogo.dia}
		e["desafios"] = h
	if not h.has(Jogo.ramo):
		h[Jogo.ramo] = _sortear("desafios", 3, hash([int(e["semente"]), Jogo.dia, Jogo.ramo]))
	return h[Jogo.ramo]


static func semanal() -> Dictionary:
	var e := estado()
	if int(e["semanal"].get("semana", -1)) != semana():
		var l := _sortear("semanais", 1, hash([int(e["semente"]), semana(), "semana"]))
		e["semanal"] = l[0]
		e["semanal"]["semana"] = semana()
	return e["semanal"]


static func desafios() -> Array:
	return diarios() + [semanal()]


static func _sortear(grupo: String, quantos: int, semente: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var ids: Array = dados()[grupo].keys()
	_embaralhar(ids, rng)
	var r := []
	var contas := {}
	for id: String in ids:
		var d: Dictionary = dados()[grupo][id]
		if r.size() >= quantos or contas.has(d["conta"]) or not vale_aqui(d["ramos"]):
			continue
		if (d["conta"] == "servico" and not tem_servico()) or (d["conta"] == "figurinha" and figurinhas_que_faltam().is_empty()):
			continue
		var x := {"id": id, "grupo": grupo, "n": 0, "m": _meta_do_nivel(d["meta"]), "ok": false}
		if str(d["filtro"].get("setor", "")) == "*":
			var abertos: Array = (Mercadoria.dados().get("setores", {}) as Dictionary).keys().filter(func(s): return Mercadoria.setor_aberto(s))
			if abertos.is_empty():
				continue
			x["setor"] = abertos[rng.randi() % abertos.size()]
		contas[d["conta"]] = true
		r.append(x)
	return r


static func _def_desafio(x: Dictionary) -> Dictionary:
	return dados()[x["grupo"]][x["id"]]


static func _conta_no(x: Dictionary, tipo: String, d: Dictionary) -> bool:
	var q := _def_desafio(x)
	if str(q["conta"]) != tipo:
		return false
	var f: Dictionary = q["filtro"]
	return float(d.get("nota", 5.0)) >= float(f.get("nota", 0)) and (not f.has("id") or str(f["id"]) == str(d.get("id", ""))) \
		and (not x.has("setor") or str(x["setor"]) == str(d.get("setor", "")))


static func nome_desafio(x: Dictionary) -> String:
	var chave := "mv_des_" + str(x["id"])
	if int(x["m"]) > 1 and Dados.textos.has(chave + "_n"):
		chave += "_n"
	return Dados.t(chave, {"m": int(x["m"]), "setor": Dados.t("setor_" + str(x.get("setor", "")))})


static func premio_desafio(x: Dictionary) -> String:
	return texto_premio(_def_desafio(x)["premio"])


# --- Álbum ----------------------------------------------------------------------------------------

static func album() -> Array:
	return estado()["album"]


static func figurinhas() -> Array:
	var r := []
	for pg: Dictionary in dados()["album"]:
		r.append_array(pg["itens"])
	return r


static func figurinhas_que_faltam() -> Array:
	return figurinhas().filter(func(i): return not album().has(i))


static func imagem(id: String) -> Texture2D:
	return load("res://assets/ui/figurinhas/%s.png" % id) as Texture2D


static func ganhar_figurinha(id: String) -> bool:
	if album().has(id) or not figurinhas().has(id):
		return false
	album().append(id)
	Progressao.ganhar("figurinha", 1, id)
	Eventos.avisar_retrato(Dados.t("mv_album_ganhou", {"nome": Dados.t("mv_fig_" + id)}), imagem(id))
	Visuais.tocar("medalha" if ResourceLoader.exists(Visuais.caminho("sfx", "medalha")) else "comemoracao", -4.0)
	contar("figurinha")
	for pg: Dictionary in dados()["album"]:
		if not (estado()["paginas"] as Array).has(pg["id"]) and (pg["itens"] as Array).all(func(i): return album().has(i)):
			(estado()["paginas"] as Array).append(pg["id"])
			var ganhou := pagar(pg["premio"])
			Eventos.avisar(Dados.t("mv_album_pagina_ok", {"nome": Dados.t("mv_pag_" + str(pg["id"])), "premio": ganhou}), "bom")
	Eventos.mundo_mudou.emit()
	return true


# --- O evento do dia ------------------------------------------------------------------------------

## O de hoje: {dia, id, hora (fração do dia), fim}. id "" = dia sem evento.
static func evento_de_hoje() -> Dictionary:
	var e := estado()
	if int(e["evento"].get("dia", -1)) != Jogo.dia:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(e["semente"]), Jogo.dia, "evento"])
		var ids: Array = dados()["eventos"].keys().filter(func(i): return i != str(e["evento"].get("id", "")))  # nunca dois dias seguidos o mesmo
		# excursão e companhia trazem gente de uma vez: esperam o jogador aprender
		var tem: bool = not Escola.ainda_aprendendo() and Jogo.dia >= int(num("evento_dia")) and (rng.randf() < float(num("evento_chance")) or Jogo.dia == int(num("evento_dia")))
		var j: Array = num("evento_janela")
		e["evento"] = {"dia": Jogo.dia, "id": ids[rng.randi() % ids.size()] if tem else "", "hora": rng.randf_range(float(j[0]), float(j[1])), "fim": false}
	return e["evento"]
