extends Node
## Acha a arte da Marin pelo id (regra do CONTRATO.md, seção 3).
## Se o arquivo não existe, devolve um placeholder e anota o caminho em `faltando`.

const CAMINHOS := {
	"oficina": "res://assets/modelos/oficina/{id}.glb",
	"produto": "res://assets/modelos/produtos/{ramo}/{id}.glb",
	"loja": "res://assets/modelos/loja/{ramo}/{id}.glb",
	"prop": "res://assets/modelos/props/{id}.glb",
	"rua": "res://assets/modelos/rua/{id}.glb",
	"entrega": "res://assets/modelos/entrega/{id}.glb",
	"construcao": "res://assets/modelos/construcao/{id}.glb",
	"decoracao": "res://assets/modelos/decoracao/{id}.glb",
	"cozinha": "res://assets/modelos/cozinha/{id}.glb",
	"ambiente": "res://assets/modelos/ambiente/{id}.glb",
	"restaurantes": "res://assets/modelos/restaurantes/{id}.glb",  # do Duet: {id} = "<foto>/<item>"
	"padaria": "res://assets/modelos/padaria/{id}.glb",  # lotes do Duet (escala adulta, "escala" 0,85)
	"pizzaria": "res://assets/modelos/pizzaria/{id}.glb",
	"bar": "res://assets/modelos/bar/{id}.glb",
	"kaykit": "res://assets/modelos/kaykit/{id}.gltf",  # KayKit Restaurant Bits (CC0, Kay Lousberg)
	"personagem": "res://assets/personagens/{id}.glb",
	"personagem_sentado": "res://assets/modelos/personagens/{id}_sentado.glb",  # da Marin: pose sentada + "comendo"
	"cidade": "res://assets/modelos/cidade/{id}.glb",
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
	"sentado": ["sentado", "sit"],
}
const ANIMACOES_EM_LOOP := ["parado", "andando", "correndo", "segurando", "esperando_impaciente", "sentado", "comendo"]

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
var _niveis: Dictionary = {}  # "id da malha@erro" -> malha travada num nível de detalhe
var _sons: Array[AudioStreamPlayer] = []
var _sons_3d: Array[AudioStreamPlayer3D] = []  # sons com lugar (cliente falando, comendo, cadeira)


func _ready() -> void:
	comida_kaykit = bool(Dados.cfg("comida_kaykit", false))
	Som.preparar()
	ThemeDB.fallback_font = Tema.fonte()  # os textos do mundo (balões, etiquetas) falam com a mesma letra da interface
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sons.append(p)
	for i in 12:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 4.0
		p3.max_distance = 22.0
		add_child(p3)
		_sons_3d.append(p3)


func caminho(categoria: String, id: String, ramo: String = "") -> String:
	var c := str(CAMINHOS[categoria]).format({"id": id, "ramo": ramo})
	if ramo != "" and ramo != "lanchonete" and str(CAMINHOS[categoria]).contains("{ramo}") and not ResourceLoader.exists(c):
		for de in ["lanchonete", "comum", "esportes"]:  # caixa, piso, luminária e os móveis de prateleira: o que todo ramo usa
			var comum := str(CAMINHOS[categoria]).format({"id": id, "ramo": de})
			if ResourceLoader.exists(comum):
				return comum
	if categoria == "sfx" and not ResourceLoader.exists(c):
		var lista := Som.variacoes(id)  # .ogg, .mp3 ou só as variações (id_1, id_2...)
		if not lista.is_empty():
			return lista[0]
	return c


func existe(categoria: String, id: String, ramo: String = "") -> bool:
	var c := caminho(categoria, id, ramo)
	if ResourceLoader.exists(c):
		return true
	_marcar_faltando(c, categoria)
	return false


## Ingrediente comprado -> modelo dele inteiro, quando o nome do arquivo não é o do ingrediente. Os da pizza que a
## faquinha pica (calabresa, pimentão, champignon...) já estão em ramos.json ("pizza" -> "inteiro").
const MODELO_INTEIRO := {"arroz": "arroz_monte", "feijao": "feijao_monte", "farofa": "farofa_monte", "salada": "salada_monte",
	"limao": "limao_metade", "cenoura": "cenoura_inteira", "abobora": "abobora_pedaco", "macarrao": "macarrao_punhado",
	"bife": "bife_cru", "tilapia": "tilapia_cru", "asinha": "asinha_cru", "salsicha": "salsicha_cru", "balde": "balde_asinhas_vazio"}


## O ingrediente como ele chega na loja: caixa na mão, estante, tábua e cartão de novidade.
func modelo_ingrediente(ing: String, tamanho: Vector3) -> Node3D:
	if not PratosMundo.ingrediente(ing).is_empty():
		return PratosChef.modelo(ing)
	var inteiro: Array = Dados.ramo(Jogo.ramo).get("pizza", {}).get("inteiro", {}).get(ing, []) if Jogo.eh_da_pizza(ing) else []
	return modelo("produto", inteiro[1] if inteiro.size() == 2 else MODELO_INTEIRO.get(ing, ing), inteiro[0] if inteiro.size() == 2 else Jogo.ramo,
		tamanho, {"forma": "cilindro", "cor": Color(str(Dados.produtos.get(ing, {}).get("cor_placeholder", "#999999")))})


## Modelo 3D com pivô no centro da base. `opcoes`: forma ("caixa", "cilindro", "capsula"), cor, rotulo.
func modelo(categoria: String, id: String, ramo: String, tamanho: Vector3, opcoes: Dictionary = {}) -> Node3D:
	if categoria == "produto" and comida_kaykit and COMIDA_KAYKIT.has(id):
		var kk := _comida_kaykit(id, ramo, opcoes.get("cru", false))
		if kk != null:
			return kk
	var c := caminho(categoria, id, ramo)
	if ResourceLoader.exists(c):
		# "cru": sem mesclar, quando o código mexe em partes do modelo (tampa, lados da carne)
		var esconder: Array = opcoes.get("esconder", [])
		var no: Node3D = _cena(c).instantiate() if opcoes.get("cru", false) else _instanciar(c, esconder)
		if opcoes.get("cru", false):
			_esconder_partes(no, esconder)
			for mi in no.find_children("*", "MeshInstance3D", true, false):
				for s in (mi as MeshInstance3D).mesh.get_surface_count():
					_marcar_srgb((mi as MeshInstance3D).mesh.surface_get_material(s))
		if no != null:
			no.name = "Visual"
			if categoria.begins_with("personagem"):
				Avental.vestir(no, id)
				Acessorios.prender(no)
				# Blender exporta a frente em +Z; no Godot "pra frente" é -Z (look_at, atan2 dos clientes).
				no.rotation.y = PI
				no.scale = Vector3.ONE * ESCALA_PERSONAGEM
				if not opcoes.get("personalizar", false):
					Roupa.vestir(no)
				animar(no, "parado")
			if categoria == "produto" or id in SEM_SOMBRA:
				for g in no.find_children("*", "GeometryInstance3D", true, false):
					(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return no
	if categoria == "produto" and ModelosPraia.tem(id):  # desenhado em código, enquanto não chega o .glb
		return ModelosPraia.peca(id)
	_marcar_faltando(c, categoria)
	return placeholder(tamanho, opcoes)


func _comida_kaykit(id: String, ramo: String, cru: bool) -> Node3D:
	var c := caminho("kaykit", str(COMIDA_KAYKIT[id]))
	if not ResourceLoader.exists(c):
		return null
	var dentro: Node3D = _cena(c).instantiate() if cru else _instanciar(c)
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
		var usada := malha_no_nivel(m, Graficos.erro_ladrilho())
		if tamanho.y <= 1.0:
			usada = _so_faces_de_cima(usada, xf.basis)  # piso: lateral e fundo das tábuas nunca aparecem
		else:
			usada = _uv_de_parede_em_pe(usada)
		malhas.append([usada, xf, (mi as MeshInstance3D).material_override])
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
	if not pecas.is_empty():
		var tudo: AABB = pecas[0] * caixa
		for xf in pecas:
			tudo = tudo.merge(xf * caixa)
		raiz.set_meta("caixa", tudo)  # a medida certa mesmo sem placa de vídeo (o MultiMesh só sabe a dele desenhando)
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
	if tamanho.y <= 1.0:
		# fundo escuro logo abaixo das tábuas: tampa as frestas entre os ladrilhos (senão aparece o céu)
		var fundo := MeshInstance3D.new()
		fundo.name = "FundoFrestas"
		var plano := PlaneMesh.new()
		plano.size = Vector2(tamanho.x, tamanho.z)
		fundo.mesh = plano
		fundo.position.y = tamanho.y - caixa.size.y * 0.5
		fundo.material_override = material(_cor_media(malhas[0][0]).darkened(0.45))
		fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(fundo)
	return raiz


## Cor média dos vértices (ou do material) da primeira superfície: pro fundo das frestas do piso.
func _cor_media(mesh: Mesh) -> Color:
	if mesh.get_surface_count() > 0:
		var cores = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if cores is PackedColorArray and not (cores as PackedColorArray).is_empty():
			var soma := Color(0, 0, 0, 0)
			for c in cores:
				soma += c
			return (soma / float(cores.size())).linear_to_srgb()
		var mat := mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null:
			return mat.albedo_color
	return Color(0.55, 0.38, 0.22)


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
## Tira as partes pelo nome do Blender (o Godot troca "." por "_": "Sphere.001" vira "Sphere_001").
func _esconder_partes(raiz: Node, nomes: Array) -> void:
	for nome in nomes:
		for n in [str(nome), str(nome).replace(".", "_")]:
			var parte := raiz.find_child(n, true, false)
			if parte != null:
				parte.free()
				break


var _cenas := {}  # caminho -> PackedScene


## A cena do modelo, que fica na memória. Só com `load`, o cliente que ia embora levava o modelo junto, e o próximo igual
## lia tudo do disco de novo com o jogo rodando.
func _cena(c: String) -> PackedScene:
	if not _cenas.has(c):
		_cenas[c] = load(c)
	return _cenas[c]


func tem_cena(c: String) -> bool:
	return _cenas.has(c)


## O Aquecedor leu em segundo plano.
func guardar_cena(c: String, cena: PackedScene) -> void:
	if cena != null:
		_cenas[c] = cena


## `esconder`: nomes de partes do .glb que ficam de fora (ex.: a comida de enfeite em cima da mesa).
func _instanciar(c: String, esconder: Array = []) -> Node3D:
	var chave := c if esconder.is_empty() else c + "|" + ",".join(esconder)
	if not _mesclados.has(chave) and esconder.is_empty():
		var pronto := ModelosProntos.modelo(chave)
		if not pronto.is_empty():
			_mesclados[chave] = pronto
	if not _mesclados.has(chave):
		var cena = load(c)
		if not cena is PackedScene:
			return null
		var original: Node3D = cena.instantiate()
		_esconder_partes(original, esconder)
		if not original.find_children("*", "Skeleton3D", true, false).is_empty() \
				or not original.find_children("*", "AnimationPlayer", true, false).is_empty():
			original.free()
			_mesclados[chave] = null
		else:
			_mesclados[chave] = _mesclar(original, c)
			original.free()
	var dados = _mesclados[chave]
	if dados == null:
		return _cena(c).instantiate()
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


## Junta malhas soltas (irmãs ou netas de `base`) numa só, no lugar delas: um draw call por material em vez de um por peça.
## Pra coisa montada de muitas partes que não se mexem entre si (moto, bordas de uma cuba).
func juntar(base: Node3D, malhas: Array, nome := "Junto") -> MeshInstance3D:
	var temp := Node3D.new()
	for m: MeshInstance3D in malhas:
		var c := MeshInstance3D.new()
		c.mesh = m.mesh
		c.material_override = m.material_override
		c.transform = _transform_ate(m, base)
		for s in m.get_surface_override_material_count():
			c.set_surface_override_material(s, m.get_surface_override_material(s))
		temp.add_child(c)
		m.visible = false
	var r := MeshInstance3D.new()
	r.name = nome
	r.mesh = _mesclar(temp)["mesh"]
	temp.free()
	base.add_child(r)
	for m: MeshInstance3D in malhas:
		if m.get_parent() != null:
			m.get_parent().remove_child(m)
		m.queue_free()
	return r


## `caminho`: de onde veio o modelo; ajuda a Materia a saber do que cada parte é feita.
func _mesclar(original: Node3D, caminho := "") -> Dictionary:
	var por_material: Dictionary = {}  # Material -> {"st": SurfaceTool, "pecas": [...], "vtx": int, "idx": int, "ok": bool}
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
				elif Casca.e_casca(caminho) and mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
					mat = Casca.de(mat)
				elif _cor_chapada(mat):
					# a cor do material vira cor de vértice: todas as peças dividem um material só
					origem = _com_cor_de_vertice(mi.mesh, s, mat as StandardMaterial3D, caminho, str(no.name))
					indice = 0
					mat = _material_paleta_unico()
				elif not Materia.e_paleta(mat):
					mat = _material_unico(mat)
					if Materia.e_paleta(mat):
						origem = _com_marca(mi.mesh, s, caminho)
						indice = 0
				if not por_material.has(mat):
					por_material[mat] = {"st": SurfaceTool.new(), "pecas": [], "vtx": 0, "idx": 0, "ok": true}
				var g: Dictionary = por_material[mat]
				var n_vtx := 0
				var n_idx := 0
				if origem is ArrayMesh:
					n_vtx = (origem as ArrayMesh).surface_get_array_len(indice)
					n_idx = (origem as ArrayMesh).surface_get_array_index_len(indice)
				else:
					var arr := origem.surface_get_arrays(indice)
					n_vtx = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					n_idx = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if arr[Mesh.ARRAY_INDEX] != null else 0
				if n_idx <= 0:
					g["ok"] = false  # peça sem índice: essa superfície fica sem LOD
				else:
					# LODs que o importador já gerou pra peça (a cor de vértice mantém a ordem dos vértices)
					g["pecas"].append({"vtx": g["vtx"], "idx": g["idx"], "n_idx": n_idx,
						"lods": _lods_da_peca(mi.mesh, s, xf.basis.get_scale())})
				g["vtx"] += n_vtx
				g["idx"] += n_idx
				(g["st"] as SurfaceTool).append_from(origem, indice, xf)
		elif no.get_class() == "Node3D":
			pontos.append([str(no.name), xf])
	var mesh := ArrayMesh.new()
	var lods_por_superficie: Array = []
	for mat in por_material:
		var g: Dictionary = por_material[mat]
		var arrays := (g["st"] as SurfaceTool).commit_to_arrays()
		var lods := {}
		var indices = arrays[Mesh.ARRAY_INDEX]
		if g["ok"] and indices is PackedInt32Array and (indices as PackedInt32Array).size() == g["idx"] \
				and (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == g["vtx"]:
			lods = _lods_mesclados(g["pecas"], indices)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, _aperto(arrays))
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		lods_por_superficie.append(lods)
	mesh.set_meta("lods", lods_por_superficie)
	return {"mesh": mesh, "pontos": pontos}


var apertar := false  # assando: vértice em 16 bits (metade da memória de vídeo e do arquivo)


func _aperto(arrays: Array) -> int:
	return Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if apertar and arrays[Mesh.ARRAY_NORMAL] != null else 0


## Níveis de detalhe das malhas mescladas, pelo erro em metros. A Marin modela esferas e cilindros
## bem redondos (720 a 3000 triângulos uma bolinha de 4 cm); de longe, ou no modo desempenho, a
## versão simplificada que o importador gerou fica igual na tela e custa uma fração.
const NIVEIS_LOD := [0.002, 0.004, 0.008, 0.016, 0.032, 0.064]


## [[erro em metros, índices locais da peça]], do mais fino pro mais grosso.
func _lods_da_peca(m: Mesh, s: int, escala: Vector3) -> Array:
	var d := RenderingServer.mesh_get_surface(m.get_rid(), s)
	var lista: Array = d.get("lods", [])
	if lista.is_empty():
		return []
	var por_indice := maxi(1, (d["index_data"] as PackedByteArray).size() / maxi(1, int(d["index_count"])))
	var fator := maxf(escala.x, maxf(escala.y, escala.z))
	var saida: Array = []
	for l in lista:
		var bytes: PackedByteArray = l["index_data"]
		var idx: PackedInt32Array
		if por_indice == 2:
			idx = _de_16_bits(bytes)
		else:
			idx = bytes.to_int32_array()
		saida.append([float(l["edge_length"]) * fator, idx])
	saida.sort_custom(func(a, b): return a[0] < b[0])
	return saida


func _de_16_bits(bytes: PackedByteArray) -> PackedInt32Array:
	var n := bytes.size() / 2
	var idx := PackedInt32Array()
	idx.resize(n)
	for i in n:
		idx[i] = bytes.decode_u16(i * 2)
	return idx


## Junta os LODs das peças num LOD por nível da superfície mesclada (erro -> índices).
## Peça sem LOD grosso o bastante entra inteira (pega o trecho dela no índice mesclado).
func _lods_mesclados(pecas: Array, indices: PackedInt32Array) -> Dictionary:
	var lods := {}
	var anterior := indices.size()
	var deslocados: Dictionary = {}  # [peça, lod] -> índices já com o deslocamento dos vértices
	for erro in NIVEIS_LOD:
		var nivel := PackedInt32Array()
		for i in pecas.size():
			var p: Dictionary = pecas[i]
			var escolhido := -1
			for k in (p["lods"] as Array).size():
				if p["lods"][k][0] <= erro * 1.001:  # o erro volta da placa em 32 bits, um fio acima
					escolhido = k
			if escolhido < 0:
				nivel.append_array(indices.slice(p["idx"], p["idx"] + p["n_idx"]))
				continue
			var chave := Vector2i(i, escolhido)
			if not deslocados.has(chave):
				var local: PackedInt32Array = p["lods"][escolhido][1]
				var desloc := local.duplicate()
				var base: int = p["vtx"]
				if base != 0:
					for j in desloc.size():
						desloc[j] += base
				deslocados[chave] = desloc
			nivel.append_array(deslocados[chave])
		if nivel.size() < anterior * 0.85:  # só vale um nível novo se economiza de verdade
			lods[erro] = nivel
			anterior = nivel.size()
	return lods


## Parede com o UV deitado (U correndo na altura, V na largura: o lambril de baixo vira uma faixa
## em pé na lateral). Detecta pelas faces da frente/trás e devolve uma cópia com o UV em pé:
## U na largura e V de cima (0) pra baixo (1). UV já em pé: devolve a mesma malha.
func _uv_de_parede_em_pe(mesh: Mesh) -> Mesh:
	var chave := "%d@uv" % mesh.get_instance_id()
	if _niveis.has(chave):
		return _niveis[chave]
	var resultado := mesh
	var nova := ArrayMesh.new()
	var mexeu := false
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var n = arrays[Mesh.ARRAY_NORMAL]
		var uv = arrays[Mesh.ARRAY_TEX_UV]
		if uv is PackedVector2Array and n is PackedVector3Array and (uv as PackedVector2Array).size() == v.size():
			# nas faces de frente/trás: quanto o U acompanha a altura e quanto o V acompanha a largura
			var u_altura := 0.0
			var u_largura := 0.0
			var y0 := INF
			var y1 := -INF
			for i in v.size():
				if absf(n[i].z) > 0.9:
					y0 = minf(y0, v[i].y)
					y1 = maxf(y1, v[i].y)
			for i in v.size():
				if absf(n[i].z) > 0.9 and y1 > y0:
					var alto := (v[i].y - y0) / (y1 - y0)
					u_altura += absf(uv[i].x - alto)
					u_largura += absf(uv[i].x - (0.5 + v[i].x * signf(n[i].z)))
			var novo := (uv as PackedVector2Array).duplicate()
			if u_altura < u_largura * 0.25:
				for i in uv.size():
					novo[i] = Vector2(uv[i].y, 1.0 - uv[i].x)
				mexeu = true
			# V da frente começando no meio da textura (0,5 → 1,5): o rodapé ia parar no meio da parede.
			# Alinha o topo da parede (menor V) com o topo da textura.
			var v_min := INF
			for i in v.size():
				if absf(n[i].z) > 0.9:
					v_min = minf(v_min, novo[i].y)
			var desvio := v_min - roundf(v_min)
			if v_min != INF and absf(desvio) > 0.01:
				for i in novo.size():
					novo[i].y -= desvio
				mexeu = true
			arrays[Mesh.ARRAY_TEX_UV] = novo
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := mesh.surface_get_material(s)
		if mat is BaseMaterial3D:
			# anisotrópico: a textura não cintila quando a parede é vista de lado andando
			mat = (mat as BaseMaterial3D).duplicate()
			(mat as BaseMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mexeu = true
		nova.surface_set_material(s, mat)
	if mexeu:
		resultado = nova
	_niveis[chave] = resultado
	return resultado


## Cópia da malha só com os triângulos virados pra cima (normal com y > 0,2 depois de `giro`).
func _so_faces_de_cima(mesh: Mesh, giro: Basis) -> Mesh:
	var chave := "%d@cima" % mesh.get_instance_id()
	if _niveis.has(chave):
		return _niveis[chave]
	var nova := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx = arrays[Mesh.ARRAY_INDEX]
		if not idx is PackedInt32Array or (idx as PackedInt32Array).is_empty():
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			var fica := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				var a: Vector3 = giro * v[idx[t]]
				var b: Vector3 = giro * v[idx[t + 1]]
				var c: Vector3 = giro * v[idx[t + 2]]
				var n := (b - a).cross(c - a)
				# Godot: frente no sentido horário, então a normal geométrica sai pro lado oposto
				if n.length_squared() > 0.0 and -n.normalized().y > 0.2:
					fica.append(idx[t])
					fica.append(idx[t + 1])
					fica.append(idx[t + 2])
			arrays[Mesh.ARRAY_INDEX] = fica if not fica.is_empty() else idx
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		nova.surface_set_material(s, mesh.surface_get_material(s))
	_niveis[chave] = nova
	return nova


## Cópia da malha mesclada travada num nível de detalhe (pra MultiMesh, onde o LOD automático
## olha a caixa inteira: a parede de 12 m nunca ficaria "longe"). erro <= 0: a malha original.
## `solta`: a malha vai ser mesclada com outras: leva junto os níveis mais grossos que esse.
func malha_no_nivel(mesh: Mesh, erro: float, solta := false) -> Mesh:
	if erro <= 0.0 or not mesh.has_meta("lods"):
		return mesh
	var chave := "%d@%f%s" % [mesh.get_instance_id(), erro, solta]
	if _niveis.has(chave):
		return _niveis[chave]
	var lods: Array = mesh.get_meta("lods")
	var nova := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var melhor := -1.0
		if s < lods.size():
			for e in (lods[s] as Dictionary):
				if e <= erro and e > melhor:
					melhor = e
		if melhor > 0.0:
			arrays[Mesh.ARRAY_INDEX] = lods[s][melhor]
		var resto := {}
		if solta and s < lods.size():
			for e in lods[s]:
				if e > erro:
					resto[e] = lods[s][e]
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], resto)
		nova.surface_set_material(s, mesh.surface_get_material(s))
	_niveis[chave] = nova
	return nova


## Partes que o jogador pode personalizar (DIRECAO_ARTE.md, seção 2): material `<id>_<componente>`.
const COMPONENTES := ["tampo", "estrutura", "pes", "assento", "encosto", "madeira", "metal", "puxador", "pintura", "detalhe"]
## O que não se personaliza, mas tem brilho próprio (não pode virar a tinta fosca da paleta).
const MATERIAIS_COM_BRILHO := ["placa", "ferro", "arame", "visor", "esmalte"]


func _final_do_nome(mat: Material) -> String:
	return mat.resource_name.get_slice("_", mat.resource_name.get_slice_count("_") - 1)


## Componente do material pelo nome ("mesa_tampo" -> "tampo"); "" se não é personalizável.
func componente_do_material(mat: Material) -> String:
	if mat == null:
		return ""
	var c := _final_do_nome(mat)
	return c if c in COMPONENTES else ""


## Material de cor lisa (sem textura, opaco): dá pra trocar por cor de vértice sem mudar o visual.
func _cor_chapada(mat: Material) -> bool:
	if not mat is StandardMaterial3D or componente_do_material(mat) != "" \
			or _final_do_nome(mat) in MATERIAIS_COM_BRILHO:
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
	return vidro_de(mat.resource_name, (mat as StandardMaterial3D).albedo_color if mat is StandardMaterial3D else Color("#C0E9F5"))


func vidro_de(nome: String, cor: Color) -> Material:
	var chave := "vidro:" + nome
	if not _materiais.has(chave):
		_materiais[chave] = Materia.vidro(cor)
	return _materiais[chave]


func _material_paleta_unico() -> Material:
	return Materia.paleta()


## Modelo que já vem pintado por vértice: fica com as cores dele e ganha a marca da matéria, vértice por vértice.
func _com_marca(mesh: Mesh, s: int, caminho: String) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(s)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var lisa := Materia.de("", caminho, Color.WHITE, 0.72, 0.0) == Materia.LISA
	var eixo := Materia.eixo_de(verts)
	var uv := PackedVector2Array()
	uv.resize(verts.size())
	var feitas := {}
	for i in verts.size():
		var c := cores[i] if i < cores.size() else Color.WHITE
		if not feitas.has(c):
			feitas[c] = Materia.marca(Materia.LISA if lisa else Materia.pela_cor(c, caminho), eixo, 0.72, 0.0)
		uv[i] = feitas[c]
	var novo := []
	novo.resize(Mesh.ARRAY_MAX)
	novo[Mesh.ARRAY_VERTEX] = verts
	novo[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
	novo[Mesh.ARRAY_COLOR] = arr[Mesh.ARRAY_COLOR]
	novo[Mesh.ARRAY_TEX_UV] = uv
	novo[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, novo)
	return am


## Cópia da superfície só com posição, normal, cor (a do material, ou ela × a cor de vértice que já houver) e a marca da matéria.
func _com_cor_de_vertice(mesh: Mesh, s: int, mat: StandardMaterial3D, caminho := "", no := "") -> ArrayMesh:
	var arr := mesh.surface_get_arrays(s)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	# sempre em sRGB: o gl_compatibility (celular) lê cor de vértice como sRGB com ou sem a marca do material;
	# gravada em linear, toda cor saía escura e saturada demais (o tomate virava vermelho puro)
	var srgb := _vertice_em_srgb(mat)
	var cor := mat.albedo_color.srgb_to_linear()
	var cores := PackedColorArray()
	cores.resize(verts.size())
	var tinha: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var usa_tinha := mat.vertex_color_use_as_albedo and tinha.size() == verts.size()
	for i in verts.size():
		cores[i] = mat.albedo_color
		if usa_tinha:
			cores[i] = (cor * (tinha[i].srgb_to_linear() if srgb else tinha[i])).linear_to_srgb()
	var novo := []
	novo.resize(Mesh.ARRAY_MAX)
	novo[Mesh.ARRAY_VERTEX] = verts
	novo[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
	novo[Mesh.ARRAY_COLOR] = cores
	var uv := PackedVector2Array()
	uv.resize(verts.size())
	uv.fill(Materia.marca(Materia.de(mat.resource_name + " " + no, caminho, mat.albedo_color, mat.roughness, mat.metallic), Materia.eixo_de(verts), mat.roughness, mat.metallic))
	novo[Mesh.ARRAY_TEX_UV] = uv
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


## Modelos do estúdio (fontes_blender/estudio): a cor de vértice (sombra de contato) vem em sRGB.
func _vertice_em_srgb(mat: Material) -> bool:
	return componente_do_material(mat) != "" or _final_do_nome(mat) == "atlas" or _final_do_nome(mat) in MATERIAIS_COM_BRILHO


func _marcar_srgb(mat: Material) -> void:
	if mat is StandardMaterial3D and _vertice_em_srgb(mat):
		(mat as StandardMaterial3D).vertex_color_is_srgb = true


## Todos os modelos da Marin usam o mesmo material de cor por vértice ("paleta_vertex"):
## dividimos uma instância só entre eles.
func _material_unico(mat: Material) -> Material:
	_marcar_srgb(mat)
	if mat is StandardMaterial3D and (mat as StandardMaterial3D).vertex_color_use_as_albedo \
			and mat.resource_name.begins_with("paleta"):
		return _material_paleta_unico()
	return mat


## Toca uma animação pelo nome do contrato. Devolve false se o modelo não tem (placeholder).
## `depois`: animação que entra quando uma não-loop terminar (ex.: "feliz" e volta a "parado").
func animar(modelo: Node, nome: String, depois: String = "") -> bool:
	if modelo == null:
		return false
	# todo personagem chama isto a cada quadro: se já está tocando, nem procura o player dentro do modelo
	var tocando: Array = modelo.get_meta("tocando", [])
	if not tocando.is_empty() and tocando[0] == nome and is_instance_valid(tocando[1]):
		var de_antes := tocando[1] as AnimationPlayer
		if de_antes.is_playing() and de_antes.current_animation == tocando[2] and modelo.is_ancestor_of(de_antes):
			return true
	var lista := modelo.find_children("*", "AnimationPlayer", true, false)
	if lista.is_empty():
		return false
	# o personagem pode carregar um modelo com AnimationPlayer próprio (a vassoura do Duet tem o `varrer`):
	# usa o player que tem a animação pedida, senão as pernas ficam paradas no do objeto da mão
	for candidato in ANIMACOES.get(nome, [nome]):
		var ap: AnimationPlayer = null
		for cand_ap in lista:
			if (cand_ap as AnimationPlayer).has_animation(candidato):
				ap = cand_ap
				break
		if ap != null:
			var anim := ap.get_animation(candidato)
			anim.loop_mode = Animation.LOOP_LINEAR if nome in ANIMACOES_EM_LOOP else Animation.LOOP_NONE
			modelo.set_meta("tocando", [nome, ap, candidato])
			if ap.current_animation == candidato and ap.is_playing():
				return true
			ap.play(candidato, 0.15)
			Roupa.mexer(modelo, nome)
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


## Lê um arquivo grande em segundo plano e entrega em `pronto` (null se não existe). Pro que pode chegar uns quadros depois.
func ler_sem_travar(c: String, pronto: Callable) -> void:
	if c == "" or ResourceLoader.has_cached(c) or DisplayServer.get_name() == "headless" or ResourceLoader.load_threaded_request(c) != OK:
		pronto.call(load(c) if c != "" else null)
		return
	while ResourceLoader.load_threaded_get_status(c) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	pronto.call(ResourceLoader.load_threaded_get(c))


var _icones_do_jogo := {}


## O mesmo ícone, guardado: pros que entram e saem da tela com a loja rodando (ingrediente da comanda, aviso). Os outros
## ícones continuam saindo da memória quando a tela fecha: todos juntos passam de 120 MB.
func icone_do_jogo(id: String) -> Texture2D:
	if not _icones_do_jogo.has(id):
		_icones_do_jogo[id] = icone(id)
	return _icones_do_jogo[id]


func icone(id: String) -> Texture2D:
	# PNG transparente da Marin (regra do Diego) vem antes do SVG feito em código
	var png := "res://assets/ui/icones/%s.png" % id
	if ResourceLoader.exists(png):
		return load(png)
	var c := caminho("icone", id)
	if ResourceLoader.exists(c):
		return load(c)
	# ícones novos da Marin, por pasta (ingredientes/ e interface/)
	for pasta in ["ingredientes", "equipamentos", "interface"]:
		for ext in ["png", "svg"]:  # PNG transparente primeiro (regra do Diego)
			var outro := "res://assets/ui/icones/%s/%s.%s" % [pasta, id, ext]
			if ResourceLoader.exists(outro):
				return load(outro)
	_marcar_faltando(c, "icone")
	return null


## Nomes antigos que o código usa -> o som de verdade.
const APELIDOS_SOM := {"sininho": "sino_bancada", "comprou": "caixa_dinheiro", "vendeu": "moedas",
	"fritando": "fritadeira"}


## Toca um efeito: sorteia a variação, muda um tico o tom da ação física, escolhe o canal e não deixa o mesmo
## som disparar várias vezes no mesmo instante (regras em Som).
func tocar(id_som: String, volume_db: float = 0.0, tom := 1.0) -> void:
	var id := str(APELIDOS_SOM.get(id_som, id_som))
	var c := _escolher_som(id)
	if c != "":
		LegendaSom.ouvir(id)
		_soar(_lugar_de_som(_sons) as AudioStreamPlayer, c, Som.canal_de(id), volume_db, tom * Som.tom(id))


## Som num ponto do mundo: some com a distância (cliente lá na mesa fala mais baixo).
func tocar_em(id_som: String, pos: Vector3, volume_db: float = 0.0, tom := 1.0) -> void:
	var id := str(APELIDOS_SOM.get(id_som, id_som))
	var c := _escolher_som(id)
	if c != "":
		LegendaSom.ouvir(id, pos)
		var p := _lugar_de_som(_sons_3d) as AudioStreamPlayer3D
		p.global_position = pos
		_soar(p, c, Som.canal_de(id), volume_db, tom * Som.tom(id))


## Toca um arquivo de áudio pelo caminho (voz de cliente fixo). Sem o arquivo, fica quieto.
func tocar_arquivo(c: String, volume_db: float = 0.0) -> void:
	if ResourceLoader.exists(c):
		_soar(_lugar_de_som(_sons) as AudioStreamPlayer, c, "Vozes", volume_db, 1.0)


func _escolher_som(id: String) -> String:
	var c := Som.sortear(id)
	if c == "":
		_marcar_faltando(caminho("sfx", id), "sfx")
	elif not Som.liberado(id):
		return ""
	return c


## Um player parado; se todos estão tocando, o que está mais adiantado cede o lugar.
func _lugar_de_som(lista: Array) -> Node:
	var velho: Node = lista[0]
	for p in lista:
		if not p.playing:
			return p
		if p.get_playback_position() > velho.get_playback_position():
			velho = p
	return velho


func _soar(p: Node, c: String, canal: String, volume_db: float, tom: float) -> void:
	p.stream = Som.abrir(c)
	p.bus = canal
	p.volume_db = volume_db
	p.pitch_scale = tom  # sempre definido: o player é reaproveitado
	p.play()


func _marcar_faltando(c: String, categoria: String) -> void:
	if not faltando.has(c):
		faltando[c] = categoria
