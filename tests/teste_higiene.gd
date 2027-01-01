extends "res://tests/caso.gd"
## A esterilização do salão: quem gasta kit, o que isso faz na nota, os quatro passos da autoclave (certo e errado), a equipe e o save.
## godot --headless --fixed-fps 60 res://tests/teste_higiene.tscn [-- <prova>]

const PASSOS := ["hig_lavar", "hig_envelope", "hig_autoclave", "hig_tira"]
var robo: RoboOficina


func provas() -> Array:
	return [_kits, _sem_estacao, _errar, _ciclo_inteiro, _equipe, _salvar]


func _loja(com := true) -> LojaVarejo:
	var l := await nova_loja("salao", 25) as LojaVarejo
	Jogo.dinheiro = 20000.0
	Jogo.funcionarios.clear()
	Jogo.extra("higiene").clear()
	if robo == null:
		robo = RoboOficina.new()
		add_child(robo)
	if com:
		var d := {"id": Higiene.ESTACAO, "pos": [0.4, 0, 2.6], "giro": 0}
		(Jogo.layout["pecas"] as Array).append(d)
		l.colocar_peca(d)
		await robo.q(3)
	return l


func _estacao(l: LojaVarejo) -> BancadaServico:
	return l.bancada_servico(Higiene.SERVICO)


func _kits() -> void:
	await _loja()
	checar(Higiene.tem() and Higiene.limpos() == Higiene.TOTAL and Higiene.usados() == 0, "a estação chega com %d kits lacrados" % Higiene.limpos())
	checar(Higiene.precisa("manicure") and Higiene.precisa("pedicure") and not Higiene.precisa("corte_cabelo") and not Higiene.precisa("massagem"), "só quem mexe em cutícula usa kit")
	checar(Higiene.usar("corte_cabelo") == 0.0 and Higiene.limpos() == Higiene.TOTAL, "corte de cabelo não gasta kit")
	checar(Higiene.usar("manicure") > 0.0 and Higiene.usados() == 1, "manicure abre um lacrado e a nota sobe")
	for k in Higiene.TOTAL:
		Higiene.usar("pedicure")
	checar(Higiene.limpos() == 0 and Higiene.usados() == Higiene.TOTAL, "acabaram: %d usados" % Higiene.usados())
	checar(Higiene.usar("manicure") < 0.0 and Higiene.usados() == Higiene.TOTAL, "sem kit o serviço sai, com nota menor")
	checar(Higiene.esterilizou("torto") == 3 and Higiene.usados() == 3, "ciclo malfeito: metade volta pro molho")
	checar(Higiene.esterilizou("perfeito") == 3 and Higiene.limpos() == Higiene.TOTAL, "ciclo bom: todos lacrados")
	checar(not Servicos.lista("cliente").has(Higiene.SERVICO) and not Servicos.lista("encomenda").has(Higiene.SERVICO), "freguês nenhum pede pra esterilizar")


func _sem_estacao() -> void:
	await _loja(false)
	checar(not Higiene.tem() and Higiene.usar("manicure") == 0.0 and Higiene.recado("manicure") == "", "salão antigo, sem a estação: tudo como era")


func _um(b: BancadaServico, passo: String) -> MiniOficina:
	var t := Servicos.criar(Higiene.SERVICO, 0.0)
	t["passos"] = [[passo, {"dif": 0.0}]]
	robo.tela = b.abrir(null, t)
	robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
	await robo.espera(0.6)
	return robo.tela.palco.mini


func _errar() -> void:
	var l := await _loja()
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var b := _estacao(l)
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var m: Variant = await _um(b, "hig_lavar")
	await robo.arrastar(m._lacrado.position, m.centro() + MiniHigLavar.CUBA, 12)
	await robo.espera(0.4)
	checar(m.erros == 1 and m._na_cuba < 0, "o envelope lacrado não vai pra água")
	l.fechar_tela()
	await robo.q(4)
	m = await _um(b, "hig_envelope")
	await robo._jogada(m)
	await robo.espera(1.0)
	var j: Array = m.jogada()
	checar(j[0] == "passar", "com o instrumento dentro, falta selar")
	var z: Vector3 = j[1][0]
	await robo.ir(z)
	robo.botao(true)
	await robo.ir(j[1][-1], 3)
	robo.botao(false)
	checar(m.erros >= 1 and m._selo.min() < 1.0, "correndo, a aba fica aberta")
	l.fechar_tela()
	await robo.q(4)
	m = await _um(b, "hig_autoclave")
	checar(not m.pode_confirmar(), "bandeja vazia não fecha")
	await robo._jogada(m)
	var vaga: Vector3 = m._env.filter(func(e): return e["dentro"])[0]["pos"]
	var outro: Dictionary = m._env.filter(func(e): return not e["dentro"])[-1]
	await robo.arrastar(outro["no"].position, vaga, 12)
	await robo.espera(0.5)
	checar(m.erros == 1 and not outro["dentro"], "um em cima do outro volta pra pilha")
	while m._fase == "arrumar":
		await robo._jogada(m)
	while m._fase != "ciclo":
		await robo.q()
	m.escolher(1)
	checar(m.erros == 2 and m._fase == "ciclo", "ciclo de peça solta não serve pra envelope")
	m.escolher(0)
	while m._fase != "soltar":
		await robo.q()
	m.confirmar()
	checar(m.erros == 3 and m._fase == "soltar", "abrir com pressão espirra e não abre")
	while m._pressao > 0.0:
		await robo._jogada(m)
	m.confirmar()
	await robo.espera(0.2)
	checar(m._fase == "abrindo", "zerou: abre")
	l.fechar_tela()
	await robo.q(4)
	m = await _um(b, "hig_tira")
	var ruim: Dictionary = m._env.filter(func(e): return not e["bom"])[0]
	await robo.arrastar(ruim["casa"], m.centro() + MiniHigTira.VITRINE, 12)
	checar(m.erros == 1 and not ruim["foi"], "seta rosa não entra na vitrine")
	l.fechar_tela()
	await robo.q(4)
	var maq := b.visual.find_child("autoclave", true, false) as Node3D
	checar(maq != null and maq.visible, "a máquina do móvel volta pro lugar")


func _ciclo_inteiro() -> void:
	var l := await _loja()
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var b := _estacao(l)
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	Higiene.estado().merge({"limpos": 1, "usados": 5}, true)
	Higiene.mostrar(b.visual)
	checar((b.visual.find_child("kit_0", true, false) as Node3D).visible and not (b.visual.find_child("kit_1", true, false) as Node3D).visible, "a vitrine mostra só os lacrados")
	for dif in [0.0, 1.0]:
		Higiene.estado().merge({"limpos": 1, "usados": 5}, true)
		robo.tela = b.abrir(null, Servicos.criar(Higiene.SERVICO, dif))
		robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
		var antes := Engine.get_process_frames()
		robo.limite = 90.0
		var ok := await robo.jogar()
		checar(ok, "os quatro passos até o fim (dif %.0f): %s em %.0f s" % [dif, robo.tela.trabalho["notas"], (Engine.get_process_frames() - antes) / 60.0])
		checar(Higiene.limpos() == Higiene.TOTAL and Higiene.usados() == 0, "os cinco usados viraram kit lacrado")
		l.fechar_tela()
		await robo.q(4)
	checar(Servicos.feitos(Higiene.SERVICO) == 2, "conta prática")


func _equipe() -> void:
	var l := await _loja()
	Higiene.estado().merge({"limpos": 1, "usados": 5}, true)
	Jogo.funcionarios.append(Jogo.gerar_candidato(RandomNumberGenerator.new(), "especialista"))
	l._criar_funcionario(Jogo.funcionarios[0])
	l.abrir_loja()
	l._proximo_cliente = 9999.0
	var quando := 0
	while Higiene.usados() > 0 and quando < 60 * 90:
		quando += 1
		await robo.q()
	checar(Higiene.usados() < 5, "sem ninguém chamando, a equipe põe a autoclave pra rodar (%.0f s)" % (quando / 60.0))


func _salvar() -> void:
	await _loja()
	Higiene.usar("manicure")
	Higiene.usar("manicure")
	var t := JSON.stringify(Jogo.extras)
	Jogo.extras = JSON.parse_string(t)
	checar(Higiene.limpos() == Higiene.TOTAL - 2 and Higiene.usados() == 2, "os kits vão no save")
	Jogo.extras.erase("higiene")
	checar(Higiene.limpos() == Higiene.TOTAL, "save antigo abre com tudo lacrado")
