class_name BalcaoPostal
extends ObjetoLoja
## O balcão: o freguês põe a coisa em cima, você pesa, mede e recebe. O que foi recebido fica do seu lado do tampo até alguém levar.

const VAGAS := [Vector3(-0.28, 0.70, -0.17), Vector3(0.24, 0.70, -0.17)]
const DO_FREGUES := Vector3(0.12, 0.70, 0.2)

var _pivo: Node3D


func preparar() -> void:
	_pivo = Node3D.new()  # os minijogos se jogam do lado de dentro
	_pivo.rotation.y = PI
	_pivo.position.y = tamanho.y - 0.753
	add_child(_pivo)


func freguez() -> ClienteCorreios:
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteCorreios and c.estado == "caixa" and c.chegou() and not c.reservado and is_instance_valid(c.caixa_dele) \
				and loja.balcao_de(c.caixa_dele) == self:
			return c
	return null


func acao(j: Jogador) -> String:
	var c := freguez()
	return c.acao(j) if c != null else ""


func interagir(j: Jogador) -> void:
	var c := freguez()
	if c != null:
		c.interagir(j)


## Um canto livre do tampo (ou INF).
func vaga() -> Vector3:
	for v in VAGAS:
		var g := to_global(v)
		if not Correio.em("balcao").any(func(p): return Correio.pos_de(p).distance_to(g) < 0.3):
			return g
	return Vector3.INF


func palco_movel() -> Node3D:
	return _pivo
