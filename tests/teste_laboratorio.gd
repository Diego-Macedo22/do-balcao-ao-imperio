extends Node
## Demo & Testes: o save da carreira nunca muda, comando nenhum roda fora do laboratório e cada comando do Mod Menu funciona.
## godot --headless --path . res://tests/teste_laboratorio.tscn

var ok := 0
var falhas := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _loja() -> Loja:
	for f in get_children():
		if f is Loja and not f.is_queued_for_deletion():
			return f
	return null


## A viagem e a recarga trocam a loja com a tela de carregamento no meio.
func _espera_loja(velha: Loja) -> Loja:
	var limite := Time.get_ticks_msec() + 60000  # a loja carrega noutra thread: conta o relógio, não os quadros
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		var l := _loja()
		if l != null and l != velha and l.pronta and not is_instance_valid(Viagem._indo):
			await quadros(3)
			return l
	return null


func _ready() -> void:
	var carreira := "user://teste_lab_carreira_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://teste_lab_%d.json" % OS.get_process_id()
	Dados.config["cidade"] = {"ligada": OS.get_cmdline_user_args().has("cidade"), "perto": 170.0}
	Jogo.caminho_save = carreira
	Jogo.novo_jogo("mina")
	Jogo.dinheiro = 321.0
	Jogo.salvar()
	var antes := FileAccess.get_file_as_string(carreira)
	# --- fora do laboratório nada roda
	var l := Negocio.nova_loja()
	add_child(l)
	checar(Laboratorio.comandos(l).is_empty() and l.hud.get_node_or_null("BotaoMods") == null, "na carreira não existe comando nem botão")
	var rodou := [false]
	checar(not Laboratorio.executar(l, {"id": "x", "acao": func(): rodou[0] = true}) and not rodou[0], "executar recusa fora do laboratório")
	Jogo.demo = true
	checar(not Laboratorio.executar(l, {"id": "x", "acao": func(): rodou[0] = true}) and not rodou[0], "nem com a marca de demo ligada na mão")
	Jogo.demo = false
	remove_child(l)
	l.free()
	# --- cada ramo abre, e todo comando roda
	var so := OS.get_cmdline_user_args()  # `-- quiosque`: só esse ramo
	for ramo: String in Negocio.todos(true):
		if not so.is_empty() and not so.has(ramo):
			continue
		Laboratorio.comecar(ramo)
		checar(Laboratorio.ativo() and Jogo.ramo == ramo, "entra em " + ramo)
		l = Negocio.nova_loja()
		add_child(l)
		await quadros(4)
		checar(l.hud.get_node_or_null("BotaoMods") != null, "botão do Mod Menu na tela (%s)" % ramo)
		if l.tem_tela_aberta():  # o recado do dia, quando há evento
			l.fechar_tela()
			await quadros(2)
		TelaMods.abrir(l)
		await quadros(2)
		checar(l._tela_aberta is TelaMods, "o Mod Menu abre (%s)" % (l._tela_aberta.get_script().resource_path if l._tela_aberta != null else "nada"))
		var tela := l._tela_aberta as TelaMods
		for c: Array in Laboratorio.CATEGORIAS:
			checar(not Laboratorio.comandos(l).filter(func(x): return x["cat"] == c[0]).is_empty(), "%s: categoria %s tem comando" % [ramo, c[0]])
		checar(tela.achados("dinheiro").size() + tela.achados("economia").size() > 0 and not tela.achados("servico zzz").size() > 0, "a busca acha pelo nome e pela categoria")
		l.fechar_tela()
		for c: Dictionary in Laboratorio.comandos(l):
			checar(Dados.t(c["nome"]) != c["nome"], "comando com texto: " + str(c["id"]))
			if c["id"] in ["personagem", "tamanho", "ramo", "servico", "minijogo", "prov_pedido"]:
				continue
			var lista: Array = [[c["id"], "", c["acao"]]] if c.has("acao") else c["opcoes"].call()
			if c["id"] == "ir" and not bool(Dados.config["cidade"]["ligada"]):
				continue  # ir a um lugar só existe com a cidade ligada (rodar com `-- cidade`)
			checar(not lista.is_empty(), "%s tem opções" % c["id"])
			if lista.is_empty():
				continue
			checar(Laboratorio.executar(l, {"id": c["id"], "acao": lista[0][2]}), "%s: %s" % [ramo, c["id"]])
			await quadros(2)
			if l.modo_obra != null:
				l.modo_obra.fechar()
				await quadros(2)
			if l.tem_tela_aberta():
				l.fechar_tela()
		# de uma loja pra outra sem sair do laboratório
		var outro: String = Negocio.todos(true)[(Negocio.todos(true).find(ramo) + 1) % Negocio.todos(true).size()]

		if Jogo.fase in ["fechando", "balanco"]:
			Jogo.mudar_fase("fechada")
		if is_instance_valid(l.fiscal):
			l.fiscal.queue_free()
			l.fiscal = null
		Laboratorio.ir_pro_ramo(l, outro)
		var nova := await _espera_loja(l)
		checar(nova != null and Jogo.ramo == outro, "de %s vai pra %s" % [ramo, outro])
		if nova != null:
			remove_child(nova)
			nova.free()
		elif is_instance_valid(l):
			l.free()
	checar(FileAccess.get_file_as_string(carreira) == antes, "o save da carreira continua igualzinho")
	Laboratorio.sair()
	checar(Jogo.caminho_save == carreira and Jogo.carregar() and Jogo.dinheiro == 321.0 and not Jogo.demo, "voltando, a carreira está de pé")
	# --- a trava do arquivo
	Jogo.demo = true
	Jogo.caminho_save = Jogo.CARREIRA
	var tinha := FileAccess.get_file_as_string(Jogo.CARREIRA) if FileAccess.file_exists(Jogo.CARREIRA) else ""
	Jogo.salvar()
	checar((FileAccess.get_file_as_string(Jogo.CARREIRA) if FileAccess.file_exists(Jogo.CARREIRA) else "") == tinha, "partida de testes não grava em save.json")
	for a in [carreira, Laboratorio.save]:
		DirAccess.remove_absolute(a)
	print("%d/%d checagens do laboratório passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)
