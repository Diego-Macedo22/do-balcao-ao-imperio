extends Node
## Ninguém fica preso na loja: com qualquer arrumação de mesas, todo freguês servido senta, come e vai embora.
## godot --headless --fixed-fps 26 --path . res://tests/teste_clientes_presos.tscn -- [cadeiras,apertado,cruzando,empurrando,barrado,dia]

const LIMITE := 45.0  # s de jogo pra atravessar a loja, comer (14 s) e sair

var ok := 0
var falhas := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var quais: PackedStringArray = args[0].split(",") if not args.is_empty() else PackedStringArray(["cadeiras", "apertado", "cruzando", "empurrando", "barrado", "dia"])
	Jogo.caminho_save = "user://teste_presos_%s.json" % quais[0]
	for q in quais:
		print(q)
		await call("_" + q)
	print("%d/%d checagens de cliente preso passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _loja() -> Loja:
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 2
	Jogo.evento_dia = {}
	Jogo.iniciar_dia()
	# a excursão da escola entra com a turma inteira: aqui só contam os fregueses do teste
	Missoes.evento_de_hoje().merge({"id": "", "fim": true}, true)
	var loja := Negocio.nova_loja()
	add_child(loja)
	for i in 4:
		await get_tree().physics_frame
	loja.jogador.global_position = Vector3(1.0, 0.1, -1.0)
	Jogo.fase = "aberta"
	loja._proximo_cliente = 99999.0
	return loja


func _cliente(loja: Loja, n: int, onde: Vector3) -> Cliente:
	var p := Pedido.new()
	p.receita = "burger"
	p.responsavel = "jogador"
	var c := Cliente.new()
	loja.add_child(c)
	c.preparar(loja, n, "normal", p, RandomNumberGenerator.new())
	c.global_position = onde
	c.estado = "esperando"
	loja.clientes.append(c)
	loja.esperando.append(c)
	return c


func _servir(c: Cliente) -> void:
	c.receber_lanche({"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "", "numero": c.numero}, 1.0)


func _cadeiras_de(loja: Loja) -> Array:
	return loja.pecas.filter(func(o): return is_instance_valid(o) and Dados.peca(o.id_peca).has("assento"))


## Espera a loja esvaziar. Devolve quem ficou: [estado, posição, rota].
func _esvaziar(loja: Loja, limite := LIMITE) -> Array:
	var t := 0.0
	while t < limite and not loja.clientes.is_empty():
		await get_tree().process_frame
		get_tree().paused = false
		t += get_process_delta_time()
	var ficou := loja.clientes.filter(func(c): return is_instance_valid(c)).map(func(c): return "#%d %s em (%.2f, %.2f) sentado=%s lugar=%s rota=%s" % [c.numero, c.estado, c.global_position.x, c.global_position.z, c.sentado, c.assento.get("pos"), c._rota])
	for c in loja.clientes.duplicate():
		loja.cliente_saiu(c)
		c.queue_free()
	for p in loja.pratos_na_mesa.duplicate() + loja.dinheiros.duplicate() + loja.sujeiras.duplicate():
		if is_instance_valid(p):
			p.queue_free()
	loja.pratos_na_mesa.clear()
	loja.dinheiros.clear()
	loja.sujeiras.clear()
	await get_tree().process_frame
	return ficou


## Cada cadeira da loja, vindo dos dois guichês e da porta, com o lanche chegando antes de sentar (o jogador foi rápido).
func _rodada(loja: Loja, nome: String) -> void:
	for cad: ObjetoLoja in _cadeiras_de(loja):
		for de: Vector3 in [loja.guiches()[0], loja.guiches()[-1], loja.ponto_pedido + loja.frente_balcao * 4.0]:
			for outra in _cadeiras_de(loja):
				if outra != cad:
					outra.set_meta("em_obra", true)
			var c := _cliente(loja, 1, de)
			var tem := loja.reservar_assento(c)
			for outra in _cadeiras_de(loja):
				outra.remove_meta("em_obra")
			if not tem:
				loja.cliente_saiu(c)
				c.queue_free()
				continue
			loja._atualizar_filas()
			_servir(c)
			var ficou := await _esvaziar(loja)
			checar(ficou.is_empty(), "%s: cadeira (%.2f, %.2f), vindo de (%.1f, %.1f): %s" % [nome, cad.position.x, cad.position.z, de.x, de.z, ficou])


func _cadeiras() -> void:
	var loja := await _loja()
	await _rodada(loja, "loja inicial")
	loja.free()


## Mesas encostadas na parede, no canto e uma na outra: tem cadeira sem nenhum chão livre do lado.
func _apertado() -> void:
	for caso: Array in [["encostada na parede", Vector3(0.4, 0, 0)], ["no canto da porta", Vector3(0.3, 0, 0.75)], ["mesas juntas", Vector3(0, 0, 0), Vector3(0, 0, -0.7)], ["meio passo pro lado", Vector3(-0.25, 0, 0.25)]]:
		var loja := await _loja()
		for o in loja.pecas:
			if is_instance_valid(o) and (o.id_peca == "mesa" or Dados.peca(o.id_peca).has("assento")):
				var d: Vector3 = caso[1]
				if o.position.z > 4.5 and caso.size() > 2:
					d = caso[2]
				o.position += d
				o.position.x = minf(o.position.x, 4.2)
		loja.nav = loja.montar_nav()
		await _rodada(loja, caso[0])
		loja.free()


## Quatro de uma vez, saindo e chegando pelo mesmo corredor.
func _cruzando() -> void:
	var loja := await _loja()
	for rodada in 8:
		seed(rodada)
		for k in 4:
			var c := _cliente(loja, k + 1, loja.ponto_pedido + loja.frente_balcao * (0.6 + 0.9 * k) + Vector3(randf_range(-1.5, 1.5), 0, 0))
			loja.reservar_assento(c)
		loja._atualizar_filas()
		for c in loja.clientes.duplicate():
			if randf() < 0.7:
				_servir(c)
		for i in 26 * randi_range(2, 6):
			await get_tree().process_frame
		for c in loja.clientes.duplicate():
			if c.estado == "esperando":
				_servir(c)
		var ficou := await _esvaziar(loja, 60.0)
		checar(ficou.is_empty(), "rodada %d: %s" % [rodada, ficou])
	loja.free()


## O jogador leva o lanche até o freguês que ainda está andando, fica colado nele e vai pro próximo.
func _empurrando() -> void:
	var loja := await _loja()
	for rodada in 14:
		seed(100 + rodada)
		for k in 2 + rodada % 3:
			var c := _cliente(loja, k + 1, loja.ponto_pedido + loja.frente_balcao * (0.6 + 0.9 * k) + Vector3(randf_range(-1.0, 4.0), 0, 0))
			loja.reservar_assento(c)
		loja._atualizar_filas()
		for c in loja.clientes.duplicate():
			var lado := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.3, 0.6)
			for i in randi_range(15, 70):
				loja.jogador.global_position = c.global_position + lado + Vector3(0, 0.1, 0)
				await get_tree().process_frame
				get_tree().paused = false
			if is_instance_valid(c) and c.estado == "esperando":
				_servir(c)
		var ficou := await _esvaziar(loja, 60.0)
		checar(ficou.is_empty(), "rodada %d: %s" % [rodada, ficou])
	loja.free()


## O caminho que ele já tinha escolhido fecha no meio (um móvel, uma caixa, um empurrão pra trás da quina): ele dá a volta ou
## se espreme, indo pra mesa e indo embora.
func _barrado() -> void:
	var loja := await _loja()
	for indo: bool in [true, false]:
		for x in [-1.0, 0.75, 2.0]:
			var c := _cliente(loja, 1, Vector3(x, 0, 1.25))
			loja.reservar_assento(c)
			loja._atualizar_filas()
			_servir(c)
			if not indo:
				loja.liberar_assento(c)
				c.sair()
			# um cercado em volta dele inteiro, sem saída nenhuma
			loja.nav.bloquear(Vector3(x, 0, 2.25), Vector3(5.0, 1, 0.4), 0.0, 0.0)
			loja.nav.bloquear(Vector3(x - 2.0, 0, 1.25), Vector3(0.4, 1, 3.0), 0.0, 0.0)
			loja.nav.bloquear(Vector3(x + 2.0, 0, 1.25), Vector3(0.4, 1, 3.0), 0.0, 0.0)
			var ficou := await _esvaziar(loja, 60.0)
			checar(ficou.is_empty(), "%s de x=%.2f: %s" % ["indo pra mesa" if indo else "indo embora", x, ficou])
			loja.reconstruir_navegacao()
	loja.free()


## Dias corridos com o jogador atendendo ligeiro: na hora de fechar a loja esvazia sozinha.
func _dia() -> void:
	for semente in [4, 9, 16]:
		var loja := await _loja()
		loja._rng.seed = semente
		seed(semente)
		loja._proximo_cliente = 1.0
		loja.tempo_dia = 60.0
		var quando := {}
		var t := 0.0
		while t < 420.0 and not loja.hora_da_limpeza and Jogo.fase in ["aberta", "fechando"]:
			await get_tree().process_frame
			get_tree().paused = false
			t += get_process_delta_time()
			for p in loja.pratos_na_mesa.duplicate():
				if is_instance_valid(p) and p.sujo:
					p.recolher()
			for c: Cliente in loja.clientes.duplicate():
				c.paciencia = c.paciencia_max
				if c.estado == "balcao" and c.chegou():
					loja.anotar_pedido(c, "jogador")
					quando[c] = t + randf_range(0.0, 14.0)
				elif c.estado == "esperando" and t >= float(quando.get(c, INF)):
					_servir(c)
		checar(loja.clientes.is_empty(), "dia %d: a loja esvaziou depois das 20h (%s)" % [semente, loja.clientes.map(func(c): return "%s %s" % [c.estado, c.global_position])])
		loja.free()
