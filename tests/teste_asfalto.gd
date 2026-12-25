extends Node
## O fliperama Asfalto Neon: regras da partida, recorde, prêmio do dia, Esc e a capa no computador.
## godot --headless res://tests/teste_asfalto.tscn

const P := 1.0 / 60.0

var _falhas := 0
var _total := 0
var _jogo: AsfaltoNeon


func _ready() -> void:
	Jogo.caminho_save = "user://save_teste_asfalto.json"
	Jogo.novo_jogo("mina")
	_jogo = AsfaltoNeon.new()
	_jogo.piloto_teste = true
	_jogo.size = Vector2(1300, 650)
	add_child(_jogo)
	await get_tree().process_frame
	_regras()
	_partidas()
	await _esc_e_capa()
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if not certo:
		_falhas += 1
	print("  ok  " if certo else "  FALHOU  ", nome)


func _correr(s: float, entrada := Vector3.ZERO) -> void:
	for i in roundi(s / P):
		_jogo.andar(entrada, P)


func _largar(semente := 1) -> void:
	_jogo.recomecar()
	_jogo._rng.seed = semente
	_correr(3.1)


func _regras() -> void:
	print("Regras")
	var j := _jogo
	j.recomecar()
	_correr(1.0)
	checar(j.estado == "contagem" and j.andou == 0.0, "conta 3, 2, 1 antes de largar")
	_correr(2.1)
	checar(j.estado == "correndo", "largou")
	j._proximo = 1e9
	_correr(5.0)
	checar(j.velocidade > AsfaltoNeon.VEL_MAX * 0.95, "acelera sozinho até a máxima (%.0f km/h)" % (j.velocidade * 3.6))
	j.nitro = 1.0
	_correr(1.0, Vector3(0, 0, 1))
	checar(j.velocidade > AsfaltoNeon.VEL_MAX * 1.2 and j.nitro < 0.75, "nitro corre mais e gasta")
	_correr(1.0, Vector3(0, 1, 0))
	checar(j.velocidade < 45.0, "puxar pra trás freia")
	j.x = 0.0
	_correr(1.2, Vector3(1, 0, 0))
	checar(j.x > AsfaltoNeon.LARGURA, "virar vai até a beira")
	_correr(1.5, Vector3(0.5, 0, 0))
	checar(j.velocidade < 32.0, "fora da pista anda devagar (%.0f)" % j.velocidade)
	# raspando dá combo; longe não; em cima bate
	for caso in [[2.2, 1, "raspar num rival dá combo e nitro"], [4.5, 0, "passar longe não dá combo"]]:
		_largar()
		j._proximo = 1e9
		j.velocidade = 60.0
		j.nitro = 0.2
		j.carros = [{"z": 6.0, "x": caso[0], "alvo": caso[0], "tipo": 0, "contou": false}]
		_correr(0.8)
		checar(j.combo == caso[1] and (j.nitro > 0.33) == (caso[1] == 1), caso[2])
	j.combo = 3
	j.velocidade = 60.0
	j.x = 0.0
	j.carros = [{"z": 8.0, "x": 0.3, "alvo": 0.3, "tipo": 0, "contou": false}]
	_correr(0.5)
	checar(j.combo == 0 and j.velocidade < 40.0, "bater zera o combo e tira velocidade")
	# polícia: parado é preso, de nitro escapa
	_largar()
	j._proximo = 1e9
	j._calor = 1.0
	_correr(0.1)
	checar(not j.policia.is_empty(), "correr demais chama a polícia")
	_correr(14.0, Vector3(0, 1, 0))
	checar(j.estado == "fim" and j.presos, "devagar, a polícia prende")


func _partidas() -> void:
	print("Partidas inteiras")
	Jogo.contadores.erase("asfalto_recorde")
	Jogo.contadores.erase("asfalto_dia")
	var j := _jogo
	var xp0 := Jogo.xp
	var fins := []
	j.acabou.connect(func(r): fins.append(r))
	for semente in 4:
		_largar(semente + 5)
		var t := 0.0
		while j.estado == "correndo" and t < 200.0:
			_jogo.andar(_bot(), P)
			t += P
		checar(j.estado == "fim" and t <= AsfaltoNeon.TEMPO + 1.0, "partida %d: %.0f s, %d pontos, combo %d%s" % [semente + 1, t, int(j.pontos), j.melhor_combo, ", preso" if j.presos else ""])
	var melhor := 0
	for f in fins:
		melhor = maxi(melhor, f["pontos"])
	checar(int(Jogo.contadores["asfalto_recorde"]) == melhor and melhor > 1000, "o recorde é a melhor delas (%d)" % melhor)
	checar(Jogo.xp - xp0 == 15 and fins[0]["xp"] == 15 and fins[1]["xp"] == 0, "15 de XP uma vez por dia")
	Jogo.dia += 1
	_largar(9)
	while j.estado == "correndo":
		_jogo.andar(_bot(), P)
	checar(Jogo.xp - xp0 == 30, "no outro dia vale de novo")


## Dirige pro lado livre e solta o nitro quando enche.
func _bot() -> Vector3:
	var melhor := 0.0
	var livre := -1.0
	for faixa in [-3.9, 0.0, 3.9]:
		var folga := 90.0
		for c in _jogo.carros:
			if c["z"] > -4.0 and absf(c["x"] - faixa) < 2.0:
				folga = minf(folga, c["z"])
		folga -= absf(faixa - _jogo.x) * 1.5
		if folga > livre:
			livre = folga
			melhor = faixa
	return Vector3(clampf((melhor - _jogo.x) * 0.8, -1.0, 1.0), 0.0, 1.0 if _jogo.nitro > 0.6 or (_jogo._usando and _jogo.nitro > 0.05) else 0.0)


func _tecla(k: Key) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = apertada
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _esc_e_capa() -> void:
	print("No computador")
	_jogo.free()
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.4).timeout
	loja.abrir_computador()
	await get_tree().create_timer(0.4).timeout
	var tela: TelaComputador = loja._tela_aberta
	var area := VBoxContainer.new()
	area.size = Vector2(1300, 650)
	tela.add_child(area)
	AppJogos.montar(tela, area)
	await get_tree().process_frame
	checar(area.find_child("BotaoJogar", true, false) != null and area.find_children("*", "AudioStreamPlayer", true, false).is_empty(), "a capa abre com o Jogar e sem nada tocando")
	(area.find_child("BotaoJogar", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var j := area.find_child("AsfaltoNeon", true, false) as AsfaltoNeon
	checar(j != null and j.estado == "contagem", "Jogar troca a capa pelo jogo")
	await _tecla(KEY_ESCAPE)
	checar(j.estado == "pausa" and loja._tela_aberta == tela, "Esc pausa e não fecha o computador")
	var t := j.tempo
	await get_tree().create_timer(0.3).timeout
	checar(is_equal_approx(j.tempo, t), "pausado, o relógio para")
	await _tecla(KEY_ESCAPE)
	checar(j.estado == "contagem", "Esc de novo volta com contagem")
	j.sair()
	await get_tree().process_frame
	await get_tree().process_frame
	checar(area.find_child("AsfaltoNeon", true, false) == null and area.find_child("BotaoJogar", true, false) != null, "sair volta pra capa e o jogo some da árvore")
	loja.queue_free()
	await get_tree().create_timer(0.1).timeout
