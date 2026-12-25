extends Node
## Joga o Dia 0 inteiro de verdade: o jogador anda até cada sujeira, mira com o raio dele, pega a ferramenta e
## aperta a ação. Confere que cada peça suja está à vista, que a ferramenta errada não limpa e a certa limpa.
## godot --headless res://tests/dia_zero.tscn            (só confere; sai com 1 se algo falhou)
## xvfb-run godot --rendering-method gl_compatibility res://tests/dia_zero.tscn -- <pasta>   (e tira os prints)
## Acrescente `cima` ou `inclinada` pra jogar na outra câmera.

var loja: Loja
var j: Jogador
var dz: DiaZero
var pasta := ""
var vista := "primeira"
var falhas := 0
var total := 0


func ok(certo: bool, texto: String) -> void:
	total += 1
	if not certo:
		falhas += 1
	print(("  ok      " if certo else "  FALHOU  ") + texto)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a in ["primeira", "cima", "inclinada"]:
			vista = a
		else:
			pasta = a
	Jogo.caminho_save = "user://save_dia0_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://opcoes_teste_%d.cfg" % OS.get_process_id()  # sempre em português e com as opções de fábrica
	Dados.definir_idioma("pt", false)
	Acesso.ler()
	Jogo.controles_toque = 1
	Dados.config["cidade"] = {"ligada": false}
	Graficos.definir("desempenho", false)
	Jogo.novo_jogo("mina", true)
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.8).timeout
	j = loja.jogador
	dz = loja.dia_zero
	if vista != "primeira":
		loja.camera_jogo.trocar(vista)
		await get_tree().create_timer(0.7).timeout
	_tirar_caixas()
	await _quadros(3)
	await _conferir_lugares()
	await _foto("0_escuro")
	await _luz()
	await _foto("1_luz")
	await _limpar_tudo()
	await _foto("2_limpo")
	print("%d/%d checagens do Dia 0 (%s)" % [total - falhas, total, vista])
	get_tree().quit(1 if falhas > 0 else 0)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## As caixas são o teste da montagem de móveis; aqui saem da frente (e o inventário conta como montado).
func _tirar_caixas() -> void:
	for c in loja.entregas.caixas.duplicate():
		c.queue_free()
	loja.entregas.caixas.clear()
	Jogo.encomendas.clear()


func _conferir_lugares() -> void:
	var r := loja.retangulo_lote()
	var espaco := j.get_world_3d().direct_space_state
	ok(loja.sujeiras.size() == DiaZero.SUJEIRAS + DiaZero.MANCHAS, "todas as %d sujeiras do chão nasceram (%d)" % [DiaZero.SUJEIRAS + DiaZero.MANCHAS, loja.sujeiras.size()])
	ok(dz.teias.size() == 6 and dz.mofos.size() == DiaZero.N_MOFOS, "6 teias e %d mofos (%d e %d)" % [DiaZero.N_MOFOS, dz.teias.size(), dz.mofos.size()])
	for s in loja.sujeiras:
		var p: Vector3 = s.global_position
		ok(r.grow(-0.4).has_point(Vector2(p.x, p.z)) and not loja._tem_movel_em(p), "%s dentro da loja e fora de móvel %s" % [s.tipo, p.snappedf(0.1)])
	# teia e mofo: a peça inteira na frente da face DESENHADA da parede, com caminho livre até o meio do cômodo
	for a in dz.teias + dz.mofos:
		var mi: MeshInstance3D = a._visual
		var frente: Vector3 = a.global_basis.z
		var fora := 0
		var aabb := mi.mesh.get_aabb()
		var centro: Vector3 = a.global_position + frente * 1.2
		for k in 9:
			var canto := Vector3(aabb.position.x + aabb.size.x * (0.08 + 0.42 * (k % 3)), aabb.position.y + aabb.size.y * (0.08 + 0.42 * (k / 3)), aabb.end.z)
			var q := PhysicsRayQueryParameters3D.create(centro, mi.global_transform * canto, 1)
			q.exclude = [j.get_rid()]
			if not espaco.intersect_ray(q).is_empty():
				fora += 1
		ok(fora == 0, "%s à vista, sem entrar na parede %s (%d pontos tapados)" % [a.tipo, a.global_position.snappedf(0.1), fora])


func _luz() -> void:
	var a: Abandono = dz.get_children().filter(func(n): return n is Abandono and n.tipo == "interruptor")[0]
	await _ir_ate(a)
	ok(j.alvo == a, "mira no interruptor")
	j.interagir()
	await get_tree().create_timer(1.0).timeout
	ok(dz.luz_acesa and loja._luzes_acesas and loja.ceu.escuro == 0.0, "luz acesa")
	ok(loja._luzes_teto.all(func(p): return not p[0].visible), "perfil desempenho: nenhuma OmniLight ligada depois do interruptor")
	ok(loja._pocas.visible, "o claro das lâmpadas aparece no lugar delas")
	Graficos.definir("ultra", false)
	ok(loja._luzes_teto.all(func(p): return p[0].visible), "ultra: as 5 lâmpadas de verdade acendem")
	Graficos.definir("desempenho", false)
	ok(loja._luzes_teto.all(func(p): return not p[0].visible), "de volta ao desempenho: apagam")


func _limpar_tudo() -> void:
	var total_antes := loja.sujeiras.size()
	var lista := loja.sujeiras.duplicate()
	var primeira_sujeira: Node3D = lista.filter(func(x): return not x.eh_mancha())[0]
	var primeira_mancha: Node3D = lista.filter(func(x): return x.eh_mancha())[0]
	for s in lista:
		var certa := "esfregao" if s.eh_mancha() else "vassoura"
		var errada := "vassoura" if s.eh_mancha() else "esfregao"
		await _ir_ate(s)
		if is_same(s, primeira_sujeira) or is_same(s, primeira_mancha):
			j.segurar({"tipo": errada})
			await _quadros(3)
			j.interagir()
			await get_tree().create_timer(1.1).timeout
			ok(loja.sujeiras.has(s) and j.acao_atual.begins_with("!"), "%s com %s: não limpa e avisa (%s)" % [s.tipo, errada, j.acao_atual])
			await _foto("3_%s_%s" % [s.tipo, errada])
		j.segurar({"tipo": certa})
		await _quadros(3)
		var achou: bool = j.alvo == s
		var toques := 0
		while is_instance_valid(s) and loja.sujeiras.has(s) and toques < 4:
			j.interagir()
			toques += 1
			await get_tree().create_timer(1.0 if s.eh_mancha() else 0.15).timeout
		ok(achou and not loja.sujeiras.has(s), "%s limpa com %s em %d toque(s)" % ["mancha" if certa == "esfregao" else "sujeira", certa, toques])
		j.esvaziar_mao()
	ok(int(dz.pendencias()["sujeira"]) == 0 and int(dz.pendencias()["manchas"]) == 0, "lista: chão limpo (%d peças)" % total_antes)
	for a in dz.teias.duplicate() + dz.mofos.duplicate():
		var certa := "vassoura" if a.tipo == "teia" else "esfregao"
		await _ir_ate(a)
		j.segurar({"tipo": certa})
		await _quadros(3)
		var achou: bool = j.alvo == a
		if (not dz.teias.is_empty() and a == dz.teias[0]) or (not dz.mofos.is_empty() and a == dz.mofos[0]):
			await _foto("4_%s" % a.tipo)
		var toques := 0
		while is_instance_valid(a) and (dz.teias.has(a) or dz.mofos.has(a)) and toques < 4:
			j.interagir()
			toques += 1
			await get_tree().create_timer(0.95 if certa == "esfregao" else 0.15).timeout
		ok(achou and not dz.teias.has(a) and not dz.mofos.has(a), "%s em %d toque(s)" % ["teia com a vassoura" if certa == "vassoura" else "mofo com o esfregão", toques])
		j.esvaziar_mao()
	dz._conferir()
	ok(dz.pronto(), "Dia 0 pronto pra abrir: %s" % dz.pendencias())


## Para num lugar livre a ~1,2 m do alvo, de frente pra ele, e (na 1ª pessoa) aponta os olhos.
func _ir_ate(a: Node3D) -> void:
	var p := a.global_position
	var melhor := Vector3.INF
	var frente := a.global_basis.z if a is Abandono else Vector3.ZERO
	var alto := p.y > 1.0
	for c in loja.nav.celulas_livres_em(loja.retangulo_lote().grow(-0.35)):
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		if d < (0.7 if alto else 0.8) or d > 1.6 or (alto and frente.dot(c - p) < 0.1):
			continue
		if absf(d - 1.1) < absf(Vector2(melhor.x - p.x, melhor.z - p.z).length() - 1.1) or not melhor.is_finite():
			melhor = c
	j.global_position = melhor + Vector3(0, 0.05, 0)
	var v := p + (Vector3(0, 0.1, 0) if not alto else Vector3.ZERO) - (j.global_position + Vector3(0, 1.35, 0))
	j.rotation.y = atan2(-v.x, -v.z)
	if vista == "primeira":
		j._pitch = atan2(v.y, Vector2(v.x, v.z).length())
		j.camera.rotation.x = j._pitch
	await _quadros(4)


func _foto(nome: String) -> void:
	if pasta == "" or DisplayServer.get_name() == "headless":
		return
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [pasta, vista, nome])
