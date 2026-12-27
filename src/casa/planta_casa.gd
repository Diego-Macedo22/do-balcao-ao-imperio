class_name PlantaCasa
extends RefCounted
## O espaço da casa: onde cada móvel cabe, em grade de GRADE m, sem entrar em parede nem em outro móvel e sem fechar
## caminho (da porta tem que dar pra chegar a pé em todo cômodo e em tudo que se usa). Só conta, sem nó nenhum.
## Coordenadas: x e z no meio do interior; a porta da rua fica na parede da frente (+Z).

const GRADE := 0.25
const PAREDE := 0.12  # espessura das de dentro
const CORPO := 0.29  # raio do jogador
const PASSO := 0.2  # célula da conta de caminho
const FIXOS := {"vaso": Vector3(0.46, 0.8, 0.66), "pia": Vector3(0.6, 0.85, 0.42), "chuveiro": Vector3(0.95, 2.1, 0.85), "horta": Vector3(1.6, 0.75, 0.5), "trofeus": Vector3(2.4, 1.9, 0.4)}


static func lado(m := {}) -> Vector2:
	var l: Array = (m if not m.is_empty() else Casa.moradia())["lado"]
	return Vector2(l[0], l[1])


static func interior() -> Rect2:
	var l := lado()
	return Rect2(-l / 2.0, l)


## O chão que a peça ocupa, já girada.
static func pegada(id: String, x: float, z: float, g: int) -> Rect2:
	return _rect(Casa.peca(id)["tamanho"], x, z, g)


static func _rect(t: Vector3, x: float, z: float, g: int) -> Rect2:
	var s := Vector2(t.x, t.z) if g % 2 == 0 else Vector2(t.z, t.x)
	return Rect2(Vector2(x, z) - s / 2.0, s)


static func paredes() -> Array[Rect2]:
	var r: Array[Rect2] = []
	for p: Array in Casa.moradia()["paredes"]:
		var a := Vector2(minf(p[0], p[2]), minf(p[1], p[3]))
		var b := Vector2(maxf(p[0], p[2]), maxf(p[1], p[3]))
		r.append(Rect2(a, b - a).grow(PAREDE / 2.0))
	return r


static func fixos() -> Array[Rect2]:
	var r: Array[Rect2] = []
	for f: Array in Casa.moradia()["fixos"]:
		r.append(_rect(FIXOS[f[0]], f[1], f[2], int(f[3])))
	return r


static func entrada() -> Vector2:
	return Vector2(float(Casa.moradia()["porta"]), lado().y / 2.0 - 0.75)


## O pedaço livre na frente da porta (e das caixas que chegam).
static func na_porta() -> Rect2:
	var e := entrada()
	return Rect2(e.x - 0.6, e.y - 0.35, 1.2, 1.1)


# --- Encaixe -----------------------------------------------------------------------------------------------------

## Leva o lugar pedido pro da grade: encosta na parede de fora se estiver perto, sobe no tampo se for coisa de mesa e
## gruda na parede mais perto se for de parede. Devolve {x, z, y, g}.
static func encaixar(id: String, quer: Vector2, g: int, fora := -1) -> Dictionary:
	var p := Casa.peca(id)
	var t: Vector3 = p["tamanho"]
	g = posmod(g, 4)
	if p["camada"] == "parede":
		return _na_parede(t, quer)
	var r := interior()
	var s := _rect(t, 0, 0, g).size
	var v := Vector2(snappedf(quer.x, GRADE), snappedf(quer.y, GRADE))
	if p["camada"] != "tapete" and p["camada"] != "mesa":
		for e in 2:  # a menos de um passo da parede de fora: encosta
			var meio := s[e] / 2.0 + 0.02
			if v[e] - meio - r.position[e] < GRADE * 0.8:
				v[e] = r.position[e] + meio
			elif r.end[e] - v[e] - meio < GRADE * 0.8:
				v[e] = r.end[e] - meio
		for w in paredes():  # e nas de dentro também
			for e in 2:
				var o := 1 - e
				if w.size[e] > PAREDE + 0.01 or absf(v[o] - w.get_center()[o]) > w.size[o] / 2.0 + s[o] / 2.0:
					continue
				var d: float = v[e] - w.get_center()[e]
				var junto := PAREDE / 2.0 + s[e] / 2.0 + 0.02
				if absf(d) > 0.05 and absf(absf(d) - junto) < GRADE * 0.6:
					v[e] = w.get_center()[e] + signf(d) * junto
	for e in 2:
		var m := s[e] / 2.0 + 0.02
		v[e] = clampf(v[e], r.position[e] + m, maxf(r.position[e] + m, r.end[e] - m))
	var y := 0.0
	if p["camada"] == "mesa":
		var i := movel_embaixo(quer, fora)
		if i >= 0:
			var b: Dictionary = Casa.estado()["moveis"][i]
			y = float(Casa.peca(str(b["id"]))["superficie"])
			var tampo := pegada(str(b["id"]), b["x"], b["z"], int(b["g"]))
			var passo := GRADE / 2.0  # no tampo a grade é mais fina, contada do meio dele
			v = tampo.get_center() + (quer - tampo.get_center()).snapped(Vector2(passo, passo))
			for e in 2:
				var folga := maxf(0.0, tampo.size[e] / 2.0 - s[e] / 2.0)
				v[e] = clampf(v[e], tampo.get_center()[e] - folga, tampo.get_center()[e] + folga)
	return {"x": snappedf(v.x, 0.001), "z": snappedf(v.y, 0.001), "y": y, "g": g}


## O móvel com tampo debaixo do ponto (-1 = nenhum).
static func movel_embaixo(v: Vector2, fora := -1) -> int:
	var l: Array = Casa.estado()["moveis"]
	for i in l.size():
		if i != fora and float(Casa.peca(str(l[i]["id"]))["superficie"]) > 0.0 and pegada(str(l[i]["id"]), l[i]["x"], l[i]["z"], int(l[i]["g"])).has_point(v):
			return i
	return -1


## As coisas que estão em cima do móvel `i` (vão junto quando ele anda).
static func em_cima_de(i: int) -> Array[int]:
	var r: Array[int] = []
	var l: Array = Casa.estado()["moveis"]
	if i < 0 or float(Casa.peca(str(l[i]["id"]))["superficie"]) <= 0.0:
		return r
	var tampo := pegada(str(l[i]["id"]), l[i]["x"], l[i]["z"], int(l[i]["g"])).grow(0.02)
	for k in l.size():
		if k != i and Casa.peca(str(l[k]["id"]))["camada"] == "mesa" and float(l[k].get("y", 0)) > 0.0 and tampo.has_point(Vector2(l[k]["x"], l[k]["z"])):
			r.append(k)
	return r


## Faces onde dá pra pendurar: as quatro de fora e os dois lados das de dentro. [eixo ao longo, de, até, onde fica, giro].
static func _faces() -> Array:
	var r := interior()
	var f := [["x", r.position.x, r.end.x, r.position.y, 0], ["x", r.position.x, r.end.x, r.end.y, 2],
		["z", r.position.y, r.end.y, r.position.x, 1], ["z", r.position.y, r.end.y, r.end.x, 3]]
	for w in paredes():
		if w.size.x > w.size.y:
			f.append(["x", w.position.x, w.end.x, w.end.y, 0])
			f.append(["x", w.position.x, w.end.x, w.position.y, 2])
		else:
			f.append(["z", w.position.y, w.end.y, w.end.x, 1])
			f.append(["z", w.position.y, w.end.y, w.position.x, 3])
	return f


static func _na_parede(t: Vector3, quer: Vector2) -> Dictionary:
	var melhor := {}
	var menor := INF
	for f: Array in _faces():
		var ao_longo := quer.x if f[0] == "x" else quer.y
		var fundo := quer.y if f[0] == "x" else quer.x
		var meia := t.x / 2.0 + 0.03
		if float(f[2]) - float(f[1]) < meia * 2.0:
			continue
		var onde := clampf(snappedf(ao_longo, GRADE), float(f[1]) + meia, float(f[2]) - meia)
		var para_dentro := 1.0 if int(f[4]) in [0, 1] else -1.0
		var d := absf(onde - ao_longo) + absf(fundo - float(f[3])) + (0.3 if (fundo - float(f[3])) * para_dentro < -0.05 else 0.0)
		if d < menor:
			menor = d
			var longe := float(f[3]) + para_dentro * (t.z / 2.0 + 0.005)
			melhor = {"x": snappedf(onde if f[0] == "x" else longe, 0.001), "z": snappedf(longe if f[0] == "x" else onde, 0.001), "y": 0.0, "g": int(f[4])}
	return melhor if not melhor.is_empty() else {"x": quer.x, "z": quer.y, "y": 0.0, "g": 0}


# --- Pode ficar aqui? --------------------------------------------------------------------------------------------

## "" = pode; senão a chave do texto com o motivo. `fora` = o índice do móvel que está sendo mudado (e o que está em cima dele).
static func motivo(id: String, lugar: Dictionary, fora: Array = [], caminho := true) -> String:
	var p := Casa.peca(id)
	var t: Vector3 = p["tamanho"]
	var r := pegada(id, lugar["x"], lugar["z"], int(lugar["g"])).grow(-0.01)
	var camada := str(p["camada"])
	var l: Array = Casa.estado()["moveis"]
	if not interior().grow(0.02).encloses(r):
		return "casa_nao_cabe"
	if camada == "parede":
		if _tapa_abertura(r, int(lugar["g"]), float(p["elevar"]), float(p["elevar"]) + t.y):
			return "casa_tapa_janela"
	elif camada != "teto":
		for w in paredes():
			if w.intersects(r):
				return "casa_na_parede"
	if camada in ["chao", "mesa"]:
		for w in fixos():
			if w.intersects(r):
				return "casa_ocupado"
	if camada == "chao" and na_porta().intersects(r):
		return "casa_tapa_porta"
	for i in l.size():
		if fora.has(i):
			continue
		var o := Casa.peca(str(l[i]["id"]))
		if o["camada"] != camada and not (camada == "chao" and o["camada"] == "mesa" and float(l[i].get("y", 0)) <= 0.0) \
				and not (camada == "mesa" and o["camada"] == "chao" and float(lugar["y"]) <= 0.0):
			continue
		if not pegada(str(l[i]["id"]), l[i]["x"], l[i]["z"], int(l[i]["g"])).grow(-0.01).intersects(r):
			continue
		if camada == "parede" and (float(o["elevar"]) >= float(p["elevar"]) + t.y or float(p["elevar"]) >= float(o["elevar"]) + (o["tamanho"] as Vector3).y):
			continue  # um em cima do outro na mesma parede
		return "casa_ocupado"
	if caminho and camada == "chao" and not da_pra_andar(id, lugar, fora):
		return "casa_fecha_caminho"
	return ""


static func _tapa_abertura(r: Rect2, g: int, de: float, ate: float) -> bool:
	var i := interior()
	for j: Array in Casa.moradia()["janelas"]:
		var parede := str(j[0])
		if {"n": 0, "s": 2, "o": 1, "l": 3}[parede] != g:
			continue
		var c := Vector2(j[1], i.position.y if parede == "n" else i.end.y) if parede in ["n", "s"] else Vector2(i.position.x if parede == "o" else i.end.x, j[1])
		if Rect2(c - Vector2(0.62, 0.62), Vector2(1.24, 1.24)).intersects(r) and de < 2.1 and ate > 0.95 and _na_de_fora(r, parede):
			return true
	return g == 2 and _na_de_fora(r, "s") and absf(r.get_center().x - float(Casa.moradia()["porta"])) < r.size.x / 2.0 + 0.6 and de < 2.2


static func _na_de_fora(r: Rect2, parede: String) -> bool:
	var i := interior()
	return {"n": r.position.y - i.position.y, "s": i.end.y - r.end.y, "o": r.position.x - i.position.x, "l": i.end.x - r.end.x}[parede] < 0.2


## Com a peça ali, dá pra ir da porta até todo cômodo e até perto de tudo que se usa?
static func da_pra_andar(id := "", lugar := {}, fora: Array = []) -> bool:
	var solidos: Array[Rect2] = paredes()
	var usos: Array[Rect2] = fixos()
	solidos.append_array(fixos())
	var l: Array = Casa.estado()["moveis"]
	for i in l.size():
		var p := Casa.peca(str(l[i]["id"]))
		if fora.has(i) or p["camada"] != "chao":
			continue
		var r := pegada(str(l[i]["id"]), l[i]["x"], l[i]["z"], int(l[i]["g"]))
		solidos.append(r)
		if p["uso"] != "":
			usos.append(r)
	if id != "":
		var r := pegada(id, lugar["x"], lugar["z"], int(lugar["g"]))
		solidos.append(r)
		if Casa.peca(id)["uso"] != "":
			usos.append(r)
	var area := interior()
	var nx := int(area.size.x / PASSO) + 1
	var nz := int(area.size.y / PASSO) + 1
	var livre := PackedByteArray()
	livre.resize(nx * nz)
	livre.fill(1)
	for x in nx:
		for z in nz:
			var v := area.position + Vector2(x, z) * PASSO
			if not area.grow(-CORPO).has_point(v):
				livre[z * nx + x] = 0
	for s in solidos:
		var g := s.grow(CORPO)
		var a := ((g.position - area.position) / PASSO).ceil()
		var b := ((g.end - area.position) / PASSO).floor()
		for x in range(maxi(0, int(a.x)), mini(nx - 1, int(b.x)) + 1):
			for z in range(maxi(0, int(a.y)), mini(nz - 1, int(b.y)) + 1):
				livre[z * nx + x] = 0
	var inicio := ((entrada() - area.position) / PASSO).round()
	var fila := PackedInt32Array([int(inicio.y) * nx + int(inicio.x)])
	livre[fila[0]] = 2
	var k := 0
	while k < fila.size():
		var c := fila[k]
		k += 1
		var cx := c % nx
		for q: int in [c - nx, c + nx, c - 1 if cx > 0 else -1, c + 1 if cx < nx - 1 else -1]:
			if q >= 0 and q < livre.size() and livre[q] == 1:
				livre[q] = 2
				fila.append(q)
	for c: Array in Casa.moradia()["comodos"].values():
		if not _chega(livre, nx, area, Rect2(c[0], c[1], c[2] - c[0], c[3] - c[1])):
			return false
	for u in usos:
		if not _chega(livre, nx, area, u.grow(0.75)):
			return false
	return true


static func _chega(livre: PackedByteArray, nx: int, area: Rect2, onde: Rect2) -> bool:
	var a := ((onde.position - area.position) / PASSO).ceil()
	var b := ((onde.end - area.position) / PASSO).floor()
	for x in range(maxi(0, int(a.x)), mini(nx - 1, int(b.x)) + 1):
		for z in range(maxi(0, int(a.y)), mini(livre.size() / nx - 1, int(b.y)) + 1):
			if livre[z * nx + x] == 2:
				return true
	return false


## O lugar livre mais perto de `quer` ({} = não tem). Procura em volta, abrindo a roda, e tenta os quatro giros.
static func lugar_livre(id: String, quer: Vector2, g := 0) -> Dictionary:
	var vistos := {}
	var pesados := 0
	var alcance := int(lado().length() / (GRADE * 2.0))
	for raio in alcance:
		var n := maxi(1, raio * 6)
		for giro in 4:
			for i in n:
				var v := quer + Vector2.from_angle(TAU * i / n) * raio * GRADE * 2.0
				if not interior().has_point(v):
					continue
				var c := encaixar(id, v, g + giro)
				if vistos.has(c):
					continue
				vistos[c] = true
				if motivo(id, c, [], false) != "":
					continue
				pesados += 1
				if motivo(id, c) == "":
					return c
				if pesados > 60:  # casa entupida: não trava o jogo procurando
					return {}
	return {}
