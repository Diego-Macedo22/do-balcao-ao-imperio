class_name CameraJogo
extends Node3D
## As câmeras da partida: "primeira" (os olhos do jogador, a de sempre), "inclinada" (3/4, acompanhando de cima)
## e "cima" (planta baixa). Troca no meio do jogo, sem parar nada: o botão da tela, C (alterna inclinada/de cima)
## e X (1ª pessoa); no controle, R3 e L3.
##
## Nas vistas de cima:
## - o corpo do jogador aparece, o que está na mão continua na frente dele e ele anda pra onde a tela aponta;
## - a mira vira "o que está perto e na frente dele" (`alvo_perto`), marcado com um anel no chão;
## - forro sai; parede entre a câmera e a loja e parede de dentro são cortadas a CORTE do chão (cortadas, não encolhidas: o que
##   sobra fica no tamanho de verdade). Na inclinada a porta fica inteira e só é cortada enquanto tapa o jogador. O que ficaria solto no ar
##   (viga, letreiro, quadro de parede cortada, luminária do teto) some;
## - o que está na parede (teia, mofo, interruptor) ganha um ícone flutuando, porque de cima quase não se vê.
## A câmera dos olhos (jogador.camera) nunca sai do lugar: quem mira por ela (montar móvel, soltar item) continua valendo.

signal mudou(modo: String)

const PRIMEIRA := "primeira"
const INCLINADA := "inclinada"
const CIMA := "cima"
const VISTAS := {
	# lente fechada e de longe: mesmo enquadramento de antes (45° a 9 e 11,5 m) com menos perspectiva. De perto, a cabeça e o alto
	# das paredes cresciam e escorregavam por cima do chão a cada passo
	INCLINADA: {"angulo": 50.0, "distancia": 12.6, "fov": 33.0},
	CIMA: {"angulo": 86.0, "distancia": 16.1, "fov": 33.0},
}
const TEMPO := 0.55  # s da passagem de uma vista pra outra
const SEGUIR := 9.0  # quão colada a câmera anda atrás do jogador
const PITCH_MIRA := -0.42  # pra onde os olhos apontam nas vistas de cima: tampo a 1,5 m, chão a 3 m
const CORTE := 1.2  # m: altura da parede cortada (acima do tampo da janela de entrega, abaixo do ombro do jogador)
const DESCE := 7.0  # m/s: a parede baixando ou subindo
const ESCALA_CORPO := 0.95  # o jogador é um tico menor que os outros (pedido do Diego)
const ALCANCE := 1.55  # m do jogador até a beirada do que dá pra usar

var loja: Loja
var jogador: Jogador
var modo := PRIMEIRA
var giro := 0.0  # pra onde é "cima" na tela
var cam: Camera3D

var _t := 1.0  # 0 a 1: andamento da passagem
var _de := Transform3D()
var _fov_de := 72.0
var _fov := 45.0
var _foco := Vector3.ZERO
var _corpo: Node3D
var _escala_corpo := 1.0
var _anel: MeshInstance3D
var _paredes := {}  # ObjetoLoja -> altura (m) em que deve ser cortada (CorteMalha.INTEIRA = de pé)
var _conferir := 0.0
var _mexendo := false  # alguma peça ainda está baixando ou subindo
var _adiantadas := {}  # modelos de porta com o corte pronto
var _pausada := false  # modo Obra ou outra câmera mandando
var _icones := {}  # Abandono -> Sprite3D
var _andando := false
var _na_moto := 0.0  # 0 a 1: câmera de andar a pé → câmera de estrada
var _giro_livre := 0.0  # na moto: o quanto o jogador virou a vista por conta própria (volta sozinho)
var _dist_moto := 6.0
var _tranco := 0.0
var _descendo := 0.0  # 1 a 0: o corpo saindo do banco
var _banco := Transform3D()


func montar(p_loja: Loja) -> void:
	loja = p_loja
	jogador = loja.jogador
	name = "CameraJogo"
	cam = Camera3D.new()
	cam.name = "CameraDeCima"
	cam.near = 0.3
	cam.far = 900.0
	add_child(cam)
	loja.add_child(self)
	# depois do jogador andar no mesmo quadro: sem isso a vista treme atrás dele
	process_priority = 10


func de_cima() -> bool:
	return modo != PRIMEIRA


## De cima e com a imagem na mão. Bancada e outras telas têm câmera própria: lá some o corpo e a parede volta.
func mandando() -> bool:
	return de_cima() and cam.current


## Passando de moto na rua, com a câmera baixa: a loja é um prédio como os outros, inteiro.
func na_estrada() -> bool:
	return modo == INCLINADA and _na_moto > 0.5 and not loja.retangulo_lote().grow(0.4).has_point(Vector2(jogador.global_position.x, jogador.global_position.z))


## A loja está aberta como maquete: sem forro e com paredes cortadas?
func maquete() -> bool:
	return mandando() and not _pausada and not na_estrada()


## O botão e a tecla C: entra na inclinada; de lá, alterna entre inclinada e de cima.
func alternar() -> void:
	trocar(CIMA if modo == INCLINADA else INCLINADA)


func trocar(novo: String, imediata := false) -> void:
	if novo == modo or _pausada or (novo != PRIMEIRA and not VISTAS.has(novo)):
		return
	var atual := cam if cam.current else jogador.camera
	_de = atual.global_transform
	_fov_de = atual.fov
	_t = 0.0
	if modo == PRIMEIRA:
		# a frente de quem estava olhando vira o "pra cima" da tela: ninguém perde o rumo
		giro = snappedf(jogador.rotation.y, PI / 2.0)
		if imediata and Jogo.ramo == "lanchonete":
			# De lado, a divisória da cozinha não cobre o avatar entre a chapa e o balcão.
			giro = deg_to_rad(103.0)  # evita o alinhamento que ocultava o piso no WebGL
		_foco = _ponto_do_foco()
		_montar_corpo()
		if _corpo != null:
			_por_chapeu()
	modo = novo
	cam.global_transform = _de
	cam.fov = _fov_de
	cam.current = true
	jogador.mirar_de_cima(de_cima())
	if _corpo != null:
		_corpo.visible = de_cima()
	loja.ceu.olho = _foco if de_cima() else Vector3.INF
	_conferir = 0.0
	if imediata and de_cima():
		_t = 1.0
		_fov = float(VISTAS[modo]["fov"])
		cam.fov = _fov
		cam.global_transform = _pose(modo)
	else:
		Visuais.tocar("camera_troca")
	mudou.emit(modo)


## Gira a vista de cima (arrastar o dedo, mouse, analógico direito).
func girar(rad: float) -> void:
	if jogador.moto != null:
		_giro_livre = clampf(_giro_livre + rad, -PI, PI)
		return
	giro = wrapf(giro + rad, -PI, PI)


## Direção no mundo pra onde o joystick/WASD aponta nesta vista.
func direcao(dir2: Vector2) -> Vector3:
	return Basis(Vector3.UP, giro) * Vector3(dir2.x, 0.0, dir2.y)


## Modo Obra abrindo: devolve paredes e forro, e deixa a câmera pra ele.
func pausar() -> void:
	_pausada = true
	_devolver_paredes()
	_limpar_icones()
	if _corpo != null:
		_corpo.visible = false
	if _anel != null:
		_anel.visible = false


func retomar() -> void:
	_pausada = false
	_conferir = 0.0
	_t = 1.0
	if _corpo != null:
		_corpo.visible = de_cima()
	(cam if de_cima() else jogador.camera).current = true


## O forro aparece? Só quem está de fato embaixo dele, ou andando em cima da laje.
func forro_visivel() -> bool:
	return not maquete() or jogador.global_position.y > Loja.ALTURA_ANDAR - 0.8


func _ponto_do_foco() -> Vector3:
	if jogador.moto != null:  # na moto o assunto é a rua: olha um pouco à frente
		return jogador.global_position + Vector3(0, lerpf(0.7, 1.05, _na_moto) + jogador.moto.alto_do_foco() * _na_moto, 0) - jogador.global_basis.z * _rapidez() * 1.6
	return jogador.global_position + Vector3(0, 0.7, 0)


func _pose(m: String) -> Transform3D:
	var v: Dictionary = VISTAS[m]
	var angulo := float(v["angulo"])
	var dist := float(v["distancia"])
	if _na_moto > 0.0:
		# estrada: a inclinada desce pra trás da moto (dá pra ver pra onde vai); a de cima só sobe um pouco
		var k := smoothstep(0.0, 1.0, _na_moto)
		if m == INCLINADA:
			angulo = lerpf(angulo, ESTRADA["angulo"], k)
			dist = lerpf(dist, _dist_moto, k)
		else:
			dist = lerpf(dist, dist * 1.45 + _rapidez() * 5.0, k)
	var b := Basis.from_euler(Vector3(-deg_to_rad(angulo), giro, 0))
	return Transform3D(b, _foco + b.z * dist)


## 0 parado, 1 na velocidade máxima.
func _rapidez() -> float:
	return 0.0 if jogador.moto == null else clampf(absf(jogador.moto.velocidade) / MotoJogador.vel_max(), 0.0, 1.0)


const ESTRADA := {"angulo": 19.0, "perto": 5.0, "longe": 7.2, "fov": 52.0, "fov_rapido": 64.0}


## Câmera de estrada: segue a frente da moto com atraso (a curva aparece, sem chicotear), afasta e abre com a
## velocidade, volta sozinha de onde o jogador olhou e não atravessa parede.
func _seguir_moto(delta: float) -> void:
	var m := jogador.moto
	_na_moto = move_toward(_na_moto, 1.0 if m != null else 0.0, delta / 0.7)
	_tranco = move_toward(_tranco, 0.0, delta * 3.0)
	if m == null:
		_giro_livre = 0.0
		return
	if jogador._sem_olhar > 1.6 and absf(m.velocidade) > 2.0:
		_giro_livre = lerpf(_giro_livre, 0.0, 1.0 - exp(-1.8 * delta))
	var firme := 1.6 if modo == CIMA else 3.4
	giro = lerp_angle(giro, jogador.rotation.y + _giro_livre, 1.0 - exp(-firme * delta))
	var quer := lerpf(ESTRADA["perto"], ESTRADA["longe"], smoothstep(0.0, 1.0, _rapidez())) * m.recuo_da_camera()
	if modo == INCLINADA:
		var b := Basis.from_euler(Vector3(-deg_to_rad(ESTRADA["angulo"]), giro, 0))
		var q := PhysicsRayQueryParameters3D.create(_foco, _foco + b.z * (quer + 0.4), 1)
		q.exclude = [jogador.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			quer = maxf(_foco.distance_to(hit["position"]) - 0.4, 1.6)
	# encurta na hora (senão a parede tapa), estica devagar
	_dist_moto = lerpf(_dist_moto, quer, 1.0 - exp(-(14.0 if quer < _dist_moto - 0.5 else 2.0) * delta))


## Batida: um soquinho na câmera, curto.
func tranco(forca: float) -> void:
	_tranco = maxf(_tranco, forca)


## Desceu da moto: o corpo sai do banco e pisa no chão do lado.
func desceu_da_moto(de: Transform3D) -> void:
	_banco = de
	_descendo = 1.0
	if _corpo != null:
		var p := PosePiloto.do_corpo(_corpo)
		if p != null:
			p.ligada = false
		var av := _corpo.find_child("Avental", true, false) as Node3D
		if av != null:
			av.visible = not Jogo.aparencia.get("avental_fora", false)
	giro = jogador.rotation.y if modo == INCLINADA else giro


func _process(delta: float) -> void:
	if _pausada or (modo == PRIMEIRA and _t >= 1.0):
		return
	_seguir_moto(delta)
	_foco = _foco.lerp(_ponto_do_foco(), 1.0 - exp(-(SEGUIR + 8.0 * _na_moto) * delta))
	if _foco.distance_to(_ponto_do_foco()) > 6.0:
		_foco = _ponto_do_foco()
	_t = minf(1.0, _t + delta / TEMPO)
	var s := smoothstep(0.0, 1.0, _t)
	if de_cima():
		loja.ceu.olho = _foco
		var alvo := _pose(modo)
		cam.global_transform = alvo if _t >= 1.0 else _de.interpolate_with(alvo, s)
		var fov := float(VISTAS[modo]["fov"])
		if modo == INCLINADA:
			fov = lerpf(fov, lerpf(ESTRADA["fov"], ESTRADA["fov"] if Acesso.calma else ESTRADA["fov_rapido"], _rapidez()), smoothstep(0.0, 1.0, _na_moto))
		_fov = lerpf(_fov, fov, 1.0 - exp(-4.0 * delta))
		cam.fov = lerpf(_fov_de, _fov, s)
		if _tranco > 0.0:
			var tt := Time.get_ticks_msec() * 0.001
			cam.h_offset = sin(tt * 61.0) * 0.05 * _tranco * _tranco
			cam.v_offset = cos(tt * 53.0) * 0.06 * _tranco * _tranco
		elif cam.h_offset != 0.0:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
	else:
		cam.global_transform = _de.interpolate_with(jogador.camera.global_transform, s)
		cam.fov = lerpf(_fov_de, jogador.camera.fov, s)
		if _t >= 1.0 and cam.current:
			jogador.camera.current = true
	_animar_corpo()
	_atualizar_paredes(delta)
	_atualizar_anel()


# --- Corpo do jogador --------------------------------------------------------------------

func _montar_corpo() -> void:
	if _corpo != null:
		return
	_corpo = Aparencia.boneco()
	_corpo.name = "Corpo"
	_escala_corpo = _corpo.scale.x * ESCALA_CORPO
	_proporcao_do_corpo()  # já nasce do tamanho certo, sem esperar o próximo quadro
	jogador.add_child(_corpo)
	var sombra := SombraContato.redonda(0.34)
	_corpo.add_child(sombra)


## Mudou a roupa no guarda-roupa: o corpo é montado de novo.
func trocar_de_roupa() -> void:
	if _corpo == null:
		return
	jogador.remove_child(_corpo)
	_corpo.queue_free()
	_corpo = null
	_montar_corpo()
	_por_chapeu()
	_corpo.visible = mandando()


## O do guarda-roupa. Sem escolher nenhum, o chapéu do uniforme só na cozinha, de avental e se ele não foi tirado.
func _por_chapeu() -> void:
	if Jogo.chapeu != "" or (Jogo.ramo == "lanchonete" and not Jogo.aparencia.get("avental_fora", false) and not Jogo.aparencia.get("sem_chapeu", false)):
		Acessorios.por_chapeu(_corpo, Jogo.chapeu, GuardaRoupa.tinta_da_peca(Jogo.aparencia, Jogo.chapeu))


## Proporcional às portas a pé; na moto, do tamanho que alcança o guidão.
func _proporcao_do_corpo() -> void:
	_corpo.scale = Vector3.ONE * _escala_corpo * lerpf(Perspectiva.GENTE, 1.0, smoothstep(0.0, 1.0, _na_moto))


func _animar_corpo() -> void:
	if _corpo == null:
		return
	_corpo.visible = mandando()
	if not _corpo.visible:
		return
	_proporcao_do_corpo()
	if jogador.moto != null:
		Visuais.animar(_corpo, "parado")
		jogador.moto.sentar_corpo(_corpo)  # a pose de pilotar é do PosePiloto
		return
	if _descendo > 0.0:
		_descendo = maxf(0.0, _descendo - get_process_delta_time() / 0.4)
		var k := smoothstep(0.0, 1.0, 1.0 - _descendo)
		var chao := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		var xf := (jogador.global_transform.affine_inverse() * _banco * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.45, -0.1))).interpolate_with(chao, k)
		xf.origin.y += sin(k * PI) * 0.15
		_corpo.transform = Transform3D(xf.basis.orthonormalized().scaled(Vector3.ONE * _corpo.scale.x), xf.origin)
	var anda := Vector2(jogador.velocity.x, jogador.velocity.z).length() > 0.3
	if anda or anda != _andando:
		Visuais.animar(_corpo, "andando" if anda else ("parado" if jogador.mao_vazia() else "segurando"))
	_andando = anda


# --- Paredes e forro fora da frente --------------------------------------------------------

## Em que altura cada peça é cortada. De cima, todas as paredes; inclinada, as de fora só quando tapam a vista.
func _altura_da_peca(o: ObjetoLoja) -> float:
	if not maquete():
		return CorteMalha.INTEIRA
	var na_casca := Paredes.casca_da(o) if o is PortaParede else ""
	if o is JanelaParede and na_casca == "":
		return CORTE
	if na_casca != "":  # porta ou janela numa parede original: acompanha a parede
		var fora_dela := o.global_position - Vector3(loja.retangulo_lote().get_center().x, 0, loja.retangulo_lote().get_center().y)
		fora_dela = Vector3(0, 0, signf(fora_dela.z)) if na_casca in ["parede_fundo", "parede_frente_esq", "parede_frente_dir"] else Vector3(signf(fora_dela.x), 0, 0)
		return CORTE if modo == CIMA or _entre_a_camera(fora_dela) else CorteMalha.INTEIRA
	if o is PortaParede:
		return CORTE if modo == CIMA or _na_frente_do_jogador(o) else CorteMalha.INTEIRA
	if o is Porta or o.id_peca in DA_FRENTE:
		return CORTE if modo == CIMA or _entre_a_camera(Vector3(0, 0, 1)) else CorteMalha.INTEIRA
	if o.id_peca in Loja.CASCA:
		var r := loja.retangulo_lote()
		var fora := Vector3(o.global_position.x - r.get_center().x, 0, o.global_position.z - r.get_center().y)
		# paredes de lado são compridas: a direção "pra fora" é a do lado mais fino
		fora = Vector3(signf(fora.x), 0, 0) if o.tamanho.x < o.tamanho.z else Vector3(0, 0, signf(fora.z))
		return CORTE if modo == CIMA or _entre_a_camera(fora) else CorteMalha.INTEIRA
	return CORTE


const DA_FRENTE := ["parede_frente_verga", "letreiro", "letreiro_esportes", "letreiro_tecnologia", "letreiro_geek", "letreiro_roupas", "letreiro_salao"]  # em cima da porta da rua


## A parede de fora que olha pra `fora` tapa a vista? Está do lado da câmera, ou o jogador saiu e está logo atrás dela.
func _entre_a_camera(fora: Vector3) -> bool:
	var lado := fora.dot(Basis(Vector3.UP, giro).z)
	if lado > 0.35:
		return true
	var r := loja.retangulo_lote()
	var p := Vector2(jogador.global_position.x, jogador.global_position.z)
	var passou := Vector2(fora.x, fora.z).dot(p - r.get_center()) - absf(Vector2(fora.x, fora.z).dot(r.size)) / 2.0
	return lado < -0.35 and passou > 0.0 and passou < 4.0


## A porta está entre a câmera e o jogador, perto o bastante pra tapar o corpo?
func _na_frente_do_jogador(o: ObjetoLoja) -> bool:
	var d := (o.global_position - jogador.global_position) * Basis(Vector3.UP, giro)
	return absf(o.global_position.y - jogador.global_position.y) < 1.0 and d.z > -0.15 and d.z < 2.3 and absf(d.x) < o.tamanho.x / 2.0 + 0.4


func _atualizar_paredes(delta: float) -> void:
	_conferir -= delta
	if _conferir <= 0.0:
		_conferir = 0.2
		var enfeites: Array[ObjetoLoja] = []
		for o in loja.pecas:
			if not is_instance_valid(o) or o.visual == null:
				continue
			if _tapa(o):
				_paredes[o] = _altura_da_peca(o)
			elif _pendurado(o):
				enfeites.append(o)
		for o in enfeites:
			_paredes[o] = _altura_do_pendurado(o)
		_adiantar_porta()
		_atualizar_icones()
	elif not _mexendo:
		return
	_mexendo = false
	for o in _paredes.keys():
		if not is_instance_valid(o) or o.visual == null:
			_paredes.erase(o)
			continue
		_cortar(o, _paredes[o], delta)
		if not de_cima() and _inteira(o):
			_paredes.erase(o)


## O corte de uma porta, o mais pesado, fica pronto antes de precisar: um modelo por vez, longe do quadro em que ela baixa.
func _adiantar_porta() -> void:
	if modo != INCLINADA:
		return
	for o in _paredes:
		if is_instance_valid(o) and o is PortaParede and not _adiantadas.has(o.id_peca):
			_adiantadas[o.id_peca] = true
			for no: Node3D in o.visual.get_children():
				CorteMalha.adiantar(no, CORTE)
			return


## Leva o corte da peça até `alvo`.
func _cortar(o: ObjetoLoja, alvo: float, delta: float) -> void:
	var v := o.visual
	if o is PortaParede and not o is JanelaParede:
		# em volta da porta a parede baixa com as vizinhas; a moldura e as folhas, só quando tapam o jogador
		var parede := (o as PortaParede).nos_da_parede()
		var cortada := maquete()
		(o as PortaParede).sem_verga = cortada
		for no: Node3D in v.get_children():
			_cortar_no(no, o.tamanho.y, (CORTE if cortada else CorteMalha.INTEIRA) if no == parede else alvo, delta)
		return
	if o is Porta:
		var p := o as Porta
		p.teto = alvo  # as lâminas, uma a uma: elas andam
		if p.trilhos != null:  # a placa do quiosque não tem trilhos
			_cortar_no(p.trilhos, Porta.ALTO, alvo, delta)
		return
	if not _tapa(o) or o.id_peca in DA_FRENTE:
		# solto no ar (viga, letreiro, quadro, luminária): some inteiro, não vira um pedaço boiando
		var solto := alvo != CorteMalha.INTEIRA and _base(o) > alvo - 0.4
		if solto != v.has_meta("camera_some"):
			for no: Node3D in o.get_children().filter(func(n): return n == v or n is GeometryInstance3D):  # o nome do letreiro também
				if solto:
					no.set_meta("camera_some", no.visible)
					no.visible = false
				elif no.has_meta("camera_some"):
					no.visible = no.get_meta("camera_some")
					no.remove_meta("camera_some")
		if solto:
			return
	_cortar_no(v, o.tamanho.y + (_base(o) if _pendurado(o) else 0.0), alvo, delta)


## A altura de agora fica no desenho: repintar troca o desenho e ele começa inteiro.
func _cortar_no(no: Node3D, alto: float, alvo: float, delta: float) -> void:
	var agora := float(no.get_meta("altura_corte", alto))
	var fim := minf(alvo, alto)
	if is_equal_approx(agora, fim):
		return
	_mexendo = true
	var y := fim if CorteMalha.pesada(no) else move_toward(agora, fim, DESCE * delta)
	if is_equal_approx(y, alto):
		CorteMalha.aplicar(no, CorteMalha.INTEIRA)
		no.remove_meta("altura_corte")
		return
	no.set_meta("altura_corte", y)
	CorteMalha.aplicar(no, y if is_equal_approx(y, fim) else snappedf(y, CorteMalha.PASSO))


func _inteira(o: ObjetoLoja) -> bool:
	return not o.visual.has_meta("altura_corte") and not o.visual.has_meta("camera_some") \
		and not (((o is PortaParede and not o is JanelaParede) or o is Porta) and o.visual.get_children().any(func(n): return n.has_meta("altura_corte")))


## Altura do pé do desenho, contada do chão da peça.
func _base(o: ObjetoLoja) -> float:
	if o.id_peca in DA_FRENTE:  # sempre no térreo (perto do teto, `chao_em` já responde o 2º andar)
		return o.global_position.y
	return float(Dados.peca(o.id_peca).get("elevar", 0.0)) + o.global_position.y - loja.chao_em(o.global_position)


## Enfeite preso na parede ou no teto: acompanha quem o segura.
static func _pendurado(o: ObjetoLoja) -> bool:
	var cat := Dados.peca(o.id_peca)
	return bool(cat.get("na_parede", false)) or float(cat.get("elevar", 0.0)) >= 1.2


func _altura_do_pendurado(o: ObjetoLoja) -> float:
	if not maquete():
		return CorteMalha.INTEIRA
	if not bool(Dados.peca(o.id_peca).get("na_parede", false)):
		return CORTE  # do teto, que não está ali
	var atras := o.global_position - o.global_basis.z.normalized() * (o.tamanho.z / 2.0 + 0.1)
	for p: ObjetoLoja in _paredes:
		if is_instance_valid(p) and _tapa(p) and not p.id_peca in DA_FRENTE and absf(p.global_position.y - loja.chao_em(o.global_position)) < 1.0:
			var l := p.to_local(atras)
			if absf(l.x) < p.tamanho.x / 2.0 + 0.1 and absf(l.z) < p.tamanho.z / 2.0 + 0.12:
				return _paredes[p]
	return CorteMalha.INTEIRA


static func _tapa(o: ObjetoLoja) -> bool:
	return ModoObra._eh_parede(o) or o.id_peca in DA_FRENTE or o is Porta


func _devolver_paredes() -> void:
	for o in _paredes:
		if is_instance_valid(o) and o.visual != null:
			_cortar(o, CorteMalha.INTEIRA, INF)
	_paredes.clear()


# --- Mira das vistas de cima ----------------------------------------------------------------

var _forma: CylinderShape3D


## O que o jogador usa se apertar a ação agora: perto dele, de preferência na frente e que sirva pro que tem na mão.
func alvo_perto() -> Node:
	if _forma == null:
		_forma = CylinderShape3D.new()
		_forma.radius = ALCANCE + 0.3
		_forma.height = 3.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forma
	var p := jogador.global_position
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.6, 0))
	q.collision_mask = 2
	q.collide_with_areas = true
	q.exclude = [jogador.get_rid()]
	# cliente chamando do outro lado do balcão, na frente: ganha do que está em cima do balcão
	var servir := Atendimento.cliente_do_outro_lado(loja, jogador)
	if servir != null:
		return servir
	var frente := -jogador.global_basis.z
	var espaco := get_world_3d().direct_space_state
	var melhor: Node = null
	var menor := INF
	for h in espaco.intersect_shape(q, 48):
		var corpo := h["collider"] as CollisionObject3D
		var no := jogador._interagivel_de(corpo)
		if no == null or not no is Node3D or jogador.is_ancestor_of(no):
			continue
		var perto := _beirada(corpo, p)
		var v := (perto - p) * Vector3(1, 0, 1)
		var d := v.length()
		if d > ALCANCE:
			continue
		var texto := str(no.acao(jogador))
		if texto == "":
			continue
		var meio := ((corpo.global_position - p) * Vector3(1, 0, 1)).normalized()
		var nota := d - 0.75 * frente.dot(v.normalized() if d > 0.05 else meio) - 0.25 * frente.dot(meio)
		if texto.begins_with("!"):
			# Durante a primeira aula, não esconder o aviso da chapa atrás de uma ação vizinha.
			var prof := loja.professor()
			if no != loja.chapa or prof == null or prof.id_passo() not in ["esperar", "esperar_2"]:
				nota += 1.0
		if no == jogador.alvo:
			nota -= 0.18  # não fica pulando entre dois vizinhos
		if no is Sujeira or no is Abandono:
			nota -= 0.3  # pequeno e perto de móvel grande: a sujeira ganha
		if nota < menor and not _parede_no_meio(espaco, p, perto, corpo):
			menor = nota
			melhor = no
	return melhor


## Ponto da caixa de colisão mais perto do jogador.
static func _beirada(corpo: CollisionObject3D, p: Vector3) -> Vector3:
	for f in corpo.get_children():
		var cs := f as CollisionShape3D
		if cs != null and cs.shape is BoxShape3D:
			var m := (cs.shape as BoxShape3D).size / 2.0
			var l := cs.global_transform.affine_inverse() * p
			return cs.global_transform * l.clamp(-m, m)
		if cs != null and cs.shape is CapsuleShape3D:  # gente: a beirada é o ombro, não o meio do corpo
			var ate := (p - cs.global_position) * Vector3(1, 0, 1)
			return cs.global_position + ate.limit_length((cs.shape as CapsuleShape3D).radius)
	return corpo.global_position


func _parede_no_meio(espaco: PhysicsDirectSpaceState3D, p: Vector3, ate: Vector3, corpo: CollisionObject3D) -> bool:
	var de := p + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(de, Vector3(ate.x, 1.0, ate.z), 1)
	q.exclude = [jogador.get_rid(), corpo.get_rid()]
	var hit := espaco.intersect_ray(q)
	var o := hit.get("collider") as ObjetoLoja
	# janela de entrega e porta abrem passagem; o resto das paredes separa
	return o != null and (o.id_peca == "parede" or o.id_peca in Loja.CASCA) \
		and (hit["position"] as Vector3).distance_to(q.to) > 0.12


## Anel mostarda no pé do que está escolhido (nas vistas de cima não existe a mira do meio da tela).
func _atualizar_anel() -> void:
	var a := jogador.alvo as Node3D
	var mostrar := mandando() and a != null and jogador.acao_atual != "" and not jogador.acao_atual.begins_with("!") \
		and jogador.moto == null
	if _anel == null:
		if not mostrar:
			return
		_anel = MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.84
		t.outer_radius = 1.0
		t.rings = 28
		t.ring_segments = 4
		_anel.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Tema.DESTAQUE
		m.no_depth_test = true
		m.render_priority = 5
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_anel.material_override = m
		_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_anel)
	_anel.visible = mostrar
	if not mostrar:
		return
	var raio := 0.4
	if a is ObjetoLoja:
		raio = clampf(minf((a as ObjetoLoja).tamanho.x, (a as ObjetoLoja).tamanho.z) * 0.55, 0.35, 0.8)
	elif a is Sujeira:
		raio = (a as Sujeira).tamanho * 0.6
	elif a is Cliente:
		raio = 0.5
	raio *= 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.006)
	_anel.global_position = Vector3(a.global_position.x, loja.chao_em(jogador.global_position) + 0.05, a.global_position.z)
	_anel.scale = Vector3(raio, 0.12, raio)


# --- Ícones do que está na parede --------------------------------------------------------

func _atualizar_icones() -> void:
	if not mandando() or loja.dia_zero == null or not is_instance_valid(loja.dia_zero):
		_limpar_icones()
		return
	for a in _icones.keys():
		if not is_instance_valid(a) or not _pendente(a):
			if is_instance_valid(_icones[a]):
				_icones[a].queue_free()
			_icones.erase(a)
	for a in loja.dia_zero.get_children():
		if a is Abandono and not _icones.has(a) and _pendente(a):
			var s := Sprite3D.new()
			s.texture = Visuais.icone({"teia": "vassoura", "mofo": "esfregao", "interruptor": "lampada"}.get(a.tipo, "alerta"))
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.no_depth_test = true
			s.shaded = false
			s.render_priority = 6
			s.pixel_size = 0.55 / maxf(1.0, float(s.texture.get_width())) if s.texture != null else 0.002
			add_child(s)
			s.global_position = a.global_position + a.global_basis.z * 0.25 + Vector3(0, 0.15, 0)
			_icones[a] = s


func _pendente(a: Abandono) -> bool:
	return a.collision_layer != 0 and not a.is_queued_for_deletion() and not (a.tipo == "interruptor" and loja.dia_zero.luz_acesa)


func _limpar_icones() -> void:
	for a in _icones:
		if is_instance_valid(_icones[a]):
			_icones[a].queue_free()
	_icones.clear()
