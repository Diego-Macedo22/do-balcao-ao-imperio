class_name Bandeja
extends RefCounted
## A bandeja vermelha de praça de alimentação (pedido do Diego): pega, larga onde quiser (mesa, bancada,
## chão), junta lanche, fritas, bebida e extra em cima e leva tudo pro cliente de uma vez.
## Fritas, bebida e extra entram no primeiro lanche da bandeja que ainda não tem; sem lanche, ficam
## soltos e grudam no próximo lanche que chegar. Cabem MAX coisas por bandeja. Com a bandeja dupla ou a tripla
## (Melhorias), as de cima entram sozinhas quando a de baixo enche; o garçom usa os mesmos andares pra levar mais de um pedido.

const MAX := 3
const ANDAR := 0.19  # m entre uma bandeja e a de cima
const ACEITA := ["lanche", "fritas", "bebida", "extra"]


## Quantas bandejas a casa tem numa viagem (1, 2 ou 3).
static func andares() -> int:
	return clampi(int(Jogo.efeito("bandejas", 1.0)), 1, 3)


static func maximo() -> int:
	return MAX * andares()


## Campo do lanche onde a coisa entra e o valor dela (fritas → ponto, bebida → sabor, extra → item).
static func _campo(item: Dictionary) -> Array:
	match str(item.get("tipo", "")):
		"fritas": return ["fritas", str(item.get("ponto", ""))]
		"bebida": return ["bebida", str(item.get("sabor", ""))]
		"extra": return ["extra", str(item.get("item", ""))]
	return []


static func cabe(itens: Array, item: Dictionary) -> bool:
	var t := str(item.get("tipo", ""))
	if not ACEITA.has(t):
		return false
	if t != "lanche":
		var c := _campo(item)
		for l in itens:
			if str(l.get("tipo", "")) == "lanche" and str(l.get(c[0], "")) == "":
				return true
	return itens.size() < maximo()


## Põe `item` na bandeja (mexe em `itens`). Devolve false se não coube.
static func por(itens: Array, item: Dictionary) -> bool:
	if not cabe(itens, item):
		return false
	var t := str(item.get("tipo", ""))
	if t == "lanche":
		itens.append(item)
		_juntar(itens)
		return true
	var c := _campo(item)
	for l in itens:
		if str(l.get("tipo", "")) == "lanche" and str(l.get(c[0], "")) == "":
			l[c[0]] = c[1]
			return true
	itens.append(item)
	return true


## Coisas soltas (fritas, bebida, extra) grudam nos lanches que ainda não têm.
static func _juntar(itens: Array) -> void:
	for solto in itens.duplicate():
		if str(solto.get("tipo", "")) == "lanche":
			continue
		var c := _campo(solto)
		for l in itens:
			if str(l.get("tipo", "")) == "lanche" and str(l.get(c[0], "")) == "":
				l[c[0]] = c[1]
				itens.erase(solto)
				break


## Visual de uma coisa da bandeja (lanche com o que tem junto, ou fritas/bebida/extra soltos).
static func visual_item(l: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	match str(l.get("tipo", "lanche")):
		"fritas":
			var f := Fritadeira.porcao_visual(str(l.get("ponto", "")))
			f.scale = Vector3.ONE * 0.45
			raiz.add_child(f)
			return raiz
		"bebida":
			var cb := MaquinaBebida.copo(str(l.get("sabor", "")))
			cb.scale = Vector3.ONE * 0.4
			raiz.add_child(cb)
			return raiz
		"extra":
			var ex := Extras.visual(str(l.get("item", "")))
			ex.scale = Vector3.ONE * 0.6
			raiz.add_child(ex)
			return raiz
	var v := LancheVisual.criar_do(l)
	v.scale = Vector3.ONE * 0.4
	raiz.add_child(v)
	if l.has("embalagem"):  # o que acompanha está no pacote
		return raiz
	if str(l.get("fritas", "")) != "":
		var f2 := Fritadeira.porcao_visual(str(l["fritas"]))
		f2.scale = Vector3.ONE * 0.4
		f2.position = Vector3(0.0, 0.0, -0.08)
		raiz.add_child(f2)
	if str(l.get("bebida", "")) != "":
		var cb2 := MaquinaBebida.copo(str(l["bebida"]))
		cb2.scale = Vector3.ONE * 0.35
		cb2.position = Vector3(0.04, 0.0, -0.08 if str(l.get("fritas", "")) == "" else 0.08)
		raiz.add_child(cb2)
	if str(l.get("extra", "")) != "":
		var ex2 := Extras.visual(str(l["extra"]))
		ex2.scale = Vector3.ONE * 0.55
		ex2.position = Vector3(-0.04, 0.0, 0.08)
		raiz.add_child(ex2)
	return raiz


## Os itens lado a lado em cima da bandeja (nó "Itens").
static func visual_itens(itens: Array) -> Node3D:
	var grupo := Node3D.new()
	grupo.name = "Itens"
	for i in itens.size():
		var v := visual_item(itens[i])
		var andar := int(i / MAX)
		var nesta := mini(itens.size() - andar * MAX, MAX)
		v.position = Vector3((i % MAX - (nesta - 1) / 2.0) * 0.12, 0.03 + andar * ANDAR, 0.0)
		grupo.add_child(v)
	_andares_de_cima(grupo, int((itens.size() - 1) / MAX) if not itens.is_empty() else 0)
	return grupo


## `n` bandejas por cima da primeira, com um cabo de metal em cada ponta.
static func _andares_de_cima(pai: Node3D, n: int) -> void:
	if n <= 0:
		return
	for a in n:
		var b := LancheVisual.bandeja()
		b.position.y = (a + 1) * ANDAR
		pai.add_child(b)
	for lado: float in [-1.0, 1.0]:
		var haste := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.006
		c.bottom_radius = 0.006
		c.height = n * ANDAR + 0.03
		c.radial_segments = 8
		c.rings = 0
		haste.mesh = c
		haste.material_override = Visuais.material(Color("#C9CDD2"))
		haste.position = Vector3(lado * (LancheVisual.BANDEJA_TAM.x / 2.0 - 0.012), c.height / 2.0, 0.0)
		pai.add_child(haste)


## A bandeja de `n` andares, vazia (foto das Melhorias e a que fica na prateleira).
static func de_andares(n: int) -> Node3D:
	var b := LancheVisual.bandeja()
	_andares_de_cima(b, n - 1)
	return b


## A bandeja inteira (modelo do Duet + o que estiver em cima), pra quando ela fica largada.
static func visual(itens: Array) -> Node3D:
	var b := LancheVisual.bandeja()
	b.add_child(visual_itens(itens))
	return b
