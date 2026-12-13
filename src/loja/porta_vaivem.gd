class_name PortaVaivem
extends ObjetoLoja
## Porta vai-e-vem da cozinha (duas folhas da Marin com pivô na dobradiça). Não tem colisão:
## abre sozinha pro lado contrário de quem chega perto (jogador ou funcionário) e volta balançando.

const DISTANCIA := 1.2
const ABERTURA := 1.45  # radianos
const VELOCIDADE := 9.0

var _esq: Node3D
var _dir: Node3D
var _angulo := 0.0


func preparar() -> void:
	visual.queue_free()
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_esq = _folha("porta_vaivem_esq", Vector3(-0.5, 0, 0), 1.0)
	_dir = _folha("porta_vaivem_dir", Vector3(0.5, 0, 0), -1.0)


func _folha(id: String, dobradica: Vector3, lado: float) -> Node3D:
	var pivo := Node3D.new()
	pivo.position = dobradica
	visual.add_child(pivo)
	var v := Visuais.modelo("construcao", id, "", Vector3(0.48, 1.5, 0.05), {"cor": Color("#E8E2D4")})
	if v.name == "Placeholder":
		v.position.x = 0.24 * lado  # a folha sai da dobradiça pra dentro do vão
	pivo.add_child(v)
	return pivo


func _process(delta: float) -> void:
	var alvo := 0.0
	var pessoas: Array = []
	if loja != null:
		pessoas.append(loja.jogador)
		pessoas.append_array(loja.funcionarios_nos)
	for p in pessoas:
		if not is_instance_valid(p):
			continue
		var local := to_local((p as Node3D).global_position)
		if Vector2(local.x, local.z).length() < DISTANCIA and absf(local.x) < 0.9:
			alvo = -ABERTURA * signf(local.z if absf(local.z) > 0.05 else 1.0)
			break
	_angulo = lerpf(_angulo, alvo, minf(1.0, VELOCIDADE * delta))
	_esq.rotation.y = _angulo
	_dir.rotation.y = -_angulo
