extends Node
## Carrega os arquivos de data/*.json (conteúdo do jogo) e oferece os textos traduzidos.

var config: Dictionary = {}
var ramos: Dictionary = {}
var produtos: Dictionary = {}
var clientes: Dictionary = {}
var clientes_fixos: Dictionary = {}  # da Marin: nome, modelo, corações, falas
var funcionarios: Dictionary = {}
var textos: Dictionary = {}
var construcao: Dictionary = {}
var acabamentos: Dictionary = {}  # madeiras, metais, tintas... que o jogador escolhe pros móveis
var negociacao: Dictionary = {}
var progressao: Dictionary = {}


func _enter_tree() -> void:
	carregar()


func carregar() -> void:
	config = _ler("res://data/config.json")
	ramos = _ler("res://data/ramos.json")
	produtos = _ler("res://data/produtos.json")
	clientes = _ler("res://data/clientes.json")
	clientes_fixos = _ler("res://data/clientes_fixos.json")
	funcionarios = _ler("res://data/funcionarios.json")
	textos = _ler("res://data/textos_ptbr.json")
	construcao = _ler("res://data/construcao.json")
	acabamentos = _ler("res://data/acabamentos.json")
	negociacao = _ler("res://data/negociacao.json")
	progressao = _ler("res://data/progressao.json")


## Dados de uma peça do catálogo de construção (vazio se não existir).
func peca(id: String) -> Dictionary:
	return construcao.get("pecas", {}).get(id, {})


## Layout inicial do ramo (cópia, pode mexer à vontade).
func layout_inicial(id_ramo: String) -> Dictionary:
	return _ler("res://data/layouts/%s.json" % id_ramo).duplicate(true)


func _ler(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		push_error("Dados: não abriu %s" % caminho)
		return {}
	var conteudo = JSON.parse_string(arquivo.get_as_text())
	if typeof(conteudo) != TYPE_DICTIONARY:
		push_error("Dados: JSON inválido em %s" % caminho)
		return {}
	return conteudo


## Texto da tela pela chave do textos_ptbr.json. Se faltar, mostra a própria chave.
func t(chave: String, args: Dictionary = {}) -> String:
	var texto := str(textos.get(chave, chave))
	if args.is_empty():
		return texto
	return texto.format(args)


func cfg(chave: String, padrao = null):
	return config.get(chave, padrao)


func ramo(id: String) -> Dictionary:
	return ramos.get(id, {})


func nome_ingrediente(id: String) -> String:
	return t("ing_" + id)


func nome_receita(id: String) -> String:
	if id == EspecialDaCasa.ID:
		return EspecialDaCasa.nome()
	return t("receita_" + id)


## 1234.5 -> "1.234,50" (dinheiro no formato brasileiro)
func reais(valor: float) -> String:
	var negativo := valor < 0.0
	var centavos := int(round(absf(valor) * 100.0))
	var inteiro := str(centavos / 100)
	var com_pontos := ""
	while inteiro.length() > 3:
		com_pontos = "." + inteiro.right(3) + com_pontos
		inteiro = inteiro.left(inteiro.length() - 3)
	return ("-" if negativo else "") + inteiro + com_pontos + ",%02d" % (centavos % 100)
