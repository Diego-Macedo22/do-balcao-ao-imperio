extends Node


func _ready() -> void:
	seed(41)
	Jogo.caminho_save = "user://teste_entrada_%d.json" % OS.get_process_id()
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
	Jogo.controles_toque = -1
	var loja := Negocio.nova_loja()
	add_child(loja)
	await get_tree().process_frame
	for toque in [true, false]:
		loja.abrir_pausa()
		var pausa := loja._tela_aberta as TelaPausa
		pausa._bt_toque.pressed.emit()
		loja.fechar_tela()
		var dica := Dados.t("prof_andar_toque" if toque else "prof_andar")
		if loja.hud._toque.visible != toque or loja.tutorial._texto.text != dica:
			push_error("FALHOU troca na pausa")
			get_tree().quit(1)
			return
	print("INICIO pausa 2/2")
	get_tree().quit()
