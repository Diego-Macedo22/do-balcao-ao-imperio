extends "res://tests/caso.gd"
## A cidade viva de verdade: minutos inteiros de trânsito, gente e bicho procurando batida, engarrafamento, gente no
## meio da rua e bicho escorregando.
##   godot --headless --fixed-fps 60 res://tests/teste_vida.tscn -- _transito   (sem nome: roda tudo)

var loja: Loja
var vida: VidaCidade


func provas() -> Array:
	return [_vias, _transito, _rotatoria, _jogador_na_rua, _povo, _zebra, _bichos, _densidade, _fregueses, _pet_na_loja, _correio_e_varejo, _praia, _altinha, _convite, _orla_demorada]


func _cidade(onde := Vector3(0, 0.1, 11.5)) -> void:
	Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
	loja = await nova_loja()
	loja.ceu.set_process(false)
	await ate(func(): return loja.pronta and loja.cidade != null and loja.vida != null and loja.vida.ativa(), 40.0)
	vida = loja.vida
	Graficos.definir_vida("alta", false)
	loja.jogador.global_position = onde
	loja.jogador.set_physics_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	vida.set_process(false)  # daqui em diante o relógio é nosso
	vida.recomecar()


func _ir(q: Vector2) -> void:
	loja.jogador.global_position = vida.no_mundo(q, 0.3)
	vida.recomecar()


func _encostam(a: Carro, b: Carro) -> bool:
	for p: Vector2 in [a.frente, a.meio(), a.tras]:
		for q: Vector2 in [b.frente, b.meio(), b.tras]:
			if p.distance_to(q) < (a.larg + b.larg) * 0.5 * 0.86:
				return true
	return false


## Roda `seg` segundos e conta o que deu errado.
func _rodar(seg: float) -> Dictionary:
	var r := {"batidas": 0, "fora": 0, "parado": 0.0, "andou": 0.0, "pares": {}, "passos": 0}
	var dt := 1.0 / 30.0
	for k in int(seg / dt):
		var antes := {}
		for c in vida.transito.carros:
			antes[c] = c.frente
		vida.passo(dt)
		for c in vida.transito.carros:
			if antes.has(c):
				r["andou"] += c.frente.distance_to(antes[c])
				r["passos"] += 1
			r["parado"] = maxf(r["parado"], c.parado_t)
		if k % 5 == 0:
			var l := vida.transito.carros
			for i in l.size():
				var q := l[i].meio()
				if MapaCidade.chao_em(q) != MapaCidade.RUA and absf(q.x) < 495.0 and q.y < 835.0:
					r["fora"] += 1
					r["pares"]["fora %s cam %d" % [q.snapped(Vector2(0.1, 0.1)), l[i].cam]] = true
				for j in range(i + 1, l.size()):
					if _encostam(l[i], l[j]):
						r["batidas"] += 1
						r["pares"]["%d>%d %d>%d" % [l[i].cam, l[i].prox, l[j].cam, l[j].prox]] = true
	return r


func _vias() -> void:
	Vias.esperar()
	checar(Vias.nf > 200 and Vias.portas.size() > 400, "%d faixas, %d conversões, %d passeios, %d portas" % [Vias.nf, Vias.de.size(), Vias.p_pts.size(), Vias.portas.size()])
	var ruins := 0
	for i in Vias.nf:
		for l in Vias.saidas[i]:
			var fim := Vias.pts[i][-1]
			if fim.distance_to(Vias.pts[l][0]) > 0.1 or Vias.pts[l][-1].distance_to(Vias.pts[Vias.para[l - Vias.nf]][0]) > 0.1:
				ruins += 1
	checar(ruins == 0, "toda conversão emenda na faixa de onde sai e na faixa pra onde vai")
	# mão direita: do lado esquerdo de quem anda tem a mão contrária, a uns metros
	var contra := 0
	var com := 0
	for i in Vias.nf:
		if Vias.roda[i] == 1 or Vias.m[i] < 20.0:
			continue
		var p := Vias.ponto(Vias.pts[i], Vias.ac[i], Vias.m[i] * 0.5)
		var d := Vias.rumo(Vias.pts[i], Vias.ac[i], Vias.m[i] * 0.5)
		for k in Vias.faixas_perto(p, 1.0):
			if k == i or Vias.rua[k] != Vias.rua[i]:
				continue
			var q := Vias.perto(Vias.pts[k], Vias.ac[k], p)
			if q.y < 9.0 and Vias.rumo(Vias.pts[k], Vias.ac[k], q.x).dot(d) < -0.9:
				var o := Vias.ponto(Vias.pts[k], Vias.ac[k], q.x) - p
				com += 1
				contra += int(d.cross(o) > 0.0)  # a mão contrária à direita = estaria na contramão
				break
	checar(com > 100 and contra == 0, "mão direita em %d faixas (%d na contramão)" % [com, contra])
	var na_rua := 0
	var total := 0
	for i in Vias.p_pts.size():
		if Vias.p_tipo[i] != Vias.CALCADA:
			continue
		for s in range(1, int(Vias.p_ac[i][-1]), 3):
			total += 1
			na_rua += int(MapaCidade.chao_em(Vias.ponto(Vias.p_pts[i], Vias.p_ac[i], s)) in [MapaCidade.RUA, MapaCidade.PAREDE])
	checar(na_rua < total * 0.09, "calçada é calçada: %d de %d pontos caem no metro do meio-fio" % [na_rua, total])


func _transito() -> void:
	await _cidade()
	vida.povo.limpar()
	var r := _rodar(120.0)
	var media: float = r["andou"] / maxf(r["passos"], 1) * 30.0
	print("     ", vida.contas(), " média %.1f m/s, mais tempo parado %.0f s" % [media, r["parado"]])
	checar(vida.transito.carros.size() >= 18, "%d carros em volta da loja" % vida.transito.carros.size())
	checar(r["batidas"] == 0, "ninguém bate (%d): %s" % [r["batidas"], r["pares"].keys().slice(0, 6)])
	checar(r["fora"] == 0, "ninguém sobe na calçada (%d)" % r["fora"])
	checar(r["parado"] < 30.0, "ninguém fica preso")
	checar(media > 2.5, "o trânsito anda")


func _rotatoria() -> void:
	await _cidade()
	for q: Vector2 in [Vector2(41, 214), Vector2(-299, 240), Vector2(89, 650), Vector2(-110, -8)]:
		_ir(q)
		var r := _rodar(45.0)
		checar(r["batidas"] == 0 and r["fora"] <= 4 and r["parado"] < 45.0, "%s: sem batida (%d), roçou o meio-fio numa conversão fechada (%d vez), parou no máximo %.0f s, %d carros %s" % [q, r["batidas"], r["fora"], r["parado"], vida.transito.carros.size(), r["pares"].keys().slice(0, 4)])


func _jogador_na_rua() -> void:
	await _cidade()
	# no meio da faixa de quem passa na frente da loja
	var q := vida.no_mapa(Vector3(0, 0, 17.6))
	var melhor := Vector3(-1, 0, INF)
	for i in Vias.faixas_perto(q, 4.0):
		var p := Vias.perto(Vias.pts[i], Vias.ac[i], q)
		if p.y < melhor.z:
			melhor = Vector3(i, p.x, p.y)
	var faixa := int(melhor.x)
	loja.jogador.global_position = vida.no_mundo(Vias.ponto(Vias.pts[faixa], Vias.ac[faixa], melhor.y), 0.1)
	vida.recomecar()
	vida.transito.limpar()
	var c := vida.transito.novo("seda")
	vida.transito.entrar_na_faixa(c, faixa, maxf(melhor.y - 34.0, 1.0))
	c.v = 8.0
	c.assentar()
	var menor := INF
	for k in 30 * 10:
		vida._tempo = 9.0  # ninguém mais entra na rua
		vida.passo(1.0 / 30.0)
		menor = minf(menor, c.frente.distance_to(vida.jogador_no_mapa))
	checar(menor > 0.9 and menor < 4.5 and c.v < 0.1, "o carro freia e para na sua frente (a %.1f m)" % menor)
	for k in 30 * 4:
		vida._tempo = 9.0
		vida.passo(1.0 / 30.0)
	checar(vida.transito.buzinas > 0, "e buzina se você não sai")
	loja.jogador.global_position = Vector3(0, 0.1, 10.5)
	for k in 30 * 3:
		vida._tempo = 9.0
		vida.passo(1.0 / 30.0)
	checar(c.v > 3.0, "você saiu: ele segue (%.1f m/s)" % c.v)


func _povo() -> void:
	await _cidade()
	var dt := 1.0 / 30.0
	var salto := 0.0
	var na_rua := 0
	var amostras := 0
	var estados := {}
	for k in int(100.0 / dt):
		var antes := {}
		for p in vida.povo.gente:
			antes[p] = [p.pos, p.estado]
		vida.passo(dt)
		for p in vida.povo.gente:
			estados[p.estado] = true
			if antes.has(p) and p.estado != Pessoa.DENTRO and antes[p][1] != Pessoa.DENTRO and p.dist < 30.0:
				salto = maxf(salto, p.pos.distance_to(antes[p][0]))
			if k % 10 == 0 and p.estado == Pessoa.ANDA:
				amostras += 1
				if Vias.p_tipo[p.pas] != Vias.TRAVESSIA and MapaCidade.chao_em(p.pos) == MapaCidade.RUA:
					na_rua += 1
	print("     ", vida.contas(), " entraram em %d portas" % vida.povo.entradas)
	checar(vida.povo.gente.size() > 25, "%d pessoas na rua" % vida.povo.gente.size())
	checar(salto < 0.25, "ninguém dá salto (maior passo num quadro: %.2f m)" % salto)
	checar(na_rua < amostras * 0.07, "andam na calçada (%d de %d no metro do meio-fio)" % [na_rua, amostras])
	checar(vida.povo.entradas >= 3, "entram nos lugares")
	checar(estados.has(Pessoa.DENTRO) and estados.has(Pessoa.PARADA) and estados.has(Pessoa.SEGUE) and estados.has(Pessoa.ZEBRA), "param, entram, andam juntos e esperam pra atravessar")


## Quem atravessa e quem dirige nunca estão no mesmo lugar.
func _zebra() -> void:
	await _cidade()
	_ir(Vector2(-60, 222))
	var dt := 1.0 / 30.0
	var perigo := 0
	var travessias := 0
	var dentro := {}
	for k in int(150.0 / dt):
		vida.passo(dt)
		for p in vida.povo.gente:
			if p.zebra >= 0 and p.estado == Pessoa.ANDA:
				if not dentro.has(p):
					dentro[p] = true
					travessias += 1
				if p.dist < 60.0:
					for c in vida.transito.carros:
						if c.v > 0.3 and (c.frente.distance_to(p.pos) < 1.2 or c.meio().distance_to(p.pos) < 1.2):
							perigo += 1
			else:
				dentro.erase(p)
	checar(travessias > 5, "%d travessias na faixa" % travessias)
	checar(perigo == 0, "nenhum carro passou por cima de quem atravessa (%d)" % perigo)
	var presas := 0
	for z in vida.na_zebra:
		var donos := vida.povo.gente.filter(func(p: Pessoa) -> bool: return p.zebra == z).size() + vida.povo._zebra_larga.filter(func(x: Array) -> bool: return x[0] == z).size()
		presas += int(int(vida.na_zebra[z]) != donos)
	checar(presas == 0, "nenhuma faixa ficou presa sem ninguém")


func _bichos() -> void:
	await _cidade()
	var dt := 1.0 / 30.0
	var poses := {"cachorro": {}, "gato": {}}
	var escorrega := 0
	var longe := 0.0
	for k in int(120.0 / dt):
		var antes := {}
		for b in vida.bichos.bichos:
			antes[b] = b.pos
		vida.passo(dt)
		for b in vida.bichos.bichos:
			poses[b.especie][b.pose] = true
			if antes.has(b) and b.dist < 25.0 and b.estado != Bicho.FORA:
				var v: float = b.pos.distance_to(antes[b]) / dt
				escorrega += int(v > 0.5 and v < 8.0 and b.forca < 0.05 and b.pose != Bicho.EM_PE and b.peso > 0.8)
			if b.dono != null and b.dono.visivel() and b.estado == Bicho.SEGUE and b.dist < 40.0:
				longe = maxf(longe, b.pos.distance_to(b.dono.pos))
	print("     cachorros %d (soltos %d), gatos %d, poses %s" % [vida.bichos.contar("cachorro"), vida.bichos.contar("cachorro", true), vida.bichos.contar("gato"), poses])
	checar(vida.bichos.contar("cachorro") > 2 and vida.bichos.contar("gato") > 1, "tem cachorro e tem gato")
	checar(escorrega == 0, "ninguém anda sentado (%d)" % escorrega)
	checar(longe < 3.6, "o cachorro fica perto do dono (no máximo %.1f m)" % longe)
	checar(poses["cachorro"].has(Bicho.SENTADO) and poses["cachorro"].has(Bicho.CHEIRA) and poses["gato"].has(Bicho.PATA) or poses["gato"].has(Bicho.DEITADO), "cada um com o seu jeito")
	# o vira-lata que ganha carinho segue o jogador
	var solto: Bicho = null
	for b in vida.bichos.bichos:
		if b.especie == "cachorro" and b.dono == null:
			solto = b
	if solto == null:
		solto = vida.bichos.novo("cachorro")
		solto.pos = vida.jogador_no_mapa + Vector2(4, 0)
	loja.jogador.global_position = vida.no_mundo(solto.pos + Vector2(1.5, 0), 0.2)
	vida.passo(dt)
	checar(vida.bichos.carinho(solto) == "vida_cao_segue", "carinho no vira-lata: ele resolve te seguir")
	for k in 150:
		vida.passo(dt)
	loja.jogador.global_position += Vector3(6, 0, 0)
	for k in 150:
		vida.passo(dt)
	checar(solto.pos.distance_to(vida.jogador_no_mapa) < 2.2, "e vem atrás (a %.1f m)" % solto.pos.distance_to(vida.jogador_no_mapa))
	# gato foge de cachorro
	var g := vida.bichos.novo("gato")
	g.pos = solto.pos + Vector2(1.5, 0)
	g.casa = g.pos
	g.toca = g.pos + Vector2(4, 0)
	g.t = 30.0
	vida.passo(dt)
	vida.passo(dt)
	checar(g.corre, "o gato foge do cachorro")


func _densidade() -> void:
	await _cidade()
	var antes := 0
	for d: String in ["baixa", "media", "alta"]:
		Graficos.definir_vida(d, false)
		vida.recomecar()
		for k in 90:
			vida.passo(1.0 / 30.0)
		vida.desenhar()
		var t := Time.get_ticks_usec()
		for k in 120:
			vida.passo(1.0 / 60.0)
			vida.desenhar()
		var us := (Time.get_ticks_usec() - t) / 120.0
		var c := vida.contas()
		print("     %s: %s  %.0f µs por quadro" % [d, c, us])
		checar(int(c["carros"]) + int(c["gente"]) > antes, "%s tem mais vida que a anterior" % d)
		antes = int(c["carros"]) + int(c["gente"])
	checar(vida.densidade() == "alta", "a escolha vale na hora")
	Graficos.definir_vida("auto", false)
	Graficos.definir("desempenho", false)
	checar(vida.densidade() == "baixa", "no automático, a qualidade baixa leva a densidade baixa")
	Graficos.definir("ultra", false)


## O tempo da loja e o da cidade juntos, no quadro do motor.
func _viver(ate_quando: Callable, s: float) -> bool:
	for k in int(s * 60.0):
		await get_tree().process_frame
		vida.passo(1.0 / 60.0)
		if ate_quando.call():
			return true
	return false


## O freguês da loja é gente da rua: chega andando, entra na fila de verdade, sai e continua o passeio.
func _fregueses() -> void:
	await _cidade()
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	Conversas.calado = true
	for k in 12:
		vida.passo(0.1)
	var p := vida.povo.nova("cliente_normal_4")
	vida.povo._no_passeio(p, vida.fregueses.passeio if vida.fregueses.passeio >= 0 else 100, 1, 12.0)
	p.parada_em = -1.0
	vida.fregueses._pronta()
	var c := Cliente.new()
	c.queue_free()
	# de quem está passando
	var antes := vida.povo.gente.size()
	loja._entrar(Pedido.gerar(Dados.ramo(Jogo.ramo), loja._rng, Dados.clientes, false, loja.receitas_possiveis(), [], []), "normal", {})
	c = loja.clientes[-1]
	checar(vida.fregueses.chegaram["calcada"] == 1 and vida.povo.gente.size() == antes - 1, "quem passava na calçada vira o freguês")
	checar(MalhasVida.gente.has(c.modelo_id()) and c.global_position.distance_to(loja.nascer) > 2.0, "com a mesma cara e de onde estava (a %.0f m da porta)" % c.global_position.distance_to(loja.nascer))
	checar(c.estado == "entrando" and loja.fila_pedido.is_empty(), "ainda não está na fila")
	var cheia := c.paciencia
	var salto := [0.0, c.global_position]
	var chegou := await _viver(func() -> bool:
		salto[0] = maxf(salto[0], c.global_position.distance_to(salto[1]))
		salto[1] = c.global_position
		return c in loja.fila_pedido, 40.0)
	checar(chegou and cheia - c.paciencia < 0.1, "chegou, entrou na fila e a paciência só começa agora")
	checar(await _viver(func() -> bool: return c.chegou(), 20.0) and c.global_position.distance_to(loja.ponto_pedido) < 0.6, "foi até o balcão")
	checar(salto[0] < 0.2, "sem pular (%.2f m)" % salto[0])
	loja.fila_pedido.erase(c)
	c.sair()
	var modelo := c.modelo_id()
	antes = vida.povo.gente.size()
	checar(await _viver(func() -> bool: return not is_instance_valid(c), 40.0), "foi embora")
	checar(vida.fregueses.chegaram["voltaram"] == 1 and vida.povo.gente.any(func(x: Pessoa) -> bool: return x.modelo == modelo and x.pos.distance_to(vida.no_mapa(loja.nascer)) < 3.0), "e voltou a ser gente da rua")
	# um conhecido do bairro: sem versão de rua, vem do fim da calçada e vai embora andando
	var fixo: Dictionary = Bairro.fixo("bruno")
	loja._entrar(Pedido.gerar(Dados.ramo(Jogo.ramo), loja._rng, Dados.clientes, false, loja.receitas_possiveis(), [], []), "normal", fixo)
	var d: Cliente = loja.clientes[-1]
	checar(d.global_position.distance_to(loja.nascer) > 15.0, "o conhecido vem lá do fim da rua (%.0f m)" % d.global_position.distance_to(loja.nascer))
	checar(await _viver(func() -> bool: return d in loja.fila_pedido, 40.0), "e chega na fila")
	loja.fila_pedido.erase(d)
	d.sair()
	checar(await _viver(func() -> bool: return d.estado == "embora", 40.0) and not d in loja.clientes, "a loja se despede dele na calçada")
	checar(await _viver(func() -> bool: return not is_instance_valid(d), 40.0), "e ele some lá longe")
	# uma turma chega inteira
	loja.chegar_turma(3)
	var t: Array = loja.clientes.duplicate()
	checar(t.size() == 3 and t.all(func(x: Cliente) -> bool: return x.estado == "entrando"), "a turma vem junta pela calçada")
	checar(await _viver(func() -> bool: return t.all(func(x: Cliente) -> bool: return x.estado in ["fila", "balcao"]), 40.0) and loja.fila_pedido.size() == 1, "e só quem fala entra na fila")
	Conversas.calado = false


func _pet_na_loja() -> void:
	await _cidade()
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	for k in 12:
		vida.passo(0.1)
	vida.povo.limpar()
	vida.bichos.limpar()
	var novo := func() -> Cliente:
		vida.povo.limpar()
		var p := vida.povo.nova("cliente_normal_4")
		vida.fregueses._pronta()
		vida.povo._no_passeio(p, vida.fregueses.passeio, 1, vida.fregueses.s_porta - 14.0)
		vida.bichos.dar_cachorro(p)
		loja._entrar(Pedido.gerar(Dados.ramo(Jogo.ramo), loja._rng, Dados.clientes, false, loja.receitas_possiveis(), [], []), "normal", {})
		return loja.clientes[-1]
	var c: Cliente = novo.call()
	var b := vida.fregueses.pet_de(c)
	checar(b != null, "o freguês veio com o cachorro")
	await _viver(func() -> bool: return c in loja.fila_pedido and c.chegou(), 50.0)
	await _viver(func() -> bool: return false, 4.0)
	var w := vida.no_mundo(b.pos, 0.2)
	checar(w.z > loja.retangulo_lote().end.y and b.pose in [Bicho.SENTADO, Bicho.DEITADO] and b.pos.distance_to(vida.no_mapa(loja.porta_entrada)) < 4.0, "sem cantinho pet, espera sentado do lado da porta")
	loja.fila_pedido.erase(c)
	c.sair()
	await _viver(func() -> bool: return not is_instance_valid(c), 40.0)
	checar(b.dono != null and b.dono.pet == b and b.cliente == null, "e vai embora com o dono")
	await _viver(func() -> bool: return false, 5.0)
	checar(b.pos.distance_to(b.dono.pos) < 2.5, "do lado dele (%.1f m)" % b.pos.distance_to(b.dono.pos))
	# com o cantinho pet ele entra junto, bebe água e volta pro dono, sem atravessar móvel
	var pote: ObjetoLoja = loja.colocar_peca({"id": PetsNaLoja.POTE, "pos": [3.0, 0, 5.6], "rot": 180})
	if pote == null:  # (o catálogo não tem)
		return
	loja.reconstruir_navegacao()
	c = novo.call()
	b = vida.fregueses.pet_de(c)
	await _viver(func() -> bool: return c in loja.fila_pedido and c.chegou(), 50.0)
	c.paciencia = c.paciencia_max * 0.5
	var minimo := [9.0]
	var bebeu := await _viver(func() -> bool:
		minimo[0] = minf(minimo[0], b.pos.distance_to(vida.no_mapa(pote.global_position)))
		return b.amigo, 40.0)
	checar(bebeu and minimo[0] < 1.2, "com cantinho pet, entra junto e bebe água (chegou a %.1f m)" % minimo[0])
	checar(c.paciencia > c.paciencia_max * 0.5, "e o dono espera mais tranquilo")
	checar(await _viver(func() -> bool: return b.pos.distance_to(vida.no_mapa(c.global_position)) < 1.1, 20.0), "depois volta pro lado dele")


## O Correio e a loja de esportes usam o mesmo caminho de chegada.
func _correio_e_varejo() -> void:
	for ramo: String in ["correios", "esportes"]:
		Dados.config["cidade"] = {"ligada": true, "perto": 170.0}
		loja = await nova_loja(ramo)
		await ate(func(): return loja.pronta and loja.cidade != null and loja.vida != null and loja.vida.ativa(), 40.0)
		vida = loja.vida
		loja.jogador.global_position = Vector3(0, 0.1, 11.5)
		await esperar(0.3)
		vida.set_process(false)
		loja.abrir_loja()
		loja._novo_cliente()
		loja._proximo_cliente = 9999.0
		var c: Cliente = loja.clientes[-1]
		print("     ", c.global_position, loja.nascer, vida.fregueses.chegaram, vida.fregueses.passeio, " ", vida.fregueses.s_porta)
		checar(c.global_position.distance_to(loja.nascer) > 2.5, "%s: o freguês vem pela calçada" % ramo)
		checar(await _viver(func() -> bool: return c.global_position.z < loja.retangulo_lote().end.y - 0.5, 60.0), "%s: e entra na loja (estado %s)" % [ramo, c.estado])
		loja.queue_free()
		await get_tree().process_frame


func _hora(h: float) -> void:
	loja.tempo_dia = (h - 8.0) / 12.0 * Ritmo.duracao_dia()
	loja.ceu.definir_hora(loja.hora_atual())


## Cada hora tem a sua praia, e o total de gente nunca passa da densidade.
func _praia() -> void:
	await _cidade()
	var tem := {}
	var quantos := {}
	for h: float in [11.0, 17.5, 19.9]:
		_hora(h)
		_ir(Vector2(20, -30))
		for k in 30 * 12:
			vida.passo(1.0 / 30.0)
		var cenas := {}
		for a in vida.praia.ancoras:
			if a["cena"] != "":
				cenas[a["cena"]] = int(cenas.get(a["cena"], 0)) + 1
		tem[h] = cenas
		quantos[h] = vida.praia.gente.size()
	print("     ", tem, " ", quantos)
	checar(tem[11.0].size() >= 6 and quantos[11.0] <= int(vida.nivel()["praia"]) + 5, "de dia a praia tem de tudo um pouco (%d pessoas)" % quantos[11.0])
	# cadeira, guarda-sol e gente sentada: tudo olha pro mar (-Z da cidade), em todas as cenas da areia
	var de_costas := 0
	var sentados := 0
	for a in vida.praia.ancoras:
		if a["tipo"] in ["guarda_sol", "familia", "casal"] and a["cena"] == "":
			vida.praia._montar(a, a["tipo"])
			for p in vida.praia._dono:
				if vida.praia._dono[p] == a and p.pose in [Pessoa.SENTADA, Pessoa.RECLINADA]:
					sentados += 1
					de_costas += int(cos(p.giro) < 0.7)
	checar(sentados > 20 and de_costas == 0, "quem senta na areia olha pro mar (%d sentados, %d de costas)" % [sentados, de_costas])
	checar(Cidade.lugar_do_item({"tipo": "guarda_sol", "x": 0, "y": 0, "z": 0}).basis.z.z < -0.99, "o conjunto de guarda-sol do cenário vira pro mar")
	vida.praia.limpar()
	checar(tem[17.5].has("casal") and not tem[17.5].has("guarda_sol"), "no pôr do sol, casais olhando o mar")
	checar(tem[19.9].has("luau") and not tem[19.9].has("mar") and quantos[19.9] < quantos[11.0], "de noite, luau e pouca gente (%d)" % quantos[19.9])
	var juntos := 0
	for a in vida.praia.ancoras:
		for b in vida.praia.ancoras:
			juntos += int(a["id"] < b["id"] and a["p"].distance_to(b["p"]) < 5.5)
	checar(juntos == 0, "ninguém amontoado no mesmo canto (%d)" % juntos)
	# mudou a hora com você olhando: levantam e vão andando
	_hora(11.0)
	_ir(Vector2(20, -30))
	var antes := vida.povo.gente.size()
	var a: Dictionary = vida.praia.ancoras.filter(func(x: Dictionary) -> bool: return x["cena"] == "roda" or x["cena"] == "casal" or x["cena"] == "familia")[0]
	var n: int = a["gente"].size()
	vida.praia.levantar(a)
	checar(a["cena"] == "" and vida.povo.gente.size() == antes + n, "quem levanta vira gente andando (%d)" % n)
	for k in 30 * 30:
		vida.passo(1.0 / 30.0)
	checar(vida.povo.gente.all(func(p: Pessoa) -> bool: return p.deitar == 0.0 and p.sobe == 0.0), "de pé")


func _altinha() -> void:
	await _cidade()
	_hora(11.0)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	var pr := vida.praia
	var a: Dictionary = pr.ancoras.filter(func(x: Dictionary) -> bool: return x["tipo"] == "altinha")[0]
	_ir(a["p"] + Vector2(0, 1.0))
	pr._desmontar(a)
	pr._montar(a, "altinha")
	var p: Pessoa = a["gente"][0]
	checar(pr.convite(p) == "vida_altinha_entrar" and pr.tocar(p, loja.jogador), "entra na roda")
	var xp := Jogo.xp
	for k in 60 * 60:
		vida._tempo = 9.0
		vida.passo(1.0 / 60.0)
		if pr.jogo.is_empty():
			break
		if pr.jogo["pra_voce"] and int(pr.jogo["toques"]) < 12:  # corre até o anel, na velocidade de quem anda
			var d: Vector2 = pr.jogo["onde"] - vida.jogador_no_mapa
			loja.jogador.global_position = vida.no_mundo(vida.jogador_no_mapa + d.limit_length(3.2 / 60.0), 0.3)
		elif int(pr.jogo["toques"]) >= 12:
			loja.jogador.global_position = vida.no_mundo(a["p"] + Vector2(-6, 0), 0.3)
	checar(pr.jogo.is_empty() and int(VidaPraia.estado()["altinha"]) >= 12, "andando dá pra chegar em toda bola; o recorde ficou guardado (%d)" % VidaPraia.estado()["altinha"])
	checar(Jogo.xp > xp and pr.chegando.size() == 1, "vale XP e a roda quer lanchar com você")
	pr.chegando[0]["t"] = 0.1
	vida.passo(0.2)
	checar(loja.clientes.size() >= 2 and loja.clientes[0].turma != null, "e a turma aparece na loja de verdade (%d)" % loja.clientes.size())


func _convite() -> void:
	await _cidade()
	_hora(11.0)
	Jogo.reputacao = 5.0
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	_ir(Vector2(20, -40))
	var pr := vida.praia
	var topou := 0
	for a in pr.ancoras.filter(func(x: Dictionary) -> bool: return x["tipo"] in ["roda", "casal", "familia"]):
		pr._desmontar(a)
		a["levou"] = false
		pr._montar(a, a["tipo"])
		var p: Pessoa = a["gente"][0]
		if pr.convite(p) != "vida_convidar":
			break
		pr.tocar(p, loja.jogador)
		if a["levou"]:
			topou += 1
			pr.chegando.clear()
	checar(topou == VidaPraia.CONVITES, "no máximo %d convites aceitos por dia (%d)" % [VidaPraia.CONVITES, topou])
	Jogo.dia += 1
	checar(int(VidaPraia.estado()["convites"]) == 0, "amanhã tem mais")


## A esquina mais cheia da orla por quatro minutos: demora acontece, nó não.
func _orla_demorada() -> void:
	await _cidade()
	_ir(Vector2(-110, -8))
	var r := _rodar(240.0)
	print("     ", r["parado"], " s; andou %.1f m/s" % (r["andou"] / maxf(r["passos"], 1) * 30.0))
	checar(r["batidas"] == 0 and r["fora"] == 0, "sem batida e sem calçada")
	checar(r["parado"] < 45.0, "ninguém fica preso (%.0f s)" % r["parado"])
