class_name RoboUnhas
extends RefCounted
## Atende no PalcoUnhas com o mouse de verdade, seguindo o que falta (PedidoUnhas.falta): vai até a unha, escolhe a ferramenta e a opção
## no botão e faz o gesto. Serve pro teste e pras fotos.

var robo: RoboOficina
var p: PalcoUnhas
var passos: Array = []  # o que foi feito, na ordem
var limite := 200.0
var no_meio := Callable()  # chamada no meio de cada gesto, com o nome do passo (fotos)


func _init(r: RoboOficina, palco: PalcoUnhas) -> void:
	robo = r
	p = palco


func vivo() -> bool:
	return is_instance_valid(p) and not p.terminou and p._cam != null


func clicar(b: Control) -> void:
	await mover(b.get_global_rect().get_center(), 4)
	robo.botao(true)
	await robo.q(2)
	robo.botao(false)
	await robo.q(2)


func mover(a: Vector2, n := 6) -> void:
	var de := robo._pos
	var erro := Vector2(0, 44) if Jogo.usar_toque() and a.y < p.get_viewport_rect().size.y - 170.0 and not _num_botao(a) else Vector2.ZERO
	for k in n:
		robo._mover_ja(de.lerp(a + erro, (k + 1.0) / n))
		await robo.q()


func _num_botao(a: Vector2) -> bool:
	for b: Control in p._minis + [p._bt_inteira, p._bt_vai, p._bt_volta, p._bt_pronto]:
		if b.get_global_rect().has_point(a):
			return true
	return false


func falta() -> Dictionary:
	return PedidoUnhas.falta(p.unhas, p.manchas, p.pedido, p.atual)


## Aperta em pts[0], passa por todos e solta. `n` = quadros entre um ponto e outro.
func riscar(pts: Array, n := 4) -> void:
	await mover(pts[0], 3)
	robo.botao(true)
	await robo.q(2)
	for k in range(1, pts.size()):
		if vivo():
			await mover(pts[k], n)
			if k == pts.size() * 2 / 3 and no_meio.is_valid():
				await no_meio.call(passos[-1])
	robo.botao(false)
	await robo.q(2)


## O próximo passo, feito uma vez.
func passo() -> Dictionary:
	while vivo() and p._ocupado:
		await robo.q(5)
	var f := falta()
	if f.is_empty():
		return f
	if passos.is_empty() or passos[-1] != f["passo"]:
		passos.append(f["passo"])
	if f["passo"] == "spa":
		await spa()
		return f
	if f["passo"] == "cabine":
		await cabine(int(f["op"]))
		return f
	var k: int = f["unha"]
	if k != p.atual:
		if k < 0:
			await clicar(p._bt_inteira)
		elif k == p.atual + 1:
			await clicar(p._bt_vai)
		else:
			await clicar(p._minis[k])
		await robo.espera(0.75)
	await escolher(f)
	await gesto(f)
	return f


## Escolhe o tempo `i` da cabine e espera a mão voltar. `no_meio` recebe "cabine" com a luz acesa.
func cabine(i: int) -> void:
	await clicar(p._botoes["cabine"])
	await clicar(p._op_linha.get_node("Op_%d" % i))
	while vivo() and p._ocupado and not p._luz.get("ligada", false):
		await robo.q()
	await robo.espera(0.9)
	if no_meio.is_valid():
		await no_meio.call("cabine")
	while vivo() and p._ocupado:
		await robo.q()
	await robo.espera(0.3)


## O escalda-pés inteiro, seguindo SpaPes.proximo().
func spa() -> void:
	var s := p._spa
	await robo.espera(0.3)
	while vivo() and p._spa != null:
		var f := s.proximo()
		var x := str(f["passo"])
		if OS.has_environment("ROBO_FALA"):
			print("    spa %s nivel %.2f temp %.1f molho %.2f sal %.2f agua %.2f" % [x, s.nivel, s.temp, s.molho, s.sal, s.agua_no_pe])
		if passos[-1] != "spa_" + x and x != "":
			passos.append("spa_" + x)
		match x:
			"agua":
				await segurar(s._bts[f["botao"]], 12)
			"sais":
				if s.ferramenta != "sais":
					await clicar(s._bts["sais"])
				if s.essencia != f["sal"]:
					await clicar(s._ops.get_node("Sal_" + str(f["sal"])))
				await riscar(range(13).map(func(v): return s.ponto("sais", 0.8 if v % 2 == 0 else -0.8)), 4)
			"toalha":
				if s.ferramenta != "toalha":
					await clicar(s._bts["toalha"])
				await riscar(range(9).map(func(v): return s.ponto("toalha", 1.0 if v % 2 == 0 else -1.0)), 4)
			"pes", "hidro", "tirar":
				await clicar(s._bts[f["botao"]])
				await robo.espera(1.0)
			"espera":
				await robo.espera(1.2)
				if no_meio.is_valid():
					await no_meio.call("spa_espera")
			"fim":
				await clicar(s._bt_fim)
				await robo.espera(1.5)
			_:
				await robo.q(6)


func segurar(b: Control, quadros: int) -> void:
	await mover(b.get_global_rect().get_center(), 3)
	robo.botao(true)
	await robo.q(quadros)
	if no_meio.is_valid():
		await no_meio.call(passos[-1])
	robo.botao(false)
	await robo.q(2)


func escolher(f: Dictionary) -> void:
	if p.ferramenta != f["ferramenta"]:
		await clicar(p._botoes[f["ferramenta"]])
	if p.opcoes.has(p.ferramenta) and int(p.opcoes[p.ferramenta]) != int(f["op"]):
		await clicar(p._op_linha.get_node("Op_%d" % f["op"]))


func gesto(f: Dictionary) -> void:
	var k := p.atual
	match str(f["passo"]):
		"limpar_pele", "lixa_pe":
			for m: Dictionary in p.manchas:
				if m["tipo"] == ("po" if f["passo"] == "limpar_pele" else "seca") and float(m["q"]) > 0.0 and vivo():
					var c := p.na_tela(p._mao_dele.global_transform * (m["p"] as Vector3))
					var pts := []
					for v in 10:
						pts.append(c + Vector2(28 if v % 2 == 0 else -28, 0))
					await riscar(pts, 4)
		"alisar":
			var pts := []
			for v in 16:
				pts.append(p.ponto_da_unha(k, 0.85 if v % 2 == 0 else -0.85, 0.42 + 0.26 * (v % 5) / 4.0))
			await riscar(pts, 5)
		"polir":
			await riscar(zigue(k, 0.15, 0.9, 6), 8)
		"limpar", "pintar", "gel", "apagar", "limpar_po":
			await riscar(zigue(k, 0.02, 1.0, {"limpar": 4, "limpar_po": 4, "pintar": 8, "gel": 6, "apagar": 6}[f["passo"]]), 7)
		"francesinha":
			var pts := []
			for t in [0.80, 0.97]:
				for v in 9:
					var u := (v / 4.0 - 1.0) * (1.0 if t < 0.9 else -1.0)
					pts.append(p.ponto_da_unha(k, u, t if t > 0.9 else UnhaViva.linha_da_ponta(u) + 0.10))
			await riscar(pts, 3)
		"pele_solta":
			var l: float = (p.unhas[k] as UnhaViva).peles[0]
			await mover(p.ponto_da_unha(k, l * 0.9, 0.10), 5)
			robo.botao(true)
			await robo.q(3)
			robo.botao(false)
		"cuticula":
			await riscar([-0.95, -0.5, 0.0, 0.5, 0.95, 0.5, 0.0, -0.5, -0.95].map(func(u): return p.ponto_da_unha(k, u, 0.16)), 7)
		"alongar" when int(p.opcoes["tecnica"]) == 1:
			await mover(p.ponto_da_unha(k, 0.0, 0.7), 5)
			robo.botao(true)
			await robo.q(3)
			robo.botao(false)
			await robo.espera(0.4)
		"alongar":
			await riscar([p.ponto_da_unha(k, 0.0, 0.85), p.na_tela(p._mao_dele.nos[k].global_transform * (p.pedido["alvo"][k] as UnhaViva).lugar(0.0, 1.06)), p.na_tela(p._mao_dele.nos[k].global_transform * (p.pedido["alvo"][k] as UnhaViva).lugar(0.0, 1.06))], 24)
			await robo.espera(0.4)
		"lixar":
			var pts := []
			for v in 12:
				pts.append(p.ponto_da_unha(k, 0.95 if v % 2 == 0 else -0.95, 0.98))
			await riscar(pts, 5)
		"enfeite", "sem_enfeite":
			await mover(p.ponto_da_unha(k, 0.0, 0.52), 5)
			robo.botao(true)
			await robo.q(3)
			robo.botao(false)
	await robo.q(2)


func zigue(k: int, de: float, ate: float, n: int) -> Array:
	var r := []
	for v in n:
		var t := lerpf(de, ate, v / (n - 1.0))
		for u in ([-0.9, 0.0, 0.9] if v % 2 == 0 else [0.9, 0.0, -0.9]):
			r.append(p.ponto_da_unha(k, u, t))
	return r


## O serviço inteiro. true = chegou ao "tudo certo".
func atender() -> bool:
	var t0 := Engine.get_process_frames()
	await robo.espera(0.6)
	while vivo():
		var f := await passo()
		if f.is_empty():
			break
		if OS.has_environment("ROBO_FALA"):
			print("    unha %d: %s" % [p.atual, f["passo"]])
		if Engine.get_process_frames() - t0 > limite * 60.0:
			print("  robô das unhas parou em ", f, " ", PedidoUnhas.notas(p.unhas, p.manchas, p.pedido))
			return false
	return vivo()


## Aperta Pronto e espera o palco fechar.
func entregar() -> void:
	await clicar(p._bt_pronto)
	if vivo():
		await robo.q(4)
		if vivo():  # o freguês reclamou: entrega assim mesmo
			await clicar(p._bt_pronto)
	while is_instance_valid(p) and not p.is_queued_for_deletion():
		await robo.q()
	await robo.q(3)
