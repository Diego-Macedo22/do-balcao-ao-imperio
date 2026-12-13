extends Node
## Estado do jogo (dinheiro, dia, estoque, equipe), economia do dia e save.

var caminho_save: String = "user://save.json"

var ramo: String = "lanchonete"
var personagem: String = "mina"
var dia: int = 1
var dinheiro: float = 0.0
var reputacao: float = 3.0
var preco_mult: float = 1.0
var estoque_estacao: Dictionary = {}  # ingrediente -> unidades na estação
var estoque_reserva: Dictionary = {}  # ingrediente -> caixas na geladeira
var funcionarios: Array = []  # [{nome, trait, funcao, salario}]
var encomendas: Array = []  # ids de móveis comprados e ainda não montados (a caminho ou na caixa)
var layout: Dictionary = {}  # peças da loja; vazio = layout inicial do ramo (data/layouts)
var controles_toque: int = -1  # -1 automático, 0 desligado, 1 ligado
var mostrar_desempenho: bool = false  # FPS, triângulos e draw calls na tela (não é salvo)
var fase: String = "fechada"  # fechada, aberta, fechando, balanco
var registro: Dictionary = {}  # contabilidade do dia em andamento


func _ready() -> void:
	Controles.configurar()
	iniciar_dia()


func novo_jogo(p_personagem: String) -> void:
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
	encomendas = []
	layout = {}
	iniciar_dia()
	salvar()


func iniciar_dia() -> void:
	registro = {
		"vendas": 0.0, "gorjetas": 0.0, "compras": 0.0,
		"atendidos": 0, "perdidos": 0, "notas": [],
		"reputacao_inicio": reputacao,
	}
	mudar_fase("fechada")


func mudar_fase(nova: String) -> void:
	fase = nova
	Eventos.fase_mudou.emit(fase)


# --- Dinheiro -----------------------------------------------------------------

func receber(valor: float, tipo: String = "vendas") -> void:
	dinheiro += valor
	registro[tipo] = float(registro.get(tipo, 0.0)) + valor
	Eventos.dinheiro_mudou.emit(dinheiro)


func gastar(valor: float, tipo: String = "compras") -> bool:
	if dinheiro < valor:
		Eventos.avisar(Dados.t("sem_dinheiro"), "ruim")
		return false
	dinheiro -= valor
	registro[tipo] = float(registro.get(tipo, 0.0)) + valor
	Eventos.dinheiro_mudou.emit(dinheiro)
	return true


func preco_receita(id_receita: String) -> float:
	var cardapio: Dictionary = Dados.ramo(ramo).get("cardapio", {})
	var base := float(cardapio.get(id_receita, {}).get("preco", 0))
	return snappedf(base * preco_mult, 0.5)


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
func ingrediente_para_repor() -> String:
	var melhor := ""
	var menor := 1 << 30
	for ing in Dados.ramo(ramo).get("ingredientes", []):
		if int(estoque_reserva.get(ing, 0)) > 0 and not estacao_cheia(ing):
			var qtd := int(estoque_estacao.get(ing, 0))
			if qtd < menor:
				menor = qtd
				melhor = ing
	return melhor


func estacao_cheia(ingrediente: String) -> bool:
	var cap := int(Dados.ramo(ramo).get("capacidade_estacao", 20))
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


func repor_estacao(ingrediente: String) -> void:
	var cap := int(Dados.ramo(ramo).get("capacidade_estacao", 20))
	var unidades := int(Dados.produtos.get(ingrediente, {}).get("unidades_caixa", 10))
	estoque_estacao[ingrediente] = mini(cap, int(estoque_estacao.get(ingrediente, 0)) + unidades)
	Eventos.estoque_mudou.emit()


# --- Clientes e reputação ------------------------------------------------------

func registrar_atendimento(nota: float) -> void:
	registro["atendidos"] = int(registro["atendidos"]) + 1
	(registro["notas"] as Array).append(nota)
	_ajustar_reputacao(nota)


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
	return base * fator_preco / fator_rep


# --- Equipe -------------------------------------------------------------------

func gerar_candidato(rng: RandomNumberGenerator) -> Dictionary:
	var nomes: Array = Dados.funcionarios.get("nomes", ["Fulano"])
	var traits: Array = Dados.funcionarios.get("traits", {}).keys()
	var trait_id: String = traits[rng.randi() % traits.size()]
	var funcao: Dictionary = Dados.funcionarios["funcoes"]["cozinheiro"]
	var mult := float(Dados.funcionarios["traits"][trait_id].get("salario_mult", 1.0))
	return {
		"nome": nomes[rng.randi() % nomes.size()],
		"trait": trait_id,
		"funcao": "cozinheiro",
		"salario": roundf(float(funcao.get("salario_base", 30)) * mult),
	}


func contratar(candidato: Dictionary) -> void:
	funcionarios.append(candidato)
	Eventos.funcionario_contratado.emit(candidato)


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
	var entradas := float(registro["vendas"]) + float(registro["gorjetas"]) + moveis
	return {
		"vendas": float(registro["vendas"]),
		"gorjetas": float(registro["gorjetas"]),
		"compras": float(registro["compras"]),
		"moveis": moveis,
		"aluguel": aluguel,
		"luz": luz,
		"salarios": salarios,
		"contas": contas,
		"lucro": entradas - float(registro["compras"]) - contas,
		"caixa_final": dinheiro - contas,
		"atendidos": int(registro["atendidos"]),
		"perdidos": int(registro["perdidos"]),
	}


## Paga as contas, avança o dia e salva.
func fechar_dia(balanco: Dictionary) -> void:
	dinheiro -= float(balanco["contas"])
	Eventos.dinheiro_mudou.emit(dinheiro)
	dia += 1
	iniciar_dia()
	salvar()


# --- Save ---------------------------------------------------------------------

func para_dict() -> Dictionary:
	return {
		"versao": int(Dados.cfg("versao_save", 1)),
		"ramo": ramo, "personagem": personagem, "dia": dia,
		"dinheiro": dinheiro, "reputacao": reputacao, "preco_mult": preco_mult,
		"estoque_estacao": estoque_estacao, "estoque_reserva": estoque_reserva,
		"funcionarios": funcionarios, "controles_toque": controles_toque,
		"layout": layout, "encomendas": encomendas,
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
	controles_toque = int(d.get("controles_toque", -1))
	layout = d.get("layout", {})
	encomendas = d.get("encomendas", [])
	iniciar_dia()


func salvar() -> void:
	var arquivo := FileAccess.open(caminho_save, FileAccess.WRITE)
	if arquivo == null:
		push_error("Save: não conseguiu gravar")
		return
	arquivo.store_string(JSON.stringify(para_dict(), "\t"))


func tem_save() -> bool:
	return FileAccess.file_exists(caminho_save)


func carregar() -> bool:
	if not tem_save():
		return false
	var arquivo := FileAccess.open(caminho_save, FileAccess.READ)
	var d = JSON.parse_string(arquivo.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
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
