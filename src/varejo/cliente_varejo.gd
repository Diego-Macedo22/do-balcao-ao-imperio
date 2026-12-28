class_name ClienteVarejo
extends Cliente
## Freguês de loja de prateleira. Entra querendo alguma coisa (Fregues), anda até o móvel certo, olha, e daí:
## - o que está na prateleira ele pega sozinho; calçado (só tem a amostra), número que não está exposto ou dúvida pede vendedor;
## - veste no provador ou calça no banco antes de resolver; perto da zona de teste, experimenta de verdade;
## - pode querer mais de uma coisa, muda de ideia, reclama que não tem o número e vai embora de mão vazia;
## - no fim, fila do caixa, sacola e rua.
## Estados: entrando, olhando, chamando, atendido, buscando, provando, fila_caixa, caixa, saindo.

const OLHAR := [1.6, 3.4]  # segundos na frente do móvel
const PROVAR := 4.5
const VOLTAS := 4  # quantas vezes tenta achar alguma coisa antes de desistir

var f: Dictionary = {}
var op: Dictionary = {}  # o que está olhando: {e, i, p, c}
var tam := ""
var sacola: Array = []  # [{p, k, preco}]
var ajuda := 0.0  # 0 a 1: quanto o atendimento deste produto ajudou
var decidido := false  # leva o que provar (os primeiros da loja, no tutorial)
var na_mao := ""  # chave do produto que está experimentando
var ajudou_jogador := false  # o jogador atendeu, indicou ou cobrou
var responsavel := ""  # "jogador" ou "equipe": quem ficou de buscar
var resolvido := 0  # quantas coisas da lista já resolveu
var mediu := false
var _t := 0.0
var _tentou := 0
var _notas: Array = []
var _lugar: ObjetoLoja = null  # banco ou provador reservado
var _olha: Vector3 = Vector3.INF
var _faltou_algo := false
var _teste: ObjetoLoja = null
var caixa_dele: CaixaRegistradora = null
var _sacola_mao: Node3D


func comecar(p_f: Dictionary) -> void:
	f = p_f
	paciencia_max = float(f["paciencia"])
	paciencia = paciencia_max
	queda = paciencia_max * 0.5
	estado = "entrando"
	ir_para(loja.porta_entrada + Vector3(0, 0, -1.0))


func nome_perfil() -> String:
	return Dados.t("vperfil_" + str(f["perfil"]))


# --- Procurar -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	if loja == null or estado == "saindo":
		return
	_t -= delta
	match estado:
		"entrando":
			if chegou():
				var fala := Ambiente.fala(loja, loja._rng)
				if fala != "":
					falar(Dados.t(fala), 2.8, "surpreso" if fala.contains("ruim") else "feliz")
				proximo()
		"olhando":
			if chegou() and _t <= 0.0:
				_viu()
		"provando":
			if chegou() and _t <= 0.0:
				_decidir()
			elif not chegou():
				_t = maxf(_t, PROVAR * (0.5 if _lugar == null else 1.0))
		"fila_caixa", "caixa":
			if caixa_dele == null or not is_instance_valid(caixa_dele):
				loja.entrar_na_fila(self)


## Vai atrás da próxima coisa da lista, ou pro caixa, ou pra casa.
func proximo() -> void:
	_soltar_lugar()
	op = {}
	ajuda = 0.0
	responsavel = ""
	reservado = false
	if resolvido >= int(f["itens"]) or _tentou >= VOLTAS or (Jogo.fase == "fechando" and _tentou > 0):
		_acabou_a_lista()
		return
	_tentou += 1
	var o := Fregues.escolher(f, Mercadoria.opcoes(), loja._rng)
	if o.is_empty():
		var quis := Fregues.faltou(f, loja._rng)
		if quis != "" and not _faltou_algo:
			_faltou_algo = true
			Mercadoria.registrar_falta(quis)
			falar(Dados.t("vfala_nao_achei", {"produto": Mercadoria.nome_tipo(quis).to_lower()}), 3.0, "surpreso")
		_acabou_a_lista()
		return
	op = o
	tam = Fregues.tamanho(f, op["p"])
	var m: Expositor = loja.movel_da_entrada(op["e"])
	if m == null:
		proximo()
		return
	estado = "olhando"
	_olha = m.global_position
	_t = loja._rng.randf_range(OLHAR[0], OLHAR[1])
	ir_para(loja.ponto_livre_perto(m.ponto_da_vaga(op["i"])))


func _acabou_a_lista() -> void:
	if not sacola.is_empty():
		estado = "fila_caixa"
		paciencia = maxf(paciencia, paciencia_max * 0.8)
		loja.entrar_na_fila(self)
		return
	Jogo.registrar_perda()
	sair("" if _tempo_fala > 0.0 else "vfala_nada")


## Terminou de olhar: leva da prateleira ou chama alguém.
func _viu() -> void:
	if not Mercadoria.a_venda(op["e"], Mercadoria.vagas(op["e"])[op["i"]]) or str(Mercadoria.vagas(op["e"])[op["i"]].get("p", "")) != op["p"]:
		proximo()  # alguém levou o último enquanto ele olhava
		return
	var onde := Mercadoria.onde_tem(op, tam)
	if onde == "vaga" and not bool(f["ajuda"]):
		receber(0.0)
		return
	if onde == "vaga":
		f["ajuda"] = false  # uma ajuda resolve; o resto ele acha sozinho
	estado = "chamando"
	paciencia = paciencia_max
	falar(pergunta(), 4.0)


## O que ele diz quando chama.
func pergunta() -> String:
	var a := {"produto": Mercadoria.nome(op["p"]), "tipo": Mercadoria.nome_tipo(op["p"]).to_lower(), "tam": tam}
	if tam != "U" and not _sabe_o_pe():
		return Dados.t("vfala_nao_sei_numero", a)
	return Dados.t("vfala_tem_numero" if tam != "U" else "vfala_me_ajuda", a)


## Um em cada tantos não sabe o número que calça: é medir o pé.
func _sabe_o_pe() -> bool:
	return mediu or str(Mercadoria.tipo(op["p"]).get("prova", "")) != "banco" or numero % 4 != 0


# --- Atendimento ----------------------------------------------------------------------------------

## Alguém ficou de buscar o produto no estoque. `nova`: indicou outro no lugar.
func esperar_busca(quem: String, p_ajuda: float) -> void:
	responsavel = quem
	ajudou_jogador = ajudou_jogador or quem == "jogador"
	ajuda = maxf(ajuda, p_ajuda)
	estado = "buscando"
	devolver_coracoes(2.0)


## O vendedor sugeriu outro produto: aceita se for do gosto dele.
func trocar_por(nova: Dictionary) -> void:
	op = nova
	tam = Fregues.tamanho(f, op["p"])


## Recebeu na mão (da prateleira ou de quem foi buscar) e vai experimentar.
func receber(p_ajuda: float, ja_na_mao := false) -> void:
	ajuda = maxf(ajuda, p_ajuda)
	var k := Mercadoria.chave(op["p"], op["c"], tam)
	if not ja_na_mao:
		if not Mercadoria.pegar(op, tam):
			acabou()
			return
		Mercadoria.segurar(k)
	na_mao = k
	responsavel = ""
	reservado = false
	estado = "provando"
	_t = 0.6
	Visuais.tocar_em("pegar", global_position + Vector3.UP, -6.0)
	var prova := str(Mercadoria.tipo(op["p"]).get("prova", ""))
	_teste = loja.zona_de_teste(op["p"], self)
	if _teste != null:
		ajuda = minf(ajuda + 0.25, 1.0)
		_olha = _teste.global_position
		_t = PROVAR
		ir_para(loja.ponto_livre_perto(_teste.to_global(Vector3(0, 0, _teste.tamanho.z / 2.0 + 0.6))))
		falar(Dados.t("vfala_testar"), 2.5, "feliz")
	elif prova != "" and loja._rng.randf() < 0.7:
		_lugar = loja.reservar_prova(prova, self)
		if _lugar != null:
			_t = PROVAR
			_olha = _lugar.global_position
			ir_para(loja.ponto_livre_perto(loja.ponto_da_prova(_lugar, self)))
		elif prova == "banco":
			ajuda -= 0.15  # calçar em pé, equilibrando: não convence


func _decidir() -> void:
	var id := str(op["p"])
	Mercadoria.hoje()["provas"] = int(Mercadoria.hoje()["provas"]) + int(_lugar != null or _teste != null)
	var leva: bool = decidido or loja._rng.randf() < Fregues.chance(f, id, clampf(ajuda, -0.3, 1.0))
	_notas.append(clampf(3.2 + 1.7 * ajuda, 2.0, 5.0))
	if leva:
		sacola.append({"p": id, "k": na_mao, "preco": Mercadoria.preco(id)})
		Fregues.levou(f, id)
		falar(Dados.t("vfala_levo_%d" % (1 + loja._rng.randi() % 3)), 2.0, "feliz")
		_mostrar_sacola()
	else:
		Mercadoria.soltar(na_mao)
		f["levou"].append(str(Mercadoria.produto(id)["tipo"]))  # desse já desistiu
		falar(Dados.t("vfala_nao_levo_%d" % (1 + loja._rng.randi() % 3)), 2.0)
	na_mao = ""
	_teste = null
	resolvido += 1
	proximo()


## Foram buscar e não tinha.
func acabou() -> void:
	if op.is_empty():
		return
	Mercadoria.registrar_falta(op["p"])
	_faltou_algo = true
	_notas.append(2.0)
	falar(Dados.t("vfala_sem_numero"), 2.5, "surpreso")
	f["levou"].append(str(Mercadoria.produto(op["p"])["tipo"]))
	proximo()


## Cansou de esperar vendedor: larga esse produto.
func _cansou() -> void:
	match estado:
		"chamando", "buscando":
			if reservado and estado == "chamando":
				return  # já estão atendendo
			_notas.append(1.0)
			Eventos.avisar(Dados.t("vj_aviso_sem_vendedor"), "ruim")
			responsavel = ""
			f["ajuda"] = false
			f["levou"].append(str(Mercadoria.produto(op["p"])["tipo"]))
			paciencia = paciencia_max * 0.7
			Cara.zangar(_corpo, false)
			falar(Dados.t("vfala_ninguem_atende"), 2.5, "bravo")
			resolvido += 1
			proximo()
		"fila_caixa", "caixa":
			Eventos.avisar(Dados.t("vj_aviso_largou_fila"), "ruim")
			devolver_tudo()
			Jogo.registrar_perda()
			sair("vfala_fila")


# --- Caixa ----------------------------------------------------------------------------------------

func total() -> float:
	var v := 0.0
	for s: Dictionary in sacola:
		v += float(s["preco"])
	return v


## Passou no caixa e pagou. `capricho`: 0 a 1, quem cobrou foi simpático e ligeiro.
func pagar(capricho := 0.5) -> void:
	for s: Dictionary in sacola:
		Mercadoria.soltar(str(s["k"]), false)
		Mercadoria.registrar_venda(str(s["p"]), float(s["preco"]))
		Missoes.contar("vender", {"id": str(s["p"]), "setor": str(Mercadoria.produto(str(s["p"])).get("setor", ""))})
	var valor := total()
	valor += Servicos.vender_usado(loja._rng)
	loja.guardar_dinheiro(valor, 0.0)
	var espera := nota_espera()
	var soma := 0.0
	for n in _notas:
		soma += float(n)
	var nota := clampf((soma / maxf(_notas.size(), 1.0)) * 0.7 + 1.0 * espera + 0.5 * capricho - (0.5 if _faltou_algo else 0.0) \
		+ 0.12 * (loja.charme_estrelas() - 2.0) + Ambiente.bonus(loja), 0.5, 5.0)
	Jogo.registrar_atendimento(nota, ajudou_jogador)
	if ajudou_jogador:
		Progressao.ganhar("venda_ajudada")
		Progressao.ganhar("venda_item", sacola.size())
	Jogo.contar("atendidos")
	Jogo.contar("vendas_varejo", sacola.size())
	Progressao.contar("vendidos", sacola.size())
	Mercadoria.hoje()["clientes"] = int(Mercadoria.hoje()["clientes"]) + 1
	(Jogo.registro.get("clientes", []) as Array).append({"nome": "#%d %s" % [numero, nome_perfil()], "nota": snappedf(nota, 0.1), "gorjeta": 0.0,
		"texto": Dados.t("vj_itens" if sacola.size() != 1 else "vj_item", {"n": sacola.size(), "v": Dados.reais(valor)})})
	Cara.zangar(_corpo, false)
	if nota >= 4.0:
		Efeitos.coracoes(loja, global_position + Vector3.UP * 2.1)
	falar(Dados.t("vfala_obrigado_%d" % (1 + loja._rng.randi() % 3)), 2.5, "feliz" if nota >= 4.0 else "")
	sacola = sacola.duplicate()
	loja.sair_da_fila(self)
	sair()


## Vai embora sem pagar (ou a loja fechou por cima dele): tudo volta pro estoque.
func devolver_tudo() -> void:
	for s: Dictionary in sacola:
		Mercadoria.soltar(str(s["k"]))
	sacola.clear()
	if na_mao != "":
		Mercadoria.soltar(na_mao)
		na_mao = ""
	if _sacola_mao != null:
		_sacola_mao.queue_free()
		_sacola_mao = null


func sair(chave_fala := "") -> void:
	_soltar_lugar()
	loja.sair_da_fila(self)
	reservado = false
	if chave_fala != "":
		falar(Dados.t(chave_fala), 3.0, "bravo" if chave_fala == "vfala_fila" else "")
	super("")


func _soltar_lugar() -> void:
	if is_instance_valid(_lugar):
		loja.soltar_prova(_lugar, self)
	_lugar = null


func _mostrar_sacola() -> void:
	if _sacola_mao != null:
		return
	var p := Mercadoria.cor(str(sacola[0]["p"]), 0)
	_sacola_mao = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = ModeloMercadoria.malha_tipo("sacola", Negocio.atual().cor(), Color.WHITE)
	_sacola_mao.add_child(mi)
	_sacola_mao.position = Vector3(0.3, 0.28, -0.1)
	_sacola_mao.set_meta("cor", p[0])
	_corpo.add_child(_sacola_mao)
	_sacola_mao.scale = Vector3.ONE / maxf((_corpo.get_meta("persp_base", _corpo.scale) as Vector3).x, 0.01)


# --- O jeito dele ---------------------------------------------------------------------------------

func _angulo_parado() -> float:
	var alvo := _olha
	if estado in ["fila_caixa", "caixa"] and is_instance_valid(caixa_dele):
		alvo = caixa_dele.global_position
	elif estado in ["chamando", "atendido"] and reservado and is_instance_valid(loja.quem_atende(self)):
		alvo = loja.quem_atende(self).global_position
	if not alvo.is_finite():
		return rotation.y
	var d := alvo - global_position
	return atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.05 else rotation.y


func _atualizar_paciencia(delta: float) -> void:
	if not estado in ["chamando", "buscando", "fila_caixa", "caixa"]:
		return
	var ritmo := 1.0 + 0.08 * int(loja.quantidade_sujeira())
	if estado == "fila_caixa":
		ritmo *= 0.45
	elif estado == "buscando":
		ritmo *= 0.55
	if loja.tela_pausa_o_cliente(self):
		ritmo = 0.0
	paciencia -= delta * ritmo
	if paciencia < 0.0 and not Cara.esta_zangado(_corpo):
		Cara.zangar(_corpo, true)
		resmungar("bravo")
	if paciencia <= -queda:
		_cansou()


func _atualizar_textos(delta: float) -> void:
	_tempo_fala = maxf(_tempo_fala - delta, 0.0)
	if _tempo_fala > 0.0:
		_balao.text = _fala_temporaria
	else:
		match estado:
			"chamando": _balao.text = "👋 " + Mercadoria.nome_tipo(op["p"]) + (" · " + (tam if _sabe_o_pe() else "?") if tam != "U" else "")
			"buscando": _balao.text = "… %s %s" % [Mercadoria.nome(op["p"]), Mercadoria.texto_tam(tam)]
			"caixa": _balao.text = Dados.t("vj_itens" if sacola.size() != 1 else "vj_item", {"n": sacola.size(), "v": Dados.reais(total())})
			_: _balao.text = ""
	_anel.visible = estado in ["chamando", "buscando", "fila_caixa", "caixa"]
	if _anel.visible:
		_anel.mostrar(coracoes, paciencia / maxf(paciencia_max, 0.01), paciencia < 0.0, nota_espera())


func acao(j: Jogador) -> String:
	if absf(j.global_position.y - global_position.y) > 1.6:
		return ""
	match estado:
		"chamando":
			if not reservado and j.mao_vazia():
				return Dados.t("vj_acao_atender")
		"buscando":
			if responsavel == "jogador" and j.segura("mercadoria") and int(j.segurando.get("numero", 0)) == numero:
				return Dados.t("vj_acao_entregar", {"produto": Mercadoria.nome(op["p"])})
		"caixa":
			if chegou() and not reservado and j.mao_vazia():
				return Dados.t("vj_acao_cobrar", {"n": sacola.size()})
	return ""


func interagir(j: Jogador) -> void:
	if acao(j) == "":
		return
	match estado:
		"chamando":
			var t := TelaAtendimentoVarejo.new()
			t.loja = loja
			t.cliente = self
			reservado = true
			loja.abrir_tela(t)
		"buscando":
			j.esvaziar_mao()
			receber(ajuda, true)
		"caixa":
			var t := TelaCaixaVarejo.new()
			t.loja = loja
			t.cliente = self
			reservado = true
			loja.abrir_tela(t)
