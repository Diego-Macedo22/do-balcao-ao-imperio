class_name SuporteVassoura
extends ObjetoLoja

var tem_vassoura := true
var _vassoura_visual: Node3D


func preparar() -> void:
	_vassoura_visual = Visuais.modelo("prop", "vassoura", "", Vector3(0.05, 1.1, 0.05),
		{"forma": "cilindro", "cor": Color("#C98F5A")})
	_vassoura_visual.position = Vector3(0, 0.27, 0.0)
	add_child(_vassoura_visual)


func acao(j: Jogador) -> String:
	if j.segura("vassoura"):
		return Dados.t("acao_guardar_vassoura")
	if tem_vassoura and j.mao_vazia():
		return Dados.t("acao_pegar_vassoura")
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("vassoura"):
		j.esvaziar_mao()
		devolver()
	elif tem_vassoura and j.mao_vazia():
		tem_vassoura = false
		_vassoura_visual.visible = false
		j.segurar({"tipo": "vassoura"})


func devolver() -> void:
	tem_vassoura = true
	_vassoura_visual.visible = true
