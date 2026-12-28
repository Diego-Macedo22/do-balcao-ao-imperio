class_name FerramentaEncostada
extends Area3D
## Vassoura, esfregão ou taco que o jogador largou perto de uma parede: fica em pé, encostado nela, até alguém pegar de volta.
## Longe de parede (ou do lado do canto da limpeza) a ferramenta volta pro lugar dela, como sempre. De noite volta também.

const GRUPO := "ferramenta_encostada"
const TIPOS := ["vassoura", "esfregao", "taco"]
const ALCANCE := 1.3
const INCLINA := 0.17

var loja: Loja
var item := {}


## Encosta `p_item` na parede que o jogador está olhando. Falso = não tem parede perto.
static func tentar(j: Jogador, p_item: Dictionary) -> bool:
	var tipo := str(p_item.get("tipo", ""))
	if not tipo in TIPOS or j.loja == null:
		return false
	var l: Loja = j.loja
	if is_instance_valid(l.suporte_vassoura) and l.suporte_vassoura.global_position.distance_to(j.global_position) < 1.6:
		return false
	var frente := -j.camera.global_transform.basis.z
	var mira := j.global_position + Vector3(frente.x, 0, frente.z).normalized() * 0.8
	var y := l.chao_em(j.global_position)
	var f := Paredes.face(l, mira, 0.3, 0.02, y, 0.75, j.global_position)
	if f.is_empty() or (f["pos"] as Vector3).distance_to(Vector3(j.global_position.x, y, j.global_position.z)) > ALCANCE:
		return false
	for o in l.pecas:  # atrás de um móvel ela sumiria
		if is_instance_valid(o) and o.bloqueia and not Paredes.eh(o) and not o.id_peca in Loja.CASCA and absf(o.position.y - y) < 0.3 \
				and Construcao._sobrepoe(f["pos"], Vector2(0.12, 0.12), f["giro"], o.global_position, Vector2(o.tamanho.x, o.tamanho.z) / 2.0, o.rotation.y):
			return false
	var e := FerramentaEncostada.new()
	e.loja = l
	e.item = p_item
	l.add_child(e)
	e.global_position = f["pos"]
	e.rotation.y = f["giro"]
	e._montar()
	return true


func _montar() -> void:
	add_to_group(GRUPO)
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var id := Ferramentas.id_do_tipo(str(item["tipo"]))
	var alto := float(Ferramentas.MEDIDA.get(id, 1.0))
	var eixo := Node3D.new()  # no alto, encostado: a peça pende pra fora, com o pé no chão
	eixo.position = Vector3(0, alto * cos(INCLINA) + 0.01, 0.05)
	eixo.rotation.x = -INCLINA
	add_child(eixo)
	var m := Ferramentas.modelo(id)
	if id == "taco_beisebol":
		m.rotation.x = -PI / 2.0
		m.position.y = -alto / 2.0
	else:
		m.position.y = -alto
	eixo.add_child(m)
	var cs := CollisionShape3D.new()
	var cx := BoxShape3D.new()
	cx.size = Vector3(0.3, alto, 0.34)
	cs.shape = cx
	cs.position = Vector3(0, alto / 2.0, 0.16)
	add_child(cs)
	Visuais.tocar("pegar", -6.0)
	if not Acesso.calma:  # assenta na parede com um balancinho
		eixo.rotation.x = -INCLINA - 0.2
		var tw := create_tween()
		tw.tween_property(eixo, "rotation:x", -INCLINA, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func acao(j: Jogador) -> String:
	return Dados.t("acao_pegar_ferramenta", {"nome": SuporteVassoura.nome_ferramenta(Ferramentas.id_do_tipo(str(item["tipo"])))}) if j.mao_vazia() else ""


func interagir(j: Jogador) -> void:
	if j.mao_vazia():
		j.segurar(item)
		Visuais.tocar("pegar")
		queue_free()


## Volta pro canto da limpeza (fim do dia, parede que saiu dali).
func recolher() -> void:
	loja.ferramenta_devolvida(str(item["tipo"]))
	queue_free()


## Todas as que ficaram pela loja; com `so_soltas`, só as que perderam a parede.
static func recolher_todas(l: Loja, so_soltas := false) -> void:
	for e: FerramentaEncostada in l.get_tree().get_nodes_in_group(GRUPO):
		if e.loja != l or e.is_queued_for_deletion():
			continue
		var f := Paredes.face(l, e.global_position, 0.3, 0.02, e.global_position.y, 0.2) if so_soltas else {}
		if f.is_empty() or absf(angle_difference(float(f["giro"]), e.rotation.y)) > 0.1:
			e.recolher()
