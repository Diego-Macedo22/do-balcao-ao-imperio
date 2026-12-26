extends Node
## Acha na cidade os lugares onde uma pessoa parada, uma encomenda ou uma figurinha podem ficar: calçada ou praça, com folga em
## volta e com caminho a pé desde a porta da loja (a cápsula do jogador andando célula por célula na colisão de verdade).
## "calcada" é onde alguém espera (perto da rua); "canto" é onde se perde coisa (longe dela, atrás das casas).
## Grava data/mundo/pontos.json, tudo no espaço da MATRIZ (quem usa passa por Cidade.da_matriz()).
## timeout 900 godot --headless --path . res://tests/gerar_pontos_mundo.tscn          (uns 3 min; rodar de novo se a cidade mudar)

const P := 0.5  # metros por célula
const AREA := Rect2(-500, -330, 1010, 960)  # x, z em volta da matriz
const DEGRAU := 0.24
const PERTO_DE_LOJA := 85.0
const ENTRE_PONTOS := {"calcada": 13.0, "canto": 24.0}
## Marco da cidade -> [modelo, distância do centro (de, até)]. O primeiro nome é o da foto e o da figurinha.
const MARCOS := {
	"fonte": ["fonte", 4.0, 14.0], "igreja": ["igreja_barroca", 9.0, 26.0], "estadio": ["estadio", 30.0, 85.0], "parquinho": ["parquinho", 4.0, 16.0],
	"shopping": ["shopping", 18.0, 50.0], "quiosque": ["quiosque_orla", 3.0, 13.0], "salva_vidas": ["posto_salva_vidas", 3.0, 14.0], "volei": ["quadra_volei", 6.0, 18.0],
	"quadra": ["quadra_poli", 7.0, 24.0], "farmacia": ["rival_farmacia", 7.0, 20.0], "mercado": ["rival_supermercado", 10.0, 30.0], "motel": ["motel_kitnets", 8.0, 24.0],
	"portaria": ["guarita", 3.0, 18.0], "artdeco": ["predio_artdeco", 7.0, 20.0], "torre": ["torre_orla", 9.0, 26.0], "holandesa": ["casa_holandesa", 5.0, 16.0],
	"japonesa": ["casa_japonesa", 5.0, 16.0], "indiana": ["casa_indiana", 5.0, 16.0], "arabe": ["casa_arabe", 5.0, 16.0], "bavara": ["casa_bavara", 5.0, 16.0]}

var _w := int(AREA.size.x / P)
var _h := int(AREA.size.y / P)
var _alto := PackedFloat32Array()  # -99 = não visitada; -98 = não dá
var _ordem := PackedInt32Array()
var _espaco: PhysicsDirectSpaceState3D
var _corpo := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	var c := Cidade.new()
	add_child(c)
	c.montar()
	for k in 3:
		await get_tree().physics_frame
	_espaco = c.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	_corpo.shape = cap
	_corpo.collision_mask = 1
	var t := Time.get_ticks_msec()
	_andar()
	_medir_rua()
	print("%d células a pé em %d s" % [_ordem.size(), (Time.get_ticks_msec() - t) / 1000])
	var marcas := c.marcadores
	var lojas: Array[Vector3] = []
	var lotes: Array[Transform3D] = []
	for id: String in marcas:
		if id.begins_with("terreno") or id == "loja":
			var xf := Transform3D(Basis(Vector3.UP, float(marcas[id]["giro"])), marcas[id]["pos"])
			lojas.append(xf.origin)
			lotes.append(xf.affine_inverse())
	var saida := {"_doc": "tests/gerar_pontos_mundo.tscn. Espaço da matriz. calcada e canto: [x, y, z, giro]; lugares e figurinhas: marco -> [x, y, z, giro].",
		"calcada": _pontos("calcada", lojas, lotes), "canto": _pontos("canto", lojas, lotes), "lugares": {}, "figurinhas": {}, "marcos": {}}
	_marcos(c, saida, lotes)
	DirAccess.make_dir_recursive_absolute("res://data/mundo")
	FileAccess.open("res://data/mundo/pontos.json", FileAccess.WRITE).store_string(JSON.stringify(saida))
	print("%d calçadas, %d cantos, %d lugares, %d figurinhas" % [saida["calcada"].size(), saida["canto"].size(), saida["lugares"].size(), saida["figurinhas"].size()])
	if not OS.get_cmdline_user_args().is_empty():
		_desenhar(OS.get_cmdline_user_args()[0], saida)
	get_tree().quit()


func _ind(p: Vector2) -> int:
	return int((p.y - AREA.position.y) / P) * _w + int((p.x - AREA.position.x) / P)


func _lugar(i: int) -> Vector3:
	return Vector3(AREA.position.x + (i % _w + 0.5) * P, _alto[i], AREA.position.y + (i / _w + 0.5) * P)


## Da rua da loja, pra todo lado que a cápsula cabe.
func _andar() -> void:
	_alto.resize(_w * _h)
	_alto.fill(-99.0)
	var raio := PhysicsRayQueryParameters3D.new()
	raio.collision_mask = 1
	var i0 := _ind(Vector2(0, 20))
	_alto[i0] = Cidade.ALTURA_RUA
	_ordem.append(i0)
	var k := 0
	while k < _ordem.size():
		var i := _ordem[k]
		k += 1
		var x := i % _w
		var z := i / _w
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx := x + d.x
			var nz := z + d.y
			if nx < 0 or nz < 0 or nx >= _w or nz >= _h:
				continue
			var j := nz * _w + nx
			if _alto[j] > -98.5 or _alto[j] == -98.0:
				continue
			var p := Vector3(AREA.position.x + (nx + 0.5) * P, _alto[i], AREA.position.y + (nz + 0.5) * P)
			raio.from = p + Vector3(0, 0.7, 0)
			raio.to = p - Vector3(0, 0.7, 0)
			var r := _espaco.intersect_ray(raio)
			if r.is_empty() or absf(r["position"].y - _alto[i]) > DEGRAU or (r["normal"] as Vector3).y < 0.75:
				continue  # por outro lado talvez dê
			p.y = r["position"].y
			_corpo.transform = Transform3D(Basis(), p + Vector3(0, 0.75 + 0.12, 0))
			if not _espaco.intersect_shape(_corpo, 1).is_empty():
				_alto[j] = -98.0
				continue
			_alto[j] = p.y
			_ordem.append(j)


func _anda(p: Vector2) -> bool:
	return AREA.has_point(p) and _alto[_ind(p)] > -90.0


func _na_rua(p: Vector2) -> bool:
	return _anda(p) and _alto[_ind(p)] < -0.19


## Tudo em volta (raio r) é chão andado, na mesma altura e fora do asfalto.
func _folga(p: Vector2, r: float) -> bool:
	var y := _alto[_ind(p)]
	var n := int(ceil(r / P))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var q := p + Vector2(dx, dz) * P
			if not _anda(q) or _na_rua(q) or absf(_alto[_ind(q)] - y) > 0.15:
				return false
	return true


func _no_lote(p: Vector3, lotes: Array[Transform3D]) -> bool:
	if Rect2(-17, -13, 34, 42).has_point(Vector2(p.x, p.z)) or Vector2(p.x + 2.0, p.z - 41.5).length() < 15.0:  # a loja, a rua dela e o Bigode
		return true
	for l in lotes:
		var q := l * p
		if absf(q.x) < 9.5 and q.z > -10.5 and q.z < 13.5:
			return true
	return false


## Pra que lado fica o asfalto mais perto (é de lá que o jogador vem).
func _pra_rua(p: Vector2) -> float:
	for r in range(2, 24):
		for a in 16:
			var d := Vector2.from_angle(a * TAU / 16.0) * r * P
			if _na_rua(p + d):
				return snappedf(atan2(d.x, d.y), 0.01)
	return 0.0


## Metros até o asfalto, por célula (contados de uma vez só, do asfalto pra fora).
var _rua := PackedFloat32Array()


func _medir_rua() -> void:
	_rua.resize(_w * _h)
	_rua.fill(9999.0)
	var onda := PackedInt32Array()
	for i in _ordem:
		if _alto[i] < -0.19:
			_rua[i] = 0.0
			onda.append(i)
	var k := 0
	while k < onda.size():
		var i := onda[k]
		k += 1
		for j: int in [i - 1, i + 1, i - _w, i + _w]:
			if j >= 0 and j < _rua.size() and _rua[j] > 9000.0 and _alto[j] > -90.0:
				_rua[j] = _rua[i] + P
				onda.append(j)


func _longe_da_rua(p: Vector2) -> float:
	return minf(_rua[_ind(p)], 20.0)


func _reg(p: Vector3) -> Array:
	return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), _pra_rua(Vector2(p.x, p.z))]


func _pontos(tipo: String, lojas: Array[Vector3], lotes: Array[Transform3D]) -> Array:
	var r := []
	var grade := {}
	var folga: float = ENTRE_PONTOS[tipo]
	for i in _ordem:  # na ordem do passeio: os mais perto da loja primeiro
		if i % 3 != 0 or (i / _w) % 3 != 0:
			continue
		var p := _lugar(i)
		if p.y < -0.19 or p.y > 0.6 or (_rua[i] > 5.0) != (tipo == "canto"):
			continue
		var k := Vector2i(floori(p.x / folga), floori(p.z / folga))
		var livre := true
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for q: Vector3 in grade.get(k + Vector2i(dx, dz), []):
					livre = livre and q.distance_to(p) >= folga
		if not livre or not lojas.any(func(l): return l.distance_to(p) < PERTO_DE_LOJA) or _no_lote(p, lotes) or not _folga(Vector2(p.x, p.z), 1.0):
			continue
		(grade.get_or_add(k, []) as Array).append(p)
		r.append(_reg(p))
	return r


func _marcos(c: Cidade, saida: Dictionary, lotes: Array[Transform3D]) -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	var onde := {}
	var itens: Array = dados["lojas"].duplicate()
	for id in dados["pedacos"]:
		itens.append_array(dados["pedacos"][id]["itens"])
	for it: Dictionary in itens:
		(onde.get_or_add(str(it["tipo"]), []) as Array).append(c.transform * Vector3(float(it["x"]), 0, -float(it["y"])))
	var usados: Array[Vector3] = []
	for id: String in MARCOS:
		var m: Array = MARCOS[id]
		var todos: Array = onde[m[0]]
		todos.sort_custom(func(a, b): return a.length() < b.length())
		for centro: Vector3 in todos:
			if usados.any(func(u): return u.distance_to(centro) < 45.0) and centro != todos[-1]:
				continue  # espalha: um marco não fica colado no outro
			var foto := Vector3.INF
			var escondida := Vector3.INF
			var nf := -INF
			var ne := -INF
			var n := int(float(m[2]) / P)
			for dz in range(-n, n + 1):
				for dx in range(-n, n + 1):
					var q := Vector2(centro.x + dx * P, centro.z + dz * P)
					var d := Vector2(dx, dz).length() * P
					if d < float(m[1]) or d > float(m[2]) or not _anda(q) or _na_rua(q):
						continue
					var p3 := Vector3(q.x, _alto[_ind(q)], q.y)
					if _no_lote(p3, lotes):
						continue
					if (dx + dz) % 2 == 0 and _folga(q, 0.5):
						var v := _longe_da_rua(q) * 1.0 - d * 0.35 + 0.8 * sin(q.x * 7.1 + q.y * 3.3)
						if v > ne:
							ne = v
							escondida = p3
						var f := -absf(d - lerpf(float(m[1]), float(m[2]), 0.45)) - 0.3 * _longe_da_rua(q)
						if f > nf and _folga(q, 1.0):
							nf = f
							foto = p3
			if foto.is_finite() and escondida.is_finite():
				usados.append(centro)
				saida["lugares"][id] = _reg(foto)
				saida["figurinhas"][id] = _reg(escondida)
				saida["marcos"][id] = [snappedf(centro.x, 0.1), snappedf(centro.z, 0.1)]
				print("%-12s a %3d m da loja; foto a %.1f m, figurinha a %.1f m do marco" % [id, int(centro.length()), Vector2(foto.x - centro.x, foto.z - centro.z).length(), Vector2(escondida.x - centro.x, escondida.z - centro.z).length()])
				break
		if not saida["lugares"].has(id):
			push_error("marco sem lugar: " + id)


func _desenhar(arq: String, saida: Dictionary) -> void:
	var img := Image.create(_w, _h, false, Image.FORMAT_RGB8)
	for i in _w * _h:
		var a := _alto[i]
		img.set_pixel(i % _w, i / _w, Color(0.1, 0.1, 0.12) if a <= -98.0 else (Color(0.45, 0.45, 0.5) if a < -0.19 else Color(0.8, 0.8, 0.7) if a < -0.03 else Color(0.5, 0.75, 0.45)))
	for par in [["calcada", Color.RED], ["canto", Color.ORANGE], ["lugares", Color.BLUE], ["figurinhas", Color.MAGENTA]]:
		var l: Array = saida[par[0]] if saida[par[0]] is Array else (saida[par[0]] as Dictionary).values()
		for q: Array in l:
			var c := Vector2i(int((q[0] - AREA.position.x) / P), int((q[2] - AREA.position.y) / P))
			img.fill_rect(Rect2i(c - Vector2i(3, 3), Vector2i(7, 7)), par[1])
	img.save_png(arq)
