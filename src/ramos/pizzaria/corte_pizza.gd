class_name CortePizza
extends RefCounted
## Contas e malhas da pizza cortada de verdade. Cada corte é uma reta que atravessa a pizza; a pizza começa como
## um círculo e cada reta parte em dois os pedaços que cruza. Cada pedaço tem o polígono dele (área, meio) e a
## malha dele: as camadas (massa, molho, queijo, coberturas, orégano) são recortadas triângulo por triângulo, com a
## parede da massa no corte, e os pedaços se afastam um do outro.
##
## pizza["cortes"] = [[x1, z1, x2, z2], ...] em raios da pizza (-1..1), na ordem em que o jogador cortou.

const RAIO := 0.16  # da massa, no espaço do Corpo (PizzaVisual)
const LADOS := 48
const MAX_PEDACOS := 16
const LASCA := 0.012  # pedaço menor que isso da pizza não conta (corte em cima de outro)
const IMA_MEIO := 0.10  # passou perto do meio: vai pelo meio (o dedo não acerta o milímetro)
const COR_MIOLO := Color("#F3DDAE")
const GUARDAR := 8

static var _prontas := {}  # chave da pizza -> pedaços
static var _ordem: Array = []
static var _material_parede: StandardMaterial3D


# --- Retas e pedaços ----------------------------------------------------------------------------

## A reta que passa pelos dois pontos, de borda a borda. [] = os dois pontos estão juntos ou a reta passa fora.
static func reta(de: Vector2, ate: Vector2) -> Array:
	var dir := ate - de
	if dir.length() < 0.05:
		return []
	dir = dir.normalized()
	var perto := de - dir * de.dot(dir)  # o ponto da reta mais perto do meio
	if perto.length() < IMA_MEIO:
		perto = Vector2.ZERO
	if perto.length() > 0.96:
		return []
	var meia := sqrt(1.0 - perto.length_squared())
	var a := perto - dir * meia
	var b := perto + dir * meia
	return [a.x, a.y, b.x, b.y]


## n pedaços iguais (n par): retas pelo meio.
static func iguais(n: int, giro := 0.0) -> Array:
	var lista: Array = []
	for k in n / 2:
		var d := Vector2.from_angle(giro + k * TAU / n)
		lista.append([-d.x, -d.y, d.x, d.y])
	return lista


## Os cortes da pizza. Pizza antiga só dizia "fatiada": vale o corte em 6 de sempre.
static func cortes(pizza: Dictionary) -> Array:
	var c: Array = pizza.get("cortes", [])
	return iguais(6) if c.is_empty() and pizza.get("fatiada", false) else c


static func circulo() -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in LADOS:
		p.append(Vector2.from_angle(i * TAU / LADOS))
	return p


## Os polígonos dos pedaços, em raios da pizza.
static func poligonos(lista: Array) -> Array:
	var saida: Array = [circulo()]
	for c in lista:
		var novas: Array = []
		for p in saida:
			var par := _partir(p, c)
			if area(par[0]) < LASCA * PI or area(par[1]) < LASCA * PI:
				novas.append(p)  # a reta só raspa neste pedaço
			else:
				novas.append_array(par)
		saida = novas
	return saida


static func _lado(p: Vector2, c: Array) -> float:
	var a := Vector2(c[0], c[1])
	return (Vector2(c[2], c[3]) - a).normalized().cross(p - a)


static func _partir(p: PackedVector2Array, c: Array) -> Array:
	var de_ca := PackedVector2Array()
	var de_la := PackedVector2Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var da := _lado(a, c)
		var db := _lado(b, c)
		if da >= 0.0:
			de_ca.append(a)
		if da <= 0.0:
			de_la.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			var m := a.lerp(b, da / (da - db))
			de_ca.append(m)
			de_la.append(m)
	return [de_ca, de_la]


static func area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) / 2.0


static func meio(p: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	var total := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var k := a.cross(b)
		total += k
		s += (a + b) * k
	return s / (3.0 * total) if absf(total) > 0.0001 else Vector2.ZERO


static func contar(lista: Array) -> int:
	return poligonos(lista).size()


## Quanto cada pedaço anda pra fora: o mesmo vão com 4 ou com 12 pedaços.
static func afastar(n: int) -> float:
	return clampf(0.045 + 0.014 * n, 0.06, 0.2)


# --- Nota ---------------------------------------------------------------------------------------

## Como ficou o corte: {"n", "quer", "desigual" (0 = todos iguais), "nota": perfeito|bom|irregular|numero_errado|inteira}.
## quer 0 = o cliente não disse quantos: vale só a regularidade.
static func avaliar(pizza: Dictionary, quer := 0) -> Dictionary:
	var lista := cortes(pizza)
	var polis := poligonos(lista)
	var n := polis.size()
	var r := {"n": n, "quer": quer, "desigual": 0.0, "nota": "perfeito"}
	if n <= 1:
		r["nota"] = "inteira"
		return r
	var media := PI / n
	var soma := 0.0
	for p in polis:
		soma += pow(area(p) / media - 1.0, 2.0)
	r["desigual"] = sqrt(soma / n)
	if quer > 0 and n != quer:
		r["nota"] = "numero_errado"
	elif r["desigual"] > _cfg("bom", 0.42):
		r["nota"] = "irregular"
	elif r["desigual"] > _cfg("perfeito", 0.2):
		r["nota"] = "bom"
	return r


## Quanto o corte tira da nota do prato (irregular vale menos, mas nunca invalida a pizza).
static func desconto(av: Dictionary) -> float:
	var irregular := _cfg("tira_irregular", 0.6) if float(av["desigual"]) > _cfg("bom", 0.42) else 0.0
	match str(av["nota"]):
		"inteira":
			return _cfg("tira_inteira", 1.0) if int(av["quer"]) > 0 else float(PizzaVisual.config().get("nota_sem_cortar", 0.5))
		"numero_errado":
			return minf(_cfg("tira_por_pedaco", 0.3) * absi(int(av["n"]) - int(av["quer"])), _cfg("tira_max", 1.2)) + irregular
		"irregular":
			return irregular
	return 0.0


## Estrelas de montagem que o corte derruba.
static func estrelas_perdidas(av: Dictionary) -> float:
	return {"bom": 0.25, "irregular": 1.0, "numero_errado": 1.5, "inteira": 2.0}.get(str(av.get("nota", "")), 0.0)


static func _cfg(chave: String, padrao: float) -> float:
	return float((PizzaVisual.config().get("corte", {}) as Dictionary).get(chave, padrao))


# --- Malhas -------------------------------------------------------------------------------------

## Os pedaços da pizza: [{"poli", "meio" (m), "camadas": [{mat, v, n, uv, cor}]}]. Fica guardado: a mesma pizza
## aparece na bancada, na mão e na mesa, e um corte novo parte dos pedaços do corte anterior.
static func pedacos(pizza: Dictionary, estagio: String) -> Array:
	var lista := cortes(pizza)
	var base := _chave(pizza, estagio)
	var chave := base + str(lista)
	if _prontas.has(chave):
		return _prontas[chave]
	var saida: Array
	if lista.is_empty():
		saida = [{"poli": circulo(), "meio": Vector2.ZERO, "camadas": _camadas(pizza, estagio)}]
	else:
		var antes := pizza.duplicate()
		antes["fatiada"] = false
		antes["cortes"] = lista.slice(0, -1)
		saida = []
		var c: Array = lista[-1]
		for p in pedacos(antes, estagio):
			var par := _partir(p["poli"], c)
			if area(par[0]) < LASCA * PI or area(par[1]) < LASCA * PI:
				saida.append(p)
			else:
				var ca: Array = []
				var la: Array = []
				for camada in p["camadas"]:
					var dois := _partir_malha(camada, c)
					if not (dois[0]["v"] as PackedVector3Array).is_empty():
						ca.append(dois[0])
					if not (dois[1]["v"] as PackedVector3Array).is_empty():
						la.append(dois[1])
				saida.append({"poli": par[0], "meio": meio(par[0]) * RAIO, "camadas": ca})
				saida.append({"poli": par[1], "meio": meio(par[1]) * RAIO, "camadas": la})
	_prontas[chave] = saida
	_ordem.append(chave)
	while _ordem.size() > GUARDAR:
		_prontas.erase(_ordem.pop_front())
	return saida


static func _chave(pizza: Dictionary, estagio: String) -> String:
	return str([pizza.get("coberturas", []), pizza.get("seed", 1), pizza.get("desvios", {}), pizza.get("oregano", false), estagio])


## As camadas da pizza inteira viradas em triângulos soltos, uma por material.
static func _camadas(pizza: Dictionary, estagio: String) -> Array:
	var inteira := pizza.duplicate()
	inteira["fatiada"] = false
	inteira["cortes"] = []
	var no := PizzaVisual.criar(inteira, estagio)
	var corpo := no.get_node("Corpo") as Node3D
	var por_mat := {}
	var ordem: Array = []
	for g in corpo.find_children("*", "GeometryInstance3D", true, false):
		var xf := LancheVisual._transform_ate(g, corpo)
		var malha: Mesh
		var xfs: Array = [xf]
		if g is MultiMeshInstance3D:
			malha = g.multimesh.mesh
			xfs = []
			for i in g.multimesh.instance_count:
				xfs.append(xf * g.multimesh.get_instance_transform(i))
		elif g is MeshInstance3D:
			malha = g.mesh
		if malha == null:
			continue
		for s in malha.get_surface_count():
			var mat: Material = g.material_override if g.material_override != null else malha.surface_get_material(s)
			if g is MeshInstance3D and g.get_surface_override_material(s) != null and g.material_override == null:
				mat = g.get_surface_override_material(s)
			if not por_mat.has(mat):
				por_mat[mat] = {"mat": mat, "v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "cor": PackedColorArray()}
				ordem.append(mat)
			var destino: Dictionary = por_mat[mat]
			var a := malha.surface_get_arrays(s)
			for x in xfs:
				_juntar(destino, a, x)
	no.free()
	return ordem.map(func(m): return por_mat[m])


static func _juntar(destino: Dictionary, a: Array, xf: Transform3D) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var cor: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var tv: PackedVector3Array = xf * v
	var giro := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
	var tn: PackedVector3Array = giro * n
	# Packed*Array dentro de Dictionary é por referência, mas só enquanto não troca: pega, enche e devolve
	var dv: PackedVector3Array = destino["v"]
	var dn: PackedVector3Array = destino["n"]
	var du: PackedVector2Array = destino["uv"]
	var dc: PackedColorArray = destino["cor"]
	for i in idx:
		dv.append(tv[i])
		dn.append(tn[i])
		du.append(uv[i] if i < uv.size() else Vector2.ZERO)
		dc.append(cor[i] if i < cor.size() else Color.WHITE)
	destino["v"] = dv
	destino["n"] = dn
	destino["uv"] = du
	destino["cor"] = dc


## Parte uma sopa de triângulos pela reta. Triângulo que a reta cruza vira três.
static func _partir_malha(m: Dictionary, c: Array) -> Array:
	var v: PackedVector3Array = m["v"]
	var n: PackedVector3Array = m["n"]
	var uv: PackedVector2Array = m["uv"]
	var cor: PackedColorArray = m["cor"]
	var a := Vector2(c[0], c[1]) * RAIO
	var dir := (Vector2(c[2], c[3]) * RAIO - a).normalized()
	var vs := [PackedVector3Array(), PackedVector3Array()]
	var ns := [PackedVector3Array(), PackedVector3Array()]
	var us := [PackedVector2Array(), PackedVector2Array()]
	var cs := [PackedColorArray(), PackedColorArray()]
	var d := PackedFloat32Array([0, 0, 0])
	for t in range(0, v.size(), 3):
		for k in 3:
			var p := v[t + k]
			d[k] = dir.x * (p.z - a.y) - dir.y * (p.x - a.x)
		if (d[0] >= 0.0 and d[1] >= 0.0 and d[2] >= 0.0) or (d[0] <= 0.0 and d[1] <= 0.0 and d[2] <= 0.0):
			var l := 0 if d[0] + d[1] + d[2] >= 0.0 else 1
			for k in 3:
				vs[l].append(v[t + k])
				ns[l].append(n[t + k])
				us[l].append(uv[t + k])
				cs[l].append(cor[t + k])
			continue
		# o vértice que ficou sozinho de um lado e os dois do outro
		var s := 0
		for k in 3:
			if (d[k] > 0.0) != (d[(k + 1) % 3] > 0.0) and (d[k] > 0.0) != (d[(k + 2) % 3] > 0.0):
				s = k
		var i0 := t + s
		var i1 := t + (s + 1) % 3
		var i2 := t + (s + 2) % 3
		var f1 := clampf(d[s] / (d[s] - d[(s + 1) % 3]), 0.0, 1.0)
		var f2 := clampf(d[s] / (d[s] - d[(s + 2) % 3]), 0.0, 1.0)
		var va := v[i0].lerp(v[i1], f1)
		var vb := v[i0].lerp(v[i2], f2)
		var na := n[i0].lerp(n[i1], f1)
		var nb := n[i0].lerp(n[i2], f2)
		var ua := uv[i0].lerp(uv[i1], f1)
		var ub := uv[i0].lerp(uv[i2], f2)
		var ka := cor[i0].lerp(cor[i1], f1)
		var kb := cor[i0].lerp(cor[i2], f2)
		var so := 0 if d[s] > 0.0 else 1
		var ou := 1 - so
		vs[so].append_array([v[i0], va, vb])
		ns[so].append_array([n[i0], na, nb])
		us[so].append_array([uv[i0], ua, ub])
		cs[so].append_array([cor[i0], ka, kb])
		vs[ou].append_array([va, v[i1], v[i2], va, v[i2], vb])
		ns[ou].append_array([na, n[i1], n[i2], na, n[i2], nb])
		us[ou].append_array([ua, uv[i1], uv[i2], ua, uv[i2], ub])
		cs[ou].append_array([ka, cor[i1], cor[i2], ka, cor[i2], kb])
	return [{"mat": m["mat"], "v": vs[0], "n": ns[0], "uv": us[0], "cor": cs[0]},
		{"mat": m["mat"], "v": vs[1], "n": ns[1], "uv": us[1], "cor": cs[1]}]


## A parede do corte: massa clara em cada lado reto do pedaço (a borda redonda já é da própria massa).
static func _paredes(poli: PackedVector2Array, topo: float) -> Dictionary:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := meio(poli)
	for i in poli.size():
		var a := poli[i]
		var b := poli[(i + 1) % poli.size()]
		if ((a + b) / 2.0).length() > 0.985 or a.distance_to(b) < 0.001:
			continue
		var fora := (b - a).orthogonal().normalized()
		if fora.dot((a + b) / 2.0 - c) < 0.0:
			fora = -fora
		# para antes da borda: ali a massa sobe e tem a parede dela
		var pa := a * RAIO * 0.985
		var pb := b * RAIO * 0.985
		var baixo_a := Vector3(pa.x, 0.0005, pa.y)
		var baixo_b := Vector3(pb.x, 0.0005, pb.y)
		var cima_a := baixo_a + Vector3(0, topo + (0.008 if a.length() > 0.97 else 0.0), 0)
		var cima_b := baixo_b + Vector3(0, topo + (0.008 if b.length() > 0.97 else 0.0), 0)
		v.append_array([baixo_a, cima_a, cima_b, baixo_a, cima_b, baixo_b])
		for k in 6:
			n.append(Vector3(fora.x, 0, fora.y))
	return {"v": v, "n": n}


static func _parede() -> StandardMaterial3D:
	if _material_parede == null:
		_material_parede = StandardMaterial3D.new()
		_material_parede.albedo_color = COR_MIOLO
		_material_parede.roughness = 0.95
		_material_parede.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material_parede


## Um pedaço sozinho (nó com a malha dele, no lugar dele, sem o afastamento).
static func no_do_pedaco(p: Dictionary) -> MeshInstance3D:
	return _montar([p], [Vector2.ZERO])


## A pizza cortada numa malha só (um draw call por camada), sem os `comidos` primeiros pedaços.
static func junta(pizza: Dictionary, estagio: String, comidos := 0) -> MeshInstance3D:
	var lista := pedacos(pizza, estagio)
	var k := afastar(lista.size())
	var fica := lista.slice(mini(comidos, lista.size()))
	return _montar(fica, fica.map(func(p): return (p["meio"] as Vector2) * k))


static func _montar(lista: Array, desvios: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var malha := ArrayMesh.new()
	var mats: Array = []
	var juntas: Array = []
	var pv := PackedVector3Array()
	var pn := PackedVector3Array()
	for i in lista.size():
		var d := Vector3(desvios[i].x, 0, desvios[i].y)
		var topo := 0.0
		for c in lista[i]["camadas"]:
			var j := mats.find(c["mat"])
			if j < 0:
				j = mats.size()
				mats.append(c["mat"])
				juntas.append([PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()])
			var alvo: Array = juntas[j]
			alvo[0].append_array(Transform3D(Basis(), d) * (c["v"] as PackedVector3Array))
			alvo[1].append_array(c["n"])
			alvo[2].append_array(c["uv"])
			alvo[3].append_array(c["cor"])
		topo = PizzaVisual.TOPO_MASSA + 0.002
		var pa := _paredes(lista[i]["poli"], topo)
		pv.append_array(Transform3D(Basis(), d) * (pa["v"] as PackedVector3Array))
		pn.append_array(pa["n"])
	for j in juntas.size():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = juntas[j][0]
		a[Mesh.ARRAY_NORMAL] = juntas[j][1]
		a[Mesh.ARRAY_TEX_UV] = juntas[j][2]
		a[Mesh.ARRAY_COLOR] = juntas[j][3]
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		malha.surface_set_material(malha.get_surface_count() - 1, mats[j])
	if not pv.is_empty():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = pv
		a[Mesh.ARRAY_NORMAL] = pn
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		malha.surface_set_material(malha.get_surface_count() - 1, _parede())
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
