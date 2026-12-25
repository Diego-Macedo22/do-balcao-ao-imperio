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
	"gerente": ["avental_curto", Color("#2F3A56"), Color("#E0A93B")],
	"vendedor": ["avental_curto", Color("#2F7FD6"), Color("#FFFFFF")],
	"especialista": ["avental_curto", Color("#1E1E24"), Color("#FFC93C")],
	"caixa": ["avental_curto", Color("#2F7FD6"), Color("#FFC93C")],
	"supervisor": ["avental_curto", Color("#1F7A4D"), Color("#FFFFFF")],
	"repositor": ["avental_curto", Color("#F08A24"), Color("#2A2E3A")],
	"estoquista": ["avental_curto", Color("#4A4F5C"), Color("#F08A24")]}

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
static func _malha(funcao: String, skin: Skin, sk: Skeleton3D) -> ArrayMesh:
	if _malhas.has(funcao):
		return _malhas[funcao]
	var liga := {}  # nome do osso -> índice na skin do corpo
	for b in skin.get_bind_count():
		var nome := str(skin.get_bind_name(b))
		liga[nome if nome != "" else sk.get_bone_name(skin.get_bind_bone(b))] = b
	var cena := (load(PASTA + str(MODELOS[funcao][0]) + ".glb") as PackedScene).instantiate()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var cor := PackedColorArray()
	var ind := PackedInt32Array()
	for no in cena.find_children("*", "MeshInstance3D", true, false):
		var m := (no as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var pano: Color = MODELOS[funcao][2 if m.surface_get_material(s).resource_name.ends_with("_detalhe") else 1]
			var arr := m.surface_get_arrays(s)
			var base := pos.size()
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
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
	malha.surface_set_material(0, _material)
	_malhas[funcao] = malha
	return malha
