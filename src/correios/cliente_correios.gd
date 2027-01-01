class_name ClienteCorreios
extends ClienteVarejo
## Quem vem pelo correio: traz uma coisa pra mandar (nos braços, e depois em cima do balcão), vem buscar uma encomenda pelo código ou
## vem saber por onde anda o que mandou.

var motivo := "enviar"
var pacote: Dictionary = {}
var _coisa: Node3D
var _no_balcao := false
var _falou := false


func trazer(p_motivo: String, p: Dictionary, p_f: Dictionary) -> void:
	motivo = p_motivo
	pacote = p
	if motivo == "retirar":
		pacote["dono"] = numero
	comecar(p_f)
	paciencia_max = maxf(paciencia_max, 75.0) * (0.75 if pacote["expresso"] else 1.0)
	paciencia = paciencia_max
	if motivo == "enviar":
		_coisa = Correio.visual(pacote) if not Volume.eh(pacote) else _prancheta()
		_corpo.add_child(_coisa)
		_nos_bracos()


## Encomenda grande não entra na loja: ela fica na calçada e o freguês traz só a ficha.
func _prancheta() -> Node3D:
	var n := Node3D.new()
	n.add_child(Forma.caixa(Vector3(0.20, 0.27, 0.012), Color("#9A6B42"), Vector3(0, 0.14, 0), 0.1))
	n.add_child(Forma.caixa(Vector3(0.17, 0.22, 0.004), Color("#FFF8EE"), Vector3(0, 0.13, 0.008), 0.1))
	n.add_child(Forma.caixa(Vector3(0.07, 0.03, 0.02), Color("#C9CED4"), Vector3(0, 0.265, 0.006), 0.5))
	for k in 3:
		n.add_child(Forma.caixa(Vector3(0.12, 0.008, 0.002), Color("#8A7F74"), Vector3(0, 0.19 - k * 0.04, 0.011), 0.1))
	return n


func _nos_bracos() -> void:
	var f := maxf((_corpo.get_meta("persp_base", _corpo.scale) as Vector3).x, 0.01)
	_coisa.scale = Vector3.ONE / f
	_coisa.position = Vector3(0, 0.42, -0.34) / f if _corpo.rotation.y == 0.0 else Vector3(0, 0.42, 0.34) / f


## Direto pra fila: não veio passear.
func proximo() -> void:
	estado = "fila_caixa"
	loja.entrar_na_fila(self)


func _process(delta: float) -> void:
	super(delta)
	if estado != "caixa" or not chegou():
		return
	if motivo == "enviar" and not _no_balcao:
		_por_no_balcao()
	if not _falou:
		_falou = true
		falar(pergunta(), 5.0)
	if motivo == "retirar" and Correio.pacote(pacote["id"]).is_empty():  # sumiu da loja
		Jogo.registrar_perda()
		sair("cor_fala_sumiu")


func pergunta() -> String:
	if motivo == "rastrear":
		return Dados.t("cor_fala_rastrear_%d" % (1 + numero % 3), {"o": Correio.conteudo(pacote).to_lower(), "c": Correio.codigo(pacote)})
	if motivo == "retirar":
		return Dados.t("cor_fala_buscar_%d" % (1 + numero % 2), {"c": Correio.codigo(pacote)})
	var t := Dados.t("cor_fala_enviar_%d" % (1 + numero % 3), {"o": Correio.conteudo(pacote).to_lower(), "d": Correio.nome_destino(pacote["destino"])})
	var esp := Correio.especial(pacote)
	if esp != "":
		return Dados.t("cor_fala_" + esp, {"d": Correio.nome_destino(pacote["destino"])})
	return t + (" " + Dados.t("cor_fala_fragil") if pacote["fragil"] else "") + (" " + Dados.t("cor_fala_expresso") if pacote["expresso"] else "")


func _por_no_balcao() -> void:
	_no_balcao = true
	var b: BalcaoPostal = loja.balcao_de(caixa_dele)
	if _coisa == null or b == null:
		return
	var de := _coisa.global_position
	_corpo.remove_child(_coisa)
	b.add_child(_coisa)
	_coisa.scale = Vector3.ONE
	_coisa.rotation = Vector3.ZERO
	_coisa.global_position = de
	var tw := _coisa.create_tween()
	tw.tween_property(_coisa, "position", BalcaoPostal.DO_FREGUES + Vector3(0, 0.12, 0), 0.22)
	tw.tween_property(_coisa, "position", BalcaoPostal.DO_FREGUES, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Visuais.tocar_em("caixa_batendo", global_position, -12.0, 1.2))


## Enquanto pesa e mede, a coisa está nas mãos de quem atende.
func mostrar_coisa(sim: bool) -> void:
	if is_instance_valid(_coisa):
		_coisa.visible = sim


# --- Atender --------------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if estado != "caixa" or not chegou() or reservado or absf(j.global_position.y - global_position.y) > 1.6:
		return ""
	if motivo == "enviar":
		return Dados.t("cor_acao_receber", {"o": Correio.conteudo(pacote)}) if j.mao_vazia() else ""
	if motivo == "rastrear":
		return Dados.t("cor_acao_rastrear", {"c": Correio.codigo(pacote)}) if j.mao_vazia() else ""
	if j.segura("pacote"):
		return Dados.t("cor_acao_entregar", {"c": Correio.codigo(Correio.pacote(j.segurando["id"]))})
	return Dados.t("cor_acao_codigo", {"c": Correio.codigo(pacote)}) if j.mao_vazia() else ""


func interagir(j: Jogador) -> void:
	if acao(j) == "":
		return
	if motivo == "enviar":
		loja.receber_pacote(self)
	elif motivo == "rastrear":
		loja.rastrear(self)
	elif j.segura("pacote"):
		if int(j.segurando["id"]) == int(pacote["id"]):
			j.esvaziar_mao()
			ajudou_jogador = true
			retirou(0.8)
		else:
			_notas.append(2.5)
			paciencia -= paciencia_max * 0.15
			falar(Dados.t("cor_fala_nao_e_meu", {"c": Correio.codigo(pacote)}), 3.5, "bravo")
			resmungar("bravo")
	else:
		falar(pergunta(), 4.0)


## Pesado e medido: paga o frete e o pacote passa pro lado de dentro. `capricho`: 0 a 1.
func pagar(capricho := 0.5) -> void:
	if motivo == "rastrear":  # atendente
		informado(true, capricho)
		return
	if motivo != "enviar":
		return
	var p := Correio.receber(pacote)
	p["nota"] = 3.6 + 0.8 * capricho
	var b: BalcaoPostal = loja.balcao_de(caixa_dele)
	loja.por_no_balcao(p, b)
	_tira_coisa()
	var valor := float(p["preco"])
	loja.guardar_dinheiro(valor, 0.0)
	if is_instance_valid(b):
		loja.mostrar_peso(b, float(p["peso"]))
	_despedir(capricho, Correio.resumo(p) + " · R$ " + Dados.reais(valor))


## Soube (ou não) por onde anda o pacote. Verdade ruim é melhor que mentira boa: quem ouve que ainda está aqui cobra, e dá pra resolver
## mandando hoje.
func informado(verdade: bool, capricho := 0.7) -> void:
	var onde := Correio.pe(pacote)
	if not verdade:
		_notas.append(2.0)
	elif onde == "loja":
		pacote["cobrado"] = true
		capricho *= 0.6
	_despedir(capricho, Dados.t("cor_rastreou", {"c": Correio.codigo(pacote)}))
	falar(Dados.t("cor_fala_rastreio_" + (onde if verdade else "mentira")), 3.5, "feliz" if verdade and onde != "loja" else ("" if verdade else "bravo"))


## A encomenda certa na mão dele.
func retirou(capricho := 0.5) -> void:
	var p := Correio.pacote(pacote["id"])
	Correio.tirar(p)
	Correio.hoje("retirados", 1)
	_coisa = Correio.visual(pacote)
	_corpo.add_child(_coisa)
	_nos_bracos()
	loja.guardar_dinheiro(Correio.num("retirada", 4.0), snappedf(Correio.num("gorjeta_local", 5.0) * 0.4 * capricho * maxf(nota_espera(), 0.0), 0.5))
	_despedir(capricho, Dados.t("cor_retirou", {"c": Correio.codigo(pacote)}))


func _despedir(capricho: float, texto: String) -> void:
	var base := 3.9 + 0.9 * capricho
	for n in _notas:
		base = minf(base, float(n) + 0.8)
	var nota := clampf(base - (1.0 - clampf(nota_espera(), 0.0, 1.0)) * 1.3 + 0.1 * (loja.charme_estrelas() - 2.0) + Ambiente.bonus(loja), 0.5, 5.0)
	Jogo.registrar_atendimento(nota, ajudou_jogador)
	if ajudou_jogador:
		Progressao.ganhar("balcao_postal")
	Jogo.contar("atendidos")
	Mercadoria.hoje()["clientes"] = int(Mercadoria.hoje()["clientes"]) + 1
	(Jogo.registro.get("clientes", []) as Array).append({"nome": "#%d %s" % [numero, nome_perfil()], "nota": snappedf(nota, 0.1), "gorjeta": 0.0, "texto": texto})
	Cara.zangar(_corpo, false)
	if nota >= 4.0:
		Efeitos.coracoes(loja, global_position + Vector3.UP * 2.1)
	falar(Dados.t("vfala_obrigado_%d" % (1 + numero % 3)), 2.5, "feliz" if nota >= 4.0 else "")
	reservado = false
	sair()


func devolver_tudo() -> void:
	super()
	pacote.erase("dono")


func sair(chave_fala := "") -> void:
	pacote.erase("dono")
	if _no_balcao and is_instance_valid(_coisa) and _coisa.get_parent() != _corpo:  # desistiu: leva a coisa de volta
		_coisa.get_parent().remove_child(_coisa)
		_corpo.add_child(_coisa)
		_coisa.visible = true
		_nos_bracos()
	super(chave_fala)


func _tira_coisa() -> void:
	if is_instance_valid(_coisa):
		_coisa.queue_free()
	_coisa = null


func _exit_tree() -> void:
	if is_instance_valid(_coisa) and not is_ancestor_of(_coisa):
		_coisa.queue_free()


func _atualizar_textos(delta: float) -> void:
	super(delta)
	if _tempo_fala <= 0.0 and estado == "caixa":
		_balao.text = "📍 " + Correio.codigo(pacote) if motivo == "rastrear" else "🔎 " + Correio.codigo(pacote) if motivo == "retirar" else "📦 %s → %s" % [Correio.conteudo(pacote), Correio.nome_destino(pacote["destino"])]
