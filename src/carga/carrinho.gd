class_name Carrinho
extends RefCounted
## O carrinho de carga na frente do jogador: o que é grande demais pra mão. Quanto mais pesado, mais devagar se anda. Quem chama diz o que
## vai em cima; serve pra encomenda dos Correios e pro pedido grande dos outros negócios.

const NOME := "CarrinhoDeCarga"


static func tem(j: Jogador) -> bool:
	return j.has_node(NOME)


static func por(j: Jogador, em_cima: Node3D, medida: Vector3, kg: float) -> void:
	tirar(j)
	var c := Node3D.new()
	c.name = NOME
	c.add_child((load("res://assets/modelos/loja/correios/carrinho_carga.glb") as PackedScene).instantiate())
	em_cima.position.y = 0.19
	c.add_child(em_cima)
	c.position = Vector3(0, 0, -0.98)
	c.set_meta("turbo", j.turbo)
	j.add_child(c)
	var f := CollisionShape3D.new()  # na frente do corpo: não atravessa parede
	f.name = NOME + "Forma"
	var b := BoxShape3D.new()
	b.size = Vector3(minf(medida.x, 1.1), 0.7, 0.7)
	f.shape = b
	f.position = Vector3(0, 0.75, -0.95)
	j.add_child(f)
	j.turbo *= clampf(0.92 - kg / 300.0, 0.5, 0.9)


static func tirar(j: Jogador) -> void:
	if not tem(j):
		return
	var c := j.get_node(NOME)
	j.turbo = float(c.get_meta("turbo"))
	for n in [c, j.get_node(NOME + "Forma")]:
		j.remove_child(n)
		n.queue_free()
