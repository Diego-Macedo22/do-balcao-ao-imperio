class_name Aquecedor
extends Node
## Lê com calma, em segundo plano, o que ia travar o jogo se fosse lido na hora: os pratos que a loja serve (juntar as malhas de
## um deles pela primeira vez é o mais caro), os ícones das comandas, o modelo de cada cliente (em pé e sentado), o rosto dele
## (piscar, ficar sério, zangar) e a medida de quem senta. Um pedaço por vez; quando a loja enche, está tudo na memória.
## Quem precisar antes da vez lê na hora, como sempre: aqui ninguém espera ninguém.

const PAUSA := 0.08  # s entre um pedaço e outro

var fila: Array = []  # [o quê, id]: "icone", "prato" ou a categoria do modelo de gente
var _lendo := ""  # caminho que está vindo do disco
var _agora: Array = []
var _espera := 1.5  # deixa a loja aparecer primeiro


static func modelos_de_cliente() -> Array:
	var ids: Array = []
	for tipo in Dados.clientes["tipos"]:
		for id in Cliente.modelos_do_tipo(tipo):
			ids.append(id)
	for f in ClientesFixos.lista():
		var id := str(f.get("modelo", ""))
		if id != "" and not ids.has(id):
			ids.append(id)
	return ids


func iniciar(loja: Loja) -> Aquecedor:
	name = "Aquecedor"
	if not Jogo.receitas_disponiveis().is_empty():
		var receitas := loja.receitas_possiveis()
		var ings := {}
		for r in receitas:
			for ing in Dados.ramo(Jogo.ramo)["cardapio"][r].get("ingredientes", []):
				ings[PainelReceita.icone_de(ing)] = true
				ings[ing] = true  # o trilho de comandas usa o desenho cru, não o do ponto
		for b in loja.sabores_disponiveis():
			ings[MaquinaBebida.icone(str(b))] = true
		for x in loja.extras_disponiveis():
			ings[PainelReceita._icone_extra(str(x))] = true
		for i in ["pao", "pao_cima", "fritas", "acao_cortar", "pra_viagem", "recusar", "certo", "acao_lixo", "chapeu_bone", "paciencia", "info", "alerta"] \
				+ (Embalagens.cfg().get("tamanhos", {}) as Dictionary).keys().map(func(t): return "tam_" + str(t)):
			ings[i] = true
		fila.append_array(ings.keys().map(func(i): return ["icone", i]))
		fila.append_array(receitas.map(func(r): return ["prato", r]))
	if Negocio.atual().eh_varejo():
		fila.append(["carga", ""])
	for categoria in ["personagem", "personagem_sentado"]:
		for id in modelos_de_cliente():
			if ResourceLoader.exists(Visuais.caminho(categoria, id)):
				fila.append([categoria, id])
	return self


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	if _lendo != "":
		var como := ResourceLoader.load_threaded_get_status(_lendo)
		if como == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if como == ResourceLoader.THREAD_LOAD_LOADED:
			Visuais.guardar_cena(_lendo, ResourceLoader.load_threaded_get(_lendo))
		_lendo = ""
		_espera = PAUSA
		return
	if not _agora.is_empty():
		_preparar(_agora[0], _agora[1])
		_agora = []
		_espera = PAUSA
		return
	if fila.is_empty():
		queue_free()
		return
	_agora = fila.pop_front()
	if _agora[0] in ["icone", "prato", "carga"]:
		return
	var c := Visuais.caminho(_agora[0], _agora[1])
	if not Visuais.tem_cena(c) and ResourceLoader.load_threaded_request(c) == OK:
		_lendo = c


## Monta um boneco escondido só pra deixar prontas as contas que valem pra todos os iguais.
func _preparar(categoria: String, id: String) -> void:
	if categoria == "icone":
		Visuais.icone_do_jogo(id)
		return
	if categoria == "carga":  # o que a equipe da loja esportiva carrega
		ModeloMercadoria.malha_tipo("carrinho_reposicao", Negocio.atual().cor(), Color.WHITE)
		Visuais.modelo("entrega", "caixa_m", "", Vector3(0.42, 0.42, 0.46), {"cor": Color("#C89B62")}).free()
		return
	if categoria == "prato":
		LancheVisual.criar_do({"tipo": "lanche", "receita": id, "ingredientes": Dados.ramo(Jogo.ramo)["cardapio"][id].get("ingredientes", []),
			"pontos_carne": ["ponto"], "chef": PratosChef.eh_receita(id), "prato": PratosChef.tipo_da_receita(id)}).free()
		return
	var m := Visuais.modelo(categoria, id, "", Vector3(0.6, 1.6, 0.6))
	m.visible = false
	add_child(m)
	Cara.fechar_olhos(m, true)
	Cara.ficar_serio(m, true)
	Cara.fechar_olhos(m, false)
	Cara.zangar(m, true)
	if categoria == "personagem_sentado":
		PoseSentado.medir(m, id)
	m.queue_free()
