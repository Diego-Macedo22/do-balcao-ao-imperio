extends Node
## O que travou quem jogou pela primeira vez no celular (28/12): o Dia 0 guiado, a ajuda da cozinha e o fim do dia sem susto.
## godot --headless --fixed-fps 60 res://tests/teste_ajuda.tscn [-- dia0|cozinha|fim]
## Com uma pasta no fim, tira as fotos (xvfb-run, --fixed-fps 60 e --rendering-method gl_compatibility, sem --headless).

var loja: Loja
var pasta := ""
var _total := 0
var _falhas := 0


func checar(ok: bool, nome: String) -> void:
	_total += 1
	if not ok:
		_falhas += 1
		print("  FALHOU  ", nome)


func _s(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func foto(nome: String) -> void:
	if pasta == "":
		return
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func _ready() -> void:
	Jogo.caminho_save = "user://teste_ajuda_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://opcoes_ajuda_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Acesso.ler()
	Dados.config["cidade"] = {"ligada": false}
	Dados.config["tutorial"] = true
	Dados.config["cartao_receita_nova"] = false  # pausaria o jogo no meio
	Conversas.calado = true
	Jogo.controles_toque = 1
	var parte := ""
	for a in OS.get_cmdline_user_args():
		if a in ["dia0", "cozinha", "fim"]:
			parte = a
		else:
			pasta = a
	seed(3)
	if pasta != "":  # só desenha na hora da foto: precisa de --fixed-fps 60 (e tem de sair se o jogo passar a usar GPUParticles)
		RenderingServer.render_loop_enabled = false
	for t: Callable in [_dia0, _cozinha, _fim]:
		if parte == "" or t.get_method() == "_" + parte:
			print(t.get_method())
			await t.call()
			loja.free()
			await get_tree().process_frame
	print("%d/%d checagens da ajuda passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func _abrir_loja(zero: bool) -> void:
	Jogo.novo_jogo("mina", zero)
	if not zero:
		Jogo.dia = 2
		Jogo.tutorial_feito = true
		Escola.matricular()
		for v in Escola.visitas():
			Escola.concluir(str(v["id"]))
		Ritmo.estado()["exp"] = 0.1
	loja = Loja.new()
	add_child(loja)
	await _s(0.8)


# --- Dia 0 --------------------------------------------------------------------------------------------

func _dia0() -> void:
	await _abrir_loja(true)
	var dz := loja.dia_zero
	var g := dz._guia
	var j := loja.jogador
	checar(DiaZero.ICONES.values().all(func(i): return Visuais.icone_do_jogo(i) != null), "todo item da lista tem desenho")
	var cartao: Rect2 = dz._cartao.get_global_rect()
	checar(cartao.end.y < 415.0 and cartao.end.x <= loja.hud.size.x, "o cartão não chega nos botões da direita (acaba em %d)" % cartao.end.y)
	checar(g.passo()["id"] == "luz" and g.passo()["alvo"] is Abandono, "no escuro, a seta vai pro interruptor")
	checar(dz._luz._visual.get_node_or_null("Halo") != null, "e a plaquinha brilha")
	checar(g._seta.visible and dz._agora.text.contains(Dados.t("dz_luz")), "o cartão diz o que fazer agora")
	await foto("dia0_1_escuro")
	var p: Vector3 = dz._luz.global_position
	j.global_position = p + Vector3(0.5, -p.y + 0.05, -2.2)
	j.rotation.y = PI
	await _s(0.4)
	await foto("dia0_2_interruptor")
	dz._luz.interagir(j)
	await _s(0.4)
	checar(dz._luz._visual.get_node_or_null("Halo") == null, "acesa, o brilho some")
	checar(g.passo()["id"] == "pegar_vassoura" and g.passo()["alvo"] is GanchoFerramenta, "depois, a vassoura, no lugar dela")
	await foto("dia0_3_vassoura")
	# mirou na mancha de mão vazia: a seta muda pro balde
	var mancha: Sujeira = loja.sujeiras.filter(func(s): return s.eh_mancha())[0]
	g._pedida = GuiaDiaZero.ferramenta_de(mancha)
	g._pedida_ha = 0.0
	checar(g.passo()["id"] == "pegar_esfregao", "quem mira na mancha sem nada vê onde está o balde")
	g._pedida = ""
	j.segurar({"tipo": "vassoura"})
	var s := g.passo()
	checar(s["id"] in ["varrer", "teia"] and GuiaDiaZero.ferramenta_de(s["alvo"]) == "vassoura", "de vassoura na mão, a seta vai pro que ela limpa")
	await _s(0.2)
	await foto("dia0_4_varrer")
	g._pedida = "esfregao"
	g._pedida_ha = 0.0
	checar(g.passo()["id"] == "guardar" and g.passo()["alvo"] == loja.suporte_vassoura, "com a ferramenta errada, primeiro guarda")
	g._pedida = ""
	for x in loja.sujeiras.duplicate():
		if not x.eh_mancha():
			loja.sujeiras.erase(x)
			x.queue_free()
	for t in dz.teias.duplicate():
		dz.limpou(t)
		t.queue_free()
	checar(g.passo()["id"] == "guardar", "acabou o que varrer: guarda a vassoura")
	j.esvaziar_mao()
	checar(g.passo()["id"] == "pegar_esfregao", "e pega o balde")
	j.segurar({"tipo": "esfregao"})
	checar(g.passo()["id"] in ["mancha", "mofo"], "de balde na mão, mancha e mofo")
	for x in loja.sujeiras.duplicate():
		loja.sujeiras.erase(x)
		x.queue_free()
	for m in dz.mofos.duplicate():
		dz.limpou(m)
		m.queue_free()
	j.esvaziar_mao()
	await _s(0.5)
	checar(g.passo()["id"] == "caixa" and g.passo()["alvo"] is CaixaEntrega, "limpo, faltam os móveis")
	j.global_position = Vector3(0, 0.05, 0.6)
	j.rotation.y = PI
	await _s(0.3)
	await foto("dia0_5_caixa")
	(g.passo()["alvo"] as CaixaEntrega).interagir(j)
	checar(g.passo()["id"] == "colocar", "com o móvel na mão, escolher o lugar")
	loja.construcao.cancelar()
	j.esvaziar_mao()
	for c in loja.entregas.caixas.duplicate():
		c.queue_free()
	loja.entregas.caixas.clear()
	Jogo.encomendas.clear()
	await _s(0.5)
	checar(dz.pronto() and g.passo()["id"] == "porta" and g.passo()["alvo"] == loja.porta, "tudo pronto: a porta")
	dz.sair()
	await _s(0.1)
	checar(loja.find_children("GuiaDiaZero", "", true, false).is_empty() and loja.ui.find_children("Apontador*", "", false, false).all(func(a): return not a.visible), "acabou o Dia 0, o guia vai junto")


# --- A cozinha ------------------------------------------------------------------------------------------

func _cozinha() -> void:
	await _abrir_loja(false)
	var j := loja.jogador
	var a := loja.ajuda
	# as frases do fogo certo
	checar(GuiaPedido.chave({"id": "chapa", "ing": "carne"}) == "prof_chapa", "carne: fala da chapa")
	checar(GuiaPedido.chave({"id": "chapa", "ing": "frango"}) == "prof_chapa_fogao", "frango: fala do fogão")
	checar(GuiaPedido.chave({"id": "chapa", "ing": "peixe"}) == "prof_chapa_fritadeira", "peixe: fala da fritadeira")
	for l in ["virar", "tirar", "esperar"]:
		checar(Dados.textos.has("prof_%s_fogao_t" % l), "o título também: " + l)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja._proxima_sujeira = 9999.0
	var c: Cliente = loja._entrar(Escola.pedido("mae"), "normal", {})
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	await _s(1.0)
	checar(a.calcular().get("id") == "ajuda_anotar" and not a.aberta(), "cliente no balcão: seria anotar, mas ainda não diz nada")
	await _s(AjudaCozinha.PARADO + 1.0)
	checar(a.aberta() and a._seta.visible, "parou: o cartão e a seta aparecem")
	checar(a._cartao.get_global_rect().end.y < 520.0, "o cartão não desce até o direcional (acaba em %d)" % a._cartao.get_global_rect().end.y)
	await foto("cozinha_1_anotar")
	loja.anotar_pedido(c, "jogador")
	await _s(0.6)
	checar(not a.aberta(), "fez: o cartão some")
	var s := a.calcular()
	checar(s.get("id") in ["pao", "chapa"], "próximo passo do lanche (%s)" % s.get("id"))
	await _s(AjudaCozinha.DE_NOVO + 1.0)
	checar(a.aberta(), "logo depois de uma ajuda, a outra vem mais depressa")
	await foto("cozinha_2_bancada")
	a.pular_tutorial()
	await _s(AjudaCozinha.PARADO + 2.0)
	checar(not a.aberta(), "\"Agora não\" cala a ajuda")
	a._calada = 0.0
	Ritmo.estado()["exp"] = 0.8
	await _s(AjudaCozinha.PARADO + 2.0)
	checar(not a.aberta(), "quem já tem prática não é interrompido")
	Ritmo.estado()["exp"] = 0.1
	# a bancada: parado lá dentro, a orientação volta
	var p: Pedido = c.pedido
	checar(GuiaPedido.passo(loja, p, c).get("alvo") != null, "a bancada tem um próximo passo")
	# louça, pia, dinheiro e chão, sem pedido nenhum
	loja.tickets.clear()
	Eventos.pedidos_mudaram.emit()
	loja.esperando.erase(c)
	loja.clientes.erase(c)
	c.queue_free()
	await _s(0.1)
	checar(a.calcular().is_empty(), "sem nada pra fazer, silêncio")
	loja.pia.suja = 2
	checar(a.calcular().get("id") == "lavar" and a.calcular()["alvo"] == loja.pia, "louça na pia: lavar")
	await _s(AjudaCozinha.PARADO + 1.0)
	checar(a.aberta(), "e a ajuda aparece")
	await foto("cozinha_3_pia")
	j.segurar({"tipo": "louca", "n": 1})
	checar(a.calcular().get("id") == "pia", "prato sujo na mão: leva pra pia")
	j.esvaziar_mao()
	loja.pia.suja = 0
	loja.criar_sujeira()
	var suj: Sujeira = loja.sujeiras[0]
	checar(a.calcular().get("id") == ("ajuda_esfregao" if suj.eh_mancha() else "vassoura"), "sujeira no chão: a ferramenta certa")
	j.segurar({"tipo": "esfregao" if suj.eh_mancha() else "vassoura"})
	checar(a.calcular().get("alvo") == suj, "com ela na mão, a sujeira")
	j.esvaziar_mao()


# --- O fim do dia ---------------------------------------------------------------------------------------

func _fim() -> void:
	await _abrir_loja(false)
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	loja._proxima_sujeira = 9999.0
	await _s(0.3)
	checar(not loja.ultima_hora, "de manhã não tem última hora")
	loja.tempo_dia = Ritmo.duracao_dia() * 0.905
	await _s(0.5)
	loja._proximo_cliente = 9999.0
	checar(loja.ultima_hora and loja.hud._fase.text.contains("0:"), "perto de fechar, avisa e conta o tempo (%s)" % loja.hud._fase.text)
	await _s(3.4)  # a do começo do dia sai antes
	await foto("fim_1_ultima")
	loja.tempo_dia = Ritmo.duracao_dia() - 0.1
	await _s(1.0)
	checar(Jogo.fase == "fechando" and loja.hora_da_limpeza and loja.fecha_em > 5.0, "fechou vazia e limpa: tem uma despedida antes")
	checar(not loja._tela_aberta is TelaBalanco and not loja._baixando_porta, "o balanço não cai em cima")
	checar(loja.porta.acao(loja.jogador) == Dados.t("acao_encerrar_dia"), "quem quiser encerra já, na porta")
	await _s(3.6)
	await foto("fim_2_despedida")
	var t := TelaEvento.new()
	t.loja = loja
	t.texto_titulo = "x"
	loja.abrir_tela(t)
	var antes := loja.fecha_em
	await _s(2.0)
	checar(is_equal_approx(loja.fecha_em, antes), "com uma tela aberta, o dia espera")
	loja.fechar_tela()
	await _s(antes + 3.5)
	checar(Jogo.fase == "balanco" and loja._tela_aberta is TelaBalanco, "depois da despedida, o balanço")
	checar(loja.fecha_em == 0.0, "e a contagem zera")
	loja._preparar_dia()
	checar(not loja.ultima_hora, "no outro dia o aviso volta a valer")
