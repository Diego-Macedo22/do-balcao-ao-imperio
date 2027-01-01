class_name Jogador
extends CharacterBody3D
## Jogador em primeira pessoa: anda, olha, mira em algo interagível e segura um item na mão.
## Qualquer objeto com os métodos acao(jogador) -> String e interagir(jogador) vira alvo do botão de ação.
## Uma ação que começa com "!" é só dica (aparece apagada e não faz nada).

const VELOCIDADE := 3.6
const SENSIBILIDADE_MOUSE := 0.0025
const SENSIBILIDADE_TOQUE := 0.0055
const SENSIBILIDADE_ANALOGICO := 2.6  # rad/s no analógico direito
const VIRAR := 14.0  # quão rápido o corpo vira pra onde anda (vistas de cima)
const ALCANCE := 2.8
const FOV := 72.0
const MAO_OLHOS := Vector3(0.32, -0.34, -0.55)
const MAO_DE_CIMA := Vector3(0.08, -0.62, -0.50)
const OLHO := Vector3(0, 1.35, 0)  # altura de olho no mundo chibi (clientes ~1,4 m)
## O corpo tem peso: sai do lugar em ~0,15 s e para um pouco mais rápido ainda (o dedo soltou, parou).
const ARRANQUE := 16.0
const FREADA := 22.0
const OLHAR_LADO := 2.2  # rad: o quanto dá pra virar a cabeça em cima da moto

var camera: Camera3D
var mao: Node3D
var ferramenta_mao: MaoFerramenta = null  # vassoura, spray, bloquinho, bandeja, taco ou saco de lixo
var loja: Node = null
var segurando: Dictionary = {}  # {} = mão vazia; senão {"tipo": "lanche"|"caixa"|"vassoura", ...}
## O que sumiu do mundo (cliente que foi embora, peça vendida) deixa de ser alvo na hora: lido solto, travava a mira.
var alvo: Node = null:
	get:
		return alvo if is_instance_valid(alvo) else null
var acao_atual: String = ""
var alvo_mover: ObjetoLoja = null  # móvel na mira que dá pra levantar (tecla F / botão Mover)
var acao_mover: String = ""
var bloqueado: bool = false
var turbo := 1.0  # Mod Menu do Demo & Testes
var mover_toque: Vector2 = Vector2.ZERO
var moto: MotoJogador = null  # pilotando a moto (MotoJogador)
var olhar_moto := Vector2.ZERO  # x: pra onde a cabeça está virada em cima da moto (rad); a moto não vira junto
var _sem_olhar := 0.0  # s desde o último olhar: depois de um tempo a cabeça volta pra frente

var _raio: RayCast3D
var _raio_mover: RayCast3D
var _esfera: ShapeCast3D
var _pitch: float = 0.0
var _balanco: float = 0.0
var _vou := Vector2.ZERO  # velocidade no chão, já com o peso
var _passada := 0.0  # 0 parado, 1 andando (suave): o tanto de balanço da vista e da mão
var _giro_antes := 0.0
var _atraso := Vector2.ZERO  # a mão chega um pouco depois da vista


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | Loja.LIMITE_JOGADOR
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.285  # 5% menor, igual ao corpo (CameraJogo.ESCALA_CORPO); os olhos ficam na altura de sempre
	capsula.height = 1.615
	forma.shape = capsula
	forma.position.y = capsula.height / 2.0
	add_child(forma)

	camera = Camera3D.new()
	camera.position = OLHO
	camera.fov = FOV
	camera.near = 0.09  # 0,05 gastava quase toda a precisão da profundidade nos primeiros centímetros: a cidade piscava ao longe
	add_child(camera)
	camera.current = true

	_raio = RayCast3D.new()
	_raio.target_position = Vector3(0, 0, -ALCANCE)
	_raio.collision_mask = 2
	_raio.collide_with_areas = true
	camera.add_child(_raio)

	_raio_mover = RayCast3D.new()
	_raio_mover.target_position = Vector3(0, 0, -ALCANCE - 0.7)
	_raio_mover.collision_mask = Construcao.CAMADA_MOVEL
	camera.add_child(_raio_mover)

	# ajuda de mira: se o raio fino errar por pouco, uma esfera pega o objeto (bom no celular)
	_esfera = ShapeCast3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.22
	_esfera.shape = s
	_esfera.target_position = Vector3(0, 0, -ALCANCE)
	_esfera.collision_mask = 2
	_esfera.collide_with_areas = true
	_esfera.max_results = 4
	camera.add_child(_esfera)

	mao = Node3D.new()
	mao.name = "Mao"
	mao.position = MAO_OLHOS
	camera.add_child(mao)


## A câmera da partida está de cima? (CameraJogo) Aí o corpo aparece e anda pra onde a tela aponta.
func de_cima() -> bool:
	return loja != null and loja.camera_jogo != null and loja.camera_jogo.de_cima()


## Entrando/saindo das vistas de cima: os olhos ficam apontados um pouco pra baixo, na frente do corpo
## (montar móvel e soltar item continuam mirando por eles), e voltam pra onde estavam.
func mirar_de_cima(sim: bool) -> void:
	camera.rotation.x = CameraJogo.PITCH_MIRA if sim else 0.0
	_pitch = 0.0


func olhar(delta_px: Vector2, sensibilidade: float) -> void:
	sensibilidade *= Acesso.olhar
	if moto != null and absf(delta_px.x) > 0.01:
		_sem_olhar = 0.0
	if de_cima():
		loja.camera_jogo.girar(-delta_px.x * sensibilidade)
		return
	if moto != null:  # em cima da moto a cabeça vira, a moto não: quem vira a moto é o guidão
		olhar_moto.x = clampf(olhar_moto.x - delta_px.x * sensibilidade, -OLHAR_LADO, OLHAR_LADO)
		_pitch = clampf(_pitch - delta_px.y * sensibilidade, -1.1, 1.1)
		return
	rotate_y(-delta_px.x * sensibilidade)
	_pitch = clampf(_pitch - delta_px.y * sensibilidade, -1.35, 1.35)
	camera.rotation.x = _pitch


func _unhandled_input(event: InputEvent) -> void:
	if bloqueado:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		olhar(event.relative, SENSIBILIDADE_MOUSE)
	elif event.is_action_pressed("interagir") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		interagir()
	elif event.is_action_pressed("interagir_tecla"):
		if moto == null or not moto.freio_apertado():  # Espaço andando de moto é o freio
			interagir()
	elif event.is_action_pressed("soltar"):
		soltar_item()
	elif event.is_action_pressed("mover"):
		mover()
	elif event.is_action_pressed("vender"):
		vender()
	elif loja != null and event.is_action_pressed("camera"):
		loja.camera_jogo.alternar()
	elif loja != null and event.is_action_pressed("camera_primeira"):
		loja.camera_jogo.trocar(CameraJogo.PRIMEIRA)


func _process(delta: float) -> void:
	if bloqueado:
		return
	var v := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
	if v != Vector2.ZERO:
		olhar(v, SENSIBILIDADE_ANALOGICO * delta)


## Olhos em cima da moto: a cabeça volta pra frente sozinha andando, deita menos que a moto e abre a vista na
## velocidade. Tudo suave (nada de tranco: enjoa).
func _camera_na_moto(delta: float) -> void:
	_sem_olhar += delta
	if _sem_olhar > 1.4 and absf(moto.velocidade) > 2.0:
		olhar_moto.x = lerpf(olhar_moto.x, 0.0, 1.0 - exp(-2.2 * delta))
	var v := clampf(absf(moto.velocidade) / 16.0, 0.0, 1.0)
	var suave := 1.0 - exp(-5.0 * delta)
	if moto.transicao >= 1.0:
		camera.position = MotoJogador.OLHO + moto.olho_no_grau()
	camera.rotation = Vector3(_pitch + moto.vista_no_grau() * cos(olhar_moto.x), olhar_moto.x, lerpf(camera.rotation.z, 0.0 if Acesso.calma else -moto.inclinacao * 0.3 * cos(olhar_moto.x), suave))
	camera.fov = lerpf(camera.fov, FOV + (0.0 if Acesso.calma else 9.0 * v * v), 1.0 - exp(-2.5 * delta))
	moto.mostrar_maos(not de_cima())


func _physics_process(delta: float) -> void:
	var dir2 := Vector2.ZERO
	if not bloqueado:
		dir2 = Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		if mover_toque.length() > 0.05:
			dir2 = mover_toque
	var dir := transform.basis * Vector3(dir2.x, 0.0, dir2.y)
	if de_cima() and moto == null:
		dir = loja.camera_jogo.direcao(dir2)
		if dir2.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, VIRAR * delta))
	var quero := Vector2(dir.x, dir.z) * VELOCIDADE * turbo * Casa.disposicao()
	# a conta é em cima do que ele quer, não da velocidade que sobrou da colisão: senão um freguês que encosta empurra longe
	_vou = _vou.lerp(quero, 1.0 - exp(-(ARRANQUE if quero.length() >= _vou.length() else FREADA) * delta))
	if _vou.distance_to(quero) < 0.05 or bloqueado or moto != null:
		_vou = quero
	velocity.x = _vou.x
	velocity.z = _vou.y
	if moto != null:
		moto.pilotar(self, dir2, delta)
		dir2 = Vector2.ZERO  # sem balanço de passos em cima da moto
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	if moto != null:
		moto.depois_de_andar(self, delta)
		_camera_na_moto(delta)
	if global_position.y < -6.0:  # rede de segurança: se um dia achar um buraco, volta pra calçada da loja
		global_position = Vector3(0, 0.1, 10.0)
		velocity = Vector3.ZERO
	# leve balanço da mão ao andar; um passo a cada meia volta do balanço
	var fase_antes := int(_balanco / PI)
	# anda de verdade? empurrando a parede não tem passo
	var anda := dir2.length() * clampf(Vector2(get_real_velocity().x, get_real_velocity().z).length() / (VELOCIDADE * 0.5), 0.0, 1.0)
	_balanco += delta * 9.0 * anda
	_passada = lerpf(_passada, anda, 1.0 - exp(-10.0 * delta))
	if int(_balanco / PI) != fase_antes and is_on_floor():
		Visuais.tocar("passos", -9.0)
	# de cima, a coisa vai pras mãos do corpo (a câmera dos olhos fica inclinada lá: desfaz, senão ela afunda no peito)
	var reto := Basis(Vector3.RIGHT, -camera.rotation.x)
	mao.position = MAO_OLHOS.lerp(reto * MAO_DE_CIMA, Perspectiva.k)
	mao.rotation.x = -camera.rotation.x * Perspectiva.k
	if not Acesso.calma:
		_peso_da_vista(delta, dir2)
	_atualizar_alvo()


## A vista de quem anda: sobe e desce um tiquinho a cada passo, deita de leve andando de lado, e a mão chega um instante depois
## do olhar. É pelo deslocamento da lente (h/v_offset): a mira e a posição da câmera não mudam.
func _peso_da_vista(delta: float, dir2: Vector2) -> void:
	var a_pe := moto == null and not de_cima()
	var k := _passada if a_pe else 0.0
	camera.v_offset = (absf(sin(_balanco)) - 0.5) * -0.028 * k
	camera.h_offset = sin(_balanco) * 0.012 * k
	if moto == null:
		camera.rotation.z = lerpf(camera.rotation.z, -dir2.x * 0.014 if a_pe else 0.0, 1.0 - exp(-7.0 * delta))
	var virou := Vector2(wrapf(rotation.y - _giro_antes, -PI, PI), 0.0) / maxf(delta, 0.001) if a_pe else Vector2.ZERO
	_giro_antes = rotation.y
	_atraso = _atraso.lerp(Vector2(clampf(virou.x * 0.012, -0.05, 0.05), -velocity.y * 0.004), 1.0 - exp(-9.0 * delta))
	mao.position += Vector3(_atraso.x + cos(_balanco) * 0.010 * k, -absf(sin(_balanco)) * 0.018 * _passada + _atraso.y, 0.0)
	mao.rotation.z = _atraso.x * 1.2 if a_pe else 0.0


func _atualizar_alvo() -> void:
	alvo_mover = null
	acao_mover = ""
	if segura("movel") and loja != null:
		loja.construcao.atualizar(self, get_physics_process_delta_time())
		alvo = null
		acao_atual = loja.construcao.acao_colocar()
		return
	if not bloqueado and mao_vazia() and loja != null and (_raio_mover.is_colliding() or (is_instance_valid(alvo) and alvo is GanchoFerramenta)):
		alvo_mover = _raio_mover.get_collider() as ObjetoLoja
		if alvo is GanchoFerramenta:
			alvo_mover = (alvo as GanchoFerramenta).suporte  # mirando a vassoura: F leva o canto da limpeza inteiro
		acao_mover = loja.construcao.acao_levantar(alvo_mover)
		if acao_mover == "":
			alvo_mover = null
	if moto != null:  # pilotando: a única ação é descer
		alvo = moto
		acao_atual = moto.acao(self)
		return
	var novo: Node = null
	if not bloqueado and de_cima():
		novo = loja.camera_jogo.alvo_perto()
	elif not bloqueado:
		if _raio.is_colliding():
			novo = _interagivel_de(_raio.get_collider())
		if novo == null and _esfera.is_colliding():
			for i in _esfera.get_collision_count():
				novo = _interagivel_de(_esfera.get_collider(i))
				if novo != null:
					break
	# com o lanche (ou a bandeja) na mão, mirando a mesa de quem espera sentado: põe na mesa
	if novo == null and not bloqueado and loja != null and (segura("lanche") or segura("bandeja")) \
			and _raio_mover.is_colliding() and Superficie.tem(_raio_mover.get_collider() as Node):
		novo = loja.cliente_esperando_na_mesa(_raio_mover.get_collider() as ObjetoLoja, int(segurando.get("numero", 0)))
	# olhos: nada útil na mira, mas um cliente chama do outro lado do balcão bem na frente
	if not bloqueado and not de_cima() and (novo == null or str(novo.acao(self)) == ""):
		var c := Atendimento.cliente_do_outro_lado(loja, self, 0.9)
		if c != null:
			novo = c
	if not bloqueado and loja != null and loja.recepcao != null:  # levando uma turma, a mesa é que está na mira
		novo = loja.recepcao.alvo(self, novo)
		if loja.recepcao.conduzindo != null:  # com gente atrás de você, não é hora de levantar móvel
			alvo_mover = null
			acao_mover = ""
	alvo = novo
	acao_atual = str(alvo.acao(self)) if alvo != null else ""
	if acao_atual == "" and not bloqueado and segura("aspirador"):  # sem nada na mira, o botão liga e desliga o motor
		alvo = Aspirador.do_jogador(self)
		acao_atual = (alvo as Aspirador).acao() if alvo != null else ""


func _interagivel_de(no: Object) -> Node:
	var atual := no as Node
	while atual != null:
		if atual.has_method("acao") and atual.has_method("interagir"):
			return atual
		atual = atual.get_parent()
	return null


func interagir() -> void:
	if bloqueado:
		return
	if segura("movel"):
		loja.construcao.colocar(self)
		return
	if alvo is Aspirador:
		(alvo as Aspirador).alternar()
		return
	if alvo == null or acao_atual == "" or acao_atual.begins_with("!"):
		if segura("taco"):
			usar_ferramenta()  # tacada no ar, só pela graça
		return
	alvo.interagir(self)


## Levanta o móvel na mira pra mudar de lugar.
func mover() -> void:
	if bloqueado or alvo_mover == null or acao_mover.begins_with("!"):
		return
	loja.construcao.levantar(alvo_mover, self)


## Abre a venda do móvel na mão (venda rápida ou negociar).
func vender() -> void:
	if bloqueado or not segura("movel") or loja == null:
		return
	var motivo: String = loja.construcao.motivo_nao_vender()
	if motivo != "":
		Eventos.avisar(Dados.t(motivo), "ruim")
		return
	var tela := TelaVenda.new()
	tela.loja = loja
	tela.construcao = loja.construcao
	tela.jogador = self
	loja.abrir_tela(tela)


func mao_vazia() -> bool:
	return segurando.is_empty()


## Anima a ferramenta na mão (varrer, borrifar, esfregar, rabiscar, tacada...). Devolve a duração.
func usar_ferramenta(acao := "") -> float:
	if ferramenta_mao == null or not is_instance_valid(ferramenta_mao):
		return 0.0
	return ferramenta_mao.usar(acao)


# --- Bandeja: três coisas por andar (Bandeja.maximo) -----------------------------------

func bandeja_com_espaco() -> bool:
	return segura("bandeja") and (segurando.get("itens", []) as Array).size() < Bandeja.maximo()


## Lanche que chega na mão (janela ou bancada): com a bandeja, vai pra cima dela.
func receber_lanche(lanche: Dictionary) -> void:
	if bandeja_com_espaco():
		if not segurando.has("itens"):
			segurando["itens"] = []
		Bandeja.por(segurando["itens"], lanche)
		_bandeja_mudou()
	else:
		segurar(lanche)


## O lanche do pedido `numero` em cima da bandeja (ou um sem número, feito na bancada).
## `tirar`: já tira da bandeja.
func lanche_da_bandeja(numero: int, tirar: bool) -> Dictionary:
	if not segura("bandeja"):
		return {}
	var itens: Array = segurando.get("itens", [])
	var achado := -1
	for i in itens.size():
		if str(itens[i].get("tipo", "lanche")) == "lanche" and int(itens[i].get("numero", 0)) == numero:
			achado = i
			break
	if achado < 0:
		for i in itens.size():
			if str(itens[i].get("tipo", "lanche")) == "lanche" and int(itens[i].get("numero", 0)) == 0:
				achado = i
				break
	if achado < 0:
		return {}
	var l: Dictionary = itens[achado]
	if tirar:
		itens.remove_at(achado)
		_bandeja_mudou()
	return l


func _bandeja_mudou() -> void:
	if ferramenta_mao != null and is_instance_valid(ferramenta_mao):
		ferramenta_mao.atualizar_itens(segurando.get("itens", []))
	Eventos.mao_mudou.emit()


func segura(tipo: String) -> bool:
	return str(segurando.get("tipo", "")) == tipo


func segurar(item: Dictionary) -> void:
	segurando = item
	_montar_visual_mao()
	Eventos.mao_mudou.emit()


# --- Pilha de caixas (só as caixas de estoque empilham na mão) ---------------------

const PILHA_CAIXAS := 3
const SOLTAVEIS := ["carne", "lanche", "fritas", "batata_palito", "bebida", "copo", "extra", "pizza", "asinhas", "pastel_cru", "caixa", "embalagem"]


## Todas as caixas na mão, a de cima primeiro.
func caixas() -> Array:
	if not segura("caixa"):
		return []
	return [str(segurando["ingrediente"])] + (segurando.get("pilha", []) as Array)


func pode_empilhar_caixa() -> bool:
	return segura("caixa") and caixas().size() < PILHA_CAIXAS


func empilhar_caixa(ing: String) -> void:
	var todas := caixas()
	todas.push_front(ing)
	_segurar_caixas(todas)


## A primeira caixa da pilha que dá pra usar aqui (a estação não está cheia e `aceita` deixa); "" se nenhuma.
func caixa_para(aceita := Callable()) -> String:
	for ing in caixas():
		if not Jogo.estacao_cheia(ing) and (not aceita.is_valid() or aceita.call(ing)):
			return ing
	return ""


## Usou uma caixa: sai da pilha (a próxima fica por cima). Sem caixa nenhuma, a mão fica vazia.
func usar_caixa(ing: String) -> void:
	var todas := caixas()
	todas.erase(ing)
	if todas.is_empty():
		esvaziar_mao()
	else:
		_segurar_caixas(todas)
		segurando["usada"] = true  # já repôs: o resto da pilha volta pro estoque (não pega mais)


## Tira a pilha de caixas da mão e devolve os ingredientes (de cima pra baixo).
func esvaziar_mao_caixas() -> Array:
	var todas := caixas()
	esvaziar_mao()
	return todas


func _segurar_caixas(todas: Array) -> void:
	var item := {"tipo": "caixa", "ingrediente": todas[0], "pilha": todas.slice(1)}
	if segurando.get("entrega", false):
		item["entrega"] = true  # veio do caminhão: o destino é a prateleira/geladeira
	segurar(item)


## Tira o item da mão sem efeito colateral (quem chamou já tratou o item).
func esvaziar_mao() -> Dictionary:
	var item := segurando
	segurando = {}
	_montar_visual_mao()
	Eventos.mao_mudou.emit()
	return item


## Botão "Soltar": comida, bebida e caixa vão pra onde o jogador mira (mesa, bancada) ou pro chão, e dá
## pra pegar de volta (ItemSolto). Ferramenta volta pro suporte; móvel cancela.
func soltar_item() -> void:
	if mao_vazia():
		return
	if loja != null and str(segurando.get("tipo", "")) in SOLTAVEIS:
		var pos := ItemSolto.ponto_de_soltar(self)
		var visuais := mao.get_children()
		var item := segurando
		segurando = {}
		ItemSolto.largar(loja, item, visuais, pos, rotation.y)
		_montar_visual_mao()
		Eventos.mao_mudou.emit()
		return
	if segura("lixo_praia") and loja is LojaQuiosque:  # volta pra areia, um por um
		for q in LixoAreia.na_mao(esvaziar_mao()):
			(loja as LojaQuiosque).areia.soltar(global_position - global_basis.z * 0.8, str(q))
		return
	if segura("dinheiro"):
		Eventos.avisar(Dados.t("aviso_leve_ao_caixa"))
		return
	if segura("bandeja") and loja != null:
		# a bandeja fica onde for largada (cheia ou vazia), pra ir juntando as coisas nela
		var pos_b := ItemSolto.ponto_de_soltar(self)
		var bandeja := segurando
		segurando = {}
		_montar_visual_mao()
		ItemSolto.largar(loja, bandeja, [Bandeja.visual(bandeja.get("itens", []))], pos_b, rotation.y)
		Eventos.mao_mudou.emit()
		return
	if segura("saco_lixo"):
		Eventos.avisar(Dados.t("aviso_saco_praia" if loja is LojaQuiosque else "aviso_saco_lixo"))
		return
	if segura("louca"):
		Eventos.avisar(Dados.t("aviso_louca_pia"))
		return
	var item := esvaziar_mao()
	match str(item.get("tipo", "")):
		"vassoura", "spray", "bloquinho", "bandeja", "taco", "esfregao", "aspirador":
			if loja != null and str(item["tipo"]) == "aspirador" and is_instance_valid(loja.suporte_vassoura):
				loja.suporte_vassoura.receber_po(int(item.get("po", 0)))
			if loja != null and not FerramentaEncostada.tentar(self, item):
				loja.ferramenta_devolvida(str(item["tipo"]))
		"movel":
			if loja != null:
				loja.construcao.cancelar()
		"mercadoria":
			Mercadoria.soltar(str(item.get("chave", "")))
			Eventos.avisar(Dados.t("vj_aviso_devolveu"))
		"caixa_mercadoria":
			loja.entregas.devolver(Entregas.PREFIXO_MERC + str(item.get("id", "")))


## Loja de prateleira: o produto do freguês, o carrinho de repor ou a caixa do fornecedor.
func _visual_varejo(t: String) -> Node3D:
	var v: Node3D
	match t:
		"mercadoria":
			var k := Mercadoria.abrir(str(segurando.get("chave", "")))
			if str(Mercadoria.tipo(k[0]).get("onde", "")) == "calcado":  # sai do estoque na caixa
				v = Node3D.new()
				var cx := MeshInstance3D.new()
				var cores := Mercadoria.cor(k[0], k[1])
				cx.mesh = ModeloMercadoria.malha_tipo("caixa_calcado", cores[0], cores[1])
				v.add_child(cx)
				var pe := ModeloMercadoria.criar(k[0], k[1])
				pe.position = Vector3(0, 0.13, 0)
				pe.rotation.y = 0.5
				v.add_child(pe)
			else:
				v = ModeloMercadoria.criar(k[0], k[1], bool(Mercadoria.tipo(k[0]).get("dobrado", false)))
			v.scale = Vector3.ONE * 0.8
			v.position = Vector3(-0.12, -0.12, 0)
		"reposicao":
			v = Node3D.new()
			var mi := MeshInstance3D.new()
			mi.mesh = ModeloMercadoria.malha_tipo("carrinho_reposicao", Negocio.atual().cor(), Color.WHITE)
			v.add_child(mi)
			v.position = Vector3(-0.1, -0.16, 0.0)
		_:
			v = Visuais.modelo("entrega", "caixa_m", "", Vector3(0.42, 0.42, 0.46), {"cor": Color("#C89B62")})
			v.scale *= 0.62
			v.position = Vector3(-0.08, -0.14, 0.02)
	return v


func _montar_visual_mao() -> void:
	for filho in mao.get_children():
		filho.queue_free()
	ferramenta_mao = null
	var t := str(segurando.get("tipo", ""))
	Perspectiva.marcar(mao, 1.2 if t in ["caixa", "louca", "pizza", "reposicao", "caixa_mercadoria"] or Ferramentas.eh_ferramenta(t) else 1.6)
	if Ferramentas.eh_ferramenta(t) or t == "saco_lixo":
		ferramenta_mao = MaoFerramenta.criar(t, segurando)
		mao.add_child(ferramenta_mao)
		if t == "aspirador":
			ferramenta_mao.add_child(Aspirador.criar(self, segurando, ferramenta_mao.ferramenta.get_child(0)))
		return
	match t:
		"embalagem":  # vazia, fechada: dá pra arremessar
			var vz := EmbalagemVisual.criar(str(segurando.get("id", "caixa_m")))
			vz.position = Vector3(-0.16, -0.05, -0.05)
			vz.rotation_degrees.x = 14.0
			mao.add_child(vz)
			vz.scale = Vector3.ONE * 0.4
			create_tween().tween_property(vz, "scale", Vector3.ONE * 0.86, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"lanche":
			if segurando.has("embalagem"):
				var eb := EmbalagemVisual.do_lanche(segurando)
				eb.position = Vector3(-0.18, -0.03, -0.1)
				eb.rotation_degrees.x = 12.0
				mao.add_child(eb)
				eb.scale = Vector3.ONE * 0.4
				create_tween().tween_property(eb, "scale", Vector3.ONE * 0.86, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			elif LancheVisual.eh_combo(segurando):
				# combo: tudo junto na bandeja, segurada com as duas mãos na frente
				var cb := LancheVisual.combo(segurando)
				cb.position = Vector3(0.0, -0.1, 0.02)
				mao.add_child(cb)
				cb.scale = Vector3.ONE * 0.6
				create_tween().tween_property(cb, "scale", Vector3.ONE * 1.25, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			elif PizzaVisual.eh_lanche_pizza(segurando):  # no suporte, com as duas mãos
				var pz := PizzaVisual.servida(segurando)
				pz.position = Vector3(-0.2, 0.0, -0.2)
				pz.rotation_degrees.x = 14.0
				mao.add_child(pz)
				pz.scale = Vector3.ONE * 0.45
				create_tween().tween_property(pz, "scale", Vector3.ONE * 0.86, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				var v := LancheVisual.criar_do(segurando)
				mao.add_child(v)
				# aparece na mão com um "pop"
				v.scale = Vector3.ONE * 0.3
				create_tween().tween_property(v, "scale", Vector3.ONE * 0.6, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"pizza":  # na pá, a caminho do forno (ou saindo dele)
			var suporte := FornoPizza.pa()
			suporte.add_child(PizzaVisual.criar(segurando))
			suporte.position = Vector3(-0.2, 0.05, -0.28)
			suporte.rotation_degrees = Vector3(16, 0, 0)
			mao.add_child(suporte)
			suporte.scale = Vector3.ONE * 0.5
			create_tween().tween_property(suporte, "scale", Vector3.ONE * 0.92, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"mercadoria", "reposicao", "caixa_mercadoria":
			mao.add_child(_visual_varejo(t))
		"extra":
			var ex := Extras.visual(str(segurando.get("item", "")))
			ex.position = Vector3(-0.1, -0.1, 0.0)
			mao.add_child(ex)
			ex.scale = Vector3.ONE * 0.4
			create_tween().tween_property(ex, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"bebida", "copo":
			var copo := MaquinaBebida.copo(str(segurando.get("sabor", "cola")), 1.0 if t == "bebida" else 0.0)
			copo.scale = Vector3.ONE * 0.7
			copo.position = Vector3(-0.12, -0.12, 0.0)
			mao.add_child(copo)
		"dinheiro":
			var notas := Visuais.modelo("loja", "dinheiro_balcao", Jogo.ramo, Vector3(0.24, 0.04, 0.12),
				{"cor": Color("#5FA35A")})
			notas.rotation_degrees = Vector3(25, 20, 0)
			notas.position = Vector3(-0.12, 0.0, 0.0)
			mao.add_child(notas)
		"batata_palito":
			var crus := Visuais.modelo("produto", "punhado_palitos", Jogo.ramo, Vector3(0.15, 0.05, 0.1),
				{"cor": Fritadeira.COR_CRUA})
			crus.position = Vector3(-0.12, -0.04, 0.0)
			mao.add_child(crus)
		"fritas":
			var porcao := Fritadeira.porcao_visual(str(segurando.get("ponto", "")))
			porcao.scale = Vector3.ONE * 0.7
			porcao.position = Vector3(-0.12, -0.06, 0.0)
			mao.add_child(porcao)
		"asinhas":  # porção que saiu da fritadeira, a caminho do balde na bancada
			var porcao := Pratos.porcao_asinhas(int(segurando.get("n", Pratos.ASINHAS_NO_BALDE)), str(segurando.get("ponto", "")))
			porcao.scale = Vector3.ONE * 0.8
			porcao.position = Vector3(-0.14, -0.06, 0.0)
			mao.add_child(porcao)
		"pastel_cru":  # fechado, a caminho da fritadeira
			var pastel := Pratos.modelo("pastel_cru")
			pastel.scale *= 0.8
			pastel.position = Vector3(-0.14, -0.06, 0.0)
			mao.add_child(pastel)
		"lixo_praia":
			var punhado := LixoAreia.visual_na_mao(LixoAreia.na_mao(segurando))
			punhado.position = Vector3(-0.12, -0.08, 0.0)
			mao.add_child(punhado)
			punhado.scale = Vector3.ONE * 0.5
			create_tween().tween_property(punhado, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"louca":
			var pilha := Pia.visual_na_mao(int(segurando.get("n", 1)), int(segurando.get("copos", 0)))
			pilha.position = Vector3(0, -0.06, 0)
			mao.add_child(pilha)
		"carne":
			var ing := str(segurando.get("ingrediente", "carne"))
			var carne := Visuais.carne(str(segurando.get("ponto", "")), Chapa.TAMANHO_CARNE * 1.2,
				Chapa.COR_CRUA, Chapa.COR_PRONTA, Chapa.COR_QUEIMADA) if ing == "carne" \
				else Proteina.visual(ing, str(segurando.get("ponto", "")))
			if ing != "carne":
				carne.scale = Vector3.ONE * 1.2
			carne.position = Vector3(-0.15, -0.02, 0.0)
			mao.add_child(carne)
		"caixa":
			# a pilha: a de cima é a que vai ser usada; as de baixo descem um pouco pra não tapar a vista
			var todas := caixas()
			for k in todas.size():
				var ing := str(todas[todas.size() - 1 - k])
				var y := -0.05 - (todas.size() - 1) * 0.12 + k * 0.23
				var caixa := Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.32, 0.22, 0.26),
					{"cor": Color("#B08A5A")})
				caixa.position = Vector3(-0.2, y, 0.0)
				caixa.rotation.y = 0.08 * (k % 2) - 0.04
				mao.add_child(caixa)
				var etiqueta := Visuais.modelo_ingrediente(ing, Vector3(0.12, 0.03, 0.12))
				etiqueta.position = Vector3(-0.2, y + 0.22, 0.0)
				mao.add_child(etiqueta)
