extends "res://tests/caso.gd"
## Queima de fogos: quando tem, quando começa, que não passa do teto de desenhos e que para sozinha.
## godot --headless --fixed-fps 60 res://tests/teste_fogos.tscn


func provas() -> Array:
	return [_quando, _desenho, _show]


func _quando() -> void:
	checar(QueimaFogos.hoje({"year": 2026, "month": 12, "day": 31}, 3) == 2027, "31/12: chega o ano novo")
	checar(QueimaFogos.hoje({"year": 2027, "month": 1, "day": 1}, 3) == 2027, "1/1: ainda é festa")
	checar(QueimaFogos.hoje({"year": 2027, "month": 5, "day": 9}, 15) == 0, "dia 15 do jogo: noite de festa")
	checar(QueimaFogos.hoje({"year": 2027, "month": 5, "day": 9}, 14) == -1 and QueimaFogos.hoje({"year": 2027, "month": 5, "day": 9}, 0) == -1, "nos outros dias, nada")


func _desenho() -> void:
	for f in ["bola", "anel", "coracao", "estrela"]:
		var p := QueimaFogos.figura(f)
		checar(p.size() == QueimaFogos.FAISCAS and Array(p).all(func(v): return v.length() <= 1.3), "figura " + f)
	for k in 10:
		checar(QueimaFogos.letra(str(k)).size() >= 9, "algarismo %d" % k)


func _show() -> void:
	Jogo.novo_jogo("mina", false)
	Jogo.dia = QueimaFogos.CADA
	Jogo.tutorial_feito = true
	var l: Loja = await nova_loja()
	var f := l.find_child("QueimaFogos", true, false) as QueimaFogos
	checar(f != null, "a loja tem a festa")
	l.set_process(false)
	l.tempo_dia = 0.0
	for k in 150:
		await get_tree().process_frame
	checar(not f.is_processing(), "de dia, nada")
	l.tempo_dia = Ritmo.duracao_dia() * 0.95
	var acesas := 0
	var pico := 0
	for k in 1500:
		await get_tree().process_frame
		var n: int = f._bocas.filter(func(b): return b["no"].visible).size()
		acesas += int(n > 0)
		pico = maxi(pico, n)
	checar(acesas > 700 and pico <= QueimaFogos.BOCAS, "de noite, fogos (%d quadros, até %d desenhos)" % [acesas, pico])
	l.tempo_dia = 0.0
	for k in 600:
		await get_tree().process_frame
	checar(not f.is_processing() and f._bocas.all(func(b): return not b["no"].visible), "acabou a noite, parou tudo")
