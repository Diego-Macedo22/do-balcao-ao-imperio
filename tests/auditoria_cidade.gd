extends Node
## Mede a cidade montada: (a) a folga entre a base de cada construção e o chão embaixo dela, em toda
## instância; (b) o quanto o colisor passa da parede de verdade, na altura do corpo (0,3 a 1,7 m).
## godot --headless res://tests/auditoria_cidade.tscn     (~40 s, imprime uma linha por modelo)

const CORPO_DE := 0.3
const CORPO_ATE := 1.7
const CHAO := 1 << 20  # camada do chão desenhado, pra sondar sem bater nas casas
const PISO := 1 << 21  # marca o chão sólido da cidade

var linhas: Dictionary = {}  # modelo -> {n, folga, enterrado, sobra, sobra95, vara}
var _espaco: PhysicsDirectSpaceState3D


var sozinha := true  # false: usada pelo testes_cidade, que chama `medir`


func _ready() -> void:
	if not sozinha:
		return
	var c := Cidade.new()
	add_child(c)
	var t := Time.get_ticks_msec()
	c.montar()
	print("cidade montada em %d ms" % (Time.get_ticks_msec() - t))
	await get_tree().physics_frame
	await get_tree().physics_frame
	await medir(c)
	imprimir()
	get_tree().quit()


func imprimir() -> void:
	print("%-22s %5s %8s %9s %8s %8s %7s" % ["modelo", "qtd", "folga m", "enterr. m", "sobra m", "sobra95", "vara %"])
	for m in linhas:
		var l: Dictionary = linhas[m]
		print("%-22s %5d %8.2f %9.2f %8.2f %8.2f %7.0f %s" % [m, l.n, l.folga, l.enterrado, l.sobra, l.sobra95, l.vara, l.pior if l.folga > 0.05 else ""])


## `so`: mede só estes modelos ([] = todos).
func medir(c: Cidade, so: Array = []) -> void:
	_espaco = c.get_world_3d().direct_space_state
	for corpo: StaticBody3D in c.get_child(0).find_children("*", "StaticBody3D", true, false):
		corpo.collision_layer |= PISO
	# o chão que se vê (o sólido tem o meio-fio em rampa)
	var visto := StaticBody3D.new()
	visto.collision_layer = CHAO
	for mi: MeshInstance3D in c.get_child(0).find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).begins_with("faixas"):
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			cs.transform = mi.transform
			visto.add_child(cs)
	c.get_child(0).add_child(visto)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var onde := {}  # modelo -> [malha, [transforms]]
	# lugar vem do JSON: sem janela (headless) o MultiMesh não guarda as posições
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	for id in dados["pedacos"]:
		for it in dados["pedacos"][id]["itens"]:
			var xf := c.global_transform * Cidade.lugar_do_item(it)
			if Cidade.no_lote(xf.origin):
				continue
			var tipo := str(it["tipo"])
			if not onde.has(tipo):
				onde[tipo] = [Cidade._malha(str(dados["modelos"][tipo])), []]
			onde[tipo][1].append(xf)
	for mi: MeshInstance3D in c.get_child(_indice_lojas(c)).find_children("*", "MeshInstance3D", true, false):
		if mi.visible and mi.name != "Media":
			onde[str(mi.name)] = [mi.mesh, [mi.global_transform]]
	var nomes := onde.keys().filter(func(n): return so.is_empty() or n in so)
	nomes.sort()
	var pontos := []
	pontos.resize(nomes.size())
	var malhas := nomes.map(func(n): return [(onde[n][0] as Mesh).surface_get_arrays(0), (onde[n][0] as Mesh).get_aabb()])
	var tarefa := WorkerThreadPool.add_group_task(func(i): pontos[i] = colunas(malhas[i][0], malhas[i][1]), nomes.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarefa)
	for i in nomes.size():
		linhas[nomes[i]] = _um_modelo(pontos[i], malhas[i][1], onde[nomes[i]][1], malhas[i][0])


func _indice_lojas(c: Cidade) -> int:
	for i in c.get_child_count():
		if c.get_child(i).find_child("predio_da_loja", true, false) != null:
			return i
	return 0


## Olha o modelo dos 4 lados. Para cada coluna de `passo` m: a que distância está a parede na altura do
## corpo e em que altura ela começa. [passo, [[lado, k, fundo, y da base, é parede cheia], ...]]
## `pe`: altura do chão no modelo; o que está abaixo não conta.
static func colunas(a: Array, caixa: AABB, alto := 0.05, pe := 0.0) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var grande := maxf(caixa.size.x, caixa.size.z) > 30.0
	var passo := 0.5 if grande else 0.2
	var nh := roundi(2.2 / alto)
	var nx := ceili(caixa.size.x / passo) + 1
	var nz := ceili(caixa.size.z / passo) + 1
	var fundo := []  # por lado: k * nh + h -> distância a partir da face da caixa
	for lado in 4:
		var f := PackedFloat32Array()
		f.resize((nz if lado < 2 else nx) * nh)
		f.fill(INF)
		fundo.append(f)
	var d := 0.2 if grande else 0.05
	var o := caixa.position + Vector3(0, pe, 0)
	var e := caixa.end
	for t in range(0, idx.size(), 3):
		var p := v[idx[t]]
		var q := v[idx[t + 1]]
		var r := v[idx[t + 2]]
		if minf(p.y, minf(q.y, r.y)) > o.y + 2.2:
			continue
		var n := ceili(maxf(p.distance_to(q), maxf(p.distance_to(r), q.distance_to(r))) / d) + 1
		for i in n + 1:
			var ini := p + (q - p) * (float(i) / n)
			var dir := (r - p) / n
			for j in n + 1 - i:
				var s := ini + dir * j
				var h := floori((s.y - o.y) / alto + 0.001)
				if h < 0 or h >= nh:
					continue
				var kz := int((s.z - o.z) / passo) * nh + h
				var kx := int((s.x - o.x) / passo) * nh + h
				fundo[0][kz] = minf(fundo[0][kz], s.x - o.x)
				fundo[1][kz] = minf(fundo[1][kz], e.x - s.x)
				fundo[2][kx] = minf(fundo[2][kx], s.z - o.z)
				fundo[3][kx] = minf(fundo[3][kx], e.z - s.z)
	var saida := []
	for lado in 4:
		var f: PackedFloat32Array = fundo[lado]
		for k in f.size() / nh:
			var corpo := []
			var cheias := {}  # fatias de 5 cm com parede (a amostra é de 5 cm, `alto` pode ser menos)
			for h in range(roundi(0.6 / alto), roundi(1.7 / alto)):
				if f[k * nh + h] < INF:
					corpo.append(f[k * nh + h])
					cheias[int(h * alto / 0.05 + 0.001)] = true
			var cheia := cheias.size() > 12
			corpo.sort()
			var parede: float = corpo[corpo.size() / 2] if cheia else INF
			var base := INF
			for h in nh:
				if cheia and f[k * nh + h] <= parede + 0.25:
					base = h * alto
					break
			saida.append([lado, k, f.slice(k * nh, k * nh + nh), base, parede])
	return [passo, alto, saida]


func _um_modelo(m: Array, caixa: AABB, lugares: Array, malha: Array) -> Dictionary:
	var passo: float = m[0]
	var r := {"n": lugares.size(), "folga": 0.0, "enterrado": 0.0, "sobra": 0.0, "sobra95": 0.0, "vara": 0.0, "pior": Vector3.ZERO}
	# (a) a base: a parte de baixo de cada parede contra o chão no mesmo ponto
	var bases := []
	for c in m[2]:
		if c[4] < INF:
			bases.append([_ponto(caixa, c[0], (c[1] + 0.5) * passo, c[4]), c[3]])
	var salto := maxi(1, bases.size() / 40)
	var niveis := []
	for xf: Transform3D in lugares:
		var folgas := []
		for i in range(0, bases.size(), salto):
			var p: Vector3 = xf * (bases[i][0] + Vector3(0, bases[i][1], 0))
			folgas.append(p.y - chao_em(p))
		if folgas.is_empty():  # sem parede (árvore, banco, quadra): o ponto mais baixo
			var p := xf * Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
			folgas.append(p.y - chao_em(p))
		folgas.sort()
		var f: float = folgas[int(folgas.size() * 0.9)]  # 10% de fora: porta, vão de garagem
		niveis.append(f)
		if f > r.folga:
			r.folga = f
			r.pior = xf.origin
		r.enterrado = maxf(r.enterrado, -float(folgas[int(folgas.size() * 0.1)]))
	# (b) o colisor contra a parede: raio de fora pra dentro; vizinho encostado só atrapalha, vale o melhor de 5
	var sobras := []
	var paredes := 0
	var varou := 0
	var amostra := lugares.slice(0, 5)
	var p0: Vector3 = (lugares[0] as Transform3D) * _ponto(caixa, 0, caixa.size.z / 2.0, 0.0)
	var pe := chao_em(p0) - p0.y  # onde o chão fica no modelo: a altura do corpo conta daí
	var fila: Array = m[2] if absf(pe) < 0.1 else colunas(malha, caixa, 0.05, pe)[2]
	var batidas := []
	for c in fila:
		var solto := caixa.size.x if c[0] < 2 else caixa.size.z
		var de := _ponto(caixa, c[0], (c[1] + 0.5) * passo, -0.02)
		var ate := _ponto(caixa, c[0], (c[1] + 0.5) * passo, solto + 0.02)
		var pior := 0.0  # vizinho encostado só bate antes: vale a cópia em que o raio foi mais fundo
		for xf: Transform3D in amostra:
			var bate := INF
			for h in [0.4, 1.0, 1.6]:
				var q := PhysicsRayQueryParameters3D.create(xf * (de + Vector3(0, h + pe, 0)), xf * (ate + Vector3(0, h + pe, 0)), 1)
				q.hit_from_inside = true
				var hit := _espaco.intersect_ray(q)
				if not hit.is_empty() and not (hit["collider"] as CollisionObject3D).collision_layer & PISO:
					bate = minf(bate, (hit["position"] as Vector3).distance_to(q.from) / xf.basis.get_scale().x)
			pior = maxf(pior, bate)
		batidas.append(pior)
	for i in fila.size():
		var solto := caixa.size.x if fila[i][0] < 2 else caixa.size.z
		var perto := solto  # a coluna e as duas do lado: a borda da caixa pode cair entre uma e outra
		var bateu := INF
		for v in [i - 1, i, i + 1]:
			if v >= 0 and v < fila.size() and fila[v][0] == fila[i][0]:
				bateu = minf(bateu, batidas[v])
				for h in range(6, 34):
					perto = minf(perto, fila[v][2][h])
		sobras.append(maxf(0.0, perto - batidas[i]))
		if fila[i][4] < INF:
			paredes += 1
			varou += int(bateu == INF)
	sobras.sort()
	r.sobra = sobras.back()
	r.sobra95 = sobras[int(sobras.size() * 0.95)]
	r.vara = 100.0 * varou / maxi(1, paredes)
	return r


## Ponto da coluna: `lado` de onde se olha, `ao_longo` da face, `fundo` pra dentro. y = base da caixa.
static func _ponto(caixa: AABB, lado: int, ao_longo: float, fundo: float) -> Vector3:
	match lado:
		0: return Vector3(caixa.position.x + fundo, caixa.position.y, caixa.position.z + ao_longo)
		1: return Vector3(caixa.end.x - fundo, caixa.position.y, caixa.position.z + ao_longo)
		2: return Vector3(caixa.position.x + ao_longo, caixa.position.y, caixa.position.z + fundo)
	return Vector3(caixa.position.x + ao_longo, caixa.position.y, caixa.end.z - fundo)


func chao_em(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 5.0, CHAO)
	q.hit_back_faces = true
	var hit := _espaco.intersect_ray(q)
	return hit["position"].y if not hit.is_empty() else -INF
