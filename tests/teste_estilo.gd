extends Node
## O provador de cosplay e o camarim de moda: dados, nota, sorteio sem repetição, coleções, álbum, save e a tela jogada com o mouse.
## godot --headless --fixed-fps 60 res://tests/teste_estilo.tscn -- [dados|nota|sorteio|guardar|cliente|palco]

var ok := 0
var falhas := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://teste_estilo_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://teste_estilo_lab_%d.json" % OS.get_process_id()
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	for parte in ["dados", "nota", "sorteio", "guardar", "cliente", "palco"]:
		if a.is_empty() or a.has(parte):
			var t := Time.get_ticks_msec()
			Jogo.extras.erase("estilo")
			await call("_" + parte)
			print("  %s em %.1f s" % [parte, (Time.get_ticks_msec() - t) / 1000.0])
	for f in [Jogo.caminho_save, Laboratorio.save]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	print("%d/%d checagens do provador passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _dados() -> void:
	checar(not Estilo.cabe_conjunto([{"e": ["terno"]}, {"e": ["camiseta"]}], ["tr_terno", "tr_lisa"]), "uma peça por lugar")
	checar(not Estilo.cabe_conjunto([{"e": ["vestido"]}, {"e": ["calca"]}], ["tr_evento", "pn_jeans"]), "vestido exclui calça")
	checar(Estilo.cabe_conjunto([{"e": ["vestido"]}, {"e": ["brilho"]}], ["tr_evento"]), "duas pistas na mesma peça")
	checar(not Estilo.cabe_conjunto([{"cor": ["preto"]}, {"cor": ["branco"]}], ["tr_lisa"]), "não usa dois tons da mesma peça")
	checar(Estilo.dados()["pecas"].size() >= 200, "acervo de 200 peças")
	for id: String in Estilo.dados()["pecas"]:
		checar(Dados.textos.has("tj_" + id), "nome de " + id)
		var no := Traje.solta(id)
		checar(no.get_child_count() > 0, "desenho de " + id)
		no.free()
	for t in ["cosplay", "moda"]:
		var b := PedidoEstilo.banco(t)
		checar(b.size() >= 60, t + ": pelo menos 60 pedidos")
		var completos := Estilo.acervo(t, "", true)
		var falas := {}
		var jeitos := {}
		for q: String in b:
			for k in (["fala", "dica", "quem", "obra"] if t == "cosplay" else ["fala", "dica", "nome"]):
				checar(Dados.textos.has("%s_%s_%s" % ["cos" if t == "cosplay" else "mod", q, k]), "texto %s de %s" % [k, q])
			falas[PedidoEstilo.chave({"tipo": t, "qual": q}, "fala")] = true
			jeitos[str([b[q]["quer"], b[q]["marcas"], b[q]["cores"]])] = true
			checar(PedidoEstilo.possivel(q, t, true), "%s dá pra montar" % q)
			for jeito: Dictionary in [b[q]] + (b[q].get("alt", []) as Array):
				if jeito.has("dica"):
					var chave := ("cos_" if t == "cosplay" else "mod_") + q + "_dica_alt"
					checar(Dados.textos.has(chave), "pista alternativa " + q)
				checar(Estilo.cabe_conjunto(jeito["marcas"], completos), q + ": pistas compatíveis " + str(jeito["marcas"]))
			if t == "cosplay":  # a fala não entrega o nome
				var nome := PedidoEstilo.chave({"tipo": t, "qual": q}, "quem")
				checar(not PedidoEstilo.chave({"tipo": t, "qual": q}, "fala").contains(nome), "%s não diz o nome" % q)
		checar(falas.size() == b.size() and jeitos.size() == b.size(), t + ": nenhum pedido igual a outro")
	for g: String in PedidoEstilo.gente():
		checar(Traje.adultos().has(PedidoEstilo.gente()[g]["modelo"]), g + " é cliente que veste")


## Todo pedido se resolve bem com o acervo completo; conjunto errado, vazio ou de outro pedido não passa.
func _nota() -> void:
	var fracos := []
	var iguais := 0
	var n := 0
	for t in ["cosplay", "moda"]:
		var b := PedidoEstilo.banco(t)
		var looks := {}
		for q: String in b:
			var p := PedidoEstilo.novo("montar_cosplay" if t == "cosplay" else "montar_look", "cliente_normal", RandomNumberGenerator.new(), q)
			p["gosta"] = {}
			looks[q] = Estilo.montar(p, t, true, 1)
			var s := float(Estilo.avaliar(looks[q], p)["satisfacao"])
			if s < 0.80:
				fracos.append("%s %.2f" % [q, s])
			checar(Estilo.nota(float(Estilo.avaliar({}, p)["satisfacao"])) == "torto", q + ": pelado não vale")
		var ids := b.keys()
		for i in ids.size():  # o look do vizinho
			var p: Dictionary = b[ids[i]]
			n += 1
			iguais += int(float(Estilo.avaliar(looks[ids[(i + 17) % ids.size()]], p)["satisfacao"]) >= 0.8)
		await get_tree().process_frame
	checar(fracos.is_empty(), "todo pedido chega a perfeito: %s" % [fracos])
	checar(iguais <= n / 12, "o look de outro pedido quase nunca serve (%d de %d)" % [iguais, n])


func _sorteio() -> void:
	for t in ["cosplay", "moda"]:
		for cheio in [false, true]:
			Jogo.extras.erase("estilo")
			var e := Estilo.estado()
			if cheio:
				for c in Estilo.colecoes(t):
					e["colecoes"][c] = 1
				e["feitos"][t] = 30
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			var vistos := {}
			var ultimo := {}
			var menor := 999
			var rar := [0, 0, 0, 0]
			var tribo_seguida := 0
			var antes := ""
			for k in 300:
				Jogo.dia = 1 + k / 5
				var q := PedidoEstilo.sortear(t, rng)
				if q == "":
					checar(false, t + ": sorteio vazio")
					break
				if not cheio:
					checar(PedidoEstilo.possivel(q, t), q + " cabe no acervo")
				if ultimo.has(q):
					menor = mini(menor, k - int(ultimo[q]))
				ultimo[q] = k
				vistos[q] = true
				rar[int(PedidoEstilo.banco(t)[q]["rar"])] += 1
				tribo_seguida += int(PedidoEstilo.banco(t)[q]["tribo"] == antes)
				antes = PedidoEstilo.banco(t)[q]["tribo"]
				e["album"][t + ":" + q] = {"n": int(e["album"].get(t + ":" + q, {"n": 0})["n"]) + 1}
				if not cheio:
					e["feitos"][t] = k
			var pesos := PedidoEstilo.pesos(t)
			e["feitos"][t] = 100000
			checar(pesos == PedidoEstilo.pesos(t), t + ": o peso por prática estabiliza")
			var podia := PedidoEstilo._possiveis(t).size()
			print("  %s %s: %d de %d pedidos em 300, volta mais curta %d, raridades %s, mesma tribo seguida %d" % [t, "completo" if cheio else "básico", vistos.size(), podia, menor, rar, tribo_seguida])
			checar(podia >= (50 if cheio else 14), "%s: pedidos que bastem (%d)" % [t, podia])
			checar(vistos.size() >= podia * 0.9, t + ": quase todos aparecem")
			checar(menor > mini(20, int(podia * 0.6)), "%s: ninguém volta antes do descanso (%d)" % [t, menor])
			checar(tribo_seguida < 45, t + ": assunto varia")
	Jogo.dia = 1


func _guardar() -> void:
	Laboratorio.comecar("geek")
	Jogo.extras.erase("estilo")
	Jogo.dinheiro = 100000.0
	checar(Estilo.trava("engrenagem", "cosplay", 99) == "pratica", "coleção boa pede prática")
	checar(Estilo.trava("vento", "cosplay", 1) == "nivel", "e nível")
	Estilo.estado()["feitos"]["cosplay"] = 30
	var antes := Estilo.acervo("cosplay").size()
	var d := Jogo.dinheiro
	Jogo.extras["legado"] = {"nivel": 12}
	checar(PalcoEstilo.comprar("vento", "cosplay"), "compra")
	checar(Estilo.acervo("cosplay").size() > antes and Jogo.dinheiro < d, "a coleção entra e o dinheiro sai")
	checar(not PalcoEstilo.comprar("vento", "cosplay"), "não compra duas vezes")
	var p := PedidoEstilo.avulso("montar_cosplay", 3)
	p["look"] = Estilo.montar(p, "cosplay")
	p["notas"] = Estilo.avaliar(p["look"], p)
	p["satisfacao"] = float(p["notas"]["satisfacao"])
	PedidoEstilo.terminar(p)
	checar(PedidoEstilo.paginas("cosplay") == 1, "página no álbum")
	var volta: Variant = JSON.parse_string(JSON.stringify(Jogo.extras["estilo"]))
	Jogo.extras["estilo"] = volta
	checar(Estilo.tem_colecao("vento") and PedidoEstilo.paginas("cosplay") == 1 and Estilo.feitos("cosplay") == 31, "sobrevive ao save")
	var q := PedidoEstilo.sortear("cosplay", RandomNumberGenerator.new())
	checar(q != "" and (Estilo.estado()["historico"]["cosplay"] as Array).size() == 2, "e o histórico continua")
	var f := PedidoEstilo.novo("montar_look", str(PedidoEstilo.gente()["zuleica"]["modelo"]), RandomNumberGenerator.new(), "jantar_sogros")
	checar(f["gente"] == "zuleica" and not f["foge"].has("chamativo"), "o gosto da freguesa entra por cima")
	for k in 3:
		f["satisfacao"] = 0.9
		PedidoEstilo.terminar(f)
	checar(PedidoEstilo.afinidade("zuleica") == 3, "vira da casa")
	Laboratorio.sair()


func _espera(n: int) -> void:
	for k in n:
		await get_tree().process_frame


## Um cliente de verdade entra por isto, é atendido, paga e sai vestido.
func _cliente() -> void:
	for par in [["geek", "montar_cosplay", "est_cosplay"], ["roupas", "montar_look", "est_looks"]]:
		Laboratorio.comecar(par[0])
		var l := Negocio.nova_loja() as LojaVarejo
		add_child(l)
		await _espera(4)
		var b0 := l.bancada_servico()
		var b := l.colocar_peca({"id": par[2], "pos": [b0.position.x, 0, b0.position.z + 2.0], "giro": 0}) as BancadaServico
		checar(b != null and Servicos.estacoes().has(par[2]) or b != null, par[2] + " monta")
		l.proximo_servico = par[1]
		l._novo_cliente()
		var c := l.clientes[-1] as ClienteServico
		checar(c != null and not c.estilo.is_empty(), par[1] + ": o cliente traz o pedido")
		checar(Traje.adultos().has(c.modelo_id()), "e veste o acervo (%s)" % c.modelo_id())
		checar(c.fala_do_servico().length() > 20, "ele descreve")
		c.estilo["look"] = Estilo.montar(c.estilo, c.estilo["tipo"])
		var t := Servicos.criar(par[1])
		t["estilo"] = c.estilo
		t["notas"] = ["bom"]
		c.estilo["satisfacao"] = 0.8
		c.estilo["notas"] = Estilo.avaliar(c.estilo["look"], c.estilo)
		var paga := Servicos.terminar(t)
		checar(paga > 40.0, "paga R$ %.2f" % paga)
		c.estado = "esperando_servico"
		c.servico_pronto("bom", paga, 0.8)
		checar(c.find_children("Traje_*", "MeshInstance3D", true, false).size() > 0, "sai andando vestido")
		await _espera(3)
		remove_child(l)
		l.free()
		Laboratorio.sair()


## A tela inteira com o mouse: abas, peça, tom, pergunta, espelho, coleções e pronto.
func _palco() -> void:
	Laboratorio.comecar("geek")
	var l := Negocio.nova_loja() as LojaVarejo
	add_child(l)
	var robo := RoboOficina.new()
	add_child(robo)
	await robo.q(4)
	var b := l.bancada_servico()
	l.process_mode = Node.PROCESS_MODE_DISABLED
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var t := Servicos.criar("montar_cosplay")
	t["estilo"] = PedidoEstilo.avulso("montar_cosplay", 5, "raio_bairro")
	robo.tela = b.abrir(null, t)
	robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
	await robo.q(3)
	var p: PalcoEstilo = robo.tela.estilo
	var r := RoboEstilo.new(robo, p)
	checar(p != null and p._grade.get_child_count() >= 10, "a grade abre com as roupas")
	await r.clicar(p._bt_pronto)
	checar(r.vivo(), "não entrega de roupa de provador")
	await r.clicar(p._bt_pergunta)
	checar(int(p.pedido["perguntas"]) == 1 and p._notas.visible, "pergunta e anota")
	await r.clicar(p._ui.find_child("Colecoes", true, false))
	checar(p._colecoes != null, "abre as coleções")
	await r.clicar(p._colecoes.find_child("FecharColecoes", true, false))
	checar(p._colecoes == null, "e fecha")
	await r.clicar(p._grade.get_node("Peca_tr_raio"))
	checar(str(p.look.get("tronco", {}).get("id", "")) == "tr_raio", "toca e veste")
	await r.clicar(p._tons.get_node("Tirar"))
	checar(not p.look.has("tronco"), "tira")
	await r.atender()
	await r.clicar(p._bt_espelho)
	checar(p._coracoes.visible and int(p.pedido["espelhos"]) == 1, "o espelho responde")
	for k in 5:
		await r.clicar(p._bt_espelho)
	checar(int(p.pedido["espelhos"]) == PedidoEstilo.espelhos_max(p.pedido), "o espelho tem limite")
	await r.entregar()
	checar(is_instance_valid(robo.tela) and robo.tela.painel_visivel(), "chega no recibo")
	checar(Servicos.nota(t) == "perfeito", "bem vestido, nota perfeita (%s, %.2f)" % [Servicos.nota(t), float(t["estilo"].get("satisfacao", 0))])
	robo.tela._album("cosplay", 0)
	await robo.q(2)
	robo.tela._colecoes("cosplay")
	await robo.q(2)
	robo.tela._lista()
	l.fechar_tela()
	await robo.q(3)
	checar(not PalcoEstilo.aberto and not get_viewport().disable_3d, "devolve a loja")
	remove_child(l)
	l.free()
	Laboratorio.sair()
