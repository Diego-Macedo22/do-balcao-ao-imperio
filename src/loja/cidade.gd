class_name Cidade
extends Node3D
## A cidade 2 do Duet em volta da loja (fontes_blender/cidade_v2/ESPEC.md): bairros, praia, rotatórias,
## lojas do rival, terrenos à venda e a casa do jogador. Encaixa o marcador `loja` do Duet na porta da
## nossa loja e afunda um pouco, pra a calçada e a rua do jogo ficarem por cima.
## - Sempre carregados: o chão (com os marcadores) e as lojas (a do jogador some: a de verdade é a nossa).
## - Perto: cada pedaço de 200 m vira um MultiMesh por modelo (data/cidade2/pedacos_cidade2.json).
## - Longe: a malha leve do pedaço. A troca é pelo visibility_range com fade (sem código por frame).
## - Detalhe pequeno (árvore, poste, banco, placa...): em células de CELULA m, só aparece até
##   `cidade_detalhe` m (perfil gráfico). Chegou perto, aparece; longe, some. Assim sobra GPU pra
##   resolução e pro nível de detalhe alto de perto.
## Nada da cidade fica no lote da loja (LIVRE). Os marcadores ficam em `marcadores` (no espaço da loja),
## pros endereços do delivery, os terrenos e as lojas do rival.

const CHAO := "res://assets/modelos/cidade/cidade2/cidade2_chao.glb"
const LOJAS := "res://assets/modelos/cidade/cidade2/cidade2_lojas.glb"
const LONGE := "res://assets/modelos/cidade/cidade2/cidade2_longe.glb"
const DADOS := "res://data/cidade2/pedacos_cidade2.json"
const PORTA := Vector3(0, -0.14, 11.3)  # onde o marcador `loja` cai no espaço da loja: a rua da cidade começa no meio-fio (z 13)
const LIVRE := Rect2(-16, -12, 32, 40)  # x, z: o lote, a calçada e a rua da loja; nada da cidade aqui

var perto := 240.0  # metros: ver definir_perto
const CELULA := 50.0  # metros: tamanho da célula dos detalhes pequenos
const PEQUENO := 7.0  # metros: modelo menor que isso (maior lado) é detalhe
var marcadores: Dictionary = {}  # nome -> {"pos": Vector3, "giro": float, "extras": Dictionary}
var instancias := 0  # quantas casas/árvores/peças o MultiMesh montou (pro teste e pra medir)
static var _malhas: Dictionary = {}  # caminho do .glb -> Mesh (mesclada, uma vez por jogo)


static func disponivel() -> bool:
	return ResourceLoader.exists(CHAO) and ResourceLoader.exists(LONGE) and FileAccess.file_exists(DADOS)


func montar() -> void:
	name = "Cidade"
	perto = _alcance()
	Graficos.mudou.connect(_on_graficos)
	var chao: Node3D = (load(CHAO) as PackedScene).instantiate()
	transform = _encaixe(chao)
	add_child(chao)
	_sem_sombra(chao)
	_solido(chao, true)
	marcadores = _ler_marcadores(chao, transform)
	if ResourceLoader.exists(LOJAS):
		var lojas: Node3D = (load(LOJAS) as PackedScene).instantiate()
		add_child(lojas)
		_sem_sombra(lojas)
		for mi in lojas.find_children("*", "MeshInstance3D", true, false):
			if str(mi.name).begins_with("predio_da_loja") or _no_lote(transform * _pos_no_glb(mi as Node3D, lojas)):
				(mi as Node3D).visible = false
		_solido(lojas, false)
	var longe: Node3D = (load(LONGE) as PackedScene).instantiate()
	longe.name = "Longe"
	add_child(longe)
	_sem_sombra(longe)
	_montar_pedacos()
	definir_perto(perto)


## Até onde (do centro do pedaço) vêm as casas de perto; depois disso, a malha leve. Muda com a qualidade gráfica.
func definir_perto(m: float) -> void:
	perto = m
	var detalhe := float(Graficos.perfil().get("cidade_detalhe", 150.0))
	for g in find_children("*", "MultiMeshInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.has_meta("detalhe"):
			gi.visibility_range_end = detalhe
			gi.visibility_range_end_margin = 15.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			continue
		gi.visibility_range_end = perto
		gi.visibility_range_end_margin = 20.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for g in get_node("Longe").find_children("*", "MeshInstance3D", true, false):
		var gi := g as GeometryInstance3D
		gi.visibility_range_begin = perto - 20.0
		gi.visibility_range_begin_margin = 20.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _on_graficos(_q: String) -> void:
	definir_perto(_alcance())


func _alcance() -> float:
	return minf(float(Dados.cfg("cidade", {}).get("perto", 240.0)), float(Graficos.perfil().get("cidade_perto", 240.0)))


## Onde a cidade fica no espaço da loja: o marcador `loja` do Duet na nossa porta, de frente pra rua.
static func _encaixe(chao: Node3D) -> Transform3D:
	var porta := chao.find_child("loja", true, false) as Node3D
	var giro := -porta.rotation.y if porta != null else 0.0
	var b := Basis(Vector3.UP, giro)
	return Transform3D(b, PORTA - b * (porta.position if porta != null else Vector3.ZERO))


static func _ler_marcadores(chao: Node3D, xf: Transform3D) -> Dictionary:
	var r := {}
	var giro := xf.basis.get_euler().y
	for no in chao.find_children("*", "Node3D", true, false):
		if no is MeshInstance3D:
			continue
		r[str(no.name)] = {"pos": xf * _pos_no_glb(no as Node3D, chao), "giro": (no as Node3D).rotation.y + giro,
			"extras": no.get_meta("extras", {})}
	return r


static var _marcadores_lidos: Dictionary = {}


## Os marcadores sem montar a cidade (o delivery usa mesmo com a cidade desligada). {} sem os modelos.
static func marcadores_sem_montar() -> Dictionary:
	if _marcadores_lidos.is_empty() and ResourceLoader.exists(CHAO):
		var chao: Node3D = (load(CHAO) as PackedScene).instantiate()
		_marcadores_lidos = _ler_marcadores(chao, _encaixe(chao))
		chao.free()
	return _marcadores_lidos


## Posição de um nó do .glb no espaço da raiz do .glb (antes de entrar na árvore).
static func _pos_no_glb(no: Node3D, raiz: Node3D) -> Vector3:
	var xf := Transform3D()
	var n: Node = no
	while n != null and n != raiz:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf.origin


## Colisão do que foi carregado: o chão vira malha sólida; as lojas, uma caixa cada (a nossa, escondida, fica de fora).
func _solido(raiz: Node3D, chao: bool) -> void:
	var corpo := StaticBody3D.new()
	raiz.add_child(corpo)
	for g in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var xf := raiz.global_transform.affine_inverse() * mi.global_transform if raiz.is_inside_tree() else Transform3D()
		if chao:
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			cs.transform = xf
			corpo.add_child(cs)
		else:
			var aabb := mi.mesh.get_aabb()
			if aabb.size.y > 0.8 and aabb.size.x < 60.0 and aabb.size.z < 60.0:
				_caixa(corpo, xf, aabb)


static func _caixa(corpo: StaticBody3D, xf: Transform3D, aabb: AABB) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = aabb.size * xf.basis.get_scale()
	cs.shape = b
	cs.transform = Transform3D(xf.basis.orthonormalized(), xf * aabb.get_center())
	corpo.add_child(cs)


func _no_lote(p: Vector3) -> bool:
	return LIVRE.has_point(Vector2(p.x, p.z))


func _sem_sombra(raiz: Node) -> void:
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Um MultiMesh por modelo em cada pedaço, só pra perto. Eixo do JSON = Blender: Godot = (x, z, −y).
func _montar_pedacos() -> void:
	var f := FileAccess.open(DADOS, FileAccess.READ)
	if f == null:
		return
	var dados: Dictionary = JSON.parse_string(f.get_as_text())
	var modelos: Dictionary = dados.get("modelos", {})
	var pedacos: Dictionary = dados.get("pedacos", {})
	for id_pedaco in pedacos:
		var por_tipo: Dictionary = {}
		for it in (pedacos[id_pedaco] as Dictionary).get("itens", []):
			var pos := Vector3(float(it["x"]), float(it["z"]), -float(it["y"]))
			if _no_lote(transform * pos):
				continue
			var xf := Transform3D(Basis(Vector3.UP, float(it.get("rot", 0.0))).scaled(Vector3.ONE * float(it.get("escala", 1.0))), pos)
			var tipo := str(it["tipo"])
			if not por_tipo.has(tipo):
				por_tipo[tipo] = []
			(por_tipo[tipo] as Array).append(xf)
		var no_pedaco := Node3D.new()
		no_pedaco.name = str(id_pedaco)
		add_child(no_pedaco)
		var corpo := StaticBody3D.new()  # casas, postes e árvores sólidos (uma caixa por peça)
		no_pedaco.add_child(corpo)
		for tipo in por_tipo:
			var malha := _malha(str(modelos.get(tipo, "")))
			if malha == null:
				continue
			var lista: Array = por_tipo[tipo]
			var aabb := malha.get_aabb()
			var solida := aabb.size.y > 0.8 and aabb.size.x < 60.0 and aabb.size.z < 60.0
			for xf in lista:
				if solida:
					_caixa(corpo, xf, aabb)
			instancias += lista.size()
			if maxf(aabb.size.x, aabb.size.z) * float(lista[0].basis.get_scale().x) >= PEQUENO:
				no_pedaco.add_child(_multimesh(str(tipo), malha, lista, false))
				continue
			# detalhe pequeno: uma célula por MultiMesh, que some sozinha longe
			var celulas := {}
			for xf in lista:
				var k := Vector2i(floori(xf.origin.x / CELULA), floori(xf.origin.z / CELULA))
				if not celulas.has(k):
					celulas[k] = []
				(celulas[k] as Array).append(xf)
			for k in celulas:
				no_pedaco.add_child(_multimesh("%s_%d_%d" % [tipo, k.x, k.y], malha, celulas[k], true))


func _multimesh(nome: String, malha: Mesh, lista: Array, detalhe: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if detalhe:
		mmi.set_meta("detalhe", true)
	return mmi


## Malha única (mesclada por material) de um modelo do Duet, guardada pro jogo todo.
static func _malha(caminho: String) -> Mesh:
	if caminho == "" or not ResourceLoader.exists(caminho):
		return null
	if not _malhas.has(caminho):
		var no := Visuais._instanciar(caminho)
		var mi := no.get_node_or_null("Mesh") as MeshInstance3D if no != null else null
		_malhas[caminho] = mi.mesh if mi != null else null
		if no != null:
			no.free()
	return _malhas[caminho]


## Marcadores que começam com `prefixo` (endereco, terreno, rival_), em ordem de nome.
func marcadores_com(prefixo: String) -> Array:
	var nomes := marcadores.keys().filter(func(k): return str(k).begins_with(prefixo))
	nomes.sort()
	return nomes.map(func(k): return {"nome": k} .merged(marcadores[k]))
