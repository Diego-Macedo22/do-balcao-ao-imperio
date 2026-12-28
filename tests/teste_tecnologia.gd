extends Node
## A loja de tecnologia: catálogo, as três plantas abrindo, freguês comprando, equipe tocando sozinha, computador e balanço.
## godot --headless --fixed-fps 60 res://tests/teste_tecnologia.tscn   (`-- <nome do teste>` roda só um; `-- prints <pasta> [porte]` com tela)

const RAMO := "tecnologia"
const PORTES := ["tec_bairro", "tec_avenida", "tec_mega"]
const BALANCO := preload("res://tests/medir_balanco.gd")

var _falhas := 0
var _total := 0
var _pasta := ""
var loja: LojaVarejo


func checar(certo: bool, nome: String) -> void:
	_total += 1
	_falhas += int(not certo)
	print("  ok  " if certo else "  FALHOU  ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _rodar(seg: float, ate := Callable()) -> bool:
	for i in int(seg * 60.0):
		await get_tree().process_frame
		if ate.is_valid() and ate.call():
			return true
	return not ate.is_valid()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[0] == "prints":
		_pasta = args[1]
		DirAccess.make_dir_recursive_absolute(_pasta)
		RenderingServer.render_loop_enabled = false
	Jogo.caminho_save = "user://teste_tecnologia_%d.json" % OS.get_process_id()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_dados, _plantas, _moveis, _vender, _equipe_toca, _computador, _de_longe, _carreira, _balanco, _save]
	if _pasta != "":
		testes.assign([_prints])
	elif args.size() > 0:
		testes = testes.filter(func(t): return args.has(t.get_method()))
	for t in testes:
		print(t.get_method())
		await t.call()
		if is_instance_valid(loja):
			loja.queue_free()
			loja = null
		await _quadros(5)
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


# --- Montagem -------------------------------------------------------------------------------------

func _empresa(porte: String, nivel: int) -> String:
	Jogo.novo_jogo("mina")
	Jogo.dia = 12
	Jogo.nivel = nivel
	Jogo.xp = Jogo.xp_do_nivel(nivel)
	Jogo.dinheiro = 50000.0
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	var id: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": porte, "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	return id


func _abrir(porte := "tec_bairro", nivel := 9, cargos: Array = [], todos := false) -> void:
	Imperio.trocar(_empresa(porte, nivel))
	Jogo.nivel = nivel - int(Dados.negocios[RAMO]["nivel"]) + 1  # o nível é de cada casa: o que dá o catálogo do nível pedido
	Jogo.dinheiro = 4000.0
	for c in cargos:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(c) + Jogo.funcionarios.size()
		var f := Jogo.gerar_candidato(rng, c)
		for a in f.get("atributos", {}):
			f["atributos"][a] = 70.0
		Jogo.funcionarios.append(f)
	if todos:
		Jogo.mercadoria["setores"] = (Mercadoria.dados()["setores"] as Dictionary).keys()
		Jogo.mercadoria["verba_inicial"] = 16000.0
	loja = Negocio.nova_loja() as LojaVarejo
	add_child(loja)
	loja._rng.seed = 5
	await _quadros(3)


func _unidades() -> int:
	var n := 0
	for id: String in Mercadoria.dados()["produtos"]:
		n += Mercadoria.total(id)
	for k in Mercadoria.estado()["na_mao"]:
		n += int(Mercadoria.estado()["na_mao"][k])
	return n


func _bt(raiz: Node, nome: String) -> Button:
	return raiz.find_child(nome, true, false) as Button


# --- Testes ---------------------------------------------------------------------------------------

func _dados() -> void:
	var d: Dictionary = Dados.varejo[RAMO]
	var sem := []
	var ruins := []
	for id: String in d["produtos"]:
		var p: Dictionary = d["produtos"][id]
		var t := str(p["tipo"])
		if not ResourceLoader.exists("res://assets/modelos/produtos/tecnologia/%s.glb" % t) and not sem.has(t):
			sem.append(t)
		var sobra := 1.0 - float(p["custo"]) / float(p["preco"])
		if sobra < 0.25 or sobra > 0.45 or int(p["lote"]) > 1 and int(p["lote"]) * float(p["custo"]) > 1000.0:
			ruins.append(id)
		if Dados.varejo["esportes"]["produtos"].has(id) or Dados.varejo["esportes"]["tipos"].has(t):
			ruins.append(id + " (nome repetido em esportes)")
		for tag in p["tags"]:
			if Dados.t("vtag_" + tag) == "vtag_" + tag:
				ruins.append("vtag_" + tag)
	checar(d["produtos"].size() >= 75 and d["tipos"].size() >= 45 and d["setores"].size() == 10, "%d produtos de %d tipos em %d setores" % [d["produtos"].size(), d["tipos"].size(), d["setores"].size()])
	checar(sem.is_empty(), "todo tipo tem modelo 3D %s" % [sem])
	checar(ruins.is_empty(), "margem, lote e nomes conferem %s" % [ruins])
	var sem_lugar := []
	for t: String in d["tipos"]:
		var onde := str(d["tipos"][t]["onde"])
		if not Dados.construcao["pecas"].values().any(func(p): return p.has("expo") and (p.get("ramos", []) as Array).has(RAMO) and (p["expo"]["aceita"] as Array).has(onde)):
			sem_lugar.append(t)
	checar(sem_lugar.is_empty(), "todo tipo tem um móvel desta loja onde ficar %s" % [sem_lugar])
	var icones := ["ramo_tecnologia"] + (d["setores"] as Dictionary).keys().map(func(s): return "setor_" + s)
	var faltam := icones.filter(func(i): return not ResourceLoader.exists("res://assets/ui/icones/%s.png" % i))
	checar(faltam.is_empty(), "ícone do ramo e dos setores %s" % [faltam])


## As três abrem inteiras: modelo em tudo, mercadoria na vaga, todo canto alcançável e a bancada de serviço com a frente livre.
func _plantas() -> void:
	for porte: String in PORTES:
		await _abrir(porte, {"tec_bairro": 5, "tec_avenida": 7, "tec_mega": 9}[porte])
		var sem := loja.pecas.filter(func(o): return o.visual == null or o.visual.name == "Placeholder").map(func(o): return o.id_peca)
		checar(sem.is_empty(), "%s abre com %d peças, todas com modelo %s" % [porte, loja.pecas.size(), sem])
		var vazios := loja.moveis_de_expor().filter(func(m): return m._produtos.mesh == null).map(func(m): return m.id_peca)
		checar(vazios.size() <= 1, "%d móveis com mercadoria %s" % [loja.moveis_de_expor().size() - vazios.size(), vazios])
		checar(Mercadoria.ocupado() <= Mercadoria.capacidade(), "o estoque fecha: %d de %d, %d produtos à venda" % [Mercadoria.ocupado(), Mercadoria.capacidade(), Mercadoria.opcoes().size()])
		var longe := []
		for m: Expositor in loja.moveis_de_expor():
			for i in Mercadoria.n_vagas(m.entrada()):
				var p := m.ponto_da_vaga(i)
				if not loja.nav.livre(loja.ponto_livre_perto(p)) or loja.ponto_livre_perto(p).distance_to(p) > 1.6:
					longe.append("%s/%d" % [m.id_peca, i])
		checar(longe.is_empty(), "dá pra chegar na frente de toda vaga %s" % [longe])
		var b := loja.bancada_servico()
		var frente := b.to_global(Vector3(0, 0, 0.85)) if b != null else Vector3.ZERO
		checar(b != null and loja.nav.livre(frente) and loja.nav.livre(frente + Vector3(0.6, 0, 0.3)), "a bancada de serviço está montada, com a frente livre")
		loja.free()
		loja = null
		await _quadros(2)


func _moveis() -> void:
	await _abrir()
	var ruins := []
	var n := 0
	for id: String in TelaComputador.pecas_do_grupo("tudo"):
		if not (Dados.peca(id).get("ramos", []) as Array).has(RAMO):
			continue
		n += 1
		var o := loja.colocar_peca({"id": id, "pos": [0, 0, 20], "giro": 0})
		if o == null or o.visual == null or o.visual.name == "Placeholder" or Dados.t("peca_" + id) == "peca_" + id:
			ruins.append(id)
	checar(n >= 20 and ruins.is_empty(), "%d móveis do ramo montam com modelo e nome %s" % [n, ruins])


## Um freguês sem ajuda: escolhe, vai pro caixa e o jogador cobra.
func _vender() -> void:
	await _abrir()
	Jogo.fase = "aberta"
	var antes := _unidades()
	var dinheiro := Jogo.dinheiro
	for tentativa in 8:
		loja._novo_cliente()
		var c: ClienteVarejo = loja.clientes[-1]
		c.f.merge({"itens": 1, "verba": 5000.0, "ajuda": false}, true)
		await _rodar(60.0, func(): return not is_instance_valid(c) or c.estado in ["fila_caixa", "caixa", "saindo", "chamando"])
		if is_instance_valid(c) and c.estado == "chamando":  # é de mostruário: o jogador busca a caixa lá dentro
			c.esperar_busca("jogador", 0.9)
			var k := Mercadoria.chave(c.op["p"], c.op["c"], c.tam)
			if Mercadoria.tirar(k):
				Mercadoria.segurar(k)
				c.receber(0.9, true)
			else:
				c.acabou()
			await _rodar(60.0, func(): return not is_instance_valid(c) or c.estado in ["fila_caixa", "caixa", "saindo", "chamando"])
		var fila := loja.fila_de(loja.caixas_abertos()[0])
		if fila.is_empty():
			continue
		c = fila[0]  # quem entrou sozinho pela porta também vale
		await _rodar(10.0, func(): return c.chegou())
		c.interagir(loja.jogador)
		await _quadros(3)
		var t := loja._tela_aberta as TelaCaixaVarejo
		for i in c.sacola.size():
			t._bipar(i)
		await _quadros(2)
		var esperado := c.total()
		var levou := c.sacola.size()
		antes = _unidades()
		dinheiro = Jogo.dinheiro
		_bt(t, "Cobrar").pressed.emit()
		checar(absf(Jogo.dinheiro - dinheiro - esperado) < 0.02, "vendeu e o dinheiro entrou (R$ %.2f)" % esperado)
		checar(_unidades() == antes - levou, "saiu do estoque o que ele levou (%d)" % levou)
		return
	checar(false, "vendeu pra um freguês sem ajuda de ninguém")


func _equipe_toca() -> void:
	await _abrir("tec_avenida", 9, ["vendedor", "vendedor", "especialista", "caixa", "caixa", "repositor", "estoquista", "zelador", "gerente"], true)
	loja.jogador.global_position = Vector3(0, 0.05, 14)
	Jogo.fase = "aberta"
	var antes := _unidades()
	var estados := {}
	var testou := false
	for seg in 100:
		if seg % 6 == 0 and loja.clientes.size() < 9:
			loja._novo_cliente()
		await _rodar(1.0)
		for c in loja.clientes:
			testou = testou or is_instance_valid(c) and c._teste != null
		for x: EquipeVarejo in loja.funcionarios_nos:
			estados[x.estado] = true
	var h := Mercadoria.hoje()
	checar(int(h["itens"]) >= 6, "a equipe vendeu %d peças pra %d fregueses, R$ %.2f" % [h["itens"], h["clientes"], h["valor"]])
	checar(_unidades() == antes - int(h["itens"]), "peças que saíram = peças vendidas (%d → %d)" % [antes, _unidades()])
	checar(estados.has("conversando") and estados.has("cobrando"), "vendedor conversa e caixa cobra %s" % [estados.keys()])
	checar(testou, "alguém experimentou no totem, no fliperama ou na mesa gamer")


func _computador() -> void:
	await _abrir()
	Jogo.dinheiro = 9000.0
	loja.abrir_computador("mercadoria")
	await _quadros(4)
	var pc := loja._tela_aberta as TelaComputador
	checar(TelaComputador.apps().has("mercadoria") and not TelaComputador.apps().has("campeonato"), "apps de mercadoria, sem a Liga")
	checar(pc.find_children("Produto_*", "Button", true, false).size() == Mercadoria.produtos().size(), "o catálogo mostra os %d produtos liberados" % Mercadoria.produtos().size())
	pc._mostrar_aba("setores")
	await _quadros(3)
	_bt(pc, "Abrir_portateis").pressed.emit()
	await _quadros(3)
	checar(Mercadoria.setor_aberto("portateis") and Jogo.dinheiro < 9000.0, "abre o setor de notebooks")
	pc._mostrar_aba("fornecedores")
	await _quadros(3)
	_bt(pc, "Sugestao").pressed.emit()
	await _quadros(3)
	var b := _bt(pc, "Pedir")
	checar(b != null and not b.disabled, "o carrinho sugerido dá pra pedir")
	b.pressed.emit()
	await _quadros(3)
	checar(not (Mercadoria.estado()["pedidos"] as Array).is_empty(), "pedido feito")
	var vazou := []
	for idioma: String in Dados.IDIOMAS:
		Dados.definir_idioma(idioma, false)
		for app: String in TelaComputador.apps():
			for aba: String in TelaComputador.APPS[app]["abas"]:
				pc._mostrar_aba(aba)
				await _quadros(3)
				if pc._janela.size.x > pc._janela.custom_minimum_size.x + 1.0 or pc._janela.size.y > pc._janela.custom_minimum_size.y + 1.0:
					vazou.append("%s:%s %s" % [idioma, aba, pc._janela.size])
		for id: String in Mercadoria.produtos():  # a ficha de cada produto, com a marca e o setor dela
			AppMercadoria.produto = id
			pc._mostrar_aba("mercadoria")
			await _quadros(2)
			if pc._janela.size.x > pc._janela.custom_minimum_size.x + 1.0:
				vazou.append("%s:%s %s" % [idioma, id, pc._janela.size.x])
	Dados.definir_idioma("pt", false)
	checar(vazou.is_empty(), "todas as abas cabem na janela, nos três idiomas %s" % [vazou])


## Pelo computador da lanchonete, a mercadoria é a da loja de tecnologia (foto e "ver" inclusive).
func _de_longe() -> void:
	await _abrir()
	for i in 3:
		Mercadoria.registrar_venda("fliper_64k", 259.0)
	loja.free()
	loja = null
	Jogo.fase = "fechada"
	checar(Imperio.trocar(Imperio.MATRIZ), "volta pra matriz")
	var m := ModeloMercadoria.criar("fliper_64k").get_child(0) as MeshInstance3D
	checar(m.mesh != null and not m.mesh is BoxMesh, "a foto do produto usa o modelo da loja de lá")
	var l := Negocio.nova_loja()
	add_child(l)
	await _quadros(4)
	AppVarejo.unidade = ""
	l.abrir_computador("vendas")
	await _quadros(4)
	var pc := l._tela_aberta as TelaComputador
	checar(not TelaComputador.apps().has("campeonato"), "sem loja de esportes na rede, sem Liga")
	var ver := pc.find_children("*", "Button", true, false).filter(func(b): return b.text == Dados.t("vven_ver"))
	checar(not ver.is_empty(), "a tela de vendas lista o que saiu")
	if not ver.is_empty():
		ver[0].pressed.emit()
		await _quadros(3)
		checar(AppMercadoria.setor == "consoles", "e o \"ver\" abre a ficha no setor certo")
	l.queue_free()


## Começar a vida por aqui: abre no nível 1 com tudo do começo liberado.
func _carreira() -> void:
	Jogo.novo_jogo("mina")
	Laboratorio.comecar(RAMO)
	checar(Jogo.ramo == RAMO and Negocio.nova_loja() is LojaVarejo, "o Demo & Testes cai na loja de tecnologia")


func _balanco() -> void:
	for porte: String in PORTES:
		var r: Dictionary = BALANCO.medir(porte, 24, 2)  # 12 dias num sorteio só balançam demais
		checar(r["lucro"] > 100.0 and r["lucro"] < 1200.0, "%s: lucro R$ %.0f por dia (vendas %.0f, %d fregueses)" % [porte, r["lucro"], r["vendas"], r["clientes"]])


func _save() -> void:
	await _abrir()
	var n := _unidades()
	Jogo.salvar()
	Jogo.imperio = {}
	Jogo.mercadoria = {}
	Jogo.layout = {}
	Jogo.ramo = Negocio.PADRAO
	checar(Jogo.carregar() and Jogo.ramo == RAMO and _unidades() == n, "salva e carrega com as mesmas %d peças" % n)


# --- Fotos ----------------------------------------------------------------------------------------

func _foto(nome: String) -> void:
	for i in 2:
		await get_tree().process_frame
		RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png(_pasta + "/" + nome + ".png")


func _prints() -> void:
	var args := OS.get_cmdline_user_args()
	var porte: String = args[2] if args.size() > 2 else "tec_avenida"
	var so: Array = Array(args.slice(3))
	await _abrir(porte, 11, ["vendedor", "vendedor", "caixa", "repositor"], true)
	Jogo.fase = "aberta"
	loja.jogador.global_position = Vector3(0, 0.05, 16)
	for i in 5:
		loja._novo_cliente()
		await _rodar(1.5)
	await _rodar(7.0)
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
		if not so.is_empty() and not so.has(v):
			continue
		cam.global_position = vistas[v][0]
		cam.look_at(vistas[v][1])
		await _quadros(4)
		await _foto(v)
		print(v, " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triângulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if so.has("bancada"):
		await _prints_bancada()


## O canto de testes (TV, Fliper 64K e disco) e os consertos com os conjuntos deste ramo, como o jogador vê.
func _prints_bancada() -> void:
	for passo: Array in [["teste", {"cor": "#E07A2F", "boot": "perfeito"}], ["parafusos", {"conjunto": "pc", "modo": "tirar", "n": 4}], ["parafusos", {"conjunto": "console", "modo": "tirar", "n": 4}],
			["pecas", {"conjunto": "pc"}], ["pecas", {"conjunto": "celular", "so": ["celular_tela"]}]]:
		var t := Servicos.criar("testar_jogos", 0.0)
		t["passos"] = [passo]
		var tela := loja.bancada_servico().abrir(null, t)
		await _rodar(1.2)
		var m := tela.palco.mini
		if m is MiniTesteJogo:
			await _foto("bancada_disco")
			m._pegou = true
			m.ponta = m._entrada
			m.soltar()
			await _rodar(3.2)
		await _foto("bancada_%s_%s" % [passo[0], passo[1].get("conjunto", "jogo")])
		loja.fechar_tela()
		await _quadros(3)
