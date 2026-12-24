class_name MiniEmpratar
extends MiniJogo
## Montar o prato: cada coisa tem a silhueta dela no prato. Pega na travessa, encaixa e solta. Quem pediu "sem ovo"
## fica sem: é só não pôr e tocar em Pronto. Cada receita tem o arranjo dela (ramos.json → chef.lugares).

const ESC_MIRA := 1.5

var _itens: Array = []  # [{ing, base, no, rotulo, sil, lugar, posto, tam}]
var _na_mao := -1
var _notas: Array = []


func plano() -> float:
	return 0.815 if cfg.is_empty() else 0.80


func largura() -> float:
	return 1.14


func vista() -> Array:
	return [Vector3(-0.02, 1.62, 0.36), Vector3(-0.02, 0.79, -0.01), 42.0]


func titulo() -> String:
	return Dados.t("chef_empratar") if cfg.is_empty() else texto()


func dica() -> String:
	if not cfg.is_empty():
		return texto_dica()
	return Dados.t("chef_empratar_dica_teclas" if por_tecla else "chef_empratar_dica")


func texto_confirmar() -> String:
	return Dados.t("chef_ok")


func pode_confirmar() -> bool:
	if terminou or _na_mao >= 0:
		return false
	# "sem banana" e só faltava a banana: dá pra seguir sem pôr nada
	var pode_faltar: Array = PratosMundo.receita(movel.preparo["receita"]).get("tirar", [])
	return not _notas.is_empty() or _itens.all(func(i): return pode_faltar.has(i["ing"]))


func acima_do_dedo() -> float:
	return 64.0


func limites() -> Rect2:
	return Rect2(-0.5, -0.24, 0.98, 0.46)


func comecar() -> void:
	arrasta = true
	if not cfg.is_empty():
		_comecar_mundo()
		return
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


## Pratos do mundo: a cena vem dos dados, e cada coisa tem a altura e o giro dela (em cima do pão, dentro da tigela...).
func _comecar_mundo() -> void:
	cena()
	var rid: String = movel.preparo["receita"]
	var lug := PratosChef.lugares(rid)
	var faltam: Array = cfg.get("ings", []) if cfg.has("ings") else PratosChef.ingredientes(rid).filter(func(i): return lug.has(i))
	var lado := 1.0 if cfg.get("boca", 0) else -1.0  # a travessa fica do lado livre
	var travessa := LancheVisual.bandeja()
	var alto := 0.848 if PratosChef.estacao_da_receita(rid) == "estacao_wok" and lado < 0 else 0.8  # a grade do wok é mais alta
	travessa.position = Vector3(0.29 if lado > 0 else -0.31, alto, -0.02)
	travessa.scale = Vector3(1.06, 1.0, 1.15)
	add_child(travessa)
	for k in faltam.size():
		var ing: String = faltam[k]
		var base := travessa.position + Vector3(-0.13 + 0.13 * (k % 3), 0.015, -0.075 + 0.15 * (k / 3))
		if faltam.size() <= 2:
			base = travessa.position + Vector3(-0.08 + 0.16 * k, 0.015, 0.0)
		var no := Node3D.new()
		no.position = base
		var v := PratosMundo.porcao(rid, ing)
		no.add_child(v)
		add_child(no)
		var c := Vitrine.caixa_de(v)
		var cabe := minf(1.0, 0.15 / maxf(maxf(c.size.x, c.size.z), 0.001))  # tira comprida encolhe na travessa
		if faltam.size() > 2:
			cabe = minf(cabe, 0.125 / maxf(c.size.x, 0.001))
		var meio := c.get_center()
		var r := letreiro("", 26)
		r.position = base + Vector3(0, 0.03, 0.062)
		add_child(r)
		var sil := Mira.silhueta(v, Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.9), true, 1)
		var l := PratosMundo.lugar(rid, ing)
		sil.position = _no_prato(ing, l) + Vector3(0, 0.004, 0)
		add_child(sil)
		_itens.append({"ing": ing, "base": base - Vector3(meio.x, 0, meio.z) * cabe, "no": no, "rotulo": r, "sil": sil, "lugar": l, "posto": false, "cabe": cabe,
			"meio": Vector3(meio.x, 0, meio.z)})
	_rotulos()


func _no_prato(ing: String, l: Vector2) -> Vector3:
	if not cfg.is_empty():
		return centro() + Vector3(l.x, PratosMundo.altura(movel.preparo["receita"], ing), l.y)
	return EstacaoChef.PRATO + Vector3(l.x, PratosChef.altura_no_prato(ing, movel.montagem), l.y)


func _rotulos() -> void:
	for i in _itens:
		var n := int(Jogo.estoque_estacao.get(i["ing"], 0))
		if movel.montagem.has(i["ing"]):
			n = 1  # já saiu do estoque (o que veio do wok)
		i["rotulo"].text = Dados.nome_ingrediente(i["ing"]) + ("" if n > 0 else " ×0")
		i["rotulo"].modulate = Color("#FFF8EE") if n > 0 else Color("#FF8A80")
		i["rotulo"].visible = not i["posto"]


func _item_perto() -> int:
	var melhor := -1
	var d := 0.08
	for k in _itens.size():
		var m: Vector3 = _itens[k].get("meio", Vector3.ZERO) * float(_itens[k].get("cabe", 1.0))
		var q := Vector2(ponta.x - _itens[k]["base"].x - m.x, ponta.z - _itens[k]["base"].z - m.z).length()
		if not _itens[k]["posto"] and q < d:
			d = q
			melhor = k
	return melhor


func apertar() -> void:
	var k := _item_perto()
	if k < 0:
		return
	if int(Jogo.estoque_estacao.get(_itens[k]["ing"], 0)) <= 0 and not movel.montagem.has(_itens[k]["ing"]):
		recado(Dados.t("chef_acabou"), _itens[k]["base"] + Vector3(0, 0.08, 0), Mira.COR_LONGE.lightened(0.3), 30)
		Visuais.tocar("erro_pedido", -6.0)
		return
	_na_mao = k
	Visuais.tocar("pop_ui", -4.0)


func _desvio() -> Vector2:
	var l: Vector2 = _itens[_na_mao]["lugar"]
	var m: Vector3 = _itens[_na_mao].get("meio", Vector3.ZERO)  # porção dupla se pega pelo meio
	return Vector2(ponta.x - centro().x - l.x - m.x, ponta.z - centro().z - l.y - m.z)


func soltar() -> void:
	if _na_mao < 0:
		return
	var i: Dictionary = _itens[_na_mao]
	var d := _desvio()
	_na_mao = -1
	if Vector2(ponta.x - centro().x, ponta.z - centro().z).length() > 0.19:
		return  # fora do prato: volta pra travessa
	d = Mira.limitar(d, ESC_MIRA)
	var n := Mira.nota(d, ESC_MIRA)
	var onde: Vector2 = i["lugar"] + (Vector2.ZERO if n == "perfeito" else d)
	if movel.montagem.has(i["ing"]) and not cfg.is_empty():
		movel.guardar_lugar(i["ing"], onde)
	elif not movel.por(i["ing"], onde):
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
		var quer: Vector3 = ponta - i.get("meio", Vector3.ZERO) + Vector3(0, 0.03 + (PratosMundo.altura(movel.preparo["receita"], i["ing"]) if not cfg.is_empty() else 0.0), 0) if k == _na_mao else i["base"]
		no.position = no.position.lerp(quer, 1.0 - exp(-(30.0 if k == _na_mao else 18.0) * delta))
		no.scale = no.scale.lerp(Vector3.ONE * (1.1 if k == perto else 1.0) * (1.0 if i["posto"] or k == _na_mao else float(i.get("cabe", 1.0))), 1.0 - exp(-14.0 * delta))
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
	if _notas.is_empty():
		fim("", 0.2)
		return
	var v := 0.0
	for q in _notas:
		v += NOTAS.find(q) / 2.0
	var n := nota_de(v / maxf(_notas.size(), 1.0))
	recado(Dados.t("chef_nota_" + n), centro() + Vector3(0, 0.14, 0), cor_nota(n), 46)
	fim(n, 1.0)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	for i in _itens:
		if not i.get("posto", false):
			var l: Vector2 = i["lugar"]
			var meio: Vector3 = i.get("meio", Vector3.ZERO)
			return demo_arrastar(i["base"] + meio, _no_prato(i["ing"], l) if cfg.is_empty() else centro() + Vector3(l.x, 0, l.y) + meio)
	return []
