class_name RoboCabelo
extends RefCounted
## Atende no PalcoCabelo com o mouse de verdade, seguindo o que falta (PedidoCabelo.falta): escolhe a ferramenta no botão, a opção,
## gira a cadeira até ver o lugar e passa a ferramenta. Serve pro teste e pras fotos.

var robo: RoboOficina
var p: PalcoCabelo
var passos: Array = []  # o que foi feito, na ordem
var limite := 150.0


func _init(r: RoboOficina, palco: PalcoCabelo) -> void:
	robo = r
	p = palco


func vivo() -> bool:
	return is_instance_valid(p) and not p.terminou and p._fios != null


func clicar(b: Control) -> void:
	await mover(b.get_global_rect().get_center(), 4)
	robo.botao(true)
	await robo.q(2)
	robo.botao(false)
	await robo.q(2)


func mover(a: Vector2, n := 6) -> void:
	var de := robo._pos
	for k in n:
		robo._mover_ja(de.lerp(a, (k + 1.0) / n))
		await robo.q()


## O que fazer agora, feito uma vez. `ate` para no meio (fotos).
func passo() -> Dictionary:
	var f := PedidoCabelo.falta(p.cabelo, p.pedido)
	if f.is_empty():
		return f
	if passos.is_empty() or passos[-1] != f["passo"]:
		passos.append(f["passo"])
	if p.ferramenta != f["ferramenta"]:
		await clicar(p._botoes[f["ferramenta"]])
	if f["passo"] == "prender":
		await clicar(p._op_linha.get_node("Op_%d" % f["op"]))
		return f
	if p.opcoes.has(p.ferramenta) and int(p.opcoes[p.ferramenta]) != int(f["op"]):
		await clicar(p._op_linha.get_node("Op_%d" % f["op"]))
	if p.ferramenta == "spray" and (p.pedido["onde"] != "tudo") != p.fino:
		await clicar(p._op_linha.get_node("Bico"))
	await passar(f)
	return f


func passar(f: Dictionary) -> void:
	p._projetar()
	var vistos := PackedVector2Array()
	var fora := 0.0
	var n := 0
	for i: int in f["pontos"]:
		if p._ve[i] == 1:
			vistos.append(p._xy[i])
		else:
			fora += sin(TAU * (i % CabeloVivo.C) / CabeloVivo.C + p.giro)
			n += 1
	if OS.has_environment("ROBO_FALA"):
		print("    %s: %d pontos, %d à vista, giro %.2f" % [f["passo"], (f["pontos"] as PackedInt32Array).size(), vistos.size(), p.giro])
	if vistos.size() < mini(4, (f["pontos"] as PackedInt32Array).size()):
		await girar(-1.0 if fora > 0.0 else 1.0)
		return
	if f["passo"] == "cortar":  # a tesoura segue a linha, ponto a ponto
		var em_ordem := Array(vistos)
		em_ordem.sort_custom(func(a, b): return a.x < b.x)
		var antes_c := (f["pontos"] as PackedInt32Array).size()
		await mover(em_ordem[0], 2)
		robo.botao(true)
		for v: Vector2 in em_ordem:
			await mover(v, 3)
		robo.botao(false)
		await robo.q(3)
		var g := PedidoCabelo.falta(p.cabelo, p.pedido) if vivo() else {}
		if g.get("passo", "") == "cortar" and (g["pontos"] as PackedInt32Array).size() > antes_c * 0.93:
			await girar(1.0)
		return
	# varre o que dá pra ver, em faixas
	var r := p.raio_px()
	var de := Vector2.INF
	var ate := -Vector2.INF
	for v in vistos:
		de = de.min(v)
		ate = ate.max(v)
	var antes := (f["pontos"] as PackedInt32Array).size()
	var erro := Vector2(0, 44) if Jogo.usar_toque() else Vector2.ZERO
	var y := de.y
	var vai := true
	var baixou := false
	while y <= ate.y + 1.0 and vivo():
		var linha := PackedVector2Array()
		for v in vistos:
			if absf(v.y - y) <= r * 0.8:
				linha.append(v)
		if not linha.is_empty():
			var a := linha[0]
			var b := linha[0]
			for v in linha:
				a = v if v.x < a.x else a
				b = v if v.x > b.x else b
			await mover((a if vai else b) + erro, 2)
			if not baixou:
				robo.botao(true)
				await robo.q()
				baixou = true
				if p._rodando or not p._apertado:  # caiu fora do cabelo, ou num botão
					robo.botao(false)
					baixou = false
			var quadros := maxi(int(absf(b.x - a.x) / (r * {"tesoura": 0.22, "modelador": 0.10, "spray": 0.16, "xampu": 0.14}.get(p.ferramenta, 0.2))), 3)
			await mover((b if vai else a) + erro, quadros)
			vai = not vai
		y += r * 1.1
	if baixou:
		robo.botao(false)
	await robo.q(3)
	var depois := PedidoCabelo.falta(p.cabelo, p.pedido) if vivo() else {}
	if depois.get("passo", "") == f["passo"] and (depois["pontos"] as PackedInt32Array).size() > antes * 0.93:
		await girar(1.0)


func girar(lado: float) -> void:
	var b: Button = p._bt_dir if lado > 0.0 else p._bt_esq
	await mover(b.get_global_rect().get_center(), 3)
	robo.botao(true)
	if OS.has_environment("ROBO_FALA"):
		print("    gira, mouse sobre ", p.get_viewport().gui_get_hovered_control(), " pausa ", p.get_tree().paused, " bt ", b.get_global_rect())
	await robo.q(22)
	robo.botao(false)
	await robo.q(14)


## O serviço inteiro. true = o freguês saiu satisfeito (ou pelo menos saiu).
func atender() -> bool:
	var t0 := Engine.get_process_frames()
	await robo.espera(1.0)
	while vivo():
		var f := await passo()
		if f.is_empty():
			break
		if Engine.get_process_frames() - t0 > limite * 60.0:
			print("  robô do cabelo parou em ", f["passo"], " faltam ", (f["pontos"] as PackedInt32Array).size(), " de ", p.pedido["estilo"], " ", PedidoCabelo.notas(p.cabelo, p.pedido))
			var linhas := {}
			for i: int in f["pontos"]:
				linhas[i / CabeloVivo.C] = int(linhas.get(i / CabeloVivo.C, 0)) + 1
			print("    nas linhas ", linhas, " comp/alvo ", Array(f["pontos"]).slice(0, 8).map(func(i): return [i % CabeloVivo.C, snappedf(p.cabelo.comp[i % CabeloVivo.C], 0.01), snappedf((p.pedido["alvo"] as CabeloVivo).comp[i % CabeloVivo.C], 0.01)]), " giro %.2f, colunas %s" % [p.giro, Array(f["pontos"]).slice(0, 12).map(func(i): return i % CabeloVivo.C)])
			return false
	return vivo()
