extends "res://tests/caso.gd"
## A vassourada que manda voar: todo mundo cai, ninguém fica preso, e tudo volta exatamente pro lugar.
## godot --headless --fixed-fps 60 res://tests/teste_tombo.tscn


func provas() -> Array:
	return [_fila, _sentado, _equipe, _intruso, _boliche, _parede, _malabarismo, _crianca, _rua, _movel, _some_no_ar, _custo]


func _vassoura() -> Dictionary:
	return Arremessaveis.cfg()["ferramentas"]["vassoura"]


## Põe o jogador na frente de `no`, olhando pra ele, com a vassoura na mão.
func _encarar(j: Jogador, no: Node3D, de := Vector3(0, 0, 1.3)) -> void:
	j.global_position = no.global_position + de + Vector3(0, 0.05, 0)
	var d := no.global_position - j.global_position
	j.rotation.y = atan2(-d.x, -d.z)
	j.segurar({"tipo": "vassoura"})


func _voltou(no: Node3D, corpo: Node3D, base: Transform3D) -> bool:
	return not no.has_meta(Tombo.META) and corpo.transform.is_equal_approx(base) and no.is_processing()


## Espera o tombo acabar, medindo o voo. Devolve [segundos, maior distância, maior altura].
func _assistir(no: Node3D, corpo: Node3D) -> Array:
	var s := 0.0
	var longe := 0.0
	var alto := 0.0
	var de := corpo.global_position
	while is_instance_valid(no) and no.has_meta(Tombo.META) and s < 15.0:
		await get_tree().process_frame
		s += get_process_delta_time()
		if is_instance_valid(corpo):
			longe = maxf(longe, ((corpo.global_position - de) * Vector3(1, 0, 1)).length())
			alto = maxf(alto, corpo.global_position.y - de.y)
	return [s, longe, alto]


func _fila() -> void:
	var loja := await nova_loja()
	var c := freguesa(loja)
	c.fixo = {}
	c.crianca = false
	await esperar(0.3)
	var onde := c.global_position
	var base := c._corpo.transform
	var pac := c.paciencia
	_encarar(loja.jogador, c, Vector3(1.3, 0, 0))
	checar(Golpe.acertar(loja.jogador, "vassoura", _vassoura()) > 0 and c.has_meta(Tombo.META), "a vassourada derruba o freguês")
	checar(c.collision_layer == 0 and not c.is_processing(), "no ar ele não barra ninguém e o relógio dele para")
	var r := await _assistir(c, c._corpo)
	checar(float(r[1]) > 1.2 and float(r[2]) > 0.4, "voou %.1f m, subiu %.1f m" % [r[1], r[2]])
	checar(float(r[0]) < 9.0, "durou %.1f s" % r[0])
	checar(_voltou(c, c._corpo, base) and c.global_position.distance_to(onde) < 0.05, "voltou pro mesmo lugar da fila")
	checar(c.collision_layer == 3 and c._animador.is_processing(), "colisão e gestos de volta")
	checar(c.paciencia < pac, "e ficou bravo")
	checar(c._corpo.find_children("Molenga", "", true, false).is_empty() and Tombo.agora == 0, "nada sobrou do tombo")


func _sentado() -> void:
	var loja := await nova_loja()
	var c := freguesa(loja)
	c.fixo = {}
	if not loja.reservar_assento(c):
		checar(false, "sem cadeira no teste")
		return
	c.estado = "esperando"
	c.crianca = false
	c.global_position = c._no_chao(c.assento["pos"])
	c._sentar()
	await esperar(0.5)
	var corpo := Tombo.corpo_de(c)
	var base := corpo.transform
	Pancada.em(loja, c, {"tipo": "vassoura"}, Vector3(6, 0, 0), 1.0, loja.jogador)
	checar(c.has_meta(Tombo.META), "sentado também voa")
	var r := await _assistir(c, corpo)
	checar(float(r[0]) < 10.0 and corpo.transform.is_equal_approx(base) and c.sentado and corpo.visible, "e volta sentado na mesma cadeira (%.1f s)" % r[0])


func _equipe() -> void:
	var loja := await nova_loja()
	Jogo.contratar_livre("atendente", 1) if Jogo.has_method("contratar_livre") else null
	var f: Funcionario = loja.funcionarios_nos[0] if not loja.funcionarios_nos.is_empty() else null
	if f == null:
		var d := {"id": "t", "nome": "Teste", "cargo": "atendente", "modelo": "funcionario_atendente", "nivel": 1}
		Jogo.funcionarios.append(d)
		loja._criar_funcionarios() if loja.has_method("_criar_funcionarios") else null
		f = loja.funcionarios_nos[0] if not loja.funcionarios_nos.is_empty() else null
	if f == null:
		print("  (sem funcionário pra testar)")
		return
	var base := f._corpo.transform
	Pancada.em(loja, f, {"tipo": "vassoura"}, Vector3(0, 0, 6), 1.0, loja.jogador)
	var r := await _assistir(f, f._corpo)
	checar(_voltou(f, f._corpo, base), "o funcionário volta ao posto (%.1f s)" % r[0])


func _intruso() -> void:
	for quem in ["ladrao", "bigode"]:
		var loja := await nova_loja()
		var no: Intruso = Ladrao.entrar(loja, "larica") if quem == "ladrao" else Bigode.entrar(loja, "sabotar", "turista")
		no.global_position = Vector3(0, 0, 2.4)
		await esperar(0.1)
		var de := no.global_position
		_encarar(loja.jogador, no)
		Golpe.acertar(loja.jogador, "vassoura", _vassoura())
		checar(no.has_meta(Tombo.META), "%s voa" % quem)
		var r := await _assistir(no, no._corpo)
		if not is_instance_valid(no):
			checar(true, "%s foi embora" % quem)
			continue
		checar(no.global_position.distance_to(de) > 1.0, "%s acorda onde caiu (%.1f m dali)" % [quem, no.global_position.distance_to(de)])
		checar(no._corpo.transform.origin.length() < 0.05 and no.is_processing(), "%s de pé de novo" % quem)
		var p := no.global_position
		await esperar(4.0)
		checar(not is_instance_valid(no) or no.global_position.distance_to(p) > 0.3 or no.estado != "tonto", "%s segue a vida" % quem)
		loja.queue_free()
		await get_tree().process_frame


func _boliche() -> void:
	var loja := await nova_loja()
	var todos := []
	for i in 3:
		var c := freguesa(loja)
		c.fixo = {}
		c.crianca = false
		c.global_position = Vector3(-1.5 + 1.0 * i, 0, 3.0)
		c._rota.clear()
		c.estado = "esperando"
		todos.append([c, c._corpo.transform, c.global_position])
	await esperar(0.1)
	for t in todos:
		t[2] = (t[0] as Cliente).global_position
	Pancada.em(loja, todos[0][0], {"tipo": "vassoura"}, Vector3(6, 0, 0), 1.0, loja.jogador)
	await esperar(0.9)
	var caidos := todos.filter(func(t): return t[0].has_meta(Tombo.META)).size()
	checar(caidos >= 2, "um derruba o outro (%d no chão)" % caidos)
	await esperar(9.0)
	checar(todos.all(func(t): return not is_instance_valid(t[0]) or t[0].estado == "saindo" or _voltou(t[0], t[0]._corpo, t[1])), "todos de volta, de pé")
	checar(Tombo.agora == 0, "nenhum tombo pendurado")


func _parede() -> void:
	var loja := await nova_loja()
	var c := freguesa(loja)
	c.fixo = {}
	c.crianca = false
	var area := loja.retangulo_lote()
	var pior := 0.0
	for k in 12:  # pra todo lado, encostado nas paredes
		if not is_instance_valid(c) or c.estado == "saindo":
			c = freguesa(loja)
			c.fixo = {}
			c.crianca = false
		var a := TAU * k / 12.0
		c.global_position = loja.ponto_livre_perto(Vector3(cos(a) * 6.0, 0, sin(a) * 5.0))
		c._rota.clear()
		c.set_meta("pancadas", 0.0)
		c.paciencia = 60.0
		await get_tree().process_frame
		var t := Tombo.derrubar(loja, c, Vector3(cos(a), 0, sin(a)), 2.4)
		var fora := 0.0
		while is_instance_valid(t) and is_instance_valid(c):
			var p := Vector2(t._p.x, t._p.z)
			if not area.grow(0.1).has_point(p) and absf(p.x - loja.porta_entrada.x) > 1.6:  # voar pela porta aberta pode (e tem graça)
				fora = maxf(fora, p.distance_to(p.clamp(area.position, area.end)))
			if t.fase == "escorrega":
				t._total = Tombo.TETO  # já caiu: adianta
			await get_tree().process_frame
		if fora > 1.0:
			print("    pra %d°, saiu %.1f m de %s" % [rad_to_deg(a), fora, c.global_position if is_instance_valid(c) else Vector3.ZERO])
		pior = maxf(pior, fora)
	checar(pior < 0.6, "a parede segura (escapou no máximo %.1f m)" % pior)
	checar(Tombo.agora == 0, "ninguém pendurado")


func _malabarismo() -> void:
	var loja := await nova_loja()
	var c := freguesa(loja)
	c.fixo = {"familia": "x"}  # não vai embora no meio da conta
	c.crianca = false
	await esperar(0.1)
	var base := c._corpo.transform
	for k in 12:
		Pancada.em(loja, c, {"tipo": "vassoura"}, Vector3(6, 0, 0).rotated(Vector3.UP, k), 1.0, loja.jogador)
		await esperar(0.25)
	checar(c.has_meta(Tombo.META) and (c.get_meta(Tombo.META) as Tombo).vezes == 12, "doze pancadas seguidas")
	var r := await _assistir(c, c._corpo)
	checar(float(r[0]) < 10.0 and _voltou(c, c._corpo, base), "e ainda assim volta inteiro")


func _crianca() -> void:
	var loja := await nova_loja()
	var c := freguesa(loja)
	c.crianca = true
	var rep := Jogo.reputacao
	Pancada.em(loja, c, {"tipo": "vassoura"}, Vector3(6, 0, 0), 1.0, loja.jogador)
	checar(not c.has_meta(Tombo.META) and Jogo.reputacao == rep and not c.has_meta("pancadas"), "criança desvia rindo")


func _rua() -> void:
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	var loja := await nova_loja()
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var vida := loja.vida
	if vida == null:
		checar(false, "cidade ligada tem vida")
		return
	var j := loja.jogador
	j.global_position = Vector3(6, 0.05, 13.0)
	await esperar(3.0)
	var p: Pessoa = null
	for g: Pessoa in vida.povo.gente:
		if g.visivel() and not g.crianca and g.deitar == 0.0 and g.dist < 40.0 and (p == null or g.dist < p.dist):
			p = g
	checar(p != null, "tem gente na rua")
	if p != null:
		var onde := vida.no_mundo(p.pos, p.y)
		j.global_position = onde + Vector3(0, 0.1, 1.2)
		j.rotation.y = 0.0
		j.segurar({"tipo": "vassoura"})
		var n := Golpe.acertar(j, "vassoura", _vassoura())
		# passou alguém ainda mais perto? é essa pessoa que voa, e ninguém mais
		var voou: Array = (vida.povo.gente + vida.praia.gente).filter(func(q): return q.cambalhota != null)
		checar(n > 0 and voou.size() == 1, "pedestre leva a dele")
		if voou.size() == 1 and voou[0] != p:
			var dele := vida.no_mundo(voou[0].pos, voou[0].y).distance_to(j.global_position)
			checar(dele <= vida.no_mundo(p.pos, p.y).distance_to(j.global_position) + 0.01, "e é quem está mais perto")
			p = voou[0]
		var alto := 0.0
		for k in 40:
			await get_tree().process_frame
			alto = maxf(alto, p.transform().origin.y - p.y)
		checar(alto > 0.5, "e sai do chão (%.1f m)" % alto)
		await esperar(3.2)
		checar(p.cambalhota == null and p.transform().origin.distance_to(Vector3(p.pos.x, p.y, p.pos.y)) < 0.01, "volta a andar de onde estava")
	var c: Carro = null
	for k: Carro in vida.transito.carros:
		if k.dist < 30.0:
			c = k
			break
	if c == null and not vida.estacionados.is_empty():
		var e: Array = vida.estacionados[0]
		j.global_position = vida.no_mundo(Vector2(e[0].x, e[0].y)) + Vector3(0, 0.1, 2.6)
		j.rotation.y = 0.0
		Golpe.acertar(j, "vassoura", _vassoura())
		checar(not vida.petelecos.is_empty(), "carro parado dá cambalhota")
		await esperar(2.0)
		checar(vida.petelecos.is_empty(), "e pousa na mesma vaga")
	elif c != null:
		j.global_position = vida.no_mundo(c.meio()) + Vector3(0, 0.1, 2.0)
		j.rotation.y = 0.0
		Golpe.acertar(j, "vassoura", _vassoura())
		checar(c.cambalhota != null, "carro andando dá cambalhota")
		var s := c.s
		await esperar(0.5)
		checar(c.transform().origin.y > 0.4, "sobe %.1f m" % c.transform().origin.y)
		checar(absf(c.s - s) < 0.5, "e a rota espera")
		await esperar(4.0)
		checar(c.cambalhota == null, "pousa e segue viagem")


func _movel() -> void:
	var loja := await nova_loja()
	var o: ObjetoLoja = null
	for q: ObjetoLoja in loja.pecas:
		if Golpe._pula(loja, q):
			o = q
			break
	checar(o != null, "tem móvel leve na loja")
	if o == null:
		return
	var base := o.transform
	_encarar(loja.jogador, o, Vector3(0, 0, 1.2))
	Golpe.acertar(loja.jogador, "vassoura", _vassoura())
	checar(o.has_meta("cambalhota"), "o móvel pula")
	await esperar(0.3)
	checar(o.position.y > base.origin.y + 0.15, "sai do chão")
	await esperar(1.0)
	checar(o.transform.is_equal_approx(base) and not o.has_meta("cambalhota"), "e cai no mesmo lugar")


## A pessoa some (ou o dia acaba) com o corpo no ar.
func _some_no_ar() -> void:
	var loja := await nova_loja()
	var c := freguesa(loja)
	c.crianca = false
	Tombo.derrubar(loja, c, Vector3.RIGHT, 1.0)
	await esperar(0.2)
	loja.clientes.erase(c)
	loja.fila_pedido.erase(c)
	c.queue_free()
	await esperar(0.3)
	checar(Tombo.agora == 0, "sumiu no meio: o tombo acaba junto")
	var c2 := freguesa(loja)
	c2.crianca = false
	var base := c2._corpo.transform
	var t := Tombo.derrubar(loja, c2, Vector3.RIGHT, 1.0)
	await esperar(0.2)
	t.queue_free()
	await esperar(0.1)
	checar(_voltou(c2, c2._corpo, base), "tombo cortado: tudo no lugar na hora")


func _custo() -> void:
	var loja := await nova_loja()
	var cs := []
	for i in 5:
		var c := freguesa(loja)
		c.fixo = {}
		c.crianca = false
		c.global_position = Vector3(-4 + 2 * i, 0, 3)
		cs.append(c)
	await esperar(0.2)
	var a := Time.get_ticks_usec()
	for c in cs:
		Pancada.em(loja, c, {"tipo": "vassoura"}, Vector3(0, 0, 6), 1.0, loja.jogador)
	var b := Time.get_ticks_usec()
	var ts := loja.get_children().filter(func(n): return n is Tombo)
	var soma := 0
	for k in 30:
		await get_tree().process_frame
		for t: Tombo in ts:
			if is_instance_valid(t) and not t._acabou:
				var x := Time.get_ticks_usec()
				t._process(0.016)
				soma += Time.get_ticks_usec() - x
	print("  pancada em 5: %.2f ms no total; cada tombo %.3f ms por quadro" % [(b - a) / 1000.0, soma / 150.0 / 1000.0])
	checar((b - a) / 5000.0 < 8.0, "a pancada cabe num quadro")
