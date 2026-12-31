class_name Conversas
extends RefCounted
## Conversa com escolha no balcão. Atender não é só anotar: tem gente que pede sugestão, que tá com pressa, que traz um
## problema, e o que você responde muda o pedido, a gorjeta, a amizade, o que a rua comenta e o que acontece dias depois
## (a agenda). Quem chama fica esperando VOCÊ um tempinho; se você não vai, a equipe responde o básico e o dia segue.
##
## Conteúdo: fontes_dados/conversas.py (gera data/conversas.json e data/textos/conversas_*.json).
## Estado em Jogo.extra("conversas"): {agenda: [{dia, quem, cv, por?}], feitas: {"cv:quem": dia}, ditas, lembrancas, honra...}.
##
## No Pedido: meta "conversa" (o assunto), "chamado" (o balão que chama) ou "recado" (só conta uma coisa ao pedir).
## No Cliente: meta "conversou", "espera_voce" (segundos), "conta" ("casa" ou "pendura": como a conta fecha), "cafe".

const RIVAL := "seu_bigode"
const RECADOS := ["_cortesia", "_indicado", "_presente"]

static var _dados := {}
static var ensaio := ""  # Mod Menu e testes: o assunto do próximo que entrar ("*" = qualquer um que sirva)
static var calado := false  # testes que só querem o pedido, sem ninguém puxando assunto


static func dados() -> Dictionary:
	if _dados.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/conversas.json"))
		_dados = d if d is Dictionary else {}
	return _dados


static func regra(chave: String, padrao: Variant = 0) -> Variant:
	return dados().get("regras", {}).get(chave, padrao)


static func por_id(cv: String) -> Dictionary:
	for c: Dictionary in dados().get("conversas", []):
		if str(c["id"]) == cv:
			return c
	return {}


static func estado() -> Dictionary:
	var e := Jogo.extra("conversas")
	if not e.has("agenda"):
		e.merge({"agenda": [], "feitas": {}, "ditas": {}, "lembrancas": [], "honra": 0.0})
	return e


static func hoje() -> Dictionary:
	var h: Dictionary = estado().get("hoje", {})
	if int(h.get("dia", -1)) != Jogo.dia:
		h = {"dia": Jogo.dia, "historias": 0, "comuns": 0, "gentilezas": 0, "turmas": 0, "ultima": -999.0}
		estado()["hoje"] = h
	return h


## Alguém pode puxar assunto agora? (com você longe, na escola da família ou no tutorial, não)
static func pode(loja: Loja) -> bool:
	return Bairro.ligado() and not calado and (Jogo.dia >= int(regra("dia", 2)) or ensaio != "") \
		and not is_instance_valid(loja.tutorial) and not is_instance_valid(loja.dia_zero) and not loja.voce_longe()


static func _t(chave: String, args := {}) -> String:
	return Dados.t("cv_" + chave, args)


## Uma das variações numeradas de um texto: cv_<chave>_1, _2, _3...
static func fala(chave: String) -> String:
	var n := 0
	while Dados.textos.has("cv_%s_%d" % [chave, n + 1]):
		n += 1
	return _t("%s_%d" % [chave, randi_range(1, n)]) if n > 0 else ""


static func nome_de(c: Cliente) -> String:
	return str(c.fixo.get("nome", "")) if not c.fixo.is_empty() else _t("alguem")


# --- A agenda: o que ficou combinado ----------------------------------------------------------------

static func agendar(em: int, quem: String, cv: String, extras := {}) -> void:
	var a := {"dia": Jogo.dia + em, "quem": quem, "cv": cv}
	a.merge(extras)
	(estado()["agenda"] as Array).append(a)


static func marcado(quem: String) -> bool:
	return (estado()["agenda"] as Array).any(func(a): return str(a["quem"]) == quem)


## O compromisso de `quem` que já venceu ({} = nenhum).
static func _devido(quem: String) -> Dictionary:
	for a: Dictionary in estado()["agenda"]:
		if str(a["quem"]) == quem and int(a["dia"]) <= Jogo.dia:
			return a
	return {}


static func _cumpriu(quem: String, cv: String) -> void:
	var l: Array = estado()["agenda"]
	for a: Dictionary in l:
		if str(a["quem"]) == quem and str(a["cv"]) == cv:
			l.erase(a)
			return


static func _existe(quem: String) -> bool:
	return quem == RIVAL or not Bairro.fixo(quem).is_empty()


## Quem combinou de vir e ainda não veio hoje, espalhado pelo dia ({} = ninguém).
static func quem_vem(loja: Loja, rng: RandomNumberGenerator, presentes: Array) -> Dictionary:
	if not pode(loja):
		return {}
	var hora := clampf(loja.fracao_do_dia() / 0.7, 0.0, 1.0)
	for a: Dictionary in estado()["agenda"]:
		var id := str(a["quem"])
		if int(a["dia"]) > Jogo.dia or presentes.has(id) or Bairro.sumido(id) or Bairro._veio_hoje(id) or not _existe(id):
			continue
		if rng.randf() < lerpf(0.35, 1.0, hora):
			return Bairro.fixo(id)
	return {}


static func visita_rival() -> Dictionary:
	return {"id": RIVAL, "nome": _t("nome_rival"), "modelo": "seu_bigode", "coracoes": 5, "falas": {}}


# --- Quem chega com assunto -------------------------------------------------------------------------

## O pedido está pronto e a pessoa vai entrar: ela traz conversa?
static func preparar(p: Pedido, fixo: Dictionary, rng: RandomNumberGenerator, loja: Loja) -> void:
	if p.has_meta("sempre") or not pode(loja):
		return
	var id := str(fixo.get("id", ""))
	if id != "" and id != RIVAL and not Bairro.cuida(id):
		return  # a família da Escola tem as lições dela
	var cv := ""
	var nome := str(fixo.get("nome", _t("alguem")))
	if id != "":
		var a := _devido(id)
		if str(Bairro._ver(id).get("vem", "")) != "":
			return  # veio acertar a conta: um assunto de cada vez
		elif not a.is_empty():
			cv = str(a["cv"])
			if cv in RECADOS:
				_com_recado(p, id, nome, a)
				return
		elif Bairro._sem_nome(id):
			cv = "_apelido"
	if cv == "":
		cv = _sortear(id, rng, loja)
	if cv == "":
		return
	ensaio = ""
	p.set_meta("conversa", cv)
	p.set_meta("chamado", "%s: %s" % [nome, fala("chamado")] if id != "" else fala("chamado_comum"))


## Não pergunta nada: diz ao que veio e pede. O que ele trouxe acontece quando o pedido é anotado (no_balcao).
static func _com_recado(p: Pedido, id: String, nome: String, a: Dictionary) -> void:
	var t := ""
	match str(a["cv"]):
		"_cortesia": t = _t("cortesia")
		"_indicado": t = _t("indicado", {"nome": Bairro.nome(str(a.get("por", "")))})
		"_presente": t = _t("presente_" + (id if Dados.textos.has("cv_presente_" + id) else "fregues"))
	p.set_meta("recado", str(a["cv"]))
	p.set_meta("chamado", "%s: %s (%s)" % [nome, t, p.resumo()])


## O balão de quem chama fica por último: o pedido já ganhou embalagem e tamanho (Loja._entrar).
static func chamar(p: Pedido) -> void:
	if p.has_meta("chamado"):
		p.fala = str(p.get_meta("chamado"))


## Que assunto essa pessoa puxa agora ("" = nenhum). Cota por dia, espalhada pelas horas, com um respiro entre uma e outra.
static func _sortear(id: String, rng: RandomNumberGenerator, loja: Loja) -> String:
	var h := hoje()
	var tipo := "historias" if id != "" else "comuns"
	if ensaio == "":
		if Escola.ainda_aprendendo() and int(h["historias"]) + int(h["comuns"]) >= int(regra("aprendendo_por_dia", 2)):
			return ""  # nos dias de lição, só um gostinho
		var teto := float(regra(tipo + "_por_dia", 3)) + (float(Lousa.carta().get("conversas", 0)) if id != "" else 0.0)
		if float(h[tipo]) >= ceilf(teto * clampf(loja.fracao_do_dia() * 1.2 + 0.34, 0.0, 1.0)):
			return ""
		if loja.tempo_dia - float(h["ultima"]) < float(regra("intervalo", 25.0)) * Ritmo.esticar() and float(h["ultima"]) <= loja.tempo_dia:
			return ""
		if rng.randf() > float(regra("chance_historia" if id != "" else "chance_comum", 0.4)):
			return ""
	elif ensaio != "*":
		return ensaio
	var l: Array = dados()["conversas"].filter(func(c): return not bool(c.get("agenda", false)) and _serve(str(c["quem"]), id) \
		and _descansou(c, id) and bate(c.get("se", {}), id, loja))
	var total := 0.0
	for c: Dictionary in l:
		total += _peso(c, id)
	var s := rng.randf() * total
	for c: Dictionary in l:
		s -= _peso(c, id)
		if s <= 0.0:
			return str(c["id"])
	return ""


## A história da própria pessoa passa na frente do assunto que serve pra qualquer um.
static func _peso(c: Dictionary, id: String) -> float:
	return float(c.get("peso", 1.0)) * (3.0 if str(c["quem"]) == id else 1.0)


static func _serve(quem: String, id: String) -> bool:
	match quem:
		"comum": return id == ""
		"vizinho": return id != "" and id != RIVAL and not Bairro._sem_nome(id)
		"fregues": return Bairro.nascido(id) and not Bairro._sem_nome(id)
		"rosto": return id != "" and Bairro._sem_nome(id)
	return quem == id and id != ""


static func _chave(c: Dictionary, id: String) -> String:
	# assunto que serve pra vários cansa pra loja toda, não só com quem contou
	return "%s:%s" % [c["id"], id if str(c["quem"]) == id or str(c["quem"]) == "fregues" else "*"]


static func _descansou(c: Dictionary, id: String) -> bool:
	var feitas: Dictionary = estado()["feitas"]
	var k := _chave(c, id)
	if not feitas.has(k):
		return true
	return c.has("repete") and Jogo.dia - int(feitas[k]) >= maxi(int(c["repete"]), 0) \
		and (int(c["repete"]) > 0 or int(feitas[k]) < Jogo.dia or bool(regra("comum_repete_no_dia", false)))


## As condições de um assunto ou de uma saudação, todas de uma vez.
static func bate(se: Dictionary, id: String, loja: Loja = null) -> bool:
	var h: Dictionary = Jogo.fixos.get(id, {})
	for k: String in se:
		var v: Variant = se[k]
		var ok := false
		match k:
			"dia": ok = Jogo.dia >= int(v)
			"v": ok = Bairro.vinculo(id) >= float(v)
			"deve": ok = (float(Bairro._ver(id).get("deve", 0.0)) > 0.0) == bool(v)
			"rival": ok = DiaEspecial.rival_aberto() and not Projetos.socio_do_bigode()
			"jogada": ok = DiaEspecial.jogada_rival() == str(v) and not Projetos.socio_do_bigode()
			"evento": ok = DiaEspecial.tipo() == str(v)
			"critico_bom": ok = estado().has("critico_bom") and Jogo.dia > int(estado()["critico_bom"]) and Jogo.dia - int(estado()["critico_bom"]) <= int(v)
			"nota_max": ok = h.has("ultima_nota") and float(h["ultima_nota"]) <= float(v)
			"sumiu": ok = h.has("dia") and Jogo.dia - int(h["dia"]) >= int(v)
			"preco_min": ok = Jogo.preco_mult >= float(v)
			"preco_max": ok = Jogo.preco_mult <= float(v)
			"fama": ok = Bairro.fama() == str(v)
			"ajudou": ok = Jogo.dia - int(Bairro._ver(str(v[0])).get("ajuda", -99)) <= int(v[1])
			"pratos": ok = loja != null and loja.receitas_pra_pedir().size() >= int(v)
		if not ok:
			return false
	return true


## O que ele diz ao chegar, pelo que aconteceu ("" = nada de especial): a condição mais específica ganha, sem repetir em 6 dias.
static func oi(id: String) -> String:
	var ditas: Dictionary = estado()["ditas"]
	var melhores: Array = []
	var nota := 0
	var i := 0
	for s: Dictionary in dados().get("saudacoes", []):
		i += 1
		if not _serve(str(s["quem"]), id) or Jogo.dia - int(ditas.get(str(i), -99)) < 6 or not bate(s["se"], id):
			continue
		var n := (2 if s["se"].has("nota_max") or s["se"].has("sumiu") or s["se"].has("ajudou") else 1) * 2 + (1 if str(s["quem"]) == id else 0)
		if n > nota:
			nota = n
			melhores = []
		if n == nota:
			melhores.append(i)
	if melhores.is_empty():
		return ""
	var qual: int = melhores.pick_random()
	ditas[str(qual)] = Jogo.dia
	return _t("oi_%d" % qual)


# --- No balcão ----------------------------------------------------------------------------------------

## Tem alguma coisa pra falar com você (e não só pra pedir)?
static func quer_voce(c: Cliente) -> bool:
	return c.pedido != null and c.pedido.responsavel == "" and not c.has_meta("conversou") and (c.pedido.has_meta("conversa") or c.pedido.has_meta("sempre"))


## Veio só conversar: não pede nada e vai embora em paz.
static func so_visita(c: Cliente) -> bool:
	return c.pedido != null and bool(por_id(str(c.pedido.get_meta("conversa", ""))).get("sem_pedido", false))


## A equipe ainda não atende este: ele está esperando você ir lá.
static func espera_dono(c: Cliente) -> bool:
	if so_visita(c):
		return true
	return quer_voce(c) and not c.loja.voce_longe() and float(c.get_meta("espera_voce", 0.0)) < float(regra("espera_dono", 22.0))


## Conta o tempo de quem chamou e devolve o ritmo da paciência dele (conversa na ponta da língua espera melhor).
static func passar_tempo(c: Cliente, delta: float) -> float:
	if c.estado != "balcao" or not c.chegou() or not (quer_voce(c) or so_visita(c)):
		return 1.0
	var t := float(c.get_meta("espera_voce", 0.0)) + delta
	c.set_meta("espera_voce", t)
	if so_visita(c) and (c.has_meta("conversou") or c.loja.voce_longe() or t > float(regra("sai_sozinho", 45.0))):
		if not c.has_meta("conversou") and str(c.fixo.get("id", "")) == RIVAL:
			_cumpriu(RIVAL, str(c.pedido.get_meta("conversa")))  # orgulhoso: não pede duas vezes
		c.loja.visita_acabou(c)
	return float(regra("ritmo_paciencia", 0.3))


## A palavra no botão ("" = o de sempre).
static func acao(c: Cliente) -> String:
	if not quer_voce(c):
		return ""
	return _t("acao_conversar", {"nome": c.fixo["nome"]}) if not c.fixo.is_empty() else _t("acao_ouvir")


## Você foi falar com ele. true = abriu a conversa (o pedido é anotado quando ela acaba).
static func abrir(c: Cliente, j: Jogador) -> bool:
	var cv := str(c.pedido.get_meta("conversa", ""))
	if cv == "_apelido":
		return Bairro.pedir_apelido(c, j)
	var d := por_id(cv)
	if d.is_empty():
		return false
	var ops := []
	if str(d.get("especial", "")) == "recomenda":
		ops = _recomendar(c, j)
	else:
		for i in (d["opcoes"] as Array).size():
			ops.append(_opcao(c, j, d, i))
	if ops.size() < 2:
		return false
	_contar(c)
	TelaFregues.abrir(c, _texto(c, "%s_f%d" % [cv, randi_range(1, int(d["falas"]))]), ops, int(d["padrao"]))
	return true


static func _contar(c: Cliente) -> void:
	var h := hoje()
	var tipo := "comuns" if c.fixo.is_empty() else "historias"
	h[tipo] = int(h[tipo]) + 1
	h["ultima"] = c.loja.tempo_dia


static func _texto(c: Cliente, chave: String) -> String:
	var amigos: Array = Bairro.dados().get("amigos", {}).get(str(c.fixo.get("id", "")), [])
	return _t(chave, {"nome": nome_de(c), "amigo": Bairro.nome(str(amigos[0])) if not amigos.is_empty() else _t("todo_mundo")})


static func _opcao(c: Cliente, j: Jogador, d: Dictionary, i: int) -> Dictionary:
	var o: Dictionary = d["opcoes"][i]
	var ef: Dictionary = o["ef"]
	var r := {"t": _texto(c, "%s_%d" % [d["id"], i + 1]), "f": func(): _escolheu(c, j, d, i)}
	if ef.has("conta"):
		r["nota"] = _t("nota_" + str(ef["conta"]))
	var falta := _falta(c, o)
	if falta != "":
		r["nota"] = falta
		r["trava"] = true
	return r


## Por que essa resposta não dá agora ("" = dá).
static func _falta(c: Cliente, o: Dictionary) -> String:
	if o.has("precisa") and Jogo.dinheiro < float(o["precisa"]):
		return _t("falta_dinheiro", {"valor": Dados.reais(float(o["precisa"]))})
	for ing: String in o.get("precisa_estoque", {}):
		if int(Jogo.estoque_reserva.get(ing, 0)) < int(o["precisa_estoque"][ing]):
			return _t("falta_estoque", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if bool(o.get("precisa_fritas", false)) and not c.pedido.fritas and (not Escola.sabe("fritas") or c.loja.fritadeira == null or not Pedido.aceita_fritas(c.pedido.receita, Dados.ramo(Jogo.ramo))):
		return _t("falta_estoque", {"ing": Dados.t("item_fritas").to_lower()})
	return ""


static func _escolheu(c: Cliente, j: Jogador, d: Dictionary, i: int) -> void:
	var ef: Dictionary = d["opcoes"][i]["ef"]
	var visita := bool(d.get("sem_pedido", false))
	if bool(ef.get("fritas", false)):
		c.pedido.fritas = true
	if not visita:
		Bairro._segue(c, j)  # anota primeiro: a reação dele fica por cima da fala de quem espera
	var linhas := aplicar(ef, c, d)
	c.falar(_texto(c, "%s_%dr" % [d["id"], i + 1]), 4.5, "bravo" if _pesou(ef) < 0 else "feliz" if _pesou(ef) > 0 else "")
	if _pesou(ef) > 0:
		Efeitos.coracoes(c.loja, c.global_position + Vector3.UP * 2.1)
	if not linhas.is_empty():
		Eventos.avisar(" · ".join(linhas), "info" if _pesou(ef) >= 0 else "ruim")
	if visita:
		c.loja.visita_acabou(c)


static func _pesou(ef: Dictionary) -> int:
	return signi(int(ef.get("v", 0)) + int(ef.get("coracoes", 0)) + int(ef.get("honra", 0)) + (1 if ef.has("capricho") else 0))


## "Me surpreende": três pratos que a loja faz agora, com o preço. É você quem decide o que vai pra chapa.
static func _recomendar(c: Cliente, j: Jogador) -> Array:
	var l: Array = Escola.filtrar_receitas(c.loja.receitas_pra_pedir()).duplicate()
	l.shuffle()
	var ops := []
	for r: String in l.slice(0, 3):
		ops.append({"t": Dados.nome_receita(r), "nota": "R$ " + Dados.reais(Jogo.preco_receita(r)), "f": func():
			_trocar_pedido(c, r)
			Bairro._segue(c, j)
			c.pedido.capricho *= float(regra("recomenda_boa", 1.2))
			c.falar(_t("boa_pedida"), 3.0, "feliz")})
	return ops


static func _trocar_pedido(c: Cliente, receita: String) -> void:
	var loja: Loja = c.loja
	var q := Pedido.gerar(Dados.ramo(Jogo.ramo), loja._rng, Dados.clientes, loja.fritadeira != null, [receita], loja.sabores_disponiveis(), loja.extras_disponiveis())
	q.numero = c.pedido.numero
	q.mais.clear()
	q.sem.clear()  # quem pede sugestão come do jeito que vem
	if c.crianca:
		Bebidas.tirar_alcool(q)
	Escola.ajustar(q)  # nada do que ainda não foi ensinado
	q.fala = q.resumo()
	Embalagens.ajustar(loja, q, loja._rng, false)
	c.pedido = q


## A equipe anotou no seu lugar: ele ouve o básico, e o que ficou marcado continua andando.
static func equipe_respondeu(c: Cliente) -> void:
	if not quer_voce(c):
		return
	c.set_meta("conversou", true)
	var d := por_id(str(c.pedido.get_meta("conversa", "")))
	if d.is_empty() or (d["opcoes"] as Array).is_empty():
		return
	_contar(c)
	var i := int(d["padrao"])
	aplicar(d["opcoes"][i]["ef"], c, d)
	Eventos.avisar(_t("sem_dono", {"nome": nome_de(c), "opcao": _texto(c, "%s_%d" % [d["id"], i + 1])}), "info")


## O pedido dele foi anotado: quem trouxe presente entrega, quem tinha um lanche prometido come de graça.
static func no_balcao(c: Cliente) -> void:
	var r := str(c.pedido.get_meta("recado", ""))
	if r == "":
		return
	var id := str(c.fixo.get("id", ""))
	_cumpriu(id, r)
	match r:
		"_cortesia": c.set_meta("conta", "casa")
		"_presente":
			presentear(str(dados()["presentes"].get(id, dados()["presentes"]["fregues"])), id, c.loja)
			Eventos.avisar("%s: %s" % [Bairro.nome(id), _t("ef_presente")], "bom")


# --- O que cada resposta faz --------------------------------------------------------------------------

## Aplica os efeitos e devolve as linhas curtas do aviso.
static func aplicar(ef: Dictionary, c: Cliente, d: Dictionary) -> Array:
	var loja: Loja = c.loja
	var quem := str(c.fixo.get("id", ""))
	var id := quem if Bairro.cuida(quem) else ""  # o rival e o cliente comum não têm página
	var nome := nome_de(c)
	var linhas := []
	estado()["feitas"][_chave(d, quem)] = Jogo.dia
	_cumpriu(quem, str(d["id"]))
	c.pedido.capricho *= float(ef.get("capricho", 1.0))
	if ef.has("pressa"):
		c.paciencia_max *= float(ef["pressa"])
		c.paciencia = minf(c.paciencia, c.paciencia_max)
	if float(ef.get("coracoes", 0)) > 0.0:
		c.devolver_coracoes(float(ef["coracoes"]))
	elif ef.has("coracoes"):
		c.paciencia += c.paciencia_max / float(maxi(c.coracoes, 1)) * float(ef["coracoes"])
	if ef.has("conta"):
		c.set_meta("conta", str(ef["conta"]))
	if id != "":
		if str(d["quem"]) != "comum":
			Bairro.anotar(id, "cv_fato_conversa", {"t": "cv_%s_f1" % d["id"]})
		var v := float(ef.get("v", 0.0))
		if v > 0.0:
			Bairro.mudar_vinculo(id, v * float(Lousa.carta().get("vinculo", 1.0)))
			linhas.append(_t("ef_gostou", {"nome": nome}))
		elif v < 0.0:
			Bairro.mudar_vinculo(id, v)
			linhas.append(_t("ef_sentiu", {"nome": nome}))
		if v >= 2.0 or bool(ef.get("gentileza", false)):
			Bairro.pessoa(id)["ajuda"] = Jogo.dia
	for outro: String in ef.get("v_de", {}):
		Bairro.mudar_vinculo(outro, float(ef["v_de"][outro]))
	if bool(ef.get("gentileza", false)):
		hoje()["gentilezas"] = int(hoje()["gentilezas"]) + 1
	if ef.has("din"):
		var din := float(ef["din"])
		if din >= 0.0:
			Jogo.receber(din, "gorjetas")
			Visuais.tocar("caixa_registradora")
			linhas.append("+ R$ " + Dados.reais(din))
		elif Jogo.gastar(-din, "compras"):
			linhas.append("− R$ " + Dados.reais(-din))
	if ef.has("rep"):
		Jogo.penalizar_reputacao(-float(ef["rep"]))
	if ef.has("xp"):
		Progressao.ganhar("cliente_fixo", 1, "", float(ef["xp"]))
	if ef.has("salao"):
		for o in loja.clientes:
			if is_instance_valid(o):
				o.paciencia = minf(o.paciencia + float(ef["salao"]), o.paciencia_max)
		linhas.append(_t("ef_salao"))
	for ing: String in ef.get("estoque", {}):
		Jogo.estoque_reserva[ing] = maxi(int(Jogo.estoque_reserva.get(ing, 0)) + int(ef["estoque"][ing]), 0)
		Eventos.estoque_mudou.emit()
		linhas.append(_t("ef_estoque", {"n": "%+d" % int(ef["estoque"][ing]), "ing": Dados.nome_ingrediente(ing).to_lower()}))
	if ef.has("presente"):
		presentear(str(ef["presente"]), id, loja)
		linhas.append(_t("ef_presente"))
	if ef.has("lembranca"):
		lembrar(str(ef["lembranca"]))
		linhas.append(_t("ef_lembranca"))
	if ef.has("boato"):
		Bairro.espalhar(str(ef["boato"]), {"quem": quem, "nome": nome} if quem != "" else {})
		linhas.append(_t("ef_boato"))
	if bool(ef.get("limpeza", false)):
		var brilha: bool = loja.quantidade_sujeira() + (loja.pia.suja if is_instance_valid(loja.pia) else 0) == 0
		Bairro.espalhar("limpeza_boa" if brilha else "limpeza_ruim")
		linhas.append(_t("ef_limpeza_boa" if brilha else "ef_limpeza_ruim"))
		if brilha:
			_calar_rival()
	if bool(ef.get("anula_boato", false)):
		_calar_rival()
	if ef.has("honra"):
		estado()["honra"] = clampf(float(estado().get("honra", 0.0)) + float(ef["honra"]), -5.0, 5.0)
	if ef.has("tregua"):
		estado()["tregua"] = Jogo.dia + int(ef["tregua"])
		linhas.append(_t("ef_tregua", {"n": int(ef["tregua"])}))
	if bool(ef.get("fiscal_amanha", false)):
		estado()["fiscal_dia"] = Jogo.dia + 1
		linhas.append(_t("ef_fiscal"))
	if bool(ef.get("traz_amigo", false)):
		var amigos: Array = Bairro.dados().get("amigos", {}).get(id, [])
		if amigos.is_empty() or marcado(str(amigos[0])) or Bairro.sumido(str(amigos[0])):
			Bairro.espalhar("indicacao", {"quem": quem, "nome": nome})
		else:
			Bairro.mudar_vinculo(str(amigos[0]), 1.0)
			agendar(1, str(amigos[0]), "_indicado", {"por": id})
	if ef.has("depois"):
		var ag: Array = ef["depois"]
		var de := str(por_id(str(ag[0])).get("quem", ""))
		agendar(randi_range(int(ag[1]), int(ag[2])), de if _existe(de) else quem, str(ag[0]))
		linhas.append(_t("ef_lembra", {"nome": nome}))
	return linhas


## O boato que o Bigode espalhou hoje perdeu a graça.
static func _calar_rival() -> void:
	if DiaEspecial.jogada_rival() == "boato":
		Jogo.rival["jogada"] = "normal"


## Presente vira móvel de verdade: uma caixa na calçada, pra você abrir e pôr onde quiser.
static func presentear(peca: String, id: String, loja: Loja) -> void:
	if id != "":
		Bairro.anotar(id, "cv_fato_presente")
	Jogo.encomendas.append(peca)
	if loja.entregas != null:
		loja.entregas.criar_caixa(peca, Vector3(randf_range(2.2, 4.4), 0.6, 9.0), Vector3.ZERO)


static func lembrar(k: String) -> void:
	var l: Array = estado()["lembrancas"]
	if not l.any(func(x): return str(x["k"]) == k):
		l.append({"k": k, "dia": Jogo.dia})


# --- Servindo e esperando -------------------------------------------------------------------------------

## O que ficou combinado sobre a conta ("Hoje é por nossa conta", "Prazo concedido"). true = a conta já fechou aqui.
static func fechar_conta(c: Cliente, lanche: Dictionary) -> bool:
	var como := str(c.get_meta("conta", ""))
	if como == "" or not bool(c.pagamento.get("paga", false)):
		return false
	c.remove_meta("conta")
	var id := Bairro.id_de(c)
	if id == "":
		return false
	if como == "pendura" and float(Bairro.pessoa(id).get("deve", 0.0)) <= 0.0:
		Bairro._pendurar(c, lanche)
	else:
		Bairro._por_conta_da_casa(c, lanche)
	return true


## Serviram um conhecido: amigo de verdade um dia aparece com presente; quem acostumou com o cafezinho cobra.
static func atendeu(id: String, c: Cliente) -> void:
	var p := Bairro.pessoa(id)
	if Bairro.degrau(id) >= int(regra("presente_degrau", 3)) and not bool(p.get("presenteou", false)) and not calado \
			and not Dados.peca(str(dados()["presentes"].get(id, dados()["presentes"]["fregues"]))).is_empty():
		p["presenteou"] = true
		agendar(randi_range(1, 3), id, "_presente")
	if int(p.get("cafes", 0)) >= int(regra("cafezinho_mima", 3)) and not c.has_meta("cafe"):
		p["cafes"] = 0
		c.falar(_t("cade_o_cafe"), 4.0, "surpreso")


## Cliente comum mal atendido: às vezes ele engole o orgulho e volta pra dar uma segunda chance.
static func talvez_voltar(c: Cliente, lanche: Dictionary, nota: float) -> void:
	if nota >= 2.5 or not pode(c.loja) or randf() > float(regra("chance_segunda_chance", 0.4)):
		return
	var ps: Dictionary = Bairro.estado()["pessoas"]
	var nascidos: Array = ps.keys().filter(Bairro.nascido)
	if nascidos.filter(Bairro._sem_nome).size() >= int(Bairro.regra("max_rostos", 3)) or nascidos.size() >= int(Bairro.regra("max_fregueses", 10)) \
			or not Bairro.rosto_livre(c):
		return
	var id := Bairro.lembrar(c, lanche, nota)
	ps[id].merge({"v": 0.0, "volta": Jogo.dia + 2, "pedido": {}}, true)
	ps[id]["fatos"] = []
	Bairro.anotar(id, "bai_fato_ruim", {"receita": c.pedido.receita})
	agendar(2, id, "segunda_chance")


## Café na mão e alguém esperando: por conta da casa.
static func pode_cafezinho(c: Cliente, j: Jogador) -> bool:
	return Bairro.ligado() and c.estado in ["esperando", "comendo"] and j.segura("bebida") and str(j.segurando.get("sabor", "")) == "cafe" and not c.has_meta("cafe") and not c.fixo.has("familia")


static func cafezinho(c: Cliente, j: Jogador) -> void:
	j.esvaziar_mao()
	c.set_meta("cafe", true)
	c.devolver_coracoes(float(regra("cafezinho_coracoes", 2)))
	hoje()["gentilezas"] = int(hoje()["gentilezas"]) + 1
	Jogo.contar("cafezinhos")
	var id := Bairro.id_de(c)
	if id != "":
		var p := Bairro.pessoa(id)
		p["cafes"] = int(p.get("cafes", 0)) + 1
		Bairro.mudar_vinculo(id, 0.5)
		if int(p["cafes"]) == int(regra("cafezinho_mima", 3)):
			Bairro.anotar(id, "cv_fato_mimado")
	c.falar(fala("cafezinho"), 3.5, "feliz")
	Efeitos.coracoes(c.loja, c.global_position + Vector3.UP * 2.1)


## Já esperou demais: dá pra ir até lá e dar uma satisfação.
static func pode_satisfacao(c: Cliente, j: Jogador) -> bool:
	return Bairro.ligado() and not calado and c.estado == "esperando" and c.paciencia < 0.0 and j.mao_vazia() and not c.critico and not c.fixo.has("familia") \
		and not c.has_meta("satisfeito") and not is_instance_valid(c.loja.tutorial) and not is_instance_valid(c.loja.dia_zero)


static func satisfacao(c: Cliente) -> void:
	var ops := [
		{"t": _t("satisfacao_1"), "cor": "bom", "f": func():
			c.set_meta("satisfeito", true)
			c.devolver_coracoes(1.0)
			c.falar(_t("satisfacao_1r"), 3.5)},
		{"t": _t("satisfacao_2"), "f": func():
			c.loja.dispensar(c, _t("satisfacao_2r"))
			Jogo.registro["perdidos"] = int(Jogo.registro["perdidos"]) + 1}]
	var id := Bairro.id_de(c)
	if id != "":
		ops.append({"t": _t("satisfacao_3"), "nota": _t("nota_casa"), "f": func():
			agendar(1, id, "_cortesia")
			c.loja.dispensar(c, _t("satisfacao_3r"))
			Jogo.registro["perdidos"] = int(Jogo.registro["perdidos"]) + 1})
	TelaFregues.abrir(c, _t("satisfacao_f%d" % randi_range(1, 3), {"pedido": c.pedido.resumo()}), ops, 0)


## Peso de cada tipo de cliente no sorteio, pela fama da casa e pela lousa de hoje.
static func peso_tipo(tipo: String) -> float:
	if not Bairro.ligado():
		return 1.0
	return float((regra("fama_pesos", {}) as Dictionary).get(Bairro.fama(), {}).get(tipo, 1.0)) * float((Lousa.carta().get("pesos", {}) as Dictionary).get(tipo, 1.0))


# --- O dia novo -----------------------------------------------------------------------------------------

static func em_tregua(dia: int) -> bool:
	return int(estado().get("tregua", -1)) >= dia


static func fiscal_avisado(dia: int) -> bool:
	return int(estado().get("fiscal_dia", -1)) == dia


static func novo_dia(rng: RandomNumberGenerator) -> void:
	var e := estado()
	e["agenda"] = (e["agenda"] as Array).filter(func(a): return _existe(str(a["quem"])) and Jogo.dia - int(a["dia"]) < 12)
	if DiaEspecial.jogada_rival() == "promocao" and not Projetos.socio_do_bigode() and not marcado(RIVAL) and Jogo.liberados.has("pao") \
			and Dados.ramo(Jogo.ramo).get("ingredientes", []).has("pao") and rng.randf() < float(regra("visita_bigode", 0.4)) \
			and Jogo.dia - int(e.get("bigode_dia", -99)) >= int(regra("visita_bigode_dias", 6)):
		e["bigode_dia"] = Jogo.dia
		agendar(0, RIVAL, "bigode_pao")


## O que vem por aí, pra lousa: promessas do dia `dia`, com nome de quem prometeu.
static func previsao(dia: int) -> Array:
	var r := []
	for a: Dictionary in estado()["agenda"]:
		var id := str(a["quem"])
		if int(a["dia"]) > dia or not _existe(id) or id == RIVAL:
			continue
		r.append(_t("previsao_visita" if str(a["cv"]) in RECADOS or Bairro._sem_nome(id) else "previsao_assunto", {"nome": Bairro.nome(id)}))
	for id: String in Bairro.devedores():
		if int(Bairro._ver(id).get("vence", 0)) <= dia and not Bairro.sumido(id) and not bool(Bairro._ver(id).get("perdido", false)):
			r.append(_t("previsao_conta", {"nome": Bairro.nome(id), "valor": Dados.reais(float(Bairro._ver(id)["deve"]))}))
	return r
