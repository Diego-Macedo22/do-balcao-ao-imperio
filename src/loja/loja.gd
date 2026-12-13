class_name Loja
extends Node3D
## A lanchonete jogável: monta o espaço, controla o dia, as filas de clientes, a sujeira e as telas.
## O layout fica aqui no código por enquanto; quando a Marin entregar a loja inteira em .glb,
## os pontos (ponto_cliente, ponto_uso...) passam a vir dos Empties dela.

const PORTA := Vector3(0, 0, 7.0)
const SPAWN := Vector3(0, 0, 11.0)
const PONTO_PEDIDO := Vector3(-3.0, 0, 1.1)
const ESPERA := [Vector3(-1.8, 0, 1.1), Vector3(-0.6, 0, 1.1), Vector3(-1.8, 0, 2.3), Vector3(-0.6, 0, 2.3),
	Vector3(-1.2, 0, 3.5), Vector3(-0.0, 0, 3.5)]
const CAIXA_FRENTE := Vector3(1.3, 0, 1.1)
const ESPACO_FILA := 1.1
## Mundo ajustado aos personagens chibi (~1,4 m): balcão e chapa mais baixos, móveis um pouco menores.
const ALTURA_BALCAO := 0.78
const ESCALA_BALCAO := Vector3(1.0, 0.78 / 1.08, 1.0)  # balcão da Marin tem 1,08 m com o tampo
const ESCALA_CHAPA := Vector3(1.0, 0.78 / 0.94, 1.0)  # chapa: superfície a 0,94 m no modelo
const ESCALA_MOVEL := Vector3(0.85, 0.85, 0.85)
const AREA_SUJEIRA := Rect2(-4.5, 1.8, 9.0, 4.4)  # x, z, largura, profundidade (lado do cliente)

var jogador: Jogador
var chapa: Chapa
var porta: Porta
var caixa: CaixaRegistradora
var suporte_vassoura: SuporteVassoura
var funcionarios_nos: Array = []

var fila_pedido: Array = []
var esperando: Array = []
var fila_caixa: Array = []
var clientes: Array = []
var sujeiras: Array = []
var tickets: Array = []  # pedidos anotados pelo jogador e ainda não entregues

var tempo_dia := 0.0
var _proximo_cliente := 3.0
var _proxima_sujeira := 20.0
var _numero_cliente := 0
var _tempo_caixa_parado := 0.0
var _rng := RandomNumberGenerator.new()

var ui: CanvasLayer
var hud: Hud
var _tela_aberta: Control = null


func _ready() -> void:
	_rng.randomize()
	_montar_ambiente()
	_montar_loja()
	jogador = Jogador.new()
	jogador.name = "Jogador"
	jogador.loja = self
	add_child(jogador)
	jogador.global_position = Vector3(0, 0.05, -3.0)
	jogador.rotation.y = PI  # olhando para o balcão
	for f in Jogo.funcionarios:
		_criar_funcionario(f)
	_montar_ui()
	Eventos.funcionario_contratado.connect(_on_contratado)
	_preparar_dia()


# --- Montagem do espaço --------------------------------------------------------

func _montar_ambiente() -> void:
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9ED8F0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1D6")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	amb.environment = env
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-58, 35, 0)
	sol.light_energy = 0.38
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 18.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sol)


func _objeto(script: GDScript, categoria: String, id: String, pos: Vector3, tam: Vector3,
		opcoes: Dictionary = {}, interagivel: bool = true, rot_y: float = 0.0) -> ObjetoLoja:
	var obj: ObjetoLoja = script.new() if script != null else ObjetoLoja.new()
	obj.montar(self, categoria, id, tam, opcoes, interagivel)
	add_child(obj)
	obj.position = pos
	obj.rotation.y = rot_y
	return obj


func _montar_loja() -> void:
	var piso := Color("#A8916E")
	var parede := Color("#D9C7A6")
	# chão de dentro e calçada de fora
	_objeto(null, "loja", "piso", Vector3(0, -0.2, 1.0), Vector3(12, 0.2, 12), {"cor": piso}, false)
	_objeto(null, "rua", "calcada", Vector3(0, -0.2, 10.0), Vector3(20, 0.2, 6), {"cor": Color("#9A9A9A")}, false)
	# paredes
	_objeto(null, "loja", "parede_fundo", Vector3(0, 0, -5.1), Vector3(12.4, 3.0, 0.2), {"cor": parede}, false)
	_objeto(null, "loja", "parede_esquerda", Vector3(-6.1, 0, 1.0), Vector3(0.2, 3.0, 12.4), {"cor": parede}, false)
	_objeto(null, "loja", "parede_direita", Vector3(6.1, 0, 1.0), Vector3(0.2, 3.0, 12.4), {"cor": parede}, false)
	_objeto(null, "loja", "parede_frente_esq", Vector3(-3.6, 0, 7.1), Vector3(5.2, 3.0, 0.2), {"cor": parede}, false)
	_objeto(null, "loja", "parede_frente_dir", Vector3(3.6, 0, 7.1), Vector3(5.2, 3.0, 0.2), {"cor": parede}, false)
	# pedaço de parede acima da porta (sem ele aparece o céu quando a porta enrola)
	_objeto(null, "loja", "parede_frente_verga", Vector3(0, 2.6, 7.1), Vector3(2.0, 0.4, 0.2), {"cor": parede}, false)
	_objeto(null, "loja", "letreiro", Vector3(0, 3.0, 7.25), Vector3(5.0, 0.8, 0.15),
		{"cor": Tema.LANCHONETE_VERMELHO, "rotulo": Dados.t("titulo_jogo")}, false)
	# limites invisíveis da calçada
	for dados_limite in [[Vector3(0, 0, 13.2), Vector3(20, 3, 0.2)], [Vector3(-10.1, 0, 10), Vector3(0.2, 3, 6)],
			[Vector3(10.1, 0, 10), Vector3(0.2, 3, 6)]]:
		var limite := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = dados_limite[1]
		cs.shape = b
		cs.position.y = 1.5
		limite.add_child(cs)
		add_child(limite)
		limite.position = dados_limite[0]

	porta = _objeto(Porta, "loja", "porta", PORTA, Vector3(2.0, 2.6, 0.15),
		{"cor": Color("#8C8C94"), "rotulo": Dados.t("obj_porta")}) as Porta
	_objeto(null, "loja", "balcao", Vector3(-1.0, 0, 0), Vector3(6.0, ALTURA_BALCAO, 0.7),
		{"cor": Tema.LANCHONETE_VERMELHO, "escala": ESCALA_BALCAO}, false)
	caixa = _objeto(CaixaRegistradora, "loja", "caixa_registradora", Vector3(1.3, ALTURA_BALCAO, 0), Vector3(0.5, 0.32, 0.4),
		{"rotulo": Dados.t("obj_caixa")}) as CaixaRegistradora
	chapa = _objeto(Chapa, "loja", "chapa", Vector3(-2.6, 0, -2.1), Vector3(1.6, ALTURA_BALCAO, 0.8),
		{"rotulo": Dados.t("obj_chapa"), "escala": ESCALA_CHAPA}) as Chapa
	chapa.preparar()
	_objeto(Geladeira, "loja", "geladeira", Vector3(-5.3, 0, -3.9), Vector3(0.85, 1.7, 0.77),
		{"cor": Color("#E8EEF2"), "rotulo": Dados.t("obj_geladeira"), "escala": ESCALA_MOVEL})
	_objeto(Computador, "loja", "mesa_computador", Vector3(3.8, 0, -4.3), Vector3(1.2, 0.68, 0.6),
		{"rotulo": Dados.t("obj_computador"), "escala": ESCALA_MOVEL})
	suporte_vassoura = _objeto(SuporteVassoura, "loja", "suporte_vassoura", Vector3(5.5, 0, -1.5), Vector3(0.4, 0.3, 0.4),
		{"rotulo": Dados.t("obj_vassoura")}) as SuporteVassoura
	suporte_vassoura.preparar()
	for pos in [Vector3(3.9, 0, 3.4), Vector3(3.9, 0, 5.6)]:
		_objeto(null, "loja", "mesa", pos, Vector3(0.85, 0.64, 0.85), {"cor": Tema.MADEIRA, "escala": ESCALA_MOVEL}, false)


func _criar_funcionario(dados_f: Dictionary) -> void:
	var f := Funcionario.new()
	f.name = "Funcionario"
	add_child(f)
	f.preparar(self, dados_f)
	var ponto_uso := Visuais.ponto(chapa, "ponto_uso_2", Vector3(-0.9, 0, 0.85))
	f.global_position = ponto_uso
	f.rotation.y = 0.0  # olhando pra chapa (-Z)
	funcionarios_nos.append(f)


func _on_contratado(dados_f: Dictionary) -> void:
	_criar_funcionario(dados_f)


func _montar_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	hud.loja = self
	ui.add_child(hud)


# --- Dia ------------------------------------------------------------------------

func _preparar_dia() -> void:
	for c in clientes.duplicate():
		c.queue_free()
	clientes.clear()
	fila_pedido.clear()
	esperando.clear()
	fila_caixa.clear()
	tickets.clear()
	for s in sujeiras:
		s.queue_free()
	sujeiras.clear()
	tempo_dia = 0.0
	porta.fechar()
	Eventos.pedidos_mudaram.emit()


func abrir_loja() -> void:
	porta.abrir()
	Visuais.tocar("porta_enrolar")
	_proximo_cliente = 2.0
	_proxima_sujeira = float(Dados.cfg("intervalo_sujeira_segundos", 25))
	Jogo.mudar_fase("aberta")


func hora_do_dia() -> String:
	var abre := float(Dados.cfg("hora_abre", 8))
	var fecha := float(Dados.cfg("hora_fecha", 20))
	var frac := clampf(tempo_dia / float(Dados.cfg("duracao_dia_segundos", 240)), 0.0, 1.0)
	var horas := abre + (fecha - abre) * frac
	return "%02d:%02d" % [int(horas), int(fmod(horas, 1.0) * 60.0) / 10 * 10]


func _process(delta: float) -> void:
	match Jogo.fase:
		"aberta":
			tempo_dia += delta
			_proximo_cliente -= delta
			if _proximo_cliente <= 0.0:
				_proximo_cliente = Jogo.intervalo_clientes() * _rng.randf_range(0.7, 1.3)
				if clientes.size() < int(Dados.cfg("max_clientes_na_loja", 7)):
					_novo_cliente()
			_proxima_sujeira -= delta
			if _proxima_sujeira <= 0.0:
				_proxima_sujeira = float(Dados.cfg("intervalo_sujeira_segundos", 25)) * _rng.randf_range(0.7, 1.3)
				criar_sujeira()
			if tempo_dia >= float(Dados.cfg("duracao_dia_segundos", 240)):
				Jogo.mudar_fase("fechando")
		"fechando":
			if clientes.is_empty():
				_terminar_dia()
	_caixa_automatico(delta)


func _terminar_dia() -> void:
	var n := sujeiras.size()
	if n > 0:
		Jogo.penalizar_reputacao(n * float(Dados.cfg("penalidade_reputacao_sujeira_noite", 0.08)))
	Jogo.mudar_fase("balanco")
	var tela := TelaBalanco.new()
	tela.sujeira_deixada = n
	tela.loja = self
	abrir_tela(tela)


func proximo_dia(balanco: Dictionary) -> void:
	Jogo.fechar_dia(balanco)
	fechar_tela()
	_preparar_dia()


# --- Clientes -----------------------------------------------------------------

func _novo_cliente() -> void:
	_numero_cliente += 1
	var tipos: Dictionary = Dados.clientes["tipos"]
	var total := 0.0
	for k in tipos:
		total += float(tipos[k].get("peso", 1))
	var sorteio := _rng.randf() * total
	var tipo: String = tipos.keys()[0]
	for k in tipos:
		sorteio -= float(tipos[k].get("peso", 1))
		if sorteio <= 0.0:
			tipo = k
			break
	var pedido := Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes)
	var c := Cliente.new()
	c.name = "Cliente%d" % _numero_cliente
	add_child(c)
	c.preparar(self, _numero_cliente, tipo, pedido, _rng)
	# paciência menor quando o preço está alto
	c.paciencia_max /= pow(Jogo.preco_mult, 1.2)
	c.paciencia = c.paciencia_max
	c.global_position = SPAWN + Vector3(_rng.randf_range(-2, 2), 0, 0)
	clientes.append(c)
	fila_pedido.append(c)
	_atualizar_filas()


func _atualizar_filas() -> void:
	for i in fila_pedido.size():
		var c: Cliente = fila_pedido[i]
		c.estado = "balcao" if i == 0 else "fila"
		c.ir_para(PONTO_PEDIDO + Vector3(0, 0, ESPACO_FILA * i))
	for i in esperando.size():
		var c: Cliente = esperando[i]
		var pos: Vector3 = ESPERA[i] if i < ESPERA.size() else ESPERA[-1] + Vector3(0, 0, ESPACO_FILA * (i - ESPERA.size() + 1))
		c.ir_para(pos)
	for i in fila_caixa.size():
		var c: Cliente = fila_caixa[i]
		c.ir_para(CAIXA_FRENTE + Vector3(0, 0, ESPACO_FILA * i))


func quantidade_sujeira() -> int:
	return sujeiras.size()


func cliente_aguardando_anotacao() -> Cliente:
	if fila_pedido.is_empty():
		return null
	var c: Cliente = fila_pedido[0]
	if c.estado == "balcao" and c.chegou() and c.pedido.responsavel == "" and not c.reservado:
		return c
	return null


func anotar_pedido(c: Cliente, quem: String) -> void:
	c.pedido.responsavel = quem
	fila_pedido.erase(c)
	esperando.append(c)
	c.estado = "esperando"
	if quem == "jogador":
		tickets.append(c.pedido)
		Eventos.avisar(Dados.t("aviso_pedido_anotado", {"n": c.numero}))
	Visuais.tocar("anotar")
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func lanche_entregue(c: Cliente, vai_pagar: bool) -> void:
	esperando.erase(c)
	tickets.erase(c.pedido)
	if vai_pagar:
		c.estado = "pagar"
		# recebeu o lanche: ganha fôlego pra ir pagar (senão o apressado dava calote no caminho)
		c.paciencia = maxf(c.paciencia, c.paciencia_max * 0.5)
		fila_caixa.append(c)
	else:
		c.sair()
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func cliente_no_caixa() -> Cliente:
	if fila_caixa.is_empty():
		return null
	var c: Cliente = fila_caixa[0]
	return c if c.chegou() else null


func cobrar() -> void:
	var c := cliente_no_caixa()
	if c == null:
		return
	var valor := float(c.pagamento.get("valor", 0.0))
	var gorjeta := float(c.pagamento.get("gorjeta", 0.0))
	Jogo.receber(valor, "vendas")
	if gorjeta > 0.0:
		Jogo.receber(gorjeta, "gorjetas")
		Eventos.avisar(Dados.t("aviso_recebeu", {"valor": Dados.reais(valor)}) + "  ·  " +
			Dados.t("aviso_gorjeta", {"valor": Dados.reais(gorjeta)}), "bom")
	else:
		Eventos.avisar(Dados.t("aviso_recebeu", {"valor": Dados.reais(valor)}), "bom")
	Visuais.tocar("caixa_registradora")
	fila_caixa.erase(c)
	c.sair()
	_tempo_caixa_parado = 0.0
	if _rng.randf() < float(Dados.cfg("chance_sujeira_por_cliente", 0.5)):
		criar_sujeira()
	_atualizar_filas()


## Com funcionário na equipe, quem espera no caixa por mais de 4 s é cobrado por ele.
func _caixa_automatico(delta: float) -> void:
	if funcionarios_nos.is_empty() or cliente_no_caixa() == null:
		_tempo_caixa_parado = 0.0
		return
	_tempo_caixa_parado += delta
	if _tempo_caixa_parado > 4.0:
		cobrar()


func calote(c: Cliente) -> void:
	Eventos.avisar(Dados.t("aviso_calote"), "ruim")
	fila_caixa.erase(c)
	Jogo.registrar_perda()
	c.sair("falas_calote")
	_atualizar_filas()


func cliente_desistiu(c: Cliente) -> void:
	Eventos.avisar(Dados.t("aviso_cliente_desistiu"), "ruim")
	fila_pedido.erase(c)
	esperando.erase(c)
	tickets.erase(c.pedido)
	Jogo.registrar_perda()
	c.sair("falas_desistiu")
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func cliente_saiu(c: Cliente) -> void:
	clientes.erase(c)
	fila_pedido.erase(c)
	esperando.erase(c)
	fila_caixa.erase(c)


# --- Sujeira e vassoura -------------------------------------------------------

func criar_sujeira() -> void:
	if sujeiras.size() >= int(Dados.cfg("max_sujeiras", 8)):
		return
	var s := Sujeira.new()
	s.name = "Sujeira"
	add_child(s)
	s.preparar(self)
	s.position = Vector3(_rng.randf_range(AREA_SUJEIRA.position.x, AREA_SUJEIRA.end.x), 0.0,
		_rng.randf_range(AREA_SUJEIRA.position.y, AREA_SUJEIRA.end.y))
	sujeiras.append(s)


func sujeira_limpa(s: Sujeira, j: Jogador) -> void:
	sujeiras.erase(s)
	# a parte cômica: a sujeira sai voando longe
	var bola := RigidBody3D.new()
	bola.collision_layer = 0
	bola.collision_mask = 1
	var cs := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.15
	cs.shape = esfera
	bola.add_child(cs)
	var vis := Visuais.placeholder(Vector3(0.3, 0.3, 0.3), {"forma": "capsula", "cor": Color("#5A4632")})
	vis.position.y = -0.15
	bola.add_child(vis)
	add_child(bola)
	bola.global_position = s.global_position + Vector3(0, 0.3, 0)
	var frente := -j.global_transform.basis.z
	var lendaria := _rng.randf() < 0.12
	var forca := 14.0 if lendaria else 5.0
	bola.apply_central_impulse((frente * forca + Vector3(0, forca * 0.9, 0)) * bola.mass)
	bola.angular_velocity = Vector3(_rng.randf_range(-15, 15), _rng.randf_range(-15, 15), 0)
	get_tree().create_timer(3.0).timeout.connect(bola.queue_free)
	if lendaria:
		Eventos.avisar(Dados.t("aviso_sujeira_voou"), "bom")
	Visuais.tocar("vassoura_lancou")
	s.queue_free()


func vassoura_devolvida() -> void:
	suporte_vassoura.devolver()


# --- Telas --------------------------------------------------------------------

func abrir_montagem(p_chapa: Chapa) -> void:
	var tela := TelaMontagem.new()
	tela.chapa = p_chapa
	tela.loja = self
	abrir_tela(tela)


func montagem_aberta() -> bool:
	return _tela_aberta is TelaMontagem


func abrir_computador() -> void:
	var tela := TelaComputador.new()
	tela.loja = self
	abrir_tela(tela)


func abrir_tela(tela: Control) -> void:
	fechar_tela()
	_tela_aberta = tela
	jogador.bloqueado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.mostrar_controles(false)
	ui.add_child(tela)


func fechar_tela() -> void:
	if _tela_aberta != null and is_instance_valid(_tela_aberta):
		_tela_aberta.queue_free()
	_tela_aberta = null
	jogador.bloqueado = false
	hud.mostrar_controles(true)


func tem_tela_aberta() -> bool:
	return _tela_aberta != null and is_instance_valid(_tela_aberta)


func abrir_pausa() -> void:
	var t := TelaPausa.new()
	t.loja = self
	abrir_tela(t)


func _unhandled_input(event: InputEvent) -> void:
	if tem_tela_aberta():
		return
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		abrir_pausa()
	elif event is InputEventMouseButton and event.pressed and not Jogo.usar_toque() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not tem_tela_aberta() and Jogo.fase != "balanco" and is_inside_tree():
			abrir_pausa()
