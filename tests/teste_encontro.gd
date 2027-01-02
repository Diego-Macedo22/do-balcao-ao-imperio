extends "res://tests/caso.gd"
## Os campeonatos da loja geek no mundo: planejar, a conta de quem vem, montar, cada jogo do começo ao troféu, cada chamado, o desfile,
## a feira de trocas, furar, cancelar e o save. Com o acervo do provador no projeto, confere também os trajes completos.
## godot --headless --fixed-fps 60 res://tests/teste_encontro.tscn [-- <_prova>...]

var vistos := {}  # tipo de momento -> quantas vezes foi resolvido pela tela
var erradas := false  # o robô erra de propósito
var ignora := false  # o robô não aparece


func provas() -> Array:
	return [_textos, _planejar, _regras, _trajes, _furar, _cartas, _tabuleiro, _telas, _desfile, _trocas, _sem_dono, _cancelar, _save]


func _arena(nivel := 25) -> LojaVarejo:
	Jogo.novo_jogo("mina", false, "geek", {"preparo": "pronta"})
	Jogo.dia = 5
	Jogo.tutorial_feito = true
	Jogo.xp = Jogo.xp_do_nivel(nivel)
	Jogo.nivel = nivel
	Jogo.dinheiro = 5000.0
	Jogo.reputacao = 3.5
	var l: LojaVarejo = Negocio.nova_loja()
	add_child(l)
	await esperar(0.1)
	if l.bancada_servico("campeonato_cartas") == null:
		var p := l.ponto_livre_perto(Vector3(1.5, 0, 1.0))
		l.queue_free()
		await esperar(0.1)
		Jogo.layout["pecas"].append({"id": Encontro.ESTACAO, "pos": [snappedf(p.x, 0.1), 0, snappedf(p.z, 0.1)]})
		l = Negocio.nova_loja()
		add_child(l)
		await esperar(0.1)
	l._proximo_cliente = 9999.0
	return l


func _plano(extra := {}) -> Dictionary:
	var p := {"tipo": "cartas", "dia": Jogo.dia + 1, "lugares": 4, "inscricao": 10, "premio": "brindes", "divulga": "cartaz"}
	p.merge(extra, true)
	return p


func _textos() -> void:
	var faltam := []
	for t: String in Encontro.TIPOS:
		for k in ["en_tipo_" + t]:
			if not Dados.textos.has(k):
				faltam.append(k)
		if not Dados.textos.has("setor_" + str(Encontro.TIPOS[t]["setor"])):
			faltam.append("setor_" + str(Encontro.TIPOS[t]["setor"]))
		if t != "cosplay" and not ResourceLoader.exists("res://assets/modelos/oficina/enc_%s.glb" % t):
			faltam.append("enc_" + t)
	for par: Array in [["en_premio_", Encontro.PREMIOS.keys()], ["en_divulga_", Encontro.DIVULGA.keys()], ["en_tema_", Encontro.TEMAS + ["outro"]], ["en_traje_", Encontro.TRAJES.keys()], ["en_lance_", TelaMomento.LANCES],
			["en_narra_", TelaMomento.LANCES], ["en_lanche_", TelaMomento.LANCHES], ["en_peca_", TelaMomento.PECAS], ["en_mom_", ["arbitrar", "narrar", "servir", "desempatar", "trocar", "nota"]], ["en_def_", ["nenhum", "caixa", "sem_caixa", "risco"]]]:
		for x: String in par[1]:
			if not Dados.textos.has(par[0] + x):
				faltam.append(par[0] + x)
	for f in ["encontro", "encontro_vivo", "mesa_encontro", "tela_encontro", "tela_momento", "placar_vivo"]:  # toda chave escrita por extenso
		var re := RegEx.create_from_string("\"(en_[a-z_]+[a-z])\"")
		for m in re.search_all(FileAccess.get_file_as_string("res://src/encontro/%s.gd" % f)):
			if not Dados.textos.has(m.get_string(1)):
				faltam.append(m.get_string(1))
	checar(faltam.is_empty(), "textos e modelos no lugar %s" % [faltam])
	var eventos: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/eventos.json"))
	var ids: Array = (eventos["geek"] as Array).map(func(e): return e["id"])
	checar(Encontro.TIPOS.values().all(func(t): return t["dia"] == "" or ids.has(t["dia"])), "os dias especiais que combinam existem")


func _planejar() -> void:
	var l := await _arena()
	checar(Encontro.tem_arena(), "a loja tem a arena")
	var base := Encontro.procura(_plano())
	checar(Encontro.procura(_plano({"divulga": "som"})) > base and Encontro.procura(_plano({"premio": "bolada"})) > base, "prêmio e divulgação chamam gente")
	checar(Encontro.procura(_plano({"inscricao": 30})) < base and Encontro.procura(_plano({"dia": Jogo.dia + 3, "tipo": "pc"})) > Encontro.procura(_plano({"tipo": "pc"})), "inscrição cara espanta, antecedência ajuda")
	var t := TelaEncontro.new()
	t.loja = l
	l.abrir_tela(t)
	await esperar(0.2)
	for b: Array in [["Plano_tipo", "console"], ["Plano_lugares", 8], ["Plano_premio", "trofeu"]]:
		t.plano[b[0].trim_prefix("Plano_")] = b[1]
	t._abrir()
	await esperar(0.1)
	var antes := Jogo.dinheiro
	var custo := Encontro.custo(t.plano)
	(t.find_child("Marcar", true, false) as Button).pressed.emit()
	await esperar(0.1)
	checar(is_equal_approx(antes - Jogo.dinheiro, custo) and Encontro.marcado().get("tipo", "") == "console", "marcar cobra R$ %d e guarda" % custo)
	checar(t.find_child("Desmarcar", true, false) != null and not Encontro.marcar(_plano(), l._rng), "um por vez, e dá pra desmarcar")
	(t.find_child("Desmarcar", true, false) as Button).pressed.emit()
	checar(Encontro.marcado().is_empty() and is_equal_approx(Jogo.dinheiro, antes), "desmarcar devolve (o cartaz era de graça)")
	l.fechar_tela()
	var b := l.bancada_servico("campeonato_cartas")
	var ofi: TelaOficina = b.abrir(null, {})
	await esperar(0.2)
	checar(ofi != null and ofi.find_child("AbrirEncontros", true, false) != null, "a arena tem o cartão dos campeonatos")
	l.fechar_tela()


## As perguntas têm resposta que se descobre: a regra, a conta da troca e a régua da nota.
func _regras() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ruins := []
	var casos := {}
	for k in 1500:
		var c := TelaMomento.caso(Encontro.TIPOS.keys()[k % 5], rng, "Lu")
		casos[str(c["caso"]) + str(c["certa"])] = true
		var a: Dictionary = c["args"]
		var certa := 0
		match c["caso"]:
			"tempo": certa = 0 if a["x"] <= a["lim"] else (1 if a["x"] <= a["lim"] + 10 else 2)
			"mao": certa = int(a["x"] > a["lim"])
			"dado": certa = int(a["fato"] == "fora")
			"pausa": certa = int(a["vez"] > 1 or a["x"] > a["lim"])
			"queda": certa = int(a["x"] >= a["lim"])
		if certa != int(c["certa"]) or (str(c["fato"]) + str(c["regra"]) + str(c["ops"])).contains("{") or str(c["fato"]).begins_with("en_"):
			ruins.append(c)
		var t := TelaMomento.troca(rng)
		var v: Array = (t["pecas"] as Array).map(func(p): return int(p["tabela"]) - int(p["tira"]))
		if v[0] - v[1] != int(t["dif"]) or v[0] <= 0 or v[1] <= 0:
			ruins.append(t)
	checar(ruins.is_empty(), "arbitragem e troca batem com a regra escrita %s" % [ruins.slice(0, 2)])
	checar(casos.size() >= 11, "os dois lados de cada regra aparecem (%d)" % casos.size())
	var notas := {}
	for tema in Encontro.TEMAS:
		for det in 5:
			for pose in [true, false]:
				notas[Encontro.nota_justa({"tema": "bichos", "pose": pose, "detalhes": det}, tema)] = true
	checar(notas.size() == 5, "a régua vai de 1 a 5")


func _trajes() -> void:
	Jogo.novo_jogo("mina", false, "geek")
	TrajeEncontro.desligar()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var t := Encontro.traje(rng, "cliente_normal", "bichos")
	checar(t.has("nome") and not t["nome"].begins_with("en_"), "traje: %s" % t["nome"])
	var n := 0
	for k in 300:
		n += int(Encontro.traje(rng, "cliente_normal_2", "reino").get("tema", "") == "reino")
	checar(n > 130 and n < 250, "boa parte vem no tema, nem todos (%d de 300)" % n)
	if not TrajeEncontro.existe():
		checar(t.has("fantasia"), "sem o acervo do provador: a fantasia simples segura o desfile")
		return
	checar(not t.has("fantasia") and t.has("look"), "com o acervo: traje completo")
	TrajeEncontro.zerar()
	var ini := Time.get_ticks_usec()
	var quadros := 0
	var pior := 0
	while TrajeEncontro._prontos.size() < 8 and quadros < 20000:
		var q := Time.get_ticks_usec()
		TrajeEncontro.preparar(rng, "acao", 8, 3000)
		pior = maxi(pior, Time.get_ticks_usec() - q)
		quadros += 1
	checar(TrajeEncontro._prontos.size() == 8 and pior < 40000, "oito trajes montados aos poucos: %d quadros, pior %.1f ms, %d ms por traje" % [quadros, pior / 1000.0, (Time.get_ticks_usec() - ini) / 8000])
	ini = Time.get_ticks_usec()
	for k in 8:
		t = Encontro.traje(rng, "cliente_normal", "acao")
		var c := Visuais.modelo("personagem", "cliente_normal", "", Vector3(0.6, 1.6, 0.6))
		add_child(c)
		Encontro.vestir(c, t)
		checar(c.find_children("Traje_*", "", true, false).size() >= 1, "vestiu %s (%d detalhes)" % [t["nome"], t["detalhes"]])
		c.queue_free()
	print("    %d ms pra vestir cada um" % ((Time.get_ticks_usec() - ini) / 8000))


func _furar() -> void:
	var l := await _arena()
	Encontro.marcar(_plano(), l._rng)
	var antes := Jogo.reputacao
	Jogo.dia += 1
	Encontro.de_manha(l)
	checar(EncontroVivo.atual(l) != null and EncontroVivo.atual(l).fase == "montar", "no dia, as marcas aparecem")
	EncontroVivo.atual(l).fechar_dia()
	Encontro.fechar_dia()
	await esperar(0.1)
	checar(Encontro.marcado().is_empty() and Jogo.reputacao <= antes and EncontroVivo.atual(l) == null, "não fez: a turma fica sabendo e a loja volta ao normal")


## O dia inteiro de um encontro, com o robô no lugar do dono. Devolve {r: resultado, l: loja}.
func _dia(tipo: String, extra := {}) -> Dictionary:
	var l := await _arena()
	var p := _plano({"tipo": tipo, "lugares": 8, "premio": "bolada", "divulga": "som"})
	p.merge(extra, true)
	Encontro.marcar(p, l._rng)
	Encontro.marcado()["sorte"] = 3.0
	Jogo.dia += 1
	Encontro.de_manha(l)
	var v := EncontroVivo.atual(l)
	checar(v != null and v.mesas.size() == Encontro.mesas(p), "%s: %d lugares achados" % [tipo, v.mesas.size()])
	checar(v.falta() == "en_falta_mesa", "falta montar")
	for m in v.mesas:
		checar(m.acao(l.jogador) != "" or not l.jogador.mao_vazia(), "a marca chama pra montar") if m == v.mesas[0] else null
		m.interagir(l.jogador)
	checar(v.fase == "pronto" and v.falta() == "en_falta_abrir", "montado; falta abrir a loja")
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	var nav := l.nav
	checar(nav.ligado(nav.ponto_livre_perto(l.porta_entrada), nav.ponto_livre_perto(l.caixa_frente)), "com as mesas, ainda se anda da porta ao caixa")
	v.comecar()
	var n := v.gente.size()
	checar(n == Encontro.participantes(p), "%d participantes entraram" % n)
	var acabou: Array = [null]
	var fases := {}
	var mais_sentados := [0]
	# O relógio do encontro anda em tempo de jogo, inclusive num CI com CPU compartilhada.
	var limite := Engine.get_physics_frames() + 300 * Engine.physics_ticks_per_second
	while Engine.get_physics_frames() < limite:
		var vv := EncontroVivo.atual(l)
		if vv != null:
			fases[vv.fase] = true
			mais_sentados[0] = maxi(mais_sentados[0], vv.gente.filter(func(g): return is_instance_valid(g) and g.sentado).size())
			_robo(l, vv)
		elif l._tela_aberta is TelaEncontro:
			acabou[0] = (l._tela_aberta as TelaEncontro).resultado
		l._proximo_cliente = 9999.0
		if acabou[0] != null:
			break
		await get_tree().physics_frame
	await esperar(0.3)
	checar(acabou[0] != null, "chegou ao fim (fases %s)" % [fases.keys()])
	if acabou[0] == null:
		if is_instance_valid(v):
			print("    parou em ", v.fase, " ", v.colunas(), " ", v.gente.map(func(g): return [g.apelido, g.estado, g.sentado, g.chegou(), g.assento.is_empty()] if is_instance_valid(g) else null))
		return {}
	var r: Dictionary = acabou[0]
	print("    ", r["campeao"], ": ", r["n"], " pessoas, ânimo ", roundi(r["animo"]), ", ", r["acertos"], "/", r["momentos"], ", R$ ", r["lucro"])
	checar(r["campeao"] != "—" and l._tela_aberta is TelaEncontro and l._tela_aberta.find_child("Voltar", true, false) != null, "campeão e tela do resultado")
	checar(tipo == "cosplay" or mais_sentados[0] >= 2, "jogaram sentados (%d)" % mais_sentados[0])
	checar(Encontro.marcado().is_empty() and Encontro.estado()["historia"].size() == 1 and EncontroVivo.atual(l) == null, "guardado na parede e desmontado")
	checar(is_equal_approx(Encontro.puxa(Encontro.TIPOS[tipo]["setor"]), 1.0 + r["animo"] * 0.008), "o setor fica em alta conforme o ânimo")
	l.fechar_tela()
	await esperar(0.2)
	checar(l.nav.livre(v.position) if is_instance_valid(v) else l.nav != null, "o chão voltou")
	return {"r": r, "l": l}


func _robo(l: Loja, v: EncontroVivo) -> void:
	if ignora:
		return
	var t := l._tela_aberta
	if t is TelaMomento and is_instance_valid(t) and not t.is_queued_for_deletion():
		var m := t as TelaMomento
		for nome in ["Voltar", "Decorei"]:
			var b := m.conteudo.find_child(nome, true, false) as Button
			if b != null and not b.is_queued_for_deletion():
				if nome == "Voltar":
					vistos[m.tipo] = int(vistos.get(m.tipo, 0)) + 1
				b.pressed.emit()
				return
		var k := m.certa if not erradas else (m.certa + (2 if m.tipo == "nota" and m.certa < 3 else 1)) % (2 if m.tipo == "desempatar" else (5 if m.tipo == "nota" else 3))
		for b in m.conteudo.find_children("Opcao%d" % k, "Button", true, false):
			if not b.is_queued_for_deletion():
				(b as Button).pressed.emit()
				return
	elif not l.tem_tela_aberta():
		for x in v.mesas:
			if not x.momento.is_empty():
				x.interagir(l.jogador)
				return


func _cartas() -> void:
	var d := await _dia("cartas")
	if d.is_empty():
		return
	checar(d["r"]["acertos"] == d["r"]["momentos"] and d["r"]["momentos"] >= 1 and d["r"]["animo"] > 60.0, "quem acerta os chamados anima o salão")
	var l: Loja = d["l"]
	checar(l.clientes.any(func(c): return is_instance_valid(c) and c is Participante and c.vivo == null), "a turma fica e vira freguesia")
	print("    chamados: ", vistos)


func _tabuleiro() -> void:
	erradas = true
	var d := await _dia("tabuleiro")
	erradas = false
	if not d.is_empty():
		checar(d["r"]["acertos"] < d["r"]["momentos"] and d["r"]["animo"] < 60.0, "errar tudo esfria o salão")


func _telas() -> void:
	await _dia("console", {"lugares": 4})
	var l := await _arena()
	Encontro.marcar(_plano({"tipo": "pc"}), l._rng)
	Jogo.dia += 1
	Encontro.de_manha(l)
	var v := EncontroVivo.atual(l)
	for m in v.mesas:
		m.montar()
	checar(v.mesas[0]._bonecos.size() == 2, "no PC, uma tela pra cada um")
	v.cancelar()


func _desfile() -> void:
	vistos.erase("nota")
	var d := await _dia("cosplay")
	if not d.is_empty():
		checar(int(vistos.get("nota", 0)) == int(d["r"]["n"]), "cada um desfilou e ganhou nota (%d)" % int(vistos.get("nota", 0)))
		checar(not (d["r"]["traje"] as Dictionary).is_empty(), "venceu: %s" % (d["r"]["traje"] as Dictionary).get("nome", ""))


func _trocas() -> void:
	var d := await _dia("colecionadores")
	if not d.is_empty():
		checar(int(vistos.get("trocar", 0)) >= EncontroVivo.RODADAS_TROCA, "%d trocas julgadas" % int(vistos.get("trocar", 0)))


func _sem_dono() -> void:
	ignora = true
	var d := await _dia("mobile", {"lugares": 4})
	ignora = false
	if not d.is_empty():
		checar(d["r"]["acertos"] == 0, "sem o dono, termina sozinho e sem acerto")


## Fechar no meio: ninguém fica preso e o dia consegue acabar.
func _cancelar() -> void:
	var l := await _arena()
	Encontro.marcar(_plano({"lugares": 8, "divulga": "som"}), l._rng)
	Jogo.dia += 1
	Encontro.de_manha(l)
	var v := EncontroVivo.atual(l)
	for m in v.mesas:
		m.montar()
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	v.comecar()
	await ate(func(): return v.gente.any(func(g): return g.sentado), 30.0)
	checar(v.gente.any(func(g): return g.sentado), "sentaram")
	v.fechar_dia()
	checar(await ate(func(): return l.clientes.all(func(c): return not c is Participante), 40.0), "todos saíram da loja")
	checar(l.nav.livre(l.ponto_livre_perto(l.porta_entrada)), "navegação inteira")
	# a loja cheia de móvel ainda acha onde pôr as mesas (nem que seja na calçada)
	checar(EncontroVivo.achar_lugares(l, 4, MesaEncontro.AREA).size() == 4, "quatro mesas cabem")


func _save() -> void:
	var l := await _arena()
	Encontro.marcar(_plano({"tipo": "cosplay"}), l._rng)
	Jogo.salvar()
	var tema: String = Encontro.marcado()["tema"]
	Jogo.extras.erase("encontros")
	Jogo.carregar()
	checar(str(Encontro.marcado().get("tema", "")) == tema and int(Encontro.marcado()["dia"]) == Jogo.dia + 1, "o campeonato marcado volta do save")
	checar(Encontro.participantes(Encontro.marcado()) >= 2 and is_equal_approx(Encontro.custo(Encontro.marcado()), 55.0), "e as contas dele também")
	Jogo.dia += 1
	Encontro.de_manha(l)
	checar(EncontroVivo.atual(l) != null and EncontroVivo.atual(l).mesas[0].eh_palco(), "no dia, o palco")
