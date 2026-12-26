class_name RoboPizza
extends RoboOficina
## Faz uma pizza inteira com o mouse de verdade: pega nos potes, abre a massa, espalha, corta e leva pro suporte.


func no_palco() -> bool:
	return is_instance_valid(tela) and tela.palco != null and is_instance_valid(tela.palco)


## Vai com o mouse até um ponto da tela.
func ir_tela(p: Vector2, passos := 8) -> void:
	var de := _pos
	var n := maxi(int(passos / ritmo), 1)
	for k in n:
		_mover_ja(de.lerp(p, smoothstep(0.0, 1.0, (k + 1.0) / n)))
		await q()


## Pega o ingrediente no pote e solta na pizza (joga o minijogo que abrir). false = a bancada não aceitou.
func por(ing: String) -> bool:
	var m: ModoBancada = tela.modo
	for p in m._potes:
		if p["ing"] == ing:
			await ir_tela(m._na_tela(p["base"] + Vector3(0, 0.03, 0)))
			botao(true)
			await q(2)
			await ir_tela(m._na_tela(BancadaPizza.LUGAR_PIZZA), 10)
			botao(false)
			await q(3)
			if m._segurando != "":  # clicar e clicar também vale
				botao(true)
				await q(2)
				botao(false)
				await q(3)
			break
	if not tela.bancada.tem(ing):
		falhou = "não entrou " + ing
		return false
	if no_palco():
		await espera(0.5)
		if tela.palco.mini is MiniAbrirMassa:
			await _massa()
		else:
			await _cobrir()
		await fim_do_palco()
	while tela.bancada.animando:
		await q()
	return falhou == ""


func fim_do_palco(maximo := 3.0) -> void:
	var t := 0.0
	while no_palco() and t < maximo:
		t += get_process_delta_time()
		await q()
	if no_palco():
		falhou = "não terminou: %s %d%%" % [tela.palco.mini.get_script().get_global_name(), int(tela.palco.mini.progresso() * 100)]
	await q(int(24 / ritmo))


func _massa() -> void:
	var c := BancadaPizza.LUGAR_PIZZA
	var r := MiniAbrirMassa.R * (1.0 if capricho >= 1.0 else 1.25)
	await ir(c + Vector3(r * 0.35, 0, 0))
	botao(true)
	for k in 40:
		if not vivo():
			break
		var a := k * TAU / 16.0
		await ir(c + Vector3(cos(a), 0, sin(a)) * r * minf(0.6 + k * 0.05, 1.0), 5)
	botao(false)


func _cobrir() -> void:
	var c := BancadaPizza.LUGAR_PIZZA
	await ir(c)
	botao(true)
	for volta in 3:
		for k in 56:
			if not vivo():
				break
			var a := k * TAU / 16.0 + volta
			await ir(c + Vector3(cos(a), 0, sin(a)) * MiniCobrir.RAIO * 0.97 * sqrt((k + 1) / 56.0), 2)
	botao(false)


func cortar(n: int) -> void:
	tela._on_cortar()
	await espera(0.6)
	var c := BancadaPizza.LUGAR_PIZZA
	for r in CortePizza.iguais(n, 0.2):
		await arrastar(c + Vector3(r[0], 0, r[1]) * MiniCortePizza.R * 1.1, c + Vector3(r[2], 0, r[3]) * MiniCortePizza.R * 1.1, 10)
		await espera(0.2)
		while no_palco() and tela.palco.mini._ocupado:
			await q()
		await espera(0.15 / ritmo)
	tela.palco.mini.confirmar()
	await fim_do_palco(5.0)


func servir() -> void:
	tela._on_servir()
	await espera(0.6)
	var c := BancadaPizza.LUGAR_PIZZA
	await ir(c + Vector3(0, 0, 0.36))
	botao(true)
	await ir(c + Vector3(0, 0, -0.08), 16)
	await q(int(10 / ritmo))
	var mini: MiniServirPizza = tela.palco.mini
	if mini._fase != 1:
		falhou = "a pá não encaixou"
	# leva devagar: a pizza vai junto, com o dedo no mesmo lugar da pá
	var passo := BancadaPizza.LUGAR_SUPORTE - mini._pos
	var de := mini.ponta
	for k in 5:
		if not vivo():
			break
		await ir(de + passo * (k + 1) / 5.0, 9)
	await q(int(26 / ritmo))
	botao(false)
	var t := 0.0
	while is_instance_valid(tela) and tela.palco != null and t < 3.0:
		t += get_process_delta_time()
		await q()
