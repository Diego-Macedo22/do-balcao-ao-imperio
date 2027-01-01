class_name EquipeCorreios
extends EquipeVarejo
## A equipe da agência, andando e carregando de verdade:
## - atendente: no balcão, recebe, cobra e vai buscar na estante a encomenda de quem veio retirar;
## - separador: leva o recebido pra mesa, embala, guarda na gaiola certa; põe as chegadas na estante; guarda a compra e repõe a papelaria;
## - carteiro: fecha malote, carrega a van e sai com ela;
## - zelador: o de sempre; gerente: faz o que estiver faltando gente pra fazer.

const ANDANDO := ["indo_pacote", "levando_mesa", "levando_gaiola", "levando_estante", "indo_malote", "levando_van", "indo_retirada", "voltando_retirada", "indo_triar"]

var _pac: Dictionary = {}  # o que está fazendo agora
var _mesa: MesaEmbalar = null
var _malote: Dictionary = {}
var _estacao: PecaEsteira = null  # a triagem (ou o leitor sujo) de que está cuidando
var _esperou := 0.0


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	super(p_loja, p_dados)
	if _corpo != null and _corpo.name == "Placeholder":  # cargo ainda sem boneco próprio: veste o de um colega
		var d := p_dados.duplicate()
		d["funcao"] = "atendente" if funcao() == "separador" else "zelador"
		for f in get_children():
			if f != _corpo and str(f.name).begins_with("Placeholder"):
				f.queue_free()
		_corpo.queue_free()
		_corpo = Funcionario.montar_corpo(d)
		add_child(_corpo)
		Perspectiva.marcar(_corpo, Perspectiva.GENTE)
		_montar_maos()


func ocupado() -> bool:
	return estado in ANDANDO or estado in ["embalando", "cobrando", "dirigindo", "triando"]


## O gerente cobre um cargo que não tem ninguém na loja.
func _cobre(cargo: String) -> bool:
	return funcao() == cargo or (funcao() == "gerente" and not loja.funcionarios_nos.any(func(f):
		return is_instance_valid(f) and str(f.dados.get("funcao", "")) == cargo and not Carreira.fora(f.dados)))


func _rotina(andando: bool) -> void:
	if funcao() == "zelador":
		_zelar(andando)
		return
	if estado in ["livre", "cobrando"] and _cobre("atendente"):
		_balcao(andando)
		if estado != "livre" or (meu_caixa != null and funcao() == "atendente"):
			return
	if estado in ANDANDO and not andando and _tempo <= -9.0:
		_largar_tudo()
		return
	match estado:
		"livre":
			_rotulo.text = _titulo()
			if not andando:
				_procurar_trabalho()
		"embalando":
			_rotulo.text = _titulo() + "\n📦 " + (Correio.conteudo(_pac) if not _pac.is_empty() else "")
			if _pac.is_empty():
				_largar_tudo()
			elif _tempo <= 0.0:
				_embalou()
		"triando":
			_rotulo.text = _titulo() + "\n" + Dados.t("cor_eq_triando")
			if _tempo <= 0.0:
				_triar_um()
		"dirigindo":
			if loja.van.parada():
				visible = true
				estado = "livre"
				Carreira.fez(dados, "despachar")
		_:
			if estado in ANDANDO:
				_rotulo.text = _titulo() + ("\n" + Correio.codigo(_pac) if not _pac.is_empty() else ("\n📮 %d" % (_malote["ids"] as Array).size() if not _malote.is_empty() else ""))
				if estado in ["indo_retirada", "voltando_retirada"] and not _cliente_valido(["caixa"]):
					_largar_tudo()
			else:
				super(andando)


func _procurar_trabalho() -> void:
	if _procura > 0.0:
		return
	_procura = _rng.randf_range(0.3, 0.5)
	var ok := false
	if _cobre("separador"):
		ok = _ir_triar(3) or _ir_embalar() or _ir_triar(1) or _ir_guardar_solto() or _ir_buscar_caixa() or _ir_repor_movel()
	if not ok and _cobre("carteiro"):
		ok = _ir_malote() or _ir_triar(1)
	if ok or estado != "livre":
		return
	if funcao() == "gerente" and _aberta():
		if _passeio <= 0.0:
			_passeio = _rng.randf_range(5.0, 9.0)
			_ir(loja.ponto_livre_perto(loja.nav.celulas_livres_em(loja.retangulo_lote().grow(-1.2)).pick_random()), Callable())
	elif global_position.distance_to(posto()) > 0.45:
		_ir(posto(), Callable(), true)


func _livre_pra_pegar(p: Dictionary) -> bool:
	return not p.get("reservado", false) and not p.has("com") and not Volume.eh(p)  # os grandes são com o dono


## Junta o pacote do chão (ou do tampo) e leva: o estado dele vira "braco".
func _apanhar(p: Dictionary) -> void:
	loja.rede.soltar(int(p["id"]))
	Correio.por(p, "braco")
	_mostrar_pacote()
	Visuais.tocar_em("pegar", global_position, -10.0)


func _reservar(p: Dictionary) -> void:
	_pac = p
	p["com"] = str(dados.get("id", nome()))
	_tempo = 0.0


# --- Balcão ---------------------------------------------------------------------------------------

func _balcao(andando: bool) -> void:
	if meu_caixa != null and (not is_instance_valid(meu_caixa) or meu_caixa.is_queued_for_deletion()):
		meu_caixa = null
		estado = "livre"
	if meu_caixa == null:
		for cx: CaixaRegistradora in loja.caixas_abertos():
			if not cx is CaixaExpresso and loja.operador_de(cx) == null and _pode_nesse_caixa(cx) and (funcao() == "atendente" or not loja.fila_de(cx).is_empty()):
				meu_caixa = cx
				break
		if meu_caixa == null:
			return
	var fila: Array = loja.fila_de(meu_caixa)
	_rotulo.text = _titulo()
	if funcao() != "atendente" and fila.is_empty() and estado == "livre":
		meu_caixa = null
		return
	if andando:
		return
	if estado == "livre":
		var lugar := _atras_do_caixa()
		if global_position.distance_to(lugar) > 0.45:
			_ir(lugar, Callable(), true)
			return
		var c: ClienteVarejo = fila[0] if not fila.is_empty() else null
		if c == null or c.estado != "caixa" or not c.chegou() or c.reservado:
			if c == null and _esperou <= 0.0:  # balcão parado: adianta uma encomenda da calçada pra estante
				_esperou = 4.0
			return
		cliente = c
		c.reservado = true
		_olhar(c.global_position)
		if c is ClienteCorreios and c.motivo == "retirar":
			_buscar_retirada(c)
			return
		estado = "cobrando"
		_tempo = _tempo_varejo("tempo_cobrar", 1.4, "velocidade") * (0.6 + 0.6 * c.sacola.size()) if not c is ClienteCorreios else _tempo_varejo("tempo_receber", 4.5, "velocidade")
		if c is ClienteCorreios:
			c.mostrar_coisa(true)
		return
	_rotulo.text = _titulo() + "\n" + Dados.t("cor_eq_recebendo" if cliente is ClienteCorreios else "vj_eq_cobrando")
	if not _cliente_valido(["caixa"]):
		_solta_cliente()
	elif _tempo <= 0.0:
		Visuais.tocar_em("bip_caixa", meu_caixa.global_position, -8.0)
		var pago := cliente as ClienteVarejo
		_solta_cliente()
		pago.pagar(Carreira.atributo(dados, "atendimento") / 100.0)
		Carreira.fez(dados, "cobrar")


func _buscar_retirada(c: ClienteCorreios) -> void:
	var p := Correio.pacote(c.pacote["id"])
	if p.is_empty() or not p["onde"] in ["estante", "chao"] or p.has("com"):
		_solta_cliente()
		return
	_reservar(p)
	estado = "indo_retirada"
	var onde: Vector3 = loja.ponto_livre_perto(Correio.pos_de(p) * Vector3(1, 0, 1)) if p["onde"] == "chao" else global_position
	if p["onde"] == "estante":
		var n := int(str(p["lugar"]).get_slice(":", 0))
		var es: Array = loja.com_papel("retirada")
		if n < es.size():
			onde = _ponto_de(es[n])
	_ir(onde, func():
		if _pac.is_empty() or not _cliente_valido(["caixa"]):
			_largar_tudo()
			return
		_apanhar(_pac)
		estado = "voltando_retirada"
		_tempo = 0.0
		_ir(_atras_do_caixa() if is_instance_valid(meu_caixa) else _na_frente(cliente), func():
			if _pac.is_empty() or not _cliente_valido(["caixa"]):
				_largar_tudo()
				return
			var dono := cliente as ClienteCorreios
			_pac.erase("com")
			_pac = {}
			_mostrar_carga("")
			_solta_cliente()
			dono.retirou(Carreira.atributo(dados, "atendimento") / 100.0)
			Carreira.fez(dados, "cobrar"), true))


# --- Separar --------------------------------------------------------------------------------------

func _ir_embalar() -> bool:
	var melhor := {}
	var nota := INF
	for p: Dictionary in Correio.soltos() + loja.rede.encalhados():
		if p["etapa"] != "recebido" or not _livre_pra_pegar(p) or loja.rede.vai_puxar(p):
			continue
		var n := float(int(p["prazo"]) * 3) + Correio.pos_de(p).distance_to(global_position) * 0.3 - (4.0 if p["expresso"] else 0.0)
		if n < nota:
			nota = n
			melhor = p
	if melhor.is_empty():
		return false
	var mesa: MesaEmbalar = null
	for m: MesaEmbalar in loja.com_papel("embalar"):
		if not m.em_uso() and (mesa == null or m.global_position.distance_to(Correio.pos_de(melhor)) < mesa.global_position.distance_to(Correio.pos_de(melhor))):
			mesa = m
	if mesa == null:
		return false
	_mesa = mesa
	mesa.set_meta("quem", self)
	_reservar(melhor)
	estado = "indo_pacote"
	_ir(loja.ponto_livre_perto(Correio.pos_de(melhor) * Vector3(1, 0, 1)), func():
		if _sumiu():
			return
		_olhar(Correio.pos_de(_pac))
		_apanhar(_pac)
		estado = "levando_mesa"
		_tempo = 0.0
		_ir(_ponto_de(_mesa), func():
			if _pac.is_empty() or not is_instance_valid(_mesa):
				_largar_tudo()
				return
			_olhar(_mesa.global_position)
			estado = "embalando"
			_mostrar_na_mesa()
			_tempo = _tempo_varejo("tempo_embalar", 4.5, "organizacao")))
	return true


## O jogador pegou antes, ou ele foi embora com o dono.
func _sumiu() -> bool:
	if _pac.is_empty() or Correio.pacote(_pac["id"]).is_empty() or not (_pac["onde"] in Correio.SOLTOS or _pac["onde"] == "esteira") or _pac.get("reservado", false):
		_largar_tudo()
		return true
	return false


func _mostrar_na_mesa() -> void:
	_mostrar_pacote()
	if _na_mao != null and is_instance_valid(_mesa):
		_na_mao.global_position = _mesa.to_global(Vector3(0, 0.77, 0.12))


func _embalou() -> void:
	var certo := not _erra(0.7)
	var selo := str(_pac["destino"])
	if not certo and _rng.randf() < 0.5:
		selo = str(Correio.rotas().pick_random())
	var n := "bom" if certo else "torto"
	Correio.embalar(_pac, str(_pac["tam"]) if str(_pac["caixa"]) == "" else str(_pac["caixa"]), bool(_pac["fragil"]), n, selo)
	if Correio.especial(_pac) == "gelado":
		_pac["gelo"] = 1.0 if certo else 0.5
	if _pac.has("duvida"):
		Correio.conferida(_pac, not _erra(0.6))
	_pac.erase("voltou")
	_pac.erase("porque")
	Carreira.fez(dados, "embalar")
	Visuais.tocar_em("embrulhar", global_position, -10.0)
	var linha: MapaEsteiras.Trecho = loja.rede.entrada_da_mesa(_mesa) if is_instance_valid(_mesa) else null
	if is_instance_valid(_mesa):
		_mesa.remove_meta("quem")
	if linha != null and not Correio.gigante(_pac):  # a mesa tem esteira do lado: a caixa vai sozinha e quem embala fica embalando
		loja.rede.por(_pac, linha, 0.0, _mesa.to_global(Vector3(0, 0.8, 0)))
		_mesa = null
		_terminou("guardar")
		return
	_mesa = null
	_levar_pra_casa()


## Pronto vai pra gaiola do carimbo; chegada, pra estante. Sem lugar, fica no chão do lado.
func _levar_pra_casa() -> void:
	_mostrar_pacote()
	_tempo = 0.0
	if _pac["etapa"] == "chegada":
		var es: Array = loja.com_papel("retirada").filter(func(e): return e.livre() >= 0)
		if es.is_empty():
			_por_no_chao()
			return
		estado = "levando_estante"
		var e: EstanteRetirada = es[0]
		_ir(_ponto_de(e), func():
			if not _pac.is_empty() and is_instance_valid(e) and e.guardar(_pac):
				_terminou("guardar")
			else:
				_por_no_chao())
		return
	var g: GaiolaDestino = loja.gaiola_de(str(_pac["selo"]))
	if g == null or g.cabe() <= 0 or Correio.gigante(_pac):
		g = null
		if loja.van.parada() and Correio.cabe_na_van() > 0:  # rota sem gaiola: direto pra van
			estado = "levando_van"
			_ir(_na_van(), func():
				if not _pac.is_empty() and loja.van.parada() and Correio.cabe_na_van() > 0:
					var id := int(_pac["id"])
					loja.van.carregar({"tipo": "pacote", "id": id})
					_terminou("guardar")
				else:
					_por_no_chao())
			return
		_por_no_chao()
		return
	estado = "levando_gaiola"
	_ir(_ponto_de(g), func():
		if not _pac.is_empty() and is_instance_valid(g):
			_olhar(g.global_position)
			g.por(_pac)
			_terminou("guardar")
		else:
			_por_no_chao())


func _terminou(acao: String) -> void:
	_pac.erase("com")
	_pac = {}
	_mostrar_carga("")
	Carreira.fez(dados, acao)
	estado = "livre"


func _por_no_chao() -> void:
	if not _pac.is_empty():
		_pac.erase("com")
		if _pac["onde"] == "braco":
			Correio.por(_pac, "chao", "", loja.ponto_livre_perto(global_position * Vector3(1, 0, 1)) if loja.is_inside_tree() else Vector3.ZERO)
			_pac["parou"] = Time.get_ticks_msec()
	_pac = {}
	_mostrar_carga("")
	estado = "livre"


func _ir_guardar_solto() -> bool:
	for p: Dictionary in Correio.soltos() + loja.rede.encalhados():
		if p["etapa"] == "recebido" or not _livre_pra_pegar(p) or loja.rede.vai_puxar(p) or p.has("dono") or Time.get_ticks_msec() - int(p.get("parou", -99999)) < 15000:
			continue
		if p["etapa"] == "chegada" and not loja.com_papel("retirada").any(func(e): return e.livre() >= 0):
			continue
		_reservar(p)
		estado = "indo_pacote"
		_ir(loja.ponto_livre_perto(Correio.pos_de(p) * Vector3(1, 0, 1)), func():
			if _sumiu():
				return
			_apanhar(_pac)
			_levar_pra_casa())
		return true
	return false


# --- Triagem --------------------------------------------------------------------------------------

## Uma mesa de triagem com pelo menos `minimo` na fila e o da vez esperando, ou um leitor automático que já não enxerga.
func _ir_triar(minimo: int) -> bool:
	for o: ObjetoLoja in loja.com_papel("esteira"):
		var e := o as PecaEsteira
		if e == null or e.em_uso():
			continue
		var triagem: bool = e.tipo() == "triagem" and loja.rede.na_vez(e) != null and loja.rede.fila_da(e) >= minimo and loja.rede.na_vez(e).parou > 1.0
		if not triagem and not (e.tipo() == "auto" and RedeEsteiras.sujeira(e) >= 0.9):
			continue
		_estacao = e
		e.set_meta("quem", self)
		estado = "indo_triar"
		_tempo = 0.0
		_ir(loja.ponto_livre_perto(e.to_global(Vector3(-0.75, 0, 0.75) * e.tamanho.x) * Vector3(1, 0, 1)), func():
			if not is_instance_valid(_estacao):
				_largar_tudo()
				return
			_olhar(_estacao.global_position)
			estado = "triando"
			_esperou = 0.0
			_tempo = _tempo_varejo("tempo_triar", 1.6, "organizacao") * (1.0 if _estacao.tipo() == "triagem" else 3.0))
		return true
	return false


## Um pacote por vez. Quem é bom de organização acerta mais e percebe carimbo que não bate.
func _triar_um() -> void:
	if not is_instance_valid(_estacao) or _estacao.is_queued_for_deletion():
		_largar_tudo()
		return
	if _estacao.tipo() == "auto":
		(_estacao.get_meta("dados") as Dictionary).erase("sujeira")
		_soltar_estacao()
		return
	var it: RedeEsteiras.Item = loja.rede.na_vez(_estacao)
	_tempo = _tempo_varejo("tempo_triar", 1.6, "organizacao")
	if it == null:
		_esperou += _tempo
		if _esperou > 4.0:
			_soltar_estacao()
		return
	_esperou = 0.0
	var ligadas: Array = loja.rede.vias_ligadas(_estacao)
	var certas: Array = loja.rede.saidas_certas(_estacao, it.p)
	if certas.is_empty() and Correio.nao_bate(it.p) and _erra(0.5):  # não reparou: vai pelo carimbo
		certas = ligadas.filter(func(v): return loja.rede.alcance(_estacao, v).has(Correio.rumo(it.p)))
	elif not certas.is_empty() and _erra(0.35):
		certas = [ligadas.pick_random()]
	if certas.is_empty():
		if Correio.nao_bate(it.p):
			Correio.refazer(it.p)
		loja.rede.apartar(_estacao, it)
	elif not loja.rede.mandar(_estacao, it, certas[0]):
		return  # saída cheia: espera
	Correio.hoje("triados", 1)
	Carreira.fez(dados, "guardar")


func _soltar_estacao() -> void:
	if is_instance_valid(_estacao) and _estacao.em_uso() and _estacao.get_meta("quem") == self:
		_estacao.remove_meta("quem")
	_estacao = null
	if estado in ["triando", "indo_triar"]:
		estado = "livre"


# --- Carteiro -------------------------------------------------------------------------------------

func _na_van() -> Vector3:
	return loja.ponto_livre_perto(Vector3(loja.van.position.x - 1.2, 0, 12.5))


func _ir_malote() -> bool:
	if not loja.van.parada():
		return false
	var pressa: bool = Jogo.fase == "fechando"
	var melhor: GaiolaDestino = null
	var n := 0
	if Correio.cabe_na_van() > 0:
		for g: GaiolaDestino in loja.com_papel("gaiola"):
			var q := Correio.em("gaiola", g.destino()).size()
			if q > n and not (g.has_meta("quem") and is_instance_valid(g.get_meta("quem"))):
				n = q
				melhor = g
	if melhor == null or (n < 2 and not pressa and Correio.na_van() == 0):
		if Correio.na_van() >= (1 if pressa else 3) and melhor == null:
			return _ir_dirigir()
		return false
	melhor.set_meta("quem", self)
	estado = "indo_malote"
	_tempo = 0.0
	_ir(_ponto_de(melhor), func():
		if not is_instance_valid(melhor) or Correio.em("gaiola", melhor.destino()).is_empty() or not loja.van.parada():
			_largar_tudo()
			return
		_olhar(melhor.global_position)
		_malote = melhor.fechar_malote()
		melhor.remove_meta("quem")
		for id in _malote["ids"]:
			var p := Correio.pacote(id)
			Correio.por(p, "braco", str(_malote["destino"]))
		_mostrar_malote()
		estado = "levando_van"
		_tempo = 0.0
		_ir(_na_van(), func():
			if _malote.is_empty() or not loja.van.parada():
				_largar_tudo()
				return
			_olhar(loja.van.global_position)
			loja.van.carregar(_malote)
			_malote = {}
			_mostrar_carga("")
			estado = "livre"
			_procura = 0.4))
	return true


func _ir_dirigir() -> bool:
	if not Volume.na_van().is_empty() and Jogo.fase != "fechando":
		return false  # o dono carregou o caminhão: espera ele
	estado = "levando_van"
	_tempo = 0.0
	_ir(_na_van(), func():
		if loja.van.sair() > 0:
			estado = "dirigindo"
			visible = false
		else:
			estado = "livre")
	return true


# --- Comum ----------------------------------------------------------------------------------------

func _mostrar_pacote() -> void:
	_mostrar_carga("")
	if _pac.is_empty():
		return
	_na_mao = Correio.visual(_pac)
	_na_mao.position = Vector3(0, 0.5, -0.42)
	add_child(_na_mao)


func _mostrar_malote() -> void:
	_mostrar_carga("")
	_na_mao = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = ModeloMercadoria.malha_tipo("malote", Correio.cor_destino(_malote["destino"]), Color("#FFF3DC"))
	_na_mao.add_child(mi)
	_na_mao.position = Vector3(0, 0.42, -0.42)
	add_child(_na_mao)


func _largar_tudo() -> void:
	visible = not em_curso
	_soltar_estacao()
	for g in loja.com_papel("gaiola"):
		if g.has_meta("quem") and is_instance_valid(g.get_meta("quem")) and g.get_meta("quem") == self:
			g.remove_meta("quem")
	if is_instance_valid(_mesa) and _mesa.em_uso() and _mesa.get_meta("quem") == self:
		_mesa.remove_meta("quem")
	_mesa = null
	if not _malote.is_empty():
		loja.soltar_malote(_malote)
		_malote = {}
	_por_no_chao()
	super()


func _exit_tree() -> void:
	_soltar_estacao()
	if not _pac.is_empty():
		_pac.erase("com")
		if _pac["onde"] == "braco":
			Correio.por(_pac, "chao", "", global_position * Vector3(1, 0, 1))
	for id in _malote.get("ids", []):
		var p := Correio.pacote(id)
		if not p.is_empty() and p["onde"] == "braco":
			Correio.por(p, "gaiola", str(_malote["destino"]))
	super()


func posto() -> Vector3:
	match funcao():
		"atendente":
			if loja.caixa != null and is_instance_valid(loja.caixa):
				var cx: CaixaRegistradora = meu_caixa if is_instance_valid(meu_caixa) else loja.caixa
				return posto_ao_lado(_no_chao(loja.ponto_livre_perto(cx.global_position * Vector3(1, 0, 1) - cx.global_basis.z.normalized() * 0.85)), cx.global_basis.x.normalized())
		"separador":
			var m: Array = loja.com_papel("embalar")
			if not m.is_empty():
				return _ponto_de(m[vez() % m.size()])
		"carteiro":
			var g: Array = loja.com_papel("gaiola")
			if not g.is_empty():
				return _ponto_de(g[(vez() * 2 + g.size() - 1) % g.size()])
	return super()


func _animar_bracos() -> void:
	super()
	if _pose != null and estado in ["embalando", "triando"]:
		_pose.segurar("direito", Vector3(-0.15, -0.2 + sin(_t_anim * 8.0) * 0.2, 0.9))
		_pose.segurar("esquerdo", Vector3(0.15, -0.2 - sin(_t_anim * 8.0) * 0.2, 0.9))
