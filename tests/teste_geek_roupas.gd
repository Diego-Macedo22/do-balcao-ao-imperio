extends Node
## As lojas geek e de roupas: catálogo e modelos completos, as três plantas abrem, a equipe vende e o estoque fecha,
## o jogador atende e cobra, o computador abre e a filial dá lucro.
## godot --headless --fixed-fps 60 res://tests/teste_geek_roupas.tscn   (`-- <ramo ou nome do teste>...` roda só esses;
## `-- prints <pasta> <porte>` tira fotos por dentro e por fora, com tela)

const BALANCO := preload("res://tests/medir_balanco.gd")
const RAMOS := ["geek", "roupas"]

var _falhas := 0
var _total := 0
var _pasta := ""
var _ramo := ""
var loja: LojaVarejo


func checar(certo: bool, nome: String) -> void:
	_total += 1
	_falhas += int(not certo)
	print("  ok  " if certo else "  FALHOU  ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	Jogo.caminho_save = "user://teste_geek_roupas_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_dados, _plantas, _moveis, _jogador_vende, _equipe_toca, _computador, _filial]
	if args.size() > 2 and args[0] == "prints":
		_pasta = args[1]
		DirAccess.make_dir_recursive_absolute(_pasta)
		RenderingServer.render_loop_enabled = false
		await _prints(args[2])
	else:
		if args.any(func(a): return testes.any(func(t): return t.get_method() == a)):
			testes = testes.filter(func(t): return args.has(t.get_method()))
		for r: String in RAMOS:
			if not Dados.varejo.has(r) or (args.any(func(a): return RAMOS.has(a)) and not args.has(r)):
				continue
			_ramo = r
			for t in testes:
				print(r, " ", t.get_method())
				await t.call()
				_fechar()
				await _quadros(5)
		print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


# --- Montagem -------------------------------------------------------------------------------------

func _portes() -> Array:
	return Negocio.de(_ramo).dados["portes"]


func _abrir(porte: String, cargos: Array = [], tudo := false) -> void:
	_fechar()
	Jogo.novo_jogo("mina")
	Jogo.dia = 12
	Jogo.nivel = 11
	Jogo.xp = Jogo.xp_do_nivel(11)
	Jogo.dinheiro = 50000.0
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	var id: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": porte, "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	Imperio.trocar(id)
	Jogo.dinheiro = 9000.0
	for c: String in cargos:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(c) + Jogo.funcionarios.size()
		var f := Jogo.gerar_candidato(rng, c)
		for a in f.get("atributos", {}):
			f["atributos"][a] = 70.0
		Jogo.funcionarios.append(f)
	loja = Negocio.nova_loja() as LojaVarejo
	add_child(loja)
	loja._rng.seed = 5
	await _quadros(3)
	if tudo:
		for s: String in Mercadoria.dados()["setores"]:
			if Mercadoria.motivo_setor(s) == "":
				Mercadoria.abrir_setor(s)
		Mercadoria.estado()["verba_inicial"] = 14000.0
		(Negocio.atual() as NegocioVarejo).preparar_unidade()
		await _rodar(3.0)  # a prateleira remonta em outro fio, com calma


func _fechar() -> void:
	if is_instance_valid(loja):
		loja.free()
	loja = null


func _rodar(seg: float, ate := Callable()) -> bool:
	for i in int(seg * 60.0):
		await get_tree().process_frame
		if ate.is_valid() and ate.call():
			return true
	return not ate.is_valid()


func _unidades() -> int:
	var n := 0
	for id: String in Mercadoria.dados()["produtos"]:
		n += Mercadoria.total(id)
	for k in Mercadoria.estado()["na_mao"]:
		n += int(Mercadoria.estado()["na_mao"][k])
	return n


func _tem_modelo(pasta: String, id: String) -> bool:
	return [_ramo, "lanchonete", "esportes"].any(func(r): return ResourceLoader.exists("res://assets/modelos/%s/%s/%s.glb" % [pasta, r, id]))


# --- Testes ---------------------------------------------------------------------------------------

func _dados() -> void:
	var d: Dictionary = Dados.varejo[_ramo]
	var ruins: Array = []
	for id: String in d["produtos"]:
		var p: Dictionary = d["produtos"][id]
		var sobra := 1.0 - float(p["custo"]) / float(p["preco"])
		if sobra < 0.25 or sobra > 0.45 or (int(p["lote"]) > 1 and float(p["custo"]) * int(p["lote"]) > 1300.0):
			ruins.append(id + " (preço)")
		for t: String in p["tags"]:
			if Dados.t("vtag_" + t) == "vtag_" + t:
				ruins.append(id + " (vtag_%s)" % t)
		if not d["setores"].has(p["setor"]) or not d["fornecedores"].values().any(func(f): return (f["marcas"] as Array).has(p["marca"])):
			ruins.append(id + " (setor ou fornecedor)")
	checar((d["produtos"] as Dictionary).size() >= 60 and ruins.is_empty(), "%d produtos com preço, etiqueta, setor e fornecedor certos %s" % [d["produtos"].size(), ruins])
	var sem: Array = d["tipos"].keys().filter(func(t): return not _tem_modelo("produtos", t))
	checar((d["tipos"] as Dictionary).size() >= 35 and sem.is_empty(), "%d tipos, todos com modelo 3D %s" % [d["tipos"].size(), sem])
	var moveis: Array = Dados.construcao["pecas"].values().filter(func(p): return p.has("expo") and (p.get("ramos", []) as Array).has(_ramo))
	var perdidos: Array = d["tipos"].keys().filter(func(t): return not moveis.any(func(m): return (m["expo"]["aceita"] as Array).has(d["tipos"][t]["onde"])))
	checar(perdidos.is_empty(), "todo tipo tem um móvel do ramo onde ficar %s" % [perdidos])
	var ondes: Array = d["tipos"].values().map(func(t): return t["onde"])
	var vazios: Array = moveis.filter(func(m): return not (m["expo"]["aceita"] as Array).any(func(a): return a == "dobrado" or ondes.has(a)))
	checar(vazios.is_empty(), "e todo móvel tem o que mostrar %s" % [vazios.map(func(m): return m["rotulo"])])
	var chaves: Array = ["ramo_%s", "ramo_%s_desc", "letreiro_%s", "reforma_%s", "lab_ramo_%s", "carga_dica_%s_1", "carga_dica_%s_2", "carga_dica_%s_3"].map(func(k): return k % _ramo)
	chaves.append_array(d["setores"].keys().map(func(s): return "setor_" + s))
	chaves.append_array(d["perfis"].keys().map(func(s): return "vperfil_dica_" + s))
	for t: String in d["tipos"]:
		chaves.append_array(["vtipo_" + t, "vdesc_" + t, "vcat_" + str(d["tipos"][t]["categoria"])])
	for p: String in _portes():
		chaves.append_array(["porte_" + p, "porte_" + p + "_desc"])
	var mudos := chaves.filter(func(k): return Dados.t(k) == k)
	checar(mudos.is_empty(), "textos do ramo no lugar %s" % [mudos])
	var figuras: Array = d["setores"].keys().map(func(s): return "setor_" + s) + ["ramo_" + _ramo]
	checar(figuras.all(func(i): return ResourceLoader.exists("res://assets/ui/icones/%s.png" % i)), "ícones do ramo e dos setores")


func _plantas() -> void:
	for porte: String in _portes():
		await _abrir(porte, [], true)
		var ruins: Array = []
		for o in loja.pecas:
			if o.visual == null or o.visual.name == "Placeholder":
				ruins.append(o.id_peca)
		checar(ruins.is_empty(), "%s: %d peças, todas com modelo %s" % [porte, loja.pecas.size(), ruins])
		var longe: Array = []
		var vazios: Array = []
		for m: Expositor in loja.moveis_de_expor():
			if m._produtos.mesh == null:
				vazios.append(m.id_peca)
				if OS.get_cmdline_user_args().has("detalhe"):
					print("    ", m.id_peca, " ", Mercadoria.vagas(m.entrada()))
			for i in Mercadoria.n_vagas(m.entrada()):
				var p := m.ponto_da_vaga(i)
				if not loja.nav.livre(loja.ponto_livre_perto(p)) or loja.ponto_livre_perto(p).distance_to(p) > 1.6:
					longe.append("%s/%d" % [m.id_peca, i])
		checar(longe.is_empty(), "%s: dá pra chegar na frente de toda vaga %s" % [porte, longe])
		checar(vazios.size() <= 2 and Mercadoria.ocupado() <= Mercadoria.capacidade(), "%s: %d de %d móveis com mercadoria, estoque %d de %d %s" % [porte,
			loja.moveis_de_expor().size() - vazios.size(), loja.moveis_de_expor().size(), Mercadoria.ocupado(), Mercadoria.capacidade(), vazios])
		if OS.get_cmdline_user_args().has("detalhe"):
			print("    nível %d, setores %s, caixa %.0f" % [Jogo.nivel_aqui(), Mercadoria.estado()["setores"], Jogo.dinheiro])
			for id: String in Mercadoria.produtos():
				print("      %s %s: %d" % [id, Mercadoria.tipo(id)["onde"], Mercadoria.total(id)])


func _moveis() -> void:
	await _abrir(_portes()[0])
	var ruins: Array = []
	var n := 0
	for id: String in TelaComputador.pecas_do_grupo("tudo"):
		if not (Dados.peca(id).get("ramos", []) as Array).has(_ramo):
			continue
		n += 1
		var o := loja.colocar_peca({"id": id, "pos": [0, 0, 20], "giro": 0})
		if o == null or o.visual == null or o.visual.name == "Placeholder" or [Dados.t("peca_" + id), Dados.t("obj_" + id)] == ["peca_" + id, "obj_" + id]:
			ruins.append(id)
	checar(n >= 18 and ruins.is_empty(), "%d móveis do ramo montam com modelo e nome %s" % [n, ruins])


## Um freguês sozinho: escolhe, prova se precisar, vai pro caixa e o jogador cobra.
func _jogador_vende() -> void:
	await _abrir(_portes()[1])
	Jogo.fase = "aberta"
	loja._proximo_cliente = 9999.0
	var antes := _unidades()
	var dinheiro := Jogo.dinheiro
	var vendeu := false
	for tentativa in 8:
		loja._novo_cliente()
		var c: ClienteVarejo = loja.clientes[-1]
		c.f.merge({"itens": 1, "verba": 5000.0, "ajuda": false}, true)
		await _rodar(60.0, func(): return not is_instance_valid(c) or c.estado in ["caixa", "saindo", "chamando"])
		if is_instance_valid(c) and c.estado == "chamando":
			c.esperar_busca("jogador", 0.9)
			var k := Mercadoria.chave(c.op["p"], c.op["c"], c.tam)
			if Mercadoria.tirar(k):
				Mercadoria.segurar(k)
				c.receber(0.9, true)
			else:
				c.acabou()
			await _rodar(60.0, func(): return not is_instance_valid(c) or c.estado in ["caixa", "saindo", "chamando"])
		if is_instance_valid(c) and c.estado == "caixa":
			await _rodar(8.0, func(): return c.chegou())
			c.interagir(loja.jogador)
			await _quadros(3)
			var t := loja._tela_aberta as TelaCaixaVarejo
			for i in c.sacola.size():
				t._bipar(i)
			await _quadros(2)
			var esperado := c.total()
			(t.find_child("Cobrar", true, false) as Button).pressed.emit()
			checar(absf(Jogo.dinheiro - dinheiro - esperado) < 0.02 and _unidades() == antes - 1, "o jogador cobra R$ %.2f e sai uma peça do estoque" % esperado)
			vendeu = true
			break
	checar(vendeu, "vendeu pra um freguês sem ajuda de ninguém")


## A equipe tocando a loja sozinha, com freguês chegando sem parar.
func _equipe_toca() -> void:
	await _abrir(_portes()[1], ["vendedor", "vendedor", "especialista", "caixa", "repositor", "repositor", "estoquista", "zelador", "gerente"], true)
	loja.jogador.global_position = Vector3(0, 0.05, 14)
	Jogo.fase = "aberta"
	var antes := _unidades()
	for seg in 90:
		if seg % 5 == 0 and loja.clientes.size() < 9:
			loja._novo_cliente()
		await _rodar(1.0)
	var h := Mercadoria.hoje()
	checar(int(h["itens"]) >= 6, "venderam %d peças pra %d fregueses, R$ %.2f" % [h["itens"], h["clientes"], h["valor"]])
	checar(_unidades() == antes - int(h["itens"]), "peças que saíram = peças vendidas (%d → %d)" % [antes, _unidades()])
	loja.guardar_soltos()
	checar(Mercadoria.estado()["na_mao"].is_empty(), "fechou no meio: nada ficou na mão de ninguém")


func _computador() -> void:
	await _abrir(_portes()[0])
	Jogo.nivel = 2  # o primeiro setor pra comprar é do nível 2 da loja
	loja.abrir_computador("mercadoria")
	await _quadros(4)
	var pc := loja._tela_aberta as TelaComputador
	checar(pc.find_children("Produto_*", "Button", true, false).size() == Mercadoria.produtos().size(), "o catálogo mostra os %d produtos liberados" % Mercadoria.produtos().size())
	checar(not TelaComputador.apps().has("campeonato") and not TelaComputador.apps().has("cardapio"), "sem Liga e sem cardápio")
	var fechados: Array = Mercadoria.dados()["setores"].keys().filter(func(s): return not Mercadoria.setor_aberto(s) and Mercadoria.motivo_setor(s) == "")
	pc._mostrar_aba("setores")
	await _quadros(3)
	(pc.find_child("Abrir_" + str(fechados[0]), true, false) as Button).pressed.emit()
	await _quadros(3)
	checar(Mercadoria.setor_aberto(fechados[0]), "abre o setor %s" % fechados[0])
	pc._mostrar_aba("fornecedores")
	await _quadros(3)
	(pc.find_child("Sugestao", true, false) as Button).pressed.emit()
	await _quadros(3)
	(pc.find_child("Pedir", true, false) as Button).pressed.emit()
	await _quadros(3)
	checar(not (Mercadoria.estado()["pedidos"] as Array).is_empty(), "o pedido sugerido sai")
	for a in ["vendas", "moveis", "equipe", "rede", "imoveis", "reforma"]:
		pc._mostrar_aba(a)
		await _rodar(3.0)  # a prateleira remonta em outro fio, com calma
	checar(is_instance_valid(pc), "os outros aplicativos abrem")
	loja.fechar_tela()


func _filial() -> void:
	var lucro := {}
	for porte: String in _portes():
		lucro[porte] = BALANCO.medir(porte, 28, 2)["lucro"]  # menos dias que isso, um dia especial a mais ou a menos muda a ordem
	print("    lucro por dia: ", lucro)
	var v := lucro.values()
	checar(v[0] > 60.0 and v[1] > v[0] and v[2] > v[1], "a filial dá lucro, e loja maior rende mais")


# --- Fotos ----------------------------------------------------------------------------------------

func _prints(porte: String) -> void:
	_ramo = str(Imperio.porte(porte)["ramo"])
	await _abrir(porte, ["vendedor", "especialista", "caixa", "repositor", "gerente"], true)
	Jogo.fase = "aberta"
	loja.jogador.global_position = Vector3(0, 0.05, 16)
	for i in 6:
		loja._novo_cliente()
		await _rodar(1.5)
	await _rodar(9.0)
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.make_current()
	var r := loja.retangulo_lote()
	var c := r.get_center()
	var vistas := {"frente": [Vector3(c.x, 2.6, r.end.y - 0.4), Vector3(c.x, 0.7, r.position.y)], "fundo": [Vector3(c.x, 2.6, -1.4), Vector3(c.x, 0.6, r.end.y)],
		"canto": [Vector3(r.position.x + 0.5, 2.5, r.end.y - 0.6), Vector3(r.end.x, 0.5, r.position.y + 1.0)], "canto2": [Vector3(r.end.x - 0.5, 2.5, r.end.y - 0.6), Vector3(r.position.x, 0.5, r.position.y + 1.0)],
		"rua": [Vector3(c.x + 2.0, 2.2, r.end.y + 7.5), Vector3(c.x, 1.6, r.end.y)], "cima": [Vector3(c.x, 11.0, r.end.y + 5.0), Vector3(c.x, 0, c.y)]}
	for v: String in vistas:
		cam.global_position = vistas[v][0]
		cam.look_at(vistas[v][1])
		await _quadros(4)
		for i in 3:
			await get_tree().process_frame
			RenderingServer.force_draw()
		get_viewport().get_texture().get_image().save_png(_pasta + "/" + v + ".png")
		print(v, " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triângulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
