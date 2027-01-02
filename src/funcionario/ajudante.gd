class_name Ajudante
extends Funcionario
## Os outros funcionários (modelos da Marin): atendente, garçom e zelador. Andam e se animam como
## o cozinheiro (mesma base), mas cada um tem a sua rotina:
## - atendente: fica atrás do caixa, anota o pedido de quem chega no balcão e passa pro cozinheiro
##   (sem cozinheiro, o pedido vira ticket do jogador, igual a quando o jogador anota);
## - garçom: pega o lanche pronto na janela, serve a bebida pedida na máquina e leva pro cliente;
## - zelador: varre a sujeira do salão (com a vassoura dele, a do suporte continua do jogador);
## - gerente: leva da geladeira pra estação o que está acabando, acalma quem está perdendo a paciência, e só de
##   estar na loja (fora de curso) deixa a equipe mais rápida (Carreira.mult_lideranca).

var _lanche: Dictionary = {}  # garçom: o lanche na mão (com o número do pedido)
var _mais: Array[Dictionary] = []  # garçom com bandeja dupla ou tripla: os próximos pratos da mesma viagem
var _pronto_alvo: LanchePronto = null
var _bico := -1  # garçom: bico da máquina enchendo a bebida do pedido
var _sujeira: Sujeira = null
var _louca: PratoNaMesa = null  # garçom indo recolher a louça suja de uma mesa
var _na_mao: Node3D = null
var _saco := false  # zelador levando o saco de lixo pra fora
var _cheia: Node3D = null  # a lixeira que ele foi esvaziar (da cozinha ou da praia)
var _lixo: LixoAreia = null  # praia: o lixo que ele vai catar
var _punhado: Array = []  # e o que já catou
var _bancada: EstacaoChef = null  # a estação que ele vai limpar
var _placa_mao: Node3D = null  # zelador: a placa fechada, levada do lado do corpo
var _balde_chao: Node3D = null  # zelador: o balde no chão do lado enquanto passa o esfregão
var _placa: Node3D = null  # e a placa de piso molhado

# --- Ferramentas na mão (presas no osso do braço) e pose dos braços -------------------
## Ponto da mão no osso do braço (modelos Kenney: o braço aponta pra -X/+X no repouso).
const MAO_OSSO := {"direito": Vector3(-0.25, -0.01, 0.0), "esquerdo": Vector3(0.25, -0.01, 0.0)}
## Como cada ferramenta fica na mão (no espaço da mão, em metros; o braço vai pra -X no direito
## e +X no esquerdo). O cabo segue o braço; o que é "pra cima" na ferramenta aponta pro ombro.
const PEGADA := {
	"vassoura": [Vector3(0, -0.35, -PI / 2.0 + 0.25), Vector3(-0.5, 0.0, 0.14)],
	"aspirador": [Vector3(0, -0.35, -PI / 2.0 + 0.25), Vector3(-0.5, 0.0, 0.14)],
	"pa_lixo": [Vector3(0, 0, PI / 2.0), Vector3(0.38, 0.0, 0.0)],
	"spray_limpeza": [Vector3(0, -PI / 2.0, 0), Vector3(-0.03, -0.14, 0.0)],
	"pano_limpeza": [Vector3(0, 0, PI / 2.0), Vector3(0.2, 0.0, 0.0)],
	"bandeja_garcom": [Vector3.ZERO, Vector3(0.06, 0.03, 0.0)],
	"bloquinho_pedido": [Vector3(0, PI / 2.0, -0.9), Vector3(0.04, 0.03, 0.04)],
	"saco_lixo": [Vector3(0, 0, -PI / 2.0), Vector3(-0.5, 0.0, 0.0)],
	"esfregao": [Vector3(0, -0.35, -PI / 2.0 + 0.25), Vector3(-0.42, 0.0, 0.14)],
}
## Os bonecos são chibi (mão pequena, cabeça grande): as peças miúdas crescem um pouco pra ler de longe.
const ESCALA_NPC := {"bloquinho_pedido": 1.8, "spray_limpeza": 1.4, "pano_limpeza": 1.3, "bandeja_garcom": 1.2, "vassoura": 0.95}
const ESCONDER_DO_MODELO := ["cabo_vassoura", "cerdas", "bandeja"]  # ferramentas grudadas no corpo (agora vão na mão)

var _pose: PoseBracos
var _maos := {}  # lado → Node3D (ponto da mão, em metros)
var _na_mao_id := {"direito": "", "esquerdo": ""}
var _t_anim := 0.0
var _escala_maos_ok := false


var _tropeco := 0.0  # garçom que se atrapalhou: segundos andando devagar


func _andar(delta: float) -> void:
	_tropeco = maxf(_tropeco - delta, 0.0)
	super(delta * (0.3 if _tropeco > 0.0 else 1.0))


## Curso ou demissão: larga tudo e devolve o que estava carregando.
func _parar_tudo() -> void:
	_ao_chegar = Callable()
	if not _lanche.is_empty() and _cliente_valido(["esperando"]):
		loja.deixar_lanche_pronto(_lanche)
	_largar_tudo()


func _chegar_da_rua() -> void:
	global_position = _no_chao(loja.porta_entrada)  # a rotina leva ele pro posto


func funcao() -> String:
	return str(dados.get("funcao", ""))


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	super(p_loja, p_dados)
	_montar_maos()


func _process(delta: float) -> void:
	if _ver_treino():
		return
	_tempo -= delta
	_t_anim += delta
	var andando := not _rota.is_empty()
	if andando:
		_andar(delta)
	# os braços quem anima é a pose (ferramenta na mão); o corpo só anda ou fica parado
	Visuais.animar(_corpo, "andando" if _com_passo() else "parado")
	_animar_bracos()
	if estado == "dormindo":
		_rotulo.text = _titulo() + "\nZzz"
		if _tempo <= 0.0:
			acordar()
		return
	if estado == "livre" and (Jogo.fase == "aberta" or Jogo.fase == "fechando") \
			and _rng.randf() < _chance_dormir() * delta:
		_largar_tudo()
		estado = "dormindo"
		_tempo = 15.0
		Eventos.avisar(Dados.t("aviso_funcionario_dormiu", {"nome": nome()}), "ruim")
		return
	# parado, procurar o que fazer (mesas, sujeira, posto) dez vezes por segundo basta; com fila, quem atende olha em todo quadro
	_dt_rotina += delta
	if estado == "livre" and not andando and _dt_rotina < RITMO_LIVRE and (loja.fila_pedido.is_empty() or not funcao() in ["atendente", "gerente"]):
		return
	_rotina(andando)
	_dt_rotina = 0.0


const RITMO_LIVRE := 0.1
var _dt_rotina := 0.0  # segundos desde a última vez que a rotina rodou


## O que cada cargo faz a cada quadro.
func _rotina(andando: bool) -> void:
	if estado in ["turma", "turma_ali"]:
		_com_a_turma(andando)
		return
	if estado in ["indo_anotar", "anotando"]:  # o próprio atendente, ou quem cobre o balcão
		_anotar(andando)
		return
	if estado in ["recolhendo", "buscando", "servindo", "pegando_extra", "levando"]:
		_servir_mesa(andando)
		return
	match funcao():
		"atendente": _atender()
		"garcom": _servir_mesa(andando)
		"zelador": _zelar(andando)
		"gerente": _gerenciar(andando)
		"auxiliar": _auxiliar(andando)


func _tempo_de(chave: String, padrao: float) -> float:
	# a habilidade daquela tarefa, além do ritmo dele; quem se atrapalha demora quase o dobro
	var oficio := {"tempo_anotar": "organizacao", "tempo_varrer": "limpeza", "tempo_repor": "organizacao", "tempo_conversa": "atendimento"}
	return float(funcao_dados.get(chave, padrao)) * _mult_oficio(str(oficio.get(chave, ""))) * (1.8 if _erra() else 1.0)


# --- Atendente ------------------------------------------------------------------

func _atender() -> void:
	_rotulo.text = _titulo()
	if not _rota.is_empty():
		return
	var c: Cliente = loja.cliente_aguardando_anotacao(global_position, true)
	if c == null and (_receber_turma() or _cobrir_entrega()):
		return
	if global_position.distance_to(posto()) > 0.3:
		_ir(posto(), Callable(), true)
		return
	if c != null:
		_comecar_a_anotar(c)


func _comecar_a_anotar(c: Cliente) -> void:
	cliente = c
	cliente.reservado = true
	estado = "anotando"
	_tempo = _tempo_de("tempo_anotar", 1.2)
	_olhar(c.global_position)


func _anotar(andando: bool) -> void:
	_rotulo.text = _titulo() + "\n✎"
	if not _cliente_valido(["balcao"]):
		_largar_tudo()
	elif estado == "indo_anotar":
		if cliente.reservado or cliente.pedido.responsavel != "":  # o jogador chegou antes
			cliente = null
			estado = "livre"
		elif not andando:
			_comecar_a_anotar(cliente)
	elif _tempo <= 0.0:
		cliente.reservado = false
		if funcao() != "atendente":  # sem isto parecia fantasma: quem anotou foi um colega cobrindo o balcão
			Eventos.avisar(Dados.t("gr_colega_anotou", {"quem": nome(), "n": cliente.numero}), "info")
		loja.anotar_pedido(cliente, "atendente")
		# simpatia no balcão: quem foi bem atendido espera mais tranquilo
		cliente.paciencia = minf(cliente.paciencia + cliente.paciencia_max * 0.003 * maxf(Carreira.atributo(dados, "atendimento") - 40.0, 0.0), cliente.paciencia_max)
		Carreira.fez(dados, "anotar")
		cliente = null
		estado = "livre"


# --- Um cobre o outro ---------------------------------------------------------------
# Sem atendente, garçom ou gerente anotam; sem garçom, atendente ou gerente levam o prato. É o que a conta da filial sempre
# considerou (NegocioRestaurante.capacidade_do_dia soma os dois). O jogador tem a preferência: só vão depois de um tempo sem ninguém ir.

var _viu: Array = [null, null, null]  # [freguês no balcão, prato na janela, turma querendo mesa] que ele está vendo parado
var _viu_t: Array = [0.0, 0.0, 0.0]


func _ninguem_foi(k: int, alvo: Node, espera := float(Dados.cfg("cobrir_colega_segundos", 12.0))) -> bool:
	if not is_instance_valid(_viu[k]) or _viu[k] != alvo:
		_viu[k] = alvo
		_viu_t[k] = 0.0
	_viu_t[k] += _dt_rotina
	var perto: bool = loja.jogador != null and loja.retangulo_lote().has_point(Vector2(loja.jogador.global_position.x, loja.jogador.global_position.z))
	return _viu_t[k] >= espera * (1.0 if perto else 0.15)


func _cobrir_balcao() -> bool:
	if loja.tem_funcao("atendente"):
		return false
	var c: Cliente = loja.cliente_aguardando_anotacao(global_position, true)
	if c == null or not _ninguem_foi(0, c) or loja.funcionarios_nos.any(func(f): return is_instance_valid(f) and f != self and f.estado == "indo_anotar" and f.cliente == c):
		return false
	cliente = c
	estado = "indo_anotar"
	var de: Vector3 = (global_position - c.global_position) * Vector3(1, 0, 1)
	_ir(loja.ponto_livre_perto(c.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.9), Callable())
	return true


## Turma querendo mesa, ou sentada sem ninguém ter anotado: espera um pouco por você e vai lá (Recepcao).
func _receber_turma() -> bool:
	var g: GrupoMesa = loja.recepcao.pra_equipe()
	if g == null or not _ninguem_foi(2, g.lider(), float((Recepcao.regras()["equipe_s"] as Dictionary).get(funcao(), 10.0))):
		return false
	cliente = g.lider()
	cliente.reservado = true
	estado = "turma"
	var de: Vector3 = (global_position - cliente.global_position) * Vector3(1, 0, 1)
	_ir(loja.ponto_livre_perto(cliente.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 1.0), func():
		_tempo = _tempo_de("tempo_anotar", 1.2)
		estado = "turma_ali")
	return true


func _com_a_turma(andando: bool) -> void:
	_rotulo.text = _titulo() + "\n✎"
	if not _cliente_valido(["grupo"]):
		_largar_tudo()
	elif estado == "turma" and not andando and not _ao_chegar.is_valid():
		_largar_tudo()  # não deu pra chegar lá
	elif estado == "turma_ali" and _tempo <= 0.0:
		var g := cliente.turma as GrupoMesa
		_olhar(cliente.global_position)
		cliente.reservado = false
		cliente = null
		estado = "livre"
		_viu_t[2] = 0.0
		loja.recepcao.equipe_atende(g, self)


func _cobrir_entrega() -> bool:
	if loja.tem_funcao("garcom"):
		return false
	var l := _proximo_lanche_pronto()
	if l == null or not (l.lanche.get("da_mao", false) or _ninguem_foi(1, l)):
		return false
	_buscar_na_janela(l)
	return true


# --- Garçom -----------------------------------------------------------------------

func _servir_mesa(andando: bool) -> void:
	match estado:
		"livre":
			_rotulo.text = _titulo()
			if andando:
				return
			var l := _proximo_lanche_pronto()
			if l != null:
				_buscar_na_janela(l)
			elif _receber_turma() or _cobrir_balcao():
				return
			elif loja.louca_suja_perto(global_position, self) != null:
				# sem lanche pra levar: recolhe a louça suja das mesas (um clique e vai lavada)
				_louca = loja.louca_suja_perto(global_position, self)
				_louca.set_meta("garcom", self)
				estado = "recolhendo"
				_ir(loja.ponto_livre_perto(_louca.global_position), _recolher_louca)
			elif global_position.distance_to(posto()) > 0.3:
				_ir(posto(), Callable(), true)
		"recolhendo":
			_rotulo.text = _titulo() + "\n🍴"
			if not is_instance_valid(_louca) or not loja.pratos_na_mesa.has(_louca):
				_largar_tudo()  # o jogador recolheu antes
		"buscando":
			_rotulo.text = _titulo() + "\n…"
			if not is_instance_valid(_pronto_alvo) or not loja.lanches_prontos.has(_pronto_alvo):
				_largar_tudo()  # o jogador pegou antes
		"servindo":
			_rotulo.text = _titulo() + "\n" + MaquinaBebida.nome(cliente.pedido.bebida if is_instance_valid(cliente) else "")
			var m: MaquinaBebida = loja.maquina_do_sabor(cliente.pedido.bebida) if is_instance_valid(cliente) else null
			if not is_instance_valid(m) or not _cliente_valido(["esperando"]):
				_levar_ao_cliente()
			elif _bico < 0 and not andando:
				var i := m.bico_do_sabor(cliente.pedido.bebida)
				if i < 0 or (m.bicos[i]["no"] == null and not m.servir(i, true)):
					Eventos.avisar(Dados.t("aviso_bebida_acabou", {"nome": nome(), "bebida": MaquinaBebida.nome(cliente.pedido.bebida).to_lower()}), "ruim")
					_buscar_extra_ou_levar()  # sem copo ou sem xarope: não segura o prato por isso
				elif m.bicos[i]["t"] >= 0.0:
					_bico = i
			elif _bico >= 0 and m.cheio(_bico):
				_lanche["bebida"] = str(m.tirar(_bico).get("sabor", ""))
				_bico = -1
				_mostrar_na_mao()
				_buscar_extra_ou_levar()
		"pegando_extra":
			_rotulo.text = _titulo() + "\n" + Extras.nome(cliente.pedido.extra if is_instance_valid(cliente) else "")
			if not _cliente_valido(["esperando"]):
				_largar_tudo()
		"levando":
			_rotulo.text = _titulo() + "\n#%d" % int(_lanche.get("numero", 0))
			if not _cliente_valido(["esperando"]):
				_largar_tudo()


func _buscar_na_janela(l: LanchePronto) -> void:
	_pronto_alvo = l
	l.set_meta("garcom", self)
	estado = "buscando"
	_ir(_lado_salao(loja.janela_entrega(), 0.75) if loja.janela_entrega() != null else l.global_position, _pegar_da_janela)


## Lanche na janela de cliente que ainda espera, que nenhum garçom pegou.
func _proximo_lanche_pronto() -> LanchePronto:
	for l in loja.lanches_prontos:
		if not is_instance_valid(l) or (l.has_meta("garcom") and is_instance_valid(l.get_meta("garcom"))):
			continue
		if _cliente_do_pedido(int(l.lanche.get("numero", 0))) != null:
			return l
	return null


func _cliente_do_pedido(numero: int) -> Cliente:
	for c in loja.esperando:
		if is_instance_valid(c) and c.numero == numero and c.estado == "esperando":
			return c
	return loja.quem_recebe_de_fora(numero)


func _pegar_da_janela() -> void:
	if not is_instance_valid(_pronto_alvo) or not loja.lanches_prontos.has(_pronto_alvo):
		_largar_tudo()
		return
	var numero := int(_pronto_alvo.lanche.get("numero", 0))
	if _cliente_do_pedido(numero) == null and loja.tem_pedido_de_fora(numero):
		_largar_tudo()  # as motos saíram (ou o carro ainda não chegou) enquanto ele vinha: o prato espera na janela
		return
	_lanche = _pronto_alvo.lanche.duplicate()
	loja.lanche_pronto_retirado(_pronto_alvo)
	_pronto_alvo = null
	Visuais.tocar("pegar")
	cliente = _cliente_do_pedido(int(_lanche.get("numero", 0)))
	if cliente == null:
		_largar_tudo()
		return
	_pegar_mais()
	_mostrar_na_mao()
	var m: MaquinaBebida = loja.maquina_do_sabor(cliente.pedido.bebida)
	if cliente.pedido.bebida != "" and str(_lanche.get("bebida", "")) == "" and is_instance_valid(m):
		estado = "servindo"
		_bico = -1
		_ir(_no_chao(loja.ponto_da_peca(m, "ponto_uso")), Callable())
	else:
		_buscar_extra_ou_levar()


## Com a bandeja dupla ou a tripla, o garçom leva na mesma viagem outros pratos que já estão completos na janela.
func _pegar_mais() -> void:
	if funcao() != "garcom":
		return
	var prontos: Array = loja.lanches_prontos.filter(func(l): return is_instance_valid(l) and not is_instance_valid(l.get_meta("garcom", null)))
	for l: LanchePronto in prontos:
		if _mais.size() >= Bandeja.andares() - 1:
			return
		var c := _fregues_sentado(int(l.lanche.get("numero", 0)))
		if c == null or c == cliente or c.pedido.bebida != "" and str(l.lanche.get("bebida", "")) == "" \
				or c.pedido.extra != "" and str(l.lanche.get("extra", "")) == "":
			continue
		_mais.append(l.lanche.duplicate())
		loja.lanche_pronto_retirado(l)


## Quem espera o prato `numero` dentro da loja (delivery e drive-thru saem um por vez).
func _fregues_sentado(numero: int) -> Cliente:
	for c: Cliente in loja.esperando:
		if is_instance_valid(c) and c.numero == numero and c.estado == "esperando":
			return c
	return null


## O próximo prato da bandeja. Quem foi embora no caminho não segura a fila. Falso = bandeja vazia.
func _proximo_da_bandeja() -> bool:
	while not _mais.is_empty():
		var l: Dictionary = _mais.pop_front()
		cliente = _fregues_sentado(int(l.get("numero", 0)))
		if cliente != null:
			_lanche = l
			_mostrar_na_mao()
			_levar_ao_cliente()
			return true
	return false


## Se o cliente pediu salgado/doce/sorvete e ainda não veio junto, passa na estação antes de levar.
func _buscar_extra_ou_levar() -> void:
	if not is_instance_valid(cliente) or cliente.pedido.extra == "" or str(_lanche.get("extra", "")) != "":
		_levar_ao_cliente()
		return
	var est: VitrineExtras = loja.estacao_do_extra(cliente.pedido.extra)
	if not is_instance_valid(est):
		_levar_ao_cliente()
		return
	estado = "pegando_extra"
	_ir(_no_chao(est.ponto_uso()), _pegou_extra.bind(est))


func _pegou_extra(est: VitrineExtras) -> void:
	if not _cliente_valido(["esperando"]):
		_largar_tudo()
		return
	if is_instance_valid(est):
		_olhar(est.global_position)
		_lanche["extra"] = str(est.tirar(cliente.pedido.extra).get("item", ""))
		Visuais.tocar("pegar")
		_mostrar_na_mao()
	_levar_ao_cliente()


func _levar_ao_cliente() -> void:
	if not _cliente_valido(["esperando"]):
		_largar_tudo()
		return
	estado = "levando"
	_tropeco = 1.6 if _erra() else 0.0  # atrapalhado: equilibra a bandeja antes de seguir
	# ainda a caminho da mesa (ou subindo a escada): encontra ele no lugar
	var onde: Vector3 = cliente.assento["pos"] if not cliente.assento.is_empty() and not cliente.sentado else cliente.global_position
	var de := global_position - onde
	de.y = 0
	var alvo := onde + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.8
	_ir(_no_chao(alvo), _entregar)


func _recolher_louca() -> void:
	if is_instance_valid(_louca) and loja.pratos_na_mesa.has(_louca):
		_olhar(_louca.global_position)
		_louca.recolher()
		Carreira.fez(dados, "recolher")
	_louca = null
	estado = "livre"


func _entregar() -> void:
	if _cliente_valido(["esperando"]):
		_olhar(cliente.global_position)
		cliente.receber_lanche(_lanche, float(_lanche.get("gorjeta_mult", 1.0)) * Carreira.mult_gorjeta(dados) * float(trait_dados.get("gorjeta_mult", 1.0)))
		Carreira.fez(dados, "servir")
	_lanche = {}
	_mostrar_na_mao()
	cliente = null
	estado = "livre"
	_proximo_da_bandeja()


func _mostrar_na_mao() -> void:
	if _na_mao != null:
		_na_mao.queue_free()
		_na_mao = null
	if _lanche.is_empty():
		return
	var bandeja := _ferramenta_na_mao("esquerdo")
	if bandeja != null and _na_mao_id["esquerdo"] == "bandeja_garcom":
		# o lanche vai em cima da bandeja (e a bandeja balança junto com o braço)
		_na_mao = Node3D.new()
		var lv := LancheVisual.criar_do(_lanche)
		lv.scale = Vector3.ONE * 0.42
		_na_mao.add_child(lv)
		if str(_lanche.get("bebida", "")) != "" and not _lanche.has("embalagem"):
			var cbb := MaquinaBebida.copo(str(_lanche["bebida"]))
			cbb.scale = Vector3.ONE * 0.42
			cbb.position = Vector3(0.11, 0, 0.04)
			_na_mao.add_child(cbb)
		if str(_lanche.get("extra", "")) != "" and not _lanche.has("embalagem"):
			var exb := Extras.visual(str(_lanche["extra"]))
			exb.scale = Vector3.ONE * 0.5
			exb.position = Vector3(-0.11, 0, 0.04)
			_na_mao.add_child(exb)
		for k in _mais.size():  # os pratos das próximas mesas, um em cada bandeja de cima
			var andar := Ferramentas.inteira("bandeja_garcom")
			andar.position.y = (k + 1) * 0.2
			_na_mao.add_child(andar)
			var outro := LancheVisual.criar_do(_mais[k])
			outro.scale = Vector3.ONE * 0.42
			outro.position.y = (k + 1) * 0.2 + 0.03
			_na_mao.add_child(outro)
		_na_mao.position = Vector3(0, 0.035, 0)
		bandeja.add_child(_na_mao)
		_na_mao.scale = Vector3.ONE * 0.3
		_na_mao.create_tween().tween_property(_na_mao, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	_na_mao = Node3D.new()
	var v := LancheVisual.criar_do(_lanche)
	v.scale = Vector3.ONE * 0.5
	_na_mao.add_child(v)
	if str(_lanche.get("bebida", "")) != "" and not _lanche.has("embalagem"):
		var cb := MaquinaBebida.copo(str(_lanche["bebida"]))
		cb.scale = Vector3.ONE * 0.5
		cb.position = Vector3(0.16, 0, 0)
		_na_mao.add_child(cb)
	if str(_lanche.get("extra", "")) != "" and not _lanche.has("embalagem"):
		var ex := Extras.visual(str(_lanche["extra"]))
		ex.scale = Vector3.ONE * 0.6
		ex.position = Vector3(-0.16, 0, 0)
		_na_mao.add_child(ex)
	_na_mao.position = Vector3(0.0, 0.85, -0.35)
	add_child(_na_mao)


# --- Zelador ----------------------------------------------------------------------

func _zelar(andando: bool) -> void:
	match estado:
		"livre":
			_rotulo.text = _titulo()
			if andando:
				return
			if _lixo_pra_tirar():
				return
			var s := _sujeira_mais_perto()
			if _catar_na_areia(s) or s == null and _limpar_bancada():
				return
			if s != null:
				_sujeira = s
				s.set_meta("zelador", self)
				estado = "indo_varrer"
				var de := global_position - s.global_position
				de.y = 0
				_ir(_no_chao(s.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.55),
					_comecar_a_varrer)
			elif global_position.distance_to(posto()) > 0.3:
				_ir(posto(), Callable(), true)
		"indo_varrer":
			_rotulo.text = _titulo()
			if not is_instance_valid(_sujeira) or not loja.sujeiras.has(_sujeira):
				_largar_tudo()
		"indo_catar":
			_rotulo.text = _titulo()
			if not is_instance_valid(_lixo) or _lixo.is_queued_for_deletion() or not andando and _tempo <= -8.0:
				_lixo = null  # alguém catou antes
				estado = "livre"
		"indo_cesto":
			_rotulo.text = _titulo()
			if not andando and _tempo <= -8.0:
				_largar_tudo()
		"jogando_lixo":
			if _tempo <= 0.0:
				_jogar_punhado()
		"limpando_bancada":
			_rotulo.text = _titulo()
			if not is_instance_valid(_bancada) or _bancada.suja <= 0.0 or not andando and _tempo <= -8.0:
				_bancada = null
				estado = "livre"
		"varrendo", "esfregando":
			if not is_instance_valid(_sujeira) or not loja.sujeiras.has(_sujeira):
				_largar_tudo()
			elif _tempo <= 0.0:
				# zelador profissional: a pá recolhe (nada de sair voando); a mancha some no pano
				var esfregou := estado == "esfregando"
				loja.sujeira_limpa(_sujeira, self, "esfregada" if esfregou else "pa")
				Carreira.fez(dados, "esfregar" if esfregou else "varrer")
				_sujeira = null
				estado = "livre"
				_guardar_balde(-1.0)  # o balde vai embora; a placa fica até o chão secar
				_ferramentas_de_sempre()
				if esfregou and is_instance_valid(_placa):
					estado = "secando"
					_tempo = 3.0 * Carreira.mult_oficio(dados, "organizacao")
		"secando":
			# espera o chão secar do lado e depois vai buscar a placa
			if _tempo <= 0.0:
				if not is_instance_valid(_placa):
					estado = "livre"
					return
				estado = "buscando_placa"
				_tempo = 0.0
				var de := global_position - _placa.global_position
				de.y = 0
				_ir(_no_chao(_placa.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.45),
					_pegar_placa)
		"buscando_placa", "levando_placa":
			if not andando and _tempo <= -8.0:
				_largar_tudo()  # travou no caminho: desiste
		"borrifando":
			if not is_instance_valid(_sujeira) or not loja.sujeiras.has(_sujeira):
				_largar_tudo()
			elif _tempo <= 0.0:
				estado = "esfregando"
				_tempo = _tempo_de("tempo_varrer", 1.6) * 0.8
		"indo_lixeira", "levando_lixo":
			_rotulo.text = _titulo()
			if not andando and _tempo <= -8.0:
				_largar_tudo()  # travou no caminho: desiste
		"arremessando":
			if _tempo <= 0.0:
				var mao_d := _maos.get("direito") as Node3D
				loja.jogar_saco(mao_d.global_position if mao_d != null else global_position + Vector3(0, 1.2, 0))
				_saco = false
				Carreira.fez(dados, "lixo")
				estado = "livre"
				_ferramentas_de_sempre()


func _sujeira_mais_perto() -> Sujeira:
	var melhor: Sujeira = null
	var menor := INF
	for s in loja.sujeiras:
		if not is_instance_valid(s) or (s.has_meta("zelador") and is_instance_valid(s.get_meta("zelador"))):
			continue
		var d := global_position.distance_to(s.global_position)
		if d < menor:
			menor = d
			melhor = s
	return melhor


func _comecar_a_varrer() -> void:
	if not is_instance_valid(_sujeira) or not loja.sujeiras.has(_sujeira):
		_largar_tudo()
		return
	_olhar(_sujeira.global_position)
	if _sujeira.eh_mancha():
		# placa de piso molhado do lado, balde no chão e o esfregão nas duas mãos
		estado = "esfregando"
		_tempo = _tempo_de("tempo_varrer", 1.6) * 2.2 * (0.75 if Ferramentas.tem("mop_microfibra") else 1.0)
		_por_na_mao("direito", "esfregao")
		_por_na_mao("esquerdo", "")
		_placa = loja.por_placa_molhado(_sujeira.global_position, 0.0, self)
		_balde_chao = Ferramentas.balde()
		loja.add_child(_balde_chao)
		var pra_mancha := (_sujeira.global_position - global_position) * Vector3(1, 0, 1)
		var lado_balde := pra_mancha.normalized().cross(Vector3.UP) if pra_mancha.length() > 0.01 else global_transform.basis.x
		_balde_chao.global_position = _no_chao(global_position + lado_balde * 0.5 - pra_mancha.normalized() * 0.1)
		_balde_chao.scale = Vector3.ONE * 0.2
		_balde_chao.create_tween().tween_property(_balde_chao, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		return
	estado = "varrendo"
	_tempo = _tempo_de("tempo_varrer", 1.6)
	if Ferramentas.tem("aspirador") and not loja.suporte_vassoura_sem("aspirador"):  # se você não está com ele, o zelador usa
		_tempo *= 0.42 if Ferramentas.tem("aspirador_pro") else 0.6
		_por_na_mao("direito", "aspirador")
		_por_na_mao("esquerdo", "")
		Visuais.tocar("liquidificador", -14.0, 1.5)
		return
	if Ferramentas.tem("vassoura_larga"):
		_tempo *= 0.8
	_por_na_mao("direito", "vassoura")
	_por_na_mao("esquerdo", "pa_lixo")
	Visuais.tocar("vassoura")


func _borrifar() -> void:
	var spray := _ferramenta_na_mao("direito")
	if estado == "borrifando" and spray != null:
		var bico := Ferramentas.peca(spray, "bico")
		MaoFerramenta.nevoa(bico if bico != null else spray)


## Pega a placa do chão e leva ela de volta (some quando chega no posto).
func _pegar_placa() -> void:
	if not is_instance_valid(_placa):
		estado = "livre"
		return
	_olhar(_placa.global_position)
	loja.remover_placa(_placa)
	_placa = null
	# o boneco é chibi (a mão fica quase no chão): a placa fechada vai na frente, nas duas mãos
	_soltar_placa_mao()
	_por_na_mao("direito", "")  # a vassoura fica pendurada no carrinho: as duas mãos na placa
	_placa_mao = Ferramentas.modelo("placa_piso_molhado")
	_placa_mao.name = "PlacaNaMao"
	add_child(_placa_mao)
	_placa_mao.position = Vector3(0, 0.12, -0.36)
	_placa_mao.rotation = Vector3(-0.1, PI, 0)
	_placa_mao.scale = Vector3.ONE * 0.3
	_placa_mao.create_tween().tween_property(_placa_mao, "scale", Vector3.ONE * 0.85, 0.22).set_trans(Tween.TRANS_BACK)
	estado = "levando_placa"
	_tempo = 0.0
	_ir(posto(), _guardou_placa, true)


func _guardou_placa() -> void:
	_soltar_placa_mao()
	_ferramentas_de_sempre()
	estado = "livre"


func _soltar_placa_mao() -> void:
	if is_instance_valid(_placa_mao):
		var p := _placa_mao
		var tw := p.create_tween()
		tw.tween_property(p, "scale", Vector3.ONE * 0.05, 0.18)
		tw.tween_callback(p.queue_free)
	_placa_mao = null


## Recolhe o balde; a placa fica mais `segundos` (o chão ainda está molhado) e some.
## Com `segundos` negativo a placa fica no chão (o zelador volta pra buscar).
func _guardar_balde(segundos: float) -> void:
	if is_instance_valid(_balde_chao):
		var b := _balde_chao
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector3.ONE * 0.05, 0.2)
		tw.tween_callback(b.queue_free)
	_balde_chao = null
	if is_instance_valid(_placa) and segundos >= 0.0:
		var p := _placa
		if segundos == 0.0:
			loja.remover_placa(p)
		else:
			get_tree().create_timer(segundos).timeout.connect(loja.remover_placa.bind(p))
		_placa = null


## Vassoura na direita, mão esquerda livre (como o zelador anda pela loja).
func _ferramentas_de_sempre() -> void:
	if funcao() in ["zelador", "auxiliar"]:
		_por_na_mao("direito", "saco_lixo" if _saco else ("vassoura" if funcao() == "zelador" else ""))
		_por_na_mao("esquerdo", "")


## Lixeira cheia: vai tirar o saco e jogar lá fora pela porta. true = saiu pra fazer isso.
func _lixo_pra_tirar() -> bool:
	var livres: Array = loja.lixeiras_cheias().filter(func(l): return not l.has_meta("zelador") or not is_instance_valid(l.get_meta("zelador")) or l.get_meta("zelador") == self)
	if livres.is_empty() or loja.lugar_do_saco().is_empty():
		return false
	var lx: ObjetoLoja = livres[0]
	_cheia = lx
	lx.set_meta("zelador", self)
	estado = "indo_lixeira"
	_tempo = 0.0
	_ir(_ponto_de(lx), _pegar_saco)
	return true


func _pegar_saco() -> void:
	if not is_instance_valid(_cheia):
		_largar_tudo()
		return
	var lx := _cheia
	_cheia = null
	lx.remove_meta("zelador")
	if not lx.cheia():
		_largar_tudo()  # alguém já tirou
		return
	_olhar(lx.global_position)
	lx.tirar_saco()
	_saco = true
	_por_na_mao("direito", "saco_lixo")
	estado = "levando_lixo"
	_tempo = 0.0
	_punhado.clear()  # o que ele tinha na mão foi junto no saco
	_ir(_no_chao(loja.lugar_do_saco()[0]), _arremessar)


func _arremessar() -> void:
	_olhar(loja.lugar_do_saco()[1])
	estado = "arremessando"
	_tempo = 0.35


# --- Areia da praia e bancada (auxiliar do quiosque) -----------------------------------

const PUNHADO := 3


## Lixo na areia: cata até três no caminho e joga na lixeira de uma distância de quem já fez isso muitas vezes.
func _catar_na_areia(chao: Sujeira) -> bool:
	var l: LixoAreia = null
	if _punhado.size() < PUNHADO:
		for x: LixoAreia in loja.lixo_solto():
			if is_instance_valid(x) and not x.is_queued_for_deletion() and (not x.has_meta("zelador") or not is_instance_valid(x.get_meta("zelador")) or x.get_meta("zelador") == self) \
					and (l == null or global_position.distance_squared_to(x.global_position) < global_position.distance_squared_to(l.global_position)):
				l = x
	if l != null and _punhado.is_empty() and chao != null and global_position.distance_to(chao.global_position) < global_position.distance_to(l.global_position):
		return false
	if l != null:
		_lixo = l
		l.set_meta("zelador", self)
		estado = "indo_catar"
		_tempo = 0.0
		var de := (global_position - l.global_position) * Vector3(1, 0, 1)
		_ir(_no_chao(loja.ponto_livre_perto(l.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.5)), _catou_um)
		return true
	if _punhado.is_empty():
		return false
	var cesto: LixeiraPraia = (loja as LojaQuiosque).areia.lixeira_perto(global_position)
	if cesto == null or cesto.cheia():
		return false  # _lixo_pra_tirar já vai lá
	_cheia = cesto
	estado = "indo_cesto"
	_tempo = 0.0
	var de := (global_position - cesto.global_position) * Vector3(1, 0, 1)
	_ir(_no_chao(loja.ponto_livre_perto(cesto.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * clampf(de.length(), 0.9, 2.2))), func():
		if is_instance_valid(_cheia):
			_olhar(_cheia.global_position)
		estado = "jogando_lixo"
		_tempo = 0.4)
	return true


func _catou_um() -> void:
	if is_instance_valid(_lixo) and not _lixo.is_queued_for_deletion():
		_olhar(_lixo.global_position)
		_punhado.append(_lixo.qual)
		(loja as LojaQuiosque).areia.catou(_lixo, self)
		Visuais.tocar_em("pegar", global_position, -8.0)
		Carreira.fez(dados, "varrer")
	_lixo = null
	estado = "livre"


func _jogar_punhado() -> void:
	var cesto := _cheia as LixeiraPraia
	if _punhado.is_empty() or not is_instance_valid(cesto) or cesto.cheia():
		_cheia = null
		estado = "livre"
		return
	var v := ModelosPraia.peca(str(_punhado.pop_front()))
	v.scale = Vector3.ONE * LixoAreia.TAMANHO
	loja.add_child(v)
	PraiaLimpa.voar(v, global_position + Vector3(0, 1.0, 0), cesto.ponto_de_encaixe({}), 0.55, 0.7, func(): if is_instance_valid(cesto): cesto.guardar(1))
	_tempo = 0.45


## Bancada que está pedindo pano e ninguém usando.
func _limpar_bancada() -> bool:
	for o in loja.pecas:
		if is_instance_valid(o) and o is EstacaoChef and (o as EstacaoChef).pede_pano() and (o as EstacaoChef).livre_pra(self) and not o.is_queued_for_deletion():
			_bancada = o
			estado = "limpando_bancada"
			_tempo = 0.0
			_ir(_ponto_de(o), func():
				_por_na_mao("direito", "pano_limpeza")
				_olhar(o.global_position)
				await get_tree().create_timer(_tempo_de("tempo_varrer", 1.6) * 1.6).timeout
				if is_instance_valid(o) and _bancada == o and (o as EstacaoChef).livre_pra(self):
					(o as EstacaoChef).suja = 0.0
					Visuais.tocar_em("limpou", global_position, -8.0)
					Carreira.fez(dados, "esfregar")
				_ferramentas_de_sempre()
				_bancada = null
				if estado == "limpando_bancada":
					estado = "livre")
			return true
	return false


# --- Gerente ----------------------------------------------------------------------

var _caixas: Array = []  # ingredientes das caixas nos braços
var _ronda := 0.0  # segundos até andar de novo pela loja


## Auxiliar do quiosque: repõe a cozinha, limpa o peixe da caixa de gelo, recolhe louça e cuida do chão, nessa ordem.
func _auxiliar(andando: bool) -> void:
	match estado:
		"livre":
			_rotulo.text = _titulo()
			if andando or _ir_repor() or _ir_limpar_peixe():
				return
			if not loja.tem_funcao("garcom") and loja.louca_suja_perto(global_position, self) != null:
				_servir_mesa(andando)  # sem garçom, a louça é com ele (e o prato pronto também)
				return
			if loja.sujeira_no_chao() == 0 and _ir_lavar_louca():
				return
			_zelar(andando)
		"buscando_caixa", "levando_caixa", "repondo":
			_gerenciar(andando)
		"lavando_louca":
			if not andando and _tempo <= 0.0:
				estado = "livre"
		"limpando_peixe":
			_rotulo.text = _titulo() + "\n" + Dados.t("aux_limpando")
			if not andando and _tempo <= 0.0:
				if not Pesca.gelo().is_empty():
					var r := Pesca.limpar(0, "perfeito" if _rng.randf() < 0.004 * Carreira.atributo(dados, "preparo") else "bom")
					Eventos.avisar(Dados.t("aux_limpou", {"n": r[1], "ing": Dados.nome_ingrediente(r[0]).to_lower()}), "bom")
					Carreira.fez(dados, "repor")
				estado = "livre"
		_:
			_zelar(andando)


## Louça na pia e nada mais urgente: lava até quatro e olha em volta de novo.
func _ir_lavar_louca() -> bool:
	if not is_instance_valid(loja.pia) or loja.pia.suja <= 0 or loja.pia.lavando:
		return false
	estado = "lavando_louca"
	_tempo = 9999.0
	_ir(_ponto_de(loja.pia), func():
		_olhar(loja.pia.global_position)
		for k in 4:
			if estado != "lavando_louca" or not is_instance_valid(loja.pia) or loja.pia.suja <= 0 or loja.pia.lavando:
				break
			await loja.pia.lavar(true)
			Carreira.fez(dados, "esfregar")
		_tempo = 0.0)
	return true


func _ir_limpar_peixe() -> bool:
	if Pesca.gelo().is_empty():
		return false
	for o in loja.pecas:
		if is_instance_valid(o) and o is MesaPeixe and not (o as MesaPeixe).em_uso:
			estado = "limpando_peixe"
			_tempo = 9999.0
			_ir(_ponto_de(o), func(): _tempo = _tempo_de("tempo_limpar_peixe", 4.0))
			return true
	return false


func _gerenciar(andando: bool) -> void:
	match estado:
		"livre":
			_rotulo.text = _titulo()
			_ronda -= _dt_rotina
			if andando:
				return
			if _ir_repor() or _ir_acalmar() or _cobrir_balcao() or _receber_turma() or (not loja.tem_funcao("atendente") and _cobrir_entrega()):
				return
			if _ronda <= 0.0 and (Jogo.fase == "aberta" or Jogo.fase == "fechando"):
				_ronda = _rng.randf_range(5.0, 9.0)
				_ir(_ponto_da_ronda(), Callable())
			elif Jogo.fase == "fechada" and global_position.distance_to(posto()) > 0.3:
				_ir(posto(), Callable(), true)
		"buscando_caixa", "levando_caixa":
			_rotulo.text = _titulo() + ("\n" + ", ".join(_caixas.map(func(i): return Dados.nome_ingrediente(i))) if not _caixas.is_empty() else "")
			if not andando and _tempo <= -8.0:
				_largar_tudo()  # travou no caminho: desiste
		"repondo":
			if _tempo <= 0.0:
				for ing in _caixas:
					Jogo.repor_estacao(ing)
					Carreira.fez(dados, "repor")
				dados["repostos"] = int(dados.get("repostos", 0)) + _caixas.size()
				Visuais.tocar("repor", -4.0)
				_caixas.clear()
				_mostrar_caixas()
				estado = "livre"
		"indo_acalmar":
			if not _cliente_valido(["esperando"]):
				_largar_tudo()
			elif not andando and _tempo <= -8.0:
				_largar_tudo()
		"acalmando":
			_rotulo.text = _titulo() + "\n" + Dados.t("gerente_conversa")
			if not _cliente_valido(["esperando"]):
				_largar_tudo()
			elif _tempo <= 0.0:
				# até meia paciência de volta, conforme o jeito com gente
				cliente.paciencia = minf(maxf(cliente.paciencia, 0.0) + cliente.paciencia_max * (0.12 + 0.004 * Carreira.atributo(dados, "atendimento")), cliente.paciencia_max)
				cliente.set_meta("gerente", true)
				Carreira.fez(dados, "conversar")
				cliente = null
				estado = "livre"


## Quanto pode faltar na estação antes de ele repor: quem administra bem se adianta.
func _limite_repor() -> float:
	return Jogo.capacidade_estacao() * (0.2 + 0.004 * Carreira.atributo(dados, "administracao"))


func _proximo_pra_repor() -> String:
	var ing := Jogo.ingrediente_para_repor(_caixas)
	return ing if ing != "" and int(Jogo.estoque_estacao.get(ing, 0)) <= _limite_repor() else ""


func _geladeira() -> ObjetoLoja:
	for p in loja.pecas:
		if is_instance_valid(p) and p is Geladeira:
			return p
	return null


func _ir_repor() -> bool:
	var g := _geladeira()
	if g == null or loja.onde_abastece() == null or _proximo_pra_repor() == "":
		return false
	estado = "buscando_caixa"
	_tempo = 0.0
	_ir(_ponto_de(g), _pegar_caixas)
	return true


## Administração 50 leva duas caixas por viagem; 80, três.
func _pegar_caixas() -> void:
	var adm := Carreira.atributo(dados, "administracao")
	for i in 1 + int(adm >= 50.0) + int(adm >= 80.0):
		var ing := _proximo_pra_repor()
		if ing == "" or not Jogo.tirar_caixa_da_reserva(ing):
			break
		_caixas.append(ing)
	if _caixas.is_empty():
		estado = "livre"
		return
	Visuais.tocar("geladeira_abrindo", -6.0)
	_mostrar_caixas()
	estado = "levando_caixa"
	_tempo = 0.0
	_ir(_ponto_de(loja.onde_abastece()), func():
		estado = "repondo"
		_tempo = _tempo_de("tempo_repor", 1.8) * _caixas.size())


func _mostrar_caixas() -> void:
	if _na_mao != null:
		_na_mao.queue_free()
		_na_mao = null
	_por_na_mao("esquerdo", "bloquinho_pedido" if _caixas.is_empty() else "")
	if _caixas.is_empty():
		return
	_na_mao = Node3D.new()
	for i in _caixas.size():
		var c := Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.32, 0.22, 0.26), {"cor": Color("#B08A5A")})
		c.position.y = 0.23 * i
		_na_mao.add_child(c)
	_na_mao.position = Vector3(0, 0.5, -0.42)
	add_child(_na_mao)


## Cliente esperando com menos de um terço da paciência (uma conversa por cliente).
func _ir_acalmar() -> bool:
	for c in loja.esperando:
		if is_instance_valid(c) and c.estado == "esperando" and not c.has_meta("gerente") and c.paciencia < c.paciencia_max * 0.35:
			cliente = c
			estado = "indo_acalmar"
			_tempo = 0.0
			var de: Vector3 = (global_position - c.global_position) * Vector3(1, 0, 1)
			var alvo: Vector3 = c.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.8
			_ir(loja.ponto_livre_perto(alvo), func():
				if _cliente_valido(["esperando"]):
					_olhar(cliente.global_position)
					estado = "acalmando"
					_tempo = _tempo_de("tempo_conversa", 1.4))
			return true
	return false


## Um ponto livre do salão ou a cozinha, pra passar o olho em tudo.
func _ponto_da_ronda() -> Vector3:
	if _rng.randf() < 0.3 and loja.onde_abastece() != null:
		return _ponto_de(loja.onde_abastece())
	var p: Vector3 = loja.ponto_pedido + loja.frente_balcao * _rng.randf_range(1.2, 3.8) + Vector3(_rng.randf_range(-3.0, 3.0), 0, 0)
	return loja.ponto_livre_perto(p)


# --- Comum ------------------------------------------------------------------------

## Onde cada um fica quando não tem nada pra fazer. Os do mesmo cargo ficam lado a lado.
func posto() -> Vector3:
	var lado: Vector3 = loja.frente_balcao.cross(Vector3.UP)
	match funcao():
		"atendente":
			var atras := _no_chao(loja.ponto_pedido - loja.frente_balcao * 1.5)
			if loja.caixa != null and is_instance_valid(loja.caixa):
				var no_caixa := _no_chao(loja.caixa.global_position - loja.frente_balcao * 0.75)
				var g: Array[Vector3] = loja.guiches()
				var meu := _meu_guiche(g)
				if meu != 1 and g.size() > 1 and loja.nav != null:  # um no caixa, os outros no balcão: um pra cada guichê
					for longe in [1.5, 1.75, 2.0]:
						var p := _no_chao(g[meu] - loja.frente_balcao * longe)
						if loja.nav.livre(p) and p.distance_to(no_caixa) > PASSO_LADO:
							return p
				return no_caixa if meu == 1 or g.size() == 1 and vez() == 0 else posto_ao_lado(no_caixa, lado)
			return posto_ao_lado(atras, lado)
		"garcom":
			var j := loja.janela_entrega() as ObjetoLoja
			if j != null:
				return posto_ao_lado(_lado_salao(j, 1.1), j.global_basis.x)
		"gerente":
			return _no_chao(loja.ponto_pedido + loja.frente_balcao * 1.6 + loja.frente_balcao.cross(Vector3.UP) * 1.4)
		"zelador", "auxiliar":
			if loja.suporte_vassoura != null and is_instance_valid(loja.suporte_vassoura):
				return posto_ao_lado(_no_chao(loja.ponto_da_peca(loja.suporte_vassoura, "ponto_uso")), loja.suporte_vassoura.global_basis.x)
	return posto_ao_lado(_no_chao(loja.ponto_pedido + loja.frente_balcao * 2.5), lado)


## Qual guichê é o dele: quem tem posto fixo fica no mais perto do móvel; os outros, na ordem (o primeiro no caixa).
func _meu_guiche(g: Array[Vector3]) -> int:
	var livres: Array = range(g.size())
	if livres.size() > 1:  # o do caixa é o segundo da lista e o primeiro a ter gente
		livres = [1, 0] + livres.slice(2)
	var equipe: Array = loja.funcionarios_nos.filter(func(f): return is_instance_valid(f) and str(f.dados.get("funcao", "")) == "atendente" and not Carreira.fora(f.dados))
	var fixos: Array = equipe.filter(func(f): return f.meu_posto() != null)
	for f in fixos + equipe.filter(func(x): return not fixos.has(x)):
		if livres.is_empty():
			break
		var i: int = livres[0]
		if fixos.has(f):
			var onde: Vector3 = f.meu_posto().global_position
			for k in livres:
				if g[k].distance_to(onde) < g[i].distance_to(onde) - 0.01:
					i = k
		if f == self:
			return i
		livres.erase(i)
	return 1 if g.size() > 1 else 0


## Ponto na frente da peça, do lado do salão (onde ficam os clientes).
func _lado_salao(obj: Node3D, distancia: float) -> Vector3:
	var frente := obj.global_transform.basis.z.normalized()
	var para_salao: Vector3 = loja.ponto_pedido - obj.global_position
	if frente.dot(para_salao) < 0.0:
		frente = -frente
	return _no_chao(obj.global_position + frente * distancia)


func _olhar(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)


func _largar_tudo() -> void:
	if is_instance_valid(cliente) and estado in ["anotando", "turma", "turma_ali"]:
		cliente.reservado = false
	if is_instance_valid(_pronto_alvo):
		_pronto_alvo.remove_meta("garcom")
	if is_instance_valid(_sujeira):
		_sujeira.remove_meta("zelador")
	if is_instance_valid(_louca):
		_louca.remove_meta("garcom")
	_louca = null
	_guardar_balde(0.0)
	_soltar_placa_mao()
	if is_instance_valid(_cheia) and _cheia.has_meta("zelador") and _cheia.get_meta("zelador") == self:
		_cheia.remove_meta("zelador")
	_cheia = null
	if is_instance_valid(_lixo):
		_lixo.remove_meta("zelador")
	_lixo = null
	_bancada = null
	if _saco:
		loja.jogar_saco(global_position + Vector3(0, 1.0, 0))  # não some com o lixo
	_saco = false
	var m: MaquinaBebida = loja.maquina_do_sabor(cliente.pedido.bebida) if is_instance_valid(cliente) else loja.maquina_bebida
	if _bico >= 0 and is_instance_valid(m):
		m.tirar(_bico)  # copo de pedido abandonado: fora
	_bico = -1
	for ing in _caixas:
		Jogo.devolver_caixa_a_reserva(ing)
	_caixas.clear()
	if funcao() == "gerente":
		_mostrar_caixas()
	for l in _mais:  # os outros pratos voltam pra janela (se alguém ainda espera)
		if _fregues_sentado(int(l.get("numero", 0))) != null:
			loja.deixar_lanche_pronto(l)
	_mais.clear()
	_pronto_alvo = null
	_sujeira = null
	cliente = null
	_lanche = {}
	_mostrar_na_mao()
	_rota.clear()
	estado = "livre"
	_ferramentas_de_sempre()


func _exit_tree() -> void:
	if is_instance_valid(_balde_chao):
		_balde_chao.queue_free()
	if is_instance_valid(_pronto_alvo):
		_pronto_alvo.remove_meta("garcom")


func sabe_fazer(_pedido: Pedido) -> bool:
	return false


# --- Mãos: ferramentas presas no osso e braços animados ------------------------------

func _montar_maos() -> void:
	if _corpo == null:
		return
	for nome_no in ESCONDER_DO_MODELO:
		var n := _corpo.find_child(nome_no, true, false) as Node3D
		if n != null:
			n.visible = false
	var lista := _corpo.find_children("*", "Skeleton3D", true, false)
	if lista.is_empty():
		return
	var sk: Skeleton3D = lista[0]
	_pose = PoseBracos.new()
	_pose.name = "PoseBracos"
	sk.add_child(_pose)
	for lado in PoseBracos.OSSOS:
		var preso := BoneAttachment3D.new()
		preso.name = "Mao_" + lado
		preso.bone_name = PoseBracos.OSSOS[lado]
		sk.add_child(preso)
		var mao := Node3D.new()
		mao.name = "Ponto"
		mao.position = MAO_OSSO[lado]
		preso.add_child(mao)
		_maos[lado] = mao
	match funcao():
		"zelador": _por_na_mao("direito", "vassoura")
		"garcom": _por_na_mao("esquerdo", "bandeja_garcom")
		"atendente", "gerente": _por_na_mao("esquerdo", "bloquinho_pedido")


func _ferramenta_na_mao(lado: String) -> Node3D:
	if not _maos.has(lado):
		return null
	var m: Node3D = _maos[lado]
	return m.get_child(0) as Node3D if m.get_child_count() > 0 else null


## Troca o que está na mão (id da ferramenta, ou "" pra mão vazia), com um pulinho de entrada.
func _por_na_mao(lado: String, id: String) -> void:
	if not _maos.has(lado) or _na_mao_id[lado] == id:
		return
	_na_mao_id[lado] = id
	var m: Node3D = _maos[lado]
	for f in m.get_children():
		f.queue_free()
	if id == "":
		return
	var holder := Node3D.new()
	holder.name = id
	m.add_child(holder)
	var pegada: Array = PEGADA.get(id, [Vector3.ZERO, Vector3.ZERO])
	var modelo := Ferramentas.esfregao() if id == "esfregao" else Ferramentas.inteira(id)
	modelo.rotation = pegada[0]
	modelo.position = pegada[1]
	holder.add_child(modelo)
	var tam := float(ESCALA_NPC.get(id, 1.0))
	holder.scale = Vector3.ONE * 0.3 * tam
	holder.create_tween().tween_property(holder, "scale", Vector3.ONE * tam, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pose dos braços a cada quadro, pelo estado (direções no espaço do personagem, +Z pra frente).
func _animar_bracos() -> void:
	if _pose == null:
		return
	if not _escala_maos_ok and is_inside_tree():
		# a escala do esqueleto (~2×) não pode crescer a ferramenta: dentro da mão é tudo em metros
		_escala_maos_ok = true
		var minha := global_transform.basis.get_scale()
		for lado in _maos:
			var osso := (_maos[lado] as Node3D).get_parent() as Node3D
			var g := osso.global_transform.basis.get_scale()
			(_maos[lado] as Node3D).scale = Vector3(minha.x / g.x, minha.y / g.y, minha.z / g.z)
	var t := _t_anim
	# braço sem ferramenta: solto do lado do corpo, balançando ao andar
	var andando := _com_passo()
	var balanco := sin(t * 8.0) * 0.4 if andando else sin(t * 1.6) * 0.03
	_pose.segurar("direito", Vector3(-0.22, -1.0, -balanco), 1.0)
	_pose.segurar("esquerdo", Vector3(0.22, -1.0, balanco), 1.0)
	match funcao():
		"zelador", "auxiliar":
			if estado in ["arremessando", "jogando_lixo"]:
				_pose.segurar("direito", Vector3(0.0, 0.9, 0.5))  # o braço sobe e solta o saco
			elif _saco:
				_pose.segurar("direito", Vector3(0.05, -1.0, 0.12))
			elif estado == "varrendo":
				# vassourada de um lado pro outro, a pá parada no chão na outra mão
				var lado := sin(t * 7.0)
				_pose.segurar("direito", Vector3(lado * 0.55, -0.72, 0.5))
				_pose.segurar("esquerdo", Vector3(0.1, -0.55, 0.85))
			elif estado == "borrifando":
				var aperta := 0.06 * absf(sin(t * 10.0))
				_pose.segurar("direito", Vector3(0.0, -0.45 - aperta, 1.0))
			elif estado == "esfregando":
				# empurra e puxa o esfregão com as duas mãos, num zigue-zague
				var vai := sin(t * 6.0)
				var lado := sin(t * 3.0) * 0.25
				_pose.segurar("direito", Vector3(lado, -0.75 + vai * 0.12, 0.45 + vai * 0.3))
				_pose.segurar("esquerdo", Vector3(lado + 0.1, -0.55 + vai * 0.1, 0.7 + vai * 0.3))
			elif estado == "limpando_bancada" and not andando:
				_pose.segurar("direito", Vector3(sin(t * 7.0) * 0.4, -0.35, 0.9))
			elif funcao() == "zelador":
				# andando com a vassoura: braço meio pra frente, cabo apoiado
				_pose.segurar("direito", Vector3(0.12, -0.85, 0.35), 0.9)
			if estado == "levando_placa":
				# a placa fechada pendurada na mão, um pouco afastada da perna
				_pose.segurar("esquerdo", Vector3(0.2, -0.25, 1.0))
				_pose.segurar("direito", Vector3(-0.2, -0.25, 1.0))
				if is_instance_valid(_placa_mao):
					_placa_mao.position.y = 0.12 + absf(balanco) * 0.03
		"garcom":
			# bandeja sempre no alto, na altura do ombro; o outro braço livre (ou servindo a bebida)
			_pose.segurar("esquerdo", Vector3(0.2, 0.08 + sin(t * 2.0) * 0.015, 1.0))
			if estado == "servindo":
				_pose.segurar("direito", Vector3(-0.05, -0.2, 1.0))
		"gerente":
			if not _caixas.is_empty():
				_pose.segurar("direito", Vector3(-0.05, -0.25, 1.0))
				_pose.segurar("esquerdo", Vector3(0.05, -0.25, 1.0))
			else:
				_pose.segurar("esquerdo", Vector3(0.3, -0.4, 0.8))
				if estado == "acalmando":
					_pose.segurar("direito", Vector3(-0.3, 0.1 + sin(t * 6.0) * 0.15, 0.8))
		"atendente":
			_pose.segurar("esquerdo", Vector3(0.35, -0.25, 1.0))
			if estado == "anotando":
				# a caneta rabisca: braço direito pequeno vai-e-vem por cima do bloquinho
				_pose.segurar("direito", Vector3(0.18 + sin(t * 13.0) * 0.06, -0.2 + cos(t * 26.0) * 0.03, 1.0))
