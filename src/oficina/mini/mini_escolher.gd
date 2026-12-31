class_name MiniEscolher
extends MiniOficina
## Montar o que o freguês pediu: uma opção de cada fileira, olhando o pedido e a verba. O computador pra estudar, a roupa da festa,
## o kit de quem vai acampar. Os temas estão em data/servicos/escolhas.json: colunas = [{id, itens: [{id, modelo, cores, tags, preco}]}],
## pedidos = [{id, quer: [tags], evita: [tags], verba}]. cfg: tema, pedido (id ou nada: sorteia).

static var _temas: Dictionary = {}

var _pedido: Dictionary = {}
var _colunas: Array = []
var _itens: Array = []  # {c, d, p, no, placa}
var _escolhido: Dictionary = {}  # coluna -> índice em _itens
var _total: Label3D


static func temas() -> Dictionary:
	if _temas.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/escolhas.json"))
		_temas = j if j is Dictionary else {}
	return _temas


func comecar() -> void:
	var t: Dictionary = temas().get(str(cfg.get("tema", "")), {})
	var ps: Array = t.get("pedidos", [])
	_pedido = ps[_rng.randi() % ps.size()]
	for p: Dictionary in ps:
		if p["id"] == cfg.get("pedido", ""):
			_pedido = p
	_colunas = t["colunas"]
	var n := _colunas.size()
	for c in n:
		var itens: Array = (_colunas[c]["itens"] as Array).duplicate()
		itens.shuffle()
		# três opções, e uma delas serve sempre
		var serve: Array = itens.filter(_serve)
		var tres: Array = [serve[0]] if not serve.is_empty() else [itens[0]]
		for x in itens:
			if tres.size() < 3 and not tres.has(x):
				tres.append(x)
		tres.shuffle()
		var z := lerpf(-0.17, 0.21, c / maxf(n - 1.0, 1.0))
		for k in tres.size():
			var d: Dictionary = tres[k]
			var p := centro() + Vector3(-0.21 + k * 0.245, 0, z)
			var fundo := Forma.caixa(Vector3(0.23, 0.006, minf(0.36 / n, 0.12)), Color("#F6F1E7"), p + Vector3(0, 0.003, 0), 0.2)
			add_child(fundo)
			var cr: Array = d.get("cores", ["#E8E2D6", "#3A3D45"])
			var no: Node3D
			if d.has("roupa"):
				no = Node3D.new()
				var r := Tecido.peca_aberta(str(d["roupa"]), Color(str(cr[0])), Color(str(cr[1])))
				r.scale = Vector3(0.82 / n, 1, 0.82 / n)
				no.add_child(r)
			else:
				var pc := Forma.peca(str(d["modelo"]), Color(str(cr[0])), Color(str(cr[1])))
				var b := Forma.medida(pc)
				if b.size.y > maxf(b.size.x, b.size.z) * 0.9:  # gravata, cinto, garrafa: deita, que a câmera olha de cima
					for f: Node3D in pc.get_children():
						f.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0)) * f.transform
				no = Forma.ajustar(pc, minf(0.085, 0.30 / n))
			no.position = p + Vector3(-0.062, 0.007, 0)
			add_child(no)
			var l := letreiro(Dados.t("esi_" + str(d["id"])) + "\nR$ %d" % int(d.get("preco", 0)), 23)
			l.position = p + Vector3(0.048, 0.03, 0)
			add_child(l)
			_itens.append({"c": c, "d": d, "p": p, "no": no, "placa": fundo})
	_total = letreiro("", 30)
	_total.position = centro() + Vector3(-0.39, 0.05, 0.19)
	add_child(_total)
	_somar()


func _serve(d: Dictionary) -> bool:
	var tags: Array = d.get("tags", [])
	return tags.any(func(x): return (_pedido["quer"] as Array).has(x)) and not tags.any(func(x): return (_pedido.get("evita", []) as Array).has(x))


func dica() -> String:
	return "“%s”" % Dados.t("esc_%s_%s" % [cfg.get("tema", ""), _pedido.get("id", "")])


func plano() -> float:
	return centro().y + 0.02


func progresso() -> float:
	return float(_escolhido.size()) / maxf(_colunas.size(), 1.0)


func _gasto() -> int:
	var s := 0
	for c in _escolhido:
		s += int(_itens[_escolhido[c]]["d"].get("preco", 0))
	return s


func _somar() -> void:
	var verba := int(_pedido.get("verba", 0))
	_total.text = "R$ %d" % _gasto() + ("\n/ %d" % verba if verba > 0 else "")
	_total.modulate = cor_nota("torto") if verba > 0 and _gasto() > verba else Color("#FFF8EE")


func apertar() -> void:
	if terminou:
		return
	for i in _itens.size():
		var x: Dictionary = _itens[i]
		if absf(ponta.x - x["p"].x) > 0.118 or absf(ponta.z - x["p"].z) > minf(0.19 / _colunas.size(), 0.062):
			continue
		_escolhido[x["c"]] = i
		for y: Dictionary in _itens:
			if y["c"] == x["c"]:
				(y["placa"] as MeshInstance3D).material_override = Forma.material(Color("#FFD23F") if y == x else Color("#F6F1E7"), 0.2)
		Efeitos.pulinho(x["no"])
		Visuais.tocar("pegar", -8.0)
		_somar()
		return


func texto_confirmar() -> String:
	return "" if terminou else Dados.t("of_entregar")


func pode_confirmar() -> bool:
	return not terminou and _escolhido.size() == _colunas.size()


func confirmar() -> void:
	var bons := 0
	for c in _escolhido:
		var x: Dictionary = _itens[_escolhido[c]]
		var ok := _serve(x["d"])
		bons += int(ok)
		recado("✔" if ok else "✖", x["p"] + Vector3(-0.045, 0.09, 0), cor_nota("perfeito" if ok else "torto"), 46, 1.3)
	var v := bons / float(_colunas.size())
	var verba := int(_pedido.get("verba", 0))
	if verba > 0 and _gasto() > verba:
		v -= 0.3
		recado(Dados.t("of_passou_verba"), centro() + Vector3(0, 0.16, 0.05), cor_nota("torto"), 34, 1.3)
	fim(nota_de(v), 1.4)


func demo() -> Array:
	return demo_toque(_itens[0]["p"])


func jogada() -> Array:
	for c in _colunas.size():
		var melhor := -1
		for i in _itens.size():  # a mais barata que serve
			if _itens[i]["c"] == c and _serve(_itens[i]["d"]) and (melhor < 0 or int(_itens[i]["d"].get("preco", 0)) < int(_itens[melhor]["d"].get("preco", 0))):
				melhor = i
		if melhor >= 0 and _escolhido.get(c, -1) != melhor:
			return ["tocar", _itens[melhor]["p"]]
	return ["confirmar"]
