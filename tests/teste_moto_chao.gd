extends "res://tests/caso.gd"
## A moto pousa de verdade: em cada desmonte mede a folga entre cada pneu e o chão (com um raio que ignora gente), a mola, o
## descanso e se ela fica quieta. Na rua, na calçada, na beira, na rampa, contra a parede, andando, no ar e trinta vezes seguidas.
## godot --headless --fixed-fps 60 res://tests/teste_moto_chao.tscn [-- _nome_da_prova]

const TOLERA := 0.012  # m

var l: Loja
var _peca: StaticBody3D


func provas() -> Array:
	return [_aparencia, _na_rua, _acelerando, _andando, _rampas, _calcada, _parede, _caindo, _repetindo, _dia_novo]


func passos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _abrir(cidade := true) -> void:
	Dados.config["cidade"] = {"ligada": cidade, "perto": 170.0}
	l = await nova_loja("lanchonete", 8)
	await passos(5)


func _montar_em(p: Vector3, giro := 0.0) -> void:
	var j := l.jogador
	if j.moto != null:
		l.moto.descer()
	j.velocity = Vector3.ZERO
	j.global_position = p + Vector3(0, 0.15, 0)
	j.rotation.y = giro
	await passos(20)
	l.moto.global_position = j.global_position
	l.moto.rotation.y = giro
	l.moto.suspensao.por_em(j.global_position.y)
	l.moto.subir(j)
	await passos(45)


## Folga de cada pneu até o chão, medida por fora: o ponto mais baixo da roda desenhada contra o raio no mundo.
func folgas() -> Array:
	var r := []
	var m := l.moto
	for i in 2:
		var eixo: Vector3 = (m._rodas[i] as Node3D).global_position
		var perto := INF
		for d in [-0.17, -0.1, 0.0, 0.1, 0.17]:
			var p: Vector3 = eixo - m.global_basis.z * d
			var y := Chao.altura(m.get_world_3d().direct_space_state, p, eixo.y + 0.25, eixo.y - 6.0)
			perto = minf(perto, eixo.y - sqrt(MotoJogador.RAIO_RODA * MotoJogador.RAIO_RODA - d * d) - y)
		r.append(perto)
	return r


func _pousou(onde: String, tolera := TOLERA) -> void:
	var m := l.moto
	var ok := false
	for i in 240:
		await get_tree().physics_frame
		if m.estado == MotoJogador.Estado.ESTACIONADA:
			ok = true
			break
	var f := folgas()
	checar(ok and m.parada_no_chao(), "%s: sossega (%s)" % [onde, MotoJogador.Estado.keys()[m.estado]])
	checar(absf(f[0]) < tolera and absf(f[1]) < tolera, "%s: as duas rodas no chão (frente %.1f cm, trás %.1f cm)" % [onde, f[0] * 100.0, f[1] * 100.0])
	var antes := m.global_transform
	await passos(60)
	checar(m.global_transform.is_equal_approx(antes) and m.piloto == null and l.jogador.moto == null, "%s: fica parada" % onde)


func _na_rua() -> void:
	await _abrir()
	for p in [Vector3(12, 0, 21), Vector3(-9, 0, 20), Vector3(60, 0, 24)]:
		await _montar_em(p, 0.7)
		l.moto.descer()
		checar(folgas().max() < 0.05, "no quadro em que desce já não está no ar (%.1f cm)" % (folgas().max() * 100.0))
		await _pousou("na rua %s" % p)
	checar(l.moto._descanso.visible and l.moto._escora.rotation.z > 0.05, "apoiada no descanso")
	checar(l.jogador.is_on_floor(), "o jogador em pé do lado")
	await passos(60)
	var j := l.jogador
	j.global_position = l.moto.to_global(Vector3(-2.5, 0.1, 0))
	await passos(40)
	checar(l.moto.collision_layer & Loja.LIMITE_JOGADOR != 0, "com ele longe, a moto é sólida")
	j.rotation.y = l.moto.rotation.y - PI / 2.0
	Input.action_press("mover_frente")
	await passos(90)
	Input.action_release("mover_frente")
	checar(l.moto.to_local(j.global_position).x < -0.5, "e ninguém atravessa ela")
	checar(j.alvo == l.moto or l.moto.acao(j) == Dados.t("acao_subir_moto"), "e dá pra subir de novo")
	l.moto.interagir(j)
	await passos(45)
	checar(j.moto == l.moto and l.moto.estado == MotoJogador.Estado.PILOTADA and not l.moto._descanso.visible, "subiu: recolhe o descanso")


func _acelerando() -> void:
	await _abrir()
	await _montar_em(Vector3(8, 0, 21), -PI / 2.0)
	var de := l.jogador.global_position
	Input.action_press("mover_frente")
	await passos(70)
	Input.action_release("mover_frente")
	var v := l.moto.velocidade
	checar(v > 4.0 and l.jogador.global_position.distance_to(de) > 3.0, "anda igual (%.1f m/s)" % v)
	checar(l.moto.acao(l.jogador) == "", "rápido, não oferece descer")
	Input.action_press(MotoJogador.FREIO)
	await ate(func(): return l.moto.velocidade < 0.1)
	Input.action_release(MotoJogador.FREIO)
	l.moto.interagir(l.jogador)
	await _pousou("depois de frear")


## Andando a menos de 3 m/s o jogo deixa descer: ela rola mais um pouco e para sozinha.
func _andando() -> void:
	await _abrir()
	await _montar_em(Vector3(8, 0, 21), -PI / 2.0)
	Input.action_press("mover_frente")
	await ate(func(): return l.moto.velocidade > 2.4)
	Input.action_release("mover_frente")
	checar(l.moto.acao(l.jogador) != "", "devagar dá pra descer")
	var onde := l.moto.global_position
	l.moto.descer()
	await _pousou("descendo a 2,4 m/s")
	var rolou := l.moto.global_position.distance_to(onde)
	checar(rolou > 0.1 and rolou < 1.2, "rolou %.2f m e parou" % rolou)


## Rampa montada longe da cidade: subindo, descendo e atravessada.
func _rampa(graus: float, onde: Vector3) -> void:
	if _peca != null:
		_peca.queue_free()
	_peca = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(24, 1, 24)
	cs.shape = b
	_peca.add_child(cs)
	l.add_child(_peca)
	_peca.global_position = onde
	_peca.rotation.x = deg_to_rad(graus)
	await passos(3)


func _rampas() -> void:
	await _abrir(false)
	var onde := Vector3(0, 40, 300)
	for graus in [5.0, 12.0, 20.0]:
		await _rampa(graus, onde)
		for giro in [0.0, PI, PI / 2.0, 0.8]:
			await _montar_em(onde + Vector3(0, 0.5 / cos(deg_to_rad(graus)), 0), giro)
			l.moto.descer()
			await _pousou("rampa de %d graus, virada %d" % [graus, rad_to_deg(giro)], 0.02)
			if giro == 0.0:
				checar(absf(rad_to_deg(l.moto._apoio.rotation.x) - graus) < 1.5, "deita na rampa (%.1f graus)" % rad_to_deg(l.moto._apoio.rotation.x))


## Atravessada no meio-fio: uma roda na rua, outra na calçada.
func _calcada() -> void:
	await _abrir()
	for z in [13.0, 12.6, 13.4, 12.2]:
		for giro in [0.0, PI, PI / 2.0]:
			await _montar_em(Vector3(-11, 0.1, z), giro)
			l.moto.descer()
			await _pousou("beira da calçada z %.1f virada %d" % [z, rad_to_deg(giro)], 0.02)
			checar(l.jogador.global_position.y > -0.3 and l.jogador.is_on_floor(), "o jogador pisa firme")


func _parede() -> void:
	await _abrir()
	var fim: float = l.retangulo_lote().end.y
	await _montar_em(Vector3(-3.5, 0.1, fim + 2.2), PI / 2.0)
	l.moto.descer()
	await _pousou("encostada na loja")
	await _montar_em(Vector3(-5.6, 0.1, 20), 0.0)
	Input.action_press("mover_frente")
	await passos(100)
	Input.action_release("mover_frente")
	l.moto.descer()
	await _pousou("depois de bater no fim da rua")


func _caindo() -> void:
	await _abrir()
	await _montar_em(Vector3(12, 0, 21))
	l.jogador.global_position.y += 1.5
	l.moto.velocidade = 0.0
	l.moto.descer()
	var alta := l.moto.global_position.y
	await passos(6)
	checar(l.moto.global_position.y < alta and l.moto.global_position.y > alta - 0.3, "no ar cai com a gravidade, não teletransporta")
	await _pousou("largada a 1,5 m do chão")


func _repetindo() -> void:
	await _abrir()
	await _montar_em(Vector3(12, 0, 21))
	var pior := 0.0
	var de := l.moto.global_position
	for i in 30:
		l.moto.descer()
		await passos(40)
		for f in folgas():
			pior = maxf(pior, absf(f))
		l.moto.subir(l.jogador)
		await passos(34)
	checar(pior < TOLERA, "30 vezes subindo e descendo: pior folga %.1f cm" % (pior * 100.0))
	checar(absf(l.moto.global_position.y - de.y) < 0.02 and l.moto.global_position.distance_to(de) < 0.5, "e não vai subindo nem andando sozinha")
	l.moto.descer()
	await _pousou("no fim")


func _dia_novo() -> void:
	await _abrir()
	checar(l.moto.global_position.distance_to(MotoJogador.PARADA) < 0.15, "na vaga de manhã")
	await _pousou("na vaga")
	await _montar_em(Vector3(30, 0, 21), 1.0)
	l.moto.estacionar()
	checar(l.jogador.moto == null, "o dia novo tira o jogador de cima")
	await _pousou("de volta na vaga")


func _aparencia() -> void:
	await _abrir()
	Jogo.aparencia = {"camisa": "#FFFFFF", "pele": "#5E3626"}
	GuardaRoupa.usar("roupa", "polo_loja")
	GuardaRoupa.escolher_cor("camisa", "#E4572E")
	l.camera_jogo.trocar("inclinada")
	l.camera_jogo.trocar_de_roupa()
	var corpo := l.camera_jogo._corpo
	var mi := corpo.find_child("body-mesh", true, false) as MeshInstance3D
	var material := mi.get_active_material(0)
	for modo in ["cima", "primeira", "inclinada"]:
		l.camera_jogo.trocar(modo)
		checar(mi.get_active_material(0) == material, "mesma roupa na câmera " + modo)
	await _montar_em(Vector3(12, 0, 21))
	checar(l.moto._maos._cores.manga == Color("#E4572E") and l.moto._maos._cores.pele == Color("#5E3626"), "manga e pele no guidão")
	l.moto.descer()
	await _pousou("após trocar de roupa")
	checar(mi.get_active_material(0) == material, "roupa preservada ao sair")
	GuardaRoupa.usar("roupa", "")
	checar(GuardaRoupa.cores_da_roupa(Jogo.aparencia).camisa == "#FFFFFF", "camisa original")
	Jogo.salvar()
	Jogo.aparencia = {}
	checar(Jogo.carregar() and GuardaRoupa.usar("roupa", "polo_loja") and GuardaRoupa.cores_da_roupa(Jogo.aparencia).camisa == "#E4572E", "polo personalizada volta do save")
