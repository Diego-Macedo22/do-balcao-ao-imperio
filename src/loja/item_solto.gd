class_name ItemSolto
extends StaticBody3D
## Item largado pelo jogador (botão Soltar, física "Overcooked" pedida pelo Diego): carne, lanche, fritas,
## bebida, caixa... fica onde caiu (no chão, numa mesa ou bancada) do jeito que estava e dá pra pegar
## de volta depois. Nada cozinha nem queima fora da estação. Some na virada do dia.

const GRUPO := "item_solto"
const ALCANCE := 2.4  # até onde o jogador consegue pôr (mirando uma mesa/bancada)

var item: Dictionary = {}


## Larga `p_item` com os visuais que estavam na mão (`visuais`, reaproveitados) em `pos`.
static func largar(loja: Node, p_item: Dictionary, visuais: Array, pos: Vector3, giro_y: float) -> ItemSolto:
	var s := ItemSolto.new()
	s.item = p_item
	s.collision_layer = 2  # só pra mira (o jogador e os clientes passam por cima)
	s.collision_mask = 0
	s.add_to_group(GRUPO)
	loja.add_child(s)
	s.global_position = pos + Vector3(0, 0.25, 0)
	s.rotation.y = giro_y
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.44, 0.16, 0.32) if str(p_item.get("tipo", "")) == "bandeja" else Vector3(0.34, 0.22, 0.34)
	cs.shape = b
	cs.position.y = 0.11
	s.add_child(cs)
	var base := Node3D.new()
	s.add_child(base)
	for v in visuais:
		if not is_instance_valid(v):
			continue
		var n := v as Node3D
		if n.get_parent() == null:
			base.add_child(n)  # visual novo (a bandeja): fica no meio
			continue
		var lp := n.position
		n.get_parent().remove_child(n)
		base.add_child(n)
		n.position = Vector3(lp.x + 0.15, 0.0, lp.z)  # a mão segura um pouco à esquerda do meio
	base.position.y = 0.01
	# cai os últimos centímetros (bonitinho, sem física de verdade)
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", pos, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Visuais.tocar("pegar", -8.0)
	return s


func eh_bandeja() -> bool:
	return str(item.get("tipo", "")) == "bandeja"


func acao(j: Jogador) -> String:
	if eh_bandeja():
		if j.mao_vazia():
			return Dados.t("acao_pegar_bandeja")
		if Bandeja.ACEITA.has(str(j.segurando.get("tipo", ""))):
			return Dados.t("acao_por_na_bandeja") if Bandeja.cabe(item.get("itens", []), j.segurando) else "!" + Dados.t("aviso_bandeja_lotada")
		return Dados.t("acao_mao_cheia")
	if not j.mao_vazia():
		if j.segura("caixa") and str(item.get("tipo", "")) == "caixa" and j.pode_empilhar_caixa():
			return Dados.t("acao_pegar_item")
		return Dados.t("acao_mao_cheia")
	return Dados.t("acao_pegar_item")


func interagir(j: Jogador) -> void:
	if eh_bandeja() and not j.mao_vazia():
		if not item.has("itens"):
			item["itens"] = []
		if Bandeja.ACEITA.has(str(j.segurando.get("tipo", ""))) and Bandeja.cabe(item["itens"], j.segurando):
			Bandeja.por(item["itens"], j.esvaziar_mao())
			_redesenhar_bandeja()
			Visuais.tocar("repor")
		return
	if j.mao_vazia():
		j.segurar(item)
		queue_free()
	elif j.segura("caixa") and str(item.get("tipo", "")) == "caixa" and j.pode_empilhar_caixa():
		for ing in [str(item["ingrediente"])] + (item.get("pilha", []) as Array):
			if j.pode_empilhar_caixa():
				j.empilhar_caixa(str(ing))
			else:
				Jogo.devolver_caixa_a_reserva(str(ing))
		queue_free()


func _redesenhar_bandeja() -> void:
	var base := get_child(get_child_count() - 1) as Node3D  # o nó base com o visual
	for f in base.get_children():
		f.queue_free()
	var v := Bandeja.visual(item.get("itens", []))
	base.add_child(v)
	var tw := create_tween()
	v.scale = Vector3.ONE * 0.9
	tw.tween_property(v, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK)


## Onde o item vai parar: na mesa/bancada mirada (até ALCANCE) ou no chão, logo à frente do jogador.
static func ponto_de_soltar(j: Jogador) -> Vector3:
	var espaco := j.get_world_3d().direct_space_state
	var de := j.camera.global_position
	var frente := -j.camera.global_transform.basis.z
	if j.visto_de_cima():
		frente = -j.global_transform.basis.z  # de cima cai logo à frente do boneco, em cima do que tiver ali
	var q := PhysicsRayQueryParameters3D.create(de, de + frente * ALCANCE, 1)
	q.exclude = [j.get_rid()]
	var hit := espaco.intersect_ray(q)
	if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.6:
		return hit["position"]
	# parede ou nada na mira: cai na frente do jogador, em cima do que estiver ali (mesa, bancada ou chão)
	var chao := j.global_position + Vector3(frente.x, 0, frente.z).normalized() * 0.7
	if not hit.is_empty():
		var ate_parede := Vector2(hit["position"].x - j.global_position.x, hit["position"].z - j.global_position.z).length()
		chao = j.global_position + Vector3(frente.x, 0, frente.z).normalized() * clampf(ate_parede - 0.3, 0.2, 0.7)
	var q2 := PhysicsRayQueryParameters3D.create(chao + Vector3(0, 1.6, 0), chao + Vector3(0, -1.0, 0), 1)
	q2.exclude = [j.get_rid()]
	var baixo := espaco.intersect_ray(q2)
	return baixo["position"] if not baixo.is_empty() else Vector3(chao.x, 0.0, chao.z)
