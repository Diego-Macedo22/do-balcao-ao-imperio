extends Node
## Vídeo curto do jogo rodando de verdade, com o jogador "pilotado" por roteiro:
## clientes entram, o jogador anota, frita, monta, entrega e cobra.
## Gravar (Movie Maker do Godot):
## godot --rendering-method gl_compatibility --write-movie <saida.avi> --fixed-fps 30 res://tests/video.tscn

var loja: Loja
var j: Jogador


func _ready() -> void:
	Jogo.caminho_save = "user://save_video.json"
	Jogo.novo_jogo("mina")
	Jogo.controles_toque = 0
	loja = Loja.new()
	add_child(loja)
	j = loja.jogador
	await _esperar(0.1)
	_pos(Vector3(-1.2, 0.05, -0.9), PI + 0.25, -0.08)
	await _esperar(0.8)
	loja.abrir_loja()
	loja._proximo_cliente = 0.6
	var c: Cliente = null
	var tempo := 0.0
	while c == null and tempo < 20.0:
		if loja.clientes.size() == 1 and loja._proximo_cliente > 2.5:
			loja._proximo_cliente = 2.5  # segundo cliente logo atrás, pra formar fila
		c = loja.cliente_aguardando_anotacao()
		await _esperar(0.1)
		tempo += 0.1
	if c == null:
		get_tree().quit()
		return
	# anota
	await _ir(Vector3(-3.0, 0.05, -0.9), PI, -0.12, 0.9)
	await _esperar(1.6)
	c.interagir(j)
	await _esperar(1.0)
	# chapa
	await _ir(Vector3(-2.5, 0.05, -1.05), 0.0, -0.55, 1.0)
	var ch := loja.chapa
	var ingredientes: Array = c.pedido.esperado(Dados.ramo(Jogo.ramo))
	if ingredientes.has("carne"):
		ch.colocar_carne()
		await _esperar(1.2)
		ch.tempo_carne = 6.0
	for ing in ingredientes:
		if ing == "carne":
			ch.tirar_carne()
		else:
			ch.adicionar(ing)
		await _esperar(0.45)
	loja.abrir_montagem(ch)
	await _esperar(1.6)
	j.segurar(ch.embrulhar())
	loja.fechar_tela()
	# entrega
	await _ir(Vector3(-3.0, 0.05, -0.9), PI, -0.12, 1.0)
	c.interagir(j)
	await _esperar(2.2)
	# caixa
	await _ir(Vector3(0.3, 0.05, -1.0), PI + 0.42, -0.1, 1.1)
	tempo = 0.0
	while loja.cliente_no_caixa() != c and tempo < 6.0:
		await _esperar(0.1)
		tempo += 0.1
	await _esperar(0.4)
	loja.caixa.interagir(j)
	await _esperar(2.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _pos(p: Vector3, yaw: float, pitch: float) -> void:
	j.global_position = p
	j.rotation.y = yaw
	j._pitch = pitch
	j.camera.rotation.x = pitch


func _ir(p: Vector3, yaw: float, pitch: float, dur: float) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(j, "global_position", p, dur)
	tw.tween_property(j, "rotation:y", _perto(j.rotation.y, yaw), dur)
	tw.tween_property(j.camera, "rotation:x", pitch, dur)
	await tw.finished
	j._pitch = pitch


## Ângulo equivalente a `alvo` mais perto de `atual` (gira pelo caminho curto).
func _perto(atual: float, alvo: float) -> float:
	return atual + wrapf(alvo - atual, -PI, PI)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout
