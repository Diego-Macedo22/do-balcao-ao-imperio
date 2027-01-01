class_name RoboOficina
extends Node
## Joga os minijogos da bancada com o mouse de verdade (eventos na janela), como uma pessoa: serve pro teste e pro vídeo.
## `capricho` 1 = acerta tudo; menor, erra a mira.

var tela: Variant  # TelaOficina (ou TelaPizza, no RoboPizza): as duas têm um palco
var capricho := 1.0
var ritmo := 1.0  # 1 = ligeiro (teste); 0.4 = de gente (vídeo)
var limite := 60.0  # segundos de jogo por serviço (o console leva uns 45)
var _pos := Vector2(640, 360)
var _apertado := false
var falhou := ""


func q(n := 1) -> void:
	for k in n:
		await get_tree().process_frame


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func na_tela(p: Vector3) -> Vector2:
	var m: MiniJogo = tela.palco.mini
	return tela.palco._cam.unproject_position(m.to_global(Vector3(p.x, m.plano(), p.z)))


func _mover_ja(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = p - _pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if _apertado else 0
	_pos = p
	get_viewport().push_input(e, true)


func ir(p: Vector3, passos := 6) -> void:
	var de := _pos
	var n := maxi(int(passos / ritmo), 1)
	for k in n:
		if not vivo():
			return
		_mover_ja(de.lerp(na_tela(p), smoothstep(0.0, 1.0, (k + 1.0) / n)))
		await q()


func botao(sim: bool) -> void:
	_apertado = sim
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = sim
	e.position = _pos
	e.global_position = _pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if sim else 0
	get_viewport().push_input(e, true)


func arrastar(a: Vector3, b: Vector3, passos := 10) -> void:
	await ir(a)
	botao(true)
	await q(2)
	await ir(b, passos)
	await q(3)
	botao(false)
	await q(2)


func vivo() -> bool:
	return is_instance_valid(tela) and tela.palco != null and is_instance_valid(tela.palco) and is_instance_valid(tela.palco.mini) and not tela.palco.mini.terminou


## Joga o trabalho inteiro que está na tela. Devolve true se chegou ao fim.
func jogar() -> bool:
	var t0 := Engine.get_process_frames()
	if await _palco_proprio():
		return is_instance_valid(tela) and tela.painel_visivel()
	while is_instance_valid(tela) and tela.palco != null:
		var m := tela.palco.mini as MiniOficina
		if m == null or not is_instance_valid(m):
			await q()
			continue
		if m.terminou:
			await q()
			continue
		if not m.has_meta("robo"):
			m.set_meta("robo", true)
			await espera(0.55)  # a câmera chega
			if not vivo():
				continue
		await _um(m)
		if _apertado:
			botao(false)
		await q()
		if Engine.get_process_frames() - t0 > limite * 60.0:
			falhou = str((m.get_script() as Script).get_global_name()) if is_instance_valid(m) else "?"
			print("  robô parou em ", falhou, " ", m.cfg, " troca/estado: ", m.progresso(), " tempo ", m.tempo)
			return false
	return is_instance_valid(tela) and tela.painel_visivel()


## Cabelo e unhas têm palco e robô próprios. Devolve se era um deles.
func _palco_proprio() -> bool:
	if not tela is TelaOficina or (tela.cabelo == null and tela.unhas == null and tela.estilo == null):
		return false
	if tela.estilo != null:
		var e := RoboEstilo.new(self, tela.estilo)
		await e.atender()
		await e.entregar()
		return not (is_instance_valid(tela) and tela.palco != null)  # o look completo ainda passa pelo ferro
	if tela.unhas != null:
		var u := RoboUnhas.new(self, tela.unhas)
		if await u.atender():
			await u.entregar()
		return true
	var c := RoboCabelo.new(self, tela.cabelo)
	await c.atender()  # se empacar num cantinho, entrega como está: quem cobra capricho é o teste_salao
	if c.vivo() and c.p.pedido["livre"]:
		await _inventar(c)
	for k in 2:  # na primeira o freguês pode reclamar do que falta
		if c.vivo():
			await c.clicar(c.p._bt_pronto)
			await q(5)
	await espera(4.5)
	return true


## "Me surpreenda": quem entrega sem mudar nada leva nota ruim, então o robô pinta tudo e passa a máquina (ou faz crescer, se já é curto).
func _inventar(c: RoboCabelo) -> void:
	for f: String in ["spray", "maquina", "tonico"]:
		if not c.vivo() or (f == "tonico" and float(PedidoCabelo.notas(c.p.cabelo, c.p.pedido)["mudanca"]) > 0.6):
			break
		await c.clicar(c.p._botoes[f])
		if f != "tonico":
			await c.clicar(c.p._op_linha.get_node("Op_%d" % (1 if f == "maquina" else 2)))
		for volta in 9:
			if not c.vivo():
				return
			c.p._projetar()
			var pontos := PackedInt32Array()
			for i in range(CabeloVivo.C, CabeloVivo.N):
				if c.p._ve[i] == 1:
					pontos.append(i)
			if pontos.size() > 3:
				await c.passar({"passo": f, "pontos": pontos})
			await c.girar(1.0)
	await c.atender()  # penteia e seca o que bagunçou


func _um(m: MiniOficina) -> void:
	if m is MiniEncher: await _encher(m)
	elif m is MiniParafusos: await _parafusos(m)
	elif m is MiniPecas: await _pecas(m)
	elif m is MiniDefeito: await _defeito(m)
	elif m is MiniEsfregar: await _esfregar(m)
	elif m is MiniDobra: await _dobra(m)
	elif m is MiniOrdenar: await _ordenar(m)
	elif m is MiniSeparar: await _separar(m)
	elif m is MiniTraco: await _traco(m)
	elif m is MiniLupa: await _lupa(m)
	elif m is MiniTesteJogo: await _teste(m)
	elif m is MiniConferir: await _conferir(m)
	elif m.has_method("jogada"): await _jogada(m)


## Os minijogos novos dizem qual é o próximo gesto certo (`jogada()`); aqui só se faz o gesto.
func _jogada(m: MiniOficina) -> void:
	var j: Array = m.call("jogada")
	if j.is_empty():
		await q(3)
		return
	match str(j[0]):
		"tocar":
			await ir(j[1])
			botao(true)
			await q(2)
			botao(false)
			await q(2)
		"passar":
			await ir(j[1][0])
			botao(true)
			for p: Vector3 in j[1]:
				await ir(p, 7)
			botao(false)
		"arrastar":
			await arrastar(j[1], j[2] + Vector3((1.0 - capricho) * 0.04, 0, 0), 12)
			await espera(0.1)
		"segurar", "manter", "na_hora":
			await ir(j[1])
			if j[0] == "na_hora":
				while vivo() and not j[2].call():
					await q()
				botao(true)
				await q(2)
			elif j[0] == "segurar":
				botao(true)
				while vivo() and not j[2].call():
					await q()
			else:
				while vivo():
					if bool(j[2].call()) != _apertado:
						botao(not _apertado)
					await q()
			botao(false)
			await q(2)
		"seguir":  # o dedo vai onde o minijogo disser, quadro a quadro: [ponto, apertado?]
			while vivo():
				var x: Array = j[1].call()
				if x.is_empty():
					break
				_mover_ja(na_tela(x[0]))
				if bool(x[1]) != _apertado:
					botao(not _apertado)
				await q()
			if _apertado:
				botao(false)
		"opcao":
			await escolher(int(j[1]))
			await espera(0.15)
		"confirmar":
			await espera(0.2)
			if vivo() and m.pode_confirmar():
				tela.palco._confirmar()
			await q(4)
		_:
			await q(2)


func _encher(m: MiniEncher) -> void:
	if m._troca > 0.0:
		await q(3)
		return
	var c := m.centro() + MiniEncher.BOMBA + Vector3(0, 0, 0.04)
	await ir(c)
	botao(true)
	while vivo() and m._troca <= 0.0 and m._p < m._alvo() - m._folga() * 0.4 * capricho:
		await ir(c + Vector3(0, 0, -MiniEncher.CURSO), 5)
		await ir(c, 7)
	botao(false)
	await q(2)
	if vivo() and m.pode_confirmar():
		tela.palco._confirmar()
	await espera(0.3)


func _parafusos(m: MiniParafusos) -> void:
	for x: Dictionary in m._paraf:
		if x["feito"] or not vivo():
			continue
		await ir(x["p"])
		botao(true)
		while vivo() and not x["feito"] and float(x["v"]) < 0.83 * capricho:
			await q()
		botao(false)
		await q(3)


func _pecas(m: MiniPecas) -> void:
	var i := m._vez()
	if i < 0:
		return
	var x: Dictionary = m._fila[i]
	await espera(0.12)
	var de := m._meio(i)
	await arrastar(de, de + m._destino(x) - m._posto(i) + Vector3((1.0 - capricho) * 0.05, 0, 0))
	await espera(0.15)


func _defeito(m: MiniDefeito) -> void:
	for p: Dictionary in m._pontos:
		if not vivo():
			return
		await ir(p["p"])
		botao(true)
		await espera(1.0)
		botao(false)
		await q(2)
	await q(5)
	var lidos := m._pontos.filter(func(z): return z["lido"])
	for i in lidos.size():
		if lidos[i]["id"] == m.cfg["defeito"]:
			await escolher(i)


func escolher(i: int) -> void:
	var b := tela._barra.get_node_or_null("Op_%d" % i) as Button
	if b == null:
		for x in tela._barra.get_children():
			if x.name.begins_with("Op_") and x.get_index() == i:
				b = x
	if b != null:
		await espera(0.3 / ritmo)
		b.pressed.emit()
	await q(3)


func _esfregar(m: MiniEsfregar) -> void:
	for x: Dictionary in m._manchas:
		if x["v"] <= 0.0 or not vivo():
			continue
		var p: Vector3 = x["no"].position
		await ir(p)
		botao(true)
		var s := 1.0
		while vivo() and x["v"] > 0.0:
			await ir(p + Vector3(0.045 * s, 0, 0.012 * s), 5)
			s = -s
	botao(false)


func _dobra(m: MiniDobra) -> void:
	if m._espera > 0.0:
		await q(2)
		return
	if m._botao():
		await ir(m._p3(m._de))
		botao(true)
		await q(2)
		botao(false)
		await espera(0.15)
	else:
		await arrastar(m._p3(m._de), m._p3(m._ate) + Vector3((1.0 - capricho) * 0.05, 0, 0), 12)
		await espera(0.2)


func _ordenar(m: MiniOrdenar) -> void:
	for i in m._itens.size():
		if m._itens[i]["k"] != i:
			await arrastar(m._casa(i, m._itens.size()), m._casa(int(m._itens[i]["k"]), m._itens.size()))
			await espera(0.1)
			return


func _separar(m: MiniSeparar) -> void:
	if m._no == null:
		await q()
		return
	await arrastar(m._no.position, m._cx[m._certa])


func _traco(m: MiniTraco) -> void:
	await ir(m._p3(m._pts[m._i]))
	botao(true)
	while vivo() and not m._solto:
		await ir(m._p3(m._pts[mini(m._i + 3, m._pts.size() - 1)]), 2)
	botao(false)


func _lupa(m: MiniLupa) -> void:
	await espera(1.0)
	for x: Dictionary in m._marcas:
		if x["achou"] or not vivo() or capricho < 0.5:
			continue
		var p: Vector3 = m._peca.transform * (x["no"] as Node3D).position
		await ir(p)
		await espera(0.15)
		botao(true)
		await q(2)
		botao(false)
		await espera(0.25)
	while vivo() and not m.pode_confirmar():
		await q()
	if vivo():
		tela.palco._confirmar()


func _teste(m: MiniTesteJogo) -> void:
	if not m._dentro:
		await arrastar(m._disco.position, m._entrada, 14)
		return
	while vivo() and m.opcoes().is_empty():
		await q()
	await q(3)
	await escolher(MiniTesteJogo.RESPOSTAS.find(m.cfg["boot"]))


func _conferir(m: MiniConferir) -> void:
	for x: Dictionary in m._nos:
		if not vivo():
			return
		await ir(x["no"].position, 3)
		botao(true)
		await q()
		botao(false)
		await q()
	await q(5)
	await escolher(m._resp.find(m.cfg["resposta"]))
