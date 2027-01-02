class_name CaminhaoJogador
extends MotoJogador
## O carro de carga na mão do jogador. É a mesma pilotagem da moto (mesmos controles, mapa, guia, velocímetro e câmera); muda o que é de
## quatro rodas: não deita nem empina, faz curva em volta do eixo de trás, é comprido, pesado pra frear, e o que tem dentro sente cada
## batida (`tranco`). Serve pra qualquer negócio: quem cria diz o modelo, o que está no baú e o que fazer na traseira.
## Números em data/volumes.json (direcao, carros).

signal tranco(forca: float, batida: bool)
signal largou  # saiu da cabine

const FOLGA := 0.10  # m a menos na colisão, pra não raspar em tudo

var corpo: CorpoCarga
var acao_bau: Callable  # (Jogador) -> String: o que dá pra fazer na traseira
var usar_bau: Callable  # (Jogador)
var pode_dirigir: Callable  # () -> String ("" = pode)
var ocupacao: Callable  # carga atual como fração do limite, consultada a cada saída
var _trecho := {}
var _modelo := "van_postal"
var _cores := [Color("#E4572E"), Color("#A83A1E")]
var _roda_volante: Node3D
var _altura := NAN
var _pitch := 0.0
var _rola := 0.0
var _balanca := Vector2.ZERO  # a carroceria joga pra frente e pro lado
var _forma_rodando: BoxShape3D
var _livre_t := 0.0


static func criar(p_loja: Node, modelo: String, c1 := Color("#E4572E"), c2 := Color("#A83A1E")) -> CaminhaoJogador:
	var c := CaminhaoJogador.new()
	c.loja = p_loja
	c._modelo = modelo
	c._cores = [c1, c2]
	return c


static func dirigir_cfg() -> Dictionary:
	return Volume.cfg()["direcao"]


func _cfg_carro() -> Dictionary:
	var cfg := dirigir_cfg().merged(corpo.ficha())
	var carga := clampf(float(ocupacao.call()), 0.0, 1.0) if ocupacao.is_valid() else 0.0
	cfg["aceleracao"] *= 1.0 - carga * 0.22
	cfg["freio"] *= 1.0 - carga * 0.18
	return cfg


func _ready() -> void:
	name = "CaminhaoJogador"
	collision_layer = 1 | 2
	collision_mask = 0
	corpo = CorpoCarga.criar(_modelo, _cores[0], _cores[1])
	_apoio = Node3D.new()
	add_child(_apoio)
	_visual = Node3D.new()
	_apoio.add_child(_visual)
	_visual.add_child(corpo)
	corpo.rotation.y = PI / 2.0  # o modelo anda pro +X; aqui a frente é -Z
	var t := corpo.medida()
	_forma = CollisionShape3D.new()
	_forma_rodando = BoxShape3D.new()
	_forma_rodando.size = Vector3(t.z - FOLGA, t.y - 0.45, t.x - FOLGA)
	_forma.shape = _forma_rodando
	_forma.position.y = t.y / 2.0 + 0.2
	add_child(_forma)
	# o volante: inclinado pra quem dirige, com as mãos presas nele
	_roda_volante = corpo.volante
	var onde := CorpoCarga.pra_frente(_roda_volante.position)
	corpo.remove_child(_roda_volante)
	var pivo := Node3D.new()
	pivo.position = onde
	pivo.scale = Vector3.ONE * Volume.ESCALA_CARRO
	pivo.rotation.x = 0.85
	_visual.add_child(pivo)
	_direcao = Node3D.new()
	pivo.add_child(_direcao)
	_direcao.add_child(_roda_volante)
	_roda_volante.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	for lado in {"esquerdo": -1.0, "direito": 1.0}:
		var p := Node3D.new()
		p.position = Vector3(-0.17 if lado == "esquerdo" else 0.17, 0.01, 0.0)
		p.rotation.x = -0.85
		_direcao.add_child(p)
		_punhos[lado] = p
	_maos = MaosGuidao.criar({"esquerdo": Vector3(-0.17, 0, 0), "direito": Vector3(0.17, 0, 0)})
	_maos.rotation.x = -0.55
	_direcao.add_child(_maos)
	_maos.visible = false
	_criar_freio()
	estado = Estado.ESTACIONADA


func banco() -> Vector3:
	return CorpoCarga.pra_frente(Volume.v3(corpo.ficha()["banco"]))


func olho() -> Vector3:
	return CorpoCarga.pra_frente(Volume.v3(corpo.ficha()["olho"]))


func comprimento() -> float:
	return corpo.medida().x


# --- Entrar e sair --------------------------------------------------------------------------------

func _na_traseira(j: Jogador) -> bool:
	return to_local(j.global_position).z > comprimento() * 0.5 - 0.35


func acao(j: Jogador) -> String:
	if piloto == j:
		return Dados.t("vol_acao_sair_cabine") if absf(velocidade) < 2.0 else ""
	if _na_traseira(j):
		return str(acao_bau.call(j)) if acao_bau.is_valid() else ""
	if not j.mao_vazia():
		return "!" + Dados.t("aviso_moto_mao")
	var nao := str(pode_dirigir.call()) if pode_dirigir.is_valid() else ""
	return Dados.t("vol_acao_dirigir") if nao == "" else "!" + nao


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	if piloto == j:
		descer()
	elif _na_traseira(j):
		if usar_bau.is_valid():
			usar_bau.call(j)
	else:
		subir(j)


func _exit_tree() -> void:
	if is_instance_valid(loja) and loja.van_correio == self:
		loja.van_correio = null


func subir(j: Jogador) -> void:
	_maos.atualizar_roupa()
	_trecho = _cfg_carro()  # a carga só muda fora da cabine
	piloto = j
	j.moto = self
	estado = Estado.PILOTADA
	collision_layer = 0
	corpo.abrir(0.0)
	loja.van_correio = null
	var olho_antes := j.camera.global_position
	var giro_antes := j.rotation.y
	_de_onde = j.global_transform
	_altura = global_position.y + _apoio.position.y if is_nan(_altura) else _altura
	j.global_position = Vector3(global_position.x, maxf(j.global_position.y, _altura + 0.02), global_position.z)
	j.rotation.y = rotation.y
	get_parent().remove_child(self)
	j.add_child(self)
	transform = Transform3D.IDENTITY
	_forma.disabled = true
	_corpo_no_piloto = CollisionShape3D.new()
	_corpo_no_piloto.shape = _forma_rodando
	_corpo_no_piloto.position = _forma.position + Vector3(0, 0.12, 0)
	j.add_child(_corpo_no_piloto)
	_parar()
	transicao = 0.0
	j.camera.position = j.to_local(olho_antes)
	j.olhar_moto = Vector2(wrapf(giro_antes - j.rotation.y, -PI, PI), 0.0)
	var tw := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "transicao", 1.0, TEMPO_SUBIR)
	tw.tween_property(j.camera, "position", olho(), TEMPO_SUBIR)
	tw.tween_property(j, "olhar_moto", Vector2.ZERO, TEMPO_SUBIR)
	for id in ["moto_lenta", "moto_motor", "moto_vento"]:
		if not _sons.has(id):
			_sons[id] = Som.criar_laco(id, "Caminhao_" + id)
			add_child(_sons[id])
	Visuais.tocar("moto_ligar", -4.0, 0.7)


func _parar() -> void:
	velocidade = 0.0
	_giro = 0.0
	_gas = 0.0
	_parada_re = 0.0
	_v_antes = 0.0
	freando = false
	guidao = 0.0


func descer() -> void:
	if piloto == null:
		return
	var j := piloto
	var xf := global_transform
	var assento := j.global_transform * Transform3D(Basis(), banco() * Vector3(1, 0, 1))
	j.remove_child(self)
	loja.add_child(self)
	piloto = null
	j.moto = null
	if is_instance_valid(_corpo_no_piloto):
		_corpo_no_piloto.free()
	global_transform = Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), xf.origin)
	_forma.disabled = false
	collision_layer = 1 | 2
	estado = Estado.ESTACIONADA
	j.rotation.y += j.olhar_moto.x
	j.olhar_moto = Vector2.ZERO
	j.camera.rotation = Vector3(j.camera.rotation.x, 0, 0)
	j.camera.fov = Jogador.FOV
	var olho_antes := j.camera.global_position
	loja.van_correio = self
	_parar()
	_maos.visible = false
	transicao = 1.0
	corpo.estercar(0.0)
	for s in _sons.values():
		(s as Node).queue_free()
	_sons.clear()
	j.velocity = Vector3.ZERO
	j.global_position = _onde_descer(j, global_transform)
	j.camera.position = j.to_local(olho_antes)
	j.create_tween().tween_property(j.camera, "position", Jogador.OLHO, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if loja != null and loja.get("camera_jogo") != null:
		loja.camera_jogo.desceu_da_moto(assento)
	Visuais.tocar("porta_carro", -8.0, 0.9)
	largou.emit()


## Do lado da porta do motorista; se ali tem parede ou poste, do outro lado, na frente ou atrás.
func _onde_descer(j: Jogador, xf: Transform3D) -> Vector3:
	var t := corpo.medida()
	var lado := t.z / 2.0 + 0.55
	var z := banco().z
	var forma := CapsuleShape3D.new()
	forma.radius = 0.28
	forma.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [j.get_rid(), get_rid()]
	var espaco := get_world_3d().direct_space_state
	for l: Vector3 in [Vector3(-lado, 0, z), Vector3(lado, 0, z), Vector3(-lado, 0, 0.8), Vector3(lado, 0, 0.8), Vector3(0, 0, t.x / 2.0 + 0.7), Vector3(0, 0, -t.x / 2.0 - 0.7)]:
		var p := xf * l
		var y := Chao.altura(espaco, p, xf.origin.y + 0.8, xf.origin.y - 1.0, _fora())
		if is_nan(y):
			continue
		p.y = y
		q.transform = Transform3D(Basis(), p + Vector3(0, 0.85, 0))
		if espaco.intersect_shape(q, 1).is_empty():
			return p + Vector3(0, 0.04, 0)
	return xf * Vector3(-lado, 0.1, z)


func estacionar() -> void:
	if piloto != null:
		descer()


func parada_no_chao() -> bool:
	return piloto == null


func _physics_process(_delta: float) -> void:
	pass  # parado é parado: quatro rodas no chão


# --- Dirigir --------------------------------------------------------------------------------------

func pilotar(j: Jogador, entrada: Vector2, delta: float) -> void:
	var c := _trecho
	if transicao < 1.0 or j.bloqueado:
		entrada = Vector2.ZERO
	var v_max := float(c["velocidade_max"])
	var freio := 0.0 if j.bloqueado or transicao < 1.0 else Input.get_action_strength(FREIO)
	_no_ar = 0.0 if j.is_on_floor() else _no_ar + delta
	_acelerar(-freio if freio > 0.0 and absf(velocidade) > 0.05 else (0.0 if freio > 0.0 else -entrada.y), v_max, c, delta)
	_virar(entrada.x, v_max, c, delta)
	var vira := -_giro * delta
	if absf(vira) > 0.00001 and not _cabe_virar(j, vira):
		_giro = 0.0
		vira = 0.0
		velocidade = move_toward(velocidade, signf(velocidade) * minf(absf(velocidade), 1.2), 14.0 * delta)
	j.rotate_y(vira)
	var frente := -j.global_basis.z
	if loja != null and _entraria_na_loja(j, frente * signf(velocidade)):
		velocidade = 0.0
	# o meio do carro anda um pouco de lado na curva: quem só vai reto é o eixo de trás
	var v := frente * velocidade + j.global_basis.x * _giro * -float(c["eixos"][0]) * (1.0 if velocidade != 0.0 else 0.0)
	j.velocity.x = v.x
	j.velocity.z = v.z


## Com as quinas: nenhuma ponta do carro passa da porta da loja.
func _entraria_na_loja(j: Jogador, vai: Vector3) -> bool:
	if vai == Vector3.ZERO:
		return false
	var r: Rect2 = loja.retangulo_lote().grow(0.25)
	var meio := Vector3(r.get_center().x, 0, r.get_center().y)
	var t := corpo.medida()
	for z: float in [-t.x / 2.0, t.x / 2.0]:
		for x: float in [-t.z / 2.0, t.z / 2.0]:
			var q := j.to_global(Vector3(x, 0, z)) + vai * 0.3
			if r.has_point(Vector2(q.x, q.z)) and vai.dot(meio - q) > 0.0:
				return true
	return false


func _cabe_virar(j: Jogador, vira: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forma_rodando
	q.transform = Transform3D(j.global_basis * Basis(Vector3.UP, vira), j.to_global(_corpo_no_piloto.position))
	q.collision_mask = 1
	q.exclude = [j.get_rid(), get_rid()]
	var agora := PhysicsShapeQueryParameters3D.new()
	agora.shape = _forma_rodando
	agora.transform = Transform3D(j.global_basis, j.to_global(_corpo_no_piloto.position))
	agora.collision_mask = 1
	agora.exclude = q.exclude
	var espaco := j.get_world_3d().direct_space_state
	return espaco.intersect_shape(q, 1).is_empty() or not espaco.intersect_shape(agora, 1).is_empty()


func _virar(lado: float, v_max: float, c: Dictionary, delta: float) -> void:
	var v := absf(velocidade)
	var entre := float(c["eixos"][1]) - float(c["eixos"][0])
	var quer := lado * absf(lado) ** 0.3 * deg_to_rad(float(c["guidao_max"]))
	quer = clampf(quer, -atan(float(c["aderencia"]) * entre / maxf(v * v, 0.1)), atan(float(c["aderencia"]) * entre / maxf(v * v, 0.1)))  # correndo, vira menos
	guidao = lerpf(guidao, quer, 1.0 - exp(-delta / lerpf(0.12, float(c["inercia_curva"]), clampf(v / v_max, 0.0, 1.0))))
	_giro = velocidade * tan(guidao) / entre
	inclinacao = 0.0


func depois_de_andar(j: Jogador, delta: float) -> void:
	var frente := -j.global_basis.z
	var andou := (j.get_real_velocity() * Vector3(1, 0, 1)).dot(frente)
	var perdeu := absf(velocidade) - absf(andou)
	_livre_t += delta
	if perdeu > 0.4 and transicao >= 1.0:
		if perdeu > 1.6 and _livre_t > 0.35:
			_livre_t = 0.0
			tranco.emit(clampf(perdeu / 5.0, 0.3, 2.4), true)
			Visuais.tocar_em("caixa_batendo", j.global_position, -2.0, 0.6)
			_tremer(clampf(perdeu / 9.0, 0.25, 1.0))
		velocidade = move_toward(velocidade, andou, 60.0 * delta)
	# freada e curva no limite também sacodem, só que aos poucos
	var acel := (velocidade - _v_antes) / maxf(delta, 0.001)
	_v_antes = velocidade
	_acel = lerpf(_acel, clampf(acel, -14.0, 14.0), 1.0 - exp(-10.0 * delta))
	var lateral := velocidade * _giro
	var mole := maxf(-_acel * signf(velocidade) - 6.0, 0.0) * 0.16 + maxf(absf(lateral) - 3.7, 0.0) * 0.22
	if mole > 0.0:
		tranco.emit(mole * delta * (1.0 - Jogo.efeito("amortecimento", 0.0)), false)
	corpo.rodar(andou * delta)
	corpo.estercar(guidao)
	_direcao.rotation.y = -guidao * 2.2
	_balanca = _balanca.lerp(Vector2(clampf(_acel * 0.004, -0.035, 0.035), clampf(lateral * 0.010, -0.05, 0.05)), 1.0 - exp(-6.0 * delta))
	_seguir_chao(j, delta)
	_tremor = fposmod(_tremor + delta * (60.0 + 4.0 * absf(velocidade)), TAU)
	_visual.position.y = 0.0 if Acesso.calma else sin(_tremor) * 0.0016
	_visual.rotation = Vector3(_balanca.x, 0, _balanca.y)
	_barulho(delta)


## As quatro rodas no chão de verdade: altura, rampa e meio-fio.
func _seguir_chao(j: Jogador, delta: float) -> void:
	var espaco := j.get_world_3d().direct_space_state
	var fora := _fora()
	fora.append(j.get_rid())
	var e: Array = corpo.ficha()["eixos"]
	var w := corpo.medida().z / 2.0 - 0.1
	var y := []
	for x: float in [float(e[0]), float(e[1])]:
		for s in [-1.0, 1.0]:
			var q := j.to_global(Vector3(s * w, 0, -x))
			var h := Chao.altura(espaco, q, j.global_position.y + 0.5, j.global_position.y - 0.7, fora)
			y.append(j.global_position.y if is_nan(h) else h)
	var meio: float = (y[0] + y[1] + y[2] + y[3]) / 4.0
	var antes := _altura
	var k := 1.0 - exp(-14.0 * delta)
	_altura = meio if is_nan(_altura) or absf(_altura - meio) > 0.8 else lerpf(_altura, meio, k)
	if not is_nan(antes) and absf(velocidade) > 4.5 and absf(meio - antes) > 0.05 and _livre_t > 0.5:  # subiu no meio-fio correndo
		_livre_t = 0.0
		tranco.emit(0.035 * absf(velocidade), true)
		_tremer(0.25)
	_pitch = lerpf(_pitch, atan2((y[2] + y[3] - y[0] - y[1]) / 2.0, float(e[1]) - float(e[0])), k)
	_rola = lerpf(_rola, atan2((y[1] + y[3] - y[0] - y[2]) / 2.0, w * 2.0), k)
	_apoio.position.y = _altura - j.global_position.y
	_apoio.rotation = Vector3(_pitch, 0, _rola)


## Posto na rua sem ninguém dentro (a vaga): assenta onde está.
func assentar() -> void:
	var espaco := get_world_3d().direct_space_state
	var y := Chao.altura(espaco, global_position, global_position.y + 0.6, global_position.y - 0.8, _fora())
	if not is_nan(y):
		global_position.y = y
	_altura = global_position.y


# --- Câmera e corpo -------------------------------------------------------------------------------

func recuo_da_camera() -> float:
	return 0.95 + 0.14 * comprimento()


func alto_do_foco() -> float:
	return 0.75


func apoia_o_pe() -> bool:
	return false


func olho_no_grau() -> Vector3:
	return olho() - OLHO


func vista_no_grau() -> float:
	return 0.0


func mostrar_maos(sim: bool) -> void:
	_maos.visible = sim and transicao >= 0.7
	if _maos.visible:
		_maos.apontar(piloto.camera, piloto)


func punho(lado: String) -> Vector3:
	return (_punhos[lado] as Node3D).global_position


func sentar_corpo(p_corpo: Node3D) -> void:
	var escala := p_corpo.scale.x
	var pose := PosePiloto.do_corpo(p_corpo)
	if pose == null:
		return
	pose.moto = self
	pose.ligada = true
	var no_banco := Transform3D(Basis(Vector3.UP, PI), banco() + Vector3(0, _apoio.position.y - PosePiloto.QUADRIL * escala, 0))
	var chao := piloto.global_transform.affine_inverse() * _de_onde * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var xf := chao.interpolate_with(no_banco, smoothstep(0.0, 1.0, transicao))
	p_corpo.transform = Transform3D(xf.basis.orthonormalized().scaled(Vector3.ONE * escala), xf.origin)
