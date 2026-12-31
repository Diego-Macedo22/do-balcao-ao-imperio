class_name MapaEsteiras
extends RefCounted
## A ligação das esteiras: recebe as peças (id e lugar) e diz por onde um pacote anda. Só contas: serve pra loja aberta, pra prévia da
## Obra e pra unidade sem o jogador. Quem move os pacotes é a RedeEsteiras.
##
## Cada peça tem bocas nas pontas. Duas bocas no mesmo ponto, uma de frente pra outra, se ligam. Entrada, saída, junção e desvio têm
## mão certa; reta, curva, serpentina e passagem não: pegam o sentido de quem está ligado nelas.

const ALTO := 0.62  # m: a borracha
const PERTO := 0.17  # m entre duas bocas pra valer como ligadas (a peça posta à mão nunca cai no milímetro)

## bocas: [modo, x, z, dx, dz] ("e" entra, "s" sai, "x" tanto faz). trechos: [boca de onde vem, boca pra onde vai], -1 = o meio da peça.
const FORMAS := {
	"esteira_entrada": {"tipo": "entrada", "bocas": [["s", 0.5, 0, 1, 0]], "trechos": [[-1, 0]]},
	"esteira_reta": {"tipo": "reta", "bocas": [["x", -0.5, 0, -1, 0], ["x", 0.5, 0, 1, 0]], "trechos": [[0, 1]]},
	"esteira_postal": {"tipo": "reta", "bocas": [["x", -1.0, 0, -1, 0], ["x", 1.0, 0, 1, 0]], "trechos": [[0, 1]]},
	"esteira_curva": {"tipo": "curva", "bocas": [["x", -0.5, 0, -1, 0], ["x", 0, 0.5, 0, 1]], "trechos": [[0, 1]]},
	"esteira_serpentina": {"tipo": "serpentina", "bocas": [["x", -0.75, -0.5, -1, 0], ["x", 0.75, 0.5, 1, 0]], "trechos": [[0, 1]]},
	"esteira_passagem": {"tipo": "passagem", "bocas": [["x", -1.0, 0, -1, 0], ["x", 1.0, 0, 1, 0]], "trechos": [[0, 1]]},
	"esteira_saida": {"tipo": "saida", "bocas": [["e", -0.25, 0, -1, 0]], "trechos": [[0, -1]]},
	"esteira_juncao": {"tipo": "juncao", "bocas": [["e", -0.25, 0, -1, 0], ["e", 0, -0.25, 0, -1], ["e", 0, 0.25, 0, 1], ["s", 0.25, 0, 1, 0]],
		"trechos": [[0, -1], [1, -1], [2, -1], [-1, 3]]},
	"esteira_desvio": {"tipo": "desvio", "bocas": [["e", -0.25, 0, -1, 0], ["s", 0.25, 0, 1, 0], ["s", 0, -0.25, 0, -1], ["s", 0, 0.25, 0, 1]],
		"trechos": [[0, -1], [-1, 1], [-1, 2], [-1, 3]]},
	"esteira_auto": {"tipo": "auto", "bocas": [["e", -0.25, 0, -1, 0], ["s", 0.25, 0, 1, 0], ["s", 0, -0.25, 0, -1], ["s", 0, 0.25, 0, 1]],
		"trechos": [[0, -1], [-1, 1], [-1, 2], [-1, 3]]},
	"esteira_triagem": {"tipo": "triagem", "bocas": [["e", -0.5, 0, -1, 0], ["s", 0.5, 0, 1, 0], ["s", 0, -0.5, 0, -1], ["s", 0, 0.5, 0, 1]],
		"trechos": [[0, -1], [-1, 1], [-1, 2], [-1, 3]]},
}
const DE_NO := ["juncao", "desvio", "auto", "triagem"]  # têm um meio de onde se escolhe caminho: no lugar da borracha, bolinhas


## Um pedaço de caminho dentro de uma peça, no sentido em que o pacote anda.
class Trecho extends RefCounted:
	var peca := 0  # índice em MapaEsteiras.pecas
	var tipo := ""
	var ordem := 0  # qual dos trechos da peça
	var ao_contrario := false  # o sentido que ganhou é o oposto do desenho da peça
	var pts := PackedVector3Array()  # no espaço da peça
	var ate := PackedFloat32Array()  # quanto já andou em cada ponto
	var comp := 0.0
	var xf := Transform3D.IDENTITY
	var boca_fim := -1  # índice em MapaEsteiras.bocas; -1 = acaba no meio da peça
	var boca_ini := -1
	var prox: Array[Trecho] = []
	var antes: Array[Trecho] = []
	var fila: Array = []  # de quem vai na frente pro último (RedeEsteiras.Item)

	func fechar() -> void:
		ate.clear()
		ate.append(0.0)
		for i in range(1, pts.size()):
			ate.append(ate[i - 1] + pts[i].distance_to(pts[i - 1]))
		comp = ate[-1]

	## O ponto a `s` metros do começo, na loja; a direção vai em `Transform3D.basis.x`.
	func lugar(s: float) -> Transform3D:
		var i := 1
		while i < ate.size() - 1 and ate[i] < s:
			i += 1
		var d := (pts[i] - pts[i - 1]).normalized()
		var p := pts[i - 1] + d * (s - ate[i - 1])
		return xf * Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), p)

	## A quantos metros do começo fica o ponto do caminho mais perto de `p` (na loja), e a que distância dele: [s, distância].
	func mais_perto(p: Vector3) -> Array:
		var l := xf.affine_inverse() * p
		var melhor := [0.0, INF]
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var q := Geometry3D.get_closest_point_to_segment(l, a, b)
			var d := Vector2(q.x - l.x, q.z - l.z).length()
			if d < melhor[1]:
				melhor = [ate[i - 1] + a.distance_to(q), d]
		return melhor


var pecas: Array = []  # [{id, xf, ref}]
var bocas: Array = []  # [{peca, n, modo, p, d, liga, choque}]
var trechos: Array[Trecho] = []
var da_peca: Array = []  # índice da peça -> [Trecho]


static func eh(id: String) -> bool:
	return FORMAS.has(id)


static func tipo(id: String) -> String:
	return str((FORMAS.get(id, {}) as Dictionary).get("tipo", ""))


## `lista`: [{id, xf, ref}]; `ref` volta intacto (o móvel na loja, a entrada do layout...).
static func montar(lista: Array) -> MapaEsteiras:
	var m := MapaEsteiras.new()
	m.pecas = lista
	m._por_bocas()
	m._ligar()
	m._orientar()
	m._tracar()
	return m


## Do layout salvo (a unidade sem o jogador não tem nó nenhum).
static func do_layout(entradas: Array) -> MapaEsteiras:
	var lista := []
	for e: Dictionary in entradas:
		if eh(str(e.get("id", ""))):
			var p: Array = e.get("pos", [0, 0, 0])
			var g := deg_to_rad(float(e["giro"])) if e.has("giro") else float(e.get("rot", 0)) * PI / 2.0
			lista.append({"id": str(e["id"]), "xf": Transform3D(Basis(Vector3.UP, g), Vector3(p[0], p[1], p[2])), "ref": e})
	return montar(lista)


func _por_bocas() -> void:
	for i in pecas.size():
		var xf: Transform3D = pecas[i]["xf"]
		var n := 0
		for b: Array in FORMAS[pecas[i]["id"]]["bocas"]:
			bocas.append({"peca": i, "n": n, "modo": b[0], "p": xf * Vector3(b[1], 0, b[2]), "d": (xf.basis * Vector3(b[3], 0, b[4])).normalized(), "liga": -1, "choque": false, "solta": false})
			n += 1


func _ligar() -> void:
	var grade := {}
	for i in bocas.size():
		var c := _casa(bocas[i]["p"])
		if not grade.has(c):
			grade[c] = []
		grade[c].append(i)
	for i in bocas.size():
		var a: Dictionary = bocas[i]
		if a["liga"] >= 0:
			continue
		var c := _casa(a["p"])
		var melhor := -1
		var perto := PERTO
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for k: int in grade.get(c + Vector2i(dx, dz), []):
					var b: Dictionary = bocas[k]
					if k == i or b["peca"] == a["peca"] or b["liga"] >= 0 or (a["d"] as Vector3).dot(b["d"]) > -0.9:
						continue
					var d := (a["p"] as Vector3).distance_to(b["p"])
					if d < perto:
						perto = d
						melhor = k
		if melhor >= 0:
			a["liga"] = melhor
			bocas[melhor]["liga"] = i


static func _casa(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / 0.5), floori(p.z / 0.5))


## Quem tem mão certa manda; o sentido corre de boca em boca pelas peças que tanto faz.
func _orientar() -> void:
	for modo in ["s", "e"]:
		_correr(range(bocas.size()).filter(func(i): return bocas[i]["modo"] == modo))
	for b: Dictionary in bocas:
		b["solta"] = b["modo"] == "x"
	for i in bocas.size():  # linha solta, sem entrada nem saída: anda do lado A pro B até alguém mandar
		if bocas[i]["modo"] == "x":
			bocas[i]["modo"] = "e"
			var o := _outra(i)
			bocas[o]["modo"] = "s"
			_correr([i, o])
	for b: Dictionary in bocas:
		if b["liga"] >= 0 and bocas[b["liga"]]["modo"] == b["modo"]:  # duas saídas de frente uma pra outra: não passa nada
			bocas[b["liga"]]["liga"] = -1
			bocas[b["liga"]]["choque"] = true
			b["liga"] = -1
			b["choque"] = true


func _outra(i: int) -> int:
	return i + 1 if bocas[i]["n"] == 0 else i - 1


func _correr(fila: Array) -> void:
	while not fila.is_empty():
		var i: int = fila.pop_back()
		var l: int = bocas[i]["liga"]
		if l < 0 or bocas[l]["modo"] != "x":
			continue
		var m: String = bocas[i]["modo"]
		bocas[l]["modo"] = "e" if m == "s" else "s"
		var o := _outra(l)
		bocas[o]["modo"] = m
		fila.append(o)


func _tracar() -> void:
	var primeira := []
	for b in bocas.size():
		if bocas[b]["n"] == 0:
			primeira.append(b)
	var comeca := {}  # boca -> trecho que começa nela
	for i in pecas.size():
		var f: Dictionary = FORMAS[pecas[i]["id"]]
		var meus: Array[Trecho] = []
		for k in (f["trechos"] as Array).size():
			var par: Array = f["trechos"][k]
			var t := Trecho.new()
			t.peca = i
			t.tipo = f["tipo"]
			t.ordem = k
			t.xf = pecas[i]["xf"]
			t.pts = pontos(pecas[i]["id"], k)
			t.boca_ini = primeira[i] + par[0] if par[0] >= 0 else -1
			t.boca_fim = primeira[i] + par[1] if par[1] >= 0 else -1
			if t.boca_ini >= 0 and bocas[t.boca_ini]["modo"] == "s":
				t.ao_contrario = true
				t.pts.reverse()
				var a := t.boca_ini
				t.boca_ini = t.boca_fim
				t.boca_fim = a
			t.fechar()
			trechos.append(t)
			meus.append(t)
			if t.boca_ini >= 0:
				comeca[t.boca_ini] = t
		da_peca.append(meus)
	for t in trechos:
		if t.boca_fim >= 0:
			var l: int = bocas[t.boca_fim]["liga"]
			if l >= 0 and comeca.has(l):
				t.prox.append(comeca[l])
		else:
			for o: Trecho in da_peca[t.peca]:
				if o != t and o.boca_ini < 0:
					t.prox.append(o)
		for o in t.prox:
			o.antes.append(t)


## Os pontos do trecho `k` da peça `id`, no sentido do desenho.
static func pontos(id: String, k: int) -> PackedVector3Array:
	var f: Dictionary = FORMAS[id]
	var r := PackedVector3Array()
	var y := ALTO
	match str(f["tipo"]):
		"entrada":
			return PackedVector3Array([Vector3(-0.22, y, 0), Vector3(0.5, y, 0)])
		"saida":
			return PackedVector3Array([Vector3(-0.25, y, 0), Vector3(0.06, y, 0)])
		"curva":
			for i in 9:
				var a := -PI / 2.0 + PI / 2.0 * i / 8.0
				r.append(Vector3(-0.5 + 0.5 * cos(a), y, 0.5 + 0.5 * sin(a)))
			return r
		"serpentina":
			r.append(Vector3(-0.75, y, -0.5))
			for i in 9:
				var a := -PI / 2.0 + PI * i / 8.0
				r.append(Vector3(0.5 + 0.25 * cos(a), y, -0.25 + 0.25 * sin(a)))
			for i in 9:
				var a := -PI / 2.0 - PI * i / 8.0
				r.append(Vector3(-0.5 + 0.25 * cos(a), y, 0.25 + 0.25 * sin(a)))
			r.append(Vector3(0.75, y, 0.5))
			return r
		"passagem":  # desce por dentro da torre, passa por baixo do piso e sobe do outro lado
			return PackedVector3Array([Vector3(-1.0, y, 0), Vector3(-0.86, y, 0), Vector3(-0.7, -0.45, 0), Vector3(0.7, -0.45, 0), Vector3(0.86, y, 0), Vector3(1.0, y, 0)])
	var par: Array = f["trechos"][k]
	var de: Array = f["bocas"][par[0]] if par[0] >= 0 else ["", 0, 0]
	var ate_b: Array = f["bocas"][par[1]] if par[1] >= 0 else ["", 0, 0]
	return PackedVector3Array([Vector3(de[1], y, de[2]), Vector3(ate_b[1], y, ate_b[2])])


# --- Encaixe (Obra) -------------------------------------------------------------------------------

## Os lugares em que uma peça `id` se liga numa boca livre, do mais perto de `pos` pro mais longe: [[Transform3D, distância], ...].
## `giro`: NAN aceita qualquer giro; senão, só os que diferem dele até `folga` rad.
func encaixes(id: String, pos: Vector3, giro := NAN, folga := 0.06, ate_onde := INF) -> Array:
	var r := []
	for b: Dictionary in bocas:
		if b["liga"] >= 0 or b["choque"]:
			continue
		for m: Array in FORMAS[id]["bocas"]:
			if m[0] == b["modo"] and not b["solta"]:
				continue
			var g := wrapf(atan2(b["d"].z, -b["d"].x) - atan2(-float(m[4]), float(m[3])), -PI, PI)
			if not is_nan(giro) and absf(angle_difference(g, giro)) > folga:
				continue
			var bas := Basis(Vector3.UP, g)
			var p: Vector3 = b["p"] - bas * Vector3(m[1], 0, m[2])
			var d := Vector2(p.x - pos.x, p.z - pos.z).length()
			if d <= ate_onde:
				r.append([Transform3D(bas, p), d, b["peca"]])
	r.sort_custom(func(a, c): return a[1] < c[1])
	return r
