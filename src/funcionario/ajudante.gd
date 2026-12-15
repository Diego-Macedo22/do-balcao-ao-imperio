class_name Ajudante
extends Funcionario
## Os outros funcionários (modelos da Marin): atendente, garçom e zelador. Andam e se animam como
## o cozinheiro (mesma base), mas cada um tem a sua rotina:
## - atendente: fica atrás do caixa, anota o pedido de quem chega no balcão e passa pro cozinheiro
##   (sem cozinheiro, o pedido vira ticket do jogador, igual a quando o jogador anota);
## - garçom: pega o lanche pronto na janela, serve a bebida pedida na máquina e leva pro cliente;
## - zelador: varre a sujeira do salão (com a vassoura dele, a do suporte continua do jogador).

var _lanche: Dictionary = {}  # garçom: o lanche na mão (com o número do pedido)
var _pronto_alvo: LanchePronto = null
var _bico := -1  # garçom: bico da máquina enchendo a bebida do pedido
var _sujeira: Sujeira = null
var _na_mao: Node3D = null


func funcao() -> String:
	return str(dados.get("funcao", ""))


func _process(delta: float) -> void:
	_tempo -= delta
	var andando := not _rota.is_empty()
	if andando:
		_andar(delta)
	var anim := "andando" if andando else ("pegando" if estado in ["anotando", "varrendo", "servindo"] else "parado")
	Visuais.animar(_corpo, anim)
	if estado == "dormindo":
		_rotulo.text = nome() + "\nZzz"
		if _tempo <= 0.0:
			acordar()
		return
	if estado == "livre" and (Jogo.fase == "aberta" or Jogo.fase == "fechando") \
			and _rng.randf() < float(trait_dados.get("chance_dormir", 0.0)) * delta:
		_largar_tudo()
		estado = "dormindo"
		_tempo = 15.0
		Eventos.avisar(Dados.t("aviso_funcionario_dormiu", {"nome": nome()}), "ruim")
		return
	match funcao():
		"atendente": _atender()
		"garcom": _servir_mesa(andando)
		"zelador": _zelar(andando)


func _tempo_de(chave: String, padrao: float) -> float:
	return float(funcao_dados.get(chave, padrao)) * float(trait_dados.get("tempo_mult", 1.0))


# --- Atendente ------------------------------------------------------------------

func _atender() -> void:
	match estado:
		"livre":
			_rotulo.text = nome()
			if not _rota.is_empty():
				return
			if global_position.distance_to(posto()) > 0.3:
				_ir(posto(), Callable())
				return
			var c: Cliente = loja.cliente_aguardando_anotacao()
			if c != null:
				cliente = c
				cliente.reservado = true
				estado = "anotando"
				_tempo = _tempo_de("tempo_anotar", 1.2)
				_olhar(c.global_position)
		"anotando":
			_rotulo.text = nome() + "\n✎"
			if not _cliente_valido(["balcao"]):
				_largar_tudo()
			elif _tempo <= 0.0:
				cliente.reservado = false
				loja.anotar_pedido(cliente, "atendente")
				cliente = null
				estado = "livre"


# --- Garçom -----------------------------------------------------------------------

func _servir_mesa(andando: bool) -> void:
	match estado:
		"livre":
			_rotulo.text = nome()
			if andando:
				return
			var l := _proximo_lanche_pronto()
			if l != null:
				_pronto_alvo = l
				l.set_meta("garcom", self)
				estado = "buscando"
				_ir(_lado_salao(loja.janela_entrega(), 0.75) if loja.janela_entrega() != null else l.global_position,
					_pegar_da_janela)
			elif global_position.distance_to(posto()) > 0.3:
				_ir(posto(), Callable())
		"buscando":
			_rotulo.text = nome() + "\n…"
			if not is_instance_valid(_pronto_alvo) or not loja.lanches_prontos.has(_pronto_alvo):
				_largar_tudo()  # o jogador pegou antes
		"servindo":
			_rotulo.text = nome() + "\n" + MaquinaBebida.nome(cliente.pedido.bebida if is_instance_valid(cliente) else "")
			var m: MaquinaBebida = loja.maquina_do_sabor(cliente.pedido.bebida) if is_instance_valid(cliente) else null
			if not is_instance_valid(m) or not _cliente_valido(["esperando"]):
				_levar_ao_cliente()
			elif _bico < 0 and not andando:
				var i := m.bico_do_sabor(cliente.pedido.bebida)
				if i >= 0 and m.bicos[i]["no"] == null:
					m.servir(i)
					_bico = i
			elif _bico >= 0 and m.cheio(_bico):
				_lanche["bebida"] = str(m.tirar(_bico).get("sabor", ""))
				_bico = -1
				_mostrar_na_mao()
				_levar_ao_cliente()
		"levando":
			_rotulo.text = nome() + "\n#%d" % int(_lanche.get("numero", 0))
			if not _cliente_valido(["esperando"]):
				_largar_tudo()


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
	return null


func _pegar_da_janela() -> void:
	if not is_instance_valid(_pronto_alvo) or not loja.lanches_prontos.has(_pronto_alvo):
		_largar_tudo()
		return
	_lanche = _pronto_alvo.lanche.duplicate()
	loja.lanche_pronto_retirado(_pronto_alvo)
	_pronto_alvo = null
	Visuais.tocar("pegar")
	cliente = _cliente_do_pedido(int(_lanche.get("numero", 0)))
	if cliente == null:
		_largar_tudo()
		return
	_mostrar_na_mao()
	var m: MaquinaBebida = loja.maquina_do_sabor(cliente.pedido.bebida)
	if cliente.pedido.bebida != "" and str(_lanche.get("bebida", "")) == "" and is_instance_valid(m):
		estado = "servindo"
		_bico = -1
		_ir(Funcionario._no_chao(loja.ponto_da_peca(m, "ponto_uso")), Callable())
	else:
		_levar_ao_cliente()


func _levar_ao_cliente() -> void:
	if not _cliente_valido(["esperando"]):
		_largar_tudo()
		return
	estado = "levando"
	var c := cliente
	var de := global_position - c.global_position
	de.y = 0
	var alvo := c.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.8
	_ir(Funcionario._no_chao(alvo), _entregar)


func _entregar() -> void:
	if _cliente_valido(["esperando"]):
		_olhar(cliente.global_position)
		cliente.receber_lanche(_lanche, float(_lanche.get("gorjeta_mult", 1.0)))
	_lanche = {}
	_mostrar_na_mao()
	cliente = null
	estado = "livre"


func _mostrar_na_mao() -> void:
	if _na_mao != null:
		_na_mao.queue_free()
		_na_mao = null
	if _lanche.is_empty():
		return
	_na_mao = Node3D.new()
	var v := LancheVisual.criar(_lanche.get("ingredientes", []), Jogo.ramo, true)
	v.scale = Vector3.ONE * 0.5
	_na_mao.add_child(v)
	if str(_lanche.get("bebida", "")) != "":
		var cb := MaquinaBebida.copo(str(_lanche["bebida"]))
		cb.scale = Vector3.ONE * 0.5
		cb.position = Vector3(0.16, 0, 0)
		_na_mao.add_child(cb)
	_na_mao.position = Vector3(0.0, 0.85, -0.35)
	add_child(_na_mao)


# --- Zelador ----------------------------------------------------------------------

func _zelar(andando: bool) -> void:
	match estado:
		"livre":
			_rotulo.text = nome()
			if andando:
				return
			var s := _sujeira_mais_perto()
			if s != null:
				_sujeira = s
				s.set_meta("zelador", self)
				estado = "indo_varrer"
				var de := global_position - s.global_position
				de.y = 0
				_ir(Funcionario._no_chao(s.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.55),
					_comecar_a_varrer)
			elif global_position.distance_to(posto()) > 0.3:
				_ir(posto(), Callable())
		"indo_varrer":
			_rotulo.text = nome()
			if not is_instance_valid(_sujeira) or not loja.sujeiras.has(_sujeira):
				_largar_tudo()
		"varrendo":
			if not is_instance_valid(_sujeira) or not loja.sujeiras.has(_sujeira):
				_largar_tudo()
			elif _tempo <= 0.0:
				loja.sujeira_limpa(_sujeira, self)
				_sujeira = null
				estado = "livre"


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
	estado = "varrendo"
	_tempo = _tempo_de("tempo_varrer", 1.6)
	Visuais.tocar("vassoura")


# --- Comum ------------------------------------------------------------------------

## Onde cada um fica quando não tem nada pra fazer.
func posto() -> Vector3:
	match funcao():
		"atendente":
			if loja.caixa != null and is_instance_valid(loja.caixa):
				return Funcionario._no_chao(loja.caixa.global_position - loja.frente_balcao * 0.75)
			return Funcionario._no_chao(loja.ponto_pedido - loja.frente_balcao * 1.5)
		"garcom":
			var j := loja.janela_entrega() as ObjetoLoja
			if j != null:
				return _lado_salao(j, 1.1)
		"zelador":
			if loja.suporte_vassoura != null and is_instance_valid(loja.suporte_vassoura):
				return Funcionario._no_chao(loja.ponto_da_peca(loja.suporte_vassoura, "ponto_uso"))
	return Funcionario._no_chao(loja.ponto_pedido + loja.frente_balcao * 2.5)


## Ponto na frente da peça, do lado do salão (onde ficam os clientes).
func _lado_salao(obj: Node3D, distancia: float) -> Vector3:
	var frente := obj.global_transform.basis.z.normalized()
	var para_salao: Vector3 = loja.ponto_pedido - obj.global_position
	if frente.dot(para_salao) < 0.0:
		frente = -frente
	return Funcionario._no_chao(obj.global_position + frente * distancia)


func _olhar(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)


func _largar_tudo() -> void:
	if is_instance_valid(cliente) and estado == "anotando":
		cliente.reservado = false
	if is_instance_valid(_pronto_alvo):
		_pronto_alvo.remove_meta("garcom")
	if is_instance_valid(_sujeira):
		_sujeira.remove_meta("zelador")
	var m: MaquinaBebida = loja.maquina_do_sabor(cliente.pedido.bebida) if is_instance_valid(cliente) else loja.maquina_bebida
	if _bico >= 0 and is_instance_valid(m):
		m.tirar(_bico)  # copo de pedido abandonado: fora
	_bico = -1
	_pronto_alvo = null
	_sujeira = null
	cliente = null
	_lanche = {}
	_mostrar_na_mao()
	_rota.clear()
	estado = "livre"


func _exit_tree() -> void:
	if is_instance_valid(_pronto_alvo):
		_pronto_alvo.remove_meta("garcom")


func sabe_fazer(_pedido: Pedido) -> bool:
	return false
