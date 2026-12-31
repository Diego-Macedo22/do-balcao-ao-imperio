class_name Navegacao
extends RefCounted
## Grade de caminhada da loja (e da calçada) para clientes e funcionários.
## Cada célula tem `tamanho` metros (0,5 m, a mesma grade do modo construção).
## Peças que bloqueiam marcam as células por baixo delas, com uma folga do raio do cliente.
## O caminho sai do A* do Godot (AStarGrid2D) e depois é "puxado" em linha reta onde dá,
## pra não andar em zigue-zague de célula em célula.

const FOLGA := 0.25  # metade da largura de um cliente: não encosta nos móveis

var tamanho := 0.5
var area := Rect2()  # em metros, no plano XZ (x, z)
var _astar := AStarGrid2D.new()


func _init(p_area: Rect2, p_tamanho: float = 0.5) -> void:
	area = p_area
	tamanho = p_tamanho
	_astar.region = Rect2i(0, 0, ceili(area.size.x / tamanho), ceili(area.size.y / tamanho))
	_astar.cell_size = Vector2(tamanho, tamanho)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()


## Marca como sólido tudo que fica fora dos retângulos andáveis (loja + calçada).
func limitar_a(andaveis: Array) -> void:
	for x in _astar.region.size.x:
		for y in _astar.region.size.y:
			var p := _centro(Vector2i(x, y))
			var dentro := false
			for r in andaveis:
				if (r as Rect2).has_point(p):
					dentro = true
					break
			if not dentro:
				_astar.set_point_solid(Vector2i(x, y), true)


## Bloqueia a área de uma caixa (centro no chão, tamanho, giro em Y).
## `folga` 0 pra parede fina (senão uma porta de 1 m fica estreita demais pra grade de 0,5 m).
func bloquear(centro: Vector3, tam: Vector3, giro_y: float, folga: float = FOLGA) -> void:
	for c in celulas_sob(centro, tam, giro_y, folga):
		_astar.set_point_solid(c, true)


## Parede fina: fecha sempre uma fileira de células, a mais perto da linha dela. Pelo tamanho de verdade (15 cm) a parede que
## cai na divisa entre duas fileiras não pegava o centro de nenhuma, e todo mundo passava por dentro dela.
func bloquear_parede(centro: Vector3, comp: float, giro_y: float) -> void:
	var em_x := absf(sin(giro_y)) < 0.5
	var c := centro - (Vector3(0, 0, 0.01) if em_x else Vector3(0.01, 0, 0))  # na divisa: a fileira de trás
	bloquear(c, Vector3(comp, 1.0, tamanho - 0.001), giro_y, 0.0)


## Bloqueia uma peça da loja, cada uma do seu jeito.
func bloquear_peca(id: String, centro: Vector3, tam: Vector3, giro_y: float) -> void:
	if bool(Dados.peca(id).get("obra", false)):  # parede e janela de dentro
		bloquear_parede(centro, tam.x, giro_y)
	elif Dados.peca(id).has("blocos_nav"):  # só partes dela tocam o chão: pelo meio se passa
		for b: Array in Dados.peca(id)["blocos_nav"]:
			bloquear(centro + Basis(Vector3.UP, giro_y) * Vector3(b[0], 0, b[1]), Vector3(b[2], tam.y, b[3]), giro_y, float(Dados.peca(id).get("folga_nav", FOLGA)))
	else:
		bloquear(centro, tam, giro_y, float(Dados.peca(id).get("folga_nav", FOLGA)))


## Células cujo centro cai dentro da caixa girada (expandida pela folga).
func celulas_sob(centro: Vector3, tam: Vector3, giro_y: float, folga: float = 0.0) -> Array[Vector2i]:
	var meia := Vector2(tam.x / 2.0 + folga, tam.z / 2.0 + folga)
	var raio := meia.length()
	var de := _celula(Vector2(centro.x - raio, centro.z - raio))
	var ate := _celula(Vector2(centro.x + raio, centro.z + raio))
	var res: Array[Vector2i] = []
	var cosg := cos(giro_y)
	var sing := sin(giro_y)
	for x in range(de.x, ate.x + 1):
		for y in range(de.y, ate.y + 1):
			var c := Vector2i(x, y)
			if not _astar.is_in_boundsv(c):
				continue
			var p := _centro(c) - Vector2(centro.x, centro.z)
			# leva o ponto pro espaço local da peça (giro em Y: x' = x cos + z sin ...)
			var lx := p.x * cosg - p.y * sing
			var lz := p.x * sing + p.y * cosg
			if absf(lx) <= meia.x and absf(lz) <= meia.y:
				res.append(c)
	return res


func livre(p: Vector3) -> bool:
	var c := _celula(Vector2(p.x, p.z))
	return _astar.is_in_boundsv(c) and not _astar.is_point_solid(c)


## Caminho de `de` até `ate` como lista de pontos 3D (sem o ponto de partida).
## Se não houver caminho, devolve vazio.
func caminho(de: Vector3, ate: Vector3) -> Array[Vector3]:
	var a := _mais_perto_livre(_celula(Vector2(de.x, de.z)))
	var b := _mais_perto_livre(_celula(Vector2(ate.x, ate.z)))
	var res: Array[Vector3] = []
	if a == Vector2i(-1, -1) or b == Vector2i(-1, -1):
		res.append(Vector3(ate.x, 0, ate.z))  # sem célula livre: vai direto
		return res
	var ids := _astar.get_id_path(a, b, true)  # passagem fechada: chega o mais perto possível...
	if ids.is_empty() or ids[-1] != b:
		ids.append(b)  # ...e se espreme até o destino (a construção não trava por causa do caminho)
	var pontos: Array[Vector3] = []
	for c in ids:
		var m := _centro(c)
		pontos.append(Vector3(m.x, 0, m.y))
	pontos[-1] = Vector3(ate.x, 0, ate.z)
	# puxa o fio: de cada ponto, pula direto pro mais longe que dá pra ver
	var atual := Vector3(de.x, 0, de.z)
	var i := 0
	while i < pontos.size():
		var j := pontos.size() - 1
		while j > i and not visivel(atual, pontos[j]):
			j -= 1
		res.append(pontos[j])
		atual = pontos[j]
		i = j + 1
	return res


## Dá pra ir andando de verdade (sem se espremer)? Os pontos podem cair em célula bloqueada: vale a livre do lado.
func ligado(de: Vector3, ate: Vector3) -> bool:
	var a := _mais_perto_livre(_celula(Vector2(de.x, de.z)))
	var b := _mais_perto_livre(_celula(Vector2(ate.x, ate.z)))
	if a == Vector2i(-1, -1) or b == Vector2i(-1, -1):
		return false
	return a == b or not _astar.get_id_path(a, b).is_empty()


func existe_caminho(de: Vector3, ate: Vector3) -> bool:
	return not caminho(de, ate).is_empty() or Vector2(de.x - ate.x, de.z - ate.z).length() < tamanho


## Células livres (centros em metros) dentro de um retângulo, pra sortear sujeira etc.
func celulas_livres_em(r: Rect2) -> Array[Vector3]:
	var res: Array[Vector3] = []
	var de := _celula(r.position)
	var ate := _celula(r.end)
	for x in range(de.x, ate.x + 1):
		for y in range(de.y, ate.y + 1):
			var c := Vector2i(x, y)
			if _astar.is_in_boundsv(c) and not _astar.is_point_solid(c):
				var m := _centro(c)
				if r.has_point(m):
					res.append(Vector3(m.x, 0, m.y))
	return res


## Dá pra ir de `a` até `b` em linha reta, sem encostar em nada?
func visivel(a: Vector3, b: Vector3) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var passos := maxi(1, ceili(d.length() / (tamanho * 0.25)))
	for k in range(1, passos + 1):
		var p := Vector2(a.x, a.z) + d * (float(k) / passos)
		var c := _celula(p)
		if not _astar.is_in_boundsv(c) or _astar.is_point_solid(c):
			return false
	return true


## Centro da célula andável mais perto de `p` (pra chegar perto de algo em cima da mesa).
func ponto_livre_perto(p: Vector3) -> Vector3:
	var c := _mais_perto_livre(_celula(Vector2(p.x, p.z)))
	if c == Vector2i(-1, -1):
		return Vector3(p.x, 0, p.z)
	var m := _centro(c)
	return Vector3(m.x, 0, m.y)


func _mais_perto_livre(c: Vector2i) -> Vector2i:
	if _astar.is_in_boundsv(c) and not _astar.is_point_solid(c):
		return c
	for v in _em_volta():
		if _astar.is_in_boundsv(c + v) and not _astar.is_point_solid(c + v):
			return c + v
	return Vector2i(-1, -1)


static var _volta: Array[Vector2i] = []


## As células em volta, da mais perto pra mais longe em linha reta (num quadrado, o canto fica 40% mais longe que o lado).
static func _em_volta() -> Array[Vector2i]:
	if _volta.is_empty():
		for dx in range(-5, 6):
			for dy in range(-5, 6):
				_volta.append(Vector2i(dx, dy))
		_volta.sort_custom(func(a, b): return a.length_squared() < b.length_squared() if a.length_squared() != b.length_squared() else a < b)
	return _volta


## Como `ponto_livre_perto`, mas só vale chão aonde se chega andando a partir de `de`: do lado de uma cadeira encostada na
## parede pode sobrar um vão que não leva a lugar nenhum.
func ponto_alcancavel_perto(de: Vector3, p: Vector3) -> Vector3:
	var a := _mais_perto_livre(_celula(Vector2(de.x, de.z)))
	var c := _celula(Vector2(p.x, p.z))
	if a != Vector2i(-1, -1):
		for v in _em_volta():
			var q := c + v
			if _astar.is_in_boundsv(q) and not _astar.is_point_solid(q) and (q == a or not _astar.get_id_path(a, q).is_empty()):
				return Vector3(_centro(q).x, 0, _centro(q).y)
	return ponto_livre_perto(p)


func _celula(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - area.position.x) / tamanho), floori((p.y - area.position.y) / tamanho))


func _centro(c: Vector2i) -> Vector2:
	return area.position + (Vector2(c) + Vector2(0.5, 0.5)) * tamanho


## Grupos de células livres aonde não se chega de nenhuma das `entradas`: [[ponto, ponto...], ...].
func ilhas(entradas: Array) -> Array:
	var visto := {}
	for e: Vector3 in entradas:
		var c := _mais_perto_livre(_celula(Vector2(e.x, e.z)))
		if c != Vector2i(-1, -1):
			_espalhar(c, visto)
	var r: Array = []
	for x in _astar.region.size.x:
		for y in _astar.region.size.y:
			var c := Vector2i(x, y)
			if not _astar.is_point_solid(c) and not visto.has(c):
				r.append(_espalhar(c, visto).map(func(q): return Vector3(_centro(q).x, 0, _centro(q).y)))
	return r


## Tudo que se alcança andando a partir de `de`, somado em `visto`.
func _espalhar(de: Vector2i, visto: Dictionary) -> Array:
	var grupo: Array = []
	var fila: Array = [de]
	visto[de] = true
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		grupo.append(c)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if _astar.is_in_boundsv(v) and not _astar.is_point_solid(v) and not visto.has(v):
				visto[v] = true
				fila.append(v)
	return grupo
