extends Node
## Cliente e equipe no elevador: esperam na porta, entram com ela aberta, sobem com a cabine, saem antes de quem entra,
## dividem a viagem com o jogador e escolhem entre a escada e o elevador.
## godot --headless res://tests/teste_elevador_gente.tscn   (com `-- prints <pasta>` e tela, tira fotos)

const A := Loja.ALTURA_ANDAR

var _falhas := 0
var _total := 0
var _pasta := ""
var _cam: Camera3D
var loja: Loja
var el: Elevador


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
		RenderingServer.render_loop_enabled = false  # desenha só na hora da foto
	Jogo.caminho_save = "user://teste_elevador_gente.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.obra = {"feitas": [], "liberados": ["comodo", "patio", "andar2", "andar3"]}
	Jogo.layout = Jogo.layout_ampliado(2)
	Dados.config["tempo_comer_segundos"] = 3.0
	loja = Loja.new()
	add_child(loja)
	await _quadros(10)
	loja.jogador.global_position = Vector3(0, 0.1, 12.0)
	for o in loja.pecas:
		if Dados.peca(o.id_peca).has("assento"):
			o.set_meta("em_obra", true)  # térreo cheio
	var cadeiras: Array = []
	for i in 6:
		var andar := 1 if i < 5 else 2
		var x := -3.5 + 1.8 * (i % 5)
		var mesa := loja.colocar_peca({"id": "mesa_quadrada", "pos": [x, A * andar, 3.6]})
		cadeiras.append(loja.colocar_peca({"id": "cadeira_madeira", "pos": [x, A * andar, 3.6 + mesa.tamanho.z / 2.0 + 0.3], "giro": 180}))
	loja.layout_mudou()
	await _quadros(3)
	checar(not loja.reservar_assento(_solto()), "sem passagem, o lugar de cima não existe")
	el = loja.colocar_peca({"id": "elevador", "pos": _lugar(), "giro": 0}) as Elevador
	loja.layout_mudou()
	await _quadros(3)
	checar(loja.liga_andares(Vector3.ZERO, Vector3(0, A * 2, 0)) and not el.em_uso(), "só com o elevador, os andares se ligam")
	checar(RegrasObra.motivo_uso(loja, el) == "", "vazio, ele pode sair do lugar")
	for t: Callable in [_fila_grande, _com_o_jogador] if _pasta != "" else [_um_cliente, _garcom, _fila_grande, _com_o_jogador, _desistencias, _escolha]:
		print(t.get_method())
		await t.call()
		_limpar()
		await _quadros(5)
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func _um_cliente() -> void:
	var c := _cliente(1)
	checar(loja.reservar_assento(c) and int(c.assento["andar"]) == 1, "com o elevador, reserva a mesa do 2º andar")
	checar(RegrasObra.motivo_uso(loja, el) == "obra_uso_escada", "e o elevador já não pode ser mexido")
	el.ir(2)  # a cabine está longe: ele tem que esperar
	await _ate(func(): return el.andar == 2 and el.parado(), 12.0)
	c.ir_sentar()
	var r := await _seguir([c], func(): return c.sentado)
	checar(c.sentado and absf(c.global_position.y - A) < 0.02, "chamou, esperou, subiu e sentou (%s)" % c.global_position)
	_bem_comportado(r, "cliente subindo")
	checar(r["esperou"] > 20, "esperou a cabine do lado de fora, parado (%d quadros)" % r["esperou"])
	checar(c.collision_layer == 3, "fora da cabine volta a ser esbarrado e mirado")
	checar(not el.em_uso(), "e o elevador ficou livre")
	c.avaliacao = {"nota": 5.0, "nota_final": 5.0}
	c.pagamento = {"paga": true, "valor": 10.0, "gorjeta": 2.0}
	loja.lanche_entregue(c, true, {"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"]})
	r = await _seguir([c], _saiu.bind(weakref(c)))
	checar(not is_instance_valid(c), "comeu, desceu de elevador e foi embora")
	_bem_comportado(r, "cliente descendo")


func _garcom() -> void:
	Jogo.fase = "aberta"
	loja._proximo_cliente = 9999.0  # só os fregueses do teste: o garçom também anota pedido de quem chega
	var c := _cliente(7)
	c.pedido.bebida = ""
	c.pedido.extra = ""
	loja.reservar_assento(c)
	c.ir_sentar()
	Jogo.contratar({"nome": "Tati", "trait": "tranquilo", "funcao": "garcom", "salario": 30.0})
	if loja.funcionarios_nos.is_empty():
		loja._criar_funcionario(Jogo.funcionarios[-1])
	var g: Ajudante = loja.funcionarios_nos[-1]
	await _seguir([c], func(): return c.sentado)
	if not loja.esperando.has(c):
		loja.esperando.append(c)
	loja.deixar_lanche_pronto({"tipo": "lanche", "ingredientes": ["pao", "carne", "queijo"], "pontos_carne": ["ponto"], "numero": 7})
	var r := await _seguir([g], func(): return c.estado == "comendo")
	checar(c.estado == "comendo" and absf(g.global_position.y - A) < 0.02, "o garçom sobe com o lanche e entrega (%s)" % g.global_position)
	_bem_comportado(r, "garçom subindo")
	r = await _seguir([g], func(): return loja.pratos_na_mesa.is_empty() and g.global_position.y < 0.01 and g.global_position.distance_to(g.posto()) < 0.4)
	checar(loja.pratos_na_mesa.is_empty() and g.global_position.distance_to(g.posto()) < 0.45, "recolhe a louça de lá e volta pro posto (%s)" % g.global_position)
	_bem_comportado(r, "garçom descendo")
	await _ate(func(): return loja.clientes.is_empty(), 40.0)
	checar(RegrasObra.motivo_uso(loja, el) == "", "todo mundo desceu: o elevador volta a poder sair")
	Jogo.fase = "fechada"


## Cinco de uma vez: cabem quatro, o quinto espera a volta.
func _fila_grande() -> void:
	var gente: Array = []
	for i in 5:
		var c := _cliente(20 + i)
		c.global_position = loja.ponto_livre_perto(el.ponto_frente(0) + Vector3(-1.5 + 0.7 * i, 0, 2.0))
		checar(loja.reservar_assento(c), "cliente %d tem lugar" % (i + 1))
		gente.append(c)
	el.ir(2)
	await _ate(func(): return el.andar == 2 and el.parado(), 12.0)
	for c in gente:
		c.ir_sentar()
	var r := await _seguir(gente, func(): return gente.all(func(c): return c.sentado), "fila")
	checar(gente.all(func(c): return c.sentado), "os cinco sentaram")
	checar(r["lotacao"] >= 3 and r["lotacao"] <= 4, "dividindo a cabine, sem passar de 4 (%d)" % r["lotacao"])
	_bem_comportado(r, "cinco clientes")
	for c in gente:
		loja.liberar_assento(c)
		c._levantar()
		c.sair()
	r = await _seguir(gente, func(): return gente.all(func(c): return not is_instance_valid(c)))
	checar(gente.all(func(c): return not is_instance_valid(c)), "e os cinco desceram e foram embora")
	_bem_comportado(r, "cinco descendo")


## O jogador e os clientes na mesma cabine: cada um chega onde quer e ninguém tranca a passagem.
func _com_o_jogador() -> void:
	var j := loja.jogador
	await _ate(func(): return el.parado(), 10.0)
	el.ir(0)
	await _ate(func(): return el.andar == 0 and el.parado(), 12.0)
	j.global_position = el.to_global(Vector3(0, 0.05, -0.2))
	await _quadros(3)
	el.ir(2)  # o jogador vai pro 3º; o cliente está no 2º e quer descer
	var c := _cliente(40)
	c.global_position = loja.ponto_livre_perto(el.ponto_frente(1) + Vector3(0, 0, 0.5))
	c.global_position.y = A
	c.sair()
	var sobe := _cliente(41)  # e este, no térreo, quer o 2º
	sobe.global_position = el.ponto_frente(0) + Vector3(0, 0, 0.3)
	loja.reservar_assento(sobe)
	sobe.ir_sentar()
	var parou_no_dele := [false]
	await _ate(func():
		parou_no_dele[0] = parou_no_dele[0] or (el.andar == 2 and el.parado() and absf(j.global_position.y - A * 2) < 0.15)
		return parou_no_dele[0], 30.0)
	checar(parou_no_dele[0], "o jogador chega no 3º andar que pediu (y=%.2f)" % j.global_position.y)
	await _foto("com_o_jogador", el.to_global(Vector3(3.2, A * el.andar + 1.8, 4.2)), el.to_global(Vector3(0, A * el.andar + 1.0, 0)))
	j.rotation.y = el.rotation.y + PI
	j.mover_toque = Vector2(0, -1)
	await _quadros(60)
	j.mover_toque = Vector2.ZERO
	checar(not el.dentro(j.global_position) and j.global_position.y > A * 1.9, "e sai andando, sem ninguém na frente (%s)" % j.global_position)
	var ref := weakref(c) as WeakRef
	await _ate(func() -> bool: return ref.get_ref() == null and sobe.sentado, 60.0)
	checar(not is_instance_valid(c), "o do 2º andar desceu e foi embora")
	checar(sobe.sentado, "o do térreo subiu e sentou")
	# de volta: o jogador chama lá de cima e a cabine vem, mesmo com gente usando
	el.chamar(2)
	loja.liberar_assento(sobe)
	sobe._levantar()
	sobe.sair()
	await _ate(func(): return el.andar == 2 and el.parado(), 30.0)
	checar(el.andar == 2, "o jogador chama do 3º e ela vem")
	j.global_position = Vector3(0, 0.1, 12.0)


## Gente que some, muda de ideia ou larga a tarefa não trava a cabine.
func _desistencias() -> void:
	el.ir(0)
	await _ate(func(): return el.andar == 0 and el.parado(), 15.0)
	el.ir(2)
	await _ate(func(): return el.andar == 2 and el.parado(), 15.0)
	var c := _cliente(50)
	c.global_position = el.ponto_frente(0) + Vector3(0, 0, 0.6)
	loja.reservar_assento(c)
	c.ir_sentar()
	await _ate(func(): return el.em_uso(), 5.0)
	checar(RegrasObra.motivo_uso(loja, el) == "obra_uso_elevador", "com gente esperando, não dá pra mexer nele")
	loja.liberar_assento(c)
	c.sair()  # desistiu na fila
	await _ate(_saiu.bind(weakref(c)), 30.0)
	checar(not is_instance_valid(c) and not el.em_uso(), "quem desiste na fila vai embora a pé e solta o elevador")
	# muda de ideia dentro da cabine, andando
	c = _cliente(51)
	c.global_position = el.ponto_frente(0) + Vector3(0, 0, 0.6)
	loja.reservar_assento(c)
	c.ir_sentar()
	await _ate(func(): return el._fase == "andando" and el.dentro(c.global_position), 25.0)
	checar(el.dentro(c.global_position), "está subindo")
	loja.layout_mudou()
	loja.liberar_assento(c)
	c.sair()
	var r := await _seguir([c], _saiu.bind(weakref(c)))
	checar(not is_instance_valid(c), "mudou de ideia no meio da subida: desce e vai embora")
	_bem_comportado(r, "mudou de ideia")
	# some de dentro da cabine
	c = _cliente(52)
	c.global_position = el.ponto_frente(0) + Vector3(0, 0, 0.6)
	loja.reservar_assento(c)
	c.ir_sentar()
	await _ate(func(): return el._fase == "andando" and el.dentro(c.global_position), 25.0)
	loja.clientes.erase(c)
	loja.liberar_assento(c)
	c.free()
	el.ir(0)
	await _ate(func(): return el.andar == 0 and el.parado() and not el.em_uso(), 25.0)
	checar(el.andar == 0 and not el.em_uso(), "quem some não prende a cabine")
	# largou a rota lá dentro (funcionário que muda de tarefa) e depois ganhou outra
	c = _cliente(53)
	c.global_position = el.ponto_frente(0) + Vector3(0, 0, 0.6)
	loja.reservar_assento(c)
	c.ir_sentar()
	await _ate(func(): return el._fase == "andando" and el.dentro(c.global_position), 25.0)
	c._rota.clear()
	c.estado = "balcao"
	await _ate(func(): return el.parado(), 15.0)
	await _quadros(60)
	checar(el.dentro(c.global_position), "sem rota, segue dentro da cabine (y=%.2f, cabine %.2f)" % [c.global_position.y, el._cabine.global_position.y])
	c.estado = "esperando"
	c.ir_sentar()
	await _seguir([c], func(): return c.sentado)
	checar(c.sentado and c.collision_layer == 3, "com rota nova, sai e senta")


## Com escada e elevador: um lance perto vai de escada, dois andares vão de elevador, e um cobre a falta do outro.
func _escolha() -> void:
	el.ir(0)
	await _ate(func(): return el.andar == 0 and el.parado(), 15.0)
	var esc := loja.colocar_peca({"id": "escada", "pos": _lugar_escada(0), "giro": 0})
	var esc2 := loja.colocar_peca({"id": "escada", "pos": _lugar_escada(1), "giro": 0})
	loja.layout_mudou()
	await _quadros(3)
	var no_poco := func(rota: Array[Vector3]) -> bool: return rota.any(func(p): return el.no_poco(p))
	var pe := loja.pontos_da_escada(esc, true)[0]
	var topo := loja.pontos_da_escada(esc, true)[3]
	checar(not no_poco.call(loja.caminho(pe, topo)), "do pé da escada pro alto dela: vai de escada")
	checar(no_poco.call(loja.caminho(el.ponto_frente(0), el.ponto_frente(1))), "da porta do elevador: vai de elevador")
	checar(no_poco.call(loja.caminho(loja.porta_entrada, el.ponto_frente(2))), "dois andares: elevador")
	checar(not no_poco.call(loja.caminho(loja.porta_entrada, loja.ponto_pedido)), "no mesmo andar ninguém entra nele")
	el.set_meta("em_obra", true)
	checar(not no_poco.call(loja.caminho(el.ponto_frente(0), el.ponto_frente(2))), "elevador na mão do jogador: escada")
	el.remove_meta("em_obra")
	esc2.set_meta("em_obra", true)
	checar(no_poco.call(loja.caminho(pe, Vector3(topo.x, A * 2, topo.z))), "sem a escada do 3º andar: elevador")
	esc2.remove_meta("em_obra")
	var c := _cliente(60)
	loja.reservar_assento(c)
	checar(RegrasObra.motivo_uso(loja, el) == "", "com escada, dá pra tirar o elevador mesmo com gente lá em cima")
	checar(RegrasObra.motivo_uso(loja, esc) == "", "e com elevador, dá pra tirar a escada")
	c.ir_para(loja.nascer)
	c._rota.assign(loja.caminho(el.ponto_frente(0), el.ponto_frente(2)))
	checar(RegrasObra.motivo_uso(loja, el) == "obra_uso_elevador", "com alguém a caminho dele, não")
	c._rota.clear()
	c.ir_sentar()
	await _seguir([c], func(): return c.sentado)
	checar(c.sentado, "e o cliente chega na mesa")


# --- Apoio ------------------------------------------------------------------------------------------

func _bem_comportado(r: Dictionary, quem: String) -> void:
	checar(r["na_cabine"] > 30, "%s: usou o elevador (%d quadros na cabine)" % [quem, r["na_cabine"]])
	checar(r["porta"] == 0, "%s: ninguém atravessa porta fechada (%d)" % [quem, r["porta"]])
	checar(r["pe"] < 0.12, "%s: pé no piso da cabine ou do andar (maior folga %.2f m)" % [quem, r["pe"]])
	checar(r["salto"] < 0.12, "%s: sem saltos (%.2f m num quadro)" % [quem, r["salto"]])


## Acompanha todos de `gente` até `fim`, medindo o que não pode acontecer.
func _seguir(gente: Array, fim: Callable, foto := "") -> Dictionary:
	var r := {"na_cabine": 0, "porta": 0, "pe": 0.0, "salto": 0.0, "lotacao": 0, "esperou": 0}
	var antes := {}
	var fotos := {}
	var t := 0.0
	Engine.time_scale = 1.0 if _pasta != "" else 2.0
	while t < 90.0 and not fim.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		var dentro := 0
		for c in gente:
			if not is_instance_valid(c):
				continue
			var p: Vector3 = c.global_position
			var l := el.to_local(p)
			var na := absf(l.x) < 1.0 and absf(l.z) < 0.9
			if na:
				dentro += 1
				r["na_cabine"] += 1
				r["pe"] = maxf(r["pe"], absf(p.y - el._cabine.global_position.y))
			else:
				r["pe"] = maxf(r["pe"], absf(p.y - loja.chao_em(p)))
			if antes.has(c):
				var la := el.to_local(antes[c])
				var cruzou := (la.z - 0.95) * (l.z - 0.95) < 0.0 and absf(l.x) < 1.0
				if cruzou and (el._aberta < 0.85 or absf(l.y - A * el.andar) > 0.1 or absf(l.x) > 0.6):
					r["porta"] += 1
				# o que andou além do passo normal daquele quadro
				r["salto"] = maxf(r["salto"], p.distance_to(antes[c]) - 4.5 * get_process_delta_time())
				if not na and p.distance_to(antes[c]) < 0.001 and el.em_uso():
					r["esperou"] += 1
			antes[c] = p
		r["lotacao"] = maxi(r["lotacao"], dentro)
		if foto != "" and _pasta != "":
			for m: Array in [["esperando", el._viagens.size() >= 4 and el._fase == "andando" and el.andar == 2], ["subindo", dentro >= 3 and el._fase == "andando" and el._cabine.position.y > 0.4], ["chegando", el.andar == 1 and el._fase == "parado" and el._viagens.values().any(func(v): return v["fase"] == "saindo")]]:
				if m[1] and not fotos.has(m[0]):
					fotos[m[0]] = true
					await _foto(foto + "_" + m[0], el.to_global(Vector3(4.2, 1.9 + (A if m[0] == "chegando" else 0.0), 1.9)), el.to_global(Vector3(0, 1.2 + (A if m[0] == "chegando" else 0.0), 0.7)))
	Engine.time_scale = 1.0
	if t >= 90.0:  # não chegou: onde cada um ficou
		print("     cabine: %s andar %d → %d, pedidos %s" % [el._fase, el.andar, el.destino, el._pedidos()])
		for c in gente:
			if is_instance_valid(c):
				print("     %s %s rota %s viagem %s" % [c.global_position, c.estado, c._rota, el._viagens.get(c.get_instance_id(), {})])
	return r


func _ate(fim: Callable, limite: float) -> void:
	var t := 0.0
	Engine.time_scale = 2.0
	while t < limite and not fim.call():
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0


func _limpar() -> void:
	for c in loja.clientes.duplicate():
		if is_instance_valid(c):
			loja.liberar_assento(c)
			c.free()
	loja.clientes.clear()
	loja.esperando.clear()
	loja.fila_pedido.clear()
	for lista in [loja.pratos_na_mesa, loja.dinheiros, loja.lanches_prontos]:
		for p in lista.duplicate():
			if is_instance_valid(p):
				p.free()
		lista.clear()
	for f in loja.funcionarios_nos.duplicate():
		if is_instance_valid(f):
			f.free()
	loja.funcionarios_nos.clear()
	Jogo.funcionarios.clear()


func _solto() -> Cliente:
	var c := Cliente.new()
	c.queue_free()
	return c


func _cliente(n: int) -> Cliente:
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


## Um canto do salão onde a cabine (2 × 2) e 1,5 m na frente dela ficam livres em todos os andares.
func _lugar() -> Array:
	var r := loja.retangulo_lote()
	for x in range(1, int(r.size.x)):
		for z in range(int(r.size.y) - 3, 0, -1):
			var p := Vector3(r.position.x + x, 0, r.position.y + z)
			var cabe := true
			for k in 3:
				var g := loja._nav_do_andar(k)
				for dx in range(-3, 4):
					for dz in range(-2, 6):
						cabe = cabe and g.livre(p + Vector3(dx * 0.45, 0, dz * 0.48))
			if cabe and loja.nav.ligado(loja.ponto_pedido, p + Vector3(0, 0, 1.45)) and (p - loja.ponto_pedido).dot(loja.frente_balcao) > 1.0:
				return [p.x, 0, p.z]
	checar(false, "tem lugar pro elevador")
	return [0, 0, 0]


func _lugar_escada(andar: int) -> Array:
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
			if cabe and g.ligado(el.ponto_frente(andar), p + Vector3(0, 0, 2.3)):
				return [p.x, p.y, p.z]
	checar(false, "tem lugar pra escada no andar %d" % andar)
	return [0, andar * A, 0]


func _foto(nome: String, de: Vector3, pra: Vector3) -> void:
	if _pasta == "":
		return
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 60
		loja.add_child(_cam)
	var antes := get_viewport().get_camera_3d()
	var ts := Engine.time_scale
	Engine.time_scale = 0.01
	_cam.global_position = de
	_cam.look_at(pra)
	_cam.current = true
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	print("print ", nome)
	if antes != null:
		antes.current = true
	Engine.time_scale = ts


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _saiu(ref: WeakRef) -> bool:
	return ref.get_ref() == null
