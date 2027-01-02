extends "res://tests/caso.gd"
## As encomendas grandes dos Correios de ponta a ponta: chegam na calçada, são avaliadas, desmontadas, protegidas e amarradas com o
## mouse de verdade (RoboOficina), vão no carrinho, entram no caminhão, a carga é arrumada, o jogador dirige no teclado, estaciona, abre
## o baú, entrega e recebe. Mais o estrago, o que não cabe, salvar e carregar.
## godot --headless --fixed-fps 60 res://tests/teste_volumes.tscn [-- _nome_da_prova ...]

var loja: LojaCorreios
var robo: RoboOficina


func provas() -> Array:
	return [_regras, _materiais, _no_bau, _preparar_todos, _sem_capricho, _carregar, _dirigir, _entregar, _quebrar, _salvar]


func _abrir(rua := false) -> void:
	for l in get_children():
		if l is Loja:
			l.queue_free()
	await get_tree().process_frame
	Dados.config["cidade"] = {"ligada": rua, "perto": 170.0}
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = 12
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 9000.0
	Jogo.nivel = 9
	Jogo.xp = Jogo.xp_do_nivel(9)
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	var id: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": "cor_bairro", "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	Imperio.trocar(id)
	loja = Negocio.nova_loja()
	add_child(loja)
	await esperar(1.0 if rua else 0.3)
	loja._proximo_cliente = 9999.0
	for p in Correio.em("chao"):
		Correio.tirar(p)
	if robo == null:
		robo = RoboOficina.new()
		add_child(robo)


func _nova(cont: String) -> Dictionary:
	var p := Correio.receber(Correio.sortear(loja._rng, cont, "bairro"))
	p["nota"] = 4.0
	loja.por_no_balcao(p, null)
	return p


## Já pronta, sem passar pelos gestos.
func _pronta(cont: String) -> Dictionary:
	var p := _nova(cont)
	p.merge(Volume.pronta(p), true)
	return p


func _jogar(limite := 60) -> bool:
	robo.tela = loja._tela_aberta
	var t: TelaCorreio = loja._tela_aberta
	var q0 := Engine.get_process_frames()
	while is_instance_valid(t) and not t._fechando:
		if Engine.get_process_frames() - q0 > limite * 60:
			print("    parou em ", t.palco.mini.passo if t.palco != null else "?", " ", t.palco.mini.get("fez"), " ", t.palco.mini.erros)
			return false
		if not robo.vivo():
			await get_tree().process_frame
			continue
		var m: MiniOficina = t.palco.mini
		if not m.has_meta("chegou"):
			m.set_meta("chegou", true)
			for k in 30:
				await get_tree().process_frame
			continue
		await robo._jogada(m)
		await get_tree().process_frame
	return true


func _no_mundo(p: Dictionary) -> PacoteSolto:
	return loja._soltos.get(int(p["id"]))


func _medir(p: Dictionary) -> AABB:
	var modelo := Volume.visual(p)
	var caixa := Forma.medida(modelo)
	modelo.free()
	return caixa


func _regras() -> void:
	await _abrir()
	checar(Volume.todos().size() == 29, "vinte e nove encomendas grandes")
	var vistos := {}
	for c: String in Volume.todos():
		var p := Correio.sortear(loja._rng, c, "bairro")
		vistos[str(Volume.medida(p))] = true
		var cx := _medir(p)
		var m := Volume.medida(p)
		checar((cx.size - m).abs().x < 0.12 and (cx.size - m).abs().y < 0.12 and (cx.size - m).abs().z < 0.16 and absf(cx.position.y) < 0.02, "%s: o modelo tem a medida que o jogo usa (%s x %s) e pisa no chão" % [c, cx.size.snappedf(0.01), m])
		checar(float(p["preco"]) > 30.0 and Correio.gigante(p) and Correio.sem_caixa(p), "%s: %.0f kg, frete R$ %.2f" % [c, p["peso"], p["preco"]])
	checar(vistos.size() == Volume.todos().size(), "cada uma com a sua medida")
	var fragil := {"cont": "geladeira", "fragil": true, "protege": 0.0, "cinta": 0.3}
	var boa := {"cont": "geladeira", "fragil": true, "protege": 1.0, "cinta": 1.0}
	Volume.sacudir(fragil, 1.0)
	Volume.sacudir(boa, 1.0, "perfeito")
	checar(fragil["dano"] > boa["dano"] * 4.0, "a mesma batida: nua %.2f, bem preparada %.2f" % [fragil["dano"], boa["dano"]])
	for p: Dictionary in Correio.pacotes().values():
		checar(not Volume.eh(p), "a unidade não nasce com encomenda grande")


## Cada coisa do material dela, escrito na malha.
func _materiais() -> void:
	await _abrir()
	var quer := {"sofa": Materia.TECIDO, "geladeira": Materia.METAL, "mesa": Materia.MADEIRA, "piano": Materia.MADEIRA, "bicicleta": Materia.PALHA, "televisao": Materia.TINTA, "escultura": Materia.PEDRA,
		"colchao": Materia.TECIDO, "cama": Materia.MADEIRA, "guarda_roupa": Materia.MADEIRA, "lavadora": Materia.METAL, "fogao": Materia.METAL, "pebolim": Materia.MADEIRA,
		"aquario": Materia.PEDRA, "contrabaixo": Materia.MADEIRA, "carrossel": Materia.TINTA}
	for cont: String in quer:
		var parte := Volume.parte("coisa_" + cont)
		var tem := _materias(parte.mesh)
		parte.free()
		checar(tem.has(quer[cont]) and (cont in ["mesa", "piano", "sofa", "aquario"] or quer[cont] == Materia.MADEIRA or not tem.has(Materia.MADEIRA)), "%s: matérias %s" % [cont, tem.keys()])
	var cinta := Volume.cinta(Vector3.ONE, 0.0)
	checar(_materias((cinta.get_child(0) as MeshInstance3D).mesh).keys() == [Materia.TECIDO, Materia.METAL], "cinta de pano com catraca de metal")
	cinta.free()
	var canto := Volume.protecao(["canto", 0, 0, 0, 0.1, 0.1, 0.1])
	checar(not _materias((canto.get_child(0) as MeshInstance3D).mesh).has(Materia.MADEIRA), "cantoneira de papelão não vira madeira")
	canto.free()


func _materias(m: Mesh) -> Dictionary:
	var r := {}
	for s in m.get_surface_count():
		if Materia.e_paleta(m.surface_get_material(s)):
			for uv: Vector2 in m.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]:
				r[int(uv.x)] = true
	return r


## Qualquer par que o jogo aceita fica dentro do baú, sem furar o teto nem entrar um no outro.
func _no_bau() -> void:
	await _abrir()
	var ruins := []
	var n := 0
	for a: String in Volume.todos():
		for b: String in Volume.todos():
			var par := [_pronta(a), _pronta(b)]
			if MiniCarga.cabem(par) and Volume.entram(par, str(Correio.veiculo()["modelo"])):
				for trocado in [false, true]:
					par[0]["casa"] = [0 if not trocado else Volume.COLUNAS - Volume.casas(par[0]).x, 0]
					par[1]["casa"] = [Volume.casas(par[0]).x if not trocado else 0, 0]
					n += 1
					var modelo := str(Correio.veiculo()["modelo"])
					var bau: Array = Volume.carro(modelo)["bau"]
					var xf := Volume.arrumacao(par, modelo)
					var cx := []
					for i in 2:
						var m := Volume.medida(par[i])
						cx.append(AABB(xf[i].origin - Vector3(m.x / 2.0, 0, m.z / 2.0), m))
						if cx[i].end.y > float(bau[2]) + float(bau[3]) + 0.01 or cx[i].position.x < float(bau[0]) - 0.01 or cx[i].end.x > float(bau[1]) + 0.01:
							ruins.append("%s+%s fora" % [a, b])
					if (cx[0] as AABB).grow(-0.01).intersects((cx[1] as AABB).grow(-0.01)):
						ruins.append("%s+%s dentro um do outro" % [a, b])
			for p in par:
				Correio.tirar(p)
	checar(n > 50 and ruins.is_empty(), "%d arrumações de duas grandes dentro do baú %s" % [n, ruins])
	# duas grandes e as caixas pequenas em volta: cada caixa apoiada em alguma coisa, dentro do baú
	loja._rng.seed = 306006
	var lista := [_pronta("sofa"), _pronta("geladeira")]
	for i in 8:
		var q := Correio.receber(Correio.sortear(loja._rng, "globo" if i < 5 else "", "bairro", true))
		Correio.embalar(q, q["tam"], true, "bom", "bairro")
		lista.append(q)
	var bau: Array = Volume.carro("van_postal")["bau"]
	var ms := 0.0
	var voando := []
	for vez in 30:  # da segunda em diante, com as caixas jogadas em qualquer casa do tabuleiro
		if vez > 0:
			lista[0]["casa"] = [vez % 2, 0]
			lista[1]["casa"] = [5 + vez / 2 % 2, 0]
			for i in range(2, lista.size()):
				lista[i]["casa"] = [loja._rng.randi() % 8, loja._rng.randi() % 4]
		var t0 := Time.get_ticks_usec()
		var xf := Volume.arrumacao(lista, "van_postal")
		ms = maxf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
		for i in lista.size():
			var m := Correio.medida(lista[i])
			var y: float = xf[i].origin.y - float(bau[2])
			if y + m.y > float(bau[3]) + 0.01:
				voando.append("%d fura o teto" % i)
			elif y > 0.01:
				var apoiada := false
				for k in lista.size():
					var o := Correio.medida(lista[k])
					var d: Vector3 = (xf[i].origin - xf[k].origin).abs()
					if k != i and d.x < o.x / 2.0 + 0.05 and d.z < o.z / 2.0 + 0.05 and xf[i].origin.y > xf[k].origin.y:
						apoiada = true
				if not apoiada:
					voando.append("%d flutua" % i)
	checar(voando.is_empty(), "sofá, geladeira e 8 caixas em 30 arrumações: nada flutua nem fura o teto %s (conta em até %.0f ms)" % [voando, ms])


## SO=lavadora,fogao no ambiente: só essas.
func _preparar_todos() -> void:
	await _abrir()
	var so := OS.get_environment("SO").split(",", false)
	for c: String in Volume.todos().filter(func(x): return so.is_empty() or x in so):
		var p := _nova(c)
		await esperar(0.1)
		var s := _no_mundo(p)
		checar(s != null and s.acao(loja.jogador).contains("Preparar"), "%s na calçada: %s" % [c, s.acao(loja.jogador) if s != null else "?"])
		s.interagir(loja.jogador)
		checar(loja._tela_aberta is TelaCorreio, "abre o trabalho em volta dela")
		var jogou := await _jogar()
		checar(jogou, "%s: do avaliar ao fecho, no mouse" % c)
		checar(p["etapa"] == "pronto" and float(p.get("protege", 0.0)) >= 0.99 and float(p.get("cinta", 0.0)) > 0.7, "pronta: proteção %.2f, firme %.2f, %s" % [p.get("protege", 0), p.get("cinta", 0), Volume.fecho(p)])
		checar(bool(p.get("vacuo", false)) == (Volume.fecho(p) == "vacuo") and (p.get("travas", []) as Array).size() == (Volume.item(p).get("travas", []) as Array).size(), "portas travadas e saco sem ar só em quem pede")
		checar(bool(p.get("solto", false)) == Volume.desmonta(p) and bool(p.get("engradado", false)) == Volume.engrada(p), "desmontada e engradada só quem precisa")
		if loja.tem_tela_aberta():
			loja.fechar_tela()
		Correio.tirar(p)
		await esperar(0.1)


func _sem_capricho() -> void:
	await _abrir()
	var p := _nova("sofa")
	await esperar(0.1)
	_no_mundo(p).interagir(loja.jogador)
	await esperar(0.6)
	loja.fechar_tela()
	await esperar(0.1)
	checar(p["etapa"] == "recebido" and not p.get("reservado", false) and _no_mundo(p) != null, "sair no meio não muda nada")
	var m := MiniProteger.new()
	checar(m is MiniCorreio, "dá pra parar de proteger antes")
	m.free()
	var nua := _pronta("televisao")
	nua.merge({"protege": 0.0, "cinta": 0.35, "engradado": false}, true)
	var pior := 0
	var melhor := 0
	for i in 200:
		var a := nua.duplicate()
		var b := nua.merged({"protege": 1.0, "cinta": 1.0, "engradado": true}, true)
		a["dano"] = 0.0
		b["dano"] = 0.0
		Volume.viagem_sozinha(a, loja._rng)
		Volume.viagem_sozinha(b, loja._rng)
		pior += int(float(a["dano"]) > 0.3)
		melhor += int(float(b["dano"]) > 0.3)
	checar(pior > 100 and melhor == 0, "viagem sozinha: %d%% amassam sem proteção, %d%% com" % [pior / 2, melhor / 2])
	var x := Volume.avaliar({"dano": 0.0, "nota": 5.0, "preco": 80.0, "protege": 1.0}, 200.0)
	var y := Volume.avaliar({"dano": 0.5, "nota": 3.0, "preco": 80.0, "protege": 0.0}, 200.0)
	checar(x["nota"] >= 4.8 and y["nota"] < 2.5 and x["gorjeta"] > y["gorjeta"], "a nota lê o trabalho: %s contra %s" % [x, y])


func _carregar() -> void:
	await _abrir()
	var j := loja.jogador
	var sofa := _pronta("sofa")
	await esperar(0.1)
	var acima := sofa.duplicate()
	acima["peso"] = float(Correio.veiculo()["kg"]) + 0.1
	checar(not Volume.cabe(acima) and not Correio.ha_lugar(acima), "rejeita excesso antes de entrar no baú")
	var anda := j.turbo
	_no_mundo(sofa).interagir(j)
	checar(j.segura("volume") and Carrinho.tem(j) and j.turbo < anda, "vai no carrinho, e anda mais devagar (%.2f)" % j.turbo)
	j.soltar_item()
	await esperar(0.5)
	checar(sofa["onde"] == "chao" and is_equal_approx(j.turbo, anda) and not Carrinho.tem(j), "largar deixa no chão, e o passo volta")
	loja.pegar_volume(j, sofa)
	j.global_position = loja.van.to_global(Vector3(-3.0, 0, 0))
	checar(loja.van.acao(j) == Dados.t("vol_acao_carregar"), "na traseira: " + loja.van.acao(j))
	loja.van.interagir(j)
	checar(sofa["onde"] == "van" and j.mao_vazia() and sofa.has("end"), "entra no caminhão e ganha endereço (%s m)" % sofa.get("longe", "?"))
	var piano := _pronta("piano")
	checar(not Volume.cabe(piano) or MiniCarga.cabem([sofa, piano]), "piano com sofá: %s" % ("cabe" if Volume.cabe(piano) else "não cabe"))
	var gel := _pronta("geladeira")
	checar(Volume.cabe(gel), "a geladeira cabe do lado do sofá")
	loja.van.carregar({"tipo": "volume", "id": gel["id"]})
	checar(not Volume.cabe(piano), "a van leva duas grandes")
	j.global_position = loja.van.to_global(Vector3(-3.0, 0, 0))
	loja.van.interagir(j)
	checar(loja._tela_aberta is TelaDespacho, "duas grandes: abre a ficha do despacho")
	(loja._tela_aberta as TelaDespacho)._arrumar()
	await esperar(0.2)
	var t := loja._tela_aberta as TelaCorreio
	checar(t != null and t.palco.mini is MiniCarga, "e dá pra arrumar a carga")
	robo.tela = t
	var m := t.palco.mini as MiniCarga
	await esperar(0.6)
	while m.progresso() < 1.0:
		var g := m.gesto()
		await robo.arrastar(g[0], g[1], 8)
		await esperar(0.15)
	checar(m.problemas() == 0, "sem peso em cima do frágil nem parada presa")
	t.palco._confirmar()
	await ate(func(): return loja.van.arrumada != "", 4.0)
	checar(loja.van.arrumada == "perfeito" and sofa.has("casa") and gel.has("casa"), "carga arrumada: %s, casas %s e %s" % [loja.van.arrumada, sofa.get("casa"), gel.get("casa")])
	await esperar(0.4)
	if loja.tem_tela_aberta():
		loja.fechar_tela()
	var lugares := Volume.arrumacao([sofa, gel], "van_postal")
	var a := AABB(lugares[0].origin - Volume.medida(sofa) * Vector3(0.5, 0, 0.5), Volume.medida(sofa))
	var b := AABB(lugares[1].origin - Volume.medida(gel) * Vector3(0.5, 0, 0.5), Volume.medida(gel))
	checar(not a.grow(-0.02).intersects(b.grow(-0.02)), "no baú, uma não atravessa a outra")
	for modelo in ["van_postal", "furgao_postal"]:
		var bau: Array = Volume.carro(modelo)["bau"]
		var dentro := AABB(Vector3(bau[0], bau[2] - 0.01, -float(bau[4]) / 2.0), Vector3(float(bau[1]) - float(bau[0]), float(bau[3]) + 0.02, bau[4]))
		for c: String in Volume.todos():
			var p := Correio.sortear(loja._rng, c, "bairro").merged({"id": 1, "solto": Volume.item({"cont": c}).has("soltas"), "engradado": Volume.engrada({"cont": c}), "vacuo": Volume.fecho({"cont": c}) == "vacuo"})
			var l: Transform3D = Volume.arrumacao([p], modelo)[0]
			var cx := AABB(l.origin - Volume.medida(p) * Vector3(0.5, 0, 0.5), Volume.medida(p))
			checar(dentro.grow(0.01).encloses(cx), "%s cabe de verdade no %s" % [c, modelo])


func _segurar(acao: String, sim: bool) -> void:
	if sim:
		Input.action_press(acao)
	else:
		Input.action_release(acao)


func _dirigir() -> void:
	await _abrir(true)
	var j := loja.jogador
	var p := _pronta("sofa")
	loja.van.carregar({"tipo": "volume", "id": p["id"]})
	j.global_position = loja.van.to_global(Vector3(1.2, 0.3, -1.5))
	await get_tree().physics_frame
	checar(loja.van.acao(j) == Dados.t("vol_acao_dirigir"), "na porta da cabine: " + loja.van.acao(j))
	loja.van.interagir(j)
	var c := loja.van.caminhao
	checar(c._trecho["aceleracao"] < c.corpo.ficha()["aceleracao"] and c._trecho["freio"] < CaminhaoJogador.dirigir_cfg()["freio"], "peso do sofá altera arrancada e distância de frenagem")
	checar(j.moto == c and not loja.van.visible and c.piloto == j, "entrou na cabine; o carro parado saiu de cena")
	checar(loja.entrega_local._gente.size() == 1, "um dono esperando no endereço")
	await esperar(0.7)
	loja.vida.ligada = false  # a pista livre: aqui se mede o caminhão, não o trânsito (que é sorteado)
	for carro: StaticBody3D in loja.vida._corpos_carro:
		carro.collision_layer = 0
	var de := j.global_position
	_segurar("mover_frente", true)
	await esperar(2.0)
	checar(c.velocidade > 4.0 and j.global_position.x > de.x + 4.0, "acelera pra frente: %.1f m/s, andou %.1f m" % [c.velocidade, j.global_position.distance_to(de)])
	var y := Chao.altura(loja.get_world_3d().direct_space_state, j.global_position, 1.0, -1.0, [j.get_rid(), c.get_rid()])
	checar(absf(c._apoio.global_position.y - y) < 0.08, "rodas no asfalto (%.2f, chão %.2f)" % [c._apoio.global_position.y, y])
	var rumo := j.rotation.y
	_segurar("mover_direita", true)
	await esperar(0.7)
	_segurar("mover_direita", false)
	checar(wrapf(j.rotation.y - rumo, -PI, PI) < -0.12, "vira pra direita (%.2f rad)" % wrapf(j.rotation.y - rumo, -PI, PI))
	checar(is_zero_approx(c.inclinacao) and not c.grau.ativo, "sem deitar e sem empinar")
	_segurar("mover_frente", false)
	_segurar("freio_moto", true)
	await ate(func(): return absf(c.velocidade) < 0.1, 8.0)
	_segurar("freio_moto", false)
	checar(absf(c.velocidade) < 0.1, "freia até parar")
	_segurar("mover_tras", true)
	await esperar(1.4)
	checar(c.velocidade < -0.5, "e dá ré (%.1f m/s)" % c.velocidade)
	_segurar("mover_tras", false)
	await ate(func(): return absf(c.velocidade) < 0.1, 5.0)
	# uma parede na frente
	var parede := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	(f.shape as BoxShape3D).size = Vector3(8, 4, 0.5)
	parede.add_child(f)
	loja.add_child(parede)
	parede.global_transform = Transform3D(j.global_basis, j.global_position - j.global_basis.z * 9.0 + Vector3(0, 1, 0))
	var antes := float(p.get("dano", 0.0))
	_segurar("mover_frente", true)
	await ate(func(): return float(p.get("dano", 0.0)) > antes + 0.01, 6.0)
	_segurar("mover_frente", false)
	var bico := j.to_global(Vector3(0, 1, -c.comprimento() / 2.0))
	checar(float(p.get("dano", 0.0)) > antes + 0.01, "a batida estraga a carga (%.2f)" % p.get("dano", 0.0))
	checar((parede.global_transform.affine_inverse() * bico).z > 0.0, "e o bico não entra na parede")
	parede.queue_free()
	await ate(func(): return absf(c.velocidade) < 0.1, 5.0)
	c.interagir(j)
	checar(j.moto == null and c.piloto == null, "sai da cabine")
	var meia := c.corpo.medida() / 2.0
	var q := c.to_local(j.global_position)
	checar(absf(q.x) > meia.z or absf(q.z) > meia.x, "do lado de fora (%s)" % q.snappedf(0.1))
	# dentro da loja ele não entra
	checar(not loja.retangulo_lote().has_point(Vector2(c.global_position.x, c.global_position.z)), "e o caminhão ficou na rua")
	# a moto continua a mesma
	loja.moto.subir(j)
	await esperar(0.7)
	checar(j.moto == loja.moto and not j.moto is CaminhaoJogador, "a moto de sempre ainda sobe")
	j.moto.descer()
	# volta pra vaga
	c.global_position = Vector3(VanCorreio.VAGA.x + 1.5, c.global_position.y, VanCorreio.VAGA.z)
	c.subir(j)
	await esperar(0.6)
	c.interagir(j)
	await esperar(0.2)
	checar(loja.van.parada() and loja.van.visible and loja.van.caminhao == null and Correio.na_van() == 1, "perto da vaga, volta a ser o carro da firma com a carga dentro")


func _entregar() -> void:
	await _abrir(true)
	var j := loja.jogador
	var mesa := _pronta("mesa")
	var tv := _pronta("televisao")
	for p in [mesa, tv]:
		checar(Volume.cabe(p), "%s cabe" % p["cont"])
		loja.van.carregar({"tipo": "volume", "id": p["id"]})
	checar(mesa["end"] != tv["end"], "cada uma com um endereço")
	loja.van.dirigir(j)
	var c := loja.van.caminhao
	await esperar(0.6)
	var el := loja.entrega_local
	loja.guia._atualizar_destino(true)
	checar(str(loja.guia.destino.get("ref", "")).begins_with("pacote:"), "o guia do mapa leva até o dono (%s)" % loja.guia.destino.get("ref", "nada"))
	for p: Dictionary in [mesa, tv]:
		var no: Node3D = el._gente[int(p["id"])]
		var dinheiro := Jogo.dinheiro
		var xp := Jogo.xp
		if c.piloto == null:
			c.subir(j)
			await esperar(0.6)
		j.global_position = no.global_position + Vector3(3.2, 0.1, 3.2)
		c.velocidade = 0.0
		await esperar(0.5)
		c.interagir(j)
		await esperar(0.1)
		checar(c.piloto == null, "estacionou a %.0f m do dono" % c.global_position.distance_to(no.global_position))
		checar(el._acao_do_dono(p).begins_with("!"), "de mão vazia o dono espera")
		j.global_position = c.to_global(Vector3(0, 0.1, c.comprimento() / 2.0 + 0.8))
		checar(c.acao(j) == Dados.t("vol_acao_abrir_bau"), "atrás: " + c.acao(j))
		c.interagir(j)
		checar(c.acao(j).begins_with("Descer"), "aberto: " + c.acao(j))
		c.interagir(j)
		checar(j.segura("volume") and int(j.segurando["id"]) == int(p["id"]), "desceu a encomenda certa no carrinho")
		j.global_position = no.global_position + Vector3(1.4, 0.1, 1.2)
		checar(el._acao_do_dono(p) == Dados.t("vol_acao_entregar", {"o": Correio.conteudo(p)}), "pro dono: " + el._acao_do_dono(p))
		el.entregar(p)
		if Volume.desmonta(p):
			checar(loja._tela_aberta is TelaCorreio, "veio desmontada: ele pergunta quem monta")
			var montou := await _jogar(40)
			checar(montou and p.get("montado_la", false), "monta ali mesmo, com as mãos")
			await esperar(0.5)
		checar(Correio.pacote(p["id"]).is_empty() and j.mao_vazia(), "entregue")
		checar(float(el.ultima["nota"]) >= 4.0, "avaliação %s: %s" % [el.ultima["nota"], el.ultima["motivos"]])
		checar(Jogo.dinheiro > dinheiro and Jogo.xp > xp, "paga (R$ %.2f) e dá experiência (+%d)" % [Jogo.dinheiro - dinheiro, Jogo.xp - xp])
	checar(el.a_entregar().is_empty(), "rota feita")


func _quebrar() -> void:
	await _abrir(true)
	var j := loja.jogador
	var p := _pronta("televisao")
	p.merge({"protege": 0.0, "engradado": false, "cinta": 0.3}, true)
	loja.van.carregar({"tipo": "volume", "id": p["id"]})
	loja.van.dirigir(j)
	var c := loja.van.caminhao
	for i in 6:
		c.tranco.emit(1.6, true)
	checar(Volume.quebrada(p), "sem proteção, seis batidas quebram (%.2f)" % p["dano"])
	j.global_position += Vector3(30, 0, 0)
	c.descer()
	loja.pegar_volume(j, p)
	var antes := Jogo.dinheiro
	loja.entrega_local.entregar(p)
	checar(Jogo.dinheiro < antes and loja.entrega_local.ultima["quebrou"], "devolve o frete (R$ %.2f)" % (antes - Jogo.dinheiro))


func _salvar() -> void:
	await _abrir()
	var a := _pronta("mesa")
	a["dano"] = 0.125
	loja.van.carregar({"tipo": "volume", "id": a["id"]})
	a["casa"] = [2, 0]
	var b := _nova("piano")
	Jogo.salvar()
	var copia: Dictionary = a.duplicate(true)
	Correio.pacotes().clear()
	checar(Jogo.carregar(), "carrega o jogo")
	var x := Correio.pacote(copia["id"])
	var y := Correio.pacote(b["id"])
	checar(x["onde"] == "van" and is_equal_approx(float(x["dano"]), 0.125) and x["solto"] and str(x["end"]) == str(copia["end"]) and int(x["casa"][0]) == 2, "a mesa volta no caminhão: desmontada, com o estrago, o endereço e a arrumação")
	checar(y["etapa"] == "recebido" and y["onde"] == "chao", "o piano volta pra calçada, por preparar")
	checar(Volume.sinal(x) == Volume.sinal(copia) or _medir(x).size.distance_to(_medir(copia).size) < 0.01, "e com a mesma cara")
	# despacho automático passa pela mesma conta de estrago
	Correio.despachar(true)
	checar(x["etapa"] == "viagem", "despachada sem o jogador")
	Correio.virar_dia(loja._rng)
	checar(Correio.pacote(copia["id"]).is_empty(), "e chega no dia seguinte")
