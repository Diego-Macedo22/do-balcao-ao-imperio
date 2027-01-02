extends Node
## Estado do jogo (dinheiro, dia, estoque, equipe), economia do dia e save.

const CARREIRA := "user://save.json"  # só a carreira grava aqui; os testes têm o save deles (Laboratorio)
var caminho_save: String = CARREIRA

var ramo: String = "lanchonete"
var personagem: String = "mina"
var dia: int = 1
var extrato: Array = []  # movimentações do Banco Ameixa: [{dia, tipo, valor}] (vendas do dia somadas numa linha)
const EXTRATO_MAX := 60
var dinheiro: float = 0.0
var reputacao: float = 3.0
var preco_mult: float = 1.0
var estoque_estacao: Dictionary = {}  # ingrediente -> unidades na estação
var estoque_reserva: Dictionary = {}  # ingrediente -> caixas na geladeira
var funcionarios: Array = []  # [{nome, trait, funcao, salario}]
var ingredientes_entrega: Array = []  # caixas de ingrediente compradas e ainda não guardadas (na calçada)
var encomendas: Array = []  # ids de móveis comprados e ainda não montados (a caminho ou na caixa)
var layout: Dictionary = {}  # peças da loja; vazio = layout inicial do ramo (data/layouts)
var _toque_automatico := false
var controles_toque: int = -1  # -1 automático, 0 desligado, 1 ligado
var mostrar_desempenho: bool = false  # FPS, triângulos e draw calls na tela (não é salvo)
var xp: int = 0  # desta unidade: só soma (Progressao)
var nivel: int = 1  # desta unidade; o que é da empresa olha Progressao.nivel_rede()
var progresso: Dictionary = {}  # metas, histórico e recompensas desta unidade (Progressao)
var liberados: Array = []  # ingredientes que a loja já pode usar (data/progressao.json)
var equipamentos: Array = []  # melhorias compradas
var novidades: Dictionary = {}  # id -> dia em que foi comprado (selo "novo!" por um dia)
var cardapio_fora: Array = []  # pratos que o jogador tirou do cardápio (Cardapio)
var maestria: Dictionary = {}  # receita -> quantas vezes saiu bem feita
var selos: Dictionary = {}  # cozinha -> pratos bem servidos (passaporte gastronômico)
var tema_amanha := ""  # cozinha do dia temático já pago
var tema_dia := -99  # último dia temático
var dicas_ligadas := true
var gestos_vistos: Dictionary = {}  # gesto de minijogo que a mão fantasma já ensinou
var aulas_obra: Dictionary = {}  # aula do modo Obra (TutorialObra) -> true (feita) ou "pulada"; "_desligadas": não aparecem sozinhas
var dicas_vistas: Dictionary = {}  # dica contextual (Dicas) -> true
var tutorial_feito := false  # passou (ou pulou) o tutorial da primeira partida
var ramo_inicial := "lanchonete"  # o negócio em que a carreira começou (nivel_aqui)
var nome_jogador := ""
var aparencia: Dictionary = {}  # cores da roupa e do cabelo que o jogador escolheu (Aparencia)
var extras: Dictionary = {}  # sistema -> estado dele no save (extra)
var demo := false  # partida de demonstração: começa com dinheiro e nível pra testar tudo
var fixos: Dictionary = {}  # cliente fixo -> {visitas, dia (última vinda), ultima_nota}
var fase: String = "fechada"  # fechada, aberta, fechando, balanco
var fracao_dia := 0.0  # quanto do dia aberto já passou (0 a 1): quem é de meio turno chega e sai por aqui
var registro: Dictionary = {}  # contabilidade do dia em andamento
## A próxima loja montada entra com o dia andando (chegou numa filial, ou carregou um jogo salvo no meio do dia):
## {fracao, aberta, fila (fregueses que já estavam lá), sujeira}. {} = começa de manhã.
var retomar: Dictionary = {}
var receitas_vistas: Array = []  # receitas que já chegaram com o cartão "Receita nova!"
var contadores: Dictionary = {}  # perfeitos, pizzas, louça lavada... (conquistas)
var obra: Dictionary = {}  # missões da mestre de obras: {"feitas": [...], "liberados": [...]} (Obra)
var conquistas: Dictionary = {}  # id -> dia em que ganhou
var precortado: Dictionary = {}  # ingrediente -> porções já cortadas de manhã (vão direto pro lanche)
var chapeu := ""  # chapéu escolhido no vestiário ("" = sem)
var evento_dia: Dictionary = {}  # o que muda hoje (DiaEspecial): crítico, rush, chuva, festival, fiscal
var rival: Dictionary = {}  # o rival do outro lado da rua ({} = ainda não abriu)
var especial: Dictionary = {}  # especial da casa criado pelo jogador ({nome, ingredientes, preco})
var vagas: Dictionary = {}  # candidatos à espera na Vagas & Cia (Carreira)
var imperio: Dictionary = {}  # terrenos, filiais e o estado das unidades onde o jogador não está (Imperio)
var mercadoria: Dictionary = {}  # loja de varejo: estoque por tamanho, preços, pedidos, setores (Mercadoria)
var banco: Dictionary = {}  # conta da empresa, empréstimos, score e aplicação (Banco)


func _ready() -> void:
	Controles.configurar()
	Eventos.aconteceu.connect(RedeVaral.ouviu)  # a rede do bairro comenta o que acontece
	iniciar_dia()
	# O preset Web usa "mobile" para gráficos até no PC. Em híbridos vale o ponteiro principal.
	if OS.has_feature("web"):
		var janela = JavaScriptBridge.get_interface("window")
		_toque_automatico = OS.has_feature("web_ios") or OS.has_feature("web_android")
		if janela != null and not _toque_automatico:
			_toque_automatico = janela.matchMedia("(pointer: coarse)").matches
	else:
		_toque_automatico = OS.has_feature("mobile")


## com_dia_zero: o jogo novo começa no Dia 0 (loja abandonada pra limpar e mobiliar; ver DiaZero).
## `p_ramo`: o negócio da matriz. `opcoes`: {nome (do jogador), loja (nome da loja), aparencia, identidade, preparo}; preparo "montar"
## começa com o ponto vazio e um orçamento pra mobiliar do seu jeito (só varejo; o restaurante tem o Dia 0 dele).
func novo_jogo(p_personagem: String, com_dia_zero := false, p_ramo := "lanchonete", opcoes := {}) -> void:
	var r := Dados.ramo("lanchonete")
	ramo = p_ramo if Dados.negocios.has(p_ramo) else "lanchonete"
	ramo_inicial = ramo
	nome_jogador = str(opcoes.get("nome", ""))
	aparencia = (opcoes.get("aparencia", {}) as Dictionary).duplicate(true)
	extras = {}
	personagem = p_personagem
	dia = 1
	dinheiro = float(Dados.cfg("dinheiro_inicial", 100))
	reputacao = float(Dados.cfg("reputacao_inicial", 3.0))
	preco_mult = 1.0
	estoque_estacao = _para_int(r.get("estoque_inicial_estacao", {}))
	estoque_reserva = _para_int(r.get("estoque_inicial_reserva", {}))
	funcionarios = []
	obra = {}
	encomendas = []
	ingredientes_entrega = []
	extrato = []
	layout = {}
	xp = 0
	nivel = 1
	progresso = {}
	liberados = liberados_iniciais()
	equipamentos = equipamentos_iniciais()
	novidades = {}
	fixos = {}
	tutorial_feito = false
	gestos_vistos = {}
	cardapio_fora = []
	maestria = {}
	selos = {}
	tema_amanha = ""
	tema_dia = -99
	dicas_ligadas = true
	dicas_vistas = {}
	aulas_obra = {}
	demo = false
	receitas_vistas = []
	contadores = {}
	conquistas = {}
	precortado = {}
	chapeu = ""
	evento_dia = {}
	rival = {}
	especial = {}
	vagas = {}
	imperio = {}
	mercadoria = {}
	banco = {}
	Cidade.definir_origem("loja")
	EspecialDaCasa.aplicar()
	var matriz: Dictionary = Imperio.unidade(Imperio.MATRIZ)
	matriz["nome"] = str(opcoes.get("loja", ""))
	matriz["ramo"] = ramo
	if opcoes.has("identidade"):
		matriz["identidade"] = (opcoes["identidade"] as Dictionary).duplicate(true)
	var neg := Negocio.de(ramo)
	if neg.eh_varejo():
		(neg as NegocioVarejo).comecar_carreira(str(opcoes.get("preparo", "pronta")))
	elif ramo == "quiosque":
		Imperio.comecar_na_praia()
		var e := neg.estado_inicial({})
		estoque_estacao = e["estoque_estacao"]
		estoque_reserva = e["estoque_reserva"]
		neg.ao_inaugurar()
	elif com_dia_zero:
		preparar_dia_zero()
	iniciar_dia()
	salvar()


## O nível que vale pras coisas do ramo de agora (produtos, setores, fornecedores): o da melhor casa do ramo, contado a partir do
## nível em que o ramo abre. Uma loja nova já entra com os setores do nível 1 dela; a segunda aproveita a primeira, e um
## prédio grande já abre com o catálogo do nível que ele pede (senão as prateleiras dele nasciam vazias).
func nivel_aqui() -> int:
	return maxi(catalogo_das_outras(), Progressao.nivel_do_ramo(ramo) + base_do_ramo() - 1)


## O mesmo, sem contar o nível desta casa: o que o prédio, as outras casas do ramo e o save antigo já abriam.
func catalogo_das_outras() -> int:
	var predio := Imperio.porte(str(Imperio.unidade(Imperio.da_vez()).get("porte", "")))
	var do_predio := int(predio.get("nivel", 1)) if str(predio.get("ramo", Negocio.PADRAO)) == ramo else 1
	return maxi(maxi(do_predio, Progressao.nivel_do_ramo(ramo, false) + base_do_ramo() - 1), int(extras.get("legado", {}).get("nivel", 1)))


## O nível da empresa em que o ramo de agora abre: é o nível 1 da loja no catálogo dele.
func base_do_ramo() -> int:
	return int(Dados.negocios.get(ramo, {}).get("nivel", 1))


## Um nível do catálogo do ramo, contado na própria loja: é o número que o jogador vê.
func na_loja(n: int) -> int:
	return maxi(n - base_do_ramo() + 1, 1)


## O nível da peça como aparece pro jogador: a do ramo conta no nível da loja, o resto no da empresa.
func nivel_movel_visto(id_peca: String) -> int:
	return na_loja(nivel_movel(id_peca)) if Dados.peca(id_peca).has("ramos") else nivel_movel(id_peca)


## Estado de um sistema que não é da cozinha nem da loja (missões, álbum, serviços...): vai no save sem mexer aqui.
func extra(id: String) -> Dictionary:
	if not extras.has(id):
		extras[id] = {}
	return extras[id]


## Dia 0: a loja começa só com paredes, balcão, caixa e o canto da limpeza; os móveis do inventário
## inicial (data/layouts → dia0_inventario) esperam em caixas no salão.
func preparar_dia_zero() -> void:
	dia = 0
	var inicial := Dados.layout_inicial(ramo)
	var inventario: Array = inicial.get("dia0_inventario", [])
	var faltam := inventario.duplicate()
	var pecas: Array = []
	for p in inicial.get("pecas", []):
		var i := faltam.find(str(p["id"]))
		if i >= 0:
			faltam.remove_at(i)
		else:
			pecas.append(p)
	inicial["pecas"] = pecas
	layout = inicial
	encomendas = inventario.duplicate()


## Fim do Dia 0: vira o Dia 1 de verdade (sem balanço: ainda não teve venda).
func concluir_dia_zero() -> void:
	dia = 1
	iniciar_dia()
	salvar()


## Demo pra testar tudo (data/config.json → demo): dinheiro e nível pra liberar máquinas, móveis,
## reforma e clientes fixos logo no primeiro dia. O tutorial continua, ensinando o básico.
## `da_rede`: a demo do império (config → demo_imperio): nível 15, conta cheia, quatro andares e uma filial com gerente.
func aplicar_demo(da_rede := false) -> void:
	var cfg: Dictionary = Dados.cfg("demo", {}).duplicate()
	if da_rede:
		cfg.merge(Dados.cfg("demo_imperio", {}), true)
	demo = true
	dinheiro = float(cfg.get("dinheiro", 3000))
	xp = xp_do_nivel(int(cfg.get("nivel", 4)))
	nivel = nivel_de_xp(xp)
	# demo é pra testar: as obras já vêm liberadas (cômodo, pátio e 2º andar)
	obra = {"feitas": cfg.get("obra_feitas", []).duplicate(), "liberados": cfg.get("obra_liberados", []).duplicate()}
	if Negocio.atual().eh_varejo():  # prateleiras cheias, setores abertos e a loja no segundo tamanho
		(Negocio.atual() as NegocioVarejo).montar_demo()
		tutorial_feito = true
		extras.erase("preparo")
		if float(cfg.get("conta", 0)) > 0.0:
			Banco.lancar("aporte", float(cfg["conta"]))
		salvar()
		return
	for ing in cfg.get("ingredientes", []):
		if not liberados.has(ing):
			liberados.append(ing)
			estoque_estacao[ing] = int(Dados.produtos.get(ing, {}).get("unidades_caixa", 10))  # já começa nas cubas/potes
	var extras: Array = cfg.get("pecas_extras", [])
	if not extras.is_empty():
		layout = Dados.layout_inicial(ramo)
		# a demo já vem com a loja ampliada: cozinha funda, com espaço pro forno de pizza e a bancada de massa
		layout = layout_ampliado(int(cfg.get("ampliacao", 0)))
		for p in extras:
			(layout["pecas"] as Array).append((p as Dictionary).duplicate(true))
	if float(cfg.get("conta", 0)) > 0.0:
		Banco.lancar("aporte", float(cfg["conta"]))
	if da_rede:
		tutorial_feito = true
		dia = int(cfg.get("dia", 5))
		Imperio.montar_demo(str(cfg.get("terreno", "terreno05")))
		Imperio.montar_demo(str(cfg.get("terreno_esportes", "terreno00")), "esp_avenida")
	salvar()


## A loja inicial do ramo já na ampliação `amp` (0 = a de sempre): lote maior, com a cozinha levada junto pro fundo.
func layout_ampliado(amp: int, de_ramo := "") -> Dictionary:
	var l := Dados.layout_inicial(ramo if de_ramo == "" else de_ramo)
	var lista: Array = l.get("ampliacoes", [])
	var plantas: Array = l.get("plantas", [])  # ramo com a loja desenhada pra cada tamanho
	l.erase("plantas")
	if amp <= 0 or amp >= lista.size():
		return l
	if amp < plantas.size():
		l["lote"] = (lista[amp]["lote"] as Dictionary).duplicate(true)
		l["ampliacao"] = amp
		l["pecas"] = plantas[amp]
		return l
	var z0 := float(l["lote"]["z"][0])
	l["lote"] = (lista[amp]["lote"] as Dictionary).duplicate(true)
	l["ampliacao"] = amp
	var dz := float(l["lote"]["z"][0]) - z0
	for p in l["pecas"]:
		var pos: Array = p.get("pos", [0, 0, 0])
		if float(pos[2]) < float(l.get("z_cozinha", -1.8)) - 0.05 and not str(p["id"]).begins_with("parede_"):
			pos[2] = float(pos[2]) + dz
	return l


func iniciar_dia() -> void:
	fracao_dia = 0.0
	retomar = {}
	registro = registro_novo()
	Ritmo.novo_dia()
	mudar_fase("fechada")


func registro_novo() -> Dictionary:
	return {
		"vendas": 0.0, "gorjetas": 0.0, "compras": 0.0,
		"atendidos": 0, "perdidos": 0, "notas": [], "xp": 0,
		"reputacao_inicio": reputacao,
		"clientes": [],  # [{nome, receita, nota, gorjeta, etapas}] pro resumo do dia
		"queimados": 0,
	}


func mudar_fase(nova: String) -> void:
	fase = nova
	Eventos.fase_mudou.emit(fase)


# --- Dinheiro -----------------------------------------------------------------

func receber(valor: float, tipo: String = "vendas") -> void:
	dinheiro += valor
	registro[tipo] = float(registro.get(tipo, 0.0)) + valor
	lancar(tipo, valor)
	Eventos.dinheiro_mudou.emit(dinheiro)
	if tipo in ["vendas", "gorjetas"]:
		Missoes.contar("receber", {"n": valor})


func gastar(valor: float, tipo: String = "compras") -> bool:
	if dinheiro < valor:
		Eventos.avisar(Dados.t("sem_dinheiro"), "ruim")
		return false
	dinheiro -= valor
	registro[tipo] = float(registro.get(tipo, 0.0)) + valor
	lancar(tipo, -valor)
	Eventos.dinheiro_mudou.emit(dinheiro)
	return true


## Lança no extrato do banco: movimentos do mesmo tipo no mesmo dia viram uma linha só.
func lancar(tipo: String, valor: float) -> void:
	for i in range(extrato.size() - 1, -1, -1):
		var u: Dictionary = extrato[i]
		if int(u.get("dia", -1)) != dia:
			break
		if str(u.get("tipo", "")) == tipo and signf(float(u.get("valor", 0.0))) == signf(valor):
			u["valor"] = float(u["valor"]) + valor
			return
	extrato.append({"dia": dia, "tipo": tipo, "valor": valor})
	if extrato.size() > EXTRATO_MAX:
		extrato.pop_front()


func preco_receita(id_receita: String) -> float:
	var cardapio: Dictionary = Dados.ramo(ramo).get("cardapio", {})
	var base := float(cardapio.get(id_receita, {}).get("preco", 0))
	return snappedf(base * preco_mult * Lousa.mult_preco() * Cardapio.mult_preco(id_receita) * RedeVaral.mult_preco(id_receita), 0.5)


# --- Estoque ------------------------------------------------------------------

func comprar_caixa(ingrediente: String) -> bool:
	var custo := Projetos.custo_caixa(ingrediente)
	if not gastar(custo, "compras"):
		return false
	estoque_reserva[ingrediente] = int(estoque_reserva.get(ingrediente, 0)) + 1
	Progressao.ganhar("comprar_caixa")
	Eventos.estoque_mudou.emit()
	return true


func tem_na_estacao(ingrediente: String, qtd: int = 1) -> bool:
	return int(estoque_estacao.get(ingrediente, 0)) >= qtd


func usar_da_estacao(ingrediente: String, qtd: int = 1) -> bool:
	if not tem_na_estacao(ingrediente, qtd):
		return false
	estoque_estacao[ingrediente] = int(estoque_estacao[ingrediente]) - qtd
	Eventos.estoque_mudou.emit()
	return true


## Ingrediente mais em falta na estação que ainda tem caixa na geladeira ("" se nenhum).
## `fora`: os que já estão na mão (a pilha de caixas leva coisas diferentes).
func ingrediente_para_repor(fora: Array = []) -> String:
	var melhor := ""
	var menor := 1 << 30
	for ing in ingredientes_em_uso():
		if int(estoque_reserva.get(ing, 0)) > 0 and not estacao_cheia(ing) and not fora.has(ing):
			var qtd := int(estoque_estacao.get(ing, 0))
			if qtd < menor:
				menor = qtd
				melhor = ing
	return melhor


func estacao_cheia(ingrediente: String) -> bool:
	var cap := capacidade_estacao(ingrediente)
	return int(estoque_estacao.get(ingrediente, 0)) >= cap


func tirar_caixa_da_reserva(ingrediente: String) -> bool:
	if int(estoque_reserva.get(ingrediente, 0)) <= 0:
		return false
	estoque_reserva[ingrediente] = int(estoque_reserva[ingrediente]) - 1
	Eventos.estoque_mudou.emit()
	return true


func devolver_caixa_a_reserva(ingrediente: String) -> void:
	estoque_reserva[ingrediente] = int(estoque_reserva.get(ingrediente, 0)) + 1
	Eventos.estoque_mudou.emit()


## Unidades que cabem na cuba de cada ingrediente (as refrigeradas guardam mais, e cada geladeira ou congelador a mais também).
## Copo e xarope vêm em caixa grande: cabe sempre pelo menos uma caixa e meia.
func capacidade_estacao(ingrediente := "") -> int:
	var base := float(Dados.ramo(ramo).get("capacidade_estacao", 20))
	if Bebidas.eh_insumo(ingrediente):
		base = maxf(base, float(Dados.produtos[ingrediente]["unidades_caixa"]) * 1.5)
	return int(round(base * float(efeito("capacidade_mult", 1.0)) * Operacao.mult_estoque(layout)))


func repor_estacao(ingrediente: String) -> void:
	var cap := capacidade_estacao(ingrediente)
	var unidades := int(Dados.produtos.get(ingrediente, {}).get("unidades_caixa", 10))
	estoque_estacao[ingrediente] = mini(cap, int(estoque_estacao.get(ingrediente, 0)) + unidades)
	Eventos.estoque_mudou.emit()


# --- Clientes e reputação ------------------------------------------------------

## `participou`: o jogador anotou, fez, levou ou cobrou alguma coisa desse cliente. Se foi tudo com a equipe, o XP é o dela.
func registrar_atendimento(nota: float, participou := true) -> void:
	registro["atendidos"] = int(registro["atendidos"]) + 1
	(registro["notas"] as Array).append(nota)
	_ajustar_reputacao(nota)
	if dia == 1 and int(registro["atendidos"]) == 1:
		Eventos.marco.emit("primeiro")
	if int(registro["atendidos"]) == meta_do_dia():
		Eventos.marco.emit("meta")
	Progressao.cliente_atendido(nota, participou)
	Missoes.contar("atender", {"nota": nota})


## Cliente fixo veio hoje (chegando) ou foi atendido (com nota): o histórico decide se ele volta e o que lembra.
func registrar_fixo(id: String, nota := -1.0) -> void:
	var h: Dictionary = fixos.get(id, {"visitas": 0})
	if nota < 0.0:
		h["dia"] = dia
	else:
		h["visitas"] = int(h.get("visitas", 0)) + 1
		h["ultima_nota"] = nota
	fixos[id] = h


func registrar_perda() -> void:
	registro["perdidos"] = int(registro["perdidos"]) + 1
	_ajustar_reputacao(0.5)


func penalizar_reputacao(valor: float) -> void:
	reputacao = clampf(reputacao - valor, 0.0, 5.0)
	Eventos.reputacao_mudou.emit(reputacao)


func _ajustar_reputacao(nota: float) -> void:
	reputacao = clampf(reputacao * 0.88 + nota * 0.12, 0.0, 5.0)
	Eventos.reputacao_mudou.emit(reputacao)


## Segundos entre clientes: reputação boa e preço baixo trazem mais gente.
func intervalo_clientes() -> float:
	var base := float(Dados.cfg("intervalo_cliente_segundos", 13))
	var fator_rep := 0.55 + reputacao / 5.0 * 0.9  # 0.55 .. 1.45
	var fator_preco := pow(preco_mult, 1.6)
	var calma := 1.0 if Escola.ativa() else calma_do_comeco()  # quem está na escola segue a prática, não o calendário
	return base * fator_preco / fator_rep * calma * Ritmo.calma() * Ritmo.esticar() / Imperio.atracao(Imperio.atual())


## Os primeiros dias são mais calmos (dá tempo de aprender): clientes mais espaçados.
func calma_do_comeco() -> float:
	var lista: Array = Dados.cfg("calma_primeiros_dias", [2.2, 1.6, 1.25])
	return float(lista[dia - 1]) if dia >= 1 and dia <= lista.size() else 1.0


## Quantos clientes cabem na loja ao mesmo tempo (menos nos primeiros dias).
func max_clientes() -> int:
	var lista: Array = Dados.cfg("max_clientes_primeiros_dias", [3, 4, 5])
	var maximo := int(Dados.cfg("max_clientes_na_loja", 7))
	if Escola.ativa():
		return Ritmo.max_clientes(maximo)
	return mini(int(lista[dia - 1]), maximo) if dia >= 1 and dia <= lista.size() else maximo


# --- Equipe -------------------------------------------------------------------

const FUNCOES := ["cozinheiro", "atendente", "garcom", "zelador", "entregador", "gerente", "vigia"]


## Sexo do modelo-base de cada função (a Marin fez a versão do outro sexo de cada um).
const SEXO_BASE := {"cozinheiro": "f", "atendente": "f", "garcom": "m", "zelador": "m", "entregador": "m", "gerente": "f", "vigia": "m"}


## Cargos que usam o corpo de outro (a farda e a cor quem põe é o Funcionario.montar_corpo).
const CORPO_DE := {"gerente": "atendente", "vigia": "zelador", "vendedor": "atendente", "especialista": "atendente", "caixa": "atendente", "supervisor": "atendente",
	"repositor": "zelador", "estoquista": "zelador", "separador": "atendente", "carteiro": "zelador", "bartender": "atendente", "auxiliar": "garcom"}


## Modelo do funcionário: o da função ou, se o sexo for o outro e o modelo existir, funcionario_<funcao>_<sexo>.
## O gerente usa o corpo do atendente (a roupa dele quem põe é o Funcionario.montar_corpo).
static func modelo_funcionario(funcao_id: String, sexo: String) -> String:
	funcao_id = str(CORPO_DE.get(funcao_id, funcao_id))
	var base := "funcionario_" + funcao_id
	if sexo == "" or sexo == str(SEXO_BASE.get(funcao_id, sexo)):
		return base
	var outro := base + "_" + sexo
	return outro if ResourceLoader.exists(Visuais.caminho("personagem", outro, "")) else base


## Sexos que a função tem modelo pra mostrar.
static func sexos_da_funcao(funcao_id: String) -> Array:
	var base := str(SEXO_BASE.get(CORPO_DE.get(funcao_id, funcao_id), "m"))
	var outro := "f" if base == "m" else "m"
	if modelo_funcionario(funcao_id, outro) != modelo_funcionario(funcao_id, base):
		return [base, outro]
	return [base]


## Um candidato: nível até perto do da loja, habilidades em volta do que se espera do nível, 1 ou 2 características,
## salário pedido e custo pra contratar ("custo"; quem cobra é a tela). JSON puro.
func gerar_candidato(rng: RandomNumberGenerator, funcao_id := "cozinheiro") -> Dictionary:
	var sexos := sexos_da_funcao(funcao_id)
	var sexo: String = sexos[rng.randi() % sexos.size()]
	var nomes: Array = Dados.funcionarios.get("nomes_" + sexo, Dados.funcionarios.get("nomes", ["Fulano"]))
	var traits: Array = Dados.funcionarios.get("traits", {}).keys()
	var trait_id: String = traits[rng.randi() % traits.size()]
	var c := {
		"id": Carreira.novo_id(),
		"nome": nomes[rng.randi() % nomes.size()],
		"trait": trait_id,
		"trait2": "",
		"funcao": funcao_id,
		"sexo": sexo,
		"nivel": clampi(1 + int(rng.randf() * rng.randf() * Progressao.nivel_rede()), 1, 5),
		"xp": 0,
		"atributos": {},
	}
	if rng.randf() < 0.55:
		var outros := traits.filter(func(o): return Carreira.traits_combinam(trait_id, o))
		if not outros.is_empty():
			c["trait2"] = outros[rng.randi() % outros.size()]
	Carreira.garantir(c)
	for id in c["atributos"]:
		c["atributos"][id] = clampf(roundf(float(c["atributos"][id]) + rng.randf_range(-13.0, 17.0)), 10.0, 85.0)
	c["salario"] = Carreira.salario_pedido(c)
	c["custo"] = Carreira.custo_contratacao(c)
	return c


## Já tem alguém dessa função?
func tem_funcionario(funcao_id: String) -> bool:
	return funcionarios.any(func(f): return str(f.get("funcao", "cozinheiro")) == funcao_id)


func do_cargo(funcao_id: String) -> Array:
	return funcionarios.filter(func(f): return str(f.get("funcao", "cozinheiro")) == funcao_id)


## Quantas pessoas desse cargo cabem numa loja com `ampliacao` (config.json → "vagas_cargo").
static func limite_cargo(funcao_id: String, ampliacao: int) -> int:
	var v: Array = (Dados.cfg("vagas_cargo", {}) as Dictionary).get(funcao_id, [1])
	return int(v[clampi(ampliacao, 0, v.size() - 1)])


## Ainda cabe alguém desse cargo na loja de agora? (nem que seja só de manhã ou só de tarde)
func tem_vaga(funcao_id: String) -> bool:
	return turno_com_vaga(funcao_id) != ""


## O turno em que ainda cabe alguém: "dia" se couber o dia todo; "" = nenhum.
func turno_com_vaga(funcao_id: String) -> String:
	var n := Negocio.atual()
	return Operacao.turno_livre(do_cargo(funcao_id), n.limite_cargo(funcao_id, layout)) if n.cargos().has(funcao_id) else ""


func contratar(candidato: Dictionary) -> void:
	Carreira.garantir(candidato)
	Carreira.anotar(candidato, "contratado")
	var turno := turno_com_vaga(str(candidato.get("funcao", "")))
	if turno in Operacao.METADES:  # só sobrou meio turno: entra nele
		candidato["turno"] = turno
	funcionarios.append(candidato)
	Progressao.contratou(str(candidato.get("id", "")))
	Progressao.contar("contratados")
	Eventos.funcionario_contratado.emit(candidato)


## Sai da equipe da loja atual (demissão ou transferência): quem está na cena vai embora pelo sinal.
func demitir(d: Dictionary) -> void:
	for i in funcionarios.size():
		if is_same(funcionarios[i], d) or (str(d.get("id", "")) != "" and str(funcionarios[i].get("id", "")) == str(d["id"])):
			var saiu: Dictionary = funcionarios[i]
			funcionarios.remove_at(i)
			Eventos.funcionario_saiu.emit(saiu)
			return


# --- Nível, XP e desbloqueios (data/progressao.json) -----------------------------

static func nivel_de_xp(total: int) -> int:
	var n := 1
	var niveis: Array = Dados.progressao.get("niveis", [0])
	for i in niveis.size():
		if total >= int(niveis[i]):
			n = i + 1
	return n


## XP total pedido pelo nível `n` (-1 se já é o último).
static func xp_do_nivel(n: int) -> int:
	var niveis: Array = Dados.progressao.get("niveis", [0])
	if n < 1 or n > niveis.size():
		return -1
	return int(niveis[n - 1])


## 0..1 do caminho até o próximo nível (1 no nível máximo).
func progresso_nivel() -> float:
	var ini := xp_do_nivel(nivel)
	var fim := xp_do_nivel(nivel + 1)
	if fim < 0:
		return 1.0
	return clampf(float(xp - ini) / float(fim - ini), 0.0, 1.0)


## XP avulso. O que o jogador faz de verdade passa por Progressao.ganhar(atividade).
func ganhar_xp(qtd: int) -> void:
	Progressao.avulso(qtd)


static func liberados_iniciais() -> Array:
	var lista: Array = []
	var ings: Dictionary = Dados.progressao.get("ingredientes", {})
	for id in Dados.ramo("lanchonete").get("ingredientes", []):
		if ings.get(id, {}).get("da_bebida", false):
			continue  # vem com a máquina
		if int(ings.get(id, {}).get("nivel", 1)) <= 1 and float(ings.get(id, {}).get("preco_liberar", 0)) <= 0:
			lista.append(id)
	return lista


static func equipamentos_iniciais() -> Array:
	var lista: Array = []
	var eqs: Dictionary = Dados.progressao.get("equipamentos", {})
	for id in eqs:
		if eqs[id].get("inicial", false):
			lista.append(id)
	return lista


## Dados de um item da progressão (ingrediente ou equipamento).
static func item_progressao(tipo: String, id: String) -> Dictionary:
	return Dados.progressao.get("ingredientes" if tipo == "ingrediente" else "equipamentos", {}).get(id, {})


func tem(tipo: String, id: String) -> bool:
	if tipo == "equipamento" and id == "aspirador" and equipamentos.has("aspirador_pro"):
		return true  # usa o mesmo gancho e substitui o básico
	return (liberados if tipo == "ingrediente" else equipamentos).has(id)


## Nível que libera um ingrediente ou equipamento pra compra.
static func nivel_item(tipo: String, id: String) -> int:
	return Progressao.nivel_pedido("ingredientes" if tipo == "ingrediente" else "equipamentos", id, int(item_progressao(tipo, id).get("nivel", 1)))


## "comprado", "em_breve", "bloqueado" (nível baixo) ou "a_venda".
func situacao(tipo: String, id: String) -> String:
	var item := item_progressao(tipo, id)
	if tem(tipo, id):
		return "comprado"
	if item.get("em_breve", false):
		return "em_breve"
	if Progressao.nivel_rede() < nivel_item(tipo, id):
		return "bloqueado"
	return "a_venda"


func preco_progressao(tipo: String, id: String) -> float:
	var item := item_progressao(tipo, id)
	return float(item.get("preco_liberar" if tipo == "ingrediente" else "preco", 0))


## Compra um ingrediente ou equipamento liberado pelo nível.
func desbloquear(tipo: String, id: String) -> bool:
	if situacao(tipo, id) != "a_venda":
		return false
	if not gastar(preco_progressao(tipo, id), "melhorias"):
		return false
	(liberados if tipo == "ingrediente" else equipamentos).append(id)
	novidades[id] = dia
	if preco_progressao(tipo, id) > 0.0:  # o que vem de graça com o ramo não é investimento
		Progressao.ganhar("desbloquear", 1, id, Progressao.xp_de_desbloquear(preco_progressao(tipo, id)))
	liberar_acompanhamentos()
	Eventos.desbloqueio.emit(tipo, id)
	Eventos.estoque_mudou.emit()
	salvar()
	return true


## Nível que a peça do catálogo pede pra aparecer à venda (1 = desde o começo).
static func nivel_movel(id_peca: String) -> int:
	return Progressao.nivel_pedido("moveis", id_peca, int(Dados.progressao.get("moveis", {}).get(id_peca, 1)),
		Progressao.antes_no_ramo(Jogo.ramo) if Dados.peca(id_peca).has("ramos") else -1)


static func nivel_do_cargo(cargo: String) -> int:
	return Progressao.nivel_pedido("funcoes", cargo, int(Dados.cfg("nivel_funcao", {}).get(cargo, 1)))


static func nivel_do_chapeu(c: Dictionary) -> int:
	return Progressao.nivel_pedido("chapeus", str(c["id"]), int(c["nivel"]))


func movel_liberado(id_peca: String) -> bool:
	var obra_pede := str(Dados.peca(id_peca).get("precisa_obra", ""))  # escada: só com o 2º andar
	if obra_pede != "" and not Obra.liberado(obra_pede):
		return false
	return (nivel_aqui() if Dados.peca(id_peca).has("ramos") else Progressao.nivel_rede()) >= nivel_movel(id_peca)


## O maior valor de `chave` entre os equipamentos comprados (ou `padrao`).
func efeito(chave: String, padrao: float) -> float:
	var valor := -INF
	var eqs: Dictionary = Dados.progressao.get("equipamentos", {})
	for id in equipamentos:
		var e: Dictionary = eqs.get(id, {}).get("efeito", {})
		if e.has(chave):
			valor = maxf(valor, float(e[chave]))
	valor = padrao if valor == -INF else valor
	return valor * (1.0 + Progressao.bonus("gorjeta") + Projetos.fidelidade("gorjeta")) if chave == "gorjeta_mult" else valor


## Ingrediente só da pizza (massa, molho de tomate, calabresa...): fica nos potes da bancada de pizza.
func eh_da_pizza(ing: String) -> bool:
	return ing in Dados.progressao.get("da_pizza", [])


## A bancada de pizza vem com massa e molho de tomate (e uma caixa de cada na geladeira, na primeira vez).
func liberar_pizza_basica() -> void:
	var novos := false
	for id in Dados.progressao.get("ingredientes", {}):
		if Dados.progressao["ingredientes"][id].get("com_bancada_pizza", false) and not liberados.has(id):
			liberados.append(id)
			estoque_estacao[id] = int(estoque_estacao.get(id, 0)) + int(Dados.produtos.get(id, {}).get("unidades_caixa", 10))
			estoque_reserva[id] = int(estoque_reserva.get(id, 0)) + 1
			novos = true
	if novos:
		Eventos.desbloqueio.emit("ingrediente", "massa")
		Eventos.estoque_mudou.emit()
		Eventos.avisar(Dados.t("aviso_pizza_bancada"), "bom")


func eh_do_chef(ing: String) -> bool:
	return bool(item_progressao("ingrediente", ing).get("do_chef", false))


## A Estação do Chef vem com o básico dela (legumes, arroz, limão...). Tilápia e bife se liberam no computador.
func liberar_do_chef() -> void:
	var novos := false
	for id in Dados.progressao.get("ingredientes", {}):
		if Dados.progressao["ingredientes"][id].get("com_estacao_chef", false) and not liberados.has(id):
			liberados.append(id)
			estoque_estacao[id] = int(estoque_estacao.get(id, 0)) + int(Dados.produtos.get(id, {}).get("unidades_caixa", 10))
			novos = true
	if novos:
		Eventos.estoque_mudou.emit()
		Eventos.avisar(Dados.t("aviso_estacao_chef"), "bom")


## A loja já teve essa peça montada? (o layout é o que vale: vender a estação tira os pratos dela do cardápio)
func tem_peca(id: String) -> bool:
	return layout.get("pecas", []).any(func(p): return str(p.get("id", "")) == id)


## Cozinhas do Mundo: o que acompanha um prato (arroz de sushi, pepino, limão...) vem junto quando a estação chega e
## o ingrediente principal dele está liberado. Uma porção da caixa já fica na estação.
func liberar_acompanhamentos(estacao := "") -> void:
	var novos: Array = []
	var receitas: Dictionary = Dados.receitas_do_ramo(ramo)
	for r in receitas:
		var est := str(receitas[r]["estacao"])
		if est != estacao and not tem_peca(est):
			continue
		var ings: Array = receitas[r]["ingredientes"]
		if ings.any(func(i): return not liberados.has(i) and not _vem_junto(i)):
			continue
		for i in ings:
			if not liberados.has(i):
				liberados.append(i)
				estoque_estacao[i] = int(estoque_estacao.get(i, 0)) + int(Dados.produtos.get(i, {}).get("unidades_caixa", 10))
				novos.append(i)
	if not novos.is_empty():
		Eventos.estoque_mudou.emit()
		Eventos.avisar(Dados.t("aviso_acompanha", {"lista": ", ".join(novos.slice(0, 3).map(func(i): return Dados.nome_ingrediente(i).to_lower())) \
			+ ("" if novos.size() <= 3 else Dados.t("aviso_acompanha_mais", {"n": novos.size() - 3}))}), "bom")


func _vem_junto(ing: String) -> bool:
	var i := item_progressao("ingrediente", ing)
	return bool(i.get("acompanha", false)) or bool(i.get("com_estacao_chef", false))


## Que móvel falta comprar pra usar esse ingrediente? ("" = nenhum)
func estacao_que_falta(ing: String) -> String:
	var ests: Array = item_progressao("ingrediente", ing).get("estacoes", [])
	if ests.is_empty() or ests.any(func(e): return tem_peca(e)):
		return ""
	return str(ests[0])


func eh_molho(ing: String) -> bool:
	return ing in Dados.progressao.get("molhos", [])


## Ingredientes nas cubas, na ordem em que foram liberados (pão no cesto e molhos nas bisnagas ficam
## fora da conta). O que não coube fica de fora até comprar cubas maiores.
func ingredientes_nas_cubas() -> Array:
	var vagas := int(efeito("cubas", 6))
	var fora: Array = Dados.progressao.get("fora_das_cubas", [])
	var lista: Array = []
	for ing in liberados:
		if fora.has(ing) or eh_molho(ing) or eh_da_pizza(ing) or item_progressao("ingrediente", ing).get("em_breve", false):
			continue
		if lista.size() < vagas:
			lista.append(ing)
	return lista


## Liberado mas sem cuba livre (avisar pra comprar cubas maiores).
func sem_cuba() -> Array:
	var nas := ingredientes_nas_cubas()
	var fora: Array = Dados.progressao.get("fora_das_cubas", [])
	var lista: Array = []
	for i in liberados:
		if not nas.has(i) and not fora.has(i) and not eh_molho(i) and not eh_da_pizza(i) \
				and not item_progressao("ingrediente", i).get("em_breve", false):
			lista.append(i)
	return lista


## O que dá pra usar agora, na ordem do ramo: pão e carne, o que está nas cubas e os molhos liberados.
func ingredientes_em_uso() -> Array:
	return _em_uso().keys()


var _em_uso_de := []  # o que decidiu a conta abaixo: mudou, refaz
var _em_uso_pronto := {}


## A mesma conta, guardada como {ingrediente: true}: cada receita do cardápio pergunta por ela, a cada cliente que chega.
func _em_uso() -> Dictionary:
	var agora := [ramo, liberados.hash(), efeito("cubas", 6)]
	if agora != _em_uso_de:
		_em_uso_de = agora
		_em_uso_pronto = {}
		for ing in _contar_em_uso():
			_em_uso_pronto[ing] = true
	return _em_uso_pronto


func _contar_em_uso() -> Array:
	var nas := ingredientes_nas_cubas()
	var fora: Array = Dados.progressao.get("fora_das_cubas", [])
	var lista: Array = []
	for ing in Dados.ramo(ramo).get("ingredientes", []):
		if not liberados.has(ing):
			continue
		if fora.has(ing) or nas.has(ing) or eh_molho(ing) or eh_da_pizza(ing):
			lista.append(ing)
	return lista


## Troca alguém de cargo, se lá couber: na loja, quem fazia uma coisa sai de cena e volta com a farda nova.
func remanejar(d: Dictionary, cargo: String) -> bool:
	if str(d.get("funcao", "")) == cargo or Carreira.em_treino(d) or not funcionarios.any(func(f): return is_same(f, d)):
		return false
	var turno := turno_com_vaga(cargo)
	if turno == "" or maxi(nivel_aqui(), Progressao.nivel_rede()) < nivel_do_cargo(cargo):
		return false
	Eventos.funcionario_saiu.emit(d)
	if turno != "dia" and Operacao.turno(d) != turno:
		d["turno"] = turno
	Carreira.mudar_cargo(d, cargo)
	Eventos.funcionario_contratado.emit(d)
	return true


func receita_disponivel(id_receita: String) -> bool:
	if nivel < int(Dados.ramo(ramo).get("cardapio", {}).get(id_receita, {}).get("nivel", 1)):
		return false  # duplo, triplo e companhia chegam com o nível da casa
	if Bebidas.receita_com_alcool(id_receita) and not Bebidas.alcool_liberado():
		return false
	if id_receita == EspecialDaCasa.ID and not EspecialDaCasa.a_venda():
		return false  # acabou um ingrediente: hoje ninguém mais pede
	var em_uso := _em_uso()
	for ing in Dados.ramo(ramo).get("cardapio", {}).get(id_receita, {}).get("ingredientes", []):
		if not em_uso.has(ing):
			return false
	return true


func receitas_disponiveis() -> Array:
	return Dados.ramo(ramo).get("cardapio", {}).keys().filter(receita_disponivel)


## Clientes atendidos que valem o XP da meta do dia.
func meta_do_dia() -> int:
	var m: Dictionary = Dados.progressao.get("meta_atendidos", {})
	return mini(int(m.get("base", 6)) + int(m.get("por_nivel", 2)) * (nivel - 1), int(m.get("maximo", 30)))


func xp_do_fechamento(lucro := 0.0) -> int:
	return Progressao.xp_do_fechamento(lucro)


# --- Fim do dia ---------------------------------------------------------------

func calcular_balanco() -> Dictionary:
	var salarios := 0.0
	for f in funcionarios:
		salarios += Carreira.salario_do_dia(f)
	var fixo := Imperio.custo_fixo(Imperio.atual())  # a filial é própria: manutenção no lugar do aluguel
	var aluguel := float(fixo["lugar"])
	var luz := float(fixo["luz"])
	var contas := aluguel + luz + salarios
	var moveis := float(registro.get("moveis", 0.0))  # móveis vendidos
	var entradas := float(registro["vendas"]) + float(registro["gorjetas"]) + moveis
	var lucro := entradas - float(registro["compras"]) - contas - float(registro.get("roubo", 0.0))
	return {
		"vendas": float(registro["vendas"]),
		"gorjetas": float(registro["gorjetas"]),
		"compras": float(registro["compras"]),
		"moveis": moveis,
		"aluguel": aluguel,
		"luz": luz,
		"salarios": salarios,
		"contas": contas,
		"roubo": float(registro.get("roubo", 0.0)),
		"lucro": lucro,
		"caixa_final": dinheiro - contas,
		"atendidos": int(registro["atendidos"]),
		"perdidos": int(registro["perdidos"]),
		"meta": meta_do_dia(),
		"bateu_meta": int(registro["atendidos"]) >= meta_do_dia(),
		"xp_clientes": int(registro.get("xp", 0)),
		"xp_fechamento": xp_do_fechamento(lucro),
	}


## Conta um feito (lanche perfeito, pizza, louça...) e entrega a conquista quando bate a meta.
func contar(chave: String, n: int = 1) -> void:
	contadores[chave] = int(contadores.get(chave, 0)) + n
	Progressao.contar(chave, n)
	Missoes.contar("feito", {"id": chave, "n": n})
	for c in Dados.progressao.get("conquistas", []):
		var id := str(c["id"])
		if conquistas.has(id) or str(c["contador"]) != chave:
			continue
		if int(contadores[chave]) >= int(c["meta"]):
			conquistas[id] = dia
			Eventos.avisar(Dados.t("conquista_ganhou", {"nome": Dados.t("conquista_" + id)}), "bom")
			Visuais.tocar("medalha" if ResourceLoader.exists(Visuais.caminho("sfx", "medalha")) else "comemoracao", -4.0)
			Progressao.ganhar("conquista", 1, "", float(c.get("xp", 30)))


## Chapéus que o nível já liberou (prêmio de nível, escolhe no vestiário).
func chapeus_liberados() -> Array:
	var lista := []
	for c in Dados.progressao.get("chapeus", []):
		if Progressao.nivel_rede() >= nivel_do_chapeu(c):
			lista.append(str(c["id"]))
	return lista


## Paga as contas, avança o dia e salva.
func fechar_dia(balanco: Dictionary) -> void:
	if int(registro.get("queimados", 0)) == 0 and int(registro.get("atendidos", 0)) >= 3:
		contar("dias_sem_queimar")
	if bool(balanco.get("bateu_meta", false)):
		contar("metas")
	Ritmo.fechar_dia(registro)
	Bairro.fechar_dia(registro)
	RedeVaral.fechar_dia(registro)
	precortado = {}  # o preparo é do dia: não vira pro outro
	dinheiro -= float(balanco["contas"])
	lancar("contas", -float(balanco["contas"]))
	Eventos.dinheiro_mudou.emit(dinheiro)
	Progressao.fechar_dia(float(balanco.get("lucro", 0.0)))
	var notas: Array = registro.get("notas", [])
	var media := 0.0
	for n in notas:
		media += float(n) / notas.size()
	var placar := DiaEspecial.placar_rival(media, notas.size())
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	Imperio.virar_dia(balanco, rng)  # as filiais trabalharam, as obras andaram e o banco cobrou
	dia += 1
	DiaEspecial.sortear(dia, Lousa.dado(rng, dia), receitas_disponiveis().filter(Cardapio.ativo))
	Lousa.virar()
	Cardapio.virou_o_dia()
	EspecialDaCasa.virou_o_dia()
	Bairro.novo_dia(rng)
	Conversas.novo_dia(rng)
	RedeVaral.novo_dia()
	if placar != "":
		evento_dia["placar_rival"] = placar
	iniciar_dia()
	salvar()


# --- Save ---------------------------------------------------------------------

func para_dict() -> Dictionary:
	return {
		"versao": int(Dados.cfg("versao_save", 1)),
		"ramo": ramo, "personagem": personagem, "dia": dia,
		"dinheiro": dinheiro, "reputacao": reputacao, "preco_mult": preco_mult,
		"estoque_estacao": estoque_estacao, "estoque_reserva": estoque_reserva,
		"funcionarios": funcionarios, "controles_toque": controles_toque, "obra": obra,
		"layout": layout, "encomendas": encomendas, "ingredientes_entrega": ingredientes_entrega,
		"xp": xp, "nivel": nivel, "progresso": progresso, "xp_versao": Progressao.VERSAO, "liberados": liberados, "equipamentos": equipamentos, "novidades": novidades,
		"fixos": fixos, "tutorial_feito": tutorial_feito, "cardapio_fora": cardapio_fora, "maestria": maestria, "selos": selos, "tema_amanha": tema_amanha, "tema_dia": tema_dia,
		"dicas_ligadas": dicas_ligadas, "gestos_vistos": gestos_vistos, "dicas_vistas": dicas_vistas, "aulas_obra": aulas_obra, "demo": demo,
		"ramo_inicial": ramo_inicial, "nome_jogador": nome_jogador, "aparencia": aparencia, "extras": extras,
		"receitas_vistas": receitas_vistas, "contadores": contadores, "conquistas": conquistas,
		"precortado": precortado, "chapeu": chapeu,
		"evento_dia": evento_dia, "rival": rival, "especial": especial, "extrato": extrato,
		"vagas": vagas, "imperio": imperio, "banco": banco, "mercadoria": mercadoria, "andamento": _andamento(),
	}


## O dia no meio, pra continuar da mesma hora: as filiais já trabalharam até ela e o dinheiro de hoje já está no caixa.
func _andamento() -> Dictionary:
	if dia <= 0 or not tutorial_feito:
		return {}
	return {"fracao": float(retomar.get("fracao", fracao_dia)), "registro": registro,
		"aberta": bool(retomar.get("aberta", fase != "fechada"))}


func de_dict(d: Dictionary) -> void:
	ramo = str(d.get("ramo", "lanchonete"))
	personagem = str(d.get("personagem", "mina"))
	dia = int(d.get("dia", 1))
	dinheiro = float(d.get("dinheiro", 0))
	reputacao = float(d.get("reputacao", 3))
	preco_mult = float(d.get("preco_mult", 1))
	estoque_estacao = _para_int(d.get("estoque_estacao", {}))
	estoque_reserva = _para_int(d.get("estoque_reserva", {}))
	funcionarios = d.get("funcionarios", [])
	obra = d.get("obra", {})
	controles_toque = int(d.get("controles_toque", -1))
	layout = d.get("layout", {})
	encomendas = d.get("encomendas", [])
	ingredientes_entrega = d.get("ingredientes_entrega", [])
	xp = int(d.get("xp", 0))
	nivel = nivel_de_xp(xp)
	progresso = {}
	# save de antes da progressão: fica com o que já usava (os 7 ingredientes do começo, bacon incluso)
	liberados = d.get("liberados", liberados_iniciais() + ["bacon"])
	equipamentos = d.get("equipamentos", equipamentos_iniciais())
	novidades = d.get("novidades", {})
	fixos = d.get("fixos", {})
	gestos_vistos = d.get("gestos_vistos", {})
	cardapio_fora = d.get("cardapio_fora", [])
	maestria = d.get("maestria", {})
	selos = d.get("selos", {})
	tema_amanha = str(d.get("tema_amanha", ""))
	tema_dia = int(d.get("tema_dia", -99))
	dicas_ligadas = bool(d.get("dicas_ligadas", true))
	dicas_vistas = d.get("dicas_vistas", {})
	aulas_obra = d.get("aulas_obra", {})
	tutorial_feito = bool(d.get("tutorial_feito", true))  # save antigo: já sabe jogar
	demo = bool(d.get("demo", false))
	ramo_inicial = str(d.get("ramo_inicial", "lanchonete"))
	nome_jogador = str(d.get("nome_jogador", ""))
	aparencia = d.get("aparencia", {})
	extras = d.get("extras", {})
	receitas_vistas = d.get("receitas_vistas", [])
	contadores = d.get("contadores", {})
	conquistas = d.get("conquistas", {})
	precortado = _para_int(d.get("precortado", {}))
	chapeu = str(d.get("chapeu", ""))
	evento_dia = d.get("evento_dia", {})
	rival = d.get("rival", {})
	especial = d.get("especial", {})
	extrato = d.get("extrato", [])
	vagas = d.get("vagas", {})
	imperio = d.get("imperio", {})
	banco = d.get("banco", {})
	Banco.juntar_caixas()
	mercadoria = d.get("mercadoria", {})
	if int(d.get("xp_versao", 1)) < 2:
		Progressao.trazer_antigo(xp)
	else:
		var meu := {"xp": xp, "nivel": d.get("nivel", nivel), "progresso": d.get("progresso", {})}
		Progressao.arrumar(meu)
		nivel = meu["nivel"]
		progresso = meu["progresso"]
	for id: String in Imperio.unidades():
		if id != Imperio.atual():
			Progressao.arrumar(Imperio.estado_de(id))
	if int(d.get("xp_versao", 1)) < 3:
		Progressao.guardar_antes()
	Cidade.definir_origem(str(Imperio.unidade(Imperio.atual()).get("terreno", "loja")))
	EspecialDaCasa.aplicar()
	iniciar_dia()
	var andou: Dictionary = d.get("andamento", {})
	registro.merge(andou.get("registro", {}), true)
	fracao_dia = float(andou.get("fracao", 0.0))
	if fracao_dia > 0.0:
		retomar = {"fracao": fracao_dia, "aberta": bool(andou.get("aberta", false)), "fila": 0, "sujeira": 0}


func salvar() -> void:
	if demo and caminho_save == CARREIRA:
		push_error("Save: a partida de testes tentou gravar em cima da carreira")
		return
	# grava do lado, confere e só então troca: se faltar bateria no meio, o jogo de antes continua inteiro
	var novo := caminho_save + ".tmp"
	var arquivo := FileAccess.open(novo, FileAccess.WRITE)
	if arquivo == null:
		push_error("Save: não conseguiu gravar")
		return
	var ok := arquivo.store_string(JSON.stringify(para_dict(), "\t"))
	arquivo.close()
	if not ok:
		push_error("Save: não conseguiu gravar (sem espaço?)")
		DirAccess.remove_absolute(novo)
		return
	if not _ler_save(caminho_save).is_empty():  # a cópia só é trocada por um arquivo que presta
		DirAccess.rename_absolute(caminho_save, copia_do_save())
	DirAccess.rename_absolute(novo, caminho_save)


## O save de antes do último: entra em cena se o principal estragar.
func copia_do_save() -> String:
	return caminho_save + ".bak"


func apagar_save() -> void:
	for c in [caminho_save, copia_do_save(), caminho_save + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func tem_save() -> bool:
	return FileAccess.file_exists(caminho_save) or FileAccess.file_exists(copia_do_save())


## {} = não existe ou está estragado.
static func _ler_save(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var j := JSON.new()  # sem gritar erro: arquivo ruim é uma resposta possível
	return j.data if j.parse(FileAccess.get_file_as_string(caminho)) == OK and j.data is Dictionary else {}


func carregar() -> bool:
	var d := _ler_save(caminho_save)
	if d.is_empty():
		d = _ler_save(copia_do_save())
		if d.is_empty():
			return false
		if FileAccess.file_exists(caminho_save):
			Eventos.avisar(Dados.t("cv_save_copia"), "ruim")
	de_dict(d)
	return true


func usar_toque() -> bool:
	if controles_toque == -1:
		return _toque_automatico
	return controles_toque == 1


static func _para_int(d: Dictionary) -> Dictionary:
	var saida := {}
	for k in d:
		saida[k] = int(d[k])
	return saida
