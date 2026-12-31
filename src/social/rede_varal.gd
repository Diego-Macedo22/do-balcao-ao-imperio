class_name RedeVaral
extends RefCounted
## O Varal: a rede do bairro. Quem publica é gente do jogo contando o que ACONTECEU (Eventos.aconteceu): o freguês que viu o
## ladrão cair, a vizinha da janela, o Bigode com perfil falso. O jogador publica e responde se quiser; ficar quieto não custa nada.
## O que a rede faz aparece na loja: freguês que veio pela promoção, curioso, selfie, boato que perde força (quem_vem, provou, _boato).
##
## Tudo em Jogo.extra("social"), só com texto e número. Um post guarda a CHAVE do texto e os dados, nunca a frase pronta: trocar o
## idioma troca o mural. {n, dia, tipo, k, v, a, h (humor: bom, ruim, rival ou papo), autor, curtidas, curti, resp, cont, ref}
## autor: {t: gente|num|viz|big|ladrao|loja, id}

const TONS := ["simpatico", "engracado", "atravessado"]

static var _dados: Dictionary = {}
static var ensaio := {}  # Mod Menu e testes: {"selfie": true} faz a próxima acontecer na hora


# --- Dados e estado ---------------------------------------------------------------------------------

static func dados() -> Dictionary:
	if _dados.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/social.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func regra(chave: String, padrao: Variant = 0.0) -> Variant:
	return dados().get("regras", {}).get(chave, padrao)


static func estado() -> Dictionary:
	var e := Jogo.extra("social")
	if not e.has("posts"):
		e.merge({"posts": [], "n": 0, "lidas": 0, "seguidores": float(regra("seguidores_inicio", 12)), "calor": 0.0, "hoje": {}, "promo": {}, "visitas": [],
			"usou": {}, "vez": {}, "alta": ""})
	return e


## O que já rolou hoje (os tetos). Vira sozinho com o dia.
static func hoje() -> Dictionary:
	var h: Dictionary = estado()["hoje"]
	if int(h.get("dia", -1)) != Jogo.dia:
		h = {"dia": Jogo.dia, "n": 0, "tipos": {}, "autores": [], "meus": [], "seg": 0.0, "rep": 0.0, "curti": 0, "selfie": 0}
		estado()["hoje"] = h
	return h


## Nunca no Dia 0. Vale em qualquer negócio (a agência e as lojas também dão assunto).
static func ligado() -> bool:
	return Jogo.dia >= 1


static func posts() -> Array:
	return estado()["posts"]


static func post(n: int) -> Dictionary:
	for p: Dictionary in posts():
		if int(p["n"]) == n:
			return p
	return {}


static func seguidores() -> int:
	return int(estado()["seguidores"])


## O que chegou desde a última olhada (o número no ícone).
static func novas() -> int:
	if not Jogo.extras.has("social"):
		return 0
	var e := estado()
	return posts().filter(func(p): return int(p["n"]) > int(e["lidas"]) and str(p["autor"]["t"]) != "loja").size()


static func ler() -> void:
	estado()["lidas"] = int(estado()["n"])


# --- O que a rede muda, sempre com teto e esfriando sozinho -----------------------------------------

static func _ganhar(n: float) -> void:
	var h := hoje()
	if n > 0.0:
		n = minf(n, float(regra("seguidores_dia", 30)) - float(h["seg"]))
		h["seg"] = float(h["seg"]) + maxf(n, 0.0)
	estado()["seguidores"] = maxf(float(estado()["seguidores"]) + n, 0.0)


static func _esquentar(v: float) -> void:
	estado()["calor"] = clampf(float(estado()["calor"]) + v, -1.0, 1.0)


static func _reputar(v: float) -> void:
	var h := hoje()
	var teto := float(regra("reputacao_dia", 0.05))
	var novo := clampf(float(h["rep"]) + v, -teto, teto)
	var quanto := novo - float(h["rep"])
	h["rep"] = novo
	if not is_zero_approx(quanto):
		Jogo.penalizar_reputacao(-quanto)  # negativo soma: o mesmo caminho, com o mesmo limite de 0 a 5


## Quanto a mais (ou a menos) de gente a rede traz pra esta loja. Entra em Imperio.atracao.
static func mult_movimento(unidade: String) -> float:
	if not ligado() or not Jogo.extras.has("social"):
		return 1.0
	var e := estado()
	var seg := maxf(float(e["seguidores"]), 1.0)
	var de := float(regra("fama_de", 25))
	var m := float(regra("fama_vale")) * clampf(log(seg / de) / log(float(regra("fama_cheia", 2500)) / de), 0.0, 1.0)
	m += float(regra("calor_vale")) * float(e["calor"])
	if not promo().is_empty() and unidade == Imperio.atual():
		m += float(regra("promo_vale"))
	return 1.0 + clampf(m, -float(regra("teto_menos")), float(regra("teto_mais")))


# --- Quem publica -----------------------------------------------------------------------------------

static func _gente_de_nome(nome: String) -> String:
	if nome == "":
		return ""
	for f: Dictionary in ClientesFixos.lista():
		if str(f.get("nome", "")) == nome:
			return str(f["id"])
	var ps: Dictionary = Jogo.extras.get("bairro", {}).get("pessoas", {})
	for id: String in ps:
		if str(ps[id].get("nome", "")) == nome:
			return id
	return ""


## Quem estava lá: um nome vira a pessoa; "#7" vira o cliente nº 7.
static func _de_quem_viu(quem: String) -> Dictionary:
	if quem.begins_with("#"):
		return {"t": "num", "id": quem.trim_prefix("#")}
	var id := _gente_de_nome(quem)
	return {"t": "gente", "id": id} if id != "" else {}


static func _vizinho() -> Dictionary:
	var ids: Array = dados()["vizinhos"].keys()
	var livres := ids.filter(func(i): return not (hoje()["autores"] as Array).has("viz" + str(i)))
	return {"t": "viz", "id": str((livres if not livres.is_empty() else ids).pick_random())}


## O perfil falso muda de nome a cada vez que ele resolve opinar.
static func _bigode() -> Dictionary:
	return {"t": "big", "id": str(_vez("big"))}


static func _autor(quem: String, f: Dictionary) -> Dictionary:
	match quem:
		"bigode": return _bigode()
		"ladrao": return {"t": "ladrao", "id": str(f.get("persona", ""))}
		"dono":
			var id := str(f.get("quem", ""))
			if id != "" and Bairro.cuida(id) and not Bairro._sem_nome(id):
				return {"t": "gente", "id": id}
		"nome":  # quem recebeu, se é conhecido
			var a := _gente_de_nome(str(f.get("nome", "")))
			if a != "":
				return {"t": "gente", "id": a}
		"vitima":
			var a := _de_quem_viu(str(f.get("quem", "")))
			return a if not a.is_empty() else {"t": "num", "id": str(int(f.get("n", 1)))}
		"viu":
			for v in f.get("viram", []):
				var a := _de_quem_viu(str(v))
				if not a.is_empty() and not (hoje()["autores"] as Array).has(a["t"] + a["id"]):
					return a
	return _vizinho()


static func nome_autor(a: Dictionary) -> String:
	var id := str(a["id"])
	match str(a["t"]):
		"gente": return Bairro.nome(id)
		"num": return Dados.t("nav_cliente", {"n": id})
		"viz": return Dados.t("soc_viz_" + id)
		"big": return Dados.t("soc_big_" + id)
		"ladrao": return Dados.t("soc_ladrao", {"nome": Dados.t("seg_ladrao_" + id)})
	return Dados.t("soc_sua_loja", {"nome": Imperio.nome(id)})


# --- Texto ------------------------------------------------------------------------------------------

static func _quantas(k: String) -> int:
	var n := 0
	while Dados.textos.has("soc_%s_%d" % [k, n + 1]):
		n += 1
	return n


## A próxima variação desta frase: roda todas antes de repetir. 0 = a chave não tem número.
static func _vez(k: String) -> int:
	var total := _quantas(k)
	if total == 0:
		return 0
	var vez: Dictionary = estado()["vez"]
	vez[k] = int(vez.get(k, randi() % total)) % total + 1
	return int(vez[k])


static func frase(k: String, v: int, args := {}) -> String:
	var a: Dictionary = args.duplicate()
	if a.has("receita"):
		a["receita"] = Dados.nome_receita(str(a["receita"]))
	if a.has("persona"):
		a["nome"] = Dados.t("seg_ladrao_" + str(a["persona"]))
	if a.has("o_que"):
		var o := str(a["o_que"])
		a["o_que"] = Dados.t("soc_o_que_" + ("moto" if o.begins_with("moto") else "caminhao" if o.begins_with("caminh") else "carro"))
	for x in ["n", "m"]:
		if a.has(x):
			a[x] = int(a[x])
	return Dados.t("soc_" + k + ("_%d" % v if v > 0 else ""), a)


static func texto(p: Dictionary) -> String:
	return frase(str(p["k"]), int(p["v"]), p.get("a", {}))


# --- Do acontecimento ao post -----------------------------------------------------------------------

## Ligado a Eventos.aconteceu uma vez só (Jogo._ready).
static func ouviu(f: Dictionary) -> void:
	var tipo := str(f.get("tipo", ""))
	var r: Dictionary = dados().get("fatos", {}).get(tipo, {})
	if r.is_empty() or not ligado() or randf() >= float(r.get("chance", 1.0)) and not ensaio.has("tudo"):
		return
	var regras := r.duplicate()
	var k := "p_" + tipo
	var ref := str(r.get("ref", ""))
	if tipo == "boato":
		k += "_" + str(f.get("chave", ""))
		ref = "bai:" + str(f.get("chave", ""))
		if not Dados.textos.has("soc_" + k):
			return
		var b: Dictionary = Bairro.boato_cfg(str(f.get("chave", "")))
		if float(b.get("mov", 0.0)) < 0.0 or float(b.get("pac", 0.0)) < 0.0:
			regras["h"] = "ruim"
	var args := {}
	for c in ["nome", "persona", "coisa", "receita", "o_que", "m"]:
		if f.has(c):
			args[c] = f[c]
	var p := pendurar(tipo, k, _autor(str(r["quem"]), f), args, regras, ref)
	if not p.is_empty() and bool(r.get("curioso", false)):
		visita("curioso", Jogo.dia, 1)


static func _cabe(tipo: String, peso: int) -> bool:
	var h := hoje()
	var ja := int(h["tipos"].get(tipo, 0))
	return int(h["n"]) < int(regra("por_dia", {}).get(str(peso), 4)) and ja < (2 if peso >= 3 else 1)


## Põe no mural, se o dia ainda tem lugar pra este assunto. {} = não coube (e ninguém percebe: não é uma lista de tarefas).
static func pendurar(tipo: String, k: String, autor: Dictionary, args: Dictionary, r: Dictionary, ref := "") -> Dictionary:
	if not ligado() or not _cabe(tipo, int(r.get("peso", 1))):
		return {}
	var h := hoje()
	h["n"] = int(h["n"]) + 1
	h["tipos"][tipo] = int(h["tipos"].get(tipo, 0)) + 1
	(h["autores"] as Array).append(str(autor["t"]) + str(autor["id"]))
	var p := _por(tipo, k, _vez(k), autor, args, str(r.get("h", "bom")), ref, int(r.get("peso", 1)))
	if randf() < 0.6 or str(p["h"]) == "rival":
		_palpite(p)
	_ganhar(float(r.get("seg", 0)))
	_esquentar(float(r.get("calor", 0.0)))
	return p


static func _por(tipo: String, k: String, v: int, autor: Dictionary, args: Dictionary, humor: String, ref: String, peso: int) -> Dictionary:
	var e := estado()
	e["n"] = int(e["n"]) + 1
	var p := {"n": e["n"], "dia": Jogo.dia, "tipo": tipo, "k": k, "v": v, "a": args, "h": humor, "autor": autor, "curti": false, "resp": "", "cont": [], "ref": ref,
		"curtidas": randi_range(1, 4) * peso + int(float(e["seguidores"]) * 0.02 * peso)}
	posts().push_front(p)
	while posts().size() > int(regra("guarda", 40)):
		posts().pop_back()
	return p


static func _comentar(p: Dictionary, autor: Dictionary, k: String, v: int) -> void:
	(p["cont"] as Array).append({"autor": autor, "k": k, "v": v})


## Um vizinho comenta embaixo. O miado é sempre do gato.
static func _palpite(p: Dictionary) -> void:
	var k := "c_" + str(p["h"])
	var v := _vez(k)
	if k == "c_bom" and v == 1 and str(p["autor"]["t"]) == "loja":
		v = 2  # "eu estava lá" é pra quem conta um caso, não pra anúncio
	var miau := Dados.t("soc_%s_%d" % [k, v]).begins_with("Miau") or Dados.t("soc_%s_%d" % [k, v]).begins_with("Meow")
	var quem := {"t": "viz", "id": "gato"} if miau else _vizinho()
	for tenta in 4:
		if (quem["id"] != "gato" or miau) and quem["id"] != p["autor"]["id"]:
			break
		quem = _vizinho()
	_comentar(p, quem, k, v)


# --- O jogador: curtir e responder ------------------------------------------------------------------

static func curtir(n: int) -> void:
	var p := post(n)
	if p.is_empty() or bool(p["curti"]) or str(p["autor"]["t"]) == "loja":
		return
	p["curti"] = true
	p["curtidas"] = int(p["curtidas"]) + 1
	var h := hoje()
	h["curti"] = int(h["curti"]) + 1
	if int(h["curti"]) > 3:
		return  # curtir tudo em sequência não rende: é gentileza, não alavanca
	if str(p["autor"]["t"]) == "gente":
		Bairro.mudar_vinculo(str(p["autor"]["id"]), 0.1)
	else:
		_ganhar(0.5)


static func pode_responder(p: Dictionary) -> bool:
	return not p.is_empty() and str(p["resp"]) == "" and str(p["autor"]["t"]) != "loja" and Jogo.dia - int(p["dia"]) < int(regra("responder_dias", 2))


## As três respostas possíveis: [{tom, k, v, texto}]. A frase é sempre a mesma pro mesmo post.
static func opcoes(p: Dictionary) -> Array:
	return TONS.map(func(tom):
		var k := "r_%s_%s" % [p["h"], tom]
		var v := int(p["n"]) % maxi(_quantas(k), 1) + 1
		return {"tom": tom, "k": k, "v": v, "texto": frase(k, v)})


## Responde e colhe: a pessoa reage embaixo, e o que ela decidiu acontece. Devolve se a resposta valeu.
static func responder(n: int, tom: String, rng: RandomNumberGenerator = null) -> bool:
	var p := post(n)
	if not pode_responder(p) or not TONS.has(tom):
		return false
	var o: Dictionary = opcoes(p)[TONS.find(tom)]
	p["resp"] = tom
	_comentar(p, {"t": "loja", "id": Imperio.atual()}, o["k"], int(o["v"]))
	_efeito(p, tom, rng)
	return true


static func _efeito(p: Dictionary, tom: String, rng: RandomNumberGenerator = null) -> void:
	var humor := str(p["h"])
	var r: Dictionary = (dados()["respostas"][humor][tom] as Dictionary).duplicate()
	var reacao := 1
	var sorte := rng.randf() if rng != null else randf()
	if sorte < float(r.get("risco", 0.0)):  # a piada não colou
		reacao = 2
		r = {"seg": -1}
	_comentar(p, _bigode() if humor == "rival" and str(p["autor"]["t"]) == "loja" else p["autor"], "a_%s_%s" % [humor, tom], reacao)
	_ganhar(float(r.get("seg", 0)))
	_esquentar(float(r.get("calor", 0.0)))
	_reputar(float(r.get("rep", 0.0)))
	if r.has("rancor"):
		var m := Bigode.memoria()
		m["rancor"] = clampi(int(m["rancor"]) + int(r["rancor"]), 0, 5)
	if str(p["autor"]["t"]) == "gente" and r.has("vinculo"):
		Bairro.mudar_vinculo(str(p["autor"]["id"]), float(r["vinculo"]))
	if r.has("boato"):
		_boato(str(p["ref"]), float(r["boato"]))
	if bool(r.get("volta", false)) and str(p["autor"]["t"]) != "gente":
		visita("desculpa", Jogo.dia + 1, 1)


## Boato respondido: `f` menor que 1 tira força e encurta; maior que 1 põe lenha.
static func _boato(ref: String, f: float) -> void:
	if ref.begins_with("bai:"):
		for b: Dictionary in Bairro.estado()["boatos"]:
			if str(b["k"]) != ref.trim_prefix("bai:"):
				continue
			b["pac"] = float(b["pac"]) * (f if float(b["pac"]) < 0.0 else 1.0)
			if float(b["mov"]) < 0.0:
				b["mov"] = float(b["mov"]) * f
				if f < 1.0:
					b["ate"] = maxi(int(b["ate"]) - 1, int(b["de"]))
	elif f < 1.0 and ref == "big":
		Bigode.memoria()["boato_ate"] = int(Bigode.memoria()["boato_ate"]) - 1
	elif f < 1.0 and ref == "jog" and DiaEspecial.rival_aberto():
		Jogo.rival["prevenido"] = Jogo.dia  # o mesmo que ter espiado: a jogada dele só pega pela metade


# --- O jogador: publicar ----------------------------------------------------------------------------

## O que saiu bem feito hoje: {receita: melhor nota}. É o que dá pra fotografar.
static func pratos_de_hoje() -> Dictionary:
	var r := {}
	for c: Dictionary in Jogo.registro.get("clientes", []):
		var id := str(c.get("receita", ""))
		if id != "" and float(c.get("nota", 0.0)) >= 4.0:
			r[id] = maxf(float(r.get(id, 0.0)), float(c["nota"]))
	return r


## Os que podem entrar em promoção: o que a loja sabe fazer e está no cardápio.
static func pratos(loja: Loja) -> Array:
	if Negocio.atual().eh_varejo():
		return []
	return (loja.receitas_da_loja() if loja != null else Jogo.receitas_disponiveis()).filter(Cardapio.ativo)


## "" = pode; senão, a chave do motivo. tipo: foto, loja, promo, rival, obrigado.
static func motivo(tipo: String) -> String:
	var meus: Array = hoje()["meus"]
	if meus.size() >= int(regra("publicar_dia", 2)):
		return "soc_nao_limite"
	if meus.has(tipo):
		return "soc_nao_promo" if tipo == "promo" else "soc_nao_repete"
	match tipo:
		"foto":
			if pratos_de_hoje().is_empty():
				return "soc_nao_prato"
		"rival":
			if not DiaEspecial.rival_aberto() or Projetos.socio_do_bigode():
				return "soc_nao_rival"
		"prova":  # a câmera filmou o Seu Bigode aprontando (hoje ou ontem)
			if int(Bigode.memoria()["prova"]) <= 0 or Jogo.dia - int(Bigode.memoria()["prova"]) > 1:
				return "soc_nao_prova"
		"obrigado":
			if (Jogo.registro.get("clientes", []) as Array).is_empty():
				return "soc_nao_obrigado"
	return ""


## Publicado há pouco? A rua cansa de ver a mesma coisa.
static func cansou(chave: String) -> bool:
	return estado()["usou"].has(chave) and Jogo.dia - int(estado()["usou"][chave]) < int(regra("cansa_dias", 3))


## `d`: foto {receita}, loja {estrelas}, promo {receita, desc}, rival {tom}, obrigado {}, prova {}. Devolve o post ({} = não deu).
static func publicar(tipo: String, d := {}) -> Dictionary:
	if not ligado() or motivo(tipo) != "":
		return {}
	var chave := "%s:%s" % [tipo, d.get("receita", "")]
	var forca := 0.5 if cansou(chave) else 1.0
	var k := "m_" + tipo
	var args := {}
	match tipo:
		"foto":
			var nota := float(pratos_de_hoje().get(str(d.get("receita", "")), 0.0))
			if nota <= 0.0:
				return {}
			args = {"receita": d["receita"]}
			_ganhar((2.0 + (nota - 4.0) * 4.0) * forca)
			_esquentar(0.1 * forca)
			visita("foto", Jogo.dia, 1, str(d["receita"]))
		"loja":
			k = "m_foto_loja"
			_ganhar((1.0 + float(d.get("estrelas", 0.0))) * forca)
			_esquentar(0.05 * forca)
		"promo":
			var desc := int(d.get("desc", 0))
			if not (regra("descontos", []) as Array).any(func(x): return int(x) == desc) or str(d.get("receita", "")) == "" or Negocio.atual().eh_varejo():
				return {}
			args = {"receita": d["receita"], "n": desc}
			var gente := (float(regra("promo_base", 2)) + desc / 10.0 + minf(float(estado()["seguidores"]) / 150.0, 4.0)) * forca
			estado()["promo"] = {"dia": Jogo.dia, "loja": Imperio.atual(), "receita": d["receita"], "desc": desc, "gente": int(roundf(gente)), "vieram": 0, "dado": 0.0}
			_ganhar(1.0)
			if DiaEspecial.rival_aberto() and not Projetos.socio_do_bigode() and randf() < float(regra("bigode_copia", 0.5)):
				pendurar("rival_copia", "p_rival_copia", _bigode(), {"receita": d["receita"]}, dados()["daqui"]["rival_copia"])
		"rival":
			if not TONS.has(str(d.get("tom", ""))):
				return {}
			k = "m_rival_" + str(d["tom"])
		"prova":  # o filme fala mais alto que o boato: acaba com ele e com a pose do autor
			var m := Bigode.memoria()
			m["prova"] = 0
			m["boato_ate"] = 0
			_ganhar(8.0)
			_esquentar(0.1)
			_reputar(0.02)
			AgendaBigode.respeitar(1)
			Progressao.ganhar("bigode_reagiu")
		"obrigado":
			var id := _quem_agradecer()
			if id != "":
				k = "m_obrigado_nome"
				args = {"nome": Bairro.nome(id)}
				Bairro.mudar_vinculo(id, 0.3)
			_ganhar(1.0)
			_esquentar(0.05)
	estado()["usou"][chave] = Jogo.dia
	(hoje()["meus"] as Array).append(tipo)
	var p := _por("meu_" + tipo, k, _vez(k), {"t": "loja", "id": Imperio.atual()}, args, "rival" if tipo == "rival" else "bom", "", 2)
	if tipo == "rival":
		p["resp"] = d["tom"]
		_efeito(p, str(d["tom"]))
	elif randf() < 0.7:
		_palpite(p)
	return p


## O freguês de nome mais chegado que comeu aqui hoje.
static func _quem_agradecer() -> String:
	var melhor := ""
	for c: Dictionary in Jogo.registro.get("clientes", []):
		var id := _gente_de_nome(str(c.get("nome", "")))
		if id != "" and Bairro.cuida(id) and (melhor == "" or Bairro.vinculo(id) > Bairro.vinculo(melhor)):
			melhor = id
	return melhor


# --- Promoção: desconto de verdade ------------------------------------------------------------------

## A que está no ar agora, nesta loja ({} = nenhuma).
static func promo() -> Dictionary:
	var p: Dictionary = Jogo.extras.get("social", {}).get("promo", {})
	return p if not p.is_empty() and int(p["dia"]) == Jogo.dia and str(p["loja"]) == Imperio.atual() else {}


## O preço × isto (Jogo.preco_receita): vale pra todo mundo que pedir, não só pra quem veio por ela.
static func mult_preco(receita: String) -> float:
	var p := promo()
	return 1.0 - float(p["desc"]) / 100.0 if not p.is_empty() and str(p["receita"]) == receita else 1.0


# --- Quem vem por causa da rede ---------------------------------------------------------------------

## Combina uma visita: alguém vai entrar na loja nestes dias por causa do que leu.
static func visita(por: String, de: int, dias: int, receita := "") -> void:
	var l: Array = estado()["visitas"]
	if l.size() < 6:
		l.append({"por": por, "de": de, "ate": de + dias, "receita": receita})


## Alguém da rede entra agora? {} = não. Só se a loja pode fazer o que ele viu.
static func quem_vem(rng: RandomNumberGenerator, receitas: Array) -> Dictionary:
	if not ligado() or not Jogo.extras.has("social") or Escola.ainda_aprendendo() or receitas.is_empty():
		return {}
	var ja: bool = ensaio.has("visita")
	var l: Array = estado()["visitas"]
	for v: Dictionary in l:
		if int(v["de"]) <= Jogo.dia and int(v["ate"]) >= Jogo.dia and (str(v["receita"]) == "" or receitas.has(v["receita"])) \
				and (ja or rng.randf() < float(regra("visita_chance"))):
			l.erase(v)
			ensaio.erase("visita")
			return v
	var p := promo()
	if not p.is_empty() and receitas.has(p["receita"]) and int(p["vieram"]) < int(p["gente"]) and (ja or rng.randf() < float(regra("promo_chance"))):
		p["vieram"] = int(p["vieram"]) + 1
		ensaio.erase("visita")
		return {"por": "promo", "receita": p["receita"]}
	return {}


## O pedido de quem veio pela rede: o prato que ele viu, e ele conta por que veio. `antes`: o que ia pedir.
static func pedido(v: Dictionary, loja: Loja, rng: RandomNumberGenerator, antes: Pedido) -> Pedido:
	var p := antes
	if str(v["receita"]) != "":
		p = Pedido.gerar(Dados.ramo(Jogo.ramo), rng, Dados.clientes, loja.fritadeira != null, [v["receita"]], loja.sabores_disponiveis(), loja.extras_disponiveis())
		if Escola.ativa():
			Escola.ajustar(p)
			p.fala = p._montar_fala(rng, Dados.clientes)
	var k := "f_" + str(v["por"])
	p.fala = frase(k, _vez(k)) + " " + p.fala
	p.set_meta("varal", v["por"])
	return p


# --- Depois que comeu (Cliente._registrar_etapas) ---------------------------------------------------

static func provou(c: Cliente, nota: float) -> void:
	if not ligado():
		return
	var receita := c.pedido.receita
	var pr := promo()
	if not pr.is_empty() and str(pr["receita"]) == receita:
		var agora := Jogo.preco_receita(receita)
		pr["dado"] = float(pr["dado"]) + agora / (1.0 - float(pr["desc"]) / 100.0) - agora
	if c.fixo.has("familia") or Escola.ainda_aprendendo():
		return
	var id := str(c.fixo.get("id", ""))
	var autor := {"t": "gente", "id": id} if Bairro.cuida(id) and not Bairro._sem_nome(id) else {"t": "num", "id": str(c.numero)}
	if str(c.pedido.get_meta("varal", "")) == "promo" and nota >= 4.0:
		_daqui("promo_veio", autor, receita)
		var quem := c.get_instance_id()
		c.get_tree().create_timer(2.6, false).timeout.connect(_gostou.bind(quem))  # depois do "obrigado" de sempre
	elif nota >= float(regra("nota_otima")) and randf() < float(regra("chance_otima")):
		_daqui("aval_otimo", autor, receita)
	elif nota <= float(regra("nota_ruim")) and randf() < float(regra("chance_ruim")):
		_daqui("aval_ruim", autor, receita)
	if nota >= float(regra("selfie_nota")) and _quer_selfie(c):
		hoje()["selfie"] = 1
		Selfie.marcar(c, autor)


static func _gostou(quem: int) -> void:
	var c := instance_from_id(quem) as Cliente
	if c != null and c.is_inside_tree() and not c.has_node("Selfie"):
		c.falar(frase("f_gostou", 1), 2.5, "feliz")


static func _daqui(tipo: String, autor: Dictionary, receita := "") -> Dictionary:
	var r: Dictionary = dados()["daqui"][tipo]
	return pendurar(tipo, "p_" + tipo, autor, {"receita": receita} if receita != "" else {}, r, str(r.get("ref", "")))


## Loja bonita dá mais vontade de foto. Uma por dia.
static func _quer_selfie(c: Cliente) -> bool:
	if ensaio.has("selfie"):
		ensaio.erase("selfie")
		return true
	var estrelas: float = c.loja.charme_estrelas() if c.loja is Loja else 0.0
	return int(hoje()["selfie"]) == 0 and randf() < float(regra("selfie_base")) + float(regra("selfie_por_estrela")) * estrelas


# --- Virar o dia (Jogo.fechar_dia) ------------------------------------------------------------------

## Ainda no dia que acabou: o prato que mais saiu bem feito vira assunto amanhã.
static func fechar_dia(registro: Dictionary) -> void:
	if not ligado():
		return
	var conta := {}
	for c: Dictionary in registro.get("clientes", []):
		if str(c.get("receita", "")) != "" and float(c.get("nota", 0.0)) >= 4.0:
			conta[c["receita"]] = int(conta.get(c["receita"], 0)) + 1
	var alta := ""
	for r: String in conta:
		if int(conta[r]) >= 3 and (alta == "" or int(conta[r]) > int(conta[alta])):
			alta = r
	estado()["alta"] = alta


## Já com a data nova: a rua esfria, o que venceu sai e alguém comenta o tempo, o jogo, o Bigode.
static func novo_dia() -> void:
	if not ligado():
		return
	var e := estado()
	e["calor"] = snappedf(float(e["calor"]) * float(regra("esfria", 0.5)), 0.001)
	e["promo"] = {}
	e["visitas"] = (e["visitas"] as Array).filter(func(v): return int(v["ate"]) >= Jogo.dia)
	for k in (e["usou"] as Dictionary).keys():
		if not cansou(k):
			e["usou"].erase(k)
	var tipo := DiaEspecial.tipo()
	if tipo == "festival":
		_daqui(tipo, _vizinho(), DiaEspecial.receita_festival())
	elif tipo in ["chuva", "rush"]:
		_daqui(tipo, _vizinho())
	var jogada := DiaEspecial.jogada_rival()
	if jogada in ["promocao", "boato", "fechado"] and not Projetos.socio_do_bigode():
		_daqui("rival_" + jogada, _bigode())
	if str(e["alta"]) != "" and Jogo.receitas_disponiveis().has(e["alta"]):
		if not _daqui("alta", _vizinho(), str(e["alta"])).is_empty():
			visita("alta", Jogo.dia, 0, str(e["alta"]))
	e["alta"] = ""
