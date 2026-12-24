class_name Superficie
extends RefCounted
## Grade em cima de mesa, balcão e bancada (estilo The Sims): o tampo vira quadradinhos de CELULA m
## e cada coisa em cima ocupa 1 ou mais quadrados inteiros, sempre centralizada neles. Uma por
## quadrado: mesa maior cabe mais coisa. Girando 90°, a largura e a profundidade trocam e, perto da
## borda, o item anda pra dentro pra caber (às vezes fica melhor, às vezes pior, igual no Sims).
## Quem usa: a construção (pôr enfeite em cima), o cliente (o prato que ele pediu vai pra mesa) e a
## louça suja / o dinheiro que ele deixa.

const CELULA := 0.30
const MARGEM := 0.03  # da borda do tampo até a grade
const SOBRA := 0.15  # o item pode passar isso (em quadrados) do quadrado sem ocupar o próximo
const GRUPO := "sobre_mesa"  # nós soltos em cima de uma superfície (prato, louça, dinheiro): meta "pegada"


static func tem(obj: Node) -> bool:
	return obj is ObjetoLoja and is_instance_valid(obj) and (obj as ObjetoLoja).visible \
		and bool(Dados.peca((obj as ObjetoLoja).id_peca).get("superficie", false))


## {nx, nz, ox, oz, y}: quantos quadrados, onde começa a grade e a altura do tampo (no espaço da peça).
static func grade(obj: ObjetoLoja) -> Dictionary:
	var t := obj.tamanho
	var nx := maxi(1, floori((t.x - 2.0 * MARGEM) / CELULA + 0.001))
	var nz := maxi(1, floori((t.z - 2.0 * MARGEM) / CELULA + 0.001))
	return {"nx": nx, "nz": nz, "ox": -nx * CELULA / 2.0, "oz": -nz * CELULA / 2.0, "y": t.y}


## Quantos quadrados um item ocupa (largura, profundidade), já girado em quartos de volta.
static func celulas_do_item(pegada: Vector2, quarto: int) -> Vector2i:
	var w := maxi(1, ceili(pegada.x / CELULA - SOBRA))
	var h := maxi(1, ceili(pegada.y / CELULA - SOBRA))
	return Vector2i(h, w) if posmod(quarto, 2) == 1 else Vector2i(w, h)


static func centro_local(g: Dictionary, i: int, j: int, tam: Vector2i) -> Vector3:
	return Vector3(float(g["ox"]) + (i + tam.x / 2.0) * CELULA, float(g["y"]),
		float(g["oz"]) + (j + tam.y / 2.0) * CELULA)


## Encaixa o item perto de `ponto` (global): {ok, i, j, tam, pos (global)}. ok = false se não cabe no tampo.
static func encaixar(obj: ObjetoLoja, ponto: Vector3, pegada: Vector2, quarto: int) -> Dictionary:
	var g := grade(obj)
	var tam := celulas_do_item(pegada, quarto)
	if tam.x > int(g["nx"]) or tam.y > int(g["nz"]):
		return {"ok": false, "i": 0, "j": 0, "tam": tam, "pos": obj.to_global(centro_local(g, 0, 0, tam))}
	var local := obj.to_local(ponto)
	var i := clampi(roundi((local.x - float(g["ox"])) / CELULA - tam.x / 2.0), 0, int(g["nx"]) - tam.x)
	var j := clampi(roundi((local.z - float(g["oz"])) / CELULA - tam.y / 2.0), 0, int(g["nz"]) - tam.y)
	return {"ok": true, "i": i, "j": j, "tam": tam, "pos": obj.to_global(centro_local(g, i, j, tam))}


## Quadrados ocupados do tampo (Vector2i -> true): peças em cima (enfeite, caixa registradora) e o que
## estiver no grupo GRUPO (prato, louça, dinheiro). `ignorar`: nós que não contam (o item que se move).
static func ocupadas(loja: Node, obj: ObjetoLoja, ignorar: Array = []) -> Dictionary:
	var g := grade(obj)
	var res := {}
	for f in Dados.peca(obj.id_peca).get("tampo_fora", []):  # losango: os cantos da grade ficam no ar
		res[Vector2i(int(f[0]), int(f[1]))] = true
	var candidatos: Array = []
	for o in loja.pecas:
		if o != obj and is_instance_valid(o) and o.visible and not o in ignorar:
			candidatos.append([o, Vector2((o as ObjetoLoja).tamanho.x, (o as ObjetoLoja).tamanho.z)])
	for n in loja.get_tree().get_nodes_in_group(GRUPO):
		if is_instance_valid(n) and not n in ignorar and n is Node3D and (n as Node3D).is_inside_tree():
			candidatos.append([n, n.get_meta("pegada", Vector2(CELULA, CELULA))])
	for par in candidatos:
		var n: Node3D = par[0]
		var local := obj.to_local(n.global_position)
		if absf(local.y - float(g["y"])) > 0.06:
			continue  # não está apoiado neste tampo
		var giro := n.global_rotation.y - obj.global_rotation.y
		var p: Vector2 = par[1]
		var c := absf(cos(giro))
		var s := absf(sin(giro))
		var meia := Vector2(c * p.x + s * p.y, s * p.x + c * p.y) / 2.0
		var i0 := floori((local.x - meia.x - float(g["ox"])) / CELULA + SOBRA)
		var i1 := ceili((local.x + meia.x - float(g["ox"])) / CELULA - SOBRA) - 1
		var j0 := floori((local.z - meia.y - float(g["oz"])) / CELULA + SOBRA)
		var j1 := ceili((local.z + meia.y - float(g["oz"])) / CELULA - SOBRA) - 1
		if i1 < i0:
			i1 = i0
		if j1 < j0:
			j1 = j0
		for i in range(maxi(i0, 0), mini(i1, int(g["nx"]) - 1) + 1):
			for j in range(maxi(j0, 0), mini(j1, int(g["nz"]) - 1) + 1):
				res[Vector2i(i, j)] = true
	return res


static func livre(ocup: Dictionary, i: int, j: int, tam: Vector2i) -> bool:
	for a in tam.x:
		for b in tam.y:
			if ocup.has(Vector2i(i + a, j + b)):
				return false
	return true


## O lugar livre mais perto de `ponto` (global) onde o item cabe: {ok, i, j, tam, pos, quarto}.
## Tenta deitado e de lado. Usado pro prato do cliente (perto da cadeira dele) e pra louça.
static func lugar_perto(loja: Node, obj: ObjetoLoja, ponto: Vector3, pegada: Vector2, ignorar: Array = []) -> Dictionary:
	var g := grade(obj)
	var ocup := ocupadas(loja, obj, ignorar)
	var melhor := {"ok": false}
	var menor := INF
	for quarto in [0, 1]:
		var tam := celulas_do_item(pegada, quarto)
		for i in range(0, int(g["nx"]) - tam.x + 1):
			for j in range(0, int(g["nz"]) - tam.y + 1):
				if not livre(ocup, i, j, tam):
					continue
				var pos := obj.to_global(centro_local(g, i, j, tam))
				var d := Vector2(pos.x - ponto.x, pos.z - ponto.z).length()
				if d < menor - 0.001:
					menor = d
					melhor = {"ok": true, "i": i, "j": j, "tam": tam, "pos": pos, "quarto": quarto}
	return melhor


## A superfície logo abaixo de um ponto (global), ou null.
static func embaixo_de(loja: Node, p: Vector3, ignorar: Array = []) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var menor := INF
	for o in loja.pecas:
		if o in ignorar or not tem(o):
			continue
		var local: Vector3 = (o as ObjetoLoja).to_local(p)
		var t: Vector3 = (o as ObjetoLoja).tamanho
		if absf(local.x) <= t.x / 2.0 + 0.02 and absf(local.z) <= t.z / 2.0 + 0.02 and local.y > t.y - 0.3:
			var d := absf(local.y - t.y)
			if d < menor:
				menor = d
				melhor = o
	return melhor
