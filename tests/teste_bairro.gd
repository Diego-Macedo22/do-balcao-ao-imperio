extends Node
## O bairro: vínculo, fiado (dá, paga, atrasa, some, volta, cobra, perdoa), apelido, "o de sempre", boatos, fama, save, e as
## mesmas coisas numa loja de verdade: gente entrando, conversa no balcão, dinheiro em cima dele e o dia fechando.
## godot --headless res://tests/teste_bairro.tscn [-- regras | loja]     (sem nada: os dois)

var ok := 0
var falhas := 0
var l: Loja
var fatos: Array = []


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
	seed(11)
	Conversas.calado = true  # as conversas com escolha têm o teste delas (teste_conversas)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Jogo.caminho_save = "user://teste_bairro.json"
	Laboratorio.save = "user://teste_bairro_lab.json"
	Eventos.aconteceu.connect(func(f): fatos.append(f))
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] == "regras":
		_regras()
	if args.is_empty() or args[0] == "loja":
		await _na_loja()
	Laboratorio.sair()
	for s in ["user://teste_bairro.json", "user://teste_bairro_lab.json"]:
		if FileAccess.file_exists(s):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(s))
	print("BAIRRO: %d ok, %d falhas" % [ok, falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _nova(ramo := "lanchonete") -> void:
	Jogo.novo_jogo("mina", false, ramo, {"preparo": "pronta"})
	Jogo.dia = 5
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 5000.0
	Escola.dispensar()
	Bairro.ensaio.clear()
	fatos.clear()


func _tipos() -> Array:
	return fatos.map(func(f): return str(f["tipo"]))


func _deve(id: String, valor: float, palavra: float, v := 3.0) -> void:
	Bairro.pessoa(id).merge({"deve": valor, "desde": Jogo.dia, "vence": Jogo.dia, "palavra": palavra, "v": v, "fiados": 1}, true)


# --- Só as regras -----------------------------------------------------------------------------------

func _regras() -> void:
	_nova()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	checar(Bairro.vinculo("bia") == 0.0 and Bairro.confianca("gabi") == 100 and Bairro.fama() == "", "começo: sem vínculo, sem fama, palavra de cada um")
	checar(Bairro.estado()["pessoas"].is_empty(), "perguntar não cria ninguém")
	for k in ["pede", "pagou", "adia", "volto", "sempre", "fujao", "sem_nome"]:
		checar(Bairro.fala(k) != "", "tem fala de " + k)
	# limites do fiado
	Bairro.pessoa("bia")["v"] = 1.0
	checar(not Bairro.pode_pedir_fiado("bia", 10.0), "sem vínculo não pede")
	Bairro.pessoa("bia")["v"] = 2.5
	checar(Bairro.pode_pedir_fiado("bia", 20.0) and not Bairro.pode_pedir_fiado("bia", 100.0), "pede pouco")
	Bairro.pessoa("bia")["deve"] = 5.0
	checar(not Bairro.pode_pedir_fiado("bia", 10.0), "quem deve não pede de novo")
	Bairro.pessoa("bia")["deve"] = 0.0
	for id in ["enzo", "bruno", "gabi", "cabo_nunes"]:
		_deve(id, 10.0, 50.0)
	checar(not Bairro.pode_pedir_fiado("bia", 10.0) and Bairro.na_rua() == 40.0, "no máximo 4 contas abertas")
	# quem tem palavra paga; quem não tem dá desculpa ou some, e o calote só vira fato quando o dia acaba
	_nova()
	_deve("gabi", 20.0, 100.0)
	Bairro.novo_dia(rng)
	checar(Bairro.pessoa("gabi")["vem"] == "paga" and Bairro.pessoa("gabi")["volta"] == Jogo.dia, "gabi vem pagar no dia")
	var contas := {"paga": 0, "adia": 0, "some": 0}
	for k in 300:
		_deve("bruno", 20.0, 40.0, 2.0)
		Bairro.pessoa("bruno").merge({"vem": "", "falhas": 0, "paciencia": 0}, true)
		contas[Bairro._o_que_faz("bruno", rng)] += 1
	checar(contas["paga"] > 90 and contas["adia"] > 60 and contas["some"] > 20, "palavra média: %s" % contas)
	Bairro.pessoa("bruno").merge({"vem": "some", "vence": Jogo.dia}, true)
	checar(Bairro.ausentes() == ["bruno"] and not _tipos().has("fiado_calote"), "sumiu, mas ninguém sabe ainda")
	Bairro.fechar_dia({"clientes": []})
	checar(_tipos().has("fiado_calote") and int(Bairro.pessoa("bruno")["sumido_ate"]) >= Jogo.dia + 3, "fim do dia: calote registrado")
	Bairro.pessoa("bruno")["palavra"] = 100.0
	Jogo.dia = int(Bairro.pessoa("bruno")["sumido_ate"])
	Bairro.novo_dia(rng)
	checar(Bairro.pessoa("bruno")["vem"] == "volta" and not Bairro.sumido("bruno"), "volta com vergonha e dinheiro")
	_deve("enzo", 12.0, 0.0)
	Bairro.pessoa("enzo").merge({"sumido_ate": Jogo.dia, "palavra": -100.0}, true)
	Bairro.novo_dia(rng)
	checar(bool(Bairro.pessoa("enzo")["perdido"]) and Bairro.atrasado("enzo") and Bairro.pessoa("enzo")["vem"] == "", "o que não paga volta fingindo")
	Bairro.perdoar("enzo")
	checar(float(Bairro.pessoa("enzo")["deve"]) == 0.0 and Bairro.vinculo("enzo") >= 4.9 and Bairro.vinculo("bia") >= 0.5, "perdoar limpa a conta e a amiga gosta")
	# boatos começam amanhã, mexem pouco e acabam
	_nova()
	Bairro.fechar_dia({"queimados": 1, "clientes": []})
	checar(Bairro.boatos_de(Jogo.dia).is_empty() and Bairro.boatos_de(Jogo.dia + 1).size() == 1, "o boato corre amanhã")
	Jogo.dia += 1
	Bairro.novo_dia(rng)
	checar(Bairro.mult_intervalo() < 1.0 and Bairro.mult_intervalo() > 0.85, "boato traz curioso (%.2f)" % Bairro.mult_intervalo())
	Jogo.dia += 1
	Bairro.novo_dia(rng)
	checar(is_equal_approx(Bairro.mult_intervalo(), 1.0) and Bairro.estado()["boatos"].is_empty(), "boato acaba")
	# fama: vem de vários dias parecidos
	var dia_bom := {"clientes": range(8).map(func(_i): return {"etapas": {"espera": 5.0, "ponto": 3.0, "montagem": 3.0}})}
	Bairro.fechar_dia(dia_bom)
	checar(Bairro.fama() == "", "um dia não faz fama")
	for k in 8:
		Jogo.dia += 1
		Bairro.fechar_dia(dia_bom)
	checar(Bairro.fama() == "rapida", "oito dias rápidos fazem: %s %s" % [Bairro.fama(), Bairro.estado()["fama"]])
	# save: tudo volta igual, com os números virando float
	_deve("seu_otavio", 17.5, 60.0)
	Bairro.anotar("seu_otavio", "bai_fato_fiado", {"valor": 17.5, "receita": "classico"})
	Bairro.estado()["pessoas"]["fr_1"] = {"v": 3.0, "palavra": 50.0, "deve": 0.0, "fatos": [], "nome": "Lenda", "modelo": "cliente_normal_3", "pistas": [], "pedido": {"receita": "classico", "sem": [], "fritas": false, "bebida": ""}, "volta": Jogo.dia + 1}
	Jogo.fixos["fr_1"] = {"visitas": 3, "dia": Jogo.dia, "ultima_nota": 4.5}
	Jogo.salvar()
	Jogo.extras = {}
	checar(Jogo.carregar(), "carregou")
	checar(float(Bairro.pessoa("seu_otavio")["deve"]) == 17.5 and Bairro.nome("fr_1") == "Lenda" and Bairro.fama() == "rapida", "o save guarda conta, apelido e fama")
	checar(Bairro.texto_fato(Bairro.pessoa("seu_otavio")["fatos"][-1]).contains("17,50"), "o fato se conta: " + Bairro.texto_fato(Bairro.pessoa("seu_otavio")["fatos"][-1]))
	Bairro.novo_dia(rng)
	checar(Bairro.pessoa("seu_otavio")["vem"] != "", "depois de carregar a conta ainda vence")
	checar(str(Bairro.fixo("fr_1")["modelo"]) == "cliente_normal_3" and not (Bairro.fixo("fr_1")["falas"]["chegou"] as Array).is_empty(), "o apelidado vira cliente fixo")
	Dados.definir_idioma("en", false)
	checar(Bairro.texto_fato(Bairro.pessoa("seu_otavio")["fatos"][-1]).contains("17.50"), "a história muda de idioma")
	Dados.definir_idioma("ptbr", false)
	# onde não vale
	_nova("esportes")
	checar(not Bairro.ligado() and Bairro.mult_intervalo() == 1.0 and Bairro.mult_paciencia("bia") == 1.0, "loja de prateleira fica de fora")
	_nova()
	Jogo.dia = 0
	checar(not Bairro.ligado(), "nada no Dia 0")
	# save de antes do bairro
	Jogo.dia = 9
	Jogo.extras.erase("bairro")
	Jogo.fechar_dia({"contas": 10.0})
	checar(Jogo.dia == 10 and Bairro.estado().has("pessoas"), "o dia vira num save antigo")


# --- Numa loja de verdade -----------------------------------------------------------------------------

func _abrir() -> void:
	_nova()
	Jogo.receitas_vistas = Dados.ramo(Jogo.ramo)["cardapio"].keys()  # sem o livro abrindo na frente da conversa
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
	l._proximo_cliente = 9999.0  # só entra quem o teste chama


## Entra este freguês e já está no balcão.
func _chega(id: String) -> Cliente:
	l.proximo_fixo = id
	l._novo_cliente()
	var c: Cliente = l.clientes[-1]
	await quadros(1)
	c.ja_estava(l._rng)
	c.estado = "balcao"
	return c


func _certo(c: Cliente) -> Dictionary:
	return {"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if c.pedido.fritas else "", "bebida": c.pedido.bebida, "extra": c.pedido.extra}


## Entrega na mão, como o jogador faz.
func _servir(c: Cliente) -> void:
	c.estado = "esperando"
	c.sentado = false
	var lanche := _certo(c)
	lanche["conferido"] = true
	l.jogador.segurar(lanche)
	c.interagir(l.jogador)


func _tela() -> TelaFregues:
	return l._tela_aberta as TelaFregues if l.tem_tela_aberta() else null


func _anotar(c: Cliente) -> void:
	c.interagir(l.jogador)
	if _tela() != null:
		_tela().responder(0)
	l.fechar_tela()


func _limpar() -> void:
	l.fechar_tela()
	for c in l.clientes.duplicate():
		l.fila_pedido.erase(c)
		l.esperando.erase(c)
		l.tickets.erase(c.pedido)
		l.liberar_assento(c)
		l.clientes.erase(c)
		c.queue_free()
	for d in l.dinheiros.duplicate():
		l.dinheiro_recolhido(d)
	l.jogador.esvaziar_mao()
	await quadros(2)


func _na_loja() -> void:
	await _abrir()
	checar(l.caixa != null and l.caixa.has_node("Caderninho"), "o caderninho está do lado da caixa")
	await _fiado()
	await _pagamento()
	await _cobranca()
	await _fujao()
	await _apelido()
	await _sempre()
	await _caderninho()
	await _menu()
	await _fim_do_dia()
	remove_child(l)
	l.free()


func _fiado() -> void:
	Bairro.pessoa("bruno")["v"] = 4.5
	Bairro.ensaio["fiado"] = true
	var c := await _chega("bruno")
	checar(c.fixo.get("id") == "bruno", "bruno entrou")
	_anotar(c)
	_servir(c)
	checar(_tela() != null and get_tree().paused and c.estado == "esperando", "ele pede pra pendurar, e a conta espera a resposta")
	var antes := l.dinheiros.size()
	_tela().responder(0)
	await quadros(1)
	var valor := float(Bairro.pessoa("bruno")["deve"])
	checar(valor > 0.0 and l.dinheiros.size() == antes and not get_tree().paused, "pendurou R$ %.2f, sem dinheiro no balcão (%d de %d, parado %s, tela %s)" % [valor, l.dinheiros.size(), antes, get_tree().paused, l._tela_aberta])
	checar(c.estado in ["comendo", "saindo"] and not l.esperando.has(c), "e a vida segue (%s)" % c.estado)
	checar(_tipos().has("fiado_dado"), "o fato aconteceu")
	if c.estado == "comendo":
		l.terminou_de_comer(c)
		checar(l.dinheiros.size() == antes, "nem na mesa ele deixa dinheiro")
	await _limpar()
	# recusar: paga na hora. Fechar sem responder também.
	for jeito in ["nega", "fecha"]:
		Bairro._limpar_conta("bruno")
		Bairro.ensaio["fiado"] = true
		c = await _chega("bruno")
		_anotar(c)
		_servir(c)
		checar(_tela() != null, "pediu de novo (%s)" % jeito)
		if jeito == "nega":
			_tela().responder(2)
		else:
			l.fechar_tela()
		await quadros(2)
		checar(float(Bairro.pessoa("bruno")["deve"]) == 0.0 and bool(c.pagamento["paga"]) and c.estado in ["comendo", "saindo"], "%s: paga normal" % jeito)
		await _limpar()
	# por conta da casa
	Bairro.ensaio["fiado"] = true
	c = await _chega("bruno")
	_anotar(c)
	_servir(c)
	var v := Bairro.vinculo("bruno")
	_tela().responder(1)
	checar(Bairro.vinculo("bruno") > v and float(Bairro.pessoa("bruno")["deve"]) == 0.0 and l.dinheiros.is_empty(), "por conta da casa: sem conta, mais amigo")
	await _limpar()
	# a equipe servindo: ninguém pede
	Bairro.ensaio["fiado"] = true
	c = await _chega("bruno")
	l.anotar_pedido(c, "atendente")
	c.receber_lanche(_certo(c), 1.0)
	checar(_tela() == null and c.estado in ["comendo", "saindo"], "com a equipe servindo ninguém pede fiado")
	Bairro.ensaio.clear()
	await _limpar()


func _pagamento() -> void:
	_deve("gabi", 22.0, 100.0)
	Bairro.pessoa("gabi").merge({"vem": "paga", "volta": Jogo.dia}, true)
	Jogo.fixos.erase("gabi")
	l.tempo_dia = Ritmo.duracao_dia() * 0.8
	l._novo_cliente()
	checar(str(l.clientes[-1].fixo.get("id", "")) == "gabi", "quem combinou vem sozinho")
	var c: Cliente = l.clientes[-1]
	c.ja_estava(l._rng)
	c.estado = "balcao"
	l.anotar_pedido(c, "atendente")  # nem precisa ser você
	checar(l.dinheiros.size() == 1 and l.dinheiros[0].valor == 22.0, "o dinheiro da conta está no balcão")
	checar(float(Bairro.pessoa("gabi")["deve"]) == 0.0 and _tipos().has("fiado_pago"), "página limpa")
	var antes := Jogo.dinheiro
	l.recolher_dinheiro_restante()
	checar(is_equal_approx(Jogo.dinheiro, antes + 22.0), "e entra no caixa uma vez")
	await _limpar()
	_deve("cabo_nunes", 20.0, 90.0)
	Bairro.pessoa("cabo_nunes")["vem"] = "volta"
	c = await _chega("cabo_nunes")
	l.anotar_pedido(c, "atendente")
	checar(l.dinheiros.size() == 1 and is_equal_approx(l.dinheiros[0].total(), 25.0), "o sumido volta com um pouco a mais")
	await _limpar()
	_deve("seu_otavio", 20.0, 60.0)
	Bairro.pessoa("seu_otavio")["vem"] = "adia"
	c = await _chega("seu_otavio")
	l.anotar_pedido(c, "atendente")
	checar(l.dinheiros.is_empty() and Bairro.atrasado("seu_otavio") and int(Bairro.pessoa("seu_otavio")["vence"]) > Jogo.dia, "o atrasado traz uma desculpa")
	await _limpar()


func _cobranca() -> void:
	for caso in ["tranquilo", "perdoa", "recebe", "metade"]:
		_deve("seu_otavio", 20.0, {"recebe": 100.0, "metade": -100.0}.get(caso, 60.0))
		Bairro.pessoa("seu_otavio").merge({"vem": "", "atrasou": true, "cobrado": -1}, true)
		var c := await _chega("seu_otavio")
		checar(Bairro.acao_cliente(c, l.jogador) == "", "no balcão primeiro se anota o pedido")
		_anotar(c)
		checar(c.acao(l.jogador).contains("20,00"), "de mãos vazias dá pra falar do fiado")
		c.interagir(l.jogador)
		checar(_tela() != null, "abre a conversa")
		_tela().responder({"tranquilo": 0, "perdoa": 1}.get(caso, 2))
		var p := Bairro.pessoa("seu_otavio")
		match caso:
			"tranquilo": checar(p["deve"] == 20.0 and not Bairro.atrasado("seu_otavio"), "prazo novo")
			"perdoa": checar(p["deve"] == 0.0, "perdoado")
			"recebe": checar(p["deve"] == 0.0 and l.jogador.segura("dinheiro") and l.jogador.segurando["valor"] == 20.0, "o dinheiro vem pra sua mão")
			"metade": checar(p["deve"] == 10.0 and l.jogador.segurando.get("valor", 0.0) == 10.0, "pagou metade")
		checar(c.acao(l.jogador) == "", "uma vez por dia chega")
		await _limpar()
	Bairro._limpar_conta("seu_otavio")


func _fujao() -> void:
	_deve("enzo", 16.0, 100.0)
	Bairro.pessoa("enzo").merge({"sumido_ate": Jogo.dia + 3, "vem": ""}, true)
	for k in 60:
		Bairro.hoje().erase("fujao")
		Bairro._talvez_fujao(l, l._rng)
		if l.has_node("Fujao"):
			break
	var f: Fujao = l.get_node_or_null("Fujao")
	checar(f != null and f.id == "enzo", "o fujão passa na calçada")
	if f == null:
		return
	var x := f.global_position.x
	await quadros(20)
	checar(absf(f.global_position.x - x) > 0.1, "e anda")
	f._pegar(l.jogador)
	checar(l.jogador.segura("dinheiro") and Bairro.pessoa("enzo")["deve"] == 0.0 and not Bairro.sumido("enzo"), "pego no pulo, paga na hora")
	checar(fatos[-1]["tipo"] == "fiado_pago" and bool(fatos[-1]["na_rua"]), "e a rua fica sabendo")
	f.global_position.x = l.nascer.x + f._lado * (Fujao.MEIO + 0.4)
	await quadros(30)
	checar(not is_instance_valid(f), "some na esquina")
	await _limpar()


func _apelido() -> void:
	l._numero_cliente += 1
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), l._rng, Dados.clientes, false, l.receitas_pra_pedir(), [], [])
	var c: Cliente = null
	for k in 20:  # um rosto que não seja o de um fixo
		c = l._entrar(p, "normal", {})
		if not ClientesFixos.lista().any(func(x): return x["modelo"] == c._modelo_id):
			break
		await _limpar()
	c.ja_estava(l._rng)
	c.estado = "balcao"
	var receita := c.pedido.receita
	var modelo := c._modelo_id
	c.interagir(l.jogador)
	l.fechar_tela()
	_servir(c)
	var ids: Array = Bairro.estado()["pessoas"].keys().filter(Bairro.nascido)
	checar(ids.size() == 1, "o primeiro cliente contente fica na memória")
	await _limpar()
	if ids.is_empty():
		return
	var id: String = ids[0]
	checar(Bairro.nome(id) == Dados.t("bai_rosto"), "ainda sem nome")
	Jogo.dia += 2
	c = await _chega(id)
	checar(c._modelo_id == modelo and c.pedido.receita == receita, "volta com o mesmo rosto e o mesmo pedido")
	c.interagir(l.jogador)
	checar(_tela() != null and _tela().opcoes.size() == 3 and c.pedido.responsavel == "", "pergunta como vão chamar")
	var apelido := str(_tela().opcoes[1]["t"])
	_tela().responder(1)
	checar(Bairro.nome(id) == apelido and _tipos().has("apelido") and c.pedido.responsavel == "jogador", "virou %s, e o pedido foi anotado" % apelido)
	l.fechar_tela()
	_servir(c)
	l.fechar_tela()
	checar(Jogo.registro["clientes"][-1]["nome"] == apelido, "o resumo do dia chama pelo apelido")
	await _limpar()
	# amizade: a barra passa do degrau e vem o agrado
	Bairro.pessoa(id)["v"] = 6.8
	Jogo.dia += 1
	Bairro.estado()["fiado_dia"] = Jogo.dia  # hoje já teve fiado: ele paga na hora e o agrado vem junto
	c = await _chega(id)
	_anotar(c)
	_servir(c)
	l.fechar_tela()
	checar(_tipos().has("amizade") and float(c.pagamento["gorjeta"]) >= 10.0, "amigo da casa deixa um agrado")
	await _limpar()


func _sempre() -> void:
	var id: String = Bairro.estado()["pessoas"].keys().filter(Bairro.nascido)[0]
	for certo in [true, false]:
		Jogo.dia += 1
		Bairro.pessoa(id)["vem"] = ""
		Bairro.ensaio["sempre"] = true
		var c := await _chega(id)
		checar(c.pedido.has_meta("sempre") and not c.pedido.fala.contains(c.pedido.resumo()), "ele não diz qual é")
		c.interagir(l.jogador)
		checar(_tela() != null and _tela().opcoes.size() == 3, "três palpites")
		if _tela() == null:
			continue
		var ops: Array = _tela().opcoes
		var i := 0
		while (str(ops[i]["t"]) == c.pedido.resumo()) != certo:
			i += 1
		_tela().responder(i)
		checar(c.pedido.responsavel == "jogador" and (c.pedido.capricho > 1.2) == certo, "lembrar vale gorjeta (%s)" % certo)
		await _limpar()


func _caderninho() -> void:
	Caderninho.abrir(l)
	await quadros(2)
	var t := l._tela_aberta as TelaCaderninho
	checar(t != null and t._botoes.size() >= 4, "o caderninho abre com as páginas")
	if t != null:
		for id in t._botoes.keys():
			t.mostrar(id)
			checar(t._pagina.get_child_count() > 0, "página de " + str(id))
	l.fechar_tela()
	await quadros(2)


func _menu() -> void:
	var antes := Jogo.caminho_save
	Laboratorio.entrar()
	Jogo.demo = true
	var cmds := Laboratorio.comandos(l).filter(func(c): return str(c["id"]).begins_with("bairro_"))
	checar(cmds.size() == 14, "14 comandos no Mod Menu (%d)" % cmds.size())
	for c: Dictionary in cmds:
		await _limpar()
		Bairro.ensaio.clear()
		checar(Dados.textos.has(str(c["nome"])) and Visuais.icone(str(c["icone"])) != null, "texto e ícone de " + str(c["id"]))
		if c.has("opcoes"):
			for o: Array in c["opcoes"].call():
				(o[2] as Callable).call()
			continue
		checar(Laboratorio.executar(l, c), "roda " + str(c["id"]))
		await quadros(1)
		if str(c["id"]) in ["bairro_pagar", "bairro_volta", "bairro_rosto", "bairro_sempre"] and not l.clientes.is_empty():
			var quem: Cliente = l.clientes[-1]
			quem.ja_estava(l._rng)
			quem.estado = "balcao"
			quem.interagir(l.jogador)
			if str(c["id"]) in ["bairro_rosto", "bairro_sempre"]:
				checar(_tela() != null, "%s puxa conversa" % c["id"])
			else:
				l.fechar_tela()
				checar(not l.dinheiros.is_empty(), "%s: dinheiro no balcão" % c["id"])
	Jogo.demo = false
	Laboratorio.sair()
	Jogo.caminho_save = antes
	Bairro.ensaio.clear()
	if l.has_node("Fujao"):
		l.get_node("Fujao").queue_free()
	await _limpar()


## Com gente devendo, conversa aberta e a hora de fechar: o dia acaba do mesmo jeito.
func _fim_do_dia() -> void:
	Bairro.ensaio["fiado"] = true
	Bairro._limpar_conta("bruno")
	var c := await _chega("bruno")
	_anotar(c)
	_servir(c)
	checar(_tela() != null, "conversa aberta na hora de fechar")
	l.fechar_tela()
	await quadros(2)
	Jogo.mudar_fase("fechando")
	for s in l.sujeiras.duplicate():
		s.queue_free()
	l.sujeiras.clear()
	Engine.time_scale = 6.0
	for k in 1500:
		if l.clientes.is_empty():
			break
		await get_tree().process_frame
	Engine.time_scale = 1.0
	checar(l.clientes.is_empty(), "todo mundo foi embora")
	l.fechar_tela()
	_deve("bia", 14.0, 100.0)
	var dia := Jogo.dia
	Jogo.fechar_dia({"contas": 0.0})
	l._preparar_dia()
	await quadros(2)
	checar(Jogo.dia == dia + 1 and Bairro.pessoa("bia")["vem"] == "paga", "e de manhã a bia vem pagar")
