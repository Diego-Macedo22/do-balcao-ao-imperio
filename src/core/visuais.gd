extends Node
## Acha a arte da Marin pelo id (regra do CONTRATO.md, seção 3).
## Se o arquivo não existe, devolve um placeholder e anota o caminho em `faltando`.

const CAMINHOS := {
	"produto": "res://assets/modelos/produtos/{ramo}/{id}.glb",
	"loja": "res://assets/modelos/loja/{ramo}/{id}.glb",
	"prop": "res://assets/modelos/props/{id}.glb",
	"rua": "res://assets/modelos/rua/{id}.glb",
	"entrega": "res://assets/modelos/entrega/{id}.glb",
	"construcao": "res://assets/modelos/construcao/{id}.glb",
	"decoracao": "res://assets/modelos/decoracao/{id}.glb",
	"cozinha": "res://assets/modelos/cozinha/{id}.glb",
	"ambiente": "res://assets/modelos/ambiente/{id}.glb",
	"kaykit": "res://assets/modelos/kaykit/{id}.gltf",  # KayKit Restaurant Bits (CC0, Kay Lousberg)
	"personagem": "res://assets/personagens/{id}.glb",
	"icone": "res://assets/ui/icones/{id}.svg",
	"sfx": "res://assets/audio/sfx/{id}.wav",
	"musica": "res://assets/audio/musica/{id}.ogg",
}

## Peças que não precisam projetar sombra (cada sombra é mais um draw call no celular).
const SEM_SOMBRA := ["piso", "calcada", "sujeira"]

## Personagens chibi (Kenney) medem ~1,2 m; o mundo foi ajustado para eles com esta escala (~1,4 m).
const ESCALA_PERSONAGEM := 1.15

## Nome do contrato -> nomes aceitos dentro do .glb (o primeiro que existir toca).
## Assim funciona com as animações renomeadas pela Marin ou com os nomes originais do Kenney.
const ANIMACOES := {
	"parado": ["parado", "idle"],
	"andando": ["andando", "walk"],
	"correndo": ["correndo", "sprint"],
	"pegando": ["pegando", "interact-right"],
	"entregando": ["entregando", "interact-right"],
	"segurando": ["segurando", "holding-right"],
	"feliz": ["feliz", "emote-yes"],
	"bravo": ["bravo", "emote-no"],
	"escorregando": ["escorregando", "fall"],
	"esperando_impaciente": ["esperando_impaciente", "emote-no", "idle"],
}
const ANIMACOES_EM_LOOP := ["parado", "andando", "correndo", "segurando", "esperando_impaciente"]

const COR_PLACEHOLDER := Color(0.62, 0.62, 0.64)

## Teste do Diego: comida do KayKit Restaurant Bits (CC0) no lugar da da Marin. Cada id nosso vira o
## equivalente dele, encolhido pra ficar da largura do nosso modelo (as regras não mudam nada).
## Liga/desliga na pausa; "comida_kaykit" no config.json é o padrão.
const COMIDA_KAYKIT := {
	"pao": "food_ingredient_bun", "pao_baixo": "food_ingredient_bun_bottom", "pao_cima": "food_ingredient_bun_top",
	"carne": "food_ingredient_burger_uncooked", "carne_pronta": "food_ingredient_burger_cooked",
	"carne_queimada": "food_ingredient_burger_trash",
	"queijo": "food_ingredient_cheese_slice", "alface": "food_ingredient_lettuce_slice",
	"alface_inteira": "food_ingredient_lettuce",
	"tomate": "food_ingredient_tomato", "tomate_fatia": "food_ingredient_tomato_slice",
	"batata": "food_ingredient_potato",  # (palitos: o "chopped" dele é batata em cubos, fica o nosso)
	"cebola": "food_ingredient_onion", "cebola_fatia": "food_ingredient_onion_rings",
	"ketchup": "ketchup", "mostarda": "mustard",  # (presunto: o ham deles é um pernil; fica a fatia da Marin)
}
## Com que modelo nosso comparar o tamanho (a carne pronta/queimada mede como a crua).
const REFERENCIA_KAYKIT := {"carne_pronta": "carne", "carne_queimada": "carne", "alface_inteira": "alface"}
## Largura fixa (m) de quem vai na pilha do lanche: tudo um pouco mais largo que o pão (32 cm), em
## degraus, pra cada camada aparecer na borda — senão a cúpula do pão tampa tomate e cebola.
const LARGURA_KAYKIT := {"queijo": 0.37, "alface": 0.38, "tomate_fatia": 0.34, "cebola_fatia": 0.34}

var comida_kaykit := false
var _escalas_kaykit: Dictionary = {}  # id -> escala

var faltando: Dictionary = {}  # caminho -> categoria
var _materiais: Dictionary = {}  # Color -> material (reaproveitar = menos draw calls)
var _mesclados: Dictionary = {}  # caminho -> {"mesh": ArrayMesh, "pontos": [[nome, Transform3D]]}
var _material_paleta: StandardMaterial3D = null
var _sons: Array[AudioStreamPlayer] = []


func _ready() -> void:
	comida_kaykit = bool(Dados.cfg("comida_kaykit", false))
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sons.append(p)


func caminho(categoria: String, id: String, ramo: String = "") -> String:
	return str(CAMINHOS[categoria]).format({"id": id, "ramo": ramo})


func existe(categoria: String, id: String, ramo: String = "") -> bool:
	var c := caminho(categoria, id, ramo)
	if ResourceLoader.exists(c):
		return true
	_marcar_faltando(c, categoria)
	return false


## Modelo 3D com pivô no centro da base. `opcoes`: forma ("caixa", "cilindro", "capsula"), cor, rotulo.
func modelo(categoria: String, id: String, ramo: String, tamanho: Vector3, opcoes: Dictionary = {}) -> Node3D:
	if categoria == "produto" and comida_kaykit and COMIDA_KAYKIT.has(id):
		var kk := _comida_kaykit(id, ramo, opcoes.get("cru", false))
		if kk != null:
			return kk
	var c := caminho(categoria, id, ramo)
	if ResourceLoader.exists(c):
		# "cru": sem mesclar, quando o código mexe em partes do modelo (tampa, lados da carne)
		var no: Node3D = (load(c) as PackedScene).instantiate() if opcoes.get("cru", false) else _instanciar(c)
		if no != null:
			no.name = "Visual"
			if categoria == "personagem":
				# Blender exporta a frente em +Z; no Godot "pra frente" é -Z (look_at, atan2 dos clientes).
				no.rotation.y = PI
				no.scale = Vector3.ONE * ESCALA_PERSONAGEM
				animar(no, "parado")
			if categoria == "produto" or id in SEM_SOMBRA:
				for g in no.find_children("*", "GeometryInstance3D", true, false):
					(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return no
	_marcar_faltando(c, categoria)
	return placeholder(tamanho, opcoes)


func _comida_kaykit(id: String, ramo: String, cru: bool) -> Node3D:
	var c := caminho("kaykit", str(COMIDA_KAYKIT[id]))
	if not ResourceLoader.exists(c):
		return null
	var dentro: Node3D = (load(c) as PackedScene).instantiate() if cru else _instanciar(c)
	if dentro == null:
		return null
	if not _escalas_kaykit.has(id):
		var ref_id: String = REFERENCIA_KAYKIT.get(id, id)
		var ref_c := caminho("produto", ref_id, ramo)
		var escala := 0.12
		if LARGURA_KAYKIT.has(id):
			var b0 := Vitrine.caixa_de(dentro)
			escala = float(LARGURA_KAYKIT[id]) / maxf(maxf(b0.size.x, b0.size.z), 0.001)
		elif ResourceLoader.exists(ref_c):
			var ref := _instanciar(ref_c)
			var a := Vitrine.caixa_de(ref)
			var b := Vitrine.caixa_de(dentro)
			escala = maxf(a.size.x, a.size.z) / maxf(maxf(b.size.x, b.size.z), 0.001)
			ref.free()
		_escalas_kaykit[id] = escala
	dentro.scale = Vector3.ONE * float(_escalas_kaykit[id])
	var raiz := Node3D.new()
	raiz.name = "Visual"
	raiz.add_child(dentro)
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


## Carne num ponto ("cru", "" = pronta, "queimado"): com a comida do KayKit é o modelo daquele ponto;
## com a da Marin, a carne pintada da cor do ponto.
func carne(ponto: String, tamanho: Vector3, cor_crua: Color, cor_pronta: Color, cor_queimada: Color) -> Node3D:
	if comida_kaykit:
		var id := "carne" if ponto == "cru" else ("carne_queimada" if ponto == "queimado" else "carne_pronta")
		var kk := _comida_kaykit(id, Jogo.ramo, false)
		if kk != null:
			return kk
	var cor := cor_crua if ponto == "cru" else (cor_queimada if ponto == "queimado" else cor_pronta)
	var no := modelo("produto", "carne", Jogo.ramo, tamanho, {"forma": "cilindro", "cor": cor})
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = material(cor)
	return no


## Cobre `tamanho` repetindo uma peça da Marin (parede de 1 m, ladrilho de piso de 0,5 m): parede ao
## longo do lado comprido, esticada até a altura; piso em grade, com o topo no topo da caixa. Ajusta
## o passo pra fechar a medida certinha. MultiMesh: centenas de ladrilhos custam um draw por malha.
## null se o modelo não existe (aí quem chamou usa o modelo/placeholder de sempre).
func ladrilhar(categoria: String, id: String, tamanho: Vector3) -> Node3D:
	var c := caminho(categoria, id)
	if not ResourceLoader.exists(c):
		_marcar_faltando(c, categoria)
		return null
	var base := _instanciar(c)
	if base == null:
		return null
	var malhas: Array = []  # [Mesh, Transform3D relativo à base]
	var caixa := AABB()
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var xf := _transform_ate(mi, base)
		var b := xf * m.get_aabb()
		caixa = b if malhas.is_empty() else caixa.merge(b)
		malhas.append([m, xf, (mi as MeshInstance3D).material_override])
	base.free()
	if malhas.is_empty() or caixa.size.x <= 0.0:
		return null
	var pecas: Array[Transform3D] = []
	var centro := caixa.get_center()
	if tamanho.y > 1.0:
		# parede: fileira de módulos no lado comprido
		var ao_longo_z := tamanho.z > tamanho.x
		var comprimento := tamanho.z if ao_longo_z else tamanho.x
		var n := maxi(1, roundi(comprimento / caixa.size.x))
		var sx := comprimento / (n * caixa.size.x)
		var sy := tamanho.y / caixa.size.y
		var giro := Basis(Vector3.UP, PI / 2.0) if ao_longo_z else Basis()
		var escala := Basis.from_scale(Vector3(sx, sy, 1.0))
		for i in n:
			var x := -comprimento / 2.0 + (i + 0.5) * caixa.size.x * sx
			var origem := Vector3(x - centro.x * sx, -caixa.position.y * sy, -centro.z)
			pecas.append(Transform3D(giro, Vector3.ZERO) * Transform3D(escala, origem))
	else:
		# piso: grade, topo rente ao topo da caixa
		var nx := maxi(1, roundi(tamanho.x / caixa.size.x))
		var nz := maxi(1, roundi(tamanho.z / caixa.size.z))
		var sx := tamanho.x / (nx * caixa.size.x)
		var sz := tamanho.z / (nz * caixa.size.z)
		var escala := Basis.from_scale(Vector3(sx, 1.0, sz))
		for ix in nx:
			for iz in nz:
				var x := -tamanho.x / 2.0 + (ix + 0.5) * caixa.size.x * sx
				var z := -tamanho.z / 2.0 + (iz + 0.5) * caixa.size.z * sz
				pecas.append(Transform3D(escala, Vector3(x - centro.x * sx, tamanho.y - caixa.end.y, z - centro.z * sz)))
	var raiz := Node3D.new()
	raiz.name = "Visual"
	for dados in malhas:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = dados[0]
		mm.instance_count = pecas.size()
		for i in pecas.size():
			mm.set_instance_transform(i, pecas[i] * (dados[1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if dados[2] != null:
			mmi.material_override = dados[2]
		if tamanho.y <= 1.0:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mmi)
	return raiz


func placeholder(tamanho: Vector3, opcoes: Dictionary = {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Placeholder"
	var mi := MeshInstance3D.new()
	match str(opcoes.get("forma", "caixa")):
		"cilindro":
			var m := CylinderMesh.new()
			m.top_radius = tamanho.x / 2.0
			m.bottom_radius = tamanho.x / 2.0
			m.height = tamanho.y
			m.radial_segments = 14
			m.rings = 1
			mi.mesh = m
		"capsula":
			var m := CapsuleMesh.new()
			m.radius = tamanho.x / 2.0
			m.height = tamanho.y
			m.radial_segments = 12
			m.rings = 4
			mi.mesh = m
		_:
			var m := BoxMesh.new()
			m.size = tamanho
			mi.mesh = m
	mi.position.y = tamanho.y / 2.0
	mi.material_override = material(opcoes.get("cor", COR_PLACEHOLDER))
	raiz.add_child(mi)
	if opcoes.has("rotulo"):
		var rotulo := Label3D.new()
		rotulo.text = str(opcoes["rotulo"])
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.pixel_size = 0.004
		rotulo.font_size = 40
		rotulo.outline_size = 10
		rotulo.position.y = tamanho.y + 0.25
		raiz.add_child(rotulo)
	return raiz


func material(cor: Color) -> StandardMaterial3D:
	if not _materiais.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.9
		_materiais[cor] = m
	return _materiais[cor]


## Modelos parados (sem esqueleto/animação) viram UM mesh por material: o .glb da Marin vem
## com várias peças separadas, e cada peça seria um draw call no celular. Os Empties continuam
## como Node3D com o mesmo nome, pra `ponto()` achar. O resultado fica em cache por caminho.
func _instanciar(c: String) -> Node3D:
	var cena = load(c)
	if not cena is PackedScene:
		return null
	if not _mesclados.has(c):
		var original: Node3D = cena.instantiate()
		if not original.find_children("*", "Skeleton3D", true, false).is_empty() \
				or not original.find_children("*", "AnimationPlayer", true, false).is_empty():
			original.free()
			_mesclados[c] = null
		else:
			_mesclados[c] = _mesclar(original)
			original.free()
	var dados = _mesclados[c]
	if dados == null:
		return cena.instantiate()
	var raiz := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = dados["mesh"]
	raiz.add_child(mi)
	for p in dados["pontos"]:
		var e := Node3D.new()
		e.name = p[0]
		e.transform = p[1]
		raiz.add_child(e)
	return raiz


func _mesclar(original: Node3D) -> Dictionary:
	var por_material: Dictionary = {}  # Material -> SurfaceTool
	var pontos: Array = []
	for no in original.find_children("*", "Node3D", true, false):
		var xf := _transform_ate(no, original)
		if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
			var mi := no as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(s)
				var origem: Mesh = mi.mesh
				var indice := s
				if _vidro(mat):
					mat = _material_vidro(mat)
				elif _cor_chapada(mat):
					# a cor do material vira cor de vértice: todas as peças dividem um material só
					origem = _com_cor_de_vertice(mi.mesh, s, mat as StandardMaterial3D)
					indice = 0
					mat = _material_paleta_unico()
				else:
					mat = _material_unico(mat)
				if not por_material.has(mat):
					por_material[mat] = SurfaceTool.new()
				(por_material[mat] as SurfaceTool).append_from(origem, indice, xf)
		elif no.get_class() == "Node3D":
			pontos.append([str(no.name), xf])
	var mesh := ArrayMesh.new()
	for mat in por_material:
		var st: SurfaceTool = por_material[mat]
		st.set_material(mat)
		st.commit(mesh)
	return {"mesh": mesh, "pontos": pontos}


## Material de cor lisa (sem textura, opaco): dá pra trocar por cor de vértice sem mudar o visual.
func _cor_chapada(mat: Material) -> bool:
	if not mat is StandardMaterial3D:
		return false
	var m := mat as StandardMaterial3D
	return m.albedo_texture == null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
		and m.emission_enabled == false


## Para modelos instanciados crus (sem mesclar, ex.: o caminhão com rodas que giram):
## aplica a convenção do vidro em cada superfície.
func aplicar_vidros(raiz: Node) -> void:
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			if _vidro(mat):
				(mi as MeshInstance3D).set_surface_override_material(i, _material_vidro(mat))


## Convenção com a Marin: material com "vitrine" no nome ou começando com "vidro" fica transparente.
func _vidro(mat: Material) -> bool:
	if mat == null:
		return false
	var n := mat.resource_name.to_lower()
	return n.contains("vitrine") or n.begins_with("vidro")


func _material_vidro(mat: Material) -> Material:
	var chave := "vidro:" + mat.resource_name
	if not _materiais.has(chave):
		var m := StandardMaterial3D.new()
		var cor: Color = (mat as StandardMaterial3D).albedo_color if mat is StandardMaterial3D else Color("#C0E9F5")
		cor.a = 0.3
		m.albedo_color = cor
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.metallic_specular = 0.8
		_materiais[chave] = m
	return _materiais[chave]


func _material_paleta_unico() -> StandardMaterial3D:
	if _material_paleta == null:
		_material_paleta = StandardMaterial3D.new()
		_material_paleta.vertex_color_use_as_albedo = true
		_material_paleta.roughness = 0.72
	return _material_paleta


## Cópia da superfície só com posição, normal e cor (a cor do material, ou ela × a cor de vértice que já houver).
func _com_cor_de_vertice(mesh: Mesh, s: int, mat: StandardMaterial3D) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(s)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cor := mat.albedo_color.srgb_to_linear()  # cor de vértice é linear (vertex_color_is_srgb = false)
	var cores := PackedColorArray()
	cores.resize(verts.size())
	var tinha: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var usa_tinha := mat.vertex_color_use_as_albedo and tinha.size() == verts.size()
	for i in verts.size():
		cores[i] = cor * tinha[i] if usa_tinha else cor
	var novo := []
	novo.resize(Mesh.ARRAY_MAX)
	novo[Mesh.ARRAY_VERTEX] = verts
	novo[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
	novo[Mesh.ARRAY_COLOR] = cores
	novo[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, novo)
	return am


func _transform_ate(no: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var atual: Node = no
	while atual != raiz and atual is Node3D:
		xf = (atual as Node3D).transform * xf
		atual = atual.get_parent()
	return xf


## Todos os modelos da Marin usam o mesmo material de cor por vértice ("paleta_vertex"):
## dividimos uma instância só entre eles.
func _material_unico(mat: Material) -> Material:
	if mat is StandardMaterial3D and (mat as StandardMaterial3D).vertex_color_use_as_albedo \
			and mat.resource_name.begins_with("paleta"):
		return _material_paleta_unico()
	return mat


## Toca uma animação pelo nome do contrato. Devolve false se o modelo não tem (placeholder).
## `depois`: animação que entra quando uma não-loop terminar (ex.: "feliz" e volta a "parado").
func animar(modelo: Node, nome: String, depois: String = "") -> bool:
	if modelo == null:
		return false
	var lista := modelo.find_children("*", "AnimationPlayer", true, false)
	if lista.is_empty():
		return false
	var ap: AnimationPlayer = lista[0]
	for candidato in ANIMACOES.get(nome, [nome]):
		if ap.has_animation(candidato):
			var anim := ap.get_animation(candidato)
			anim.loop_mode = Animation.LOOP_LINEAR if nome in ANIMACOES_EM_LOOP else Animation.LOOP_NONE
			if ap.current_animation == candidato and ap.is_playing():
				return true
			ap.play(candidato, 0.15)
			if depois != "" and not nome in ANIMACOES_EM_LOOP:
				var proxima: String = depois
				ap.animation_finished.connect(func(_n):
					if is_instance_valid(modelo):
						animar(modelo, proxima), CONNECT_ONE_SHOT)
			return true
	return false


## Posição global de um Empty nomeado dentro do modelo (CONTRATO.md, seção 4).
## Se a Marin ainda não colocou esse ponto, usa a posição padrão (local ao objeto).
func ponto(objeto: Node3D, nome: String, padrao_local: Vector3) -> Vector3:
	var no := objeto.find_child(nome, true, false)
	if no is Node3D:
		return (no as Node3D).global_position
	return objeto.to_global(padrao_local)


func icone(id: String) -> Texture2D:
	var c := caminho("icone", id)
	if ResourceLoader.exists(c):
		return load(c)
	# ícones novos da Marin, por pasta (ingredientes/ e interface/)
	for pasta in ["ingredientes", "equipamentos", "interface"]:
		var outro := "res://assets/ui/icones/%s/%s.svg" % [pasta, id]
		if ResourceLoader.exists(outro):
			return load(outro)
	_marcar_faltando(c, "icone")
	return null


func tocar(id_som: String, volume_db: float = 0.0) -> void:
	var c := caminho("sfx", id_som)
	if not ResourceLoader.exists(c):
		_marcar_faltando(c, "sfx")
		return
	for p in _sons:
		if not p.playing:
			p.stream = load(c)
			p.volume_db = volume_db
			p.play()
			return


func _marcar_faltando(c: String, categoria: String) -> void:
	if not faltando.has(c):
		faltando[c] = categoria
