class_name Bairro
extends RefCounted
## O bairro lembra. Cada freguês que volta (os fixos da Marin e os anônimos que ganham apelido) tem vínculo com a casa, um
## pedido de costume, uma palavra (paga o que promete?) e uma história; a rua comenta (boatos) e forma opinião (fama).
## Nada aqui é menu de obrigação: tudo aparece na forma de gente entrando, pedindo, sumindo e deixando dinheiro no balcão.
##
## Estado em Jogo.extra("bairro"): {pessoas: {id: {...}}, boatos: [], fama: {eixo: 0-100}, titulo, hoje: {}, soma: {}}.
## Regras em data/bairro.json; falas em data/textos/bairro_*.json. Os fatos guardam chave + dados, nunca a frase pronta
## (a história muda de idioma junto com o jogo).
##
## Pra outras frentes: vinculo(id) 0 a 10, confianca(id) 0 a 100, fama() ("" | rapida | caprichada | coracao | barata).

const EIXOS := ["rapida", "caprichada", "coracao", "barata"]

static var _dados := {}
static var ensaio := {}  # Mod Menu e testes: {"fiado": true} o próximo servido pede fiado; {"sempre": true} o próximo pede "o de sempre"


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/bairro.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func regra(chave: String, padrao: Variant) -> Variant:
	return dados().get("regras", {}).get(chave, padrao)


static func estado() -> Dictionary:
	var e := Jogo.extra("bairro")
	if not e.has("pessoas"):
		e.merge({"pessoas": {}, "boatos": [], "fama": {}, "titulo": "", "hoje": {}, "soma": {}, "proximo": 1})
	return e


## O que já aconteceu hoje (os tetos por dia). Vira sozinho quando o dia muda.
static func hoje() -> Dictionary:
	var h: Dictionary = estado()["hoje"]
	if int(h.get("dia", -1)) != Jogo.dia:
		h = {"dia": Jogo.dia, "conversas": 0, "sempre": 0, "gentileza": 0}
		estado()["hoje"] = h
	return h


static func _somar(chave: String, v: float) -> void:
	var s: Dictionary = estado()["soma"]
	s[chave] = float(s.get(chave, 0.0)) + v


# --- Quando vale ----------------------------------------------------------------------------------

## Só onde se serve comida, e nunca no Dia 0.
static func ligado() -> bool:
	return Jogo.dia >= 1 and not Negocio.atual().eh_varejo()


## Alguém pode puxar assunto agora? Nos primeiros dias, na lição e no tutorial ninguém interrompe quem está aprendendo.
static func pode_conversar(loja: Loja) -> bool:
	return ligado() and (Jogo.dia >= int(regra("dia_conversa", 3)) or not ensaio.is_empty()) and not Escola.ainda_aprendendo() \
		and not is_instance_valid(loja.tutorial) and not is_instance_valid(loja.dia_zero)


# --- Gente ----------------------------------------------------------------------------------------

## Um dos nossos? (a família da Escola e visitas de outras frentes ficam de fora)
static func cuida(id: String) -> bool:
	return id != "" and (estado()["pessoas"].has(id) or not ClientesFixos.por_id(id).is_empty())


static func id_de(c: Cliente) -> String:
	var id := str(c.fixo.get("id", ""))
	return id if cuida(id) else ""


static func pessoa(id: String) -> Dictionary:
	var ps: Dictionary = estado()["pessoas"]
	if not ps.has(id):
		ps[id] = {"v": 0.0, "palavra": float(dados().get("palavra", {}).get(id, 60)), "deve": 0.0, "fatos": []}
	return ps[id]


static func _ver(id: String) -> Dictionary:
	return estado()["pessoas"].get(id, {})


static func vinculo(id: String) -> float:
	return float(_ver(id).get("v", 0.0))


static func confianca(id: String) -> int:
	return int(_ver(id).get("palavra", dados().get("palavra", {}).get(id, 60)))


static func nascido(id: String) -> bool:
	return id.begins_with("fr_")


static func nome(id: String) -> String:
	if not nascido(id):
		return str(ClientesFixos.por_id(id).get("nome", id))
	var n := str(_ver(id).get("nome", ""))
	return n if n != "" else Dados.t("bai_rosto")


static func degrau(id: String) -> int:
	var d := 0
	var l: Array = regra("degraus", [0, 2, 4, 7, 10])
	for i in l.size():
		if vinculo(id) >= float(l[i]):
			d = i
	return d


static func mudar_vinculo(id: String, quanto: float) -> void:
	var p := pessoa(id)
	p["v"] = clampf(float(p["v"]) + quanto, 0.0, 10.0)


static func _mudar_palavra(id: String, quanto: float) -> void:
	var p := pessoa(id)
	p["palavra"] = clampf(float(p["palavra"]) + quanto, 5.0, 100.0)


## Um fato na página da pessoa: a chave do texto e o que vai nele.
static func anotar(id: String, chave: String, args := {}) -> void:
	var l: Array = pessoa(id)["fatos"]
	l.append({"d": Jogo.dia, "k": chave, "a": args})
	while l.size() > int(regra("fatos_max", 12)):
		l.pop_front()


static func texto_fato(f: Dictionary) -> String:
	var a: Dictionary = (f.get("a", {}) as Dictionary).duplicate()
	if a.has("valor"):
		a["valor"] = Dados.reais(float(a["valor"]))
	if a.has("t"):
		a["t"] = Dados.t(str(a["t"]))
	if a.has("receita"):
		a["receita"] = Dados.nome_receita(str(a["receita"]))
	return Dados.t(str(f["k"]), a)


## Quem ganhou apelido (ou ainda vai ganhar), no formato dos fixos da Marin: é o que o Cliente entende.
static func fixo(id: String) -> Dictionary:
	if id == Conversas.RIVAL:
		return Conversas.visita_rival()
	if not nascido(id):
		return ClientesFixos.por_id(id)
	var p := _ver(id)
	if p.is_empty():
		return {}
	var falas := {}
	for k in ["chegou", "esperando", "recebeu", "demorou", "voltou"]:
		falas[k] = _todas("fr_" + k)
	return {"id": id, "nome": nome(id), "modelo": str(p["modelo"]), "coracoes": 5, "ritmo_paciencia": 0.95, "falas": falas}


## O retrato: o desenhado, se tem; senão a pessoa em 3D.
static func retrato(id: String, lado := 150.0) -> Control:
	if not nascido(id):
		return RetratoGente.criar(id, lado)
	var r := RetratoGente.new()
	r.custom_minimum_size = Vector2(lado, lado)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.stretch = true
	r._corpo = _de_frente(str(_ver(id).get("modelo", "cliente_normal")))
	return r


## O retrato de quem está na loja, tenha nome ou não.
static func retrato_de(c: Cliente, lado := 150.0) -> Control:
	var id := id_de(c)
	if id != "":
		return retrato(id, lado)
	var r := RetratoGente.new()
	r.custom_minimum_size = Vector2(lado, lado)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.stretch = true
	r._corpo = _de_frente(c._modelo_id)
	return r


static func _de_frente(modelo: String) -> Node3D:
	var b := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6))
	b.rotation.y = 0.0  # Visuais.modelo vira a pessoa pro -Z; a câmera do retrato está no +Z
	return b


# --- Falas ----------------------------------------------------------------------------------------

## Todas as variações de uma fala: bai_<chave>_1, _2, _3...
static func _todas(chave: String) -> Array:
	var r := []
	while Dados.textos.has("bai_%s_%d" % [chave, r.size() + 1]):
		r.append(Dados.t("bai_%s_%d" % [chave, r.size() + 1]))
	return r


static func fala(chave: String, args := {}) -> String:
	var l := _todas(chave)
	return str(l.pick_random()).format(args) if not l.is_empty() else ""


# --- Quem entra na loja ---------------------------------------------------------------------------

## Não adianta esperar: ficou de pagar e sumiu.
static func sumido(id: String) -> bool:
	return int(_ver(id).get("sumido_ate", 0)) > 0 or str(_ver(id).get("vem", "")) == "some"


static func ausentes() -> Array:
	return estado()["pessoas"].keys().filter(sumido)


static func _veio_hoje(id: String) -> bool:
	return int(Jogo.fixos.get(id, {}).get("dia", -1)) == Jogo.dia


## Quem do bairro entra agora ({} = um cliente qualquer). Quem combinou de vir tem preferência, espalhado pelo dia; os
## apelidados também passam sem combinar, e os mais chegados passam mais. Aproveita pra ver se tem fujão na calçada.
static func quem_vem(loja: Loja, rng: RandomNumberGenerator, presentes: Array) -> Dictionary:
	if not ligado() or is_instance_valid(loja.tutorial):
		return {}
	_talvez_fujao(loja, rng)
	var combinado := Conversas.quem_vem(loja, rng, presentes)
	if not combinado.is_empty():
		return combinado
	var livres: Array = estado()["pessoas"].keys().filter(func(id): return not presentes.has(id) and not _veio_hoje(id) and not sumido(id))
	var hora := clampf(loja.fracao_do_dia() / 0.7, 0.0, 1.0)
	for id: String in livres:
		var volta := int(_ver(id).get("volta", 0))
		if volta > 0 and volta <= Jogo.dia and rng.randf() < lerpf(0.3, 1.0, hora):
			return fixo(id)
	var passeio := livres.filter(func(id): return nascido(id) and str(_ver(id).get("nome", "")) != "")
	if passeio.is_empty() or rng.randf() > float(regra("chance_passeio", 0.12)) * float(Lousa.carta().get("vizinhos", 1.0)):
		return {}
	passeio.sort_custom(func(a, b): return vinculo(a) > vinculo(b))
	return fixo(passeio[mini(rng.randi() % passeio.size(), rng.randi() % passeio.size())])


## O pedido de quem é de casa: o costume (se a loja consegue fazer hoje) e o que ele tem pra dizer ao chegar.
static func ajustar_pedido(p: Pedido, f: Dictionary, rng: RandomNumberGenerator, loja: Loja, receitas: Array) -> void:
	var id := str(f.get("id", ""))
	if not ligado() or not cuida(id):
		return
	var costume: Dictionary = _ver(id).get("pedido", {})
	if (nascido(id) or ensaio.has("costume")) and _da_pra_fazer(costume, loja, receitas):
		p.receita = str(costume["receita"])
		p.sem = (costume.get("sem", []) as Array).duplicate()
		p.mais = Pedido.mais_que_da(costume.get("mais", []), p.receita)
		p.fritas = bool(costume.get("fritas", false))
		p.bebida = str(costume.get("bebida", ""))
		p.extra = ""
		p.pedacos = int(costume.get("pedacos", 0))
	ensaio.erase("costume")
	if nascido(id):
		p.fala = "%s: %s (%s)" % [nome(id), fala("fr_voltou" if float(Jogo.fixos.get(id, {}).get("ultima_nota", 0.0)) >= 4.0 else "fr_chegou"), p.resumo()]
	# "o de sempre": só quando é mesmo o de sempre, e só pra quem já veio algumas vezes
	if pode_conversar(loja) and str(pessoa(id).get("vem", "")) == "" and not _sem_nome(id) and _igual(costume, p) \
			and (ensaio.has("sempre") or Conversas._devido(id).is_empty() and int(hoje()["sempre"]) < int(regra("sempre_por_dia", 2)) \
			and int(Jogo.fixos.get(id, {}).get("visitas", 0)) >= int(regra("sempre_visitas", 2)) and rng.randf() < float(regra("chance_sempre", 0.5))):
		ensaio.erase("sempre")
		hoje()["sempre"] = int(hoje()["sempre"]) + 1
		p.set_meta("sempre", true)
		p.fala = "%s: %s" % [nome(id), fala("sempre")]
		return
	var s := saudacao(id)
	if s != "" and rng.randf() < 0.7:
		p.fala = "%s: %s (%s)" % [nome(id), s, p.resumo()]


static func _da_pra_fazer(c: Dictionary, loja: Loja, receitas: Array) -> bool:
	return not c.is_empty() and receitas.has(str(c["receita"])) and (not bool(c.get("fritas", false)) or loja.fritadeira != null) \
		and (str(c.get("bebida", "")) == "" or loja.sabores_disponiveis().has(str(c["bebida"])))


static func _igual(c: Dictionary, p: Pedido) -> bool:
	return not c.is_empty() and p.extra == "" and str(c["receita"]) == p.receita and c.get("sem", []) == p.sem and c.get("mais", []) == p.mais \
		and bool(c.get("fritas", false)) == p.fritas and str(c.get("bebida", "")) == p.bebida


static func _sem_nome(id: String) -> bool:
	return nascido(id) and str(_ver(id).get("nome", "")) == ""


## O que ele diz ao chegar, pelo que aconteceu de verdade ("" = nada de especial). O mais importante primeiro.
static func saudacao(id: String) -> String:
	var p := _ver(id)
	var h: Dictionary = Jogo.fixos.get(id, {})
	var chave := ""
	if float(p.get("deve", 0.0)) > 0.0 and str(p.get("vem", "")) == "":
		chave = "oi_perdido" if bool(p.get("perdido", false)) else "oi_deve"
	var historia := Conversas.oi(id) if chave == "" else ""
	if historia != "":
		return historia
	if chave != "":
		pass
	elif h.has("ultima_nota") and float(h["ultima_nota"]) < 2.5:
		chave = "oi_ruim"
	elif int(h.get("dia", Jogo.dia)) <= Jogo.dia - 6:
		chave = "oi_sumiu"
	elif not boatos_de(Jogo.dia).is_empty():
		chave = "oi_" + str(boatos_de(Jogo.dia)[-1]["k"])
	elif DiaEspecial.tipo() == "chuva":
		chave = "oi_chuva"
	elif degrau(id) >= 3:
		chave = "oi_amigo"
	elif nascido(id) and fama() != "":
		chave = "oi_fama_" + fama()
	return fala(chave) if chave != "" else ""


static func mult_paciencia(id: String) -> float:
	var m := 1.0
	for b in boatos_de(Jogo.dia):
		m += float(b.get("pac", 0.0))
	m = clampf(m, 0.85, 1.15) * float(_da_fama("paciencia"))
	if cuida(id):
		m *= float((regra("paciencia_degrau", [1.0]) as Array)[degrau(id)])
	return m


# --- Na hora do pedido ----------------------------------------------------------------------------

## O jogador tocou no freguês. true = virou conversa (o pedido é anotado quando ela acaba).
static func tocou(c: Cliente, j: Jogador) -> bool:
	c.set_meta("tocou_em", Engine.get_process_frames())  # quem está atendendo é você, não a equipe
	var id := id_de(c)
	if c.loja.tem_tela_aberta():
		return Conversas.so_visita(c)
	if Conversas.quer_voce(c) and c.pedido.has_meta("conversa") and c.estado == "balcao" and c.chegou() and not c.reservado:
		c.set_meta("conversou", true)
		if Conversas.abrir(c, j) or Conversas.so_visita(c):
			return true
	if Conversas.pode_cafezinho(c, j):
		Conversas.cafezinho(c, j)
		return true
	if id != "" and acao_cobrar(c, j) != "":
		cobrar(c)
		return true
	if Conversas.pode_satisfacao(c, j):
		Conversas.satisfacao(c)
		return true
	if id == "" or not pode_conversar(c.loja):
		return false
	if c.estado == "balcao":
		if c.has_meta("conversou") or c.pedido.responsavel != "" or not c.chegou() or c.reservado:
			return false
		c.set_meta("conversou", true)
		if c.pedido.has_meta("sempre"):
			return _perguntar_sempre(c, j)
		if int(hoje()["conversas"]) >= int(regra("conversas_por_dia", 3)):
			return false
		if _sem_nome(id) and int(Jogo.fixos.get(id, {}).get("visitas", 0)) >= 1:
			return pedir_apelido(c, j)
		if not _todas_as_do_dia("fogo").is_empty() and vinculo(id) >= 2.0 and not bool(hoje().get("fogo", false)):
			return _contar_boato(c, j)
		return false
	return false


## O que dá pra fazer com quem já pediu: oferecer o café que você tem na mão, cobrar o atrasado, dar uma satisfação.
static func acao_cliente(c: Cliente, j: Jogador) -> String:
	if Conversas.pode_cafezinho(c, j):
		return Dados.t("cv_acao_cafezinho")
	var t := acao_cobrar(c, j)
	return t if t != "" or not Conversas.pode_satisfacao(c, j) else Dados.t("cv_acao_satisfacao", {"n": c.numero})


static func acao_cobrar(c: Cliente, j: Jogador) -> String:
	if not c.estado in ["esperando", "comendo"] or not j.mao_vazia():
		return ""
	var id := id_de(c)
	if id == "" or not atrasado(id) or int(pessoa(id).get("cobrado", -1)) == Jogo.dia:
		return ""
	return Dados.t("bai_acao_cobrar", {"nome": nome(id), "valor": Dados.reais(float(pessoa(id)["deve"]))})


static func _conversa(c: Cliente, texto: String, opcoes: Array, padrao: int) -> void:
	hoje()["conversas"] = int(hoje()["conversas"]) + 1
	TelaFregues.abrir(c, texto, opcoes, padrao)


## Depois da conversa no balcão o pedido segue o caminho normal (bloquinho, comanda, mesa).
static func _segue(c: Cliente, j: Jogador) -> void:
	if is_instance_valid(c) and is_instance_valid(j) and c.estado == "balcao":
		c.interagir(j)


static func _perguntar_sempre(c: Cliente, j: Jogador) -> bool:
	var certo := c.pedido.resumo()
	var ops := []
	for t: String in _parecidos(c):
		ops.append({"t": t, "f": func():
			_segue(c, j)
			if t == certo:
				c.pedido.capricho *= float(regra("sempre_gorjeta", 1.3))
				mudar_vinculo(id_de(c), 0.5)
				c.falar(fala("sempre_certo"), 3.0, "feliz")
				Efeitos.coracoes(c.loja, c.global_position + Vector3.UP * 2.1)
			else:
				c.falar(fala("sempre_errado", {"certo": certo}), 4.0, "surpreso")})
	ops.shuffle()
	hoje()["conversas"] = int(hoje()["conversas"]) - 1  # o "de sempre" tem o teto dele
	_conversa(c, c.pedido.fala.get_slice(": ", 1), ops, -1)
	(c.loja._tela_aberta as TelaFregues).sem_resposta = _segue.bind(c, j)
	return true


## O pedido dele e mais dois com cara de ser (os textos).
static func _parecidos(c: Cliente) -> Array:
	var r := [c.pedido.resumo()]
	var receitas: Array = c.loja.receitas_pra_pedir()
	for k in 30:
		if r.size() >= 3:
			break
		var q := Pedido.new()
		q.receita = c.pedido.receita if k % 2 == 0 else str(receitas.pick_random())
		q.bebida = c.pedido.bebida
		q.fritas = c.pedido.fritas if k % 2 == 1 else not c.pedido.fritas
		var ing: Array = Dados.ramo(Jogo.ramo)["cardapio"].get(q.receita, {}).get("ingredientes", [])
		q.sem = c.pedido.sem.filter(func(i): return ing.has(i)) if k % 3 != 0 else []
		if not r.has(q.resumo()):
			r.append(q.resumo())
	return r


## "Já venho sempre e ninguém me chama por nada": você escolhe o apelido, tirado do que aconteceu com ele.
static func pedir_apelido(c: Cliente, j: Jogador) -> bool:
	var id := id_de(c)
	ensaio.erase("rosto")
	var ops := []
	for a: String in apelidos(id):
		ops.append({"t": a, "f": func():
			batizar(id, a, c)
			c.falar(fala("batizado", {"nome": a}), 3.5, "feliz")
			_segue(c, j)})
	_conversa(c, fala("sem_nome", {"n": int(Jogo.fixos.get(id, {}).get("visitas", 1)) + 1}), ops, 0)
	return true


## Três apelidos: até dois pelas pistas da primeira visita, o resto dos gerais. Nunca repete o de outro freguês.
static func apelidos(id: String) -> Array:
	var ja: Array = estado()["pessoas"].values().map(func(p): return str(p.get("nome", "")))
	var r := []
	for pista: String in _ver(id).get("pistas", []):
		var l := _todas("ap_" + pista) if not pista.begins_with("sem:") else [Dados.t("bai_ap_sem", {"ing": Dados.nome_ingrediente(pista.trim_prefix("sem:"))})]
		l = l.filter(func(n): return not ja.has(n) and not r.has(n))
		if not l.is_empty() and r.size() < 2:
			r.append(l.pick_random())
	var gerais := _todas("ap_geral").filter(func(n): return not ja.has(n) and not r.has(n))
	gerais.shuffle()
	r.append_array(gerais.slice(0, 3 - r.size()))
	return r


static func batizar(id: String, apelido: String, c: Cliente = null) -> void:
	var p := pessoa(id)
	p["nome"] = apelido
	anotar(id, "bai_fato_apelido", {"nome": apelido})
	Acontecimentos.registrar("apelido", {"quem": id, "nome": apelido}, Acontecimentos.testemunhas(c.loja, c.global_position) if c != null else [])
	if c != null:
		c.fixo["nome"] = apelido
	Jogo.contar("apelidos")


## Ontem queimou uma carne e a rua aumentou a história. O que você responde é o que a rua vai repetir.
static func _contar_boato(c: Cliente, j: Jogador) -> bool:
	hoje()["fogo"] = true
	_conversa(c, fala("ouvi_fogo"), [
		{"t": Dados.t("bai_op_fogo_verdade"), "f": func():
			estado()["boatos"] = (estado()["boatos"] as Array).filter(func(b): return str(b["k"]) != "fogo")
			_segue(c, j)
			c.falar(Dados.t("bai_re_fogo_verdade"), 3.5)},
		{"t": Dados.t("bai_op_fogo_aumenta"), "f": func():
			estado()["boatos"] = (estado()["boatos"] as Array).filter(func(b): return str(b["k"]) != "fogo")
			espalhar("bombeiros", {"quem": id_de(c), "nome": nome(id_de(c))})
			_segue(c, j)
			c.falar(Dados.t("bai_re_fogo_aumenta"), 3.5, "surpreso")}], 0)
	return true


## O pedido foi anotado (por você ou pela equipe): quem veio acertar a conta põe o dinheiro no balcão agora.
static func no_balcao(loja: Loja, c: Cliente) -> void:
	Conversas.no_balcao(c)
	var id := id_de(c)
	if id == "" or not ligado():
		return
	var p := pessoa(id)
	var vem := str(p.get("vem", ""))
	var deve := float(p.get("deve", 0.0))
	if vem == "" or deve <= 0.0:
		return
	p["vem"] = ""
	if vem == "adia":
		p["falhas"] = int(p.get("falhas", 0)) + 1
		p["vence"] = Jogo.dia + randi_range(2, 3)
		p["atrasou"] = true
		anotar(id, "bai_fato_adiou", {"valor": deve})
		c.falar(fala("adia", {"valor": Dados.reais(deve)}), 5.0)
		return
	var agrado := float(p.get("agrado", 0.0))
	if vem == "volta":
		agrado += snappedf(deve * float(regra("volta_extra", 0.25)), 0.5)
	loja.deixar_dinheiro(c.global_position, deve, agrado)
	c.falar(fala("pagou" if vem == "paga" else "voltou_pagando", {"valor": Dados.reais(deve)}), 5.0, "feliz")
	mudar_vinculo(id, 0.5)
	_mudar_palavra(id, 5.0 if vem == "paga" else 15.0)
	_quitou(id, deve, c, {"atrasado": vem == "volta" or bool(p.get("atrasou", false))})


# --- Fiado ----------------------------------------------------------------------------------------

static func devedores() -> Array:
	return estado()["pessoas"].keys().filter(func(id): return float(_ver(id).get("deve", 0.0)) > 0.0)


static func na_rua() -> float:
	var t := 0.0
	for id in devedores():
		t += float(_ver(id)["deve"])
	return t


static func atrasado(id: String) -> bool:
	var p := _ver(id)
	return float(p.get("deve", 0.0)) > 0.0 and (bool(p.get("perdido", false)) or bool(p.get("atrasou", false)) or Jogo.dia > int(p.get("vence", 0)))


## O bairro só pede fiado a quem conhece, pouco e de vez em quando; e quem já deve não pede mais.
static func pode_pedir_fiado(id: String, valor: float) -> bool:
	var teto: Array = regra("fiado_teto", [0, 30, 45, 60, 80])
	var abertos := devedores().filter(func(x): return not bool(_ver(x).get("perdido", false))).size()
	return not _sem_nome(id) and float(pessoa(id).get("deve", 0.0)) <= 0.0 and vinculo(id) >= float(regra("fiado_vinculo", 2.0)) \
		and valor > 0.0 and valor <= float(teto[degrau(id)]) and abertos < int(regra("fiado_abertos_max", 4)) \
		and Jogo.dinheiro >= float(regra("caixa_minima", 100)) and int(pessoa(id).get("fiado_dia", -99)) <= Jogo.dia - 5


static func _hoje_tem_fiado() -> bool:
	return int(estado().get("fiado_dia", -99)) <= Jogo.dia - int(regra("fiado_descanso", 2)) \
		and int(hoje()["conversas"]) < int(regra("conversas_por_dia", 3))


## O lanche chegou na mão dele e a conta vai fechar (Cliente.receber_lanche). true = ele pediu pra pendurar, e a conta só
## fecha quando você responder. Com a equipe servindo ninguém pede: paga e pronto.
static func na_hora_de_pagar(c: Cliente, lanche: Dictionary) -> bool:
	if not ligado() or c.loja == null or c.critico or c.fixo.has("familia"):
		return false
	var nota := float(c.avaliacao.get("nota_final", 3.0))
	if c.fixo.is_empty():
		_talvez_lembrar(c, lanche, nota)
		Conversas.talvez_voltar(c, lanche, nota)
		return false
	var id := id_de(c)
	if id == "":
		return false
	_atendeu(id, c, nota)
	if Conversas.fechar_conta(c, lanche):
		return true
	if int(c.get_meta("tocou_em", -1)) != Engine.get_process_frames() or c.loja.tem_tela_aberta() or not estado()["pessoas"].has(id):
		return false
	if not bool(c.pagamento.get("paga", false)) or not pode_conversar(c.loja) or float(pessoa(id).get("deve", 0.0)) > 0.0:
		return false
	if not ensaio.has("fiado") and (not _hoje_tem_fiado() or not pode_pedir_fiado(id, float(c.pagamento["valor"])) or randf() > float(regra("chance_fiado", 0.4))):
		return false
	ensaio.erase("fiado")
	pedir_fiado(c, lanche)
	return true


static func pedir_fiado(c: Cliente, lanche: Dictionary) -> void:
	var id := id_de(c)
	var valor := float(c.pagamento["valor"])
	estado()["fiado_dia"] = Jogo.dia
	pessoa(id)["fiado_dia"] = Jogo.dia
	_conversa(c, fala("pede"), [
		{"t": Dados.t("bai_op_anota"), "nota": Dados.t("bai_op_anota_nota", {"valor": Dados.reais(valor), "total": Dados.reais(na_rua() + valor)}), "cor": "bom",
			"f": func(): _pendurar(c, lanche)},
		{"t": Dados.t("bai_op_casa"), "nota": "- R$ " + Dados.reais(valor), "f": func(): _por_conta_da_casa(c, lanche)},
		{"t": Dados.t("bai_op_nega"), "nota": Dados.t("bai_op_nega_nota"), "f": func():
			mudar_vinculo(id, -0.5)
			anotar(id, "bai_fato_negou")
			c.falar(fala("nega"), 3.5)
			c.loja.lanche_entregue(c, true, lanche)}], 2)


static func _pendurar(c: Cliente, lanche: Dictionary) -> void:
	var id := id_de(c)
	var p := pessoa(id)
	var valor := float(c.pagamento["valor"])
	var dias: Array = regra("fiado_dias", [2, 4])
	p.merge({"deve": valor, "agrado": float(c.pagamento["gorjeta"]), "desde": Jogo.dia, "vence": Jogo.dia + randi_range(int(dias[0]), int(dias[1])),
		"falhas": 0, "atrasou": false, "perdido": false, "vem": "", "paciencia": 0, "fiados": int(p.get("fiados", 0)) + 1}, true)
	_sem_cobrar(c)
	mudar_vinculo(id, 1.0)
	_somar("dado", valor)
	anotar(id, "bai_fato_fiado", {"valor": valor, "receita": c.pedido.receita})
	Acontecimentos.registrar("fiado_dado", {"quem": id, "nome": nome(id), "valor": valor}, Acontecimentos.testemunhas(c.loja, c.global_position))
	c.falar(fala("valeu"), 3.5, "feliz")
	Visuais.tocar("anotar")
	Eventos.avisar(Dados.t("bai_aviso_anotado", {"nome": nome(id), "valor": Dados.reais(valor)}), "info")
	c.loja.lanche_entregue(c, true, lanche)


static func _por_conta_da_casa(c: Cliente, lanche: Dictionary) -> void:
	var id := id_de(c)
	_sem_cobrar(c)
	mudar_vinculo(id, 2.0)
	_gentileza(id)
	anotar(id, "bai_fato_casa", {"receita": c.pedido.receita})
	c.falar(fala("casa"), 3.5, "feliz")
	Efeitos.coracoes(c.loja, c.global_position + Vector3.UP * 2.1)
	c.loja.lanche_entregue(c, true, lanche)


## Come igual a todo mundo, só não deixa dinheiro (Loja.lanche_entregue e terminou_de_comer olham isto).
static func _sem_cobrar(c: Cliente) -> void:
	c.pagamento = {"paga": false, "valor": 0.0, "gorjeta": 0.0, "fiado": true}


## Uma bondade: a rua fica sabendo e o melhor amigo dele também gosta mais da casa.
static func _gentileza(id: String) -> void:
	hoje()["gentileza"] = int(hoje()["gentileza"]) + 1
	for a: String in dados().get("amigos", {}).get(id, []):
		mudar_vinculo(a, 0.5)


## Cobrar quem está atrasado, cara a cara. O dinheiro vem pra sua mão: é só levar pro caixa.
static func cobrar(c: Cliente) -> void:
	var id := id_de(c)
	var deve := float(pessoa(id)["deve"])
	pessoa(id)["cobrado"] = Jogo.dia
	TelaFregues.abrir(c, fala("cobrado", {"valor": Dados.reais(deve)}), [
		{"t": Dados.t("bai_op_tranquilo"), "cor": "bom", "f": func(): _ter_paciencia(id, c)},
		{"t": Dados.t("bai_op_perdoa"), "nota": "- R$ " + Dados.reais(deve), "f": func(): perdoar(id, c)},
		{"t": Dados.t("bai_op_receber"), "f": func(): receber_agora(id, c)}], 0)


static func _ter_paciencia(id: String, c: Cliente) -> void:
	var p := pessoa(id)
	p.merge({"vence": Jogo.dia + randi_range(2, 3), "atrasou": false, "perdido": false, "paciencia": int(p.get("paciencia", 0)) + 1}, true)
	mudar_vinculo(id, 0.5)
	_mudar_palavra(id, 5.0)
	c.falar(fala("tranquilo"), 3.5, "feliz")


static func perdoar(id: String, c: Cliente = null) -> void:
	var deve := float(pessoa(id)["deve"])
	_limpar_conta(id)
	_somar("perdoado", deve)
	mudar_vinculo(id, 2.0)
	_mudar_palavra(id, 5.0)
	_gentileza(id)
	anotar(id, "bai_fato_perdoou", {"valor": deve})
	if c != null:
		c.falar(fala("perdoado"), 4.0, "feliz")
		Efeitos.coracoes(c.loja, c.global_position + Vector3.UP * 2.1)


## "Preciso receber hoje": quem tem palavra acha o dinheiro; quem não tem, acha metade. Com plateia, a rua comenta.
static func receber_agora(id: String, c: Cliente) -> void:
	var p := pessoa(id)
	var deve := float(p["deve"])
	var tudo := randf() * 100.0 < float(p["palavra"]) + 25.0
	var veio := deve if tudo else snappedf(deve / 2.0, 0.5)
	_na_mao(c.loja, veio, c.global_position)
	mudar_vinculo(id, -1.5)
	var viram := Acontecimentos.testemunhas(c.loja, c.global_position).filter(func(n): return n != nome(id))
	_quitou(id, veio, c, {"cobrado": true, "atrasado": true})
	c.falar(fala("pagou_cobrado" if tudo else "pagou_metade", {"valor": Dados.reais(deve - veio)}), 4.0)
	if viram.size() >= int(regra("testemunhas_boato", 3)):
		espalhar("cobrou", {"quem": id, "nome": nome(id)})


static func _na_mao(loja: Loja, valor: float, perto: Vector3) -> void:
	var j := loja.jogador
	if not j.mao_vazia():
		loja.deixar_dinheiro(perto, valor, 0.0)
		return
	j.segurar({"tipo": "dinheiro", "valor": valor, "gorjeta": 0.0})
	Visuais.tocar("moedas")


## Entrou dinheiro da conta. Pagando tudo a página fica limpa; pagando parte, o resto ganha prazo novo.
static func _quitou(id: String, valor: float, c: Cliente, extras := {}) -> void:
	var p := pessoa(id)
	var resta := maxf(float(p["deve"]) - valor, 0.0)
	_somar("recebido", valor)
	anotar(id, "bai_fato_cobrado" if bool(extras.get("cobrado", false)) else "bai_fato_pagou", {"valor": valor})
	var d := {"quem": id, "nome": nome(id), "valor": valor, "resta": resta}
	d.merge(extras)
	Acontecimentos.registrar("fiado_pago", d, Acontecimentos.testemunhas(c.loja, c.global_position) if c != null and c.is_inside_tree() else [])
	if resta <= 0.0:
		p["pagou"] = int(p.get("pagou", 0)) + 1
		Progressao.ganhar("caderninho")
		_limpar_conta(id)
	else:
		p.merge({"deve": resta, "vence": Jogo.dia + 3, "atrasou": false, "perdido": false}, true)


static func _limpar_conta(id: String) -> void:
	pessoa(id).merge({"deve": 0.0, "agrado": 0.0, "falhas": 0, "vence": 0, "atrasou": false, "perdido": false, "vem": "", "sumido_ate": 0, "paciencia": 0}, true)


static func chance_de_pagar(id: String) -> float:
	var p := _ver(id)
	return clampf(float(p.get("palavra", 60)) + 3.0 * vinculo(id) + (10.0 if float(Jogo.fixos.get(id, {}).get("ultima_nota", 0.0)) >= 4.0 else 0.0)
		+ 15.0 * int(p.get("paciencia", 0)), 5.0, 100.0)


# --- O fujão ----------------------------------------------------------------------------------------

## Quem sumiu devendo ainda mora no bairro: uma vez por dia pode passar de fininho na calçada da loja.
static func _talvez_fujao(loja: Loja, rng: RandomNumberGenerator) -> void:
	var l := ausentes()
	if l.is_empty() or bool(hoje().get("fujao", false)) or not pode_conversar(loja) or rng.randf() > float(regra("chance_fujao", 0.35)):
		return
	hoje()["fujao"] = true
	Fujao.passar(loja, str(l[rng.randi() % l.size()]))


## Pego no pulo: paga na hora (tudo ou metade) e some a vergonha, aos poucos.
static func pegou_o_fujao(loja: Loja, id: String, onde: Vector3) -> float:
	var p := pessoa(id)
	var deve := float(p["deve"])
	var veio := deve if randf() * 100.0 < float(p["palavra"]) + 35.0 else snappedf(deve / 2.0, 0.5)
	_na_mao(loja, veio, onde)
	_quitou(id, veio, null, {"cobrado": true, "atrasado": true, "na_rua": true})
	p.merge({"vem": "", "sumido_ate": 0, "volta": Jogo.dia + 1}, true)
	return veio


# --- Depois de servir -------------------------------------------------------------------------------

static func _atendeu(id: String, c: Cliente, nota: float) -> void:
	var p := pessoa(id)
	p["volta"] = 0
	if nota >= 4.0:
		var antes := degrau(id)
		mudar_vinculo(id, 0.6)
		p["pedido"] = _guardar(c.pedido)
		if degrau(id) >= 3 and antes < 3 and not bool(p.get("amigo", false)):
			p["amigo"] = true
			anotar(id, "bai_fato_amizade")
			Acontecimentos.registrar("amizade", {"quem": id, "nome": nome(id)}, Acontecimentos.testemunhas(c.loja, c.global_position))
			c.falar(fala("amizade"), 4.0, "feliz")
			if bool(c.pagamento.get("paga", false)):  # o agrado vem junto do dinheiro da conta
				c.pagamento["gorjeta"] = float(c.pagamento["gorjeta"]) + float(regra("agrado_amigo", 10.0))
	elif nota < 2.5:
		mudar_vinculo(id, -1.0)
		anotar(id, "bai_fato_ruim", {"receita": c.pedido.receita})
	if not _sem_nome(id):
		Conversas.atendeu(id, c)
		return
	var visitas := int(Jogo.fixos.get(id, {}).get("visitas", 0))
	if nota < 2.5:
		estado()["pessoas"].erase(id)  # ainda não era de casa: desistiu da gente
		Jogo.fixos.erase(id)
	elif visitas >= int(regra("visitas_sem_nome", 4)):  # você nunca estava lá pra perguntar: a equipe resolveu
		batizar(id, str(apelidos(id)[0]), c)
		Eventos.avisar(Dados.t("bai_aviso_equipe_apelidou", {"nome": nome(id)}), "info")
	else:
		p["volta"] = Jogo.dia + randi_range(1, 2)


static func _guardar(p: Pedido) -> Dictionary:
	return {"receita": p.receita, "sem": p.sem.duplicate(), "mais": p.mais.duplicate(), "fritas": p.fritas, "bebida": p.bebida, "pedacos": p.pedacos}


## Um cliente comum saiu contente: às vezes ele fica na memória, com o mesmo rosto e o mesmo pedido, e volta.
static func _talvez_lembrar(c: Cliente, lanche: Dictionary, nota: float) -> void:
	if nota < 4.0 or not pode_conversar(c.loja):
		return
	var nascidos: Array = estado()["pessoas"].keys().filter(nascido)
	if nascidos.filter(_sem_nome).size() >= int(regra("max_rostos", 3)) or nascidos.size() >= int(regra("max_fregueses", 10)):
		return
	if not nascidos.is_empty() and randf() > float(regra("chance_lembrar", 0.22)):  # o primeiro não demora
		return
	if rosto_livre(c):
		lembrar(c, lanche, nota)


## Dois iguais na mesma rua ninguém ia reconhecer: só entra pra história quem tem cara própria.
static func rosto_livre(c: Cliente) -> bool:
	return not ClientesFixos.lista().any(func(f): return str(f.get("modelo", "")) == c._modelo_id) \
		and not estado()["pessoas"].values().any(func(p): return str(p.get("modelo", "")) == c._modelo_id)


static func lembrar(c: Cliente, lanche: Dictionary, nota: float) -> String:
	var id := "fr_%d" % int(estado()["proximo"])
	estado()["proximo"] = int(estado()["proximo"]) + 1
	estado()["pessoas"][id] = {"v": 1.0, "palavra": float(randi_range(35, 95)), "deve": 0.0, "fatos": [], "nome": "", "modelo": c._modelo_id,
		"pistas": _pistas(c, lanche), "pedido": _guardar(c.pedido), "volta": Jogo.dia + randi_range(1, 2)}
	Jogo.fixos[id] = {"visitas": 1, "dia": Jogo.dia, "ultima_nota": nota}
	anotar(id, "bai_fato_primeira", {"receita": c.pedido.receita})
	c.falar(fala("volto"), 3.5, "feliz")
	return id


## O que marcou a primeira visita. Só pedido e acontecimento: apelido nunca sai do corpo, da cor, do sotaque ou da idade.
static func _pistas(c: Cliente, lanche: Dictionary) -> Array:
	var l := []
	for ing in c.pedido.sem:
		l.append("sem:" + str(ing))
	if (lanche.get("pontos_carne", []) as Array).has("queimado"):
		l.append("queimou")
	if DiaEspecial.tipo() == "chuva":
		l.append("chuva")
	if c.nota_espera() < 1.0:
		l.append("demorou")
	if c.pedido.combo():
		l.append("combo")
	elif c.pedido.fritas:
		l.append("fritas")
	if c.pedido.bebida in ["milkshake", "cafe"]:
		l.append(c.pedido.bebida)
	if c.tipo in ["apressado", "exigente"]:
		l.append(c.tipo)
	return l


# --- O que a rua diz --------------------------------------------------------------------------------

## Um boato começa a correr amanhã (quem viu precisa contar pra alguém).
static func boato_cfg(k: String) -> Dictionary:
	var b: Dictionary = dados().get("boatos", {}).get(k, {})
	return b if not b.is_empty() else Conversas.dados().get("boatos", {}).get(k, {})


static func espalhar(k: String, extras := {}) -> void:
	var b := boato_cfg(k)
	if b.is_empty():
		return
	var l: Array = estado()["boatos"]
	estado()["boatos"] = l.filter(func(x): return str(x["k"]) != k)
	(estado()["boatos"] as Array).append({"k": k, "mov": b["mov"], "pac": b["pac"], "de": Jogo.dia + 1, "ate": Jogo.dia + int(b["dias"]), "nome": str(extras.get("nome", ""))})
	var d := {"chave": k}
	d.merge(extras)
	Acontecimentos.registrar("boato", d)


static func boatos_de(dia: int) -> Array:
	return (estado()["boatos"] as Array).filter(func(b): return int(b["de"]) <= dia and int(b["ate"]) >= dia)


static func _todas_as_do_dia(k: String) -> Array:
	return boatos_de(Jogo.dia).filter(func(b): return str(b["k"]) == k)


static func texto_boato(b: Dictionary) -> String:
	return Dados.t("bai_boato_" + str(b["k"]), {"nome": str(b.get("nome", ""))})


## O intervalo entre clientes × isto: boato bom e boa fama trazem um pouco mais de gente.
static func mult_intervalo() -> float:
	if not ligado():
		return 1.0
	var m := 0.0
	for b in boatos_de(Jogo.dia):
		m += float(b.get("mov", 0.0))
	var teto := float(regra("mov_max", 0.15))
	return float(_da_fama("intervalo")) / (1.0 + clampf(m, -teto, teto))


## Pelo que a casa é conhecida ("" = a rua ainda não decidiu).
static func fama() -> String:
	return str(estado().get("titulo", ""))


static func _da_fama(o_que: String) -> float:
	return float(dados().get("fama", {}).get(fama(), {}).get(o_que, 1.0)) if fama() != "" and ligado() else 1.0


## O que o dia mostrou, de 0 a 100 em cada jeito de ser conhecido.
static func _pontos(registro: Dictionary) -> Dictionary:
	var r := {"rapida": 0.0, "caprichada": 0.0, "coracao": minf(float(hoje()["gentileza"]) * 60.0 + float(Conversas.hoje()["gentilezas"]) * 20.0, 100.0),
		"barata": clampf((1.0 - Jogo.preco_mult) / 0.2, 0.0, 1.0) * 90.0}
	var eixo := str(Lousa.carta().get("eixo", ""))  # o que você escreveu na lousa a rua lê
	if eixo != "":
		r[eixo] = minf(float(r[eixo]) + 25.0, 100.0)
	var l: Array = (registro.get("clientes", []) as Array).filter(func(c): return c.has("etapas"))
	if l.size() < 3:
		return r
	var espera := 0.0
	var capricho := 0.0
	for c: Dictionary in l:
		espera += float(c["etapas"].get("espera", 3.0)) / 5.0 / l.size()
		capricho += (float(c["etapas"].get("ponto", 3.0)) + float(c["etapas"].get("montagem", 3.0))) / 10.0 / l.size()
	r["rapida"] += clampf((espera - 0.85) / 0.15, 0.0, 1.0) * 65.0 * clampf(l.size() / 8.0, 0.4, 1.0)
	r["caprichada"] += clampf((capricho - 0.8) / 0.2, 0.0, 1.0) * 70.0
	return r


# --- Virar o dia ------------------------------------------------------------------------------------

## Fim do expediente (Jogo.fechar_dia, ainda no dia que acabou): quem prometeu e não apareceu, e o que a rua viu.
static func fechar_dia(registro: Dictionary) -> void:
	if not ligado():
		return
	for id: String in estado()["pessoas"]:
		var p := pessoa(id)
		if str(p.get("vem", "")) != "some":
			continue
		var dias: Array = regra("sumico_dias", [3, 5])
		p.merge({"vem": "", "atrasou": true, "sumido_ate": Jogo.dia + randi_range(int(dias[0]), int(dias[1]))}, true)
		mudar_vinculo(id, -1.0)
		_mudar_palavra(id, -10.0)
		anotar(id, "bai_fato_sumiu", {"valor": float(p["deve"])})
		Acontecimentos.registrar("fiado_calote", {"quem": id, "nome": nome(id), "valor": float(p["deve"])})
	if int(registro.get("queimados", 0)) > 0 and not Escola.ainda_aprendendo():
		espalhar("fogo")
	if int(hoje()["gentileza"]) > 0 or int(Conversas.hoje()["gentilezas"]) >= 3:
		espalhar("coracao")
	_puxar_fama(registro)


static func _puxar_fama(registro: Dictionary) -> void:
	var f: Dictionary = estado()["fama"]
	var m := float(regra("fama_memoria", 0.75))
	var pts := _pontos(registro)
	for k in EIXOS:
		f[k] = snappedf(float(f.get(k, 0.0)) * m + float(pts[k]) * (1.0 - m), 0.1)
	var minimo := float(regra("fama_minima", 45.0))
	var atual := fama()
	var nova := atual if atual != "" and float(f[atual]) >= minimo - 10.0 else ""
	# trocar de fama pede folga: o título não fica pulando de um dia pro outro
	var bater := float(f[nova]) + 6.0 if nova != "" else minimo
	for k in EIXOS:
		if k != nova and float(f[k]) >= maxf(bater, minimo):
			nova = k
			bater = float(f[k])
	estado()["titulo"] = nova
	if nova != atual and nova != "":
		espalhar("fama", {"fama": nova})


## O dia novo (já com a data nova): o que cada um que deve vai fazer hoje. Ninguém fica esquecido no meio do caminho.
static func novo_dia(rng: RandomNumberGenerator) -> void:
	if not ligado():
		return
	estado()["boatos"] = (estado()["boatos"] as Array).filter(func(b): return int(b["ate"]) >= Jogo.dia)
	for id: String in estado()["pessoas"]:
		var p := pessoa(id)
		if int(p.get("sumido_ate", 0)) > 0:
			if Jogo.dia >= int(p["sumido_ate"]):
				var volta := rng.randf() * 100.0 < float(p["palavra"]) + 35.0
				p.merge({"sumido_ate": 0, "vem": "volta" if volta else "", "perdido": not volta, "volta": Jogo.dia}, true)
				if not volta:
					anotar(id, "bai_fato_perdido", {"valor": float(p["deve"])})
		elif str(p.get("vem", "")) != "":
			p["volta"] = Jogo.dia  # vinha ontem e o dia acabou antes
		elif float(p.get("deve", 0.0)) > 0.0 and not bool(p.get("perdido", false)) and int(p.get("vence", 0)) <= Jogo.dia:
			p["vem"] = _o_que_faz(id, rng)
			p["volta"] = Jogo.dia
		elif _sem_nome(id) and int(p.get("volta", 0)) == 0:
			p["volta"] = Jogo.dia + 1


static func _o_que_faz(id: String, rng: RandomNumberGenerator) -> String:
	if rng.randf() * 100.0 < chance_de_pagar(id):
		return "paga"
	return "adia" if int(pessoa(id).get("falhas", 0)) < 1 and rng.randf() < 0.65 else "some"


# --- Quanto a casa pode cobrar ------------------------------------------------------------------------

## O preço que a reputação sustenta (1,0 = o preço de sempre): casa querida pode cobrar mais.
static func preco_justo() -> float:
	var r: Dictionary = Conversas.regra("preco", {})
	return float(r.get("base", 0.95)) + float(r.get("por_estrela", 0.05)) * Jogo.reputacao


## Quanto o cardápio está acima disso (0 = justo). Passou, a nota e a gorjeta caem.
static func caro() -> float:
	return maxf(Jogo.preco_mult * Lousa.mult_preco() - preco_justo() - 0.001, 0.0) if ligado() and not Escola.ainda_aprendendo() else 0.0
