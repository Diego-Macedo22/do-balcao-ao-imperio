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
var chapa: Chapa
var porta: Porta
var caixa: CaixaRegistradora
var suporte_vassoura: SuporteVassoura
var bancada: BancadaMontagem
var lixeira: Lixeira
var pia: Pia
var estufa: Estufa
var delivery: Delivery  # pedidos sem cliente, levados pelo entregador (nível 4)
var rival: Rival  # Bigode Lanches, do outro lado da rua (a partir do dia 4)
var fiscal: Fiscal
var _critico_vem := false
var _rush_avisou := false
var _fiscal_avisou := false
var noticias := PackedStringArray()  # o que muda hoje, pra folhinha do calendário
var popup_da_manha: Control  # popup que abre quando a folhinha sai (a visita do Seu Bigode)
var fluxo: Dictionary = {}  # nota do layout da cozinha (FluxoCozinha), refeita quando um móvel muda
var rua: Array = []  # asfalto e meio-fio da loja: com a cidade, a rua de verdade é a dela
var cidade: Cidade  # a cidade 2 do Duet em volta (só quando os modelos existem e a config deixa)
var fritadeira: Fritadeira
var fogao: Fogao
var forno_pizza: FornoPizza
var modo_obra: ModoObra = null  # o modo construção visto de cima (ModoObra)
var moto: MotoJogador  # a moto do jogador, pra passear pela cidade
var bancada_pizza: BancadaPizza
var _avisou_pizza := false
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
var relogio := 0.0  # segundos de loja aberta na tela (não conta pausa); a turma usa
var _proximo_cliente := 3.0
var _proxima_sujeira := 20.0
var hora_da_limpeza := false  # loja vazia depois de fechar: tempo livre pra limpar
var _numero_cliente := 0
var _rng := RandomNumberGenerator.new()

var ui: CanvasLayer
var hud: Hud
var _tela_aberta: Control = null
var teto: Node3D
var dia_zero: DiaZero  # só no Dia 0 (loja abandonada pra limpar e mobiliar)
var _luzes_teto: Array = []  # [OmniLight3D, MeshInstance3D da lâmpada]
var tutorial: Tutorial  # só na primeira partida
var vista: VistaCima  # câmera de cima (a outra forma de jogar)
var piso: ObjetoLoja  # chão de dentro (o módulo vem da reforma: piso_<id>)


func _ready() -> void:
	_rng.randomize()
	_montar_ambiente()
	_montar_loja()
	_montar_cidade()
	fluxo = FluxoCozinha.avaliar(self)
	construcao = Construcao.new()
	construcao.name = "Construcao"
	construcao.loja = self
	add_child(construcao)
	entregas = Entregas.new()
	entregas.name = "Entregas"
	entregas.loja = self
	add_child(entregas)
	delivery = Delivery.new()
	delivery.loja = self
	add_child(delivery)
	moto = MotoJogador.new()
	moto.loja = self
	add_child(moto)
	jogador = Jogador.new()
	jogador.name = "Jogador"
	jogador.loja = self
	add_child(jogador)
	jogador.global_position = Vector3(-1.5, 0.05, -1.0)  # atrás do balcão, entre ele e a cozinha
	jogador.rotation.y = PI  # olhando para o balcão
	vista = VistaCima.new()
	vista.loja = self
	add_child(vista)
	jogador.vista = vista
	for f in Jogo.funcionarios:
		_criar_funcionario(f)
	_montar_ui()
	vista.ligar(Jogo.vista == "cima")
	Eventos.funcionario_contratado.connect(_on_contratado)
	_preparar_dia()
	Jogo.andamento = _andamento
	_retomar_dia()
	if Jogo.dia == 0:
		dia_zero = DiaZero.new()
		add_child(dia_zero)
		dia_zero.iniciar(self)
	else:
		_comecar_tutorial()


func _exit_tree() -> void:
	if Jogo.andamento == _andamento:
		Jogo.andamento = Callable()


## O que o save precisa pra continuar deste ponto: a hora e o dinheiro que ainda não chegou na caixa.
func _andamento() -> Dictionary:
	var valor := 0.0
	var gorjeta := 0.0
	for d in dinheiros:
		if is_instance_valid(d):
			valor += d.valor
			gorjeta += d.gorjeta
	if jogador != null and jogador.segura("dinheiro"):
		valor += float(jogador.segurando["valor"])
		gorjeta += float(jogador.segurando["gorjeta"])
	var recados: Array = []
	for c in clientes:
		if not is_instance_valid(c):
			continue
		if c.estado == "comendo" and bool(c.pagamento.get("paga", false)):
			valor += float(c.pagamento.get("valor", 0.0))
			gorjeta += float(c.pagamento.get("gorjeta", 0.0))
		elif not c.promessa.is_empty() and c.estado != "saindo":
			recados.append(c.promessa.duplicate(true))  # veio pagar ou trazer presente e ainda não fez: volta amanhã
	return {"tempo": tempo_dia, "valor": valor, "gorjeta": gorjeta, "recados": recados}


## O save parou com a loja aberta: volta na mesma hora, de porta fechada. Quem estava dentro foi embora.
func _retomar_dia() -> void:
	var r := Jogo.retomar
	if r.is_empty():
		return
	tempo_dia = float(r.get("tempo", 0.0))
	if float(r.get("valor", 0.0)) + float(r.get("gorjeta", 0.0)) > 0.0:
		Jogo.receber(float(r.get("valor", 0.0)), "vendas")
		Jogo.receber(float(r.get("gorjeta", 0.0)), "gorjetas")
		r["valor"] = 0.0
		r["gorjeta"] = 0.0
	for item in r.get("recados", []):
		Bairro.agendar(1, item)
	r["recados"] = []
	if str(r.get("fase", "")) == "balanco":
		Jogo.retomar = {}
		Jogo.mudar_fase("balanco")
		(func(): _abrir_balanco(0, 0)).call_deferred()
		return
	(func(): Eventos.avisar(Dados.t("aviso_retomou", {"hora": hora_do_dia()}))).call_deferred()


func _comecar_tutorial() -> void:
	if not Jogo.tutorial_feito and bool(Dados.cfg("tutorial", true)) and tutorial == null:
		tutorial = Tutorial.new()
		tutorial.loja = self
		add_child(tutorial)


## Acende/apaga as luminárias do teto (Dia 0 começa no escuro). `piscar`: lâmpada velha piscando antes.
func acender_luzes(sim: bool, piscar := false) -> void:
	if ceu != null:
		ceu.escuro = 0.0 if sim else 1.0
		ceu.definir_hora(hora_atual())
	for par in _luzes_teto:
		var luz := par[0] as OmniLight3D
		luz.visible = sim
		if sim and piscar:
			var tw := create_tween()
			for k in 3:
				tw.tween_callback(func(): luz.visible = false).set_delay(0.07 + randf() * 0.1)
				tw.tween_callback(func(): luz.visible = true).set_delay(0.05 + randf() * 0.12)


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
		acender_luzes(true)
		_preparar_dia(true),
		[], _comecar_tutorial)


# --- Montagem do espaço --------------------------------------------------------

func _montar_ambiente() -> void:
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9ED8F0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# luz mais baixa e quente: o branco não estoura e os tons pastel aparecem
	env.ambient_light_color = Color("#FFE6C7")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.tonemap_white = 2.4
	# direção de arte cozy (18/12): brilho macio em volta das luzes e cores um tico mais quentes e
	# menos duras (contraste levemente menor, saturação levemente maior), como a capa da Marin
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 0.9
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_contrast = 0.95
	env.adjustment_saturation = 1.08
	amb.environment = env
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-58, 35, 0)
	sol.light_energy = 0.34
	sol.light_color = Color("#FFE2B8")
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 18.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sol)
	ceu = Ceu.new()
	add_child(ceu)
	ceu.montar(sol, env)
	ceu.definir_hora(hora_atual())


func _montar_loja() -> void:
	# chão de dentro e calçada de fora (por enquanto fixos; piso por célula vem na etapa 3)
	var inicial := Dados.layout_inicial(Jogo.ramo)
	layout = Jogo.layout
	if layout.is_empty() or int(layout.get("versao", 1)) < int(inicial.get("versao", 1)):
		layout = inicial  # save com a loja antiga (antes da loja menor que amplia): começa da nova
	piso = _montar_piso()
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
	for dados_peca in layout.get("pecas", []):
		colocar_peca(dados_peca)
	_montar_teto()  # depois das peças: o vão das escadas sai da laje
	_completar_parede_cozinha()
	reconstruir_navegacao()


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
	var lista: Array = layout.get("pisos_area", [])
	lista.append({"r": [snappedf(dentro.position.x, 0.01), snappedf(dentro.position.y, 0.01),
		snappedf(dentro.size.x, 0.01), snappedf(dentro.size.y, 0.01)], "piso": id_piso})
	layout["pisos_area"] = lista
	_montar_pisos_area()
	return true


func _montar_pisos_area() -> void:
	for n in _pisos_area:
		if is_instance_valid(n):
			n.queue_free()
	_pisos_area.clear()
	var lista: Array = layout.get("pisos_area", [])
	for i in lista.size():
		var e: Dictionary = lista[i]
		var a: Array = e["r"]
		var no := _peca_fixa("loja", "piso_area", Vector3(float(a[0]) + float(a[2]) / 2.0, -0.2 + 0.003 * (i + 1),
			float(a[1]) + float(a[3]) / 2.0), Vector3(float(a[2]), 0.2, float(a[3])), Color("#A8916E"), "piso_" + str(e["piso"]))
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
	for obj in _fileira_cozinha():
		obj.position.z += dz
		_atualizar_dados_peca(obj)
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
	if prox.is_empty() or Jogo.nivel < int(prox.get("nivel", 1)) or not Jogo.gastar(float(prox.get("preco", 0)), "compras"):
		return false
	var antes := retangulo_lote()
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
	piso.queue_free()
	piso = _montar_piso()
	teto.queue_free()
	_luzes_teto.clear()
	_montar_teto()
	_completar_parede_cozinha(Vector2(antes.position.x, antes.end.x))
	reconstruir_navegacao()
	Visuais.tocar("estrela_charme")
	Eventos.avisar(Dados.t("aviso_ampliou"), "bom")
	layout_mudou()
	return true


func _montar_cidade() -> void:
	if not bool(Dados.cfg("cidade", {}).get("ligada", true)) or not Cidade.disponivel():
		return
	cidade = Cidade.new()
	add_child(cidade)
	cidade.montar()
	for r in rua:
		(r as ObjetoLoja).visual.visible = false  # o chão continua (o caminhão conta com ele)
	ceu.aumentar(float(Dados.cfg("cidade", {}).get("ceu", 16.0)))


## Teto: laje por fora (com beiral), forro claro por dentro e luminárias acesas.
## Some sozinho quando a câmera está acima dele (câmeras de cima, prints, construção vista de cima).
func _montar_teto() -> void:
	teto = Node3D.new()
	teto.name = "Teto"
	add_child(teto)
	var lote := retangulo_lote().grow(0.2)  # por fora das paredes
	var centro := Vector3(lote.get_center().x, 0, lote.get_center().y)
	if tem_andar2():
		_montar_andar2()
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
	for p in [Vector3(-q, 0, 3.8), Vector3(q, 0, 3.8), Vector3(0, 0, 0.2), Vector3(-q, 0, -3.0), Vector3(q, 0, -3.0)]:
		var lum := Node3D.new()
		lum.name = "Luminaria"
		var v := Visuais.modelo("loja", "luminaria_teto", Jogo.ramo, Vector3(0.5, 0.08, 0.5), {"forma": "cilindro", "cor": Color("#FFF6D8")})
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
		luz.light_energy = 0.48
		luz.light_color = Color("#FFDFAE")
		lum.add_child(luz)
		_luzes_teto.append([luz, mi])
		teto.add_child(lum)
		lum.position = p + Vector3(0, 2.94, 0)


## Forro de placas 1 × 1 m (modelo `forro` da Marin) num MultiMesh: 144 placas, 1 draw call.
# --- 2º andar (pedido do Diego, 20/12) -------------------------------------------------
## Liberado pela missão "Laje" da Dona Neide: o teto vira chão (laje andável a ALTURA_ANDAR), com
## guarda-corpo na beirada e o vão aberto em cima de cada escada. Cliente ainda não sobe: por enquanto
## o 2º andar é do jogador (terraço, decoração, depósito); mesas lá em cima ficam pra próxima fase.

const ALTURA_ANDAR := 3.18
const COR_LAJE := Color("#CFC4B4")


var _assinatura_escadas := ""


## Escada sempre na grade de 1 m do lote (o vão da laje é feito de células de 1 m) e girada de 90 em 90.
func encaixar_escada(xf: Transform3D) -> Transform3D:
	var r := retangulo_lote()
	var giro := snappedf(xf.basis.get_euler().y, PI / 2.0)
	var e: Dictionary = Dados.peca("escada")
	var t: Array = e.get("tamanho", [1, 3.18, 4])
	var em_z := absf(sin(giro)) < 0.5
	var sx: float = t[0] if em_z else t[2]
	var sz: float = t[2] if em_z else t[0]
	var p := xf.origin
	p.x = roundf(p.x - r.position.x - sx / 2.0) + r.position.x + sx / 2.0
	p.z = roundf(p.z - r.position.y - sz / 2.0) + r.position.y + sz / 2.0
	p.y = 0.0
	return Transform3D(Basis(Vector3.UP, giro), p)


func tem_andar2() -> bool:
	return Obra.liberado("andar2")


## Altura do chão no andar onde está o ponto (térreo 0; 2º andar ALTURA_ANDAR).
func chao_em(p: Vector3) -> float:
	return ALTURA_ANDAR if tem_andar2() and p.y > ALTURA_ANDAR - 0.8 else 0.0


func escadas() -> Array:
	return pecas.filter(func(o): return is_instance_valid(o) and o is Escada)


## Células de 1 m do lote (a partir do canto) que ficam embaixo de uma escada: viram o vão da laje.
func _celulas_vao() -> Dictionary:
	var r := retangulo_lote()
	var vao := {}
	if not tem_andar2():
		return vao
	for e in escadas():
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
func _montar_andar2() -> void:
	var r := retangulo_lote()
	var corpo := StaticBody3D.new()
	corpo.name = "Laje"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	teto.add_child(corpo)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR_LAJE
	mat.roughness = 0.95
	var vao := _celulas_vao()
	var esp := 0.18
	var y := ALTURA_ANDAR - esp / 2.0
	for k in int(r.size.y):
		var i := 0
		while i < int(r.size.x):
			if vao.has(Vector2i(i, k)):
				i += 1
				continue
			var ini := i
			while i < int(r.size.x) and not vao.has(Vector2i(i, k)):
				i += 1
			_bloco_laje(corpo, Vector3(i - ini, esp, 1.0), Vector3(r.position.x + (ini + i) / 2.0, y, r.position.y + k + 0.5), mat)
	var b := 0.45  # borda por cima das paredes de fora
	_bloco_laje(corpo, Vector3(r.size.x + 2 * b, esp, b), Vector3(r.get_center().x, y, r.position.y - b / 2.0), mat)
	_bloco_laje(corpo, Vector3(r.size.x + 2 * b, esp, b), Vector3(r.get_center().x, y, r.end.y + b / 2.0), mat)
	_bloco_laje(corpo, Vector3(b, esp, r.size.y), Vector3(r.position.x - b / 2.0, y, r.get_center().y), mat)
	_bloco_laje(corpo, Vector3(b, esp, r.size.y), Vector3(r.end.x + b / 2.0, y, r.get_center().y), mat)
	# guarda-corpo (mureta de 1 m) em volta de tudo
	var mureta := StandardMaterial3D.new()
	mureta.albedo_color = Color("#F3EBDD")
	var ym := ALTURA_ANDAR + 0.5
	var e := r.grow(0.3)
	_bloco_laje(corpo, Vector3(e.size.x, 1.0, 0.12), Vector3(e.get_center().x, ym, e.position.y), mureta)
	_bloco_laje(corpo, Vector3(e.size.x, 1.0, 0.12), Vector3(e.get_center().x, ym, e.end.y), mureta)
	_bloco_laje(corpo, Vector3(0.12, 1.0, e.size.y), Vector3(e.position.x, ym, e.get_center().y), mureta)
	_bloco_laje(corpo, Vector3(0.12, 1.0, e.size.y), Vector3(e.end.x, ym, e.get_center().y), mureta)


func _bloco_laje(corpo: StaticBody3D, t: Vector3, pos: Vector3, mat: Material) -> void:
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = t
	f.shape = bs
	f.position = pos
	corpo.add_child(f)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = t
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	corpo.add_child(mi)


## Refaz teto/laje (escada nova ou mudada de lugar, 2º andar liberado).
func refazer_teto() -> void:
	var acesas := _luzes_teto.is_empty() or (_luzes_teto[0][0] as OmniLight3D).visible
	teto.queue_free()
	_luzes_teto.clear()
	_montar_teto()
	for par in _luzes_teto:
		(par[0] as OmniLight3D).visible = acesas


func _montar_forro(area: Rect2) -> void:
	var v := Visuais.modelo("loja", "forro", Jogo.ramo, Vector3(1, 0.05, 1), {"cor": Color("#F3EBDD")})
	var mi := v.find_child("*", true, false) as MeshInstance3D
	if mi == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	var nx := int(area.size.x)
	var nz := int(area.size.y)
	var vao := _celulas_vao()  # o vão da escada fica aberto
	var celulas: Array[Vector3] = []
	for i in nx:
		for k in nz:
			if not vao.has(Vector2i(i, k)):
				celulas.append(Vector3(area.position.x + 0.5 + i, 0, area.position.y + 0.5 + k))
	mm.instance_count = celulas.size()
	var off := mi.position.y
	for n in celulas.size():
		mm.set_instance_transform(n, Transform3D(Basis(), celulas[n] + Vector3(0, 2.95 + off, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Forro"
	mmi.multimesh = mm
	if mi.material_override != null:
		mmi.material_override = mi.material_override
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED  # forro também barra o sol
	teto.add_child(mmi)
	v.free()


func _atualizar_teto() -> void:
	if teto == null:
		return
	if modo_obra != null:
		return  # o modo obra decide (térreo sem teto, 2º andar com a laje)
	if vista != null and vista.ativa:
		teto.visible = true  # a câmera de cima não desenha o teto; as luzes dele continuam
		return
	if tem_andar2():
		teto.visible = true  # a laje é o chão do 2º andar
		return
	var cam := get_viewport().get_camera_3d()
	teto.visible = cam == null or cam.global_position.y < 2.9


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
	var casca := _casca(id)
	if not casca.is_empty():
		t = [casca[1].x, casca[1].y, casca[1].z]
	# "modelo": usa o .glb de outro id (ex.: o fogão usa o modelo antigo da chapa)
	obj.montar(self, str(cat.get("categoria", "loja")), modelo_da_peca(id), Vector3(t[0], t[1], t[2]),
		opcoes_da_instancia(cat, dados_peca), bool(cat.get("interagivel", true)))
	obj.id_peca = id
	obj.name = id.capitalize().replace(" ", "")
	if cat.get("vazado", false):
		obj.collision_layer = 0  # porta vai-e-vem e batente: dá pra passar
	obj.bloqueia = bool(cat.get("bloqueia", true))
	if cat.get("movel", false):
		obj.collision_layer |= Construcao.CAMADA_MOVEL
	obj.set_meta("dados", dados_peca)  # a mesma entrada de layout["pecas"]: mover a peça atualiza o save
	add_child(obj)
	var p: Array = dados_peca.get("pos", [0, 0, 0])
	obj.position = Vector3(p[0], p[1], p[2]) if casca.is_empty() else casca[0]
	if cat.get("sobre_balcao", false) and obj.position.y > 0.0:
		obj.position.y = ALTURA_BALCAO  # save de antes do balcão baixar: a caixa desce junto
	obj.rotation.y = giro_da_entrada(dados_peca)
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
		"bebida":
			maquinas_bebida.append(obj)
			maquina_bebida = obj as MaquinaBebida if maquina_bebida == null else maquina_bebida
		"balcao": balcao = obj if balcao == null else balcao
		"extras": estacoes_extras.append(obj)
	if obj.has_method("preparar"):
		obj.preparar()
	return obj


## Vendeu a pia (ou o fogão...) principal e tem outra? A outra assume na hora, sem precisar recarregar.
func _conferir_principais() -> void:
	for papel in ["chapa", "bancada", "lixeira", "pia", "estufa", "fritadeira", "fogao", "forno_pizza", "bancada_pizza", "suporte_vassoura"]:
		var atual = get(papel)
		if atual != null and is_instance_valid(atual) and pecas.has(atual):
			continue
		set(papel, null)
		for o in pecas:
			if is_instance_valid(o) and str(Dados.peca((o as ObjetoLoja).id_peca).get("papel", "")) == papel:
				set(papel, o)
				break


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
	var cor := pintura_atual().replace("creme_cozy", "creme")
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
	if tipo == "piso":
		var antigo := piso
		piso = _peca_fixa("loja", "piso", antigo.position, antigo.tamanho, Color("#A8916E"), "piso_" + id_reforma)
		antigo.queue_free()
	else:
		for obj in pecas:
			if is_instance_valid(obj) and _pintavel(obj.id_peca):
				obj.refazer_visual(str(Dados.peca(obj.id_peca).get("categoria", "loja")), modelo_da_peca(obj.id_peca),
					opcoes_da_instancia(Dados.peca(obj.id_peca), obj.get_meta("dados", {})))
	Visuais.tocar("estrela_charme")
	if jogador != null:
		for k in 3:  # brilho espalhado em volta de quem reformou
			var ang := TAU * k / 3.0
			Efeitos.brilho(self, jogador.global_position + Vector3(cos(ang) * 1.6, 1.4, sin(ang) * 1.6))
	Eventos.avisar(Dados.t("aviso_reforma_" + tipo), "bom")
	layout_mudou()
	return true


## Opções da peça + a tinta própria de cada lado (modo obra), se o jogador pintou essa parede.
func opcoes_da_instancia(cat: Dictionary, dados_peca: Dictionary) -> Dictionary:
	var o := opcoes_peca(cat)
	if o.has("ladrilho") and str(o["ladrilho"]).begins_with("parede_"):
		if dados_peca.has("tinta_frente"):
			o["ladrilho"] = "parede_" + str(dados_peca["tinta_frente"])
		if dados_peca.has("tinta_tras"):
			o["ladrilho_tras"] = "parede_" + str(dados_peca["tinta_tras"])
		elif dados_peca.has("tinta_frente"):
			o["ladrilho_tras"] = ladrilho_pintado(str(cat["ladrilho"]))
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
	obj.refazer_visual(str(cat.get("categoria", "loja")), modelo_da_peca(obj.id_peca), opcoes_da_instancia(cat, d))
	return true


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
	match script:
		"porta": return Porta.new()
		"caixa": return CaixaRegistradora.new()
		"chapa": return Chapa.new()
		"geladeira": return Geladeira.new()
		"computador": return Computador.new()
		"escada": return Escada.new()
		"suporte_vassoura": return SuporteVassoura.new()
		"bancada": return BancadaMontagem.new()
		"lixeira": return Lixeira.new()
		"pia": return Pia.new()
		"estufa": return Estufa.new()
		"fritadeira": return Fritadeira.new()
		"fogao": return Fogao.new()
		"forno_pizza": return FornoPizza.new()
		"bancada_pizza": return BancadaPizza.new()
		"maquina_bebida": return MaquinaBebida.new()
		"vitrine_extras": return VitrineExtras.new()
		"decoracao_viva": return DecoracaoViva.new()
		"porta_vaivem": return PortaVaivem.new()
		"prateleira_cozinha": return PrateleiraCozinha.new()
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
	for obj in pecas:
		if not is_instance_valid(obj) or not obj.bloqueia or obj in ignorar or obj.position.y > 2.5:
			continue
		var folga := float(Dados.peca(obj.id_peca).get("folga_nav", Navegacao.FOLGA))
		if obj == trocada:
			n.bloquear(xf.origin, obj.tamanho, xf.basis.get_euler().y, folga)
		else:
			n.bloquear(obj.global_position, obj.tamanho, obj.rotation.y, folga)
	return n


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


func caminho(de: Vector3, ate: Vector3) -> Array[Vector3]:
	if nav == null:
		return [ate]
	var c := nav.caminho(de, ate)
	if c.is_empty():
		c.append(ate)  # sem caminho: vai em linha reta (não deveria acontecer; a construção valida)
	return c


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
	var f: Funcionario = Funcionario.new() if str(dados_f.get("funcao", "cozinheiro")) == "cozinheiro" else Ajudante.new()
	f.name = "Funcionario"
	add_child(f)
	f.preparar(self, dados_f)
	_posicionar_funcionario(f)
	funcionarios_nos.append(f)


func _posicionar_funcionario(f: Node3D) -> void:
	if f is Ajudante:
		f.global_position = (f as Ajudante).posto()
		return
	f.global_position = ponto_da_peca(chapa, "ponto_uso_2")
	f.global_position.y = 0.0
	f.rotation.y = chapa.rotation.y  # olhando pra chapa (frente do personagem = -Z)


## Um móvel mudou de lugar: refaz caminhos e filas, todo mundo recalcula a rota, e salva.
func layout_mudou() -> void:
	Jogo.layout = layout
	var assinatura := str(tem_andar2()) + str(escadas().map(func(e): return [e.position, snappedf(e.rotation.y, 0.01)]))
	if assinatura != _assinatura_escadas:
		_assinatura_escadas = assinatura
		refazer_teto()  # escada nova/mudada: o vão da laje acompanha
	_conferir_principais()
	reconstruir_navegacao()
	if is_instance_valid(caixa):
		caixa.acertar_caderninho()
	_atualizar_filas()
	for c in clientes:
		if is_instance_valid(c):
			c.recalcular_rota()
	for f in funcionarios_nos:
		_posicionar_funcionario(f)
	fluxo = FluxoCozinha.avaliar(self)
	if is_inside_tree() and Jogo.fase != "balanco":
		Eventos.avisar(FluxoCozinha.texto(fluxo), "bom" if float(fluxo["nota"]) >= 4.0 else "")
	Jogo.salvar()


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


## Por que não dá pra entrar no modo obra agora ("" = pode).
func motivo_obra() -> String:
	if modo_obra != null or tem_tela_aberta():
		return "obra_ja_aberta"
	if Jogo.fase == "aberta" or Jogo.fase == "fechando":
		return "obra_loja_aberta"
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
	modo_obra = ModoObra.new()
	vista.sincronizar()  # a vista de cima devolve as paredes antes da obra mexer nelas
	modo_obra.abrir(self)
	return true


## Troca entre a primeira pessoa e a câmera de cima. Na obra e na moto vale quando sair delas.
func trocar_vista() -> void:
	Jogo.vista = "primeira" if Jogo.vista == "cima" else "cima"
	vista.ligar(Jogo.vista == "cima")
	Visuais.tocar("pop_ui", -6.0)


# --- Dia ------------------------------------------------------------------------

## Quanto do dia aberto já passou (0 a 1).
func fracao_do_dia() -> float:
	return clampf(tempo_dia / float(Dados.cfg("duracao_dia_segundos", 240)), 0.0, 1.0)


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
		var dur := float(Dados.cfg("duracao_dia_segundos", 240))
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


## `com_folhinha`: a virada mostra as notícias na folhinha do calendário (TransicaoDia), sem outro popup.
func _preparar_dia(com_folhinha := false) -> void:
	if is_instance_valid(moto):
		moto.estacionar()  # de manhã a moto está na vaga
	if delivery != null:
		delivery.novo_dia()
	_critico_vem = false
	_rush_avisou = false
	_fiscal_avisou = false
	_montar_rival()
	_bigode_visita(Jogo.evento_dia.has("rival_abriu"))
	var texto_dia := DiaEspecial.texto_do_dia()
	if Jogo.evento_dia.has("placar_rival") and not Jogo.evento_dia.get("placar_visto", false):
		texto_dia = str(Jogo.evento_dia["placar_rival"]) + ("\n\n" + texto_dia if texto_dia != "" else "")
	noticias = texto_dia.split("\n\n", false) if com_folhinha and not Jogo.evento_dia.has("rival_abriu") else PackedStringArray()
	if com_folhinha:
		Bairro.estado()["titulo_novo"] = false  # a notícia da fama sai uma vez só
	if com_folhinha and noticias.size() > 0:
		Jogo.evento_dia["mostrado"] = true
	if texto_dia != "" and not Jogo.evento_dia.get("mostrado", false):
		Jogo.evento_dia["mostrado"] = true
		var popup := TelaEvento.new()
		popup.loja = self
		popup.texto_titulo = Dados.t("evento_dia_titulo")
		popup.texto = texto_dia
		if com_folhinha:
			popup_da_manha = popup  # espera a folhinha sair da frente
		else:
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
	for solto in get_tree().get_nodes_in_group(ItemSolto.GRUPO):  # de noite: comida largada vai pro lixo, caixa volta pro estoque
		var it: Dictionary = (solto as ItemSolto).item
		if str(it.get("tipo", "")) == "caixa":
			for ing in [str(it["ingrediente"])] + (it.get("pilha", []) as Array):
				Jogo.devolver_caixa_a_reserva(str(ing))
		elif str(it.get("tipo", "")) == "bandeja":
			ferramenta_devolvida("bandeja")  # de manhã ela está de volta na prateleira
		solto.queue_free()
	for p in pratos_na_mesa:  # de noite a louça que sobrou é lavada
		if is_instance_valid(p):
			p.queue_free()
	pratos_na_mesa.clear()
	_assentos.clear()
	tempo_dia = 0.0
	porta.fechar()
	Eventos.pedidos_mudaram.emit()


## Dia em que a filial do Bigode abre: ele mesmo vem até o seu balcão (de braços pra trás) e vai embora
## quando a loja abre.
var _bigode: Node3D


func _bigode_visita(vem: bool) -> void:
	if is_instance_valid(_bigode):
		_bigode.queue_free()
	_bigode = null
	if not vem:
		return
	var b := Visuais.modelo("personagem", "seu_bigode", "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#6E3F8F")})
	add_child(b)
	b.position = ponto_pedido + Vector3(0.3, 0, 0.4)
	b.rotation.y = PI  # de frente pro balcão (pra quem está atrás dele)
	Visuais.animar(b, "parado")
	_bigode = b


func abrir_loja() -> void:
	_bigode_visita(false)
	porta.abrir()
	Visuais.tocar("porta_enrolar")
	Jogo.retomar = {}
	_avisar_fogao()
	_proximo_cliente = 2.0
	_proxima_sujeira = float(Dados.cfg("intervalo_sujeira_segundos", 25))
	Jogo.mudar_fase("aberta")


## Hora do relógio da loja (8.0 abre ... 20.0 fecha), contínua.
func hora_atual() -> float:
	var abre := float(Dados.cfg("hora_abre", 8))
	var fecha := float(Dados.cfg("hora_fecha", 20))
	var frac := clampf(tempo_dia / float(Dados.cfg("duracao_dia_segundos", 240)), 0.0, 1.0)
	return abre + (fecha - abre) * frac


func hora_do_dia() -> String:
	var horas := hora_atual()
	return "%02d:%02d" % [int(horas), int(fmod(horas, 1.0) * 60.0) / 10 * 10]


func _process(delta: float) -> void:
	relogio += delta
	_atualizar_teto()
	if ceu != null:
		ceu.definir_hora(hora_atual())
	match Jogo.fase:
		"aberta":
			tempo_dia += delta
			_proximo_cliente -= delta
			_eventos_do_dia()
			if _proximo_cliente <= 0.0:
				_proximo_cliente = Jogo.intervalo_clientes() * DiaEspecial.mult_intervalo(fracao_do_dia()) * _rng.randf_range(0.8, 1.2)
				var cabe := Jogo.max_clientes()
				if tutorial != null and is_instance_valid(tutorial):
					cabe = 1  # no tutorial, um cliente de cada vez
					_proximo_cliente *= 1.5
				if clientes.size() < cabe and not _nova_turma(cabe - clientes.size()):
					_novo_cliente()
			_proxima_sujeira -= delta
			if _proxima_sujeira <= 0.0:
				_proxima_sujeira = float(Dados.cfg("intervalo_sujeira_segundos", 25)) * _rng.randf_range(0.7, 1.3)
				criar_sujeira()
			if tempo_dia >= float(Dados.cfg("duracao_dia_segundos", 240)):
				Jogo.mudar_fase("fechando")
		"fechando":
			if clientes.is_empty() and (delivery == null or delivery.ocioso()) and not hora_da_limpeza:
				var louca_suja := louca_por_lavar()
				if sujeiras.is_empty() and louca_suja == 0:
					_terminar_dia()
				else:
					# tempinho depois de fechar: sem cliente nenhum, dá pra limpar com calma; a porta encerra o dia
					hora_da_limpeza = true
					Eventos.avisar(Dados.t("aviso_hora_limpeza"), "info")
	_caixa_automatico(delta)
	_ambiente_som(delta)


# --- Vozerio: o salão conversando (loop da Marin), mais cheio com mais gente ---------------------

var _vozerio: AudioStreamPlayer
var _vozerio_alvo := -80.0


func _ambiente_som(delta: float) -> void:
	var n := clientes.size()
	var qual := "vozerio_cheio" if n >= int(Dados.cfg("vozerio_cheio_a_partir", 4)) else "vozerio_leve"
	_vozerio_alvo = -80.0 if n == 0 else (-15.0 if qual == "vozerio_leve" else -12.0)
	if _vozerio == null:
		_vozerio = AudioStreamPlayer.new()
		_vozerio.name = "Vozerio"
		_vozerio.volume_db = -80.0
		_vozerio.finished.connect(func(): if _vozerio_alvo > -60.0: _vozerio.play())  # loop
		add_child(_vozerio)
	var c := Visuais.caminho("sfx", qual)
	if n > 0 and ResourceLoader.exists(c) and (_vozerio.stream == null or _vozerio.stream.resource_path != c):
		_vozerio.stream = load(c)
		_vozerio.play()
	_vozerio.volume_db = move_toward(_vozerio.volume_db, _vozerio_alvo, delta * 20.0)
	if _vozerio.volume_db <= -79.0 and _vozerio.playing:
		_vozerio.stop()
	elif n > 0 and not _vozerio.playing and _vozerio.stream != null:
		_vozerio.play()


## A loja já esvaziou: o jogador limpa e fecha a porta (Porta.interagir) pra encerrar o dia.
func encerrar_dia() -> void:
	if Jogo.fase == "fechando" and hora_da_limpeza:
		_terminar_dia()


## Prato sujo na pia e nas mesas: os dois contam na hora de fechar.
func louca_por_lavar() -> int:
	var n := pia.suja if pia != null and is_instance_valid(pia) else 0
	for p in pratos_na_mesa:
		if is_instance_valid(p) and (p as PratoNaMesa).sujo:
			n += 1
	return n


func _terminar_dia() -> void:
	hora_da_limpeza = false
	recolher_dinheiro_restante()
	var n := sujeiras.size()
	if n > 0:
		Jogo.penalizar_reputacao(n * float(Dados.cfg("penalidade_reputacao_sujeira_noite", 0.08)))
	var louca := louca_por_lavar()
	if louca > 0:
		Jogo.penalizar_reputacao(louca * float(Dados.cfg("penalidade_louca_suja_noite", 0.03)))
	Jogo.mudar_fase("balanco")
	Lousa.preparar(_rng, receitas_possiveis())  # amanhã já fica sorteado: a lousa mostra antes de escolher
	_abrir_balanco(n, louca)
	Jogo.salvar()  # fechou o app nas contas do dia? volta nelas


func _abrir_balanco(sujeira: int, louca: int) -> void:
	var tela := TelaBalanco.new()
	tela.sujeira_deixada = sujeira
	tela.louca_deixada = louca
	tela.loja = self
	abrir_tela(tela)


## Depois das contas: a lousa de amanhã (se já dá pra escolher) e aí sim o dia vira.
func depois_do_balanco(balanco: Dictionary) -> void:
	if (Jogo.amanha.get("opcoes", []) as Array).is_empty():
		proximo_dia(balanco)
		return
	var t := TelaLousa.new()
	t.loja = self
	t.balanco = balanco
	abrir_tela(t)


func proximo_dia(balanco: Dictionary) -> void:
	fechar_tela()
	var nivel_antes := Jogo.nivel
	# a cortina fecha, o dia vira por trás e ela abre no "Dia N" com as novidades (TransicaoDia)
	TransicaoDia.tocar(self, func():
		Carreira.fim_do_dia(Jogo.funcionarios, charme_estrelas())
		Jogo.fechar_dia(balanco)
		_preparar_dia(true)
		Jogo.salvar(),  # de novo: a caixa largada no chão já voltou pro estoque
		[], _abrir_popup_da_manha, nivel_antes)


## Tem ingrediente de fogão mas não tem fogão: ninguém pede, e o jogador precisa saber por quê.
func _avisar_fogao() -> void:
	if is_instance_valid(fogao) or Jogo.dia < 1:
		return
	for ing in Jogo.ingredientes_em_uso():
		if Proteina.onde(ing) == "fogao":
			Eventos.avisar(Dados.t("aviso_falta_fogao", {"ing": Dados.nome_ingrediente(ing).to_lower()}), "info")
			return


func _abrir_popup_da_manha() -> void:
	if popup_da_manha != null:
		abrir_tela(popup_da_manha)
		popup_da_manha = null


# --- Clientes -----------------------------------------------------------------

func _novo_cliente() -> void:
	_numero_cliente += 1
	var tipos: Dictionary = Dados.clientes["tipos"]
	var total := 0.0
	for k in tipos:
		total += float(tipos[k].get("peso", 1)) * Bairro.peso_tipo(k)
	var sorteio := _rng.randf() * total
	var tipo: String = tipos.keys()[0]
	for k in tipos:
		sorteio -= float(tipos[k].get("peso", 1)) * Bairro.peso_tipo(k)  # a fama e a lousa mudam quem vem
		if sorteio <= 0.0:
			tipo = k
			break
	var presentes: Array = []
	for outro in clientes:
		if is_instance_valid(outro) and not outro.fixo.is_empty():
			presentes.append(str(outro.fixo.get("id", "")))
	# o bairro: primeiro quem prometeu voltar hoje, depois o sorteio dos conhecidos
	var vem := {}
	if (tutorial == null or not is_instance_valid(tutorial)) and not _critico_vem:
		vem = Bairro.quem_vem(_rng, presentes)
	var fixo: Dictionary = vem.get("fixo", {})
	var conversa := {}
	var pedido: Pedido
	if fixo.is_empty():
		pedido = Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes, fritadeira != null,
			receitas_possiveis(), sabores_disponiveis(), extras_disponiveis())
	else:
		var id_fixo := str(fixo.get("id", ""))
		var ficha_antes: Dictionary = Jogo.fixos.get(id_fixo, {})
		var voltou := float(ficha_antes.get("ultima_nota", 0.0)) >= 4.0 and Jogo.dia - int(ficha_antes.get("dia", -9)) == 1  # "ontem..."
		pedido = ClientesFixos.pedido(fixo, Dados.ramo(Jogo.ramo), _rng, fritadeira != null,
			receitas_possiveis(), sabores_disponiveis(), voltou)
		if not Bairro.eh_visitante(id_fixo):
			Jogo.registrar_fixo(id_fixo)
			tipo = str(fixo.get("tipo", tipo))
			conversa = _assunto(id_fixo, pedido, str(vem.get("causo", "")), vem.get("item", {}))
		else:
			conversa = Bairro.montar_conversa(str(vem.get("causo", "")), id_fixo, _rng)
		Eventos.avisar_retrato(Dados.t("aviso_fixo_chegou", {"nome": fixo.get("nome", "")}), ClientesFixos.retrato(fixo))
	var festa := DiaEspecial.receita_festival()
	if fixo.is_empty() and festa != "" and receitas_possiveis().has(festa) \
			and _rng.randf() < float(DiaEspecial.cfg("eventos").get("festival_chance", 0.35)):
		pedido.receita = festa  # festival: muita gente pede a receita do dia
		pedido.sem.clear()
		pedido.fala = pedido._montar_fala(_rng, Dados.clientes)
	var critico := _critico_vem and fixo.is_empty()
	if critico:
		_critico_vem = false
		tipo = "exigente"
	var c := Cliente.new()
	c.name = "Cliente%d" % _numero_cliente
	c.fixo = fixo
	c.critico = critico
	c.conversa = conversa
	c.promessa = vem.get("item", {})
	add_child(c)
	c.preparar(self, _numero_cliente, tipo, pedido, _rng)
	if critico:
		c.falar(Dados.t("critico_fala"), 3.5)
		Eventos.avisar(Dados.t("aviso_critico_chegou"))
	_entrar(c)
	_atualizar_filas()


## O cliente aparece na calçada e entra na fila, com a paciência do dia.
func _entrar(c: Cliente, na_fila := true) -> void:
	# paciência menor quando o preço está alto
	c.paciencia_max /= pow(Jogo.preco_mult, 1.2)
	c.paciencia_max *= Charme.mult_paciencia(charme_estrelas())  # loja bonita: o cliente espera mais feliz
	c.paciencia_max *= Charme.mult_paciencia_local(decoracao_balcao())  # balcão enfeitado: a fila espera com calma
	c.paciencia_max *= DiaEspecial.mult_paciencia()  # chuva: mais paciência; boato do rival: menos
	if not c.fixo.is_empty():
		c.paciencia_max *= Bairro.mult_paciencia(str(c.fixo["id"]))
	if c.turma != null:
		c.paciencia_max *= float(Turma.cfg("paciencia", 1.3))  # conversando, o tempo passa
	c.paciencia = c.paciencia_max
	c.global_position = nascer + Vector3(_rng.randf_range(-2, 2), 0, 0)
	clientes.append(c)
	c.estado = "fila"
	if na_fila:
		fila_pedido.append(c)


## Chega uma turma no lugar de um cliente? Um fala no balcão por todos; os outros esperam do lado dele.
func _nova_turma(cabem: int) -> bool:
	if tutorial != null and is_instance_valid(tutorial) or _critico_vem:
		return false
	var melhor := 0
	var por_mesa := {}
	for l in lugares_livres():
		por_mesa[l["mesa"]] = int(por_mesa.get(l["mesa"], 0)) + 1
		melhor = maxi(melhor, int(por_mesa[l["mesa"]]))
	var n := Turma.sortear(_rng, cabem, melhor, DiaEspecial.eh_rush(fracao_do_dia()))
	if n == 0:
		return false
	chegar_turma(n)
	_proximo_cliente *= 0.6 * n  # vieram vários de uma vez: a rua dá um respiro
	return true


func chegar_turma(n: int) -> Turma:
	var t := Turma.nova(_rng)
	for i in n:
		_numero_cliente += 1
		var c := Cliente.new()
		c.name = "Cliente%d" % _numero_cliente
		c.turma = t
		add_child(c)
		c.preparar(self, _numero_cliente, "normal", Pedido.gerar(Dados.ramo(Jogo.ramo), _rng, Dados.clientes,
			fritadeira != null, receitas_possiveis(), sabores_disponiveis(), extras_disponiveis()), _rng)
		c.pedido.turma = true
		t.membros.append(c)
		_entrar(c, i == 0)
		c.global_position = nascer + Vector3(0.8 * i, 0, 0)
	t.lider().pedido.fala = t.fala()
	Eventos.avisar(Dados.t("turma_chegou", {"nome": t.nome}), "info")
	_atualizar_filas()
	return t


func brinde_da_turma(t: Turma, valor: float) -> void:
	Eventos.avisar(Dados.t("turma_brinde", {"nome": t.nome, "valor": Dados.reais(valor)}), "bom")
	Bairro.boato(Dados.t("boato_turma", {"nome": t.nome}), 0.05, 0.0, 1)
	Jogo.contar("turmas")
	for c in t.membros:
		if is_instance_valid(c) and c.estado != "saindo":
			Efeitos.coracoes(self, (c as Cliente).global_position + Vector3.UP * 2.0)
	Visuais.tocar("comemoracao", -8.0)


## O que esse conhecido vai falar quando chegar no balcão: um causo, "o de sempre" ou só a saudação.
## Mexe na fala e no lanche do pedido; devolve a conversa ({} = pede normal).
func _assunto(id: String, p: Pedido, causo: String, item: Dictionary) -> Dictionary:
	var receitas := receitas_possiveis()
	var quer: Dictionary = Dados.clientes.get("fixos", {}).get("pedido", {}).get(id, {})
	var tem_favorito := quer.has("receita") and p.receita == str(quer["receita"])
	var costume := Bairro.costume(id, receitas, sabores_disponiveis())
	if not tem_favorito and not quer.has("receita") and not costume.is_empty() and _rng.randf() < 0.75:
		Bairro.pedir_costume(p, costume, fritadeira != null)
		tem_favorito = true
	var nome := Bairro.nome(id)
	if causo == "" and str(item.get("tipo", "")) == "":
		causo = Bairro.sortear_causo(id, _rng, tempo_dia)
	if causo != "":
		Bairro.hoje()["ultima"] = tempo_dia
		p.fala = "%s: %s" % [nome, p.resumo()]
		return Bairro.montar_conversa(causo, id, _rng)
	if tem_favorito and str(item.get("tipo", "")) in ["", "visita"] and not item.has("por") and Bairro.vai_de_sempre(id, _rng):
		p.fala = "%s: %s" % [nome, p.resumo()]
		return Bairro.conversa_sempre(id, p, receitas, _rng)
	var oi := Bairro.saudacao(id, _rng)
	if item.has("por"):
		oi = Dados.t("fala_indicado", {"nome": Bairro.nome(str(item["por"]))})
	if oi != "":
		p.fala = "%s: %s (%s)" % [nome, oi, p.resumo()]
	elif not costume.is_empty() or bool(ClientesFixos.por_id(id).get("fregues", false)):
		p.fala = "%s: %s (%s)" % [nome, ClientesFixos.fala(ClientesFixos.por_id(id), "chegou"), p.resumo()]
	return {}


# --- Conversas no balcão (Bairro) ------------------------------------------------------------

func equipe_atende() -> bool:
	return tem_funcao("atendente") or tem_funcao("cozinheiro")


## Abre o cartão de conversa. Sem `qual`, é o assunto que o cliente trouxe.
func abrir_conversa(c: Cliente, qual: Dictionary = {}) -> void:
	if tem_tela_aberta():
		return
	var t := TelaConversa.new()
	t.loja = self
	t.cliente = c
	t.conversa = qual if not qual.is_empty() else c.conversa
	abrir_tela(t)


## O dono escolheu e a conversa acabou: o cliente pede, espera mais um pouco ou vai embora.
func conversa_terminada(c: Cliente, conversa: Dictionary, opcao: Dictionary) -> void:
	if not is_instance_valid(c) or c.estado == "saindo":
		return
	c.conversa = {}
	if str(opcao.get("vai_embora", "")) != "":
		dispensar(c, str(opcao["vai_embora"]))
	elif bool(conversa.get("sem_pedido", false)):
		despedir(c)
	elif c.estado == "balcao" and c.pedido.responsavel == "":
		c.caprichar(jogador)
		anotar_pedido(c, "jogador")


## O dono não veio: o funcionário resolve do jeito dele (a opção "padrao" do causo) e segue o serviço.
func resolver_sem_dono(c: Cliente) -> void:
	var conversa := c.conversa
	c.conversa = {}
	var ops: Array = conversa.get("opcoes", [])
	if not ops.is_empty():
		var op: Dictionary = ops[clampi(int(conversa.get("padrao", 0)), 0, ops.size() - 1)]
		if str(conversa["id"]) != "_sempre":  # lembrar o de sempre é coisa de dono
			Bairro.aplicar(op.get("ef", {}), str(c.fixo.get("id", "")), str(conversa["id"]), self, c)
			Eventos.avisar(Dados.t("aviso_sem_dono", {"nome": str(c.fixo.get("nome", "")), "opcao": str(op["t"])}))
	if bool(conversa.get("sem_pedido", false)):
		despedir(c)


## Veio só conversar: vai embora em paz.
func despedir(c: Cliente) -> void:
	fila_pedido.erase(c)
	c.sair()
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


## O pedido não vai sair: libera o cliente. "acabou" conta como perdido; "amanha" ele volta sem mágoa.
func dispensar(c: Cliente, como: String) -> void:
	liberar_assento(c)
	fila_pedido.erase(c)
	esperando.erase(c)
	tickets.erase(c.pedido)
	if c.turma != null:
		c.turma.saiu(c)
	if como == "acabou":
		Jogo.registro["perdidos"] = int(Jogo.registro.get("perdidos", 0)) + 1
		Jogo.penalizar_reputacao(0.04)  # avisou com educação: pesa bem menos que largar esperando
	c.sair()
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


## Ainda dá pra montar esse pedido? (tem na estação, na geladeira ou a caminho)
func consegue_fazer(p: Pedido) -> bool:
	if p == null or p.receita == "":
		return true
	var conta := Pedido.contar(p.esperado(Dados.ramo(Jogo.ramo)))
	for ing in conta:
		var precisa := 1 if ing == "asinha" else int(conta[ing])
		if int(Jogo.estoque_estacao.get(ing, 0)) < precisa and int(Jogo.estoque_reserva.get(ing, 0)) <= 0:
			return false
	return true


## O cozinheiro reservou este cliente e está parado sem ingrediente.
func equipe_travada(c: Cliente) -> bool:
	if not c.reservado and c.pedido.responsavel != "funcionario":
		return false
	return funcionarios_nos.any(func(f): return is_instance_valid(f) and f.estado == "sem_estoque" and f.cliente == c)


func _atualizar_filas() -> void:
	for c in clientes:  # quem ia falar pela turma foi embora: cada um pede o seu
		if is_instance_valid(c) and c.turma != null and c.estado == "fila" and not fila_pedido.has(c) \
				and (c.turma.lider() == null or not fila_pedido.has(c.turma.lider())) and c.pedido.responsavel == "" \
				and (c.turma.lider() == null or c.turma.lider().estado == "saindo"):
			fila_pedido.append(c)
	for i in fila_pedido.size():
		var c: Cliente = fila_pedido[i]
		c.estado = "balcao" if i == 0 else "fila"
		c.ir_para(ponto_pedido + frente_balcao * ESPACO_FILA * i)
		if c.turma != null and c.turma.eh_lider(c):
			var lado := frente_balcao.cross(Vector3.UP)
			for k in range(1, c.turma.membros.size()):
				var m = c.turma.membros[k]
				if is_instance_valid(m) and m.estado == "fila":
					m.ir_para(ponto_pedido + frente_balcao * (ESPACO_FILA * i + 0.35) + lado * (0.85 if k == 1 else -0.85))
	var em_pe := 0
	for c in esperando:
		if not (c as Cliente).assento.is_empty():
			(c as Cliente).ir_sentar()  # espera o pedido sentado na mesa
		else:
			c.ir_para(ponto_espera(em_pe))
			em_pe += 1


func quantidade_sujeira() -> int:
	var n := sujeiras.size()
	for p in pratos_na_mesa:
		if is_instance_valid(p) and (p as PratoNaMesa).sujo:
			n += 1  # louça suja largada na mesa também incomoda
	return n


func cliente_aguardando_anotacao() -> Cliente:
	if fila_pedido.is_empty():
		return null
	var c: Cliente = fila_pedido[0]
	if c.estado == "balcao" and c.chegou() and c.pedido.responsavel == "" and not c.reservado and not c.tem_conversa():
		return c
	return null


## Sabores que as estações de bebida da loja servem (o que o cliente pode pedir).
func sabores_disponiveis() -> Array:
	var lista: Array = []
	for m in maquinas_bebida:
		if is_instance_valid(m):
			for s in (m as MaquinaBebida).sabores:
				if not lista.has(s):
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
		if is_instance_valid(f) and str(f.dados.get("funcao", "")) == funcao:
			return true
	return false


## Cliente cujo pedido o atendente anotou e ninguém pegou pra fazer (o cozinheiro pega daqui).
func pedido_sem_cozinheiro() -> Cliente:
	for c in esperando:
		if is_instance_valid(c) and c.estado == "esperando" and c.pedido.responsavel == "atendente" and not c.reservado:
			return c
	return null


func anotar_pedido(c: Cliente, quem: String) -> void:
	c.pedido.responsavel = quem
	c.conversa = {}
	_receita_nova(c.pedido.receita, quem)
	fila_pedido.erase(c)
	esperando.append(c)
	c.estado = "esperando"
	reservar_assento(c)  # tem mesa livre? espera sentado e come lá
	c.devolver_coracoes(float(Dados.clientes.get("coracoes_anotar", 1)))  # atenção devolve coração
	if not c.fixo.is_empty():
		var recado := Bairro.cumprir(c.promessa, self, c)  # veio pagar o fiado, trouxe presente...
		c.promessa = {}
		c.falar(recado if recado != "" else ClientesFixos.fala(c.fixo, "esperando"), 5.0 if recado != "" else 3.0, "feliz" if recado != "" else "")
	if quem == "jogador" or quem == "atendente":
		tickets.append(c.pedido)  # do atendente: fica no quadro até o cozinheiro pegar (ou o jogador fazer)
		if c.turma == null:
			Eventos.avisar(Dados.t("aviso_pedido_anotado", {"n": c.numero}))
		elif c.turma.eh_lider(c):  # um aviso só pra turma toda
			Eventos.avisar(Dados.t("aviso_turma_anotada", {"nome": c.turma.nome, "n": c.turma.membros.size()}))
		if PizzaVisual.eh_receita(c.pedido.receita) and not _avisou_pizza:
			_avisou_pizza = true
			Eventos.avisar(Dados.t("aviso_pizza_nova"), "bom")
	Visuais.tocar("anotar")
	if c.turma != null and c.turma.eh_lider(c):
		for m in c.turma.membros:  # quem falou pediu por todo mundo
			if is_instance_valid(m) and m != c and (m as Cliente).pedido.responsavel == "" and m.estado == "fila":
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
	if vai_pagar and c.valor_a_pagar() > 0.0:
		# paga deixando o dinheiro no balcão, na frente de onde recebeu, e vai embora
		deixar_dinheiro(c.global_position, float(c.pagamento.get("valor", 0.0)), float(c.pagamento.get("gorjeta", 0.0)))
	if vai_pagar:
		if _rng.randf() < float(Dados.cfg("chance_sujeira_por_cliente", 0.5)):
			criar_sujeira()
	c.sair()
	_atualizar_filas()
	Eventos.pedidos_mudaram.emit()


# --- Lanche pronto do cozinheiro ---------------------------------------------

const ALTURA_BALCAOZINHO := 1.0  # tampo da janela de entrega (0.81 do modelo × 1.24)
const VAGAS_JANELA := [-0.25, 0.25, 0.0]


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
	var i := lanches_prontos.size()
	if janela != null:
		var x: float = VAGAS_JANELA[i % VAGAS_JANELA.size()]
		l.global_position = janela.to_global(Vector3(x, ALTURA_BALCAOZINHO + 0.3 * int(i / VAGAS_JANELA.size()), 0))
		l.rotation.y = janela.rotation.y
	elif bancada != null:
		l.global_position = bancada.to_global(Vector3(0.3 * i, bancada.tamanho.y + 0.03, 0.15))
	l.preparar(self, lanche)
	lanches_prontos.append(l)
	Eventos.avisar(Dados.t("aviso_lanche_pronto", {"n": int(lanche.get("numero", 0))}), "bom")
	Visuais.tocar("sininho")
	return l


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


func cliente_desistiu(c: Cliente) -> void:
	Eventos.avisar(Dados.t("aviso_cliente_desistiu"), "ruim")
	liberar_assento(c)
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
		var t: Vector3 = (o as ObjetoLoja).tamanho
		var d := Vector2(maxf(absf(local.x) - t.x / 2.0, 0.0), maxf(absf(local.z) - t.z / 2.0, 0.0)).length()
		if d < menor:
			menor = d
			melhor = o
	return melhor


func _chave_assento(obj: ObjetoLoja, k: int) -> String:
	return "%d:%d" % [obj.get_instance_id(), k]


## Lugares livres agora, com mesa e espaço pro prato: [{obj, k, mesa, pos, altura, fundo, d}]
func lugares_livres() -> Array:
	var opcoes: Array = []
	if not bool(Dados.cfg("comer_na_mesa", true)):
		return opcoes
	for o in pecas:
		if not is_instance_valid(o) or not o.visible or not Dados.peca(o.id_peca).has("assento") or o.position.y > 2.5:
			continue  # 2º andar: por enquanto cliente não sobe a escada
		var lugares := lugares_de(o)
		for k in lugares.size():
			if _assentos.has(_chave_assento(o, k)):
				continue
			var p: Vector3 = lugares[k]
			var mesa := mesa_do_lugar(p)
			if mesa == null:
				continue
			if not Superficie.lugar_perto(self, mesa, p, Vector2(Superficie.CELULA, Superficie.CELULA)).get("ok", false):
				continue  # mesa sem espaço (louça suja, enfeite...)
			opcoes.append({"obj": o, "k": k, "mesa": mesa, "pos": p,
				"altura": float(Dados.peca(o.id_peca)["assento"].get("altura", 0.45)),
				"fundo": o.tamanho.z / 2.0 + o.to_local(p).z,  # do lugar até o encosto (a frente da cadeira é +Z)
				"d": Vector2(p.x - ponto_pedido.x, p.z - ponto_pedido.z).length()})
	return opcoes


## Reserva o lugar livre mais perto do balcão. false = não tem: espera em pé.
func reservar_assento(c: Cliente) -> bool:
	if not c.assento.is_empty():
		return true
	var opcoes := lugares_livres()
	if opcoes.is_empty():
		return false
	if c.turma != null:  # turma senta junto: a mesa dos amigos, ou a que cabe mais gente
		for op in opcoes:
			var amigos: int = c.turma.membros.filter(func(m): return is_instance_valid(m) and m != c and m.assento.get("mesa") == op["mesa"]).size()
			var vagas: int = opcoes.filter(func(o): return o["mesa"] == op["mesa"]).size()
			op["d"] = float(op["d"]) - 100.0 * amigos - 20.0 * mini(vagas, c.turma.membros.size())
	# mesa enfeitada atrai: cada 10% de gorjeta a mais "encurta" o caminho em 1 m
	var orn := enfeites()
	for op in opcoes:
		var m := Charme.mult_gorjeta_local(Charme.local(orn, op["mesa"].global_position, _raio("raio_mesa", 2.0)))
		op["d"] = float(op["d"]) - (m - 1.0) * 10.0
	opcoes.sort_custom(func(a, b): return a["d"] < b["d"])
	c.assento = opcoes[0]
	_assentos[_chave_assento(opcoes[0]["obj"], opcoes[0]["k"])] = c
	return true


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
	if c.pagamento.get("paga", false) and c.valor_a_pagar() > 0.0:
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
	if _rng.randf() < float(Dados.cfg("chance_sujeira_por_cliente", 0.5)) * 0.5:
		criar_sujeira()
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
		pia.receber(1)
	else:
		Eventos.avisar(Dados.t("aviso_louca_recolhida"))


# --- Sujeira e vassoura -------------------------------------------------------

func criar_sujeira() -> void:
	if sujeiras.size() >= int(Dados.cfg("max_sujeiras", 8)):
		return
	var s := Sujeira.new()
	s.name = "Sujeira"
	add_child(s)
	# refri derramado só depois que o jogador tem com o que limpar (o spray)
	var mancha := Ferramentas.tem("spray_limpeza") and _rng.randf() < float(Dados.cfg("chance_mancha", 0.35))
	s.preparar(self, "mancha" if mancha else "sujeira")
	if _area_sujeira.is_empty():
		s.position = ponto_pedido + frente_balcao * 2.0
	else:
		var c: Vector3 = _area_sujeira[_rng.randi() % _area_sujeira.size()]
		s.position = c + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2))
	sujeiras.append(s)


## Como sai: "voando" (vassourada cômica), "tacada" (home run), "pa" (a pá recolhe) ou
## "esfregada" (a mancha some no pano).
func sujeira_limpa(s: Sujeira, j: Node3D, modo := "voando") -> void:
	sujeiras.erase(s)
	if modo == "pa" or modo == "esfregada":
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
		Visuais.tocar("brilho", -4.0)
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
	return _tela_aberta is TelaMontagem or _tela_aberta is TelaPizza


func abrir_pizza(p_bancada: BancadaPizza) -> void:
	var tela := TelaPizza.new()
	tela.bancada = p_bancada
	tela.loja = self
	abrir_tela(tela)


## Tem forno a lenha e bancada de pizza: dá pra fazer pizza.
func tem_pizzaria() -> bool:
	return is_instance_valid(forno_pizza) and is_instance_valid(bancada_pizza)


## Receitas que a loja consegue fazer agora: as do Jogo (ingredientes) menos as pizzas, se faltar forno ou bancada.
func receitas_possiveis() -> Array:
	var pizza := tem_pizzaria()
	var cardapio: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {})
	return Jogo.receitas_disponiveis().filter(func(r):
		if PizzaVisual.eh_receita(r):
			return pizza
		# salsicha, frango e linguiça só saem do fogão; peixe, da fritadeira
		for ing in cardapio.get(r, {}).get("ingredientes", []):
			if (Proteina.onde(ing) == "fogao" and not is_instance_valid(fogao)) \
					or (Proteina.onde(ing) == "fritadeira" and not is_instance_valid(fritadeira)):
				return false
		return true)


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


func tem_tela_aberta() -> bool:
	return _tela_aberta != null and is_instance_valid(_tela_aberta)


## Primeiro pedido de uma receita que o jogador anota: abre o livro nela, com "Receita nova!" (Good Pizza).
func _receita_nova(receita: String, quem: String) -> void:
	if receita == "" or Jogo.receitas_vistas.has(receita) or quem != "jogador":
		return
	Jogo.receitas_vistas.append(receita)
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


func abrir_caderninho(quem := "", da_pausa := false) -> void:
	var t := TelaCaderninho.new()
	t.da_pausa = da_pausa
	t.loja = self
	t.foco = quem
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
	elif event.is_action_pressed("vista"):
		get_viewport().set_input_as_handled()
		trocar_vista()
	elif event.is_action_pressed("caderninho") and Jogo.dia > 0:
		get_viewport().set_input_as_handled()
		abrir_caderninho()
	elif event is InputEventMouseButton and event.pressed and not Jogo.usar_toque() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and is_inside_tree() and jogador != null:
		Jogo.salvar()  # o celular pode matar o jogo em segundo plano: o dia continua de onde parou
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not tem_tela_aberta() and Jogo.fase != "balanco" and is_inside_tree():
			abrir_pausa()
