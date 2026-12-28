extends Node
## O jogador sai pra explorar e a equipe toca a loja: ninguém fica sem atender por culpa da distância, o delivery sai e o
## dia sempre termina, até quando falta gente, ingrediente ou entregador.
## godot --headless --fixed-fps 30 res://tests/teste_sem_voce.tscn [-- <caso>...]

const LONGE := Vector3(150.0, 0.1, 190.0)
const TODOS := ["cozinheiro", "cozinheiro", "atendente", "garcom", "zelador", "gerente"]

var _falhas := 0
var _total := 0
var loja: Loja


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if not certo:
		_falhas += 1
	print("  ok  " if certo else "  FALHOU  ", nome)


func _ready() -> void:
	Jogo.caminho_save = "user://teste_sem_voce_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var casos: Array[Callable] = [_dia_inteiro, _dois_entregadores, _sem_gerente, _sem_garcom, _turno_da_manha, _prato_que_ninguem_sabe, _sem_estoque, _anotou_e_saiu, _voltou_e_fechou, _delivery_com_voce_aqui, _mirava_quem_sumiu, _com_drive, _drive_so_cozinheiro]
	var so := OS.get_cmdline_user_args()
	for a in so:
		if a.is_valid_int():  # sorteio à parte: equipe, turnos, estoque e idas e vindas ao acaso
			await _sorteio(int(a))
			get_tree().quit(1 if _falhas > 0 else 0)
			return
	for c in casos:
		if not so.is_empty() and not so.has(str(c.get_method())):
			continue
		print(c.get_method())
		await c.call()
		loja.queue_free()
		for i in 5:
			await get_tree().process_frame
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func _montar(equipe: Array, reserva := 30) -> void:
	seed(7)
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 8
	Jogo.nivel = 10
	Jogo.layout = Jogo.layout_ampliado(1)
	for r in Dados.ramo(Jogo.ramo)["cardapio"]:  # a equipe já viu você fazer tudo
		Jogo.maestria[r] = 99
	for f in equipe:
		var d := _pessoa(str(f).get_slice(":", 0))
		if ":" in str(f):
			d["turno"] = str(f).get_slice(":", 1)
		Jogo.funcionarios.append(d)
	for ing in Dados.produtos:
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao() if reserva > 0 else 3
		Jogo.estoque_reserva[ing] = reserva
	Jogo.iniciar_dia()
	loja = Loja.new()
	add_child(loja)
	loja.jogador.process_mode = Node.PROCESS_MODE_DISABLED
	loja.jogador.global_position = LONGE


func _pessoa(funcao: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = Jogo.funcionarios.size() + 1
	var d := Jogo.gerar_candidato(rng, funcao)
	d["trait"] = "cantor"
	d["trait2"] = ""
	d["nivel"] = 2
	for a in d["atributos"]:
		d["atributos"][a] = 50.0
	return d


## Abre, deixa o dia passar sem o jogador e espera fechar. Devolve {fechou, extra: s depois do horário}.
func _passar_o_dia(limite := 300.0) -> Dictionary:
	await get_tree().process_frame
	loja.abrir_loja()
	var extra := 0.0
	while Jogo.fase == "aberta":
		await get_tree().process_frame
	while Jogo.fase == "fechando" and not loja.hora_da_limpeza and extra < limite:
		await get_tree().process_frame
		extra += get_process_delta_time()
	var fechou: bool = Jogo.fase == "balanco" or loja.hora_da_limpeza or loja._baixando_porta
	var na_cozinha := loja.delivery.na_cozinha().size()
	print("    atendidos %d, perdidos %d, %d s depois do horário, delivery parado %d, na loja %d" % [int(Jogo.registro["atendidos"]), int(Jogo.registro["perdidos"]), extra, na_cozinha, loja.clientes.size()])
	if not fechou:
		for c in loja.clientes:
			print("      preso: #%d %s resp=%s reservado=%s chegou=%s %s paciencia %.0f" % [c.numero, c.estado, c.pedido.responsavel, c.reservado, c.chegou(), c.pedido.receita, c.paciencia])
		for f in loja.funcionarios_nos:
			print("      ", f.dados["funcao"], " ", f.estado, " rota ", f._rota.size(), " fora ", Carreira.fora(f.dados), " cliente ", f.cliente)
	return {"fechou": fechou, "extra": extra}


func _dia_inteiro() -> void:
	_montar(TODOS + ["entregador"])
	var r := await _passar_o_dia()
	checar(r["fechou"], "o dia fecha sem você (%d s depois do horário)" % r["extra"])
	checar(int(Jogo.registro["perdidos"]) == 0, "ninguém foi embora sem comer")
	checar(int(Jogo.funcionarios[-1].get("entregas", 0)) > 0, "o delivery saiu (%d entregas)" % int(Jogo.funcionarios[-1].get("entregas", 0)))


func _com_drive() -> void:
	_montar(TODOS + ["entregador"])
	Jogo.dinheiro = 9000.0
	await get_tree().process_frame
	checar(loja.drive.instalar(true), "drive-thru instalado")
	var r := await _passar_o_dia()
	var carros := int(Jogo.contadores.get("drive", 0))
	checar(r["fechou"], "o dia fecha com drive-thru (%d s depois do horário)" % r["extra"])
	checar(carros >= 3, "a equipe atendeu os carros (%d)" % carros)
	checar(int(Jogo.registro["perdidos"]) <= 2, "quase ninguém foi embora (%d)" % int(Jogo.registro["perdidos"]))


func _drive_so_cozinheiro() -> void:
	_montar(["cozinheiro", "cozinheiro"])
	Jogo.dinheiro = 9000.0
	await get_tree().process_frame
	loja.drive.instalar(true)
	var r := await _passar_o_dia()
	checar(r["fechou"], "só com cozinheiros também fecha (%d carros)" % int(Jogo.contadores.get("drive", 0)))


func _dois_entregadores() -> void:
	_montar(TODOS + ["entregador", "entregador"])
	var r := await _passar_o_dia()
	checar(r["fechou"], "fecha com dois entregadores")
	checar(int(Jogo.funcionarios[-1].get("entregas", 0)) + int(Jogo.funcionarios[-2].get("entregas", 0)) >= 4 and int(Jogo.funcionarios[-1].get("entregas", 0)) > 0 and int(Jogo.funcionarios[-2].get("entregas", 0)) > 0, "os dois trabalham (%d e %d)" % [int(Jogo.funcionarios[-1].get("entregas", 0)), int(Jogo.funcionarios[-2].get("entregas", 0))])


func _sem_gerente() -> void:
	_montar(["cozinheiro", "cozinheiro", "atendente", "garcom"])
	var r := await _passar_o_dia()
	checar(r["fechou"], "fecha sem gerente")
	checar(int(Jogo.registro["perdidos"]) == 0, "acabou na bancada, tem na geladeira: o cozinheiro busca")


func _sem_garcom() -> void:
	_montar(["cozinheiro", "cozinheiro"])
	var r := await _passar_o_dia()
	checar(r["fechou"], "fecha só com cozinheiros")
	print("    lanches na janela: ", loja.lanches_prontos.size())


func _turno_da_manha() -> void:
	_montar(["cozinheiro:manha", "atendente", "garcom", "entregador:manha"])
	var r := await _passar_o_dia()
	checar(r["fechou"], "o cozinheiro e o entregador foram embora ao meio-dia: fecha mesmo assim")


func _prato_que_ninguem_sabe() -> void:
	_montar(TODOS)
	Jogo.maestria.clear()
	var p := Pedido.new()  # quem já estava na loja quando você saiu
	p.receita = str(Dados.ramo(Jogo.ramo)["cardapio"].keys().filter(func(i): return PratosChef.eh_receita(i))[0])
	loja._entrar(p, "normal", {})
	var r := await _passar_o_dia()
	checar(int(Jogo.registro["perdidos"]) == 1, "só ele ficou sem comer")
	checar(r["fechou"], "pediram um prato que a equipe ainda não aprendeu: fecha mesmo assim")


func _sem_estoque() -> void:
	_montar(TODOS + ["entregador"], 0)
	var r := await _passar_o_dia()
	checar(r["fechou"], "acabou tudo no meio do dia: fecha mesmo assim")


## Anotou dois pedidos e saiu: a equipe assume os seus.
func _anotou_e_saiu() -> void:
	_montar(["cozinheiro", "garcom"])
	loja.jogador.global_position = Vector3(0, 0.1, 4.0)
	await get_tree().process_frame
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	for i in 2:
		var p := Pedido.new()
		p.receita = "x_burger"
		loja._numero_cliente += 1
		var c := loja._entrar(p, "normal", {})
		loja.anotar_pedido(c, "jogador")
	checar(loja.esperando.all(func(c): return c.pedido.responsavel == "jogador"), "acabou de anotar: os dois são seus")
	await _segundos(10.0)
	checar(loja.esperando.any(func(c): return c.pedido.responsavel == "funcionario"), "com você na loja e sem cozinhar, o cozinheiro já pegou um")
	loja.jogador.global_position = LONGE
	await _segundos(100.0)
	checar(int(Jogo.registro["atendidos"]) == 2, "saiu pra longe: a equipe serve os dois (%d)" % int(Jogo.registro["atendidos"]))


## Voltou com a loja fechando e gente esperando o que ninguém pode fazer: a porta resolve.
func _voltou_e_fechou() -> void:
	_montar(["atendente"], 0)
	await get_tree().process_frame
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	for i in 3:
		var p := Pedido.new()
		p.receita = "x_burger"
		loja._entrar(p, "normal", {})
	loja.tempo_dia = Ritmo.duracao_dia()
	loja.jogador.global_position = Vector3(0, 0.1, 5.0)
	await _segundos(12.0)
	checar(Jogo.fase == "fechando" and loja.pendentes() == 3, "três esperando depois do horário")
	checar("3" in loja.porta.acao(loja.jogador), "a porta oferece: " + loja.porta.acao(loja.jogador))
	loja.porta.interagir(loja.jogador)
	await _segundos(0.5)
	checar(loja.pendentes() == 3, "o primeiro toque só avisa")
	loja.porta.interagir(loja.jogador)
	checar(loja.pendentes() == 0, "o segundo manda todo mundo pra casa")
	var t := 0.0
	while Jogo.fase != "balanco" and not loja.hora_da_limpeza and t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	checar(t < 40.0, "e o dia termina")


## Com você na loja o delivery é seu por uns segundos; sem você mexer, a equipe faz e leva pro entregador.
func _delivery_com_voce_aqui() -> void:
	_montar(["cozinheiro", "garcom", "entregador"])
	loja.jogador.global_position = Vector3(0, 0.1, 4.0)
	await get_tree().process_frame
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.delivery._proximo = 9999.0
	var e := loja.delivery.novo_pedido()
	await _segundos(3.0)
	checar((e["pedido"] as Pedido).responsavel == "jogador", "os primeiros segundos são seus")
	await _segundos(82.0)
	checar(str(e["estado"]) != "cozinha", "depois a equipe faz e a moto sai (%s)" % e["estado"])


## Mirava um cliente que foi embora, com um móvel na frente: a mira solta e escolhe outra coisa.
func _mirava_quem_sumiu() -> void:
	_montar([])
	var j := loja.jogador
	await get_tree().physics_frame
	await get_tree().physics_frame
	var movel: Vector3 = loja.bancada.global_position + Vector3(0, 0.4, 0)
	var r := j._raio_mover
	r.global_transform = Transform3D(Basis.IDENTITY, movel + Vector3(0, 2.0, 0))
	r.target_position = Vector3(0, -2.5, 0)
	r.force_raycast_update()
	checar(r.is_colliding() and j.mao_vazia() and not j.bloqueado, "um móvel na frente")
	var some := Node3D.new()
	add_child(some)
	j.alvo = some
	j.acao_atual = "de quem sumiu"
	some.free()
	j._atualizar_alvo()
	checar(j.acao_atual != "de quem sumiu", "quem sumiu solta a mira: dá pra mirar e tocar em outra coisa")


func _segundos(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


## Qualquer equipe, qualquer estoque, com você indo e voltando: o dia fecha, e ninguém fica com pedido sem dono.
func _sorteio(semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var equipe: Array = []
	for f in ["cozinheiro", "cozinheiro", "atendente", "garcom", "zelador", "gerente", "entregador", "entregador"]:
		if rng.randf() < 0.65:
			equipe.append(f + ["", "", ":manha", ":tarde"][rng.randi() % 4])
	_montar(equipe, [0, 1, 3, 30][rng.randi() % 4])
	print("sorteio ", semente, " ", equipe)
	await get_tree().process_frame
	loja.abrir_loja()
	var troca := rng.randf_range(20.0, 120.0)
	var perto := false
	var extra := 0.0
	while Jogo.fase in ["aberta", "fechando"] and not loja.hora_da_limpeza and extra < 420.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		extra += d if Jogo.fase == "fechando" else 0.0
		troca -= d
		if troca <= 0.0:
			troca = rng.randf_range(20.0, 120.0)
			perto = not perto
			loja.jogador.global_position = Vector3(0, 0.1, 5.0) if perto else LONGE
	print("    atendidos %d perdidos %d extra %d" % [int(Jogo.registro["atendidos"]), int(Jogo.registro["perdidos"]), extra])
	checar(extra < 420.0, "fecha (%d s depois do horário)" % extra)
	if extra >= 420.0:
		for c in loja.clientes:
			print("      preso: #%d %s resp=%s reservado=%s %s nota %.2f" % [c.numero, c.estado, c.pedido.responsavel, c.reservado, c.pedido.receita, c.nota_espera()])
		for f in loja.funcionarios_nos:
			print("      ", f.dados["funcao"], " ", f.estado, " rota ", f._rota.size(), " fora ", Carreira.fora(f.dados), " repondo ", f._repondo)
		print("      delivery ", loja.delivery.pedidos.map(func(e): return e["estado"]))
