class_name JeitoBigode
extends RefCounted
## O que é do Seu Bigode em qualquer papel (disfarçado, na calçada ou saindo do buraco): como ele apanha, o bigode que entorta e o
## prêmio de quem ganha dele. Serve pra qualquer Intruso com o corpo dele.


## Levou uma pancada (vassoura, taco, carne...): o bigode entorta, ele reclama e amanhã aparece de capacete. A fuga é com quem chamou.
## Não depende de como o corpo cai: isso é da Pancada.
static func apanhou(i: Intruso, quem: Node) -> void:
	torto(i._corpo)
	i.falar(Dados.t("bg_ai_%d" % (clampi(i.levou, 1, 6) if i.levou > 4 else 1 + randi() % 4)), 2.6, "surpreso")
	Efeitos.rajada(i.loja, i.global_position + Vector3(0, 1.2, 0), Color("#2A1B14"), 10, 0.06, 2.0)  # uns fios de bigode
	if not quem is Jogador:
		return
	var m := Bigode.memoria()
	if int(m["apanhou"]) != Jogo.dia:
		m["apanhou"] = Jogo.dia
		AgendaBigode.irritar()
		Progressao.ganhar("bigode_reagiu")
		Acontecimentos.registrar("bigode_vassourada", {}, Acontecimentos.testemunhas(i.loja, i.global_position))
	Jogo.contar("bigode_pancadas", 1)


static func torto(corpo: Node3D) -> void:
	if corpo == null or not corpo.find_children("BigodeTorto*", "BoneAttachment3D", true, false).is_empty():
		return
	var n := Figurino.na_cabeca(corpo, "BigodeTorto")
	if n == null:
		return
	var preto := Figurino._mat(Color("#2A1B14"))
	for l: float in [-1.0, 1.0]:  # por cima do bigode pintado no rosto, caindo pra um lado
		var b := PecaSeguranca._por(n, PecaSeguranca._bola(0.1), Vector3(0.09 * l, 0.15 + 0.055 * l, 0.375), preto)
		b.scale = Vector3(1.35, 0.55, 0.4)
		b.rotation.z = 0.62 - 0.35 * l
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Quem estava perto ri da cara dele, e a espera fica mais leve.
static func plateia_ri(loja: Loja, onde: Vector3, quanto := 0.08) -> int:
	var n := 0
	for c in loja.clientes:
		if is_instance_valid(c) and c.is_inside_tree() and c.global_position.distance_to(onde) < 9.0:
			c.paciencia = minf(c.paciencia + c.paciencia_max * quanto, c.paciencia_max)
			if n < 3:
				c.falar(Dados.t("bg_riu_%d" % (1 + n)), 2.6, "feliz")
			n += 1
	return n


## O golpe não deu certo: fama, respeito, lembrança, a ficha de evolução e, no terceiro, o Bigode de Ouro pra parede.
static func premiar(loja: Loja, id: String, onde: Vector3) -> void:
	var c: Dictionary = Bigode.cfg()["premio"]
	var m := Bigode.memoria()
	m["frustrados"] = int(m["frustrados"]) + 1
	m["vergonha"] = Jogo.dia + 1 + int(Bigode.cfg()["vergonha_dias"])
	Jogo.penalizar_reputacao(-float(c["reputacao"]))
	AgendaBigode.respeitar(2)
	Progressao.ganhar("bigode_golpe")
	Conversas.lembrar("bigode_" + id)
	Acontecimentos.registrar("bigode_frustrado", {"golpe": id, "m": int(m["frustrados"])}, Acontecimentos.testemunhas(loja, onde))
	Jogo.contar("bigode_golpes", 1)
	Eventos.avisar(Dados.t("bg_g_%s_venceu" % id), "bom")
	Visuais.tocar_em("comemoracao", onde, 0.0)
	plateia_ri(loja, onde, float(c["agrada"]))
	if int(m["frustrados"]) >= 3 and not bool(m["trofeu"]):
		m["trofeu"] = true
		Conversas.presentear("bigode_ouro", "", loja)
		Eventos.avisar(Dados.t("bg_trofeu_aviso"), "bom")
