extends "res://tests/caso.gd"
## O mapa contra a cidade de verdade: a conta mundo <-> mapa, o chão, as portas, as rotas e o guia. Nada aqui confia no
## desenho: tudo é conferido com raio de física, colisor e nó de porta da cidade montada.
##   godot --headless --fixed-fps 60 res://tests/teste_mapa.tscn -- _contas   (sem nome: roda tudo)

const FILIAL := "terreno07"


func provas() -> Array:
	return [_sem_destino, _contas, _chao, _lugares, _rotas, _bairros, _kitnet, _robo_a_pe, _robo_de_moto, _errou_o_caminho, _filial, _minimapa, _mapa_grande, _toque, _dedo_de_verdade, _salvo]


func _rua(filial := "", ramo := "lanchonete") -> Loja:
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	var loja := await nova_loja(ramo)
	if filial != "":  # compra, constrói, espera a obra e se muda pra lá, como no jogo
		Jogo.dinheiro = 900000.0
		var rng := RandomNumberGenerator.new()
		checar(Imperio.comprar_terreno(filial) and Imperio.construir(filial, "lanchonete"), "compra o %s e constrói" % filial)
		for i in 6:
			Imperio.virar_dia({}, rng)
			Jogo.dia += 1
		loja.queue_free()
		await get_tree().process_frame
		checar(Imperio.trocar(filial), "muda pra filial %s" % Imperio.motivo_trocar(filial))
		loja = Negocio.nova_loja()
		add_child(loja)
		await esperar(0.2)
	loja.ceu.set_process(false)
	await ate(func(): return loja.pronta and loja.cidade != null, 30.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return loja


func _por(loja: Loja, p: Vector3, giro := 0.0) -> void:
	loja.jogador.global_position = p + Vector3.UP * 0.1
	loja.jogador.rotation.y = giro
	loja.jogador.velocity = Vector3.ZERO


func _abrir_bigode(loja: Loja) -> void:
	Jogo.rival = {"aberto": 4, "vitorias": 0, "jogada": "normal"}
	loja._montar_rival()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame


func _na_calcada(loja: Loja) -> Vector3:
	return Vector3(3.0, 0.0, loja.retangulo_lote().end.y + 2.5)


# --- Sem destino, nada do guia aparece ---------------------------------------------------------------

func _guia_na_tela(loja: Loja) -> Array:
	return loja.guia.find_children("*", "GeometryInstance3D", true, false).filter(func(n: GeometryInstance3D) -> bool:
		return n.is_visible_in_tree() and not (n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh.visible_instance_count == 0)).map(func(n): return str(n.name))


## O facho nascia aceso no meio da loja (branco, do chão ao teto) e só sumia depois do primeiro destino.
func _sem_destino() -> void:
	for ramo: String in ["roupas", "lanchonete"]:
		var loja := await _rua("", ramo)
		checar(loja.guia.destino.is_empty() and _guia_na_tela(loja).is_empty(), "%s: abriu sem destino, nada no meio da loja %s" % [ramo, _guia_na_tela(loja)])
		await esperar(1.0)
		checar(_guia_na_tela(loja).is_empty(), "%s: e continua assim" % ramo)
		loja.guia.definir("poi:estadio_1")
		await esperar(0.4)
		checar(loja.guia._facho.visible and loja.guia._facho.global_position.distance_to(loja.guia.destino["pos"]) < 0.5, "%s: com destino, o facho fica lá e não na loja" % ramo)
		loja.guia.cancelar()
		await esperar(0.4)
		checar(_guia_na_tela(loja).is_empty(), "%s: cancelou, some tudo %s" % [ramo, _guia_na_tela(loja)])
		loja.queue_free()
		await get_tree().process_frame


# --- A conta ----------------------------------------------------------------------------------------

func _contas() -> void:
	var loja := await _rua()
	_conferir_contas(loja, "matriz")


func _conferir_contas(loja: Loja, onde: String) -> void:
	var pior := 0.0
	for i in 200:
		var p := Vector3(randf_range(-400, 400), 0.0, randf_range(-300, 500))
		pior = maxf(pior, (MapaCidade.para_o_mundo(MapaCidade.para_o_mapa(p, loja), loja) * Vector3(1, 0, 1)).distance_to(p * Vector3(1, 0, 1)))
	checar(pior < 0.01, "%s: mundo -> mapa -> mundo volta no mesmo lugar (erro %.4f m)" % [onde, pior])
	pior = 0.0
	var marcas: Dictionary = MapaCidade.dados()["marcas"]
	for id: String in marcas:
		if loja.cidade.marcadores.has(id):
			var m: Array = marcas[id]
			pior = maxf(pior, MapaCidade.para_o_mapa(loja.cidade.marcadores[id]["pos"], loja).distance_to(Vector2(m[0], m[2])))
	checar(pior < 0.05, "%s: os %d marcadores da cidade caem no lugar certo do mapa (erro %.3f m)" % [onde, marcas.size(), pior])
	var a := MapaCidade.encaixe(loja)
	var b := MapaCidade.encaixe(null)
	checar(a.origin.distance_to(b.origin) < 0.05 and a.basis.x.distance_to(b.basis.x) < 0.001, "%s: a conta sem a cidade montada dá o mesmo encaixe" % onde)
	# escala e giro: 100 m andados no mundo são 100 m no mapa, pro lado que o corpo está virado
	var ok := true
	for g: float in [0.0, 0.7, PI / 2, 2.6, -1.9]:
		_por(loja, Vector3(20, 0, 30), g)
		var de := MapaCidade.para_o_mapa(loja.jogador.global_position, loja)
		var ate_ := MapaCidade.para_o_mapa(loja.jogador.global_position - loja.jogador.global_basis.z * 100.0, loja)
		ok = ok and absf(de.distance_to(ate_) - 100.0) < 0.05 and absf(angle_difference((ate_ - de).angle(), MapaCidade.rumo_do_jogador(loja))) < 0.01
	checar(ok, "%s: a seta do jogador aponta pra onde ele anda, e a escala é 1 pra 1" % onde)


# --- O chão do mapa é o chão da cidade -----------------------------------------------------------------

## Um corpo parado neste ponto encosta em alguma parede da cidade? (gente e a nossa loja não contam)
func _quem(loja: Loja, q: Vector2, raio: float) -> String:
	var f := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = raio
	c.height = 0.5
	f.shape = c
	f.transform = Transform3D(Basis(), MapaCidade.para_o_mundo(q, loja) + Vector3(0, 1.0, 0))
	return ", ".join(loja.get_world_3d().direct_space_state.intersect_shape(f, 8).map(func(r): return "%s/%s" % [r["collider"].get_parent().name, r["collider"].name]))


func _tapado(loja: Loja, espaco: PhysicsDirectSpaceState3D, p: Vector3, raio: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var f := CylinderShape3D.new()
	f.radius = raio
	f.height = 0.5
	q.shape = f
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
	q.collision_mask = 1
	for r in espaco.intersect_shape(q, 8):
		if r["collider"] is StaticBody3D and (loja.cidade.is_ancestor_of(r["collider"]) or loja.rival != null and loja.rival.is_ancestor_of(r["collider"])):
			return true
	return false


func _chao() -> void:
	var loja := await _rua()
	await _abrir_bigode(loja)
	_conferir_chao(loja, "matriz", 6000)


func _conferir_chao(loja: Loja, onde: String, quantos: int) -> void:
	var espaco := loja.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var certo := {"rua": 0, "rua_total": 0, "parede": 0, "parede_total": 0, "livre": 0, "livre_total": 0}
	var exemplos := []
	for i in quantos:
		var q := Vector2(rng.randf_range(-455, 455), rng.randf_range(-20, 825)).floor() + Vector2(0.5, 0.5)
		var p := MapaCidade.para_o_mundo(q, loja)
		if Cidade.no_lote(p) or loja.cidade.transform.affine_inverse() * p == Vector3.INF:
			continue
		var y := Chao.altura(espaco, p, 1.0, -1.5)
		var c := MapaCidade.chao_em(q)
		if c == MapaCidade.RUA:
			certo["rua_total"] += 1
			if not is_nan(y) and y < -0.12 or MapaCidade.bairro_em(q) == "condominio":
				certo["rua"] += 1
			elif exemplos.size() < 14:
				exemplos.append(["rua", q, y])
		if c == MapaCidade.PAREDE:
			if y < 0.05 and MapaCidade.bairro_em(q) == "parque" and Geometry2D.is_point_in_circle(q, Vector2(-70, 435), 110.0):
				continue  # a água do lago: no mapa é parede porque a rota não passa por dentro dela
			certo["parede_total"] += 1
			if _tapado(loja, espaco, p, 2.5):
				certo["parede"] += 1
			elif exemplos.size() < 14:
				exemplos.append(["parede", q, y])
		else:
			certo["livre_total"] += 1
			if not _tapado(loja, espaco, p, 0.12):
				certo["livre"] += 1
			elif exemplos.size() < 14:
				exemplos.append(["livre", q, y])
	for k: String in ["rua", "parede", "livre"]:
		var f := float(certo[k]) / maxi(certo[k + "_total"], 1)
		checar(f > 0.985, "%s: %s no mapa é %s na cidade: %.2f%% de %d pontos sorteados %s" % [onde, k, k, f * 100.0, certo[k + "_total"], exemplos if f <= 0.985 else ""])


# --- Lugares ------------------------------------------------------------------------------------------

func _lugares() -> void:
	var loja := await _rua()
	await _abrir_bigode(loja)
	var lista := LugaresMapa.todos(loja)
	checar(lista.size() > 60, "o mapa conhece %d lugares" % lista.size())
	var refs := {}
	var sem_nome := []
	var longe := []
	var presos := []
	var espaco := loja.get_world_3d().direct_space_state
	for l: Dictionary in lista:
		refs[l["ref"]] = true
		if str(l["nome"]) == "" or str(l["nome"]).begins_with("mapa_") or str(l["sub"]).begins_with("mapa_"):
			sem_nome.append(l["ref"])
		var de_novo := LugaresMapa.achar(l["ref"], loja)
		if de_novo.is_empty() or (de_novo["pos"] as Vector3).distance_to(l["pos"]) > 0.2:
			longe.append(l["ref"])
		if str(l["cat"]) != "missoes" and _tapado(loja, espaco, l["pos"], 0.25):
			presos.append(l["ref"])
	checar(refs.size() == lista.size(), "cada um com a sua ref")
	checar(sem_nome.is_empty(), "todos com nome %s" % [sem_nome])
	checar(longe.is_empty(), "a ref guardada acha o mesmo lugar %s" % [longe])
	checar(presos.is_empty(), "nenhuma chegada dentro de uma parede %s" % [presos])
	# as portas são os nós que o jogador toca
	for id: String in loja.casas.portas:
		var porta := loja.casas.portas[id] as Node3D
		var l := LugaresMapa.achar("casa:" + id, loja)
		checar((l["pos"] as Vector3).distance_to(porta.global_position) < 1.0, "%s: o pino está na porta de verdade" % id)
		var mapa := MapaCidade.para_o_mapa(porta.global_position, loja)
		var predio: Dictionary = Casa.moradia(id)["predio"]
		checar(mapa.distance_to(Vector2(predio["x"], -float(predio["y"]))) < 9.0, "%s: e a porta está no prédio dela (%.1f m do meio)" % [id, mapa.distance_to(Vector2(predio["x"], -float(predio["y"])))])
	# o que a lista chama de shopping, farmácia... é o prédio que está ali
	var pecas := {}
	for it: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))["lojas"]:
		pecas[it["nome"]] = Vector2(it["x"], -float(it["y"]))
	for l: Dictionary in MapaCidade.dados()["lugares"]:
		if pecas.has(l["modelo"]):
			var no := loja.cidade.find_child(str(l["modelo"]), true, false) as Node3D
			checar(no != null and MapaCidade.para_o_mapa(no.global_position, loja).distance_to(Vector2(l["pos"][0], l["pos"][1])) < 0.5, "%s: em cima do prédio %s" % [l["nome"], l["modelo"]])
	var b := LugaresMapa.achar("poi:bigode_1", loja)
	print("    bigode: ", b.get("pos"), " porta ", loja.rival.to_global(Vector3(0, 0, Rival.FRENTE)))
	checar(not b.is_empty() and (b["pos"] as Vector3).distance_to(loja.rival.to_global(Vector3(0, 0, Rival.FRENTE))) < 7.0, "a Bigode Lanches está na porta dela")


# --- Rotas ---------------------------------------------------------------------------------------------

## A linha da rota na física: em nenhum trecho um corpo de 0,5 m bate num prédio.
func _atravessa(loja: Loja, pts: PackedVector2Array) -> Vector2:
	var espaco := loja.get_world_3d().direct_space_state
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var n := maxi(1, ceili(a.distance_to(pts[i]) / 1.0))
		for k in n + 1:
			var q := a.lerp(pts[i], float(k) / n)
			if i == pts.size() - 1 and k == n or q.distance_to(pts[-1]) < 1.2 or q.distance_to(pts[0]) < 1.2:
				continue
			if _tapado(loja, espaco, MapaCidade.para_o_mundo(q, loja), 0.22):
				return q
	return Vector2.INF


func _conferir_rotas(loja: Loja, onde: String, destinos: Array) -> void:
	var ini := MapaCidade.para_o_mapa(Vector3(0, 0, loja.retangulo_lote().end.y + 1.0), loja)
	var lote := Guia.lotes_no_mapa(loja)
	var sem := []
	var fora := []
	var bate := []
	var torta := []
	var t0 := Time.get_ticks_usec()
	var pior := 0
	for d: Array in destinos:
		var fim := MapaCidade.para_o_mapa(d[1], loja)
		var t1 := Time.get_ticks_usec()
		var r := RuasCidade.rota(ini, fim, lote)
		pior = maxi(pior, Time.get_ticks_usec() - t1)
		if r.is_empty():
			sem.append(d[0])
			continue
		var pts: PackedVector2Array = r["pts"]
		if pts[0].distance_to(ini) > 1.0 or pts[-1].distance_to(fim) > 1.0:
			fora.append(d[0])
		var x := _atravessa(loja, pts)
		if x != Vector2.INF:
			bate.append([d[0], x, _quem(loja, x, 0.3)])
		if float(r["m"]) > ini.distance_to(fim) * 2.6 + 60.0:
			torta.append([d[0], roundi(r["m"]), roundi(ini.distance_to(fim))])
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxi(destinos.size(), 1)
	checar(sem.is_empty(), "%s: tem caminho pros %d destinos %s" % [onde, destinos.size(), sem])
	checar(fora.is_empty(), "%s: a rota começa na loja e acaba na porta %s" % [onde, fora])
	checar(bate.is_empty(), "%s: nenhuma rota atravessa parede (conferido na física) %s" % [onde, bate])
	checar(torta.is_empty(), "%s: nenhuma dá volta à toa %s" % [onde, torta])
	print("    (a rota mais cara levou %.1f ms; com a conferência, %.1f ms cada)" % [pior / 1000.0, ms])


func _destinos(loja: Loja) -> Array:
	var r := LugaresMapa.todos(loja).map(func(l): return [l["ref"], l["pos"]])
	for e: Dictionary in loja.delivery.enderecos():
		r.append([e["id"], e["pos"]])
	return r


func _rotas() -> void:
	var loja := await _rua()
	_conferir_rotas(loja, "matriz", _destinos(loja))
	# de um lugar qualquer pra outro
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lista := _destinos(loja)
	var ruins := []
	for i in 40:
		var a: Array = lista[rng.randi() % lista.size()]
		var b: Array = lista[rng.randi() % lista.size()]
		var r := RuasCidade.rota(MapaCidade.para_o_mapa(a[1], loja), MapaCidade.para_o_mapa(b[1], loja), Guia.lotes_no_mapa(loja))
		var x := _atravessa(loja, r["pts"]) if not r.is_empty() else Vector2.ZERO
		if x != Vector2.INF:
			ruins.append([a[0], b[0], x, _quem(loja, x, 0.3), r["pts"][0] if not r.is_empty() else null, r["pts"][-1] if not r.is_empty() else null])
	checar(ruins.is_empty(), "e de qualquer lugar pra qualquer outro (40 pares) %s" % [ruins])
	# as ruas da malha são asfalto de verdade
	var espaco := loja.get_world_3d().direct_space_state
	var total := 0
	var asfalto := 0
	for t: Array in RuasCidade.trechos():
		for k in 3:
			var q := (t[0] as Vector2).lerp(t[1], 0.25 + 0.25 * k)
			if absf(q.x) > 455 or Cidade.no_lote(MapaCidade.para_o_mundo(q, loja)):
				continue
			total += 1
			var y := Chao.altura(espaco, MapaCidade.para_o_mundo(q, loja), 1.0, -1.5)
			if not is_nan(y) and (y < -0.12 or str(t[4]).begins_with("alameda") or str(t[4]).begins_with("rotatoria")):
				asfalto += 1
	checar(float(asfalto) / total > 0.97, "o eixo das ruas está em cima do asfalto: %d de %d" % [asfalto, total])


func _bairros() -> void:
	var loja := await _rua()
	checar(MapaCidade.bairro_em(MapaCidade.para_o_mapa(_na_calcada(loja), loja)) in ["centro", "centro_sul"], "a loja fica no Centro")
	var errados := []
	var perto := 0
	for id: String in Imperio.terrenos():
		var b := MapaCidade.bairro_em(MapaCidade.para_o_mapa(loja.cidade.marcadores[id]["pos"], loja))
		if b != str(Imperio.terreno(id)["bairro"]):
			errados.append([id, b, Imperio.terreno(id)["bairro"]])
		perto += 1
	checar(errados.size() <= 1, "o bairro do mapa é o da escritura dos %d lotes %s" % [perto, errados])
	var nomes := {}
	for id: String in MapaCidade.dados()["bairros"]:
		nomes[Dados.t("bairro_" + id)] = true
	checar(nomes.size() == 12 and not nomes.keys().any(func(n): return str(n).begins_with("bairro_")), "os 12 bairros têm nome")


# --- A chave da kitnet --------------------------------------------------------------------------------

func _bilhete(loja: Loja) -> void:
	CmdCasa.bilhete(loja)
	await get_tree().physics_frame
	await get_tree().physics_frame


func _kitnet() -> void:
	var loja := await _rua()
	await _bilhete(loja)
	checar(loja.casas._bilhete != null, "o bilhete da Dona Lurdes está na calçada da loja")
	loja.guia._atualizar_destino(true)
	checar(loja.guia.destino.is_empty() or loja.guia.destino["ref"] != "casa:kitnet", "antes de ler, o mapa ainda não aponta a kitnet")
	(loja.casas._bilhete.find_child("Ponto", true, false) as PontoToque if loja.casas._bilhete.find_child("Ponto", true, false) != null else loja.casas._bilhete.get_children().filter(func(n): return n is PontoToque)[0]).interagir(loja.jogador)
	await esperar(0.3)
	var g := loja.guia
	var porta := loja.casas.portas["kitnet"] as Node3D
	checar(g.destino.get("ref", "") == "casa:kitnet" and not g.automatico, "leu o bilhete: a kitnet vira o destino na hora")
	checar((g.destino["pos"] as Vector3).distance_to(porta.global_position) < 1.0, "o pino fica na porta da kitnet, não no meio do prédio")
	checar(str(g.destino["nome"]) == Dados.t("casa_nome_kitnet"), "com o nome: %s" % g.destino["nome"])
	checar(not g.rota.is_empty() and float(g.rota["m"]) > 150.0 and g.falta() > 150.0, "com a rota pelas ruas: %d m (em linha reta, %d m)" % [roundi(g.falta()), roundi(loja.jogador.global_position.distance_to(porta.global_position))])
	checar(_atravessa(loja, g.rota["pts"]) == Vector2.INF, "sem atravessar prédio")
	checar(g._facho.visible and g._facho.global_position.distance_to(porta.global_position) < 1.2, "o facho de luz sobe da porta, e se vê daqui (%d m)" % roundi(g._facho.global_position.distance_to(loja.jogador.global_position)))
	checar(g._setas.multimesh.visible_instance_count >= 8, "%d setas no asfalto" % g._setas.multimesh.visible_instance_count)
	checar(LugaresMapa.todos(loja).any(func(l): return l["ref"] == "casa:kitnet" and l["peso"] == 3), "e ela está no mapa grande")
	# parar de seguir e voltar a seguir
	g.cancelar()
	checar(g.destino.is_empty(), "dá pra parar de seguir")
	g.definir("casa:kitnet")
	checar(g.destino["ref"] == "casa:kitnet", "e escolher de novo no mapa")
	# entrou: acabou
	_por(loja, porta.to_global(Vector3(0, 0, 1.5)))
	await esperar(0.4)
	checar(not g.destino.is_empty(), "na porta o destino continua, até entrar")
	await loja.casas.entrar(loja.jogador)
	await esperar(0.4)
	checar(g.destino.get("ref", "") != "casa:kitnet", "entrou em casa: a rota some (%s)" % [g.destino.get("ref", "")])


## Anda como o jogador anda: olha pro próximo ponto da rota e empurra o direcional.
func _seguir(loja: Loja, limite: float, de_moto: bool) -> Dictionary:
	var g := loja.guia
	var j := loja.jogador
	var antes := j.global_position
	var andou := 0.0
	var refez := 0
	var rota_de_antes: Dictionary = g.rota
	var quadros := 0
	var maximo := int(limite * 60.0)
	var distancias := []
	var subiu := 0
	while quadros < maximo and not g.destino.is_empty() and g._reta() > (4.5 if de_moto else 1.6):
		var pts := g.adiante()
		var longe := clampf(loja.moto.kmh() / 3.6 * 0.55, 4.0, 9.0) if de_moto else 1.6
		var alvo := MapaCidade.para_o_mundo(RuasCidade.ponto_a(pts, longe) if pts.size() > 1 else MapaCidade.para_o_mapa(g.destino["pos"], loja), loja)
		var quem: Node3D = loja.moto if de_moto else j
		var d := (alvo - quem.global_position) * Vector3(1, 0, 1)
		var giro := atan2(-d.x, -d.z)
		if de_moto:
			var erro := angle_difference(j.rotation.y, giro)
			var v := loja.moto.kmh() / 3.6
			var quero := clampf(minf(9.0 - absf(erro) * 9.0, g.falta() * 0.45), 2.2, 9.0)
			j.mover_toque = Vector2(clampf(-erro * 2.4, -1.0, 1.0), -1.0 if v < quero else (0.6 if v > quero + 1.5 else 0.0))
		else:
			j.rotation.y = giro
			j.mover_toque = Vector2(0, -1)
		await get_tree().physics_frame
		quadros += 1
		andou += (j.global_position - antes).length()
		antes = j.global_position
		if not is_same(g.rota, rota_de_antes):
			rota_de_antes = g.rota
			refez += 1
		if quadros % 60 == 0:
			if not distancias.is_empty() and g.falta() > float(distancias[-1]) + 3.0:
				subiu += 1
			distancias.append(g.falta())
	j.mover_toque = Vector2.ZERO
	return {"s": quadros / 60.0, "andou": andou, "refez": refez, "falta": g._reta() if not g.destino.is_empty() else 0.0, "subiu": subiu}


func _robo_a_pe() -> void:
	var loja := await _rua()
	await _bilhete(loja)
	loja.casas._ler_bilhete(loja.jogador)
	await esperar(0.2)
	var total := loja.guia.falta()
	var r := await _seguir(loja, 220.0, false)
	checar(float(r["falta"]) <= 1.7, "a pé, seguindo só as setas, chega na porta da kitnet (%.0f s, %.0f m; faltou %.1f m)" % [r["s"], r["andou"], r["falta"]])
	checar(float(r["andou"]) < total * 1.12 + 5.0, "a distância prometida era a de verdade: %.0f m prometidos, %.0f m andados" % [total, r["andou"]])
	checar(int(r["subiu"]) == 0, "a distância só diminui no caminho")
	checar(int(r["refez"]) == 0, "sem refazer a rota à toa")
	loja.jogador.rotation.y = (loja.casas.portas["kitnet"] as Node3D).global_rotation.y
	await esperar(0.3)
	checar(loja.jogador.acao_atual == Dados.t("casa_acao_entrar"), "e a ação que aparece é a de entrar em casa (%s)" % loja.jogador.acao_atual)


func _robo_de_moto() -> void:
	var loja := await _rua()
	await _bilhete(loja)
	loja.casas._ler_bilhete(loja.jogador)
	_por(loja, loja.moto.global_position + Vector3(1.2, 0, 0))
	await esperar(0.2)
	loja.moto.subir(loja.jogador)
	await esperar(1.0)
	checar(loja.jogador.moto != null, "montou na moto")
	var r := await _seguir(loja, 150.0, true)
	checar(float(r["falta"]) < 6.0, "de moto, seguindo a rota, chega na kitnet (%.0f s, %.0f m, %d contas de rota)" % [r["s"], r["andou"], r["refez"]])
	checar(int(r["refez"]) <= 3, "quase sem refazer a rota")
	loja.jogador.mover_toque = Vector2.ZERO
	await esperar(1.5)
	loja.moto.descer()
	await esperar(2.0)
	checar(loja.moto.parada_no_chao(), "e a moto fica estacionada no chão da porta")
	loja.guia._atualizar_destino(true)
	checar(loja.guia.destino.get("ref", "") == "casa:kitnet", "o destino espera ele entrar")


func _errou_o_caminho() -> void:
	var loja := await _rua()
	_por(loja, _na_calcada(loja))
	loja.guia.definir("poi:estadio_1")
	await esperar(0.3)
	var antes := loja.guia.falta()
	checar(antes > 300.0, "o estádio está a %d m pelas ruas" % roundi(antes))
	var m := loja.guia.proxima()
	checar(m["tipo"] in ["direita", "esquerda", "rotatoria", "volta"] and float(m["em"]) > 0.0, "a próxima manobra: %s em %d m, %s" % [m["tipo"], roundi(m["em"]), MapaCidade.nome_da_rua(m["rua"])])
	_por(loja, loja.casas.portas["mansao"].to_global(Vector3(0, 0, 14)))
	await esperar(2.0)
	var pts := loja.guia.adiante()
	checar(pts[0].distance_to(MapaCidade.para_o_mapa(loja.jogador.global_position, loja)) < 6.0, "foi parar noutro bairro: a rota recomeça dali")
	checar(absf(loja.guia.falta() - antes) > 20.0, "com a distância nova (%d m)" % roundi(loja.guia.falta()))
	var l := LugaresMapa.achar("poi:estadio_1", loja)
	_por(loja, l["pos"])
	await esperar(0.6)
	checar(loja.guia.destino.get("ref", "") != "poi:estadio_1", "chegou: o destino se apaga sozinho")
	# um ponto marcado no meio de um telhado vira o chão livre mais perto
	var q := Vector2(-64.8, 269.9)
	var p := LugaresMapa.ponto(q, loja)
	var qp := MapaCidade.para_o_mapa(p["pos"], loja)
	checar(MapaCidade.chao_em(qp) != MapaCidade.PAREDE or qp.distance_to(q) < 9.0, "ponto marcado em cima do shopping não trava a rota")


# --- Numa filial a cidade gira -----------------------------------------------------------------------

func _filial() -> void:
	var loja := await _rua(FILIAL)
	var lotes := Guia.lotes_no_mapa(loja)
	checar(lotes.size() == 2, "a matriz vira um prédio no caminho")
	var espaco := loja.get_world_3d().direct_space_state
	var dentro := 0
	for k in 60:  # a porta da matriz é onde o mapa diz, e o meio do lote dela tem prédio
		var q := (lotes[1][0] as Vector2).lerp(lotes[1][1], k % 10 / 9.0).lerp((lotes[1][3] as Vector2).lerp(lotes[1][2], k % 10 / 9.0), k / 10 / 5.0)
		dentro += int(_tapado(loja, espaco, MapaCidade.para_o_mundo(q, loja), 2.0))
	print("    prédio da matriz: %d de 60 pontos com parede por perto" % dentro)
	checar(Cidade.origem == FILIAL and absf(MapaCidade.encaixe(loja).basis.get_euler().y) > 0.01, "a cidade está encaixada no %s, girada de %d°" % [FILIAL, roundi(rad_to_deg(MapaCidade.encaixe(loja).basis.get_euler().y))])
	_conferir_contas(loja, "filial")
	await _abrir_bigode(loja)
	_conferir_chao(loja, "filial", 2500)
	var destinos := _destinos(loja).filter(func(d): return not str(d[0]).begins_with(FILIAL) and str(d[0]) != "terreno:" + FILIAL)
	_conferir_rotas(loja, "filial", destinos)
	_por(loja, _na_calcada(loja))
	Casa.estado().merge({"conheceu": false, "bilhete": true}, true)
	loja.casas.atualizar()
	loja.guia._atualizar_destino(true)
	checar(loja.guia.destino.get("ref", "") == "casa:kitnet" and loja.guia.automatico, "bilhete lido noutro dia: a kitnet aparece sozinha")
	checar((loja.guia.destino["pos"] as Vector3).distance_to(loja.casas.portas["kitnet"].global_position) < 1.0, "e continua na porta dela")
	Imperio.trocar(Imperio.MATRIZ)


# --- A HUD ---------------------------------------------------------------------------------------------

func _minimapa() -> void:
	var loja := await _rua()
	var mm := loja.hud.minimapa
	await esperar(0.3)
	checar(not mm.visible, "dentro da loja o canto é das comandas")
	_por(loja, _na_calcada(loja))
	await esperar(0.6)
	checar(mm.visible, "na calçada o mapinha aparece")
	checar(mm._p.centro.distance_to(MapaCidade.para_o_mapa(loja.jogador.global_position, loja)) < 0.2, "com o jogador no meio")
	# o que está na frente fica pra cima
	for g: float in [0.0, 1.2, -2.0]:
		_por(loja, Vector3(40, 0, 20), g)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		var frente := -loja.get_viewport().get_camera_3d().global_basis.z
		var p := mm._p.na_tela(MapaCidade.para_o_mapa(loja.jogador.global_position + (frente * Vector3(1, 0, 1)).normalized() * 30.0, loja))
		checar(p.y < mm._p.meio.y - 10.0 and absf(p.x - mm._p.meio.x) < 2.0, "virado %d°: o que está na frente aparece em cima" % roundi(rad_to_deg(g)))
	var z := int(Guia.estado()["zoom"])
	for par: Array in [[KEY_EQUAL, -1], [KEY_MINUS, 1], [KEY_MINUS, 1]]:
		var e := InputEventKey.new()
		e.physical_keycode = par[0]
		e.pressed = true
		var antes := int(Guia.estado()["zoom"])
		get_viewport().push_input(e)
		await get_tree().process_frame
		checar(int(Guia.estado()["zoom"]) == clampi(antes + int(par[1]), 0, 2), "a tecla %s muda o zoom" % ("+" if par[0] == KEY_EQUAL else "−"))
	for b: int in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_UP]:
		var e := InputEventMouseButton.new()
		e.button_index = b
		e.pressed = true
		get_viewport().push_input(e)
		await get_tree().process_frame
	checar(int(Guia.estado()["zoom"]) == 0, "a roda do mouse também")
	Guia.estado()["zoom"] = z
	var e := InputEventKey.new()
	e.physical_keycode = KEY_M
	e.pressed = true
	get_viewport().push_input(e)
	await get_tree().process_frame
	checar(loja._tela_aberta is TelaMapa and get_tree().paused, "M abre o mapa grande e o dia espera")
	checar(not mm.visible or not mm.deve_aparecer(), "e o mapinha sai da frente")
	loja.fechar_tela()
	await get_tree().process_frame
	checar(not get_tree().paused, "fechou: o jogo volta")


func _roda(v: VistaMapa, onde: Vector2, b: int) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b as MouseButton
	e.pressed = true
	e.position = onde
	v._gui_input(e)


func _mapa_grande() -> void:
	var loja := await _rua()
	_por(loja, _na_calcada(loja))
	await esperar(0.2)
	var t := TelaMapa.abrir(loja)
	await get_tree().process_frame
	await get_tree().process_frame
	var v := t.vista
	checar(Rect2(Vector2.ZERO, v.size).has_point(t.no_mapa(loja.jogador.global_position)), "abre com o jogador na tela")
	var onde := Vector2(200, 160)
	var q := v.p.no_mapa(onde)
	var antes := v.p.escala
	_roda(v, onde, MOUSE_BUTTON_WHEEL_UP)
	for i in 40:
		await get_tree().process_frame
	checar(v.p.escala > antes * 1.15 and v.p.no_mapa(onde).distance_to(q) < 1.5, "a roda aproxima no ponto da seta (fugiu %.2f m)" % v.p.no_mapa(onde).distance_to(q))
	antes = v.p.escala
	(t.find_child("Mais", true, false) as Button).pressed.emit()
	for i in 40:
		await get_tree().process_frame
	checar(v.p.escala > antes * 1.4, "o botão + aproxima")
	(t.find_child("Tudo", true, false) as Button).pressed.emit()
	var cabe := LugaresMapa.todos(loja).all(func(l): return Rect2(Vector2.ZERO, v.size).has_point(t.no_mapa(l["pos"])))
	checar(cabe, "ver tudo mostra a cidade inteira com todos os lugares")
	(t.find_child("Eu", true, false) as Button).pressed.emit()
	for i in 40:
		await get_tree().process_frame
	checar(t.no_mapa(loja.jogador.global_position).distance_to(v.size / 2.0) < 40.0, "o botão da seta volta pro jogador")
	# tocar num pino
	v.ver_tudo()
	var l := LugaresMapa.achar("poi:estadio_1", loja)
	v.tocar(t.no_mapa(l["pos"]))
	checar(v.marcado.get("ref", "") == "poi:estadio_1", "clicar no pino do estádio escolhe o estádio")
	var leva := t.find_child("MeLeva", true, false) as Button
	checar(leva != null, "aparece o botão %s" % Dados.t("mapa_me_leva"))
	leva.pressed.emit()
	checar(loja.guia.destino.get("ref", "") == "poi:estadio_1" and not loja.guia.rota.is_empty(), "e ele traça a rota")
	await ate(func(): return not loja.tem_tela_aberta(), 2.0)
	checar(not loja.tem_tela_aberta() and not get_tree().paused, "o mapa fecha e o jogo segue")
	# filtros
	t = TelaMapa.abrir(loja)
	await get_tree().process_frame
	for cat: String in LugaresMapa.CATEGORIAS:
		t.filtrar(cat)
		await get_tree().process_frame
		var certos: bool = t.vista.visiveis().all(func(x): return x["cat"] == cat or x["ref"] == loja.guia.destino["ref"])
		checar(certos and t._lista.get_child_count() > 0, "o filtro %s mostra só o dele (%d na lista)" % [cat, t._lista.get_child_count()])
	t.filtrar("")
	t._alternar_legenda()
	await get_tree().process_frame
	checar(is_instance_valid(t._legenda) and Rect2(Vector2(-1, -1), t.vista.size + Vector2(2, 2)).encloses(Rect2(t._legenda.position, t._legenda.size)), "a legenda cabe no mapa")
	loja.fechar_tela()


func _dedo(v: VistaMapa, i: int, onde: Vector2, apertou: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = onde
	e.pressed = apertou
	v._gui_input(e)


func _arrasta(v: VistaMapa, i: int, para: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = para
	v._gui_input(e)


func _toque() -> void:
	Jogo.controles_toque = 1
	var loja := await _rua()
	_por(loja, _na_calcada(loja))
	await esperar(0.5)
	var t := TelaMapa.abrir(loja)
	await get_tree().process_frame
	var v := t.vista
	v.ir_para(Vector2(0, 350), 1.2, false)
	var q := v.p.no_mapa(Vector2(300, 200))
	_dedo(v, 0, Vector2(300, 200), true)
	for i in 10:
		_arrasta(v, 0, Vector2(300 + 12 * (i + 1), 200 + 6 * (i + 1)))
	checar(v.p.no_mapa(Vector2(420, 260)).distance_to(q) < 16.0, "um dedo arrasta e o chão vai junto")
	_dedo(v, 0, Vector2(420, 260), false)
	checar(v.marcado.is_empty(), "arrastar não é tocar")
	# pinça
	var a := Vector2(300, 220)
	var b := Vector2(400, 220)
	var meio := v.p.no_mapa((a + b) / 2.0)
	var antes := v.p.escala
	_dedo(v, 0, a, true)
	_dedo(v, 1, b, true)
	for i in 20:
		_arrasta(v, 0, a - Vector2(5 * (i + 1), 0))
		_arrasta(v, 1, b + Vector2(5 * (i + 1), 0))
	checar(absf(v.p.escala / antes - 3.0) < 0.2, "abrir a pinça 3 vezes aproxima 3 vezes (%.2f)" % (v.p.escala / antes))
	checar(v.p.no_mapa((a + b) / 2.0).distance_to(meio) < 3.0, "e o que estava entre os dedos fica entre os dedos")
	_dedo(v, 0, a - Vector2(100, 0), false)
	_dedo(v, 1, b + Vector2(100, 0), false)
	checar(v.marcado.is_empty(), "soltar a pinça não marca nada")
	_dedo(v, 0, Vector2(350, 240), true)
	_dedo(v, 0, Vector2(350, 240), false)
	checar(not v.marcado.is_empty(), "um toque escolhe (%s)" % v.marcado.get("nome", ""))
	for b2: Button in t.find_children("*", "Button", true, false):
		if b2.is_visible_in_tree() and b2.get_global_rect().size.y < 40.0:
			checar(false, "botão pequeno demais pro dedo: %s" % b2.name)
	loja.fechar_tela()


## O dedo pelo caminho inteiro: Input -> viewport -> controles de toque ou mapa (com o mouse que o Godot imita junto).
func _tela(i: int, onde: Vector2, apertou: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = get_viewport().get_final_transform() * onde
	e.pressed = apertou
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _tela_arrasta(i: int, de: Vector2, para: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = get_viewport().get_final_transform() * para
	e.relative = para - de
	Input.parse_input_event(e)
	await get_tree().process_frame


func _dedo_de_verdade() -> void:
	Jogo.controles_toque = 1
	var loja := await _rua()
	_por(loja, _na_calcada(loja))
	await esperar(0.6)
	var mm := loja.hud.minimapa
	checar(mm.visible and mm._bt_mais.is_visible_in_tree(), "no celular o mapinha tem + e −")
	Guia.estado()["zoom"] = 1
	for par: Array in [[mm._bt_mais, 0], [mm._bt_menos, 1]]:
		var c: Vector2 = (par[0] as Control).get_global_rect().get_center()
		await _tela(0, c, true)
		await _tela(0, c, false)
		checar(int(Guia.estado()["zoom"]) == par[1], "o dedo no %s muda o zoom uma vez só (%d)" % [par[0].text, int(Guia.estado()["zoom"])])
	# o direcional segue funcionando com o mapinha na tela
	var tam := get_viewport().get_visible_rect().size
	var dir := Vector2(190, tam.y - 140)
	await _tela(0, dir, true)
	await _tela_arrasta(0, dir, dir + Vector2(0, -80))
	checar(loja.jogador.mover_toque.y < -0.5, "o direcional anda (%s)" % loja.jogador.mover_toque)
	await _tela(0, dir + Vector2(0, -80), false)
	# abre tocando no mapinha
	var meio := mm.global_position + Vector2(mm.size.x - mm.raio, mm.raio)
	await _tela(0, meio, true)
	await _tela(0, meio, false)
	checar(loja._tela_aberta is TelaMapa, "o dedo no mapinha abre o mapa grande")
	if not loja._tela_aberta is TelaMapa:
		return
	var t := loja._tela_aberta as TelaMapa
	await esperar(0.5)
	var v := t.vista
	var o := v.get_global_rect().position
	v.ir_para(Vector2(0, 350), 1.2, false)
	var q := v.p.no_mapa(Vector2(300, 200))
	await _tela(0, o + Vector2(300, 200), true)
	for i in 12:
		await _tela_arrasta(0, o + Vector2(300 + 10 * i, 200), o + Vector2(310 + 10 * i, 200))
	await _tela(0, o + Vector2(420, 200), false)
	checar(v.p.no_mapa(Vector2(420, 200)).distance_to(q) < 16.0, "arrastar move o mapa uma vez só, sem o mouse imitado dobrar (%.1f m)" % v.p.no_mapa(Vector2(420, 200)).distance_to(q))
	var antes := v.p.escala
	await _tela(0, o + Vector2(300, 240), true)
	await _tela(1, o + Vector2(400, 240), true)
	for i in 10:
		await _tela_arrasta(0, o + Vector2(300 - 10 * i, 240), o + Vector2(290 - 10 * i, 240))
		await _tela_arrasta(1, o + Vector2(400 + 10 * i, 240), o + Vector2(410 + 10 * i, 240))
	await _tela(0, o + Vector2(200, 240), false)
	await _tela(1, o + Vector2(500, 240), false)
	checar(absf(v.p.escala / antes - 3.0) < 0.35, "a pinça aproxima (%.2f vezes)" % (v.p.escala / antes))
	checar(v.marcado.is_empty(), "sem marcar nada sem querer")
	v.ver_tudo()
	var p := o + t.no_mapa(LugaresMapa.achar("poi:estadio_1", loja)["pos"])
	await _tela(0, p, true)
	await _tela(0, p, false)
	checar(v.marcado.get("ref", "") == "poi:estadio_1", "o toque no estádio escolhe o estádio (%s)" % v.marcado.get("ref", ""))
	await get_tree().process_frame
	var leva := t.find_child("MeLeva", true, false) as Button
	await _tela(0, leva.get_global_rect().get_center(), true)
	await _tela(0, leva.get_global_rect().get_center(), false)
	checar(loja.guia.destino.get("ref", "") == "poi:estadio_1", "e o %s traça a rota" % leva.text)


func _salvo() -> void:
	var loja := await _rua()
	_por(loja, _na_calcada(loja))
	loja.guia.definir("poi:shopping_1")
	Guia.estado()["zoom"] = 2
	Jogo.salvar()
	Jogo.extras.erase("mapa")
	checar(str(Guia.estado()["destino"]) == "", "(memória limpa)")
	Jogo.carregar()
	checar(str(Guia.estado()["destino"]) == "poi:shopping_1" and int(Guia.estado()["zoom"]) == 2, "o destino e o zoom voltam com o save")
	loja.guia._atualizar_destino(true)
	checar(loja.guia.destino["ref"] == "poi:shopping_1" and not loja.guia.rota.is_empty(), "e a rota é refeita")
	Guia.estado()["destino"] = "missao:entregar:nao_existe"
	loja.guia._atualizar_destino(true)
	checar(loja.guia.destino.is_empty(), "destino que não existe mais some sem quebrar nada")
