extends "res://tests/prints_mundo_vivo.gd"
## Fotos do mapa: o minimapa e o guia na rua, o mapa grande e a moto parada.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_mapa.tscn -- pasta parte[,parte] [ramo] [toque]


func _rua() -> void:
	await olhar(Vector3(3, 0, l.retangulo_lote().end.y + 3), Vector3(30, 0.8, l.retangulo_lote().end.y + 9))
	await foto("rua")


func _bilhete() -> void:
	CmdCasa.bilhete(l)
	await quadros(30)
	await foto("bilhete")
	l.casas._ler_bilhete(l.jogador)
	var pts: PackedVector2Array = l.guia.rota["pts"]
	for m: float in [2.0, 45.0, RuasCidade.comprimento(pts) - 26.0]:
		await olhar(MapaCidade.para_o_mundo(RuasCidade.ponto_a(pts, m), l), MapaCidade.para_o_mundo(RuasCidade.ponto_a(pts, m + 14.0), l, 0.4))
		await quadros(60)
		await foto("rota_%d" % roundi(m))


func _moto() -> void:
	CmdCasa.bilhete(l)
	l.casas._ler_bilhete(l.jogador)
	await olhar(l.moto.global_position + Vector3(2.6, 0, 1.6), l.moto.global_position + Vector3(0, 0.6, 0))
	await foto("moto_parada")
	l.moto.subir(l.jogador)
	await quadros(100)
	var pts: PackedVector2Array = l.guia.rota["pts"]
	for k in 260:
		var d := MapaCidade.para_o_mundo(RuasCidade.ponto_a(l.guia.adiante(), 7.0), l) - l.moto.global_position
		l.jogador.mover_toque = Vector2(clampf(-angle_difference(l.jogador.rotation.y, atan2(-d.x, -d.z)) * 2.4, -1, 1), -0.8 if l.moto.kmh() < 25.0 else 0.0)
		await get_tree().physics_frame
	await foto("moto_andando")
	l.jogador.mover_toque = Vector2.ZERO
	await quadros(120)
	l.moto.descer()
	await quadros(100)
	await foto("moto_desceu")


func _mapa() -> void:
	await olhar(Vector3(3, 0, l.retangulo_lote().end.y + 3), Vector3(30, 0.8, l.retangulo_lote().end.y + 9))
	var t := TelaMapa.abrir(l)
	RenderingServer.render_loop_enabled = true
	await quadros(30)
	await foto("mapa_aberto")
	t.vista.ver_tudo()
	await quadros(5)
	await foto("mapa_tudo")
	t.vista.marcar(LugaresMapa.achar("poi:shopping_1", l))
	t.vista.ir_para(MapaCidade.para_o_mapa(t.vista.marcado["pos"], l), 2.4, false)
	t._alternar_legenda()
	await quadros(5)
	await foto("mapa_perto")
	l.fechar_tela()


func _mapa_rota() -> void:
	Casa.estado().merge({"bilhete": true}, true)
	l.guia.definir("casa:kitnet")
	await olhar(Vector3(3, 0, l.retangulo_lote().end.y + 3), Vector3(30, 0.8, l.retangulo_lote().end.y + 9))
	var t := TelaMapa.abrir(l)
	RenderingServer.render_loop_enabled = true
	await quadros(30)
	await foto("mapa_rota")
	t.filtrar("imoveis")
	await quadros(5)
	await foto("mapa_imoveis")
	l.fechar_tela()


## Dentro da loja sem destino: o guia não pode aparecer.
func _dentro() -> void:
	await olhar(Vector3(0, 0, 4.5), Vector3(0, 1.4, -2))
	await foto("dentro")
