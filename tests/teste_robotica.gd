extends "res://tests/caso.gd"
## A oficina de robôs: peças e de onde vêm, atributos que mudam de verdade, as provas (mesmo piloto, montagens diferentes), as
## encomendas, a marca, a liga, o clube secreto, a tela com teclado, mouse e toque, e o save.
## godot --headless --fixed-fps 60 --path . res://tests/teste_robotica.tscn [-- _atributos|_montagem_importa|...]

const DT := 1.0 / 60.0
const PEQUENO := ["roda_pequena", "motor_brinquedo", "eng_simples", "bat_pilhas", "placa_basica", "cabo_flex", "car_plastico"]
const LUTADOR := ["roda_esteira", "motor_forte", "eng_forca", "bat_litio", "placa_dupla", "cabo_flex", "car_aco", "sen_ultra", "atu_pa"]
const CORREDOR := ["roda_grande", "motor_corrida", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_plastico", "sen_linha"]
const CARREGADOR := ["roda_omni", "motor_passo", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_plastico", "cam_olhao", "braco_garra"]


func provas() -> Array:
	return [_atributos, _pecas, _montagem_importa, _rivais, _encomendas, _liga_e_clube, _convite, _tela, _controles, _rua, _save]


static func monta(pecas: Array, q := 1.0) -> Dictionary:
	var r := {"id": 1, "nome": "Teste", "cores": ["#E8643C", "#F5F5F5"], "pecas": {}, "provas": {}, "vitorias": 0}
	for m: String in pecas:
		r["pecas"][Robotica.comp(m)["lugar"]] = {"m": m, "q": q}
	return r


static func a(pecas: Array, q := 1.0) -> Dictionary:
	return Robotica.atributos(monta(pecas, q))


static func com(pecas: Array, m: String) -> Array:
	return pecas.filter(func(p): return Robotica.comp(p)["lugar"] != Robotica.comp(m)["lugar"]) + [m]


## Joga uma prova inteira com os dois no piloto.
static func joga(modo: String, x: Dictionary, y := {}, semente := 1, ax := 0.85, ay := 0.85) -> ProvaRobo:
	var p := ProvaRobo.new(modo, x, y, semente)
	for k in 60 * 240:
		if p.acabou:
			break
		var c := [p.piloto(0, ax, DT)]
		if not y.is_empty():
			c.append(p.piloto(1, ay, DT))
		p.andar(DT, c)
		p.avisos.clear()
	return p


static func vitorias(modo: String, x: Dictionary, y: Dictionary, n := 10, ax := 0.85, ay := 0.85) -> int:
	var v := 0
	for s in n:
		v += int(joga(modo, x, y, s + 1, ax, ay).venceu)
	return v


func _atributos() -> void:
	var b := a(CORREDOR)
	checar(float(a(com(CORREDOR, "motor_forte"))["forca"]) > float(b["forca"]) * 1.4, "motor de força: mais força")
	checar(float(a(com(CORREDOR, "motor_brinquedo"))["vel"]) < float(b["vel"]) * 0.75, "motor de brinquedo: mais lento")
	checar(float(a(com(CORREDOR, "motor_brinquedo"))["autonomia"]) > float(b["autonomia"]) * 1.4, "e a bateria dura mais: motor melhor gasta mais")
	checar(float(a(com(CORREDOR, "bat_blocao"))["autonomia"]) > float(b["autonomia"]) * 1.3, "bateria maior: mais autonomia")
	checar(float(a(com(CORREDOR, "bat_blocao"))["vel"]) < float(b["vel"]), "mas pesa e deixa mais lento")
	var aco := a(com(CORREDOR, "car_aco"))
	checar(float(aco["resistencia"]) > float(b["resistencia"]) * 1.8 and float(aco["vel"]) < float(b["vel"]), "aço: mais resistente e mais lento")
	checar(float(a(com(CORREDOR, "ctrl_central"))["precisao"]) > float(b["precisao"]), "cérebro melhor: mais precisão")
	checar(float(a(com(CORREDOR, "roda_esteira"))["estabilidade"]) > float(b["estabilidade"]) + 0.2, "esteira: mais estável")
	checar((a(com(CORREDOR, "sen_ultra"))["faz"] as Array) == ["borda"] and (b["faz"] as Array) == ["linha"], "sensor diferente, função diferente")
	var gasto := a(CORREDOR, 0.3)
	checar(float(gasto["vel"]) < float(b["vel"]) and float(gasto["forca"]) < float(b["forca"]) and float(gasto["autonomia"]) < float(b["autonomia"]), "peça gasta rende menos")
	var sem := monta(CORREDOR)
	(sem["pecas"] as Dictionary).erase("motor")
	checar(not Robotica.completo(sem) and Robotica.faltam(sem) == ["motor"] and Robotica.atributos(sem)["vel"] == 0.0, "sem motor não anda")
	var faltou := []
	for m: String in Robotica.dados()["componentes"]:
		if not Dados.textos.has("rob_p_" + m) or ModeloRobo.so_a_peca(m).find_children("*", "MeshInstance3D", true, false).is_empty():
			faltou.append(m)
	checar(faltou.is_empty(), "toda peça tem nome e desenho %s" % [faltou])
	checar(Robotica.dados()["tipos"].size() == 12, "os 12 tipos de componente")


func _pecas() -> void:
	var l := await nova_loja("tecnologia", 25)
	Jogo.layout["pecas"].append({"id": Robotica.ESTACAO, "pos": [1.5, 0, 1.0]})
	checar(Robotica.dar_kit() and not Robotica.dar_kit(), "o kit vem uma vez só")
	var r := Robotica.novo_robo()
	for p: Dictionary in Robotica.pecas().duplicate():
		Robotica.encaixar(r, p)
	checar(Robotica.completo(r) and Robotica.pecas().is_empty(), "o kit monta um robô inteiro")
	var xp := Jogo.xp
	var g := Robotica.guardar("motor_forte", 0.5)
	Robotica.encaixar(r, g)
	checar(Robotica.pecas().size() == 1 and Robotica.pecas()[0]["m"] == "motor_brinquedo", "trocar devolve a peça velha")
	checar(Jogo.xp == xp, "mexer de novo no mesmo robô não rende XP")
	# reformar custa, sobe até o limite e nunca paga a si mesmo na revenda
	var p := Robotica.guardar("car_aco", 0.4)
	var antes := Robotica.venda_peca(p)
	var din := Jogo.dinheiro
	checar(Robotica.reformar(p) and float(p["q"]) > 0.6, "reformar melhora a peça")
	checar(Robotica.venda_peca(p) - antes < din - Jogo.dinheiro, "reformar pra revender solta não dá lucro")
	# usadas do dia
	var o: Dictionary = Robotica.ofertas()[0]
	var n := Robotica.pecas().size()
	checar(Robotica.ofertas().size() == 6 and Robotica.comprar_usada(o) and not Robotica.comprar_usada(o) and Robotica.pecas().size() == n + 1, "comprar usada: uma vez cada")
	checar(Robotica.preco_usada(o) >= Robotica.venda_peca(o["p"]), "comprar e vender não dá lucro")
	Jogo.dinheiro = 0.0
	checar(not Robotica.comprar_nova("motor_forte"), "sem dinheiro não compra")
	Jogo.dinheiro = 5000.0
	checar(not Robotica.comprar_nova("motor_trovao"), "peça rara não está à venda")
	# desmontar um usado da bancada
	Servicos.guardar_usado("sv_pc_usado_item", 420.0)
	var u: Dictionary = Servicos.usados()[0]
	var rende := Robotica.rende(u)
	n = Robotica.pecas().size()
	checar(Robotica.desmontar(u).size() == rende.size() and rende.size() >= 4 and Servicos.usados().is_empty() and Robotica.pecas().size() == n + rende.size(), "desmontar o computador usado rende %d peças" % rende.size())
	# sobras de conserto: uma a cada dois
	n = Robotica.pecas().size()
	for k in 4:
		Eventos.servico_feito.emit("limpar_pc", "bom")
	checar(Robotica.pecas().size() == n + 2, "quatro consertos, duas sobras (%d)" % (Robotica.pecas().size() - n))
	# sucata
	var s := Robotica.sucata("m0")
	checar(s.size() == 4 and str(s) == str(Robotica.sucata("m0")) and str(s) != str(Robotica.sucata("m1")), "cada monte tem as suas quatro peças, sempre as mesmas no dia")
	var t := TelaSucata.new()
	t.loja = l
	t.chave = "m0"
	l.abrir_tela(t)
	for k in 3:
		t.marcar(k)
	checar(t.marcadas == [1, 2], "só cabem duas na mão")
	n = Robotica.pecas().size()
	t.levar()
	checar(Robotica.pecas().size() == n + 2 and Robotica.sucatas_de_hoje()["pegas"] == ["m0"], "levou as duas e o monte acabou")
	Jogo.dia += 1
	checar((Robotica.sucatas_de_hoje()["pegas"] as Array).is_empty(), "amanhã tem sucata de novo")


func _montagem_importa() -> void:
	var lutador := a(LUTADOR)
	var corredor := a(CORREDOR)
	var carrega := a(CARREGADOR)
	var v := vitorias("sumo", lutador, corredor)
	checar(v >= 8, "sumô: o lutador ganha do corredor (%d de 10)" % v)
	v = vitorias("corrida", corredor, lutador)
	checar(v >= 9, "corrida: o corredor ganha do lutador (%d de 10)" % v)
	v = vitorias("entrega", carrega, lutador)
	checar(v >= 8, "entrega: quem tem garra ganha do lutador (%d de 10)" % v)
	v = vitorias("sumo", lutador, a(com(LUTADOR, "roda_pequena")))
	checar(v >= 7, "a mesma força com esteira agarra mais que com rodinha (%d de 10)" % v)
	v = vitorias("corrida", corredor, a(com(CORREDOR, "motor_brinquedo")))
	checar(v >= 7, "o mesmo carro com motor de corrida ganha do de brinquedo (%d de 10)" % v)
	v = vitorias("corrida", a(com(com(CORREDOR, "roda_chiclete"), "ctrl_central")), corredor)
	checar(v >= 8, "roda que agarra e cérebro melhor fazem a curva mais depressa (%d de 10)" % v)
	var pilha := joga("corrida", a(com(com(CORREDOR, "bat_pilhas"), "eng_longa"), 0.6), {}, 3)
	var litio := joga("corrida", a(com(CORREDOR, "eng_longa"), 0.6), {}, 3)
	checar(pilha.robos[0].carga < litio.robos[0].carga and pilha.robos[0].bateria() < 0.25, "motor de corrida com pilha chega no fim da bateria (%.0f%% contra %.0f%%)" % [pilha.robos[0].bateria() * 100.0, litio.robos[0].bateria() * 100.0])
	# precisão: o mesmo robô com cérebro melhor esbarra menos e limpa mais
	var limpa := [0, 0]
	var bate := [0, 0]
	var asp := com(PEQUENO, "atu_aspirador")
	for s in 6:
		for k in 2:
			var p := joga("casa", a(asp if k == 0 else com(com(asp, "ctrl_central"), "sen_ultra")), {}, s + 1)
			limpa[k] += p.resultado()
			bate[k] += p.toques
	checar(limpa[1] >= limpa[0], "casa: nota %d com placa básica, %d com controlador (esbarrões %s)" % [limpa[0] / 6, limpa[1] / 6, bate])
	# pancada estraga mais o papelão
	var d := [0.0, 0.0]
	for s in 6:
		d[0] += joga("sumo", a(com(LUTADOR, "car_papelao")), lutador, s + 1).robos[0].dano
		d[1] += joga("sumo", lutador, lutador, s + 1).robos[0].dano
	checar(d[0] > d[1] * 1.3, "o papelão apanha mais que o aço (%.2f contra %.2f)" % [d[0] / 6, d[1] / 6])
	for m: String in ["pista", "casa", "entrega", "corrida"]:
		var p := joga(m, carrega)
		checar(p.acabou and p.resultado() > 0, "%s: chega ao fim, nota %d" % [m, p.resultado()])
	for f: Array in [["pista", CARREGADOR], ["pista", com(com(CORREDOR, "motor_passo"), "atu_pa")], ["entrega", CARREGADOR], ["casa", CARREGADOR], ["casa", asp]]:
		var melhor := 0
		for s in 5:
			melhor = maxi(melhor, joga(f[0], a(f[1]), {}, s + 1, 1.0).resultado())
		checar(melhor >= Robotica.PROVA_MIN, "dá pra passar em %s com %s (%d)" % [f[0], str(f[1][-1]), melhor])


func _rivais() -> void:
	var meu := {"sumo": a(LUTADOR), "corrida": a(CORREDOR), "entrega": a(CARREGADOR)}
	for m: String in meu:
		var v := []
		for d: Dictionary in Robotica.rivais(m):
			checar(Robotica.completo(d["robo"]), "%s: o robô de %s anda" % [m, d["quem"]])
			v.append(vitorias(m, meu[m], Robotica.atributos(d["robo"]), 8, 0.75, float(d["astucia"])))
		print("    %s contra a liga: %s de 8" % [m, v])
		checar(v[0] >= 7, m + ": o primeiro rival é fácil")
		checar(v[3] < v[0], m + ": o último é mais difícil que o primeiro")
		# com o kit inicial dá pra ganhar do primeiro
		var kit: Array = Robotica.dados()["kit"]
		var ini := vitorias(m, a(kit, 0.8), Robotica.atributos(Robotica.rivais(m)[0]["robo"]), 8, 0.85, float(Robotica.rivais(m)[0]["astucia"]))
		checar(ini >= 4, "%s: bem pilotado, o kit inicial ganha do primeiro (%d de 8)" % [m, ini])
	var clube := []
	for d: Dictionary in Robotica.degraus():
		var p := str(d["provas"][0])
		checar(Robotica.completo(d["robo"]) and Dados.textos.has("rob_clube_" + str(d["id"])), "%s tem robô e fala" % d["quem"])
		clube.append(vitorias(p, meu[p], Robotica.atributos(d["robo"]), 8, 0.9, float(d["astucia"])))
	print("    contra o clube: %s de 8" % [clube])
	var bom := LUTADOR.map(func(x): return {"roda_esteira": "roda_chiclete", "motor_forte": "motor_trovao", "eng_forca": "eng_forca", "car_aco": "car_aco", "placa_dupla": "ctrl_central"}.get(x, x))
	var fim: Dictionary = Robotica.degraus()[-1]
	var v := vitorias("sumo", a(bom), Robotica.atributos(fim["robo"]), 8, 0.95, float(fim["astucia"]))
	checar(v >= 3, "com as peças que o clube dá, a última é vencível (%d de 8)" % v)


func _encomendas() -> void:
	await nova_loja("tecnologia", 25)
	checar(Robotica.encomendas().size() == 3, "três encomendas")
	var nunca := []
	var todas: Array = Robotica.dados()["componentes"].keys().filter(func(m): return not Robotica.comp(m)["raro"])
	for f: String in Robotica.funcoes():  # dá pra cumprir cada função só com peça comum?
		var ok := false
		for tenta in 400:
			var r := monta([])
			for m: String in todas.filter(func(x): return true):
				if randf() < 0.35 or not r["pecas"].has(Robotica.comp(m)["lugar"]):
					r["pecas"][Robotica.comp(m)["lugar"]] = {"m": m, "q": 0.85}
			r["provas"][Robotica.funcoes()[f]["prova"]] = 60
			if Robotica.serve(r, f, {"velocidade": 30}):
				ok = true
				break
		if not ok:
			nunca.append(f)
	checar(nunca.is_empty(), "toda função se cumpre com peça comum %s" % [nunca])
	var e: Dictionary = Robotica.encomendas()[0]
	e["funcao"] = "aspirador"
	e["quer"] = {}
	e["cor"] = "#2F6FD6"
	var r := Robotica.novo_robo()
	r["cores"][0] = "#2F6FD6"
	for m: String in com(com(com(PEQUENO, "atu_aspirador"), "bat_litio"), "sen_ultra"):
		Robotica.encaixar(r, Robotica.guardar(m, 1.0))
	checar(not Robotica.cumpre(r, e) and Robotica.entregar(r, e) == 0.0, "sem testar, ninguém leva")
	Robotica.guardar_prova(r, "casa", 80)
	checar(Robotica.cumpre(r, e), "testado, cumpre o pedido %s" % [Robotica.exigencias(r, "aspirador").filter(func(x): return not x[1])])
	checar(Robotica.anuncios(r).has("aspirador") and Robotica.preco_justo(r, "aspirador") > Robotica.valor_pecas(r), "e dá pra anunciar por mais que as peças")
	var din := Jogo.dinheiro
	var xp := Jogo.xp
	var paga := Robotica.entregar(r, e)
	checar(paga > float(e["paga"]) and is_equal_approx(Jogo.dinheiro, din + paga) and Jogo.xp > xp, "pagou com gorjeta pela cor e pela nota, e rendeu XP")
	checar(Robotica.robos().is_empty() and int(Robotica.marca()["xp"]) == 12 and Robotica.encomendas().size() == 2, "o robô foi embora, a marca ficou falada, a encomenda saiu")
	Jogo.dia += 1
	checar(Robotica.encomendas().size() == 3, "amanhã chega outra")
	Jogo.dia += 20
	checar(Robotica.encomendas().all(func(x): return int(x["ate"]) >= Jogo.dia), "encomenda vencida sai da lista")
	# mexer no robô zera o teste
	var r2 := Robotica.novo_robo()
	for m: String in PEQUENO:
		Robotica.encaixar(r2, Robotica.guardar(m, 1.0))
	Robotica.guardar_prova(r2, "casa", 90)
	Robotica.encaixar(r2, Robotica.guardar("motor_forte", 1.0))
	checar((r2["provas"] as Dictionary).is_empty(), "mexeu, tem que testar de novo")
	# vender tem limite por dia
	var quantos := Robotica.compradores_hoje()
	Robotica.marca()["xp"] = 20
	quantos = Robotica.compradores_hoje()
	Robotica.vender(r2, 200.0)
	checar(Robotica.compradores_hoje() == quantos - 1 and Robotica.robos().is_empty(), "cada venda usa um interessado do dia")


func _liga_e_clube() -> void:
	await nova_loja("tecnologia", 25)
	var r := Robotica.novo_robo()
	var din := Jogo.dinheiro
	var x := Robotica.fim_da_liga(r, "sumo", 0, true)
	checar(x["premio"] == 60.0 and x["peca"] != "" and Robotica.venceu_ate("sumo") == 1 and is_equal_approx(Jogo.dinheiro, din + 60.0), "primeira vitória: prêmio inteiro, uma peça e o próximo rival")
	checar(Robotica.premio_da_liga("sumo", 0) == 0.0 and Robotica.premio_da_liga("sumo", 1) == 130.0, "repetir no mesmo dia não paga; o próximo paga")
	Jogo.dia += 1
	checar(Robotica.premio_da_liga("sumo", 0) == 20.0, "no outro dia, um terço")
	checar(Robotica.fim_da_liga(r, "sumo", 1, false)["premio"] == 0.0 and Robotica.venceu_ate("sumo") == 1, "perder não avança")
	Robotica.convidar()
	checar(bool(Robotica.clube()["convite"]) and bool(Robotica.clube()["achou"]), "sem cidade, o convite já abre o clube")
	for k in Robotica.degraus().size():
		var d := Robotica.rival_do_clube()
		checar(d["id"] == Robotica.degraus()[k]["id"], "degrau %d: %s" % [k + 1, d["quem"]])
		if k == 2:
			Robotica.fim_do_clube(r, false)
			checar(int(Robotica.clube()["degrau"]) == 2 and Robotica.pode_desafiar(), "perder no clube deixa tentar de novo")
		var n := Robotica.pecas().size()
		var g := Robotica.fim_do_clube(r, true)
		checar(Robotica.pecas().size() == n + 1 and bool(Robotica.comp(g["peca"])["raro"]), "e dá peça rara: %s" % Robotica.nome_peca(g["peca"]))
	checar(Robotica.campeao() and int(Robotica.clube()["fama"]) == 175 and Robotica.posto() == Dados.t("rob_posto_5"), "venceu todos: lenda")
	var raras := 0
	for k in 6:
		checar(Robotica.pode_desafiar(), "revanche do dia %d" % k)
		raras += int(Robotica.fim_do_clube(r, true)["peca"] != "")
		checar(not Robotica.pode_desafiar(), "uma por dia")
		Jogo.dia += 1
	checar(raras == 2, "a cada três revanches, uma rara")


func _convite() -> void:
	await nova_loja("tecnologia", 25)
	Dados.config["cidade"]["ligada"] = true
	Robotica.estado()["vitorias"] = 4
	Robotica.falar_da_marca(5)
	checar(not bool(Robotica.clube()["convite"]), "marca desconhecida não recebe convite")
	Robotica.falar_da_marca(20)
	checar(bool(Robotica.clube()["convite"]) and not bool(Robotica.clube()["achou"]), "com marca e vitórias o convite chega, mas a porta tem que ser achada")
	checar(not Sucatas.porta_da_arena().is_empty() and Sucatas.porta_da_arena() == Sucatas.porta_da_arena() and not Sucatas.pista_da_arena().contains("rob_"), "a porta é sempre a mesma: %s" % Sucatas.pista_da_arena())
	Dados.config["cidade"]["ligada"] = false


func _abre(l: Loja, aba := "montar") -> TelaRobotica:
	var b := l.colocar_peca({"id": Robotica.ESTACAO, "pos": [1.5, 0, 1.0], "giro": 0}) as BancadaServico
	var t := TelaRobotica.new()
	t.loja = l
	t.bancada = b
	t.aba = aba
	l.abrir_tela(t)
	return t


func _bt(n: Node, nome: String) -> Button:
	return n.find_child(nome, true, false) as Button


func _tela() -> void:
	var l := await nova_loja("tecnologia", 25)
	var b := l.colocar_peca({"id": Robotica.ESTACAO, "pos": [1.5, 0, 1.0], "giro": 0}) as BancadaServico
	checar(b != null and b.estacao() == Robotica.ESTACAO, "a estação monta na loja")
	b.interagir(l.jogador)
	var t := l._tela_aberta as TelaRobotica
	checar(t != null, "interagir abre a oficina de robôs")
	if t == null:
		return
	for lugar: String in Robotica.dados()["lugares"]:
		_bt(t, "Lugar_" + lugar).pressed.emit()
		await get_tree().process_frame
		_bt(t, "Opcao_0").pressed.emit()
		await get_tree().process_frame
	checar(Robotica.completo(t.robo), "montou o robô do kit só com os botões")
	_bt(t, "Cor_0_3").pressed.emit()
	await get_tree().process_frame
	checar(t.robo["cores"][0] == Robotica.CORES[3], "pintou")
	(t.find_child("NomeRobo", true, false) as LineEdit).text = "Tonho"
	(t.find_child("NomeRobo", true, false) as LineEdit).text_changed.emit("Tonho")
	checar(t.robo["nome"] == "Tonho", "deu nome")
	for aba: String in ["pecas", "pedidos", "provas", "liga", "montar"]:
		_bt(t, "Aba_" + aba).pressed.emit()
		await get_tree().process_frame
		checar(t.aba == aba and t._corpo.get_child_count() > 0, "aba " + aba)
	checar(_bt(t, "Aba_clube") == null, "sem convite, nada de clube na tela")
	# um teste inteiro pela tela
	_bt(t, "Aba_provas").pressed.emit()
	await get_tree().process_frame
	_bt(t, "Testar_casa").pressed.emit()
	checar(t.palco != null and not t._centro.visible, "o teste começa")
	t.palco.piloto_teste = 0.9
	var q0 := float(t.robo["pecas"]["motor"]["q"])
	checar(await _quadros(func(): return t.palco == null, 60 * 75), "e acaba sozinho")
	checar(int(t.robo["provas"].get("casa", 0)) > 0 and float(t.robo["pecas"]["motor"]["q"]) < q0, "a nota ficou no robô e as peças gastaram um pouco")
	checar(_bt(t, "Pronto") != null and get_viewport().disable_3d == false, "tela de resultado, e a loja volta a aparecer")
	# liga pela tela
	_bt(t, "Pronto").pressed.emit()
	t.desafiar("sumo", 0)
	t.palco.piloto_teste = 1.0
	checar(await _quadros(func(): return t.palco == null, 60 * 120), "a luta da liga acaba")
	# clube com três provas
	Robotica.achar_clube()
	Robotica.clube()["degrau"] = 5
	for m: String in ["roda_chiclete", "motor_trovao", "eng_cristal", "bat_solar", "ctrl_vagalume", "cabo_prata", "car_carbono", "cam_coruja", "braco_polvo"]:
		Robotica.encaixar(t.robo, Robotica.guardar(m, 1.0))
	t.abrir("clube")
	await get_tree().process_frame
	_bt(t, "DesafiarClube").pressed.emit()
	var provas := 0
	while t.palco != null and provas < 4:
		t.palco.piloto_teste = 1.0
		checar(t.palco.secreto, "arena secreta: " + t.palco.prova.modo)
		await _quadros(func(): return t.palco == null, 60 * 150)
		provas += 1
		await get_tree().process_frame
		if _bt(t, "Proxima") != null:
			_bt(t, "Proxima").pressed.emit()
	checar(provas >= 2 and _bt(t, "Pronto") != null, "a final tem de duas a três provas (%d)" % provas)
	# largar no meio
	t.abrir("provas")
	t.testar("pista")
	t._on_fechar()
	await get_tree().process_frame
	checar(t.palco == null and t._centro.visible and l._tela_aberta == t, "✕ no meio da prova volta pra lista")
	# a bancada de sempre continua a um botão
	_bt(t, "Servicos").pressed.emit()
	checar(l._tela_aberta is TelaOficina, "os consertos da estação abrem")
	l.fechar_tela()


func _quadros(f: Callable, n: int) -> bool:
	for k in n:
		if f.call():
			return true
		await get_tree().process_frame
	return f.call()


func _controles() -> void:
	var l := await nova_loja("tecnologia", 25)
	var t := _abre(l, "provas")
	CmdRobotica.pronto(t)
	t.testar("entrega")
	var p := t.palco
	var r := p.prova.robos[0]
	await _quadros(func(): return p.prova.contagem <= 0.0, 200)
	var de := r.p
	Input.action_press("mover_direita")
	await _quadros(func(): return false, 50)
	Input.action_release("mover_direita")
	checar(r.p.x > de.x + 0.3, "teclado: anda pra direita (%.2f m)" % (r.p.x - de.x))
	await _quadros(func(): return false, 60)
	de = r.p
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	var alvo := Vector2(de.x - 1.0, de.y + 1.0)
	m.position = p._cam.unproject_position(PalcoRobo._p3(alvo)) * p.size / Vector2(p._vp.size)
	p._gui_input(m)
	await _quadros(func(): return r.p.distance_to(alvo) < 0.3, 200)
	checar(r.p.distance_to(alvo) < 0.35, "mouse: vai até o cursor (faltou %.2f m)" % r.p.distance_to(alvo))
	m = m.duplicate()
	m.pressed = false
	p._gui_input(m)
	await _quadros(func(): return false, 60)
	de = r.p
	var d := InputEventScreenTouch.new()
	d.index = 3
	d.pressed = true
	d.position = Vector2(300, 400)
	p._gui_input(d)
	var a_ := InputEventScreenDrag.new()
	a_.index = 3
	a_.position = Vector2(300, 300)
	p._gui_input(a_)
	await _quadros(func(): return false, 60)
	checar(r.p.y < de.y - 0.3, "toque: arrastar pra cima sobe (%.2f m)" % (de.y - r.p.y))
	# segundo dedo na ferramenta, com uma caixa bem na frente
	p.prova.caixas[0]["p"] = r.p + r.frente() * 0.55
	var d2 := InputEventScreenTouch.new()
	d2.index = 4
	d2.pressed = true
	d2.position = p._centro_acao()
	p._gui_input(d2)
	await _quadros(func(): return not r.leva.is_empty(), 20)
	checar(r.leva.size() == 1 and p._dedo == 3, "o outro dedo pega a caixa sem largar a direção")
	for x: InputEventScreenTouch in [d, d2]:
		x = x.duplicate()
		x.pressed = false
		p._gui_input(x)
	checar(p.comando()["dir"] == Vector2.ZERO and not p.comando()["acao"], "soltou, parou")


func _rua() -> void:
	var l := await nova_loja("tecnologia", 25)
	checar(l.find_children("Sucatas", "", false, false).size() == 1 or l.get_children().any(func(n): return n is Sucatas), "a loja tem o nó das sucatas")
	var s: Sucatas = l.get_children().filter(func(n): return n is Sucatas)[0]
	checar(Sucatas.lugares().size() == Sucatas.QUANTAS and Sucatas.lugares() == Sucatas.lugares(), "seis montes por dia, parados no lugar")
	var hoje := str(Sucatas.lugares())
	Jogo.dia += 1
	checar(str(Sucatas.lugares()) != hoje, "amanhã, em outro lugar")
	var m := s._novo_monte("m1", Sucatas.lugares()[0])
	var toque := m.find_children("*", "PontoToque", true, false)
	checar(toque.size() == 1 and (toque[0] as PontoToque).acao(l.jogador) == Dados.t("rob_vasculhar"), "o monte se vasculha")
	s._montes["m1"] = m
	(toque[0] as PontoToque).interagir(l.jogador)
	checar(l._tela_aberta is TelaSucata, "abre a sucata")
	l.fechar_tela()
	s.entrar_no_clube()
	checar(l._tela_aberta == null, "sem convite a porta não abre")
	Robotica.clube()["convite"] = true
	s.entrar_no_clube()
	checar(l._tela_aberta is TelaRobotica and (l._tela_aberta as TelaRobotica).aba == "clube" and bool(Robotica.clube()["achou"]), "com convite, entra na arena")
	l.fechar_tela()


func _save() -> void:
	await nova_loja("tecnologia", 25)
	Jogo.extras.erase("robotica")
	Jogo.salvar()
	checar(Jogo.carregar() and not Jogo.extras.has("robotica"), "save sem robótica abre")
	Robotica.dar_kit()
	var r := Robotica.novo_robo()
	for p: Dictionary in Robotica.pecas().duplicate():
		Robotica.encaixar(r, p)
	Robotica.guardar("motor_trovao", 0.9)
	Robotica.marca()["nome"] = "Zuum"
	Robotica.encomendas()
	Robotica.ofertas()
	Robotica.fim_da_liga(r, "corrida", 0, true)
	Jogo.salvar()
	var antes := Robotica.atributos(r)
	checar(Jogo.carregar(), "carrega")
	var v: Dictionary = Robotica.robos()[0]
	checar(Robotica.completo(v) and is_equal_approx(float(Robotica.atributos(v)["vel"]), float(antes["vel"])) and Robotica.nome_marca() == "Zuum" and Robotica.venceu_ate("corrida") == 1, "robô, marca e liga voltam iguais")
	checar(Robotica.pecas().any(func(p): return p["m"] == "motor_trovao") and Robotica.encomendas().size() == 3 and is_same(Robotica.robo(1), v), "peças e encomendas também")
	checar(Robotica.encaixar(v, Robotica.pecas().filter(func(p): return p["m"] == "motor_trovao")[0]), "e dá pra continuar mexendo")
