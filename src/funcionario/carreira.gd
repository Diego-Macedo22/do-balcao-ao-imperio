class_name Carreira
extends RefCounted
## Carreira do funcionário (Restaurant Tycoon 2 / My Cafe): cada tarefa feita dá 1 de experiência,
## o nível (1 a 10) deixa ele mais rápido e, no cozinheiro, faz lanche prata (nível 5) e ouro (nível 8),
## que rendem gorjeta maior. Nos níveis 3, 6 e 9 o jogador escolhe uma habilidade no PC (Vagas & Cia).
## A felicidade (0 a 100) muda no fim do dia: cai com sobrecarga e salário abaixo do de mercado, sobe com
## loja bonita, folga de serviço e aumento. Feliz trabalha melhor; triste fica lento e cochila mais.
## Os dados ficam no próprio dicionário do funcionário em Jogo.funcionarios (vai junto no save).
## Além do nível, cada cargo tem 3 ou 4 habilidades de 0 a 100 ("atributos"): cada AÇÃO pratica as dela, e o
## curso (treino: dinheiro e dias fora da loja) empurra uma escolhida, com teto mais baixo que o da prática.
## Características (traits): 1 ou 2 por pessoa ("trait" e "trait2").
## O dicionário é JSON puro (vai no save e viaja entre filiais): id, nome, funcao, sexo, trait, trait2, salario, nivel,
## xp, felicidade, atributos, habilidades (especializações), treino, treinos, historico, notas, tarefas_*.
## Números em data/funcionarios.json → "carreira", "atributos", "acoes" e "traits".

const HABILIDADES := ["agil", "caprichoso", "incansavel"]
const RARIDADES := ["novato", "promissor", "talento", "craque", "lenda"]


static func cfg() -> Dictionary:
	return Dados.funcionarios.get("carreira", {})


static func _c(chave: String, padrao: float) -> float:
	return float(cfg().get(chave, padrao))


## Experiência que falta pra sair do nível n pro n+1.
static func xp_para(n: int) -> int:
	return int(_c("xp_base", 6.0) + _c("xp_por_nivel", 4.0) * (n - 1))


static func nivel_max() -> int:
	return int(_c("nivel_max", 10.0))


static func nivel(d: Dictionary) -> int:
	return clampi(int(d.get("nivel", 1)), 1, nivel_max())


static func felicidade(d: Dictionary) -> float:
	return clampf(float(d.get("felicidade", _c("felicidade_inicial", 70.0))), 0.0, 100.0)


static func habilidades(d: Dictionary) -> Array:
	return d.get("habilidades", [])


static func tem_habilidade(d: Dictionary, id: String) -> bool:
	return habilidades(d).has(id)


## Escolhas de habilidade que ainda estão esperando o jogador (uma a cada nível 3, 6 e 9).
static func escolhas_pendentes(d: Dictionary) -> int:
	var n := 0
	for marco in cfg().get("niveis_habilidade", [3, 6, 9]):
		if nivel(d) >= int(marco):
			n += 1
	return maxi(n - habilidades(d).size(), 0)


static func opcoes(d: Dictionary) -> Array:
	return HABILIDADES.filter(func(h): return not tem_habilidade(d, h))


static func escolher(d: Dictionary, id: String) -> bool:
	if escolhas_pendentes(d) <= 0 or tem_habilidade(d, id) or not HABILIDADES.has(id):
		return false
	var hs: Array = habilidades(d).duplicate()
	hs.append(id)
	d["habilidades"] = hs
	anotar(d, "especial", {"hab": id})
	return true


## Uma ação feita (data/funcionarios.json → "acoes"): experiência geral e prática das habilidades ligadas a ela.
static func fez(d: Dictionary, acao: String, aviso := true) -> bool:
	if d.is_empty():
		return false
	var a: Dictionary = Dados.funcionarios.get("acoes", {}).get(acao, {})
	for id in atributos_do_cargo(str(d.get("funcao", ""))):
		if a.has(id):
			praticar(d, id, float(a[id]))
	return _somar_xp(d, int(a.get("xp", 1)), 1, aviso)


## Uma tarefa feita sem dizer qual: pratica a habilidade principal do cargo. Devolve true se subiu de nível.
static func ganhar(d: Dictionary, qtd := 1) -> bool:
	if d.is_empty():
		return false
	var principal: Array = atributos_do_cargo(str(d.get("funcao", ""))).keys()
	if not principal.is_empty():
		praticar(d, principal[0], qtd)
	return _somar_xp(d, qtd, qtd, true)


static func _somar_xp(d: Dictionary, qtd: int, tarefas: int, aviso: bool) -> bool:
	d["tarefas_hoje"] = int(d.get("tarefas_hoje", 0)) + tarefas
	d["tarefas_total"] = int(d.get("tarefas_total", 0)) + tarefas
	var n := nivel(d)
	if n >= nivel_max():
		return false
	# quem aprende rápido ganha mais; a fração fica guardada pra próxima
	var ganho := qtd * trait_mult(d, "xp_mult") + float(d.get("xp_sobra", 0.0))
	d["xp_sobra"] = ganho - floorf(ganho)
	var xp := int(d.get("xp", 0)) + int(ganho)
	var subiu := false
	while n < nivel_max() and xp >= xp_para(n):
		xp -= xp_para(n)
		n += 1
		subiu = true
		d["nivel"] = n
		anotar(d, "nivel", {"n": n})
		if Jogo.funcionarios.any(func(f): return is_same(f, d)):  # é da casa (candidato e rival não contam)
			Progressao.ganhar("funcionario_nivel", 1, "%s_%d" % [str(d.get("id", "")), n])
	d["xp"] = xp
	d["nivel"] = n
	if subiu and aviso:
		var chave := "aviso_func_nivel_habilidade" if escolhas_pendentes(d) > 0 else "aviso_func_nivel"
		Eventos.avisar(Dados.t(chave, {"nome": str(d.get("nome", "")), "n": n}), "bom")
		Visuais.tocar("medalha")
	return subiu


# --- Habilidades de 0 a 100 -------------------------------------------------------

## {habilidade: peso} do cargo, na ordem de importância.
static func atributos_do_cargo(funcao: String) -> Dictionary:
	return Dados.funcionarios.get("atributos", {}).get(funcao, {})


## Completa a ficha de quem veio de save antigo (ou de um teste): id e habilidades derivadas do nível.
static func garantir(d: Dictionary) -> void:
	if str(d.get("id", "")) == "":
		d["id"] = novo_id()
	var a: Dictionary = d.get("atributos", {})
	for id in atributos_do_cargo(str(d.get("funcao", ""))):
		if not a.has(id):
			a[id] = _c("atributo_base", 30.0) + _c("atributo_por_nivel", 5.0) * nivel(d)
	d["atributos"] = a


static func novo_id() -> String:
	return "f%08x%06x" % [randi(), randi() & 0xFFFFFF]


## Valor da habilidade (0 a 100), já com o que a característica soma; 0 se o cargo não tem.
static func atributo(d: Dictionary, id: String) -> float:
	if not atributos_do_cargo(str(d.get("funcao", ""))).has(id):
		return 0.0
	if not (d.get("atributos", {}) as Dictionary).has(id):
		garantir(d)
	var soma := 0.0
	for tr in traits(d):
		soma += float((trait_de(tr).get("atributos", {}) as Dictionary).get(id, 0.0))
	return clampf(float(d["atributos"][id]) + soma, 0.0, 100.0)


## Nota geral (0 a 100): média das habilidades pelo peso de cada uma no cargo.
static func nota(d: Dictionary) -> float:
	var pesos := atributos_do_cargo(str(d.get("funcao", "")))
	var soma := 0.0
	var total := 0.0
	for id in pesos:
		soma += atributo(d, id) * float(pesos[id])
		total += float(pesos[id])
	return soma / total if total > 0.0 else 0.0


## Moldura da carta (índice em RARIDADES), pela nota geral.
static func raridade(d: Dictionary) -> int:
	var n := nota(d)
	var r := 0
	for limite in cfg().get("faixas_nota", [38, 50, 64, 80]):
		if n >= float(limite):
			r += 1
	return r


static func teto_pratica(d: Dictionary) -> float:
	return minf(_c("teto_pratica", 52.0) + _c("teto_por_nivel", 5.0) * nivel(d), 100.0)


## O curso só ensina até aqui: o resto vem do serviço (subindo de nível o teto sobe).
static func teto_treino(d: Dictionary) -> float:
	return minf(_c("teto_treino", 40.0) + _c("teto_por_nivel", 5.0) * nivel(d), 100.0)


## Praticou `vezes`: quanto mais perto do teto do nível, mais devagar sobe.
static func praticar(d: Dictionary, id: String, vezes := 1.0) -> void:
	garantir(d)
	if not d["atributos"].has(id):
		return
	var v := float(d["atributos"][id])
	var teto := teto_pratica(d)
	if v >= teto:
		return
	var ganho := _c("pratica", 0.35) * vezes * trait_mult(d, "xp_mult") * clampf((teto - v) / 30.0, 0.25, 1.0)
	d["atributos"][id] = snappedf(minf(v + ganho, teto), 0.001)


## 1 no neutro (40); cada ponto acima tira `por_ponto`, cada um abaixo soma.
static func _fator(d: Dictionary, id: String, por_ponto: String, padrao: float) -> float:
	if not atributos_do_cargo(str(d.get("funcao", ""))).has(id):
		return 1.0
	return 1.0 - (atributo(d, id) - _c("atributo_neutro", 40.0)) * _c(por_ponto, padrao)


## Tempo do ofício (montar, cortar, anotar, varrer, repor...), além da velocidade geral.
static func mult_oficio(d: Dictionary, id: String) -> float:
	return maxf(_fator(d, id, "oficio_por_ponto", 0.006), 0.4)


## Chance de errar numa tarefa: a mania dele, mais ou menos conforme a precisão (ou a organização, sem precisão no cargo).
static func chance_erro(d: Dictionary, da_mania := -1.0) -> float:
	var cargo := atributos_do_cargo(str(d.get("funcao", "")))
	var id := "precisao" if cargo.has("precisao") else "organizacao"
	var base := da_mania if da_mania >= 0.0 else trait_soma(d, "chance_erro")
	if cargo.has(id):
		base *= maxf(_fator(d, id, "erro_por_ponto", 0.01), 0.2)
		base += maxf(_c("erro_abaixo_de", 30.0) - atributo(d, id), 0.0) * _c("erro_do_novato", 0.004)
	return clampf(base * trait_mult(d, "erro_mult"), 0.0, 0.6)


## Cozinheiro organizado aproveita melhor: chance de o ingrediente render mais um.
static func chance_economia(d: Dictionary) -> float:
	return clampf((atributo(d, "organizacao") - _c("atributo_neutro", 40.0)) * _c("economia_por_ponto", 0.003), 0.0, 0.25)


## Ritmo que o gerente dá pra equipe toda (menor = mais rápido). Quem está em curso não manda.
static func mult_lideranca(lista: Array) -> float:
	var m := 1.0
	for f in lista:
		if str(f.get("funcao", "")) == "gerente" and not fora(f):
			m = minf(m, 1.0 - atributo(f, "lideranca") * _c("lideranca_por_ponto", 0.0018))
	return m


# --- Características -----------------------------------------------------------------

static func trait_de(id: String) -> Dictionary:
	return (Dados.funcionarios.get("traits", {}) as Dictionary).get(id, {})


static func traits(d: Dictionary) -> Array:
	return [str(d.get("trait", "")), str(d.get("trait2", ""))].filter(func(x): return x != "")


## Combinam? (perfeccionista distraído não existe)
static func traits_combinam(a: String, b: String) -> bool:
	return a != b and not (trait_de(a).get("contra", []) as Array).has(b) and not (trait_de(b).get("contra", []) as Array).has(a)


static func trait_mult(d: Dictionary, chave: String) -> float:
	var m := 1.0
	for tr in traits(d):
		m *= float(trait_de(tr).get(chave, 1.0))
	return m


static func trait_soma(d: Dictionary, chave: String) -> float:
	var s := 0.0
	for tr in traits(d):
		s += float(trait_de(tr).get(chave, 0.0))
	return s


## As duas características juntas, no formato de uma (o que o funcionário na loja usa).
static func traits_juntos(d: Dictionary) -> Dictionary:
	var j := {}
	for k in ["tempo_mult", "gorjeta_mult", "salario_mult", "tempo_pressao", "tempo_calmo"]:
		j[k] = trait_mult(d, k)
	for k in ["chance_erro", "chance_dormir"]:
		j[k] = trait_soma(d, k)
	return j


# --- Curso (treinamento): dinheiro e dias fora da loja ----------------------------------

static func em_treino(d: Dictionary) -> bool:
	return int((d.get("treino", {}) as Dictionary).get("falta", 0)) > 0


## Não está na loja agora: em curso, ou fora do turno dele.
static func fora(d: Dictionary) -> bool:
	return em_treino(d) or not Operacao.no_turno(d, Jogo.fracao_dia)


static func custo_curso(d: Dictionary, curso: String) -> float:
	var c: Dictionary = (cfg().get("cursos", {}) as Dictionary).get(curso, {})
	return roundf(_academia("curso_preco") * float(c.get("custo", 60)) * (1.0 + _c("custo_curso_por_nivel", 0.15) * (nivel(d) - 1)))


## Quantos pontos o curso ainda ensina nessa habilidade (0 = chegou no teto do curso pro nível dele).
static func ganho_curso(d: Dictionary, id: String, curso: String) -> float:
	garantir(d)
	var c: Dictionary = (cfg().get("cursos", {}) as Dictionary).get(curso, {})
	return clampf(teto_treino(d) - float(d["atributos"].get(id, 100.0)), 0.0, float(c.get("ganho", 5)) * _academia("curso_ganho"))


static func dias_curso(curso: String) -> int:
	var dias := int((cfg().get("cursos", {}) as Dictionary).get(curso, {}).get("dias", 1))
	return maxi(1, dias - (1 if Projetos.tem("academia") else 0))


## O que a Academia da rede (Projetos) muda nos cursos: 1 enquanto ela não existe.
static func _academia(chave: String) -> float:
	return float(Projetos.cfg("academia").get(chave, 1.0)) if Projetos.tem("academia") else 1.0


static func pode_treinar(d: Dictionary, id: String, curso: String) -> bool:
	return not em_treino(d) and atributos_do_cargo(str(d.get("funcao", ""))).has(id) and ganho_curso(d, id, curso) >= 0.5


## Matricula (o dinheiro sai antes, em quem chama). Enquanto durar, ele não trabalha e recebe o salário.
static func treinar(d: Dictionary, id: String, curso: String) -> bool:
	if not pode_treinar(d, id, curso):
		return false
	d["treino"] = {"atributo": id, "curso": curso, "falta": dias_curso(curso)}
	return true


## Um dia passou: quem está em curso avança, e quem terminou volta sabendo mais. Guarda a nota do dia (evolução).
static func virar_dia(lista: Array) -> void:
	for d in lista:
		if em_treino(d):
			var tr: Dictionary = d["treino"]
			tr["falta"] = int(tr["falta"]) - 1
			if int(tr["falta"]) <= 0:
				var id := str(tr["atributo"])
				var mais := ganho_curso(d, id, str(tr["curso"]))
				d["atributos"][id] = float(d["atributos"][id]) + mais
				d["treinos"] = int(d.get("treinos", 0)) + 1
				Progressao.ganhar("curso_concluido")
				Progressao.contar("cursos")
				d["treino"] = {}
				anotar(d, "treino", {"hab": id, "n": int(roundf(mais))})
				Eventos.avisar(Dados.t("aviso_func_treinou", {"nome": str(d.get("nome", "")), "hab": Dados.t("atr_" + id), "n": int(roundf(mais))}), "bom")
		var notas: Array = d.get("notas", [])
		notas.append(snappedf(nota(d), 0.1))
		d["notas"] = notas.slice(-14)


## O serviço de um dia simulado numa filial: `tarefas` ações sorteadas da rotina do cargo, sem aviso na tela.
## Depois disso quem simula chama fim_do_dia (humor, cursos e a virada).
static func trabalhar(d: Dictionary, tarefas: int, rng: RandomNumberGenerator) -> void:
	if d.is_empty() or em_treino(d):
		return
	var rotina: Dictionary = (Dados.funcionarios.get("rotina", {}) as Dictionary).get(str(d.get("funcao", "")), {})
	for i in tarefas:
		var sorte := rng.randf()
		for acao in rotina:
			sorte -= float(rotina[acao])
			if sorte <= 0.0:
				fez(d, acao, false)
				break


# --- Histórico ----------------------------------------------------------------------------

## Uma linha da história dele: {dia, tipo, ...} (a tela escreve com hist_<tipo>).
static func anotar(d: Dictionary, tipo: String, extra := {}) -> void:
	var h: Array = d.get("historico", [])
	var linha := {"dia": Jogo.dia, "tipo": tipo}
	linha.merge(extra)
	h.append(linha)
	d["historico"] = h.slice(-int(_c("historico_max", 24.0)))


## Muda de cargo: o que já sabia continua valendo, o que o cargo novo pede e ele nunca fez começa pelo nível dele.
static func mudar_cargo(d: Dictionary, cargo: String) -> void:
	d["funcao"] = cargo
	d.erase("posto")
	garantir(d)
	d["producao"] = []  # produção do outro cargo não se compara
	d["tarefas_hoje"] = 0
	anotar(d, "cargo_" + cargo)


static func progresso(d: Dictionary) -> float:
	if nivel(d) >= nivel_max():
		return 1.0
	return clampf(float(d.get("xp", 0)) / float(xp_para(nivel(d))), 0.0, 1.0)


## Multiplica o tempo de tudo que ele faz (menor = mais rápido).
static func mult_tempo(d: Dictionary) -> float:
	var m := (1.0 - _c("rapidez_por_nivel", 0.03) * (nivel(d) - 1)) * (1.0 - Progressao.bonus("equipe"))
	var f := felicidade(d)
	if f >= _c("feliz_a_partir", 70.0):
		m *= _c("mult_feliz", 0.92)
	elif f < _c("triste_abaixo", 35.0):
		m *= _c("mult_triste", 1.2)
	if tem_habilidade(d, "agil"):
		m *= _c("mult_agil", 0.85)
	return m * maxf(_fator(d, "velocidade", "velocidade_por_ponto", 0.005), 0.5)


## Gorjeta extra de quem preparou ou levou o pedido: capricho e (no cozinheiro) lanche prata/ouro.
static func mult_gorjeta(d: Dictionary) -> float:
	var m := 1.0
	if tem_habilidade(d, "caprichoso"):
		m *= _c("mult_caprichoso", 1.15)
	if str(d.get("funcao", "")) == "cozinheiro":
		m *= [1.0, _c("mult_prata", 1.15), _c("mult_ouro", 1.3)][qualidade(d)]
	# bom de papo rende mais gorjeta; o cozinheiro, pelo capricho do preparo
	for id in ["atendimento", "preparo"]:
		if atributos_do_cargo(str(d.get("funcao", ""))).has(id):
			m *= 1.0 + maxf(atributo(d, id) - _c("atributo_neutro", 40.0), -20.0) * _c("gorjeta_por_ponto", 0.003)
	return m


## 0 normal, 1 prata, 2 ouro (só cozinheiro).
static func qualidade(d: Dictionary) -> int:
	if str(d.get("funcao", "")) != "cozinheiro":
		return 0
	if nivel(d) >= int(_c("nivel_ouro", 8.0)):
		return 2
	if nivel(d) >= int(_c("nivel_prata", 5.0)):
		return 1
	return 0


## Chance de cochilar: triste cochila mais; incansável nunca.
static func mult_sono(d: Dictionary) -> float:
	if tem_habilidade(d, "incansavel"):
		return 0.0
	return 2.0 if felicidade(d) < _c("triste_abaixo", 35.0) else 1.0


static func salario_mercado(d: Dictionary) -> float:
	var funcao: Dictionary = Dados.funcionarios.get("funcoes", {}).get(str(d.get("funcao", "")), {})
	# quem sobe de nível espera ganhar mais: +5% por nível
	return float(funcao.get("salario_base", 30)) * trait_mult(d, "salario_mult") \
		* (1.0 + _c("salario_por_nivel", 0.05) * (nivel(d) - 1))


## O que ele recebe por dia: o salário combinado é o do dia inteiro; meio turno recebe a parte dele.
static func salario_do_dia(d: Dictionary) -> float:
	return roundf(float(d.get("salario", 0)) * Operacao.parte_do_dia(d)) if Operacao.turno(d) != "dia" else float(d.get("salario", 0))


## Tarefas por dia que não cansam (meio turno, metade).
static func tarefas_confortaveis(d: Dictionary) -> float:
	return roundf(_c("tarefas_confortaveis", 25.0) * Operacao.parte_do_dia(d))


## O que ele pede pra vir trabalhar: o de mercado, e mais pra quem é muito bom.
static func salario_pedido(d: Dictionary) -> float:
	return ceilf(salario_mercado(d) * (1.0 + maxf(nota(d) - _c("atributo_neutro", 40.0), 0.0) * _c("salario_por_ponto", 0.006)))


## Contratação: uns dias de salário adiantado e a agência, que cobra pela qualidade.
static func custo_contratacao(d: Dictionary) -> float:
	return roundf(float(d.get("salario", 30)) * _c("contratar_dias", 2.0) + maxf(nota(d) - 30.0, 0.0) * _c("contratar_por_ponto", 1.5))


## Quanto a felicidade muda no fim do dia (sem aplicar), pra mostrar e testar.
static func variacao_do_dia(d: Dictionary, charme_estrelas: float) -> float:
	var v := _c("base_dia", 2.0) + charme_estrelas * _c("por_estrela_charme", 1.0)
	var carga := int(d.get("tarefas_hoje", 0))
	var limite := int(tarefas_confortaveis(d))
	if carga > limite:
		v -= minf((carga - limite) * _c("por_tarefa_a_mais", 0.5), _c("max_sobrecarga", 15.0))
	elif carga < limite / 2:
		v += _c("folga", 3.0)
	if float(d.get("salario", 0)) < salario_mercado(d) - 0.5:
		v -= _c("salario_baixo", 6.0)
	v += trait_soma(d, "humor_dia")
	if tem_habilidade(d, "incansavel") and v < 0.0:
		v *= 0.5
	return v


static func fim_do_dia(lista: Array, charme_estrelas: float) -> void:
	for d in lista:
		var antes := felicidade(d)
		var v := variacao_do_dia(d, charme_estrelas)
		for colega in lista:  # colega sociável levanta o astral
			if not is_same(colega, d) and not em_treino(colega):
				v += trait_soma(colega, "humor_equipe")
		var depois := clampf(antes + v, 0.0, 100.0)
		d["felicidade"] = depois
		d["tarefas_ontem"] = int(d.get("tarefas_hoje", 0))
		if not em_treino(d):  # a média do painel de operação
			var p: Array = d.get("producao", [])
			p.append(int(d["tarefas_ontem"]))
			d["producao"] = p.slice(-7)
		d["tarefas_hoje"] = 0
		d.erase("aumento_hoje")
		if depois < _c("triste_abaixo", 35.0) and antes >= _c("triste_abaixo", 35.0):
			Eventos.avisar(Dados.t("aviso_func_triste", {"nome": str(d.get("nome", ""))}), "ruim")
	virar_dia(lista)


## Aumento de salário: uma vez por dia, sobe o salário e a felicidade.
static func pode_dar_aumento(d: Dictionary) -> bool:
	return not bool(d.get("aumento_hoje", false))


static func dar_aumento(d: Dictionary) -> float:
	if not pode_dar_aumento(d):
		return 0.0
	var novo := roundf(maxf(float(d.get("salario", 0)) * (1.0 + _c("aumento", 0.15)), float(d.get("salario", 0)) + 1.0))
	var mais := novo - float(d.get("salario", 0))
	d["salario"] = novo
	d["felicidade"] = minf(felicidade(d) + _c("felicidade_aumento", 25.0), 100.0)
	d["aumento_hoje"] = true
	anotar(d, "aumento", {"n": int(novo)})
	return mais


static func humor(d: Dictionary) -> String:
	var f := felicidade(d)
	if f >= _c("feliz_a_partir", 70.0):
		return "feliz"
	if f < _c("triste_abaixo", 35.0):
		return "triste"
	return "ok"


# --- Vagas (candidatos à espera, em Jogo.vagas: {dia, listas: {cargo: [candidatos]}}) ----------------

static func vagas(rng: RandomNumberGenerator, funcao: String) -> Array:
	if int(Jogo.vagas.get("dia", -1)) != Jogo.dia or not (Jogo.vagas.get("listas", {}) as Dictionary).has(funcao):
		renovar_vagas(rng, funcao)
	return Jogo.vagas["listas"][funcao]


static func renovar_vagas(rng: RandomNumberGenerator, funcao: String) -> void:
	if int(Jogo.vagas.get("dia", -1)) != Jogo.dia:
		Jogo.vagas = {"dia": Jogo.dia, "listas": {}}
	var lista: Array = []
	for i in int(_c("candidatos", 3.0)):
		var c := {}
		for tentativa in 8:  # sem dois com o mesmo nome (nem igual a quem já é da equipe)
			c = Jogo.gerar_candidato(rng, funcao)
			if (lista + Jogo.funcionarios).all(func(o): return str(o.get("nome", "")) != str(c["nome"])):
				break
		lista.append(c)
	Jogo.vagas["listas"][funcao] = lista


static func custo_renovar() -> float:
	return _c("renovar_vagas", 30.0)
