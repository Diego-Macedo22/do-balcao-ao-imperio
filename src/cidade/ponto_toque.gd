class_name PontoToque
extends StaticBody3D
## Coisa da cidade que se mira e aciona (padrão acao/interagir). O texto e o que acontece vêm de fora.

var texto: Callable  # () -> String ("" = nada a fazer, "!motivo" = não dá)
var ao_tocar: Callable  # (Jogador)


static func criar(pai: Node3D, tam: Vector3, onde: Vector3, p_texto: Callable, p_ao_tocar: Callable) -> PontoToque:
	var p := PontoToque.new()
	p.collision_layer = 2
	p.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	cs.shape = b
	p.add_child(cs)
	p.position = onde
	p.texto = p_texto
	p.ao_tocar = p_ao_tocar
	pai.add_child(p)
	return p


func acao(_j: Jogador) -> String:
	return str(texto.call())


func interagir(j: Jogador) -> void:
	ao_tocar.call(j)
