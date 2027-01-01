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
const COLISORES := "res://data/cidade2/colisores_cidade2.json"  # formas justas por modelo (tests/gerar_colisores_cidade.tscn)
const COLISAO_CHAO := "res://assets/modelos/cidade/cidade2/cidade2_colisao_chao.res"  # o chão com o meio-fio em rampa
const NIVEIS := "res://assets/modelos/cidade/cidade2/cidade2_niveis.res"
const ATLAS := "res://assets/modelos/cidade/cidade2/cidade2_atlas.jpg"  # a textura do nível leve
const PORTA := Vector3(0, -0.05, 11.3)  # onde o marcador `loja` cai no espaço da loja: a rua da cidade começa no meio-fio (z 13)
const ALTURA_RUA := -0.25  # y do asfalto da cidade no espaço da loja (com esta PORTA)
const ALTURA_CALCADA := -0.07  # o gramado fica 6 cm acima: -0,01, logo abaixo do piso da loja (0)
const FUNDO := -1.5  # pra onde desce o plano de segurança da loja: abaixo da rua, da areia e do mar
const LIVRE := Rect2(-16, -12, 32, 40)  # x, z: o lote, a calçada e a rua da loja; nada da cidade aqui
const PORTA_FILIAL := Vector3(0, -0.05, 0)  # o marcador de terreno é o meio do lote (a rua dele também começa em z 13)
const LIVRE_FILIAL := Rect2(-8.6, -9.4, 17.2, 22.2)  # o terreno comprado: 14 × 18 m e a calçada dele

## Marcador que fica na porta da loja: "loja" (a matriz) ou "terrenoNN" (a filial onde o jogador está).
## A loja nunca sai da origem: quem anda e gira é a cidade inteira.
static var origem := "loja"

const SO_DE_PERTO := ["banco_praca"]  # não existe nos níveis leves: some sozinho, pelo tamanho
const RIGOR := 0.35  # o erro que o simplificador conta (posição + normal) é bem maior que o que se vê na casa
const CELULA := 50.0  # metros: tamanho da célula das casas e árvores
const FOLGA := 6.0  # metros: histerese das trocas (andar pra lá e pra cá não fica piscando)

var perto := 240.0  # metros: ver definir_perto
var marcadores: Dictionary = {}  # nome -> {"pos": Vector3, "giro": float, "extras": Dictionary}
var instancias := 0  # quantas casas/árvores/peças o MultiMesh montou (pro teste e pra medir)
static var _malhas: Dictionary = {}  # caminho do .glb -> Mesh (mesclada, uma vez por jogo)

var _miudos: Array = []  # [nó, tamanho] do que só existe de perto e some pelo tamanho (banco, placa, floreira)
var _inteiras: Array[GeometryInstance3D] = []
var _celulas: Array[GeometryInstance3D] = []  # leve por célula
var _pedacos: Array[GeometryInstance3D] = []  # leve por pedaço
var _lojas: Array = []  # [inteira, média, raio] das lojas sempre carregadas
var _contatos: Array[GeometryInstance3D] = []  # sombra no pé das paredes, por pedaço
var _mat_chao: ShaderMaterial
var _portal := PortalCidade.new()
var mobiliario := MobiliarioCidade.new()  # placas de rua, floreiras, lixeiras e hidrantes
var _teto_do_vao: Node = null  # o teto muda quando a escada muda: hora de refazer os vãos
var _lote_do_vao := Rect2()


static func disponivel() -> bool:
	return ResourceLoader.exists(CHAO) and ResourceLoader.exists(NIVEIS) and ResourceLoader.exists(ATLAS) and FileAccess.file_exists(DADOS) \
		and FileAccess.file_exists(COLISORES) and ResourceLoader.exists(COLISAO_CHAO)


func montar() -> void:
	name = "Cidade"
	perto = _alcance()
	Graficos.mudou.connect(_on_graficos)
	Graficos.detalhe_mudou.connect(func(_f: float): definir_perto(_alcance()))
	Graficos.pode_medir = _jogando
	var chao := _por_praias((load(CHAO) as PackedScene).instantiate())
	transform = _encaixe(chao)
	add_child(chao)
	_sem_sombra(chao)
	_chao_solido(chao)
	_tirar_chao_provisorio()
	marcadores = _ler_marcadores(chao, transform)
	var niveis: Resource = load(NIVEIS)
	_montar_chao(chao, niveis)
	Praia.casar(transform.affine_inverse())
	await _respiro(0.55)
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
	if ResourceLoader.exists(LOJAS):
		var lojas: Node3D = (load(LOJAS) as PackedScene).instantiate()
		add_child(lojas)
		_sem_sombra(lojas)
		var predios := lojas.find_children("*", "MeshInstance3D", true, false)
		var alturas := {}  # a altura certa vem do JSON (medida contra o chão), não do .glb
		for it: Dictionary in dados.get("lojas", []):
			alturas[str(it["nome"])] = float(it["z"])
		var corpo := StaticBody3D.new()
		for mi: MeshInstance3D in predios:
			if no_lote(transform * _pos_no_glb(mi, lojas)):  # na filial, o prédio da matriz aparece no lugar dele
				mi.visible = false  # a do jogador: a de verdade é a nossa
				continue
			mi.position.y = alturas.get(str(mi.name), mi.position.y)
			_solidos(corpo, mi.transform, str(mi.name))
			_montar_loja(mi, niveis)
		lojas.add_child(corpo)
	await _respiro(0.6)
	await _montar_pedacos(dados, niveis.get_meta("leve"), niveis.get_meta("contato", {}))
	await _respiro(0.87)
	mobiliario.montar(self)
	definir_perto(perto)
	if not RenderingServer.frame_pre_draw.is_connected(_antes_de_desenhar):
		RenderingServer.frame_pre_draw.connect(_antes_de_desenhar)


func _respiro(f: float) -> void:
	var loja := get_parent() as Loja
	if loja != null:
		await loja.respiro(f)


## Os modelos das casas e árvores, pra ler antes de montar.
static func arquivos() -> Array:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
	var r := []
	for c: String in (d.get("modelos", {}) as Dictionary).values():
		if not _malhas.has(c):
			var pronto := ModelosProntos.arquivo(c + "#cidade")
			r.append(pronto if pronto != "" else c)
	return r


## O tempo de quadro de agora conta pro detalhe adaptativo? (tela aberta e modo obra desenham outra coisa)
func _jogando() -> bool:
	var loja := get_parent() as Loja
	return loja != null and loja.jogador != null and not loja.jogador.bloqueado and loja.modo_obra == null


func _exit_tree() -> void:
	if Graficos.pode_medir == _jogando:
		Graficos.pode_medir = Callable()
	if RenderingServer.frame_pre_draw.is_connected(_antes_de_desenhar):
		RenderingServer.frame_pre_draw.disconnect(_antes_de_desenhar)


## Distâncias das trocas de nível (do centro da célula ou do pedaço). `m` = o mais longe que um pedaço
## ainda aparece célula por célula. Muda com a qualidade gráfica.
func definir_perto(m: float) -> void:
	perto = m
	var inteiro := Graficos.distancia_cidade("cidade_detalhe") * 0.68  # a casa mais perto da troca fica uns 35 m antes
	for g in _inteiras:
		_faixa(g, 0.0, 0.0 if g.has_meta("com_leve") else inteiro)
	for g in _celulas:
		_faixa(g, inteiro, 0.0)
	for mi in _miudos:
		_some_com_a_distancia(mi[0], minf(mi[1] * Graficos.distancia_cidade("cidade_miudo"), inteiro))
	for l in _lojas:
		_faixa(l[0], 0.0, inteiro + l[2])
		_faixa(l[1], inteiro + l[2], 0.0)
	var pedaco := minf(perto, inteiro + 150.0)  # daí em diante nenhuma célula do pedaço estaria inteira mesmo
	for g in _pedacos:
		_faixa(g, pedaco, 0.0)
	for g in _contatos:
		_faixa(g, 0.0, pedaco)  # mais longe que isso a faixa some no tamanho do pixel


static func _faixa(g: GeometryInstance3D, de: float, ate: float) -> void:
	g.visibility_range_begin = de
	g.visibility_range_begin_margin = FOLGA if de > 0.0 else 0.0
	g.visibility_range_end = ate
	g.visibility_range_end_margin = FOLGA if ate > 0.0 else 0.0


## Miudeza: some a uma distância proporcional ao tamanho. O último quinto do caminho é um pontilhado
## (distance_fade por pixel: funciona no renderizador Compatibility; o fade do visibility_range, não).
func _some_com_a_distancia(g: GeometryInstance3D, ate: float) -> void:
	_faixa(g, 0.0, ate + g.get_aabb().size.length() / 2.0)
	var mat := g.material_override as BaseMaterial3D
	if mat != null:
		mat.distance_fade_max_distance = ate * 0.8
		mat.distance_fade_min_distance = ate


## Registra um nó como miudeza de `tamanho` metros. O material é duplicado: a distância é só dele.
func miudeza(g: GeometryInstance3D, mat: Material, tamanho: float) -> void:
	var m := mat.duplicate() as BaseMaterial3D
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_miudos.append([g, tamanho])


## Peça avulsa (sem pedaço): também só aparece de dentro da loja pelo vão da porta.
func no_portal(g: GeometryInstance3D) -> void:
	_portal.abrir(g.global_transform * g.get_aabb(), [g])


func _on_graficos(_q: String) -> void:
	definir_perto(_alcance())


func _alcance() -> float:
	return minf(float(Dados.cfg("cidade", {}).get("perto", 240.0)) * maxf(1.0, float(Graficos.perfil()["cidade_perto"]) / 420.0), Graficos.distancia_cidade("cidade_perto"))


# --- O que a câmera de dentro da loja vê da cidade ------------------------------------------

## Logo antes de cada quadro (a câmera já parou de andar, e vale com o jogo pausado também).
func _antes_de_desenhar() -> void:
	var loja := get_parent() as Loja
	if loja == null or not is_inside_tree() or loja.ceu == null:
		return
	var cam := get_viewport().get_camera_3d()
	atualizar_visao(cam, loja.ceu.area_dentro)
	_sem_recheio(loja, cam, loja.ceu.area_dentro)


const RECHEIO := 1 << 19  # camada de render 20: os móveis de dentro da loja, vistos de longe
const LONGE_DA_LOJA := 40.0  # metros
const LADO_CEGO := 8.0
var _longe_da_loja := false


## Na rua, longe da loja, ninguém vê o fogão pela porta de 2 m: a câmera deixa de desenhar os móveis de dentro
## (eram mais de 100 draw calls em qualquer ponto da cidade que olhasse pra cá). De perto, tudo volta.
func _sem_recheio(loja: Loja, cam: Camera3D, lote: Rect2) -> void:
	if cam == null:
		return
	var p := Vector2(cam.global_position.x, cam.global_position.z)
	var d := p.distance_to(p.clamp(lote.position, lote.end))
	# de lado e por trás não há janela: basta sair de perto; de cima (teto escondido) mostra sempre
	var longe := lote.has_area() and loja.teto != null and loja.teto.visible and loja.modo_obra == null \
			and d > (LONGE_DA_LOJA if p.y > lote.end.y - 1.0 else LADO_CEGO)
	if longe and not _longe_da_loja:
		for o: ObjetoLoja in loja.pecas:
			if is_instance_valid(o) and not o.id_peca in Loja.CASCA and lote.grow(-0.2).has_point(Vector2(o.global_position.x, o.global_position.z)):
				for g: GeometryInstance3D in o.find_children("*", "GeometryInstance3D", true, false):
					if g.layers == 1:
						g.layers = RECHEIO
	_longe_da_loja = longe
	if bool(cam.cull_mask & RECHEIO) == longe:
		cam.cull_mask = cam.cull_mask & ~RECHEIO if longe else cam.cull_mask | RECHEIO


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
		for e: ObjetoLoja in loja.passagens(1):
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
			if mi.name == "mar":
				Praia.vestir_mar(mi)
			_portal.abrir(mi.global_transform * mi.get_aabb(), [mi])
	var mat := _material_do_chao()
	for m: Mesh in niveis.get_meta("chao"):
		var mi := MeshInstance3D.new()
		mi.name = "ChaoArea"
		mi.mesh = m
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		Praia.vestir_chao(mi, mat)
		_portal.abrir(global_transform * m.get_aabb(), [mi])


func _material_do_chao() -> ShaderMaterial:
	if _mat_chao == null:
		_mat_chao = ShaderMaterial.new()
		_mat_chao.shader = load("res://src/loja/chao.gdshader")
		_mat_chao.set_shader_parameter("detalhe", load(Materia.DETALHE))
		var ajustar := func(_q := "") -> void: _mat_chao.set_shader_parameter("quanto", float(Materia.nivel() > 0))
		ajustar.call()
		Graficos.mudou.connect(ajustar)
		tree_exited.connect(func() -> void:
			if is_queued_for_deletion() and Graficos.mudou.is_connected(ajustar):
				Graficos.mudou.disconnect(ajustar))
	return _mat_chao


## Onde a cidade fica no espaço da loja: o marcador da unidade (`origem`) na nossa porta, de frente pra rua.
static func _encaixe(chao: Node3D) -> Transform3D:
	var xf := _encaixe_em(chao, origem)
	_da_matriz = xf * _encaixe_em(chao, "loja").affine_inverse()
	return xf


static func _encaixe_em(chao: Node3D, marcador: String) -> Transform3D:
	var porta := chao.find_child(marcador, true, false) as Node3D
	var giro := -porta.rotation.y if porta != null else 0.0
	var b := Basis(Vector3.UP, giro)
	return Transform3D(b, (PORTA if marcador == "loja" else PORTA_FILIAL) - b * (porta.position if porta != null else Vector3.ZERO))


static var _da_matriz := Transform3D()


## Leva um lugar medido a partir da matriz (o prédio do Bigode, o meio do mapa) pro espaço da unidade de agora.
static func da_matriz() -> Transform3D:
	return _da_matriz


## Muda a unidade que fica na origem. Vale pra próxima cidade montada.
static func definir_origem(marcador: String) -> void:
	if marcador == origem:
		return
	origem = marcador
	_marcadores_lidos = {}
	_da_matriz = Transform3D()


static func _ler_marcadores(chao: Node3D, xf: Transform3D) -> Dictionary:
	var r := {}
	var giro := xf.basis.get_euler().y
	for no in chao.find_children("*", "Node3D", true, false):
		if no is MeshInstance3D:
			continue
		r[str(no.name)] = {"pos": xf * _pos_no_glb(no as Node3D, chao), "giro": (no as Node3D).rotation.y + giro,
			"extras": no.get_meta("extras", {})}
	return r


## Pontos de praia (data/quiosque.json → imperio.praias): o chão do Duet não traz marcador deles.
static func _por_praias(chao: Node3D) -> Node3D:
	var praias: Dictionary = Dados.imperio.get("praias", {})
	for id: String in praias:
		var no := Node3D.new()
		no.name = id
		var p: Array = praias[id]["pos"]
		no.position = Vector3(p[0], p[1], p[2])
		no.rotation.y = float(praias[id]["giro"])
		no.set_meta("extras", {"bairro": "praia", "area_m2": praias[id]["area"], "largura_m": praias[id]["largura"], "fundo_m": praias[id]["fundo"]})
		chao.add_child(no)
	return chao


static var _marcadores_lidos: Dictionary = {}


## Os marcadores sem montar a cidade (o delivery usa mesmo com a cidade desligada). {} sem os modelos.
static func marcadores_sem_montar() -> Dictionary:
	if _marcadores_lidos.is_empty() and ResourceLoader.exists(CHAO):
		var chao := _por_praias((load(CHAO) as PackedScene).instantiate())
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


## O chão sólido inteiro, pronto: a malha do chão com o meio-fio em rampa (a cápsula do jogador não sobe quina).
func _chao_solido(chao: Node3D) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "ChaoSolido"
	var cs := CollisionShape3D.new()
	cs.shape = load(COLISAO_CHAO)
	corpo.add_child(cs)
	chao.add_child(corpo)


## Sem a cidade, a loja anda em cima de um plano (-0,2) e de um asfalto dela (-0,1), que ficam acima do asfalto
## desenhado: o jogador e a moto passavam flutuando 14 a 24 cm. Com a cidade sólida, o chão é o dela.
func _tirar_chao_provisorio() -> void:
	var loja := get_parent() as Loja
	if loja == null:
		return
	var plano := loja.get_node_or_null("ChaoMundo") as Node3D
	if plano != null:
		plano.position.y = FUNDO
	for r in loja.rua:
		(r as CollisionObject3D).collision_layer &= ~1
	(loja.rua[0] as Node3D).visible = false  # o asfalto da cidade passa ali: o da loja era uma faixa de outra cor por cima


static var _medidas: Dictionary = {}  # COLISORES lido, uma vez por jogo
static var _formas: Dictionary = {}  # "modelo@escala" -> [[forma, lugar no modelo], ...], dividido por todas as cópias


## Põe no `corpo` as formas do modelo `tipo` (só o que barra alguém em pé: parede, muro, tronco; não o beiral,
## a copa nem o degrau). As formas são as mesmas pra todas as cópias; sem um nó por forma, monta rápido.
const LOTE_VAZIO := "terreno_vende"
var _lotes := {}  # terrenoNN -> onde estão o desenho e as formas da cerca com o cartaz


## A cerca com o cartaz VENDE-SE de um terreno. Some quando o jogador constrói nele (TerrenosCidade).
func mostrar_lote_vazio(id: String, sim: bool) -> void:
	var l: Dictionary = _lotes.get(id, {})
	if not l.has("mm"):
		return
	(l["mm"] as MultiMesh).set_instance_transform(int(l["i"]), l["xf"] if sim else (l["xf"] as Transform3D).scaled_local(Vector3.ONE * 0.0001))
	for d in l["donos"]:
		(l["corpo"] as StaticBody3D).shape_owner_set_disabled(d, not sim)


static func _solidos(corpo: StaticBody3D, xf: Transform3D, tipo: String) -> void:
	var lugar := xf.orthonormalized()
	for f in formas_de(tipo, xf.basis.x.length()):
		var dono := corpo.create_shape_owner(corpo)
		corpo.shape_owner_set_transform(dono, lugar * (f[1] as Transform3D))
		corpo.shape_owner_add_shape(dono, f[0])


static func medidas(tipo: String) -> Array:
	if _medidas.is_empty():
		_medidas = JSON.parse_string(FileAccess.get_file_as_string(COLISORES))
	return _medidas.get(tipo, [])


static func formas_de(tipo: String, escala := 1.0) -> Array:
	var chave := "%s@%.2f" % [tipo, escala]
	if _formas.has(chave):
		return _formas[chave]
	var r := []
	for m: Array in medidas(tipo):
		var forma: Shape3D
		var y0 := float(m[m.size() - 2]) * escala
		var y1 := float(m[m.size() - 1]) * escala
		var c := Vector3(0, (y0 + y1) / 2.0, 0)
		match str(m[0]):
			"b":  # caixa: x0, z0, x1, z1
				forma = BoxShape3D.new()
				forma.size = Vector3((m[3] - m[1]) * escala, y1 - y0, (m[4] - m[2]) * escala)
				c += Vector3(m[1] + m[3], 0, m[2] + m[4]) * escala / 2.0
			"c":  # cilindro: x, z, raio
				forma = CylinderShape3D.new()
				forma.height = y1 - y0
				forma.radius = m[3] * escala
				c += Vector3(m[1], 0, m[2]) * escala
			"p":  # prisma: contorno [x, z]
				var pts := PackedVector3Array()
				for p: Array in m[1]:
					pts.append(Vector3(p[0] * escala, y0 - c.y, p[1] * escala))
					pts.append(Vector3(p[0] * escala, y1 - c.y, p[1] * escala))
				forma = ConvexPolygonShape3D.new()
				forma.points = pts
		r.append([forma, Transform3D(Basis(), c)])
	_formas[chave] = r
	return r


static func no_lote(p: Vector3) -> bool:
	return (LIVRE if origem == "loja" else LIVRE_FILIAL).has_point(Vector2(p.x, p.z))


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
	# as cadeiras do modelo guarda_sol saíram de costas pro mar: meia-volta no conjunto (cenário, colisor e quem senta)
	var giro := float(it.get("rot", 0.0)) + (PI if str(it.get("tipo", it.get("nome", ""))) == "guarda_sol" else 0.0)
	return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * float(it.get("escala", 1.0))),
		Vector3(float(it["x"]), float(it["z"]), -float(it["y"])))


## Qual célula de CELULA m do pedaço.
static func celula(pos: Vector3, centro: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x - centro.x) / CELULA), floori((pos.z - centro.z) / CELULA))


func _montar_pedacos(dados: Dictionary, leves: Dictionary, contatos: Dictionary) -> void:
	var modelos: Dictionary = dados.get("modelos", {})
	var pedacos: Dictionary = dados.get("pedacos", {})
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(ATLAS)
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var longe := Node3D.new()
	longe.name = "Longe"
	add_child(longe)
	if contatos.has("lojas"):
		var das_lojas := _leve("ContatoLojas", contatos["lojas"], _material_do_chao(), AABB())
		add_child(das_lojas)
		_portal.abrir(global_transform * (contatos["lojas"] as Mesh).get_aabb(), [das_lojas])
	var feitos := 0
	for id_pedaco in pedacos:
		feitos += 1
		await _respiro(0.6 + 0.27 * feitos / pedacos.size())
		var pedaco: Dictionary = pedacos[id_pedaco]
		var centro := centro_do_pedaco(pedaco)
		var no_pedaco := Node3D.new()
		no_pedaco.name = str(id_pedaco)
		add_child(no_pedaco)
		var corpo := StaticBody3D.new()  # casas, muros e troncos sólidos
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
			var antes := corpo.get_shape_owners().size()
			_solidos(corpo, xf, tipo)
			instancias += 1
			var k := celula(xf.origin, centro)
			if tipo == LOTE_VAZIO:
				_lotes[str(it["nome"]).trim_prefix("lote_")] = {"xf": xf, "corpo": corpo, "donos": Array(corpo.get_shape_owners()).slice(antes),
					"i": (celulas.get_or_add(k, {}).get_or_add(tipo, []) as Array).size()}
			(celulas.get_or_add(k, {}).get_or_add(tipo, []) as Array).append(xf)
			caixas[k] = xf * aabb if not caixas.has(k) else (caixas[k] as AABB).merge(xf * aabb)
			caixa_pedaco = xf * aabb if caixa_pedaco.size == Vector3.ZERO else caixa_pedaco.merge(xf * aabb)
		no_pedaco.add_child(corpo)  # já com as formas: entra na física uma vez só
		# todos os nós de uma célula usam a mesma caixa: a distância da troca é a mesma pra eles
		var do_pedaco: Dictionary = leves.get(id_pedaco, {})
		var tudo := _leve(str(id_pedaco) + "_longe", do_pedaco.get("tudo"), mat, caixa_pedaco)
		if tudo != null:
			longe.add_child(tudo)
			_pedacos.append(tudo)
		var do_portal: Array = [tudo] if tudo != null else []
		var contato := _leve("Contato", contatos.get(id_pedaco), _material_do_chao(), caixa_pedaco)
		if contato != null:
			no_pedaco.add_child(contato)
			_contatos.append(contato)
			do_portal.append(contato)
		var no_portal := _portal.abrir(global_transform * caixa_pedaco, do_portal)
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
				if tipo == LOTE_VAZIO:
					for l: Dictionary in _lotes.values():
						if (celulas[k][tipo] as Array).has(l["xf"]):
							l["mm"] = mmi.multimesh
				if tipo in SO_DE_PERTO:
					no_pedaco.add_child(mmi)
					nos.append(mmi)
					miudeza(mmi, mmi.multimesh.mesh.surface_get_material(0), mmi.multimesh.mesh.get_aabb().size.length())
					continue
				mmi.custom_aabb = caixas[k]
				if str(tipo) in FOLHAGEM:
					mmi.material_override = _material_da_folhagem(mmi.multimesh.mesh.surface_get_material(0))
				no_pedaco.add_child(mmi)
				_inteiras.append(mmi)
				nos.append(mmi)
				if leve != null:
					mmi.set_meta("com_leve", true)
					mmi.visibility_parent = mmi.get_path_to(leve)
			_portal.abrir(global_transform * (caixas[k] as AABB), nos)
		_portal.fechar(no_portal)


const FOLHAGEM := ["arvore", "palmeira"]
static var _folhagens := {}


static func _material_da_folhagem(m: Material) -> Material:
	if Materia.nivel() == 0 or not m is BaseMaterial3D or (m as BaseMaterial3D).albedo_texture == null:
		return m
	if not _folhagens.has(m):
		var s := ShaderMaterial.new()
		s.shader = load("res://src/loja/folhagem.gdshader")
		s.set_shader_parameter("atlas", (m as BaseMaterial3D).albedo_texture)
		s.set_shader_parameter("detalhe", load(Materia.DETALHE))
		s.set_shader_parameter("vento", 0.0 if Acesso.calma else 1.0)
		_folhagens[m] = s
	return _folhagens[m]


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
		var pronta := ModelosProntos.ler(caminho + "#cidade") as Mesh
		if pronta != null:
			_malhas[caminho] = pronta
			return pronta
		var no := Visuais._instanciar(caminho)
		var mi := no.get_node_or_null("Mesh") as MeshInstance3D if no != null else null
		var tipo := caminho.get_file().get_basename()
		_malhas[caminho] = _com_niveis(_remendada(mi.mesh, tipo), tipo) if mi != null else null
		if no != null:
			no.free()
	return _malhas[caminho]


## Os níveis de detalhe da malha inteira, assados em NIVEIS (os .glb vêm sem): a placa de vídeo recebe menos
## triângulos conforme a casa encolhe na tela, sem nó nem troca visível (erro em pixels: Graficos "lod").
static func _com_niveis(m: Mesh, tipo: String) -> Mesh:
	if _niveis_da_malha.is_empty() and ResourceLoader.exists(NIVEIS):
		_niveis_da_malha = load(NIVEIS).get_meta("lods", {"": {}})
	var n: Dictionary = _niveis_da_malha.get(tipo, {})
	if n.is_empty() or m.get_surface_count() != 1 or (m as ArrayMesh).surface_get_array_len(0) != int(n["vertices"]) or triangulos(m) != int(n["tris"]):
		return m  # sem níveis, ou o modelo mudou e NIVEIS está velho
	var r := ArrayMesh.new()
	var lods := {}
	for erro: float in n["lods"]:
		lods[erro * RIGOR] = n["lods"][erro]
	var arrays := m.surface_get_arrays(0)
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, Visuais._aperto(arrays))
	r.surface_set_material(0, m.surface_get_material(0))
	return r


static var _niveis_da_malha: Dictionary = {}


## Peça solta no ar dentro do modelo: [o que está nesta caixa, quanto desce]. Na casa indiana, os dois vasos
## da entrada boiavam a 60 cm, já fora da plataforma.
const REMENDOS := {"casa_indiana": [AABB(Vector3(-2.4, 0.55, 4.2), Vector3(4.8, 1.4, 0.85)), -0.6]}


static func _remendada(m: Mesh, tipo: String) -> Mesh:
	if not REMENDOS.has(tipo):
		return m
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		if (REMENDOS[tipo][0] as AABB).has_point(v[i]):
			v[i].y += REMENDOS[tipo][1]
	a[Mesh.ARRAY_VERTEX] = v
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	r.surface_set_material(0, m.surface_get_material(0))
	return r


## Marcadores que começam com `prefixo` (endereco, terreno, rival_), em ordem de nome.
func marcadores_com(prefixo: String) -> Array:
	var nomes := marcadores.keys().filter(func(k): return str(k).begins_with(prefixo))
	nomes.sort()
	return nomes.map(func(k): return {"nome": k} .merged(marcadores[k]))
