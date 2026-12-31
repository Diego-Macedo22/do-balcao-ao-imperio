extends Node
## Mundo vivo: toda missão começa, anda e paga; todo evento começa, acaba dos dois jeitos e limpa o que pôs; salvar e viajar
## no meio não perde nada; todo ponto da rua é um lugar onde se cabe em pé.
## godot --headless --path . res://tests/teste_mundo_vivo.tscn -- [regras | rua | eventos | viagem | terrenos] [ramo]

const RAMOS := ["lanchonete", "esportes", "tecnologia", "geek", "roupas", "salao"]

var ok := 0
var falhas := 0
var l: Loja


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func quadros(n: int) -> void:
	for k in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _nova(ramo: String, cidade: bool) -> void:
	if is_instance_valid(l):
		remove_child(l)
		l.free()
	Dados.config["cidade"] = {"ligada": cidade, "perto": 170.0}
	Jogo.novo_jogo("mina", false, ramo, {"preparo": "pronta"})
	Jogo.dia = 3
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 5000.0


func _abrir(ramo: String, cidade: bool) -> void:
	_nova(ramo, cidade)
	l = Negocio.nova_loja()
	add_child(l)
	await quadros(4)
	if is_instance_valid(l.tutorial):
		l.tutorial.queue_free()
	await quadros(2)


func _ready() -> void:
	seed(7)
	Jogo.caminho_save = "user://teste_mundo_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://teste_mundo_lab_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	var parte: String = args[0] if args.size() > 0 else "regras"
	var ramos: Array = [args[1]] if args.size() > 1 else ["lanchonete", "esportes"]
	match parte:
		"regras": _regras()
		"rua":
			for r: String in ramos:
				await _rua(r)
		"eventos":
			for r: String in ramos:
				await _eventos(r)
		"viagem": await _viagem()
		"terrenos": await _terrenos()
	if is_instance_valid(l):
		remove_child(l)
		l.free()
	for s in [Jogo.caminho_save, Laboratorio.save]:
		if FileAccess.file_exists(s):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(s))
	print("MUNDO VIVO (%s): %d ok, %d falhas" % [parte, ok, falhas])
	get_tree().quit(1 if falhas > 0 else 0)


# --- Só as regras, sem loja ------------------------------------------------------------------------

func _regras() -> void:
	var m: Dictionary = Missoes.dados()["missoes"]
	checar(m.size() >= 24, "24 missões ou mais (%d)" % m.size())
	for r in RAMOS:
		checar(m.values().filter(func(x): return x["ramos"] == [r]).size() >= 4, "4 missões só de " + r)
	checar(m.values().filter(func(x): return (x["ramos"] as Array).has("todos")).size() >= 6, "6 missões da cidade")
	for id: String in m:
		for k in ["", "_pede", "_fim"]:
			checar(Dados.textos.has("mv_" + id + k), "texto mv_%s%s" % [id, k])
		checar(Visuais.icone(Missoes.icone(id)) != null and Visuais.icone("pino_" + Missoes.icone(id)) != null, "ícone e pino de " + id)
		var g := Missoes.gente(str(m[id]["quem"]))
		checar(not g.is_empty() and Visuais.existe("personagem", str(ClientesFixos.por_id(m[id]["quem"]).get("modelo", g["modelo"])) if g["modelo"] == "fixo" else str(g["modelo"])), "gente de " + id)
	for id: String in Missoes.figurinhas():
		checar(Missoes.imagem(id) != null and Missoes.pontos()["figurinhas"].has(id) and Missoes.pontos()["lugares"].has(id) and Dados.textos.has("mv_fig_%s_pista" % id), "figurinha " + id)
	checar(Missoes.figurinhas().size() == 20, "20 figurinhas")
	for ramo: String in RAMOS:  # inclusive o que ainda está em obras
		_nova(ramo, false)
		var antes := ok
		checar(Jogo.ramo == ramo, "partida de " + ramo)
		var antes_dia := Jogo.dia
		Jogo.dia = 0
		checar(Missoes.ofertas().is_empty(), "nada no Dia 0")
		Jogo.dia = antes_dia
		Jogo.nivel = 10
		for id: String in m:
			if Missoes.vale_aqui(m[id]["ramos"]):
				_missao(ramo, id)
		_dias(ramo)
		_desafios(ramo)
		_album(ramo)
		print("  %s: %d checagens" % [ramo, ok - antes])


## Aceita, faz o que ela pede e confere que pagou uma vez só.
func _missao(ramo: String, id: String) -> void:
	var nome := "%s/%s" % [ramo, id]
	var o: Dictionary = Missoes.def(id)["obj"]
	var a := Missoes.aceitar(id, Missoes.sortear_ponto("calcada", RandomNumberGenerator.new(), Vector3.ZERO, 14, 45))
	checar(not a.is_empty() and Missoes.seguida() == a, nome + ": começa e já é a seguida")
	checar(Missoes.objetivo(a) != "" and not Missoes.objetivo(a).begins_with("mv_") and not Missoes.objetivo(a).contains("{"), nome + ": objetivo escrito: " + Missoes.objetivo(a))
	var dinheiro := Jogo.dinheiro
	var xp := Jogo.xp
	var tipo := str(o["tipo"])
	match tipo:
		"entrega":
			checar(float(a["resta"]) > 25.0 and Missoes.destino(a) == a["alvo"], nome + ": tem tempo e destino")
			Missoes.passar_tempo(5.0)
			Missoes.concluir(id)
		"achar":
			Missoes.achou(id)
			checar(a["etapa"] == "voltar" and Missoes.destino(a) == a["p"], nome + ": achou, agora volta")
			Missoes.concluir(id)
		"foto", "ajudar":
			checar(not Missoes.destino(a).is_empty(), nome + ": tem lugar")
			Missoes.concluir(id)
		"pontos":
			checar((a["pontos"] as Array).size() == Missoes.meta(id), nome + ": um ponto pra cada")
			for p: Array in (a["pontos"] as Array).duplicate():
				Missoes.visitou(id, p)
		_:
			var d := {"nota": 5.0, "id": str(o.get("chave", "x")), "setor": str(o.get("setor", "")), "ramo": Jogo.ramo}
			if tipo == "atender" and float(o.get("nota", 0)) > 1.0:
				Missoes.contar("atender", {"nota": 0.5})
				checar(int(a["n"]) == 0, nome + ": nota baixa não conta")
			for k in Missoes.meta(id):
				checar(not Missoes.ativa(id).is_empty(), nome + ": só acaba na meta")
				Missoes.contar(tipo, d)
	checar(Missoes.ativa(id).is_empty(), nome + ": acabou")
	checar(Jogo.dinheiro > dinheiro or Jogo.xp > xp, nome + ": pagou")
	checar(not Missoes.pode(id), nome + ": não volta no mesmo dia")
	checar(Missoes.concluir(id) == "", nome + ": não paga duas vezes")


## Vinte dias seguidos: nunca mais de 4 na rua, nunca mais de 2 da cidade, ninguém em dois lugares.
func _dias(ramo: String) -> void:
	var viu := {}
	var eventos := {}
	var anterior := ""
	Missoes.estado()["feitas"].clear()
	for d in range(3, 33):
		Jogo.dia = d
		var o := Missoes.ofertas()
		checar(o.size() >= 1 and o.size() <= 4, "%s dia %d: de 1 a 4 na rua (%d)" % [ramo, d, o.size()])
		checar(o.filter(func(x): return (Missoes.def(x["id"])["ramos"] as Array).has("todos")).size() <= 2, "%s dia %d: até 2 da cidade" % [ramo, d])
		checar(o == Missoes.ofertas(), "as mesmas o dia todo")
		for x: Dictionary in o:
			viu[x["id"]] = true
			for y: Dictionary in o:
				checar(x == y or Missoes.lugar(x["p"]).distance_to(Missoes.lugar(y["p"])) > 5.0, "%s: gente espalhada" % ramo)
		var e := str(Missoes.evento_de_hoje()["id"])
		checar(e == "" or e != anterior, "evento não repete no dia seguinte")
		anterior = e
		eventos[e] = true
	checar(viu.size() >= 8, "%s: %d missões diferentes em 30 dias" % [ramo, viu.size()])
	checar(eventos.size() >= 6, "%s: %d eventos diferentes em 30 dias" % [ramo, eventos.size()])


func _desafios(ramo: String) -> void:
	for d in range(33, 53):
		Jogo.dia = d
		var l3 := Missoes.diarios()
		checar(l3.size() == 3, "%s dia %d: 3 desafios" % [ramo, d])
		checar(l3 == Missoes.diarios(), "desafio não troca no meio do dia")
		for x: Dictionary in l3 + [Missoes.semanal()]:
			var t := Missoes.nome_desafio(x)
			checar(not t.contains("mv_") and not t.contains("{") and int(x["m"]) > 0, "desafio escrito: " + t)
	Jogo.dia = 60
	var x: Dictionary = Missoes.diarios()[0]
	var q := Missoes._def_desafio(x)
	var dinheiro := Jogo.dinheiro
	Missoes.contar(str(q["conta"]), {"nota": 5.0, "id": str(q["filtro"].get("id", "")), "setor": str(x.get("setor", "")), "n": int(x["m"])})
	checar(bool(x["ok"]) and Jogo.dinheiro + Jogo.xp > dinheiro, "%s: desafio cumprido paga" % ramo)


func _album(ramo: String) -> void:
	Missoes.estado()["album"] = []
	Missoes.estado()["paginas"] = []
	var antes := Jogo.encomendas.size()
	for id: String in Missoes.figurinhas():
		checar(Missoes.ganhar_figurinha(id) and not Missoes.ganhar_figurinha(id), "%s: ganha uma vez só (%s)" % [ramo, id])
	checar((Missoes.estado()["paginas"] as Array).size() == 4, "%s: as quatro páginas" % ramo)
	checar(Jogo.encomendas.size() == antes + 4, "%s: um enfeite por página" % ramo)
	for pg: Dictionary in Missoes.dados()["album"]:
		checar(Dados.construcao["pecas"].has(pg["premio"]["movel"]) if Dados.construcao.has("pecas") else true, "enfeite existe: " + str(pg["premio"]["movel"]))


# --- Com a cidade de verdade -----------------------------------------------------------------------

func _ir(p: Vector3) -> void:
	l.jogador.global_position = p + Vector3(0, 0.15, 0)
	l.jogador.velocity = Vector3.ZERO
	l.mundo_vivo.passo(0.25)
	l.mundo_vivo.passo(0.25)


func _coisa(papel: String, id: String) -> CoisaMissao:
	return l.mundo_vivo._coisas.get("%s:%s" % [papel, id])


func _rua(ramo: String) -> void:
	await _abrir(ramo, true)
	checar(l.cidade != null and l.mundo_vivo.ativo(), ramo + ": cidade montada e mundo ligado")
	_pontos_livres(ramo)
	var mv := l.mundo_vivo
	mv.passo(0.25)
	checar(mv._coisas.size() == Missoes.ofertas().size() and mv._coisas.size() >= 2, "%s: um pino pra cada pessoa (%d)" % [ramo, mv._coisas.size()])
	checar(mv.no_mapa().size() == mv._coisas.size(), "os mesmos pinos no mapa")
	var t0 := Time.get_ticks_usec()
	for k in 400:
		mv.passo(0.0)
	var cada := (Time.get_ticks_usec() - t0) / 400.0
	print("  relógio parado: %.0f us por passo (4 por segundo)" % cada)
	checar(cada < 2000.0, "o relógio é leve (%.0f us)" % cada)
	# conversa: recusar e aceitar
	var o: Dictionary = Missoes.ofertas()[0]
	var c := _coisa("oferta", o["id"])
	_ir(c.global_position + Vector3(1, 0, 0))
	checar(c.corpo != null and c.corpo.find_children("*", "Area3D", true, false).size() + c.corpo.find_children("*", "StaticBody3D", true, false).size() >= 1, "a pessoa tem corpo de perto")
	mv.falar_com(c)
	await quadros(2)
	checar(l._tela_aberta is TelaConversa and get_tree().paused, "conversa abre com a loja parada")
	(l._tela_aberta as TelaConversa).find_child("AgoraNao", true, false).pressed.emit()
	await get_tree().create_timer(0.6, true).timeout
	checar(not l.tem_tela_aberta() and Missoes.ativas().is_empty() and not get_tree().paused, "agora não: nada muda")
	# cada tipo de missão que se faz na rua
	var feitos := {}
	for id: String in Missoes.dados()["missoes"]:
		var tipo := str(Missoes.def(id)["obj"]["tipo"])
		if not Missoes.vale_aqui(Missoes.def(id)["ramos"]) or not tipo in ["entrega", "achar", "foto", "pontos", "ajudar"] or int(feitos.get(tipo, 0)) >= 2:
			continue
		feitos[tipo] = int(feitos.get(tipo, 0)) + 1
		var antes := Jogo.dinheiro + Jogo.xp
		CmdMundoVivo.iniciar(l, id)
		await quadros(2)
		mv.passo(0.25)
		checar(mv.alvo() != null and mv.cartao.visible or tipo == "ajudar", "%s: seta na HUD" % id)
		match tipo:
			"entrega":
				checar(is_instance_valid(mv._pacote), id + ": a caixa vai na frente dos olhos")
				_ir(_coisa("entregar", id).global_position + Vector3(1, 0, 0))
				mv.falar_com(_coisa("entregar", id))
			"achar":
				var k := _coisa("coisa", id)
				_ir(k.global_position + Vector3(1, 0, 0))
				checar(k.corpo != null and k.pino == null, id + ": o objeto está lá, sem entregar o lugar")
				mv.pegar_coisa(k)
				mv.passo(0.25)
				checar(_coisa("coisa", id) == null and _coisa("devolver", id) != null, id + ": achou, falta devolver")
				mv.falar_com(_coisa("devolver", id))
			"foto":
				mv.tirar_foto(id)
			"pontos":
				for p: Array in (Missoes.ativa(id)["pontos"] as Array).duplicate():
					_ir(Missoes.lugar(p))
			"ajudar":
				await quadros(2)
				checar(l._tela_aberta is TelaDesafio, id + ": abre o joguinho")
				await _vencer(l._tela_aberta)
		await quadros(3)
		checar(Missoes.ativa(id).is_empty() and Jogo.dinheiro + Jogo.xp > antes, "%s: cumprida andando na rua (%s)" % [id, tipo])
		if l.tem_tela_aberta():
			checar(l._tela_aberta is TelaConversa, id + ": agradece")
			l.fechar_tela()
		mv.passo(0.25)
		checar(mv._coisas.keys().all(func(x): return not str(x).ends_with(":" + id)), id + ": não sobra nada na rua")
	checar(feitos.size() == 5, "%s: os cinco jeitos de missão de rua" % ramo)
	checar(not is_instance_valid(mv._pacote) or mv._pacote.is_queued_for_deletion(), "a caixa sai da mão")
	# tempo da entrega
	var ent: String = Missoes.dados()["missoes"].keys().filter(func(i): return Missoes.vale_aqui(Missoes.def(i)["ramos"]) and Missoes.def(i)["obj"]["tipo"] == "entrega")[0]
	CmdMundoVivo.iniciar(l, ent)
	var din := Jogo.dinheiro
	Missoes.ativa(ent)["resta"] = 0.1
	mv.passo(0.25)
	checar(Missoes.ativa(ent).is_empty() and Jogo.dinheiro == din, "acabou o tempo: some sem multa")
	# figurinha andando
	var fig: String = Missoes.figurinhas_que_faltam()[0]
	var lugar := Missoes.lugar(Missoes.pontos()["figurinhas"][fig])
	_ir(lugar + Vector3(8, 0, 0))
	checar(mv._figs.has(fig), "a figurinha aparece de perto")
	_ir(lugar)
	checar(Missoes.album().has(fig) and not mv._figs.has(fig), "passou por cima, ganhou")
	# salvar no meio e voltar
	CmdMundoVivo.iniciar(l, ent)
	Missoes.ativa(ent)["resta"] = 33.0
	Missoes.contar("atender", {"nota": 5.0})
	var album := Missoes.album().size()
	var des := JSON.stringify(Missoes.diarios())
	Jogo.salvar()
	var gravado := FileAccess.get_file_as_string(Jogo.caminho_save)
	remove_child(l)
	l.free()
	Jogo.novo_jogo("mina")  # grava por cima: o save do meio volta logo abaixo
	checar(Missoes.ativas().is_empty(), "partida nova começa limpa")
	FileAccess.open(Jogo.caminho_save, FileAccess.WRITE).store_string(gravado)
	Jogo.carregar()
	l = Negocio.nova_loja()
	add_child(l)
	await quadros(4)
	l.mundo_vivo.passo(0.0)
	checar(absf(float(Missoes.ativa(ent).get("resta", 0)) - 33.0) < 3.0 and _coisa("entregar", ent) != null, "recarregou com a entrega no meio (%s)" % Missoes.ativa(ent).get("resta", 0))
	checar(Missoes.album().size() == album and _parecido(des, JSON.stringify(Missoes.diarios())), "álbum e desafios voltam iguais")
	_telas(ramo)
	await quadros(2)
	l.fechar_tela()


func _parecido(a: String, b: String) -> bool:
	return JSON.stringify(JSON.parse_string(a)) == JSON.stringify(JSON.parse_string(b))


func _telas(ramo: String) -> void:
	for aba in ["missoes", "hoje", "album"]:
		TelaMissoes.aba = aba
		l.mundo_vivo.abrir_missoes()
		checar(l._tela_aberta is TelaMissoes and (l._tela_aberta as TelaMissoes)._corpo.get_child_count() >= 2, "%s: aba %s" % [ramo, aba])


## Cabe uma pessoa em pé em todo ponto, com chão embaixo.
func _pontos_livres(ramo: String) -> void:
	var espaco := l.get_world_3d().direct_space_state
	var c := CapsuleShape3D.new()
	c.radius = 0.28
	c.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = 1
	var fora: bool = is_instance_valid(l.rival) and Cidade.origem != "loja"  # na filial o prédio do Bigode sai do lugar (Rival.montar + Loja._montar_rival)
	var ruins := []
	var todos: Array = Missoes.pontos()["calcada"] + Missoes.pontos()["canto"] + Missoes.pontos()["lugares"].values() + Missoes.pontos()["figurinhas"].values()
	for p: Array in todos:
		var v := Missoes.lugar(p)
		q.transform = Transform3D(Basis(), v + Vector3(0, 1.0, 0))
		var chao := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(v + Vector3(0, 0.6, 0), v - Vector3(0, 0.5, 0), 1))
		var presos := espaco.intersect_shape(q, 4).filter(func(r): return not l.mundo_vivo.is_ancestor_of(r["collider"]) and not (fora and l.rival.is_ancestor_of(r["collider"])))
		if not presos.is_empty() or chao.is_empty() or absf((chao["position"] as Vector3).y - v.y) > 0.15:
			ruins.append(p)
			if OS.get_cmdline_user_args().has("detalhe"):
				for r in espaco.intersect_shape(q, 3):
					print("   ", p, " preso em ", l.get_path_to(r["collider"]))
	checar(ruins.is_empty(), "%s: %d de %d pontos presos ou no ar: %s" % [ramo, ruins.size(), todos.size(), ruins.slice(0, 4)])
	for t: String in Imperio.terrenos():  # de qualquer loja da rede tem gente por perto
		if l.cidade.marcadores.has(t):
			var de: Vector3 = Cidade.da_matriz().affine_inverse() * (l.cidade.marcadores[t]["pos"] as Vector3)
			var n := (Missoes.pontos()["calcada"] as Array).filter(func(p): return Vector2(float(p[0]) - de.x, float(p[2]) - de.z).length() < 70.0).size()
			checar(n >= 6, "terreno %s: %d calçadas a menos de 70 m" % [t, n])


## Joga de verdade, com os mesmos botões do toque.
func _vencer(t: TelaDesafio) -> void:
	for k in 900:
		await get_tree().process_frame
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			return
		if not t.jogando:
			continue
		if t.modo == "bomba":
			if not t._segura:
				t.segurar(true)
			elif t.cheio >= (t.faixa.x + t.faixa.y) / 2.0 - 0.02:
				t.segurar(false)
		else:
			t._apertou(t.ordem[t.feito])


# --- Eventos ---------------------------------------------------------------------------------------

func _eventos(ramo: String) -> void:
	await _abrir(ramo, false)
	var mv := l.mundo_vivo
	Jogo.fase = "aberta"
	l._proximo_cliente = 9999.0
	l.jogador.global_position = l.porta_entrada
	Missoes.estado()["evento"] = {"dia": Jogo.dia, "id": "", "hora": 0.0, "fim": true}
	var nos := l.get_child_count()
	for id: String in Missoes.dados()["eventos"]:
		for venceu in [true, false]:
			var nome := "%s/%s/%s" % [ramo, id, "vence" if venceu else "acaba o tempo"]
			var xp := Jogo.xp + 100000 * Jogo.nivel
			mv.comecar_evento(id)
			var e := mv.evento
			await quadros(3)
			mv.passo(0.25)
			checar(mv.evento == e and mv.cartao.visible, nome + ": começou e está na HUD")
			if mv.evento == null:
				continue
			checar(e.texto() != "" and not e.texto().contains("{") and not e.texto().contains("mv_"), nome + ": objetivo escrito")
			if id == "queda_luz":
				checar(not l._luzes_acesas, nome + ": apagou")
			if venceu:
				await _ganhar(id, e)
				checar(Jogo.xp + 100000 * Jogo.nivel > xp, nome + ": pagou")
			else:
				e.resta = 0.1
				mv.passo(0.25)
			await quadros(3)
			if id == "queda_luz":
				await get_tree().create_timer(1.2).timeout  # a lâmpada pisca antes de firmar
			checar(mv.evento == null, nome + ": terminou")
			checar(not is_instance_valid(e), nome + ": saiu da loja")
			checar(l._luzes_acesas, nome + ": luz acesa")
			checar(bool(Missoes.evento_de_hoje()["fim"]), nome + ": só um por dia")
			if l.tem_tela_aberta():
				checar(false, nome + ": tela esquecida aberta")
				l.fechar_tela()
			for c in l.clientes.duplicate():
				l.cliente_saiu(c)
				c.queue_free()
			await quadros(1)
	print("  nós na loja: %d antes, %d depois" % [nos, l.get_child_count()])
	# começa sozinho na hora, uma vez só, e acaba junto com o expediente
	Missoes.estado()["evento"] = {"dia": Jogo.dia, "id": "cachorro", "hora": 0.3, "fim": false}
	l.tempo_dia = 0.2 * float(Dados.cfg("duracao_dia_segundos", 240))
	mv.passo(0.25)
	checar(mv.evento == null, "antes da hora, nada")
	l.tempo_dia = 0.35 * float(Dados.cfg("duracao_dia_segundos", 240))
	l.jogador.global_position = l.porta_entrada
	mv.passo(0.25)
	checar(mv.evento != null, "na hora certa começa sozinho")
	Jogo.fase = "fechando"
	mv.passo(0.25)
	checar(mv.evento == null, "fechou a loja, acabou o evento")
	Jogo.fase = "aberta"
	mv.passo(0.25)
	checar(mv.evento == null, "e não volta no mesmo dia")
	# no Dia 0 e no tutorial, nunca
	Jogo.dia = 0
	Missoes.estado()["evento"] = {"dia": 0, "id": "cachorro", "hora": 0.0, "fim": false}
	mv.passo(0.25)
	checar(mv.evento == null and mv._coisas.is_empty(), "nada no Dia 0")
	Jogo.dia = 3


## Ganha o evento do jeito que o jogador ganha.
func _ganhar(id: String, e: EventoVivo) -> void:
	match id:
		"moedas":
			await get_tree().create_timer(2.6).timeout
			for k in 40:
				if not is_instance_valid(e) or e.alvo() == null:
					break
				var p: Vector3 = e.alvo()
				l.jogador.global_position = Vector3(p.x, 0.05, p.z)
				await quadros(2)
		"cachorro":
			for k in 3:
				e._carinho(l.jogador)
				await quadros(6)
		"queda_luz", "desafio_rua":
			e._abrir()
			await quadros(1)
			await _vencer(l._tela_aberta)
		"feira":
			checar(e.ofertas.size() == 3, "feira com três ofertas")
			var dinheiro := Jogo.dinheiro
			checar(e.comprar(0) and Jogo.dinheiro < dinheiro and not e.comprar(0), "compra uma vez, pela metade")
			e._abrir()
			await quadros(1)
			l.fechar_tela()
			e.resta = 0.1
			l.mundo_vivo.passo(0.25)
		"influenciador":
			e._pose(l.jogador)
			var n: float = e.n
			e._pose(l.jogador)
			checar(n > 0.0 and e.n == n, "a pose tem descanso")
			for k in 6:
				Missoes.contar("atender", {"nota": 5.0})
		_:
			for k in 24:
				l.mundo_vivo.passo(0.25)
			checar(l.clientes.size() >= 1, "%s: trouxe gente (%d)" % [id, l.clientes.size()])
			for k in e.meta:
				Missoes.contar("atender", {"nota": 4.0})


# --- Viagem ----------------------------------------------------------------------------------------

func _viagem() -> void:
	await _abrir("lanchonete", true)
	var id := _outra_unidade()
	checar(id != "", "abriu a segunda loja")
	if id == "":
		return
	CmdMundoVivo.iniciar(l, _da_cidade())
	var a: Dictionary = Missoes.seguida().duplicate(true)
	l.mundo_vivo.passo(0.25)
	var alvo_antes: Vector3 = l.mundo_vivo.alvo()
	var matriz_antes := Cidade.da_matriz().affine_inverse() * alvo_antes
	Jogo.fase = "aberta"
	l.mundo_vivo.comecar_evento("cachorro")
	await quadros(3)
	var velha := l
	Viagem.ir(l, id, true)
	for k in 1500:
		await get_tree().process_frame
		for f in get_children():
			if f is Loja and f != velha and not f.is_queued_for_deletion() and f.pronta:
				l = f
		if l != velha and not is_instance_valid(Viagem._indo):
			break
	await quadros(4)
	checar(l != velha and Imperio.atual() == id, "chegou na outra loja")
	checar(l.mundo_vivo.evento == null and bool(Missoes.evento_de_hoje()["fim"]), "o evento da outra loja acabou na viagem")
	checar(Missoes.seguida().get("id", "") == a["id"], "a missão veio junto")
	l.mundo_vivo.passo(0.25)
	var agora: Variant = l.mundo_vivo.alvo()
	checar(agora != null and (Cidade.da_matriz().affine_inverse() * (agora as Vector3)).distance_to(matriz_antes) < 0.5, "o alvo é o mesmo lugar da cidade")
	checar(agora != null and (agora as Vector3).distance_to(alvo_antes) > 5.0, "e mudou de lugar em volta desta loja")
	var perto := Missoes.ofertas().map(func(o): return int(Missoes.lugar(o["p"]).length()))
	checar(not perto.is_empty() and perto.all(func(d): return d < 95), "gente perto da loja nova também: %s" % [perto])
	_pontos_livres("segunda loja")
	Missoes.concluir(a["id"])
	checar(Missoes.ativas().is_empty(), "e dá pra terminar daqui")


## A loja aberta em cada terreno da cidade: os pontos da rua continuam livres com ela ali.
func _terrenos() -> void:
	_nova("lanchonete", true)
	var lista: Array = Imperio.terrenos().keys()
	for t: String in lista:
		_nova("lanchonete", true)
		Jogo.nivel = 10
		Imperio.montar_demo(t)
		if not Imperio.trocar(t):
			checar(false, "não deu pra abrir em " + t)
			continue
		l = Negocio.nova_loja()
		add_child(l)
		await quadros(4)
		checar(Cidade.origem == t, "%s: loja aberta lá (%s)" % [t, Cidade.origem])
		_pontos_livres(t)
		l.mundo_vivo.passo(0.25)
		checar(Missoes.ofertas().size() >= 2, "%s: tem gente na rua (%d)" % [t, Missoes.ofertas().size()])


func _da_cidade() -> String:
	for id: String in Missoes.dados()["missoes"]:
		if (Missoes.def(id)["ramos"] as Array).has("todos") and Missoes.def(id)["obj"]["tipo"] == "foto":
			return id
	return ""


func _outra_unidade() -> String:
	for t: String in Imperio.terrenos():
		if t != Imperio.atual():
			Imperio.montar_demo(t)
			return t
	return ""
