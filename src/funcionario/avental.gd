class_name Avental
extends RefCounted
## Avental dos funcionários (assets/modelos/personagens/avental_*.glb, feito em fontes_blender/estudio/avental.py):
## entra no lugar da placa reta que vinha no modelo. Costurado nos ossos do corpo: o peito segue o tronco e a
## saia vai um pouco com cada perna. Uma malha por função, com a cor nos vértices (1 desenho por funcionário).

const PASTA := "res://assets/modelos/personagens/"
## Placas do modelo antigo que o avental substitui.
const PLACAS := ["avental", "avental_longo", "macacao", "bolso", "bolso_avental"]
## Enfeites que vinham soltos (e enterrados no queixo): posição nova, presos no tronco.
const ENFEITES := {
	"cracha": Vector3(0.075, 0.49, 0.232), "gravata_esq": Vector3(-0.045, 0.582, 0.232),
	"gravata_dir": Vector3(0.045, 0.582, 0.232), "lenco": Vector3(0, 0.592, 0.19)}
## função -> [modelo, cor do pano, cor da bainha, das alças e do laço]
const MODELOS := {
	"atendente": ["avental_curto", Color("#FFF1D6"), Color("#D9512F")],
	"cozinheiro": ["avental_longo", Color("#FBF6EC"), Color("#D8C6A6")],
	"garcom": ["avental_longo", Color("#3A3134"), Color("#B9893C")],
	"zelador": ["avental_curto", Color("#3F7583"), Color("#F2B33D")],
	"vigia": ["avental_curto", Color("#23262E"), Color("#E0A93B")],
	"gerente": ["avental_curto", Color("#2F3A56"), Color("#E0A93B")],
	"vendedor": ["avental_curto", Color("#2F7FD6"), Color("#FFFFFF")],
	"especialista": ["avental_curto", Color("#1E1E24"), Color("#FFC93C")],
	"caixa": ["avental_curto", Color("#2F7FD6"), Color("#FFC93C")],
	"supervisor": ["avental_curto", Color("#1F7A4D"), Color("#FFFFFF")],
	"repositor": ["avental_curto", Color("#F08A24"), Color("#2A2E3A")],
	"estoquista": ["avental_curto", Color("#4A4F5C"), Color("#F08A24")],
	"separador": ["avental_curto", Color("#FFC93C"), Color("#1F4E9C")],
	"carteiro": ["avental_curto", Color("#1F4E9C"), Color("#FFC93C")]}

static var _malhas: Dictionary = {}
static var _material: StandardMaterial3D


## Veste o corpo recém-montado, se for de uma função com avental (id "funcionario_<função>[_sexo]").
static func vestir(corpo: Node3D, id: String) -> void:
	var funcao := id.trim_prefix("funcionario_").get_slice("_", 0)
	if not id.begins_with("funcionario_") or not MODELOS.has(funcao):
		return
	var malha_corpo := corpo.find_child("body-mesh", true, false) as MeshInstance3D
	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	if malha_corpo == null or malha_corpo.skin == null or esqueletos.is_empty() \
			or not ResourceLoader.exists(PASTA + str(MODELOS[funcao][0]) + ".glb"):
		return
	for n in PLACAS:
		var placa := corpo.find_child(n, true, false)
		if placa != null:
			placa.get_parent().remove_child(placa)
			placa.free()
	var sk := esqueletos[0] as Skeleton3D
	var mi := MeshInstance3D.new()
	mi.name = "Avental"
	mi.mesh = _malha(funcao, malha_corpo.skin, sk)
	mi.skin = malha_corpo.skin
	malha_corpo.get_parent().add_child(mi)
	mi.transform = malha_corpo.transform
	mi.skeleton = malha_corpo.skeleton
	_prender_enfeites(corpo, sk)


## Gerente: o corpo do atendente sem boné, avental azul-marinho de bainha dourada e gravata (o crachá já vem no corpo).
static func vestir_gerente(corpo: Node3D) -> void:
	var bone := corpo.find_child("bone", true, false) as Node3D
	if bone != null:
		bone.visible = false
	var av := corpo.find_child("Avental", true, false) as MeshInstance3D
	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	if av == null or esqueletos.is_empty():
		return
	av.mesh = _malha("gerente", av.skin, esqueletos[0])
	var gravata := MeshInstance3D.new()
	var pano := PrismMesh.new()
	pano.size = Vector3(0.085, 0.17, 0.025)
	gravata.mesh = pano
	gravata.material_override = Visuais.material(Color("#C8402F"))
	Acessorios.pendurar(corpo, esqueletos[0], gravata, "torso", Transform3D(Basis.IDENTITY, Vector3(0, 0.51, 0.245)))


## Cargo que usa o corpo de outro: troca só o pano do avental, na cor da farda dele.
static func vestir_cargo(corpo: Node3D, funcao: String) -> void:
	var av := corpo.find_child("Avental", true, false) as MeshInstance3D
	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	if av != null and MODELOS.has(funcao) and not esqueletos.is_empty():
		av.mesh = _malha(funcao, av.skin, esqueletos[0])


## O avental do jogador, na cor que ele escolheu.
static func trocar_cor(corpo: Node3D, funcao: String, cor: Color) -> void:
	var av := corpo.find_child("Avental", true, false) as MeshInstance3D
	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	if av != null and MODELOS.has(funcao) and not esqueletos.is_empty():
		av.mesh = _malha(funcao, av.skin, esqueletos[0], cor)


static func _prender_enfeites(corpo: Node3D, sk: Skeleton3D) -> void:
	if sk.find_bone("torso") < 0:
		return
	var preso: BoneAttachment3D = null
	for nome in ENFEITES:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no == null:
			continue
		if preso == null:
			preso = BoneAttachment3D.new()
			preso.name = "NoPeito"
			preso.bone_name = "torso"
			sk.add_child(preso)
		# as medidas são do corpo em repouso, com o osso sem giro
		var repouso := sk.get_bone_global_rest(sk.find_bone("torso"))
		var pro_osso := (_ate(sk, corpo) * repouso).affine_inverse()
		no.owner = null  # vem da cena do modelo: com dono, a troca de pai dá aviso
		no.reparent(preso, false)
		no.transform = pro_osso * Transform3D(Basis.IDENTITY, ENFEITES[nome])


## Transform de `no` no espaço de `raiz` (fora da árvore também funciona).
static func _ate(no: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var atual: Node = no
	while atual != raiz and atual is Node3D:
		xf = (atual as Node3D).transform * xf
		atual = atual.get_parent()
	return xf


## A malha do estúdio com ossos, pesos e a cor da função, numa superfície só.
static func _malha(funcao: String, skin: Skin, sk: Skeleton3D, cor_pano := Color.TRANSPARENT) -> ArrayMesh:
	var chave := funcao if cor_pano.a == 0.0 else funcao + cor_pano.to_html()
	if _malhas.has(chave):
		return _malhas[chave]
	var liga := {}  # nome do osso -> índice na skin do corpo
	for b in skin.get_bind_count():
		var nome := str(skin.get_bind_name(b))
		liga[nome if nome != "" else sk.get_bone_name(skin.get_bind_bone(b))] = b
	var cena := (load(PASTA + str(MODELOS[funcao][0]) + ".glb") as PackedScene).instantiate()
	var pecas := []
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var cor := PackedColorArray()
	var ind := PackedInt32Array()
	for no in cena.find_children("*", "MeshInstance3D", true, false):
		var m := (no as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var detalhe := m.surface_get_material(s).resource_name.ends_with("_detalhe")
			var pano: Color = MODELOS[funcao][2 if detalhe else 1]
			if cor_pano.a > 0.0:
				pano = cor_pano.darkened(0.3) if detalhe else cor_pano
			var arr := m.surface_get_arrays(s)
			var base := pos.size()
			var lods := _aparar(arr, Visuais._lods_da_peca(m, s, Vector3.ONE))
			pecas.append({"vtx": base, "idx": ind.size(), "n_idx": (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), "lods": lods})
			pos.append_array(arr[Mesh.ARRAY_VERTEX])
			nor.append_array(arr[Mesh.ARRAY_NORMAL])
			for c in arr[Mesh.ARRAY_COLOR]:
				# a sombra vem gravada em sRGB (ver Visuais): multiplica em luz linear e volta
				cor.append((c.srgb_to_linear() * pano.srgb_to_linear()).linear_to_srgb())
			for i in arr[Mesh.ARRAY_INDEX]:
				ind.append(base + i)
	cena.free()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	for p in pos:
		var perna := smoothstep(0.335, 0.20, p.y) * (0.94 if p.z > -0.2 else 0.35)  # as pontas do laço balançam menos
		var esq := smoothstep(-0.07, 0.07, p.x)
		ossos.append_array([liga.get("torso", 0), liga.get("leg-left", 0), liga.get("leg-right", 0), 0])
		pesos.append_array([1.0 - perna, perna * esq, perna * (1.0 - esq), 0.0])
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pos
	dados[Mesh.ARRAY_NORMAL] = nor
	dados[Mesh.ARRAY_COLOR] = cor
	dados[Mesh.ARRAY_INDEX] = ind
	dados[Mesh.ARRAY_BONES] = ossos
	dados[Mesh.ARRAY_WEIGHTS] = pesos
	Roupa.completar(dados, [[0, Roupa.ALGODAO, true]])
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados, [], Visuais._lods_mesclados(pecas, ind), Roupa.FORMATO)
	malha.surface_set_material(0, _pano())
	_malhas[chave] = malha
	return malha


const FOLGA := 0.008  # m: abaixo disso ninguém vê a diferença num boneco de 1,6 m

## A malha do estúdio vem com triângulo pra close: fica o nível que erra menos de FOLGA. Devolve os níveis que sobram.
static func _aparar(arr: Array, lods: Array) -> Array:
	while not lods.is_empty() and lods[0][0] <= FOLGA:
		arr[Mesh.ARRAY_INDEX] = lods.pop_front()[1]
	return lods


static func _pano() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
	return _material


## Boné, chapéu, crachá, lenço e gravata costurados no avental: a roupa inteira vira um desenho só. Pra quem trabalha na
## loja (o que fica solto na mão, como a bandeja, não entra). Chamar com o corpo já vestido e nas cores finais.
static func costurar(corpo: Node3D) -> void:
	var av := corpo.find_child("Avental", true, false) as MeshInstance3D
	var esqueletos := corpo.find_children("*", "Skeleton3D", true, false)
	if av == null or av.skin == null or esqueletos.is_empty():
		return
	var sk := esqueletos[0] as Skeleton3D
	var juntas := []  # [malha, transform até o osso, índice na skin, cor, tem tom no vértice]
	var chave := "%d" % av.mesh.get_instance_id()
	for no in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var preso := mi.get_parent()
		if not preso is BoneAttachment3D or not mi.visible or str(mi.name) in Ajudante.ESCONDER_DO_MODELO or mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var mat := mi.get_active_material(0) as StandardMaterial3D
		var osso := (preso as BoneAttachment3D).bone_name
		var liga := -1
		for b in av.skin.get_bind_count():
			var n := str(av.skin.get_bind_name(b))
			if (n if n != "" else str(sk.get_bone_name(av.skin.get_bind_bone(b)))) == osso:
				liga = b
		if liga < 0 or mat == null or mat.albedo_texture != null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		juntas.append([mi, av.skin.get_bind_pose(liga).affine_inverse() * mi.transform, liga, mat.albedo_color, mat.vertex_color_use_as_albedo])
		chave += "|%d %s %s" % [mi.mesh.get_instance_id(), mi.transform, mat.albedo_color.to_html()]
	if juntas.is_empty():
		return
	if not _malhas.has(chave):
		_malhas[chave] = _com_enfeites(av.mesh, juntas)
	av.mesh = _malhas[chave]
	for j in juntas:
		(j[0] as Node).get_parent().remove_child(j[0])
		(j[0] as Node).free()


const DE_PANO := ["bone", "lenco", "gravata_esq", "gravata_dir"]

static func _com_enfeites(pano: Mesh, juntas: Array) -> ArrayMesh:
	var dados := pano.surface_get_arrays(0)
	var pos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var cor: PackedColorArray = dados[Mesh.ARRAY_COLOR]
	var ind: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var ossos: PackedInt32Array = dados[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = dados[Mesh.ARRAY_WEIGHTS]
	var partes := [[0, Roupa.ALGODAO, true]]
	var pecas := [{"vtx": 0, "idx": 0, "n_idx": ind.size(), "lods": Visuais._lods_da_peca(pano, 0, Vector3.ONE)}]
	for j in juntas:
		var mesh := (j[0] as MeshInstance3D).mesh
		var arr := mesh.surface_get_arrays(0)
		var xf: Transform3D = j[1]
		var de_normal := xf.basis.inverse().transposed()
		var base := pos.size()
		partes.append([base, Roupa.ALGODAO if str((j[0] as Node).name) in DE_PANO else Roupa.LISO, false])
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var i0 := ind.size()
		var lods := _aparar(arr, Visuais._lods_da_peca(mesh, 0, xf.basis.get_scale()) if mesh is ArrayMesh else [])
		if arr[Mesh.ARRAY_INDEX] != null:
			for i in arr[Mesh.ARRAY_INDEX]:
				ind.append(base + i)
		else:
			for i in v.size():
				ind.append(base + i)
		pecas.append({"vtx": base, "idx": i0, "n_idx": ind.size() - i0, "lods": lods})
		var tons: PackedColorArray = arr[Mesh.ARRAY_COLOR] if j[4] and arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		for i in v.size():
			pos.append(xf * v[i])
			nor.append((de_normal * n[i]).normalized())
			cor.append(j[3] if tons.is_empty() else (j[3].srgb_to_linear() * tons[i].srgb_to_linear()).linear_to_srgb())
			ossos.append_array([j[2], 0, 0, 0])
			pesos.append_array([1.0, 0.0, 0.0, 0.0])
	dados = []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pos
	dados[Mesh.ARRAY_NORMAL] = nor
	dados[Mesh.ARRAY_COLOR] = cor
	dados[Mesh.ARRAY_INDEX] = ind
	dados[Mesh.ARRAY_BONES] = ossos
	dados[Mesh.ARRAY_WEIGHTS] = pesos
	Roupa.completar(dados, partes)
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados, [], Visuais._lods_mesclados(pecas, ind), Roupa.FORMATO)
	r.surface_set_material(0, _pano())
	return r
