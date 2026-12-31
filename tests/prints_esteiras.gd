extends "res://tests/prints_correios.gd"
## Fotos das esteiras dos Correios.
## xvfb-run -a godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_esteiras.tscn -- pasta parte[,parte]
## Partes: linha, vitrine, obra, triagem, planta


func _pac(dest: String, etapa := "pronto", cont := "") -> Dictionary:
	var p := Correio.receber(Correio.sortear(loja._rng, cont, dest))
	if etapa == "pronto":
		p.merge({"etapa": "pronto", "caixa": p["tam"], "bolha": bool(p["fragil"]), "fita": "bom", "selo": dest}, true)
	return p


func _tirar(papeis: Array) -> void:
	for o in loja.pecas.duplicate():
		if str(Dados.peca(o.id_peca).get("papel", "")) in papeis:
			loja.pecas.erase(o)
			Jogo.layout["pecas"].erase(o.get_meta("dados"))
			o.queue_free()


func _por_pecas(lista: Array) -> void:
	for e: Array in lista:
		var d := {"id": e[0], "pos": [e[1], 0, e[2]], "giro": e[3] if e.size() > 3 else 0}
		if e.size() > 4:
			d.merge(e[4])
		Jogo.layout["pecas"].append(d)
		loja.colocar_peca(d)
	loja.layout_mudou()


func _linha() -> void:
	_tirar(["gaiola", "embalar", "esteira"])
	_por_pecas([["esteira_entrada", -3.5, -3.0], ["esteira_reta", -2.5, -3.0], ["esteira_desvio", -1.75, -3.0], ["esteira_saida", -1.75, -2.5, -90], ["gaiola_postal", -1.75, -1.75, 0, {"destino": "capital"}],
		["esteira_postal", -0.5, -3.0], ["esteira_curva", 1.0, -3.0], ["esteira_reta", 1.0, -2.0, -90], ["esteira_saida", 1.0, -1.25, -90], ["gaiola_postal", 1.0, -0.5, 0, {"destino": "serra"}]])
	for i in 7:
		var c: String = ["livros", "urso", "violao", "gnomo", "queijo"][i % 5]
		loja.rede.por(_pac(["serra", "capital", "litoral"][i % 3], "recebido" if i % 4 == 3 else "pronto", c), loja.rede.mapa.trechos[0], 0.0)
		await quadros(46)
	await quadros(20)
	_olhar(Vector3(-0.6, 2.45, 0.6), Vector3(-0.7, 0.3, -2.4), 72.0)
	await foto("linha_cima")
	_olhar(Vector3(-2.6, 1.55, -0.9), Vector3(-0.6, 0.5, -2.9), 66.0)
	await foto("linha_olhos")


func _vitrine() -> void:
	_tirar(["gaiola", "embalar", "esteira"])
	_por_pecas([["esteira_entrada", -3.0, -0.4], ["esteira_reta", -1.5, -0.4], ["esteira_curva", 0.0, -0.4], ["esteira_saida", 1.4, -0.4], ["esteira_juncao", -3.2, -1.9], ["esteira_desvio", -2.2, -1.9],
		["esteira_passagem", -0.4, -1.9], ["esteira_serpentina", 1.9, -2.3]])
	await quadros(10)
	_olhar(Vector3(-0.6, 2.6, 2.0), Vector3(-0.6, 0.3, -1.2), 66.0)
	await foto("vitrine")
	_olhar(Vector3(-3.0, 1.5, 0.9), Vector3(-1.9, 0.5, -1.4), 60.0)
	await foto("vitrine_perto")


func _obra() -> void:
	_tirar(["gaiola", "embalar", "esteira"])
	_por_pecas([["esteira_entrada", -3.5, -3.0], ["esteira_reta", -2.5, -3.0], ["esteira_desvio", -1.75, -3.0], ["esteira_postal", -0.5, -3.0]])
	loja.rede.por(_pac("serra"), loja.rede.mapa.trechos[0], 0.2)
	loja.abrir_obra()
	await quadros(60)
	loja.modo_obra.comprar("esteira_curva")
	await quadros(60)
	await foto("obra")
	loja.modo_obra.confirmar_selecao()
	loja.modo_obra._catalogo("esteiras")
	await quadros(120)
	await foto("obra_catalogo")


func _planta() -> void:
	remove_child(loja)
	loja.free()
	Laboratorio.sair()
	await quadros(3)
	Laboratorio.comecar("correios")
	Jogo.layout["pecas"] = (Dados.layout_inicial("correios")["plantas"][1] as Array).duplicate(true)
	Jogo.layout["ampliacao"] = 1
	Jogo.layout["lote"] = {"x": [-5.5, 5.5], "z": [-5, 7]}
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await quadros(120)
	for c in ["livros", "violao"]:
		loja.por_no_balcao(Correio.receber(Correio.sortear(loja._rng, c)), loja.com_papel("balcao")[0])
		await quadros(50)
	_olhar(Vector3(-0.9, 2.5, -2.6), Vector3(-3.6, 0.4, 0.8), 74.0)
	await foto("planta")


const MESA := [["esteira_entrada", -2.0, -1.5], ["esteira_reta", -1.0, -1.5], ["esteira_triagem", 0, -1.5], ["esteira_saida", 0.75, -1.5], ["gaiola_postal", 1.6, -1.5, -90, {"destino": "serra"}],
	["esteira_saida", 0, -2.25, 90], ["gaiola_postal", 0, -3.1, 0, {"destino": "litoral"}], ["esteira_reta", 0, -0.5, -90], ["esteira_auto", 0, 0.25, -90], ["esteira_saida", 0.5, 0.25], ["gaiola_postal", 1.35, 0.25, 0, {"destino": "capital"}],
	["esteira_saida", -0.5, 0.25, 180], ["gaiola_postal", -1.35, 0.25, 0, {"destino": "bairro"}]]


func _triagem() -> void:
	_tirar(["gaiola", "embalar", "esteira", "balcao"])
	_por_pecas(MESA)
	for i in 5:
		var p := _pac(["serra", "capital", "litoral", "bairro"][i % 4], "pronto", ["livros", "urso", "violao", "gnomo", "queijo"][i])
		if i == 3:
			p["selo"] = "litoral"
		loja.rede.por(p, loja.rede.mapa.trechos[0], 0.0)
		await quadros(46)
	await quadros(60)
	_olhar(Vector3(-1.9, 1.7, 0.4), Vector3(0.1, 0.6, -1.4), 66.0)
	await foto("triagem_mesa")
	_olhar(Vector3(1.0, 1.8, -0.9), Vector3(-0.1, 0.75, 0.2), 60.0)
	await foto("triagem_auto")
	loja.triar(loja.pecas.filter(func(o): return o.id_peca == "esteira_triagem")[0])
	await quadros(60)
	await foto("triagem_tela")
	var m: MiniTriagem = get_tree().get_first_node_in_group("palco_mini").mini
	m._escolher(1)
	await quadros(70)
	m._escolher(3)
	await quadros(12)
	await foto("triagem_tela2")
	Correio.estado()["triados"] = 90
	await quadros(60)
	m._escolher(2)
	await quadros(65)
	await foto("triagem_tela3")
