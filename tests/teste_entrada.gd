extends Node


func _ready() -> void:
	seed(41)
	Jogo.caminho_save = "user://teste_inicio.json"
	Jogo.novo_jogo("mina")
	for preferencia in [-1, 0, 1]:
		Jogo.controles_toque = preferencia
		var salvo := Jogo.para_dict()
		if preferencia == -1:
			salvo.erase("controles_toque")
		Jogo.de_dict(salvo)
		for automatico in [true, false]:
			Jogo._toque_automatico = automatico
			if Jogo.usar_toque() != (automatico if preferencia == -1 else preferencia == 1):
				push_error("FALHOU preferência %s, automático %s" % [preferencia, automatico])
				get_tree().quit(1)
				return
	print("INICIO controles 6/6")
	get_tree().quit()
