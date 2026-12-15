class_name ItemExtra
extends Area3D
## Um extra exposto na estação (coxinhas numa travessa, cupcakes, casquinhas): mira nele e pega.

var estacao: VitrineExtras
var id := ""
var _visual: Node3D

const ESCALA := 1.6  # na vitrine aparece maior que na mão


func montar() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	_visual = Node3D.new()
	add_child(_visual)
	# três unidades numa travessa, maiores que na mão pra chamar atenção na vitrine;
	# prato principal (feijoada, pizza): um só, no tamanho de verdade
	var medida := float(Extras.item(id).get("medida", 0.12))
	var prato := Extras.eh_prato(id)
	var escala := 1.0 if prato else ESCALA
	var unidades := 1 if prato else 3
	var travessa := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = maxf(medida * 0.62, 0.11) if prato else maxf(medida * 1.5 * ESCALA, 0.14)
	disco.bottom_radius = disco.top_radius * 0.9
	disco.height = 0.015
	disco.radial_segments = 20
	disco.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#F4EFE6")
	mat.roughness = 0.4
	disco.material = mat
	travessa.mesh = disco
	travessa.scale = Vector3(1.0, 1.0, 0.75)
	travessa.position.y = 0.0075
	_visual.add_child(travessa)
	for k in unidades:
		var v := Extras.visual(id)
		v.scale = Vector3.ONE * escala
		if unidades > 1:
			v.position = Vector3((k - 1) * medida * 0.8 * escala, 0.015, (0.04 if k == 1 else -0.03))
			v.rotation.y = (k - 1) * 0.35
		else:
			v.position.y = 0.015
		_visual.add_child(v)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(disco.top_radius * 2.0, medida * escala * 1.2 + 0.03, disco.top_radius * 1.5)
	forma.shape = caixa
	forma.position.y = caixa.size.y / 2.0
	add_child(forma)


func acao(j: Jogador) -> String:
	if j.mao_vazia():
		return Dados.t("acao_pegar_extra", {"item": Extras.nome(id).to_lower()})
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.mao_vazia():
		j.segurar(estacao.tirar(id))


func pulinho() -> void:
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3(1.15, 0.85, 1.15), 0.06)
	tw.tween_property(_visual, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
