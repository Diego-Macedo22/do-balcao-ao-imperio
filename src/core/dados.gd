extends Node
## Carrega os arquivos de data/*.json (conteúdo do jogo) e oferece os textos no idioma escolhido.
##
## Idiomas: o português (data/textos_ptbr.json) é a referência. Cada outro idioma tem dois arquivos:
## - data/textos_<id>.json: as mesmas chaves do português. Chave que faltar aparece em português, nunca vazia;
## - data/conteudo_<id>.json: o que tem texto fora dali (falas dos clientes, cores e materiais, ruas do delivery).
## - data/textos/<modulo>_<ptbr|en|es>.json: textos de um sistema novo no arquivo dele, juntados aos de cima.
## Texto novo: ponha nos três arquivos e rode fontes_dados/conferir_idiomas.py. Quem guarda texto num nó que
## fica na tela (HUD, etiqueta 3D) escuta `idioma_mudou` e escreve de novo.

signal idioma_mudou

const IDIOMAS := {"pt": "Português (Brasil)", "en": "English", "es": "Español"}  # cada um no próprio nome
const IDIOMA_PADRAO := "pt"

static var arquivo_opcoes := "user://opcoes.cfg"  # idioma e acessibilidade (Acesso); os testes trocam

var idioma := IDIOMA_PADRAO
var trocar_verde := false  # cores para daltônicos: o "bom" vira azul na tela, e as instruções dizem azul (Acesso)

var config: Dictionary = {}
var ramos: Dictionary = {}
var produtos: Dictionary = {}
var clientes: Dictionary = {}
var clientes_fixos: Dictionary = {}  # da Marin: nome, modelo, corações, falas
var familia: Dictionary = {}  # as visitas da família: quem vem, quando e o que ensina (Escola)
var funcionarios: Dictionary = {}
var textos: Dictionary = {}
var construcao: Dictionary = {}
var acabamentos: Dictionary = {}  # madeiras, metais, tintas... que o jogador escolhe pros móveis
var negociacao: Dictionary = {}
var progressao: Dictionary = {}
var niveis_antigos: Dictionary = {}  # em que nível cada coisa abria até a 0.10.1 (Progressao.nivel_pedido: saves antigos não perdem nada)
var evolucao: Dictionary = {}  # o que dá XP, metas dos marcos e recompensas de nível (Progressao)
var imperio: Dictionary = {}  # filiais, terrenos, banco e o nível de cada sistema (Imperio, Banco)
var identidade: Dictionary = {}  # fachada, letreiro e emblema de cada ramo (Identidade)
var negocios: Dictionary = {}  # os ramos da empresa (Negocio)
var varejo: Dictionary = {}  # ramo de varejo -> produtos, marcas, fornecedores, setores... (data/varejo/<ramo>.json)
var pesca: Dictionary = {}  # data/pesca.json
var praia: Dictionary = {}  # data/quiosque.json (_juntar_praia)
var mundo: Dictionary = {}  # Cozinhas do Mundo: estações, ingredientes e pratos (entram no cardápio em _juntar_mundo)
var bebidas: Dictionary = {}  # Bebidas


func _enter_tree() -> void:
	carregar()


func carregar() -> void:
	config = _ler("res://data/config.json")
	ramos = _ler("res://data/ramos.json")
	produtos = _ler("res://data/produtos.json")
	clientes = _ler("res://data/clientes.json")
	clientes_fixos = _ler("res://data/clientes_fixos.json")
	familia = _ler("res://data/familia.json")
	funcionarios = _ler("res://data/funcionarios.json")
	construcao = _ler("res://data/construcao.json")
	acabamentos = _ler("res://data/acabamentos.json")
	negociacao = _ler("res://data/negociacao.json")
	progressao = _ler("res://data/progressao.json")
	niveis_antigos = _ler("res://data/niveis_antigos.json")
	evolucao = _ler("res://data/evolucao.json")
	mundo = _ler("res://data/pratos_mundo.json")
	bebidas = _ler("res://data/bebidas.json")
	imperio = _ler("res://data/imperio.json")
	negocios = _ler("res://data/negocios.json")
	identidade = _ler("res://data/identidade.json")
	var compartilha := {}
	for id: String in negocios:
		if not id.begins_with("_") and str(negocios[id].get("motor", "")) == "varejo":
			varejo[id] = _ler("res://data/varejo/%s.json" % id)
			var moveis := _ler("res://data/varejo/moveis_%s.json" % id)  # os móveis do ramo entram no catálogo
			(construcao["pecas"] as Dictionary).merge(moveis.get("pecas", {}), true)
			(progressao["moveis"] as Dictionary).merge(moveis.get("niveis", {}), true)
			compartilha[id] = moveis.get("compartilha", [])
		elif not id.begins_with("_") and str(negocios[id].get("motor", "")) == "correios":  # papelaria e móveis no mesmo arquivo
			var d := _ler("res://data/%s.json" % id)
			varejo[id] = d.get("varejo", {})
			(construcao["pecas"] as Dictionary).merge(d.get("pecas", {}), true)
			(progressao["moveis"] as Dictionary).merge(d.get("niveis", {}), true)
			compartilha[id] = d.get("compartilha", [])
	var est := _ler("res://data/estacoes.json")  # as estações de serviço de cada ramo (fontes_dados/estacoes.py)
	(construcao["pecas"] as Dictionary).merge(est.get("pecas", {}), true)
	(progressao["moveis"] as Dictionary).merge(est.get("niveis", {}), true)
	var rob := _ler("res://data/robotica.json")  # a oficina de robôs (fontes_dados/robotica.py)
	(construcao["pecas"] as Dictionary).merge(rob.get("pecas", {}), true)
	(progressao["moveis"] as Dictionary).merge(rob.get("niveis", {}), true)
	(evolucao["atividades"] as Dictionary).merge(rob.get("atividades", {}), true)
	for id: String in compartilha:  # gôndola, arara, provador...: o móvel de um ramo que serve pra outro
		for peca_id: String in compartilha[id]:
			var p: Dictionary = construcao["pecas"].get(peca_id, {})
			if p.has("ramos") and not (p["ramos"] as Array).has(id):
				(p["ramos"] as Array).append(id)
	_juntar_mundo()
	_juntar_praia()
	_juntar_bebidas()
	var cfg := ConfigFile.new()
	cfg.load(arquivo_opcoes)
	definir_idioma(str(cfg.get_value("geral", "idioma", IDIOMA_PADRAO)), false)


# --- Idioma -----------------------------------------------------------------------------------------

## Troca o idioma na hora (quem está na tela escuta `idioma_mudou`) e guarda a escolha no aparelho.
func definir_idioma(id: String, salvar := true) -> void:
	if not IDIOMAS.has(id):
		id = IDIOMA_PADRAO
	idioma = id
	textos = _ler("res://data/textos_ptbr.json")
	_juntar_modulos("ptbr")
	var outro := {}
	if id != IDIOMA_PADRAO:
		textos.merge(_ler("res://data/textos_%s.json" % id), true)
		_juntar_modulos(id)
		outro = _ler("res://data/conteudo_%s.json" % id)
	_traduzir_conteudo(outro)
	if salvar:
		var cfg := ConfigFile.new()
		cfg.load(arquivo_opcoes)
		cfg.set_value("geral", "idioma", id)
		cfg.save(arquivo_opcoes)
	idioma_mudou.emit()


func _juntar_modulos(id: String) -> void:
	for arq in DirAccess.get_files_at("res://data/textos"):
		if arq.ends_with("_%s.json" % id):
			textos.merge(_ler("res://data/textos/" + arq), true)


## Falas, nomes de cor e ruas: volta pro português do arquivo e põe a tradução por cima ({} = fica o português).
func _traduzir_conteudo(novo: Dictionary) -> void:
	var cli := _ler("res://data/clientes.json")
	for k: String in cli:
		if k.begins_with("falas_"):
			clientes[k] = (novo.get("clientes", {}) as Dictionary).get(k, cli[k])
	var originais := {}
	for f in _ler("res://data/clientes_fixos.json").get("fixos", []):
		originais[f["id"]] = f
	for f in clientes_fixos.get("fixos", []):
		var t: Dictionary = (novo.get("clientes_fixos", {}) as Dictionary).get(f["id"], {})
		for k in ["falas", "modificacao_fixa"]:
			f[k] = t.get(k, originais[f["id"]][k])
	var aca := _ler("res://data/acabamentos.json")
	for fam in acabamentos.get("familias", {}):
		var t: Dictionary = (novo.get("familias", {}) as Dictionary).get(fam, {})
		for cor in acabamentos["familias"][fam]:
			if acabamentos["familias"][fam][cor] is Dictionary:
				acabamentos["familias"][fam][cor]["nome"] = t.get(cor, aca["familias"][fam][cor]["nome"])
	for c in acabamentos.get("componentes", {}):
		if acabamentos["componentes"][c] is Dictionary and acabamentos["componentes"][c].has("nome"):
			acabamentos["componentes"][c]["nome"] = (novo.get("componentes", {}) as Dictionary).get(c, aca["componentes"][c]["nome"])
	if config.has("delivery"):
		config["delivery"]["ruas"] = novo.get("ruas", _ler("res://data/config.json")["delivery"]["ruas"])


## Instrução que manda esperar o "verde" diz a cor que está mesmo na tela. Cheiro-verde e caldo verde são comida.
const INSTRUCOES := ["mini_", "mv_mini_", "chef_", "tut_", "dica_", "ajuda_", "prof_", "receitas_pass", "obra_dica", "aula_", "corte_"]


func _cor_na_tela(chave: String, texto: String) -> String:
	if not INSTRUCOES.any(func(p): return chave.begins_with(p)):
		return texto
	if chave.begins_with("obra_dica") or chave.begins_with("aula_"):  # na obra, o "não cabe" vermelho vira laranja
		var par: Array = {"en": ["red", "orange"], "es": ["rojo", "naranja"]}.get(idioma, ["vermelho", "laranja"])
		texto = RegEx.create_from_string("(?<![\\w-])%s(?![\\w-])" % par[0]).sub(texto, par[1], true)  # palavra inteira: "pared" não é "red"
	var troca: Array = {"en": ["green", "blue"]}.get(idioma, ["verde", "azul"])
	var r := RegEx.create_from_string("(?i)(?<![\\w-])%s(?![\\w-])" % troca[0])
	var saida := ""
	var de := 0
	for m in r.search_all(texto):
		var nova: String = troca[1]
		if m.get_string()[0] != m.get_string()[0].to_lower():
			nova = nova.capitalize()
		saida += texto.substr(de, m.get_start() - de) + nova
		de = m.get_end()
	return saida + texto.substr(de)


## Põe os pratos do mundo no cardápio, nos produtos, na progressão e no estoque: daqui pra frente são pratos como os outros.
func _juntar_mundo() -> void:
	var r: Dictionary = ramos.get("lanchonete", {})
	var ings: Dictionary = mundo.get("ingredientes", {})
	for id in ings:
		var i: Dictionary = ings[id]
		produtos[id] = {"ramo": "lanchonete", "custo_caixa": i["custo_caixa"], "unidades_caixa": i["unidades_caixa"],
			"cor_placeholder": i["cor"], "altura": i["tam"][1], "prato": "chef"}
		progressao["ingredientes"][id] = {"nivel": i["nivel"], "preco_liberar": i["preco_liberar"], "preco_no_lanche": 0.0,
			"do_chef": true, "estacoes": i["estacoes"], "acompanha": int(i["preco_liberar"]) == 0}
		(progressao["fora_das_cubas"] as Array).append(id)
		(r["ingredientes"] as Array).append(id)
	for id in mundo.get("estacoes", {}):
		progressao["moveis"][id] = mundo["estacoes"][id]["nivel"]
	for id in mundo.get("receitas", {}):
		var q: Dictionary = mundo["receitas"][id]
		r["cardapio"][id] = {"prato": id, "ingredientes": q["ingredientes"], "preco": q["preco"], "peso": q["peso"],
			"estacao": q["estacao"], "cozinha": q["cozinha"], "tirar": q.get("tirar", [])}
		r["chef"]["passos"][id] = q["passos"]
		r["chef"]["lugares"][id] = q.get("lugares", {})


## Quiosque (data/quiosque.json): um ramo inteiro na mesma forma dos outros. As receitas entram também em `mundo`, que é de
## onde a estação, os minijogos e o visual do prato leem; quem lista a cozinha da casa filtra por `do_ramo`.
func _juntar_praia() -> void:
	pesca = _ler("res://data/pesca.json")
	(evolucao["atividades"] as Dictionary).merge(pesca["atividades"], true)
	praia = _ler("res://data/quiosque.json")
	(evolucao["atividades"] as Dictionary).merge(praia["atividades"], true)
	var r: Dictionary = praia["ramo"]
	negocios["quiosque"] = praia["negocio"]
	ramos["quiosque"] = r
	(construcao["pecas"] as Dictionary).merge(praia["pecas"], true)
	for secao: String in praia["imperio"]:
		if not imperio.has(secao):
			imperio[secao] = {}
		(imperio[secao] as Dictionary).merge(praia["imperio"][secao], true)
	for secao: String in praia["funcionarios"]:
		(funcionarios[secao] as Dictionary).merge(praia["funcionarios"][secao], true)
	for secao: String in praia["config"]:
		(config[secao] as Dictionary).merge(praia["config"][secao], true)
	for id: String in praia["ingredientes"]:
		var i: Dictionary = praia["ingredientes"][id]
		mundo["ingredientes"][id] = i
		produtos[id] = {"ramo": "quiosque", "custo_caixa": i["custo_caixa"], "unidades_caixa": i["unidades_caixa"],
			"cor_placeholder": i["cor"], "altura": i["tam"][1], "prato": "chef"}
		progressao["ingredientes"][id] = {"nivel": i["nivel"], "preco_liberar": i["preco_liberar"], "preco_no_lanche": 0.0,
			"do_chef": true, "estacoes": i["estacoes"], "acompanha": int(i["preco_liberar"]) == 0}
		(progressao["fora_das_cubas"] as Array).append(id)
	r["ingredientes"] = praia["ingredientes"].keys() + praia["do_mundo"]
	for id: String in praia["estacoes"]:
		mundo["estacoes"][id] = praia["estacoes"][id]
		progressao["moveis"][id] = praia["estacoes"][id]["nivel"]
	(progressao["moveis"] as Dictionary).merge(praia["niveis"], true)
	for id: String in praia["receitas"]:
		var q: Dictionary = praia["receitas"][id]
		mundo["receitas"][id] = q
		r["cardapio"][id] = {"prato": id, "ingredientes": q["ingredientes"], "preco": q["preco"], "peso": q["peso"], "nivel": q.get("nivel", 1),
			"estacao": q["estacao"], "cozinha": q["cozinha"], "tirar": q.get("tirar", []), "drink": q.get("drink", false), "alcool": q.get("alcool", false)}
		if q.has("par_de"):  # a versão sem álcool de um drink: pesa pouco ao lado do par, e o que ele pesava sem ele (Bebidas.aplicar)
			(r["cardapio"][id] as Dictionary).merge({"par_de": q["par_de"], "peso_com": q["peso"], "peso_so": q["peso_so"]})
		r["chef"]["passos"][id] = q["passos"]
		r["chef"]["lugares"][id] = q.get("lugares", {})


## As receitas de estação deste ramo ({id: receita}); sem ramo escrito, é da lanchonete.
func receitas_do_ramo(id_ramo: String) -> Dictionary:
	var r := {}
	for id: String in mundo.get("receitas", {}):
		if str(mundo["receitas"][id].get("ramo", "lanchonete")) == id_ramo:
			r[id] = mundo["receitas"][id]
	return r


## Copo, xarope, galão, polpa: ingredientes que chegam com a máquina de bebida (Bebidas.liberar).
func _juntar_bebidas() -> void:
	for id: String in bebidas.get("insumos", {}):
		var i: Dictionary = bebidas["insumos"][id]
		produtos[id] = {"ramo": "lanchonete", "custo_caixa": i["custo_caixa"], "unidades_caixa": i["unidades_caixa"],
			"cor_placeholder": i["cor"], "altura": i["altura"], "bebida": true}
		if not (progressao["ingredientes"] as Dictionary).has(id):
			progressao["ingredientes"][id] = {"nivel": 1, "preco_liberar": 0, "preco_no_lanche": 0.0, "da_bebida": true, "acompanha": true}
			(progressao["fora_das_cubas"] as Array).append(id)
		for r: String in ramos:
			if ramos[r] is Dictionary and ramos[r].has("cardapio") and not (ramos[r]["ingredientes"] as Array).has(id):
				(ramos[r]["ingredientes"] as Array).append(id)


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


## Texto da tela pela chave, no idioma escolhido. Se faltar, sai em português; se nem lá tiver, a própria chave.
func t(chave: String, args: Dictionary = {}) -> String:
	var texto := str(textos.get(chave, chave))
	if trocar_verde:
		texto = _cor_na_tela(chave, texto)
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


## 1234.5 -> "1.234,50"; em inglês, "1,234.50". A moeda continua o real.
func reais(valor: float) -> String:
	var milhar := "," if idioma == "en" else "."
	var negativo := valor < 0.0
	var centavos := int(round(absf(valor) * 100.0))
	var inteiro := str(centavos / 100)
	var com_pontos := ""
	while inteiro.length() > 3:
		com_pontos = milhar + inteiro.right(3) + com_pontos
		inteiro = inteiro.left(inteiro.length() - 3)
	return ("-" if negativo else "") + inteiro + com_pontos + ("." if idioma == "en" else ",") + "%02d" % (centavos % 100)


## 3.5 -> "3,5" (em inglês, "3.5").
func decimal(valor: float, casas := 1) -> String:
	var s := "%.*f" % [casas, valor]
	return s if idioma == "en" else s.replace(".", ",")
