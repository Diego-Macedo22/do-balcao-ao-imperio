class_name MiniEmpratar
extends MiniJogo
## Montar o prato: cada coisa tem a silhueta dela no prato. Pega na travessa, encaixa e solta. Quem pediu "sem ovo"
## fica sem: é só não pôr e tocar em Pronto. Cada receita tem o arranjo dela (ramos.json → chef.lugares).

const ESC_MIRA := 1.5

var _itens: Array = []  # [{ing, base, no, rotulo, sil, lugar, posto, tam}]
var _na_mao := -1
var _notas: Array = []


func plano() -> float:
	return 0.815


func largura() -> float:
	return 1.14


func vista() -> Array:
	return [Vector3(-0.02, 1.62, 0.36), Vector3(-0.02, 0.79, -0.01), 42.0]


func titulo() -> String:
	return Dados.t("chef_empratar")


func dica() -> String:
	return Dados.t("chef_empratar_dica_teclas" if por_tecla else "chef_empratar_dica")


func texto_confirmar() -> String:
	return Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and _na_mao < 0 and not _notas.is_empty()


func acima_do_dedo() -> float:
	return 64.0


func limites() -> Rect2:
	return Rect2(-0.5, -0.24, 0.98, 0.46)


func comecar() -> void:
	arrasta = true
	var prato := PratosChef.louca(movel.preparo["tipo"])
	prato.position = EstacaoChef.PRATO
	add_child(prato)
	var lug := PratosChef.lugares(movel.preparo["receita"])
	var pontos: Array = movel.preparo["pontos"]
	for ing in movel.montagem:  # o que já está no prato (peixe, bife)
		var arr: Array = movel.preparo["arranjo"].get(ing, lug.get(ing, [0, 0]))
		var v := PratosChef.modelo(ing, Pratos.ponto_do_modelo(str(pontos[0])) if ing in ["bife", "tilapia"] and not pontos.is_empty() else "")
		v.position = _no_prato(ing, Vector2(arr[0], arr[1]))
		add_child(v)
	var faltam := PratosChef.ingredientes(movel.preparo["receita"]).filter(func(i): return not movel.montagem.has(i))
	var travessa := LancheVisual.bandeja()
	travessa.position = Vector3(-0.31, 0.8, -0.02)
	travessa.scale = Vector3(1.06, 1.0, 1.15)
	add_child(travessa)
	for k in faltam.size():
		var ing: String = faltam[k]
		var base := Vector3(-0.44 + 0.13 * (k % 3), 0.815, -0.095 + 0.15 * (k / 3))
		var no := Node3D.new()
		no.position = base
		no.add_child(PratosChef.modelo(ing))
		add_child(no)
		var r := letreiro("", 26)
		r.position = base + Vector3(0, 0.03, 0.062)
		add_child(r)
		var sil := Mira.silhueta(no.get_child(0), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.9), true, 1)
		var l: Array = lug.get(ing, [0, 0])
		sil.position = _no_prato(ing, Vector2(l[0], l[1])) + Vector3(0, 0.004, 0)
		add_child(sil)
		_itens.append({"ing": ing, "base": base, "no": no, "rotulo": r, "sil": sil, "lugar": Vector2(l[0], l[1]), "posto": false})
	_rotulos()


func _no_prato(ing: String, l: Vector2) -> Vector3:
	return EstacaoChef.PRATO + Vector3(l.x, PratosChef.altura_no_prato(ing, movel.montagem), l.y)


func _rotulos() -> void:
	for i in _itens:
		var n := int(Jogo.estoque_estacao.get(i["ing"], 0))
		i["rotulo"].text = Dados.nome_ingrediente(i["ing"]) + ("" if n > 0 else " ×0")
		i["rotulo"].modulate = Color("#FFF8EE") if n > 0 else Color("#FF8A80")
		i["rotulo"].visible = not i["posto"]


func _item_perto() -> int:
	var melhor := -1
	var d := 0.08
	for k in _itens.size():
		var q := Vector2(ponta.x - _itens[k]["base"].x, ponta.z - _itens[k]["base"].z).length()
		if not _itens[k]["posto"] and q < d:
			d = q
			melhor = k
	return melhor


func apertar() -> void:
	var k := _item_perto()
	if k < 0:
		return
	if int(Jogo.estoque_estacao.get(_itens[k]["ing"], 0)) <= 0:
		recado(Dados.t("chef_acabou"), _itens[k]["base"] + Vector3(0, 0.08, 0), Mira.COR_LONGE.lightened(0.3), 30)
		Visuais.tocar("erro_pedido", -6.0)
		return
	_na_mao = k
	Visuais.tocar("pop_ui", -4.0)


func _desvio() -> Vector2:
	var l: Vector2 = _itens[_na_mao]["lugar"]
	return Vector2(ponta.x - EstacaoChef.PRATO.x - l.x, ponta.z - EstacaoChef.PRATO.z - l.y)


func soltar() -> void:
	if _na_mao < 0:
		return
	var i: Dictionary = _itens[_na_mao]
	var d := _desvio()
	_na_mao = -1
	if Vector2(ponta.x - EstacaoChef.PRATO.x, ponta.z - EstacaoChef.PRATO.z).length() > 0.19:
		return  # fora do prato: volta pra travessa
	d = Mira.limitar(d, ESC_MIRA)
	var n := Mira.nota(d, ESC_MIRA)
	var onde: Vector2 = i["lugar"] + (Vector2.ZERO if n == "perfeito" else d)
	if not movel.por(i["ing"], onde):
		return
	i["posto"] = true
	i["base"] = _no_prato(i["ing"], onde)
	i["sil"].visible = false
	_notas.append(n)
	_rotulos()
	Visuais.tocar("encaixe_" + n, -6.0)
	recado(Dados.t("mira_" + n), i["base"] + Vector3(0, 0.07, 0), cor_nota(n), 34)
	if _itens.all(func(q): return q["posto"]):
		confirmar()


func andar(delta: float) -> void:
	var perto := _item_perto() if _na_mao < 0 else -1
	for k in _itens.size():
		var i: Dictionary = _itens[k]
		var no: Node3D = i["no"]
		var quer: Vector3 = ponta + Vector3(0, 0.03, 0) if k == _na_mao else i["base"]
		no.position = no.position.lerp(quer, 1.0 - exp(-(30.0 if k == _na_mao else 18.0) * delta))
		no.scale = no.scale.lerp(Vector3.ONE * (1.1 if k == perto else 1.0), 1.0 - exp(-14.0 * delta))
		if i["posto"]:
			continue
		var sil: Node3D = i["sil"]
		sil.visible = _na_mao < 0 or k == _na_mao
		if k == _na_mao:
			var d := _desvio()
			Mira.pintar(sil, "Borda", Mira.cor_da(d, ESC_MIRA) if d.length() < 0.12 else Color.WHITE)
		else:
			Mira.pintar(sil, "Borda", Color(1, 1, 1, 0.55))


func confirmar() -> void:
	var v := 0.0
	for q in _notas:
		v += NOTAS.find(q) / 2.0
	var n := nota_de(v / maxf(_notas.size(), 1.0))
	recado(Dados.t("chef_nota_" + n), EstacaoChef.PRATO + Vector3(0, 0.14, 0), cor_nota(n), 46)
	fim(n, 1.0)
