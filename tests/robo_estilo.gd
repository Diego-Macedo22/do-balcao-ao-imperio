class_name RoboEstilo
extends RefCounted
## Atende no PalcoEstilo com o mouse de verdade: monta na cabeça o melhor conjunto que o acervo permite e clica aba, peça e tom.

var robo: RoboOficina
var p: PalcoEstilo


func _init(r: RoboOficina, palco: PalcoEstilo) -> void:
	robo = r
	p = palco


func vivo() -> bool:
	return is_instance_valid(p) and not p.terminou and p._vp != null


func clicar(b: Control) -> void:
	robo._mover_ja(b.get_global_rect().get_center())
	await robo.q()
	robo.botao(true)
	await robo.q(2)
	robo.botao(false)
	await robo.q(2)


func atender() -> void:
	await robo.q(3)
	var quero := Estilo.montar(p.pedido, p.pedido["tipo"])
	for l: String in PalcoEstilo.ORDEM:
		if not vivo() or not quero.has(l):
			continue
		await clicar(p._abas[l])
		await robo.q(2)
		var b := p._grade.get_node_or_null("Peca_" + str(quero[l]["id"])) as Control
		if b == null:
			robo.falhou = "peça " + str(quero[l]["id"])
			continue
		p._rolo.ensure_control_visible(b)
		await robo.q(3)
		await clicar(b)
		if int(quero[l]["tom"]) > 0:
			await clicar(p._tons.get_node("Tom_%d" % int(quero[l]["tom"])))


func entregar() -> void:
	for k in 2:
		if vivo():
			await clicar(p._bt_pronto)
			await robo.q(4)
	await robo.espera(6.0)
