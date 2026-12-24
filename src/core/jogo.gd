extends Node
## Estado do jogo (dinheiro, dia, estoque, equipe), economia do dia e save.

var caminho_save: String = "user://save.json"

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
var controles_toque: int = -1  # -1 automático, 0 desligado, 1 ligado
var vista := "primeira"  # "primeira" (pessoa) ou "cima" (câmera de cima, inclinada)
var mostrar_desempenho: bool = false  # FPS, triângulos e draw calls na tela (não é salvo)
var xp: int = 0
var nivel: int = 1
var liberados: Array = []  # ingredientes que a loja já pode usar (data/progressao.json)
var equipamentos: Array = []  # melhorias compradas
var novidades: Dictionary = {}  # id -> dia em que foi comprado (selo "novo!" por um dia)
var tutorial_feito := false  # passou (ou pulou) o tutorial da primeira partida
var demo := false  # partida de demonstração: começa com dinheiro e nível pra testar tudo
var fixos: Dictionary = {}  # cliente fixo -> {visitas, dia (última vinda), ultima_nota}
var fase: String = "fechada"  # fechada, aberta, fechando, balanco
var registro: Dictionary = {}  # contabilidade do dia em andamento
var receitas_vistas: Array = []  # receitas que já chegaram com o cartão "Receita nova!"
var contadores: Dictionary = {}  # perfeitos, pizzas, louça lavada... (conquistas)
var obra: Dictionary = {}  # missões da mestre de obras: {"feitas": [...], "liberados": [...]} (Obra)
var conquistas: Dictionary = {}  # id -> dia em que ganhou
var precortado: Dictionary = {}  # ingrediente -> porções já cortadas de manhã (vão direto pro lanche)
var chapeu := ""  # chapéu escolhido no vestiário ("" = sem)
var evento_dia: Dictionary = {}  # o que muda hoje (DiaEspecial): crítico, rush, chuva, festival, fiscal
var rival: Dictionary = {}  # o rival do outro lado da rua ({} = ainda não abriu)
var bairro: Dictionary = {}  # o que o bairro lembra: vínculos, fiado, promessas, boatos e fama (Bairro)
var amanha: Dictionary = {}  # o dia seguinte já sorteado, com a escolha da lousa (Lousa)
var retomar: Dictionary = {}  # dia interrompido no meio: a loja continua da mesma hora ({} = dia novo)
var andamento: Callable  # a Loja diz a hora e o dinheiro ainda no balcão na hora de salvar
var especial: Dictionary = {}  # especial da casa criado pelo jogador ({nome, ingredientes, preco})


func _ready() -> void:
	Controles.configurar()
	iniciar_dia()


## com_dia_zero: o jogo novo começa no Dia 0 (loja abandonada pra limpar e mobiliar; ver DiaZero).
func novo_jogo(p_personagem: String, com_dia_zero := false) -> void:
	var r := Dados.ramo("lanchonete")
	ramo = "lanchonete"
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
	liberados = liberados_iniciais()
	equipamentos = equipamentos_iniciais()
	novidades = {}
	fixos = {}
	tutorial_feito = false
	demo = false
	receitas_vistas = []
	contadores = {}
	conquistas = {}
	precortado = {}
	chapeu = ""
	evento_dia = {}
	rival = {}
	especial = {}
	bairro = {}
	amanha = {}
	retomar = {}
	EspecialDaCasa.aplicar()
	if com_dia_zero:
		preparar_dia_zero()
	iniciar_dia()
	salvar()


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
func aplicar_demo() -> void:
	var cfg: Dictionary = Dados.cfg("demo", {})
	demo = true
	dinheiro = float(cfg.get("dinheiro", 3000))
	xp = xp_do_nivel(int(cfg.get("nivel", 4)))
	nivel = nivel_de_xp(xp)
	# demo é pra testar: as obras já vêm liberadas (cômodo, pátio e 2º andar)
	obra = {"feitas": cfg.get("obra_feitas", []).duplicate(), "liberados": cfg.get("obra_liberados", []).duplicate()}
	for ing in cfg.get("ingredientes", []):
		if not liberados.has(ing):
			liberados.append(ing)
			estoque_estacao[ing] = int(Dados.produtos.get(ing, {}).get("unidades_caixa", 10))  # já começa nas cubas/potes
	var extras: Array = cfg.get("pecas_extras", [])
	if not extras.is_empty():
		layout = Dados.layout_inicial(ramo)
		# a demo já vem com a loja ampliada: cozinha funda, com espaço pro forno de pizza e a bancada de massa
		var amp := int(cfg.get("ampliacao", 0))
		var lista: Array = layout.get("ampliacoes", [])
		if amp > 0 and amp < lista.size():
			var z0 := float(layout["lote"]["z"][0])
			layout["lote"] = (lista[amp]["lote"] as Dictionary).duplicate(true)
			layout["ampliacao"] = amp
			var dz := float(layout["lote"]["z"][0]) - z0
			for p in layout["pecas"]:
				var pos: Array = p.get("pos", [0, 0, 0])
				if float(pos[2]) < float(layout.get("z_cozinha", -1.8)) - 0.05 and not str(p["id"]).begins_with("parede_"):
					pos[2] = float(pos[2]) + dz
		for p in extras:
			(layout["pecas"] as Array).append((p as Dictionary).duplicate(true))
	salvar()


func iniciar_dia() -> void:
	registro = {
		"vendas": 0.0, "gorjetas": 0.0, "compras": 0.0,
		"atendidos": 0, "perdidos": 0, "notas": [], "xp": 0,
		"reputacao_inicio": reputacao,
		"clientes": [],  # [{nome, receita, nota, gorjeta, etapas}] pro resumo do dia
		"queimados": 0,
	}
	mudar_fase("fechada")


func mudar_fase(nova: String) -> void:
	fase = nova
	Eventos.fase_mudou.emit(fase)


# --- Dinheiro -----------------------------------------------------------------

func receber(valor: float, tipo: String = "vendas") -> void:
	dinheiro += valor
	registro[tipo] = float(registro.get(tipo, 0.0)) + valor
	lancar(tipo, valor)
	Eventos.dinheiro_mudou.emit(dinheiro)


func gastar(valor: float, tipo: String = "compras") -> bool:
	if dinheiro < valor:
		Eventos.avisar(Dados.t("sem_dinheiro"), "ruim")
		return false
	dinheiro -= valor
	registro[tipo] = float(registro.get(tipo, 0.0)) + valor
	lancar(tipo, -valor)
	Eventos.dinheiro_mudou.emit(dinheiro)
	return true


## Devolução de uma compra que não deu certo: desfaz o gasto (não é venda nem outra compra).
func devolver(valor: float, tipo: String = "compras") -> void:
	dinheiro += valor
	registro[tipo] = float(registro.get(tipo, 0.0)) - valor
	lancar(tipo, valor)
	Eventos.dinheiro_mudou.emit(dinheiro)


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
	return snappedf(base * preco_mult * Lousa.mult_preco(), 0.5)


# --- Estoque ------------------------------------------------------------------

func comprar_caixa(ingrediente: String) -> bool:
	var custo := float(Dados.produtos.get(ingrediente, {}).get("custo_caixa", 0))
	if not gastar(custo, "compras"):
		return false
	estoque_reserva[ingrediente] = int(estoque_reserva.get(ingrediente, 0)) + 1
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
	var cap := capacidade_estacao()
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


## Unidades que cabem na cuba de cada ingrediente (as refrigeradas guardam mais).
func capacidade_estacao() -> int:
	return int(round(float(Dados.ramo(ramo).get("capacidade_estacao", 20)) * float(efeito("capacidade_mult", 1.0))))


func repor_estacao(ingrediente: String) -> void:
	var cap := capacidade_estacao()
	var unidades := int(Dados.produtos.get(ingrediente, {}).get("unidades_caixa", 10))
	estoque_estacao[ingrediente] = mini(cap, int(estoque_estacao.get(ingrediente, 0)) + unidades)
	Eventos.estoque_mudou.emit()


# --- Clientes e reputação ------------------------------------------------------

func registrar_atendimento(nota: float) -> void:
	registro["atendidos"] = int(registro["atendidos"]) + 1
	(registro["notas"] as Array).append(nota)
	_ajustar_reputacao(nota)
	if dia == 1 and int(registro["atendidos"]) == 1:
		Eventos.marco.emit("primeiro")
	if int(registro["atendidos"]) == meta_do_dia():
		Eventos.marco.emit("meta")
	ganhar_xp(int(round(nota * float(Dados.progressao.get("xp_por_nota", 10)))))


## Cliente fixo veio hoje (chegando) ou foi atendido (com nota): o histórico decide se ele volta e o que lembra.
func registrar_fixo(id: String, nota := -1.0) -> void:
	var h: Dictionary = fixos.get(id, {"visitas": 0})
	if nota < 0.0:
		if h.has("dia"):
			h["antes"] = h["dia"]  # a visita anterior: ele sabe se foi ontem ou faz tempo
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
	return base * fator_preco / fator_rep * calma_do_comeco()


## Os primeiros dias são mais calmos (dá tempo de aprender): clientes mais espaçados.
func calma_do_comeco() -> float:
	var lista: Array = Dados.cfg("calma_primeiros_dias", [2.2, 1.6, 1.25])
	return float(lista[dia - 1]) if dia >= 1 and dia <= lista.size() else 1.0


## Quantos clientes cabem na loja ao mesmo tempo (menos nos primeiros dias).
func max_clientes() -> int:
	var lista: Array = Dados.cfg("max_clientes_primeiros_dias", [3, 4, 5])
	var maximo := int(Dados.cfg("max_clientes_na_loja", 7))
	return mini(int(lista[dia - 1]), maximo) if dia >= 1 and dia <= lista.size() else maximo


# --- Equipe -------------------------------------------------------------------

const FUNCOES := ["cozinheiro", "atendente", "garcom", "zelador", "entregador"]


## Sexo do modelo-base de cada função (a Marin fez a versão do outro sexo de cada um).
const SEXO_BASE := {"cozinheiro": "f", "atendente": "f", "garcom": "m", "zelador": "m", "entregador": "m"}


## Modelo do funcionário: o da função ou, se o sexo for o outro e o modelo existir, funcionario_<funcao>_<sexo>.
static func modelo_funcionario(funcao_id: String, sexo: String) -> String:
	var base := "funcionario_" + funcao_id
	if sexo == "" or sexo == str(SEXO_BASE.get(funcao_id, sexo)):
		return base
	var outro := base + "_" + sexo
	return outro if ResourceLoader.exists(Visuais.caminho("personagem", outro, "")) else base


## Sexos que a função tem modelo pra mostrar.
static func sexos_da_funcao(funcao_id: String) -> Array:
	var base := str(SEXO_BASE.get(funcao_id, "m"))
	var outro := "f" if base == "m" else "m"
	if modelo_funcionario(funcao_id, outro) != "funcionario_" + funcao_id:
		return [base, outro]
	return [base]


func gerar_candidato(rng: RandomNumberGenerator, funcao_id := "cozinheiro") -> Dictionary:
	var sexos := sexos_da_funcao(funcao_id)
	var sexo: String = sexos[rng.randi() % sexos.size()]
	var nomes: Array = Dados.funcionarios.get("nomes_" + sexo, Dados.funcionarios.get("nomes", ["Fulano"]))
	var traits: Array = Dados.funcionarios.get("traits", {}).keys()
	var trait_id: String = traits[rng.randi() % traits.size()]
	var funcao: Dictionary = Dados.funcionarios["funcoes"][funcao_id]
	var mult := float(Dados.funcionarios["traits"][trait_id].get("salario_mult", 1.0))
	return {
		"nome": nomes[rng.randi() % nomes.size()],
		"trait": trait_id,
		"funcao": funcao_id,
		"sexo": sexo,
		"salario": roundf(float(funcao.get("salario_base", 30)) * mult),
	}


## Já tem alguém dessa função? (um de cada por enquanto)
func tem_funcionario(funcao_id: String) -> bool:
	return funcionarios.any(func(f): return str(f.get("funcao", "cozinheiro")) == funcao_id)


func contratar(candidato: Dictionary) -> void:
	funcionarios.append(candidato)
	Eventos.funcionario_contratado.emit(candidato)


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


func ganhar_xp(qtd: int) -> void:
	if qtd <= 0:
		return
	xp += qtd
	registro["xp"] = int(registro.get("xp", 0)) + qtd
	var antes := nivel
	nivel = nivel_de_xp(xp)
	Eventos.xp_mudou.emit(xp, nivel)
	for n in range(antes + 1, nivel + 1):
		Eventos.nivel_subiu.emit(n)
		for c in Dados.progressao.get("chapeus", []):
			if int(c["nivel"]) == n:  # prêmio de nível: chapéu novo no vestiário
				Eventos.avisar(Dados.t("aviso_chapeu_novo", {"chapeu": Dados.t("chapeu_" + str(c["id"]))}), "bom")


static func liberados_iniciais() -> Array:
	var lista: Array = []
	var ings: Dictionary = Dados.progressao.get("ingredientes", {})
	for id in Dados.ramo("lanchonete").get("ingredientes", []):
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
	return (liberados if tipo == "ingrediente" else equipamentos).has(id)


## "comprado", "em_breve", "bloqueado" (nível baixo) ou "a_venda".
func situacao(tipo: String, id: String) -> String:
	var item := item_progressao(tipo, id)
	if tem(tipo, id):
		return "comprado"
	if item.get("em_breve", false):
		return "em_breve"
	if nivel < int(item.get("nivel", 1)):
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
	Eventos.desbloqueio.emit(tipo, id)
	Eventos.estoque_mudou.emit()
	salvar()
	return true


## Nível que a peça do catálogo pede pra aparecer à venda (1 = desde o começo).
static func nivel_movel(id_peca: String) -> int:
	return int(Dados.progressao.get("moveis", {}).get(id_peca, 1))


func movel_liberado(id_peca: String) -> bool:
	var obra_pede := str(Dados.peca(id_peca).get("precisa_obra", ""))  # escada: só com o 2º andar
	if obra_pede != "" and not Obra.liberado(obra_pede):
		return false
	return nivel >= nivel_movel(id_peca)


## O maior valor de `chave` entre os equipamentos comprados (ou `padrao`).
func efeito(chave: String, padrao: float) -> float:
	var valor := -INF
	var eqs: Dictionary = Dados.progressao.get("equipamentos", {})
	for id in equipamentos:
		var e: Dictionary = eqs.get(id, {}).get("efeito", {})
		if e.has(chave):
			valor = maxf(valor, float(e[chave]))
	return padrao if valor == -INF else valor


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
	var nas := ingredientes_nas_cubas()
	var fora: Array = Dados.progressao.get("fora_das_cubas", [])
	var lista: Array = []
	for ing in Dados.ramo(ramo).get("ingredientes", []):
		if not liberados.has(ing):
			continue
		if fora.has(ing) or nas.has(ing) or eh_molho(ing) or eh_da_pizza(ing):
			lista.append(ing)
	return lista


## `em_uso`: passe a lista pronta pra conferir várias receitas de uma vez (calcular custa).
func receita_disponivel(id_receita: String, em_uso: Array = []) -> bool:
	if em_uso.is_empty():
		em_uso = ingredientes_em_uso()
	for ing in Dados.ramo(ramo).get("cardapio", {}).get(id_receita, {}).get("ingredientes", []):
		if not em_uso.has(ing):
			return false
	return true


func receitas_disponiveis() -> Array:
	return Dados.ramo(ramo).get("cardapio", {}).keys().filter(receita_disponivel.bind(ingredientes_em_uso()))


## Clientes atendidos que valem os 50 XP da meta do dia.
func meta_do_dia() -> int:
	var m: Dictionary = Dados.progressao.get("meta_atendidos", {})
	return mini(int(m.get("base", 6)) + int(m.get("por_nivel", 2)) * (nivel - 1), int(m.get("maximo", 30)))


func xp_do_fechamento() -> int:
	var total := int(Dados.progressao.get("xp_por_dia", 25))
	if int(registro.get("atendidos", 0)) >= meta_do_dia():
		total += int(Dados.progressao.get("xp_meta", 50))
	return total


# --- Fim do dia ---------------------------------------------------------------

func calcular_balanco() -> Dictionary:
	var r := Dados.ramo(ramo)
	var salarios := 0.0
	for f in funcionarios:
		salarios += float(f.get("salario", 0))
	var aluguel := float(r.get("aluguel_dia", 0))
	var luz := float(r.get("luz_dia", 0))
	var contas := aluguel + luz + salarios
	var moveis := float(registro.get("moveis", 0.0))  # móveis vendidos
	var bairro_dia := float(registro.get("bairro", 0.0))  # encomendas e agrados de freguês
	var melhorias := float(registro.get("melhorias", 0.0))
	var multas := float(registro.get("multas", 0.0))
	var entradas := float(registro["vendas"]) + float(registro["gorjetas"]) + moveis + bairro_dia
	return {
		"vendas": float(registro["vendas"]),
		"gorjetas": float(registro["gorjetas"]),
		"compras": float(registro["compras"]),
		"moveis": moveis,
		"aluguel": aluguel,
		"luz": luz,
		"salarios": salarios,
		"contas": contas,
		"bairro": bairro_dia, "melhorias": melhorias, "multas": multas,
		"fiado": float(registro.get("fiado", 0.0)), "cortesia": float(registro.get("cortesia", 0.0)),
		"lucro": entradas - float(registro["compras"]) - melhorias - multas - contas,
		"caixa_final": dinheiro - contas,
		"atendidos": int(registro["atendidos"]),
		"perdidos": int(registro["perdidos"]),
		"meta": meta_do_dia(),
		"bateu_meta": int(registro["atendidos"]) >= meta_do_dia(),
		"xp_clientes": int(registro.get("xp", 0)),
		"xp_fechamento": xp_do_fechamento(),
	}


## Conta um feito (lanche perfeito, pizza, louça...) e entrega a conquista quando bate a meta.
func contar(chave: String, n: int = 1) -> void:
	contadores[chave] = int(contadores.get(chave, 0)) + n
	for c in Dados.progressao.get("conquistas", []):
		var id := str(c["id"])
		if conquistas.has(id) or str(c["contador"]) != chave:
			continue
		if int(contadores[chave]) >= int(c["meta"]):
			conquistas[id] = dia
			Eventos.avisar(Dados.t("conquista_ganhou", {"nome": Dados.t("conquista_" + id)}), "bom")
			Visuais.tocar("medalha" if ResourceLoader.exists(Visuais.caminho("sfx", "medalha")) else "comemoracao", -4.0)
			ganhar_xp(int(c.get("xp", 30)))


## Chapéus que o nível já liberou (prêmio de nível, escolhe no vestiário).
func chapeus_liberados() -> Array:
	var lista := []
	for c in Dados.progressao.get("chapeus", []):
		if nivel >= int(c["nivel"]):
			lista.append(str(c["id"]))
	return lista


## Paga as contas, avança o dia e salva.
func fechar_dia(balanco: Dictionary) -> void:
	if int(registro.get("queimados", 0)) == 0 and int(registro.get("atendidos", 0)) >= 3:
		contar("dias_sem_queimar")
	if bool(balanco.get("bateu_meta", false)):
		contar("metas")
	precortado = {}  # o preparo é do dia: não vira pro outro
	dinheiro -= float(balanco["contas"])
	lancar("contas", -float(balanco["contas"]))
	Eventos.dinheiro_mudou.emit(dinheiro)
	ganhar_xp(xp_do_fechamento())
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	Lousa.preparar(rng, receitas_disponiveis())  # a loja já sorteou no fechamento; aqui é só garantia
	Bairro.fechar_dia(registro)
	dia += 1
	Lousa.virar(dia)
	Bairro.novo_dia(rng)
	iniciar_dia()
	salvar()


# --- Save ---------------------------------------------------------------------

func para_dict() -> Dictionary:
	return {
		"versao": int(Dados.cfg("versao_save", 1)),
		"ramo": ramo, "personagem": personagem, "dia": dia,
		"dinheiro": dinheiro, "reputacao": reputacao, "preco_mult": preco_mult,
		"estoque_estacao": estoque_estacao, "estoque_reserva": estoque_reserva,
		"funcionarios": funcionarios, "controles_toque": controles_toque, "vista": vista, "obra": obra,
		"layout": layout, "encomendas": encomendas, "ingredientes_entrega": ingredientes_entrega,
		"xp": xp, "liberados": liberados, "equipamentos": equipamentos, "novidades": novidades,
		"fixos": fixos, "tutorial_feito": tutorial_feito, "demo": demo,
		"receitas_vistas": receitas_vistas, "contadores": contadores, "conquistas": conquistas,
		"precortado": precortado, "chapeu": chapeu,
		"evento_dia": evento_dia, "rival": rival, "especial": especial, "extrato": extrato,
		"bairro": bairro, "amanha": amanha, "em_andamento": _em_andamento(),
	}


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
	vista = str(d.get("vista", "primeira"))
	layout = d.get("layout", {})
	encomendas = d.get("encomendas", [])
	ingredientes_entrega = d.get("ingredientes_entrega", [])
	xp = int(d.get("xp", 0))
	nivel = nivel_de_xp(xp)
	# save de antes da progressão: fica com o que já usava (os 7 ingredientes do começo, bacon incluso)
	liberados = d.get("liberados", liberados_iniciais() + ["bacon"])
	equipamentos = d.get("equipamentos", equipamentos_iniciais())
	novidades = d.get("novidades", {})
	fixos = d.get("fixos", {})
	tutorial_feito = bool(d.get("tutorial_feito", true))  # save antigo: já sabe jogar
	demo = bool(d.get("demo", false))
	receitas_vistas = d.get("receitas_vistas", [])
	contadores = d.get("contadores", {})
	conquistas = d.get("conquistas", {})
	precortado = _para_int(d.get("precortado", {}))
	chapeu = str(d.get("chapeu", ""))
	evento_dia = d.get("evento_dia", {})
	rival = d.get("rival", {})
	especial = d.get("especial", {})
	extrato = d.get("extrato", [])
	bairro = d.get("bairro", {})
	amanha = d.get("amanha", {})
	EspecialDaCasa.aplicar()
	iniciar_dia()
	# dia interrompido (fechou o app, voltou pro menu): continua da mesma hora, com o que já foi vendido
	retomar = d.get("em_andamento", {})
	if retomar.get("so_contas", false):  # nem abriu a porta: só o que já comprou hoje
		registro.merge(retomar.get("registro", {}), true)
		retomar = {}
	if not retomar.is_empty():
		registro.merge(retomar.get("registro", {}), true)
		for k in ["atendidos", "perdidos", "xp", "queimados"]:
			registro[k] = int(registro.get(k, 0))


## Com a loja aberta, o save leva a hora e as contas do dia: recarregar não repete o dia já faturado.
func _em_andamento() -> Dictionary:
	if fase == "fechada":
		if retomar.is_empty():  # comprou antes de abrir: entra nas contas do dia mesmo se recarregar
			return {"so_contas": true, "registro": registro.duplicate(true)}
		var r := retomar.duplicate(true)  # carregou e ainda não abriu a porta: continua valendo
		r["registro"] = registro.duplicate(true)
		return r
	var a := {"fase": fase, "registro": registro.duplicate(true), "tempo": 0.0}
	if andamento.is_valid():
		a.merge(andamento.call(), true)
	return a


func salvar() -> void:
	# grava num arquivo do lado e só troca no fim: desligar o celular no meio não estraga o save
	var texto := JSON.stringify(para_dict(), "\t")
	var tmp := caminho_save + ".tmp"
	var arquivo := FileAccess.open(tmp, FileAccess.WRITE)
	if arquivo == null:
		push_error("Save: não conseguiu gravar")
		return
	arquivo.store_string(texto)
	arquivo.close()
	if FileAccess.file_exists(caminho_save):
		DirAccess.rename_absolute(caminho_save, copia_do_save())
	DirAccess.rename_absolute(tmp, caminho_save)


## A demo salva em outro arquivo, pra nunca passar por cima do jogo de verdade.
func usar_save_da_demo(sim: bool) -> void:
	var fim := "_demo.json"
	if sim and not caminho_save.ends_with(fim):
		caminho_save = caminho_save.trim_suffix(".json") + fim
	elif not sim and caminho_save.ends_with(fim):
		caminho_save = caminho_save.trim_suffix(fim) + ".json"


## O save anterior, guardado do lado: vale se o principal vier estragado.
func copia_do_save() -> String:
	return caminho_save + ".bak"


func tem_save() -> bool:
	return FileAccess.file_exists(caminho_save) or FileAccess.file_exists(copia_do_save())


func _ler_save(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var json := JSON.new()  # (parse_string encheria o log de erro com um arquivo cortado)
	if json.parse(FileAccess.get_file_as_string(caminho)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data


func carregar() -> bool:
	var d := _ler_save(caminho_save)
	if d.is_empty():
		d = _ler_save(copia_do_save())
	if d.is_empty():
		return false
	de_dict(d)
	return true


func usar_toque() -> bool:
	if controles_toque == -1:
		return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	return controles_toque == 1


static func _para_int(d: Dictionary) -> Dictionary:
	var saida := {}
	for k in d:
		saida[k] = int(d[k])
	return saida
