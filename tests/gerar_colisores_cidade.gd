extends Node
## Mede os modelos da cidade e grava o que o jogo usa pronto (nada disto é calculado no celular):
## - Cidade.COLISORES: por modelo, poucas formas justas à parede na altura do corpo (caixa, cilindro ou
##   prisma), no espaço do modelo;
## - Cidade.DADOS: a altura (z) de cada item e de cada loja. Os modelos vieram com a origem no ponto mais
##   baixo, que em vários é a barriga de um arbusto redondo: a parede ficava até 94 cm no ar. Aqui a origem
##   vale pela parede, contra o chão medido embaixo de cada um;
## - Cidade.COLISAO_CHAO: o chão sólido com o meio-fio chanfrado (a cápsula do jogador não sobe quina de 18 cm).
## Rode quando um .glb da cidade ou o JSON mudar, ANTES do gerar_niveis_cidade (as malhas de longe usam o z):
## godot --headless res://tests/gerar_colisores_cidade.tscn

const Auditoria := preload("res://tests/auditoria_cidade.gd")
const DEGRAU := 0.3  # até aqui é degrau, não parede
const CORPO := 1.7
const NH := 24  # fatias de 10 cm até 2,4 m
const CILINDRO := 0.9  # modelo com pegada menor que isto na altura do corpo: tronco, poste
const DEGRAUZINHO := 0.08  # até aqui a cápsula sobe sozinha (rampa de 6 cm por 100 m vira triângulo-agulha e trava)
const RAMPA := 1.35  # chanfro do meio-fio: metros pra fora por metro de altura (36°)
const SEM_COLISAO := ["faixas"]  # tinta 2 cm acima do asfalto: pisa no asfalto
## Onde a parede não dá pra medir de fora (palafita, arbusto encostado na quina): olhado no modelo.
const BASE_FIXA := {"casa_tailandesa": 0.12, "predio_artdeco": 0.06}
## Parede em elipse (meio eixo x, z): os portões saltados fariam o contorno medido passar 1 m da parede.
const ELIPSES := {"estadio": Vector2(66.6, 54.6)}

var _bases := {}
var _apoios := {}  # modelo -> pontos da pegada (x, 0, z)


func _ready() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	var malhas := {}
	for tipo in dados["modelos"]:
		malhas[tipo] = Cidade._malha(str(dados["modelos"][tipo]))
	var lojas: Node3D = (load(Cidade.LOJAS) as PackedScene).instantiate()
	for mi: MeshInstance3D in lojas.find_children("*", "MeshInstance3D", true, false):
		malhas[str(mi.name)] = mi.mesh
	lojas.free()
	var nomes := malhas.keys()
	var entrada := nomes.map(func(n): return [(malhas[n] as Mesh).surface_get_arrays(0), (malhas[n] as Mesh).get_aabb()])
	var saida := []
	saida.resize(nomes.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(
		func(i):
			var t := Time.get_ticks_msec()
			saida[i] = _medir(entrada[i][0], entrada[i][1], float(BASE_FIXA.get(nomes[i], -1.0)), ELIPSES.get(nomes[i], Vector2.ZERO))
			prints(nomes[i], Time.get_ticks_msec() - t, "ms"), nomes.size(), -1, true))
	var formas := {}
	for i in nomes.size():
		_bases[nomes[i]] = saida[i][0]
		_apoios[nomes[i]] = saida[i][1]
		formas[nomes[i]] = saida[i][2]
		print("%-28s base %.2f  %d formas %s" % [nomes[i], saida[i][0], saida[i][2].size(), saida[i][3]])
	var f := FileAccess.open(Cidade.COLISORES, FileAccess.WRITE)
	f.store_string(JSON.stringify(formas, "", false))
	f.close()
	await _assentar(dados)
	f = FileAccess.open(Cidade.DADOS, FileAccess.WRITE)
	f.store_string(JSON.stringify(dados, "", false))
	f.close()
	_chao_solido()
	get_tree().quit()


# --- Altura de cada um ----------------------------------------------------------------------

func _assentar(dados: Dictionary) -> void:
	var chao: Node3D = (load(Cidade.CHAO) as PackedScene).instantiate()
	add_child(chao)
	var corpo := StaticBody3D.new()
	add_child(corpo)
	for mi: MeshInstance3D in chao.find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).begins_with("faixas"):
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			cs.transform = mi.transform
			corpo.add_child(cs)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lista := []
	for id in dados["pedacos"]:
		for it in dados["pedacos"][id]["itens"]:
			lista.append([str(it["tipo"]), it])
	for it in dados["lojas"]:
		lista.append([str(it["nome"]), it])
	var mudou := 0
	for par in lista:
		var it: Dictionary = par[1]
		var xf := Cidade.lugar_do_item(it)
		var alturas := []
		for p: Vector3 in _apoios[par[0]]:
			var q := xf * p
			q.y = 3.0
			var raio := PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 5.0)
			raio.hit_back_faces = true
			var hit := chao.get_world_3d().direct_space_state.intersect_ray(raio)
			if not hit.is_empty():
				alturas.append(hit["position"].y)
		alturas.sort()
		if alturas.back() - alturas[0] > 0.12:
			print("desnível %.2f m embaixo de %s" % [alturas.back() - alturas[0], it["nome"]])
		# pelo ponto mais baixo da pegada: o lado de cima fica uns centímetros enterrado, nenhum fica no ar
		var z := snappedf(alturas[alturas.size() / 20] - float(_bases[par[0]]) * float(it.get("escala", 1.0)), 0.01)
		mudou += int(absf(z - float(it["z"])) > 0.005)
		it["z"] = z
	print("%d de %d itens mudaram de altura" % [mudou, lista.size()])
	corpo.queue_free()
	chao.queue_free()


# --- Formas de um modelo --------------------------------------------------------------------

## [base, pontos da pegada, formas, aviso]. Roda em thread.
static func _medir(a: Array, caixa: AABB, base_fixa: float, elipse: Vector2) -> Array:
	var m := Auditoria.colunas(a, caixa, 0.01)
	var bases := []
	var apoios := []
	for c in m[2]:
		if c[4] < INF and c[3] < INF:
			bases.append(c[3])
			var p := Auditoria._ponto(caixa, c[0], (c[1] + 0.5) * float(m[0]), c[4])
			apoios.append(Vector3(p.x, 0, p.z))
	bases.sort()
	var base := 0.0
	if bases.size() >= 12 and caixa.size.y > 2.9:
		base = snappedf(bases[bases.size() / 2], 0.01)
		base = 0.0 if base < 0.02 else base
	base = base_fixa if base_fixa >= 0.0 else base
	if apoios.size() > 60:
		var poucos := []
		for i in 60:
			poucos.append(apoios[i * apoios.size() / 60])
		apoios = poucos
	if apoios.is_empty():
		apoios = [Vector3(caixa.get_center().x, 0, caixa.get_center().z)]
	var f := _formas(a, caixa, base, elipse)
	return [base, apoios, f[0], f[1]]


static func _formas(a: Array, caixa: AABB, base: float, elipse: Vector2) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var largo := maxf(caixa.size.x, caixa.size.z)
	var cel := 0.5 if largo > 40.0 else 0.2
	var d := cel * 0.35
	var o := caixa.position - Vector3(cel, 0, cel) * 1.01  # uma volta de células vazias em torno
	var nx := ceili(caixa.size.x / cel) + 3
	var nz := ceili(caixa.size.z / cel) + 3
	var occ := PackedByteArray()
	occ.resize(nx * nz * NH)
	var lim := PackedVector4Array()  # por célula: x0, z0, x1, z1 do que há de sólido na altura do corpo
	lim.resize(nx * nz)
	lim.fill(Vector4(INF, INF, -INF, -INF))
	for t in range(0, idx.size(), 3):
		var p := v[idx[t]]
		var q := v[idx[t + 1]]
		var r := v[idx[t + 2]]
		if minf(p.y, minf(q.y, r.y)) > base + 2.4 or maxf(p.y, maxf(q.y, r.y)) < base:
			continue
		var n := ceili(maxf(p.distance_to(q), maxf(p.distance_to(r), q.distance_to(r))) / d) + 1
		for i in n + 1:
			var ini := p + (q - p) * (float(i) / n)
			var dir := (r - p) / n
			for j in n + 1 - i:
				var s := ini + dir * j
				var h := floori((s.y - base) * 10.0 + 0.001)
				if h < 0 or h >= NH:
					continue
				var k := int((s.x - o.x) / cel) * nz + int((s.z - o.z) / cel)
				occ[k * NH + h] = 1
				if s.y - base >= DEGRAU and s.y - base <= CORPO:
					var l := lim[k]
					lim[k] = Vector4(minf(l.x, s.x), minf(l.y, s.z), maxf(l.z, s.x), maxf(l.w, s.z))
	# altura do que há em cada célula (0 = nada que barre): sobe do chão enquanto não tiver buraco de 40 cm
	var topo := PackedFloat32Array()
	topo.resize(nx * nz)
	var solto := PackedByteArray()  # sólido na altura do corpo, mas sem encostar no chão (beiral, peitoril)
	solto.resize(nx * nz)
	for k in nx * nz:
		if lim[k].x == INF:
			continue
		var ini := 3
		while ini < 17 and occ[k * NH + ini] == 0:
			ini += 1
		var fim := ini
		var vazio := 0
		for h in range(ini, NH):
			if occ[k * NH + h] == 1:
				fim = h
				vazio = 0
			else:
				vazio += 1
				if vazio > 4:
					break
		var apoiado := ini <= 5
		for h in ini:
			apoiado = apoiado or (occ[k * NH + h] == 1 and ini - h <= 5)
		if apoiado:
			topo[k] = (fim + 1) * 0.1
		else:
			solto[k] = 1
			topo[k] = -(fim + 1) * 0.1
	# solto grande (piso de casa em palafita na altura da cabeça) barra; friso e peitoril não
	for x in range(1, nx - 1):
		for z in range(1, nz - 1):
			var cheio := true
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					cheio = cheio and (solto[(x + dx) * nz + z + dz] == 1 or topo[(x + dx) * nz + z + dz] > 0.0)
			if cheio and solto[x * nz + z] == 1:
				for dx in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						topo[(x + dx) * nz + z + dz] = absf(topo[(x + dx) * nz + z + dz])
	for k in nx * nz:
		topo[k] = maxf(0.0, topo[k])
	var alto := caixa.size.y - base
	alto = alto if alto > 12.0 else maxf(minf(2.4, alto), alto * 0.6)
	# o que ninguém alcança por fora (dentro da casa) é maciço; quintal cercado continua oco
	var fora := _alcanca(topo, nx, nz, 1.6)
	var quintal := 0
	for k in nx * nz:
		quintal += int(fora[k] == 0 and topo[k] == 0.0)
	var oco := alto < 3.0 or quintal * cel * cel > 0.8 * caixa.size.x * caixa.size.z
	for k in nx * nz:
		if (fora[k] == 0 and not (oco and topo[k] == 0.0)) or topo[k] >= 2.0:
			topo[k] = alto
	return _em_formas(topo, lim, o, cel, nx, nz, alto, base, elipse)


## Alarga (ou, com `encolhe`, afina) uma célula pra cada lado.
static func _alargar(m: PackedByteArray, nx: int, nz: int, encolhe := false) -> PackedByteArray:
	var r := m.duplicate()
	var alvo := 0 if encolhe else 1
	for x in range(1, nx - 1):
		for z in range(1, nz - 1):
			for d in [-nz - 1, -nz, -nz + 1, -1, 1, nz - 1, nz, nz + 1]:
				if m[x * nz + z + d] == alvo:
					r[x * nz + z] = alvo
					break
	return r


## Células a que se chega vindo de fora sem passar por nada com `barra` m ou mais de altura.
static func _alcanca(topo: PackedFloat32Array, nx: int, nz: int, barra: float) -> PackedByteArray:
	var r := PackedByteArray()
	r.resize(nx * nz)
	var fila := PackedInt32Array([0])
	r[0] = 1
	while not fila.is_empty():
		var k := fila[fila.size() - 1]
		fila.resize(fila.size() - 1)
		var x := k / nz
		var z := k % nz
		for viz in [[x - 1, z], [x + 1, z], [x, z - 1], [x, z + 1]]:
			if viz[0] < 0 or viz[1] < 0 or viz[0] >= nx or viz[1] >= nz:
				continue
			var kv: int = viz[0] * nz + viz[1]
			if r[kv] == 0 and topo[kv] < barra:
				r[kv] = 1
				fila.append(kv)
	return r


static func _em_formas(topo: PackedFloat32Array, lim: PackedVector4Array, o: Vector3, cel: float, nx: int, nz: int, alto: float, base: float, elipse: Vector2) -> Array:
	var tudo := Rect2()
	var vazio := true
	for k in nx * nz:
		if topo[k] > 0.0 and lim[k].x < INF:
			var r := Rect2(lim[k].x, lim[k].y, lim[k].z - lim[k].x, lim[k].w - lim[k].y)
			tudo = r if vazio else tudo.merge(r)
			vazio = false
	var aviso := ""
	if vazio:
		return [[], "sem colisão"]
	if maxf(tudo.size.x, tudo.size.y) < CILINDRO and alto > 1.5:
		var c := tudo.get_center()
		return [[["c", _n(c.x), _n(c.y), _n(maxf(tudo.size.x, tudo.size.y) / 2.0), _n(base), _n(base + alto)]], "raio %.2f" % (maxf(tudo.size.x, tudo.size.y) / 2.0)]
	# vão menor que o corpo (até 40 cm) entre duas coisas conta como fechado: menos caixas, nada muda pra quem anda
	var barra := PackedByteArray()
	barra.resize(nx * nz)
	for k in nx * nz:
		barra[k] = int(topo[k] > 0.0)
	var fechado := _alargar(_alargar(barra, nx, nz), nx, nz, true)
	# corpo da casa: o alto com mais de 60 cm de espessura. O resto (varanda, muro, arbusto, poste) vem depois
	var corpo := PackedByteArray()
	corpo.resize(nx * nz)
	for k in nx * nz:
		corpo[k] = int(topo[k] >= 2.0)
	corpo = _alargar(_alargar(corpo, nx, nz, true), nx, nz)
	for k in nx * nz:
		corpo[k] = int(corpo[k] == 1 and topo[k] >= 2.0)
	var formas := []
	var pego := PackedByteArray()
	pego.resize(nx * nz)
	# redondo (estádio, fonte, prédio de esquina curva): o corpo num prisma só, de 32 lados no máximo
	var redondo := corpo if corpo.count(1) * 3 > barra.count(1) else _alargar(_alargar(fechado, nx, nz, true), nx, nz)
	var pontos_r := PackedVector2Array()
	var alturas := []
	var area_r := 0.0
	for k in nx * nz:
		if redondo[k] == 1 and barra[k] == 1:
			alturas.append(topo[k])
			area_r += cel * cel if lim[k].x == INF else (lim[k].z - lim[k].x) * (lim[k].w - lim[k].y)
			if lim[k].x < INF:
				pontos_r.append_array([Vector2(lim[k].x, lim[k].y), Vector2(lim[k].z, lim[k].w), Vector2(lim[k].x, lim[k].w), Vector2(lim[k].z, lim[k].y)])
	if elipse != Vector2.ZERO:
		var pts := []
		for i in 32:
			var p := Vector2.from_angle(TAU * i / 32.0) * elipse
			pts.append([_n(p.x), _n(p.y)])
		formas.append(["p", pts, _n(base), _n(base + alto)])
		aviso = "elipse"
		for k in nx * nz:
			var c := Vector2(o.x + (k / nz + 0.5) * cel, o.z + (k % nz + 0.5) * cel) / elipse
			pego[k] = int(c.length() < 1.0)
	elif pontos_r.size() > 12:
		var casco := Geometry2D.convex_hull(pontos_r)
		var area_casco := 0.0
		for i in casco.size() - 1:
			area_casco += casco[i].cross(casco[i + 1]) / 2.0
		var caixa_r := Rect2(pontos_r[0], Vector2.ZERO)
		for p in pontos_r:
			caixa_r = caixa_r.expand(p)
		aviso = "casco %.0f, cheio %.0f, caixa %.0f" % [absf(area_casco), area_r, caixa_r.get_area()]
		if absf(area_casco) < area_r * 1.1 and absf(area_casco) < caixa_r.get_area() * 0.95:
			var pts := []
			for p in _simplificar(casco):
				pts.append([_n(p.x), _n(p.y)])
			alturas.sort()
			formas.append(["p", pts, _n(base), _n(base + alturas[alturas.size() / 2])])
			aviso = "prisma de %d lados" % pts.size()
			for k in nx * nz:
				if redondo[k] == 1:
					pego[k] = 1
	for vez in 2:
		var passa := corpo if vez == 0 else fechado
		while true:
			var conta := barra.duplicate()
			for k in nx * nz:
				conta[k] = int(barra[k] == 1 and passa[k] == 1 and pego[k] == 0)
			var r := _maior_retangulo(passa, conta, nx, nz)
			if r.get_area() == 0:
				break
			var x0 := INF
			var z0 := INF
			var x1 := -INF
			var z1 := -INF
			var tops := []
			var novo := Rect2i()  # onde ainda não tinha caixa
			for x in range(r.position.x, r.end.x):
				for z in range(r.position.y, r.end.y):
					var k := x * nz + z
					var l := lim[k]
					if l.x == INF:  # miolo: a célula inteira
						var c0 := Vector2(o.x + x * cel, o.z + z * cel)
						l = Vector4(c0.x, c0.y, c0.x + cel, c0.y + cel)
					if barra[k] == 1:
						x0 = minf(x0, l.x)
						z0 = minf(z0, l.y)
						x1 = maxf(x1, l.z)
						z1 = maxf(z1, l.w)
					if conta[k] == 1:
						tops.append(topo[k])
						novo = Rect2i(x, z, 1, 1) if novo.size == Vector2i.ZERO else novo.merge(Rect2i(x, z, 1, 1))
			var encosta := 0  # quantas células do que é novo encostam em caixa já feita
			for x in range(novo.position.x, novo.end.x):
				for z in range(novo.position.y, novo.end.y):
					encosta += int(pego[(x - 1) * nz + z] == 1 or pego[(x + 1) * nz + z] == 1 or pego[x * nz + z - 1] == 1 or pego[x * nz + z + 1] == 1)
			for x in range(r.position.x, r.end.x):
				for z in range(r.position.y, r.end.y):
					pego[x * nz + z] = 1
			# friso, peitoril e beiradinha (uma célula de espessura) colados numa caixa: o raio do corpo cobre
			if mini(novo.size.x, novo.size.y) == 1 and encosta * 2 >= maxi(novo.size.x, novo.size.y) and cel < 0.3:
				continue
			tops.sort()
			var cima: float = alto if vez == 0 else minf(3.0, tops[int(tops.size() * 0.7)])
			formas.append(["b", _n(x0), _n(z0), _n(x1), _n(z1), _n(base), _n(base + cima)])
	return [formas, aviso]


static func _n(x: float) -> float:
	return snappedf(x, 0.01)


## Tira os pontos do contorno que quase não mudam a curva.
static func _simplificar(casco: PackedVector2Array) -> PackedVector2Array:
	var r := casco.slice(0, casco.size() - 1)
	while r.size() > 8:
		var menor := INF
		var qual := 0
		for i in r.size():
			var a := r[(i + r.size() - 1) % r.size()]
			var b := r[(i + 1) % r.size()]
			var s := absf((r[i] - a).cross(b - a)) / 2.0
			if s < menor:
				menor = s
				qual = i
		if r.size() <= 32 and menor > 0.02 * Rect2(r[0], Vector2.ZERO).expand(r[r.size() / 2]).size.length():
			break
		r.remove_at(qual)
	return r


## O retângulo de células `passa` que pega mais células `conta`.
static func _maior_retangulo(passa: PackedByteArray, conta: PackedByteArray, nx: int, nz: int) -> Rect2i:
	var melhor := 0
	var r := Rect2i()
	var altura := PackedInt32Array()  # quantas células seguidas em x, terminando nesta linha
	altura.resize(nz)
	var w := nz + 1
	var soma := PackedInt32Array()  # imagem integral de `conta`
	soma.resize((nx + 1) * w)
	for x in nx:
		for z in nz:
			soma[(x + 1) * w + z + 1] = soma[x * w + z + 1] + soma[(x + 1) * w + z] - soma[x * w + z] + conta[x * nz + z]
	if soma[nx * w + nz] == 0:
		return r
	for x in nx:
		for z in nz:
			altura[z] = altura[z] + 1 if passa[x * nz + z] == 1 else 0
		for z in nz:
			var h := altura[z]
			var fim := z
			while h > 0 and fim < nz and altura[fim] > 0:
				h = mini(h, altura[fim])
				fim += 1
				if h * (fim - z) <= melhor:
					continue
				var x0 := (x - h + 1) * w
				var x1 := (x + 1) * w
				var n := soma[x1 + fim] - soma[x0 + fim] - soma[x1 + z] + soma[x0 + z]
				if n > melhor:
					melhor = n
					r = Rect2i(x - h + 1, z, h, fim - z)
	return r


# --- Chão sólido ----------------------------------------------------------------------------

func _chao_solido() -> void:
	var raiz: Node3D = (load(Cidade.CHAO) as PackedScene).instantiate()
	var todos := PackedVector3Array()
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var pula := false
		for n in SEM_COLISAO:
			pula = pula or str(mi.name).begins_with(n)
		if pula:
			continue
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			todos.append_array(_chanfrar(mi.transform, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], str(mi.name)))
	raiz.free()
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(todos)
	var erro := ResourceSaver.save(forma, Cidade.COLISAO_CHAO, ResourceSaver.FLAG_COMPRESS)
	print("chão sólido: %d triângulos, %s, %d KB" % [todos.size() / 3, error_string(erro), FileAccess.get_file_as_bytes(Cidade.COLISAO_CHAO).size() / 1024])


## Meio-fio (parede baixinha) vira rampa: o pé dela vai pra fora. Só mexe no que tem de 8 a 45 cm.
static func _chanfrar(xf: Transform3D, v: PackedVector3Array, idx: PackedInt32Array, nome: String) -> PackedVector3Array:
	var saida := PackedVector3Array()
	var pes := {}  # posição do pé -> normais pra fora
	var baixos := {}  # triângulo em pé
	for t in range(0, idx.size(), 3):
		var p := [xf * v[idx[t]], xf * v[idx[t + 1]], xf * v[idx[t + 2]]]
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])  # frente do Godot = horário
		var y0 := minf(p[0].y, minf(p[1].y, p[2].y))
		var y1 := maxf(p[0].y, maxf(p[1].y, p[2].y))
		if n.length() < 1e-7 or absf(n.normalized().y) > 0.3 or y1 - y0 > 0.45 or y1 - y0 < DEGRAUZINHO or y1 > 0.6:
			continue
		baixos[t] = [y0, y1]
		n = Vector3(n.x, 0, n.z).normalized()
		for q: Vector3 in p:
			if q.y < y0 + 0.02:
				var k := (q * 100.0).round()
				var ns: Array = pes.get_or_add(k, [y1 - y0, []])
				ns[0] = maxf(ns[0], y1 - y0)
				if not (ns[1] as Array).any(func(m): return m.dot(n) > 0.999):
					ns[1].append(n)
	for t in range(0, idx.size(), 3):
		for j in 3:
			var q: Vector3 = xf * v[idx[t + j]]
			if baixos.has(t):
				var pe: Array = pes.get((q * 100.0).round(), [])
				if not pe.is_empty():
					var soma := Vector3.ZERO
					for n: Vector3 in pe[1]:
						soma += n
					if soma.length() > 0.1:
						var dir := soma.normalized()
						var quina := clampf(dir.dot(pe[1][0]), 0.5, 1.0)
						q += dir * (pe[0] * RAMPA / quina)
			saida.append(q)
	print("  %s: %d triângulos de meio-fio" % [nome, baixos.size()])
	return saida
