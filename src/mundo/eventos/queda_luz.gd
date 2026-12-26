extends EventoVivo
## A luz cai: achar a caixa de disjuntores na parede e ligar as chaves na ordem. Se não der, ela volta sozinha.

var _caixa: Node3D


func comecar() -> void:
	loja.acender_luzes(false)
	Visuais.tocar("interruptor")
	_caixa = Visuais._instanciar("res://assets/modelos/mundo/disjuntor.glb")
	add_child(_caixa)
	_caixa.transform = _lugar_na_parede()
	PontoToque.criar(_caixa, Vector3(1.0, 1.1, 0.6), Vector3(0, 0, 0.25), func(): return Dados.t("mv_ev_queda_luz_acao"), func(_j): _abrir())
	pino("pino_evento_queda_luz", Vector3(0, 0.6, 0.2), _caixa)
	avisa_fim = false


## Uma parede de fora com chão livre na frente e nada encostado nela.
func _lugar_na_parede() -> Transform3D:
	var lote := loja.retangulo_lote()
	var espaco := get_world_3d().direct_space_state
	var bons := []
	for c in loja.nav.celulas_livres_em(lote.grow(-0.3)):
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			var de := Vector3(c.x, 1.25, c.z)
			var na_borda := absf(de.x + d.x * 1.3) > lote.size.x / 2.0 - 0.1 if d.x != 0.0 else de.z - 1.3 < lote.position.y + 0.1
			if not na_borda or not loja.nav.ligado(loja.porta_entrada, c):
				continue
			var alto := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + d * 1.6, 3))
			var baixo := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de - Vector3(0, 0.75, 0), de - Vector3(0, 0.75, 0) + d * 1.6, 3))
			if alto.is_empty() or baixo.is_empty() or absf((alto["position"] as Vector3).distance_to(de) - (baixo["position"] as Vector3).distance_to(de - Vector3(0, 0.75, 0))) > 0.12:
				continue
			if not (_de_parede(alto["collider"]) and _de_parede(baixo["collider"])):
				continue
			bons.append([alto["position"], d])
	if bons.is_empty():  # loja cheia até o teto: na fachada, do lado de fora
		return Transform3D(Basis(), Vector3(2.2, 1.25, lote.end.y + 0.25))
	var b: Array = bons[randi() % bons.size()]
	return Transform3D(Basis(Vector3.UP, atan2(-b[1].x, -b[1].z)), (b[0] as Vector3) - (b[1] as Vector3) * 0.01)


## É parede mesmo, e não um painel ou armário encostado nela?
func _de_parede(no: Node) -> bool:
	while no != null and not no is ObjetoLoja:
		no = no.get_parent()
	return no == null or (no as ObjetoLoja).id_peca.begins_with("parede")


func alvo() -> Variant:
	return _caixa.global_position


func _abrir() -> void:
	var t := TelaDesafio.new()
	t.loja = loja
	t.modo = "chaves"
	t.nome = Dados.t("mv_ev_queda_luz")
	t.ao_vencer = func(): somar()
	loja.abrir_tela(t)


func desfazer() -> void:
	loja.acender_luzes(true, true)
	if n < meta:
		Eventos.avisar(Dados.t("mv_ev_queda_luz_volta"), "info")
