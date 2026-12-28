class_name Vias
extends RefCounted
## Por onde anda o trânsito e por onde anda gente (data/cidade2/vias.json, gerado por fontes_dados/vias_cidade.py).
## Tudo em metros do mapa: Vector2(x, z), no espaço da cidade; quem converte pro mundo é o nó VidaCidade.
## Um "caminho" de carro é uma faixa (0 .. nf-1) ou uma conversão dentro do cruzamento (nf em diante): o índice é um só.

const DADOS := "res://data/cidade2/vias.json"
const QUADRA := 64.0
enum { CALCADA, ESQUINA, TRAVESSIA, AREIA }

static var pronta := false
static var _tarefa := -1

static var nf := 0  # quantas faixas
static var pts: Array[PackedVector2Array] = []
static var ac: Array[PackedFloat32Array] = []  # metros acumulados em cada ponto
static var m := PackedFloat32Array()
static var vel := PackedFloat32Array()  # m/s
static var saidas: Array[PackedInt32Array] = []  # faixa -> conversões que saem dela
static var de := PackedInt32Array()  # conversão (índice de caminho - nf) -> faixa de onde vem
static var para := PackedInt32Array()
static var giro := PackedFloat32Array()  # + = direita
static var borda := PackedByteArray()  # a volta na beira do mapa: ali o carro pode sumir
static var contra: Array[PackedInt32Array] = []  # conversão -> caminhos que se cruzam com ela
static var roda := PackedByteArray()  # faixa de rotatória: tem a preferência
static var rua := PackedStringArray()

static var nos := PackedVector2Array()
static var p_pts: Array[PackedVector2Array] = []
static var p_ac: Array[PackedFloat32Array] = []
static var p_ys: Array[PackedFloat32Array] = []  # só na areia (vazio = calçada)
static var p_tipo := PackedByteArray()
static var p_a := PackedInt32Array()
static var p_b := PackedInt32Array()
static var no_passeios: Array[PackedInt32Array] = []
static var zebra_ligs := {}  # travessia -> conversões que passam por cima dela
static var lig_zebras := {}  # conversão -> travessias

static var portas: Array[Dictionary] = []  # {p, passeio, s, tipo, vitrine?, giro_v?}
static var portas_do := {}  # passeio -> [índice da porta]
static var vagas := PackedVector3Array()  # x, z, giro: meio-fio
static var pontos := {}  # as coisas da praia e os bancos: tipo -> [[x, z, giro]]
static var areia := {}
static var _q_faixas := {}  # quadra -> faixas
static var _q_passeios := {}
static var _q_vagas := {}


## Lê o arquivo fora da linha principal: no celular são uns 100 ms.
static func preparar() -> void:
	if pronta or _tarefa >= 0:
		return
	_tarefa = WorkerThreadPool.add_task(_ler)


static func esperar() -> void:
	if conferir():
		return
	preparar()
	WorkerThreadPool.wait_for_task_completion(_tarefa)
	_tarefa = -1


static func conferir() -> bool:
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	return pronta and _tarefa < 0


static func _ler() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
	var faixas: Array = d["faixas"]
	nf = faixas.size()
	for f: Dictionary in faixas:
		_por_caminho(f["pts"], float(f["vel"]))
		saidas.append(PackedInt32Array())
		roda.append(int(f["roda"]))
		rua.append(str(f["rua"]))
	var i := 0
	for l: Dictionary in d["ligacoes"]:
		var g := absf(float(l["giro"]))
		var raio := float(l["m"]) / maxf(g, 0.05)
		_por_caminho(l["pts"], clampf(sqrt(1.9 * raio), 2.0, 8.0))
		saidas[int(l["de"])].append(nf + i)
		de.append(int(l["de"]))
		para.append(int(l["para"]))
		giro.append(float(l["giro"]))
		borda.append(int(l["borda"]))
		var c := PackedInt32Array()
		for k in l["contra"]:
			c.append(nf + int(k))
		contra.append(c)
		i += 1
	nos = _pontos(d["nos_pe"])
	for k in nos.size():
		no_passeios.append(PackedInt32Array())
	i = 0
	for p: Dictionary in d["passeios"]:
		var q := _pontos(p["pts"])
		p_pts.append(q)
		p_ac.append(_acumular(q))
		p_ys.append(PackedFloat32Array(p.get("ys", [])))
		p_tipo.append(int(p["tipo"]))
		p_a.append(int(p["a"]))
		p_b.append(int(p["b"]))
		no_passeios[int(p["a"])].append(i)
		no_passeios[int(p["b"])].append(i)
		if int(p["tipo"]) == TRAVESSIA:
			var ligs := PackedInt32Array()
			var ponta := int(p["ponta"])
			var sai := int(p["faixas"][ponta])  # a faixa que começa nesta travessia
			var chega := int(p["faixas"][1 - ponta])  # e a que acaba nela
			for k in de.size():
				if (chega >= 0 and de[k] == chega) or (sai >= 0 and para[k] == sai):
					ligs.append(nf + k)
					if not lig_zebras.has(nf + k):
						lig_zebras[nf + k] = PackedInt32Array()
					lig_zebras[nf + k].append(i)
			zebra_ligs[i] = ligs
		else:
			_marcar(_q_passeios, q, i)
		i += 1
	i = 0
	for p: Dictionary in d["portas"]:
		var o := {"p": Vector2(p["p"][0], p["p"][1]), "passeio": int(p["passeio"]), "s": float(p["s"]), "tipo": str(p["tipo"])}
		if p.has("vitrine"):
			o["vitrine"] = Vector2(p["vitrine"][0], p["vitrine"][1])
			o["giro_v"] = float(p["vitrine"][2])
		portas.append(o)
		if not portas_do.has(o["passeio"]):
			portas_do[o["passeio"]] = []
		portas_do[o["passeio"]].append(i)
		i += 1
	i = 0
	for v: Array in d["vagas"]:
		vagas.append(Vector3(v[0], v[1], v[2]))
		var q := Vector2i(floori(float(v[0]) / QUADRA), floori(float(v[1]) / QUADRA))
		if not _q_vagas.has(q):
			_q_vagas[q] = PackedInt32Array()
		_q_vagas[q].append(i)
		i += 1
	pontos = d["pontos"]
	areia = d["areia"]
	areia["ys"] = PackedFloat32Array(areia["ys"])
	pronta = true


static func _por_caminho(l: Array, v: float) -> void:
	var q := _pontos(l)
	var a := _acumular(q)
	if pts.size() < nf:
		_marcar(_q_faixas, q, pts.size())
	pts.append(q)
	ac.append(a)
	m.append(a[-1])
	vel.append(v)


static func _pontos(l: Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	r.resize(l.size())
	for i in l.size():
		r[i] = Vector2(l[i][0], l[i][1])
	return r


static func _acumular(q: PackedVector2Array) -> PackedFloat32Array:
	var r := PackedFloat32Array([0.0])
	for i in range(1, q.size()):
		r.append(r[-1] + q[i - 1].distance_to(q[i]))
	return r


static func _marcar(onde: Dictionary, q: PackedVector2Array, i: int) -> void:
	for k in range(1, q.size()):
		var n := maxi(1, ceili(q[k - 1].distance_to(q[k]) / (QUADRA * 0.4)))
		for j in n + 1:
			var p := q[k - 1].lerp(q[k], float(j) / n)
			var c := Vector2i(floori(p.x / QUADRA), floori(p.y / QUADRA))
			if not onde.has(c):
				onde[c] = PackedInt32Array()
			if not (onde[c] as PackedInt32Array).has(i):
				onde[c].append(i)


static func _em_volta(onde: Dictionary, q: Vector2, raio: float) -> PackedInt32Array:
	var r := PackedInt32Array()
	var a := Vector2i(floori((q.x - raio) / QUADRA), floori((q.y - raio) / QUADRA))
	var b := Vector2i(floori((q.x + raio) / QUADRA), floori((q.y + raio) / QUADRA))
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			if onde.has(Vector2i(x, z)):
				r.append_array(onde[Vector2i(x, z)])
	return r


static func faixas_perto(q: Vector2, raio: float) -> PackedInt32Array:
	return _em_volta(_q_faixas, q, raio)


static func passeios_perto(q: Vector2, raio: float) -> PackedInt32Array:
	return _em_volta(_q_passeios, q, raio)


static func vagas_perto(q: Vector2, raio: float) -> PackedInt32Array:
	return _em_volta(_q_vagas, q, raio)


## O ponto a `s` metros do começo da linha.
static func ponto(q: PackedVector2Array, a: PackedFloat32Array, s: float) -> Vector2:
	var i := clampi(a.bsearch(s) - 1, 0, q.size() - 2)
	return q[i].lerp(q[i + 1], clampf((s - a[i]) / maxf(a[i + 1] - a[i], 0.001), 0.0, 1.0))


static func rumo(q: PackedVector2Array, a: PackedFloat32Array, s: float) -> Vector2:
	var i := clampi(a.bsearch(s) - 1, 0, q.size() - 2)
	return q[i].direction_to(q[i + 1])


## Quantos metros desde o começo da linha até o ponto dela mais perto de `p`; e a que distância: Vector2(s, d).
static func perto(q: PackedVector2Array, a: PackedFloat32Array, p: Vector2) -> Vector2:
	var r := Vector2(0.0, INF)
	for i in q.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, q[i], q[i + 1])
		var d := c.distance_to(p)
		if d < r.y:
			r = Vector2(a[i] + q[i].distance_to(c), d)
	return r


static var _cruza := {}


## Onde a conversão `l` passa por cima da travessia `z`: (metros da conversão, metros da travessia).
static func cruza(l: int, z: int) -> Vector2:
	var k := Vector2i(l, z)
	if not _cruza.has(k):
		var melhor := Vector3(0, 0, INF)
		var s := 0.0
		while s <= m[l]:
			var r := perto(p_pts[z], p_ac[z], ponto(pts[l], ac[l], s))
			if r.y < melhor.z:
				melhor = Vector3(s, r.x, r.y)
			s += 0.5
		_cruza[k] = Vector2(melhor.x, melhor.y)
	return _cruza[k]


## A altura da areia (ou do calçadão) neste ponto da praia.
static func altura_da_areia(q: Vector2) -> float:
	var passo: float = areia["passo"]
	var l := int(areia["l"])
	var ys: PackedFloat32Array = areia["ys"]
	var fx := clampf((q.x - float(areia["x0"])) / passo, 0.0, l - 1.001)
	var fz := clampf((q.y - float(areia["z0"])) / passo, 0.0, ys.size() / l - 1.001)
	var i := int(fz) * l + int(fx)
	var u := fx - floorf(fx)
	return lerpf(lerpf(ys[i], ys[i + 1], u), lerpf(ys[i + l], ys[i + l + 1], u), fz - floorf(fz)) / 100.0
