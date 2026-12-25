extends Node
## O que deixa o jogo liso não pode deixar o jogo errado: contas guardadas que refazem quando algo muda, malhas feitas em outro
## fio iguais às de antes, modelos lidos com antecedência. Rodar: godot --headless res://tests/teste_ritmo.tscn

var _total := 0
var _falhas := 0
var loja: Loja


func _ready() -> void:
	Jogo.caminho_save = "user://teste_ritmo_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false}
	for t: Callable in [_receitas, _animar, _postos, _aquecedor, _malha_em_outro_fio, _prateleira, _organizar]:
		print(t.get_method())
		await t.call()
		if is_instance_valid(loja):
			loja.free()
		await get_tree().process_frame
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(ok: bool, nome: String) -> void:
	_total += 1
	if ok:
		print("  ok  ", nome)
	else:
		_falhas += 1
		printerr("  FALHOU  ", nome)


func _abrir() -> void:
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 50000.0
	Jogo.nivel = 8
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.1).timeout


func _abrir_esportes() -> void:
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.tutorial_feito = true
	Jogo.nivel = 12
	Jogo.dinheiro = 50000.0
	var lote: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[lote] = {"dia": 1, "preco": 1000.0, "obra": {"porte": "esp_avenida", "comecou": 1, "pronto": 1}}
	Imperio.inaugurar(lote)
	Jogo.mercadoria["verba_inicial"] = 9000.0
	Imperio.trocar(lote)
	loja = Negocio.nova_loja()
	add_child(loja)
	await get_tree().create_timer(0.1).timeout


func _receitas() -> void:
	await _abrir()
	var conta := func(): return Dados.ramo(Jogo.ramo)["cardapio"].keys().filter(func(r):
		return Dados.ramo(Jogo.ramo)["cardapio"][r].get("ingredientes", []).all(func(i): return i in Jogo._contar_em_uso()))
	checar(Jogo.receitas_disponiveis() == conta.call(), "receitas possíveis iguais às da conta sem atalho")
	var antes := Jogo.receitas_disponiveis().size()
	for ing in Dados.ramo(Jogo.ramo)["ingredientes"]:
		if not Jogo.liberados.has(ing):
			Jogo.liberados.append(ing)
	checar(Jogo.receitas_disponiveis() == conta.call() and Jogo.receitas_disponiveis().size() > antes, "liberou ingrediente: a lista cresce na hora")
	Jogo.ingredientes_em_uso().clear()
	checar(Jogo.receitas_disponiveis() == conta.call(), "quem mexe na lista recebida não estraga a guardada")
	Jogo.liberados = Jogo.liberados.slice(0, 3)
	checar(Jogo.receitas_disponiveis() == conta.call(), "e encolhe também")


func _animar() -> void:
	var c := Visuais.modelo("personagem", "cliente_normal", "", Vector3(0.6, 1.6, 0.6))
	add_child(c)
	var ap := c.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	Visuais.animar(c, "andando")
	var andando := ap.current_animation
	Visuais.animar(c, "andando")
	Visuais.animar(c, "parado")
	checar(ap.current_animation != andando and ap.is_playing(), "de andando pra parado")
	Visuais.animar(c, "andando")
	checar(ap.current_animation == andando, "e de volta")
	ap.stop()
	Visuais.animar(c, "andando")
	checar(ap.is_playing(), "animação que parou volta a tocar")
	c.free()


func _postos() -> void:
	await _abrir()

	var chapas := PostosTrabalho.com_papel(loja, "chapa").size()
	var o: ObjetoLoja = PostosTrabalho.com_papel(loja, "chapa")[0]
	loja.pecas.erase(o)
	checar(PostosTrabalho.com_papel(loja, "chapa").size() == chapas - 1 and not PostosTrabalho.com_papel(loja, "chapa").has(o), "chapa que saiu da loja sai da lista")
	loja.pecas.append(o)
	checar(PostosTrabalho.com_papel(loja, "chapa").size() == chapas, "e volta com ela")


func _aquecedor() -> void:
	await _abrir()
	var a := Aquecedor.new().iniciar(loja)
	var n := a.fila.size()
	add_child(a)
	var nos := get_tree().get_node_count()
	var ate := Time.get_ticks_msec() + 30000
	while is_instance_valid(a) and Time.get_ticks_msec() < ate:
		a._process(1.0)
		await get_tree().process_frame
	await get_tree().process_frame
	checar(n > 60 and not is_instance_valid(a), "leu os %d pedaços e saiu de cena" % n)
	checar(Aquecedor.modelos_de_cliente().all(func(id): return Visuais.tem_cena(Visuais.caminho("personagem", id))), "todo modelo de cliente está na memória")
	checar(get_tree().get_node_count() < nos, "não deixou nada pra trás")


func _malha_em_outro_fio() -> void:
	await _abrir_esportes()
	var iguais := 0
	var vistos := 0
	for x: Expositor in loja.moveis_de_expor():
		var pecas := x._pecas()
		if pecas.is_empty():
			continue
		vistos += 1
		var temp := Node3D.new()
		for p in pecas:
			var mi := MeshInstance3D.new()
			mi.mesh = p[0]
			mi.transform = p[1]
			temp.add_child(mi)
		var era: ArrayMesh = Visuais._mesclar(temp)["mesh"]
		temp.free()
		var j := JuntaMalhas.new().comecar(pecas)
		while not j.pronta():
			await get_tree().process_frame
		var e := j.pegar()
		var ok := era.get_surface_count() == e.get_surface_count() and era.get_aabb().is_equal_approx(e.get_aabb())
		for s in mini(era.get_surface_count(), e.get_surface_count()):
			ok = ok and era.surface_get_array_len(s) == e.surface_get_array_len(s) and era.surface_get_array_index_len(s) == e.surface_get_array_index_len(s) \
				and era.surface_get_material(s) == e.surface_get_material(s)
		iguais += int(ok)
	checar(vistos > 5 and iguais == vistos, "%d móveis: a malha feita em outro fio é igual à de sempre" % vistos)


func _prateleira() -> void:
	await _abrir_esportes()
	var x: Expositor = loja.moveis_de_expor().filter(func(o): return o.id_peca == "arara" and o._produtos.mesh != null)[0]
	var antes: int = x._produtos.mesh.surface_get_array_len(0)
	for v: Dictionary in Mercadoria.vagas(x.entrada()):
		if v.has("p") and Mercadoria.na_vaga(v) > 0:
			v["n"][(v["n"] as Dictionary).keys()[0]] -= 1  # vendeu uma
			break
	x.conferir_logo()
	await _esperar(func(): return x._produtos.mesh.surface_get_array_len(0) < antes)
	checar(x._produtos.mesh.surface_get_array_len(0) < antes, "vendeu uma peça: ela some da arara")
	for i in Mercadoria.n_vagas(x.entrada()):
		Mercadoria.esvaziar_vaga(x.entrada(), i)
	x.conferir_logo()
	await _esperar(func(): return x._produtos.mesh == null)
	checar(x._produtos.mesh == null, "arara vazia não mostra nada")
	Mercadoria.organizar()
	x.conferir_logo()
	x._process(0.01)
	x._process(0.01)
	loja.pecas.erase(x)
	x.free()  # vendido no meio da conta
	await get_tree().process_frame
	checar(true, "móvel que sai da loja no meio da conta não derruba nada")


func _esperar(pronto: Callable) -> void:
	for i in 60:
		if pronto.call():
			return
		await get_tree().create_timer(0.05).timeout


func _organizar() -> void:
	await _abrir_esportes()
	var x: Expositor = loja.moveis_de_expor().filter(func(o): return o.id_peca == "arara")[0]
	(Mercadoria.estado()["reserva"] as Dictionary).clear()
	for i in Mercadoria.n_vagas(x.entrada()):
		x.entrada()["expo"][i] = {}
	Mercadoria._soma_de = null
	checar(Mercadoria.organizar() == 0 and Mercadoria.organizar() == 0, "sem estoque: nada a pôr")
	var id: String = Mercadoria.produtos().filter(func(k): return Mercadoria.aceita(x.entrada(), k, 0))[0]
	Mercadoria.por(Mercadoria.chave(id, 0, Mercadoria.tamanhos(id).keys()[0]), 4)
	checar(Mercadoria.organizar() > 0 and Mercadoria.exposto(id) > 0, "chegou mercadoria: vai pra vaga vazia")
