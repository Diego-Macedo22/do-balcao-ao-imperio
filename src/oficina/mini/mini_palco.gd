class_name MiniPalco
extends MiniOficina
## Montar a vitrine da semana: escolhe o setor e arruma cinco produtos dele no palco. Quem entende de vitrine põe os maiores atrás e o
## mais caro na luz. O que ficou escolhido volta em cfg: setor e itens ([[produto, cor, lugar]]).

const LUZ := 2  # o lugar do destaque
const LUGARES: Array[Vector3] = [Vector3(-0.27, 0.075, -0.23), Vector3(0.27, 0.075, -0.23), Vector3(0, 0.035, -0.05), Vector3(-0.31, 0.0, -0.02), Vector3(0.31, 0.0, -0.02)]
const FUNDO := [0, 1]

var _setores: Array = []
var _pecas: Array = []  # {id, cor, no, casa (posição na bandeja), lugar (-1 = na bandeja), grande, caro}
var _marcas: Array = []
var _na_mao := -1
var _desvio := Vector3.ZERO


static func tamanho_no(lugar: int) -> float:
	return 0.21 if lugar in FUNDO else (0.17 if lugar == LUZ else 0.13)


static func produto(id: String, c: int, tam: float) -> Node3D:
	var fora := Node3D.new()
	var n := ModeloMercadoria.criar(id, c)
	fora.add_child(n)
	var b := Forma.medida(n)
	var f := tam / maxf(maxf(b.size.x, b.size.z), maxf(b.size.y, 0.001))
	n.scale = Vector3.ONE * f
	n.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * f
	return fora


func comecar() -> void:
	arrasta = true
	_setores = VitrineTema.setores()


func tapete() -> void:  # o palco já é bonito
	pass


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.72, 0.86), CENTRO + Vector3(0, 0.05, 0.0), 42.0]


func plano() -> float:
	return centro().y + 0.05


func limites() -> Rect2:
	return Rect2(-0.50, -0.34, 1.0, 0.70)


func dica() -> String:
	return Dados.t("vit_qual") if _pecas.is_empty() else texto_dica()


func opcoes() -> Array:
	return _setores.map(func(s): return [("★ " if s == EventosRamo.moda() else "") + Dados.t("setor_" + str(s)), ""]) if _pecas.is_empty() and not terminou else []


func escolher(i: int) -> void:
	if not _pecas.is_empty() or i >= _setores.size():
		return
	cfg["setor"] = _setores[i]
	Visuais.tocar("pegar", -6.0)
	var ids := VitrineTema.de_um_setor(str(_setores[i]))
	ids.shuffle()
	var vistos: Array = []  # um de cada tipo, se der: cinco bolas iguais não fazem vitrine
	for id: String in ids.duplicate():
		var t := str(Mercadoria.produto(id).get("tipo", id))
		if vistos.has(t):
			ids.erase(id)
			ids.append(id)
		else:
			vistos.append(t)
	for k in 5:
		var id: String = ids[k % ids.size()]
		_pecas.append({"id": id, "cor": k / ids.size(), "caro": Mercadoria.preco(id), "alto": Mercadoria.produto(id).get("tipo", "")})
	# o destaque é o mais caro; dos outros, os dois de maior volume vão atrás
	var ordem := _pecas.duplicate()
	ordem.sort_custom(func(a, b): return a["caro"] > b["caro"])
	ordem[0]["papel"] = "luz"
	var resto := ordem.slice(1)
	for p: Dictionary in resto:
		var m := ModeloMercadoria.malha(p["id"], p["cor"]).get_aabb().size
		p["alto"] = m.length()
	resto.sort_custom(func(a, b): return a["alto"] > b["alto"])
	for k in resto.size():
		resto[k]["papel"] = "fundo" if k < 2 else "frente"
	_pecas.shuffle()
	for k in LUGARES.size():
		var disco := marca(CylinderMesh.new(), Color("#FFD23F", 0.55) if k == LUZ else Color("#FFF8EE", 0.4), 4)
		(disco.mesh as CylinderMesh).top_radius = 0.075
		(disco.mesh as CylinderMesh).bottom_radius = 0.075
		(disco.mesh as CylinderMesh).height = 0.002
		disco.position = centro() + LUGARES[k] + Vector3(0, 0.002, 0)
		add_child(disco)
		var l := letreiro("★" if k == LUZ else ("↑" if k in FUNDO else ""), 44)
		l.position = disco.position + Vector3(0, 0.02, 0)
		add_child(l)
		_marcas.append([disco, l])
	for k in _pecas.size():
		var p: Dictionary = _pecas[k]
		p["lugar"] = -1
		p["casa"] = centro() + Vector3((k - 2) * 0.175, 0.0, 0.215)
		p["no"] = produto(p["id"], p["cor"], {"luz": 0.115, "fundo": 0.15, "frente": 0.095}[p["papel"]])
		(p["no"] as Node3D).position = p["casa"]
		add_child(p["no"])
		p["preco"] = letreiro("R$ %d" % roundi(p["caro"]), 25)
		(p["preco"] as Label3D).position = p["casa"] + Vector3(0, -0.005, 0.085)
		add_child(p["preco"])
		Efeitos.pulinho(p["no"])


func progresso() -> float:
	return _pecas.filter(func(p): return p["lugar"] >= 0).size() / 5.0


func _onde(p: Dictionary) -> Vector3:
	return p["casa"] if p["lugar"] < 0 else centro() + LUGARES[p["lugar"]]


func apertar() -> void:
	_na_mao = -1
	if terminou:
		return
	var melhor := 0.085
	for k in _pecas.size():
		var o := _onde(_pecas[k])
		var d := Vector2(ponta.x - o.x, ponta.z - o.z).length()
		if d < melhor:
			melhor = d
			_na_mao = k
	if _na_mao >= 0:
		_desvio = (_onde(_pecas[_na_mao]) - ponta) * Vector3(1, 0, 1)
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if _na_mao < 0:
		return
	var p: Dictionary = _pecas[_na_mao]
	_na_mao = -1
	var onde := ponta + _desvio
	var lugar := -1
	var melhor := 0.13
	for k in LUGARES.size():
		var a := centro() + LUGARES[k]
		var d := Vector2(onde.x - a.x, onde.z - a.z).length()
		if d < melhor:
			melhor = d
			lugar = k
	if lugar >= 0:
		for q: Dictionary in _pecas:  # quem estava ali troca de lugar com ele
			if q != p and q["lugar"] == lugar:
				q["lugar"] = p["lugar"]
		Visuais.tocar("encaixe_bom", -6.0)
	p["lugar"] = lugar


func andar(delta: float) -> void:
	for k in _pecas.size():
		var p: Dictionary = _pecas[k]
		var no: Node3D = p["no"]
		var alvo := _onde(p) if k != _na_mao else Vector3(ponta.x + _desvio.x, plano() + 0.03, ponta.z + _desvio.z)
		no.position = no.position.lerp(alvo, minf(delta * 16.0, 1.0))
		var f: float = {"luz": 0.115, "fundo": 0.15, "frente": 0.095}[p["papel"]]
		var quer := tamanho_no(p["lugar"]) / f if p["lugar"] >= 0 and k != _na_mao else 1.0
		no.scale = no.scale.lerp(Vector3.ONE * quer, minf(delta * 12.0, 1.0))
		(p["preco"] as Label3D).visible = p["lugar"] < 0 and k != _na_mao
	for k in _marcas.size():
		var tem := _pecas.any(func(p): return p["lugar"] == k)
		(_marcas[k][0] as Node3D).visible = not tem and not terminou
		(_marcas[k][1] as Node3D).visible = not tem and not terminou


func texto_confirmar() -> String:
	return "" if terminou or _pecas.is_empty() else Dados.t("vit_abrir")


func pode_confirmar() -> bool:
	return not terminou and _na_mao < 0 and not _pecas.is_empty() and _pecas.all(func(p): return p["lugar"] >= 0)


func _certo(p: Dictionary) -> bool:
	return p["papel"] == ("luz" if p["lugar"] == LUZ else ("fundo" if p["lugar"] in FUNDO else "frente"))


func confirmar() -> void:
	var v := 0.0
	for p: Dictionary in _pecas:
		var ok := _certo(p)
		v += (0.32 if p["papel"] == "luz" else 0.17) if ok else 0.0
		recado("✔" if ok else "✖", _onde(p) + Vector3(0, 0.12, 0.02), cor_nota("perfeito" if ok else "torto"), 46, 1.3)
	cfg["itens"] = _pecas.map(func(p): return [p["id"], p["cor"], p["lugar"]])
	Efeitos.pulinho(_pecas.filter(func(p): return p["lugar"] == LUZ)[0]["no"])
	fim(nota_de(v - maxf(tempo - 50.0, 0.0) / 200.0), 1.2)


func demo() -> Array:
	return demo_arrastar(_pecas[0]["casa"], centro() + LUGARES[LUZ], 1.0) if not _pecas.is_empty() else []


func jogada() -> Array:
	if _pecas.is_empty():
		return ["opcao", 0]
	for p: Dictionary in _pecas:
		if p["lugar"] < 0 or not _certo(p):
			for k in LUGARES.size():
				var papel := "luz" if k == LUZ else ("fundo" if k in FUNDO else "frente")
				if papel == p["papel"] and not _pecas.any(func(q): return q["lugar"] == k and _certo(q)):
					return ["arrastar", _onde(p), centro() + LUGARES[k]]
	return ["confirmar"]
