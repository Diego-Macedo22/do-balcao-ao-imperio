extends Node
## As esteiras dos Correios: peças que se ligam pela posição e pelo giro, pacotes que andam de uma pra outra, fila, cruzamento, desvio,
## Obra com pacote em cima, save no meio do caminho e quanto custa com 40 pacotes.
## godot --headless --fixed-fps 60 --path . res://tests/teste_esteiras.tscn [-- <parte> ...]

var _total := 0
var _falhas := 0
var loja: LojaCorreios
var rng := RandomNumberGenerator.new()


func checar(cond: bool, nome: String) -> void:
	_total += 1
	if not cond:
		_falhas += 1
	print("  %s  %s" % ["ok" if cond else "FALHOU", nome])


func _quadros(n := 1) -> void:
	for i in n:
		await get_tree().process_frame


func _ate(cond: Callable, segundos := 30.0) -> bool:
	for i in int(segundos * 60.0):
		if cond.call():
			return true
		await get_tree().process_frame
	return false


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://teste_esteiras.json"
	Engine.max_fps = 0
	rng.seed = 11
	var testes := [_ligacoes, _planta_pronta, _fila, _juncao, _desvio, _obra, _comprar, _na_mao, _passagem, _save, _antiga, _equipe, _triagem, _tela_triagem, _leitor, _equipe_triagem, _custo]
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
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

func _abrir(porte := "cor_bairro", nivel := 14) -> void:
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
	Imperio.trocar(id)
	Jogo.dinheiro = 20000.0
	Jogo.nivel = nivel
	Jogo.xp = Jogo.xp_do_nivel(nivel)
	Jogo.fase = "fechada"
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	loja._rng.seed = 5
	await _quadros(4)


## Tira tudo de esteira e o que estiver no caminho, e monta as peças [[id, x, z, giro], ...] numa sala vazia.
func _montar(lista: Array, fora := ["esteira", "gaiola", "embalar", "retirada", ""]) -> Array:
	for o in loja.pecas.duplicate():
		var cat := Dados.peca(o.id_peca)
		if cat.get("movel", false) and str(cat.get("papel", "")) in fora and not o == loja.suporte_vassoura:
			loja.pecas.erase(o)
			Jogo.layout["pecas"].erase(o.get_meta("dados"))
			o.queue_free()
	var r := []
	for e: Array in lista:
		var d := {"id": e[0], "pos": [e[1], 0, e[2]], "giro": e[3] if e.size() > 3 else 0}
		if e.size() > 4:
			d.merge(e[4])
		Jogo.layout["pecas"].append(d)
		r.append(loja.colocar_peca(d))
	loja.layout_mudou()
	await _quadros(2)
	return r


func _pacote(destino := "serra", etapa := "pronto", tam := "m") -> Dictionary:
	var p := Correio.receber(Correio.sortear(rng, {"p": "livros", "m": "urso", "g": "violao"}[tam], destino))
	if etapa == "pronto":
		p.merge({"etapa": "pronto", "caixa": tam, "bolha": bool(p["fragil"]), "fita": "bom", "selo": destino}, true)
	elif etapa == "chegada":
		p.merge({"etapa": "chegada", "caixa": tam, "selo": "bairro", "destino": "bairro"}, true)
	Correio.por(p, "chao", "", Vector3(3, 0, 3))
	return p


func _trecho(o: ObjetoLoja, k := 0) -> MapaEsteiras.Trecho:
	return loja.rede.mapa.da_peca[loja.rede.indice(o)][k]


func _por(p: Dictionary, o: ObjetoLoja, s := 0.0, k := 0) -> void:
	loja.rede.por(p, _trecho(o, k), s)


func _onde(p: Dictionary) -> Vector3:
	return loja.rede._onde(loja.rede.itens[int(p["id"])])


## Dois pacotes na mesma fila nunca ficam um dentro do outro.
func _encavalados() -> bool:
	for t in loja.rede.mapa.trechos:
		for i in range(1, t.fila.size()):
			if t.fila[i - 1].s - t.fila[i].s < RedeEsteiras.GAP - 0.03:
				return true
	return false


# --- Só contas ------------------------------------------------------------------------------------

func _mapa(lista: Array, giro := 0.0) -> MapaEsteiras:
	var b := Basis(Vector3.UP, deg_to_rad(giro))
	return MapaEsteiras.montar(lista.map(func(e): return {"id": e[0], "xf": Transform3D(b * Basis(Vector3.UP, deg_to_rad(e[3] if e.size() > 3 else 0.0)), b * Vector3(e[1], 0, e[2])), "ref": e}))


func _ligadas(m: MapaEsteiras) -> int:
	return m.bocas.filter(func(b): return b["liga"] >= 0).size() / 2


## Anda pelas ligações do primeiro trecho até a ponta: os ids das peças.
func _caminho(m: MapaEsteiras, t: MapaEsteiras.Trecho) -> Array:
	var r := []
	while t != null and r.size() < 40:
		if r.is_empty() or r[-1] != t.peca:
			r.append(t.peca)
		t = t.prox[0] if not t.prox.is_empty() else null
	return r


func _ligacoes() -> void:
	var linha := [["esteira_entrada", 0, 0], ["esteira_reta", 1, 0], ["esteira_curva", 2, 0], ["esteira_saida", 2, 0.75, -90]]
	for g in [0.0, 90.0, 180.0, 270.0]:
		var m := _mapa(linha, g)
		checar(_ligadas(m) == 3 and _caminho(m, m.da_peca[0][0]) == [0, 1, 2, 3], "entrada, reta, curva e saída se ligam com a linha virada %d°" % g)
	var m := _mapa(linha)
	var t: MapaEsteiras.Trecho = m.da_peca[2][0]
	checar(absf(t.comp - PI / 4.0) < 0.02 and t.lugar(0.0).origin.distance_to(Vector3(1.5, 0.62, 0)) < 0.01 and t.lugar(t.comp).origin.distance_to(Vector3(2, 0.62, 0.5)) < 0.01, "a curva sai de uma boca e chega na outra em arco")
	m = _mapa([["esteira_saida", 0, 0, 180], ["esteira_curva", 0.75, 0, 0], ["esteira_reta", 0.75, 1, 90], ["esteira_entrada", 0.75, 2, 90]])
	checar(_caminho(m, m.da_peca[3][0]) == [3, 2, 1, 0], "a mesma curva e a mesma reta servem no sentido contrário: quem manda é a entrada")
	m = _mapa([["esteira_reta", 0, 0], ["esteira_reta", 1.3, 0]])
	checar(_ligadas(m) == 0, "longe não liga")
	m = _mapa([["esteira_reta", 0, 0], ["esteira_reta", 0.75, 0.25, 90]])
	checar(_ligadas(m) == 0, "de lado também não")
	m = _mapa([["esteira_entrada", 0, 0], ["esteira_entrada", 1, 0, 180]])
	checar(_ligadas(m) == 0 and m.bocas[0]["choque"], "duas entradas de frente uma pra outra: avisa que não passa")
	m = _mapa([["esteira_entrada", 0, 0], ["esteira_juncao", 0.75, 0], ["esteira_entrada", 0.75, 0.75, 90], ["esteira_reta", 1.5, 0], ["esteira_desvio", 2.25, 0], ["esteira_reta", 2.25, 0.75, 90], ["esteira_reta", 3, 0]])
	checar(_ligadas(m) == 6 and m.da_peca[4][0].prox.size() == 3 and _caminho(m, m.da_peca[2][0]).has(4), "junção recebe de dois lados e desvio sai pra vários")
	m = _mapa([["esteira_entrada", 0, 0], ["esteira_serpentina", 1.25, 0.5], ["esteira_passagem", 3, 1]])
	checar(_ligadas(m) == 2 and m.da_peca[1][0].comp > 4.8, "a serpentina guarda %.1f m de fila num quadrado de 1,5" % m.da_peca[1][0].comp)
	var enc := _mapa([["esteira_entrada", 0, 0]]).encaixes("esteira_curva", Vector3(1, 0, 0))
	checar(not enc.is_empty() and _ligadas(_mapa([["esteira_entrada", 0, 0], ["esteira_curva", enc[0][0].origin.x, enc[0][0].origin.z, rad_to_deg(enc[0][0].basis.get_euler().y)]])) == 1, "e o jogo sabe dizer onde a próxima peça encaixa")
	var l := MapaEsteiras.do_layout([{"id": "esteira_reta", "pos": [0, 0, 0]}, {"id": "gondola", "pos": [1, 0, 0]}, {"id": "esteira_reta", "pos": [0, 0, -1.0], "rot": 0}])
	checar(l.pecas.size() == 2, "lê o layout salvo sem loja aberta")


# --- Na loja --------------------------------------------------------------------------------------

## As agências maiores já vêm com uma linha de verdade: do balcão pra mesa.
func _planta_pronta() -> void:
	var portes: Array = Dados.imperio["portes"].keys().filter(func(k): return str(k).begins_with("cor_"))
	for porte: String in portes:
		await _abrir(porte)
		var n := loja.rede.mapa.pecas.size()
		if n > 0:
			var soltas := loja.rede.mapa.bocas.filter(func(b): return b["liga"] < 0)
			checar(soltas.is_empty(), "%s: as %d peças da planta estão todas ligadas" % [porte, n])
			var p := _pacote("serra", "recebido")
			loja.por_no_balcao(p, loja.com_papel("balcao")[0])
			var onde := {}
			var ultimo := Vector3.INF
			var pulo := 0.0
			for q in 60 * 25:
				await get_tree().process_frame
				onde[p["onde"]] = true
				if p["onde"] == "esteira":
					var a := _onde(p)
					if ultimo.is_finite():
						pulo = maxf(pulo, a.distance_to(ultimo))
					ultimo = a
				if p["onde"] == "mesa":
					break
			checar(onde.has("esteira") and p["onde"] == "mesa", "o recebido no balcão anda até a mesa (%s)" % str(onde.keys()))
			checar(pulo < 0.05, "de peça em peça, sem sumir nem pular (maior passo %.3f m)" % pulo)
			checar(not (loja.com_papel("embalar")[0] as MesaEmbalar).esperando().is_empty(), "e espera quem embale")
		loja.queue_free()
		loja = null
		await _quadros(5)


func _fila() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_postal", -1.5, -1.5], ["esteira_postal", 0.5, -1.5], ["esteira_saida", 1.75, -1.5]])
	var ps := []
	for i in 6:
		var p := _pacote()
		ps.append(p)
		await _ate(func(): return loja.rede.cabe(_trecho(o[0]), 0.0), 10.0)
		_por(p, o[0])
	await _ate(func(): return loja.rede._ativos.is_empty(), 15.0)
	await _quadros(60)
	checar(ps.all(func(p): return p["onde"] == "esteira"), "sem gaiola na frente da saída, ninguém sai")
	checar(loja.rede._ativos.is_empty() and loja.rede.movidos == 0, "a fila para e deixa de custar")
	checar(not _encavalados(), "cada um no seu espaço")
	var xs := ps.map(func(p): return _onde(p).x)
	checar(xs[0] > 1.7 and xs[0] - xs[5] > 2.4 and xs[0] - xs[5] < 2.7, "seis em fila a partir da saída (%.2f a %.2f)" % [xs[0], xs[5]])
	var antes: float = xs[5]
	loja.pegar_pacote(loja.jogador, ps[2])
	loja.rede._conferir()
	await _ate(func(): return loja.rede._ativos.is_empty(), 10.0)
	checar(ps[2]["onde"] == "mao" and absf(_onde(ps[5]).x - antes - 0.5) < 0.05, "tirou um do meio: a fila fecha o buraco")
	var g := {"id": "gaiola_postal", "pos": [2.6, 0, -1.5], "giro": 0, "destino": "serra"}
	Jogo.layout["pecas"].append(g)
	loja.colocar_peca(g)
	loja.layout_mudou()
	checar(await _ate(func(): return Correio.em("gaiola", "serra").size() == 5, 20.0), "pôs a gaiola na frente: os cinco caem dentro (%d)" % Correio.em("gaiola", "serra").size())
	var cru := _pacote("serra", "recebido")
	_por(cru, o[3])
	await _quadros(90)
	checar(cru["onde"] == "esteira" and loja.rede.motivo_da_saida(_trecho(o[3]), cru) == "cor_nao_pronto", "sem embalar não entra na gaiola: trava e diz por quê")


func _juncao() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_juncao", -2.25, -1.5], ["esteira_entrada", -2.25, -0.75, 90], ["esteira_reta", -1.5, -1.5], ["esteira_saida", -0.75, -1.5], ["gaiola_postal", 0.1, -1.5, 0, {"destino": "serra"}]])
	var ps := []
	var perto := INF
	for i in 6:
		var p := _pacote()
		ps.append(p)
		var e: ObjetoLoja = o[0] if i % 2 == 0 else o[2]
		await _ate(func(): return loja.rede.cabe(_trecho(e), 0.0), 10.0)
		_por(p, e)
	for q in 60 * 25:
		await get_tree().process_frame
		var its := loja.rede.itens.values()
		for a in its.size():
			for b in a:
				perto = minf(perto, loja.rede._onde(its[a]).distance_to(loja.rede._onde(its[b])))
		if its.is_empty():
			break
	checar(ps.all(func(p): return p["onde"] == "gaiola"), "os dois lados passam pela junção (%d de 6)" % ps.filter(func(p): return p["onde"] == "gaiola").size())
	checar(perto > 0.3, "um de cada vez no cruzamento (o mais perto que chegaram: %.2f m)" % perto)


func _desvio() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_desvio", -2.25, -1.5], ["esteira_saida", -1.75, -1.5], ["esteira_saida", -2.25, -1.0, -90], ["gaiola_postal", -0.9, -1.5, 0, {"destino": "serra"}], ["gaiola_postal", -2.25, -0.25, 0, {"destino": "capital"}]])
	var r := loja.rede
	checar(r.vias_ligadas(o[1]) == [1, 3], "a alavanca só tem as vias que levam a algum lugar (%s)" % str(r.vias_ligadas(o[1])))
	var a := _pacote("serra")
	_por(a, o[0])
	await _ate(func(): return a["onde"] == "gaiola", 12.0)
	checar(a["lugar"] == "serra", "em frente: gaiola da serra")
	r.virar_desvio(o[1])
	var b := _pacote("capital")
	var c := _pacote("serra")
	_por(b, o[0], 0.5)
	await _quadros(50)
	_por(c, o[0], 0.0)
	await _ate(func(): return b["onde"] == "gaiola" and c["onde"] == "gaiola", 15.0)
	checar(b["lugar"] == "capital" and c["lugar"] == "capital", "alavanca virada: os dois vão pra direita")
	checar(Correio.fim_da_viagem(c, rng) == "voltou" and Correio.fim_da_viagem(b, rng) == "ok", "e o que foi pro lugar errado volta")


func _obra() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_reta", -2, -1.5], ["esteira_reta", -1, -1.5]])
	var ps := []
	for i in 4:
		var p := _pacote()
		ps.append(p)
		await _ate(func(): return loja.rede.cabe(_trecho(o[0]), 0.0), 10.0)
		_por(p, o[0])
	await _ate(func(): return loja.rede._ativos.is_empty(), 10.0)
	await _quadros(30)
	var em := func(x: ObjetoLoja) -> Array: return loja.rede.na_peca(x).map(func(i): return i.id)
	var na_ultima: Array = em.call(o[2])
	checar(na_ultima.size() == 2, "dois param na última reta (%d)" % na_ultima.size())
	checar(loja.abrir_obra(), "abre a Obra")
	await _quadros(3)
	var m := loja.modo_obra
	m._selecionar(o[2], false)
	m._levar_sel(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(1.0, 0, 0.0)))
	m._validar_sel()
	await _quadros(5)
	checar(em.call(o[2]) == na_ultima and _onde(ps[0]).distance_to(Vector3(1.0, 0.62, 0)) < 0.6, "arrastada e girada, ela leva os pacotes em cima")
	m.confirmar_selecao()
	await _quadros(40)
	checar(em.call(o[2]) == na_ultima and ps.all(func(p): return p["onde"] == "esteira"), "confirmou: continuam nela, todos na conta")
	m.historico.desfazer(loja)
	await _quadros(5)
	checar(loja.rede.mapa.bocas.filter(func(b): return b["liga"] >= 0).size() == 4 and em.call(o[2]) == na_ultima, "desfazer religa a linha com eles")
	m._selecionar(o[2], false)
	m._vender_selecao()
	await _quadros(40)
	checar(ps.all(func(p): return p["onde"] in ["esteira", "chao"]) and Correio.pacotes().size() >= 4 and ps.any(func(p): return p["onde"] == "chao") and loja.rede.itens.size() + ps.filter(func(p): return p["onde"] == "chao").size() == 4, "vendida com dois em cima: um passa pra esteira do lado, o outro desce pro chão (%s)" % str(ps.map(func(p): return p["onde"])))
	checar(ps.all(func(p): return p["onde"] != "chao" or loja.nav.livre(Correio.pos_de(p))), "num lugar em que dá pra chegar")
	m.fechar()
	await _quadros(20)
	loja.jogador.global_position = Vector3(-2, 0.05, -0.4)
	loja.jogador.esvaziar_mao()
	var na_reta: Array = em.call(o[1])
	checar(loja.construcao.levantar(o[1], loja.jogador), "levanta a reta com pacote em cima, a pé")
	await _quadros(30)
	checar(na_reta.size() > 0 and em.call(o[1]) == na_reta, "os pacotes vão junto na mão")
	loja.construcao.cancelar()
	loja.jogador.esvaziar_mao()
	await _quadros(30)
	checar(ps.all(func(p): return not Correio.pacote(p["id"]).is_empty()) and em.call(o[1]) == na_reta, "largou: tudo de volta")


func _comprar() -> void:
	await _abrir()
	await _montar([["esteira_entrada", -3, -1.5]])
	loja.abrir_obra()
	await _quadros(3)
	var m := loja.modo_obra
	var antes := Jogo.dinheiro
	checar(TelaComputador.pecas_do_grupo("esteiras").size() >= 9, "o catálogo da agência tem o grupo de esteiras (%d peças)" % TelaComputador.pecas_do_grupo("esteiras").size())
	checar(m.comprar("esteira_reta") and Jogo.dinheiro < antes, "compra uma reta")
	await _quadros(3)
	checar(_ligadas(loja.rede.mapa) == 1, "ela já nasce emendada na entrada")
	m.confirmar_selecao()
	await _quadros(2)
	m.comprar("esteira_curva")
	await _quadros(2)
	checar(_ligadas(loja.rede.mapa) == 2, "e a curva, na ponta da reta")
	var sel := m._sel
	m._arrastar_peca(Vector3(2.0, 0, 1.0))
	await _quadros(2)
	checar(_ligadas(loja.rede.mapa) == 1, "arrastada pra longe, solta")
	m._arrastar_peca(Vector3(-1.13, 0, -1.62))
	await _quadros(2)
	checar(_ligadas(loja.rede.mapa) == 2 and sel.global_position.distance_to(Vector3(-1.0, 0, -1.5)) < 0.02, "chegou perto da ponta: puxa pro encaixe (%s)" % sel.global_position)
	m.confirmar_selecao()
	m.fechar()
	await _quadros(10)
	Jogo.ramo = "burger"
	checar(TelaComputador.pecas_do_grupo("esteiras").is_empty(), "na lanchonete esse grupo não existe")
	Jogo.ramo = "correios"


func _na_mao() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_postal", -1.5, -1.5]])
	var j := loja.jogador
	var p := _pacote()
	loja.pegar_pacote(j, p)
	j.global_position = Vector3(-1.5, 0.05, -0.6)
	j.rotation.y = 0.0
	j.camera.rotation.x = -0.75
	await _quadros(4)
	var a: String = o[1].acao(j)
	checar(a == Dados.t("cor_acao_por_esteira"), "com o pacote na mão, mirando a esteira: %s" % a)
	o[1].interagir(j)
	await _quadros(30)
	checar(p["onde"] == "esteira" and j.mao_vazia(), "ele vai pra cima dela")
	await _ate(func(): return loja.rede._ativos.is_empty(), 8.0)
	var ali := _onde(p)
	j.global_position = Vector3(ali.x, 0.05, -0.6)
	await _quadros(4)
	checar(o[1].acao(j).begins_with(Dados.t("cor_acao_pegar", {"o": Correio.resumo(p)})), "mirando o pacote parado: %s" % o[1].acao(j))
	o[1].interagir(j)
	await _quadros(3)
	checar(p["onde"] == "mao" and j.segura("pacote") and loja.rede.itens.is_empty(), "pega de volta")
	checar(o[1].aceita_arremesso(j.segurando), "e a esteira apara um pacote arremessado")
	o[1].receber_arremesso(j.esvaziar_mao(), j)
	await _quadros(2)
	checar(p["onde"] == "esteira", "que cai em cima dela")


func _passagem() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_passagem", -1.5, -1.5], ["esteira_saida", -0.25, -1.5], ["gaiola_postal", 0.6, -1.5, 0, {"destino": "serra"}]])
	checar(loja.nav.livre(Vector3(-1.5, 0, -1.5)) and not loja.nav.livre(Vector3(-2.3, 0, -1.5)), "dá pra andar pelo meio da passagem, não pelas torres")
	var q := PhysicsRayQueryParameters3D.create(Vector3(-1.5, 0.4, -2.4), Vector3(-1.5, 0.4, -0.6), 1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	checar(loja.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "e nada barra o corpo ali")
	var p := _pacote()
	_por(p, o[0])
	var ys := []
	await _ate(func():
		if p["onde"] == "esteira":
			ys.append(_onde(p).y)
		return p["onde"] == "gaiola", 12.0)
	checar(p["onde"] == "gaiola" and ys.min() < -0.3, "o pacote vai por baixo do piso e sai do outro lado")


func _save() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -3, -1.5], ["esteira_serpentina", -1.75, -1.0]])
	var ps := []
	for i in 5:
		var p := _pacote("serra", "pronto" if i % 2 == 0 else "recebido")
		ps.append(p)
		await _ate(func(): return loja.rede.cabe(_trecho(o[0]), 0.0), 10.0)
		_por(p, o[0])
	await _quadros(100)
	loja.rede._conferir()
	var antes := {}
	for p in ps:
		antes[int(p["id"])] = _onde(p)
	Jogo.salvar()
	loja.guardar_soltos()
	loja.queue_free()
	loja = null
	await _quadros(5)
	Jogo.carregar()
	Jogo.fase = "fechada"
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await get_tree().process_frame
	var perto := 0
	for id: int in antes:
		if loja.rede.itens.has(id) and loja.rede._onde(loja.rede.itens[id]).distance_to(antes[id]) < 0.12:
			perto += 1
	checar(perto == 5, "fecha o jogo no meio do caminho e os cinco voltam onde estavam (%d)" % perto)
	await _ate(func(): return loja.rede._ativos.is_empty(), 20.0)
	checar(loja.rede.itens.size() == 5 and not _encavalados(), "e seguem viagem em fila")
	checar(loja.rede.mapa.pecas.size() == 2 and _ligadas(loja.rede.mapa) == 1, "com a linha ligada")
	# save sem a peça: o pacote não some
	for d: Dictionary in Jogo.layout["pecas"].duplicate():
		if str(d["id"]).begins_with("esteira"):
			Jogo.layout["pecas"].erase(d)
	loja.guardar_soltos()
	loja.queue_free()
	await _quadros(5)
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await _quadros(5)
	checar(antes.keys().all(func(id): return Correio.pacote(id).get("onde", "") == "chao"), "se a esteira não existe mais, eles aparecem no chão")


## Quem tinha a esteira de antes continua com ela pegando do balcão e deixando na mesa, mesmo solta no meio da sala.
func _antiga() -> void:
	await _abrir()
	Correio.estado().erase("esteiras")
	Jogo.layout["pecas"].append({"id": "esteira_postal", "pos": [-2.4, 0, 0.6]})
	loja.queue_free()
	await _quadros(5)
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await _quadros(5)
	checar(bool(Jogo.layout["pecas"][-1].get("bracos", false)), "a esteira de um save antigo ganha os braços")
	var p := _pacote("serra", "recebido")
	loja.por_no_balcao(p, loja.com_papel("balcao")[0])
	checar(await _ate(func(): return p["onde"] == "mesa", 12.0), "e leva do balcão pra mesa como sempre (%s)" % p["onde"])


## A equipe trabalha com a linha: o separador fica na mesa, a esteira traz o cru e leva o pronto.
func _equipe() -> void:
	await _abrir()
	await _montar([["esteira_entrada", -1.6, 1.25, 180], ["esteira_reta", -2.6, 1.25, 180], ["esteira_curva", -3.6, 1.25, 180], ["esteira_saida", -3.6, 0.5, 90], ["mesa_embalar", -3.6, -0.85, 90],
		["esteira_entrada", -3.6, -2.5, 90], ["esteira_curva", -3.6, -3.5, 90], ["esteira_reta", -2.6, -3.5], ["esteira_saida", -1.85, -3.5], ["gaiola_postal", -1.0, -3.5, 0, {"destino": "serra"}]])
	checar(_ligadas(loja.rede.mapa) == 6, "balcão, mesa e gaiola numa linha só (%d emendas)" % _ligadas(loja.rede.mapa))
	var f := Jogo.gerar_candidato(rng, "separador")
	for a in f.get("atributos", {}):
		f["atributos"][a] = 80.0
	Jogo.funcionarios.append(f)
	loja._criar_funcionario(f)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	var ps := []
	var andou := {}
	for i in 3:
		var p := _pacote("serra", "recebido", "p")
		ps.append(p)
		loja.por_no_balcao(p, loja.com_papel("balcao")[0])
	var ok := await _ate(func():
		for q in loja.funcionarios_nos:
			andou[q.estado] = true
		return ps.all(func(p): return p["onde"] == "gaiola" or p["etapa"] == "viagem"), 90.0)
	checar(ok, "o separador embala e a linha faz o resto (%s)" % str(ps.map(func(p): return p["onde"])))
	checar(not andou.has("levando_gaiola"), "sem andar até a gaiola nenhuma vez (%s)" % str(andou.keys()))


const MESA_DE_TRIAGEM := [["esteira_entrada", -2.0, -1.5], ["esteira_reta", -1.0, -1.5], ["esteira_triagem", 0, -1.5], ["esteira_saida", 0.75, -1.5], ["gaiola_postal", 1.6, -1.5, 0, {"destino": "serra"}],
	["esteira_saida", 0, -2.25, 90], ["gaiola_postal", 0, -3.1, 0, {"destino": "litoral"}], ["esteira_saida", 0, -0.75, -90], ["gaiola_postal", 0, 0.1, 0, {"destino": "capital"}]]


## A mesa de triagem: segura o pacote até alguém escolher, sabe aonde cada saída leva e aparta o que não bate.
func _triagem() -> void:
	await _abrir()
	var o := await _montar(MESA_DE_TRIAGEM)
	var r := loja.rede
	checar(_ligadas(r.mapa) == 5, "tudo emendado (%d)" % _ligadas(r.mapa))
	checar([1, 2, 3].map(func(v): return r.alcance(o[2], v)) == [["serra"], ["litoral"], ["capital"]], "em frente serra, à esquerda litoral, à direita capital")
	var ps := [_pacote("serra"), _pacote("litoral"), _pacote("capital")]
	for p in ps:
		await _ate(func(): return r.cabe(_trecho(o[0]), 0.0), 6.0)
		_por(p, o[0])
	checar(await _ate(func(): return r.na_vez(o[2]) != null, 8.0), "o primeiro para no meio da mesa")
	await _quadros(120)
	checar(r.na_vez(o[2]).p == ps[0] and r.fila_da(o[2]) == 3 and not _encavalados(), "e fica: ninguém escolheu ainda (%d na fila)" % r.fila_da(o[2]))
	checar(r.saidas_certas(o[2], ps[0]) == [1] and r.saidas_certas(o[2], ps[1]) == [2] and r.saidas_certas(o[2], ps[2]) == [3], "cada um tem a saída dele")
	for i in 3:
		await _ate(func(): return r.na_vez(o[2]) != null, 8.0)
		r.mandar(o[2], r.na_vez(o[2]), [1, 3, 2][i])
	checar(await _ate(func(): return ps.all(func(p): return p["onde"] == "gaiola"), 10.0), "os três saem")
	checar(ps.map(func(p): return p["lugar"]) == ["serra", "capital", "litoral"], "dois mandados trocados foram mesmo pra gaiola errada")
	Correio.por(ps[1], "van", "capital")
	checar(Correio.fim_da_viagem(ps[1], rng) == "voltou", "e pacote na rota errada volta")
	var p := _pacote("serra")
	p["selo"] = "litoral"
	_por(p, o[0])
	await _ate(func(): return r.na_vez(o[2]) != null, 8.0)
	checar(r.saidas_certas(o[2], p).is_empty() and Correio.nao_bate(p), "carimbo de um lugar e endereço de outro: nenhuma saída serve")
	r.apartar(o[2], r.na_vez(o[2]))
	checar(p["onde"] == "chao" and loja.nav.livre(Correio.pos_de(p) * Vector3(1, 0, 1)), "apartado, desce num lugar em que dá pra chegar")


## A tela: arrastar pra saída certa soma, a errada zera a sequência, a bandeja pega o carimbo trocado e, sem fila, ela fecha sozinha.
func _tela_triagem() -> void:
	await _abrir()
	var o := await _montar(MESA_DE_TRIAGEM)
	var r := loja.rede
	var j := loja.jogador
	var lista := ["serra", "litoral", "capital", "serra", "litoral"]
	var ps := lista.map(func(d): return _pacote(d))
	ps[3]["selo"] = "capital"  # este está carimbado errado
	var i := 0
	for p in ps:
		await _ate(func(): return r.cabe(_trecho(o[0]), 0.0), 8.0) if i < 3 else null
		if i < 3:
			_por(p, o[0])
		i += 1
	await _ate(func(): return r.na_vez(o[2]) != null, 8.0)
	checar((o[2] as PecaEsteira).acao(j).contains("3"), "a mesa chama pra triar: %s" % (o[2] as PecaEsteira).acao(j))
	var xp := Jogo.xp
	(o[2] as PecaEsteira).interagir(j)
	await _quadros(5)
	var tela: TelaCorreio = get_tree().get_first_node_in_group("palco_mini").tela
	var m := tela.palco.mini as MiniTriagem
	checar(m != null and m._it != null and m._it.some, "abre a triagem com o pacote da vez na mão")
	var empurra := func(v: int):
		m.ponta = m.centro() + Vector3(0, 0.05, 0)
		m.apertado = true
		m.apertar()
		m.ponta = MiniTriagem.PLACAS[v] if v > 0 else MiniTriagem.BANDEJA
		m.apertado = false
		m.soltar()
	empurra.call(1)
	checar(m.certos == 1 and m.seguidos == 1 and Jogo.xp > xp, "certo: soma e dá XP (%d)" % (Jogo.xp - xp))
	r.por(ps[3], _trecho(o[0]), 0.0)
	await _ate(func(): return m._it != null, 6.0)
	empurra.call(2)
	await _ate(func(): return m._it != null, 6.0)
	checar(m.seguidos == 2, "sequência de 2 (%d)" % m.seguidos)
	empurra.call(1)  # capital mandado pra serra
	checar(m.errados == 1 and m.seguidos == 0, "saída errada zera a sequência")
	await _ate(func(): return m._it != null, 6.0)
	checar(m._it != null and m._it.p == ps[3], "chega o do carimbo trocado")
	empurra.call(0)
	checar(m.certos == 3 and ps[3]["etapa"] == "recebido" and ps[3]["selo"] == "", "na bandeja: volta pra levar carimbo novo")
	checar(TelaCorreio.passos_de(ps[3]) == ["carimbo"] or TelaCorreio.passos_de(ps[3]).has("carimbo"), "e na mesa é só carimbar de novo")
	checar(await _ate(func(): return not loja.tem_tela_aberta(), 12.0), "acabou a fila, a tela fecha sozinha")
	checar(not (o[2] as PecaEsteira).em_uso() and r.pressa == 1.0, "e a mesa fica livre")
	checar(await _ate(func(): return ps[2]["onde"] == "gaiola", 6.0) and ps[2]["lugar"] == "serra", "o erro foi parar na gaiola errada de verdade")
	r.por(ps[4], _trecho(o[0]), 0.0)
	await _ate(func(): return r.na_vez(o[2]) != null, 8.0)
	(o[2] as PecaEsteira).interagir(j)
	await _quadros(5)
	tela = get_tree().get_first_node_in_group("palco_mini").tela
	tela.fechar()
	await _quadros(30)
	checar(r.na_vez(o[2]) != null and not r.na_vez(o[2]).some and not (o[2] as PecaEsteira).em_uso(), "sair no meio devolve o pacote pra mesa")


## O desviador automático: lê o carimbo, suja, erra mais e para; limpo, volta. E só cabem dois.
func _leitor() -> void:
	await _abrir()
	var o := await _montar([["esteira_entrada", -2.0, -1.5], ["esteira_reta", -1.0, -1.5], ["esteira_auto", -0.25, -1.5], ["esteira_saida", 0.25, -1.5], ["gaiola_postal", 1.1, -1.5, 0, {"destino": "serra"}],
		["esteira_saida", -0.25, -2.0, 90], ["gaiola_postal", -0.25, -2.85, 0, {"destino": "litoral"}]])
	var r := loja.rede
	r._rng.seed = 3
	var certo := 0
	for k in 12:
		var p := _pacote(["serra", "litoral"][k % 2])
		await _ate(func(): return r.cabe(_trecho(o[0]), 0.0), 8.0)
		_por(p, o[0])
		p["teste"] = true
	await _ate(func(): return Correio.em("gaiola").filter(func(p): return p.has("teste")).size() == 12, 40.0)
	for p in Correio.em("gaiola"):
		certo += 1 if p.has("teste") and p["lugar"] == p["selo"] else 0
	checar(certo >= 11, "limpo, manda cada um pro seu lugar (%d de 12)" % certo)
	checar(RedeEsteiras.sujeira(o[2]) > 0.2, "e vai sujando (%.0f%%)" % (RedeEsteiras.sujeira(o[2]) * 100.0))
	o[2].get_meta("dados")["sujeira"] = 1.0
	checar(RedeEsteiras.erro_do_leitor(o[2]) >= 0.29, "sujo, erraria quase um em cada três")
	var p := _pacote("litoral")
	_por(p, o[0])
	await _quadros(400)
	checar(p["onde"] == "esteira" and r.na_vez(o[2]) != null, "cheio de poeira ele para, com o pacote na mesa")
	checar((o[2] as PecaEsteira).acao(loja.jogador).contains("100"), "e pede limpeza: %s" % (o[2] as PecaEsteira).acao(loja.jogador))
	(o[2] as PecaEsteira).interagir(loja.jogador)
	await _quadros(5)
	var tela: TelaCorreio = get_tree().get_first_node_in_group("palco_mini").tela
	var m := tela.palco.mini as MiniSensor
	m.apertado = true
	for k in 700:
		if m.terminou:
			break
		var alvo: Vector3 = m._poeira[0][0].position
		tela.palco._por_mouse = true
		m.ponta = alvo + Vector3(0.03 * (1 if k % 2 == 0 else -1), 0, 0)
		m.andar(0.016)
	checar(m.terminou, "esfregou, limpou")
	checar(await _ate(func(): return p["onde"] == "gaiola", 12.0) and p["lugar"] == "litoral", "e a linha volta a andar")
	await _ate(func(): return not loja.tem_tela_aberta(), 4.0)
	loja.abrir_obra()
	await _quadros(5)
	var d := Jogo.dinheiro
	checar(loja.modo_obra.comprar("esteira_auto"), "compra o segundo")
	loja.modo_obra.confirmar_selecao()
	var gastou := d - Jogo.dinheiro
	checar(not loja.modo_obra.comprar("esteira_auto") and Jogo.dinheiro == d - gastou, "o terceiro a loja não vende (e não cobra)")


## Sem o jogador, alguém da equipe para na mesa de triagem e dá conta da fila.
func _equipe_triagem() -> void:
	await _abrir()
	var o := await _montar(MESA_DE_TRIAGEM + [["mesa_embalar", 3.4, 0.4, -90]])
	var f := Jogo.gerar_candidato(rng, "separador")
	for a in f.get("atributos", {}):
		f["atributos"][a] = 95.0
	Jogo.funcionarios.append(f)
	loja._criar_funcionario(f)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	var ps := []
	for d in ["serra", "litoral", "capital", "litoral"]:
		var p := _pacote(d)
		ps.append(p)
		await _ate(func(): return loja.rede.cabe(_trecho(o[0]), 0.0), 20.0)
		_por(p, o[0])
	checar(await _ate(func(): return ps.all(func(p): return p["onde"] == "gaiola"), 60.0), "a fila toda foi pra gaiola (%s)" % str(ps.map(func(p): return p["onde"])))
	var bons := ps.filter(func(p): return p["lugar"] == p["selo"]).size()
	checar(bons >= 3, "quase tudo no lugar certo (%d de 4)" % bons)
	checar(await _ate(func(): return not (o[2] as PecaEsteira).em_uso(), 15.0), "e depois vai cuidar da vida")


func _custo() -> void:
	await _abrir("cor_bairro")
	var pecas := []
	for l in 4:
		var z := -3.25 + l * 0.75
		pecas.append_array([["esteira_entrada", -3.75, z], ["esteira_postal", -2.25, z], ["esteira_postal", -0.25, z], ["esteira_reta", 1.25, z], ["esteira_reta", 2.25, z]])
	var o := await _montar(pecas)
	var n := 0
	for l in 4:
		for k in 10:
			var x := k * 0.55
			var i := l * 5
			for q in 5:
				var t := _trecho(o[i + q])
				if x < t.comp:
					_por(_pacote(["serra", "capital", "litoral"][n % 3], "pronto", ["p", "m", "g"][n % 3]), o[i + q], x)
					break
				x -= t.comp
			n += 1
	await _quadros(2)
	var r := loja.rede
	checar(r.itens.size() == 40, "%d pacotes em %d peças" % [r.itens.size(), o.size()])
	r.set_process(false)
	var t0 := Time.get_ticks_usec()
	var andou := 0
	for k in 60:
		r._process(1.0 / 60.0)
		andou = maxi(andou, r.movidos)
	var andando := (Time.get_ticks_usec() - t0) / 60.0
	await _ate(func(): r._process(1.0 / 60.0); return r._ativos.is_empty(), 30.0)
	t0 = Time.get_ticks_usec()
	for k in 240:
		r._process(1.0 / 60.0)
	var parado := (Time.get_ticks_usec() - t0) / 240.0
	t0 = Time.get_ticks_usec()
	r.refazer()
	var religar := Time.get_ticks_usec() - t0
	r.set_process(true)
	var desenhos: int = r._grupos.values().filter(func(g): return g.visible).size() + 2 + [r._luzes, r._setas].filter(func(x): return x.visible).size()
	print("    andando (%d): %.0f us por quadro; parados: %.0f us; religar tudo: %.1f ms; %d desenhos" % [andou, andando, parado, religar / 1000.0, desenhos])
	checar(andando < 1500.0, "andar 40 pacotes custa menos de 1,5 ms por quadro aqui")
	checar(parado < 120.0, "parados não custam quase nada")
	checar(desenhos <= 12, "tudo em %d desenhos" % desenhos)
	checar(o.all(func(x): return x.find_children("*", "RigidBody3D", true, false).is_empty()), "sem física por pacote")
