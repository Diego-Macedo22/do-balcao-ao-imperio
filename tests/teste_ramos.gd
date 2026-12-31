extends Node
## A experiência de cada loja, como um iniciante: os primeiros passos inteiros em cada ramo (montando do zero e com a loja
## pronta), o guarda-roupa, a porta própria, a placa, paredes originais, piso por quadradinhos e ferramenta encostada.
## godot --headless --fixed-fps 60 res://tests/teste_ramos.tscn   (`-- <teste> [ramo]` roda só um)

const RAMOS := ["roupas", "esportes", "geek", "tecnologia", "correios", "salao"]

var _falhas := 0
var _total := 0
var loja: LojaVarejo
var so := ""


func checar(certo: bool, nome: String) -> void:
	_total += 1
	_falhas += int(not certo)
	print("  ok  " if certo else "  FALHOU  ", nome)


func q(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Jogo.caminho_save = "user://teste_ramos_%d.json" % OS.get_process_id()
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["chance_sujeira_por_cliente"] = 0.0
	var testes: Array[Callable] = [_montar, _pronta, _roupas, _loja_viva, _caminho, _ambiente]
	if args.size() > 0:
		testes = testes.filter(func(t): return t.get_method() == "_" + args[0])
	so = args[1] if args.size() > 1 else ""
	for t in testes:
		print(t.get_method())
		await t.call()
		await _fechar()
	print("%d/%d testes certos, %d falhas" % [_total - _falhas, _total, _falhas])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func _fechar() -> void:
	if is_instance_valid(loja):
		loja.queue_free()
		await q(3)


func _abrir(ramo: String, preparo: String, tutorial: bool) -> void:
	await _fechar()
	Dados.config["tutorial"] = tutorial
	Jogo.novo_jogo("mina", false, ramo, {"preparo": preparo})
	loja = Negocio.nova_loja() as LojaVarejo
	add_child(loja)
	await q(10)


# --- Os primeiros passos --------------------------------------------------------------------------

func _montar() -> void:
	for ramo in RAMOS:
		if so in ["", ramo]:
			await _abrir(ramo, "montar", true)
			await _jogar(ramo, "montar")


func _pronta() -> void:
	for ramo in RAMOS:
		if so in ["", ramo]:
			await _abrir(ramo, "pronta", true)
			await _jogar(ramo, "pronta")


## Faz o que cada passo pede, do jeito que o jogador faria: vai até a seta e usa.
func _jogar(ramo: String, preparo: String) -> void:
	var t := loja.tutorial as TutorialVarejo
	var nome := ramo + " " + preparo
	checar(t != null and t.mentor != null, nome + ": o mentor recebe")
	if t == null:
		return
	var jogados: Array = []
	var ultimo := ""
	var parado := 0
	for k in 60 * 240:
		await get_tree().process_frame
		if not is_instance_valid(t):
			break
		var id := t.id_passo()
		if id != ultimo:
			ultimo = id
			parado = 0
			jogados.append(id)
			var chave := t.chave(id)
			checar(Dados.textos.has(chave) or id == "v_ver", "%s: %s tem texto" % [nome, id])
		parado += 1
		if parado > 60 * 75:
			checar(false, "%s: travou em %s (%s)" % [nome, id, str(t.itens_da_lista(id))])
			break
		if t._festa > 0.0 or k % 12 != 0:
			continue
		if id == "fim":
			checar(t.itens_da_lista("fim").size() == 3, nome + ": a despedida mostra as próximas metas")
			t._fim_t = 99.0
			continue
		_agir(t, id)
	checar(not is_instance_valid(t) and Jogo.tutorial_feito, "%s: terminou (%s)" % [nome, " ".join(jogados)])
	checar(TutorialVarejo.expostas() >= 6 and not TutorialVarejo.abrindo(), "%s: loja com mercadoria exposta (%d), R$ %.0f no caixa" % [nome, TutorialVarejo.expostas(), Jogo.dinheiro])
	checar(Jogo.dinheiro > 150.0, nome + ": sobrou dinheiro")
	checar(int(Jogo.registro.get("atendidos", 0)) > 0 or ramo == "correios", nome + ": vendeu")
	checar(not Caminho.atual().is_empty(), nome + ": o caminho das metas começou")


func _agir(t: TutorialVarejo, id: String) -> void:
	var j := loja.jogador
	var alvo: Variant = t._alvo(id)
	if loja._tela_aberta is TelaAtendimentoVarejo:
		var tela := loja._tela_aberta as TelaAtendimentoVarejo
		var c := tela.cliente as ClienteVarejo
		for nome in ["Num_%s" % c.tam, "Arg_" + TelaAtendimentoVarejo.o_que_pesa(c.f), "Entregar", "Buscar", "Indicar_*", "Recusar"]:
			var b := tela.find_child(nome, true, false) as Button
			if b != null and not b.disabled and b.is_visible_in_tree():
				b.pressed.emit()
				return
		tela.fechar()
		return
	if loja._tela_aberta is TelaCaixaVarejo:
		var tela := loja._tela_aberta as TelaCaixaVarejo
		for i in (tela.cliente as ClienteVarejo).sacola.size():
			tela._bipar(i)
		var b := tela.find_child("Cobrar", true, false) as Button
		if b != null:
			b.pressed.emit()
		return
	if loja._tela_aberta is TelaOficina:
		loja._tela_aberta.call("fechar")
		return
	match id:
		"v_moveis", "v_comprar":
			t.arrumar_pra_mim(id)
			return
		"v_abrir":
			loja.porta.interagir(j)
			return
		"v_computador":
			if loja._tela_aberta == null:
				loja.abrir_computador("")
			return
	if loja.tem_tela_aberta():
		if loja._tela_aberta is TelaCorreio:
			var p: Dictionary = loja._tela_aberta.get("pacote")
			_correio(p)
		loja.fechar_tela()
		return
	if id.begins_with("c_"):
		_correio({})
		return
	if alvo == null:
		return
	if j.global_position.distance_to(alvo) > 2.0:
		j.global_position = loja.ponto_livre_perto(Vector3(alvo.x, 0.05, alvo.z) + Vector3(0.4, 0, 0.7))
	match id:
		"v_encher":
			if not j.segura("reposicao"):
				loja.estantes()[0].interagir(j)
			else:
				for m: Expositor in loja.moveis_de_expor():
					if m.falta() > 0 and j.segura("reposicao"):
						m.interagir(j)
						return
		"v_bancada":
			loja.bancada_servico().interagir(j)
		"v_atender", "v_vender":
			var c := loja.chamando()
			if j.segura("mercadoria"):
				loja.busca_do_jogador().interagir(j)
			elif loja.busca_do_jogador() != null:
				loja.estantes()[0].interagir(j)
			elif c != null:
				c.interagir(j)
			else:
				for x in loja.clientes:
					if is_instance_valid(x) and x.estado == "caixa" and x.acao(j) != "":
						x.interagir(j)
						return


## O serviço da agência é do teste_correios; aqui os passos andam pelo que contam.
func _correio(_p: Dictionary) -> void:
	var t := loja.tutorial as TutorialVarejo
	var h := {"c_receber": "recebidos", "c_embalar": "embalados", "c_gaiola": "despachados", "c_despachar": "despachados"}
	if h.has(t.id_passo()):
		Correio.hoje(h[t.id_passo()], 1)


# --- Guarda-roupa ---------------------------------------------------------------------------------

func _roupas() -> void:
	await _abrir("roupas", "pronta", false)
	for id: String in GuardaRoupa.pecas():
		var p := GuardaRoupa.peca(id)
		checar(Dados.textos.has(("chapeu_" if p["lugar"] == "chapeu" else "figurino_") + id), id + " tem nome")
		if not GuardaRoupa.liberada(id):
			checar(GuardaRoupa.como_libera(id) != "" and not GuardaRoupa.como_libera(id).begins_with("roupa_"), "%s diz como ganhar (%s)" % [id, GuardaRoupa.como_libera(id)])
	checar(GuardaRoupa.usar("roupa", "camiseta") and Jogo.aparencia["roupa"] == "camiseta", "veste")
	checar(not GuardaRoupa.usar("roupa", "smoking"), "o que não é seu não veste")
	GuardaRoupa.usar("avental", "")
	var b := Aparencia.boneco()
	checar(not (b.find_child("Avental", true, false) as Node3D).visible and b.find_child("Figurino_roupa", true, false) != null, "sem avental, com a camiseta")
	b.free()
	GuardaRoupa.usar("avental", "avental")
	b = Aparencia.boneco()
	checar((b.find_child("Avental", true, false) as Node3D).visible, "o avental volta")
	b.free()
	GuardaRoupa.usar("roupa", "")
	checar(not Jogo.aparencia.has("roupa"), "tira")
	GuardaRoupa.conferir()
	Jogo.contadores["vendas_varejo"] = 30
	checar(GuardaRoupa.conferir().has("agasalho") and GuardaRoupa.liberada("agasalho"), "vender 25 peças libera o agasalho, com aviso")
	checar(GuardaRoupa.conferir().is_empty(), "avisa uma vez só")
	GuardaRoupa.usar("roupa", "agasalho")
	GuardaRoupa.usar("chapeu", "gorro")
	Jogo.salvar()
	Jogo.carregar()
	checar(Jogo.aparencia["roupa"] == "agasalho" and Jogo.chapeu == "gorro", "o save guarda a roupa")
	loja.abrir_guarda_roupa()
	await q(3)
	var t := loja._tela_aberta as TelaGuardaRoupa
	checar(t != null, "o guarda-roupa abre na loja")
	for a in TelaGuardaRoupa.ABAS:
		t.mostrar(a)
		await q(2)
	t.mostrar("roupa")
	(t.find_child("Peca_polo_loja", true, false) as Button).pressed.emit()
	checar(Jogo.aparencia["roupa"] == "polo_loja" and GuardaRoupa.atual("avental") == "", "tocar veste, e o avental sai da frente")
	(t.find_child("Peca_polo_loja", true, false) as Button).pressed.emit()
	checar(not Jogo.aparencia.has("roupa"), "tocar de novo tira")
	(t.find_child("BotaoAvental", true, false) as Button).pressed.emit()
	checar(GuardaRoupa.atual("avental") == "avental", "botão do avental")
	(t.find_child("Sugestao", true, false) as Button).pressed.emit()
	checar(GuardaRoupa.atual("roupa") != "", "sugestão do ramo: %s" % GuardaRoupa.atual("roupa"))
	loja.fechar_tela()


# --- Loja: porta, placa, parede original, piso, ferramenta -----------------------------------------

func _loja_viva() -> void:
	for ramo in RAMOS + ["lanchonete"]:
		if ramo == "lanchonete" or so not in ["", ramo]:
			continue
		await _abrir(ramo, "pronta", false)
		var portas := loja.pecas.filter(func(p): return is_instance_valid(p) and p is PortaParede and p.get("na_casca"))
		checar(portas.size() == 1, ramo + ": porta própria na fachada")
		var placa := loja.pecas.filter(func(p): return is_instance_valid(p) and p is PlacaFuncionamento)
		checar(placa.size() == 1, ramo + ": placa aberto/fechado")
		if portas.is_empty() or placa.is_empty():
			continue
		var d := portas[0] as PortaParede
		var fase := Jogo.fase
		loja.jogador.global_position = d.global_position + Vector3(0, 0.05, -0.8)
		await q(50)
		loja.jogador.global_position = d.global_position + Vector3(0, 0.05, 1.2)
		await q(30)
		checar(Jogo.fase == fase and fase == "fechada", ramo + ": sair não abre a loja")
		loja.jogador.global_position = (placa[0] as Node3D).global_position + Vector3(0, -1, -0.8)
		await q(4)
		(placa[0] as ObjetoLoja).interagir(loja.jogador)
		await q(4)
		checar(Jogo.fase == "aberta", ramo + ": virar a placa abre a loja")
	# vassoura solta perto da parede fica encostada
	await _abrir("roupas", "pronta", false)
	var j := loja.jogador
	j.global_position = Vector3(3.9, 0.05, 4.2)
	j.rotation.y = -PI / 2.0  # de frente pra parede da direita
	await q(3)
	for f in ["vassoura", "esfregao"]:
		j.segurar({"tipo": f})
		checar(FerramentaEncostada.tentar(j, j.segurando), f + ": encosta na parede")
		j.esvaziar_mao()
		j.global_position.z += 0.5
	var enc := loja.find_children("*", "", true, false).filter(func(n): return n is FerramentaEncostada)
	checar(enc.size() == 2, "duas ferramentas encostadas (%d)" % enc.size())
	j.global_position = Vector3(0.0, 0.05, 2.5)
	j.segurar({"tipo": "vassoura"})
	checar(not FerramentaEncostada.tentar(j, j.segurando), "no meio do salão continua solta")
	j.esvaziar_mao()


## As TVs passam o canal do ramo e o ambiente premia variedade, sem deixar a pilha de coisa igual render.
func _ambiente() -> void:
	await _abrir("roupas", "pronta", false)
	for r in RAMOS + ["lanchonete"]:
		checar(ResourceLoader.exists("res://assets/texturas/tv_loja_%s_quadros.png" % r), r + ": tem canal da loja")
	var base := Ambiente.contar(loja)
	checar(base.size() == Ambiente.PARTES.size() and base.values().all(func(v): return v >= 0.0 and v <= 1.0), "seis notas de 0 a 1")
	checar(absf(Ambiente.bonus(loja)) <= 0.25, "o efeito na nota é pequeno (%.2f)" % Ambiente.bonus(loja))
	var tvs: Array = []
	for k in 4:
		tvs.append(loja.colocar_peca({"id": "tv_parede_pequena", "pos": [-2.0 + k, 0, -3.9], "giro": 0}))
	await q(3)
	var tv := tvs[0] as Televisao
	checar(tv != null and tv._tela != null and Televisao.ligada(tv), "a TV nasce ligada no canal da loja")
	var com := Ambiente.contar(loja)
	checar(com["diversao"] > base["diversao"], "TV ligada diverte (%.2f -> %.2f)" % [base["diversao"], com["diversao"]])
	checar(com["diversao"] - base["diversao"] < 0.8 + 0.01, "quatro iguais valem menos que duas diferentes")
	for k in 4:
		tv.interagir(loja.jogador)
	checar(tv.canal == 4 and not Televisao.ligada(tv), "o último canal desliga")
	checar(int((tv.get_meta("dados", {}) as Dictionary).get("canal", -1)) == 4, "o canal fica salvo com a peça")
	checar(Ambiente.contar(loja)["diversao"] < com["diversao"] or com["diversao"] >= 1.0, "desligada não diverte")
	tv.interagir(loja.jogador)
	checar(tv.canal == 0, "e volta pro canal da loja")
	for id in Televisao.MODELOS:
		checar(Televisao.desenho(id).find_child("Tela", true, false) != null and Dados.textos.has("peca_" + id), id + " tem tela e nome")
	for k in Ambiente.PARTES:
		checar(Dados.textos.has("amb_" + k) and Dados.textos.has("amb_dica_" + k), k + " tem nome e conselho")
	var p := Ambiente.painel(loja)
	checar(p.find_child("Conselho", true, false) != null, "o painel do computador monta")
	p.free()


func _caminho() -> void:
	for ramo in RAMOS:
		await _abrir(ramo, "pronta", false)
		Caminho.comecar()
		var antes := Jogo.dinheiro
		var n := 0
		for k in 8:
			var m := Caminho.atual()
			if m.is_empty():
				break
			checar(not Caminho.texto(m).begins_with("caminho_") and not Caminho.texto(m).contains("setor_") and not Caminho.texto(m).contains("peca_"), "%s: %s" % [ramo, Caminho.texto(m)])
			if m.has("contador"):
				Jogo.contadores[m["contador"]] = int(Jogo.contadores.get(m["contador"], 0)) + int(m["n"])
			elif m.has("nivel"):
				Jogo.nivel = int(m["nivel"])
			elif m.has("setor"):
				(Mercadoria.estado()["setores"] as Array).append(m["setor"])
			elif m.has("equipe"):
				Jogo.funcionarios.append({"funcao": "zelador", "nome": "Teste"})
			elif m.has("peca"):
				Jogo.layout["pecas"].append({"id": m["peca"][0], "pos": [0, 0, 0]})
			n += int(Caminho.conferir(null))
		checar(n == Caminho.metas().size() and Jogo.dinheiro > antes, "%s: as %d metas pagam" % [ramo, n])
