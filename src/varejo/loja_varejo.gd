class_name LojaVarejo
extends Loja
## Loja de prateleira jogável (artigos esportivos hoje; outro ramo entra com outros dados). A casca é a mesma da Loja:
## paredes, obra, dia, limpeza, câmera, computador, equipe. O que muda é o trabalho: mercadoria exposta, freguês que
## circula e pede número, provador, estoque atrás e fila no caixa.

const PASSO_FILA := 0.95

var _provas: Dictionary = {}  # peça de prova -> [ClienteVarejo...]
var _filas: Dictionary = {}  # caixa -> [ClienteVarejo...]
var _organiza := 0.0
var _t_caminho := 0.0


func _ready() -> void:
	Mercadoria.recolher()
	(Negocio.atual() as NegocioVarejo).preparar_unidade()
	Campeonato.atualizar()
	if Jogo.ramo == "salao":
		Eventos.servico_feito.connect(func(id: String, nota: String): CabeloNovo.ao_terminar(id, nota, self, Servicos.pedido))
	super()


func _depois_de_montar() -> void:
	jogador.global_position = _atras_do_balcao()
	jogador.rotation.y = atan2(-frente_balcao.x, -frente_balcao.z)


func _atras_do_balcao() -> Vector3:
	return ponto_livre_perto(ponto_pedido - frente_balcao * 2.0) + Vector3(0, 0.05, 0)


## Aqui não tem cozinha pra medir.
func avaliar_fluxo(_avisar: bool) -> void:
	fluxo = {"nota": 3.0, "mult": 1.0, "pior": [], "ligacoes": []}


func novo_funcionario(_cargo: String) -> Funcionario:
	return EquipeVarejo.new()


func _nova_peca(script: String) -> ObjetoLoja:
	match script:
		"expositor": return Expositor.new()
		"estante_estoque": return EstanteEstoque.new()
		"caixa_expresso": return CaixaExpresso.new()
		"medidor_pe": return MedidorPe.new()
		"placa_setor": return PlacaSetor.new()
		"placar": return PlacarLoja.new()
		"letreiro": return LetreiroLoja.new()
		"bancada_servico": return BancadaServico.new()
	return super(script)


# --- O dia ----------------------------------------------------------------------------------------

func intervalo_clientes() -> float:
	return Ritmo.esticar() * Ritmo.calma() * Mercadoria.num("ritmo", 11.0) * pow(1.35 - 0.14 * Jogo.reputacao, 1.0) / (Fregues.movimento() * Imperio.atracao(Imperio.atual()))


func max_clientes() -> int:
	return clampi(roundi(retangulo_lote().get_area() / 14.0), 7, int(Mercadoria.num("max_clientes", 12)))


func texto_do_dia() -> String:
	return ""


func _bigode_visita(_vem: bool) -> void:
	pass


func _montar_rival() -> void:
	pass


## Na loja de prateleira só o movimento muda de hora em hora: crítico, fiscal e festival são da cozinha.
func _eventos_do_dia() -> void:
	if DiaEspecial.eh_rush(fracao_do_dia()) and not _rush_avisou:
		_rush_avisou = true
		Eventos.avisar(Dados.t("aviso_rush"), "bom")


func _preparar_dia() -> void:
	for c in clientes:
		if is_instance_valid(c):
			(c as ClienteVarejo).devolver_tudo()
	_provas.clear()
	_filas.clear()
	if Campeonato.atualizar():
		_noticia_do_campeonato()
	super()
	EventosRamo.avisar()
	Encontro.de_manha(self)
	if AgendaSalao.existe():
		AgendaSalao.avisar()
	for cx: Dictionary in Fornecedores.chegar():  # o pedido de hoje vem no caminhão
		entregas.a_caminho.append({"id": Entregas.PREFIXO_MERC + str(cx["id"]), "t": 3.0})


func _noticia_do_campeonato() -> void:
	var e := Campeonato.estado()
	var lider := str(Campeonato.classificacao()[0])
	if int(e.get("festa", 0)) == Campeonato.FESTA and str(e.get("campeao", "")) != "":
		Eventos.avisar(Dados.t("liga_campeao", {"time": Campeonato.time(str(e["campeao"])).get("nome", "")}), "bom")
	elif Jogo.ramo == Campeonato.RAMO:
		Eventos.avisar(Dados.t("liga_rodada", {"n": int(e["rodada"]), "time": Campeonato.time(lider).get("nome", "")}))


func _terminar_dia() -> void:
	if modo_obra != null:
		modo_obra.fechar()
	AgendaSalao.fechar_dia()
	if EncontroVivo.atual(self) != null:
		EncontroVivo.atual(self).fechar_dia()
	Encontro.fechar_dia()
	# gerente ou supervisor em casa: o salão amanhece arrumado
	if tem_funcao("repositor") or tem_funcao("gerente"):
		Mercadoria.organizar(true)
	super()


func proximo_dia(balanco: Dictionary) -> void:
	var g := Imperio.gerente_em(Jogo.funcionarios)
	if not g.is_empty():
		var ordens: Dictionary = Imperio.ORDENS.duplicate()
		ordens.merge(Imperio.unidade(Imperio.atual()).get("ordens", {}), true)
		if bool(ordens.get("repor", true)):
			var r := {"compras": 0.0, "fatos": []}
			(Negocio.atual() as NegocioVarejo).comprar_sozinho(ordens, r, Carreira.atributo(g, "administracao"), _rng)
			for fato: Dictionary in r["fatos"]:
				Eventos.avisar(Dados.t(str(fato["chave"]), fato.get("args", {})), str(fato.get("tom", "")).replace("info", ""))
	Mercadoria.virar_dia()
	super(balanco)


func guardar_soltos() -> void:
	super()
	for c in clientes:
		if is_instance_valid(c):
			(c as ClienteVarejo).devolver_tudo()
	Mercadoria.recolher()


func _process(delta: float) -> void:
	_t_caminho += delta
	if _t_caminho > 1.0:
		_t_caminho = 0.0
		Caminho.conferir(self)
	super(delta)
	_organiza -= delta
	if _organiza <= 0.0:
		_organiza = 0.5
		_puxar_filas()
		if AgendaSalao.existe():
			_hora_marcada()


# --- Fregueses ------------------------------------------------------------------------------------

var proximo_servico := ""  # o próximo a entrar traz este serviço (Laboratorio)
var proximo_perfil := ""  # o próximo a entrar tem este perfil (Laboratorio)


## A bancada de serviço da loja, ou a estação que faz `servico` (null = ainda não comprou). Com duas iguais, a de fila menor.
func bancada_servico(servico := "") -> BancadaServico:
	var quer := Servicos.estacao_de(servico) if servico != "" else ""
	var melhor: BancadaServico = null
	var fila := 99
	for b in bancadas():
		if quer != "" and b.estacao() != quer:
			continue
		var f := clientes.filter(func(c): return is_instance_valid(c) and c is ClienteServico and c.bancada == b).size()
		if b.estacao() == "bancada_servico" and quer == "":
			return b
		if f < fila:
			fila = f
			melhor = b
	return melhor


func bancadas() -> Array[BancadaServico]:
	var r: Array[BancadaServico] = []
	for o in pecas:
		if is_instance_valid(o) and o is BancadaServico and not o.is_queued_for_deletion():
			r.append(o)
	return r


## Quantos de cada 100 fregueses vêm por serviço: cada estação a mais chama mais gente (o salão vive disso: chance_servico do ramo).
func chance_servico() -> float:
	var base := float(Negocio.atual().dados.get("chance_servico", 0.2))
	var festa := 0.10 if Servicos.estacoes().has(EventosRamo.hoje().get("estacao", "")) else 0.0
	return minf(base + 0.035 * maxi(Servicos.estacoes().size() - 1, 0), maxf(base, 0.42)) + festa


## De vez em quando quem entra vem pela bancada: um conserto, um ajuste, um usado pra vender.
func _sorteia_servico() -> String:
	var b := bancada_servico()
	if b == null or (is_instance_valid(tutorial) and tutorial is TutorialVarejo and (tutorial as TutorialVarejo).segura_servico()):
		return ""
	if proximo_servico != "":
		var p := proximo_servico
		proximo_servico = ""
		return p
	if _rng.randf() > chance_servico() or clientes.filter(func(c): return is_instance_valid(c) and c is ClienteServico).size() >= 1 + bancadas().size():
		return ""
	var ids := Servicos.lista("cliente") + Servicos.lista("usado")
	var do_dia := ids.filter(func(i): return EventosRamo.paga(i) > 1.0)
	if not do_dia.is_empty() and _rng.randf() < 0.6:
		ids = do_dia
	return str(ids[_rng.randi() % ids.size()]) if not ids.is_empty() else ""


## Salão: quem marcou horário entra na hora, por cima do sorteio de sempre.
func _hora_marcada() -> void:
	if Jogo.fase != "aberta" or (is_instance_valid(tutorial) and tutorial is TutorialVarejo and (tutorial as TutorialVarejo).segura_servico()):
		return
	var a := AgendaSalao.passar(hora_atual())
	if a.is_empty():
		return
	proximo_servico = str(a["servico"])
	_novo_cliente()
	(clientes[-1] as ClienteServico).marcado = a


func _novo_cliente() -> void:
	_numero_cliente += 1
	var sv := _sorteia_servico()
	var c := ClienteVarejo.new() if sv == "" else ClienteServico.new()
	c.name = "Cliente%d" % _numero_cliente
	add_child(c)
	var p := Pedido.new()
	if PedidoEstilo.eh(sv):
		(c as ClienteServico).so_modelos = PedidoEstilo.modelos(sv, _rng)
	c.preparar(self, _numero_cliente, "apressado" if _rng.randf() < 0.2 else ("exigente" if _rng.randf() < 0.2 else "normal"), p, _rng)
	c.global_position = nascer + Vector3(_rng.randf_range(-2, 2), 0, 0)
	if vida != null:
		vida.fregueses.trazer(c)
	clientes.append(c)
	var f := Fregues.sortear(_rng)
	if proximo_perfil != "":
		f = Fregues.sortear(_rng, proximo_perfil)
		proximo_perfil = ""
	if sv != "":
		(c as ClienteServico).trazer(sv, bancada_servico(sv), f)
	else:
		c.comecar(f)
	c.paciencia_max *= Charme.mult_paciencia(charme_estrelas()) * Ambiente.mult_paciencia(self) * Ritmo.mult_paciencia()
	c.paciencia = c.paciencia_max


## Quem já estava na loja: cada um na frente do que veio ver.
func _encher(n: int) -> void:
	await get_tree().physics_frame
	if not is_inside_tree() or Jogo.fase != "aberta":
		return
	sem_rua = true
	var faltam := mini(n, max_clientes())
	for k in faltam * 2:
		if faltam <= 0:
			break
		_novo_cliente()
		var c: ClienteVarejo = clientes[-1]
		c.proximo()
		if c.estado == "saindo":  # não tinha nada pra ele: quem já estava na loja é quem achou o que ver
			cliente_saiu(c)
			c.queue_free()
			continue
		c.ja_estava(_rng)
		faltam -= 1
	sem_rua = false


## Quem está com a sacola ou esperando ajuda fica com a equipe; a mercadoria volta pro lugar em guardar_soltos.
func passar_pra_equipe() -> Dictionary:
	if Jogo.fase != "aberta":
		return {"sujeira": sujeiras.size()}
	recolher_dinheiro_restante()
	return {"pendentes": clientes.filter(func(c): return is_instance_valid(c) and c.estado != "saindo").size(), "sujeira": sujeiras.size()}


## Aqui o freguês já desiste sozinho quando cansa (ClienteVarejo._cansou).
func _desiste_no_fim(_c: Cliente) -> void:
	pass


func _mandar_embora(c: Cliente) -> void:
	(c as ClienteVarejo).devolver_tudo()
	Jogo.registrar_perda()
	c.sair("vfala_nada")


func cliente_saiu(c: Cliente) -> void:
	sair_da_fila(c as ClienteVarejo)
	super(c)


## Quem está de mão levantada e ninguém foi ver, o mais impaciente primeiro.
func chamando(perto := Vector3.INF) -> ClienteVarejo:
	var melhor: ClienteVarejo = null
	var nota := INF
	for c: ClienteVarejo in clientes:
		if not is_instance_valid(c) or c.estado != "chamando" or c.reservado:
			continue
		var n: float = c.paciencia + (c.global_position.distance_to(perto) * 2.5 if perto.is_finite() else 0.0)
		if n < nota:
			nota = n
			melhor = c
	return melhor


## Outro produto parecido que tenha o número do freguês: o que mais combina com ele. {} se não tem.
static func alternativa(c: ClienteVarejo) -> Dictionary:
	var lista := alternativas(c, 1)
	return lista[0] if not lista.is_empty() else {}


## Até `quantas` opções do mesmo uso (setor e categoria) com o número dele, da que mais combina pra que menos.
static func alternativas(c: ClienteVarejo, quantas: int) -> Array:
	var de := Mercadoria.produto(c.op["p"])
	var cat := str(Mercadoria.tipo(c.op["p"]).get("categoria", ""))
	var r: Array = []
	var vistos := {c.op["p"]: true}
	for op: Dictionary in Mercadoria.opcoes():
		var id := str(op["p"])
		if vistos.has(id) or str(Mercadoria.tipo(id).get("categoria", "")) != cat or str(Mercadoria.produto(id)["setor"]) != str(de["setor"]):
			continue
		if not Mercadoria.tem_tamanho(op, Fregues.tamanho(c.f, id)):
			continue
		vistos[id] = true
		r.append([Fregues.interesse(c.f, id), op])
	r.sort_custom(func(a, b): return a[0] > b[0])
	return r.slice(0, quantas).map(func(x): return x[1])


func quantos_chamando() -> int:
	return clientes.filter(func(c): return is_instance_valid(c) and c.estado == "chamando" and not c.reservado).size()


## O freguês pra quem o jogador ficou de buscar o produto.
func busca_do_jogador() -> ClienteVarejo:
	for c: ClienteVarejo in clientes:
		if is_instance_valid(c) and c.estado == "buscando" and c.responsavel == "jogador" and c.na_mao == "":
			return c
	return null


## O jogador largou o que foi buscar: volta pro estoque, e o freguês continua esperando.
func largar_busca(j: Jogador) -> void:
	Mercadoria.soltar(str(j.esvaziar_mao().get("chave", "")))
	Visuais.tocar("repor", -6.0)


func quem_atende(c: ClienteVarejo) -> Node3D:
	for x in funcionarios_nos:
		if is_instance_valid(x) and x.cliente == c:
			return x
	return jogador


## Com a tela de atendimento aberta o freguês está sendo ouvido: não perde a paciência.
func tela_pausa_o_cliente(c: ClienteVarejo) -> bool:
	return tem_tela_aberta() and _tela_aberta.get("cliente") == c


# --- Móveis de vender -----------------------------------------------------------------------------

func moveis_de_expor() -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and o is Expositor)


func movel_da_entrada(e: Dictionary) -> Expositor:
	for o in pecas:
		if is_instance_valid(o) and o is Expositor and not o.is_queued_for_deletion() and is_same(o.get_meta("dados", null), e):
			return o
	return null


func estantes() -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and o is EstanteEstoque)


func estante_perto(p: Vector3) -> EstanteEstoque:
	var melhor: EstanteEstoque = null
	for o: EstanteEstoque in estantes():
		if melhor == null or o.global_position.distance_to(p) < melhor.global_position.distance_to(p):
			melhor = o
	return melhor


## Quantas unidades do estoque caberiam agora no salão.
func falta_expor() -> int:
	var n := 0
	for m: Expositor in moveis_de_expor():
		n += m.falta()
	return n


func com_papel(papel: String) -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and str(Dados.peca(o.id_peca).get("papel", "")) == papel)


# --- Provar e testar ------------------------------------------------------------------------------

## Banco (calçado) ou provador (roupa) com lugar vago, o mais perto. null = todos ocupados.
func reservar_prova(tipo: String, c: ClienteVarejo) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	for o: ObjetoLoja in com_papel("prova" if tipo == "banco" else "provador"):
		if _na_prova(o).size() >= (2 if tipo == "banco" else 1):
			continue
		if melhor == null or o.global_position.distance_to(c.global_position) < melhor.global_position.distance_to(c.global_position):
			melhor = o
	if melhor != null:
		_na_prova(melhor).append(c)
	return melhor


func _na_prova(o: ObjetoLoja) -> Array:
	var l: Array = _provas.get(o, [])
	l = l.filter(func(c): return is_instance_valid(c))
	_provas[o] = l
	return l


func soltar_prova(o: ObjetoLoja, c: ClienteVarejo) -> void:
	_na_prova(o).erase(c)


func ponto_da_prova(o: ObjetoLoja, c: ClienteVarejo) -> Vector3:
	if str(Dados.peca(o.id_peca).get("papel", "")) == "provador":
		return ponto_da_peca(o, "ponto_uso")
	return o.to_global(Vector3(-0.3 if _na_prova(o).find(c) == 0 else 0.3, 0, o.tamanho.z / 2.0 + 0.4))


## Mini gol, esteira, fliperama ou mesa gamer pro setor do produto, sem ninguém usando.
func zona_de_teste(id: String, c: ClienteVarejo) -> ObjetoLoja:
	var p := Mercadoria.produto(id)
	if not str(Mercadoria.tipo(id).get("onde", "")) in ["calcado", "bola", "tela", "console", "jogo"]:
		return null
	for o in pecas:
		if is_instance_valid(o) and (Dados.peca(o.id_peca).get("testa", []) as Array).has(str(p.get("setor", ""))) \
				and not clientes.any(func(x): return is_instance_valid(x) and x != c and x._teste == o):
			return o
	return null


# --- Caixa ----------------------------------------------------------------------------------------

func caixas_abertos() -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and o is CaixaRegistradora)


func fila_de(cx: CaixaRegistradora) -> Array:
	var l: Array = _filas.get(cx, [])
	l = l.filter(func(c): return is_instance_valid(c) and c.estado in ["fila_caixa", "caixa"])
	_filas[cx] = l
	return l


## Vai pra fila que deve andar mais depressa: menos gente e alguém cobrando.
func entrar_na_fila(c: ClienteVarejo) -> void:
	var melhor: CaixaRegistradora = null
	var nota := INF
	for cx: CaixaRegistradora in caixas_abertos():
		if cx is CaixaExpresso and c.sacola.size() > CaixaExpresso.MAXIMO:
			continue
		var n := fila_de(cx).size() * 1.0 + (0.0 if operador_de(cx) != null or cx is CaixaExpresso else 1.6)
		if n < nota:
			nota = n
			melhor = cx
	c.caixa_dele = melhor
	if melhor == null:
		return
	if not fila_de(melhor).has(c):
		_filas[melhor].append(c)
	_puxar_filas()


func sair_da_fila(c: ClienteVarejo) -> void:
	for cx in _filas:
		(_filas[cx] as Array).erase(c)


func tamanho_da_fila() -> int:
	var n := 0
	for cx: CaixaRegistradora in caixas_abertos():
		n += fila_de(cx).size()
	return n


## Anda com as filas: o primeiro encosta no caixa, os outros atrás, onde tem chão livre.
func _puxar_filas() -> void:
	for cx: CaixaRegistradora in caixas_abertos():
		var fila := fila_de(cx)
		var frente := cx.global_basis.z.normalized()
		var p := ponto_da_peca(cx, "ponto_cliente")
		p.y = chao_em(cx.global_position - Vector3(0, 0.5, 0)) if cx.global_position.y > 2.5 else 0.0
		for i in fila.size():
			var c: ClienteVarejo = fila[i]
			c.estado = "caixa" if i == 0 else "fila_caixa"
			var alvo := p if i == 0 else _lugar_na_fila(p, frente, i)
			if c._rota.is_empty() and c.global_position.distance_to(alvo) < 0.35:
				continue
			c.ir_para(alvo)


func _lugar_na_fila(p: Vector3, frente: Vector3, i: int) -> Vector3:
	var reto := p + frente * PASSO_FILA * i
	if nav_de(p).livre(reto) and nav_de(p).visivel(p, reto):
		return reto
	for lado in [1.0, -1.0]:  # não cabe reto: a fila dobra
		var q: Vector3 = p + frente * PASSO_FILA * 0.6 + frente.cross(Vector3.UP) * lado * PASSO_FILA * i
		if nav_de(p).livre(q):
			return q
	return ponto_livre_perto(reto)


func _atualizar_filas() -> void:
	_puxar_filas()


## Quem está cobrando neste caixa agora.
func operador_de(cx: CaixaRegistradora) -> EquipeVarejo:
	for x in funcionarios_nos:
		if is_instance_valid(x) and x is EquipeVarejo and x.meu_caixa == cx and not x.em_curso:  # o vigia não é da equipe de venda
			return x
	return null


## Quem está no balcão esperando pagar: a marca e o atendimento por cima do balcão são os mesmos do restaurante.
func cliente_aguardando_anotacao(_perto := Vector3.INF, _da_equipe := false) -> Cliente:
	for cx: CaixaRegistradora in caixas_abertos():
		if cx is CaixaExpresso:
			continue
		var fila := fila_de(cx)
		if not fila.is_empty() and fila[0].estado == "caixa" and fila[0].chegou() and not fila[0].reservado:
			return fila[0]
	return null


# --- Caixas de mercadoria na calçada ---------------------------------------------------------------

## Uma caixa de mercadoria na calçada que nenhum colega foi buscar.
func caixa_na_calcada(perto: Vector3) -> CaixaEntrega:
	var melhor: CaixaEntrega = null
	for cx in entregas.caixas:
		if not is_instance_valid(cx) or not Entregas.eh_mercadoria(cx.id) or (cx.has_meta("quem") and is_instance_valid(cx.get_meta("quem"))):
			continue
		if melhor == null or cx.global_position.distance_to(perto) < melhor.global_position.distance_to(perto):
			melhor = cx
	return melhor
