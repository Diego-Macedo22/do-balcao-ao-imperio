class_name RuasCidade
extends RefCounted
## O caminho de um ponto a outro, pelas ruas. Tudo em metros do mapa (MapaCidade), então vale em qualquer unidade.
## - A malha das ruas (data/cidade2/mapa.json) vira um AStar2D: um ponto em cada dobra do eixo.
## - Do ponto até a rua (e da rua até a porta) o caminho é a pé, desviando de parede, muro, lago e árvore: um AStarGrid2D
##   num recorte da grade de passagem. É por isso que a rota nunca corta caminho por dentro de um prédio.
## - Cada ponta tem até SAIDAS ruas possíveis; quem escolhe é a conta do caminho inteiro, não a rua mais perto em linha reta
##   (a casa de esquina tem a porta numa rua e os fundos na outra).

const SAIDAS := 5
const ALCANCE := 170.0  # m: até onde se procura uma rua a partir da ponta
const FOLGA := 26.0  # m: o recorte da grade passa disso em volta das duas pontas
const A_PE := 1.5  # fora da rua custa mais: de moto se vai pelo asfalto
const DIRETO := 70.0  # m: perto assim, talvez nem precise de rua

static var _malha: AStar2D
static var _trechos: Array = []  # [a: Vector2, b: Vector2, id_a, id_b, rua]
static var _rua_do_par: Dictionary = {}  # Vector2i(menor, maior) -> rua
static var _proximo := 0
static var _saidas_do_destino: Array = [Vector2.INF, []]  # a ponta de chegada não anda: a conta dela fica


static func _montar() -> void:
	if _malha != null:
		return
	_malha = AStar2D.new()
	var d := MapaCidade.dados()
	var nos := MapaCidade.pontos(d["nos"])
	for i in nos.size():
		_malha.add_point(i, nos[i])
	_proximo = nos.size()
	for t: Dictionary in d["trechos"]:
		var pts := MapaCidade.pontos(t["pts"])
		var antes := int(t["a"])
		for i in range(1, pts.size()):
			var id := int(t["b"]) if i == pts.size() - 1 else _proximo
			if i < pts.size() - 1:
				_malha.add_point(id, pts[i])
				_proximo += 1
			_malha.connect_points(antes, id)
			_rua_do_par[_par(antes, id)] = str(t["rua"])
			_trechos.append([pts[i - 1], pts[i], antes, id, str(t["rua"])])
			antes = id


static func _par(a: int, b: int) -> Vector2i:
	return Vector2i(mini(a, b), maxi(a, b))


## Os trechos de rua: [a, b, id_a, id_b, rua].
static func trechos() -> Array:
	_montar()
	return _trechos


## A rua onde (ou perto de onde) se está: {rua, d, ponto}.
static func rua_em(q: Vector2) -> Dictionary:
	_montar()
	var r := {"rua": "", "d": INF, "ponto": q}
	for t: Array in _trechos:
		var p := Geometry2D.get_closest_point_to_segment(q, t[0], t[1])
		var d := p.distance_to(q)
		if d < r["d"]:
			r = {"rua": t[4], "d": d, "ponto": p}
	return r


# --- A rota ---------------------------------------------------------------------------------------

## O caminho de `de` até `ate`: {pts: PackedVector2Array, ruas: PackedStringArray (uma por trecho, "" = a pé), m: metros}.
## Vazio = não há caminho (ponto cercado). `fechado`: os lotes construídos no jogo
## (Guia.lotes_no_mapa), que a grade gravada não conhece: também são parede.
static func rota(de: Vector2, ate: Vector2, fechado: Array = []) -> Dictionary:
	_montar()
	var a := solto(de)
	var b := solto(ate)
	var melhor := {}
	if a.distance_to(b) < DIRETO:
		var p := a_pe(a, b, fechado)
		if not p.is_empty() and comprimento(p) < a.distance_to(b) * 1.35 + 6.0:
			return _fechar(p, _vazias(p.size() - 1), de, ate)
		if not p.is_empty():
			melhor = _fechar(p, _vazias(p.size() - 1), de, ate)
	var sa := _saidas(a, fechado)
	if _saidas_do_destino[0] != b:
		_saidas_do_destino = [b, _saidas(b, fechado)]
	var sb: Array = _saidas_do_destino[1]
	if sa.is_empty() or sb.is_empty():
		return melhor
	# as saídas entram na malha só pra esta conta
	var id := _proximo
	var por_trecho := {}  # trecho -> [[id, ponto]...]: duas saídas no mesmo trecho se ligam direto
	for lado in 2:
		for s: Array in [sa, sb][lado]:
			var t: Array = _trechos[s[0]]
			_malha.add_point(id, s[1])
			for ponta: int in [t[2], t[3]]:
				_malha.connect_points(id, ponta)
				_rua_do_par[_par(id, ponta)] = t[4]
			for outro: int in por_trecho.get(s[0], []):
				_malha.connect_points(id, outro)
				_rua_do_par[_par(id, outro)] = t[4]
			por_trecho[s[0]] = por_trecho.get(s[0], []) + [id]
			id += 1
	# o AStar2D mede o trecho em linha reta; o caminho a pé dá voltas: a escolha do par de pontas é feita aqui
	var custo := INF
	var escolha := []
	var n_a := sa.size()
	for i in n_a:
		for k in sb.size():
			var ids := _malha.get_id_path(_proximo + i, _proximo + n_a + k)
			if ids.is_empty():
				continue
			var m := 0.0
			for x in range(1, ids.size()):
				m += _malha.get_point_position(ids[x - 1]).distance_to(_malha.get_point_position(ids[x]))
			m += (float(sa[i][3]) + float(sb[k][3])) * A_PE
			if m < custo:
				custo = m
				escolha = [i, k, ids]
	var r := melhor
	if not escolha.is_empty() and (melhor.is_empty() or custo < float(melhor["m"]) * A_PE):
		var pts := PackedVector2Array()
		var ruas := PackedStringArray()
		pts.append_array(sa[escolha[0]][2])
		ruas.append_array(_vazias(pts.size() - 1))
		var ids: PackedInt64Array = escolha[2]
		for x in range(1, ids.size()):
			_por(pts, ruas, _malha.get_point_position(ids[x]), str(_rua_do_par.get(_par(ids[x - 1], ids[x]), "")))
		var volta: PackedVector2Array = (sb[escolha[1]][2] as PackedVector2Array).duplicate()
		volta.reverse()
		for x in range(1, volta.size()):
			_por(pts, ruas, volta[x], "")
		r = _fechar(pts, ruas, de, ate)
	for x in range(_proximo, id):
		_malha.remove_point(x)
	for par: Vector2i in _rua_do_par.keys():
		if par.y >= _proximo:
			_rua_do_par.erase(par)
	return r


static func _vazias(n: int) -> PackedStringArray:
	var r := PackedStringArray()
	r.resize(maxi(n, 0))
	return r


static func _por(pts: PackedVector2Array, ruas: PackedStringArray, p: Vector2, rua: String) -> void:
	if not pts.is_empty() and pts[-1].distance_to(p) < 0.05:
		return
	if not pts.is_empty():
		ruas.append(rua)
	pts.append(p)


## A ponta de verdade (a porta fica encostada na parede: a grade começa no metro livre ao lado) entra no fim.
static func _fechar(pts: PackedVector2Array, ruas: PackedStringArray, de: Vector2, ate: Vector2) -> Dictionary:
	if pts[0].distance_to(de) > 0.6:
		pts.insert(0, de)
		ruas.insert(0, "")
	if pts[-1].distance_to(ate) > 0.6:
		pts.append(ate)
		ruas.append("")
	return {"pts": pts, "ruas": ruas, "m": comprimento(pts)}


static func comprimento(pts: PackedVector2Array) -> float:
	var m := 0.0
	for i in range(1, pts.size()):
		m += pts[i - 1].distance_to(pts[i])
	return m


## O chão livre mais perto (o destino pode ser a porta, colada na parede).
static func solto(q: Vector2) -> Vector2:
	if MapaCidade.chao_em(q) != MapaCidade.PAREDE:
		return q
	var melhor := q
	var d_melhor := INF
	for raio in range(1, 9):
		for x in range(-raio, raio + 1):
			for z in range(-raio, raio + 1):
				if maxi(absi(x), absi(z)) != raio:
					continue
				var p := (q + Vector2(x, z)).floor() + Vector2(0.5, 0.5)
				var d := p.distance_to(q)
				if d < d_melhor and MapaCidade.chao_em(p) != MapaCidade.PAREDE:
					d_melhor = d
					melhor = p
		if d_melhor <= raio:
			break
	return melhor


## As ruas onde dá pra chegar a pé: [[trecho, ponto na rua, caminho, metros]...], da mais perto pra mais longe.
static func _saidas(q: Vector2, fechado: Array) -> Array:
	var perto := []
	for i in _trechos.size():
		var p := Geometry2D.get_closest_point_to_segment(q, _trechos[i][0], _trechos[i][1])
		var d := p.distance_to(q)
		if d < ALCANCE:
			perto.append([d, i, p])
	perto.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var r := []
	var por_rua := {}
	var mais_curta := INF
	for c: Array in perto:
		if float(c[0]) > mais_curta * 2.5 + 70.0:
			break  # em linha reta já é mais longe que a pé até a outra: não vai ser por ela
		var rua: String = _trechos[c[1]][4]
		if por_rua.has(rua):
			continue  # uma saída por rua: a mais perto
		por_rua[rua] = true
		var livre := solto(c[2])
		var pts := PackedVector2Array([q, c[2]]) if _livre_entre(q, c[2], fechado) else a_pe(q, livre, fechado)
		if pts.is_empty():
			continue
		if pts[-1].distance_to(c[2]) > 0.05:
			pts.append(c[2])
		r.append([c[1], c[2], pts, comprimento(pts)])
		mais_curta = minf(mais_curta, r[-1][3])
		if r.size() == 1 and c[0] < 7.0 and MapaCidade.chao_em(q) == MapaCidade.RUA:
			break  # já está no asfalto
		if r.size() >= SAIDAS:
			break
	return r


## O caminho a pé pela grade, já esticado (sem escadinha). Vazio = não dá.
static func a_pe(de: Vector2, ate: Vector2, fechado: Array = []) -> PackedVector2Array:
	var g := AStarGrid2D.new()
	var folga := Vector2(FOLGA, FOLGA)
	var r := Rect2(de, Vector2.ZERO).expand(ate)
	var ini := Vector2i((r.position - folga).floor())
	var fim := Vector2i((r.end + folga).ceil())
	g.region = Rect2i(ini, fim - ini)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	var meio := Vector2(0.5, 0.5)
	var recorte := PackedVector2Array([Vector2(ini), Vector2(fim.x, ini.y), Vector2(fim), Vector2(ini.x, fim.y)])
	fechado = fechado.filter(func(l: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(l, recorte).is_empty())
	# lida em pedaços corridos de parede: metro a metro o celular engasgava
	var grade := MapaCidade.grade()
	var area := MapaCidade.area()
	var canto := Vector2i(area.position)
	var lado := int(area.size.x)
	for z in range(ini.y, fim.y):
		var dentro := z >= canto.y and z < canto.y + lado
		var linha := (z - canto.y) * lado - canto.x
		var de_x := ini.x
		while de_x < fim.x:
			if dentro and de_x >= canto.x and de_x < canto.x + lado and grade[linha + de_x] != MapaCidade.PAREDE:
				de_x += 1
				continue
			var ate_x := de_x + 1
			while ate_x < fim.x and not (dentro and ate_x >= canto.x and ate_x < canto.x + lado and grade[linha + ate_x] != MapaCidade.PAREDE):
				ate_x += 1
			g.fill_solid_region(Rect2i(de_x, z, ate_x - de_x, 1))
			de_x = ate_x
	for l: PackedVector2Array in fechado:
		var r_l := Rect2(l[0], Vector2.ZERO)
		for p in l:
			r_l = r_l.expand(p)
		for z in range(maxi(ini.y, floori(r_l.position.y)), mini(fim.y, ceili(r_l.end.y))):
			for x in range(maxi(ini.x, floori(r_l.position.x)), mini(fim.x, ceili(r_l.end.x))):
				if Geometry2D.is_point_in_polygon(Vector2(x, z) + meio, l):
					g.set_point_solid(Vector2i(x, z))
	var a := Vector2i(de.floor())
	var b := Vector2i(ate.floor())
	g.set_point_solid(a, false)
	g.set_point_solid(b, false)
	var ids := g.get_id_path(a, b)
	if ids.is_empty():
		return PackedVector2Array()
	var pts := PackedVector2Array([de])
	var i := 0
	while i < ids.size() - 1:
		var k := ids.size() - 1
		while k > i + 1 and not _livre_entre(pts[-1], ate if k == ids.size() - 1 else Vector2(ids[k]) + meio, fechado):
			k -= maxi(1, (k - i) / 6)
		i = maxi(k, i + 1)
		pts.append(ate if i >= ids.size() - 1 else Vector2(ids[i]) + meio)
	return pts


static func _cercado(p: Vector2, fechado: Array) -> bool:
	for l: PackedVector2Array in fechado:
		if Geometry2D.is_point_in_polygon(p, l):
			return true
	return false


static func _livre_entre(a: Vector2, b: Vector2, fechado: Array) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.45))
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		if MapaCidade.chao_em(p) == MapaCidade.PAREDE or _cercado(p, fechado):
			return false
	return true


# --- As manobras ----------------------------------------------------------------------------------

## O que vem pela frente na rota: [{m: a quantos metros do começo, tipo: "direita"|"esquerda"|"rotatoria"|"volta"|"chegada", rua}].
static func manobras(r: Dictionary) -> Array:
	var lista := []
	var pts: PackedVector2Array = r["pts"]
	var ruas: PackedStringArray = r["ruas"]
	var m := 0.0
	var atual := ""
	for i in range(1, pts.size()):
		var rua := ruas[i - 1]
		if rua != "" and rua != atual:
			if atual != "" or i > 1:
				# o ângulo sai de 8 m antes e 8 m depois: a dobra miúda do eixo não conta
				var antes := pts[i - 1] - ponto_a(pts, m - 8.0)
				var depois := ponto_a(pts, m + 8.0) - pts[i - 1]
				var giro := antes.angle_to(depois) if antes.length() > 0.5 and depois.length() > 0.5 else 0.0
				if rua.begins_with("rotatoria"):
					lista.append({"m": m, "tipo": "rotatoria", "rua": _depois_da_rotatoria(ruas, i - 1)})
				elif atual.begins_with("rotatoria"):
					pass  # já foi dita na entrada
				elif absf(giro) > deg_to_rad(140.0):
					lista.append({"m": m, "tipo": "volta", "rua": rua})
				elif absf(giro) > deg_to_rad(28.0):
					lista.append({"m": m, "tipo": "direita" if giro > 0.0 else "esquerda", "rua": rua})
				else:
					lista.append({"m": m, "tipo": "frente", "rua": rua})
			atual = rua
		m += pts[i - 1].distance_to(pts[i])
	lista.append({"m": m, "tipo": "chegada", "rua": ""})
	return lista


static func _depois_da_rotatoria(ruas: PackedStringArray, de: int) -> String:
	for i in range(de, ruas.size()):
		if not ruas[i].begins_with("rotatoria"):
			return ruas[i]
	return ""


## O ponto a `m` metros do começo da linha.
static func ponto_a(pts: PackedVector2Array, m: float) -> Vector2:
	if m <= 0.0:
		return pts[0]
	for i in range(1, pts.size()):
		var d := pts[i - 1].distance_to(pts[i])
		if m <= d:
			return pts[i - 1].lerp(pts[i], m / maxf(d, 0.001))
		m -= d
	return pts[-1]


## Onde se está na linha: {m: metros já andados, d: distância da linha, i: trecho}. Só olha de `de_m` − 25 em diante.
static func progresso(pts: PackedVector2Array, q: Vector2, de_m := 0.0) -> Dictionary:
	var r := {"m": de_m, "d": INF, "i": 0}
	var m := 0.0
	for i in range(1, pts.size()):
		var d := pts[i - 1].distance_to(pts[i])
		if m + d >= de_m - 25.0:
			var p := Geometry2D.get_closest_point_to_segment(q, pts[i - 1], pts[i])
			var longe := p.distance_to(q) + absf(m + pts[i - 1].distance_to(p) - de_m) * 0.02  # empate: a volta mais perto de onde já estava
			if longe < r["d"]:
				r = {"m": m + pts[i - 1].distance_to(p), "d": p.distance_to(q), "i": i - 1}
		m += d
	return r
