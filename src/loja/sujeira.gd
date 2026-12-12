class_name Sujeira
extends StaticBody3D
## Mancha no chão. Três vassouradas e ela sai voando (de propósito).

const VASSOURADAS := 3

var loja: Node = null
var golpes := 0
var _visual: Node3D


func preparar(p_loja: Node) -> void:
	loja = p_loja
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.7, 0.25, 0.7)
	forma.shape = caixa
	forma.position.y = 0.12
	add_child(forma)
	_visual = Visuais.modelo("prop", "sujeira", "", Vector3(0.6, 0.02, 0.6),
		{"forma": "cilindro", "cor": Color("#5A4632")})
	_visual.rotation.y = randf() * TAU
	add_child(_visual)


func acao(j: Jogador) -> String:
	if j.segura("vassoura"):
		return Dados.t("acao_varrer", {"n": golpes + 1, "total": VASSOURADAS})
	return Dados.t("acao_precisa_vassoura")


func interagir(j: Jogador) -> void:
	if not j.segura("vassoura"):
		return
	golpes += 1
	Visuais.tocar("vassoura")
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3(0.75, 1, 0.75) * (1.0 - golpes * 0.2), 0.08)
	if golpes >= VASSOURADAS:
		loja.sujeira_limpa(self, j)
