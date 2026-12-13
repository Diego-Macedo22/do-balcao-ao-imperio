class_name Cliente
extends StaticBody3D
## Cliente com IA por estados: entrando -> fila -> balcao -> esperando -> pagar -> saindo.
## A loja decide para onde cada um vai (filas); o cliente só anda, perde paciência e reage.

const CORES := ["#D64541", "#4C956C", "#2E7CD6", "#FF7A29", "#6C4BD8", "#146B7A", "#FFC93C", "#7B5EA7"]

var loja: Node = null
var numero := 0
var tipo := "normal"
var dados_tipo: Dictionary = {}
var pedido: Pedido
var estado := "entrando"
var paciencia := 60.0
var paciencia_max := 60.0
var avaliacao: Dictionary = {}
var pagamento: Dictionary = {}
var reservado := false  # funcionário já pegou este cliente

var _rota: Array[Vector3] = []
var _balao: Label3D
var _barra: Label3D
var _fala_temporaria := ""
var _tempo_fala := 0.0
var _passo := 0.0
var _corpo: Node3D
var _animado := false  # o modelo tem esqueleto/animações (senão balança o placeholder)
var _andando := false


func preparar(p_loja: Node, p_numero: int, p_tipo: String, p_pedido: Pedido, rng: RandomNumberGenerator) -> void:
	loja = p_loja
	numero = p_numero
	tipo = p_tipo
	dados_tipo = Dados.clientes["tipos"][tipo]
	pedido = p_pedido
	pedido.numero = numero
	paciencia_max = float(dados_tipo.get("paciencia", 60))
	paciencia = paciencia_max
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	var cor := Color(str(CORES[rng.randi() % CORES.size()]))
	_corpo = Visuais.modelo("personagem", _sortear_modelo(rng), "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": cor})
	_animado = Visuais.animar(_corpo, "parado")
	add_child(_corpo)
	var cabeca := Visuais.placeholder(Vector3(0.36, 0.3, 0.3), {"cor": Color("#E8B796")})
	cabeca.position.y = 1.45
	if _corpo.name == "Placeholder":
		add_child(cabeca)
	else:
		cabeca.free()
	_balao = _criar_label(1.95, 34)
	_barra = _criar_label(1.72, 40)


func _criar_label(altura: float, tamanho_fonte: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.004
	l.font_size = tamanho_fonte
	l.outline_size = 12
	l.width = 520
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position.y = altura
	l.no_depth_test = false
	add_child(l)
	return l


# --- Movimento ----------------------------------------------------------------

func ir_para(destino: Vector3) -> void:
	if not _rota.is_empty() and _rota[-1].is_equal_approx(destino):
		return  # já está indo pra lá
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, destino))


func chegou() -> bool:
	return _rota.is_empty()


func _process(delta: float) -> void:
	_andar(delta)
	_atualizar_paciencia(delta)
	_atualizar_textos(delta)


func _andar(delta: float) -> void:
	if _rota.is_empty():
		_corpo.position.y = 0.0
		if _andando:
			_andando = false
			Visuais.animar(_corpo, "parado")
		# parado na fila/balcão: vira de frente pro balcão
		rotation.y = lerp_angle(rotation.y, loja.angulo_para_balcao(), minf(1.0, delta * 6.0))
		return
	var alvo: Vector3 = _rota[0]
	var d := alvo - global_position
	d.y = 0.0
	var passo := float(dados_tipo.get("velocidade", 1.6)) * delta
	if d.length() <= passo:
		global_position = Vector3(alvo.x, global_position.y, alvo.z)
		_rota.pop_front()
		if _rota.is_empty() and estado == "saindo":
			loja.cliente_saiu(self)
			queue_free()
		return
	global_position += d.normalized() * passo
	rotation.y = atan2(-d.x, -d.z)
	if not _andando:
		_andando = true
		Visuais.animar(_corpo, "correndo" if tipo == "apressado" and estado == "saindo" else "andando")
	if not _animado:
		_passo += delta * 10.0
		_corpo.position.y = absf(sin(_passo)) * 0.05


func _atualizar_paciencia(delta: float) -> void:
	if estado == "saindo" or estado == "entrando":
		return
	var ritmo: float = 1.0 + 0.12 * int(loja.quantidade_sujeira())
	if estado == "pagar":
		ritmo = 0.5
	paciencia -= delta * ritmo
	if paciencia <= 0.0:
		if estado == "pagar":
			loja.calote(self)
		else:
			loja.cliente_desistiu(self)


func _atualizar_textos(delta: float) -> void:
	if _tempo_fala > 0.0:
		_tempo_fala -= delta
		_balao.text = _fala_temporaria
	else:
		match estado:
			"balcao":
				_balao.text = pedido.fala if pedido.responsavel == "" and chegou() else ""
			"esperando":
				_balao.text = "#%d %s" % [numero, pedido.resumo()]
			"pagar":
				_balao.text = "R$ " + Dados.reais(valor_a_pagar())
			_:
				_balao.text = ""
	if estado == "saindo" or estado == "entrando":
		_barra.text = ""
		return
	var frac := clampf(paciencia / paciencia_max, 0.0, 1.0)
	var cheios := int(ceil(frac * 5.0))
	_barra.text = "●".repeat(cheios) + "○".repeat(5 - cheios)
	_barra.modulate = Color("#4CC96F") if frac > 0.5 else (Color("#FFB340") if frac > 0.25 else Color("#FF5A5A"))


func falar(texto: String, segundos: float = 2.5) -> void:
	_fala_temporaria = texto
	_tempo_fala = segundos


# --- Interação com o jogador ---------------------------------------------------

func acao(j: Jogador) -> String:
	match estado:
		"balcao":
			if pedido.responsavel == "" and chegou() and not reservado:
				return Dados.t("acao_anotar")
		"esperando":
			if j.segura("lanche"):
				return Dados.t("acao_entregar")
		"pagar":
			if loja.cliente_no_caixa() == self:
				return Dados.t("acao_cobrar", {"valor": Dados.reais(valor_a_pagar())})
	return ""


func interagir(j: Jogador) -> void:
	match estado:
		"balcao":
			if pedido.responsavel == "" and chegou() and not reservado:
				loja.anotar_pedido(self, "jogador")
		"esperando":
			if j.segura("lanche"):
				receber_lanche(j.esvaziar_mao(), 1.0)
		"pagar":
			loja.cobrar()


func receber_lanche(lanche: Dictionary, gorjeta_mult_extra: float) -> void:
	var ramo_dados := Dados.ramo(Jogo.ramo)
	avaliacao = pedido.avaliar(lanche, ramo_dados, tipo == "exigente")
	var nota := float(avaliacao["nota"])
	pagamento = Pedido.calcular_pagamento(Jogo.preco_receita(pedido.receita), nota,
		paciencia / paciencia_max, float(dados_tipo.get("gorjeta_mult", 1.0)) * gorjeta_mult_extra)
	Jogo.registrar_atendimento(nota)
	var chave := "falas_feliz" if nota >= 4.0 else ("falas_ok" if nota >= 1.5 else "falas_bravo")
	falar(_sortear(chave))
	_andando = false
	Visuais.animar(_corpo, "feliz" if nota >= 4.0 else ("parado" if nota >= 1.5 else "bravo"), "parado")
	loja.lanche_entregue(self, bool(pagamento["paga"]))


func valor_a_pagar() -> float:
	return float(pagamento.get("valor", 0.0)) + float(pagamento.get("gorjeta", 0.0))


func sair(chave_fala: String = "") -> void:
	if chave_fala != "":
		falar(_sortear(chave_fala), 3.0)
		_andando = false
		Visuais.animar(_corpo, "bravo", "andando")
	estado = "saindo"
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, loja.nascer))


## Cliente "normal" sorteia entre as variações que a Marin fez (cliente_normal, _2, _3...).
func _sortear_modelo(rng: RandomNumberGenerator) -> String:
	var base := "cliente_" + tipo
	var opcoes: Array[String] = [base]
	for i in range(2, 10):
		var id := "%s_%d" % [base, i]
		if not ResourceLoader.exists(Visuais.caminho("personagem", id)):
			break
		opcoes.append(id)
	return opcoes[rng.randi() % opcoes.size()]


func _sortear(chave: String) -> String:
	var falas: Array = Dados.clientes.get(chave, ["..."])
	return str(falas[randi() % falas.size()])
