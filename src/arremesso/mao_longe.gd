class_name MaoLonge
extends Jogador
## A "mão" de uma coisa arremessada: chega onde o item chegou e faz ali a mesma interação que o jogador faria de perto.
## Assim cada estação continua com uma regra só (a dela, em `interagir`), e o arremesso não precisa conhecer nenhuma por dentro.
## Não anda, não enxerga e não aparece: vive um instante e sai.


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)


func _montar_visual_mao() -> void:
	pass


## Interage com `no` segurando `item`. Devolve o que sobrou na mão ({} = foi tudo aproveitado).
static func usar(loja: Node, no: Node, item: Dictionary, onde: Vector3) -> Dictionary:
	var m := MaoLonge.new()
	m.loja = loja
	m.segurando = item
	m.mao = Node3D.new()
	m.camera = Camera3D.new()
	m.camera.position = OLHO
	m.add_child(m.camera)
	m.add_child(m.mao)
	loja.add_child(m)
	m.global_position = Vector3(onde.x, 0.0, onde.z)
	no.interagir(m)
	var sobra: Dictionary = m.segurando
	m.queue_free()
	return sobra
