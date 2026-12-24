class_name Bairro
extends RefCounted
## O bairro lembra: quem é cada freguês, quanto deve, o que você fez por ele e o que a rua anda dizendo.
## Regras e falas em data/bairro.json; tudo o que muda fica em Jogo.bairro e vai pro save.
##
## Jogo.bairro = {
##   pessoas: {id: {vinculo, palavra, deve, desde, falhas, sumido, fatos: [{dia, t}], vistas: {causo: dia},
##             + pra quem nasceu no jogo: nome, modelo, tipo, rosto, visitas, pistas, pedido}},
##   agenda: [{dia, quem, tipo ("causo"|"visita"|"acerto"|"presente"), causo}],   o que ainda vai voltar
##   fatos: [{dia, tipo, quem}],  boatos: [{t, mov, pac, de, ate}],  mural: [{dia, t}],
##   fama: {rapida, caprichada, coracao, barata},  gentileza (pontos de hoje),  honra (com o Seu Bigode),
##   hoje: {dia, conversas, sempre, ultima} }
##
## Quem é cliente fixo da Marin (ClientesFixos) e quem ganhou apelido no jogo têm o mesmo formato, então
## o resto do jogo (retrato, falas, balanço, histórico) trata os dois igual.

const BIGODE := "seu_bigode"


static var _dado: RandomNumberGenerator


## Sorteio pra quem não tem um dado próprio à mão.
static func dado() -> RandomNumberGenerator:
	if _dado == null:
		_dado = RandomNumberGenerator.new()
		_dado.randomize()
	return _dado


static func regra(chave: String, padrao = 0):
	return Dados.bairro.get("regras", {}).get(chave, padrao)


static func estado() -> Dictionary:
	var b: Dictionary = Jogo.bairro
	for k in ["pessoas", "fama", "hoje"]:
		if not b.has(k):
			b[k] = {}
	for k in ["agenda", "fatos", "boatos", "mural"]:
		if not b.has(k):
			b[k] = []
	return b


## Contadores do dia (zeram sozinhos quando o dia vira).
static func hoje() -> Dictionary:
	var h: Dictionary = estado()["hoje"]
	if int(h.get("dia", -1)) != Jogo.dia:
		h.clear()
		h.merge({"dia": Jogo.dia, "conversas": 0, "sempre": 0, "ultima": -999.0})
	return h


# --- Pessoas -------------------------------------------------------------------------

## A ficha de alguém (cria na primeira vez).
static func pessoa(id: String) -> Dictionary:
	var todas: Dictionary = estado()["pessoas"]
	if not todas.has(id):
		# save de antes do caderninho: quem já veio bastante não começa do zero
		var ja_veio := int(Jogo.fixos.get(id, {}).get("visitas", 0))
		todas[id] = {"vinculo": minf(1.0 + ja_veio * 0.4, 5.0), "palavra": float(Dados.bairro.get("palavra", {}).get(id, 70)),
			"deve": 0.0}
	return todas[id]


static func eh_visitante(id: String) -> bool:
	return id == BIGODE


## Os fregueses que nasceram no jogo, no mesmo formato dos clientes fixos.
static func fregueses(com_rostos := true) -> Array:
	var lista: Array = []
	for id in estado()["pessoas"]:
		var p: Dictionary = estado()["pessoas"][id]
		if p.has("modelo") and (com_rostos or not bool(p.get("rosto", false))):
			lista.append(ficha(id))
	return lista


static func ficha(id: String) -> Dictionary:
	if id == BIGODE:
		return {"id": BIGODE, "nome": Dados.t("rival_nome_dono"), "modelo": "seu_bigode", "coracoes": 5, "falas": {}, "visitante": true}
	var p: Dictionary = estado()["pessoas"].get(id, {})
	if not p.has("modelo"):
		return {}
	return {"id": id, "nome": nome(id), "modelo": str(p["modelo"]), "coracoes": 5, "ritmo_paciencia": 1.0,
		"tipo": str(p.get("tipo", "normal")), "falas": Dados.bairro.get("falas_fregues", {}), "fregues": true}


static func nome(id: String) -> String:
	if id == BIGODE:
		return Dados.t("rival_nome_dono")
	var p: Dictionary = estado()["pessoas"].get(id, {})
	if p.has("modelo"):
		return str(p.get("nome", "")) if not bool(p.get("rosto", false)) else Dados.t("bairro_rosto")
	return str(ClientesFixos.por_id(id).get("nome", id))


static func vinculo(id: String) -> float:
	return float(estado()["pessoas"].get(id, {}).get("vinculo", 0.0))


## 0 a 4: de passagem, de vista, da freguesia, de casa, da família.
static func degrau(id: String) -> int:
	var v := vinculo(id)
	var n := 0
	var cortes: Array = regra("degraus", [0, 2, 4, 7, 10])
	for i in cortes.size():
		if v >= float(cortes[i]):
			n = i
	return n


static func mudar_vinculo(id: String, quanto: float) -> void:
	if quanto == 0.0 or eh_visitante(id):
		return
	var p := pessoa(id)
	if quanto > 0.0:
		quanto *= float(Lousa.carta().get("vinculo", 1.0))  # dia de prosa: a amizade vale em dobro
	var antes := degrau(id)
	p["vinculo"] = clampf(float(p.get("vinculo", 0.0)) + quanto, 0.0, 10.0)
	var agora := degrau(id)
	if agora <= antes or bool(p.get("rosto", false)):
		return
	Eventos.avisar_retrato(Dados.t("bairro_subiu", {"nome": nome(id), "degrau": nome_degrau(agora)}), retrato(id))
	if agora >= 3 and not bool(p.get("presenteou", false)):
		p["presenteou"] = true
		agendar(1 + randi() % 2, {"quem": id, "tipo": "presente"})
	if agora >= 4:
		lembranca("familia", {"nome": nome(id)})
		Jogo.contar("familia")


static func nome_degrau(n: int) -> String:
	return Dados.t("bairro_degrau_%d" % n)


static func retrato(id: String) -> Texture2D:
	return ClientesFixos.retrato(ficha(id) if (id == BIGODE or pessoa(id).has("modelo")) else ClientesFixos.por_id(id))


static func mult_gorjeta(id: String) -> float:
	var l: Array = regra("gorjeta_degrau", [1.0])
	return float(l[mini(degrau(id), l.size() - 1)])


static func mult_paciencia(id: String) -> float:
	var l: Array = regra("paciencia_degrau", [1.0])
	return float(l[mini(degrau(id), l.size() - 1)])


# --- Fatos, agenda e lembranças ----------------------------------------------------------

## Uma linha na página da pessoa ("Dia 3: ...").
static func anotar(id: String, texto: String) -> void:
	if id == "" or eh_visitante(id):
		return
	var p := pessoa(id)
	var l: Array = p.get("fatos", [])
	l.append({"dia": Jogo.dia, "t": texto})
	while l.size() > int(regra("fatos_pessoa_max", 8)):
		l.pop_front()
	p["fatos"] = l


## Um fato que a rua pode comentar depois (queimou, crítico gostou, ajudou fulano...).
static func fato(tipo: String, quem := "") -> void:
	var l: Array = estado()["fatos"]
	for f in l:
		if int(f["dia"]) == Jogo.dia and str(f["tipo"]) == tipo and str(f.get("quem", "")) == quem:
			return
	l.append({"dia": Jogo.dia, "tipo": tipo, "quem": quem})
	while l.size() > int(regra("fatos_max", 40)):
		l.pop_front()


## Aconteceu nos últimos `dias` dias (sem contar hoje: a notícia leva um dia pra rodar).
static func houve(tipo: String, dias: int, quem := "") -> bool:
	for f in estado()["fatos"]:
		var faz := Jogo.dia - int(f["dia"])
		if str(f["tipo"]) == tipo and faz >= 1 and faz <= dias and (quem == "" or str(f.get("quem", "")) == quem):
			return true
	return false


static func agendar(em_dias: int, item: Dictionary) -> void:
	item["dia"] = Jogo.dia + em_dias
	(estado()["agenda"] as Array).append(item)


## O que está marcado com essa pessoa.
static func marcado(id: String, tipo := "") -> bool:
	return (estado()["agenda"] as Array).any(func(a): return str(a["quem"]) == id and (tipo == "" or str(a["tipo"]) == tipo))


static func lembranca(chave: String, args := {}) -> void:
	var texto := str(Dados.bairro.get("mural", {}).get(chave, "")).format(args)
	var l: Array = estado()["mural"]
	if texto == "" or l.any(func(m): return str(m["t"]) == texto):
		return
	l.append({"dia": Jogo.dia, "t": texto})


# --- Quem entra pela porta -------------------------------------------------------------------

## Alguém do bairro chega agora? {} = cliente comum. Senão {fixo, causo (ou ""), item (da agenda)}.
## Primeiro quem prometeu voltar; depois o sorteio dos conhecidos.
static func quem_vem(rng: RandomNumberGenerator, presentes: Array) -> Dictionary:
	var h := hoje()
	var cheio := int(h["conversas"]) >= max_conversas()
	var agenda: Array = estado()["agenda"]
	for a in agenda.duplicate():
		var id := str(a["quem"])
		if int(a["dia"]) > Jogo.dia or presentes.has(id) or int(Jogo.fixos.get(id, {}).get("dia", -1)) == Jogo.dia:
			continue
		var conversa := str(a["tipo"]) == "causo"
		if conversa and cheio:
			continue  # fica pra amanhã
		if rng.randf() > 0.55:
			continue  # espalha as visitas pelo dia
		var f := _ficha_de(id)
		if f.is_empty():
			agenda.erase(a)
			continue
		agenda.erase(a)
		pessoa_volta(id)
		return {"fixo": f, "causo": str(a.get("causo", "")) if conversa else "", "item": a}
	var fixo := ClientesFixos.sortear(rng, Jogo.nivel, Jogo.dia, Jogo.fixos, presentes)
	return {} if fixo.is_empty() else {"fixo": fixo, "causo": "", "item": {}}


static func _ficha_de(id: String) -> Dictionary:
	var f := ficha(id)
	return f if not f.is_empty() else ClientesFixos.por_id(id)


static func pessoa_volta(id: String) -> void:
	if not eh_visitante(id):
		pessoa(id).erase("sumido")


static func sumido(id: String) -> bool:
	return int(estado()["pessoas"].get(id, {}).get("sumido", 0)) > Jogo.dia


static func max_conversas() -> int:
	return int(regra("conversas_por_dia", 3)) + int(Lousa.carta().get("conversas", 0))


## Chance de o próximo cliente ser um conhecido, com a fama, a lousa e quantos fregueses já têm nome.
static func mult_vizinhos() -> float:
	return float(dados_fama().get("vizinhos", 1.0)) * float(Lousa.carta().get("vizinhos", 1.0))


# --- Conversas (causos) ------------------------------------------------------------------------

static func causo(id: String) -> Dictionary:
	for c in Dados.bairro.get("causos", []):
		if str(c.get("id", "")) == id:
			return c
	return {}


## Escolhe um causo pra esse conhecido, se couber mais uma conversa hoje. "" = só veio comer.
static func sortear_causo(id: String, rng: RandomNumberGenerator, tempo: float) -> String:
	var h := hoje()
	if Jogo.dia < int(regra("dia_conversa", 2)) or int(h["conversas"]) >= max_conversas() \
			or tempo - float(h["ultima"]) < float(regra("conversa_intervalo", 30.0)) \
			or rng.randf() > float(regra("chance_conversa", 0.55)):
		return ""
	var bons: Array = []
	var total := 0.0
	for c in Dados.bairro.get("causos", []):
		if not c.has("id") or c.get("so_agenda", false) or not _serve_pra(str(c["quem"]), id) or not _pode_repetir(c, id):
			continue
		if casa_condicoes(c.get("se", {}), id) < 0:
			continue
		bons.append(c)
		total += _peso_causo(c, id)
	var s := rng.randf() * total
	for c in bons:
		s -= _peso_causo(c, id)
		if s <= 0.0:
			return str(c["id"])
	return ""


## História que ninguém viu ainda passa na frente das que repetem.
static func _peso_causo(c: Dictionary, id: String) -> float:
	var inedita: bool = not c.has("repete") and not pessoa(id).get("vistas", {}).has(str(c["id"]))
	return float(c.get("peso", 2)) * (4.0 if inedita else 1.0)


static func _serve_pra(quem: String, id: String) -> bool:
	var p: Dictionary = estado()["pessoas"].get(id, {})
	var nascido := p.has("modelo")
	match quem:
		"*": return true
		"vizinho": return not bool(p.get("rosto", false))
		"fixo": return not nascido
		"fregues": return nascido and not bool(p.get("rosto", false))
		"rosto": return bool(p.get("rosto", false))
	return quem == id


static func _pode_repetir(c: Dictionary, id: String) -> bool:
	var ultima := int(pessoa(id).get("vistas", {}).get(str(c["id"]), -999))
	if ultima < 0:
		return true
	return c.has("repete") and Jogo.dia - ultima >= int(c["repete"])


## Quantas condições batem (-1 = alguma não bate). Quanto mais, mais a fala tem a ver com o momento.
static func casa_condicoes(se: Dictionary, id: String) -> int:
	var h: Dictionary = Jogo.fixos.get(id, {})
	var p := pessoa(id) if not eh_visitante(id) else {}
	var n := 0
	for k in se:
		var v = se[k]
		var ok := true
		match k:
			"dia": ok = Jogo.dia >= int(v)
			"v": ok = vinculo(id) >= float(v)
			"deve": ok = (float(p.get("deve", 0.0)) > 0.0) == bool(v)
			"caixa": ok = Jogo.dinheiro >= float(v)
			"fiado_livre": ok = devedores().size() < int(regra("fiado_abertos_max", 4))
			"evento": ok = DiaEspecial.tipo() == str(v)
			"rival": ok = DiaEspecial.jogada_rival() == str(v)
			"fato": ok = houve(str(v[0]), int(v[1]))
			"fato_de": ok = houve(str(v[1]), int(v[2]), str(v[0]))
			"nota_max": ok = h.has("ultima_nota") and float(h["ultima_nota"]) <= float(v)
			"sumiu": ok = h.has("antes") and Jogo.dia - int(h["antes"]) >= int(v)
			"preco_min": ok = Jogo.preco_mult >= float(v)
			"preco_max": ok = Jogo.preco_mult <= float(v)
			"fama": ok = fama() == str(v)
			_: ok = false
		if not ok:
			return -1
		n += 2 if k in ["nota_max", "fato_de", "fato", "sumiu"] else 1
	return n


## O que ele fala ao chegar, conforme o que aconteceu. "" = a fala de sempre dele.
static func saudacao(id: String, rng: RandomNumberGenerator) -> String:
	var ditas: Dictionary = estado().get("ditas", {})
	var melhor := 0
	var opcoes: Array = []
	for s in Dados.bairro.get("saudacoes", []):
		if not s.has("texto") or not _serve_pra("vizinho" if str(s["quem"]) == "*" else str(s["quem"]), id):
			continue
		if Jogo.dia - int(ditas.get(str(s["texto"]).md5_text().left(8), -99)) < 6:
			continue
		var n := casa_condicoes(s.get("se", {}), id)
		if n <= 0:
			continue
		n = n * 2 + (1 if str(s["quem"]) == id else 0)  # empate: a fala própria dele ganha
		if n > melhor:
			melhor = n
			opcoes = []
		if n == melhor:
			opcoes.append(str(s["texto"]))
	if opcoes.is_empty():
		return ""
	var fala: String = opcoes[rng.randi() % opcoes.size()]
	ditas[fala.md5_text().left(8)] = Jogo.dia
	estado()["ditas"] = ditas
	return fala


## Troca {valor}, {deve}, {visitas}, {amigo}... numa fala.
static func preencher(texto: String, id: String) -> String:
	return texto.format({"nome": nome(id), "deve": Dados.reais(float(estado()["pessoas"].get(id, {}).get("deve", 0.0))),
		"visitas": int(Jogo.fixos.get(id, {}).get("visitas", 0)) + 1, "amigo": _nome_amigo(id)})


static func amigos(id: String) -> Array:
	return Dados.bairro.get("amigos", {}).get(id, [])


static func _nome_amigo(id: String) -> String:
	var l := amigos(id)
	return nome(str(l[0])) if not l.is_empty() else Dados.t("bairro_pessoal_trabalho")


## O cartão pronto pra mostrar: {id, chamado, fala, opcoes: [{t, r, ef, ...}], padrao, sem_pedido, especial}.
static func montar_conversa(causo_id: String, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var c := causo(causo_id)
	if c.is_empty():
		return {}
	var falas: Array = c.get("fala", ["..."])
	var chamados: Array = Dados.bairro.get("chamados", ["..."])
	var ops: Array = []
	for o in c.get("opcoes", []):
		var op: Dictionary = (o as Dictionary).duplicate(true)
		op["t"] = preencher(str(op["t"]), id)
		op["r"] = preencher(str(op["r"]), id)
		ops.append(op)
	if str(c.get("especial", "")) == "apelido":
		for a in apelidos(id, rng):
			ops.append({"t": str(a), "r": Dados.t("conversa_batizou", {"nome": a}), "ef": {"apelido": a, "v": 1, "coracao": 1}})
	var h := hoje()
	h["conversas"] = int(h["conversas"]) + 1
	return {"id": causo_id, "chamado": "%s: %s" % [nome(id), chamados[rng.randi() % chamados.size()]],
		"fala": preencher(str(falas[rng.randi() % falas.size()]), id), "opcoes": ops, "padrao": int(c.get("padrao", 0)),
		"sem_pedido": bool(c.get("sem_pedido", false)), "especial": str(c.get("especial", ""))}


## "O de sempre, chefia!": acertar qual é vale gorjeta; errar não custa nada.
static func conversa_sempre(id: String, p: Pedido, receitas: Array, rng: RandomNumberGenerator) -> Dictionary:
	var ops := opcoes_sempre(p, receitas, rng)
	if ops.size() < 3:
		return {}
	var falas: Array = Dados.bairro.get("sempre", ["..."])
	var certo: Array = Dados.bairro.get("sempre_certo", ["..."])
	var errado: Array = Dados.bairro.get("sempre_errado", ["..."])
	var padrao := 0
	for i in ops.size():
		if bool(ops[i]["certo"]):
			padrao = i
			ops[i]["r"] = str(certo[rng.randi() % certo.size()])
			ops[i]["ef"] = {"sempre": true, "v": 0.5}
		else:
			ops[i]["r"] = str(errado[rng.randi() % errado.size()]).format({"certo": p.resumo()})
			ops[i]["ef"] = {}
	hoje()["sempre"] = int(hoje()["sempre"]) + 1
	var fala := str(falas[rng.randi() % falas.size()])
	return {"id": "_sempre", "chamado": "%s: %s" % [nome(id), fala], "fala": fala, "opcoes": ops, "padrao": padrao, "dica": true}


## O pedido não vai sair: o dono vai até lá e fala alguma coisa. É a saída pro dia nunca ficar preso.
static func conversa_satisfacao(c: Cliente) -> Dictionary:
	var ops: Array = []
	if not c._ja_acalmou and Jogo.fase == "aberta":
		ops.append({"t": Dados.t("satisfacao_saindo"), "r": Dados.t("satisfacao_saindo_r"), "ef": {"acalma": true}, "fica": true})
	ops.append({"t": Dados.t("satisfacao_acabou"), "r": Dados.t("satisfacao_acabou_r"), "ef": {}, "vai_embora": "acabou"})
	if not c.fixo.is_empty() and not bool(c.fixo.get("visitante", false)):
		ops.append({"t": Dados.t("satisfacao_amanha"), "r": Dados.t("satisfacao_amanha_r"), "ef": {"cortesia_amanha": true, "coracao": 1}, "vai_embora": "amanha"})
	return {"id": "_satisfacao", "chamado": "", "fala": Dados.t("satisfacao_fala_%d" % (randi() % 3), {"pedido": c.pedido.resumo()}), "opcoes": ops, "padrao": 0}


# --- O que cada escolha faz ------------------------------------------------------------------------

## Aplica os efeitos de uma opção. Devolve as linhas curtas pra mostrar no cartão ("Anotado no caderninho").
static func aplicar(ef: Dictionary, id: String, causo_id: String, loja: Node = null, cliente: Cliente = null) -> Array:
	var linhas: Array = []
	if id == "":
		return linhas if not ef.get("acalma", false) else _acalmar(cliente, linhas)
	if not eh_visitante(id) and not causo_id.begins_with("_"):
		var vistas: Dictionary = pessoa(id).get("vistas", {})
		vistas[causo_id] = Jogo.dia
		pessoa(id)["vistas"] = vistas
	if ef.get("sempre", false) and cliente != null:
		cliente.pedido.capricho *= float(regra("sempre_gorjeta", 1.3))
		cliente.devolver_coracoes(1.0)
		linhas.append(Dados.t("conversa_sempre_certo"))
	if ef.get("acalma", false) and cliente != null:
		cliente._ja_acalmou = true
		cliente.devolver_coracoes(1.0)
	if ef.get("cortesia_amanha", false):
		agendar(1, {"quem": id, "tipo": "visita", "cortesia": true})
		linhas.append(Dados.t("conversa_cortesia_amanha"))
	if ef.has("coracao"):
		estado()["gentileza"] = float(estado().get("gentileza", 0.0)) + float(ef["coracao"])
	if ef.has("v"):
		mudar_vinculo(id, float(ef["v"]))
		if float(ef["v"]) > 0.0 and not eh_visitante(id):
			linhas.append(Dados.t("conversa_gostou", {"nome": nome(id)}))
		elif float(ef["v"]) < 0.0:
			linhas.append(Dados.t("conversa_sentiu", {"nome": nome(id)}))
	for outro in ef.get("v_de", {}):
		mudar_vinculo(str(outro), float(ef["v_de"][outro]))
	if ef.has("amigo"):
		for a in amigos(id):
			mudar_vinculo(str(a), float(ef["amigo"]))
	if ef.has("palavra"):
		pessoa(id)["palavra"] = clampf(float(pessoa(id).get("palavra", 70)) + float(ef["palavra"]), 0.0, 100.0)
	if ef.has("fato"):
		fato(str(ef["fato"]), id)
	if ef.has("fiado") and cliente != null:
		cliente.pedido.fiado = str(ef["fiado"])
		if str(ef["fiado"]) == "casa":
			hoje()["cortesias"] = int(hoje().get("cortesias", 0)) + 1
		linhas.append(Dados.t("conversa_" + str(ef["fiado"])))
	if ef.has("din"):
		var v := float(ef["din"])
		if v >= 0.0:
			Jogo.receber(v, "bairro")
			Visuais.tocar("caixa_registradora")
			linhas.append("+ R$ " + Dados.reais(v))
		elif Jogo.gastar(-v, "compras"):
			linhas.append("− R$ " + Dados.reais(-v))
	if ef.has("rep"):
		Jogo.penalizar_reputacao(-float(ef["rep"]))
	if ef.has("xp"):
		Jogo.ganhar_xp(int(ef["xp"]))
		linhas.append("+%d XP" % int(ef["xp"]))
	if ef.has("salao") and loja != null:
		for c in loja.clientes:
			if is_instance_valid(c):
				c.paciencia = minf(c.paciencia + float(ef["salao"]), c.paciencia_max)
		linhas.append(Dados.t("conversa_salao"))
	for ing in ef.get("estoque", {}):
		Jogo.estoque_reserva[ing] = maxi(int(Jogo.estoque_reserva.get(ing, 0)) + int(ef["estoque"][ing]), 0)
		Eventos.estoque_mudou.emit()
		linhas.append(Dados.t("conversa_estoque", {"n": "%+d" % int(ef["estoque"][ing]), "ing": Dados.nome_ingrediente(ing)}))
	if ef.has("presente"):
		presentear(str(ef["presente"]), id, loja)
		linhas.append(Dados.t("conversa_presente"))
	if ef.has("mural"):
		lembranca(str(ef["mural"]), {"nome": nome(id)})
		linhas.append(Dados.t("conversa_mural"))
	if ef.has("boato"):
		var b: Dictionary = ef["boato"]
		boato(str(b["t"]), float(b.get("mov", 0.0)), float(b.get("pac", 0.0)), int(b.get("dias", 1)))
		linhas.append(Dados.t("conversa_boato"))
	if ef.has("amanha"):
		var am: Dictionary = ef["amanha"]
		boato(str(am["t"]), float(am.get("mov", 0.0)), 0.0, 1, 1)
		linhas.append(Dados.t("conversa_amanha"))
	if ef.get("boato_fim", false):
		(estado()["fatos"] as Array).assign((estado()["fatos"] as Array).filter(func(f): return str(f["tipo"]) != "queimou"))
	if ef.get("limpeza", false) and loja != null:
		var pia_suja: int = loja.pia.suja if loja.pia != null and is_instance_valid(loja.pia) else 0
		if loja.quantidade_sujeira() + pia_suja == 0:
			boato(Dados.t("boato_limpeza_boa"), 0.12, 0.05, 2)
			linhas.append(Dados.t("conversa_limpeza_boa"))
			if DiaEspecial.jogada_rival() == "boato":
				Jogo.rival["jogada"] = "normal"
		else:
			boato(Dados.t("boato_limpeza_ruim"), -0.1, 0.0, 1)
			linhas.append(Dados.t("conversa_limpeza_ruim"))
	if ef.has("honra"):
		estado()["honra"] = clampf(float(estado().get("honra", 0.0)) + float(ef["honra"]), -5.0, 5.0)
	if ef.get("anula_rival", false) and DiaEspecial.jogada_rival() == "boato":
		Jogo.rival["jogada"] = "normal"
	if ef.has("anula_rival_dias"):
		estado()["tregua"] = Jogo.dia + int(ef["anula_rival_dias"])
		linhas.append(Dados.t("conversa_tregua", {"n": int(ef["anula_rival_dias"])}))
	if ef.get("fiscal_amanha", false):
		estado()["fiscal_dia"] = Jogo.dia + 1
		linhas.append(Dados.t("conversa_fiscal"))
	if ef.get("traz_amigo", false):
		var l := amigos(id)
		if l.is_empty():
			boato(Dados.t("boato_indicacao", {"nome": nome(id)}), 0.1, 0.0, 2)
		elif not marcado(str(l[0])):
			mudar_vinculo(str(l[0]), 1.0)
			agendar(1, {"quem": str(l[0]), "tipo": "visita", "por": id})
	_efeitos_da_divida(ef, id, loja, cliente, linhas)
	if ef.has("apelido"):
		batizar(id, str(ef["apelido"]))
		linhas.append(Dados.t("conversa_apelido", {"nome": nome(id)}))
	if ef.has("agenda"):
		var ag: Dictionary = ef["agenda"]
		var dias: Array = ag["dias"]
		var em := randi_range(int(dias[0]), int(dias[1]))
		if ag.get("vinganca", false):
			boato(Dados.t("boato_vinganca"), -0.08, -0.05, 1, em)
		else:
			agendar(em, {"quem": str(causo(str(ag["causo"])).get("quem", id)) if causo(str(ag["causo"])).get("quem", "") in Dados.bairro.get("amigos", {}) \
				else id, "tipo": "causo", "causo": str(ag["causo"])})
			linhas.append(Dados.t("conversa_lembra", {"nome": nome(id)}))
	return linhas


static func _acalmar(cliente: Cliente, linhas: Array) -> Array:
	if cliente != null:
		cliente._ja_acalmou = true
		cliente.devolver_coracoes(1.0)
	return linhas


## Presente de alguém: vira móvel de verdade, numa caixa na calçada.
static func presentear(peca: String, id: String, loja: Node = null) -> void:
	Jogo.encomendas.append(peca)
	var de: Dictionary = estado().get("presentes", {})
	de[peca] = nome(id)
	estado()["presentes"] = de
	anotar(id, Dados.t("fato_presente", {"peca": Dados.t("peca_" + peca) if Dados.textos.has("peca_" + peca) else str(Dados.peca(peca).get("nome", peca))}))
	if loja != null and loja.entregas != null:
		loja.entregas.deixar_presente(peca)


# --- Caderninho do fiado ----------------------------------------------------------------------------

static func devedores() -> Array:
	var l: Array = []
	for id in estado()["pessoas"]:
		if float(estado()["pessoas"][id].get("deve", 0.0)) > 0.0:
			l.append(id)
	return l


static func total_na_rua() -> float:
	var t := 0.0
	for id in devedores():
		t += float(pessoa(id)["deve"])
	return t


## O lanche foi entregue e a pessoa não vai pagar agora: vai pra página dela ou fica por conta da casa.
## Chamado por Cliente.receber_lanche. Zera o pagamento (não sai dinheiro na mesa).
static func fechar_conta(c: Cliente) -> void:
	var valor := float(c.pagamento.get("valor", 0.0))
	var id := str(c.fixo.get("id", ""))
	c.pagamento["valor"] = 0.0
	c.pagamento["gorjeta"] = 0.0
	if valor <= 0.0 or id == "":
		return
	if c.pedido.fiado == "casa":
		anotar(id, Dados.t("fato_casa", {"valor": Dados.reais(valor)}))
		Jogo.registro["cortesia"] = float(Jogo.registro.get("cortesia", 0.0)) + valor
		Jogo.contar("cortesias")
		return
	pendurar(id, valor)
	Eventos.avisar(Dados.t("aviso_fiado", {"nome": nome(id), "valor": Dados.reais(valor)}))


static func pendurar(id: String, valor: float) -> void:
	var p := pessoa(id)
	var teto := float(regra("fiado_teto", 60.0))
	p["deve"] = minf(float(p.get("deve", 0.0)) + valor, teto)
	p["desde"] = Jogo.dia
	Jogo.registro["fiado"] = float(Jogo.registro.get("fiado", 0.0)) + valor
	anotar(id, Dados.t("fato_fiado", {"valor": Dados.reais(valor)}))
	var dias: Array = regra("fiado_dias", [2, 4])
	if not marcado(id, "acerto"):
		agendar(randi_range(int(dias[0]), int(dias[1])), {"quem": id, "tipo": "acerto"})
	Visuais.tocar("anotar")


## Chance (0 a 100) de essa pessoa pagar no dia marcado.
static func chance_de_pagar(id: String) -> float:
	var c := float(pessoa(id).get("palavra", 70)) + float(regra("fiado_bonus_vinculo", 3)) * vinculo(id)
	if float(Jogo.fixos.get(id, {}).get("ultima_nota", 3.0)) >= 4.0:
		c += float(regra("fiado_bonus_nota", 10))
	return clampf(c, 5.0, 100.0)


static func quitar(id: String, texto := "") -> float:
	var p := pessoa(id)
	var valor := float(p.get("deve", 0.0))
	p["deve"] = 0.0
	p["falhas"] = 0
	estado()["agenda"] = (estado()["agenda"] as Array).filter(func(a): return not (str(a["quem"]) == id and str(a["tipo"]) == "acerto"))
	if texto != "":
		anotar(id, texto)
	return valor


static func _efeitos_da_divida(ef: Dictionary, id: String, loja: Node, cliente: Cliente, linhas: Array) -> void:
	if ef.get("adia", false):
		var dias: Array = regra("fiado_dias", [2, 4])
		agendar(randi_range(int(dias[0]), int(dias[1])), {"quem": id, "tipo": "acerto"})
	if ef.get("perdoa", false):
		var v := quitar(id, Dados.t("fato_perdoou"))
		linhas.append(Dados.t("conversa_perdoou", {"valor": Dados.reais(v)}))
	var paga := 0.0
	if ef.get("cobra", false):
		paga = quitar(id, Dados.t("fato_cobrou"))
	if ef.has("paga_extra"):
		paga = snappedf(quitar(id, Dados.t("fato_voltou")) * float(ef["paga_extra"]), 0.5)
	if paga > 0.0:
		_pagar_no_balcao(paga, loja, cliente)
		linhas.append(Dados.t("conversa_pagou", {"valor": Dados.reais(paga)}))
		Jogo.contar("fiado_pago")


static func _pagar_no_balcao(valor: float, loja: Node, cliente: Cliente) -> void:
	if loja != null and cliente != null and is_instance_valid(cliente) and cliente.is_inside_tree():
		loja.deixar_dinheiro(cliente.global_position, valor, 0.0)
	else:
		Jogo.receber(valor, "bairro")


## O dia do acerto chegou (na virada): paga, enrola ou some. Fica decidido o que vai acontecer hoje.
static func _resolver_acerto(a: Dictionary, rng: RandomNumberGenerator) -> void:
	var id := str(a["quem"])
	var p := pessoa(id)
	if float(p.get("deve", 0.0)) <= 0.0:
		return
	var agenda: Array = estado()["agenda"]
	if rng.randf() * 100.0 < chance_de_pagar(id):
		agenda.append({"dia": Jogo.dia, "quem": id, "tipo": "pagar",
			"coisa": rng.randf() < float(regra("fiado_em_coisa", 0.22)) and str(id) != "gabi"})
		return
	p["falhas"] = int(p.get("falhas", 0)) + 1
	if int(p["falhas"]) == 1 or rng.randf() < 0.4:
		agenda.append({"dia": Jogo.dia, "quem": id, "tipo": "causo", "causo": "acerto_adia"})
		return
	# ficou com vergonha: some uns dias e volta com história
	var s: Array = regra("sumico_dias", [3, 5])
	var fora := rng.randi_range(int(s[0]), int(s[1]))
	p["sumido"] = Jogo.dia + fora
	anotar(id, Dados.t("fato_sumiu"))
	agenda.append({"dia": Jogo.dia + fora, "quem": id, "tipo": "causo", "causo": "acerto_sumido"})


## Chegou pra acertar a conta ou trazer presente: resolve quando o pedido dele é anotado. Devolve a fala.
static func cumprir(item: Dictionary, loja: Node, cliente: Cliente) -> String:
	var id := str(item.get("quem", ""))
	if bool(item.get("cortesia", false)) and cliente != null:
		cliente.pedido.fiado = "casa"  # ontem não deu, hoje é por conta da casa
		return Dados.t("fala_cortesia")
	match str(item.get("tipo", "")):
		"pagar":
			var coisa := bool(item.get("coisa", false))
			var valor := quitar(id, Dados.t("fato_pagou_coisa" if coisa else "fato_pagou"))
			if valor <= 0.0:
				return ""
			mudar_vinculo(id, 0.5)
			Jogo.contar("fiado_pago")
			if coisa:
				var ings: Array = ["tomate", "alface", "ovo", "cebola", "queijo"].filter(func(i): return Jogo.liberados.has(i))
				var ing: String = ings[randi() % ings.size()] if not ings.is_empty() else "queijo"
				var n := maxi(1, int(ceil(valor / maxf(float(Dados.produtos.get(ing, {}).get("custo_caixa", 20)), 1.0))))
				Jogo.estoque_reserva[ing] = int(Jogo.estoque_reserva.get(ing, 0)) + n
				Eventos.estoque_mudou.emit()
				Eventos.avisar(Dados.t("aviso_pagou_coisa", {"nome": nome(id), "n": n, "ing": Dados.nome_ingrediente(ing).to_lower()}), "bom")
				return Dados.t("fala_pagou_coisa", {"ing": Dados.nome_ingrediente(ing).to_lower()})
			_pagar_no_balcao(valor, loja, cliente)
			Eventos.avisar_retrato(Dados.t("aviso_pagou", {"nome": nome(id), "valor": Dados.reais(valor)}), retrato(id))
			return Dados.t("fala_pagou")
		"presente":
			var pr: Dictionary = Dados.bairro.get("presentes", {})
			var d: Dictionary = pr.get(id, pr.get("fregues", {}))
			presentear(str(d.get("peca", "planta_mesa")), id, loja)
			Eventos.avisar_retrato(Dados.t("aviso_presente", {"nome": nome(id)}), retrato(id))
			return str(d.get("fala", ""))
	return ""


## Um café por conta da casa. Devolve o que a pessoa fala. Quem ganha três visitas seguidas fica mimado (e cobra).
static func cafezinho(c: Cliente) -> String:
	estado()["gentileza"] = float(estado().get("gentileza", 0.0)) + 0.5
	Jogo.contar("cafezinhos")
	var id := str(c.fixo.get("id", ""))
	if id != "" and not eh_visitante(id):
		var p := pessoa(id)
		p["cafes"] = int(p.get("cafes", 0)) + 1
		p["palavra"] = clampf(float(p.get("palavra", 70)) + 5.0, 0.0, 100.0)
		mudar_vinculo(id, 0.5)
		if int(p["cafes"]) == int(regra("cafezinho_mima", 3)):
			anotar(id, Dados.t("fato_mimado"))
	var falas: Array = Dados.bairro.get("cafezinho", ["..."])
	return str(falas[dado().randi() % falas.size()])


## Já acostumado com o cafezinho e hoje não veio nenhum? Reclama de brincadeira, e o costume acaba.
static func sentiu_falta_do_cafe(c: Cliente) -> String:
	var id := str(c.fixo.get("id", ""))
	if id == "" or eh_visitante(id) or c.ganhou_cafe or int(pessoa(id).get("cafes", 0)) < int(regra("cafezinho_mima", 3)):
		return ""
	pessoa(id)["cafes"] = 0
	return Dados.t("fala_cade_o_cafe")


# --- O de sempre -----------------------------------------------------------------------------------------

## O lanche que virou "o de sempre" dessa pessoa (o último que ela adorou), se a loja ainda faz. {} = não tem.
static func costume(id: String, receitas: Array, bebidas: Array) -> Dictionary:
	var c: Dictionary = estado()["pessoas"].get(id, {}).get("pedido", {})
	if c.is_empty() or not receitas.has(str(c.get("receita", ""))):
		return {}
	if str(c.get("bebida", "")) != "" and not bebidas.has(str(c["bebida"])):
		return {}
	return c


## Põe o costume no pedido (mesma receita, "sem", fritas e bebida).
static func pedir_costume(p: Pedido, c: Dictionary, com_fritas: bool) -> void:
	p.receita = str(c["receita"])
	p.sem = (c.get("sem", []) as Array).duplicate()
	p.fritas = bool(c.get("fritas", false)) and com_fritas
	p.bebida = str(c.get("bebida", ""))
	p.extra = ""


## Hoje ele vai dizer só "o de sempre"? (quem já veio algumas vezes, com o lanche de costume)
static func vai_de_sempre(id: String, rng: RandomNumberGenerator) -> bool:
	return int(hoje()["sempre"]) < int(regra("sempre_por_dia", 2)) \
		and int(Jogo.fixos.get(id, {}).get("visitas", 0)) >= int(regra("sempre_visitas", 2)) \
		and rng.randf() < float(regra("chance_sempre", 0.5))


## As 3 opções do "o de sempre": a certa e duas parecidas, embaralhadas. [{t, certo}]
static func opcoes_sempre(p: Pedido, receitas: Array, rng: RandomNumberGenerator) -> Array:
	var textos: Array = [p.resumo()]
	var ops: Array = [{"t": p.resumo(), "certo": true}]
	var ing: Array = (Dados.ramo(Jogo.ramo)["cardapio"][p.receita]["ingredientes"] as Array).filter(
		func(i): return not (Dados.ramo(Jogo.ramo).get("ingredientes_fixos", []) as Array).has(i) and not p.sem.has(i))
	for tentativa in 40:
		if ops.size() >= 3:
			break
		var q := Pedido.new()
		q.receita = p.receita
		q.sem = p.sem.duplicate()
		q.fritas = p.fritas
		q.bebida = p.bebida
		if (rng.randf() < 0.5 or receitas.size() < 2) and not ing.is_empty():
			q.sem = [] if not q.sem.is_empty() and rng.randf() < 0.5 else [ing[rng.randi() % ing.size()]]
		elif not receitas.is_empty():
			q.receita = str(receitas[rng.randi() % receitas.size()])
			var tem: Array = Dados.ramo(Jogo.ramo)["cardapio"].get(q.receita, {}).get("ingredientes", [])
			q.sem = q.sem.filter(func(i): return tem.has(i))
		if not textos.has(q.resumo()):
			textos.append(q.resumo())
			ops.append({"t": q.resumo(), "certo": false})
	for i in range(ops.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var troca = ops[i]
		ops[i] = ops[j]
		ops[j] = troca
	return ops


# --- Freguês que nasce no jogo ------------------------------------------------------------------------------

static func modelos_em_uso() -> Array:
	var l: Array = []
	for f in ClientesFixos.lista():
		l.append(str(f.get("modelo", "")))
	for id in estado()["pessoas"]:
		if estado()["pessoas"][id].has("modelo"):
			l.append(str(estado()["pessoas"][id]["modelo"]))
	return l


## Depois de atender um cliente comum: às vezes ele fica na memória e volta amanhã. Devolve a fala, ou "".
static func talvez_lembrar(c: Cliente, nota: float, pistas: Array, rng: RandomNumberGenerator) -> String:
	if Jogo.demo == false and Jogo.dia < 1:
		return ""
	var rostos := 0
	var nomes := 0
	for id in estado()["pessoas"]:
		var p: Dictionary = estado()["pessoas"][id]
		if p.has("modelo"):
			if bool(p.get("rosto", false)):
				rostos += 1
			else:
				nomes += 1
	if rostos >= int(regra("max_rostos", 3)) or rostos + nomes >= int(regra("max_fregueses", 10)):
		return ""
	if modelos_em_uso().has(c._modelo_id):
		return ""
	var gostou := nota >= 4.0
	var bravo := nota < 2.5
	var primeiro := rostos + nomes == 0 and int(Jogo.registro.get("atendidos", 0)) >= 3  # o primeiro não demora
	var chance := float(regra("chance_lembrar_cafe", 0.6)) if c.ganhou_cafe else float(regra("chance_lembrar", 0.22))
	if gostou and not primeiro and rng.randf() > chance:
		return ""
	if bravo and rng.randf() > float(regra("chance_segunda_chance", 0.4)):
		return ""
	if not gostou and not bravo:
		return ""
	var id := "fr_%d" % (int(estado().get("proximo_id", 0)) + 1)
	estado()["proximo_id"] = int(estado().get("proximo_id", 0)) + 1
	estado()["pessoas"][id] = {"vinculo": 1.0 if gostou else 0.0, "palavra": float(rng.randi_range(35, 95)), "deve": 0.0,
		"modelo": c._modelo_id, "tipo": c.tipo, "rosto": true, "pistas": pistas,
		"pedido": guardar_pedido(c.pedido) if gostou else {}}
	Jogo.fixos[id] = {"visitas": 1, "dia": Jogo.dia, "ultima_nota": nota}
	anotar(id, Dados.t("fato_primeira" if gostou else "fato_primeira_ruim", {"receita": c.pedido.resumo()}))
	if bravo:
		agendar(rng.randi_range(2, 3), {"quem": id, "tipo": "causo", "causo": "segunda_chance"})
	else:
		agendar(rng.randi_range(1, 2), {"quem": id, "tipo": "visita"})
	var falas: Array = Dados.bairro.get("fala_volta" if gostou else "fala_juro", ["..."])
	return str(falas[rng.randi() % falas.size()])


static func guardar_pedido(p: Pedido) -> Dictionary:
	return {"receita": p.receita, "sem": p.sem.duplicate(), "fritas": p.fritas, "bebida": p.bebida}


## O que aconteceu na visita, pra virar apelido depois.
static func pistas(c: Cliente, lanche: Dictionary, nota_espera: float) -> Array:
	var l: Array = []
	for ing in c.pedido.sem:
		l.append("sem:" + str(ing))
	for ponto in lanche.get("pontos_carne", []):
		if str(ponto) == "queimado":
			l.append("queimou")
	if DiaEspecial.tipo() == "chuva":
		l.append("chuva")
	if DiaEspecial.receita_festival() == c.pedido.receita:
		l.append("festival")
	if int(Jogo.registro.get("atendidos", 0)) <= 1:
		l.append("primeiro")
	if Jogo.fase == "fechando":
		l.append("ultimo")
	if nota_espera < 1.0:
		l.append("demorou")
	if c.tipo != "normal":
		l.append(c.tipo)
	if c.pedido.combo():
		l.append("combo")
	elif c.pedido.fritas:
		l.append("fritas")
	if c.pedido.bebida in ["milkshake", "cafe"]:
		l.append(c.pedido.bebida)
	l.append("receita:" + c.pedido.receita)
	return l


## 3 apelidos tirados do que aconteceu com a pessoa (completa com os gerais). Sem repetir quem já existe.
static func apelidos(id: String, rng: RandomNumberGenerator) -> Array:
	var d: Dictionary = Dados.bairro.get("apelidos", {})
	var ja: Array = []
	for outro in estado()["pessoas"]:
		ja.append(str(estado()["pessoas"][outro].get("nome", "")))
	var saida: Array = []
	for pista in pessoa(id).get("pistas", []):
		var partes := str(pista).split(":")
		var nomes: Array = []
		if partes[0] == "sem":
			nomes = [str(d.get("sem", "Sem-{ing}")).format({"ing": Dados.nome_ingrediente(partes[1])})]
		elif partes[0] == "receita":
			nomes = d.get("receita", {}).get("pizza" if partes[1].begins_with("pizza") else partes[1], [])
		else:
			nomes = d.get(partes[0], [])
		nomes = nomes.filter(func(n): return not ja.has(n) and not saida.has(n))
		if not nomes.is_empty() and saida.size() < 2:
			saida.append(str(nomes[rng.randi() % nomes.size()]))
	var gerais: Array = (d.get("geral", []) as Array).filter(func(n): return not ja.has(n) and not saida.has(n))
	while saida.size() < 3 and not gerais.is_empty():
		var i := rng.randi() % gerais.size()
		saida.append(str(gerais[i]))
		gerais.remove_at(i)
	var n := 2
	while saida.size() < 3:  # a rua inteira já tem apelido: vem o Campeão 2
		if not ja.has("Campeão %d" % n):
			saida.append("Campeão %d" % n)
		n += 1
	return saida


static func batizar(id: String, apelido: String) -> void:
	var p := pessoa(id)
	apelido = apelido.strip_edges().left(18)
	p["nome"] = apelido if apelido != "" else "Campeão"
	p["rosto"] = false
	anotar(id, Dados.t("fato_apelido", {"nome": p["nome"]}))
	if not estado().has("ja_batizou"):
		estado()["ja_batizou"] = true
		lembranca("primeiro_apelido", {"nome": p["nome"]})
	Jogo.contar("apelidos")


## Atendeu um conhecido: vínculo, costume e o próximo passo de quem ainda não tem nome.
static func atendeu(id: String, nota: float, p: Pedido) -> void:
	if eh_visitante(id):
		return
	if nota >= 4.0:
		mudar_vinculo(id, 0.5)
		pessoa(id)["pedido"] = guardar_pedido(p)  # acertou: vira "o de sempre"
	elif nota < 2.5:
		mudar_vinculo(id, -1.0)
		anotar(id, Dados.t("fato_ruim", {"receita": p.resumo()}))
	if bool(pessoa(id).get("rosto", false)) and not marcado(id):
		if nota >= 3.0:
			agendar(1, {"quem": id, "tipo": "causo", "causo": "apelido"})
		else:
			estado()["pessoas"].erase(id)  # desistiu da gente
			Jogo.fixos.erase(id)


# --- O que a rua diz: boatos e fama ----------------------------------------------------------------------------

## mov: + traz gente, - afasta. pac: + acalma, - irrita. comeca_em: 0 = já vale hoje.
static func boato(texto: String, mov: float, pac := 0.0, dias := 1, comeca_em := 0) -> void:
	var l: Array = estado()["boatos"]
	l.append({"t": texto, "mov": mov, "pac": pac, "de": Jogo.dia + comeca_em, "ate": Jogo.dia + comeca_em + dias - (0 if comeca_em == 0 else 1)})


static func boatos_de(dia: int) -> Array:
	return (estado()["boatos"] as Array).filter(func(b): return int(b["de"]) <= dia and int(b["ate"]) >= dia)


static func movimento() -> float:
	var m := 0.0
	for b in boatos_de(Jogo.dia):
		m += float(b.get("mov", 0.0))
	var teto := float(regra("mov_max", 0.2))
	return clampf(m, -teto, teto * 1.6)


## Intervalo entre clientes × isto (boato bom e casa do povo trazem mais gente).
static func mult_intervalo() -> float:
	return float(dados_fama().get("intervalo", 1.0)) / (1.0 + movimento())


static func mult_paciencia_rua() -> float:
	var p := 0.0
	for b in boatos_de(Jogo.dia):
		p += float(b.get("pac", 0.0))
	return clampf(1.0 + p, 0.8, 1.2) * float(dados_fama().get("paciencia", 1.0))


## Preço amigo faz a pessoa levar mais coisa: chance de pedir fritas, bebida e extra.
static func mult_leva() -> float:
	return float(dados_fama().get("leva", 1.0)) * float(Lousa.carta().get("leva", 1.0))


## Quanto acima do preço que a reputação sustenta está o cardápio (0 = justo). Casa famosa pode cobrar mais.
static func caro() -> float:
	return maxf(Jogo.preco_mult * Lousa.mult_preco() - preco_justo(), 0.0)


static func preco_justo() -> float:
	var r: Dictionary = regra("preco", {})
	return float(r.get("base", 0.95)) + float(r.get("por_estrela", 0.05)) * Jogo.reputacao


## O título da casa ("" enquanto a rua não formou opinião).
static func fama() -> String:
	return str(estado().get("titulo", ""))


static func dados_fama() -> Dictionary:
	return Dados.bairro.get("fama", {}).get(fama(), {}) if fama() != "" else {}


## Peso de cada tipo de cliente no sorteio, com a fama e a lousa de hoje.
static func peso_tipo(tipo: String) -> float:
	return float(dados_fama().get("pesos", {}).get(tipo, 1.0)) * float(Lousa.carta().get("pesos", {}).get(tipo, 1.0))


## Nota (0 a 100) do dia em cada jeito de ser conhecido.
static func pontos_do_dia(registro: Dictionary) -> Dictionary:
	var clientes: Array = registro.get("clientes", [])
	var pressa := 0.0
	var capricho := 0.0
	for c in clientes:
		pressa += float(c.get("folga", 0.5)) / clientes.size()
		var et: Dictionary = c.get("etapas", {})
		capricho += (float(et.get("ponto", 3.0)) + float(et.get("montagem", 3.0))) / 10.0 / clientes.size()
	var s := {"rapida": 0.0, "caprichada": 0.0,
		"coracao": minf(float(estado().get("gentileza", 0.0)) * 22.0, 100.0),
		"barata": clampf((1.0 - Jogo.preco_mult * Lousa.mult_preco()) / 0.25, 0.0, 1.0) * 90.0}
	if clientes.size() >= 3:
		s["rapida"] = clampf((pressa - 0.55) / 0.35, 0.0, 1.0) * 70.0
		s["caprichada"] = clampf((capricho - 0.8) / 0.2, 0.0, 1.0) * 70.0
	# o que você escreveu na lousa também conta: a rua lê
	var eixo: String = {"rush": "rapida", "capricho": "caprichada", "papo": "coracao", "amigo": "barata"}.get(str(Lousa.carta().get("id", "")), "")
	if eixo != "":
		s[eixo] = minf(float(s[eixo]) + 30.0, 100.0)
	return s


## Fim do dia: guarda o que a rua viu e puxa a fama um pouco. Chamado antes de `dia += 1`.
static func fechar_dia(registro: Dictionary) -> void:
	if int(registro.get("queimados", 0)) > 0:
		fato("queimou")
	var f: Dictionary = estado()["fama"]
	var m := float(regra("fama_memoria", 0.75))
	var hoje_f := pontos_do_dia(registro)
	for k in hoje_f:
		f[k] = snappedf(float(f.get(k, 0.0)) * m + float(hoje_f[k]) * (1.0 - m), 0.1)
	estado()["gentileza"] = 0.0
	var atual := fama()
	var melhor := atual
	# trocar de fama pede folga: o título não fica pulando
	var bater := float(f.get(atual, 0.0)) + 6.0 if atual != "" else float(regra("fama_minima", 45.0))
	for k in f:
		if k != atual and float(f[k]) >= bater and float(f[k]) >= float(regra("fama_minima", 45.0)):
			melhor = k
			bater = float(f[k])
	if atual != "" and melhor == atual and float(f.get(atual, 0.0)) < float(regra("fama_minima", 45.0)) - 10.0:
		melhor = ""
	if melhor != atual:
		estado()["titulo"] = melhor
		if melhor != "":
			estado()["titulo_novo"] = true


## Começo do dia (já com o dia novo): quem vence o fiado, quem some, e o Bigode sem pão.
static func novo_dia(rng: RandomNumberGenerator) -> void:
	var b := estado()
	b["boatos"] = (b["boatos"] as Array).filter(func(x): return int(x["ate"]) >= Jogo.dia)
	var vencidos: Array = (b["agenda"] as Array).filter(func(a): return str(a["tipo"]) == "acerto" and int(a["dia"]) <= Jogo.dia)
	b["agenda"] = (b["agenda"] as Array).filter(func(a): return not vencidos.has(a))
	for a in vencidos:
		_resolver_acerto(a, rng)
	_ninguem_esquecido(rng)
	if DiaEspecial.jogada_rival() == "promocao" and not marcado(BIGODE) and rng.randf() < 0.45 \
			and Jogo.dia - int(b.get("bigode_dia", -99)) >= 5:
		b["bigode_dia"] = Jogo.dia
		agendar(0, {"quem": BIGODE, "tipo": "causo", "causo": "bigode_pao"})


## Quem deve ou ainda não tem apelido sempre tem volta marcada, mesmo se a última visita foi interrompida.
static func _ninguem_esquecido(rng: RandomNumberGenerator) -> void:
	for id in estado()["pessoas"]:
		if marcado(id):
			continue
		if float(pessoa(id).get("deve", 0.0)) > 0.0:
			agendar(rng.randi_range(1, 2), {"quem": id, "tipo": "acerto"})
		elif bool(pessoa(id).get("rosto", false)):
			agendar(rng.randi_range(1, 2), {"quem": id, "tipo": "visita"})


## Linhas do "o que vem por aí" (lousa e caderninho): promessas e contas do dia `dia`.
static func previsao(dia: int) -> Array:
	var l: Array = []
	for a in estado()["agenda"]:
		if int(a["dia"]) > dia:
			continue
		var id := str(a["quem"])
		match str(a["tipo"]):
			"acerto", "pagar":
				l.append({"id": id, "t": Dados.t("previsao_acerto", {"nome": nome(id), "valor": Dados.reais(float(pessoa(id).get("deve", 0.0)))})})
			"visita":
				if a.has("por"):
					l.append({"id": id, "t": Dados.t("previsao_indicado", {"nome": nome(id), "por": nome(str(a["por"]))})})
				else:
					l.append({"id": id, "t": Dados.t("previsao_visita" if bool(pessoa(id).get("rosto", false)) else "previsao_visita_nome", {"nome": nome(id)})})
			"causo":
				if not id == BIGODE:
					l.append({"id": id, "t": Dados.t("previsao_causo_rosto" if bool(pessoa(id).get("rosto", false)) else "previsao_causo", {"nome": nome(id)})})
			"presente":
				l.append({"id": id, "t": Dados.t("previsao_presente", {"nome": nome(id)})})
	for b in boatos_de(dia):
		l.append({"id": "", "t": str(b["t"])})
	return l
