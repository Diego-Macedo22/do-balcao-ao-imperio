class_name CapaSalao
extends RefCounted
## A capa de salão em volta de um freguês SENTADO (Visuais.modelo("personagem_sentado", ...)): gola no pescoço, cai por cima dos
## ombros, das mãos no colo e dos braços da cadeira, até os joelhos.
## Como é feita: de cada lado em volta do pescoço mede o que tem embaixo (tronco, pernas, braços no colo, braços da cadeira) e passa
## o pano esticado por cima dos pontos mais de fora; dali ele despenca com dobras. Por isso nada atravessa, em nenhum corpo.
## Tronco e braços de verdade somem enquanto ela está vestida (ficam as pernas): o freguês pode respirar e mexer que nada fura o pano.

const NOME := "CapaSalao"
const VOLTA := 96  # lados em volta do pescoço
const LINHAS := 26  # da gola até a barra
const INCLINA := [80.0, 72.0, 64.0, 56.0, 48.0, 40.0, 32.0, 24.0, 17.0, 11.0, 5.0, 0.0]  # graus em que o pano encosta no corpo
const FOLGA := 0.016
# A salao_cadeira em metros: [meia largura por fora dos braços, altura deles acima do assento, encosto (z)]
const BRACO_X := 0.308
const BRACO_Y := 0.186
const ENCOSTO_Z := 0.25  # onde as costas param
const BEIRA_Z := -0.27  # os pés passam pelo menos daqui: saem da frente do assento

static var _prontas := {}  # malha do corpo -> medidas e desenho da capa


## Veste (trocando a que já estiver). Deixa o corpo na pose de sentado. Devolve o nó da capa, filho do corpo.
static func vestir(corpo: Node3D, cor: Color) -> Node3D:
	tirar(corpo)
	var med := _medir(corpo)
	if med.is_empty():
		return null
	var capa := Node3D.new()
	capa.name = NOME
	var pano := MeshInstance3D.new()
	pano.name = "Pano"
	pano.mesh = med["pano"]
	pano.material_override = _tecido(cor, 0.62)
	capa.add_child(pano)
	for p: Array in [["Gola", "gola", cor.darkened(0.22), 0.55], ["Papel", "papel", Color("#FFF7EC"), 0.9], ["Barra", "barra", cor.lerp(Color("#FFE9C9"), 0.62), 0.6]]:
		var mi := MeshInstance3D.new()
		mi.name = p[0]
		mi.mesh = med[p[1]]
		mi.material_override = _tecido(p[2], p[3])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		capa.add_child(mi)
	corpo.add_child(capa)
	for mi: MeshInstance3D in _malhas(corpo):
		if not mi.has_meta("sem_capa"):
			mi.set_meta("sem_capa", mi.mesh)
			mi.mesh = _so_pernas(mi)
	return capa


static func tirar(corpo: Node3D) -> void:
	for mi: MeshInstance3D in _malhas(corpo):
		if mi.has_meta("sem_capa"):
			mi.mesh = mi.get_meta("sem_capa")
			mi.remove_meta("sem_capa")
	var velha := corpo.get_node_or_null(NOME)
	if velha != null:
		corpo.remove_child(velha)
		velha.queue_free()


## Onde pôr o corpo (no espaço da salao_cadeira, olhando pro -Z) pra ele sentar certinho: o bumbum no assento e os joelhos na beira.
static func lugar(corpo: Node3D, altura := 0.50) -> Vector3:
	var med := _medir(corpo)
	if med.is_empty():
		return Vector3(0, altura, 0)
	return Vector3(0, altura + 0.01 - float(med["base"]) * corpo.scale.y,
		minf(ENCOSTO_Z + float(med["costas"]) * corpo.scale.y, BEIRA_Z + float(med["joelho"]) * corpo.scale.y))


# --- Medir o corpo ---------------------------------------------------------------------------------

## As malhas do corpo que têm esqueleto, menos a cabeça (o cabelo muda o tempo todo e não interessa aqui).
static func _malhas(corpo: Node3D) -> Array:
	return corpo.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.skin != null and m.mesh != null and m.name != "head-mesh")


## Pontos do corpo na pose de sentado, no espaço dele (frente = +Z), por osso: {"torso": [...], "leg-left": [...], ...}
static func _pontos(corpo: Node3D, s: Skeleton3D, malhas: Array) -> Dictionary:
	var r := {}
	var ate := corpo.transform.affine_inverse() * PoseSentado._ate(s, corpo)
	for mi: MeshInstance3D in malhas:
		var poses: Array[Transform3D] = []
		var nomes: Array[String] = []
		for b in mi.skin.get_bind_count():
			var o := mi.skin.get_bind_bone(b)
			if o < 0:
				o = s.find_bone(mi.skin.get_bind_name(b))
			poses.append(ate * s.get_bone_global_pose(maxi(o, 0)) * mi.skin.get_bind_pose(b))
			nomes.append(s.get_bone_name(maxi(o, 0)))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null or vs.is_empty():
				continue
			var bs := PackedInt32Array(arr[Mesh.ARRAY_BONES])
			var ws := PackedFloat32Array(arr[Mesh.ARRAY_WEIGHTS])
			var nb := bs.size() / vs.size()
			var ps := PackedVector3Array()
			var dono := PackedInt32Array()
			for v in vs.size():
				var p := Vector3.ZERO
				var maior := 0.0
				var d := 0
				for k in nb:
					var w := ws[v * nb + k]
					if w > 0.0:
						p += (poses[bs[v * nb + k]] * vs[v]) * w
						if w > maior:
							maior = w
							d = bs[v * nb + k]
				ps.append(p)
				dono.append(d)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
			for i in idx.size():  # as quinas e os meios das arestas: os bonecos têm faces grandes
				var a := idx[i]
				var b := idx[i + 1 if i % 3 < 2 else i - 2]
				var nome := nomes[dono[a]]
				if not r.has(nome):
					r[nome] = PackedVector3Array()
				r[nome].append(ps[a])
				var passos := int(ps[a].distance_to(ps[b]) / 0.03)
				for k in passos:
					r[nome].append(ps[a].lerp(ps[b], (k + 1.0) / (passos + 1.0)))
	return r


static func _caixa(ps: PackedVector3Array) -> AABB:
	var b := AABB(ps[0], Vector3.ZERO)
	for p in ps:
		b = b.expand(p)
	return b


static func _medir(corpo: Node3D) -> Dictionary:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	var malhas := _malhas(corpo)
	if sks.is_empty() or malhas.is_empty():
		return {}
	_sentar(corpo)
	var primeira := malhas[0] as MeshInstance3D
	var chave: Mesh = primeira.get_meta("sem_capa", primeira.mesh)
	if _prontas.has(chave):
		return _prontas[chave]
	var vestida := primeira.has_meta("sem_capa")
	if vestida:  # mediria só as pernas
		for mi: MeshInstance3D in malhas:
			mi.mesh = mi.get_meta("sem_capa")
			mi.remove_meta("sem_capa")
	var s := sks[0] as Skeleton3D
	var partes := _pontos(corpo, s, malhas)
	if vestida:
		for mi: MeshInstance3D in malhas:
			mi.set_meta("sem_capa", mi.mesh)
			mi.mesh = _so_pernas(mi)
	if not partes.has("torso"):
		return {}
	var med := _desenhar(partes, corpo.transform.affine_inverse() * PoseSentado._ate(s, corpo) * s.get_bone_global_pose(s.find_bone("head")).origin, 1.0 / corpo.scale.y)
	_prontas[chave] = med
	return med


## A pose do quadro 0 da "comendo", sem mistura com a anterior.
static func _sentar(corpo: Node3D) -> void:
	for ap: AnimationPlayer in corpo.find_children("*", "AnimationPlayer", true, false):
		if ap.has_animation("comendo"):
			ap.stop()
			ap.play("comendo", 0.0)
			ap.seek(0.0, true)
			ap.pause()
			return


# --- O pano ----------------------------------------------------------------------------------------

## `k`: metros -> tamanho de dentro do corpo (ele é ampliado quando entra na loja).
static func _desenhar(partes: Dictionary, pescoco: Vector3, k: float) -> Dictionary:
	var torso := _caixa(partes["torso"])
	var pernas := _caixa(partes["leg-left"]).merge(_caixa(partes["leg-right"]))
	var base := torso.position.y
	var topo := pescoco.y - 0.058 * k  # o pano não passa daqui pra cima: o queixo fica de fora
	var meio := Vector3(0, 0, clampf(pescoco.z, torso.position.z + 0.1 * k, torso.end.z - 0.05 * k))
	var costas := maxf(torso.position.z, -0.335 * k) - 0.012 * k  # mochila não conta; é até onde o pano vai pra trás
	var pts := PackedVector3Array()
	for nome in ["torso", "leg-left", "leg-right"]:
		pts.append_array(partes[nome])
	# os braços, descansando no colo: do ombro, abrindo no cotovelo, até as mãos juntas em cima das pernas
	var ombro := minf(torso.size.x * 0.5 * 0.80, 0.25 * k)
	var mao := Vector3(0.075 * k, pernas.end.y + 0.040 * k, pernas.end.z - 0.030 * k)
	for l in [-1.0, 1.0]:
		var a := Vector3(l * ombro, topo - 0.075 * k, meio.z)
		var b := Vector3(l * (ombro + 0.055 * k), lerpf(a.y, mao.y, 0.55), lerpf(a.z, mao.z, 0.42))
		var c := Vector3(l * mao.x, minf(mao.y, topo - 0.09 * k), mao.z)
		for t in 13:
			var u := t / 12.0
			var p := a.lerp(b, u).lerp(b.lerp(c, u), u)
			_bolota(pts, p, lerpf(0.072, 0.056, u) * k)
		# os braços da cadeira, com uma sobra pra frente e pra trás
		for z in range(0, 11):
			for y in [BRACO_Y, BRACO_Y - 0.04, 0.0, -0.05]:
				pts.append(Vector3(l * BRACO_X * k, base + y * k, lerpf(0.165 * k, costas, z / 10.0)))
	# em cada direção, até onde o corpo vai em cada inclinação (a função de suporte do perfil)
	var n := INCLINA.size()
	var cs := PackedFloat32Array()
	var sn := PackedFloat32Array()
	for g: float in INCLINA:
		cs.append(cos(deg_to_rad(g)))
		sn.append(sin(deg_to_rad(g)))
	var sup := []
	for i in VOLTA:
		var l := PackedFloat32Array()
		for j in n:
			l.append(base * sn[j])
		sup.append(l)
	for p in pts:
		var z := maxf(p.z, costas) - meio.z
		var y := minf(p.y, topo)
		var q := Vector2(p.x, z)
		var r := q.length()
		var i := int(round(fposmod(atan2(p.x, z), TAU) / TAU * VOLTA)) % VOLTA
		var l: PackedFloat32Array = sup[i]
		for j in n:
			l[j] = maxf(l[j], r * cs[j] + y * sn[j])
		sup[i] = l
	for larg in [3, 2]:  # abre pros lados e depois amacia com a mesma largura: nunca entra no corpo
		sup = _volta(sup, larg, true)
		sup = _volta(sup, larg, false)
	# o perfil de cada lado: da gola, por cima dos pontos de fora, e reto pra baixo
	var g0 := clampf(torso.size.x / (0.60 * k), 0.72, 1.08)
	var rg := Vector2(0.232, 0.212) * k * g0  # meia largura e meia fundura da gola
	var linhas := []  # [[raio, altura] da gola à barra] de cada lado
	var modo := []  # [altura em que começa a cair, barra, dobra, quanto é costas]
	for i in VOLTA:
		var a := TAU * i / VOLTA
		var d := Vector2(sin(a), cos(a))
		var r0 := 1.0 / sqrt(pow(d.x / rg.x, 2) + pow(d.y / rg.y, 2))
		var l: PackedFloat32Array = sup[i]
		var alto := func(r: float) -> float:
			var y := INF
			for j in n - 1:
				y = minf(y, (l[j] + FOLGA * k - r * cs[j]) / sn[j])
			return y
		var perfil := PackedVector2Array([Vector2(r0, alto.call(r0))])
		for j in n - 1:
			var r: float = ((l[j] + FOLGA * k) * sn[j + 1] - (l[j + 1] + FOLGA * k) * sn[j]) / (cs[j] * sn[j + 1] - cs[j + 1] * sn[j])
			if r > perfil[-1].x + 0.002 * k:
				perfil.append(Vector2(r, alto.call(r)))
		var tras := smoothstep(0.35, 0.9, -d.y)
		var barra := lerpf(base - 0.085 * k, minf(lerpf(pernas.position.y, pernas.end.y, 0.24), base - 0.045 * k), smoothstep(0.1, 0.95, d.y))
		barra = lerpf(barra, base - 0.03 * k, tras)
		var onda := 0.5 + 0.30 * sin(a * 11.0 + 0.6 * sin(a * 3.0)) + 0.20 * sin(a * 17.0 + 1.3)
		barra -= 0.014 * k * onda * (1.0 - tras)
		var cai := perfil[-1]
		perfil.append(Vector2(cai.x + 0.012 * k, lerpf(cai.y, barra, 0.5)))
		perfil.append(Vector2(cai.x + 0.022 * k, barra))
		linhas.append(_repartir(perfil, LINHAS))
		modo.append([cai.y, barra, onda, tras])
	linhas = _alisar(_alisar(linhas, 3), 2)
	# as dobras nascem onde o pano começa a cair e crescem até a barra
	var grade := []
	var beira := PackedVector3Array()
	var gola := PackedVector3Array()
	for i in VOLTA:
		var d := Vector2(sin(TAU * i / VOLTA), cos(TAU * i / VOLTA))
		var linha: PackedVector2Array = linhas[i]
		var onda: float = modo[i][2]
		var solto: float = 1.0 - modo[i][3]
		var cai: float = modo[i][0] + 0.05 * k
		var coluna := []
		for j in LINHAS:
			var p := linha[j]
			var queda := clampf((cai - p.y) / maxf(cai - modo[i][1], 0.01), 0.0, 1.0)
			p.x += (0.003 + 0.030 * pow(queda, 1.3)) * k * onda * solto * smoothstep(0.0, 0.25, j / float(LINHAS))
			var v := Vector3(d.x * p.x, p.y, meio.z + d.y * p.x)
			v.z = maxf(v.z, costas - 0.006 * k)  # encostado na cadeira, o pano fica liso
			coluna.append([v, lerpf(1.0, lerpf(0.74, 1.04, onda), (0.25 + 0.75 * queda) * solto)])
		grade.append(coluna)
		beira.append(coluna[-1][0])
		gola.append(coluna[0][0])
	var nivel := 0.0  # a gola é reta, na altura do pano mais alto
	for p in gola:
		nivel = maxf(nivel, p.y)
	return {"pano": _tecer(grade), "gola": _anel(gola, [Vector2(0.022, -0.026), Vector2(0.024, -0.006), Vector2(0.021, 0.009), Vector2(0.013, 0.018), Vector2(0.002, 0.018), Vector2(-0.005, 0.000)], k, nivel),
		"papel": _anel(gola, [Vector2(0.006, 0.006), Vector2(0.007, 0.030), Vector2(0.003, 0.036), Vector2(-0.003, 0.036), Vector2(-0.006, 0.006)], k, nivel),
		"barra": _cordao(beira, 0.0062 * k), "base": base, "joelho": pernas.end.z, "costas": costas, "queixo": pescoco.y}


static func _bolota(pts: PackedVector3Array, c: Vector3, r: float) -> void:
	for i in 10:
		for j in 7:
			var t := PI * j / 6.0
			pts.append(c + Vector3(sin(t) * cos(TAU * i / 10.0), cos(t), sin(t) * sin(TAU * i / 10.0)) * r)


## Cada lado olha os vizinhos: fica com o maior (abrir) ou com a média (amaciar).
static func _volta(sup: Array, larg: int, maior: bool) -> Array:
	var r := []
	for i in VOLTA:
		var l: PackedFloat32Array = (sup[i] as PackedFloat32Array).duplicate()
		for d in range(-larg, larg + 1):
			if d == 0:
				continue
			var o: PackedFloat32Array = sup[posmod(i + d, VOLTA)]
			for j in l.size():
				l[j] = maxf(l[j], o[j]) if maior else l[j] + o[j]
		if not maior:
			for j in l.size():
				l[j] /= larg * 2 + 1
		r.append(l)
	return r


## Cada linha vira a média com as vizinhas: tira os bicos sem mexer na forma.
static func _alisar(linhas: Array, larg: int) -> Array:
	var r := []
	for i in VOLTA:
		var l: PackedVector2Array = (linhas[i] as PackedVector2Array).duplicate()
		for d in range(-larg, larg + 1):
			if d != 0:
				var o: PackedVector2Array = linhas[posmod(i + d, VOLTA)]
				for j in l.size():
					l[j] += o[j]
		for j in l.size():
			l[j] /= larg * 2 + 1
		r.append(l)
	return r


## A linha dividida em `n` partes do mesmo comprimento.
static func _repartir(p: PackedVector2Array, n: int) -> PackedVector2Array:
	var soma := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		soma.append(soma[-1] + p[i].distance_to(p[i - 1]))
	var r := PackedVector2Array()
	var i := 1
	for k in n:
		var t := soma[-1] * k / (n - 1.0)
		while i < p.size() - 1 and soma[i] < t:
			i += 1
		r.append(p[i - 1].lerp(p[i], clampf((t - soma[i - 1]) / maxf(soma[i] - soma[i - 1], 0.00001), 0.0, 1.0)))
	return r


static func _tecer(grade: Array) -> ArrayMesh:
	var vs := PackedVector3Array()
	var cores := PackedColorArray()
	var idx := PackedInt32Array()
	var h := (grade[0] as Array).size()
	for i in VOLTA:
		for j in h:
			vs.append(grade[i][j][0])
			var c: float = grade[i][j][1]
			cores.append(Color(c, c, c))
			if j < h - 1:
				var a := i * h + j
				var b := (i + 1) % VOLTA * h + j
				idx.append_array([a, b, b + 1, a, b + 1, a + 1])
	return _malha(vs, idx, cores)


## Faixa em volta do pescoço: `perfil` em metros, pra fora e pra cima da beira do pano.
static func _anel(volta: PackedVector3Array, perfil: Array, k: float, nivel: float) -> ArrayMesh:
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	var h := perfil.size()
	var centro := Vector3.ZERO
	for p in volta:
		centro += p / volta.size()
	for i in VOLTA:
		var d := (volta[i] - centro) * Vector3(1, 0, 1)
		d = d.normalized()
		for j in h:
			var q: Vector2 = perfil[j] * k
			var y := lerpf(volta[i].y, nivel, smoothstep(-0.03 * k, 0.0, q.y)) + q.y
			vs.append(Vector3(volta[i].x, y, volta[i].z) + d * q.x)
			if j < h - 1:
				var a := i * h + j
				var b := (i + 1) % VOLTA * h + j
				idx.append_array([a, a + 1, b + 1, a, b + 1, b])
	return _malha(vs, idx)


## O vivo da barra: um cordão que acompanha a beirada.
static func _cordao(volta: PackedVector3Array, r: float) -> ArrayMesh:
	const L := 6
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in VOLTA:
		var t := (volta[(i + 1) % VOLTA] - volta[i - 1]).normalized()
		var u := t.cross(Vector3.UP).normalized()
		var w := u.cross(t)
		for j in L:
			vs.append(volta[i] + (u * cos(TAU * j / L) + w * sin(TAU * j / L)) * r)
			var a := i * L + j
			var b := (i + 1) % VOLTA * L + j
			var a2 := i * L + (j + 1) % L
			var b2 := (i + 1) % VOLTA * L + (j + 1) % L
			idx.append_array([a, a2, b2, a, b2, b])
	return _malha(vs, idx)


static func _malha(vs: PackedVector3Array, idx: PackedInt32Array, cores := PackedColorArray()) -> ArrayMesh:
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	for i in range(0, idx.size(), 3):
		var c := (vs[idx[i + 2]] - vs[idx[i]]).cross(vs[idx[i + 1]] - vs[idx[i]])
		for q in 3:
			ns[idx[i + q]] += c
	for i in ns.size():
		ns[i] = ns[i].normalized()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = idx
	if not cores.is_empty():
		arr[Mesh.ARRAY_COLOR] = cores
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _tecido(cor: Color, aspero: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspero
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED  # de baixo se vê o avesso
	return m


## Do formato da malha, o que vai junto na cópia: os ossos e os canais extras (a roupa com textura usa dois).
const GUARDA := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


## A malha do corpo só com as pernas (o resto está debaixo do pano).
static func _so_pernas(mi: MeshInstance3D) -> Mesh:
	var chave := [mi.mesh, "pernas"]
	if _prontas.has(chave):
		return _prontas[chave]
	var s := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var nova := ArrayMesh.new()
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bs := PackedInt32Array(arr[Mesh.ARRAY_BONES])
		var ws := PackedFloat32Array(arr[Mesh.ARRAY_WEIGHTS])
		var nb := bs.size() / vs.size()
		var fica := PackedByteArray()
		fica.resize(vs.size())
		for v in vs.size():
			var d := 0
			for k in nb:
				if ws[v * nb + k] > ws[v * nb + d]:
					d = k
			var o := mi.skin.get_bind_bone(bs[v * nb + d])
			var nome: String = str(mi.skin.get_bind_name(bs[v * nb + d])) if o < 0 or s == null else s.get_bone_name(o)
			fica[v] = int(nome.begins_with("leg"))
		var idx := PackedInt32Array()
		var de: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
		for i in range(0, de.size(), 3):
			if fica[de[i]] and fica[de[i + 1]] and fica[de[i + 2]]:
				idx.append_array([de[i], de[i + 1], de[i + 2]])
		if idx.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = idx
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mi.mesh.surface_get_format(si) & GUARDA)
		nova.surface_set_material(nova.get_surface_count() - 1, mi.mesh.surface_get_material(si))
	_prontas[chave] = nova
	return nova
