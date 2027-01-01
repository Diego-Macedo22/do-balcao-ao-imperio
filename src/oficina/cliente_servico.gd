class_name ClienteServico
extends ClienteVarejo
## Quem vem por causa da bancada: traz um aparelho pra arrumar, uma peça pra ajustar ou um usado pra vender. Vai direto pra bancada,
## espera sentado na banqueta (em pé, se não houver vaga), paga (ou recebe) e vai embora.

var servico := ""
var bancada: BancadaServico
var banqueta := -1  # qual lugar da bancada é dele
var cabelo: Dictionary = {}  # o PedidoCabelo dele, se veio pelo cabelo
var unhas: Dictionary = {}  # o PedidoUnhas, se veio pelas unhas
var estilo: Dictionary = {}  # o PedidoEstilo, se veio pelo provador
var so_modelos: Array = []  # quem pode vir por este serviço ([] = qualquer um)
var marcado: Dictionary = {}  # o horário dele na AgendaSalao ({} = veio sem marcar)


func trazer(p_servico: String, p_bancada: BancadaServico, p_f: Dictionary) -> void:
	servico = p_servico
	bancada = p_bancada
	comecar(p_f)
	if PedidoCabelo.eh(servico) and _modelo_id.begins_with("cliente_"):  # já entra com o cabelo que quer mudar
		cabelo = PedidoCabelo.novo(servico, _corpo, _modelo_id)
		usar_cabelo(cabelo["inicio"])
	elif PedidoUnhas.eh(servico):
		unhas = PedidoUnhas.novo(servico, _corpo, _modelo_id)
	elif PedidoEstilo.eh(servico) and Traje.adultos().has(_modelo_id):
		estilo = PedidoEstilo.novo(servico, _modelo_id, loja._rng)


func _sortear_modelo(rng: RandomNumberGenerator) -> String:
	if so_modelos.is_empty():
		return super(rng)
	var la_dentro: Array = (loja as Loja).clientes.map(func(x) -> String: return x.modelo_id() if is_instance_valid(x) and x is Cliente and x != self else "")
	var outros := so_modelos.filter(func(m): return not la_dentro.has(m))
	var lista := outros if not outros.is_empty() else so_modelos
	return str(lista[rng.randi() % lista.size()])


## Põe este cabelo nele, em pé e sentado.
func usar_cabelo(c: CabeloVivo) -> void:
	set_meta("cabelo", c)
	c.vestir(_corpo)
	if _corpo_sentado != null:
		c.vestir(_corpo_sentado)


func _mostrar_sentado(sim: bool) -> bool:
	var novo := _corpo_sentado == null
	var deu := super(sim)
	if novo and _corpo_sentado != null and has_meta("cabelo"):
		(get_meta("cabelo") as CabeloVivo).vestir(_corpo_sentado)
	return deu


func quer_vender() -> bool:
	return str(Servicos.servico(servico).get("quem", "")) == "usado"


## Entrou: direto pra bancada, cada um na sua banqueta.
func proximo() -> void:
	banqueta = -1
	assento = {}
	if not is_instance_valid(bancada):
		sair("vfala_nada")
		return
	estado = "esperando_servico"
	_olha = bancada.global_position
	banqueta = bancada.lugar_vago(self)
	if banqueta >= 0:
		assento = {"pos": bancada.ponto_banqueta(banqueta), "mesa": bancada, "altura": bancada.altura_do_lugar(banqueta), "fundo": 1.0,
			"tampo": MiniOficina.CENTRO.y}
		ir_sentar()
		return
	var em_pe := 0
	for c in loja.clientes:
		em_pe += int(c != self and is_instance_valid(c) and c is ClienteServico and c.estado == "esperando_servico" and c.banqueta < 0)
	ir_para(loja.ponto_livre_perto(bancada.to_global(Vector3([-1.25, 1.25][em_pe % 2], 0, 1.05 + 0.3 * (em_pe / 2)))))


func _andar(delta: float) -> void:
	if estado == "esperando_servico" and _perto_do_lugar():
		_sentar()
		return
	super(delta)


## De frente pra bancada, não pro meio dela.
func _olhar_mesa() -> float:
	return bancada.global_rotation.y + (bancada.giro_do_lugar(banqueta) if banqueta >= 0 else 0.0) if is_instance_valid(bancada) else rotation.y


## Levaram a bancada pra outro canto (ou ela sumiu): levanta e procura o lugar de novo.
func _bancada_mudou() -> bool:
	return banqueta >= 0 and (not is_instance_valid(bancada) or bancada.is_queued_for_deletion() \
		or bancada.ponto_banqueta(banqueta).distance_to(assento["pos"]) > 0.15)


func fala_do_servico() -> String:
	if not marcado.is_empty():
		return Dados.t("agenda_cheguei", {"nome": marcado["nome"], "hora": AgendaSalao.relogio(marcado["hora"])})
	if not estilo.is_empty():
		return PedidoEstilo.chave(estilo, "fala")
	return Dados.t("sv_%s_fala" % servico)


func _process(delta: float) -> void:
	super(delta)
	if estado == "esperando_servico" and not reservado and _bancada_mudou():
		if sentado:
			_levantar()
		proximo()
	visible = not (sentado and is_instance_valid(bancada) and bancada.ocupada())  # a cabeça dele tapava a beira do tampo no minijogo
	if estado == "esperando_servico" and chegou() and not has_meta("falou"):
		set_meta("falou", true)
		falar(fala_do_servico(), 5.0)


func _atualizar_paciencia(delta: float) -> void:
	if estado != "esperando_servico" or reservado or not chegou():
		return
	paciencia -= delta * (0.2 if PalcoCabelo.aberto or PalcoUnhas.aberto or PalcoEstilo.aberto else 0.5)  # cabelo e unha demoram: quem espera vê o outro ficar bonito
	if paciencia < 0.0 and not Cara.esta_zangado(_corpo):
		Cara.zangar(_corpo, true)
		resmungar("bravo")
	if paciencia <= -queda:
		AgendaSalao.furou(marcado)
		Jogo.registrar_perda()
		Eventos.avisar(Dados.t("of_desistiu"), "ruim")
		sair("vfala_ninguem_atende")


func _atualizar_textos(delta: float) -> void:
	super(delta)
	if estado != "esperando_servico":
		return
	if _tempo_fala <= 0.0:
		_balao.text = ("💰 " if quer_vender() else ("⏰ " if not marcado.is_empty() else "🔧 ")) + Servicos.nome(servico)
	_anel.visible = chegou()
	_anel.mostrar(coracoes, paciencia / maxf(paciencia_max, 0.01), paciencia < 0.0, nota_espera())


func acao(j: Jogador) -> String:
	return Dados.t("of_acao_atender") if estado == "esperando_servico" and chegou() and not reservado and j.mao_vazia() else ""


func interagir(j: Jogador) -> void:
	if acao(j) != "" and is_instance_valid(bancada):
		bancada.abrir(self)


## Serviço entregue: paga na hora e deixa a nota. `gostou` (0 a 1) é o quanto o cabelo ficou como ele queria (-1 = serviço sem isso).
func servico_pronto(nota_mini: String, paga: float, gostou := -1.0) -> void:
	reservado = false
	paga += AgendaSalao.fez(marcado, nota_mini, paga)
	var mao := 0.15 if nota_mini == "perfeito" else 0.0
	var base: float = {"perfeito": 4.9, "bom": 4.1, "torto": 2.8}[nota_mini]
	if gostou >= 0.0:
		mao = 0.25 * smoothstep(0.75, 0.97, gostou)
		base = lerpf(1.8, 5.0, smoothstep(0.25, 0.93, gostou))
	base += Higiene.usar(servico)
	var gorjeta := snappedf(paga * mao * maxf(nota_espera(), 0.0), 0.5)
	loja.guardar_dinheiro(paga + gorjeta, 0.0)
	Mercadoria.hoje()["clientes"] = int(Mercadoria.hoje()["clientes"]) + 1
	if not estilo.is_empty() and not (estilo["look"] as Dictionary).is_empty():  # sai andando vestido
		_corpo.set_meta("traje_fem", estilo["fem"])
		Traje.vestir(_corpo, estilo["look"])
	_despedir(base)


func negocio_fechado(nota_dele: float) -> void:
	reservado = false
	_despedir(nota_dele)


func _despedir(base: float) -> void:
	var nota := clampf(base - (1.0 - clampf(nota_espera(), 0.0, 1.0)) * 0.8, 0.5, 5.0)
	Jogo.registrar_atendimento(nota)
	Jogo.contar("atendidos")
	(Jogo.registro.get("clientes", []) as Array).append({"nome": "#%d %s" % [numero, nome_perfil()], "nota": snappedf(nota, 0.1), "gorjeta": 0.0,
		"texto": Servicos.nome(servico)})
	Cara.zangar(_corpo, false)
	if nota >= 4.0:
		Efeitos.coracoes(loja, global_position + Vector3.UP * 2.1)
	falar(Dados.t("vfala_obrigado_%d" % (1 + randi() % 3)), 2.5, "feliz" if nota >= 4.0 else "")
	sair()
