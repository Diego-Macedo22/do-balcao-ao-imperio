extends "res://tests/caso.gd"
## O pátio que o jogador constrói: as regras da grade, a ferramenta da Obra, a visita de carro do trânsito até o trânsito, o
## estacionamento cheio e o drive-thru em vários formatos, com a cidade andando em volta.
##   godot --headless --fixed-fps 60 res://tests/teste_patio.tscn [-- _prova ...]

var loja: Loja
var vida: VidaCidade


func provas() -> Array:
	return [_regras, _desenhar_faixa, _amplia, _obra, _visita, _cheio, _boca_ocupada, _gente_parada, _caminhao, _da_rua, _outros_ramos, _drive_da_rua, _formatos, _equipamentos, _filial]


func _so_loja(nivel := 12) -> GradePatio:
	loja = await nova_loja("lanchonete", nivel)
	Jogo.dinheiro = 90000.0
	return loja.patio.grade.copia()


func _cidade(onde := Vector3(0, 0.1, 11.5), origem := "loja") -> void:
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	loja = await nova_loja("lanchonete", 12)
	if origem != "loja":
		loja.free()
		Cidade.definir_origem(origem)
		loja = Negocio.nova_loja()
		add_child(loja)
	loja.ceu.set_process(false)
	await ate(func(): return loja.pronta and loja.cidade != null and loja.vida != null and loja.vida.ativa(), 40.0)
	vida = loja.vida
	Graficos.definir_vida("alta", false)
	Jogo.dinheiro = 90000.0
	Jogo.dia = 8
	Conversas.calado = true
	loja.jogador.global_position = onde
	loja.jogador.set_physics_process(false)
	for i in 3:
		await get_tree().process_frame
	vida.set_process(false)  # daqui em diante o relógio é nosso
	vida.recomecar()
	for ing in Dados.produtos:
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao()
		Jogo.estoque_reserva[ing] = 60


func _valer(g: GradePatio) -> void:
	loja.layout[GradePatio.CHAVE] = g.gravar()
	loja.layout_mudou()


func _abrir() -> void:
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja.delivery._proximo = 9999.0
	loja.drive._proximo = 9999.0


func _viver(ate_quando: Callable, s: float, cada := Callable()) -> bool:
	for k in int(s * 60.0):
		await get_tree().process_frame
		vida.passo(1.0 / 60.0)
		if cada.is_valid() and k % 4 == 0:
			cada.call()
		if ate_quando.call():
			return true
	return false


func _entra() -> Cliente:
	loja._numero_cliente += 1
	loja._entrar(Pedido.gerar(Dados.ramo(Jogo.ramo), loja._rng, Dados.clientes, false, loja.receitas_possiveis(), [], []), "normal", {})
	return loja.clientes[-1]


## Um freguês que com certeza quer vir de carro.
func _de_carro() -> Cliente:
	loja.patio._rng.seed = 1
	for k in 60:
		var antes := loja.patio.visitas.size()
		var guarda: int = loja.patio._rng.state
		if loja.patio._rng.randf() <= loja.patio.parte():
			loja.patio._rng.state = guarda
			var c := _entra()
			if loja.patio.visitas.size() > antes:
				return c
			return null
	return null


func _encostam(a: Carro, b: Carro) -> bool:
	for p: Vector2 in [a.frente, a.meio(), a.tras]:
		for q: Vector2 in [b.frente, b.meio(), b.tras]:
			if p.distance_to(q) < (a.larg + b.larg) * 0.5 * 0.86:
				return true
	return false


## Conta batidas entre todos os carros: os da rua, os do estacionamento e os do drive-thru.
func _batidas(r: Dictionary) -> void:
	var l := vida.transito.carros
	for i in l.size():
		for j in range(i + 1, l.size()):
			if (l[i].dono != null or l[j].dono != null) and _encostam(l[i], l[j]):
				r["%s/%s em %s" % [l[i].modelo, l[j].modelo, vida.no_mundo(l[i].meio(), 0).snapped(Vector3.ONE * 0.1)]] = true
		for c: CarroDrive in loja.drive.carros:
			for dx: float in [-0.8, 0.0, 0.8]:
				var p := vida.no_mapa(c.to_global(Vector3(dx, 0, 0)))
				for q: Vector2 in [l[i].frente, l[i].meio(), l[i].tras]:
					if p.distance_to(q) < 1.25:
						r["drive/%s em %s" % [l[i].modelo, c.global_position.snapped(Vector3.ONE * 0.1)]] = true


# --- Regras ----------------------------------------------------------------------------------------------------------

func _regras() -> void:
	var g := await _so_loja()
	checar(g.vazia() and loja.patio.total() == 0 and loja.patio.mult_intervalo() == 1.0, "loja nova: pátio vazio, sem bônus")
	checar(g.por_via(Vector2i(0, -1)) == "pt_rua" and g.por_via(Vector2i(1, 3)) == "pt_loja" and g.por_via(Vector2i(20, 2)) == "pt_fora" and g.por_via(Vector2i(1, 0)) == "pt_frente", "não constrói na rua, dentro da loja, fora do terreno, nem na porta")
	var i := g.nx + 1
	checar(g.por_vaga(Vector2i(i, 2)) == "pt_vaga_sem_via", "vaga sem corredor, não")
	for k in 4:
		checar(g.por_via(Vector2i(i, k)) == "", "corredor %d" % k)
	checar(g.por_vaga(Vector2i(i + 1, 0)) == "pt_vaga_calcada", "vaga em cima da calçada, não")
	checar(g.por_vaga(Vector2i(i + 1, 3)) == "pt_vaga_manobra", "no fim do corredor não dá pra manobrar")
	checar(g.por_vaga(Vector2i(i + 1, 2)) == "" and g.tem(Vector2i(i + 2, 2)) == "fundo", "antes do fim, dá: ocupa dois quadrados")
	checar(g.por_vaga(Vector2i(i - 1, 2)) == "pt_vaga_curta", "do lado da loja falta fundo")
	checar(g.por_via(Vector2i(i + 1, 2)) == "pt_ocupado", "em cima da vaga, nada")
	checar(g.problema().is_empty(), "funciona")
	var solto := g.copia()
	solto.apagar(Vector2i(i, 0))
	checar(solto.problema().get("motivo") == "pt_via_sem_rua", "sem chegar na rua, avisa")
	var custo := g.custo(loja.patio.grade)
	checar(is_equal_approx(custo, 4 * 28.0 + 110.0), "R$ %.0f" % custo)
	checar(g.apagar(Vector2i(i + 2, 2)) == "vaga" and g.vagas().is_empty(), "apagar o fundo tira a vaga inteira")
	checar(g.por_objeto(Vector2i(i, 1), "totem_digital") == "pt_so_na_faixa" and g.por_objeto(Vector2i(i, 1), "poste_patio") == "", "totem só na faixa; poste na beirada")
	var m := g.estacionamento()
	checar(m != null and m.vagas().size() >= 4 and m.problema().is_empty(), "o modelo pronto cabe e funciona (%d vagas)" % (m.vagas().size() if m != null else 0))
	var q := GradePatio.new()
	q.loja = loja
	q.medir()
	q.ler(JSON.parse_string(JSON.stringify(m.gravar())))
	checar(q.igual(m), "vai e volta do save igual")


func _desenhar_faixa() -> void:
	var g := await _so_loja()
	checar(g.levar_faixa(Vector2i(g.nx, 3)) == "pt_faixa_comeca", "a faixa começa na rua")
	g.levar_faixa(Vector2i(-1, 0))  # ao contrário de propósito
	checar(g.levar_faixa(Vector2i(-1, g.nz)) == "" and g.problema().get("motivo") == "pt_faixa_incompleta", "no meio do caminho avisa que falta voltar pra rua")
	checar(g.levar_faixa(Vector2i(g.nx, g.nz)) == "" and g.levar_faixa(Vector2i(g.nx, 0)) == "" and g.problema().is_empty(), "deu a volta (%d quadrados)" % g.faixa.size())
	g.orientar()
	checar(g.faixa[0].x == g.nx, "a loja fica do lado do motorista: vira sozinha")
	checar(g.levar_faixa(Vector2i(g.nx + 2, 3)) != "", "não dá pra emendar atravessando a própria faixa")
	checar(g.por_via(Vector2i(g.nx, 2)) == "pt_ocupado", "corredor não passa por cima da faixa")
	checar(g.por_objeto(Vector2i(g.nx, 3), "totem_digital") == "" and g.por_objeto(Vector2i(g.nx, 4), "totem_digital") == "pt_um_so", "um totem digital por faixa")
	checar(g.por_objeto(g.faixa[g.faixa.find(Vector2i(g.nx, g.nz))], "painel_menu") == "pt_sem_beira", "na curva não")
	for f: Array in [["volta", g.volta()], ["volta_comprida", null]]:
		var n := g.copia()
		n.faixa.clear()
		n.obj.clear()
		n.faixa = n.volta() if f[0] == "volta" else n.volta_comprida()
		checar(not n.faixa.is_empty() and n.problema().is_empty(), "modelo %s: %d quadrados" % [f[0], n.faixa.size()])


func _amplia() -> void:
	var g := await _so_loja(20)
	g = g.estacionamento()
	var antes := g.vagas().size()
	_valer(g)
	checar(loja.patio.total() == antes, "%d vagas valendo" % antes)
	for k in 2:
		Jogo.dinheiro = 99999.0
		checar(loja.ampliar(), "amplia")
		var a := loja.patio.grade
		checar(a.problema().is_empty(), "depois de ampliar o que ficou funciona (%d vagas)" % a.vagas().size())
		var r := loja.retangulo_lote()
		checar(a.cel.keys().all(func(q: Vector2i) -> bool: return not r.grow(-0.1).intersects(a.ret(q))), "nada dentro da loja")


# --- A ferramenta ------------------------------------------------------------------------------------------------------

func _obra() -> void:
	await _so_loja()
	loja.abrir_obra() if loja.has_method("abrir_obra") else null
	if loja.modo_obra == null:
		var mo := ModoObra.new()
		loja.modo_obra = mo
		mo.loja = loja
		loja.add_child(mo)
	await esperar(0.3)
	var o: ModoObra = loja.modo_obra
	o.escolher("patio")
	await esperar(0.1)
	checar(o.ferramenta == "patio" and o._painel.visible and o.pincel_patio._linhas.mesh != null, "abre a prateleira e a grade no terreno")
	var p := o.pincel_patio
	var g := loja.patio.grade
	var antes := Jogo.dinheiro
	p.peca = "vaga"
	p.tocar(g.centro(Vector2i(g.nx + 1, 2)))
	o._mostrar_patio()
	checar(p.motivo == "pt_vaga_sem_via" and not p.existe(), "diz por que não pode")
	p.peca = "via"
	p.arrastar(g.centro(Vector2i(g.nx + 1, 0)), g.centro(Vector2i(g.nx + 1, 4)))
	p.soltar()
	p.peca = "vaga"
	p.arrastar(g.centro(Vector2i(g.nx + 2, 1)), g.centro(Vector2i(g.nx + 2, 3)))
	p.soltar()
	checar(p.novo.vagas().size() == 3 and loja.patio.total() == 0, "arrastou corredor e 3 vagas, ainda na prévia")
	o._mostrar_patio()
	o.confirmar()
	checar(loja.patio.total() == 3 and is_equal_approx(antes - Jogo.dinheiro, 5 * 28.0 + 330.0), "confirmou: 3 vagas, pagou R$ %.0f" % (antes - Jogo.dinheiro))
	o.desfazer()
	checar(loja.patio.total() == 0 and is_equal_approx(Jogo.dinheiro, antes), "desfazer devolve tudo")
	o.refazer()
	checar(loja.patio.total() == 3, "refazer também")
	o.pincel_patio.modelo("volta")
	o._mostrar_patio()
	o.confirmar()
	checar(loja.patio.grade.faixa_pronta() or p.motivo != "", "o modelo do drive-thru entra, ou diz que não cabe (%s)" % p.motivo)
	p.limpar()
	p.peca = "apagar"
	p.tocar(loja.patio.grade.centro(loja.patio.grade.vagas()[0]["q"]))
	checar(p.custo() < 0.0, "apagar devolve R$ %.0f" % -p.custo())
	o.cancelar()
	checar(loja.patio.total() == 3, "cancelar não muda nada")
	for id: String in PincelPatio.PECAS:
		checar(o.find_child("Pt_" + id, true, false) != null or o._painel.find_child("Pt_" + id, true, false) != null, "botão " + id)
	o.fechar()
	await esperar(0.1)
	checar(loja.patio.total() == 3 and loja.modo_obra == null, "fecha a Obra com o pátio no lugar")


# --- De carro ------------------------------------------------------------------------------------------------------------

func _visita() -> void:
	await _cidade()
	_valer(loja.patio.grade.estacionamento())
	_abrir()
	var pt := loja.patio
	checar(pt.faixa_da_rua() >= 0 and pt.parte() > 0.2 and pt.mult_intervalo() < 1.0, "%d vagas: %.0f%% vêm de carro, intervalo x%.2f" % [pt.total(), pt.parte() * 100.0, pt.mult_intervalo()])
	var c := _de_carro()
	checar(c != null and pt.visitas.size() == 1 and not c.visible and c not in loja.fila_pedido, "um freguês vem de carro")
	if c == null:
		return
	var v := pt.visitas[0]
	var bat := {}
	var fases := []
	var olha := func() -> void:
		_batidas(bat)
		if fases.is_empty() or fases[-1] != v.estado:
			fases.append(v.estado)
	checar(await _viver(func() -> bool: return v.estado == "entrando", 60.0, olha), "o carro veio pela rua e entrou (%s)" % v.estado)
	checar(await _viver(func() -> bool: return v.estado == "dentro", 30.0, olha), "estacionou e desceu")
	var g := pt.grade
	var r := g.ret(v.vaga["q"]).merge(g.ret(v.vaga["q"] + GradePatio.DIR[int(v.vaga["d"])]))
	var f := vida.no_mundo(v.carro.frente, 0)
	var t := vida.no_mundo(v.carro.tras, 0)
	checar(r.has_point(Vector2(f.x, f.z)) and r.has_point(Vector2(t.x, t.z)), "dentro da vaga dele %s, em %s e %s" % [r, f.snapped(Vector3.ONE * 0.1), t.snapped(Vector3.ONE * 0.1)])
	checar(c.visible and c.global_position.distance_to(vida.no_mundo(v.carro.meio(), 0)) < 2.0, "a pessoa sai do lado do carro")
	checar(pt.ocupadas() == 1 and pt.livres() == pt.total() - 1, "%d ocupada de %d" % [pt.ocupadas(), pt.total()])
	var cheia := c.paciencia
	var salto := [0.0, c.global_position]
	var observado := weakref(c) as WeakRef
	var anda := func() -> void:
		olha.call()
		var atual := observado.get_ref() as Cliente
		if atual != null:
			salto[0] = maxf(salto[0], atual.global_position.distance_to(salto[1]))
			salto[1] = atual.global_position
	checar(await _viver(func() -> bool: return c in loja.fila_pedido, 45.0, anda), "andou até a fila de sempre (%s)" % c.global_position.snapped(Vector3.ONE * 0.1))
	checar(cheia - c.paciencia < 0.3 and salto[0] < 0.6, "sem gastar paciência no caminho e sem pular (%.2f m)" % salto[0])
	loja.fila_pedido.erase(c)
	c.sair()
	checar(await _viver(func() -> bool: return v.estado == "voltando", 30.0, anda), "saiu da loja e volta pro carro")
	checar(await _viver(func() -> bool: return v.estado == "re", 40.0, anda), "entrou no carro e dá a ré")
	checar(await _viver(func() -> bool: return v.estado == "saindo", 20.0, olha), "vira pra saída")
	checar(await _viver(func() -> bool: return pt.visitas.is_empty(), 40.0, olha), "e volta pro trânsito")
	checar(v.carro in vida.transito.carros and v.carro.dono == null and pt.livres() == pt.total(), "segue como carro da rua; vaga livre de novo")
	await _viver(func() -> bool: return false, 6.0, olha)
	checar(bat.is_empty(), "sem encostar em ninguém: %s" % [bat.keys()])
	checar(pt._reservado.is_empty(), "nenhum quadrado preso")
	print("     ", fases)


## Muito mais gente do que vaga, por minutos: ninguém divide vaga, ninguém bate, ninguém trava.
func _cheio() -> void:
	await _cidade()
	_valer(loja.patio.grade.estacionamento())
	_abrir()
	var pt := loja.patio
	var r := {"max": 0, "dupla": 0, "bat": {}, "preso": 0.0, "quem": ""}
	var t := [0.0]
	var fora := {}
	var cada := func() -> void:
		_batidas(r["bat"])
		r["max"] = maxi(r["max"], pt.ocupadas())
		var qs := {}
		for v in pt.visitas:
			if qs.has(v.vaga["q"]):
				r["dupla"] += 1
			qs[v.vaga["q"]] = true
			if v.estado in ["entrando", "re", "saindo", "quer_sair", "vindo"] and v.t > r["preso"]:
				r["preso"] = v.t
				r["quem"] = "%s em %s" % [v.estado, vida.no_mundo(v.carro.meio(), 0).snapped(Vector3.ONE * 0.1)]
		for c: Cliente in loja.fila_pedido.duplicate():
			if not fora.has(c):
				fora[c] = 5.0 + 3.0 * (fora.size() % 4)
		for c in fora.keys():
			if not is_instance_valid(c):
				fora.erase(c)
				continue
			fora[c] -= 4.0 / 60.0
			if fora[c] <= 0.0 and c in loja.fila_pedido:
				loja.fila_pedido.erase(c)
				c.sair()
		t[0] -= 4.0 / 60.0
		if t[0] <= 0.0 and Jogo.fase == "aberta" and loja.clientes.size() < 14:
			t[0] = 4.0
			_entra()
	await _viver(func() -> bool: return false, 240.0, cada)
	print("     chegaram %d de carro, %d foram, %d desistiram do carro; máximo %d de %d vagas; mais demorado %.0f s (%s)" % [pt.chegaram, pt.foram, pt.a_pe, r["max"], pt.total(), r["preso"], r["quem"]])
	for v in pt.visitas:
		print("       %s %.0f s, vaga %s, v %.1f, s %.1f/%.1f parar %.1f em %s" % [v.estado, v.t, v.vaga, v.carro.v if v.carro != null else 0.0, v.carro.s if v.carro != null else 0.0, v.carro.m if v.carro != null else 0.0, v.carro.parar_em if v.carro != null else 0.0, vida.no_mundo(v.carro.meio(), 0).snapped(Vector3.ONE * 0.1) if v.carro != null else ""])
	print("       reservas ", pt._reservado.keys())
	if r["preso"] >= 60.0:  # quem espera quem
		for v in pt.visitas:
			if v.carro != null:
				var perto := func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(v.carro.frente) < 7.0
				print("       %s: travado %.0f, dist %.0f, obstáculos %s, no pátio %s, desviando %s, freguês %s" % [v.estado, v.carro.travado_t, v.carro.dist, vida.obstaculos.filter(perto), vida.no_patio.filter(perto),
					vida.transito.carros.filter(func(q: Carro) -> bool: return q.desvio != 0.0).map(func(q: Carro): return [vida.no_mundo(q.frente, 0).snapped(Vector3.ONE * 0.1), q.v, q.travado_t]),
					[v.cliente.estado, v.cliente.global_position.snapped(Vector3.ONE * 0.1), v.cliente.aproximacao.size()] if is_instance_valid(v.cliente) else "foi"])
		print("       jogador ", loja.jogador.global_position.snapped(Vector3.ONE * 0.1))
	checar(pt.chegaram >= 5 and pt.foram >= 3, "o pátio gira")
	checar(r["dupla"] == 0 and r["max"] <= pt.total(), "nunca dois carros na mesma vaga")
	checar(r["bat"].is_empty(), "sem batida: %s" % [r["bat"].keys().slice(0, 5)])
	checar(r["preso"] < 60.0, "ninguém fica preso")


## O carro que sai fica preso no trânsito com a traseira ainda na boca do pátio, em qualquer ponto: quem vem entrando espera.
func _boca_ocupada() -> void:
	await _cidade()
	_valer(loja.patio.grade.estacionamento())
	_abrir()
	var pt := loja.patio
	var pior := []
	var testou := 0
	for k in 6:
		pt.limpar()
		pt.certo = true
		_entra()
		if not await _viver(func() -> bool: return not pt.visitas.is_empty() and pt.visitas[0].estado == "dentro", 110.0):
			continue
		var a := pt.visitas[0]
		loja.fila_pedido.erase(a.cliente)
		a.cliente.sair()
		var passou := func() -> bool: return a.estado == "saindo" and not a.espera_rua and a.carro.s > a.s_espera + 1.0 + k * 1.2
		if not await _viver(passou, 90.0):
			continue
		testou += 1
		var onde := a.carro.s
		var bat := {}
		_entra()
		await _viver(func() -> bool: return false, 45.0, func():
			if a.carro != null and a.carro.dono == pt:
				a.carro.s = onde  # preso no trânsito
				a.carro.v = 0.0
			_batidas(bat))
		if not bat.is_empty():
			pior.append([snappedf(onde - a.s_espera, 0.1), bat.keys()[0]])
	pt.certo = false
	checar(testou >= 4 and pior.is_empty(), "quem entra espera a boca ficar livre (%d vezes): %s" % [testou, pior])


## Alguém parado no meio do pátio, a qualquer distância: o carro espera, mas não pra sempre (contorna devagar).
func _gente_parada() -> void:
	await _cidade()
	var tr := vida.transito
	var presos := []
	for k in 12:
		var d := 1.0 + 0.2 * k
		var c := tr.novo("popular")
		c.dono = loja.patio
		c.teto_v = 3.2
		var a := vida.no_mapa(Vector3(10, 0, 14))
		var b := vida.no_mapa(Vector3(10, 0, 2))
		var pts := PackedVector2Array([a, a.lerp(b, 0.5), b])
		c.na_linha(pts, Vias._acumular(pts), 0.0)
		c.assentar()
		vida.obstaculos.clear()
		vida.no_patio.clear()
		var o := a + (b - a).normalized() * d
		vida.no_patio.append(Vector3(o.x, o.y, 0.3))
		for q in 30 * 25:
			tr._andar_avulso(c, 1.0 / 30.0)
		if c.s < 6.0:
			presos.append([snappedf(d, 0.1), snappedf(c.s, 0.1)])
		tr.tirar(c)
	checar(presos.is_empty(), "ninguém parado no pátio prende um carro pra sempre: %s" % [presos])


## O caminhão da entrega passando toda hora com o estacionamento e o drive-thru em uso: ninguém trava, ninguém atravessa.
func _caminhao() -> void:
	await _cidade()
	loja.drive.instalar()
	var g := loja.patio.grade.copia().zerar()
	for q: Vector2i in [Vector2i(g.nx, 0), Vector2i(g.nx, g.nz), Vector2i(-1, g.nz), Vector2i(-1, 0)]:
		g.levar_faixa(q)
	_valer(g.estacionamento())
	_abrir()
	loja.drive._proximo = 3.0
	var r := {"menor": INF, "onde": "", "passou": 0, "preso": 0.0, "t": 6.0}
	var idade := {}
	var fora := {}
	var cada := func() -> void:
		_atender()
		loja.drive._proximo = minf(loja.drive._proximo, 8.0)
		r["t"] -= 4.0 / 60.0
		if r["t"] <= 0.0:
			r["t"] = 17.0
			loja.entregas._chamar_caminhao(["vaso_branco"])
			if loja.clientes.size() < 10:
				_entra()
		for c: Cliente in loja.fila_pedido.duplicate():
			fora[c.get_instance_id()] = float(fora.get(c.get_instance_id(), 6.0)) - 4.0 / 60.0
			if fora[c.get_instance_id()] <= 0.0:
				loja.fila_pedido.erase(c)
				c.sair()
		for k: Dictionary in loja.entregas.caminhoes:
			if not is_instance_valid(k["no"]):
				continue
			var id: int = k["no"].get_instance_id()
			idade[id] = float(idade.get(id, 0.0)) + 4.0 / 60.0
			r["preso"] = maxf(r["preso"], idade[id])
			var no: Node3D = k["no"]
			if idade[id] > 30.0 and not r.has("foto"):  # quem espera quem
				r["foto"] = "caminhão em %s; drive %s; pátio %s; rua %s" % [no.position.snapped(Vector3.ONE * 0.1),
					loja.drive.carros.map(func(c): return [c.estado, c.global_position.snapped(Vector3.ONE * 0.1), snappedf(c.s, 0.1), snappedf(loja.drive.pista.s_beira, 0.1), snappedf(loja.drive.pista.s_entra, 0.1), snappedf(c.barrado, 0.1), loja.drive._gente_na_frente(c)]),
					loja.patio.visitas.map(func(v): return [v.estado, snappedf(v.t, 0.1), vida.no_mundo(v.carro.frente, 0).snapped(Vector3.ONE * 0.1) if v.carro != null else null, v.carro.travado_t if v.carro != null else 0.0]),
					vida.transito.carros.filter(func(c): return c.dono == null and c.cam == loja.patio.faixa_da_rua()).map(func(c): return [vida.no_mundo(c.frente, 0).snapped(Vector3.ONE * 0.1), snappedf(c.v, 0.1)])]
				print("       ", r["foto"])
			var pontos := []
			for c in loja.drive.carros:
				pontos.append_array([c.to_global(Vector3(1.4, 0, 0)), c.global_position, c.to_global(Vector3(-1.4, 0, 0))])
			for v in loja.patio.visitas:
				if v.carro != null:
					pontos.append_array([vida.no_mundo(v.carro.frente, 0), vida.no_mundo(v.carro.tras, 0)])
			for p: Vector3 in pontos:
				var d := maxf(absf(p.x - no.position.x) - 2.5, absf(p.z - no.position.z) - 1.05)  # até a lataria do caminhão
				if d < r["menor"]:
					r["menor"] = d
					r["onde"] = "carro %s, caminhão %s" % [p.snapped(Vector3.ONE * 0.1), no.position.snapped(Vector3.ONE * 0.1)]
	await _viver(func() -> bool: return false, 150.0, cada)
	print("     %d caminhões, o mais demorado %.0f s; %d de carro, %d no drive-thru" % [idade.size(), r["preso"], loja.patio.chegaram, int(Jogo.registro["atendidos"])])
	checar(idade.size() >= 7 and r["preso"] < 40.0, "todo caminhão passa")
	checar(r["menor"] > 0.35, "sem atravessar carro (%.2f m: %s)" % [r["menor"], r["onde"]])


## O carro pedido vem do trânsito, e o que sai vira carro da rua: nada aparece nem some perto de você.
func _da_rua() -> void:
	await _cidade()
	_valer(loja.patio.grade.estacionamento())
	_abrir()
	var perto := [INF, INF]
	var antes := {}
	for k in 3:
		_de_carro()
		await _viver(func() -> bool: return false, 25.0, func() -> void:
			var agora := {}
			for c in vida.transito.carros:
				agora[c] = c.meio()
				if not antes.has(c) and not antes.is_empty() and vida.na_vista(c.meio(), 3.0):
					perto[0] = minf(perto[0], c.meio().distance_to(vida.olho))
			for c in antes:
				if not agora.has(c) and vida.na_vista(antes[c], 3.0):
					perto[1] = minf(perto[1], antes[c].distance_to(vida.olho))
			antes.clear()
			antes.merge(agora))
	checar(perto[0] > 45.0 and perto[1] > 45.0, "nenhum carro nasce ou some à vista a menos de 45 m (%.0f, %.0f)" % perto)


## Nos Correios e nas lojas de prateleira o estacionamento é o mesmo.
func _outros_ramos() -> void:
	for ramo: String in ["correios", "roupas"]:
		Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
		loja = await nova_loja(ramo, 12)
		await ate(func(): return loja.pronta and loja.cidade != null and loja.vida != null and loja.vida.ativa(), 40.0)
		vida = loja.vida
		Conversas.calado = true
		loja.jogador.global_position = Vector3(0, 0.1, 11.5)
		await esperar(0.3)
		vida.set_process(false)
		vida.recomecar()
		var g := loja.patio.grade.estacionamento()
		checar(g != null and g.vagas().size() > 0, "%s: cabe estacionamento (%d vagas)" % [ramo, g.vagas().size() if g != null else 0])
		_valer(g)
		_abrir()
		for k in 12:
			if loja.patio.visitas.is_empty():
				CmdVida.de_carro(loja)
		loja._proximo_cliente = 9999.0
		if loja.patio.visitas.is_empty():
			checar(false, "%s: alguém vem de carro" % ramo)
			continue
		var v := loja.patio.visitas[0]
		var c := v.cliente
		var bat := {}
		checar(await _viver(func() -> bool: return v.estado == "dentro" and c.global_position.z < loja.retangulo_lote().end.y - 0.5, 110.0, func(): _batidas(bat)), "%s: veio de carro e entrou na loja (%s, %s)" % [ramo, v.estado, c.estado])
		c.sair()
		checar(await _viver(func() -> bool: return loja.patio.visitas.is_empty(), 90.0, func(): _batidas(bat)) and bat.is_empty(), "%s: voltou pro carro e foi embora (%s) %s" % [ramo, v.estado, bat.keys()])
		loja.queue_free()
		await get_tree().process_frame


# --- Drive-thru ------------------------------------------------------------------------------------------------------------

func _pacote(q: Cliente) -> Dictionary:
	var p := q.pedido
	return {"ingredientes": p.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if p.fritas else "", "bebida": p.bebida, "extra": p.extra, "numero": q.numero}


## Atende sozinho: anota no totem depois de um segundo e entrega uns segundos depois na janela.
func _atender(pausa := 3.0) -> void:
	var d := loja.drive
	var a := d.no_totem()
	if a != null and a.na_fase > 1.0:
		d.anotar(a, "jogador")
	a = d.na_janela()
	if a != null and a.na_fase > pausa and a.estado == "janela":
		d.entregou(a, _pacote(a.cliente), 1.0, true)


## Quatro minutos de drive-thru com a rua cheia: carros do trânsito entram, pedem, pagam e voltam pro trânsito.
func _drive_da_rua() -> void:
	await _cidade()
	checar(loja.drive.instalar(), "instala a janela")
	checar(not loja.patio.grade.faixa.is_empty() and loja.drive.motivo_da_faixa() == "", "já vem com a faixa construída")
	_abrir()
	var d := loja.drive
	d._proximo = 0.0
	var r := {"bat": {}, "na_rua": 0.0, "max": 0, "vieram": {}, "perto": INF, "chamado": 0.0, "demora": []}
	var cada := func() -> void:
		_batidas(r["bat"])
		_atender()
		d._proximo = minf(d._proximo, 9.0)
		if d._chamado != null:
			r["chamado"] = d._chamado_t
			if d._chamado_t > 25.0 and fmod(d._chamado_t, 8.0) < 4.0 / 60.0:
				var q := d._chamado
				print("       chamado há %.0f s: cam %d (faixa %d de %d), s %.0f/%.0f, alvo %.0f, v %.1f, reserva %d, parado %.0f, em %s" % [d._chamado_t, q.cam, loja.patio.faixa_da_rua(), Vias.nf, q.s, q.m, q.s_alvo, q.v, q.reserva, q.parado_t, vida.no_mundo(q.frente, 0).snapped(Vector3.ONE)])
		elif r["chamado"] > 0.0:
			r["demora"].append(roundi(r["chamado"]))
			r["chamado"] = 0.0
		r["max"] = maxi(r["max"], d.carros.size())
		for c in d.carros:
			if not r["vieram"].has(c.get_instance_id()):
				r["vieram"][c.get_instance_id()] = c.global_position
			if c.v < 0.05 and c.global_position.z > 16.6 and c.estado == "vindo":
				r["na_rua"] += 4.0 / 60.0
	await _viver(func() -> bool: return false, 200.0, cada)
	print("     %d carros vieram, %d atendidos, até %d de uma vez, %.0f s parados na pista de rolamento; cada um demorou %s s pra chegar" % [r["vieram"].size(), int(Jogo.registro["atendidos"]), r["max"], r["na_rua"], r["demora"]])
	checar(r["vieram"].size() >= 5 and int(Jogo.registro["atendidos"]) >= 4, "a fila anda")
	checar(r["bat"].is_empty(), "sem batida com a rua: %s" % [r["bat"].keys().slice(0, 5)])
	checar(r["na_rua"] < 25.0, "a fila não fecha a rua")


## Cada formato de faixa que dá pra desenhar funciona do começo ao fim.
func _formatos() -> void:
	await _so_loja(20)
	_abrir()
	var d := loja.drive
	checar(d.instalar(), "janela")
	var g := loja.patio.grade
	var lado_dir := [Vector2i(g.nx, 0), Vector2i(g.nx, g.nz), Vector2i(-1, g.nz), Vector2i(-1, 0)]
	var dobra := [Vector2i(g.nx + 2, 0), Vector2i(g.nx + 2, 3), Vector2i(g.nx, 3), Vector2i(g.nx, g.nz + 1), Vector2i(-1, g.nz + 1), Vector2i(-1, 2), Vector2i(-3, 2), Vector2i(-3, 0)]
	g = g.copia()
	g.faixa.clear()
	var formas := {"volta": g.volta(), "volta_comprida": g.volta_comprida(), "simples": lado_dir, "com dobras": dobra}
	for nome: String in formas:
		d.limpar()
		var n := g.copia()
		n.faixa.clear()
		n.obj.clear()
		for q: Vector2i in formas[nome]:
			var m := n.levar_faixa(q)
			if m != "":
				print("     ", nome, " ", q, " ", m)
		n.orientar()
		checar(n.problema().is_empty(), "%s: desenho válido %s" % [nome, n.problema()])
		_valer(n)
		checar(d.ativo() and d.motivo_da_faixa() == "", "%s: a pista funciona (%s), cabem %d" % [nome, d.motivo_da_faixa(), d.capacidade()])
		if not d.ativo():
			continue
		# folga até a parede em todo o caminho
		var r := loja.retangulo_lote()
		var perto := INF
		var s := d.pista.s_entra
		var giro := 0.0
		while s < d.pista.s_sai:
			var tras := d.pista.ponto(s - CarroDrive.EIXO)
			var frente := d.pista.ponto(s + CarroDrive.EIXO)
			var f := (frente - tras).normalized()
			giro = maxf(giro, d.pista.direcao(s).angle_to(d.pista.direcao(s + 0.5)))
			for x in range(-7, 8):
				var q: Vector3 = (tras + frente) / 2.0 + f * (x * 0.25) + Vector3.UP.cross(f) * 0.86
				perto = minf(perto, Vector2(maxf(maxf(r.position.x - q.x, q.x - r.end.x), 0.0), maxf(maxf(r.position.y - q.z, q.z - r.end.y), 0.0)).length())
			s += 0.2
		checar(perto > 0.3 and giro < 0.75, "%s: passa sem raspar (%.2f m)" % [nome, perto])
		var antes := int(Jogo.registro["atendidos"])
		d.chegar()
		d.chegar()
		var t := 0.0
		while t < 110.0 and not d.carros.is_empty():
			_atender(1.0)
			await get_tree().process_frame
			t += get_process_delta_time()
		checar(d.carros.is_empty() and int(Jogo.registro["atendidos"]) == antes + 2, "%s: dois carros pediram, pagaram e saíram (%.0f s)" % [nome, t])


func _equipamentos() -> void:
	await _so_loja(20)
	_abrir()
	var d := loja.drive
	d.instalar()
	var g := loja.patio.grade.copia()
	var cabia := d.capacidade()
	var calma := d.conforto()
	var i := g.faixa.find(Vector2i(g.nx, 3))
	checar(g.por_objeto(g.faixa[i], "totem_digital") == "" and g.por_objeto(g.faixa[i - 1], "painel_menu") == "", "totem e painel na faixa: %s" % [g.obj])
	_valer(g)
	checar(d._digital and d._totem.name == "TotemDigital", "o totem digital toma o lugar do outro")
	checar(d.conforto() > calma, "com o painel, espera mais (x%.2f)" % d.conforto())
	loja.jogador.global_position = Vector3(0, 0.1, 4.0)
	var c := d.chegar()
	var t := 0.0
	while t < 60.0 and c.estado in ["vindo", "pedindo"]:
		await get_tree().process_frame
		t += get_process_delta_time()
	checar(c.estado == "indo" and loja.tickets.has(c.cliente.pedido), "ninguém atendeu e o totem anotou sozinho (%.0f s)" % t)
	d.limpar()
	var n := g.copia()
	n.obj.clear()
	n.faixa = n.volta_comprida()
	_valer(n)
	checar(d.capacidade() > cabia, "faixa comprida: %d carros, antes %d" % [d.capacidade(), cabia])
	# uma faixa que não passa na janela não funciona, e diz por quê
	n = n.copia()
	n.faixa.clear()
	n.levar_faixa(Vector2i(n.nx + 3, 0))
	for q: Vector2i in [Vector2i(n.nx + 3, 2), Vector2i(n.nx + 1, 2), Vector2i(n.nx + 1, 0)]:
		n.levar_faixa(q)
	_valer(n)
	checar(not d.ativo() and d.motivo_da_faixa() in ["dt_longe_da_faixa", "dt_lado_errado", "dt_perto_da_rua"], "fora do alcance da janela: " + Dados.t(d.motivo_da_faixa()))
	checar(d.chegar() == null, "e nenhum carro entra")


func _filial() -> void:
	await _cidade(Vector3(0, 0.1, 11.5), "terreno05")
	var g := loja.patio.grade.estacionamento()
	checar(g != null, "na filial cabe estacionamento: %d vaga(s)" % (g.vagas().size() if g != null else 0))
	if g == null:
		Cidade.definir_origem("loja")
		return
	_valer(g)
	_abrir()
	var c := _de_carro()
	var bat := {}
	var pt := loja.patio
	var ch := range(Vias.nf, Vias.nf + Vias.para.size()).filter(func(l: int) -> bool: return Vias.para[l - Vias.nf] == pt.faixa_da_rua())
	print("     faixa %d de %.0f m, entram %d, vaga %s, pista em z %.1f, s %.1f, %s" % [pt.faixa_da_rua(), Vias.m[pt.faixa_da_rua()], ch.size(), pt.grade.vagas(), pt.z_da_rua(0.0), pt.s_na_rua(Vector3(0, 0, 17)), pt.grade.cel])
	if c != null:
		var v := loja.patio.visitas[0]
		checar(await _viver(func() -> bool: return c in loja.fila_pedido, 100.0, func(): _batidas(bat)), "de carro até a fila (%s)" % v.estado)
		loja.fila_pedido.erase(c)
		c.sair()
		checar(await _viver(func() -> bool: return loja.patio.visitas.is_empty(), 100.0, func(): _batidas(bat)), "e de volta pra rua (%s)" % v.estado)
	checar(bat.is_empty(), "sem encostar em ninguém: %s" % [bat.keys()])
	Cidade.definir_origem("loja")
