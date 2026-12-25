extends Node
## Três andares, escada em cada um e elevador: sobe andando, sobe de cabine, e as câmeras de cima isolam o andar.

var ok := 0
var falhas := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _comprar(loja: Loja, id: String, onde: Vector3, andar: int) -> ObjetoLoja:
	loja.abrir_obra()
	var m := loja.modo_obra
	while m.andar != andar:
		m.trocar_andar()
	m.alvo = onde
	m._atualizar_camera()
	checar(m.comprar(id), "compra %s no andar %d" % [id, andar])
	var o: ObjetoLoja = m._sel
	if o != null:
		m._arrastar_peca(onde)
		if not m._sel_ok:  # tem móvel ali: procura um canto livre perto
			for k in 60:
				m._arrastar_peca(onde + Vector3((k % 10) - 5, 0, k / 10 - 2) * Vector3(1, 0, 1))
				if m._sel_ok:
					break
		checar(m._sel_ok, "%s cabe em %s" % [id, onde])
		m._confirmar_peca()
	m.fechar()
	await _quadros(4)
	return o


func _subir(loja: Loja, esc: ObjetoLoja, frente := true) -> void:
	var j := loja.jogador
	var z := 2.7 if frente else -2.5
	j.global_position = esc.global_position + esc.global_transform.basis.z * z + Vector3(0, 0.05 if frente else Loja.ALTURA_ANDAR + 0.05, 0)
	j.rotation.y = esc.rotation.y + (0.0 if frente else PI)
	j.mover_toque = Vector2(0, -1)
	await _quadros(150)
	j.mover_toque = Vector2.ZERO


func _ready() -> void:
	Jogo.caminho_save = "user://teste_andares.json"
	Jogo.novo_jogo("mina")
	Jogo.dinheiro = 99999.0
	Jogo.xp = Jogo.xp_do_nivel(8)
	Jogo.nivel = 8
	Jogo.obra = {"feitas": [], "liberados": ["comodo", "patio", "andar2"]}
	Jogo.layout = Jogo.layout_ampliado(2)
	var loja := Loja.new()
	add_child(loja)
	await _quadros(10)
	var a := Loja.ALTURA_ANDAR
	checar(loja.andares() == 1, "duas alturas com a missão da laje")
	var e1 := await _comprar(loja, "escada", Vector3(-5.5, 0, 1.0), 0)
	if e1 != null:
		await _subir(loja, e1)
		checar(absf(loja.jogador.global_position.y - a) < 0.15, "sobe a escada pro 2º andar (y=%.2f)" % loja.jogador.global_position.y)
		checar(RegrasObra.prende_gente(loja, e1), "com o jogador lá em cima, a única escada não sai")
		await _subir(loja, e1, false)
		checar(loja.jogador.global_position.y < 0.3, "e desce por ela (y=%.2f)" % loja.jogador.global_position.y)
		checar(not RegrasObra.prende_gente(loja, e1), "embaixo, a escada volta a poder sair")
	Jogo.obra["liberados"].append("andar3")
	loja.layout_mudou()
	await _quadros(4)
	checar(loja.andares() == 2 and loja.teto.get_node_or_null("Laje2") != null, "a missão do terraço traz a 2ª laje")
	var e2 := await _comprar(loja, "escada", Vector3(5.5, a, 1.0), 1)
	checar(e2 != null and absf(e2.position.y - a) < 0.01, "escada no 2º andar")
	checar(loja._celulas_vao(1).size() == 4 and loja._celulas_vao(2).size() == 4, "cada laje tem só o vão da escada dela")
	if e2 != null:
		await _subir(loja, e2)
		checar(absf(loja.jogador.global_position.y - a * 2) < 0.15, "sobe pro 3º andar (y=%.2f)" % loja.jogador.global_position.y)
	var el := await _comprar(loja, "elevador", Vector3(0, 0, -2.0), 0) as Elevador
	checar(el != null and el.paradas == 3, "elevador com 3 paradas")
	checar(loja._celulas_vao(1).size() == 8 and loja._celulas_vao(2).size() == 8, "o elevador atravessa as duas lajes")
	if el != null:
		await _andar_de_elevador(loja, el)
	# câmera de cima: do térreo não se vê a laje; do 2º andar, a 3ª some
	var j := loja.jogador
	loja.camera_jogo.mudar(CameraJogo.INCLINADA) if loja.camera_jogo.has_method("mudar") else loja.camera_jogo.alternar()
	await _quadros(30)
	if loja.camera_jogo.mandando():
		j.global_position = Vector3(3, 0.05, 3)
		await _quadros(6)
		checar(not loja.teto.visible, "câmera de cima no térreo: sem teto")
		checar(e2 != null and not e2.visible, "e sem os móveis do andar de cima")
		j.global_position = Vector3(3, a + 0.05, 3)
		await _quadros(6)
		checar(loja.teto.visible and loja.teto.get_node("Laje").visible and not loja.teto.get_node("Laje2").visible, "no 2º andar a laje dele aparece e a de cima some")
		checar(e2.visible, "e os móveis dele voltam")
	else:
		checar(false, "a câmera de cima ligou")
	await _cobertura(loja, e2, el)
	print("%d/%d checagens dos andares passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


## Nível 11: a 4ª laje, a escada até ela, o elevador que ganha uma parada e a câmera que isola o andar.
func _cobertura(loja: Loja, e2: ObjetoLoja, el: Elevador) -> void:
	var a := Loja.ALTURA_ANDAR
	var j := loja.jogador
	loja.camera_jogo.trocar(CameraJogo.PRIMEIRA)
	await _quadros(60)
	Jogo.obra["liberados"].append("andar4")
	loja.layout_mudou()
	await _quadros(6)
	checar(loja.andares() == 3 and loja.teto.get_node_or_null("Laje3") != null, "a missão da cobertura traz a 3ª laje")
	checar(el != null and el.paradas == 4, "o elevador ganha a 4ª parada (%d)" % (el.paradas if el != null else 0))
	var e3 := await _comprar(loja, "escada", Vector3(-5.5, a * 2, -1.0), 2)
	checar(e3 != null and absf(e3.position.y - a * 2) < 0.01, "escada no 3º andar")
	if e3 != null:
		await _subir(loja, e3)
		checar(absf(j.global_position.y - a * 3) < 0.15, "sobe pro 4º andar (y=%.2f)" % j.global_position.y)
	var planta := await _comprar(loja, "planta_vaso", Vector3(3, a * 3, 3), 3)
	checar(planta != null and absf(planta.position.y - a * 3) < 0.01, "e dá pra mobiliar a cobertura")
	if el != null:
		j.global_position = el._cabine.global_position + Vector3.UP * 0.05
		await _quadros(5)
		el.ir(3)
		for i in 600:
			await get_tree().physics_frame
			if i > 20 and el.parado():
				break
		checar(el.andar == 3 and absf(j.global_position.y - a * 3) < 0.2, "o elevador chega na cobertura com o jogador (y=%.2f)" % j.global_position.y)


func _andar_de_elevador(loja: Loja, el: Elevador) -> void:
	var j := loja.jogador
	var a := Loja.ALTURA_ANDAR
	# entra andando pela porta aberta do térreo
	j.global_position = el.global_position + el.global_transform.basis.z * 1.6 + Vector3(0, 0.05, 0)
	j.rotation.y = el.rotation.y
	j.mover_toque = Vector2(0, -1)
	await _quadros(40)
	j.mover_toque = Vector2.ZERO
	var bateu := j.get_last_slide_collision()
	checar(el.dentro(j.global_position), "entra na cabine andando (%s, %s)" % [el.to_local(j.global_position), bateu.get_collider() if bateu else "-"])
	el.ir(2)
	await _quadros(20)
	checar(el._portas[0]["corpo"].collision_layer == 1, "a porta fecha antes de subir")
	var maior := 0.0
	for i in 420:
		await get_tree().physics_frame
		maior = maxf(maior, absf(j.global_position.y - el._cabine.global_position.y))
		if el.parado():
			break
	checar(el.andar == 2 and absf(j.global_position.y - a * 2) < 0.2, "chega no 3º andar com o jogador (y=%.2f)" % j.global_position.y)
	checar(maior < 0.2, "o jogador não escorrega da cabine (%.2f)" % maior)
	j.rotation.y = el.rotation.y + PI
	j.mover_toque = Vector2(0, -1)
	await _quadros(50)
	j.mover_toque = Vector2.ZERO
	checar(not el.dentro(j.global_position) and absf(j.global_position.y - a * 2) < 0.2, "sai andando no 3º andar (%s)" % j.global_position)
	# no térreo a porta está fechada (cabine em cima): não dá pra cair no poço
	j.global_position = el.global_position + el.global_transform.basis.z * 1.6 + Vector3(0, 0.05, 0)
	j.rotation.y = el.rotation.y
	j.mover_toque = Vector2(0, -1)
	await _quadros(40)
	j.mover_toque = Vector2.ZERO
	checar(not el.dentro(j.global_position) and el.to_local(j.global_position).z > 1.0, "porta fechada segura quem está fora")
	var p: TerrenosCidade.Ponto = el._portas[0]["ponto"]
	checar(p.acao(j) != "" and p.collision_layer == 2, "dá pra chamar")
	p.interagir(j)
	for i in 420:
		await get_tree().physics_frame
		if el.parado():
			break
	checar(el.andar == 0 and el._portas[0]["corpo"].collision_layer == 0, "a cabine volta e abre")
