extends Node
## Pede cada visual do catálogo do jeito que o jogo pede e lista o que não existe, com quem pediu.
## godot --headless res://tests/auditoria_visuais.tscn   (sai com 1 se falta algo)
##   1. os dados: peças, ingredientes, receitas, bebidas, extras, equipe, clientes, conquistas, reforma, ferramentas;
##   2. o código: ícone, som e modelo escritos à mão nas chamadas, e todo caminho res://assets/ em src/ e data/.
## O que o jogo procura e resolve de outro jeito de propósito (voz gravada de um fixo) sai à parte, como aviso.

var _quem: Dictionary = {}  # caminho -> quem pediu primeiro
var _avisos: Dictionary = {}
var _pedidos := 0
var _dono := ""


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false}
	Jogo.caminho_save = "user://save_auditoria_%d.json" % OS.get_process_id()
	await get_tree().process_frame
	Visuais.faltando.clear()
	_pecas()
	_ingredientes()
	_receitas()
	_bebidas_e_extras()
	_gente()
	_telas()
	_montados_na_hora()
	_codigo()
	await _loja_montada()
	var lista := _quem.keys()
	lista.sort()
	print("\nAuditoria: %d pedidos, %d visuais faltando" % [_pedidos, lista.size()])
	for c in lista:
		print("  FALTA %s   <- %s" % [str(c).trim_prefix("res://"), _quem[c]])
	for c in _avisos:
		print("  aviso: %s   <- %s" % [str(c).trim_prefix("res://"), _avisos[c]])
	get_tree().quit(0 if lista.is_empty() else 1)


# --- Pedir e anotar ---------------------------------------------------------------------------------

## Anota o que o último pedido fez o Visuais marcar.
func _anotar() -> void:
	_pedidos += 1
	for c in Visuais.faltando:
		if not _quem.has(c):
			_quem[c] = _dono


func _no(v: Node) -> void:
	_anotar()
	if v == null:
		return
	if v.name == "Placeholder" or v.find_child("Placeholder*", true, false) != null:
		var id := "(bloco cinza) " + _dono
		if not _quem.has(id) and Visuais.faltando.is_empty():
			_quem[id] = _dono
	v.free()


func _icone(id: String) -> void:
	Visuais.icone(id)
	_anotar()


func _som(id: String) -> void:
	id = str(Visuais.APELIDOS_SOM.get(id, id))
	if Som.variacoes(id).is_empty():
		Visuais._marcar_faltando(Visuais.caminho("sfx", id), "sfx")
	_anotar()


func _arquivo(c: String, obrigatorio := true) -> void:
	_pedidos += 1
	if ResourceLoader.exists(c) or FileAccess.file_exists(c) or DirAccess.dir_exists_absolute(c):
		return
	if obrigatorio:
		_quem[c] = _dono
	else:
		_avisos[c] = _dono


# --- Dados --------------------------------------------------------------------------------------------

func _pecas() -> void:
	for id in Dados.construcao.get("pecas", {}):
		_dono = "peça %s (loja e foto do computador)" % id
		if bool(Dados.peca(id).get("visual_proprio", false)):
			continue  # o script monta (escada): entra em _loja_montada
		_no(Vitrine.modelo_peca(id))
	var reforma: Dictionary = Dados.construcao.get("reforma", {})
	for id in reforma.get("pinturas", {}):
		_dono = "pintura " + id
		_no(Visuais.ladrilhar("construcao", "parede_" + id, Vector3(2, 2.4, 0.1)))
		if id != "creme_cozy":  # essa usa as peças do creme de propósito (construcao.json, reforma)
			for base in ["parede_porta_", "janela_entrega_"]:
				_arquivo(Visuais.caminho("construcao", base + id))
	for id in reforma.get("pisos", {}):
		_dono = "piso " + id
		_no(Visuais.ladrilhar("construcao", "piso_" + id, Vector3(2, 0.05, 2)))
	for id in Ferramentas.MEDIDA:
		_dono = "ferramenta " + id
		_arquivo(Ferramentas.PASTA % id)
	for id in Dados.progressao.get("equipamentos", {}):
		if not Ferramentas.MEDIDA.has(id):
			_dono = "Melhorias, equipamento " + id
			_icone(id)


func _ingredientes() -> void:
	var cuba := EstacaoIngredientes.new()
	for ing in Dados.produtos:
		_dono = "ingrediente %s: caixa na mão, estante, tábua e cartão de novidade" % ing
		_no(Visuais.modelo_ingrediente(ing, Vector3(0.12, 0.04, 0.12)))
		if not (Jogo.eh_da_pizza(ing) or Jogo.eh_molho(ing) or ing in Dados.progressao.get("fora_das_cubas", []) and ing != "pao"):
			# os mesmos que Jogo.ingredientes_nas_cubas deixa passar, mais o pão
			_dono = "ingrediente %s: na cuba" % ing
			_no(cuba._peca(ing))
		_dono = "ingrediente %s: no potinho da bancada e na mão, mirando" % ing
		_no(LancheVisual._peca(ing, Jogo.ramo))
		_no(Pratos.peca(ing))
		_dono = "ingrediente %s: estoque, comanda, receita" % ing
		_icone(PainelReceita.icone_de(ing))
		_icone(ing)
		if Proteina.eh(ing):
			for ponto in ["cru", "pronto", "queimado"]:
				_dono = "proteína %s %s" % [ing, ponto]
				_no(Proteina.visual(ing, ponto))
				_icone(PainelReceita._icone_do_ponto(ing, ponto))
	cuba.free()


func _receitas() -> void:
	var r: Dictionary = Dados.ramo(Jogo.ramo)
	for id in r["cardapio"]:
		var ings: Array = r["cardapio"][id]["ingredientes"]
		var prato := Pratos.prato_da_receita(id)
		_dono = "receita " + id
		if prato == "pizza":
			var tudo := ings.duplicate()
			for ing in ["massa", "molho_tomate", "queijo"]:
				if not tudo.has(ing):
					tudo.append(ing)
			for ponto in ["cru", "assando", "pronto", "queimado"]:
				_no(PizzaVisual.criar({"coberturas": tudo, "ponto": "cru" if ponto == "assando" else ponto, "oregano": true, "seed": 1}, ponto))
		elif PratosChef.eh_receita(id):
			_no(PratosChef.louca(prato))
			for ing in ings:
				_dono = "receita %s, %s na Estação do Chef" % [id, ing]
				_no(PratosChef.modelo(ing))
			_icone("prato_" + prato)
			for passo in PratosChef.passos(prato):
				_dono = "Estação do Chef, passo " + passo
				_icone(str(TelaChef.ICONE_PASSO[passo]))
		elif Pratos.eh_novo(id):
			for ponto in ["cru", "pronto", "queimado"]:
				_no(Pratos.criar_do({"ingredientes": ings, "pontos": [ponto, ponto], "ponto": ponto}))
			for m in Pratos.PLACEHOLDER:
				_no(Pratos.modelo(m))
		else:
			_no(LancheVisual.criar_do({"ingredientes": ings}))
	for ing in r["pizza"]["pedacos"]:
		_dono = "cobertura %s na pizza (sem modelo vira rodelinha lisa)" % ing
		for estado in ["cru", "pronto"]:
			_arquivo(Visuais.caminho("produto", PizzaVisual.modelo_cobertura(ing, estado), PizzaVisual.RAMO))
	for ing in r["pizza"]["inteiro"]:
		_dono = "inteiro de %s na bancada de pizza" % ing
		var l: Array = r["pizza"]["inteiro"][ing]
		_arquivo(Visuais.caminho("produto", l[1], l[0]))


func _bebidas_e_extras() -> void:
	for id in Dados.construcao["pecas"]:
		for sabor in Dados.peca(id).get("sabores", MaquinaBebida.SABORES if str(Dados.peca(id).get("script", "")) == "maquina_bebida" else []):
			_dono = "bebida %s (%s)" % [sabor, id]
			_no(MaquinaBebida.copo(sabor))
			_no(MaquinaBebida.copo(sabor, 0.0))
			_icone(MaquinaBebida.icone(sabor))
			_dono = "louça suja de quem tomou " + sabor
			Visuais.existe("produto", PratoNaMesa.modelo_copo_sujo(sabor), Jogo.ramo)
			_anotar()
	for id in Extras.itens():
		_dono = "extra " + id
		_no(Extras.visual(id))
		_icone(PainelReceita._icone_extra(id))
	for m in ["prato_sujo", "prato_limpo", "bandeja_lanche", "punhado_palitos", "porcao_fritas", "batata_palito", "pao_cima"]:
		_dono = "louça e fritas"
		_no(Visuais.modelo("produto", m, Jogo.ramo, Vector3.ONE * 0.1))


func _gente() -> void:
	var modelos := {}
	for tipo in Dados.clientes.get("tipos", {}):
		modelos["cliente_" + str(tipo)] = "cliente " + str(tipo)
	for i in range(2, 100):
		if ResourceLoader.exists(Visuais.caminho("personagem", "cliente_normal_%d" % i)):
			modelos["cliente_normal_%d" % i] = "cliente normal"
	for f in ClientesFixos.lista():
		modelos[str(f.get("modelo", ""))] = "cliente fixo " + str(f.get("id", ""))
		_dono = "retrato do fixo " + str(f.get("id", ""))
		_arquivo("res://" + str(f.get("retrato", "")))
		_dono = "voz gravada do fixo (sem ela, o resmungo)"
		_arquivo(ClientesFixos.voz(f), false)
	for id in modelos:
		_dono = modelos[id]
		_arquivo(Visuais.caminho("personagem", id))
		_dono = str(modelos[id]) + ", sentado à mesa"
		_arquivo(Visuais.caminho("personagem_sentado", id))
	for funcao in Jogo.FUNCOES:
		for sexo in ["f", "m"]:
			_dono = "funcionário %s %s" % [funcao, sexo]
			var id: String = "funcionario_" + str(funcao) + ("" if sexo == Jogo.SEXO_BASE[funcao] else "_" + sexo)
			_arquivo(Visuais.caminho("personagem", id), id == "funcionario_" + str(funcao))
	for id in ["seu_bigode", Fiscal.MODELO]:
		_dono = "personagem " + id
		_arquivo(Visuais.caminho("personagem", id))


func _telas() -> void:
	for c in Dados.progressao.get("conquistas", []):
		_dono = "conquista (tela de Conquistas)"
		_icone("conquista_" + str(c["id"]))
	for c in Dados.progressao.get("chapeus", []):
		_dono = "chapéu (tela de Conquistas e retrato do chef)"
		_icone("chapeu_" + str(c["id"]))
		_arquivo(Visuais.caminho("produto", "chapeu_" + str(c["id"]), "uniforme"))
	for tabela: Dictionary in [Tema.SINAIS, TelaComputador.ICONE_ABA, Hud.ICONE_AVISO, Vinheta.ICONE_PADRAO, TelaChef.ICONE_PASSO, PainelReceita.PASSO_DO_FOGO]:
		for k in tabela:
			_dono = "ícone de tabela da interface (%s)" % k
			_icone(tabela[k])
	for id in ["abrir", "fechar", "meta", "nivel", "primeiro"]:
		_dono = "vinheta " + id
		_arquivo(Vinheta.PASTA % id)
	for modo in ["primeira", "inclinada", "cima"]:
		_dono = "botão da câmera"
		_icone("camera_" + modo)
	for id in ["pizza_cru", "pizza_ponto", "pizza_queimado", "pastel_cru", "pastel_ponto", "pastel_queimado", "asinha_cru", "asinha_ponto", "asinha_queimado"]:
		_dono = "painel da receita, no fogo"
		_icone(id)
	for humor in ["grave", "medio", "agudo", "bravo", "feliz", "surpreso"]:
		_dono = "voz do cliente"
		_som("resmungo_" + humor)
	for nota in ["perfeito", "bom", "torto"]:
		_dono = "nota dos minijogos"
		_som("encaixe_" + nota)
	for id in Loja.VOLUME_AMBIENTE:
		_dono = "som ambiente"
		_som(id)


# --- Código ---------------------------------------------------------------------------------------------

## Que argumento de cada função é o nome do ícone ou do som.
const DE_ICONE := {"Visuais.icone": 0, "Tema.botao_icone": 0, "Tema.por_icone": 1, "_linha_icone": 1, "imagem": 0, "_seta": 0}
const DE_SOM := {"tocar": 0, "tocar_em": 0, "SonsGerados.som": 0, "Som.som": 0, "criar_laco": 0, "_laco": -1}


func _montados_na_hora() -> void:
	_dono = "computador da loja"
	for id in TelaComputador.APPS:
		_arquivo(TelaComputador.PASTA_PC % ("app_" + id), false)  # sem o PNG, o ícone é desenhado (glifo)
	for id in ["cursor", "papel_parede"]:
		_arquivo(TelaComputador.PASTA_PC % id, false)
	for fim in ["", "_vazia"]:
		_arquivo(TelaComputador.ESTRELA % fim)
	_dono = "vinheta de troca de dia"
	for id in ["toldo", "argolas", "manha", "noite"]:
		_arquivo(TransicaoDia.PASTA % id)
	_dono = "canal da TV"
	for id in DecoracaoViva.CANAIS:
		_arquivo("res://assets/texturas/tv_%s_quadros.png" % id)
	_dono = "sujeira do Dia 0"
	for tipo in VisualSujeira.TIPOS:
		if VisualSujeira.TIPOS[tipo].has("textura"):
			_arquivo("res://assets/texturas/dia0/%s.png" % VisualSujeira.TIPOS[tipo]["textura"])
	_dono = "moto do delivery"
	for id in ["moto", "moto_entregador"]:
		_arquivo("res://assets/modelos/veiculos/%s.glb" % id)


func _codigo() -> void:
	var caminho_re := RegEx.create_from_string("res://assets/[A-Za-z0-9_./\\- ]+")
	var icone_re := RegEx.create_from_string("\"(?:icone|passo)\"\\]?\\s*[:=]\\s*\"([a-z_0-9]+)\"")
	var fora_re := RegEx.create_from_string(" in \\[[^\\]]*\\](?!:)")
	var laco_re := RegEx.create_from_string("for id in \\[([^\\]]+)\\]:")
	for c in _arquivos("res://src", ".gd") + _arquivos("res://data", ".json"):
		var linhas := FileAccess.get_file_as_string(c).split("\n")
		for n in linhas.size():
			var linha := linhas[n]
			if linha.strip_edges().begins_with("#"):
				continue
			_dono = "%s:%d" % [str(c).trim_prefix("res://"), n + 1]
			for m in caminho_re.search_all(linha):
				var fim := linha.substr(m.get_end(), 1)
				if not fim in ["%", "{", "*"]:  # caminho montado na hora: os dados acima cobrem
					_arquivo(m.get_string().strip_edges())
			if not c.ends_with(".gd") or linha.begins_with("func ") or linha.begins_with("static func "):
				continue
			for m in icone_re.search_all(linha):
				_icone(m.get_string(1))
			linha = fora_re.sub(linha, "", true)  # x in ["a", "b"]: é comparação, não nome de arquivo
			for f in DE_ICONE:
				for id in _nomes(linha, f, DE_ICONE[f]):
					_icone(id)
			for f in DE_SOM:
				for id in _nomes(linha, f, DE_SOM[f]):
					_som(id)
			var laco := laco_re.search(linha)  # for id in ["a", "b"]: ... Som.criar_laco(id)
			if laco != null and "criar_laco" in "\n".join(linhas.slice(n, n + 4)):
				for id in _textos(laco.get_string(1)):
					_som(id)
			_modelo_escrito(linha)


## Visuais.modelo/existe("categoria", "id", ramo...) com os nomes escritos na chamada.
func _modelo_escrito(linha: String) -> void:
	for f in ["Visuais.modelo", "Visuais.existe", "Visuais.ladrilhar"]:
		var args := _args(linha, f)
		if args.size() < 2 or not args[0].begins_with("\"") or not RegEx.create_from_string("^\"[a-z_0-9]+\"$").search(args[1]):
			continue
		var ramo := Jogo.ramo
		if args.size() > 2 and args[2] == "PizzaVisual.RAMO":
			ramo = PizzaVisual.RAMO
		elif args.size() > 2 and args[2].length() > 2 and args[2].begins_with("\""):
			ramo = args[2].trim_prefix("\"").trim_suffix("\"")
		var cat := args[0].trim_prefix("\"").trim_suffix("\"")
		var id := args[1].trim_prefix("\"").trim_suffix("\"")
		if cat == "sfx":
			_som(id)
		else:
			Visuais.existe(cat, id, ramo)
			_anotar()


## Os nomes escritos no argumento `qual` da chamada (os dois lados de um "a" if x else "b"); -1 = em qualquer argumento.
func _nomes(linha: String, funcao: String, qual: int) -> Array:
	var args := _args(linha, funcao)
	if qual >= args.size():
		return []
	var parte := " ".join(args) if qual < 0 else args[qual]
	var fora := RegEx.create_from_string("\\w+\\([^()]*\\([^()]*\\)[^()]*\\)|\\w+\\([^()]*\\)|\\[\"[^\"]*\"\\]|(==|!=|in) \"[^\"]*\"|\"[^\"]*\" (\\+|%|in|:)|\"[^\"]*\":")
	return _textos(fora.sub(parte, "", true))


func _textos(t: String) -> Array:
	return RegEx.create_from_string("\"([a-z][a-z0-9_]*[a-z0-9])\"").search_all(t).map(func(m): return m.get_string(1))


## Argumentos de uma chamada, separados nas vírgulas de fora.
func _args(linha: String, funcao: String) -> PackedStringArray:
	var saida: PackedStringArray = []
	var i := linha.find(funcao + "(")
	if i < 0 or (i > 0 and not "." in funcao and (linha[i - 1].is_valid_identifier() or linha[i - 1] == "_")):
		return saida
	i += funcao.length() + 1
	var nivel := 0
	var texto := false
	var atual := ""
	while i < linha.length():
		var ch := linha[i]
		if ch == "\"":
			texto = not texto
		elif not texto and ch in "([{":
			nivel += 1
		elif not texto and ch in ")]}":
			if nivel == 0:
				break
			nivel -= 1
		if ch == "," and not texto and nivel == 0:
			saida.append(atual.strip_edges())
			atual = ""
		else:
			atual += ch
		i += 1
	saida.append(atual.strip_edges())
	return saida


func _arquivos(pasta: String, fim: String) -> Array:
	var saida: Array = []
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(fim):
			saida.append(pasta + "/" + f)
	for d in DirAccess.get_directories_at(pasta):
		saida.append_array(_arquivos(pasta + "/" + d, fim))
	return saida


# --- A loja de verdade, com tudo liberado ---------------------------------------------------------------

func _loja_montada() -> void:
	_dono = "a loja montada, com tudo liberado e estoque de tudo"
	Dados.config["tutorial"] = false
	for ing in Dados.produtos:
		if not Jogo.liberados.has(ing):
			Jogo.liberados.append(ing)
		Jogo.estoque_reserva[ing] = 2
	add_child(Loja.new())
	for i in 30:
		await get_tree().process_frame
	_anotar()
