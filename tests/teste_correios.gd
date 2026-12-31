extends Node
## A empresa de correios de ponta a ponta: receber, pesar, medir, embalar, carimbar, gaiola, malote, van, retirada, entrega na cidade,
## equipe sozinha, unidade sem o jogador, save, arremesso e viagem entre ramos. Os minijogos são jogados com o mouse de verdade.
## godot --headless --fixed-fps 60 --path . res://tests/teste_correios.tscn [-- <parte> ...]

var _total := 0
var _falhas := 0
var loja: LojaCorreios
var robo: RoboOficina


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
	Jogo.caminho_save = "user://teste_correios.json"
	Engine.max_fps = 0
	robo = RoboOficina.new()
	add_child(robo)
	var testes := [_contas, _fluxo, _errado, _retirada, _entrega, _etiqueta, _enchimento, _carga, _cargas, _volta, _especiais, _noite, _rastreio, _equipe_especial, _longe_especial, _arremesso, _esteira_e_aparelhos, _equipe, _sem_jogador, _save, _viagem, _tutorial, _aplicativo]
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

func _pessoa(cargo: String, nota := 65.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cargo) + Jogo.funcionarios.size()
	var f := Jogo.gerar_candidato(rng, cargo)
	for a in f.get("atributos", {}):
		f["atributos"][a] = nota
	return f


func _empresa(porte := "cor_bairro", nivel := 9) -> String:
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


func _abrir(porte := "cor_bairro", nivel := 9, cargos: Array = []) -> void:
	var id := _empresa(porte, nivel)
	Imperio.trocar(id)
	Jogo.dinheiro = 4000.0
	for c in cargos:
		Jogo.funcionarios.append(_pessoa(c))
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	loja._rng.seed = 5
	await _quadros(4)


## O nível desta agência (o próprio dela, contado do 1).
func _casa_no(n: int) -> void:
	Jogo.nivel = n
	Jogo.xp = Jogo.xp_do_nivel(n)


func _abre_porta() -> void:
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	await _quadros(2)


func _freguez(motivo: String, cont := "", dest := "") -> ClienteCorreios:
	loja.proximo_motivo = motivo
	loja.proximo_conteudo = cont
	loja.proximo_destino = dest
	loja._novo_cliente()
	var c := loja.clientes[-1] as ClienteCorreios
	await _ate(func(): return not is_instance_valid(c) or (c.estado == "caixa" and c.chegou()), 40.0)
	return c


## Joga o que estiver na tela com o ponteiro. `carimbo` = destino a bater ("" = o certo).
func _jogar(carimbo := "") -> bool:
	robo.tela = loja._tela_aberta
	var t: TelaCorreio = loja._tela_aberta
	var q0 := Engine.get_process_frames()
	while is_instance_valid(t) and not t._fechando:
		if OS.has_environment("VER") and robo.vivo() and Engine.get_process_frames() % 60 == 0:
			print("    ", t.palco.mini.passo, " notas ", t.notas)
		if Engine.get_process_frames() - q0 > 60 * 60:
			print("    parou em ", t.palco.mini.passo if t.palco != null else "?")
			return false
		if not robo.vivo():
			await _quadros()
			continue
		await _quadros(28)  # a câmera chega
		if not robo.vivo():
			continue
		var m: MiniCorreio = t.palco.mini
		if m is MiniBolha and m.qual == "papel":
			robo.botao(true)
			for c in m._cantos.duplicate():
				await robo.ir(c[0], 3)
			robo.botao(false)
			continue
		if m is MiniBolha and m.qual == "flocos":
			await robo.ir(m.centro())
			robo.botao(true)
			await _ate(func(): return not robo.vivo() or m._nivel >= 0.8, 5.0)
			robo.botao(false)
			continue
		if m is MiniLacre:
			await robo.ir(m._alvo)
			robo.botao(true)
			await _ate(func(): return not robo.vivo() or m._cera >= 0.8, 5.0)
			robo.botao(false)
			await _quadros(3)
			await _ate(func(): return not robo.vivo() or (m._t > 0.5 and absf(m._sinete.position.x - m._alvo.x) < 0.006), 6.0)
			robo.botao(true)
			await _quadros(2)
			robo.botao(false)
			continue
		if m is MiniEtiqueta and m.linha_errada() < 0:
			m.confirmar()
			continue
		if m is MiniCarga and m.gesto().is_empty():
			m.confirmar()
			await _quadros(20)
			continue
		if m is MiniBolha and m.qual == "bolha":
			await robo.ir(m.centro() + Vector3(MiniBolha.RAIO, 0, 0))
			robo.botao(true)
			for k in 90:
				if not robo.vivo():
					break
				await robo.ir(m.centro() + Vector3(cos(k * 0.35), 0, sin(k * 0.35)) * MiniBolha.RAIO, 2)
			robo.botao(false)
			continue
		var g: Array = m.gesto()
		if m is MiniCarimbo and carimbo != "":
			for c in m._carimbos:
				if c[1] == carimbo:
					g[0] = c[2]
		if not g.is_empty():
			await robo.arrastar(g[0], g[1], 16)
		await _quadros(10)
	await _quadros(30)  # a tela termina de fechar
	return true


# --- Testes ---------------------------------------------------------------------------------------

func _contas() -> void:
	_empresa()
	Imperio.trocar(Imperio.terrenos().keys()[0])
	Correio.estado()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var perto := Correio.sortear(rng, "livros", "bairro")
	var longe := perto.duplicate()
	longe["destino"] = "capital"
	var urgente := perto.duplicate()
	perto["expresso"] = false
	longe["expresso"] = false
	urgente["expresso"] = true
	checar(Correio.preco(longe) > Correio.preco(perto) and Correio.preco(urgente) > Correio.preco(perto), "frete por distância e pressa (%.1f, %.1f, %.1f)" % [Correio.preco(perto), Correio.preco(longe), Correio.preco(urgente)])
	var pesado := perto.duplicate()
	pesado["peso"] = float(perto["peso"]) + 3.0
	checar(Correio.preco(pesado) > Correio.preco(perto), "e por peso")
	var cods := {}
	for i in 60:
		cods[Correio.codigo({"id": i + 1})] = true
	checar(cods.size() == 60, "60 pacotes, 60 códigos")
	checar(not Correio.rotas().has("ilha") and Correio.rotas().size() == 4, "começa com quatro rotas")
	Jogo.nivel = 13
	Jogo.xp = Jogo.xp_do_nivel(13)
	Jogo.dinheiro = 9000.0
	checar(Correio.abrir_rota("ilha") and Correio.rotas().has("ilha") and Jogo.dinheiro < 9000.0, "abre a rota da ilha")
	checar(Correio.comprar_equip("digital") and Correio.tem_equip("digital") and not Correio.comprar_equip("digital"), "compra a balança digital uma vez só")
	checar(Correio.comprar_veiculo("furgao") and Correio.cabe_na_van() == 28, "furgão leva 28")


func _fluxo() -> void:
	await _abrir()
	checar(loja.com_papel("gaiola").size() >= 4 and loja.com_papel("embalar").size() >= 1 and loja.com_papel("retirada").size() >= 1 and loja.balcao is BalcaoPostal, "a agência nasce com balcão, mesa, gaiolas e estante")
	await _abre_porta()
	var c: ClienteCorreios = await _freguez("enviar", "bule", "serra")
	checar(is_instance_valid(c) and c.estado == "caixa", "o freguês chega ao balcão")
	await _quadros(40)
	checar(is_instance_valid(c._coisa) and c._coisa.get_parent() is BalcaoPostal, "e põe o bule em cima dele")
	var antes := Jogo.dinheiro
	var j := loja.jogador
	c.interagir(j)
	await _quadros(3)
	checar(loja._tela_aberta is TelaCorreio, "atender abre o trabalho de mão")
	loja._tela_aberta.fechar()
	await _quadros(40)
	checar(not c.reservado and Correio.soltos().filter(func(p): return p["etapa"] == "recebido").is_empty(), "sair no meio não recebe nada")
	c.interagir(j)
	await _quadros(3)
	checar(await _jogar(), "pesa e mede até o fim")
	await _quadros(5)
	var ps := Correio.em("balcao")
	checar(ps.size() == 1 and Jogo.dinheiro > antes, "pagou (R$ %.2f) e o pacote ficou no balcão" % (Jogo.dinheiro - antes))
	var p: Dictionary = ps[0]
	await _quadros(25)
	var solto: PacoteSolto = loja._soltos.get(int(p["id"]))
	checar(solto != null and solto.acao(j) != "", "dá pra pegar: %s" % (solto.acao(j) if solto != null else ""))
	solto.interagir(j)
	checar(j.segura("pacote") and p["onde"] == "mao" and j.mao.get_child_count() > 0, "está na mão, e se vê")
	j.soltar_item()
	await _quadros(30)
	checar(p["onde"] == "chao" and loja._soltos.has(int(p["id"])), "largar põe no chão, não some")
	loja._soltos[int(p["id"])].interagir(j)
	var g := loja.gaiola_de("serra")
	checar(g.acao(j).begins_with("!"), "a gaiola não aceita sem embalar")
	var mesa: MesaEmbalar = loja.com_papel("embalar")[0]
	var caixas := Mercadoria.na_reserva("caixa_" + str(p["tam"]))
	mesa.interagir(j)
	await _quadros(3)
	checar(loja._tela_aberta is TelaCorreio and (loja._tela_aberta as TelaCorreio).passos.has("bolha"), "frágil pede bolha")
	checar(await _jogar(), "embala até o fim")
	await _quadros(5)
	checar(p["etapa"] == "pronto" and p["caixa"] == p["tam"] and p["bolha"] and p["selo"] == "serra", "caixa certa, bolha, fita (%s) e carimbo" % p["fita"])
	checar(Mercadoria.na_reserva("caixa_" + str(p["tam"])) == caixas - 1, "gastou uma caixa do estoque")
	checar(j.segura("pacote"), "e volta pronto pra mão")
	g.interagir(j)
	checar(p["onde"] == "gaiola" and j.mao_vazia(), "foi pra gaiola da serra")
	g.interagir(j)
	checar(j.segura("malote") and p["onde"] == "malote", "fecha o malote")
	await _quadros(30)
	checar(p["onde"] == "malote", "e ele continua na mão")
	loja.van.interagir(j)
	checar(p["onde"] == "van" and j.mao_vazia(), "carrega a van")
	checar(loja.van.acao(j) != "" and not loja.van.acao(j).begins_with("!"), "despachar: %s" % loja.van.acao(j))
	loja.van.interagir(j)
	checar(p["onde"] == "viagem" and loja.van.estado == "saindo", "a van sai")
	checar(await _ate(func(): return loja.van.parada(), 60.0), "e volta vazia pra vaga")
	Correio.virar_dia(loja._rng)
	checar(Correio.pacote(p["id"]).get("onde", "") == "viagem" or not Correio.pacotes().has(str(p["id"])), "viaja o prazo da rota")
	Correio.virar_dia(loja._rng)
	checar(not Correio.pacotes().has(str(p["id"])), "e chega")
	checar(Acontecimentos.estado()["lista"].any(func(a): return a["tipo"] == "pacote_entregue"), "vira acontecimento")


func _errado() -> void:
	await _abrir()
	await _abre_porta()
	var j := loja.jogador
	var p := Correio.receber(Correio.sortear(loja._rng, "meias", "litoral"))
	Correio.por(p, "mao")
	j.segurar({"tipo": "pacote", "id": p["id"]})
	(loja.com_papel("embalar")[0] as MesaEmbalar).interagir(j)
	await _quadros(3)
	await _jogar("serra")
	checar(p["selo"] == "serra", "dá pra carimbar o destino errado")
	var g := loja.gaiola_de("serra")
	g.interagir(j)
	g.interagir(j)
	loja.van.interagir(j)
	loja.van.interagir(j)
	var multa := Correio.virar_dia(loja._rng) + Correio.virar_dia(loja._rng)
	checar(p["etapa"] == "recebido" and p["onde"] == "chao" and p["voltou"] and multa > 0.0, "ele passeia, volta e custa multa (R$ %.0f)" % multa)
	checar(TelaCorreio.passos_de(p) == ["carimbo"], "e só precisa de carimbo novo")
	var q := Correio.receber(Correio.sortear(loja._rng, "globo", "bairro"))
	Correio.embalar(q, "m", false, "bom", "bairro")
	var quebra := 0
	for i in 100:
		q["lugar"] = "bairro"
		q["tentou"] = true
		quebra += int(Correio.fim_da_viagem(q, loja._rng) == "quebrou")
	checar(quebra > 45 and quebra < 85, "vidro sem bolha quebra em %d%% das viagens" % quebra)


func _retirada() -> void:
	await _abrir()
	var j := loja.jogador
	var na_rua := Correio.em("chao").filter(func(p): return p["etapa"] == "chegada")
	checar(na_rua.size() >= 3, "a unidade começa com encomendas na calçada (%d)" % na_rua.size())
	var est: EstanteRetirada = loja.com_papel("retirada")[0]
	for p in na_rua:
		await _quadros(20)
		loja._soltos[int(p["id"])].interagir(j)
		est.interagir(j)
	checar(Correio.em("estante").size() == na_rua.size() and j.mao_vazia(), "todas na estante")
	await _abre_porta()
	var c: ClienteCorreios = await _freguez("retirar")
	checar(c is ClienteCorreios and c.motivo == "retirar", "alguém vem buscar o %s" % Correio.codigo(c.pacote))
	c.interagir(j)
	var outro: Dictionary = Correio.em("estante").filter(func(p): return int(p["id"]) != int(c.pacote["id"]))[0]
	loja.pegar_pacote(j, outro)
	c.interagir(j)
	checar(j.segura("pacote") and is_instance_valid(c) and c.estado == "caixa", "o pacote errado ele não aceita")
	est.interagir(j)
	loja.pegar_pacote(j, c.pacote)
	var antes := Jogo.dinheiro
	c.interagir(j)
	checar(j.mao_vazia() and c.estado == "saindo" and Correio.pacote(c.pacote["id"]).is_empty() and Jogo.dinheiro > antes, "o certo ele leva e paga a guarda")


func _entrega() -> void:
	await _abrir()
	await _abre_porta()
	var j := loja.jogador
	CmdCorreios.encher(loja._rng, 3)
	var g := loja.gaiola_de("bairro")
	g.interagir(j)
	checar(Correio.em("bolsa").size() == 3 and j.mao_vazia(), "três pacotes na bolsa, mãos livres")
	await _quadros(5)
	var el := loja.entrega_local
	checar(el._gente.size() == 3, "três pessoas esperando, cada uma no seu endereço")
	var antes := Jogo.dinheiro
	for i in 3:
		var no := el.mais_perto()
		j.global_position = no.global_position + Vector3(0, 0.1, 1.2)
		await _quadros(3)
		for x in no.get_children():
			if x is PontoToque:
				checar(x.acao(j) != "", "no portão: %s" % x.acao(j))
				x.interagir(j)
				break
	checar(Correio.em("bolsa").is_empty() and Jogo.dinheiro > antes, "entregues em mãos, com gorjeta (R$ %.1f)" % (Jogo.dinheiro - antes))
	await _quadros(260)
	checar(el.get_child_count() == 0, "e cada um entra em casa")


## A etiqueta com erro: a ficha e ela só diferem numa linha; achar e corrigir conserta, deixar passar faz o pacote voltar.
func _etiqueta() -> void:
	await _abrir()
	await _abre_porta()
	var j := loja.jogador
	var ruins := []
	for campo in ["nome", "num", "cidade", "cep"]:
		for i in 40:
			var q := {"id": i + 1, "destino": Correio.rotas()[i % 4], "erro": campo}
			var f := Correio.ficha(q)
			var e := Correio.etiqueta(q)
			var dif := f.keys().filter(func(k): return f[k] != e[k])
			var opcoes := {}
			for k in 5:
				opcoes[Correio.trocado(q, campo, k)] = true
			if dif != [campo] or opcoes.size() < 2 or opcoes.has(f[campo]):
				ruins.append([campo, i, f[campo], opcoes.keys()])
	checar(ruins.is_empty(), "160 etiquetas: só a linha do erro muda, e as opções erradas são outras %s" % str(ruins.slice(0, 2)))
	_casa_no(3)
	var com := 0
	for i in 200:
		com += int(Correio.sortear(loja._rng).has("duvida"))
	checar(com > 35 and com < 90, "%d de 200 chegam com a etiqueta pra conferir" % com)
	_casa_no(1)
	com = 0
	for i in 100:
		com += int(Correio.sortear(loja._rng).has("duvida"))
	checar(com == 0, "na agência recém-aberta, nenhuma")
	_casa_no(3)
	for campo in ["num", "cep"]:
		var p := Correio.receber(Correio.sortear(loja._rng, "livros", "serra"))
		p["duvida"] = true
		p["erro"] = campo
		Correio.por(p, "mao")
		j.segurar({"tipo": "pacote", "id": p["id"]})
		(loja.com_papel("embalar")[0] as MesaEmbalar).interagir(j)
		await _quadros(3)
		checar((loja._tela_aberta as TelaCorreio).passos == ["caixa", "fita", "etiqueta", "carimbo"], "entra o passo da etiqueta")
		var xp := int((Progressao._hoje()["feitos"] as Dictionary).get("conferir", [0, 0])[0])
		checar(await _jogar(), "acha a linha errada (%s) e cola a certa" % campo)
		checar(not p.has("erro") and not p.has("duvida") and int(Progressao._hoje()["feitos"]["conferir"][0]) == xp + 1, "etiqueta consertada, com XP")
		j.esvaziar_mao()
	var q := Correio.receber(Correio.sortear(loja._rng, "livros", "serra"))
	q.merge({"duvida": true, "erro": "num"}, true)
	Correio.embalar(q, "p", false, "bom", "serra")
	Correio.conferida(q, false)
	q["lugar"] = "serra"
	checar(Correio.porque_volta(q) == "etiqueta" and Correio.fim_da_viagem(q, loja._rng) == "voltou" and not Correio.nao_bate(q), "número errado que passou: volta (e na triagem não se vê)")
	q["erro"] = "cep"
	checar(Correio.nao_bate(q), "CEP de outra rota a triagem pega")


## Cada coisa tem o enchimento dela; cacto com plástico-bolha estoura tudo e volta pra escolha.
func _enchimento() -> void:
	await _abrir()
	_casa_no(3)
	await _abre_porta()
	var j := loja.jogador
	for par in [["bule", "bolha"], ["cacto", "papel"], ["globo", "flocos"]]:
		var p := Correio.receber(Correio.sortear(loja._rng, par[0], "serra"))
		Correio.por(p, "mao")
		j.segurar({"tipo": "pacote", "id": p["id"]})
		(loja.com_papel("embalar")[0] as MesaEmbalar).interagir(j)
		await _quadros(3)
		checar(await _jogar() and p["bolha"] and float(p["protege"]) == 1.0, "%s: %s protege de todo" % par)
		j.esvaziar_mao()
	var c := Correio.receber(Correio.sortear(loja._rng, "cacto", "serra"))
	Correio.por(c, "mao")
	j.segurar({"tipo": "pacote", "id": c["id"]})
	(loja.com_papel("embalar")[0] as MesaEmbalar).interagir(j)
	await _quadros(3)
	robo.tela = loja._tela_aberta
	var t: TelaCorreio = loja._tela_aberta
	await _quadros(30)
	await robo.arrastar(t.palco.mini.gesto()[0], t.palco.mini.gesto()[1], 16)
	await _ate(func(): return is_instance_valid(t) and t.palco != null and t.palco.mini is MiniBolha, 5.0)
	await _quadros(30)
	var m := t.palco.mini as MiniBolha
	await robo.arrastar(m._ofertas["bolha"][1], m._no.position, 16)
	checar(m.qual == "bolha", "escolhe plástico-bolha pro cacto")
	await robo.ir(m.centro() + Vector3(MiniBolha.RAIO, 0, 0))
	robo.botao(true)
	for k in 60:
		if m.qual == "":
			break
		await robo.ir(m.centro() + Vector3(cos(k * 0.35), 0, sin(k * 0.35)) * MiniBolha.RAIO, 2)
	robo.botao(false)
	checar(m.qual == "" and m.erros == 1 and m._ofertas.size() == 3, "estoura tudo e volta pra escolha")
	t.fechar()
	await _quadros(40)
	var quebra := [0, 0]
	for i in 200:
		for k in 2:
			quebra[k] += int(Correio.fim_da_viagem({"destino": "serra", "selo": "serra", "lugar": "serra", "fragil": true, "bolha": true, "fita": "bom", "protege": [1.0, 0.5][k], "tentou": true}, loja._rng) == "quebrou")
	checar(quebra[0] == 0 and quebra[1] > 35 and quebra[1] < 100, "enchimento meia-boca quebra em %d%% das viagens" % (quebra[1] / 2))


## A ficha do despacho, o que fica e o quebra-cabeça da carga.
func _carga() -> void:
	await _abrir()
	_casa_no(3)
	var j := loja.jogador
	var ds := ["serra", "capital", "litoral"]
	var ps := []
	for i in 7:
		var p := Correio.receber(Correio.sortear(loja._rng, ["bule", "livros", "urso", "cacto", "violao", "meias", "queijo"][i], ds[i % 3]))
		Correio.embalar(p, p["tam"], p["fragil"], "bom", p["destino"])
		Correio.por(p, "van", p["destino"])
		ps.append(p)
	checar(Correio.rotas_da_van() == ["serra", "litoral", "capital"], "as paradas, da mais perto pra mais longe")
	loja.van.interagir(j)
	await _quadros(30)
	checar(loja._tela_aberta is TelaDespacho, "van com carga abre a ficha do despacho")
	var gas := Correio.combustivel()
	(loja._tela_aberta.find_child("Fica_capital", true, false) as Button).pressed.emit()
	await _quadros(3)
	checar(Correio.em("van", "capital").is_empty() and Correio.em("gaiola", "capital").size() == 2 and Correio.combustivel() < gas, "a rota da capital fica pra próxima, e o combustível cai")
	for p in Correio.em("gaiola", "capital"):
		Correio.por(p, "van", "capital")
	(loja._tela_aberta.find_child("Arrumar", true, false) as Button).pressed.emit()
	await _quadros(5)
	checar(loja._tela_aberta is TelaCorreio and (loja._tela_aberta as TelaCorreio).palco.mini is MiniCarga, "arrumar abre a prancheta")
	var m: MiniCarga = (loja._tela_aberta as TelaCorreio).palco.mini
	var a := m.blocos[0]
	var b := m.blocos.filter(func(x): return x != a and x.t.x >= a.t.x)[0] as MiniCarga.Bloco
	a.pos = Vector2i(3, 0)
	b.pos = Vector2i(3, m.linha_de(b, 3))
	checar(a.fragil and b.pos.y > 0 and m.esmagado(a) and m.problemas() > 0, "peso em cima do frágil acende")
	a.pos = Vector2i(-1, -1)
	b.pos = Vector2i(-1, -1)
	var x1 := m.blocos.filter(func(x): return x.parada == 1)[0] as MiniCarga.Bloco
	var x3 := m.blocos.filter(func(x): return x.parada > 1)[0] as MiniCarga.Bloco
	x1.pos = Vector2i(5, 0)
	x3.pos = Vector2i(1, 0)
	checar(m.preso(x1) and not m.preso(x3), "a primeira parada atrás da última fica presa")
	x1.pos = Vector2i(-1, -1)
	x3.pos = Vector2i(-1, -1)
	checar(await _jogar(), "encaixa tudo e fecha as portas")
	checar(loja.van.arrumada == "perfeito", "seguindo a solução, carga de mestre")
	await _ate(func(): return loja._tela_aberta is TelaDespacho, 4.0)
	var d := Jogo.dinheiro
	gas = Correio.combustivel()
	(loja._tela_aberta.find_child("Ir", true, false) as Button).pressed.emit()
	await _quadros(3)
	checar(loja.van.estado == "saindo" and absf(d - Jogo.dinheiro - gas * 0.75) < 0.01, "sai gastando 25%% menos (R$ %.2f)" % (d - Jogo.dinheiro))
	var volta := 0.0
	await _ate(func(): return loja.van.estado == "fora", 20.0)
	volta = loja.van._t
	checar(volta < float(Correio.veiculo()["volta"]) * 0.75, "e volta antes (%.0f s)" % volta)
	await _quadros(40)


## Van sorteada de todo jeito: o quebra-cabeça sempre tem saída, e achá-la é barato.
func _cargas() -> void:
	await _abrir("cor_central", 13)
	_casa_no(8)
	Correio.estado()["cargas"] = 20
	var pior := 0.0
	var menor := 99
	var sem := 0
	for v in 30:
		for p in Correio.em("van"):
			Correio.tirar(p)
		for i in 6 + v % 9:
			var p := Correio.receber(Correio.sortear(loja._rng))
			Correio.embalar(p, p["tam"], p["fragil"], "bom", p["destino"])
			Correio.por(p, "van", p["destino"])
		var m := MiniCarga.new()
		var t0 := Time.get_ticks_usec()
		m._escolher_blocos()
		pior = maxf(pior, (Time.get_ticks_usec() - t0) / 1000.0)
		menor = mini(menor, m.blocos.size())
		sem += int(m.solucao.size() != m.blocos.size())
		m.free()
	checar(sem == 0 and menor >= 3, "30 vans: todas têm arrumação perfeita (a menor com %d blocos)" % menor)
	checar(pior < 120.0, "e a conta custa no máximo %.1f ms" % pior)


## Cada motivo de devolução se conserta de um jeito.
func _volta() -> void:
	await _abrir()
	var casos := {"carimbo": ["recebido", ["carimbo"]], "etiqueta": ["recebido", ["etiqueta", "carimbo"]], "rota": ["pronto", []], "ausente": ["pronto", []]}
	for porque: String in casos:
		var p := Correio.receber(Correio.sortear(loja._rng, "meias", "serra"))
		Correio.embalar(p, "p", false, "bom", "litoral" if porque == "carimbo" else "serra")
		if porque == "etiqueta":
			p["erro"] = "num"
		Correio.por(p, "van", "capital" if porque == "rota" else str(p["selo"]))
		if porque == "ausente":
			p["tentou"] = false
			Correio.devolver(p, "ausente")
			Correio.por(p, "chao", "", Vector3(1, 0, 3))
		else:
			Correio.despachar()
			for i in 2:
				Correio.virar_dia(loja._rng)
		checar(p["voltou"] and p["porque"] == porque and p["etapa"] == casos[porque][0] and p["onde"] == "chao", "%s: volta com o motivo (%s)" % [porque, Correio.resumo(p)])
		if p["etapa"] == "recebido":
			checar(TelaCorreio.passos_de(p) == casos[porque][1], "e na mesa pede %s" % str(casos[porque][1]))
		else:
			checar(loja.gaiola_de("serra").aceita_arremesso({"tipo": "pacote", "id": p["id"]}), "e vai direto pra gaiola certa")
		Correio.tirar(p)


## Cada encomenda especial muda o trabalho: os passos na mesa e onde ela pode ir.
func _especiais() -> void:
	await _abrir()
	await _abre_porta()
	var j := loja.jogador
	var antes := 0
	for i in 200:
		antes += int(Correio.especial(Correio.sortear(loja._rng)) != "")
	_casa_no(8)
	var agora := {}
	for i in 400:
		var e := Correio.especial(Correio.sortear(loja._rng))
		agora[e] = int(agora.get(e, 0)) + 1
	checar(antes == 0 and agora.size() == 5 and int(agora[""]) > 300, "no nível 1 nenhuma especial; no 8, as quatro de vez em quando %s" % str(agora))
	checar(Correio.chegar(loja._rng).size() > 0 and range(60).all(func(_i): return Correio.especial(Correio.chegar(loja._rng)) == ""), "de fora só chega coisa comum")
	var passos := {"caracol": ["caixa", "furos", "fita", "carimbo"], "sorvete": ["gelo", "fita", "carimbo"], "tapete": ["carimbo"], "mala": ["lacre", "carimbo"]}
	var g: GaiolaDestino = loja.gaiola_de("serra")
	for c: String in passos:
		var p := Correio.receber(Correio.sortear(loja._rng, c, "serra"))
		var caixas := Correio.quantos_tem("caixa_" + str(p["tam"]))
		Correio.por(p, "mao")
		j.segurar({"tipo": "pacote", "id": p["id"]})
		(loja.com_papel("embalar")[0] as MesaEmbalar).interagir(j)
		await _quadros(3)
		checar((loja._tela_aberta as TelaCorreio).passos == passos[c], "%s: %s" % [c, str(passos[c])])
		checar(await _jogar() and p["etapa"] == "pronto", "%s: pronto (gelo %s, nota %.1f)" % [c, str(p.get("gelo", "-")), float(p["nota"])])
		checar(caixas - Correio.quantos_tem("caixa_" + str(p["tam"])) == (1 if c == "caracol" else 0), "caixa de papelão só pro caracol")
		checar(j.segura("pacote") and j.mao.get_child_count() > 0, "e está na mão")
		var item := {"tipo": "pacote", "id": p["id"]}
		if c == "tapete":
			checar(g.acao(j).begins_with("!") and not g.aceita_arremesso(item), "o tapete não entra na gaiola")
			checar(not loja.van.acao(j).begins_with("!") and loja.van.acao(j) != "", "vai direto pra van")
			var livre := Correio.cabe_na_van()
			loja.van.interagir(j)
			checar(livre - Correio.cabe_na_van() == 3, "e ocupa o lugar de três")
			checar(MiniCarga.tamanho_de(p) == Vector2i(4, 1), "na carga, quatro casas")
		else:
			checar(g.aceita_arremesso(item), "%s vai pra gaiola" % c)
			j.esvaziar_mao()
			Correio.por(p, "gaiola", "serra")


## O que não pode dormir aqui: sorvete derrete, caracol foge. Pronto, aguenta uma noite.
func _noite() -> void:
	await _abrir()
	var fim := {}
	for c in ["caracol", "sorvete"]:
		for pronto in [false, true]:
			var p := Correio.receber(Correio.sortear(loja._rng, c, "serra"))
			if pronto:
				Correio.embalar(p, p["tam"], false, "bom", "serra")
			Correio.por(p, "chao", "", Vector3.ZERO)
			var r := []
			for n in 2:
				r.append(Correio.passar_a_noite(p))
			fim[c + ("_pronto" if pronto else "")] = r
	checar(fim == {"caracol": ["fugiu", "fugiu"], "caracol_pronto": ["", "fugiu"], "sorvete": ["derreteu", "derreteu"], "sorvete_pronto": ["", "derreteu"]}, "%s" % str(fim))
	for p in Correio.pacotes().values():
		Correio.tirar(p)
	var s := Correio.receber(Correio.sortear(loja._rng, "sorvete", "serra"))
	Correio.por(s, "chao", "", Vector3.ZERO)
	checar(Correio.virar_dia(loja._rng) >= float(s["preco"]) and Correio.pacote(s["id"]).is_empty() and Correio.livro()[-1]["como"] == "derreteu", "sorvete esquecido vira milk-shake e devolve o dinheiro")
	var c2 := Correio.receber(Correio.sortear(loja._rng, "caracol", "serra"))
	Correio.embalar(c2, "p", false, "bom", "serra")
	Correio.por(c2, "gaiola", "serra")
	Correio.virar_dia(loja._rng)
	checar(c2["etapa"] == "pronto", "caracol com furos dorme uma noite")
	Correio.virar_dia(loja._rng)
	checar(c2["onde"] == "chao" and Correio.em("gaiola", "serra").is_empty(), "e sai da gaiola: não viaja solto")
	checar(c2["etapa"] == "recebido" and c2["caixa"] == "" and TelaCorreio.passos_de(c2).has("furos"), "na segunda ele foge, e é embalar de novo")


## Freguês perguntando do pacote: achar o código e contar a verdade.
func _rastreio() -> void:
	await _abrir()
	_casa_no(3)
	await _abre_porta()
	var j := loja.jogador
	var na_loja := Correio.receber(Correio.sortear(loja._rng, "meias", "serra"))
	na_loja["dia"] = Correio.dia() - 1
	Correio.embalar(na_loja, "p", false, "bom", "serra")
	Correio.por(na_loja, "gaiola", "serra")
	for i in 3:
		var p := Correio.receber(Correio.sortear(loja._rng, "livros", "capital"))
		Correio.embalar(p, "p", false, "bom", "capital")
		Correio.por(p, "van", "capital")
	Correio.despachar()
	for certo in [true, false]:
		loja._numero_cliente += 1
		var c := ClienteCorreios.new()
		loja.add_child(c)
		c.preparar(loja, loja._numero_cliente, "normal", Pedido.new(), loja._rng)
		c.global_position = loja.nascer
		loja.clientes.append(c)
		c.trazer("rastrear", na_loja, Fregues.sortear(loja._rng))
		await _ate(func(): return not is_instance_valid(c) or (c.estado == "caixa" and c.chegou()), 40.0)
		checar(c.acao(j) == Dados.t("cor_acao_rastrear", {"c": Correio.codigo(na_loja)}), "pergunta pelo %s" % Correio.codigo(na_loja))
		c.interagir(j)
		await _quadros(4)
		var t := loja._tela_aberta as TelaRastreio
		checar(t != null and t._lista.get_child_count() == 4 and (t._botoes.get_child(0) as Button).disabled, "lista de códigos; sem olhar, não responde")
		(t.find_child("Cod_%d" % int(na_loja["id"]), true, false) as Button).pressed.emit()
		await _quadros(3)
		checar(t._ficha.get_child_count() == 4, "a história dele, linha por linha")
		var n: int = (Jogo.registro["clientes"] as Array).size()
		(t.find_child("R_loja" if certo else "R_entregue", true, false) as Button).pressed.emit()
		await _quadros(40)
		var nota := float(Jogo.registro["clientes"][n]["nota"])
		if certo:
			checar(nota > 3.8 and na_loja.get("cobrado", false), "a verdade dá nota %.1f, e o pacote fica marcado" % nota)
		else:
			checar(nota < 3.0, "a mentira dá nota %.1f" % nota)
		await _ate(func(): return not is_instance_valid(c) or c.estado != "caixa", 5.0)
	var antes := float(na_loja["nota"])
	Correio.por(na_loja, "van", "serra")
	Correio.despachar()
	checar(float(na_loja["nota"]) >= antes and not na_loja.has("cobrado"), "despachado no dia: promessa cumprida")
	var livro := Correio.livro().size()
	Correio.virar_dia(loja._rng)
	checar(Correio.livro().size() > livro, "entregue entra no livro")
	loja.proximo_motivo = "rastrear"
	loja._novo_cliente()
	checar((loja.clientes[-1] as ClienteCorreios).motivo == "rastrear", "freguês sorteado pergunta por um pacote de verdade")


func _arremesso() -> void:
	await _abrir()
	await _abre_porta()
	var p := Correio.receber(Correio.sortear(loja._rng, "meias", "serra"))
	Correio.embalar(p, "p", false, "bom", "serra")
	Correio.por(p, "mao")
	var item := {"tipo": "pacote", "id": p["id"]}
	var g := loja.gaiola_de("serra")
	checar(g.is_in_group(Arremessaveis.ALVO) and g.aceita_arremesso(item) and loja.van.aceita_arremesso(item) and not (loja.com_papel("retirada")[0] as EstanteRetirada).aceita_arremesso(item), "gaiola e van aceitam; a estante de retirada não")
	var alvo := g.ponto_de_encaixe(item)
	var v := Correio.visual(p)
	var pr := Projetil.lancar(loja, item, v, alvo + Vector3(0, 0.6, 1.2), Vector3(0, 0.6, -2.0), loja.jogador, g)
	for k in 480:
		if not is_instance_valid(pr):
			break
		await _quadros(1)
	await _quadros(25)
	checar(p["onde"] == "gaiola", "arremessado na gaiola: %s" % p["onde"])
	var q := Correio.receber(Correio.sortear(loja._rng, "bule", "serra"))
	Correio.por(q, "mao")
	ItemSolto.largar(loja, {"tipo": "pacote", "id": q["id"]}, [Correio.visual(q)], Vector3(0.5, 0, 0), 0.0)
	await _quadros(40)
	checar(Correio.pacote(q["id"]).is_empty() and get_tree().get_nodes_in_group(ItemSolto.GRUPO).is_empty(), "bule jogado no chão sem embalagem quebra e devolve o dinheiro")


func _esteira_e_aparelhos() -> void:
	await _abrir()
	Correio.estado()["equip"] = ["digital", "leitor", "carimbeira"]
	Jogo.layout["pecas"].append({"id": "esteira_postal", "pos": [-2.4, 0, 0.6], "bracos": true})
	loja.colocar_peca(Jogo.layout["pecas"][-1])
	loja.layout_mudou()
	await _abre_porta()
	var c: ClienteCorreios = await _freguez("enviar", "livros", "capital")
	c.interagir(loja.jogador)
	await _quadros(3)
	checar((loja._tela_aberta as TelaCorreio).passos == ["pesar"], "com leitor, só pesa")
	checar(await _jogar(), "balança digital pesa sozinha")
	var p: Dictionary = Correio.pacotes().values().filter(func(x): return x["etapa"] == "recebido")[0]
	checar(await _ate(func(): return p["onde"] == "mesa", 12.0), "a esteira leva até a mesa (%s)" % p["onde"])
	await _quadros(25)
	(loja.com_papel("embalar")[0] as MesaEmbalar).interagir(loja.jogador)
	await _quadros(3)
	checar(not (loja._tela_aberta as TelaCorreio).passos.has("carimbo"), "carimbeira dispensa o carimbo")
	await _jogar()
	checar(p["selo"] == "capital" and p["etapa"] == "pronto", "e carimba o destino certo")


## Um dia inteiro com a equipe e o jogador parado.
func _equipe() -> void:
	await _abrir("cor_bairro", 9, ["atendente", "separador", "carteiro", "zelador"])
	checar(loja.funcionarios_nos.size() == 4 and loja.funcionarios_nos.all(func(f): return f is EquipeCorreios), "quatro na equipe")
	loja.jogador.global_position = Vector3(-7, 0.05, 11)
	loja.abrir_loja()
	var q0 := Engine.get_process_frames()
	var viu := {}
	var acabou: bool = await _ate(func():
		for f in loja.funcionarios_nos:
			viu[f.estado] = int(viu.get(f.estado, 0)) + 1
		if loja.hora_da_limpeza:
			loja.encerrar_dia()
		return Jogo.fase == "balanco", Ritmo.duracao_dia() + 420.0)
	print("    dia de %.0f s; hoje %s; atendidos %s, perdidos %s; estados %s" % [(Engine.get_process_frames() - q0) / 60.0, Correio.estado()["hoje"], Jogo.registro.get("atendidos"), Jogo.registro.get("perdidos"), viu.keys()])
	checar(acabou, "o dia fecha sozinho (fase %s, %d clientes)" % [Jogo.fase, loja.clientes.size()])
	checar(Correio.hoje("recebidos") >= 5, "a equipe recebeu %d" % Correio.hoje("recebidos"))
	checar(Correio.hoje("embalados") >= Correio.hoje("recebidos") * 0.7, "embalou %d" % Correio.hoje("embalados"))
	checar(Correio.hoje("despachados") >= 4, "despachou %d" % Correio.hoje("despachados"))
	checar(Correio.hoje("retirados") >= 1, "entregou %d retiradas" % Correio.hoje("retirados"))
	checar(Correio.pacotes().values().all(func(p): return p["onde"] != "mao" and p["onde"] != "malote"), "nada perdido no caminho")
	loja.proximo_dia(Jogo.calcular_balanco())
	await _ate(func(): return Jogo.fase == "fechada", 20.0)
	checar(Jogo.fase == "fechada" and Correio.em("braco").is_empty(), "e amanhece outro dia")


## A equipe dá conta sozinha das encomendas especiais e de quem pergunta pelo pacote.
func _equipe_especial() -> void:
	await _abrir("cor_bairro", 9, ["atendente", "separador"])
	_casa_no(8)
	loja.jogador.global_position = Vector3(-7, 0.05, 11)
	await _abre_porta()
	var ps := {}
	var i := 0
	for c in ["caracol", "sorvete", "tapete", "mala"]:
		var p := Correio.receber(Correio.sortear(loja._rng, c, "serra"))
		Correio.por(p, "chao", "", loja.ponto_livre_perto(Vector3(-1.5 + 0.9 * i, 0, -2.0)))
		ps[c] = p
		i += 1
	await _ate(func(): return ps.values().all(func(p): return p["etapa"] == "pronto" and p["onde"] in ["gaiola", "van"]), 150.0)
	checar(ps["tapete"]["onde"] == "van", "o separador leva o tapete direto pra van (%s)" % ps["tapete"]["onde"])
	checar(["caracol", "sorvete", "mala"].all(func(c): return ps[c]["onde"] == "gaiola"), "e o resto pra gaiola %s" % str(ps.values().map(func(p): return p["onde"])))
	Correio.anotar(ps["mala"].duplicate().merged({"id": 900}, true), "ok")
	loja.proximo_motivo = "rastrear"
	var n: int = (Jogo.registro["clientes"] as Array).size()
	loja._novo_cliente()
	checar((loja.clientes[-1] as ClienteCorreios).motivo == "rastrear", "chega alguém perguntando")
	checar(await _ate(func(): return (Jogo.registro["clientes"] as Array).size() > n, 60.0), "o atendente responde e ele vai embora")


## Agência grande sem o jogador por perto: as especiais passam por ela sem travar nada.
func _longe_especial() -> void:
	var id := _empresa("cor_central", 13)
	Imperio.trocar(id)
	_casa_no(9)
	for c in ["atendente", "separador", "carteiro", "atendente", "separador", "carteiro", "gerente"]:
		Jogo.funcionarios.append(_pessoa(c))
	Imperio.trocar(Imperio.MATRIZ)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var foi := 0
	for d in 12:
		Jogo.dia += 1
		foi += int(Imperio.simular(id, rng)["clientes"])
	Imperio.trocar(id)
	var tipos := {}
	for p in Correio.livro() + Correio.pacotes().values():
		tipos[Correio.especial(p)] = true
	checar(foi > 100 and tipos.size() >= 2, "%d fregueses em 12 dias; passaram %s" % [foi, str(tipos.keys())])
	checar(Correio.em("gaiola").all(func(p): return not Correio.gigante(p) and p["etapa"] == "pronto"), "nenhum gigante nem pacote aberto na gaiola")


func _sem_jogador() -> void:
	for caso in [["cor_bairro", 9, 1], ["cor_avenida", 10, 2], ["cor_central", 12, 3]]:
		var id := _empresa(caso[0], caso[1])
		Imperio.trocar(id)
		for c in ["atendente", "separador", "carteiro", "zelador"]:
			for i in (caso[2] if c != "zelador" else 1):
				Jogo.funcionarios.append(_pessoa(c))
		Jogo.funcionarios.append(_pessoa("gerente"))
		Jogo.dinheiro = 3000.0
		Imperio.trocar(Imperio.MATRIZ)
		var rng := RandomNumberGenerator.new()
		rng.seed = 2
		var lucro := 0.0
		var vendas := 0.0
		for d in 14:
			Jogo.dia += 1
			var r := Imperio.simular(id, rng)
			lucro += float(r["lucro"])
			vendas += float(r["vendas"])
			if d in [0, 6, 13]:
				print("    %s dia %d: %d fregueses, %d perdidos, vendas %.0f, cmv %.0f, lucro %.0f, nota %.1f %s" % [caso[0], d, r["clientes"], r["perdidos"], r["vendas"], r.get("cmv", 0), r["lucro"], r["nota"], r["fatos"].map(func(f): return f["chave"])])
		checar(vendas > 1500.0 and lucro > 0.0, "%s: duas semanas sozinha, R$ %.0f/dia de vendas e R$ %.0f/dia de lucro" % [caso[0], vendas / 14, lucro / 14])
	var sem := _empresa("cor_bairro", 9)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 4
	var v := 0.0
	for d in 5:
		Jogo.dia += 1
		v += float(Imperio.simular(sem, rng2)["vendas"])
	checar(v < 200.0, "sem ninguém quase nada entra (R$ %.0f)" % v)


func _save() -> void:
	await _abrir()
	await _abre_porta()
	CmdCorreios.encher(loja._rng, 2)
	var j := loja.jogador
	loja.gaiola_de("serra").interagir(j)
	checar(Correio.em("malote").size() == 2, "malote na mão")
	var antes := Correio.pacotes().size()
	Jogo.salvar()
	loja.free()
	loja = null
	checar(Jogo.carregar(), "salva e carrega no meio do trabalho")
	Jogo.fase = "fechada"
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await _quadros(30)
	checar(Correio.pacotes().size() == antes and Correio.em("malote").is_empty() and Correio.em("gaiola", "serra").size() == 2, "os %d pacotes voltam, e o malote volta pra gaiola" % antes)
	checar(loja._soltos.size() == Correio.soltos().size() and loja._soltos.size() >= 3, "e os soltos aparecem no lugar (%d)" % loja._soltos.size())
	var p: Dictionary = Correio.em("gaiola", "serra")[0]
	checar(int(p["id"]) > 0 and Correio.codigo(p).length() == 4, "código %s" % Correio.codigo(p))


func _viagem() -> void:
	await _abrir("cor_bairro", 9, ["atendente", "separador", "carteiro"])
	await _abre_porta()
	var a: ClienteCorreios = await _freguez("enviar", "urso", "bairro")
	checar(is_instance_valid(a), "com freguês no balcão")
	Jogo.fracao_dia = 0.4
	var id := Imperio.atual()
	var ficou := loja.passar_pra_equipe()
	loja.guardar_soltos()
	loja.free()
	loja = null
	checar(Imperio.trocar(Imperio.MATRIZ, ficou, 0.05) and not Negocio.atual() is NegocioCorreios, "vai pra lanchonete no meio do dia")
	var l := Negocio.nova_loja()
	add_child(l)
	await _quadros(10)
	checar(not l is LojaCorreios, "a lanchonete abre")
	l.free()
	Jogo.fracao_dia = 0.7
	checar(Imperio.trocar(id, {}, 0.05) and Negocio.atual() is NegocioCorreios, "volta pro correio à tarde")
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await _quadros(30)
	checar(Jogo.fase == "aberta", "e a equipe está com a porta aberta (%s)" % Jogo.fase)
	checar(Correio.hoje("recebidos") > 0, "recebeu %d enquanto você estava fora" % Correio.hoje("recebidos"))


func _tutorial() -> void:
	Dados.config["tutorial"] = true
	Jogo.novo_jogo("mina", false, "correios")
	Jogo.fase = "fechada"
	loja = Negocio.nova_loja() as LojaCorreios
	add_child(loja)
	await _quadros(10)
	checar(loja.tutorial is TutorialCorreios, "o ramo tem o tutorial dele")
	if loja.tutorial is TutorialCorreios:
		for id in (loja.tutorial as TutorialCorreios).passos:
			checar(Dados.textos.has("tut_%s_t" % id) and (id == "fim" or Dados.textos.has("tut_%s_ok" % id)), "passo %s tem texto" % id)
	Dados.config["tutorial"] = false
	Jogo.tutorial_feito = true


func _aplicativo() -> void:
	await _abrir("cor_bairro", 9)
	Jogo.dinheiro = 9000.0
	checar(TelaComputador.apps().has("correio"), "o computador tem o aplicativo da agência")
	loja.abrir_computador("correio")
	await _quadros(6)
	var pc: Control = loja._tela_aberta
	var b := pc.find_child("Eqp_digital", true, false) as Button
	checar(b != null and not b.disabled, "vende a balança digital")
	if b != null:
		b.pressed.emit()
	await _quadros(6)
	checar(Correio.tem_equip("digital"), "e ela é sua")
	checar(pc.find_child("Rota_ilha", true, false) != null, "a ilha está à venda")
	loja.fechar_tela()
	checar(not TelaComputador.pecas_do_grupo("tudo").has("chapa"), "catálogo sem chapa")
