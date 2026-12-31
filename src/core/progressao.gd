class_name Progressao
extends RefCounted
## XP, níveis, metas e recompensas de UM estabelecimento. `Jogo.xp`, `Jogo.nivel` e `Jogo.progresso` são os da unidade em que o
## jogador está (Imperio.CAMPOS guarda e troca os das outras); a reputação é outra conta, e uma não mexe na outra.
##
## - Tudo o que dá XP passa por `ganhar(atividade)`: o valor, a categoria e o quanto pode repetir estão em data/evolucao.json.
##   Quem chama só chama quando a coisa deu resultado (o prato foi entregue, a obra foi concluída), nunca na tentativa.
## - O XP só soma. O nível sobe quando o XP chega E as metas do marco daquele nível estão feitas (`conferir`); enquanto elas não
##   saem, o XP continua entrando e, feitas as metas, sobem de uma vez os níveis que ele já pagava.
## - O que é da empresa (sistemas, terrenos, receitas, cargos) olha `nivel_rede`, o melhor nível entre as unidades: uma filial
##   começa no nível 1 dela sem esquecer o que a empresa já sabe. O que é da casa (ampliação, andares, vantagens) olha o dela.
##
## Jogo.progresso = {contas: {feito: n}, unicos: {"atividade:alvo": dia}, variedade: {id: n}, patrimonio, hoje: {dia, feitos: {atividade:
##   [vezes, xp]}, cat: {categoria: xp}, resto}, dias: [{dia, xp, cat}], historico: [{dia, id, n, xp}], total: {categoria: xp},
##   subiu: {nivel: dia}, escolhas: {nivel: id}, piso (nível que o save antigo já tinha aberto aqui)}

const VERSAO := 3  # do save: 1 (ou nada) = XP único da empresa; 2 = XP por loja, com a tabela antiga de desbloqueios

static var _de_fora: Array = []  # [ramo, nível] da casa onde o jogador está, enquanto a conta de outra roda no Jogo (Imperio._dentro)
static var _mudo := 0  # dentro de um dia simulado (Imperio._dentro): soma sem sinal na tela


static func cfg() -> Dictionary:
	return Dados.evolucao


static func num(chave: String, padrao := 0.0) -> float:
	return float(cfg().get("numeros", {}).get(chave, padrao))


static func estado() -> Dictionary:
	var p: Dictionary = Jogo.progresso
	if not p.has("contas"):
		p.merge(novo())
	return p


static func novo() -> Dictionary:
	return {"contas": {}, "unicos": {}, "variedade": {}, "patrimonio": -1.0, "hoje": {}, "dias": [], "historico": [], "total": {}, "subiu": {}, "escolhas": {}, "piso": 0}


static func nivel_max() -> int:
	return (Dados.progressao.get("niveis", [0]) as Array).size()


# --- Ganhar XP ------------------------------------------------------------------------------------

static func atividade(id: String) -> Dictionary:
	return cfg().get("atividades", {}).get(id, {})


static func categoria(id: String) -> String:
	return str(atividade(id).get("cat", "conquista"))


static func _hoje() -> Dictionary:
	var p := estado()
	var h: Dictionary = p["hoje"]
	if int(h.get("dia", -1)) != Jogo.dia:
		h = {"dia": Jogo.dia, "feitos": {}, "cat": {}, "resto": 0.0}
		p["hoje"] = h
	return h


## Já pagou esta atividade por este alvo?
static func ja_pagou(id: String, alvo: String) -> bool:
	return (estado()["unicos"] as Dictionary).has(id + ":" + alvo)


## Quanto vale fazer a coisa mais uma vez hoje (1 = inteiro).
static func rende(id: String, vezes: int) -> float:
	var cheio := int(atividade(id).get("cheio", 0))
	var queda: Array = cfg().get("queda", [1.0])
	return 1.0 if cheio <= 0 else float(queda[mini(vezes / cheio, queda.size() - 1)])


## `n` vezes a atividade. `alvo`: em quem (obrigatório nas de `unico`). `valor`: XP de cada, quando não é o da tabela.
## Devolve o XP que entrou.
static func ganhar(id: String, n := 1, alvo := "", valor := -1.0) -> int:
	var a := atividade(id)
	if a.is_empty() or n <= 0:
		if a.is_empty():
			push_error("Progressao: atividade sem ficha em evolucao.json: " + id)
		return 0
	var p := estado()
	if bool(a.get("unico", false)):
		if alvo == "" or ja_pagou(id, alvo):
			return 0
		p["unicos"][id + ":" + alvo] = Jogo.dia
		n = 1
	var cada := valor if valor >= 0.0 else float(a.get("xp", 0))
	var h := _hoje()
	var f: Array = (h["feitos"] as Dictionary).get(id, [0, 0])
	var soma := 0.0
	for k in n:
		soma += cada * rende(id, int(f[0]) + k)
	f[0] = int(f[0]) + n
	h["feitos"][id] = f
	soma += float(h["resto"])
	var xp := int(soma)
	h["resto"] = soma - xp
	f[1] = int(f[1]) + xp
	_somar(xp, str(a["cat"]), id, n)
	return xp


static func _somar(xp: int, cat: String, id: String, n := 1) -> void:
	if xp <= 0:
		return
	var p := estado()
	var h := _hoje()
	h["cat"][cat] = int((h["cat"] as Dictionary).get(cat, 0)) + xp
	p["total"][cat] = int((p["total"] as Dictionary).get(cat, 0)) + xp
	_anotar(p, id, n, xp)
	Jogo.xp += xp
	Jogo.registro["xp"] = int(Jogo.registro.get("xp", 0)) + xp
	if _mudo == 0:
		Eventos.xp_ganho.emit(xp, cat, id)
		Eventos.xp_mudou.emit(Jogo.xp, Jogo.nivel)
	conferir()


## XP avulso, fora das atividades (Jogo.ganhar_xp).
static func avulso(qtd: int) -> void:
	_somar(qtd, "conquista", "outros")


## No histórico, a mesma coisa feita no mesmo dia vira uma linha só, que volta pro topo.
static func _anotar(p: Dictionary, id: String, n: int, xp: int) -> void:
	var l: Array = p["historico"]
	for i in l.size():
		if int(l[i]["dia"]) != Jogo.dia:
			break
		if str(l[i]["id"]) == id:
			var u: Dictionary = l.pop_at(i)
			u["n"] = int(u["n"]) + n
			u["xp"] = int(u["xp"]) + xp
			l.push_front(u)
			return
	l.push_front({"dia": Jogo.dia, "id": id, "n": n, "xp": xp})
	if l.size() > int(num("historico", 40)):
		l.resize(int(num("historico", 40)))


static func xp_de_desbloquear(preco: float) -> float:
	return num("desbloquear_base", 30) + num("desbloquear_raiz", 3.0) * sqrt(maxf(preco, 0.0))


## Pedido de mercadoria: vale pelo tamanho da compra, do pedidinho ao caminhão cheio.
static func xp_do_pedido(valor: float) -> float:
	return clampf(sqrt(maxf(valor, 0.0)), 5.0, 2.0 * float(atividade("pedido_fornecedor").get("xp", 18)))


## Quem cozinhou: vale pelo tamanho do prato, e só quando ele chega no cliente e agrada.
static func xp_do_prato(partes: int) -> int:
	return int(minf(num("prato_base", 4) + num("prato_parte", 1.5) * partes, num("prato_teto", 20)))


static func prato_entregue(partes: int, nota: float) -> void:
	if nota >= num("prato_nota", 3.0):
		ganhar("prato", 1, "", xp_do_prato(partes))


## Um cliente foi embora com a nota dele. Nota muito baixa não ensina nada; o que a equipe fez sozinha vale o que vale pra ela.
static func cliente_atendido(nota: float, participou := true) -> void:
	if nota < num("nota_minima", 1.5):
		return
	if participou:
		ganhar("cliente", 1, "", nota * float(atividade("cliente").get("xp", 6)))
	else:
		ganhar("cliente_equipe", 1, "", nota / 5.0 * num("equipe_presente", 15))


## Soma num feito da casa (é com eles que as metas contam). Jogo.contar passa por aqui.
static func contar(chave: String, n := 1) -> void:
	var c: Dictionary = estado()["contas"]
	c[chave] = int(c.get(chave, 0)) + n
	conferir()


## Contratou alguém: vale inteiro quando a equipe passa do maior tamanho que já teve. Demitir pra contratar de novo quase não rende.
static func contratou(id: String) -> void:
	var c: Dictionary = estado()["contas"]
	var cresceu := Jogo.funcionarios.size() > int(c.get("maior_equipe", 0))
	c["maior_equipe"] = maxi(int(c.get("maior_equipe", 0)), Jogo.funcionarios.size())
	ganhar("contratar", 1, id, -1.0 if cresceu else num("reposicao", 15))


static func conta(chave: String) -> int:
	return int((estado()["contas"] as Dictionary).get(chave, 0))


## Um prato, produto ou destino que a casa já serviu (meta de variedade). O primeiro de cada um vale XP.
static func serviu(id: String, pelo_jogador := true) -> void:
	var v: Dictionary = estado()["variedade"]
	v[id] = int(v.get(id, 0)) + 1
	if int(v[id]) == 1 and pelo_jogador and motor() in ["restaurante", "quiosque"]:
		ganhar("prato_novo", 1, id)


# --- Obra e decoração -----------------------------------------------------------------------------

## O que a casa vale: móveis, paredes e ampliações montados.
static func valor_da_casa(layout: Dictionary) -> float:
	var v := 0.0
	for e in layout.get("pecas", []):
		if not bool(e.get("gratis", false)):
			v += float(Dados.peca(str(e.get("id", ""))).get("preco", 0))
	var lista: Array = Dados.layout_inicial(Jogo.ramo).get("ampliacoes", []) if int(layout.get("ampliacao", 0)) > 0 else []
	for i in range(1, mini(int(layout.get("ampliacao", 0)), lista.size() - 1) + 1):
		v += float(lista[i].get("preco", 0))
	return v


static func charme_da_casa(layout: Dictionary) -> float:
	return Charme.estrelas(Charme.pontos((layout.get("pecas", []) as Array).map(func(e): return str(e.get("id", ""))), str(layout.get("pintura", "")), str(layout.get("piso", ""))))


static func _curva_patrimonio(v: float) -> float:
	return num("patrimonio_fator", 3.0) * pow(maxf(v, 0.0), num("patrimonio_expoente", 0.75))


## A obra acabou (fechou o modo Obra, montou um móvel, virou o dia): paga só o que passou do maior valor que a casa já teve.
## Comprar e vender de volta, desfazer ou cancelar não rende nada.
static func conferir_obra() -> void:
	var p := estado()
	var l: Dictionary = Jogo.layout if not Jogo.layout.is_empty() else Dados.layout_inicial(Jogo.ramo)
	var v := valor_da_casa(l)
	var charme := charme_da_casa(l)
	if float(p["patrimonio"]) < 0.0:  # a primeira conta é o ponto de partida: a loja que veio pronta não é obra do jogador
		p["patrimonio"] = v
		for k in range(1, int(charme * 2.0) + 1):
			p["unicos"]["charme:%d" % k] = Jogo.dia
		for k in range(1, conta("comodos_feitos") + 1):
			p["unicos"]["comodo:%d" % k] = Jogo.dia
		return
	if v > float(p["patrimonio"]):
		var h := _hoje()
		var cabe := num("patrimonio_dia", 400) + num("patrimonio_dia_nivel", 100) * Jogo.nivel - float(h.get("obra", 0.0))
		var de := _curva_patrimonio(float(p["patrimonio"]))
		var xp := minf(_curva_patrimonio(v) - de, cabe)
		if xp >= 1.0:  # obra maior que o dia: a marca só anda até onde foi paga, e o resto entra nos próximos dias
			h["obra"] = float(h.get("obra", 0.0)) + xp
			p["patrimonio"] = pow((de + xp) / num("patrimonio_fator", 1.0), 1.0 / num("patrimonio_expoente", 0.75))
			ganhar("patrimonio", 1, "", xp)
	for k in range(1, int(charme * 2.0) + 1):  # meia estrela de charme a mais que nunca
		ganhar("charme", 1, str(k))
	for k in range(1, conta("comodos_feitos") + 1):  # desfazer devolve a conta: o mesmo cômodo não paga duas vezes
		ganhar("comodo", 1, str(k))
	conferir()


# --- Nível, marcos e metas ------------------------------------------------------------------------

static func motor(ramo := "") -> String:
	return str(Dados.negocios.get(Jogo.ramo if ramo == "" else ramo, {}).get("motor", "restaurante"))


## Metas do nível `n` pra esta casa: {precisa, metas: [[tipo, alvo]]} ({} = só XP). Vale a lista do ramo (salão) antes da do motor.
static func marco(n: int, ramo := "") -> Dictionary:
	var m: Dictionary = cfg().get("marcos", {}).get(str(n), {})
	if m.is_empty():
		return {}
	return {"precisa": int(m["precisa"]), "metas": m.get("todos", m.get(Jogo.ramo if ramo == "" else ramo, m.get(motor(ramo), [])))}


## Quanto a casa já tem de uma meta.
static func valor_da_meta(tipo: String) -> float:
	match tipo:
		"variedade": return (estado()["variedade"] as Dictionary).size()
		"equipe": return Jogo.funcionarios.size()
		"veteranos": return Jogo.funcionarios.filter(func(f): return int(f.get("nivel", 1)) >= 3).size()
		"cursos": return conta("cursos")
		"melhorias": return Jogo.equipamentos.filter(func(e): return not bool(Jogo.item_progressao("equipamento", e).get("inicial", false))).size()
		"setores": return (Jogo.mercadoria.get("setores", []) as Array).size()
		"ampliacao": return int(Jogo.layout.get("ampliacao", 0))
		"charme": return snappedf(charme_da_casa(Jogo.layout if not Jogo.layout.is_empty() else Dados.layout_inicial(Jogo.ramo)), 0.1)
		"patrimonio": return valor_da_casa(Jogo.layout)
	return conta(tipo)


## As metas do nível `n` com o que já foi feito: [{tipo, tem, alvo, feita}].
static func metas(n: int) -> Array:
	return (marco(n).get("metas", []) as Array).map(func(m):
		var tem := valor_da_meta(str(m[0]))
		return {"tipo": str(m[0]), "tem": minf(tem, float(m[1])), "alvo": float(m[1]), "feita": tem >= float(m[1])})


static func metas_feitas(n: int) -> bool:
	var m := marco(n)
	return m.is_empty() or metas(n).filter(func(x): return x["feita"]).size() >= int(m["precisa"])


## O próximo nível que pede metas a partir do de agora (0 = nenhum).
static func proximo_marco(de := -1) -> int:
	for n in range((Jogo.nivel if de < 0 else de) + 1, nivel_max() + 1):
		if not marco(n).is_empty():
			return n
	return 0


## O XP do próximo nível já veio e só faltam as metas?
static func espera_metas() -> bool:
	return Jogo.nivel < nivel_max() and Jogo.xp >= Jogo.xp_do_nivel(Jogo.nivel + 1) and not metas_feitas(Jogo.nivel + 1)


static var _conferindo := false


## Sobe os níveis que o XP e as metas já pagam.
static func conferir() -> void:
	if _conferindo:
		return
	_conferindo = true
	while Jogo.nivel < nivel_max() and Jogo.xp >= Jogo.xp_do_nivel(Jogo.nivel + 1) and metas_feitas(Jogo.nivel + 1):
		Jogo.nivel += 1
		estado()["subiu"][str(Jogo.nivel)] = Jogo.dia
		if _mudo == 0:
			Eventos.xp_mudou.emit(Jogo.xp, Jogo.nivel)
			Eventos.nivel_subiu.emit(Jogo.nivel)
	_conferindo = false


## Imperio._dentro avisa que o Jogo está com os campos de outra unidade.
static func entrar_em_outra() -> void:
	_de_fora.append([Jogo.ramo, Jogo.nivel])
	_mudo += 1


static func voltar_da_outra() -> void:
	_de_fora.pop_back()
	_mudo -= 1


## O melhor nível entre as unidades: é o que a empresa sabe fazer.
static func nivel_rede() -> int:
	var n := maxi(Jogo.nivel, int(Jogo.extras.get("legado", {}).get("nivel", 1)))
	for id: String in Imperio.unidades():
		if id != Imperio.atual():
			n = maxi(n, int(Imperio.estado_de(id).get("nivel", 1)))
	for x: Array in _de_fora:
		n = maxi(n, x[1])
	return n


## O nível que uma coisa pede pra abrir. `novo` é o da tabela de hoje; quem já jogava antes da redistribuição e já tinha a coisa aberta
## continua com o nível de antes. `ate` = até que nível este save já tinha aberto (o da empresa, se não vier).
static func nivel_pedido(tipo: String, id: String, novo: int, ate := -1) -> int:
	if ate < 0:
		ate = int(Jogo.extras.get("antes", {}).get("rede", 0))
	var velho := int(Dados.niveis_antigos.get(tipo, {}).get(id, novo)) if ate > 0 else novo
	return mini(velho, novo) if velho <= ate else novo


## Até que nível do catálogo de um ramo o save antigo já tinha aberto (0 = o ramo não existia nele).
static func antes_no_ramo(ramo: String) -> int:
	return int((Jogo.extras.get("antes", {}).get("ramos", {}) as Dictionary).get(ramo, 0))


## O melhor nível das outras unidades (e o do save antigo): o que a empresa já sabia sem esta casa.
static func nivel_das_outras() -> int:
	var n := int(Jogo.extras.get("legado", {}).get("nivel", 0))
	for id: String in Imperio.unidades():
		if id != Imperio.atual():
			n = maxi(n, int(Imperio.estado_de(id).get("nivel", 1)))
	return n


## O melhor nível entre as unidades de um ramo.
static func nivel_do_ramo(ramo: String, com_esta := true) -> int:
	var n := Jogo.nivel if ramo == Jogo.ramo and com_esta else 1
	for id: String in Imperio.do_ramo(ramo):
		if id != Imperio.atual():
			n = maxi(n, int(Imperio.estado_de(id).get("nivel", 1)))
	for x: Array in _de_fora:
		if x[0] == ramo:
			n = maxi(n, x[1])
	return n


## O nível que vale pra ampliar esta casa: o dela, contado a partir do nível em que o ramo abre.
static func nivel_de_ampliar() -> int:
	var base := int(Dados.negocios.get(Jogo.ramo, {}).get("nivel", 1))
	return maxi(Jogo.nivel + base - 1, nivel_da_casa() + base - int(Dados.niveis_antigos["negocios"].get(Jogo.ramo, base)))


## O nível que vale pras obras da mestre de obras e os andares desta casa (o save antigo não perde o que já podia).
static func nivel_da_casa() -> int:
	return maxi(Jogo.nivel, int(estado().get("piso", 0)))


# --- O dia ----------------------------------------------------------------------------------------

## Categorias que passaram do mínimo hoje: fazer um pouco de tudo vale a mais no fim do dia.
static func categorias_ativas() -> int:
	var c: Dictionary = _hoje()["cat"]
	return c.keys().filter(func(k): return k != "conquista" and int(c[k]) >= num("categoria_ativa", 15)).size()  # medalha não é atividade


static func xp_da_meta() -> int:
	return int(float(atividade("meta_do_dia")["xp"]) + num("meta_por_nivel", 4) * (Jogo.nivel - 1))


## XP do fechamento de hoje: [[atividade, vezes, valor]] (o balanço mostra antes de o dia virar).
static func do_fechamento(lucro: float) -> Array:
	var l := [["dia_fechado", 1, float(atividade("dia_fechado")["xp"])]]
	var atendidos := int(Jogo.registro.get("atendidos", 0))
	if atendidos >= Jogo.meta_do_dia():
		l.append(["meta_do_dia", 1, float(xp_da_meta())])
	if atendidos >= int(num("dia_minimo", 6)) and int(Jogo.registro.get("sujeira_noite", 0)) == 0:
		l.append(["dia_limpo", 1, float(atividade("dia_limpo")["xp"])])
	if atendidos >= int(num("dia_minimo", 6)) and lucro > 0.0:
		l.append(["dia_no_azul", 1, minf(float(atividade("dia_no_azul")["xp"]) * sqrt(lucro), num("lucro_teto", 100))])
	var gente := Jogo.funcionarios.filter(func(f): return not Carreira.em_treino(f))
	if gente.size() >= 2 and media(gente.map(func(f): return Carreira.felicidade(f))) >= num("feliz", 65):
		l.append(["equipe_feliz", mini(gente.size(), int(atividade("equipe_feliz")["cheio"])), float(atividade("equipe_feliz")["xp"])])
	if categorias_ativas() > 3:
		l.append(["dia_completo", categorias_ativas() - 3, float(atividade("dia_completo")["xp"])])
	return l


static func xp_do_fechamento(lucro: float) -> int:
	var t := 0.0
	for x in do_fechamento(lucro):
		t += float(x[2]) * int(x[1])
	return int(t)


## Fecha o dia da casa em que o jogador está: XP do dia, feitos das metas e a obra que ficou.
static func fechar_dia(lucro: float) -> void:
	conferir_obra()
	for x in do_fechamento(lucro):
		ganhar(x[0], x[1], "", x[2])
	_feitos_do_dia(int(Jogo.registro.get("atendidos", 0)), media(Jogo.registro.get("notas", [])), int(Jogo.registro.get("sujeira_noite", 0)) == 0)
	_guardar_dia()


static func media(notas: Array) -> float:
	var s := 0.0
	for n in notas:
		s += float(n)
	return s / notas.size() if not notas.is_empty() else 0.0


static func _feitos_do_dia(atendidos: int, nota: float, limpo: bool) -> void:
	if atendidos < int(num("dia_minimo", 6)):
		return
	if nota >= num("dia_bom", 4.0):
		contar("dias_bons")
	if limpo:
		contar("dias_limpos")


static func _guardar_dia() -> void:
	var h := _hoje()
	var total := 0
	for c in h["cat"]:
		total += int(h["cat"][c])
	var l: Array = estado()["dias"]
	l.append({"dia": int(h["dia"]), "xp": total, "cat": (h["cat"] as Dictionary).duplicate()})
	while l.size() > int(num("dias", 14)):
		l.pop_front()


## Um dia (ou o que faltava dele) tocado pela equipe, com os campos da unidade no Jogo: `clientes` que ela atendeu sozinha.
## Rende bem menos que o jogador presente. Devolve quantos níveis a casa subiu.
static func dia_da_equipe(clientes: int, r: Dictionary, limpo: bool) -> int:
	var antes := Jogo.nivel
	ganhar("cliente_equipe", clientes)
	contar("atendidos", clientes)
	if limpo:
		contar("limpezas", clientes / 3)
	if int(r.get("clientes", 0)) >= Jogo.meta_do_dia():
		contar("metas")
	_feitos_do_dia(int(r.get("clientes", 0)), float(r.get("nota", 0.0)), limpo)
	_guardar_dia()
	return Jogo.nivel - antes


# --- Recompensas ----------------------------------------------------------------------------------

## A unidade ganha a mais com os níveis e as especialidades. Chaves: movimento, paciencia, gorjeta, compra, luz, estoque, limpeza, equipe.
static func bonus(chave: String, id := "") -> float:
	var n := Jogo.nivel
	var p: Dictionary = Jogo.progresso
	if id != "" and id != Imperio.atual():
		n = int(Imperio.estado_de(id).get("nivel", 1))
		p = Imperio.estado_de(id).get("progresso", {})
	var s := 0.0
	for k: String in cfg().get("vantagens", {}):
		if n >= int(k):
			s += float(cfg()["vantagens"][k].get(chave, 0.0))
	var esc: Dictionary = p.get("escolhas", {})
	for k: String in esc:
		if n >= int(k):
			s += float(cfg()["escolhas"].get(k, {}).get(esc[k], {}).get(chave, 0.0))
	return s


## Movimento que o nível da casa traz numa unidade tocada pela equipe.
static func movimento_do_nivel(n: int) -> float:
	var dobra := int(num("movimento_dobra", 11))
	return 1.0 + num("movimento_por_nivel", 0.03) * (mini(n, dobra) - 1) + num("movimento_depois", 0.015) * maxi(n - dobra, 0)


## Níveis de especialidade já alcançados e ainda sem escolha.
static func escolhas_pendentes() -> Array:
	return cfg().get("escolhas", {}).keys().filter(func(k): return Jogo.nivel >= int(k) and not (estado()["escolhas"] as Dictionary).has(k)).map(func(k): return int(k))


## Escolhe a especialidade do nível `n`. A primeira é de graça; trocar depois custa.
static func escolher(n: int, id: String) -> bool:
	var k := str(n)
	var op: Dictionary = cfg().get("escolhas", {}).get(k, {})
	var tem := str((estado()["escolhas"] as Dictionary).get(k, ""))
	if Jogo.nivel < n or not op.has(id) or tem == id:
		return false
	if tem != "" and not Jogo.gastar(preco_troca(n), "melhorias"):
		return false
	estado()["escolhas"][k] = id
	Eventos.imperio_mudou.emit()
	Jogo.salvar()
	return true


static func preco_troca(n: int) -> float:
	return num("trocar_escolha", 500) * n / 5.0


## O estágio da casa no nível `n`: {id, nivel, cor}.
static func estagio(n: int) -> Dictionary:
	var e := {}
	for x in cfg().get("estagios", []):
		if n >= int(x["nivel"]):
			e = x
	return e


## Nível de reputação (só lê a reputação; não tem nada com o XP).
static func nivel_de_reputacao(rep: float) -> String:
	var r := ""
	for x in cfg().get("reputacao", []):
		if rep >= float(x["de"]) - 0.0001:
			r = str(x["id"])
	return r


# --- Saves ----------------------------------------------------------------------------------------

## Save da tabela antiga de desbloqueios (até a 0.10.1): anota até onde a empresa, cada ramo e cada casa já tinham chegado.
static func guardar_antes() -> void:
	var ramos := {}
	var velho: Dictionary = Dados.niveis_antigos
	var legado := int(Jogo.extras.get("legado", {}).get("nivel", 1))
	for id: String in Imperio.unidades():
		var r := Imperio.ramo_de(id)
		var n := Jogo.nivel if id == Imperio.atual() else int(Imperio.estado_de(id).get("nivel", 1))
		n = maxi(maxi(n + int(velho["negocios"].get(r, 1)) - 1, int(velho["portes"].get(str(Imperio.unidade(id).get("porte", "")), 1))), legado)
		ramos[r] = maxi(int(ramos.get(r, 0)), n)
		var p: Dictionary = Jogo.progresso if id == Imperio.atual() else Imperio.estado_de(id)["progresso"]
		p["obras_antes"] = maxi(Jogo.nivel if id == Imperio.atual() else int(Imperio.estado_de(id).get("nivel", 1)), int(p.get("piso", 0)))
	Jogo.extras["antes"] = {"rede": nivel_rede(), "ramos": ramos}


## Deixa o estado de uma unidade completo e com os tipos certos (o JSON devolve tudo em float).
static func arrumar(e: Dictionary) -> void:
	e["xp"] = int(e.get("xp", 0))
	e["nivel"] = clampi(int(e.get("nivel", Jogo.nivel_de_xp(e["xp"]))), 1, nivel_max())
	var p: Dictionary = e["progresso"] if e.get("progresso") is Dictionary else {}
	p.merge(novo())
	e["progresso"] = p


## Save de antes do XP por estabelecimento: a matriz fica no mesmo nível, com a mesma parte da barra; cada filial ganha um nível
## pelo que já atendeu. Nada do que estava aberto some: `legado` segura o nível da empresa e `piso`, o de obra de cada casa.
static func trazer_antigo(xp_velho: int) -> void:
	var tabela: Array = Dados.progressao.get("niveis_v1", [0])
	var n := 1
	for i in tabela.size():
		if xp_velho >= int(tabela[i]):
			n = i + 1
	var parte := 0.0
	if n < tabela.size():
		parte = clampf(float(xp_velho - int(tabela[n - 1])) / float(int(tabela[n]) - int(tabela[n - 1])), 0.0, 1.0)
	var matriz := _estado_antigo(n, parte, n)
	var c: Dictionary = matriz["progresso"]["contas"]
	for k in Jogo.contadores:  # o que a empresa já fez conta pra matriz, onde quase tudo aconteceu
		c[k] = int(Jogo.contadores[k])
	c["limpezas"] = int(c.get("louca_lavada", 0)) + Jogo.dia * 2
	c["dias_bons"] = int(int(c.get("metas", 0)) * 0.7)
	c["dias_limpos"] = int(int(c.get("metas", 0)) * 0.5)
	for r in Jogo.maestria:
		matriz["progresso"]["variedade"][r] = int(Jogo.maestria[r])
		matriz["progresso"]["unicos"]["prato_novo:" + str(r)] = Jogo.dia
	if n > 1:
		Jogo.extras["legado"] = {"nivel": n}
	for id: String in Imperio.unidades():
		var u: Dictionary = Imperio.unidade(id)
		var e := matriz
		if id != Imperio.MATRIZ:
			var atendeu := int(u.get("xp", 0))
			var velho := 1
			for q in [60, 160, 320, 560, 900]:
				velho += int(atendeu >= q)
			e = _estado_antigo(mini(velho * 2 - 1, n), 0.0, n)
			e["progresso"]["contas"] = {"atendidos": atendeu, "limpezas": atendeu / 3}
		u.erase("xp")
		if id == Imperio.atual():
			for k in e:
				Jogo.set(k, e[k])
		else:
			(u.get_or_add("estado", {}) as Dictionary).merge(e, true)


static func _estado_antigo(n: int, parte: float, piso: int) -> Dictionary:
	var de := Jogo.xp_do_nivel(n)
	var ate := Jogo.xp_do_nivel(n + 1)
	var p := novo()
	p["piso"] = piso
	return {"xp": de + (int((ate - de) * parte) if ate > de else 0), "nivel": n, "progresso": p}
