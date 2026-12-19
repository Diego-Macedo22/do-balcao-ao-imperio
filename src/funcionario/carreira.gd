class_name Carreira
extends RefCounted
## Carreira do funcionário (Restaurant Tycoon 2 / My Cafe): cada tarefa feita dá 1 de experiência,
## o nível (1 a 10) deixa ele mais rápido e, no cozinheiro, faz lanche prata (nível 5) e ouro (nível 8),
## que rendem gorjeta maior. Nos níveis 3, 6 e 9 o jogador escolhe uma habilidade no PC (Vagas & Cia).
## A felicidade (0 a 100) muda no fim do dia: cai com sobrecarga e salário abaixo do de mercado, sobe com
## loja bonita, folga de serviço e aumento. Feliz trabalha melhor; triste fica lento e cochila mais.
## Os dados ficam no próprio dicionário do funcionário em Jogo.funcionarios (vai junto no save).
## Números em data/funcionarios.json → "carreira".

const HABILIDADES := ["agil", "caprichoso", "incansavel"]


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
	return true


## Uma tarefa feita. Devolve true se subiu de nível (o aviso já sai daqui).
static func ganhar(d: Dictionary, qtd := 1) -> bool:
	if d.is_empty():
		return false
	d["tarefas_hoje"] = int(d.get("tarefas_hoje", 0)) + qtd
	var n := nivel(d)
	if n >= nivel_max():
		return false
	var xp := int(d.get("xp", 0)) + qtd
	var subiu := false
	while n < nivel_max() and xp >= xp_para(n):
		xp -= xp_para(n)
		n += 1
		subiu = true
	d["xp"] = xp
	d["nivel"] = n
	if subiu:
		var chave := "aviso_func_nivel_habilidade" if escolhas_pendentes(d) > 0 else "aviso_func_nivel"
		Eventos.avisar(Dados.t(chave, {"nome": str(d.get("nome", "")), "n": n}), "bom")
		Visuais.tocar("medalha")
	return subiu


static func progresso(d: Dictionary) -> float:
	if nivel(d) >= nivel_max():
		return 1.0
	return clampf(float(d.get("xp", 0)) / float(xp_para(nivel(d))), 0.0, 1.0)


## Multiplica o tempo de tudo que ele faz (menor = mais rápido).
static func mult_tempo(d: Dictionary) -> float:
	var m := 1.0 - _c("rapidez_por_nivel", 0.03) * (nivel(d) - 1)
	var f := felicidade(d)
	if f >= _c("feliz_a_partir", 70.0):
		m *= _c("mult_feliz", 0.92)
	elif f < _c("triste_abaixo", 35.0):
		m *= _c("mult_triste", 1.2)
	if tem_habilidade(d, "agil"):
		m *= _c("mult_agil", 0.85)
	return m


## Gorjeta extra de quem preparou ou levou o pedido: capricho e (no cozinheiro) lanche prata/ouro.
static func mult_gorjeta(d: Dictionary) -> float:
	var m := 1.0
	if tem_habilidade(d, "caprichoso"):
		m *= _c("mult_caprichoso", 1.15)
	if str(d.get("funcao", "")) == "cozinheiro":
		m *= [1.0, _c("mult_prata", 1.15), _c("mult_ouro", 1.3)][qualidade(d)]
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
	var trait_d: Dictionary = Dados.funcionarios.get("traits", {}).get(str(d.get("trait", "")), {})
	# quem sobe de nível espera ganhar mais: +5% por nível
	return float(funcao.get("salario_base", 30)) * float(trait_d.get("salario_mult", 1.0)) \
		* (1.0 + _c("salario_por_nivel", 0.05) * (nivel(d) - 1))


## Quanto a felicidade muda no fim do dia (sem aplicar), pra mostrar e testar.
static func variacao_do_dia(d: Dictionary, charme_estrelas: float) -> float:
	var v := _c("base_dia", 2.0) + charme_estrelas * _c("por_estrela_charme", 1.0)
	var carga := int(d.get("tarefas_hoje", 0))
	var limite := int(_c("tarefas_confortaveis", 25.0))
	if carga > limite:
		v -= minf((carga - limite) * _c("por_tarefa_a_mais", 0.5), _c("max_sobrecarga", 15.0))
	elif carga < limite / 2:
		v += _c("folga", 3.0)
	if float(d.get("salario", 0)) < salario_mercado(d) - 0.5:
		v -= _c("salario_baixo", 6.0)
	if tem_habilidade(d, "incansavel") and v < 0.0:
		v *= 0.5
	return v


static func fim_do_dia(lista: Array, charme_estrelas: float) -> void:
	for d in lista:
		var antes := felicidade(d)
		var depois := clampf(antes + variacao_do_dia(d, charme_estrelas), 0.0, 100.0)
		d["felicidade"] = depois
		d["tarefas_hoje"] = 0
		d.erase("aumento_hoje")
		if depois < _c("triste_abaixo", 35.0) and antes >= _c("triste_abaixo", 35.0):
			Eventos.avisar(Dados.t("aviso_func_triste", {"nome": str(d.get("nome", ""))}), "ruim")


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
	return mais


static func humor(d: Dictionary) -> String:
	var f := felicidade(d)
	if f >= _c("feliz_a_partir", 70.0):
		return "feliz"
	if f < _c("triste_abaixo", 35.0):
		return "triste"
	return "ok"
