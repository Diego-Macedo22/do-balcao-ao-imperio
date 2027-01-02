class_name Loja
extends Node3D
## A lanchonete jogável: monta o espaço, controla o dia, as filas de clientes, a sujeira e as telas.
## O layout é dado (data/layouts/<ramo>.json ou o save): cada peça vem do catálogo data/construcao.json.
## Filas, balcão e caixa saem dos Empties das peças (ou do padrão do catálogo); clientes andam pela grade
## de navegação (Navegacao), desviando do que bloqueia.

const ESPACO_FILA := 1.1
## Mundo ajustado aos personagens chibi (~1,4 m): balcão e chapa mais baixos (as medidas e
## escalas de cada peça ficam no catálogo data/construcao.json).
const ALTURA_BALCAO := 0.70  # baixo, pra ver o rosto do cliente chibi (era 0,84)
const LIMITE_JOGADOR := 8  # camada de paredes só pro jogador (hoje nenhuma: o mundo é livre)

## Layout em uso: {"lote", "rua", "pecas": [{id, pos, rot}]} (vem do save ou de data/layouts).
var layout: Dictionary = {}
var nav: Navegacao
var _navs_cima: Array[Navegacao] = []  # uma grade por andar de cima (2º, 3º)
var pecas: Array[ObjetoLoja] = []
var porta_entrada := Vector3.ZERO  # onde o cliente cruza a porta (Empty porta_entrada)
var nascer := Vector3(0, 0, 11.0)  # onde o cliente aparece na calçada
var ponto_pedido := Vector3.ZERO
var caixa_frente := Vector3.ZERO
var frente_balcao := Vector3(0, 0, 1)  # direção "pra fora" do balcão (lado do cliente)
var balcao: ObjetoLoja
var _espera: Array[Vector3] = []
var _area_sujeira: Array[Vector3] = []

var jogador: Jogador
var camera_jogo: CameraJogo  # 1ª pessoa, inclinada ou de cima
var chapa: Chapa
var porta: Porta
var caixa: CaixaRegistradora
var suporte_vassoura: SuporteVassoura
var bancada: BancadaMontagem
var lixeira: Lixeira
var pia: Pia
var estufa: Estufa
var recepcao: Recepcao  # grupos que esperam mesa e VIPs
var patio: PatioCarros  # o estacionamento e o terreno em volta (modo Obra → Pátio)
var drive: DriveThru  # os carros da janela do drive-thru (só com ela instalada)
var delivery: Delivery  # pedidos sem cliente, levados pelo entregador (nível 4)
var rival: Rival  # Bigode Lanches, do outro lado da rua (a partir do dia 4)
var fiscal: Fiscal
var _critico_vem := false
var _rush_avisou := false
var _fiscal_avisou := false
var fluxo: Dictionary = {}  # nota do layout da cozinha (FluxoCozinha), refeita quando um móvel muda
var rua: Array = []  # asfalto e meio-fio da loja: com a cidade, a rua de verdade é a dela
var terrenos: TerrenosCidade  # placas de venda, obras e filiais nos lotes da cidade
var cidade: Cidade  # a cidade 2 do Duet em volta (só quando os modelos existem e a config deixa)
var fritadeira: Fritadeira
var fogao: Fogao
var forno_pizza: FornoPizza
var modo_obra: ModoObra = null  # o modo construção visto de cima (ModoObra)
var moto: MotoJogador  # a moto do jogador, pra passear pela cidade
var frete: FreteDaCasa  # o pedido grande que vai de caminhão (null = este negócio não faz)
var van_correio: Node3D  # carro de carga largado na rua: o trânsito contorna
var bancada_pizza: BancadaPizza
var estacao_chef: EstacaoChef
var estacoes: Dictionary = {}  # id da peça -> EstacaoChef (a do Chef e as das Cozinhas do Mundo)
var _avisou_pizza := false
var _avisou_estacao: Array = []
var _avisou_chef := false
var _avisou_viagem := false
var maquina_bebida: MaquinaBebida  # a primeira estação de bebida (compatível com quem só usa uma)
var maquinas_bebida: Array = []  # todas: refrigerante, café, liquidificador
var estacoes_extras: Array = []  # VitrineExtras: estufa de salgados, vitrine de doces, freezer de sorvete
var funcionarios_nos: Array = []
var construcao: Construcao
var entregas: Entregas

var fila_pedido: Array = []
var esperando: Array = []
var dinheiros: Array = []  # DinheiroBalcao esperando o jogador levar pro caixa
var lanches_prontos: Array = []  # LanchePronto que o cozinheiro deixou na janela de entrega
var clientes: Array = []
var sujeiras: Array = []
var tickets: Array = []  # pedidos anotados pelo jogador e ainda não entregues
var pratos_na_mesa: Array = []  # PratoNaMesa: comida servida e louça suja esperando recolher
var _assentos: Dictionary = {}  # "id da peça:lugar" -> Cliente sentado (ou indo sentar)

var tempo_dia := 0.0
var ceu: Ceu
var _proximo_cliente := 3.0
var _proxima_sujeira := 20.0
var hora_da_limpeza := false  # loja vazia depois de fechar: tempo livre pra limpar
var ultima_hora := false  # já avisou que a porta vai fechar
var fecha_em := 0.0  # s até o dia encerrar sozinho (loja vazia e limpa); 0 = quem encerra é a porta
var _numero_cliente := 0
var _rng := RandomNumberGenerator.new()

var ui: CanvasLayer
var hud: Hud
var _tela_aberta: Control = null
var teto: Node3D
var dia_zero: DiaZero  # só no Dia 0 (loja abandonada pra limpar e mobiliar)
const ENERGIA_LAMPADA := 0.85  # à noite sobe, ao meio-dia quase some (Ceu.lampadas)
var _luzes_teto: Array = []  # [OmniLight3D, MeshInstance3D da lâmpada]
var _pocas: PocasDeLuz  # o claro das lâmpadas nos perfis sem luz de verdade
var tutorial: Tutorial  # só na primeira partida
var arremesso: Arremesso  # jogar coisas, bater com a vassoura e o taco
var seguranca: Seguranca  # ladrões, arruaceiros, o Seu Bigode, câmeras e o vigia
var casas: CasasCidade  # onde o personagem mora: portas na cidade e o interior
var guia: Guia  # o navegador: destino, rota pelas ruas, facho e setas no chão
var vida: VidaCidade = null
var sem_rua := false  # enchendo a loja de quem já estava: ninguém vem andando  # trânsito, gente, bichos e praia (só com a cidade ligada)
var mundo_vivo: MundoVivo  # missões na rua, figurinhas e o evento do dia
var ajuda: AjudaCozinha  # quem parou no meio de um pedido vê o próximo passo
var dicas: Dicas  # as de depois: aparecem na hora em que cada coisa acontece
var piso: ObjetoLoja  # chão de dentro (o módulo vem da reforma: piso_<id>)


signal montada
var carga: Carregamento = null  # montando aos poucos, atrás da tela de carregamento (null: tudo de uma vez, como nos testes)
var pronta := false


## Um pedaço da montagem acabou: com a tela de carregamento, a barra anda e o quadro respira. Sem ela, não espera nada.
func respiro(f: float) -> void:
	if carga != null and is_instance_valid(carga):
		await carga.passo("montar", f)


func _ready() -> void:
	_rng.randomize()
	Eventos.fase_mudou.connect(func(_f: String): GuardaRoupa.conferir())
	Eventos.nivel_subiu.connect(func(_n: int): GuardaRoupa.conferir())
	child_entered_tree.connect(_sombra_da_pessoa)
	add_child(SombraContato.Prancha.new())
	_montar_ambiente()
	await _montar_loja()
	await _montar_cidade()
	avaliar_fluxo(false)
	await respiro(0.9)
	construcao = Construcao.new()
	construcao.name = "Construcao"
	construcao.loja = self
	add_child(construcao)
	entregas = Entregas.new()
	entregas.name = "Entregas"
	entregas.loja = self
	add_child(entregas)
	recepcao = Recepcao.new()
	recepcao.loja = self
	add_child(recepcao)
	delivery = Delivery.new()
	delivery.loja = self
	add_child(delivery)
	patio = PatioCarros.new()  # antes do drive-thru: a pista dele passa pela grade do pátio
	patio.loja = self
	add_child(patio)
	drive = DriveThru.new()
	drive.loja = self
	add_child(drive)
	moto = MotoJogador.new()
	moto.loja = self
	add_child(moto)
	if FreteDaCasa.serve(self):
		_montar_frete.call_deferred()
	jogador = Jogador.new()
	jogador.name = "Jogador"
	jogador.loja = self
	add_child(jogador)
	jogador.global_position = Vector3(-1.5, 0.05, -1.0)  # atrás do balcão, entre ele e a cozinha
	jogador.rotation.y = PI  # olhando para o balcão
	camera_jogo = CameraJogo.new()
	camera_jogo.montar(self)
	arremesso = Arremesso.new()
	arremesso.montar(self)
	seguranca = Seguranca.montar(self)
	add_child(seguranca)
	var persp := Perspectiva.new()  # tamanho das coisas em cada vista
	persp.name = "Perspectiva"
	persp.loja = self
	add_child(persp)
	var atendimento := Atendimento.new()  # atender por cima do balcão (e a marca de quem chama)
	atendimento.loja = self
	add_child(atendimento)
	await respiro(0.92)
	FotoFuncionario.fotos.clear()  # a mesma pessoa e a estátua mudam de chapéu de um ramo pro outro: foto nova em cada loja
	Vitrine.fotos.erase("estatua_ouro")
	for f in Jogo.funcionarios:
		_criar_funcionario(f)
		await respiro(0.94)
	_montar_ui()
	await respiro(0.97)
	Eventos.funcionario_contratado.connect(_on_contratado)
	Dados.idioma_mudou.connect(_no_idioma)
	_preparar_dia()
	_retomar_dia()
	mundo_vivo = MundoVivo.new()
	mundo_vivo.loja = self
	add_child(mundo_vivo)
	add_child(QueimaFogos.criar(self))
	add_child(Sucatas.criar(self))
	casas = CasasCidade.new().montar(self)
	add_child(LocaisPesca.new().montar(self))
	if VidaCidade.ligado():
		vida = VidaCidade.new().iniciar(self)
		add_child(vida)
	guia = Guia.new()
	guia.loja = self
	add_child(guia)
	hud.montar_minimapa()
	if Jogo.dia == 0:
		dia_zero = DiaZero.new()
		add_child(dia_zero)
		dia_zero.iniciar(self)
	else:
		_comecar_tutorial()
	get_tree().create_timer(2.5).timeout.connect(avisar_comodo_fechado)
	if DisplayServer.get_name() != "headless":
		add_child(Aquecedor.new().iniciar(self))
	if ModoTeste.ligado():
		add_child(ModoTeste.new().iniciar(self))
	_depois_de_montar()
	if Jogo.dia == 1:
		camera_jogo.trocar(CameraJogo.INCLINADA, true)
	pronta = true
	montada.emit()


## O que o ramo ainda arruma com a loja inteira no lugar.
func _depois_de_montar() -> void:
	pass


var _avisou_comodo := -100000  # ms


## Cômodo sem porta (feito numa versão antiga, ou a porta foi vendida): os clientes não entram, e sem o aviso ninguém sabe por quê.
func avisar_comodo_fechado() -> void:
	var agora := Time.get_ticks_msec()
	if is_inside_tree() and modo_obra == null and agora - _avisou_comodo > 20000 and not Comodos.fechados(self).is_empty():
		_avisou_comodo = agora
		Eventos.avisar(Dados.t("aviso_comodo_fechado"), "ruim")


func _comecar_tutorial() -> void:
	if not Jogo.tutorial_feito and bool(Dados.cfg("tutorial", true)) and not is_instance_valid(tutorial):
		if not Negocio.atual().eh_varejo():
			Escola.matricular()
		tutorial = TutorialVarejo.new() if Negocio.atual().eh_varejo() else Professor.new()
		tutorial.loja = self
		add_child(tutorial)


## A lição da família que está acontecendo agora (null = nenhuma).
func professor() -> Professor:
	return tutorial as Professor if is_instance_valid(tutorial) else null


## Refazer uma lição (TelaAjuda): vem assim que a loja estiver aberta e vazia.
var aula_pedida := ""
var _espera_aula := 0.0  # s com a loja vazia, esperando o jogador ficar livre


## Dia 2 em diante: quando a próxima lição está na hora, a porta segura os outros clientes, a loja esvazia e a visita entra.
## true = segurando a porta.
func _visita_da_familia() -> bool:
	var id := aula_pedida if aula_pedida != "" else Escola.proxima(self) if fracao_do_dia() > 0.08 and fracao_do_dia() < 0.7 else ""
	if id == "" or Negocio.atual().eh_varejo() or jogador.moto != null or not Escola.da_pra_servir(id, self):
		_espera_aula = 0.0
		return false
	if clientes.is_empty() and not tem_tela_aberta():
		_espera_aula += get_process_delta_time()
		# um tempinho pra guardar o dinheiro e largar o que está na mão; passou disso, a visita entra e o professor lembra
		if (dinheiros.is_empty() and jogador.mao_vazia()) or _espera_aula > 8.0:
			_espera_aula = 0.0
			aula_pedida = ""
			comecar_aula([id])
	return true


func comecar_aula(visitas: Array) -> Professor:
	var p := Professor.new()
	p.visitas = visitas
	p.revisao = Jogo.tutorial_feito
	p.loja = self
	tutorial = p
	add_child(p)
	return p


## A visita da família entra na loja (Professor chama).
func chamar_visita(id: String) -> Cliente:
	_numero_cliente += 1
	return _entrar(Escola.pedido(id), "normal", Escola.pessoa(id))


## Acende/apaga as luminárias do teto (Dia 0 começa no escuro). `piscar`: lâmpada velha piscando antes.
func acender_luzes(sim: bool, piscar := false) -> void:
	_por_luzes(sim)
	if sim and piscar and not Acesso.calma:  # lâmpada piscando incomoda quem é sensível
		var tw := create_tween()
		for k in 3:
			tw.tween_callback(_por_luzes.bind(false)).set_delay(0.07 + randf() * 0.1)
			tw.tween_callback(_por_luzes.bind(true)).set_delay(0.05 + randf() * 0.12)


var _luzes_acesas := true


## O perfil gráfico decide se a lâmpada é luz de verdade ou só o claro desenhado (PocasDeLuz): nunca `luz.visible` aqui.
func _por_luzes(sim: bool) -> void:
	_luzes_acesas = sim
	if ceu != null:
		ceu.escuro = 0.0 if sim else 1.0
		ceu.definir_hora(hora_atual())
	for par in _luzes_teto:
		Graficos.ligar_luz(par[0], sim)
	if is_instance_valid(_pocas):
		_pocas.acender(sim)


## Fim do Dia 0: transição pro Dia 1 com a loja montada; a partir daí é o jogo normal (com tutorial).
func concluir_dia_zero() -> void:
	if dia_zero == null:
		return
	var dz := dia_zero
	dia_zero = null
	TransicaoDia.tocar(self, func():
		dz.sair()
		Jogo.layout = layout
		Jogo.concluir_dia_zero()
		refazer_fachada()
		acender_luzes(true)
		_preparar_dia()
		camera_jogo.trocar(CameraJogo.INCLINADA, true),
		[], _comecar_tutorial)


# --- Montagem do espaço --------------------------------------------------------

## Gente também tem sombra de contato no pé (as lâmpadas não fazem sombra).
func _sombra_da_pessoa(no: Node) -> void:
	if no is Cliente or no is Funcionario or no is Fiscal:
		no.add_child(SombraContato.redonda(0.34))


## Onde é "dentro" pra luz do céu.
func area_coberta() -> Rect2:
	return retangulo_lote()


## Onde a equipe deixa as caixas e o prato quando não há janela de entrega.
func onde_abastece() -> ObjetoLoja:
	return bancada


func _montar_ambiente() -> void:
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9ED8F0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# cor e força da ambiente vêm do Ceu, pela hora. Aqui fica o "filme": AgX/ACES lavavam o creme;
	# o filmic com branco alto guarda a cor nas luzes sem estourar.
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_strength = 0.9
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.10
	amb.environment = env
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-58, 35, 0)
	sol.shadow_blur = 1.4  # sombra macia
	sol.shadow_opacity = 0.86
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 18.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sol)
	ceu = Ceu.new()
	add_child(ceu)
	ceu.montar(sol, env)
	ceu.area_dentro = area_coberta()
	ceu.definir_hora(hora_atual())
	var ar := Ar.new()
	ar.praia = Jogo.ramo == "quiosque"
	add_child(ar)


func _montar_loja() -> void:
	# chão de dentro e calçada de fora (por enquanto fixos; piso por célula vem na etapa 3)
	var inicial := Dados.layout_inicial(Jogo.ramo)
	layout = Jogo.layout
	if layout.is_empty() or int(layout.get("versao", 1)) < int(inicial.get("versao", 1)):
		layout = inicial  # save com a loja antiga (antes da loja menor que amplia): começa da nova
	Paredes.arrumar_layout(layout)
	piso = _montar_piso()
	_montar_chao_de_fora()
	var lista: Array = layout.get("pecas", [])
	for i in lista.size():
		colocar_peca(lista[i])
		await respiro(0.5 * i / lista.size())
	if not aberta():
		FrenteDaLoja.garantir(self)
		Paredes.abrir_casca(self)
	refazer_fachada()
	_montar_teto()  # depois das peças: o vão das escadas sai da laje
	_completar_parede_cozinha()
	Paredes.ajustar_pontas(self)
	reconstruir_navegacao()


## Loja sem paredes (o quiosque): o layout é que diz.
func aberta() -> bool:
	return bool(layout.get("aberta", false))


## Calçada, asfalto e o chão do mundo em volta da loja.
func _montar_chao_de_fora() -> void:
	_peca_fixa("rua", "calcada", Vector3(0, -0.2, 10.0), Vector3(20, 0.2, 6), Color("#9A9A9A"))
	rua = [_peca_fixa("rua", "asfalto", Vector3(0, -0.3, 15.6), Vector3(60, 0.2, 5.2), Color("#4A4A50")),
		_peca_fixa("rua", "meio_fio", Vector3(0, -0.3, 13.0), Vector3(60, 0.3, 0.12), Color("#C9C9C9"))]
	# chão do mundo todo (a cidade inteira é andável): um plano sólido logo abaixo da rua, pra ninguém cair no limbo
	var mundo := StaticBody3D.new()
	mundo.name = "ChaoMundo"
	var cs_mundo := CollisionShape3D.new()
	cs_mundo.shape = WorldBoundaryShape3D.new()
	mundo.add_child(cs_mundo)
	mundo.position.y = -0.2
	add_child(mundo)


# --- Tamanho da loja e ampliação (reforma que aumenta o lote) ---------------------------------------

## Paredes de fora que acompanham o lote (posição e tamanho calculados; o layout só diz que existem).
const CASCA := ["parede_fundo", "parede_esquerda", "parede_direita", "parede_frente_esq", "parede_frente_dir"]


func _casca(id: String) -> Array:
	var r := retangulo_lote()
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y
	var z1 := r.end.y
	match id:
		"parede_fundo": return [Vector3((x0 + x1) / 2.0, 0, z0 - 0.1), Vector3(r.size.x + 0.4, 3.0, 0.2)]
		"parede_esquerda": return [Vector3(x0 - 0.1, 0, (z0 + z1) / 2.0), Vector3(0.2, 3.0, r.size.y + 0.4)]
		"parede_direita": return [Vector3(x1 + 0.1, 0, (z0 + z1) / 2.0), Vector3(0.2, 3.0, r.size.y + 0.4)]
		"parede_frente_esq": return [Vector3((x0 - 0.2 - 1.0) / 2.0, 0, z1 + 0.1), Vector3(-1.0 - (x0 - 0.2), 3.0, 0.2)]
		"parede_frente_dir": return [Vector3((x1 + 0.2 + 1.0) / 2.0, 0, z1 + 0.1), Vector3(x1 + 0.2 - 1.0, 3.0, 0.2)]
	return []


func _montar_piso() -> ObjetoLoja:
	var r := retangulo_lote()
	var p := _peca_fixa("loja", "piso", Vector3(r.get_center().x, -0.2, r.get_center().y), Vector3(r.size.x, 0.2, r.size.y),
		Color("#A8916E"), "piso_" + piso_atual())
	_montar_pisos_area.call_deferred()
	return p


# --- Pátio e pisos por área (modo obra) ------------------------------------------------

var _pisos_area: Array = []


## Faixa da calçada na frente da loja onde dá pra pôr mesas depois da missão do pátio.
func retangulo_patio() -> Rect2:
	var r := retangulo_lote()
	var cfg_p: Dictionary = Dados.construcao.get("obra", {}).get("patio", {})
	return Rect2(r.position.x, r.end.y + float(cfg_p.get("afastamento", 0.4)), r.size.x, float(cfg_p.get("fundo", 2.4)))


func tem_patio() -> bool:
	return Obra.liberado("patio")


func no_patio(p: Vector2) -> bool:
	return tem_patio() and retangulo_patio().has_point(p)


## Pinta o chão de um retângulo (x, z) com outro piso. Fica por cima do piso da loja.
func pintar_piso(area: Rect2, id_piso: String) -> bool:
	var dentro := area.intersection(retangulo_lote())
	if tem_patio():
		var no_p := area.intersection(retangulo_patio())
		if dentro.get_area() <= 0.0 or no_p.get_area() > dentro.get_area():
			dentro = no_p
	if dentro.get_area() < 0.2:
		return false
	PisosLoja.pintar(self, PisosLoja.do_retangulo(dentro), id_piso)
	return true


func _montar_pisos_area() -> void:
	for n in _pisos_area:
		if is_instance_valid(n):
			n.queue_free()
	_pisos_area.clear()
	var paredes := Paredes.trechos(self, 0.0)
	var por_cima := PisosLoja.juntar(PisosLoja.grade(self), self)  # save antigo tinha um retângulo por cima do outro
	for e: Dictionary in por_cima:
		var a: Array = e["r"]
		var r := PisosLoja.aparar(self, Rect2(a[0], a[1], a[2], a[3]), paredes)
		if r.size.x < 0.05 or r.size.y < 0.05:
			continue
		var no := _peca_fixa("loja", "piso_area", Vector3(r.get_center().x, -0.194, r.get_center().y), Vector3(r.size.x, 0.2, r.size.y),
			Color("#A8916E"), "piso_" + str(e["piso"]))
		no.collision_layer = 0
		_pisos_area.append(no)


## A parede que separa a cozinha do salão vai de uma parede de fora à outra: com a loja maior,
## os módulos que faltam nas pontas entram sozinhos.
## Linha (z) da parede entre a cozinha e o salão. O jogador pode empurrar (PC → Reforma) ou mexer módulo a módulo.
func z_cozinha() -> float:
	return float(layout.get("z_cozinha", -1.8))


## Põe os módulos que faltam na parede da cozinha, só nas colunas fora de `ja_tinha` (x mín/máx do lote
## antigo): o que o jogador tirou ou mudou de lugar não volta sozinho.
func _completar_parede_cozinha(ja_tinha := Vector2(INF, -INF)) -> void:
	if ja_tinha.x == INF:
		if bool(layout.get("cozinha_completa", false)):
			return
		layout["cozinha_completa"] = true
	var z_fileira := z_cozinha()
	var r := retangulo_lote()
	var ocupados := {}
	for obj in pecas:
		if is_instance_valid(obj) and absf(obj.position.z - z_fileira) < 0.05 and obj.position.y < 0.1:
			ocupados[roundi(obj.position.x)] = true
	var x := r.position.x + 0.5
	while x < r.end.x:
		var dentro_antigo := x > ja_tinha.x and x < ja_tinha.y
		if not ocupados.has(roundi(x)) and not dentro_antigo:
			var d := {"id": "parede", "pos": [x, 0, z_fileira]}
			(layout["pecas"] as Array).append(d)
			colocar_peca(d)
		x += 1.0


## Peças da parede da cozinha (módulos, janela, porta e o que estiver preso nela).
func _fileira_cozinha() -> Array:
	var r := []
	for obj in pecas:
		if not is_instance_valid(obj) or obj.id_peca in CASCA:
			continue
		var cat := Dados.peca(obj.id_peca)
		var dz := absf(obj.position.z - z_cozinha())
		if (dz < 0.05 and str(cat.get("categoria", "")) == "construcao") or (dz < 0.3 and bool(cat.get("na_parede", false))):
			r.append(obj)
	return r


## Empurra a parede da cozinha inteira (estilo The Sims): dz < 0 diminui a cozinha, dz > 0 aumenta
## (o salão encolhe). Devolve "" se deu, senão a chave do motivo.
func motivo_mover_parede_cozinha(dz: float) -> String:
	var novo := z_cozinha() + dz
	var r := retangulo_lote()
	var cfg_obra: Dictionary = Dados.construcao.get("obra", {})
	if novo < r.position.y + float(cfg_obra.get("cozinha_min", 1.6)) or novo > r.end.y - float(cfg_obra.get("salao_min", 5.0)):
		return "motivo_parede_limite"
	var fileira := _fileira_cozinha()
	var coladas := Paredes.encostadas(self, true, z_cozinha())
	if not Paredes.pode_seguir(coladas, z_cozinha(), novo):
		return "motivo_parede_encolhe"
	fileira.append_array(coladas.map(func(e): return e["obj"]))
	for obj in pecas:
		if not is_instance_valid(obj) or obj in fileira or obj.id_peca in CASCA or obj.position.y > 0.3 \
				or Construcao.nao_ocupa_chao(obj.id_peca):
			continue
		var meia := Vector2(obj.tamanho.x, obj.tamanho.z) / 2.0
		var giro := obj.rotation.y
		var ext_z := absf(cos(giro)) * meia.y + absf(sin(giro)) * meia.x
		if absf(obj.position.z - novo) < ext_z + 0.1:
			return "motivo_parede_movel"
	return ""


func mover_parede_cozinha(dz: float) -> bool:
	if motivo_mover_parede_cozinha(dz) != "":
		return false
	var preco := float(Dados.construcao.get("obra", {}).get("preco_empurrar", 100))
	if not Jogo.gastar(preco, "compras"):
		return false
	var coladas := Paredes.encostadas(self, true, z_cozinha())
	for obj in _fileira_cozinha():
		obj.position.z += dz
		_atualizar_dados_peca(obj)
	Paredes.seguir(self, coladas, z_cozinha(), z_cozinha() + dz)  # parede de cômodo encostada cresce ou encolhe com ela
	layout["z_cozinha"] = snappedf(z_cozinha() + dz, 0.01)
	Efeitos.poeira(self, Vector3(0, 0, z_cozinha()))
	Visuais.tocar("estrela_charme")
	layout_mudou()
	return true


func _atualizar_dados_peca(o: ObjetoLoja) -> void:
	if not o.has_meta("dados"):
		return
	var d: Dictionary = o.get_meta("dados")
	d["pos"] = [snappedf(o.global_position.x, 0.01), snappedf(o.global_position.y, 0.01), snappedf(o.global_position.z, 0.01)]
	d["giro"] = snappedf(rad_to_deg(o.rotation.y), 0.1)
	d.erase("rot")


## Próxima ampliação ({lote, preco, nivel}) ou {} se já está no tamanho máximo.
func proxima_ampliacao() -> Dictionary:
	var lista: Array = Dados.layout_inicial(Jogo.ramo).get("ampliacoes", [])
	var i := int(layout.get("ampliacao", 0)) + 1
	return lista[i] if i < lista.size() else {}


## Compra a próxima ampliação: as paredes de fora andam pros lados, o piso e o forro crescem.
func ampliar() -> bool:
	var prox := proxima_ampliacao()
	if prox.is_empty() or Progressao.nivel_de_ampliar() < int(prox.get("nivel", 1)) or not Jogo.gastar(float(prox.get("preco", 0)), "compras"):
		return false
	var antes := retangulo_lote()
	var na_casca := Paredes.aberturas_da_casca(self)
	var nas_bordas := [Paredes.encostadas(self, false, antes.position.x), Paredes.encostadas(self, false, antes.end.x), Paredes.encostadas(self, true, z_cozinha())]
	layout["ampliacao"] = int(layout.get("ampliacao", 0)) + 1
	layout["lote"] = (prox["lote"] as Dictionary).duplicate(true)
	# a loja cresce pra trás também: a cozinha fica mais funda e tudo dela vai junto com a parede do fundo
	var dz := retangulo_lote().position.y - antes.position.y
	if absf(dz) > 0.01:
		for obj in pecas:
			if is_instance_valid(obj) and not obj.id_peca in CASCA and obj.position.z < z_cozinha() - 0.05:
				obj.position.z += dz
				_atualizar_dados_peca(obj)
	for obj in pecas.duplicate():
		if is_instance_valid(obj) and obj.id_peca in CASCA:
			pecas.erase(obj)
			obj.queue_free()
			colocar_peca(obj.get_meta("dados"))
	Paredes.levar_na_casca(self, na_casca)
	piso.queue_free()
	piso = _montar_piso()
	teto.queue_free()
	_luzes_teto.clear()
	_montar_teto()
	_completar_parede_cozinha(Vector2(antes.position.x, antes.end.x))
	# parede que encostava na de fora chega até a nova (senão o cômodo ficava aberto); na cozinha, até a parede que ficou
	var depois := retangulo_lote()
	Paredes.seguir(self, nas_bordas[0].filter(func(e): return not e["obj"] in _fileira_cozinha()), antes.position.x, depois.position.x)
	Paredes.seguir(self, nas_bordas[1].filter(func(e): return not e["obj"] in _fileira_cozinha()), antes.end.x, depois.end.x)
	Paredes.seguir(self, nas_bordas[2].filter(func(e): return e["na_b"] and absf(dz) > 0.01), z_cozinha() + dz, z_cozinha())
	Paredes.ajustar_pontas(self)
	refazer_fachada()
	reconstruir_navegacao()
	Visuais.tocar("estrela_charme")
	Eventos.avisar(Dados.t("aviso_ampliou"), "bom")
	Progressao.ganhar("ampliar", 1, str(layout["ampliacao"]))
	layout_mudou()
	return true


## Altura do asfalto na frente da loja: o da cidade fica mais baixo que o provisório.
func altura_rua() -> float:
	return Cidade.ALTURA_RUA if cidade != null else -0.1


## Altura do chão nesse ponto (calçada, asfalto, gramado...), pra deixar coisas apoiadas nele.
func altura_do_chao(p: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var y := Chao.altura(get_world_3d().direct_space_state, p, 1.2, -3.0)
	return y if not is_nan(y) else 0.0


func _montar_cidade() -> void:
	if not bool(Dados.cfg("cidade", {}).get("ligada", true)) or not Cidade.disponivel():
		return
	cidade = Cidade.new()
	add_child(cidade)
	await cidade.montar()
	for r in rua:
		(r as ObjetoLoja).visual.visible = false  # o chão continua (o caminhão conta com ele)
	ceu.aumentar(float(Dados.cfg("cidade", {}).get("ceu", 16.0)))
	terrenos = TerrenosCidade.new()
	add_child(terrenos)
	terrenos.montar(self)


## Teto: laje por fora (com beiral), forro claro por dentro e luminárias acesas.
## Some sozinho quando a câmera está acima dele (câmeras de cima, prints, construção vista de cima).
func _montar_teto() -> void:
	teto = Node3D.new()
	teto.name = "Teto"
	add_child(teto)
	var lote := retangulo_lote().grow(0.2)  # por fora das paredes
	var centro := Vector3(lote.get_center().x, 0, lote.get_center().y)
	if tem_andar2():
		for n in range(1, andares() + 1):
			_montar_laje(n)
	else:
		var laje := ObjetoLoja.new()
		laje.montar(self, "loja", "teto", Vector3(lote.size.x + 0.5, 0.18, lote.size.y + 0.5), {"cor": Color("#8E3B32")}, false)
		laje.collision_layer = 0  # nada colide com o teto (o jogador nunca chega lá)
		teto.add_child(laje)
		laje.position = centro + Vector3(0, 3.0, 0)
		# teto sólido (pedido do Diego, 18/12): o modelo é de uma face só e, visto do sol, sumia da sombra;
		# com sombra dos dois lados a luz do sol não atravessa mais pra dentro
		for g in laje.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var dentro := retangulo_lote()
	_montar_forro(dentro)
	# luminárias: salão (2), balcão e cozinha, espalhadas pela largura da loja
	var q := dentro.size.x / 4.0
	var bulbos: Array = []
	for p in [Vector3(-q, 0, 3.8), Vector3(q, 0, 3.8), Vector3(0, 0, 0.2), Vector3(-q, 0, -3.0), Vector3(q, 0, -3.0)]:
		var lum := Node3D.new()
		lum.name = "Luminaria"
		var v := Visuais.modelo("loja", "luminaria_teto", "roupas" if Jogo.ramo in ["salao", "correios"] else Jogo.ramo, Vector3(0.5, 0.08, 0.5), {"forma": "cilindro", "cor": Color("#FFF6D8")})
		var pendente := v.name != "Placeholder"
		v.position.y = -0.72 if pendente else -0.08  # a da Marin é pendente: o fio sobe até o forro
		lum.add_child(v)
		var mi := v.find_child("*", true, false)
		if mi is MeshInstance3D and not pendente:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("#FFF6D8")
			m.emission_enabled = true
			m.emission = Color("#FFE9B0")
			m.emission_energy_multiplier = 1.4
			(mi as MeshInstance3D).material_override = m
		var luz := OmniLight3D.new()
		luz.position.y = -0.9 if pendente else -0.3
		luz.omni_range = 6.5
		luz.light_energy = ENERGIA_LAMPADA * (ceu.lampadas if ceu != null else 1.0)
		luz.omni_attenuation = 1.3
		luz.light_color = Forro.cor_da_lampada(Jogo.ramo)
		luz.light_specular = 1.0  # o piso encerado devolve a lâmpada
		PortalCidade.so_na_loja(luz)
		lum.add_child(luz)
		_luzes_teto.append([luz, mi])
		teto.add_child(lum)
		lum.position = p + Vector3(0, 2.94, 0)
		bulbos.append(lum.position + Vector3(0, -0.66 if pendente else -0.1, 0))
		Graficos.ligar_luz(luz, _luzes_acesas)
	_pocas = PocasDeLuz.new()
	teto.add_child(_pocas)
	_pocas.montar(bulbos, 2.95)
	_pocas.definir_cor(Forro.cor_da_lampada(Jogo.ramo))
	_pocas.definir_forca(ceu.lampadas if ceu != null else 1.0)
	_pocas.acender(_luzes_acesas)


# --- 2º andar (pedido do Diego, 20/12) -------------------------------------------------
## Liberado pela missão "Laje" da Dona Neide: o teto vira chão (laje andável a ALTURA_ANDAR), com
## guarda-corpo na beirada e o vão aberto em cima de cada escada. Cliente e equipe sobem de escada ou de elevador
## (`caminho` junta os andares e escolhe o que cansa e demora menos).

const ALTURA_ANDAR := 3.18
const COR_LAJE := Color("#CFC4B4")


var _assinatura_escadas := ""


## Escada e elevador sempre na grade de 1 m do lote (o vão da laje é feito de células de 1 m) e girados de 90 em 90.
func encaixar_escada(xf: Transform3D, id := "escada") -> Transform3D:
	var r := retangulo_lote()
	var giro := snappedf(xf.basis.get_euler().y, PI / 2.0)
	var e: Dictionary = Dados.peca(id)
	var t: Array = e.get("tamanho", [1, 3.18, 4])
	var em_z := absf(sin(giro)) < 0.5
	var sx: float = t[0] if em_z else t[2]
	var sz: float = t[2] if em_z else t[0]
	var p := xf.origin
	p.x = roundf(p.x - r.position.x - sx / 2.0) + r.position.x + sx / 2.0
	p.z = roundf(p.z - r.position.y - sz / 2.0) + r.position.y + sz / 2.0
	p.y = 0.0 if id == "elevador" else ALTURA_ANDAR * andar_de(p.y)
	return Transform3D(Basis(Vector3.UP, giro), p)


func tem_andar2() -> bool:
	return Obra.liberado("andar2")


## Quantas lajes a loja tem em cima do térreo (0 a 3).
func andares() -> int:
	return 0 if not tem_andar2() else (1 if not Obra.liberado("andar3") else (2 if not Obra.liberado("andar4") else 3))


## Em que andar está quem tem os pés em `y` (0 = térreo).
func andar_de(y: float) -> int:
	return clampi(floori((y + 0.8) / ALTURA_ANDAR), 0, andares())


## Altura do chão no andar onde está o ponto (térreo 0; 2º andar ALTURA_ANDAR...).
func chao_em(p: Vector3) -> float:
	return ALTURA_ANDAR * andar_de(p.y)


func escadas() -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and o is Escada)


## O que atravessa a laje `n`: as escadas do andar de baixo e os elevadores.
func passagens(n := 1) -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and (o is Elevador or (o is Escada and andar_de(o.position.y) == n - 1)))


## Células de 1 m do lote (a partir do canto) que ficam embaixo de uma escada ou elevador: viram o vão da laje `n`.
func _celulas_vao(n := 1) -> Dictionary:
	var r := retangulo_lote()
	var vao := {}
	if not tem_andar2():
		return vao
	for e in passagens(n):
		var em_z := absf(sin(e.rotation.y)) < 0.5
		var meia := Vector2(e.tamanho.x, e.tamanho.z) / 2.0 if em_z else Vector2(e.tamanho.z, e.tamanho.x) / 2.0
		for i in int(r.size.x):
			for k in int(r.size.y):
				var c := Vector2(r.position.x + 0.5 + i, r.position.y + 0.5 + k)
				if absf(c.x - e.position.x) < meia.x and absf(c.y - e.position.z) < meia.y:
					vao[Vector2i(i, k)] = true
	return vao


## Laje andável em faixas (uma por fileira de 1 m, quebrada no vão), mais a borda por cima das paredes
## de fora e o guarda-corpo em volta.
func _montar_laje(n: int) -> void:
	var r := retangulo_lote()
	var corpo := StaticBody3D.new()
	corpo.name = "Laje" if n == 1 else "Laje%d" % n
	corpo.set_meta("andar", n)
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	teto.add_child(corpo)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR_LAJE
	mat.roughness = 0.95
	var malhas := {}  # material -> SurfaceTool
	var vao := _celulas_vao(n)
	var esp := 0.18
	var y := ALTURA_ANDAR * n - esp / 2.0
	for k in int(r.size.y):
		var i := 0
		while i < int(r.size.x):
			if vao.has(Vector2i(i, k)):
				i += 1
				continue
			var ini := i
			while i < int(r.size.x) and not vao.has(Vector2i(i, k)):
				i += 1
			_bloco_laje(corpo, malhas, Vector3(i - ini, esp, 1.0), Vector3(r.position.x + (ini + i) / 2.0, y, r.position.y + k + 0.5), mat)
	var b := 0.45  # borda por cima das paredes de fora
	_bloco_laje(corpo, malhas, Vector3(r.size.x + 2 * b, esp, b), Vector3(r.get_center().x, y, r.position.y - b / 2.0), mat)
	_bloco_laje(corpo, malhas, Vector3(r.size.x + 2 * b, esp, b), Vector3(r.get_center().x, y, r.end.y + b / 2.0), mat)
	_bloco_laje(corpo, malhas, Vector3(b, esp, r.size.y), Vector3(r.position.x - b / 2.0, y, r.get_center().y), mat)
	_bloco_laje(corpo, malhas, Vector3(b, esp, r.size.y), Vector3(r.end.x + b / 2.0, y, r.get_center().y), mat)
	# guarda-corpo (mureta de 1 m) em volta de tudo
	var mureta := StandardMaterial3D.new()
	mureta.albedo_color = Color("#F3EBDD")
	var ym := ALTURA_ANDAR * n + 0.5
	var e := r.grow(0.3)
	if n > 1:  # colunas segurando a laje de cima, na linha da mureta de baixo
		for i in 4:
			for z in [e.position.y, e.end.y]:
				_bloco_laje(corpo, malhas, Vector3(0.28, ALTURA_ANDAR - esp, 0.28), Vector3(e.position.x + e.size.x * i / 3.0, y - ALTURA_ANDAR / 2.0, z), mureta)
	_bloco_laje(corpo, malhas, Vector3(e.size.x, 1.0, 0.12), Vector3(e.get_center().x, ym, e.position.y), mureta)
	_bloco_laje(corpo, malhas, Vector3(e.size.x, 1.0, 0.12), Vector3(e.get_center().x, ym, e.end.y), mureta)
	_bloco_laje(corpo, malhas, Vector3(0.12, 1.0, e.size.y), Vector3(e.position.x, ym, e.get_center().y), mureta)
	_bloco_laje(corpo, malhas, Vector3(0.12, 1.0, e.size.y), Vector3(e.end.x, ym, e.get_center().y), mureta)
	_fechar_laje(corpo, malhas)


func _bloco_laje(corpo: StaticBody3D, malhas: Dictionary, t: Vector3, pos: Vector3, mat: Material) -> void:
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = t
	f.shape = bs
	f.position = pos
	corpo.add_child(f)
	var bm := BoxMesh.new()
	bm.size = t
	var st: SurfaceTool = malhas.get(mat)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		malhas[mat] = st
	st.append_from(bm, 0, Transform3D(Basis.IDENTITY, pos))


## Os blocos do andar viram uma malha por cor: eram uns 25 desenhos por laje.
func _fechar_laje(corpo: StaticBody3D, malhas: Dictionary) -> void:
	for mat: Material in malhas:
		var mi := MeshInstance3D.new()
		mi.mesh = (malhas[mat] as SurfaceTool).commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		corpo.add_child(mi)


## Refaz teto/laje (escada nova ou mudada de lugar, 2º andar liberado).
func refazer_teto() -> void:
	for o in pecas:
		if is_instance_valid(o) and o is Elevador:
			(o as Elevador).ajustar()
	teto.queue_free()
	_luzes_teto.clear()
	_montar_teto()


func _montar_forro(area: Rect2) -> void:
	Casca.sala(area)
	var vaos := _celulas_vao()
	var forro := Forro.montar(area, vaos, Jogo.ramo)
	teto.add_child(forro)
	var oclusao := Forro.OclusaoSolar.new()
	oclusao.loja = self
	for celula: Vector2i in vaos:
		oclusao.aberturas.append(Rect2(area.position + Vector2(celula), Vector2.ONE).grow(0.2))
	forro.add_child(oclusao)


func _atualizar_teto() -> void:
	if teto == null:
		return
	if modo_obra != null:
		return  # o modo obra decide (térreo sem teto, 2º andar com a laje)
	_mostrar_andares()
	if camera_jogo != null and not camera_jogo.forro_visivel():
		teto.visible = false
		return
	if tem_andar2():
		teto.visible = true  # a laje é o chão do 2º andar
		return
	var cam := get_viewport().get_camera_3d()
	teto.visible = cam == null or cam.global_position.y < 2.9 or (camera_jogo != null and camera_jogo.na_estrada())


var _andar_visto := -1


## Nas câmeras de cima só aparece até o andar em que o jogador está: a laje e os móveis de cima somem (a colisão fica).
## Nos olhos aparece tudo.
func _mostrar_andares() -> void:
	if not tem_andar2():
		return
	var ate := _andar_a_vista()
	for lista in [clientes, funcionarios_nos, pratos_na_mesa, dinheiros]:  # esses mudam de andar (ou nascem) a toda hora
		for q in lista:
			if is_instance_valid(q) and not (q is Funcionario and q.em_curso):
				(q as Node3D).visible = andar_de((q as Node3D).global_position.y) <= ate
	var chave := ate + 10 * (int(teto.get_instance_id()) % 100000) + 1000000 * pecas.size()
	if chave == _andar_visto:
		return
	_andar_visto = chave
	for laje in teto.get_children():
		if laje.has_meta("andar"):
			(laje as Node3D).visible = int(laje.get_meta("andar")) <= ate
	for o in pecas:
		if not is_instance_valid(o):
			continue
		if o is Elevador:
			(o as Elevador).mostrar_ate(ate)
		elif o.position.y > 2.5:
			o.visible = andar_de(o.position.y) <= ate


## O andar mais alto que aparece agora.
func _andar_a_vista() -> int:
	return andar_de(jogador.global_position.y) if camera_jogo != null and camera_jogo.maquete() else andares()


func _peca_fixa(categoria: String, id: String, pos: Vector3, tam: Vector3, cor: Color, ladrilho := "") -> ObjetoLoja:
	var obj := ObjetoLoja.new()
	var opcoes := {"cor": cor}
	if ladrilho != "":
		opcoes["ladrilho"] = ladrilho
	obj.montar(self, categoria, id, tam, opcoes, false)
	add_child(obj)
	obj.position = pos
	return obj


## Opções visuais de uma peça do catálogo (cor, escala, rótulo), iguais pro móvel e pro fantasma.
func opcoes_peca(cat: Dictionary) -> Dictionary:
	var opcoes := {}
	if cat.has("cor"):
		opcoes["cor"] = Color(str(cat["cor"]))
	if cat.get("cru", false):
		opcoes["cru"] = true
	if cat.has("ladrilho"):
		opcoes["ladrilho"] = ladrilho_pintado(str(cat["ladrilho"]))
	if cat.has("elevar"):
		opcoes["elevar"] = float(cat["elevar"])  # quadro/luminária na parede ou no teto
	if cat.has("luz"):
		var l: Array = cat["luz"]
		opcoes["luz"] = Vector3(l[0], l[1], l[2])  # luminária acesa: luz nesse ponto do modelo
	if cat.has("escala"):
		var e: Array = cat["escala"]
		opcoes["escala"] = Vector3(e[0], e[1], e[2])
	if cat.has("esconder"):
		opcoes["esconder"] = cat["esconder"]  # partes do .glb que não aparecem (comida de enfeite, vitrine alta)
	if cat.has("rotulo"):
		opcoes["rotulo"] = Dados.t(str(cat["rotulo"]))
	if cat.get("rotulo_titulo", false):
		opcoes["rotulo"] = Dados.t("titulo_jogo")
	return opcoes


## Cria uma peça do catálogo na loja a partir de {id, pos, giro (graus)} (ou "rot" em quartos de volta).
func colocar_peca(dados_peca: Dictionary) -> ObjetoLoja:
	var id := str(dados_peca["id"])
	var cat: Dictionary = Dados.peca(id)
	if cat.is_empty():
		push_error("Loja: peça '%s' não está em data/construcao.json" % id)
		return null
	var obj := _nova_peca(str(cat.get("script", "")))
	var t: Array = cat["tamanho"]
	if id == "parede" and dados_peca.has("comp"):
		t = [float(dados_peca["comp"]), t[1], t[2]]  # trecho de parede no comprimento que ele fechou (Paredes)
	var casca := _casca(id)
	if not casca.is_empty():
		t = [casca[1].x, casca[1].y, casca[1].z]
	# "modelo": usa o .glb de outro id (ex.: o fogão usa o modelo antigo da chapa)
	obj.id_peca = id  # antes de montar: quem faz o próprio desenho (Televisao) olha o id
	obj.montar(self, str(cat.get("categoria", "loja")), modelo_da_peca(id), Vector3(t[0], t[1], t[2]),
		opcoes_da_instancia(cat, dados_peca, id), bool(cat.get("interagivel", true)))
	obj.name = id.capitalize().replace(" ", "")
	if cat.get("vazado", false):
		obj.collision_layer = 0  # porta vai-e-vem e batente: dá pra passar
	obj.bloqueia = bool(cat.get("bloqueia", true))
	if cat.get("movel", false):
		obj.collision_layer |= Construcao.CAMADA_MOVEL
	if dados_peca.has("acabamento"):
		Acabamentos.aplicar(obj.visual, dados_peca["acabamento"])
	obj.set_meta("dados", dados_peca)  # a mesma entrada de layout["pecas"]: mover a peça atualiza o save
	add_child(obj)
	var p: Array = dados_peca.get("pos", [0, 0, 0])
	obj.position = Vector3(p[0], p[1], p[2]) if casca.is_empty() else casca[0]
	if cat.get("sobre_balcao", false) and obj.position.y > 0.0:
		obj.position.y = ALTURA_BALCAO  # save de antes do balcão baixar: a caixa desce junto
	obj.rotation.y = giro_da_entrada(dados_peca)
	if id in CameraJogo.DA_FRENTE:  # em cima da porta da rua: a sombra de contato ficava boiando na altura delas
		for sombra in obj.get_children().filter(func(n): return n is SombraContato):
			sombra.free()
	pecas.append(obj)
	# com várias peças do mesmo papel (ex.: 3 módulos de balcão), a primeira do layout é a "principal"
	match str(cat.get("papel", "")):
		"porta": porta = obj as Porta if porta == null else porta
		"caixa": caixa = obj as CaixaRegistradora if caixa == null else caixa
		"chapa": chapa = obj as Chapa if chapa == null else chapa
		"suporte_vassoura": suporte_vassoura = obj as SuporteVassoura if suporte_vassoura == null else suporte_vassoura
		"bancada": bancada = obj as BancadaMontagem if bancada == null else bancada
		"lixeira": lixeira = obj as Lixeira if lixeira == null else lixeira
		"pia": pia = obj as Pia if pia == null else pia
		"estufa": estufa = obj as Estufa if estufa == null else estufa
		"fritadeira":  # com duas, a que tem mais cestos é a principal
			if fritadeira == null or int(cat.get("cestos", 1)) > int(Dados.peca(fritadeira.id_peca).get("cestos", 1)):
				fritadeira = obj as Fritadeira
		"fogao": fogao = obj as Fogao if fogao == null else fogao
		"forno_pizza": forno_pizza = obj as FornoPizza if forno_pizza == null else forno_pizza
		"bancada_pizza": bancada_pizza = obj as BancadaPizza if bancada_pizza == null else bancada_pizza
		"estacao_chef": estacao_chef = obj as EstacaoChef if estacao_chef == null else estacao_chef
		"bebida":
			maquinas_bebida.append(obj)
			maquina_bebida = obj as MaquinaBebida if maquina_bebida == null else maquina_bebida
		"balcao": balcao = obj if balcao == null else balcao
		"extras": estacoes_extras.append(obj)
	if obj is EstacaoChef and not is_instance_valid(estacoes.get(obj.id_peca)):
		estacoes[obj.id_peca] = obj
	if obj.has_method("preparar"):
		obj.preparar()
	if obj is CaixaRegistradora:
		Caderninho.por_ao_lado(obj)
	if obj.find_children("*", "AnimationPlayer", true, false).is_empty():
		MalhaLeve.aplicar(obj.visual)
	return obj


# --- Reforma (pintura das paredes e piso) e charme -------------------------------------------------

func pintura_atual() -> String:
	return str(layout.get("pintura", Dados.construcao.get("reforma", {}).get("pintura_inicial", "creme_cozy")))


func piso_atual() -> String:
	return str(layout.get("piso", Dados.construcao.get("reforma", {}).get("piso_inicial", "madeira_clara")))


## Módulo de parede na cor da pintura atual (parede_creme_cozy → parede_menta). Piso e o resto passam reto.
func ladrilho_pintado(ladrilho: String) -> String:
	return "parede_" + pintura_atual() if ladrilho.begins_with("parede_") else ladrilho


## .glb da peça; porta e janela de entrega na parede seguem a pintura (parede_porta_creme → parede_porta_menta).
func modelo_da_peca(id: String) -> String:
	var modelo := str(Dados.peca(id).get("modelo", id))
	var cor := pintura_atual()
	for base in ["parede_porta", "janela_entrega"]:
		if modelo == base + "_creme" and ResourceLoader.exists(Visuais.caminho("construcao", base + "_" + cor)):
			return base + "_" + cor
	return modelo


## Compra e aplica na hora. tipo = "pintura" ou "piso". false se já é essa, não existe ou falta dinheiro.
func reformar(tipo: String, id_reforma: String) -> bool:
	var tabela: Dictionary = Dados.construcao.get("reforma", {}).get("pinturas" if tipo == "pintura" else "pisos", {})
	var atual := pintura_atual() if tipo == "pintura" else piso_atual()
	if not tabela.has(id_reforma) or id_reforma == atual:
		return false
	if not Jogo.gastar(float(tabela[id_reforma].get("preco", 0)), "compras"):
		return false
	layout[tipo] = id_reforma
	Progressao.ganhar("reforma", 1, tipo + "_" + id_reforma)
	if tipo == "piso":
		var antigo := piso
		piso = _peca_fixa("loja", "piso", antigo.position, antigo.tamanho, Color("#A8916E"), "piso_" + id_reforma)
		antigo.queue_free()
	else:
		for obj in pecas:
			if is_instance_valid(obj) and _pintavel(obj.id_peca):
				obj.refazer_visual(str(Dados.peca(obj.id_peca).get("categoria", "loja")), modelo_da_peca(obj.id_peca),
					opcoes_da_instancia(Dados.peca(obj.id_peca), obj.get_meta("dados", {}), obj.id_peca))
				MalhaLeve.aplicar(obj.visual)
	Visuais.tocar("estrela_charme")
	if jogador != null:
		for k in 3:  # brilho espalhado em volta de quem reformou
			var ang := TAU * k / 3.0
			Efeitos.brilho(self, jogador.global_position + Vector3(cos(ang) * 1.6, 1.4, sin(ang) * 1.6))
	Eventos.avisar(Dados.t("aviso_reforma_" + tipo), "bom")
	layout_mudou()
	return true


## Opções da peça + a tinta própria de cada lado (modo obra), se o jogador pintou essa parede.
func opcoes_da_instancia(cat: Dictionary, dados_peca: Dictionary, id := "") -> Dictionary:
	var o := opcoes_peca(cat)
	if cat.has("porta"):
		o["porta"] = id
	if o.has("ladrilho") and str(o["ladrilho"]).begins_with("parede_"):
		if dados_peca.has("tinta_frente"):
			o["ladrilho"] = "parede_" + str(dados_peca["tinta_frente"])
		if dados_peca.has("tinta_tras"):
			o["ladrilho_tras"] = "parede_" + str(dados_peca["tinta_tras"])
		elif dados_peca.has("tinta_frente"):
			o["ladrilho_tras"] = ladrilho_pintado(str(cat["ladrilho"]))
		# parede de fora: o lado da rua é fachada (tijolinho e pastilha), a não ser que o jogador pinte
		if id in CASCA:
			var rua := "tras" if id in ["parede_fundo", "parede_esquerda"] else "frente"
			var neg := Negocio.atual().dados
			if id.begins_with("parede_frente") and neg.has("vitrine") and not dados_peca.has("tinta_frente") and not dados_peca.has("tinta_tras") \
					and Visuais.existe("construcao", str(neg["vitrine"])):
				o["ladrilho"] = str(neg["vitrine"])  # frente de vidro: os dois lados no mesmo módulo
				o.erase("ladrilho_tras")
				return o
			if not dados_peca.has("tinta_" + rua):
				var fora := str(neg.get("fachada", "parede_fachada"))
				var dentro := str(o["ladrilho"]) if rua == "tras" else str(o.get("ladrilho_tras", o["ladrilho"]))
				o["ladrilho"] = dentro if rua == "tras" else fora
				o["ladrilho_tras"] = fora if rua == "tras" else dentro
	return o


## Pinta um lado de uma parede (modo obra). `lado`: "frente" ou "tras". Devolve false se não deu.
func pintar_lado(obj: ObjetoLoja, lado: String, tinta: String) -> bool:
	if not is_instance_valid(obj) or not obj.has_meta("dados"):
		return false
	var cat := Dados.peca(obj.id_peca)
	if not str(cat.get("ladrilho", "")).begins_with("parede_"):
		return false
	var d: Dictionary = obj.get_meta("dados")
	if str(d.get("tinta_" + lado, "")) == tinta:
		return false
	d["tinta_" + lado] = tinta
	revestir(obj)
	return true


## Refaz o desenho da parede ou porta com as cores que estão nos dados dela.
func revestir(obj: ObjetoLoja) -> void:
	var cat := Dados.peca(obj.id_peca)
	var d: Dictionary = obj.get_meta("dados")
	obj.refazer_visual(str(cat.get("categoria", "loja")), modelo_da_peca(obj.id_peca), opcoes_da_instancia(cat, d, obj.id_peca))
	if d.has("acabamento"):
		Acabamentos.aplicar(obj.visual, d["acabamento"])
	MalhaLeve.aplicar(obj.visual)


## Muda o acabamento de uma parte do móvel; `escolha` "" volta ao de fábrica. A cor vai no save com a peça.
func acabar(obj: ObjetoLoja, componente: String, escolha: String) -> void:
	if not is_instance_valid(obj) or not obj.has_meta("dados"):
		return
	var d: Dictionary = obj.get_meta("dados")
	var a: Dictionary = d.get("acabamento", {})
	if escolha == "":
		a.erase(componente)
	else:
		a[componente] = escolha
	if a.is_empty():
		d.erase("acabamento")
	else:
		d["acabamento"] = a
	Acabamentos.aplicar(obj.visual, a)
	MalhaLeve.aplicar(obj.visual)


func _pintavel(id: String) -> bool:
	var cat := Dados.peca(id)
	return str(cat.get("ladrilho", "")).begins_with("parede_") or str(cat.get("modelo", "")) in ["parede_porta_creme", "janela_entrega_creme"]


func charme_pontos() -> float:
	var ids := []
	for obj in pecas:
		if is_instance_valid(obj) and not obj.is_queued_for_deletion():
			ids.append(obj.id_peca)
	return Charme.pontos(ids, pintura_atual(), piso_atual())


func charme_estrelas() -> float:
	return Charme.estrelas(charme_pontos())


## Enfeites montados ({id, pos}) pra conta da decoração no lugar.
func enfeites() -> Array:
	var r := []
	for obj in pecas:
		if is_instance_valid(obj) and not obj.is_queued_for_deletion() and Charme.da_peca(obj.id_peca) > 0.0:
			r.append({"id": obj.id_peca, "pos": obj.global_position})
	return r


func _raio(chave: String, padrao: float) -> float:
	return float(Dados.construcao.get("charme", {}).get(chave, padrao))


func decoracao_mesa(mesa: Node3D) -> Dictionary:
	if not is_instance_valid(mesa):
		return {}
	return Charme.local(enfeites(), mesa.global_position, _raio("raio_mesa", 2.0))


func decoracao_balcao() -> Dictionary:
	return Charme.local(enfeites(), ponto_pedido, _raio("raio_balcao", 2.5))


static func giro_da_entrada(dados_peca: Dictionary) -> float:
	if dados_peca.has("giro"):
		return deg_to_rad(float(dados_peca["giro"]))
	return int(dados_peca.get("rot", 0)) * PI / 2.0


func _nova_peca(script: String) -> ObjetoLoja:
	if script == "janela_parede":
		return JanelaParede.new()
	if script == "janela_drive":
		return JanelaDrive.new()
	match script:
		"porta": return Porta.new()
		"caixa": return CaixaRegistradora.new()
		"chapa": return Chapa.new()
		"geladeira": return Geladeira.new()
		"computador": return Computador.new()
		"escada": return Escada.new()
		"elevador": return Elevador.new()
		"suporte_vassoura": return SuporteVassoura.new()
		"lixeira_praia": return LixeiraPraia.new()
		"bancada": return BancadaMontagem.new()
		"lixeira": return Lixeira.new()
		"pia": return Pia.new()
		"estufa": return Estufa.new()
		"fritadeira": return Fritadeira.new()
		"fogao": return Fogao.new()
		"forno_pizza": return FornoPizza.new()
		"bancada_pizza": return BancadaPizza.new()
		"estacao_chef": return EstacaoChef.new()  # a do Chef, a de sushi, a de massas... mudam as receitas
		"maquina_bebida": return MaquinaBebida.new()
		"vitrine_extras": return VitrineExtras.new()
		"placa_funcionamento": return PlacaFuncionamento.new()
		"televisao": return Televisao.new()
		"cabideiro": return Cabideiro.new()
		"espelho": return EspelhoLoja.new()
		"decoracao_viva": return DecoracaoViva.new()
		"decoracao_imperio": return DecoracaoImperio.new()
		"peca_seguranca": return PecaSeguranca.new()
		"estacao_embalagem": return EstacaoEmbalagem.new()
		"porta_parede": return PortaParede.new()
		"janela_entrega": return JanelaEntrega.new()
		"prateleira_cozinha": return PrateleiraCozinha.new()
		"placa_quiosque": return PortaQuiosque.new()
		"mesa_peixe": return MesaPeixe.new()
		"caixa_gelo": return CaixaGelo.new()
	return ObjetoLoja.new()


## Ponto de um Empty da peça (ou o padrão do catálogo, ou o centro), em coordenadas do mundo.
func ponto_da_peca(obj: ObjetoLoja, nome: String) -> Vector3:
	var padrao: Array = Dados.peca(obj.id_peca).get("pontos", {}).get(nome, [0, 0, 0])
	var no := obj.visual.find_child(nome, true, false)
	if no is Node3D:
		return (no as Node3D).global_position
	return obj.to_global(Vector3(padrao[0], padrao[1], padrao[2]))


## Refaz a grade de caminhada e os pontos de fila a partir das peças (chamar depois de mexer no layout).
func reconstruir_navegacao() -> void:
	var rua: Dictionary = layout.get("rua", {"x": [-10, 10], "z": [7.2, 13], "nascer": [0, 0, 11]})
	var r_lote := retangulo_lote()
	nav = montar_nav()
	_elevadores.assign(pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and o is Elevador))
	_navs_cima.clear()
	for i in andares():
		_navs_cima.append(_montar_nav_de_cima(i + 1))
	var n: Array = rua.get("nascer", [0, 0, 11])
	nascer = Vector3(n[0], 0, n[2])
	porta_entrada = ponto_da_peca(porta, "porta_entrada") if porta != null else Vector3(0, 0, r_lote.end.y)
	porta_entrada.y = 0.0
	if balcao != null:
		frente_balcao = balcao.global_transform.basis.z.normalized()
		ponto_pedido = ponto_da_peca(balcao, "ponto_pedido")
	if caixa != null:
		caixa_frente = ponto_da_peca(caixa, "ponto_cliente")
	ponto_pedido.y = 0.0
	caixa_frente.y = 0.0
	_calcular_espera(r_lote)
	_area_sujeira.clear()
	for c in nav.celulas_livres_em(r_lote.grow(-0.4)):
		# só no lado do cliente: na frente do balcão
		if balcao == null or (c - balcao.global_position).dot(frente_balcao) > 1.2:
			_area_sujeira.append(c)


func retangulo_lote() -> Rect2:
	var lote: Dictionary = layout.get("lote", {"x": [-6, 6], "z": [-5, 7]})
	return Rect2(lote["x"][0], lote["z"][0], lote["x"][1] - lote["x"][0], lote["z"][1] - lote["z"][0])


## Grade de caminhada com as peças como estão; ou com `trocada` posta em `xf` (simular antes de colocar).
## `ignorar` = peças fora do jogo agora (ex.: a que está na mão do jogador).
func montar_nav(trocada: ObjetoLoja = null, xf := Transform3D(), ignorar: Array = []) -> Navegacao:
	var rua: Dictionary = layout.get("rua", {"x": [-10, 10], "z": [7.2, 13], "nascer": [0, 0, 11]})
	var r_lote := retangulo_lote()
	var r_rua := Rect2(rua["x"][0], rua["z"][0], rua["x"][1] - rua["x"][0], rua["z"][1] - rua["z"][0])
	var n := Navegacao.new(r_lote.merge(r_rua).grow(0.5), float(Dados.construcao.get("grade", 0.5)))
	# a faixa entre a loja e a calçada (a parede da frente) entra como andável; as paredes bloqueiam
	n.limitar_a([r_lote.grow_individual(0, 0, 0, 0.5), r_rua.grow_individual(0, 0.5, 0, 0)])
	_bloquear_portas(n, 0, ignorar)
	for obj in pecas:
		if not is_instance_valid(obj) or not obj.bloqueia or obj in ignorar or obj.position.y > 2.5:
			continue
		if obj == trocada:
			n.bloquear_peca(obj.id_peca, xf.origin, obj.tamanho, xf.basis.get_euler().y)
		else:
			n.bloquear_peca(obj.id_peca, obj.global_position, obj.tamanho, obj.rotation.y)
	return n


## Porta com lado fixo (de correr, automática): só o vão é passagem.
func _bloquear_portas(n: Navegacao, andar: int, ignorar: Array = []) -> void:
	for o in pecas:
		if o is PortaParede and is_instance_valid(o) and not o in ignorar and andar_de(o.position.y) == andar:
			for f in PortaParede.faixas_solidas(o.id_peca, o.tamanho.x):
				n.bloquear_parede(o.global_position + o.global_basis.x * ((f[0] + f[1]) / 2.0), f[1] - f[0], o.rotation.y)


## A grade de um andar de cima: a laje inteira, menos o vão das escadas e as peças de lá.
func _montar_nav_de_cima(n: int) -> Navegacao:
	var r := retangulo_lote()
	var g := Navegacao.new(r, float(Dados.construcao.get("grade", 0.5)))
	_bloquear_portas(g, n)
	for o in passagens(n):
		g.bloquear(o.global_position, o.tamanho, o.rotation.y, 0.1)
	for o in pecas:
		if is_instance_valid(o) and o.bloqueia and o.position.y > 2.5 and andar_de(o.position.y) == n:
			g.bloquear_peca(o.id_peca, o.global_position, o.tamanho, o.rotation.y)
	return g


## A grade do andar onde está o ponto.
func nav_de(p: Vector3) -> Navegacao:
	return _nav_do_andar(andar_de(p.y))


func _nav_do_andar(n: int) -> Navegacao:
	return nav if n <= 0 or n > _navs_cima.size() else _navs_cima[n - 1]


## Lugares pra esperar o lanche: células livres na frente do balcão, fora das duas filas,
## das mais perto do balcão pras mais longe, com 1 m entre um cliente e outro.
func _calcular_espera(r_lote: Rect2) -> void:
	_espera.clear()
	var candidatos := nav.celulas_livres_em(r_lote.grow(-0.4))
	var origem := (ponto_pedido + caixa_frente) / 2.0
	var lateral := frente_balcao.cross(Vector3.UP)
	var bons: Array[Vector3] = []
	for c in candidatos:
		var frente := (c - origem).dot(frente_balcao)
		if frente < -0.3 or frente > 4.5:
			continue
		if _perto_da_fila(c, ponto_pedido, 0.8) or _perto_da_fila(c, caixa_frente, 0.8):
			continue
		bons.append(c)
	bons.sort_custom(func(a, b): return a.distance_squared_to(origem) < b.distance_squared_to(origem))
	for c in bons:
		var longe := true
		for e in _espera:
			if e.distance_to(c) < 0.99:
				longe = false
				break
		if longe:
			_espera.append(c)
		if _espera.size() >= 8:
			break
	if _espera.is_empty():
		_espera.append(origem + frente_balcao * 2.0 + lateral)


## Está em cima da linha da fila que sai do ponto `inicio` pra fora do balcão?
func _perto_da_fila(c: Vector3, inicio: Vector3, largura: float) -> bool:
	var rel := c - inicio
	var ao_longo := rel.dot(frente_balcao)
	if ao_longo < -0.6:
		return false
	return (rel - frente_balcao * ao_longo).length() < largura


## Metros que um lance de escada parece ter: subir cansa, descer nem tanto.
const PESO_SUBIR := 1.6
const PESO_DESCER := 1.2
const PASSO_MEDIO := 1.6  # m/s: troca os segundos do elevador por metros

var _elevadores: Array[Elevador] = []  # os da loja agora (reconstruir_navegacao)


## O elevador que cuida deste trecho da rota de `q`, ou null (segue a pé).
func elevador_da_rota(q: Node3D, rota: Array[Vector3]) -> Elevador:
	for e in _elevadores:
		if is_instance_valid(e) and e.is_inside_tree() and e.atende(q, rota):
			return e
	return null


## O elevador em cuja cabine está `p`, ou null.
func _elevador_em(p: Vector3) -> Elevador:
	for e in _elevadores:
		if is_instance_valid(e) and e.is_inside_tree() and e.dentro(p):
			return e
	return null


## O elevador que leva do andar `a` ao `b` mais rápido pra quem está em `p`, ou null. `aperta`: vale até com móvel na porta.
func _elevador_entre(a: int, b: int, p: Vector3, fora: ObjetoLoja = null, aperta := false) -> Elevador:
	var melhor: Elevador = null
	var menor := INF
	for e in _elevadores:
		if not is_instance_valid(e) or e == fora or not e.is_inside_tree() or maxi(a, b) >= e.paradas or e.has_meta("em_obra") \
				or (construcao != null and construcao.objeto == e):
			continue
		var d := Vector2(e.position.x - p.x, e.position.z - p.z).length() + e.demora(a, b) * PASSO_MEDIO
		if not e.porta_livre(a) or not e.porta_livre(b):
			if not aperta:
				continue
			d += 1000.0
		if d < menor:
			menor = d
			melhor = e
	return melhor


## Dá pra ir a pé, de escada ou de elevador, entre os andares `a` e `b`? `fora`: sem contar esta peça.
func andares_ligados(a: int, b: int, fora: ObjetoLoja = null) -> bool:
	if _elevador_entre(a, b, Vector3.ZERO, fora) != null:
		return true
	for n in range(mini(a, b) + 1, maxi(a, b) + 1):
		if _escada_pro_andar(n, Vector3.ZERO, fora) == null:
			return false
	return true


## O caminho andando, com a altura em cada ponto. Em andares diferentes, vai de escada (uma por andar) ou de elevador, o
## que custar menos pra quem está ali.
func caminho(de: Vector3, ate: Vector3) -> Array[Vector3]:
	if nav == null:
		return [ate]
	var c: Array[Vector3] = []
	var alvo := andar_de(ate.y)
	var aqui := de
	var cabine := _elevador_em(de)
	if cabine != null:  # já está nele: desce onde quer
		c.append_array([cabine.ponto_cabine(alvo), cabine.ponto_frente(alvo)])
		c.append_array(_no_andar(alvo, c[-1], ate))
		return c
	var na_escada := _escada_embaixo_dos_pes(de)
	if na_escada != null:  # no meio da subida: termina a rampa pro lado que interessa
		var sobe := alvo > andar_de(na_escada.position.y)
		var pontos := pontos_da_escada(na_escada, sobe)
		c.append_array(pontos.slice(2))
		aqui = c[-1]
	var andar := andar_de(aqui.y)
	if andar != alvo:
		var a_pe := _pela_escada(andar, aqui, alvo, ate, false)
		var e := _elevador_entre(andar, alvo, aqui)
		if a_pe.is_empty() and e == null:  # só sobrou passagem com móvel na frente: se espreme
			a_pe = _pela_escada(andar, aqui, alvo, ate, true)
			if a_pe.is_empty():
				e = _elevador_entre(andar, alvo, aqui, null, true)
		if e != null:
			var de_elevador := _no_andar(andar, aqui, e.ponto_frente(andar))
			var custo := _esforco(aqui, de_elevador) + e.demora(andar, alvo) * PASSO_MEDIO
			de_elevador.append_array([e.ponto_cabine(andar), e.ponto_cabine(alvo), e.ponto_frente(alvo)])
			var resto := _no_andar(alvo, e.ponto_frente(alvo), ate)
			custo += _esforco(e.ponto_frente(alvo), resto)
			de_elevador.append_array(resto)
			if a_pe.is_empty() or custo < _esforco(aqui, a_pe):
				c.append_array(de_elevador)
				return c
		if a_pe.is_empty():  # não tem passagem nenhuma: a obra não deixa acontecer com gente em cima (RegrasObra)
			c.append(ate)
			return c
		c.append_array(a_pe)
		return c
	c.append_array(_no_andar(andar, aqui, ate))
	return c


## Metros de um caminho a partir de `de`, com o peso de subir e descer escada.
func _esforco(de: Vector3, pontos: Array[Vector3]) -> float:
	var total := 0.0
	var antes := de
	for p in pontos:
		var sobe := p.y - antes.y
		total += antes.distance_to(p) * (PESO_SUBIR if sobe > 0.1 else (PESO_DESCER if sobe < -0.1 else 1.0))
		antes = p
	return total


## O caminho só de escada, um lance por andar. [] = falta escada em algum andar.
func _pela_escada(andar: int, aqui: Vector3, alvo: int, ate: Vector3, aperta: bool) -> Array[Vector3]:
	var c: Array[Vector3] = []
	while andar != alvo:
		var sobe := alvo > andar
		var esc := _escada_pro_andar(andar + 1 if sobe else andar, aqui, null, aperta)
		if esc == null:
			c.clear()
			return c
		var pontos := pontos_da_escada(esc, sobe)
		c.append_array(_no_andar(andar, aqui, pontos[0]))
		c.append_array(pontos.slice(1))
		aqui = pontos[-1]
		andar += 1 if sobe else -1
	c.append_array(_no_andar(andar, aqui, ate))
	return c


func _no_andar(n: int, de: Vector3, ate: Vector3) -> Array[Vector3]:
	var c := _nav_do_andar(n).caminho(de, ate)
	if c.is_empty():
		c.append(ate)  # sem caminho: vai em linha reta (não deveria acontecer; a construção valida)
	for i in c.size():
		c[i].y = ALTURA_ANDAR * n
	return c


## [chegada, começo da rampa, fim da rampa, saída]. Quem sobe vai por um lado e quem desce pelo outro.
func pontos_da_escada(e: ObjetoLoja, subindo: bool) -> Array[Vector3]:
	var x := e.tamanho.x * (0.22 if subindo else -0.22)
	var z := e.tamanho.z / 2.0
	var p: Array[Vector3] = [Vector3(x, 0, z + 0.3), Vector3(x, 0, z), Vector3(x, ALTURA_ANDAR, -z), Vector3(x, ALTURA_ANDAR, -z - 0.3)]
	if not subindo:
		p.reverse()
	for i in p.size():
		p[i] = e.to_global(p[i])
	return p


## A escada em que `p` está subindo ou descendo agora (fora do chão dos dois andares), ou null.
func _escada_embaixo_dos_pes(p: Vector3) -> ObjetoLoja:
	if absf(p.y - chao_em(p)) < 0.05:
		return null
	for e in escadas():
		var l: Vector3 = e.to_local(p)
		if absf(l.x) < e.tamanho.x / 2.0 + 0.1 and absf(l.z) < e.tamanho.z / 2.0 + 0.1 and l.y > 0.0 and l.y < ALTURA_ANDAR:
			return e
	return null


## A escada que chega no andar `n` (dá pra pisar embaixo e em cima) mais perto de `p`, ou null. `aperta`: se só tem
## escada com móvel na ponta, vale ela (se espreme, como no resto da loja).
func _escada_pro_andar(n: int, p: Vector3, fora: ObjetoLoja = null, aperta := false) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var menor := INF
	for e in escadas():
		if e == fora or andar_de(e.position.y) != n - 1 or e.has_meta("em_obra") or (construcao != null and construcao.objeto == e):
			continue
		var pontos := pontos_da_escada(e, true)
		var d := Vector2(e.position.x - p.x, e.position.z - p.z).length()
		if not _nav_do_andar(n - 1).livre(pontos[0]) or not _nav_do_andar(n).livre(pontos[3]):
			if not aperta:
				continue
			d += 1000.0
		if d < menor:
			menor = d
			melhor = e
	return melhor


## Dá pra ir do andar de um ponto ao do outro?
func liga_andares(a: Vector3, b: Vector3) -> bool:
	return andares_ligados(andar_de(a.y), andar_de(b.y))


## O lugar livre mais perto de `p`, no chão do andar dele.
func ponto_livre_perto(p: Vector3) -> Vector3:
	var r := p if nav == null else nav_de(p).ponto_livre_perto(p)
	return Vector3(r.x, chao_em(p), r.z)


## Dá pra ir a pé da porta até `p` lá em cima?
func _chega_la_em_cima(p: Vector3) -> bool:
	var andar := andar_de(p.y)
	var el := _elevador_entre(0, andar, porta_entrada)
	if andar > 0 and el != null and nav.ligado(porta_entrada, el.ponto_frente(0)) and nav_de(p).ligado(el.ponto_frente(andar), p):
		return true
	var aqui := porta_entrada
	for n in range(1, andar + 1):
		var e := _escada_pro_andar(n, aqui)
		if e == null:
			return false
		var pontos := pontos_da_escada(e, true)
		if not _nav_do_andar(n - 1).ligado(aqui, pontos[0]):
			return false
		aqui = pontos[3]
	return nav_de(p).ligado(aqui, p)


## Ângulo (rotation.y) de quem olha de frente pro balcão, vindo do lado do cliente.
func angulo_para_balcao() -> float:
	return atan2(frente_balcao.x, frente_balcao.z)


func ponto_espera(i: int) -> Vector3:
	if i < _espera.size():
		return _espera[i]
	return _espera[-1] + frente_balcao * ESPACO_FILA * (i - _espera.size() + 1)


func _criar_funcionario(dados_f: Dictionary) -> void:
	if str(dados_f.get("funcao", "")) == "entregador":
		return  # o entregador fica lá fora, com a moto (Delivery)
	var cargo := str(dados_f.get("funcao", "cozinheiro"))
	var f: Funcionario = Vigia.new() if cargo == "vigia" else novo_funcionario(cargo)  # o vigia é igual em toda loja
	f.name = "Funcionario"
	add_child(f)
	f.preparar(self, dados_f)
	funcionarios_nos.append(f)
	_posicionar_funcionario(f)


## O boneco que sabe fazer o trabalho do cargo (cada ramo tem os seus).
func novo_funcionario(cargo: String) -> Funcionario:
	return Funcionario.new() if cargo in ["cozinheiro", "bartender"] else Ajudante.new()


func _posicionar_funcionario(f: Node3D) -> void:
	if f is Ajudante:
		f.global_position = (f as Ajudante).posto()
		return
	if chapa == null:
		f.global_position = (f as Funcionario).posto_ao_lado((f as Funcionario)._ponto_chapa(), onde_abastece().global_basis.x)
		return
	var p := ponto_da_peca(chapa, "ponto_uso_2")
	p.y = 0.0
	f.global_position = (f as Funcionario).posto_ao_lado(p, chapa.global_basis.x)
	f.rotation.y = chapa.rotation.y  # olhando pra chapa (frente do personagem = -Z)


## Com mais de uma peça do mesmo papel, a principal pode ser vendida: outra assume o lugar dela.
func _rever_principais() -> void:
	for papel: String in ["chapa", "fogao", "bancada", "fritadeira", "caixa", "balcao", "lixeira", "pia", "estufa", "forno_pizza", "bancada_pizza"]:
		var tem: Variant = get(papel)
		if is_instance_valid(tem) and not (tem as Node).is_queued_for_deletion():
			continue
		var outra := pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and str(Dados.peca(o.id_peca).get("papel", "")) == papel)
		set(papel, outra[0] if not outra.is_empty() else null)
	for o in pecas:
		if is_instance_valid(o) and not o.is_queued_for_deletion() and o is EstacaoChef:
			var tem: Variant = estacoes.get(o.id_peca)
			if not is_instance_valid(tem) or (tem as Node).is_queued_for_deletion():
				estacoes[o.id_peca] = o


## A peça é a única que faz o serviço dela? (não dá pra vender; com outra igual em uso, dá)
func essencial(o: ObjetoLoja) -> bool:
	if not o in [balcao, chapa, caixa, porta, suporte_vassoura, bancada, lixeira, fritadeira]:
		return false
	var papel := str(Dados.peca(o.id_peca).get("papel", ""))
	return not papel in ["chapa", "bancada", "lixeira", "fritadeira", "caixa"] or not pecas.any(func(x): return x != o and is_instance_valid(x) \
		and not x.is_queued_for_deletion() and str(Dados.peca(x.id_peca).get("papel", "")) == papel)


## Ramo com peças que se ligam umas nas outras (as esteiras dos Correios): onde esta encaixa perto de `pos`, com o giro a até
## `folga` rad de `giro`. Transform3D() = não encaixa.
func encaixe_da_peca(_id: String, _pos: Vector3, _giro: float, _folga: float) -> Transform3D:
	return Transform3D()


## Os lugares bons pra peça recém-comprada nascer, do melhor pro pior (vazio = no meio da tela).
func lugares_da_nova(_id: String, _perto: Vector3) -> Array:
	return []


## Um móvel mudou de lugar: refaz caminhos e filas, todo mundo recalcula a rota, e salva.
func layout_mudou() -> void:
	Jogo.layout = layout
	Paredes.ajustar_pontas(self)
	Paredes.abrir_casca(self)
	Paredes.reassentar(self)
	FerramentaEncostada.recolher_todas(self, true)
	var frente := str(Paredes.vaos_da_frente(self))
	if frente != _frente_vista:
		refazer_fachada()
	_rever_principais()
	var assinatura := str(andares()) + str((passagens(1) + passagens(2) + passagens(3)).map(func(e): return [e.position, snappedf(e.rotation.y, 0.01)]))
	if assinatura != _assinatura_escadas:
		_assinatura_escadas = assinatura
		refazer_teto()  # escada nova/mudada: o vão da laje acompanha
	reconstruir_navegacao()
	if patio != null:
		patio.atualizar()
	if drive != null:
		drive.atualizar()
	_desencalhar_sujeiras()
	_atualizar_filas()
	for c in clientes:
		if is_instance_valid(c):
			c.recalcular_rota()
	for f in funcionarios_nos:
		_funcionario_se_ajeita(f)
	if modo_obra == null or modo_obra.is_queued_for_deletion():  # na obra, a conta é no fim: o que se desfaz não vale
		Progressao.conferir_obra()
	avaliar_fluxo(is_inside_tree() and Jogo.fase != "balanco" and modo_obra == null)  # na obra, quem avisa é ModoObra.fechar
	Jogo.salvar()


## A nota do caminho da cozinha com os móveis onde estão (cada ramo mede o seu trabalho).
func avaliar_fluxo(avisar: bool) -> void:
	fluxo = FluxoCozinha.avaliar(self)
	if avisar:
		Eventos.avisar(FluxoCozinha.texto(fluxo), "bom" if float(fluxo["nota"]) >= 4.0 else "")


## Loja fechada: todo mundo volta pro posto. Aberta: quem está trabalhando segue de onde está, só refaz o caminho
## (e quem ficou com um móvel em cima dá um passo pro lado).
func _funcionario_se_ajeita(f: Node3D) -> void:
	if not RegrasObra.loja_viva(self):
		_posicionar_funcionario(f)
		return
	if not is_instance_valid(f):
		return
	if f.global_position.y < 0.3 and not nav.livre(f.global_position) and _tem_movel_em(f.global_position):
		var p := nav.ponto_livre_perto(f.global_position)
		f.global_position = Vector3(p.x, f.global_position.y, p.z)
	(f as Funcionario).rever_caminho()  # cozinhando: escolhe de novo o equipamento, se mudaram
	var rota: Array = f.get("_rota")
	if not rota.is_empty():
		var destino: Vector3 = rota[-1]
		rota.clear()
		rota.append_array(caminho(f.global_position, destino))
		if rota.is_empty():
			rota.append(destino)


## Sujeira que ficou embaixo de um móvel recém-colocado vai pro chão livre mais perto: escondida, ninguém limpa.
func _desencalhar_sujeiras() -> void:
	var livres: Array[Vector3] = []
	for s in sujeiras:
		if not is_instance_valid(s) or not _tem_movel_em(s.position):
			continue
		if livres.is_empty():
			livres = nav.celulas_livres_em(_chao_que_se_varre())
		var melhor := Vector3.INF
		for c in livres:
			if c.distance_squared_to(s.position) < melhor.distance_squared_to(s.position) \
					and sujeiras.all(func(o): return o == s or not is_instance_valid(o) or o.position.distance_to(c) > 0.8):
				melhor = c
		if melhor.is_finite():
			s.create_tween().tween_property(s, "position", melhor, 0.25).set_trans(Tween.TRANS_SINE)
	if dia_zero != null and is_instance_valid(dia_zero):
		dia_zero.arrumar()


func _chao_que_se_varre() -> Rect2:
	return retangulo_lote().grow(-0.55)


func _tem_movel_em(p: Vector3) -> bool:
	for o in pecas:
		if not is_instance_valid(o) or not o.bloqueia or o.is_queued_for_deletion() or o.position.y > 0.3:
			continue
		var l := o.to_local(p)
		if absf(l.x) < o.tamanho.x / 2.0 + 0.1 and absf(l.z) < o.tamanho.z / 2.0 + 0.1:
			return true
	return false


func _on_contratado(dados_f: Dictionary) -> void:
	_criar_funcionario(dados_f)


func _montar_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	hud.loja = self
	ui.add_child(hud)
	var obra := Tema.botao(Dados.t("obra_botao"), abrir_obra, Vector2(150, 64))
	obra.name = "BotaoObra"
	obra.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	obra.offset_left = -190
	obra.offset_right = -40
	obra.offset_top = 110
	obra.offset_bottom = 174
	obra.focus_mode = Control.FOCUS_NONE
	hud.add_child(obra)
	hud.botao_obra = obra
	hud.montar_camera()
	if Laboratorio.ativo():
		TelaMods.por_botao(self)
	ui.add_child(LegendaSom.new())
	dicas = Dicas.new()
	dicas.loja = self
	add_child(dicas)
	if not Negocio.atual().eh_varejo():
		ajuda = AjudaCozinha.new()
		ajuda.loja = self
		add_child(ajuda)


## Trocou o idioma no meio do dia: quem já está na fila repete o pedido na língua nova, e a placa do rival também.
func _no_idioma() -> void:
	for l: Label3D in get_tree().get_nodes_in_group("placa_bairro"):
		l.text = Dados.t(str(l.get_meta("bairro")))
	for c in get_children():
		if c is Cliente and c.pedido != null:
			c.pedido.fala = c.pedido._montar_fala(_rng, Dados.clientes)
			if c.pedido.has_meta("conversa"):
				c.pedido.fala = Conversas.fala("chamado" if not c.fixo.is_empty() else "chamado_comum")
			if not c.fixo.is_empty():
				c.pedido.fala = "%s: %s" % [c.fixo.get("nome", ""), c.pedido.fala]
	if is_instance_valid(rival):
		rival.atualizar()


## Por que não dá pra entrar no modo obra agora ("" = pode).
func motivo_obra() -> String:
	if modo_obra != null or tem_tela_aberta():
		return "obra_ja_aberta"
	if casas != null and casas.dentro():
		return "casa_obra_aqui"
	if jogador.moto != null:
		return "aviso_moto_mao"
	if not jogador.mao_vazia():
		return "obra_mao_cheia"
	return ""


## Abre o modo construção visto de cima (no jeito do The Sims FreePlay).
func abrir_obra() -> bool:
	var motivo := motivo_obra()
	if motivo != "":
		Eventos.avisar(Dados.t(motivo))
		return false
	hud.mostrar_controles(false)  # solta o joystick: senão o jogador voltava da obra andando sozinho
	camera_jogo.pausar()
	modo_obra = ModoObra.new()
	modo_obra.abrir(self)
	return true


# --- Dia ------------------------------------------------------------------------

## Quanto do dia aberto já passou (0 a 1).
func fracao_do_dia() -> float:
	return clampf(tempo_dia / Ritmo.duracao_dia(), 0.0, 1.0)


## Crítico, rush e fiscal na hora certa do dia (DiaEspecial sorteou na véspera).
func _eventos_do_dia() -> void:
	var fr := fracao_do_dia()
	var ev := Jogo.evento_dia
	var c := DiaEspecial.cfg("eventos")
	if DiaEspecial.tipo() == "critico" and not ev.get("critico_veio", false) and fr >= float(c.get("critico_hora", 0.3)):
		ev["critico_veio"] = true
		_critico_vem = true
		_proximo_cliente = minf(_proximo_cliente, 1.0)
	if DiaEspecial.eh_rush(fr) and not _rush_avisou:
		_rush_avisou = true
		Eventos.avisar(Dados.t("aviso_rush"), "bom")
	if ev.has("fiscal") and not ev.get("fiscal_veio", false):
		var dur := Ritmo.duracao_dia()
		var chega := float(ev["fiscal"]) * dur
		var aviso := float(DiaEspecial.cfg("fiscal").get("aviso_segundos", 20))
		if not _fiscal_avisou and tempo_dia >= chega - aviso:
			_fiscal_avisou = true
			Eventos.avisar(Dados.t("aviso_fiscal_vem", {"s": int(aviso)}), "ruim")
		if fiscal == null and tempo_dia >= chega:
			chamar_fiscal()


func chamar_fiscal() -> Fiscal:
	fiscal = Fiscal.new()
	add_child(fiscal)
	fiscal.comecar(self)
	Jogo.evento_dia["fiscal_veio"] = true
	return fiscal


func _montar_rival() -> void:
	if not DiaEspecial.rival_aberto():
		return
	if rival == null:
		rival = Rival.new()
		add_child(rival)
		rival.montar()
	rival.atualizar()


func _montar_frete() -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	frete = FreteDaCasa.new()
	frete.loja = self
	add_child(frete)


func _preparar_dia() -> void:
	if is_instance_valid(moto):
		moto.estacionar()  # de manhã a moto está na vaga
	if frete != null:
		frete.novo_dia()
	if delivery != null:
		delivery.novo_dia()
	if drive != null:
		drive.novo_dia()
	if patio != null:
		patio.limpar()
	_critico_vem = false
	_rush_avisou = false
	_fiscal_avisou = false
	ultima_hora = false
	_montar_rival()
	Varal.atualizar(self)  # bandeirinhas do dia temático
	if not Lousa.carta().is_empty():
		Eventos.avisar(Dados.t("cv_lousa_hoje", {"titulo": Lousa.texto(Lousa.carta(), "titulo"), "bom": Lousa.texto(Lousa.carta(), "bom")}), "info")
	var texto_dia := texto_do_dia()
	if Jogo.evento_dia.has("placar_rival"):
		texto_dia = str(Jogo.evento_dia["placar_rival"]) + ("\n\n" + texto_dia if texto_dia != "" else "")
	if texto_dia != "" and not Jogo.evento_dia.get("mostrado", false):
		Jogo.evento_dia["mostrado"] = true
		var popup := TelaEvento.new()
		popup.loja = self
		popup.texto_titulo = Dados.t("evento_dia_titulo")
		popup.texto = texto_dia
		(func(): abrir_tela(popup)).call_deferred()
	for c in clientes.duplicate():
		c.queue_free()
	clientes.clear()
	fila_pedido.clear()
	esperando.clear()
	tickets.clear()
	for l in lanches_prontos:
		if is_instance_valid(l):
			l.queue_free()
	lanches_prontos.clear()
	for s in sujeiras:
		s.queue_free()
	sujeiras.clear()
	guardar_soltos()
	for p in pratos_na_mesa:  # de noite a louça que sobrou é lavada
		if is_instance_valid(p):
			p.queue_free()
	pratos_na_mesa.clear()
	_assentos.clear()
	tempo_dia = 0.0
	porta.fechar(true)
	Eventos.pedidos_mudaram.emit()


func texto_do_dia() -> String:
	return DiaEspecial.texto_do_dia()


## De noite, ou saindo pra outra unidade: comida largada vai pro lixo, caixa volta pro estoque.
func guardar_soltos() -> void:
	for solto in get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		var it: Dictionary = (solto as ItemSolto).item
		if str(it.get("tipo", "")) == "caixa":
			for ing in [str(it["ingrediente"])] + (it.get("pilha", []) as Array):
				Jogo.devolver_caixa_a_reserva(str(ing))
		elif str(it.get("tipo", "")) == "bandeja":
			ferramenta_devolvida("bandeja")  # de manhã ela está de volta na prateleira
		solto.queue_free()
	FerramentaEncostada.recolher_todas(self)


func abrir_loja() -> void:
	porta.abrir()
	Visuais.tocar("porta_enrolar")
	_proximo_cliente = 2.0
	_fechando_ha = 0.0
	_parado_ha = 0.0
	_proxima_sujeira = Ritmo.esticar() * float(Dados.cfg("intervalo_sujeira_segundos", 25))
	Jogo.mudar_fase("aberta")


# --- Chegar e sair no meio do dia -------------------------------------------------------------------

## A loja foi montada com o dia andando (Jogo.retomar): acerta o relógio e, se tem equipe, a encontra aberta e com gente.
func _retomar_dia() -> void:
	var r := Jogo.retomar
	Jogo.retomar = {}
	if r.is_empty():
		return
	tempo_dia = float(r["fracao"]) * Ritmo.duracao_dia()
	Jogo.fracao_dia = fracao_do_dia()
	if float(Jogo.evento_dia.get("fiscal", 2.0)) <= Jogo.fracao_dia and not Jogo.evento_dia.get("fiscal_veio", false):
		Jogo.evento_dia["fiscal"] = Jogo.fracao_dia + 0.1  # a hora dele passou na outra loja: dá tempo de respirar
	for n in int(r.get("sujeira", 0)):
		criar_sujeira()
	for f: Funcionario in funcionarios_nos:  # quem não é deste turno não estava aqui
		f._ver_treino()
	if not bool(r["aberta"]):
		return
	porta.abrir(true)
	_proximo_cliente = _rng.randf_range(3.0, 7.0)
	_proxima_sujeira = Ritmo.esticar() * float(Dados.cfg("intervalo_sujeira_segundos", 25))
	Jogo.mudar_fase("aberta")
	_encher.call_deferred(int(r.get("fila", 0)))


## Quem já estava na loja quando o jogador entrou: `n` esperando (de verdade: a conta da equipe não os atendeu) e, nas mesas,
## quem já foi servido e pagou.
func _encher(n: int) -> void:
	await get_tree().physics_frame  # os móveis já estão no lugar e a equipe também
	if not is_inside_tree() or Jogo.fase != "aberta":
		return
	n = mini(n, max_clientes())
	sem_rua = true
	var anota := tem_funcao("cozinheiro") and (tem_funcao("garcom") or tem_funcao("atendente"))
	for k in n:
		_novo_cliente()
		var c: Cliente = clientes[-1]
		if anota and k < n / 2:
			anotar_pedido(c, "atendente")
	sem_rua = false
	for c: Cliente in clientes:
		c.ja_estava(_rng)
	if n == 0 or not anota:
		return
	for k in mini(2, max_clientes() - clientes.size()):
		_comendo_ja(k)


## Um freguês no meio da refeição: a comida dele já está na conta do dia, então vai embora sem deixar dinheiro.
func _comendo_ja(k: int) -> void:
	_numero_cliente += 1
	var p := Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, false, receitas_possiveis(), [], [])
	var c := Cliente.new()
	c.name = "Cliente%d" % _numero_cliente
	add_child(c)
	c.preparar(self, _numero_cliente, "normal", p, _rng)
	if c.crianca:
		Bebidas.tirar_alcool(p)
	c.global_position = nascer
	if not reservar_assento(c):
		c.queue_free()
		return
	clientes.append(c)
	c.estado = "esperando"
	c.ja_estava(_rng)
	var lanche := {"tipo": "lanche", "ingredientes": p.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "", "numero": c.numero}
	var prato := str(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(p.receita, {}).get("prato", ""))
	if prato != "":
		lanche["prato"] = prato
	if c.comecar_a_comer(lanche):
		c._comendo_t = float(Dados.cfg("tempo_comer_segundos", 14.0)) * (0.2 + 0.35 * k)
	else:
		c.sair()


## O jogador vai pra outra unidade com a loja aberta: o que já foi servido se paga, as entregas chegam, e quem ainda espera
## fica com a equipe. Devolve {pendentes, sujeira} pro Imperio.trocar.
func passar_pra_equipe() -> Dictionary:
	if Jogo.fase != "aberta":
		return {"sujeira": sujeira_no_chao()}
	seguranca.limpar()
	for l in lanches_prontos.duplicate():  # prato pronto na janela: entregue
		if is_instance_valid(l):
			for c: Cliente in esperando.duplicate():
				if c.numero == int(l.lanche.get("numero", 0)):
					lanche_pronto_retirado(l)
					c.receber_lanche(l.lanche, float(l.lanche.get("gorjeta_mult", 1.0)))
					break
	if delivery != null and delivery.pessoal.get("estado") == "rua":
		delivery.cancelar(delivery.pessoal)
	var pendentes := delivery.encerrar_viagens() if delivery != null else 0
	if drive != null:
		pendentes += drive.limpar()
	var valor := 0.0
	var gorjeta := 0.0
	for c: Cliente in clientes:
		if not is_instance_valid(c) or c.estado == "saindo":
			continue
		if c.estado != "comendo":
			pendentes += 1
		elif c.pagamento.get("paga", false):
			valor += float(c.pagamento.get("valor", 0.0))
			gorjeta += float(c.pagamento.get("gorjeta", 0.0))
	recolher_dinheiro_restante()
	if valor + gorjeta > 0.0:
		guardar_dinheiro(valor, gorjeta)
	return {"pendentes": pendentes, "sujeira": sujeira_no_chao()}


## Por que não dá pra sair desta loja agora ("" = dá).
func motivo_sair() -> String:
	if not jogador.mao_vazia():
		return Dados.t("troca_motivo_mao")
	return Dados.t("troca_motivo_fiscal") if is_instance_valid(fiscal) else ""


## Hora do relógio da loja (8.0 abre ... 20.0 fecha), contínua.
func hora_atual() -> float:
	var abre := float(Dados.cfg("hora_abre", 8))
	var fecha := float(Dados.cfg("hora_fecha", 20))
	var frac := clampf(tempo_dia / Ritmo.duracao_dia(), 0.0, 1.0)
	return abre + (fecha - abre) * frac


func hora_do_dia() -> String:
	var horas := hora_atual()
	return "%02d:%02d" % [int(horas), int(fmod(horas, 1.0) * 60.0) / 10 * 10]


var _hora_luz := -1.0
var _luz_fachada: OmniLight3D
var fachada: Fachada


## A frente da loja com a identidade da unidade. No Dia 0 ela ainda não tem nome na porta.
var _frente_vista := "[]"


func refazer_fachada() -> void:
	_frente_vista = str(Paredes.vaos_da_frente(self))
	if fachada != null:
		fachada.free()
		fachada = null
	if Jogo.dia == 0:
		return
	var r := retangulo_lote()
	var ident := Identidade.atual()
	fachada = Fachada.criar(ident, Imperio.nome(Imperio.atual()), r.position.x - 0.2, r.end.x + 0.2, Negocio.atual().dados.has("vitrine"), Jogo.nivel, Paredes.vaos_da_frente(self))
	fachada.position = Vector3(0, 0, r.end.y + 0.2)
	add_child(fachada)
	if _luz_fachada != null:
		_luz_fachada.light_color = Color(str(ident["luz"]))
	_hora_luz = -1.0


## Céu e lâmpadas seguem o relógio. Refaz só quando a hora anda um pouquinho (1 min do jogo), não a cada quadro.
func _atualizar_luz() -> void:
	var h := hora_atual()
	if ceu == null or absf(h - _hora_luz) < 0.016:
		return
	_hora_luz = h
	ceu.area_dentro = area_coberta()
	ceu.definir_hora(h)
	for par in _luzes_teto:
		(par[0] as OmniLight3D).light_energy = ENERGIA_LAMPADA * ceu.lampadas
	if is_instance_valid(_pocas):
		_pocas.definir_forca(ceu.lampadas)
	# de noite a loja derrama luz quente na calçada (chama o freguês e separa o dentro do fora)
	if _luz_fachada == null:
		_luz_fachada = OmniLight3D.new()
		_luz_fachada.name = "LuzFachada"
		_luz_fachada.omni_range = 7.0
		_luz_fachada.light_color = Color(str(Identidade.atual()["luz"]))
		add_child(_luz_fachada)
	_luz_fachada.position = Vector3(0, 2.7, retangulo_lote().end.y + 1.5)
	if fachada != null:
		fachada.noite(float(ceu.estado.get("noite", 0.0)))
	_luz_fachada.light_energy = 4.0 * float(ceu.estado.get("noite", 0.0)) * (0.35 if ceu.escuro > 0.5 else 1.0)


# --- Você longe da loja --------------------------------------------------------------------------------

const LONGE_M := 12.0  # do outro lado da rua ainda é perto
const LONGE_S := 4.0  # passar na esquina não conta
var _fora_ha := 0.0
var _rever_pedidos := 0.0


## O jogador saiu pra explorar (faz uns segundos): a equipe toca a loja sozinha, sem esperar por ele.
func voce_longe() -> bool:
	return _fora_ha >= LONGE_S


func _ver_se_saiu(delta: float) -> void:
	var fora := jogador != null and is_instance_valid(jogador) and not retangulo_lote().grow(LONGE_M).has_point(Vector2(jogador.global_position.x, jogador.global_position.z))
	_fora_ha = _fora_ha + delta if fora else 0.0
	_rever_pedidos -= delta
	if _rever_pedidos <= 0.0:
		_rever_pedidos = 1.0
		_acudir_pedidos()
		if _voce_cozinhando():
			_cozinhou_em = relogio


## Pedido sem dono volta pro quadro: o que você anotou e deixou pra trás, e o que era da equipe mas não está com ninguém
## (o prato foi pro lixo, o cozinheiro saiu). Sem isto o freguês esperava pra sempre e o dia não fechava.
func _acudir_pedidos() -> void:
	for c in esperando + de_fora():  # sem tipo: pode ter um que já foi embora
		if not is_instance_valid(c) or c.estado != "esperando":
			continue
		var de_quem: String = c.pedido.responsavel
		if not (de_quem == "funcionario" or (de_quem == "jogador" and voce_longe() and tem_funcao("cozinheiro"))) or _com_alguem(c):
			continue
		c.reservado = false
		c.pedido.responsavel = "atendente"
		if not tickets.has(c.pedido):
			tickets.append(c.pedido)
		Eventos.pedidos_mudaram.emit()


# --- Você e o cozinheiro na mesma cozinha -----------------------------------------------------------------
# O que VOCÊ anota também vai pra cozinha: com cozinheiro na equipe, ele pega. Só fica de fora o pedido que você já está
# fazendo com as suas mãos (um por vez), pra ninguém fazer o mesmo prato duas vezes.

const SUA_VEZ_S := 3.0  # depois de anotar, o tempo de você ir pra chapa se quiser fazer esse
const LARGOU_S := 10.0  # sem mexer em comida há tanto tempo, o prato começado não segura mais o pedido
var _cozinhou_em := -99.0


## Tem comida na sua mão, uma bancada aberta na tela, ou coisa sua no fogo e na tábua com você ali perto?
func _voce_cozinhando() -> bool:
	if jogador == null or not is_instance_valid(jogador):
		return false
	if montagem_aberta() or str(jogador.segurando.get("tipo", "")) in ["carne", "fritas", "batata_palito", "lanche", "pizza", "massa", "bebida", "copo", "extra"]:
		return true
	var perto := func(o: Variant) -> bool: return is_instance_valid(o) and (o as Node3D).global_position.distance_to(jogador.global_position) < 4.0
	if perto.call(bancada) and (bancada.preparando() or not bancada.montagem.is_empty() or bancada.palitos):
		return true
	for tipo in ["chapa", "fogao"]:
		for f: Chapa in PostosTrabalho.de(self, tipo):
			if perto.call(f) and f.carnes.any(func(c): return c.get("dono") == null and f.ponto(c) != "queimado"):
				return true
	return PostosTrabalho.de(self, "fritadeira").any(func(f): return perto.call(f) and f.cestos.any(func(c): return bool(c.get("fritando", false)) and c["dono"] == null))


## O pedido em que você está trabalhando agora (null = nenhum): o que a bancada mostra ou, sem ela aberta, o mais antigo.
func seu_pedido() -> Pedido:
	if relogio - _cozinhou_em > LARGOU_S:
		return null
	if _tela_aberta is TelaMontagem:
		return (_tela_aberta as TelaMontagem).ticket_atual()
	var meus := tickets.filter(func(p): return p is Pedido and p.responsavel == "jogador")
	return meus[0] if not meus.is_empty() else null


var _avisou_nao_sabe: Array = []


## Quem espera a comida sem estar dentro da loja, como clientes: o delivery (na calçada) e os carros do drive-thru.
func de_fora() -> Array:
	return (delivery.na_calcada() if delivery != null else []) + (drive.esperando() if drive != null else [])


## De fora, o pedido que a cozinha pode começar agora (null = nenhum).
func pra_cozinhar_de_fora(serve: Callable) -> Cliente:
	var c: Cliente = drive.pra_cozinheiro(serve) if drive != null else null  # o carro está esperando ali: vai primeiro
	return c if c != null or delivery == null else delivery.pra_cozinheiro(serve)


## Pra quem levar o prato `numero` de quem está fora (null = não é de fora, ou ninguém pode receber ainda).
func quem_recebe_de_fora(numero: int) -> Cliente:
	var c: Cliente = drive.quem_recebe(numero) if drive != null else null
	return c if c != null or delivery == null else delivery.quem_recebe(numero)


func tem_pedido_de_fora(numero: int) -> bool:
	return (delivery != null and delivery.tem_pedido(numero)) or (drive != null and drive.tem_pedido(numero))


## O cozinheiro parado com pedido no quadro parecia defeito: se é um prato que ele não aprendeu, ele avisa (uma vez por prato).
func _ver_se_sabem(p: Pedido) -> void:
	if _avisou_nao_sabe.has(p.receita):
		return
	var cozinha := funcionarios_nos.filter(func(f): return is_instance_valid(f) and str(f.dados.get("funcao", "")) == "cozinheiro" and not Carreira.fora(f.dados))
	if cozinha.is_empty() or not PratosChef.eh_receita(p.receita) or cozinha.any(func(f): return f.aprendeu(p.receita)):
		return
	_avisou_nao_sabe.append(p.receita)
	Eventos.avisar(Dados.t("coz_nao_sabe", {"quem": cozinha[0].nome(), "prato": Dados.nome_receita(p.receita)}), "info")


## A cozinha pode começar esse?
func _pra_cozinha(c: Cliente) -> bool:
	if c.pedido.responsavel == "atendente":
		return c.pedido != seu_pedido()
	return c.pedido.responsavel == "jogador" and professor() == null and not is_instance_valid(tutorial) and not c.fixo.has("familia") \
		and relogio - float(c.get_meta("anotado_em", -99.0)) >= SUA_VEZ_S and c.pedido != seu_pedido() and not _com_alguem(c)


## O pedido dele está sendo feito, na janela, na mão de alguém da equipe ou na sua?
func _com_alguem(c: Cliente) -> bool:
	if jogador != null and (jogador.segura("lanche") and int(jogador.segurando.get("numero", c.numero)) in [0, c.numero] or not jogador.lanche_da_bandeja(c.numero, false).is_empty()):
		return true
	return lanches_prontos.any(func(l): return is_instance_valid(l) and int(l.lanche.get("numero", 0)) == c.numero) \
		or funcionarios_nos.any(func(f): return is_instance_valid(f) and f.cliente == c)


## O que dá pra pedir agora: com você longe, só o que a equipe sabe fazer e ainda tem com o quê.
func receitas_pra_pedir() -> Array:
	var todas := receitas_possiveis()
	if not voce_longe() or not tem_funcao("cozinheiro"):
		return todas
	return todas.filter(func(r):
		if PratosChef.eh_receita(r) and not Funcionario.aprendeu(r):
			return false
		return (Dados.ramo(Jogo.ramo)["cardapio"][r]["ingredientes"] as Array).all(func(i): return Jogo.tem_na_estacao(i) or int(Jogo.estoque_reserva.get(i, 0)) > 0))


# --- Fechar com gente esperando ------------------------------------------------------------------------

const ULTIMA_HORA := 0.9  # fração do dia em que a loja avisa que vai fechar
const DESPEDIDA_S := 8.0
const PARADO_S := 8.0  # sem ninguém trabalhando, não é só o intervalo entre um pedido e outro
var _fechando_ha := 0.0
var _parado_ha := 0.0
var _pediu_fechar := -99.0


## Quem ainda espera alguma coisa da loja (quem come ou já vai saindo não conta).
func pendentes() -> int:
	return clientes.filter(_falta_atender).size() + (delivery.na_cozinha().size() if delivery != null else 0) + (drive.pendentes().size() if drive != null else 0)


func _falta_atender(c: Variant) -> bool:
	return is_instance_valid(c) and not c.estado in ["saindo", "comendo"]


## Depois do horário e com você longe, quem não tem mais como ser atendido desiste: um pedido impossível (falta
## ingrediente, gente ou entregador) não segura o dia aberto pra sempre. Com você na loja ninguém é dispensado:
## dá pra atender com calma ou fechar pela porta.
func _fim_do_expediente(delta: float) -> void:
	_fechando_ha += delta
	if not voce_longe():
		_parado_ha = 0.0
		if delivery != null and delivery.sem_entregador():
			for e: Dictionary in delivery.na_cozinha():
				if not e.has("pessoal") and not e.has("festa"):
					delivery.cancelar(e)
		return
	if so_falta_a_moto():
		delivery.encerrar_viagens()
		return
	var ocupado := funcionarios_nos.any(func(f): return is_instance_valid(f) and f.ocupado())
	_parado_ha = 0.0 if ocupado else _parado_ha + delta
	if professor() != null or (_parado_ha < PARADO_S and _fechando_ha < 240.0):
		return
	if clientes.is_empty() and drive.ocioso() and delivery != null and delivery.na_rua():
		delivery.encerrar_viagens()  # só falta levar o que está pronto: a moto já volta pra buscar
		_parado_ha = 0.0
		return
	var sozinhos := _fechando_ha > 45.0
	for c in clientes.duplicate():
		if _falta_atender(c) and (sozinhos or c.nota_espera() <= 0.0):
			_desiste_no_fim(c)
	for c: CarroDrive in drive.pendentes():
		if sozinhos or c.cliente.nota_espera() <= 0.0:
			drive.desistir(c)
	if delivery != null and not delivery.na_rua():  # com moto na rua, ela volta e leva o próximo
		for e: Dictionary in delivery.na_cozinha():
			if sozinhos or delivery.sem_entregador() or delivery.restante(e) - _fechando_ha < -0.5 * Delivery.prazo(e):
				delivery.cancelar(e)


func _desiste_no_fim(c: Cliente) -> void:
	cliente_desistiu(c)


## Loja vazia, só falta a moto voltar: dá pra encerrar sem esperar a viagem.
func so_falta_a_moto() -> bool:
	return Jogo.fase == "fechando" and clientes.is_empty() and (drive == null or drive.ocioso()) and delivery != null and delivery.na_cozinha().is_empty() and delivery.na_rua()


## Você decide fechar com gente esperando: a porta avisa uma vez, e na segunda manda todo mundo pra casa.
func fechar_assim_mesmo() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - _pediu_fechar > 6.0:
		_pediu_fechar = agora
		Eventos.avisar(Dados.t("aviso_fechar_assim", {"n": pendentes()}), "ruim")
		return
	_pediu_fechar = -99.0
	for c in clientes.duplicate():
		if _falta_atender(c):
			_mandar_embora(c)
	for c: CarroDrive in drive.pendentes():
		drive.desistir(c)
	if delivery != null:
		if delivery.pessoal.get("estado") == "rua":
			delivery.cancelar(delivery.pessoal)
		for e: Dictionary in delivery.na_cozinha():
			delivery.cancelar(e)


## Dá pra parar de receber gente agora? Na aula e enquanto alguém ensina, não.
func pode_fechar_mais_cedo() -> bool:
	return Jogo.fase == "aberta" and dia_zero == null and professor() == null and not is_instance_valid(tutorial)


## Virar a placa pra FECHADO: ninguém novo entra, quem está dentro termina, e o dia fecha como sempre. Pergunta uma vez.
func fechar_mais_cedo() -> void:
	if not pode_fechar_mais_cedo():
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - _pediu_fechar > 6.0:
		_pediu_fechar = agora
		Eventos.avisar(Dados.t("aviso_fechar_cedo"), "info")
		return
	_pediu_fechar = -99.0
	Visuais.tocar("pop_ui")
	Jogo.mudar_fase("fechando")


func _mandar_embora(c: Cliente) -> void:
	cliente_desistiu(c)


var relogio := 0.0  # segundos com a loja na tela, sem contar pausa (a turma mede o brinde por aqui)


func _process(delta: float) -> void:
	relogio += delta
	_atualizar_teto()
	_ver_se_saiu(delta)
	_atualizar_luz()
	Jogo.fracao_dia = fracao_do_dia()
	match Jogo.fase:
		"aberta":
			var aula := professor()
			# numa lição o relógio espera (cada capítulo do primeiro dia leva até uma hora certa) e só entra quem o professor chama
			tempo_dia = maxf(tempo_dia, minf(tempo_dia + delta, Ritmo.duracao_dia() * aula.ate_que_horas())) if aula != null else tempo_dia + delta
			if aula == null:
				_proximo_cliente -= delta
			if aula == null and not is_instance_valid(tutorial) and _visita_da_familia():
				_proximo_cliente = maxf(_proximo_cliente, 1.0)
			_eventos_do_dia()
			if not ultima_hora and aula == null and fracao_do_dia() >= ULTIMA_HORA:
				ultima_hora = true
				hud.vinheta("ultima", Dados.t("vinheta_ultima"), Dados.t("vinheta_ultima_sub"), Color("#C9762B"))
			if _proximo_cliente <= 0.0:
				_proximo_cliente = intervalo_clientes() * DiaEspecial.mult_intervalo(fracao_do_dia()) * Bairro.mult_intervalo() * Bigode.mult_intervalo(self) * patio.mult_intervalo() * _rng.randf_range(0.8, 1.2)
				var cabe := max_clientes()
				if tutorial != null and is_instance_valid(tutorial):
					cabe = 1  # no tutorial, um cliente de cada vez
					_proximo_cliente *= 1.5
				if clientes.size() < cabe and not (Ritmo.porta_encostada(fracao_do_dia()) and not clientes.is_empty()) and not recepcao.sortear(_rng, cabe - clientes.size()) and not _nova_turma(cabe - clientes.size()):
					_novo_cliente()
			if aula == null:
				_proxima_sujeira -= delta
			if _proxima_sujeira <= 0.0:
				_proxima_sujeira = Ritmo.esticar() * float(Dados.cfg("intervalo_sujeira_segundos", 25)) * _rng.randf_range(0.7, 1.3)
				criar_sujeira()
			if tempo_dia >= Ritmo.duracao_dia():
				Jogo.mudar_fase("fechando")
		"fechando":
			if _baixando_porta:
				if not porta.mexendo():
					_baixando_porta = false
					_terminar_dia()
			elif clientes.is_empty() and (delivery == null or delivery.ocioso()) and drive.ocioso() and not hora_da_limpeza:
				var louca_suja := pia.suja if pia != null and is_instance_valid(pia) else 0
				var limpa := sujeira_no_chao() == 0 and louca_suja == 0
				if limpa and voce_longe():
					_baixar_porta()
				else:
					# tempinho depois de fechar: sem cliente nenhum, dá pra limpar com calma; a porta encerra o dia.
					# Com tudo limpo ele encerra sozinho, depois de uma despedida: o balanço não cai mais no meio do que se fazia
					hora_da_limpeza = true
					fecha_em = DESPEDIDA_S if limpa else 0.0
					hud.vinheta("fim", Dados.t("vinheta_fim"), Dados.t("vinheta_fim_sub", {"dia": Jogo.dia, "n": int(Jogo.registro.get("atendidos", 0))}), Color("#3E9B62"))
					if not limpa:
						Eventos.avisar(Dados.t("aviso_hora_limpeza"), "info")
			elif hora_da_limpeza and fecha_em > 0.0:
				if not tem_tela_aberta() and modo_obra == null:  # no computador ou na obra, o dia espera
					fecha_em -= delta
					if fecha_em <= 0.0:
						_baixar_porta()
			elif not hora_da_limpeza:
				_fim_do_expediente(delta)
	_caixa_automatico(delta)
	_ambiente_som(delta)


# --- Ambiente: o salão conversando (só com gente) e a rua (pássaros de dia, grilos à noite) ----------------

const VOLUME_AMBIENTE := {"salao_leve": -3.0, "salao_cheio": 0.0, "rua_dia": 0.0, "rua_noite": 0.0}
var _ambiente: Dictionary = {}  # id do som -> AudioStreamPlayer em laço
var _salao_cheio := false


func _ambiente_som(delta: float) -> void:
	var n := clientes.size()
	var cheio := int(Dados.cfg("vozerio_cheio_a_partir", 4))
	_salao_cheio = n >= cheio or (_salao_cheio and n >= cheio - 1)  # folga: um cliente saindo não troca o som
	var h := hora_atual()
	var noite := h < 6.0 or h >= 18.5
	# da rua chega só um fiapo dentro da loja; na calçada ela abre
	var fora := jogador != null and is_instance_valid(jogador) and jogador.global_position.z > porta_entrada.z + 0.3
	for id in VOLUME_AMBIENTE:
		if not _ambiente.has(id):
			_ambiente[id] = Som.criar_laco(id, "Ambiente_" + id)
			add_child(_ambiente[id])
		var liga: bool = n > 0 and _salao_cheio == (id == "salao_cheio") if id.begins_with("salao_") else noite == (id == "rua_noite")
		var alvo := float(VOLUME_AMBIENTE[id]) if liga else Som.MUDO
		if liga and id.begins_with("salao_") == fora:
			alvo -= 9.0  # o que está do outro lado da porta soa abafado
		Som.levar(_ambiente[id], alvo, delta)


## Segundos entre um cliente e outro, e quantos cabem aqui dentro: os outros ramos têm a sua conta.
func intervalo_clientes() -> float:
	return Jogo.intervalo_clientes()


func max_clientes() -> int:
	return Jogo.max_clientes()


## A loja já esvaziou: o jogador limpa e fecha a porta (Porta.interagir) pra encerrar o dia.
func encerrar_dia() -> void:
	if Jogo.fase == "fechando" and hora_da_limpeza:
		_baixar_porta()


var _baixando_porta := false


## A porta desce e, quando ela bate no chão, vem o balanço (_process).
func _baixar_porta() -> void:
	hora_da_limpeza = false
	fecha_em = 0.0
	_baixando_porta = true
	porta.fechar()
	Visuais.tocar("porta_enrolar")


func _terminar_dia() -> void:
	hora_da_limpeza = false
	fecha_em = 0.0
	if modo_obra != null:
		modo_obra.fechar()  # o balanço vem com a loja de pé
	seguranca.limpar()
	recolher_dinheiro_restante()
	var emb := Embalagens.estacao(self)
	if emb != null:
		emb._limpar()
	var n := sujeira_no_chao()
	if n > 0:
		Jogo.penalizar_reputacao(n * float(Dados.cfg("penalidade_reputacao_sujeira_noite", 0.08)))
	var louca := pia.suja if pia != null and is_instance_valid(pia) else 0
	if louca > 0:
		Jogo.penalizar_reputacao(louca * float(Dados.cfg("penalidade_louca_suja_noite", 0.03)))
	Jogo.registro["sujeira_noite"] = n + louca
	Jogo.mudar_fase("balanco")
	var tela := TelaBalanco.new()
	tela.sujeira_deixada = n
	tela.louca_deixada = louca
	tela.loja = self
	abrir_tela(tela)


func proximo_dia(balanco: Dictionary) -> void:
	fechar_tela()
	var nivel_antes := Jogo.nivel
	# a cortina fecha, o dia vira por trás e ela abre no "Dia N" com as novidades (TransicaoDia)
	TransicaoDia.tocar(self, func():
		Carreira.fim_do_dia(Jogo.funcionarios, charme_estrelas())
		Jogo.fechar_dia(balanco)
		_preparar_dia(),
		[], Callable(), nivel_antes)


# --- Clientes -----------------------------------------------------------------

var proximo_fixo := ""  # o próximo a entrar é este cliente fixo; "-" = um comum, sem sorteio (Laboratorio)


func _novo_cliente() -> void:
	if receitas_pra_pedir().is_empty():
		return  # você longe e a despensa vazia: ninguém entra pra esperar o que não vem
	_numero_cliente += 1
	var tipos: Dictionary = Dados.clientes["tipos"]
	var total := 0.0
	for k in tipos:
		total += float(tipos[k].get("peso", 1)) * Conversas.peso_tipo(k)
	var sorteio := _rng.randf() * total
	var tipo: String = tipos.keys()[0]
	for k in tipos:
		sorteio -= float(tipos[k].get("peso", 1)) * Conversas.peso_tipo(k)
		if sorteio <= 0.0:
			tipo = k
			break
	if not Ritmo.aceita_pressa(float(tipos[tipo].get("paciencia", 180))):
		tipo = "normal"
	var presentes: Array = []
	for outro in clientes:
		if is_instance_valid(outro) and not outro.fixo.is_empty():
			presentes.append(str(outro.fixo.get("id", "")))
	var fixo := Bairro.quem_vem(self, _rng, presentes) if proximo_fixo == "" else Bairro.fixo(proximo_fixo)  # quem combinou de voltar
	var comum := proximo_fixo == "-"
	if fixo.is_empty() and not comum:
		fixo = ClientesFixos.sortear(_rng, Progressao.nivel_rede(), Jogo.dia, Jogo.fixos, presentes + Bairro.ausentes())
	proximo_fixo = ""
	if fixo.is_empty() and not comum:
		var parente := Escola.quem_volta(_rng, presentes, self)
		if parente != "":  # a família volta como freguesa, sem lição
			fixo = Escola.pessoa(parente)
			var p := Escola.pedido(parente)
			p.fala = "%s: %s" % [fixo["nome"], Dados.t("fam_%s_voltou" % parente)]
			_entrar(p, "normal", fixo)
			return
	var receitas := Escola.filtrar_receitas(receitas_pra_pedir())  # o que ainda não foi ensinado ninguém pede
	var pedido: Pedido
	if fixo.is_empty():
		pedido = Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, fritadeira != null,
			receitas, sabores_disponiveis(), extras_disponiveis())
	else:
		var id_fixo := str(fixo.get("id", ""))
		var voltou := float(Jogo.fixos.get(id_fixo, {}).get("ultima_nota", 0.0)) >= 4.0
		pedido = ClientesFixos.pedido(fixo, Dados.ramo(Jogo.ramo), _rng, fritadeira != null,
			receitas, sabores_disponiveis(), voltou)
		Bairro.ajustar_pedido(pedido, fixo, _rng, self, receitas)  # o costume dele e o que ele tem pra dizer
		if id_fixo != Conversas.RIVAL:
			Jogo.registrar_fixo(id_fixo)
		var chegou := Dados.t("aviso_fixo_chegou", {"nome": fixo.get("nome", "")})
		Visuais.ler_sem_travar(ClientesFixos.caminho_retrato(fixo), func(t): Eventos.avisar_retrato(chegou, t as Texture2D))
	var festa := DiaEspecial.receita_festival()
	if fixo.is_empty() and festa != "" and receitas.has(festa) \
			and _rng.randf() < float(DiaEspecial.cfg("eventos").get("festival_chance", 0.35)):
		pedido.receita = festa  # festival: muita gente pede a receita do dia
		pedido.sem.clear()
		pedido.mais.clear()
		pedido.fala = pedido._montar_fala(_rng, Dados.clientes)
	var do_tema := Cardapio.pedido_do_tema(_rng, receitas_pra_pedir()) if fixo.is_empty() else ""
	if do_tema != "":  # dia temático: a freguesia veio por causa daquela cozinha
		pedido = Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, fritadeira != null, [do_tema], sabores_disponiveis(), extras_disponiveis())
	if fixo.is_empty() and do_tema == "" and EspecialDaCasa.vale_hoje() and receitas_pra_pedir().has(EspecialDaCasa.ID) \
			and _rng.randf() < float(EspecialDaCasa.cfg().get("chance", 0.24)) * float(Dados.ramo(Negocio.PADRAO)["cardapio"][EspecialDaCasa.ID]["peso"]) / 3.0:
		pedido = Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, fritadeira != null, [EspecialDaCasa.ID], sabores_disponiveis(), extras_disponiveis())  # leu o quadro do balcão
	if Escola.ativa():
		var antes := pedido.resumo()
		Escola.ajustar(pedido)
		if pedido.resumo() != antes and fixo.is_empty():
			pedido.fala = pedido._montar_fala(_rng, Dados.clientes)
	var da_rede := RedeVaral.quem_vem(_rng, receitas) if fixo.is_empty() and not _critico_vem and not comum else {}
	if not da_rede.is_empty():  # leu no Varal e veio
		pedido = RedeVaral.pedido(da_rede, self, _rng, pedido)
	var critico := _critico_vem and fixo.is_empty()
	if critico:
		_critico_vem = false
		tipo = "exigente"
	if not critico and da_rede.is_empty():
		Conversas.preparar(pedido, fixo, _rng, self)  # traz assunto?
	var c := _entrar(pedido, tipo, fixo, critico)
	if critico:
		c.falar(Dados.t("critico_fala"), 3.5)
		Eventos.avisar(Dados.t("aviso_critico_chegou"))


## Chega uma turma no lugar de um cliente? Um fala no balcão por todos; os outros esperam do lado dele.
func _nova_turma(cabem: int) -> bool:
	if _critico_vem or is_instance_valid(tutorial) or is_instance_valid(dia_zero) or receitas_pra_pedir().is_empty():
		return false
	var por_mesa := {}
	for l: Dictionary in lugares_livres().filter(recepcao.deixa_sentar):
		por_mesa[l["mesa"]] = int(por_mesa.get(l["mesa"], 0)) + 1
	var n := Turma.sortear(_rng, cabem, int(por_mesa.values().max()) if not por_mesa.is_empty() else 0, DiaEspecial.eh_rush(fracao_do_dia()))
	if n == 0:
		return false
	var t := chegar_turma(n)
	for m in por_mesa:
		if int(por_mesa[m]) >= n and (recepcao.mesa_guardada(t) == null or int(por_mesa[m]) < int(por_mesa[recepcao.mesa_guardada(t)])):
			recepcao.guardar(t, m)  # a menor em que cabem: ninguém senta nela enquanto eles pedem
	_proximo_cliente *= 0.6 * n  # vieram vários de uma vez: a rua dá um respiro
	return true


func chegar_turma(n: int) -> Turma:
	var t := Turma.nova()
	for i in n:
		_numero_cliente += 1
		var p := Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, fritadeira != null,
			Escola.filtrar_receitas(receitas_pra_pedir()), sabores_disponiveis(), extras_disponiveis())
		_entrar(p, "normal", {}, false, t)
	t.lider().pedido.fala = t.fala()
	Eventos.avisar(Dados.t("cv_turma_chegou", {"nome": t.nome}), "info")
	_atualizar_filas()
	return t


func _brinde(t: Turma, valor: float) -> void:
	Eventos.avisar(Dados.t("cv_turma_brinde", {"nome": t.nome, "valor": Dados.reais(valor)}), "bom")
	Bairro.espalhar("turma")
	Jogo.contar("turmas")
	for c in t.membros:
		if is_instance_valid(c) and c.estado != "saindo":
			Efeitos.coracoes(self, (c as Cliente).global_position + Vector3.UP * 2.0)
	Visuais.tocar("comemoracao", -8.0)


## Alguém da turma foi servido. Devolve a gorjeta do brinde, se foi o último e comeram juntos.
func serviu_da_turma(c: Cliente, nota: float) -> float:
	var brinde := c.turma.recebeu(nota, relogio, c.pedido.responsavel != "jogador")
	if brinde > 0.0:
		_brinde(c.turma, brinde)
	if c.turma is GrupoMesa:
		recepcao.serviu(c.turma)
	return brinde


## Um cliente entra na loja com esse pedido e vai pra fila.
func _entrar(pedido: Pedido, tipo: String, fixo: Dictionary, critico := false, turma: Turma = null) -> Cliente:
	if not fixo.has("familia") and not Escola.ativa():
		Embalagens.ajustar(self, pedido, _rng, false, not critico and turma == null)
	Conversas.chamar(pedido)
	var c := Cliente.new()
	c.name = "Cliente%d" % _numero_cliente
	c.fixo = fixo
	c.critico = critico
	c.turma = turma
	add_child(c)
	c.preparar(self, _numero_cliente, tipo, pedido, _rng)
	if c.crianca:
		Bebidas.tirar_alcool(pedido, _rng)  # bebida com álcool, só adulto pede
	# paciência menor quando o preço está alto
	c.paciencia_max /= pow(Jogo.preco_mult, 1.2)
	c.paciencia_max *= Charme.mult_paciencia(charme_estrelas()) * Ambiente.mult_paciencia(self)  # loja bonita: o cliente espera mais feliz
	c.paciencia_max *= Charme.mult_paciencia_local(decoracao_balcao())  # balcão enfeitado: a fila espera com calma
	c.paciencia_max *= Bairro.mult_paciencia(str(fixo.get("id", "")))  # amigo da casa espera melhor
	c.paciencia_max *= DiaEspecial.mult_paciencia()  # chuva: mais paciência; boato do rival: menos
	var ritmo := Ritmo.mult_paciencia(pedido)  # iniciante, prato comprido e prato novo: mais tempo
	c.paciencia_max *= ritmo
	c.queda *= ritmo
	if turma != null:
		c.paciencia_max *= float(GrupoMesa.regra("paciencia", 1.5) if turma is GrupoMesa else Turma.cfg("paciencia", 1.4))  # conversando, o tempo passa
	c.paciencia = c.paciencia_max
	c.global_position = nascer + Vector3(_rng.randf_range(-2, 2), 0, 0)
	clientes.append(c)
	if turma != null:
		turma.membros.append(c)
		c.global_position = nascer + Vector3(0.9 * ((turma.membros.size() - 1) % 4), 0, 0.9 * ((turma.membros.size() - 1) / 4))
		if turma is GrupoMesa:  # quer mesa, não balcão (Recepcao)
			c.estado = "grupo"
			if vida != null:
				vida.fregueses.trazer(c)
			return c
	if vida != null and vida.fregueses.trazer(c):  # vem andando pela calçada: entra na fila quando chegar (chegou_da_rua)
		return c
	if turma != null:
		if not turma.eh_lider(c):  # quem fala é o primeiro
			c.estado = "fila"
			return c
	fila_pedido.append(c)
	_atualizar_filas()
	return c


## Quem veio pela calçada (ou desceu do carro) chegou na frente da loja: agora sim entra na fila. A turma entra junta.
func chegou_da_rua(c: Cliente) -> void:
	if c.estado != "entrando" or c is ClienteVarejo:
		return
	var quem: Array = [c] if c.turma == null else c.turma.membros.filter(func(m): return is_instance_valid(m) and m.estado == "entrando")
	for m: Cliente in quem:
		m.estado = "fila"
		if m.turma == null or m.turma.eh_lider(m):
			fila_pedido.append(m)
	_atualizar_filas()


func _atualizar_filas() -> void:
	for k in range(fila_pedido.size() - 1, -1, -1):  # quem sumiu da loja no meio da fila (troca de loja, Mod Menu)
		if not is_instance_valid(fila_pedido[k]):
			fila_pedido.remove_at(k)
	for c in clientes:  # quem ia falar pela turma foi embora: cada um pede o seu
		if is_instance_valid(c) and c.turma != null and c.estado == "fila" and not fila_pedido.has(c) and c.pedido.responsavel == "" \
				and (c.turma.lider() == null or not c.turma.lider() in fila_pedido):
			fila_pedido.append(c)
	var g := guiches()
	var vagos: Array = range(g.size())
	for c: Cliente in fila_pedido:  # quem já está sendo atendido não troca de guichê
		if c.guiche >= g.size() or not vagos.has(c.guiche):
			c.guiche = -1
		vagos.erase(c.guiche)
	var atras := 0
	for c: Cliente in fila_pedido:
		if c.guiche < 0 and not vagos.is_empty():
			c.guiche = vagos.pop_front()
		if c.guiche >= 0:
			c.estado = "balcao"
			c.ir_para(g[c.guiche])
		else:
			atras += 1
			c.estado = "fila"
			c.ir_para(ponto_pedido + frente_balcao * ESPACO_FILA * atras)
	for c: Cliente in fila_pedido:  # os amigos esperam do lado de quem fala
		if c.turma == null or not c.turma.eh_lider(c):
			continue
		var onde: Vector3 = g[c.guiche] if c.guiche >= 0 else ponto_pedido + frente_balcao * ESPACO_FILA
		var k := 0
		for m in c.turma.membros:
			if is_instance_valid(m) and m.estado == "fila" and not fila_pedido.has(m):
				m.ir_para(ponto_livre_perto(onde + frente_balcao * 0.9 + frente_balcao.cross(Vector3.UP) * (0.6 if k == 0 else -0.6)))
				k += 1
	var em_pe := 0
	for c in esperando:
		if not (c as Cliente).assento.is_empty():
			(c as Cliente).ir_sentar()  # espera o pedido sentado na mesa
		else:
			c.ir_para(ponto_espera(em_pe))
			em_pe += 1


func quantidade_sujeira() -> int:
	var n := sujeira_no_chao()
	for p in pratos_na_mesa:
		if is_instance_valid(p) and (p as PratoNaMesa).sujo:
			n += 1  # louça suja largada na mesa também incomoda
	return n


## Onde se faz pedido: na frente do balcão e, com mais atendentes no serviço, um guichê pra cada um: na frente do caixa,
## dos outros caixas e dos outros módulos de balcão que a loja tiver.
func guiches() -> Array[Vector3]:
	var g: Array[Vector3] = [ponto_pedido]
	var quantos := 0
	for f in funcionarios_nos:
		if is_instance_valid(f) and str(f.dados.get("funcao", "")) == "atendente" and not Carreira.fora(f.dados):
			quantos += 1
	if quantos < 2:
		return g
	var lado := frente_balcao.cross(Vector3.UP)
	var pontos: Array[Vector3] = [caixa_frente]
	for o in pecas:
		if is_instance_valid(o) and not o.is_queued_for_deletion() and o != caixa and o is CaixaRegistradora:
			pontos.append(ponto_da_peca(o, "ponto_cliente"))
	pontos.append_array([ponto_pedido + lado * 1.1, ponto_pedido - lado * 1.1])
	for o in pecas:
		if is_instance_valid(o) and not o.is_queued_for_deletion() and o != balcao and str(Dados.peca((o as ObjetoLoja).id_peca).get("papel", "")) == "balcao":
			pontos.append(ponto_da_peca(o, "ponto_pedido"))
	for p in pontos:
		if g.size() >= quantos:
			break
		p.y = 0.0
		if g.all(func(q): return p.distance_to(q) >= 0.9) and (nav == null or nav.livre(p)):
			g.append(p)
	return g


## Quem está no balcão esperando alguém anotar: o mais perto de `perto` ou, sem isso, o primeiro da fila.
## `da_equipe`: quem quer falar com você fica de fora por um tempinho (Conversas.espera_dono).
func cliente_aguardando_anotacao(perto := Vector3.INF, da_equipe := false) -> Cliente:
	var melhor: Cliente = null
	for c: Cliente in fila_pedido:
		if c.estado != "balcao" or not c.chegou() or c.pedido.responsavel != "" or c.reservado or (da_equipe and Conversas.espera_dono(c)):
			continue
		if perto == Vector3.INF:
			return c
		if melhor == null or c.global_position.distance_to(perto) < melhor.global_position.distance_to(perto):
			melhor = c
	return melhor


## Sabores que as estações de bebida da loja servem (o que o cliente pode pedir).
func sabores_disponiveis() -> Array:
	var lista: Array = []
	for m in maquinas_bebida:
		if is_instance_valid(m):
			for s in (m as MaquinaBebida).sabores:
				if not lista.has(s) and Bebidas.liberada(str(s)) and Bebidas.tem_guardado(str(s)):  # acabou de vez: ninguém pede
					lista.append(s)
	return lista


## Estação que serve esse sabor (null se não tem).
## Extras (salgados, doces, sorvete) que alguma estação da loja serve.
func extras_disponiveis() -> Array:
	var lista: Array = []
	for e in estacoes_extras:
		if is_instance_valid(e):
			for id in (e as VitrineExtras).itens:
				if not lista.has(id):
					lista.append(id)
	return lista


func estacao_do_extra(id: String) -> VitrineExtras:
	for e in estacoes_extras:
		if is_instance_valid(e) and (e as VitrineExtras).itens.has(id):
			return e
	return null


func maquina_do_sabor(sabor: String) -> MaquinaBebida:
	for m in maquinas_bebida:
		if is_instance_valid(m) and (m as MaquinaBebida).sabores.has(sabor):
			return m
	return null


## Tem alguém dessa função na equipe?
func tem_funcao(funcao: String) -> bool:
	for f in funcionarios_nos:
		if is_instance_valid(f) and str(f.dados.get("funcao", "")) == funcao and not Carreira.fora(f.dados):
			return true
	return false


## Cliente cujo pedido já foi anotado (por você ou pelo atendente) e ninguém está fazendo: o cozinheiro pega daqui.
## `serve` escolhe: sem isso, um pedido que o cozinheiro não sabe fazer trancava os que vinham atrás.
func pedido_sem_cozinheiro(serve := Callable()) -> Cliente:
	for c in esperando:
		if is_instance_valid(c) and c.estado == "esperando" and _pra_cozinha(c) and not c.reservado and (not serve.is_valid() or serve.call(c.pedido)):
			return c
	return null


func anotar_pedido(c: Cliente, quem: String) -> void:
	if quem != "jogador":
		Conversas.equipe_respondeu(c)
	c.pedido.responsavel = quem
	c.set_meta("anotado_em", relogio)
	_receita_nova(c.pedido.receita, quem)
	fila_pedido.erase(c)
	esperando.append(c)
	c.estado = "esperando"
	if not c.fixo.has("familia") or bool(Escola.visita(c.fixo["familia"]).get("senta", false)):
		reservar_assento(c)  # tem mesa livre? espera sentado e come lá
	c.devolver_coracoes(float(Dados.clientes.get("coracoes_anotar", 1)))  # atenção devolve coração
	if not c.fixo.is_empty():
		c.falar(ClientesFixos.fala(c.fixo, "esperando"), 3.0)
	if quem == "jogador":
		Progressao.ganhar("anotar_pedido")
	if quem == "jogador" or quem == "atendente":
		tickets.append(c.pedido)  # do atendente: fica no quadro até o cozinheiro pegar (ou o jogador fazer)
		if not c.turma is GrupoMesa:  # a mesa inteira ganha um aviso só (Recepcao.anotar)
			Eventos.avisar(Dados.t("aviso_pedido_anotado", {"n": c.numero}))
		if PizzaVisual.eh_receita(c.pedido.receita) and not _avisou_pizza:
			_avisou_pizza = true
			Eventos.avisar(Dados.t("aviso_pizza_nova"), "bom")
		if PratosMundo.tem(c.pedido.receita):  # a primeira vez de cada estação
			var est := PratosChef.estacao_da_receita(c.pedido.receita)
			if not _avisou_estacao.has(est):
				_avisou_estacao.append(est)
				Eventos.avisar(Dados.t("aviso_mundo_novo", {"prato": Dados.nome_receita(c.pedido.receita), "estacao": Dados.t("peca_" + est)}), "bom")
		elif PratosChef.eh_receita(c.pedido.receita) and not _avisou_chef:
			_avisou_chef = true
			Eventos.avisar(Dados.t("aviso_chef_novo"), "bom")
	_ver_se_sabem(c.pedido)
	if c.pedido.viagem and not _avisou_viagem:  # a primeira vez: onde se embala
		_avisou_viagem = true
		Eventos.avisar(Dados.t("emb_aviso_primeira", {"nome": Embalagens.nome(Embalagens.certa_do_pedido(c.pedido))}), "bom")
	Bairro.no_balcao(self, c)  # veio acertar o fiado?
	if not c.turma is GrupoMesa or c.turma.eh_lider(c):
		Visuais.tocar("anotar")
	if c.turma != null and c.turma.eh_lider(c):
		for m in c.turma.membros:  # quem falou pediu por todo mundo
			if is_instance_valid(m) and m != c and m.pedido.responsavel == "" and m.estado in ["fila", "balcao", "grupo"]:
				m.pedido.capricho = c.pedido.capricho
				anotar_pedido(m, "jogador" if quem == "jogador" else "atendente")
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func lanche_entregue(c: Cliente, vai_pagar: bool, lanche: Dictionary = {}) -> void:
	esperando.erase(c)
	tickets.erase(c.pedido)
	# com lugar na mesa: o prato vai pra mesa, ele come e paga deixando o dinheiro lá
	if vai_pagar and not c.assento.is_empty() and c.comecar_a_comer(lanche):
		_atualizar_filas()
		Eventos.pedidos_mudaram.emit()
		return
	liberar_assento(c)
	if vai_pagar:
		Visuais.tocar_em("pedido_entregue", c.global_position + Vector3.UP, -1.0)
		# paga deixando o dinheiro no balcão, na frente de onde recebeu, e vai embora
		if not c.pagamento.has("fiado"):
			deixar_dinheiro(c.global_position, float(c.pagamento.get("valor", 0.0)), float(c.pagamento.get("gorjeta", 0.0)))
		if professor() == null and _rng.randf() < chance_de_sujar():  # numa lição, a sujeira vem na hora dela
			criar_sujeira(c)
	c.sair()
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


# --- Lanche pronto do cozinheiro ---------------------------------------------

const ALTURA_BALCAOZINHO := JanelaEntrega.VAO_BAIXO
const VAGAS_JANELA := [-0.26, 0.26, 0.0]


## Janela de entrega (passa-prato entre cozinha e salão), ou null se não tiver.
func janela_entrega() -> ObjetoLoja:
	for o in pecas:
		if is_instance_valid(o) and o.id_peca == "janela_entrega":
			return o
	return null


## O cozinheiro deixa o lanche na janela de entrega; o jogador leva pro cliente.
func deixar_lanche_pronto(lanche: Dictionary) -> LanchePronto:
	var l := LanchePronto.new()
	add_child(l)
	var janela := janela_entrega()
	var i := 0  # o primeiro lugar livre: pelo total, um prato novo nascia dentro de outro
	while lanches_prontos.any(func(o): return is_instance_valid(o) and int(o.get_meta("vaga", -1)) == i):
		i += 1
	l.set_meta("vaga", i)
	if janela != null:
		var x: float = VAGAS_JANELA[i % VAGAS_JANELA.size()]
		l.global_position = janela.to_global(Vector3(x, ALTURA_BALCAOZINHO + 0.3 * int(i / VAGAS_JANELA.size()), 0.12))
		l.rotation.y = janela.rotation.y
		l.na_janela = true
	elif bancada != null:
		l.global_position = bancada.to_global(Vector3(0.3 * i, bancada.tamanho.y + 0.03, 0.15))
	l.preparar(self, lanche)
	lanches_prontos.append(l)
	Eventos.avisar(Dados.t("aviso_lanche_pronto", {"n": int(lanche.get("numero", 0))}), "bom")
	Visuais.tocar("sininho")
	Eventos.pedidos_mudaram.emit()  # a comanda passa a dizer que está na janela
	return l


## De quem é este lanche que você fez: o pedido em aberto que bate com ele ou, se nenhum bate, o mais parecido.
## null = ninguém esperando, ou só pedido que a equipe já está fazendo.
func dono_do_lanche(lanche: Dictionary) -> Cliente:
	var n := int(lanche.get("numero", 0))
	var todos: Array = esperando + de_fora()
	var melhor: Cliente = null
	var menos := INF
	for c in todos:
		if not is_instance_valid(c) or c.estado != "esperando" or (n != 0 and c.numero != n):
			continue
		if lanches_prontos.any(func(l): return is_instance_valid(l) and int(l.lanche.get("numero", 0)) == c.numero) \
				or funcionarios_nos.any(func(f): return is_instance_valid(f) and f.cliente == c):
			continue
		var erros := GuiaPedido.diagnostico(c.pedido, lanche).filter(func(e): return str(e["tipo"]) != "etapa").size()
		if erros < menos:
			menos = erros
			melhor = c
	return melhor


func lanche_pronto_retirado(l: LanchePronto) -> void:
	lanches_prontos.erase(l)
	l.queue_free()


# --- Dinheiro no balcão e caixa -----------------------------------------------

## Põe o dinheiro no tampo do balcão mais perto de `perto`, do lado do cliente.
func deixar_dinheiro(perto: Vector3, valor: float, gorjeta: float) -> DinheiroBalcao:
	var d := DinheiroBalcao.new()
	add_child(d)
	d.global_position = ponto_no_balcao(perto)
	d.preparar(self, valor, gorjeta)
	dinheiros.append(d)
	return d


func ponto_no_balcao(perto: Vector3) -> Vector3:
	var melhor := perto + Vector3(0, 0.9, 0)
	var menor := INF
	for o in pecas:
		if not is_instance_valid(o) or str(Dados.peca(o.id_peca).get("papel", "")) != "balcao":
			continue
		var t: Vector3 = o.tamanho
		var local: Vector3 = o.to_local(perto)
		var meia_x := maxf(0.0, t.x / 2.0 - 0.2)
		local = Vector3(clampf(local.x, -meia_x, meia_x), t.y, t.z / 2.0 - 0.18)
		var p: Vector3 = o.to_global(local)
		var dist := Vector2(p.x - perto.x, p.z - perto.z).length()
		if dist < menor:
			menor = dist
			melhor = p
	# não empilha em cima de outro dinheiro
	for i in 6:
		var ocupado := false
		for d in dinheiros:
			if is_instance_valid(d) and Vector2(d.global_position.x - melhor.x, d.global_position.z - melhor.z).length() < 0.3:
				ocupado = true
		if not ocupado:
			break
		melhor.x += 0.32 * (1 if i % 2 == 0 else -1) * (i / 2 + 1)
	return melhor


func dinheiro_recolhido(d: DinheiroBalcao) -> void:
	dinheiros.erase(d)
	d.queue_free()


## O jogador leva o dinheiro na mão até a caixa: entra no caixa, a gaveta abre e fecha com pulinho.
func guardar_dinheiro(valor: float, gorjeta: float) -> void:
	Jogo.receber(valor, "vendas")
	if gorjeta > 0.0:
		Jogo.receber(gorjeta, "gorjetas")
		Eventos.avisar(Dados.t("aviso_recebeu", {"valor": Dados.reais(valor)}) + "  ·  " +
			Dados.t("aviso_gorjeta", {"valor": Dados.reais(gorjeta)}), "bom")
	else:
		Eventos.avisar(Dados.t("aviso_recebeu", {"valor": Dados.reais(valor)}), "bom")
	Visuais.tocar("caixa_registradora")
	if caixa != null:
		caixa.animar_cobranca()
		Efeitos.moedas(self, caixa.global_position + Vector3.UP * (caixa.tamanho.y + 0.2))


## Com funcionário na equipe, dinheiro parado no balcão há mais de alguns segundos ele leva pro caixa.
func _caixa_automatico(_delta: float) -> void:
	if funcionarios_nos.is_empty():
		return
	for d in dinheiros.duplicate():
		if is_instance_valid(d) and d.idade > float(Dados.cfg("funcionario_recolhe_dinheiro_s", 5.0)):
			dinheiros.erase(d)
			guardar_dinheiro(d.valor, d.gorjeta)
			d.queue_free()


## Fim do dia: o que ficou no balcão (ou na mão) vai pro caixa antes do balanço.
func recolher_dinheiro_restante() -> void:
	var valor := 0.0
	var gorjeta := 0.0
	for d in dinheiros:
		if is_instance_valid(d):
			valor += d.valor
			gorjeta += d.gorjeta
			d.queue_free()
	dinheiros.clear()
	if jogador != null and jogador.segura("dinheiro"):
		var item := jogador.esvaziar_mao()
		valor += float(item["valor"])
		gorjeta += float(item["gorjeta"])
	if valor + gorjeta > 0.0:
		guardar_dinheiro(valor, gorjeta)


## Veio só conversar, já conversou (ou cansou de esperar você): vai embora em paz, sem pedido e sem perda.
func visita_acabou(c: Cliente) -> void:
	_tirar_da_loja(c)
	c.sair()
	_atualizar_filas()


## Você avisou que hoje não vai dar: ele vai embora sem raiva.
func dispensar(c: Cliente, fala: String) -> void:
	_tirar_da_loja(c)
	c.sair()
	c.falar(fala, 4.0)
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func _tirar_da_loja(c: Cliente) -> void:
	if c.turma != null:
		c.turma.saiu(c)
	liberar_assento(c)
	fila_pedido.erase(c)
	esperando.erase(c)
	tickets.erase(c.pedido)


func cliente_desistiu(c: Cliente) -> void:
	if Conversas.so_visita(c):
		visita_acabou(c)
		return
	if c.estado == "grupo":  # vão embora juntos, e é uma perda só
		recepcao.desistir(c.turma)
		return
	Eventos.avisar(Dados.t("aviso_cliente_desistiu"), "ruim")
	_tirar_da_loja(c)
	Jogo.registrar_perda()
	c.sair("falas_desistiu")
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


func cliente_saiu(c: Cliente) -> void:
	clientes.erase(c)
	fila_pedido.erase(c)
	esperando.erase(c)
	liberar_assento(c)


# --- Mesa: sentar, comer e louça suja ---------------------------------------------

const ALCANCE_ASSENTO := 0.6  # do lugar até a borda da mesa


## Lugares (globais) de uma peça de sentar: cadeira 1, booth 2 ("assento.lugares" no catálogo).
func lugares_de(obj: ObjetoLoja) -> Array:
	var a = Dados.peca(obj.id_peca).get("assento", null)
	if not a is Dictionary:
		return []
	var res: Array = []
	for l in (a as Dictionary).get("lugares", [[0, 0]]):
		res.append(obj.to_global(Vector3(float(l[0]), 0, float(l[1]))))
	return res


## A mesa (superfície do salão) ao alcance de quem senta em `p`, ou null. O balcão de pedidos não conta.
func eh_mesa(o: ObjetoLoja) -> bool:
	if not Superficie.tem(o):
		return false
	var cat := Dados.peca(o.id_peca)
	return str(cat.get("papel", "")) != "balcao" and str(cat.get("grupo", "salao")) == "salao"


func mesa_do_lugar(p: Vector3) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var menor := ALCANCE_ASSENTO
	for o in pecas:
		if not Superficie.tem(o):
			continue
		var cat := Dados.peca(o.id_peca)
		if str(cat.get("papel", "")) == "balcao" or str(cat.get("grupo", "salao")) != "salao":
			continue
		var local: Vector3 = (o as ObjetoLoja).to_local(p)
		if absf(local.y) > 1.5:
			continue  # é de outro andar
		var t: Vector3 = (o as ObjetoLoja).tamanho
		var d := Vector2(maxf(absf(local.x) - t.x / 2.0, 0.0), maxf(absf(local.z) - t.z / 2.0, 0.0)).length()
		if d < menor:
			menor = d
			melhor = o
	return melhor


func _chave_assento(obj: ObjetoLoja, k: int) -> String:
	return "%d:%d" % [obj.get_instance_id(), k]


const CHANCE_ANDAR_CIMA := 0.3

## Reserva o lugar livre (com mesa e espaço pro prato) mais perto do balcão. false = não tem: espera em pé.
## Lá em cima só com escada ou elevador: quando o térreo enche, ou de vez em quando por gosto.
func reservar_assento(c: Cliente) -> bool:
	if not c.assento.is_empty():
		return true
	if not bool(Dados.cfg("comer_na_mesa", true)) or (c.pedido != null and c.pedido.viagem):
		return false
	var opcoes := lugares_livres().filter(recepcao.deixa_sentar.bind(c.turma))
	if opcoes.is_empty():
		return false
	var de_cima := opcoes.filter(func(op): return op["andar"] > 0)
	if not de_cima.is_empty() and de_cima.size() < opcoes.size():
		var sobe := _rng.randf() < CHANCE_ANDAR_CIMA
		opcoes = de_cima if sobe else opcoes.filter(func(op): return op["andar"] == 0)
	if c.turma != null:  # turma senta junto: a mesa dos amigos, ou a que cabe todo mundo
		for op in opcoes:
			var amigos: int = c.turma.membros.filter(func(m): return is_instance_valid(m) and m != c and m.assento.get("mesa") == op["mesa"]).size()
			var vagas: int = opcoes.filter(func(o): return o["mesa"] == op["mesa"]).size()
			op["d"] = float(op["d"]) - 100.0 * amigos - 20.0 * mini(vagas, c.turma.membros.size()) - (50.0 if recepcao.mesa_guardada(c.turma) == op["mesa"] else 0.0)
	else:  # quem vem sozinho prefere mesa pequena: a grande fica pra quem precisa
		for op in opcoes:
			var t: Vector3 = (op["mesa"] as ObjetoLoja).tamanho
			op["d"] = float(op["d"]) + (6.0 if maxf(t.x, t.z) > 1.6 else 0.0)
	# mesa enfeitada atrai: cada 10% de gorjeta a mais "encurta" o caminho em 1 m
	var orn := enfeites()
	for op in opcoes:
		var m := Charme.mult_gorjeta_local(Charme.local(orn, op["mesa"].global_position, _raio("raio_mesa", 2.0)))
		op["d"] = float(op["d"]) - (m - 1.0) * 10.0
	opcoes.sort_custom(func(a, b): return a["d"] < b["d"])
	ocupar_assento(c, opcoes[0])
	return true


## `lugar`: um dos que `lugares_livres` devolve.
func ocupar_assento(c: Cliente, lugar: Dictionary) -> void:
	c.assento = lugar
	_assentos[_chave_assento(lugar["obj"], lugar["k"])] = c


## Cadeiras livres com mesa e espaço pro prato: [{obj, k, mesa, pos, andar, altura, fundo, d}].
func lugares_livres() -> Array:
	var opcoes: Array = []
	for o in pecas:
		if not is_instance_valid(o) or not Dados.peca(o.id_peca).has("assento"):
			continue
		var andar := andar_de(o.position.y)
		if not o.visible and andar <= _andar_a_vista():
			continue  # na mão do jogador (escondida por ser de um andar de cima não conta)
		if o.has_meta("em_obra"):
			continue  # o jogador está mudando essa cadeira de lugar agora
		var lugares := lugares_de(o)
		for k in lugares.size():
			if _assentos.has(_chave_assento(o, k)):
				continue
			var p: Vector3 = lugares[k]
			var mesa := mesa_do_lugar(p)
			if mesa == null or mesa.has_meta("em_obra"):
				continue
			if not Superficie.lugar_perto(self, mesa, p, Vector2(Superficie.CELULA, Superficie.CELULA)).get("ok", false):
				continue  # mesa sem espaço (louça suja, enfeite...)
			if andar > 0 and not _chega_la_em_cima(p):
				continue
			opcoes.append({"obj": o, "k": k, "mesa": mesa, "pos": p, "andar": andar,
				"altura": float(Dados.peca(o.id_peca)["assento"].get("altura", 0.45)),
				"fundo": o.tamanho.z / 2.0 + o.to_local(p).z,  # do lugar até o encosto (a frente da cadeira é +Z)
				"d": Vector2(p.x - ponto_pedido.x, p.z - ponto_pedido.z).length() + 8.0 * andar})
	return opcoes


func liberar_assento(c: Cliente) -> void:
	if c.assento.is_empty():
		return
	var o = c.assento.get("obj")
	if o != null and is_instance_valid(o):
		var chave := _chave_assento(o, int(c.assento["k"]))
		if _assentos.get(chave) == c:
			_assentos.erase(chave)
	else:
		for chave in _assentos.keys():
			if _assentos[chave] == c:
				_assentos.erase(chave)
	c.assento = {}


## O cliente que espera o pedido sentado nesta mesa (o da bandeja/mão primeiro), ou null.
func cliente_esperando_na_mesa(mesa: ObjetoLoja, numero := 0) -> Cliente:
	var achado: Cliente = null
	for c in esperando:
		if is_instance_valid(c) and c.estado == "esperando" and not c.assento.is_empty() and c.assento.get("mesa") == mesa:
			if numero == 0 or c.numero == numero:
				return c
			if achado == null:
				achado = c
	return achado


## Serve o pedido na mesa do cliente, no quadradinho livre mais perto dele. null = não coube.
func servir_na_mesa(c: Cliente, lanche: Dictionary) -> PratoNaMesa:
	var mesa = c.assento.get("mesa")
	if mesa == null or not is_instance_valid(mesa):
		return null
	var lugar := Superficie.lugar_perto(self, mesa, c.assento["pos"], PratoNaMesa.pegada(lanche))
	if not lugar.get("ok", false):
		lugar = Superficie.lugar_perto(self, mesa, c.assento["pos"], Vector2(Superficie.CELULA, Superficie.CELULA))
		if not lugar.get("ok", false):
			return null
		lanche = lanche.duplicate()
		lanche.erase("bebida")  # só cabe o prato: a bebida fica junto, sem quadrado próprio
	if lanche.has("embalagem"):  # veio embalado e ele come aqui: abre em cima da mesa
		lanche = lanche.duplicate()
		lanche.erase("embalagem")
	var p := PratoNaMesa.new()
	p.name = "Prato%d" % c.numero
	add_child(p)
	p.global_position = lugar["pos"]
	# o prato fica de frente pro cliente (girado de 90 em 90° com a mesa)
	p.global_rotation.y = (mesa as ObjetoLoja).global_rotation.y + int(lugar.get("quarto", 0)) * PI / 2.0
	p.preparar(self, lanche, c)
	pratos_na_mesa.append(p)
	return p


## Acabou de comer: sobra a louça, o dinheiro fica na mesa e ele vai embora.
func terminou_de_comer(c: Cliente) -> void:
	var mesa = c.assento.get("mesa")
	if is_instance_valid(c.prato):
		c.prato.sujar()
	if c.pagamento.get("paga", false):
		var onde: Vector3 = c.global_position + Vector3(0, 0.9, 0)
		if mesa != null and is_instance_valid(mesa):
			var lugar := Superficie.lugar_perto(self, mesa, c.assento["pos"], Vector2(Superficie.CELULA, Superficie.CELULA))
			onde = lugar["pos"] if lugar.get("ok", false) else (c.prato.global_position + Vector3(0, 0.08, 0.1) if is_instance_valid(c.prato) else onde)
		var d := DinheiroBalcao.new()
		add_child(d)
		d.global_position = onde
		d.add_to_group(Superficie.GRUPO)
		d.set_meta("pegada", Vector2(Superficie.CELULA, Superficie.CELULA))
		d.preparar(self, float(c.pagamento.get("valor", 0.0)), float(c.pagamento.get("gorjeta", 0.0)))
		dinheiros.append(d)
	if professor() == null and _rng.randf() < chance_de_sujar() * 0.5:
		criar_sujeira(c)
	c.prato = null
	liberar_assento(c)
	c.sair()


## Louça suja mais perto de `p` que ninguém está indo buscar (pro garçom).
func louca_suja_perto(p: Vector3, quem: Node = null) -> PratoNaMesa:
	var melhor: PratoNaMesa = null
	var menor := INF
	for pr in pratos_na_mesa:
		if not is_instance_valid(pr) or not (pr as PratoNaMesa).sujo:
			continue
		if quem != null and not liga_andares(p, (pr as Node3D).global_position):
			continue  # sem passagem até lá, quem recolhe é o jogador
		if pr.has_meta("garcom") and is_instance_valid(pr.get_meta("garcom")) and pr.get_meta("garcom") != quem:
			continue
		var d := (pr as Node3D).global_position.distance_to(p)
		if d < menor:
			menor = d
			melhor = pr
	return melhor


## Recolheu: some da mesa e vai pra cozinha; volta lavada sozinha.
## Louça recolhida pelo garçom: vai direto pra pia (sem pia, some como antes).
func louca_recolhida(p: PratoNaMesa) -> void:
	pratos_na_mesa.erase(p)
	if is_instance_valid(p):
		p.queue_free()
	Visuais.tocar("pratos_louca", -4.0)
	if pia != null and is_instance_valid(pia):
		pia.receber(1, p.de_vidro() if is_instance_valid(p) else 0)
	else:
		Eventos.avisar(Dados.t("aviso_louca_recolhida"))


# --- Sujeira e vassoura -------------------------------------------------------

## Tudo que suja a loja passa por aqui (relógio, freguês, arruaceiro, refri que caiu): cada loja decide o que a sujeira
## vira naquele lugar (na areia do quiosque ela é lixo pra catar, nunca mancha de pano). null = já tem demais.
func sujar(onde: Vector3, tipo := "sujeira", folga := 4) -> Node3D:
	if sujeiras.size() >= int(Dados.cfg("max_sujeiras", 8)) + folga:
		return null
	var s := Sujeira.new()
	s.name = "Sujeira"
	add_child(s)
	s.preparar(self, tipo)
	s.global_position = Vector3(onde.x, chao_em(onde), onde.z)
	sujeiras.append(s)
	return s


## Sujeira do dia a dia, num canto qualquer do salão. `_de`: quem sujou, se foi alguém.
func criar_sujeira(_de: Node3D = null) -> void:
	var onde := ponto_pedido + frente_balcao * 2.0
	if not _area_sujeira.is_empty():
		onde = _area_sujeira[_rng.randi() % _area_sujeira.size()] + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))
	sujar(onde, _tipo_de_sujeira(), 0)


## Refri derramado só depois que o jogador tem com o que limpar (o spray).
func _tipo_de_sujeira() -> String:
	return "mancha" if Ferramentas.tem("spray_limpeza") and _rng.randf() < float(Dados.cfg("chance_mancha", 0.35)) else "sujeira"


## Um freguês atendido deixa sujeira?
func chance_de_sujar() -> float:
	return float(Dados.cfg("chance_sujeira_por_cliente", 0.5)) * (1.0 - Progressao.bonus("limpeza"))


## A migalha da lição da vassoura: sempre uma que se varre.
func derrubar_migalhas() -> void:
	criar_sujeira()


## Quanto falta limpar no chão, na conta da nota, do fiscal e do fechamento.
func sujeira_no_chao() -> int:
	return sujeiras.size()


## Lixo solto que se cata com a mão (só na areia da praia).
func lixo_solto() -> Array:
	return []


## As lixeiras que pedem pra trocar o saco.
func lixeiras_cheias() -> Array:
	return [lixeira] if lixeira != null and is_instance_valid(lixeira) and lixeira.cheia() else []


## Onde quem limpa leva o saco cheio (de pé e olhando), e o saco indo embora.
func lugar_do_saco() -> Array:
	if not is_instance_valid(porta):
		return []
	var dentro := ((ponto_pedido - porta.global_position) * Vector3(1, 0, 1)).normalized()
	return [porta.global_position + dentro * 0.9, porta.global_position]


func jogar_saco(de: Vector3) -> void:
	if is_instance_valid(porta):
		porta.arremessar_saco(de)


## O saco arremessado que caiu em `p` já está fora da loja?
func saco_foi_embora(p: Vector3) -> bool:
	return not retangulo_lote().has_point(Vector2(p.x, p.z))


## Saiu mais um prato desta estação (jogador ou equipe).
func usou_estacao(_est: ObjetoLoja) -> void:
	pass


## Como sai: "voando" (vassourada cômica), "tacada" (home run), "pa" (a pá recolhe) ou
## "esfregada" (a mancha some no pano).
func sujeira_limpa(s: Sujeira, j: Node3D, modo := "voando") -> void:
	sujeiras.erase(s)
	Missoes.contar("limpeza")
	Progressao.contar("limpezas")
	if j is Jogador:
		Progressao.ganhar("mancha" if modo == "esfregada" else "sujeira")
	if modo in ["pa", "esfregada", "aspirada"]:
		s.collision_layer = 0
		var tw := s.create_tween()
		if modo == "pa":
			# vai deslizando pra pá (pro lado de quem varreu) e some
			var para := (j.global_position - s.global_position) * Vector3(1, 0, 1)
			tw.set_parallel(true)
			tw.tween_property(s, "global_position", s.global_position + para.limit_length(0.5), 0.25).set_trans(Tween.TRANS_SINE)
			tw.tween_property(s, "scale", Vector3(0.05, 1, 0.05), 0.25).set_delay(0.05)
			tw.set_parallel(false)
		else:
			tw.tween_property(s, "scale", Vector3(0.01, 1, 0.01), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(s.queue_free)
		Visuais.tocar("limpou" if modo == "esfregada" else "brilho", -4.0)
		return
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
	var lendaria := modo == "tacada" or _rng.randf() < 0.12
	var forca := 14.0 if lendaria else 5.0
	bola.apply_central_impulse((frente * forca + Vector3(0, forca * 0.9, 0)) * bola.mass)
	bola.angular_velocity = Vector3(_rng.randf_range(-15, 15), _rng.randf_range(-15, 15), 0)
	get_tree().create_timer(3.0).timeout.connect(bola.queue_free)
	if modo == "tacada":
		Eventos.avisar(Dados.t("aviso_home_run"), "bom")
	elif lendaria:
		Eventos.avisar(Dados.t("aviso_sujeira_voou"), "bom")
	Visuais.tocar("vassoura_lancou")
	s.queue_free()


## Placa amarela de piso molhado: abre em A no lugar limpo e some sozinha depois de `segundos`.
## Devolve a placa (o zelador fica com ela enquanto limpa e chama remover_placa no fim).
func por_placa_molhado(onde: Vector3, segundos := 6.0, quem: Node3D = null) -> Node3D:
	var placa := Ferramentas.modelo("placa_piso_molhado")
	placa.name = "PlacaPisoMolhado"
	add_child(placa)
	# do outro lado da mancha (longe de quem limpa), de frente pra quem vem
	var longe := Vector3(0.3, 0, 0.3)
	if quem != null:
		longe = ((onde - quem.global_position) * Vector3(1, 0, 1)).normalized() * 0.5
	placa.global_position = Vector3(onde.x, 0.0, onde.z) + longe
	placa.rotation.y = atan2(longe.x, longe.z) + _rng.randf_range(-0.3, 0.3)
	placa.scale = Vector3(1, 0.05, 1)
	var tw := placa.create_tween()
	tw.tween_property(placa, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if segundos > 0.0:
		tw.tween_interval(segundos)
		tw.tween_callback(remover_placa.bind(placa))
	return placa


func remover_placa(placa: Node3D) -> void:
	if not is_instance_valid(placa) or placa.has_meta("saindo"):
		return
	placa.set_meta("saindo", true)
	var tw := placa.create_tween()
	tw.tween_property(placa, "scale", Vector3(1, 0.05, 1), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(placa.queue_free)


func vassoura_devolvida() -> void:
	suporte_vassoura.devolver()


## A ferramenta `id` está na mão do jogador (ou largada por aí)?
func suporte_vassoura_sem(id: String) -> bool:
	return is_instance_valid(suporte_vassoura) and suporte_vassoura.fora.has(id)


func ferramenta_devolvida(tipo: String) -> void:
	if suporte_vassoura != null and is_instance_valid(suporte_vassoura):
		suporte_vassoura.guardar(tipo)


# --- Telas --------------------------------------------------------------------

func abrir_montagem(p_bancada: BancadaMontagem) -> void:
	var tela := TelaMontagem.new()
	tela.bancada = p_bancada
	tela.loja = self
	abrir_tela(tela)


func montagem_aberta() -> bool:
	return _tela_aberta is TelaMontagem or _tela_aberta is TelaPizza or _tela_aberta is TelaChef or _tela_aberta is TelaMini


func abrir_pizza(p_bancada: BancadaPizza) -> void:
	var tela := TelaPizza.new()
	tela.bancada = p_bancada
	tela.loja = self
	abrir_tela(tela)


func abrir_chef(p_estacao: EstacaoChef) -> void:
	var tela := TelaChef.new()
	tela.estacao = p_estacao
	tela.loja = self
	abrir_tela(tela)


## Quebrar o ovo na chapa: um minijogo rápido, e o ovo cai onde você soltou.
func abrir_ovo(p_chapa: Chapa) -> void:
	var tela := TelaMini.new()
	tela.loja = self
	tela.movel = p_chapa
	tela.mini = MiniQuebrarOvo.new()
	tela.bancada_da_receita = bancada
	abrir_tela(tela)


## Tem forno a lenha e bancada de pizza: dá pra fazer pizza.
func tem_pizzaria() -> bool:
	return is_instance_valid(forno_pizza) and is_instance_valid(bancada_pizza)


## Receitas que a loja consegue fazer agora: as do Jogo (ingredientes) menos as pizzas, se faltar forno ou bancada.
func receitas_possiveis() -> Array:
	return Cardapio.filtrar(receitas_da_loja())


## Tudo o que dá pra fazer, mesmo o que está fora do cardápio.
func receitas_da_loja() -> Array:
	var pizza := tem_pizzaria()
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	return Jogo.receitas_disponiveis().filter(func(r):
		if PratosChef.eh_receita(r):
			return is_instance_valid(estacoes.get(PratosChef.estacao_da_receita(r))) and (PratosChef.tipo_da_receita(r) != "asinhas_molho" or is_instance_valid(fritadeira))
		if PizzaVisual.eh_receita(r):
			return pizza
		# sem fogão, ninguém frita a salsicha do cachorro-quente: o freguês não pede o que a casa não tem como fazer
		return Proteina.fogos(cardapio[r]["ingredientes"]).all(func(t): return not PostosTrabalho.com_papel(self, t).is_empty()))


func abrir_computador(aba: String = "") -> void:
	var tela := TelaComputador.new()
	tela.loja = self
	if aba != "":
		tela.aba_inicial = aba
	abrir_tela(tela)


func abrir_tela(tela: Control) -> void:
	# aberta de uma tela que pausa (mapa/visuais pela pausa): continua parado, mas a nova tela roda
	# (sem isso o ✕ e as animações dela congelavam junto com o jogo)
	var pausado := get_tree().paused
	if modo_obra != null:
		modo_obra.fechar()  # aviso do dia no meio da obra: guarda a obra e mostra a tela
	fechar_tela()
	if pausado:
		tela.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
	_tela_aberta = tela
	jogador.bloqueado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.mostrar_controles(false)
	ui.add_child(tela)
	Visuais.tocar("pop_ui", -4.0)


func fechar_tela() -> void:
	if _tela_aberta != null and is_instance_valid(_tela_aberta):
		_tela_aberta.queue_free()
	_tela_aberta = null
	jogador.bloqueado = false
	hud.mostrar_controles(true)
	get_tree().paused = false  # nenhuma tela aberta: o jogo nunca fica parado sozinho


func abrir_guarda_roupa() -> void:
	var t := TelaGuardaRoupa.new()
	t.loja = self
	abrir_tela(t)


func tem_tela_aberta() -> bool:
	return _tela_aberta != null and is_instance_valid(_tela_aberta)


## Primeiro pedido de uma receita que o jogador anota: abre o livro nela, com "Receita nova!" (Good Pizza).
func _receita_nova(receita: String, quem: String) -> void:
	if receita == "" or Jogo.receitas_vistas.has(receita) or quem != "jogador":
		return
	Jogo.receitas_vistas.append(receita)
	if professor() != null:
		return  # a visita ensina a receita fazendo, sem abrir o livro na frente
	if not bool(Dados.cfg("cartao_receita_nova", true)):
		return
	var t := TelaReceitas.new()
	t.loja = self
	t.foco = receita
	t.nova = true
	(func(): abrir_tela(t)).call_deferred()


func abrir_receitas(da_pausa := false) -> void:
	var t := TelaReceitas.new()
	t.loja = self
	if da_pausa:
		t.vindo_da_pausa()
	abrir_tela(t)


func abrir_ajuda(da_pausa := false) -> void:
	var t := TelaAjuda.new()
	t.loja = self
	if da_pausa:
		t.vindo_da_pausa()
	abrir_tela(t)


func abrir_pausa() -> void:
	var t := TelaPausa.new()
	t.loja = self
	abrir_tela(t)


func _unhandled_input(event: InputEvent) -> void:
	if tem_tela_aberta() or modo_obra != null:
		return
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		abrir_pausa()
	elif event.is_action_pressed("receitas"):
		get_viewport().set_input_as_handled()
		abrir_receitas()
	elif event.is_action_pressed("caderninho") and Caderninho.pode(self):
		get_viewport().set_input_as_handled()
		Caderninho.abrir(self)
	elif event.is_action_pressed("ajuda"):
		get_viewport().set_input_as_handled()
		abrir_ajuda()
	elif event.is_action_pressed("obra"):  # no computador o mouse fica preso na câmera: o botão Obra só vai pela tecla
		get_viewport().set_input_as_handled()
		abrir_obra()
	elif event.is_action_pressed("mapa"):
		get_viewport().set_input_as_handled()
		TelaMapa.abrir(self)
	elif event.is_action_pressed("evolucao"):
		get_viewport().set_input_as_handled()
		TelaEvolucao.abrir(self)
	elif event.is_action_pressed("missoes"):
		get_viewport().set_input_as_handled()
		mundo_vivo.abrir_missoes()
	elif event is InputEventMouseButton and event.pressed and not Jogo.usar_toque() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not tem_tela_aberta() and Jogo.fase != "balanco" and is_inside_tree():
			abrir_pausa()
