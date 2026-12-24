extends Node
## Cidade no chão e sem parede invisível. Sai com 0 se tudo passou, 1 se não.
## godot --headless res://tests/testes_cidade.tscn     (~50 s)
## Os andarilhos são o corpo do jogador (cápsula de 0,3 m, a mesma conta de gravidade), sem o resto dele.

const Auditoria := preload("res://tests/auditoria_cidade.gd")
const VELOCIDADE := 4.0
const SEM_PAREDE := ["arvore", "palmeira", "banco_praca", "guarda_sol", "quadra_volei", "quadra_poli"]
const CASAS := 24

var _certos := 0
var _total := 0
var _andarilhos: Array[CharacterBody3D] = []


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": true, "perto": 240.0}
	Jogo.caminho_save = "user://save_testes_cidade.json"
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _quadros(3)
	var c := loja.cidade
	checar(c != null, "a cidade montou")
	if c != null:
		seed(20261224)
		await _anda_ate_a_casa(c)
		await _anda_pela_rua(c)
		_troncos()
		await _no_chao(c)
	print("%d/%d testes da cidade" % [_certos, _total])
	get_tree().quit(0 if _certos == _total else 1)


func checar(ok: bool, texto: String) -> void:
	_total += 1
	_certos += int(ok)
	print(("  ok      " if ok else "  FALHOU  ") + texto)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# --- Prédios no chão -------------------------------------------------------------------------

func _no_chao(c: Cidade) -> void:
	var a := Auditoria.new()
	a.sozinha = false
	add_child(a)
	await a.medir(c)
	var no_ar := []
	var enterrado := []
	var sobra := []
	var vara := []
	for m: String in a.linhas:
		var l: Dictionary = a.linhas[m]
		if l.folga > (0.09 if m == "casa_tailandesa" else 0.051):  # nela é a escada aberta, que é assim mesmo
			no_ar.append("%s %.2f" % [m, l.folga])
		if l.enterrado > (0.25 if m in SEM_PAREDE else 0.1):
			enterrado.append("%s %.2f" % [m, l.enterrado])
		if l.sobra95 > 0.4:
			sobra.append("%s %.2f" % [m, l.sobra95])
		if l.vara > 5.0 and not m in SEM_PAREDE and m != "parquinho":
			vara.append("%s %d%%" % [m, l.vara])
	checar(a.linhas.size() >= 50 and no_ar.is_empty(), "nenhuma construção com mais de 5 cm de vão embaixo %s" % [no_ar])
	checar(enterrado.is_empty(), "nem enterrada mais de 10 cm %s" % [enterrado])
	checar(sobra.is_empty(), "o colisor não passa da parede %s" % [sobra])
	checar(vara.is_empty(), "e nenhuma parede ficou sem colisor %s" % [vara])
	a.queue_free()


func _troncos() -> void:
	var maior := 0.0
	var formas := 0
	for tipo in ["arvore", "palmeira"]:
		for escala in [0.9, 1.0, 1.26]:
			for f in Cidade.formas_de(tipo, escala):
				formas += 1
				maior = maxf(maior, (f[0] as CylinderShape3D).radius if f[0] is CylinderShape3D else INF)
	checar(formas == 6 and maior <= 0.45, "árvore só barra no tronco (raio %.2f m)" % maior)
	var demais := []
	for f in ["casa_americana", "casa_escandinava", "mansao_branca", "predio_artdeco"]:
		if Cidade.formas_de(f).size() > 12:
			demais.append(f)
	checar(demais.is_empty(), "casa com poucas formas %s" % [demais])


# --- Andando ---------------------------------------------------------------------------------

func _andarilho(pos: Vector3) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	b.add_child(cs)
	add_child(b)
	b.global_position = pos
	_andarilhos.append(b)
	return b


## Todos andam juntos, cada um até o seu alvo, por no máximo `s` segundos.
func _andar(alvos: Array, s: float) -> void:
	for q in int(s * 60.0):
		await get_tree().physics_frame
		for i in _andarilhos.size():
			var b := _andarilhos[i]
			var falta: Vector3 = alvos[i] - b.global_position
			falta.y = 0.0
			var v := falta.limit_length(1.0) * VELOCIDADE if falta.length() > 0.1 else Vector3.ZERO
			b.velocity = Vector3(v.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 / 60.0, v.z)
			b.move_and_slide()


func _bateu_em(b: CharacterBody3D) -> String:
	for i in b.get_slide_collision_count():
		var k := b.get_slide_collision(i)
		if k.get_normal().y < 0.7:
			return "%s, normal %s" % [k.get_position(), k.get_normal()]
	return "nada"


func _dispensar() -> void:
	for b in _andarilhos:
		b.queue_free()
	_andarilhos.clear()


func _chao_em(c: Cidade, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 3.0, 1)
	var hit := c.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if not hit.is_empty() else INF


## De fora até a parede de casas sorteadas: encosta (até 0,5 m) e não entra.
func _anda_ate_a_casa(c: Cidade) -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	var casas := []
	for id in dados["pedacos"]:
		for it in dados["pedacos"][id]["itens"]:
			var tipo := str(it["tipo"])
			if tipo.begins_with("casa_") or tipo.begins_with("mansao_") or tipo.begins_with("predio_") or tipo.begins_with("loja_") or tipo in ["estadio", "igreja_barroca"]:
				casas.append(it)
	casas.shuffle()
	casas.push_front(casas.filter(func(i): return i["tipo"] == "estadio")[0])
	var espaco := c.get_world_3d().direct_space_state
	var alvos := []
	var fichas := []  # [nome, início, direção, distância até a parede de verdade]
	var medidos := {}
	for it: Dictionary in casas:
		if fichas.size() >= CASAS:
			break
		var tipo := str(it["tipo"])
		var malha := Cidade._malha(str(dados["modelos"][tipo]))
		var caixa := malha.get_aabb()
		if not medidos.has(tipo):
			medidos[tipo] = Auditoria.colunas(malha.surface_get_arrays(0), caixa)
		var xf := c.global_transform * Cidade.lugar_do_item(it)
		var lado := randi() % 4
		var colunas: Array = medidos[tipo][2].filter(func(k): return k[0] == lado)
		var meio := colunas.size() / 2
		var perto := INF
		for k in range(maxi(0, meio - 2), mini(colunas.size(), meio + 3)):
			for h in range(6, 34):
				perto = minf(perto, colunas[k][2][h])
		if perto == INF:
			continue
		var ao_longo := (meio + 0.5) * float(medidos[tipo][0])
		var de := xf * Auditoria._ponto(caixa, lado, ao_longo, -3.0)
		var ate := xf * Auditoria._ponto(caixa, lado, ao_longo, perto + 2.0)
		# outra coisa no caminho (árvore, vizinho)? sorteia outra casa
		var livre := true
		for desvio in [-0.35, 0.0, 0.35]:
			var ini := xf * Auditoria._ponto(caixa, lado, ao_longo + desvio, -3.0)
			var fim := xf * Auditoria._ponto(caixa, lado, ao_longo + desvio, -0.05)
			for h in [0.5, 1.2]:
				var q := PhysicsRayQueryParameters3D.create(ini + Vector3.UP * h, fim + Vector3.UP * h, 1)
				q.hit_from_inside = true
				livre = livre and espaco.intersect_ray(q).is_empty()
		var chao := _chao_em(c, de)
		if not livre or chao == INF:
			continue
		_andarilho(Vector3(de.x, chao + 0.05, de.z))
		alvos.append(ate)
		fichas.append([str(it["nome"]), xf, caixa, colunas, float(medidos[tipo][0]), lado])
	await _andar(alvos, 5.0 if fichas.size() > 0 else 0.0)
	var longe := []
	var entrou := []
	for i in fichas.size():
		var f: Array = fichas[i]
		var fim: Vector3 = (f[1] as Transform3D).affine_inverse() * _andarilhos[i].global_position - (f[2] as AABB).position
		var dentro: float = [fim.x, f[2].size.x - fim.x, fim.z, f[2].size.z - fim.z][f[5]]
		var k := int((fim.z if f[5] < 2 else fim.x) / f[4])  # pode ter escorregado pro lado: vale a parede de onde parou
		var perto := INF
		var fundo := 0.0  # a parede mais funda bem na frente (entre dois arbustos se chega mais perto da porta)
		for v in range(maxi(0, k - 2), mini(f[3].size(), k + 3)):
			var desta := INF
			for h in range(6, 34):
				desta = minf(desta, f[3][v][2][h])
			perto = minf(perto, desta)
			if absi(v - k) < 2:
				fundo = maxf(fundo, desta)
		if perto == INF:
			continue  # escorregou até passar da quina
		var sobra := perto - dentro - 0.3
		if sobra > 0.5:
			longe.append("%s a %.2f m" % [f[0], sobra])
		elif dentro > fundo:
			entrou.append("%s %.2f m" % [f[0], dentro - fundo])
	checar(fichas.size() == CASAS and longe.is_empty(), "%d casas sorteadas: o corpo encosta na parede %s" % [fichas.size(), longe])
	checar(entrou.is_empty(), "e não atravessa %s" % [entrou])
	_dispensar()


## Meio-fio, calçada e gramado: ninguém trava. Da porta da loja pros lados e atravessando a rua; e nos
## endereços de entrega e nos terrenos, da porta até a rua e de volta.
func _anda_pela_rua(c: Cidade) -> void:
	var inicio := [Vector3(0, 0.1, 11.8), Vector3(1, 0.1, 11.8), Vector3(-1, 0.1, 11.8), Vector3(5, 0.1, 11.8), Vector3(12, 0.1, 16), Vector3(-12, 0.1, 16)]
	var alvos := [Vector3(30, 0, 11.8), Vector3(-30, 0, 11.8), Vector3(-1, 0, 24), Vector3(5, 0, 22), Vector3(30, 0, 16), Vector3(-30, 0, 16)]
	for p in inicio:
		_andarilho(p)
	await _andar(alvos, 9.0)
	var travou := []
	for i in alvos.size():
		var falta := Vector2(alvos[i].x - _andarilhos[i].global_position.x, alvos[i].z - _andarilhos[i].global_position.z).length()
		if falta > 0.6 or absf(_andarilhos[i].global_position.y) > 0.6:
			travou.append("%s parou em %s" % [alvos[i], _andarilhos[i].global_position.snappedf(0.1)])
	checar(travou.is_empty(), "da porta da loja se anda pela calçada, pela rua e se atravessa %s" % [travou])
	var na_rua := [2, 3, 4, 5].map(func(i): return snappedf(_andarilhos[i].global_position.y, 0.01))
	checar(na_rua.all(func(y): return absf(y - Cidade.ALTURA_RUA) < 0.03), "com o pé no asfalto que se vê (%.2f) %s" % [Cidade.ALTURA_RUA, na_rua])
	await _andar(inicio, 9.0)
	var fora := []
	for i in inicio.size():
		var p := _andarilhos[i].global_position
		if Vector2(p.x - inicio[i].x, p.z - inicio[i].z).length() > 0.6 or (i < 4 and p.y < -0.1):
			fora.append(p.snappedf(0.01))
	checar(fora.is_empty(), "e volta pra porta %s" % [fora])
	_dispensar()
	alvos = []
	var voltas := []
	var nomes := []
	for m in c.marcadores_com("endereco") + c.marcadores_com("terreno"):
		var frente := Vector3(sin(m["giro"]), 0, cos(m["giro"]))
		var p: Vector3 = m["pos"] + frente * 0.8
		var chao := _chao_em(c, p)
		if chao == INF:
			continue
		_andarilho(Vector3(p.x, chao + 0.05, p.z))
		alvos.append(p + frente * 9.0)
		voltas.append(p)
		nomes.append(m["nome"])
	await _andar(alvos, 3.5)
	var foi := 0
	var ruim := []
	for i in alvos.size():
		var falta := Vector2(alvos[i].x - _andarilhos[i].global_position.x, alvos[i].z - _andarilhos[i].global_position.z).length()
		foi += int(falta < 0.6)
		if falta >= 0.6:
			ruim.append("%s falta %.1f" % [nomes[i], falta])
	await _andar(voltas, 3.5)
	var voltou := 0
	for i in voltas.size():
		var falta := Vector2(voltas[i].x - _andarilhos[i].global_position.x, voltas[i].z - _andarilhos[i].global_position.z).length()
		var subiu := absf(_andarilhos[i].global_position.y - _chao_em(c, voltas[i])) < 0.08
		voltou += int(falta < 0.4 and subiu)
		if falta >= 0.4 or not subiu:
			ruim.append("%s volta falta %.1f em %s, bateu em %s" % [nomes[i], falta, _andarilhos[i].global_position, _bateu_em(_andarilhos[i])])
	checar(voltas.size() > 40 and foi == voltas.size() and voltou == voltas.size(),
		"%d endereços e terrenos: da porta à rua (%d) e de volta, subindo o meio-fio (%d) %s" % [voltas.size(), foi, voltou, ruim])
	_dispensar()
