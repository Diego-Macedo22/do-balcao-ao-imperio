class_name Cidade
extends Node3D
## A cidade 2 do Duet em volta da loja (fontes_blender/cidade_v2/ESPEC.md): bairros, praia, rotatórias,
## lojas do rival, terrenos à venda e a casa do jogador. Encaixa o marcador `loja` do Duet na porta da
## nossa loja e afunda um pouco, pra a calçada e a rua do jogo ficarem por cima.
## - Sempre carregados: o chão (com os marcadores) e as lojas (a do jogador some: a de verdade é a nossa).
## - Três níveis, trocados pelo visibility_range (sem código por quadro). Do mais perto pro mais longe:
##   1. inteiro: um MultiMesh por modelo em cada célula de CELULA m;
##   2. leve por célula: a célula toda numa malha só (paredes, telhados e copas), 1 draw call;
##   3. leve por pedaço de 200 m: a mesma malha, 1 draw call pro pedaço.
##   Cada nível é o visibility_parent do anterior: a célula só mostra as casas inteiras quando a leve
##   dela some por estar perto. Assim nunca aparecem dois níveis juntos, nem fica buraco.
##   (Antes o MultiMesh era por pedaço de 200 m e tudo até 260 m saía no modelo inteiro: 700 mil triângulos.)
## - O leve e o chão junto por área vêm prontos em NIVEIS + ATLAS (tests/gerar_niveis_cidade.tscn).
## - De dentro da loja, só o que passa pelo vão da porta é desenhado (PortalCidade).
## Nada da cidade fica no lote da loja (LIVRE). Os marcadores ficam em `marcadores` (no espaço da loja),
## pros endereços do delivery, os terrenos e as lojas do rival.

const CHAO := "res://assets/modelos/cidade/cidade2/cidade2_chao.glb"
const LOJAS := "res://assets/modelos/cidade/cidade2/cidade2_lojas.glb"
const DADOS := "res://data/cidade2/pedacos_cidade2.json"
const NIVEIS := "res://assets/modelos/cidade/cidade2/cidade2_niveis.res"
const ATLAS := "res://assets/modelos/cidade/cidade2/cidade2_atlas.jpg"  # a textura do nível leve
const PORTA := Vector3(0, -0.14, 11.3)  # onde o marcador `loja` cai no espaço da loja: a rua da cidade começa no meio-fio (z 13)
const LIVRE := Rect2(-16, -12, 32, 40)  # x, z: o lote, a calçada e a rua da loja; nada da cidade aqui

const CELULA := 50.0  # metros: tamanho da célula das casas e árvores
const FOLGA := 6.0  # metros: histerese das trocas (andar pra lá e pra cá não fica piscando)

var perto := 240.0  # metros: ver definir_perto
var marcadores: Dictionary = {}  # nome -> {"pos": Vector3, "giro": float, "extras": Dictionary}
var instancias := 0  # quantas casas/árvores/peças o MultiMesh montou (pro teste e pra medir)
static var _malhas: Dictionary = {}  # caminho do .glb -> Mesh (mesclada, uma vez por jogo)

var _inteiras: Array[GeometryInstance3D] = []
var _celulas: Array[GeometryInstance3D] = []  # leve por célula
var _pedacos: Array[GeometryInstance3D] = []  # leve por pedaço
var _lojas: Array = []  # [inteira, média, raio] das lojas sempre carregadas
var _portal := PortalCidade.new()
var _teto_do_vao: Node = null  # o teto muda quando a escada muda: hora de refazer os vãos
var _lote_do_vao := Rect2()


static func disponivel() -> bool:
	return ResourceLoader.exists(CHAO) and ResourceLoader.exists(NIVEIS) and ResourceLoader.exists(ATLAS) and FileAccess.file_exists(DADOS)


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
	var niveis: Resource = load(NIVEIS)
	_montar_chao(chao, niveis)
	if ResourceLoader.exists(LOJAS):
		var lojas: Node3D = (load(LOJAS) as PackedScene).instantiate()
		add_child(lojas)
		_sem_sombra(lojas)
		var predios := lojas.find_children("*", "MeshInstance3D", true, false)
		for mi in predios:
			if str(mi.name).begins_with("predio_da_loja") or no_lote(transform * _pos_no_glb(mi as Node3D, lojas)):
				(mi as Node3D).visible = false
		_solido(lojas, false)
		for mi: MeshInstance3D in predios:
			if mi.visible:
				_montar_loja(mi, niveis)
	_montar_pedacos(niveis.get_meta("leve"))
	definir_perto(perto)
	if not RenderingServer.frame_pre_draw.is_connected(_antes_de_desenhar):
		RenderingServer.frame_pre_draw.connect(_antes_de_desenhar)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_antes_de_desenhar):
		RenderingServer.frame_pre_draw.disconnect(_antes_de_desenhar)


## Distâncias das trocas de nível (do centro da célula ou do pedaço). `m` = o mais longe que um pedaço
## ainda aparece célula por célula. Muda com a qualidade gráfica.
func definir_perto(m: float) -> void:
	perto = m
	var inteiro := float(Graficos.perfil().get("cidade_detalhe", 150.0)) * 0.68  # a casa mais perto da troca fica uns 35 m antes
	for g in _inteiras:
		_faixa(g, 0.0, 0.0 if g.has_meta("com_leve") else inteiro)
	for g in _celulas:
		_faixa(g, inteiro, 0.0)
	for l in _lojas:
		_faixa(l[0], 0.0, inteiro + l[2])
		_faixa(l[1], inteiro + l[2], 0.0)
	var pedaco := minf(perto, inteiro + 150.0)  # daí em diante nenhuma célula do pedaço estaria inteira mesmo
	for g in _pedacos:
		_faixa(g, pedaco, 0.0)


static func _faixa(g: GeometryInstance3D, de: float, ate: float) -> void:
	g.visibility_range_begin = de
	g.visibility_range_begin_margin = FOLGA if de > 0.0 else 0.0
	g.visibility_range_end = ate
	g.visibility_range_end_margin = FOLGA if ate > 0.0 else 0.0


func _on_graficos(_q: String) -> void:
	definir_perto(_alcance())


func _alcance() -> float:
	return minf(float(Dados.cfg("cidade", {}).get("perto", 240.0)), float(Graficos.perfil().get("cidade_perto", 240.0)))


# --- O que a câmera de dentro da loja vê da cidade ------------------------------------------

## Logo antes de cada quadro (a câmera já parou de andar, e vale com o jogo pausado também).
func _antes_de_desenhar() -> void:
	var loja := get_parent() as Loja
	if loja == null or not is_inside_tree() or loja.ceu == null:
		return
	atualizar_visao(get_viewport().get_camera_3d(), loja.ceu.area_dentro)


## Câmera no térreo, dentro do lote e debaixo do teto: só o que passa pelo vão. Qualquer outra vê tudo.
func atualizar_visao(cam: Camera3D, lote: Rect2) -> void:
	if cam == null:
		return
	var loja := get_parent() as Loja
	var p := cam.global_position
	var de_cima := loja != null and loja.camera_jogo != null and cam == loja.camera_jogo.cam  # abaixa as paredes, até na passagem
	if loja == null or de_cima or loja.modo_obra != null or loja.teto == null or not loja.teto.visible \
			or p.y > ALTURA_TERREO or p.y < 0.0 or p.z > lote.end.y - SOLEIRA or not lote.has_point(Vector2(p.x, p.z)):
		_portal.tudo(cam)
		return
	if loja.teto != _teto_do_vao or lote != _lote_do_vao:
		_teto_do_vao = loja.teto
		_lote_do_vao = lote
		_portal.definir_vaos(_vaos(loja, lote))
	_portal.pelo_vao(cam)


const ALTURA_TERREO := 2.6  # metros: olho acima disso está na escada ou no 2º andar
const SOLEIRA := 0.3  # metros: debaixo da porta já conta como rua
const VAO_PORTA := Rect2(-1.0, -0.2, 2.0, 2.85)  # x, y do vão entre as duas paredes da frente, até a verga


## Por onde se vê a rua: a porta da frente (as paredes de fora não têm janela) e, com o 2º andar, o buraco
## de cada escada na laje. A persiana fechada tem frestas: a porta conta sempre.
static func _vaos(loja: Loja, lote: Rect2) -> Array[PackedVector3Array]:
	var z := lote.end.y
	var r: Array[PackedVector3Array] = [PackedVector3Array([
		Vector3(VAO_PORTA.position.x, VAO_PORTA.position.y, z), Vector3(VAO_PORTA.end.x, VAO_PORTA.position.y, z),
		Vector3(VAO_PORTA.end.x, VAO_PORTA.end.y, z), Vector3(VAO_PORTA.position.x, VAO_PORTA.end.y, z)])]
	if loja.tem_andar2():
		for e: ObjetoLoja in loja.escadas():
			var m := Vector2(e.tamanho.x, e.tamanho.z) / 2.0
			if absf(sin(e.rotation.y)) > 0.5:
				m = Vector2(m.y, m.x)
			m += Vector2.ONE  # o vão é feito de células de 1 m
			var c := e.position
			var y := Loja.ALTURA_ANDAR
			r.append(PackedVector3Array([Vector3(c.x - m.x, y, c.z - m.y), Vector3(c.x + m.x, y, c.z - m.y),
				Vector3(c.x + m.x, y, c.z + m.y), Vector3(c.x - m.x, y, c.z + m.y)]))
	return r


## O chão desenhado: as partes de cor lisa vêm juntas por área (1 material, cor no vértice), pra não mandar
## o chão da cidade inteira em toda vista. O do .glb fica só com o mar, o calçadão, o lago e a colisão.
func _montar_chao(chao: Node3D, niveis: Resource) -> void:
	for mi: MeshInstance3D in chao.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_surface_count() == 1 and (mi.mesh.surface_get_material(0) as Material).resource_name != "lago":
			mi.visible = false
		else:
			_portal.abrir(mi.global_transform * mi.get_aabb(), [mi])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m: Mesh in niveis.get_meta("chao"):
		var mi := MeshInstance3D.new()
		mi.name = "ChaoArea"
		mi.mesh = m
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_portal.abrir(global_transform * m.get_aabb(), [mi])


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


static func no_lote(p: Vector3) -> bool:
	return LIVRE.has_point(Vector2(p.x, p.z))


func _sem_sombra(raiz: Node) -> void:
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Loja do rival (ou a casa do jogador): inteira de perto, a média de longe.
func _montar_loja(mi: MeshInstance3D, niveis: Resource) -> void:
	var nos: Array = [mi]
	var malha := _media_de(str(mi.name), mi.mesh, niveis.get_meta("media"))
	if malha != null:
		var media := MeshInstance3D.new()
		media.name = "Media"
		media.mesh = malha
		media.material_override = mi.mesh.surface_get_material(0)
		media.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		media.custom_aabb = mi.mesh.get_aabb()
		mi.add_child(media)
		_lojas.append([mi, media, Vector2(malha.get_aabb().size.x, malha.get_aabb().size.z).length() / 2.0])
		nos.append(media)
	_portal.abrir(mi.global_transform * mi.get_aabb(), nos)


## A malha média de uma loja; null se não tem, ou se o modelo mudou e NIVEIS está velho.
static func _media_de(nome: String, cheia: Mesh, medios: Dictionary) -> Mesh:
	var m := medios.get(nome) as Mesh
	return m if m != null and int(m.get_meta("tris_cheia", 0)) == triangulos(cheia) else null


static func triangulos(m: Mesh) -> int:
	return (m as ArrayMesh).surface_get_array_index_len(0) / 3


# --- Pedaços da cidade. Eixo do JSON = Blender: Godot = (x, z, −y) --------------------------

static func centro_do_pedaco(pedaco: Dictionary) -> Vector3:
	return Vector3(float(pedaco["centro"][0]), 0.0, -float(pedaco["centro"][1]))


static func lugar_do_item(it: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(it.get("rot", 0.0))).scaled(Vector3.ONE * float(it.get("escala", 1.0))),
		Vector3(float(it["x"]), float(it["z"]), -float(it["y"])))


## Qual célula de CELULA m do pedaço.
static func celula(pos: Vector3, centro: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x - centro.x) / CELULA), floori((pos.z - centro.z) / CELULA))


func _montar_pedacos(leves: Dictionary) -> void:
	var f := FileAccess.open(DADOS, FileAccess.READ)
	if f == null:
		return
	var dados: Dictionary = JSON.parse_string(f.get_as_text())
	var modelos: Dictionary = dados.get("modelos", {})
	var pedacos: Dictionary = dados.get("pedacos", {})
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(ATLAS)
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var longe := Node3D.new()
	longe.name = "Longe"
	add_child(longe)
	for id_pedaco in pedacos:
		var pedaco: Dictionary = pedacos[id_pedaco]
		var centro := centro_do_pedaco(pedaco)
		var no_pedaco := Node3D.new()
		no_pedaco.name = str(id_pedaco)
		add_child(no_pedaco)
		var corpo := StaticBody3D.new()  # casas, postes e árvores sólidos (uma caixa por peça)
		no_pedaco.add_child(corpo)
		var celulas := {}  # célula -> modelo -> posições
		var caixas := {}  # célula -> AABB de tudo que tem nela
		var caixa_pedaco := AABB()
		for it in pedaco.get("itens", []):
			var xf := lugar_do_item(it)
			if no_lote(transform * xf.origin):
				continue
			var tipo := str(it["tipo"])
			var malha := _malha(str(modelos.get(tipo, "")))
			if malha == null:
				continue
			var aabb := malha.get_aabb()
			if aabb.size.y > 0.8 and aabb.size.x < 60.0 and aabb.size.z < 60.0:
				_caixa(corpo, xf, aabb)
			instancias += 1
			var k := celula(xf.origin, centro)
			(celulas.get_or_add(k, {}).get_or_add(tipo, []) as Array).append(xf)
			caixas[k] = xf * aabb if not caixas.has(k) else (caixas[k] as AABB).merge(xf * aabb)
			caixa_pedaco = xf * aabb if caixa_pedaco.size == Vector3.ZERO else caixa_pedaco.merge(xf * aabb)
		# todos os nós de uma célula usam a mesma caixa: a distância da troca é a mesma pra eles
		var do_pedaco: Dictionary = leves.get(id_pedaco, {})
		var tudo := _leve(str(id_pedaco) + "_longe", do_pedaco.get("tudo"), mat, caixa_pedaco)
		if tudo != null:
			longe.add_child(tudo)
			_pedacos.append(tudo)
		var no_portal := _portal.abrir(global_transform * caixa_pedaco, [tudo] if tudo != null else [])
		for k: Vector2i in celulas:
			var nos: Array = []
			var leve := _leve("leve_%d_%d" % [k.x, k.y], do_pedaco.get(k), mat, caixas[k])
			if leve != null:
				no_pedaco.add_child(leve)
				_celulas.append(leve)
				nos.append(leve)
				if tudo != null:
					leve.visibility_parent = leve.get_path_to(tudo)
			for tipo in celulas[k]:
				var mmi := _multimesh("%s_%d_%d" % [tipo, k.x, k.y], _malha(str(modelos[tipo])), celulas[k][tipo])
				mmi.custom_aabb = caixas[k]
				no_pedaco.add_child(mmi)
				_inteiras.append(mmi)
				nos.append(mmi)
				if leve != null:
					mmi.set_meta("com_leve", true)
					mmi.visibility_parent = mmi.get_path_to(leve)
			_portal.abrir(global_transform * (caixas[k] as AABB), nos)
		_portal.fechar(no_portal)


func _leve(nome: String, malha: Mesh, mat: Material, caixa: AABB) -> MeshInstance3D:
	if malha == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = mat
	mi.custom_aabb = caixa
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _multimesh(nome: String, malha: Mesh, lista: Array) -> MultiMeshInstance3D:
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
