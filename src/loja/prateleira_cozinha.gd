class_name PrateleiraCozinha
extends ObjetoLoja
## Prateleira baixa da cozinha (pedido do Diego, 18/12): guarda o que não vai na geladeira, com os
## objetos de verdade em cima, à vista: pães, copos, embalagens, baldinhos de batata, panela e utensílios.
## Modelo do Duet `loja/lanchonete/prateleira_cozinha.glb` (Empties `slot_*` opcionais); até chegar,
## uma prateleira de madeira de dois andares feita aqui. Os objetos usam modelos que já existem.

const MADEIRA := Color("#C9935F")
const MADEIRA_ESCURA := Color("#9C6B43")

## [categoria, id, (x, andar, z) relativos (x de -0,5 a 0,5 da largura; andar 1 = tampo, 0 = de baixo), escala, giro]
const ITENS := [
	["produto", "pao", Vector3(-0.40, 1, -0.06), 0.55, 0.0],
	["produto", "pao", Vector3(-0.31, 1, 0.07), 0.55, 0.6],
	["produto", "pao", Vector3(-0.36, 1, 0.02), 0.55, 1.3, 0.05],
	["restaurantes", "foto1_quiosque/copos_para_levar", Vector3(-0.14, 1, 0.0), 0.85, 0.0],
	["produto", "copo_refrigerante", Vector3(-0.02, 1, 0.06), 0.45, 0.0],
	["produto", "copo_refrigerante", Vector3(0.05, 1, 0.06), 0.45, 0.4],
	["produto", "balde_asinhas_vazio", Vector3(0.18, 1, -0.02), 0.8, 0.0],
	["produto", "balde_asinhas_vazio", Vector3(0.18, 1, -0.02), 0.8, 0.3, 0.045],
	["prop", "caixa_papelao", Vector3(0.38, 1, 0.0), 0.32, 0.2],
	["cozinha", "panela_sopa", Vector3(-0.28, 0, 0.0), 0.8, 0.0],
	["cozinha", "frigideira", Vector3(0.06, 0, 0.02), 0.85, 0.5],
	["loja", "espatula", Vector3(0.12, 0, 0.1), 0.9, 1.4],
	["loja", "tabua", Vector3(0.34, 0, 0.0), 0.8, 0.0],
]

var _andares: Array[float] = []  # altura de cada andar (de baixo pra cima)


func preparar() -> void:
	if visual == null or visual.name == "Placeholder":
		if visual != null:
			visual.queue_free()
		visual = _madeira()
		add_child(visual)
	else:
		_andares = [0.14, tamanho.y]
	for it in ITENS:
		_por(it)


func acao(_j: Jogador) -> String:
	return ""


## Dois andares de tábua com pés e laterais, madeira clara (cozy, sem quinas vivas demais).
func _madeira() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var clara := Visuais.material(MADEIRA)
	var escura := Visuais.material(MADEIRA_ESCURA)
	_andares = [0.14, tamanho.y]
	for y in _andares:
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(tamanho.x, 0.04, tamanho.z)
		t.mesh = b
		t.material_override = clara
		t.position.y = y - 0.02
		raiz.add_child(t)
	for lado in [-1.0, 1.0]:
		var l := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.04, tamanho.y, tamanho.z)
		l.mesh = b
		l.material_override = escura
		l.position = Vector3(lado * (tamanho.x / 2.0 - 0.02), tamanho.y / 2.0, 0)
		raiz.add_child(l)
	var fundo := MeshInstance3D.new()
	var bf := BoxMesh.new()
	bf.size = Vector3(tamanho.x - 0.06, tamanho.y - 0.14, 0.015)
	fundo.mesh = bf
	fundo.material_override = escura
	fundo.position = Vector3(0, 0.14 + (tamanho.y - 0.14) / 2.0, -tamanho.z / 2.0 + 0.01)
	raiz.add_child(fundo)
	return raiz


func _por(it: Array) -> void:
	var p: Vector3 = it[2]
	var v := Visuais.modelo(str(it[0]), str(it[1]), Jogo.ramo, Vector3(0.12, 0.12, 0.12))
	if v.name == "Placeholder":
		v.free()
		return
	v.scale *= float(it[3])
	v.rotation.y = float(it[4])
	var extra_y := float(it[5]) if it.size() > 5 else 0.0
	v.position = Vector3(p.x * tamanho.x, _andares[int(p.y)] + extra_y, p.z * tamanho.z * 2.0)
	for g in v.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(v)
