extends Node
## Conversas com escolha no balcão, lousa de amanhã, turmas, preço justo, fim do dia explicado e o save que não estraga.
## godot --headless --fixed-fps 60 res://tests/teste_conversas.tscn [-- regras | todas | balcao | dia]     (sem nada: tudo)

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


func _ready() -> void:
	seed(7)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Jogo.caminho_save = "user://teste_conversas.json"
	Laboratorio.save = "user://teste_conversas_lab.json"
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var args := OS.get_cmdline_user_args()
	var qual: String = args[0] if not args.is_empty() else ""
	if qual in ["", "regras"]:
		_regras()
		_save()
		_lousa()
	if qual in ["", "todas"]:
		await _abrir()
		await _todas()
		_fechar()
	if qual in ["", "balcao"]:
		await _abrir()
		await _aprendendo()
		await _balcao()
		await _equipe()
		await _satisfacao()
		await _turma()
		await _preco()
		await _atalho()
		await _asinha()
		_fechar()
	if qual in ["", "dia"]:
		await _dia_inteiro()
	Jogo.apagar_save()
	print("CONVERSAS: %d ok, %d falhas" % [ok, falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _nova(dia := 6) -> void:
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = dia
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 5000.0
	Escola.dispensar()
	Bairro.ensaio.clear()
	Conversas.ensaio = ""


# --- Só as regras -------------------------------------------------------------------------------------

func _regras() -> void:
	_nova()
	var ids := []
	for c: Dictionary in Conversas.dados()["conversas"]:
		ids.append(c["id"])
	checar(ids.size() >= 35, "%d conversas" % ids.size())
	for idioma in ["ptbr", "en", "es"]:
		Dados.definir_idioma(idioma, false)
		var faltam := []
		for c: Dictionary in Conversas.dados()["conversas"]:
			for k in int(c["falas"]):
				faltam.append("cv_%s_f%d" % [c["id"], k + 1])
			for k in (c["opcoes"] as Array).size():
				faltam.append_array(["cv_%s_%d" % [c["id"], k + 1], "cv_%s_%dr" % [c["id"], k + 1]])
				var ef: Dictionary = c["opcoes"][k]["ef"]
				if ef.has("lembranca"):
					faltam.append("cv_lembranca_" + str(ef["lembranca"]))
				if ef.has("boato"):
					faltam.append("bai_boato_" + str(ef["boato"]))
		faltam = faltam.filter(func(t): return not Dados.textos.has(t) or str(Dados.textos[t]).strip_edges() == "")
		checar(faltam.is_empty(), "%s: todo texto existe %s" % [idioma, faltam.slice(0, 4)])
	Dados.definir_idioma("ptbr", false)
	for c: Dictionary in Conversas.dados()["conversas"]:
		for o: Dictionary in c["opcoes"]:
			var ef: Dictionary = o["ef"]
			if ef.has("presente"):
				checar(not Dados.peca(str(ef["presente"])).is_empty(), "o presente existe: " + str(ef["presente"]))
			if ef.has("depois"):
				var d := Conversas.por_id(str(ef["depois"][0]))
				checar(bool(d.get("agenda", false)), "a continuação %s só vem marcada" % ef["depois"][0])
	for p in Conversas.dados()["presentes"].values():
		checar(not Dados.peca(str(p)).is_empty(), "presente de amigo: " + str(p))
	# condições
	checar(not Conversas.bate({"v": 2}, "bia"), "sem vínculo não conta história de amigo")
	Bairro.pessoa("bia")["v"] = 3.0
	checar(Conversas.bate({"v": 2, "deve": false}, "bia"), "com vínculo, conta")
	Jogo.fixos["bia"] = {"visitas": 2, "dia": Jogo.dia - 5, "ultima_nota": 1.5}
	checar(Conversas.bate({"nota_max": 2.5}, "bia") and Conversas.bate({"sumiu": 4}, "bia"), "lembra da nota e do sumiço")
	var dito := Conversas.oi("bia")
	checar(dito != "" and Conversas.oi("bia") != dito, "a saudação não se repete no outro dia: " + dito)
	# descanso
	var cv := Conversas.por_id("bruno_carona")
	checar(Conversas._descansou(cv, "bruno"), "história nova pode")
	Conversas.estado()["feitas"][Conversas._chave(cv, "bruno")] = Jogo.dia
	Jogo.dia += 50
	checar(not Conversas._descansou(cv, "bruno"), "história de vida acontece uma vez só")
	Jogo.dia -= 50
	var rep := Conversas.por_id("dividir")
	Conversas.estado()["feitas"][Conversas._chave(rep, "")] = Jogo.dia
	checar(not Conversas._descansou(rep, ""), "assunto do dia a dia descansa")
	Jogo.dia += 2
	checar(Conversas._descansou(rep, ""), "e volta")
	# preço que a reputação sustenta
	Jogo.reputacao = 3.0
	Jogo.preco_mult = 1.05
	checar(Bairro.caro() == 0.0, "até 110% com 3 estrelas ninguém reclama")
	Jogo.preco_mult = 1.4
	checar(Bairro.caro() > 0.25, "140% é caro (%.2f)" % Bairro.caro())
	Jogo.reputacao = 5.0
	checar(Bairro.caro() < 0.22, "casa querida pode cobrar mais (%.2f)" % Bairro.caro())
	# motivos do fim do dia
	Jogo.registro = Jogo.registro_novo()
	Jogo.registro["clientes"] = [{"nota": 5.0, "etapas": {"espera": 5.0, "ponto": 5.0, "montagem": 5.0}}, {"nota": 2.0, "etapas": {"espera": 1.0, "ponto": 5.0, "montagem": 1.0}},
		{"nota": 3.0, "caro": true, "etapas": {"espera": 5.0, "ponto": 5.0, "montagem": 5.0}}]
	Jogo.registro["perdidos"] = 2
	var m := TelaBalanco.motivos()
	checar(m.size() == 4 and m[0]["k"] == "perdido" and m.any(func(x): return x["bom"]), "o balanço explica: %s" % [m.map(func(x): return x["t"])])
	Jogo.preco_mult = 1.0
	# trégua e aviso do fiscal
	Jogo.rival = {"aberto": 1, "vitorias": 0}
	Conversas.estado()["tregua"] = Jogo.dia + 3
	Conversas.estado()["fiscal_dia"] = Jogo.dia + 1
	var rng := RandomNumberGenerator.new()
	var so_normal := true
	for k in 30:
		DiaEspecial.sortear(Jogo.dia + 1, rng, ["classico"])
		so_normal = so_normal and DiaEspecial.jogada_rival() == "normal"
	checar(so_normal and Jogo.evento_dia.has("fiscal"), "na trégua o Bigode sossega, e o fiscal avisado vem")
	# empate e pouca gente não são derrota
	Jogo.rival = {"aberto": Jogo.dia, "vitorias": 2, "jogada": "normal"}
	checar(DiaEspecial.placar_rival(3.8, 10) == Dados.t("cv_rival_empate", {"sua": Dados.decimal(3.8)}) and int(Jogo.rival["vitorias"]) == 2, "empate é empate")
	checar(DiaEspecial.placar_rival(5.0, 2) == Dados.t("cv_rival_poucos"), "com dois clientes não tem placar")


func _save() -> void:
	_nova()
	Jogo.apagar_save()
	checar(not Jogo.tem_save(), "começa sem save")
	Jogo.dinheiro = 111.0
	Conversas.agendar(2, "bruno", "bruno_avental")
	Jogo.salvar()
	Jogo.dinheiro = 222.0
	Jogo.salvar()
	checar(not FileAccess.file_exists(Jogo.caminho_save + ".tmp") and FileAccess.file_exists(Jogo.copia_do_save()), "grava do lado e guarda a cópia de antes")
	var f := FileAccess.open(Jogo.caminho_save, FileAccess.WRITE)
	f.store_string("{\"dinheiro\": 22")  # a bateria acabou no meio
	f.close()
	checar(Jogo.carregar() and Jogo.dinheiro == 111.0, "arquivo estragado: volta a cópia (R$ %.0f)" % Jogo.dinheiro)
	checar(Conversas.marcado("bruno") and int(Conversas.estado()["agenda"][0]["dia"]) == Jogo.dia + 2, "o que ficou combinado está no save")
	Jogo.dinheiro = 333.0
	Jogo.salvar()
	checar(Jogo._ler_save(Jogo.copia_do_save()).get("dinheiro", 0.0) == 111.0, "o estragado não toma o lugar da cópia boa")
	DirAccess.remove_absolute(Jogo.caminho_save)
	checar(Jogo.tem_save() and Jogo.carregar() and Jogo.dinheiro == 111.0, "sem o principal, a cópia serve")
	Jogo.apagar_save()


func _lousa() -> void:
	_nova(6)
	Jogo.rival = {"aberto": 1, "vitorias": 0}
	var receitas: Array = Jogo.receitas_disponiveis()
	var iguais := 0
	var viu := {}
	for k in 60:
		var a := Lousa.preparar(receitas)
		var ids: Array = a["opcoes"].map(func(o): return o["id"])
		for i in ids:
			viu[i] = true
		if ids.size() != 3 or ids[2] != "normal" or ids[0] == ids[1]:
			checar(false, "três cartas diferentes: %s" % [ids])
		checar(Lousa.preparar(receitas)["opcoes"] == a["opcoes"], "reabrir não troca as cartas") if k == 0 else null
		var antes := [Jogo.dia, Jogo.reputacao, Jogo.rival.duplicate(true), Jogo.evento_dia.duplicate(true)]
		var v := Lousa.espiar(receitas)
		if antes != [Jogo.dia, Jogo.reputacao, Jogo.rival, Jogo.evento_dia]:
			checar(false, "espiar não mexe em nada")
		Lousa.escolher(k % 3)
		var carta: Dictionary = a["opcoes"][k % 3]
		Jogo.fechar_dia({"contas": 0.0})
		var saiu := str(Jogo.evento_dia.get("tipo", ""))
		var disse := str(v["evento"].get("tipo", ""))
		if (saiu == disse or (saiu == "" and disse in ["rush", "festival"])) and DiaEspecial.jogada_rival() == str(v["jogada"]):
			iguais += 1
		if str(carta["id"]) == "normal":
			checar(Lousa.carta().is_empty(), "dia comum não tem carta") if k < 4 else null
		elif not Lousa.eh(str(carta["id"])):
			checar(false, "a carta escolhida vale no dia: %s" % carta)
		Conversas.estado()["tregua"] = -1
	checar(iguais == 60, "a previsão acerta sempre (%d de 60)" % iguais)
	checar(viu.size() == 6, "todas as cartas aparecem: %s" % [viu.keys()])
	Jogo.evento_dia = {}
	var pedir := func(carta: Dictionary) -> void:
		carta["dia"] = Jogo.dia
		Lousa.estado()["hoje"] = carta
	Jogo.rival = {}
	Jogo.preco_mult = 1.0
	Lousa.estado()["hoje"] = {}
	var preco := Jogo.preco_receita("classico")
	pedir.call({"id": "amigo"})
	checar(Jogo.preco_receita("classico") < preco and DiaEspecial.mult_intervalo(0.1) < 1.0, "preço de amigo: mais barato e mais cheio")
	pedir.call({"id": "rush"})
	checar(DiaEspecial.eh_rush(0.5) and not DiaEspecial.eh_rush(0.1) and DiaEspecial.mult_intervalo(0.5) < 1.0, "almoço pra firma: correria no meio do dia")
	pedir.call({"id": "prato", "receita": "classico"})
	checar(DiaEspecial.receita_festival() == "classico" and DiaEspecial.mult_gorjeta("classico", 0.1) > 1.2, "prato do dia paga melhor")
	pedir.call({"id": "capricho"})
	checar(Conversas.peso_tipo("exigente") > 2.0, "só no capricho traz exigente")
	Jogo.dia += 1
	checar(Lousa.carta().is_empty(), "a lousa de ontem não vale hoje")


# --- Numa loja de verdade ---------------------------------------------------------------------------------

func _abrir() -> void:
	_nova()
	Jogo.receitas_vistas = Dados.ramo(Jogo.ramo)["cardapio"].keys()
	for ing in ["pao", "carne", "queijo", "alface", "tomate"]:
		Jogo.estoque_reserva[ing] = 5
	l = Negocio.nova_loja()
	add_child(l)
	for k in 1200:
		if l.pronta:
			break
		await get_tree().process_frame
	await quadros(3)
	l.fechar_tela()
	if Jogo.fase != "aberta":
		l.abrir_loja()
	l._proximo_cliente = 9999.0


func _fechar() -> void:
	get_tree().paused = false
	remove_child(l)
	l.free()


func _tela() -> TelaFregues:
	return l._tela_aberta as TelaFregues if l.tem_tela_aberta() else null


func _limpar() -> void:
	l.fechar_tela()
	for c in l.clientes.duplicate():
		l._tirar_da_loja(c)
		l.clientes.erase(c)
		c.queue_free()
	for d in l.dinheiros.duplicate():
		l.dinheiro_recolhido(d)
	l.jogador.esvaziar_mao()
	Conversas.ensaio = ""
	await quadros(1)


func _no_balcao(c: Cliente) -> void:
	await quadros(1)
	c.ja_estava(l._rng)
	c.estado = "balcao"


func _certo(c: Cliente) -> Dictionary:
	return {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if c.pedido.fritas else "",
		"bebida": c.pedido.bebida, "extra": c.pedido.extra, "conferido": true}


## Cada conversa, cada resposta: abre, responde, o pedido segue (ou a visita vai embora) e nada fica preso.
func _todas() -> void:
	for d: Dictionary in Conversas.dados()["conversas"]:
		var cv := str(d["id"])
		for i in (3 if d.has("especial") else (d["opcoes"] as Array).size()):
			Jogo.rival = {"aberto": 1, "vitorias": 0, "jogada": "boato"}
			CmdBairro.conversa(l, cv)
			var c: Cliente = l.clientes[-1]
			await _no_balcao(c)
			var visita := Conversas.so_visita(c)
			if str(c.pedido.get_meta("conversa", "")) != cv or not Conversas.quer_voce(c):
				checar(false, "%s chegou com o assunto" % cv)
				await _limpar()
				continue
			c.interagir(l.jogador)
			var t := _tela()
			if t == null:
				checar(false, "%s abriu" % cv)
				await _limpar()
				continue
			if bool(t.opcoes[i].get("trava", false)):
				t.responder(i)
				checar(_tela() == t, "%s %d: travada não responde" % [cv, i + 1])
				await _limpar()
				continue
			t.responder(i)
			var certo: bool = c.estado == "saindo" and not l.clientes.is_empty() if visita else c.pedido.responsavel == "jogador" and c.estado == "esperando" and l.esperando.has(c)
			checar(certo and not get_tree().paused and not l.fila_pedido.has(c) and c._fala_temporaria != "" and not c._fala_temporaria.contains("{"),
				"%s %d: segue (%s, “%s”)" % [cv, i + 1, c.estado, c._fala_temporaria])
			if not visita:
				c.sentado = false
				l.jogador.segurar(_certo(c))
				c.interagir(l.jogador)
				l.fechar_tela()
				await quadros(1)
				checar(c.estado in ["comendo", "saindo"], "%s %d: comeu (%s)" % [cv, i + 1, c.estado])
			for id in Bairro.devedores():
				Bairro._limpar_conta(id)
			await _limpar()
	checar((Conversas.estado()["lembrancas"] as Array).size() >= 6, "lembranças no caderninho: %d" % (Conversas.estado()["lembrancas"] as Array).size())
	Caderninho.abrir(l)
	await quadros(1)
	checar(l._tela_aberta.find_child("Lembrancas", true, false) != null, "o caderninho mostra o mural")
	await _limpar()


## Carreira nova, dia 2, ainda com lição marcada: já aparece conversa, mas no máximo 2, e nada que não foi ensinado.
func _aprendendo() -> void:
	Jogo.dia = 2
	Escola.matricular()
	checar(Escola.ainda_aprendendo() and Conversas.pode(l), "no dia 2 já tem conversa, mesmo aprendendo")
	Conversas.estado().erase("hoje")
	l.process_mode = Node.PROCESS_MODE_DISABLED  # o professor não entra (com ele na loja ninguém puxa assunto)
	var n := 0
	for k in 60:
		l.tempo_dia = Ritmo.duracao_dia() * k / 70.0
		l._novo_cliente()
		var p: Pedido = l.clientes[-1].pedido
		if p.has_meta("conversa"):
			n += 1
			await _no_balcao(l.clientes[-1])
			l.clientes[-1].interagir(l.jogador)
			(_tela() as TelaFregues).responder(0)
			p = l.clientes[-1].pedido
			checar(not p.fritas and p.sem.is_empty() and p.extra == "", "o pedido continua no que já foi ensinado")
		await _limpar()
	checar(n == 2, "duas conversas no dia de lição (%d) %s" % [n, Conversas.hoje()])
	l.tempo_dia = 0.0
	l.process_mode = Node.PROCESS_MODE_INHERIT
	Escola.dispensar()
	Jogo.dia = 6
	Conversas.estado().erase("hoje")


func _balcao() -> void:
	# sugestão: quem decide o prato é você
	CmdBairro.conversa(l, "recomenda")
	var c: Cliente = l.clientes[-1]
	await _no_balcao(c)
	checar(c.acao(l.jogador) == Dados.t("cv_acao_ouvir"), "o botão diz que ele quer conversar: " + c.acao(l.jogador))
	c.interagir(l.jogador)
	var prato := str(_tela().opcoes[1]["t"])
	_tela().responder(1)
	checar(Dados.nome_receita(c.pedido.receita) == prato and l.tickets.has(c.pedido) and c.pedido.capricho > 1.1, "recomendou %s e é isso que vai pra chapa" % prato)
	await _limpar()
	# fritas empurradas, conta da casa e a continuação dias depois
	CmdBairro.conversa(l, "bruno_carona")
	c = l.clientes[-1]
	await _no_balcao(c)
	var v := Bairro.vinculo("bruno")
	c.interagir(l.jogador)
	_tela().responder(0)
	checar(Bairro.vinculo("bruno") == v + 2.0 and Conversas.marcado("bruno"), "ajudou o Bruno: mais amigo, e ele volta com notícia")
	await _limpar()
	var a: Dictionary = (Conversas.estado()["agenda"] as Array).filter(func(x): return x["quem"] == "bruno")[0]
	Jogo.dia = int(a["dia"])
	l.tempo_dia = Ritmo.duracao_dia() * 0.75
	l._novo_cliente()
	c = l.clientes[-1]
	checar(str(c.fixo.get("id", "")) == "bruno" and str(c.pedido.get_meta("conversa", "")) == str(a["cv"]), "no dia marcado ele aparece com a continuação (%s)" % a["cv"])
	await _limpar()
	Conversas.estado()["agenda"] = []
	# presente: caixa na calçada
	Conversas.agendar(0, "bia", "_presente")
	l.proximo_fixo = "bia"
	l._novo_cliente()
	c = l.clientes[-1]
	await _no_balcao(c)
	var caixas := l.entregas.caixas.size()
	checar(not Conversas.quer_voce(c), "recado não pede resposta")
	l.anotar_pedido(c, "atendente")
	checar(l.entregas.caixas.size() == caixas + 1 and Jogo.encomendas.has("planta_flor") and not Conversas.marcado("bia"), "o presente da Bia chegou na calçada")
	await _limpar()
	# lanche prometido sai de graça
	Conversas.agendar(0, "gabi", "_cortesia")
	l.proximo_fixo = "gabi"
	l._novo_cliente()
	c = l.clientes[-1]
	await _no_balcao(c)
	l.anotar_pedido(c, "jogador")
	c.receber_lanche(_certo(c), 1.0)
	checar(l.dinheiros.is_empty() and c.estado in ["comendo", "saindo"], "prometido é prometido: ela não paga")
	await _limpar()
	# cafezinho
	CmdBairro._chega(l, "gabi")
	c = l.clientes[-1]
	await _no_balcao(c)
	l.anotar_pedido(c, "atendente")
	c.paciencia = 5.0
	v = Bairro.vinculo("gabi")
	l.jogador.segurar({"tipo": "bebida", "sabor": "cafe"})
	checar(c.acao(l.jogador) == Dados.t("cv_acao_cafezinho"), "com café na mão dá pra oferecer")
	c.interagir(l.jogador)
	checar(l.jogador.mao_vazia() and c.paciencia > 5.0 and Bairro.vinculo("gabi") > v and c.acao(l.jogador) == "", "cafezinho: um por visita, e a espera fica mais leve")
	await _limpar()
	# fechar sem responder vale a resposta básica, e o pedido anda
	CmdBairro.conversa(l, "cheiro")
	c = l.clientes[-1]
	await _no_balcao(c)
	c.interagir(l.jogador)
	l.fechar_tela()
	await quadros(2)
	checar(c.pedido.responsavel == "jogador" and not get_tree().paused, "fechou a tela: o pedido foi anotado do mesmo jeito")
	await _limpar()


func _equipe() -> void:
	CmdBairro.conversa(l, "gabi_cardapio")
	var c: Cliente = l.clientes[-1]
	await _no_balcao(c)
	checar(l.cliente_aguardando_anotacao() == c and l.cliente_aguardando_anotacao(Vector3.INF, true) == null, "ela espera você: a equipe não se mete")
	c.set_meta("espera_voce", 30.0)
	checar(l.cliente_aguardando_anotacao(Vector3.INF, true) == c, "demorou, a equipe atende")
	l.anotar_pedido(c, "atendente")
	checar(not Conversas.quer_voce(c) and _tela() == null and Conversas.estado()["feitas"].has("gabi_cardapio:gabi"), "e responde o básico por você")
	await _limpar()
	CmdBairro.conversa(l, "gabi_cardapio")
	c = l.clientes[-1]
	await _no_balcao(c)
	l._fora_ha = 10.0
	checar(l.cliente_aguardando_anotacao(Vector3.INF, true) == c, "com você na rua ninguém fica esperando")
	l._fora_ha = 0.0
	await _limpar()
	# o Bigode de visita: vem andando, não faz pedido, vai embora sozinho e não conta como cliente perdido
	CmdBairro.conversa(l, "bigode_pao")
	c = l.clientes[-1]
	await _no_balcao(c)
	var perdidos := int(Jogo.registro["perdidos"])
	checar(l.cliente_aguardando_anotacao(Vector3.INF, true) == null, "a equipe não anota o Bigode")
	c.set_meta("espera_voce", 50.0)
	await quadros(3)
	checar(c.estado == "saindo" and int(Jogo.registro["perdidos"]) == perdidos and not l.fila_pedido.has(c) and not Conversas.marcado("seu_bigode"), "cansou e foi embora em paz (%s)" % c.estado)
	await _limpar()


func _asinha() -> void:
	Jogo.contratar({"nome": "Tati", "trait": "rapido", "funcao": "cozinheiro", "salario": 30.0})
	var f: Funcionario = l.funcionarios_nos[-1]
	l.proximo_fixo = "-"
	l._novo_cliente()
	var c: Cliente = l.clientes[-1]
	c.pedido.receita = "balde_asinhas"
	c.pedido.sem.clear()
	c.pedido.fritas = false
	Jogo.estoque_estacao["asinha"] = 1
	Jogo.estoque_estacao["balde"] = 1
	checar(f._falta_no_prato(c.pedido) == "", "uma porção de asinha dá um balde")
	f.cliente = c
	f._tentar_cozinhar()
	checar(f.estado == "preparando" and int(Jogo.estoque_estacao["asinha"]) == 0, "o cozinheiro gasta uma porção, como você (%s, sobrou %s)" % [f.estado, Jogo.estoque_estacao["asinha"]])
	await _limpar()
	Jogo.demitir(f.dados)


func _atalho() -> void:
	var e := InputEventAction.new()
	e.action = "caderninho"
	e.pressed = true
	l._unhandled_input(e)
	await quadros(1)
	checar(l._tela_aberta is TelaCaderninho, "a tecla B abre o caderninho")
	await _limpar()
	l.abrir_pausa()
	await quadros(1)
	checar(l._tela_aberta.find_children("*", "Button", true, false).any(func(b): return b.text.contains(Dados.t("cv_pausa_caderninho"))), "e na pausa também")
	await _limpar()


func _satisfacao() -> void:
	for i in 3:
		CmdBairro._chega(l, "enzo")
		var c: Cliente = l.clientes[-1]
		await _no_balcao(c)
		l.anotar_pedido(c, "atendente")
		Bairro._limpar_conta("enzo")
		checar(not Conversas.pode_satisfacao(c, l.jogador), "ainda no prazo: nada a explicar")
		c.paciencia = -20.0
		checar(c.acao(l.jogador) == Dados.t("cv_acao_satisfacao", {"n": c.numero}), "atrasou: dá pra ir falar com ele")
		c.interagir(l.jogador)
		_tela().responder(i)
		match i:
			0: checar(c.paciencia > 0.0 and c.estado == "esperando" and c.acao(l.jogador) == "", "já tá saindo: acalma uma vez")
			1: checar(c.estado == "saindo" and not l.tickets.has(c.pedido), "hoje não vai dar: vai embora sem raiva")
			2: checar(c.estado == "saindo" and Conversas.marcado("enzo"), "volta amanhã por conta da casa")
		await _limpar()
	Conversas.estado()["agenda"] = []


func _turma() -> void:
	var t := l.chegar_turma(3)
	checar(t.membros.size() == 3 and l.fila_pedido.size() == 1 and l.clientes.size() == 3, "turma de 3: um fala por todos")
	var c := t.lider()
	await _no_balcao(c)
	checar(c.acao(l.jogador) == Dados.t("cv_acao_turma", {"n": 3}) and c.pedido.fala.contains(t.nome), "“%s”" % c.pedido.fala)
	c.interagir(l.jogador)
	checar(l.tickets.size() == 3 and l.esperando.size() == 3 and l.fila_pedido.is_empty(), "um toque anota os três (%d)" % l.tickets.size())
	var mesas := {}
	for m in t.membros:
		mesas[m.assento.get("mesa")] = true
	checar(mesas.size() <= 2, "sentam juntos (%d mesas)" % mesas.size())
	for m in t.membros:
		m.sentado = false
		m.receber_lanche(_certo(m), 1.0)
	checar(t.completa() and float(t.membros[-1].pagamento["gorjeta"]) >= 6.0 and int(Jogo.contadores.get("turmas", 0)) == 1, "comeram juntos: brinde")
	await _limpar()
	# servidos com folga entre um e outro: sem brinde
	t = l.chegar_turma(2)
	await _no_balcao(t.lider())
	t.lider().interagir(l.jogador)
	t.membros[0].receber_lanche(_certo(t.membros[0]), 1.0)
	l.relogio += 500.0
	t.membros[1].receber_lanche(_certo(t.membros[1]), 1.0)
	checar(int(Jogo.contadores.get("turmas", 0)) == 1, "comeram em capítulos: sem brinde")
	await _limpar()
	# quem falava desistiu: os outros pedem cada um o seu
	t = l.chegar_turma(3)
	l.cliente_desistiu(t.lider())
	await quadros(2)
	checar(l.fila_pedido.size() >= 1 and t.membros.size() == 2, "o líder foi embora: a turma continua na fila")
	await _no_balcao(l.fila_pedido[0])
	l.fila_pedido[0].interagir(l.jogador)
	checar(l.esperando.size() == 2 and l.fila_pedido.is_empty(), "e os dois são atendidos (%d)" % l.esperando.size())
	await _limpar()


func _preco() -> void:
	var notas := []
	for mult in [1.0, 1.6]:
		Jogo.preco_mult = mult
		Jogo.reputacao = 3.0
		l.proximo_fixo = "-"
		l._novo_cliente()
		var c: Cliente = l.clientes[-1]
		l.anotar_pedido(c, "atendente")
		c.receber_lanche(_certo(c), 1.0)
		notas.append([float(c.avaliacao["nota_final"]), float(c.pagamento["gorjeta"]), bool(c.pagamento["paga"])])
		await _limpar()
	Jogo.preco_mult = 1.0
	checar(notas[1][0] < notas[0][0] - 1.0 and notas[1][1] <= notas[0][1] and notas[1][2], "caro demais: paga, mas a nota e a gorjeta caem %s" % [notas])


# --- Um dia inteiro, do jeito que se joga --------------------------------------------------------------------

## Três dias seguidos com alguém atendendo tudo: quantas conversas aparecem, e o dia fecha.
func _dia_inteiro() -> void:
	await _abrir()
	Engine.time_scale = 6.0
	var total := []
	for d in 2:
		Jogo.registro = Jogo.registro_novo()
		l.tempo_dia = 0.0
		l._proximo_cliente = 1.0
		var conversas := 0
		var atendidos := 0
		for k in 16000:
			await get_tree().process_frame
			var t := _tela()
			if t != null:
				conversas += 1
				var livre := range(t.opcoes.size()).filter(func(i): return not bool(t.opcoes[i].get("trava", false)))
				t.responder(livre.pick_random())
				continue
			if l.tem_tela_aberta():
				l.fechar_tela()
			var c := l.cliente_aguardando_anotacao()
			if c != null:
				c.interagir(l.jogador)
			elif k % 40 == 0:
				for e in l.esperando.duplicate():
					if is_instance_valid(e) and e.estado == "esperando" and _tela() == null:
						e.receber_lanche(_certo(e), 1.0)
						atendidos += 1
						break
			if l.fracao_do_dia() >= 0.98:
				break
		total.append([conversas, atendidos])
		await _limpar()
		Jogo.mudar_fase("fechada")
		Jogo.fechar_dia({"contas": 0.0})
		l._preparar_dia()
		l.fechar_tela()
		l.abrir_loja()
	Engine.time_scale = 1.0
	print("  por dia [conversas, atendidos]: ", total)
	checar(total.all(func(x): return x[0] >= 3), "conversa todo dia: %s" % [total])
	checar(total.all(func(x): return x[0] <= x[1] * 0.75), "sem virar interrogatório: %s" % [total])
	_fechar()
