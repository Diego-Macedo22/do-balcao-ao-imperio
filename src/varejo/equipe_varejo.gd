class_name EquipeVarejo
extends Ajudante
## A equipe de uma loja de prateleira. Andar, treinar, cochilar e ganhar experiência é igual ao resto da empresa; o trabalho é outro:
## - vendedor: vai em quem chama, conversa, busca o número no estoque e entrega; especialista faz o mesmo, convence mais e prefere
##   calçado e produto bom;
## - caixa: cada um no seu caixa, passando as compras; supervisor cobre o caixa vazio, acalma a fila e ajuda no salão;
## - repositor: do estoque pro móvel mais vazio; estoquista: da calçada pra estante (sem caixa pra guardar, repõe);
## - zelador: o de sempre; gerente: circula, atende quem está quase desistindo e cobre o caixa no aperto.

const DISTANCIA := 0.85  # onde para na frente do freguês

var meu_caixa: CaixaRegistradora = null
var _k := ""  # chave do produto na mão
var _movel: Expositor = null
var _carga := 0
var _cx_id := ""  # caixa de fornecedor nos braços
var _passeio := 0.0
var _procura := 0.0  # sem serviço, olha em volta 3 vezes por segundo, não a cada quadro


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	super(p_loja, p_dados)
	if funcao() in ["supervisor", "gerente"]:
		_por_na_mao("esquerdo", "bloquinho_pedido")


func _process(delta: float) -> void:
	_passeio -= delta
	_procura -= delta
	super(delta)


func _rotina(andando: bool) -> void:
	if funcao() == "zelador":
		_zelar(andando)
		return
	if estado in ["livre", "cobrando"] and funcao() in ["caixa", "supervisor", "gerente"]:
		_cuidar_do_caixa(andando)
		if estado == "cobrando" or meu_caixa != null:
			return
	match estado:
		"livre":
			_rotulo.text = _titulo()
			if andando:
				return
			_procurar_trabalho()
		"indo_atender":
			if not _cliente_valido(["chamando"]):
				_largar_tudo()
			elif not andando and _tempo <= -6.0:
				_largar_tudo()
		"conversando":
			_rotulo.text = _titulo() + "\n" + Dados.t("vj_eq_conversando")
			if not _cliente_valido(["chamando"]):
				_largar_tudo()
			elif _tempo <= 0.0:
				_resolver()
		"indo_bancada":
			if not _cliente_valido(["esperando_servico"]) or (not andando and _tempo <= -8.0):
				_largar_tudo()
		"consertando":
			_rotulo.text = _titulo() + "\n🔧 " + (Servicos.nome((cliente as ClienteServico).servico) if is_instance_valid(cliente) else "")
			if not _cliente_valido(["esperando_servico"]):
				_largar_tudo()
			elif _tempo <= 0.0:
				_consertou()
		"indo_lavar":
			if not andando and _tempo <= -8.0:
				_largar_tudo()
		"esterilizando":
			_rotulo.text = _titulo() + "\n🧼 " + Servicos.nome(Higiene.SERVICO)
			if _tempo <= 0.0:
				Higiene.esterilizou("torto" if _erra(0.5) else "bom")
				Visuais.tocar_em("apito_pronto", global_position, -10.0)
				Carreira.fez(dados, "expor")
				estado = "livre"
		"indo_estoque", "procurando", "voltando":
			_rotulo.text = _titulo() + ("\n" + Mercadoria.nome(Mercadoria.abrir(_k)[0]) if _k != "" else "\n…")
			if not _cliente_valido(["buscando"]):
				_largar_tudo()
			elif estado == "procurando" and _tempo <= 0.0:
				_achar()
			elif not andando and _tempo <= -8.0:
				_largar_tudo()
		"indo_carregar", "levando_reposicao":
			_rotulo.text = _titulo() + ("\n📦 %d" % _carga if _carga > 0 else "")
			if not is_instance_valid(_movel) or (not andando and _tempo <= -8.0):
				_largar_tudo()
		"arrumando":
			if _tempo <= 0.0:
				_expor()
		"indo_calcada", "levando_caixa":
			_rotulo.text = _titulo() + ("\n📦" if _cx_id != "" else "")
			if not andando and _tempo <= -8.0:
				_largar_tudo()
		"guardando":
			if _tempo <= 0.0:
				Fornecedores.guardar(_cx_id)
				_cx_id = ""
				_mostrar_carga("")
				Carreira.fez(dados, "guardar")
				Visuais.tocar_em("repor", global_position, -6.0)
				estado = "livre"


func _aberta() -> bool:
	return Jogo.fase == "aberta" or Jogo.fase == "fechando"


func _procurar_trabalho() -> void:
	if _procura > 0.0:
		return
	_procura = _rng.randf_range(0.25, 0.4)
	var ok := false
	match funcao():
		"vendedor", "especialista":
			ok = _ir_atender() or (funcao() == "especialista" and _ir_consertar()) or (not _aberta() and _ir_repor_movel())
		"repositor":
			ok = _ir_repor_movel() or (not loja.tem_funcao("estoquista") and _ir_buscar_caixa())
		"estoquista":
			ok = _ir_buscar_caixa() or _ir_repor_movel()
		"supervisor":
			ok = (loja.quantos_chamando() > 1 and _ir_atender()) or _ir_consertar()
		"gerente":
			var c: ClienteVarejo = loja.chamando(global_position)
			ok = c != null and c.paciencia < c.paciencia_max * 0.5 and _ir_atender()
	if ok or (funcao() in ["especialista", "supervisor", "vendedor", "repositor"] and _ir_esterilizar()):
		return
	if _aberta() and funcao() in ["supervisor", "gerente"]:
		if _passeio <= 0.0:
			_passeio = _rng.randf_range(5.0, 9.0)
			_ir(loja.ponto_livre_perto(loja.nav.celulas_livres_em(loja.retangulo_lote().grow(-1.2)).pick_random()), Callable())
			if funcao() == "supervisor":
				Carreira.fez(dados, "coordenar")
	elif global_position.distance_to(posto()) > 0.35:
		_ir(posto(), Callable(), true)


# --- Vender ---------------------------------------------------------------------------------------

func _ir_atender() -> bool:
	var c: ClienteVarejo = _escolher_cliente()
	if c == null:
		return false
	cliente = c
	c.reservado = true
	estado = "indo_atender"
	_tempo = 0.0
	_ir(_na_frente(c), func():
		if _cliente_valido(["chamando"]):
			_olhar(cliente.global_position)
			estado = "conversando"
			_tempo = _tempo_varejo("tempo_conversa", 2.4, "comunicacao"))
	return true


## O especialista vai primeiro em quem quer calçado ou coisa boa; os outros, em quem está mais perto de desistir.
func _escolher_cliente() -> ClienteVarejo:
	if funcao() == "especialista":
		for c in loja.clientes:
			if is_instance_valid(c) and c.estado == "chamando" and not c.reservado \
					and (str(Mercadoria.tipo(c.op["p"]).get("categoria", "")) == "calcados" or int(Mercadoria.produto(c.op["p"]).get("qual", 1)) >= 3):
				return c
	return loja.chamando(global_position)


## Especialista e supervisor também cuidam da bancada, mas deixam uns segundos pro jogador pegar o serviço primeiro.
func _ir_consertar() -> bool:
	var b: BancadaServico = null
	var c: ClienteServico = null
	for x: BancadaServico in loja.bancadas():
		var e := x.esperando()
		if e != null and not e.quer_vender() and e.paciencia <= e.paciencia_max * 0.75 and (c == null or e.paciencia < c.paciencia):
			b = x
			c = e
	if c == null:
		return false
	cliente = c
	c.reservado = true
	estado = "indo_bancada"
	_tempo = 0.0
	_ir(loja.ponto_livre_perto(b.to_global(Vector3(0, 0, 0.85))), func():
		if _cliente_valido(["esperando_servico"]):
			_olhar(b.global_position)
			estado = "consertando"
			_tempo = 9.0 - Carreira.atributo(dados, "produto") / 25.0)
	return true


## Salão: sem freguês chamando e com mais kit usado do que limpo, alguém da equipe põe a autoclave pra rodar.
func _ir_esterilizar() -> bool:
	if not Higiene.tem() or Higiene.usados() < 2 or Higiene.usados() < Higiene.limpos() \
			or loja.funcionarios_nos.any(func(f): return f != self and is_instance_valid(f) and str(f.get("estado")) in ["indo_lavar", "esterilizando"]):
		return false
	for b: BancadaServico in loja.bancadas():
		if b.estacao() == Higiene.ESTACAO and not b.ocupada():
			estado = "indo_lavar"
			_tempo = 0.0
			_ir(loja.ponto_livre_perto(b.to_global(Vector3(0, 0, 0.85))), func():
				if not is_instance_valid(b):
					_largar_tudo()
					return
				_olhar(b.global_position)
				estado = "esterilizando"
				_tempo = 14.0 - Carreira.atributo(dados, "organizacao") / 20.0)
			return true
	return false


func _consertou() -> void:
	var c := cliente as ClienteServico
	var n := "bom" if _rng.randf() * 100.0 < 45.0 + Carreira.atributo(dados, "produto") * 0.5 else "torto"
	var paga := Servicos.valor(c.servico, n)
	Eventos.servico_feito.emit(c.servico, n)
	c.servico_pronto(n, paga)
	Carreira.fez(dados, "vender")
	_solta_cliente()


func _na_frente(c: Node3D) -> Vector3:
	var de: Vector3 = (global_position - c.global_position) * Vector3(1, 0, 1)
	return loja.ponto_livre_perto(c.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * DISTANCIA)


## Quanto a conversa dele ajuda a vender: conhecimento e jeito, mais o do especialista.
func _ajuda() -> float:
	var n := (Carreira.atributo(dados, "vendas") + Carreira.atributo(dados, "produto") + Carreira.atributo(dados, "atendimento")) / 300.0
	if funcao() in ["supervisor", "gerente"]:
		n = (Carreira.atributo(dados, "atendimento") + Carreira.atributo(dados, "comunicacao") + Carreira.atributo(dados, "lideranca")) / 300.0
	return clampf(0.3 + 0.7 * n + (0.12 if funcao() == "especialista" else 0.0) - (0.25 if _erra(0.6) else 0.0), 0.0, 1.0)


## Ouviu o freguês: pega da prateleira, vai buscar no estoque, ou sugere outro quando não tem o número.
func _resolver() -> void:
	var c := cliente as ClienteVarejo
	c.mediu = true
	var onde := Mercadoria.onde_tem(c.op, c.tam)
	if onde == "":
		var outro := _alternativa(c)
		if outro.is_empty():
			c.acabou()
			_solta_cliente()
			return
		Mercadoria.registrar_falta(c.op["p"])
		c.trocar_por(outro)
		onde = Mercadoria.onde_tem(c.op, c.tam)
	if onde == "vaga":
		c.receber(_ajuda())
		Carreira.fez(dados, "vender")
		_solta_cliente()
		return
	c.esperar_busca("equipe", _ajuda())
	_k = Mercadoria.chave(c.op["p"], c.op["c"], c.tam)
	estado = "indo_estoque"
	_tempo = 0.0
	var e: EstanteEstoque = loja.estante_perto(global_position)
	_ir(_ponto_de(e) if e != null else posto(), func():
		estado = "procurando"
		if e != null:
			_olhar(e.global_position)
		_tempo = _tempo_varejo("tempo_buscar", 1.8, "produto"))


## Outro produto do mesmo jeito que tenha o número dele: o melhor pro gosto do freguês.
func _alternativa(c: ClienteVarejo) -> Dictionary:
	return LojaVarejo.alternativa(c)


func _achar() -> void:
	if not Mercadoria.tirar(_k):
		(cliente as ClienteVarejo).acabou()
		_solta_cliente()
		return
	Mercadoria.segurar(_k)
	set_meta("levando", _k)
	_mostrar_carga("mercadoria")
	estado = "voltando"
	_tempo = 0.0
	_ir(_na_frente(cliente), func():
		if _cliente_valido(["buscando"]):
			_olhar(cliente.global_position)
			var c := cliente as ClienteVarejo
			remove_meta("levando")
			c.receber(c.ajuda, true)
			Carreira.fez(dados, "provar" if str(Mercadoria.tipo(c.op["p"]).get("prova", "")) != "" else "vender")
			_mostrar_carga("")
			_solta_cliente())


func _solta_cliente() -> void:
	if is_instance_valid(cliente):
		cliente.reservado = false
	cliente = null
	_k = ""
	estado = "livre"


# --- Caixa ----------------------------------------------------------------------------------------

## Assume um caixa livre com gente esperando (o operador, sempre; supervisor e gerente, só quando falta braço).
func _cuidar_do_caixa(andando: bool) -> void:
	if meu_caixa != null and (not is_instance_valid(meu_caixa) or meu_caixa.is_queued_for_deletion()):
		meu_caixa = null
		estado = "livre"
	if meu_caixa == null:
		for cx: CaixaRegistradora in loja.caixas_abertos():
			if cx is CaixaExpresso or loja.operador_de(cx) != null or not _pode_nesse_caixa(cx):
				continue
			if funcao() == "caixa" or loja.fila_de(cx).size() >= (1 if funcao() == "supervisor" else 2):
				meu_caixa = cx
				break
		if meu_caixa == null:
			return
	var fila: Array = loja.fila_de(meu_caixa)
	_rotulo.text = _titulo()
	if funcao() != "caixa" and fila.is_empty() and estado == "livre":
		meu_caixa = null  # cobriu: volta pro salão
		return
	if andando:
		return
	var lugar := _atras_do_caixa()
	if global_position.distance_to(lugar) > 0.45:
		_ir(lugar, Callable(), true)
		return
	var c: ClienteVarejo = fila[0] if not fila.is_empty() else null
	if estado == "livre":
		if c != null and c.estado == "caixa" and c.chegou() and not c.reservado:
			cliente = c
			c.reservado = true
			estado = "cobrando"
			_tempo = _tempo_varejo("tempo_cobrar", 1.4, "velocidade") * (0.6 + 0.6 * c.sacola.size())
			_olhar(c.global_position)
		return
	# cobrando
	_rotulo.text = _titulo() + "\n" + Dados.t("vj_eq_cobrando")
	if not _cliente_valido(["caixa"]):
		_solta_cliente()
	elif _tempo <= 0.0:
		Visuais.tocar_em("bip_caixa", meu_caixa.global_position, -8.0)
		var pago := cliente as ClienteVarejo
		_solta_cliente()
		pago.pagar(Carreira.atributo(dados, "atendimento") / 100.0)
		Carreira.fez(dados, "cobrar")


## Quem tem caixa fixo (Vagas & Cia) só abre o dele; os outros não tomam o de um colega que está na loja.
func _pode_nesse_caixa(cx: CaixaRegistradora) -> bool:
	var meu := Operacao.posto_de(dados, Jogo.layout)
	if not meu.is_empty():
		return is_same(cx.get_meta("dados", null), meu)
	return not loja.funcionarios_nos.any(func(f): return f != self and is_instance_valid(f) and not Carreira.fora(f.dados) \
		and is_same(cx.get_meta("dados", null), Operacao.posto_de(f.dados, Jogo.layout)) and cx.has_meta("dados"))


func _atras_do_caixa() -> Vector3:
	return _no_chao(loja.ponto_livre_perto(meu_caixa.global_position * Vector3(1, 0, 1) - meu_caixa.global_basis.z.normalized() * 0.85))


# --- Repor e guardar ------------------------------------------------------------------------------

## O móvel mais vazio que o estoque consegue encher e nenhum colega está arrumando.
func _ir_repor_movel() -> bool:
	if funcao() in ["repositor", "gerente"] and _passeio <= 0.0:
		_passeio = 12.0
		Mercadoria.organizar(false)  # vaga sem nada ganha um produto que está só no estoque
	var melhor: Expositor = null
	var nota := 2.0  # por menos de 3 peças não compensa a viagem
	for m: Expositor in loja.moveis_de_expor():
		if m.has_meta("repositor") and is_instance_valid(m.get_meta("repositor")) and m.get_meta("repositor") != self:
			continue
		var n := m.falta() * 1.0 - m.global_position.distance_to(global_position) * 0.1
		if n > nota:
			nota = n
			melhor = m
	var e: EstanteEstoque = loja.estante_perto(global_position)
	if melhor == null or e == null:
		return false
	_movel = melhor
	melhor.set_meta("repositor", self)
	estado = "indo_carregar"
	_tempo = 0.0
	_ir(_ponto_de(e), func():
		if not is_instance_valid(_movel):
			_largar_tudo()
			return
		_olhar(e.global_position)
		_carga = mini(_movel.falta(), 8 + int(Carreira.atributo(dados, "organizacao") / 6.0))
		_mostrar_carga("reposicao")
		estado = "levando_reposicao"
		_tempo = 0.0
		_ir(loja.ponto_livre_perto(_movel.ponto_da_vaga(0)), func():
			if is_instance_valid(_movel):
				_olhar(_movel.global_position)
			estado = "arrumando"
			_tempo = _tempo_varejo("tempo_repor", 1.5, "organizacao") * (0.5 + _carga / 8.0)))
	return true


func _expor() -> void:
	if is_instance_valid(_movel):
		var foi := _movel.encher(_carga)
		_movel.conferir_logo()
		_movel.remove_meta("repositor")
		dados["repostos"] = int(dados.get("repostos", 0)) + foi
		Visuais.tocar_em("cabide_arara" if _movel.id_peca in ["arara", "painel_camisas"] else "repor", global_position, -8.0)
		Carreira.fez(dados, "expor")
	_movel = null
	_carga = 0
	_mostrar_carga("")
	estado = "livre"


func _ir_buscar_caixa() -> bool:
	var cx: CaixaEntrega = loja.caixa_na_calcada(global_position)
	if cx == null or loja.estante_perto(global_position) == null:
		return false
	cx.set_meta("quem", self)
	estado = "indo_calcada"
	_tempo = 0.0
	_ir(loja.ponto_livre_perto(cx.global_position * Vector3(1, 0, 1)), func():
		if not is_instance_valid(cx) or not loja.entregas.caixas.has(cx):
			_largar_tudo()
			return
		_cx_id = cx.id.trim_prefix(Entregas.PREFIXO_MERC)
		loja.entregas.tirar_caixa(cx)
		_mostrar_carga("caixa")
		Visuais.tocar_em("pegar", global_position, -6.0)
		estado = "levando_caixa"
		_tempo = 0.0
		var e: EstanteEstoque = loja.estante_perto(global_position)
		_ir(_ponto_de(e), func():
			_olhar(e.global_position)
			estado = "guardando"
			_tempo = _tempo_varejo("tempo_guardar", 1.8, "organizacao")))
	return true


# --- Comum ----------------------------------------------------------------------------------------

func _tempo_varejo(chave: String, padrao: float, habilidade: String) -> float:
	return float(funcao_dados.get(chave, padrao)) * _mult_oficio(habilidade) * (1.7 if _erra() else 1.0)


func _parar_tudo() -> void:
	_ao_chegar = Callable()
	_largar_tudo()


func _largar_tudo() -> void:
	if is_instance_valid(cliente) and cliente is ClienteVarejo:
		var c := cliente as ClienteVarejo
		c.reservado = false
		if c.estado == "buscando" and c.responsavel == "equipe":
			c.estado = "chamando"  # outro vendedor atende
			c.responsavel = ""
		cliente = null
	if has_meta("levando"):
		Mercadoria.soltar(str(get_meta("levando")))
		remove_meta("levando")
	if is_instance_valid(_movel) and _movel.has_meta("repositor") and _movel.get_meta("repositor") == self:
		_movel.remove_meta("repositor")
	_movel = null
	_carga = 0
	_k = ""
	if _cx_id != "" and not Fornecedores.caixa(_cx_id).is_empty() and loja.is_inside_tree():
		loja.entregas.criar_caixa(Entregas.PREFIXO_MERC + _cx_id, global_position + Vector3(0, 0.6, 0.5), Vector3(0, 1, 0))
	_cx_id = ""
	meu_caixa = null
	super()
	_mostrar_carga("")


## O que leva nos braços: "mercadoria", "reposicao", "caixa" ou nada.
func _mostrar_carga(o_que: String) -> void:
	if _na_mao != null:
		_na_mao.queue_free()
		_na_mao = null
	if o_que == "":
		return
	_na_mao = Node3D.new()
	var mi := MeshInstance3D.new()
	match o_que:
		"mercadoria":
			var a := Mercadoria.abrir(_k)
			var cores := Mercadoria.cor(a[0], a[1])
			if str(Mercadoria.tipo(a[0]).get("onde", "")) == "calcado":
				mi.mesh = ModeloMercadoria.malha_tipo("caixa_calcado", cores[0], cores[1])
				mi.rotation.y = PI / 2.0
			else:
				mi.mesh = ModeloMercadoria.malha(a[0], a[1], bool(Mercadoria.tipo(a[0]).get("dobrado", false)))
		"reposicao":
			mi.mesh = ModeloMercadoria.malha_tipo("carrinho_reposicao", Negocio.atual().cor(), Color.WHITE)
		"caixa":
			mi.free()
			var cx := Visuais.modelo("entrega", "caixa_m", "", Vector3(0.42, 0.42, 0.46), {"cor": Color("#C89B62")})
			cx.scale *= 0.6
			_na_mao.add_child(cx)
			mi = null
	if mi != null:
		_na_mao.add_child(mi)
	_na_mao.position = Vector3(0, 0.52, -0.4)
	add_child(_na_mao)


func _mostrar_caixas() -> void:
	pass


## Onde cada um fica quando não tem nada pra fazer.
func posto() -> Vector3:
	var lado: Vector3 = loja.frente_balcao.cross(Vector3.UP)
	match funcao():
		"caixa":
			if loja.caixa != null and is_instance_valid(loja.caixa):
				return posto_ao_lado(_no_chao(loja.ponto_livre_perto(loja.caixa.global_position * Vector3(1, 0, 1) - loja.caixa.global_basis.z.normalized() * 0.85)), lado)
		"vendedor", "especialista":
			# espalhados pelo salão, cada um perto de um móvel
			var moveis: Array = loja.moveis_de_expor()
			if not moveis.is_empty():
				var passo := maxi(moveis.size() / 4, 1)
				var m: Expositor = moveis[(vez() * passo * 2 + (passo if funcao() == "especialista" else 0)) % moveis.size()]
				return _no_chao(loja.ponto_livre_perto(m.to_global(Vector3(m.tamanho.x / 2.0 + 0.2, 0, m.tamanho.z / 2.0 + 0.9))))
		"repositor", "estoquista":
			var es: Array = loja.estantes()
			if not es.is_empty():
				var e: EstanteEstoque = es[(vez() + (es.size() / 2 if funcao() == "estoquista" else 0)) % es.size()]
				return _ponto_de(e)
		"zelador":
			return super()
	return posto_ao_lado(_no_chao(loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * 1.4 + lado * 1.6)), lado)


func _animar_bracos() -> void:
	super()
	if _pose == null or funcao() == "zelador":
		return
	var t := _t_anim
	if _na_mao != null:  # carregando na frente do corpo
		_pose.segurar("esquerdo", Vector3(0.2, -0.3, 1.0))
		_pose.segurar("direito", Vector3(-0.2, -0.3, 1.0))
		return
	match estado:
		"conversando":
			_pose.segurar("direito", Vector3(-0.3, -0.1 + sin(t * 5.0) * 0.2, 0.9))
		"cobrando":
			_pose.segurar("direito", Vector3(-0.1 + sin(t * 6.0) * 0.4, -0.3, 1.0))
			_pose.segurar("esquerdo", Vector3(0.2, -0.35, 1.0))
		"procurando", "arrumando", "guardando":
			_pose.segurar("direito", Vector3(-0.1, 0.1 + sin(t * 7.0) * 0.25, 0.9))
			_pose.segurar("esquerdo", Vector3(0.1, 0.1 - sin(t * 7.0) * 0.25, 0.9))
