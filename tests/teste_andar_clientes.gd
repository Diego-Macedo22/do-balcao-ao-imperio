extends Node
## Clientes nos andares de cima: sobem a escada com o pé no degrau, sentam, comem, descem e vão embora.
## godot --headless res://tests/teste_andar_clientes.tscn   (com `-- prints <pasta>` e tela, tira fotos)

const A := Loja.ALTURA_ANDAR

var _falhas := 0
var _total := 0
var _pasta := ""
var _cam: Camera3D


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if not certo:
		_falhas += 1
	print("  ok  " if certo else "  FALHOU  ", nome)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "prints":
		_pasta = args[1]
		DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.caminho_save = "user://teste_andar_clientes.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.obra = {"feitas": [], "liberados": ["comodo", "patio", "andar2", "andar3"]}
	Jogo.layout = Jogo.layout_ampliado(2)
	Dados.config["tempo_comer_segundos"] = 4.0
	var loja := Loja.new()
	add_child(loja)
	await _quadros(10)
	loja.jogador.global_position = Vector3(0, 0.1, 11.0)
	var de_baixo := loja.pecas.filter(func(o): return Dados.peca(o.id_peca).has("assento"))
	var mesa_cima := loja.colocar_peca({"id": "mesa_quadrada", "pos": [0.5, A, 3.0]})
	var cadeira: ObjetoLoja = loja.colocar_peca({"id": "cadeira_madeira", "pos": [0.5, A, 3.0 + mesa_cima.tamanho.z / 2.0 + 0.3], "giro": 180})
	loja.layout_mudou()
	await _quadros(3)
	checar(loja.mesa_do_lugar(cadeira.global_position) == mesa_cima, "a cadeira de cima usa a mesa de cima")
	checar(loja.mesa_do_lugar(cadeira.global_position * Vector3(1, 0, 1)) != mesa_cima, "e quem está embaixo dela não")

	print("Sem escada")
	var c := _cliente(loja, 1)
	for o in de_baixo:
		o.set_meta("em_obra", true)  # térreo cheio
	checar(not loja.reservar_assento(c), "sem escada, o lugar de cima não existe")

	print("Com escada")
	var escada := loja.colocar_peca({"id": "escada", "pos": _lugar_pra_escada(loja, 0), "giro": 0})
	loja.layout_mudou()
	await _quadros(3)
	checar(loja.reservar_assento(c) and c.assento["obj"] == cadeira, "térreo cheio e escada: reserva a cadeira de cima")
	var rota := loja.caminho(c.global_position, cadeira.global_position)
	checar(absf(rota[-1].y - A) < 0.01 and rota.any(func(p): return absf(p.y) < 0.01), "o caminho carrega a altura (%s)" % [rota])
	checar(loja.caminho(loja.nascer, loja.ponto_pedido).all(func(p): return p.y == 0.0), "no térreo continua tudo no chão")
	loja._atualizar_filas()  # como na partida: quem espera com lugar vai sentar
	await _seguir(loja, c, func(): return c.sentado, escada, "sobe")
	await _quadros(40)
	checar(c.sentado and absf(c.global_position.y - A) < 0.02 and Vector2(c.global_position.x - cadeira.global_position.x, c.global_position.z - cadeira.global_position.z).length() < 0.5, "sentou na cadeira do 2º andar (%s)" % c.global_position)
	loja.camera_jogo.trocar("inclinada")
	await _quadros(20)
	checar(not c.visible, "de cima, com o jogador no térreo, ele some da vista")
	checar(c.acao(loja.jogador) == "", "e não dá pra servir de outro andar")
	loja.jogador.global_position = Vector3(3.0, A + 0.05, 3.0)
	await _quadros(10)
	checar(c.visible, "subiu também: o cliente aparece")
	await _foto(loja, "comendo", mesa_cima.global_position + Vector3(2.2, 1.9, 2.6), mesa_cima.global_position + Vector3(0, 0.6, 0))
	loja.jogador.global_position = Vector3(0, 0.1, 11.0)
	loja.camera_jogo.trocar("primeira")
	c.avaliacao = {"nota": 5.0, "nota_final": 5.0}
	c.pagamento = {"paga": true, "valor": 10.0, "gorjeta": 2.0}
	loja.lanche_entregue(c, true, {"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"]})
	checar(c.estado == "comendo" and c.prato != null and c.prato.global_position.y > A + 0.4, "o prato vai pra mesa de cima")
	Engine.time_scale = 3.0
	await _seguir(loja, c, func(): return c.estado == "saindo", null, "")
	checar(loja.pratos_na_mesa.any(func(p): return is_instance_valid(p) and p.sujo and p.global_position.y > A), "sobra a louça lá em cima")
	checar(loja.dinheiros.any(func(d): return is_instance_valid(d) and d.global_position.y > A), "e o dinheiro na mesa")
	await _seguir(loja, c, func(): return not is_instance_valid(c), escada, "desce")
	checar(not is_instance_valid(c), "desceu e foi embora")
	Engine.time_scale = 1.0

	await _garcom(loja, cadeira, escada)

	print("Preferência e 3º andar")
	for p in loja.pratos_na_mesa.duplicate() + loja.dinheiros.duplicate():
		if is_instance_valid(p):
			p.free()
	loja.pratos_na_mesa.clear()
	loja.dinheiros.clear()
	for o in de_baixo:
		o.remove_meta("em_obra")
	var em_cima := 0
	for i in 200:
		var q := Cliente.new()
		if loja.reservar_assento(q) and q.assento["andar"] == 1:
			em_cima += 1
		loja.liberar_assento(q)
		q.free()
	checar(em_cima > 35 and em_cima < 90, "com lugar no térreo, uns 30%% sobem (%d de 200)" % em_cima)
	var esc2 := loja.colocar_peca({"id": "escada", "pos": _lugar_pra_escada(loja, 1), "giro": 0})
	var mesa3 := loja.colocar_peca({"id": "mesa_quadrada", "pos": [-0.5, A * 2, 3.0]})
	var cad3 := loja.colocar_peca({"id": "cadeira_madeira", "pos": [-0.5, A * 2, 3.0 + mesa3.tamanho.z / 2.0 + 0.3], "giro": 180})
	loja.layout_mudou()
	for o in de_baixo + [cadeira]:
		o.set_meta("em_obra", true)
	c = _cliente(loja, 2)
	checar(loja.reservar_assento(c) and c.assento["obj"] == cad3, "só sobrou o 3º andar: é pra lá")
	Engine.time_scale = 2.0
	c.ir_sentar()
	await _seguir(loja, c, func(): return c.sentado, null, "")
	await _quadros(40)
	checar(c.sentado and absf(c.global_position.y - A * 2) < 0.02, "subiu as duas escadas e sentou (y=%.2f)" % c.global_position.y)
	# desiste no meio da escada: a rota sai de onde ele está
	loja.liberar_assento(c)
	c.sair()
	for i in 1200:
		await get_tree().process_frame
		if c.global_position.y < A * 1.5:
			break
	var meio := loja.caminho(c.global_position, loja.nascer)
	checar(loja._escada_embaixo_dos_pes(c.global_position) == esc2 and meio[0].y < c.global_position.y, "no meio da rampa, refazer o caminho termina a descida")
	c.recalcular_rota()
	await _seguir(loja, c, func(): return not is_instance_valid(c), null, "")
	checar(not is_instance_valid(c), "e chega na rua")
	Engine.time_scale = 1.0
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


## O garçom leva o lanche lá em cima, desce, sobe de novo pela louça; e a escada não sai com gente em cima.
func _garcom(loja: Loja, cadeira: ObjetoLoja, escada: ObjetoLoja) -> void:
	print("Garçom")
	for p in loja.pratos_na_mesa.duplicate() + loja.dinheiros.duplicate():
		if is_instance_valid(p):
			p.free()
	loja.pratos_na_mesa.clear()
	loja.dinheiros.clear()
	Jogo.fase = "aberta"
	loja._proximo_cliente = 9999.0  # só os fregueses do teste: o garçom também anota pedido de quem chega
	Dados.config["tempo_comer_segundos"] = 1.0
	checar(RegrasObra.motivo_uso(loja, escada) == "", "ninguém em cima: a escada pode sair")
	var c := _cliente(loja, 7)
	c.pedido.bebida = ""
	c.pedido.extra = ""
	checar(loja.reservar_assento(c) and c.assento["obj"] == cadeira, "o cliente vai pra mesa de cima")
	checar(RegrasObra.motivo_uso(loja, escada) == "obra_uso_escada", "e a escada já não pode ser mexida")
	checar(loja.construcao.acao_levantar(escada).begins_with("!"), "nem levantada andando pela loja")
	loja._atualizar_filas()
	Jogo.contratar({"nome": "Tati", "trait": "tranquilo", "funcao": "garcom", "salario": 30.0})
	if loja.funcionarios_nos.is_empty():
		loja._criar_funcionario(Jogo.funcionarios[-1])
	checar(loja.funcionarios_nos.size() == 1, "um garçom só na loja")
	var g: Ajudante = loja.funcionarios_nos[-1]
	Engine.time_scale = 3.0
	await _seguir(loja, c, func(): return c.sentado, null, "")
	if not loja.esperando.has(c):
		loja.esperando.append(c)
	loja.deixar_lanche_pronto({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"], "numero": 7})
	await _seguir(loja, g, func(): return c.estado == "comendo", escada, "garçom sobe")
	checar(c.estado == "comendo" and absf(g.global_position.y - A) < 0.02 and g.global_position.distance_to(c.global_position) < 1.6, "garçom entrega do lado da mesa, no 2º andar (%s)" % g.global_position)
	checar(RegrasObra.motivo_uso(loja, escada) == "obra_uso_escada", "com os dois lá em cima, a escada fica")
	loja.camera_jogo.trocar("cima")
	await _quadros(10)
	checar(not g.visible or g.global_position.y < 1.0, "de cima, o garçom do outro andar some")
	loja.camera_jogo.trocar("primeira")
	await _seguir(loja, g, func(): return not loja.pratos_na_mesa.any(func(p): return is_instance_valid(p)), null, "")
	checar(loja.pratos_na_mesa.filter(func(p): return is_instance_valid(p) and p.sujo).is_empty(), "recolhe a louça de lá")
	await _seguir(loja, g, func(): return g.global_position.y < 0.01 and g.global_position.distance_to(g.posto()) < 0.35, escada, "garçom desce")
	checar(g.global_position.distance_to(g.posto()) < 0.4, "e volta pro posto no térreo (%s)" % g.global_position)
	await _seguir(loja, g, func(): return loja.clientes.is_empty(), null, "")
	checar(RegrasObra.motivo_uso(loja, escada) == "", "todo mundo desceu: a escada volta a poder sair")
	# sem escada, louça de cima não chama a equipe
	checar(loja.liga_andares(g.global_position, cadeira.global_position), "com escada, os andares se ligam")
	escada.set_meta("em_obra", true)
	checar(not loja.liga_andares(g.global_position, cadeira.global_position), "escada na mão do jogador: não")
	escada.remove_meta("em_obra")
	loja.funcionarios_nos.erase(g)
	g.queue_free()
	Jogo.funcionarios.clear()
	Jogo.fase = "fechada"
	Dados.config["tempo_comer_segundos"] = 4.0
	Engine.time_scale = 1.0


func _cliente(loja: Loja, n: int) -> Cliente:
	var p := Pedido.new()
	p.receita = "x_salada"
	p.responsavel = "jogador"
	var c := Cliente.new()
	loja.add_child(c)
	c.preparar(loja, n, "normal", p, RandomNumberGenerator.new())
	c.paciencia_max = 9999.0
	c.paciencia = 9999.0
	c.global_position = loja.ponto_pedido + loja.frente_balcao * 0.6
	c.estado = "esperando"
	loja.clientes.append(c)
	loja.esperando.append(c)
	return c


## Um canto do lote onde a escada (1 x 4) e as duas pontas ficam livres.
func _lugar_pra_escada(loja: Loja, andar: int) -> Array:
	var r := loja.retangulo_lote()
	var g := loja._nav_do_andar(andar)
	var acima := loja._nav_do_andar(andar + 1)
	for x in range(int(r.size.x) - 1, -1, -1):
		for z in range(int(r.size.y) - 5, 0, -1):
			var p := Vector3(r.position.x + x + 0.5, andar * A, r.position.y + z + 2.0)
			var cabe := true
			for dz in range(-5, 6):
				for dx in [-0.25, 0.25]:
					var q := p + Vector3(dx, 0, dz * 0.5 + (0.25 if dz <= 0 else -0.25))
					cabe = cabe and g.livre(q) and acima.livre(q)
			if cabe and g.ligado(loja.ponto_pedido if andar == 0 else loja.pontos_da_escada(loja.escadas()[0], true)[3], p + Vector3(0, 0, 2.3)):
				return [p.x, p.y, p.z]
	checar(false, "tem lugar pra escada no andar %d" % andar)
	return [0, andar * A, 0]


## Acompanha até `fim`. Com `escada`: na rampa o pé fica rente ao degrau, e fora dela no chão de algum andar.
func _seguir(loja: Loja, c: Node3D, fim: Callable, escada: ObjetoLoja, verbo: String) -> void:
	var pior := 0.0
	var salto := 0.0
	var na_rampa := 0
	var foto := false
	var antes := c.global_position
	var t := 0.0
	while t < 70.0:  # s de jogo
		await get_tree().process_frame
		t += get_process_delta_time()
		if not is_instance_valid(c) or fim.call():
			break
		var p := c.global_position
		salto = maxf(salto, absf(p.y - antes.y) - Vector2(p.x - antes.x, p.z - antes.z).length())
		antes = p
		if escada == null:
			continue
		var l := escada.to_local(p)
		if absf(l.x) < 0.5 and absf(l.z) < escada.tamanho.z / 2.0:
			na_rampa += 1
			pior = maxf(pior, absf(l.y - A * (0.5 - l.z / escada.tamanho.z)))
			if not foto and absf(l.z) < 0.4 and verbo == "sobe":
				foto = true
				await _foto(loja, "subindo", escada.to_global(Vector3(-3.0, 2.2, 2.6)), escada.to_global(Vector3(0, 1.9, 0)))
				antes = c.global_position
		else:
			pior = maxf(pior, absf(p.y - loja.chao_em(p)))
	if escada != null:
		checar(na_rampa > 5 and pior < 0.12, "%s a escada com o pé no degrau (maior folga %.2f m em %d quadros)" % [verbo, pior, na_rampa])
		checar(salto < 0.05, "sem pular de altura (%.2f)" % salto)


func _foto(loja: Loja, nome: String, de: Vector3, pra: Vector3) -> void:
	if _pasta == "":
		return
	if _cam == null:
		_cam = Camera3D.new()
		loja.add_child(_cam)
	var antes := get_viewport().get_camera_3d()
	var ts := Engine.time_scale
	Engine.time_scale = 0.01
	_cam.global_position = de
	_cam.look_at(pra)
	_cam.current = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	print("print ", nome)
	if antes != null:
		antes.current = true
	Engine.time_scale = ts


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
