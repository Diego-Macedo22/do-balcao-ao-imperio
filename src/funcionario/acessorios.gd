class_name Acessorios
extends RefCounted
## Boné, chapéu, capacete e mochila vêm soltos na raiz do modelo (sem osso pai): o corpo animava e eles ficavam
## parados no ar. Aqui cada peça é pendurada no osso certo, mantendo o encaixe que ela tem no corpo em repouso.
## Quem chama é o Visuais.modelo, pra todo personagem (jogador de corpo inteiro, equipe, entregador, retrato).

## nome da peça no modelo -> osso que ela acompanha
const OSSO := {
	"bone": "head", "chapeu_base": "head", "chapeu_topo": "head", "capacete": "head", "viseira": "head",
	"mochila_termica": "torso", "faixa_mochila": "torso", "logo_bolsa": "torso",
	"bandeja": "arm-left", "cabo_vassoura": "arm-left", "cerdas": "arm-left",
}
## Encaixe conferido em print (posição e tamanho com o corpo em repouso): o topo da cabeça fica em y 1,175 e ela
## tem 0,64 de largura. O boné vinha estreito e afundado no cabelo, o capacete era uma bolinha em cima da cabeça
## e o chapéu do cozinheiro vinha na altura do rosto.
const ENCAIXE := {
	"bone": [Vector3(0, 1.245, 0.03), Vector3(0.5, 0.32, 0.415)],
	"chapeu_base": [Vector3(0, 1.23, 0), Vector3(1.15, 1.0, 1.15)],
	"chapeu_topo": [Vector3(0, 1.37, 0), Vector3(0.27, 0.18, 0.27)],
	"capacete": [Vector3(0, 1.0, 0), Vector3(0.5, 0.4, 0.48)],
	"viseira": [Vector3(0, 1.03, 0.43), Vector3(1.9, 0.7, 1.6)],
}


## Pendura todas as peças soltas de `corpo` nos ossos. `corpo` é a raiz recém-instanciada (fora da árvore serve).
static func prender(corpo: Node3D) -> void:
	var sk: Skeleton3D = null
	for s in corpo.find_children("*", "Skeleton3D", true, false):
		sk = s
	if sk == null:
		return
	for nome in OSSO:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no == null or no.get_parent() is BoneAttachment3D:
			continue
		var xf := Avental._ate(no, corpo)
		if ENCAIXE.has(nome):
			xf = Transform3D(Basis.from_scale(ENCAIXE[nome][1]), ENCAIXE[nome][0])
		if nome == "capacete" and no is MeshInstance3D:
			_virar_casco(no)
		pendurar(corpo, sk, no, str(OSSO[nome]), xf)


## A esfera inteira do capacete vira um casco aberto embaixo (senão taparia os olhos), na cor que ela tinha.
static func _virar_casco(no: MeshInstance3D) -> void:
	var cor := no.get_active_material(0)
	var casco := SphereMesh.new()
	casco.radius = 1.0
	casco.height = 1.0
	casco.is_hemisphere = true
	casco.radial_segments = 24
	casco.rings = 8
	no.mesh = casco
	no.material_override = cor


## Pendura `no` num osso; `no_corpo` é onde ele fica com o corpo em repouso (espaço de `corpo`).
static func pendurar(corpo: Node3D, sk: Skeleton3D, no: Node3D, osso: String, no_corpo: Transform3D) -> void:
	var b := sk.find_bone(osso)
	if b < 0:
		return
	var preso := encaixe(sk, osso)
	no.owner = null  # vem da cena do modelo: com dono, a troca de pai dá aviso
	if no.get_parent() == null:
		preso.add_child(no)
	else:
		no.reparent(preso, false)
	no.transform = (Avental._ate(sk, corpo) * sk.get_bone_global_rest(b)).affine_inverse() * no_corpo


## O ponto de encaixe do osso (um por osso, reaproveitado).
static func encaixe(sk: Skeleton3D, osso: String) -> BoneAttachment3D:
	var nome := "No_" + osso
	var preso := sk.get_node_or_null(nome) as BoneAttachment3D
	if preso == null:
		preso = BoneAttachment3D.new()
		preso.name = nome
		preso.bone_name = osso
		sk.add_child(preso)
	return preso


## O chapéu escolhido no vestiário na cabeça do corpo. O que vem grudado no modelo sai sempre: "", "sem" ou um id que
## não existe = cabeça descoberta.
static func por_chapeu(corpo: Node3D, id: String, tinta := "") -> void:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty() or (sks[0] as Skeleton3D).find_bone("head") < 0:
		return
	var preso := encaixe(sks[0], "head")
	var velho := preso.get_node_or_null("ChapeuEscolhido")
	if velho != null:
		preso.remove_child(velho)
		velho.queue_free()
	for nome in ["bone", "chapeu_base", "chapeu_topo"]:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no != null:
			no.visible = false
	var c := RetratoChef.chapeu(id, tinta)
	if c == null:
		return
	c.name = "ChapeuEscolhido"
	preso.add_child(c)
	c.position = Vector3(0, RetratoChef.ALTURA_NO_OSSO, 0.01)
	c.scale = Vector3.ONE * RetratoChef.escala_do_chapeu(c)
