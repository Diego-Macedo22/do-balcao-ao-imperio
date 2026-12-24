class_name MotoJogador
extends StaticBody3D
## A moto do jogador (pedido do Diego: andar a pé pela cidade é um porre). Fica parada na calçada;
## "Subir na moto" e o jogador pilota: frente/trás acelera e freia, os lados viram o guidão. Olhar não vira a moto.
## Não entra na loja: na porta ela para. "Descer da moto" deixa ela onde estiver.
## Números em data/config.json → "moto".
##
## Cada coisa no seu nó: a direção da moto é o giro do corpo do jogador; `_inclina` deita na curva; `_direcao` é o
## guidão com a roda da frente; cada roda gira no próprio pivô; a câmera (olhos ou CameraJogo) só acompanha.

const PARADA := Vector3(-5.6, 0, 11.7)  # calçada, do outro lado da porta (a do entregador fica à direita)
const RAIO_RODA := 0.2
const ENTRE_EIXOS := 0.98
const G := 9.8
const NA_FRENTE := Vector3(0, 0, -0.35)  # da moto pro corpo do jogador: o banco fica embaixo dos olhos
const OLHO := Vector3(0, 1.42, 0.02)  # olhos de quem está sentado: vê a rua por cima do guidão
const BANCO := Vector3(0, 0.66, 0.17)  # onde o quadril apoia, no espaço da moto
const EIXO_GUIDAO := Vector3(0, 0, -0.42)
const GUIDAO := ["guidao", "manopla_", "farol", "roda_frente", "paralama_frente"]  # o que vira junto
const TEMPO_SUBIR := 0.5

var loja: Node = null
var piloto: Jogador = null
var velocidade := 0.0  # m/s pra frente (negativo = ré); depois da batida é a de verdade
var inclinacao := 0.0  # rad, positivo = pra direita
var guidao := 0.0  # rad, positivo = pra direita
var freando := false
var transicao := 1.0  # 0 a 1: subindo na moto
var _giro := 0.0  # rad/s, positivo = virando pra direita
var _vel_inclina := 0.0
var _gas := 0.0
var _parada_re := 0.0  # s segurando pra trás depois de parar: aí engata a ré
var _visual: Node3D
var _inclina: Node3D
var _direcao: Node3D
var _rodas: Array = []
var _punhos := {}  # "esquerdo"/"direito" -> Node3D no guidão
var _maos: Node3D  # as mãos no guidão, só nos olhos
var _forma: CollisionShape3D
var _corpo_no_piloto: CollisionShape3D  # o comprimento da moto na colisão enquanto anda
var _sons := {}
var _de_onde := Transform3D()


static func cfg() -> Dictionary:
	return Dados.cfg("moto", {})


func _ready() -> void:
	name = "MotoJogador"
	collision_layer = 2  # mira; não trava ninguém
	collision_mask = 0
	_forma = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.7, 1.1, 1.5)
	_forma.shape = b
	_forma.position.y = 0.55
	add_child(_forma)
	_inclina = Node3D.new()  # o ponto de apoio é o chão: deita em cima do pneu
	_inclina.name = "Inclina"
	add_child(_inclina)
	var c := "res://assets/modelos/veiculos/moto.glb"
	_visual = (load(c) as PackedScene).instantiate() if ResourceLoader.exists(c) \
		else Visuais.placeholder(Vector3(0.63, 1.06, 1.48), {"cor": Color("#E4572E")})
	_inclina.add_child(_visual)
	_direcao = Node3D.new()
	_direcao.name = "Guidao"
	_direcao.position = EIXO_GUIDAO
	_visual.add_child(_direcao)
	_montar_partes()
	for lado in {"esquerdo": -1.0, "direito": 1.0}:
		var p := Node3D.new()
		p.name = "Punho_" + lado
		p.position = Vector3(0.245 * (-1.0 if lado == "esquerdo" else 1.0), 1.02, -0.345) - EIXO_GUIDAO
		_direcao.add_child(p)
		_punhos[lado] = p
	_montar_maos()
	estacionar()


## 45 pecinhas viram 4 malhas: o corpo, o guidão e as duas rodas, que giram cada uma no seu eixo.
func _montar_partes() -> void:
	for lado in ["roda_frente", "roda_tras"]:
		var partes := _visual.find_children(lado + "*", "MeshInstance3D", true, false)
		if partes.is_empty():
			continue
		var roda := montar_roda(_visual, partes)
		if lado == "roda_frente":
			var onde := roda.position
			_visual.remove_child(roda)
			_direcao.add_child(roda)
			roda.position = onde - EIXO_GUIDAO
		_rodas.append(roda)
	var todas := _visual.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.name != "Roda")
	var frente := todas.filter(func(m): return GUIDAO.any(func(g): return str(m.name).begins_with(g)))
	var resto := todas.filter(func(m): return not m in frente)
	if resto.size() > 1:
		Visuais.juntar(_visual, resto, "Corpo")
	if not frente.is_empty():
		var junto := Visuais.juntar(_visual, frente, "Frente")
		_visual.remove_child(junto)
		_direcao.add_child(junto)
		junto.position = -EIXO_GUIDAO


## Um pivô no eixo da roda, sem giro nenhum (o X dele é o eixo da roda), com a malha dela dentro. O pneu do modelo
## vem deitado de lado: girar a malha no X dela fazia a roda rodopiar como moeda.
static func montar_roda(raiz: Node3D, partes: Array) -> Node3D:
	var roda := Node3D.new()
	roda.name = "EixoRoda"
	raiz.add_child(roda)
	roda.position = Visuais._transform_ate(partes[0], raiz).origin
	for p: MeshInstance3D in partes:
		p.owner = null
		var xf := Visuais._transform_ate(p, raiz)
		p.get_parent().remove_child(p)
		roda.add_child(p)
		p.transform = Transform3D(Basis(), -roda.position) * xf
	Visuais.juntar(roda, partes, "Roda")
	return roda


## Rodou `metros` pra frente (-Z): sem patinar.
static func girar_roda(roda: Node3D, metros: float) -> void:
	roda.rotation.x = wrapf(roda.rotation.x - metros / RAIO_RODA, -PI, PI)


## Nos olhos o corpo não aparece (nada de barriga na frente da câmera): só as mãos fechadas no guidão.
func _montar_maos() -> void:
	_maos = Node3D.new()
	_direcao.add_child(_maos)
	var pele := Visuais.material(Color("#E2A27C"))
	var manga := Visuais.material(Color("#F4C95D"))
	for lado in _punhos:
		var s := -1.0 if lado == "esquerdo" else 1.0
		var punho := MeshInstance3D.new()
		var m := CapsuleMesh.new()
		m.radius = 0.052
		m.height = 0.15
		punho.mesh = m
		punho.material_override = pele
		punho.rotation.z = PI / 2.0
		punho.position = _punhos[lado].position + Vector3(0, 0.012, 0.004)
		_maos.add_child(punho)
		var braco := MeshInstance3D.new()
		var t := CylinderMesh.new()
		t.top_radius = 0.046
		t.bottom_radius = 0.07
		t.height = 0.34
		braco.mesh = t
		braco.material_override = manga
		_maos.add_child(braco)
		var de: Vector3 = punho.position + Vector3(s * 0.005, 0.0, 0.04)
		var ate := de + Vector3(s * 0.07, -0.06, 0.33)
		braco.position = (de + ate) / 2.0
		braco.quaternion = Quaternion(Vector3.UP, (de - ate).normalized())
	_maos.visible = false


## Volta pra vaga (começo do dia).
func estacionar() -> void:
	if piloto != null:
		descer()
	position = PARADA
	rotation = Vector3(0, -PI / 2.0, 0)
	_zerar()


func _zerar() -> void:
	velocidade = 0.0
	_giro = 0.0
	_gas = 0.0
	_vel_inclina = 0.0
	_parada_re = 0.0
	freando = false


func acao(j: Jogador) -> String:
	if piloto == j:
		return Dados.t("acao_descer_moto") if absf(velocidade) < 3.0 else ""  # andando não desce (e a tela fica limpa)
	if not j.mao_vazia():
		return "!" + Dados.t("aviso_moto_mao")
	return Dados.t("acao_subir_moto")


func interagir(j: Jogador) -> void:
	if piloto == j:
		descer()
	elif j.mao_vazia():
		subir(j)


func subir(j: Jogador) -> void:
	piloto = j
	j.moto = self
	collision_layer = 0
	var olho_antes := j.camera.global_position
	var giro_antes := j.rotation.y
	_de_onde = j.global_transform
	var na_moto := global_transform * Transform3D(Basis(), -NA_FRENTE)
	j.global_position = Vector3(na_moto.origin.x, j.global_position.y, na_moto.origin.z)
	j.rotation.y = rotation.y
	# a moto vai junto, embaixo da câmera: dá pra ver o guidão
	get_parent().remove_child(self)
	j.add_child(self)
	transform = Transform3D(Basis.IDENTITY, NA_FRENTE)
	_corpo_no_piloto = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.4
	_corpo_no_piloto.shape = cap
	_corpo_no_piloto.rotation.x = PI / 2.0
	_corpo_no_piloto.position = NA_FRENTE + Vector3(0, 0.42, 0)
	j.add_child(_corpo_no_piloto)
	_zerar()
	_maos.visible = false
	# passa a perna: a câmera (ou o corpo, nas vistas de cima) vai de onde estava até o banco
	transicao = 0.0
	j.camera.position = j.to_local(olho_antes)
	j.olhar_moto = Vector2(wrapf(giro_antes - j.rotation.y, -PI, PI), 0.0)
	var tw := j.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "transicao", 1.0, TEMPO_SUBIR)
	tw.tween_property(j.camera, "position", OLHO, TEMPO_SUBIR)
	tw.tween_property(j, "olhar_moto", Vector2.ZERO, TEMPO_SUBIR)
	for id in ["moto_lenta", "moto_motor", "moto_vento"]:
		if not _sons.has(id):
			_sons[id] = Som.criar_laco(id, "Moto_" + id)
			add_child(_sons[id])
	Visuais.tocar("moto_ligar", -4.0)
	Eventos.avisar(Dados.t("aviso_moto_subiu"))


func descer() -> void:
	if piloto == null:
		return
	var j := piloto
	var xf := global_transform
	var assento := j.global_transform
	j.remove_child(self)
	loja.add_child(self)
	global_transform = Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), Vector3(xf.origin.x, loja.altura_do_chao(xf.origin), xf.origin.z))
	piloto = null
	j.moto = null
	if is_instance_valid(_corpo_no_piloto):
		_corpo_no_piloto.free()
	# a frente de quem olhava pro lado continua sendo pra onde olhava
	j.rotation.y += j.olhar_moto.x
	j.olhar_moto = Vector2.ZERO
	j.camera.rotation = Vector3(j.camera.rotation.x, 0, 0)
	j.camera.fov = Jogador.FOV
	var olho_antes := j.camera.global_position
	_zerar()
	_inclina.rotation.z = 0.0
	inclinacao = 0.0
	_direcao.rotation.y = 0.0
	guidao = 0.0
	_maos.visible = false
	collision_layer = 2
	transicao = 1.0
	for s in _sons.values():
		(s as Node).queue_free()
	_sons.clear()
	j.velocity = Vector3.ZERO
	j.global_position = _onde_descer(j, global_transform)
	# desce de verdade: a vista (e o corpo) vai do banco até o chão do lado
	j.camera.position = j.to_local(olho_antes)
	j.create_tween().tween_property(j.camera, "position", Jogador.OLHO, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if loja != null and loja.get("camera_jogo") != null:
		loja.camera_jogo.desceu_da_moto(assento)


## Do lado esquerdo; se ali não cabe (parede, poste, carro), do direito, atrás ou na frente.
func _onde_descer(j: Jogador, xf: Transform3D) -> Vector3:
	var lados := [xf.basis.x * -0.8, xf.basis.x * 0.8, xf.basis.z * 1.25, xf.basis.z * -1.35]
	var forma := CapsuleShape3D.new()
	forma.radius = 0.28
	forma.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	q.exclude = [j.get_rid()]
	if is_inside_tree():
		for l in lados:
			q.transform = Transform3D(Basis(), xf.origin + l + Vector3(0, 0.85, 0))
			if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return xf.origin + l + Vector3(0, 0.1, 0)
	return xf.origin + lados[0] + Vector3(0, 0.1, 0)


## Chamado pelo jogador no _physics_process enquanto pilota, antes do move_and_slide.
## `entrada`: x vira o guidão, y acelera (−1 frente).
func pilotar(j: Jogador, entrada: Vector2, delta: float) -> void:
	var c := cfg()
	if transicao < 1.0:
		entrada = Vector2.ZERO
	var v_max := float(c.get("velocidade_max", 16.0))
	_acelerar(-entrada.y, v_max, c, delta)
	_virar(entrada.x, v_max, c, delta)
	j.rotate_y(-_giro * delta)
	var frente := -j.global_transform.basis.z
	var nova := j.global_position + frente * (velocidade * delta + signf(velocidade) * 0.35)
	# não entra na loja: a porta é o limite (mas sair de perto dela sempre pode)
	if loja != null:
		var r: Rect2 = loja.retangulo_lote().grow(0.6)
		var dentro := r.has_point(Vector2(nova.x, nova.z))
		var centro := Vector3(r.get_center().x, 0, r.get_center().y)
		if dentro and frente.dot(centro - j.global_position) * velocidade > 0.0:
			velocidade = 0.0
	j.velocity.x = frente.x * velocidade
	j.velocity.z = frente.z * velocidade


## Peso: o gás enche aos poucos, a forca cai perto da máxima, solto ela só rola e o motor segura.
func _acelerar(quer: float, v_max: float, c: Dictionary, delta: float) -> void:
	_gas = move_toward(_gas, quer, delta * (3.2 if absf(quer) > absf(_gas) else 6.0))
	var rola := float(c.get("atrito", 1.6)) + 0.012 * velocidade * velocidade
	freando = false
	if _gas > 0.02:
		_parada_re = 0.0
		if velocidade < -0.05:
			freando = true
			velocidade = move_toward(velocidade, 0.0, float(c.get("freio", 11.0)) * _gas * delta)
		else:
			var alvo := v_max * clampf(quer, 0.0, 1.0)
			if velocidade > alvo:
				velocidade = move_toward(velocidade, alvo, rola * delta)
			else:
				var forca := float(c.get("aceleracao", 7.5)) * _gas * (1.0 - pow(clampf(velocidade / v_max, 0.0, 1.0), 2.2) * 0.94)
				velocidade = minf(velocidade + forca * delta, alvo)
	elif _gas < -0.02:
		if velocidade > 0.05:
			freando = true
			_parada_re = 0.0
			velocidade = move_toward(velocidade, 0.0, float(c.get("freio", 11.0)) * -_gas * delta)
		else:
			_parada_re += delta
			if _parada_re > 0.3:  # parou de verdade antes: aí empurra pra trás com os pés
				velocidade = move_toward(velocidade, -float(c.get("velocidade_re", 2.6)) * -_gas, 3.0 * delta)
	else:
		_parada_re = 0.0
		velocidade = move_toward(velocidade, 0.0, rola * delta)


## Curva de moto: devagar quem manda é o guidão; rápido, o quanto dá pra deitar. Em reta ela quer continuar reta:
## o giro demora a entrar e a sair, mais ainda na velocidade.
func _virar(lado: float, v_max: float, c: Dictionary, delta: float) -> void:
	var v := absf(velocidade)
	var no_guidao := v * tan(deg_to_rad(float(c.get("guidao_max", 36.0)))) / ENTRE_EIXOS
	var deitando := float(c.get("aderencia", 6.8)) / maxf(v, 0.5)
	var alvo := lado * absf(lado) ** 0.3 * minf(no_guidao, deitando) * (signf(velocidade) if v > 0.05 else 0.0)
	var peso := lerpf(0.10, float(c.get("inercia_curva", 0.34)), clampf(v / v_max, 0.0, 1.0))
	_giro = lerpf(_giro, alvo, 1.0 - exp(-delta / peso))
	if v < 0.05:
		_giro = 0.0
	# guidão: o ângulo que faz essa curva, exagerado um pouco pra dar pra ver; parado, vira de leve no lugar
	var ang := atan(_giro * ENTRE_EIXOS / maxf(v, 0.6)) * (1.0 if velocidade >= 0.0 else -1.0)
	var parado := lado * deg_to_rad(28.0) * clampf(1.0 - v / 1.5, 0.0, 1.0)
	guidao = lerpf(guidao, clampf(ang * 1.25 + parado, -0.65, 0.65), 1.0 - exp(-10.0 * delta))
	# inclinação: o equilíbrio de verdade (forca da curva x gravidade), com molinha pra voltar
	var deita := clampf(atan(velocidade * _giro / G), -0.66, 0.66)
	_vel_inclina += ((deita - inclinacao) * 60.0 - _vel_inclina * 13.0) * delta
	inclinacao += _vel_inclina * delta


## Depois do move_and_slide: a velocidade é a que a moto andou de fato (bateu, parou; raspou, perdeu).
func depois_de_andar(j: Jogador, delta: float) -> void:
	var frente := -j.global_transform.basis.z
	var real := j.get_real_velocity() * Vector3(1, 0, 1)
	var andou := real.dot(frente)
	if absf(andou) < absf(velocidade) - 0.4:
		if absf(velocidade) - absf(andou) > 5.0:
			Visuais.tocar_em("moto_freada", j.global_position, -2.0)
			if loja != null and loja.get("camera_jogo") != null:
				loja.camera_jogo.tranco(clampf(absf(velocidade) / 16.0, 0.2, 1.0))
		velocidade = move_toward(velocidade, andou, 60.0 * delta)
	for r in _rodas:
		girar_roda(r, andou * delta)
	_inclina.rotation.z = -inclinacao
	_direcao.rotation.y = -guidao
	_barulho(delta)


## km/h de verdade, do quanto andou no último quadro.
func kmh() -> float:
	if piloto == null:
		return 0.0
	return (piloto.get_real_velocity() * Vector3(1, 0, 1)).length() * 3.6


func _barulho(delta: float) -> void:
	if _sons.is_empty():
		return
	var v := clampf(absf(velocidade) / float(cfg().get("velocidade_max", 16.0)), 0.0, 1.0)
	var motor := clampf((v - 0.06) / 0.16, 0.0, 1.0)
	var lenta: AudioStreamPlayer = _sons["moto_lenta"]
	var alta: AudioStreamPlayer = _sons["moto_motor"]
	Som.levar(lenta, lerpf(-7.0, Som.MUDO, motor) if transicao >= 0.8 else Som.MUDO, delta)
	Som.levar(alta, lerpf(Som.MUDO, -8.0 + 2.0 * maxf(_gas, 0.0), motor), delta)
	Som.levar(_sons["moto_vento"], lerpf(Som.MUDO, -3.0, smoothstep(0.35, 1.0, v)), delta)
	# três marchas: o giro sobe, cai na troca e sobe de novo
	var marcha := 0 if v < 0.34 else (1 if v < 0.67 else 2)
	var na_marcha := (v - marcha * 0.335) / 0.335
	lenta.pitch_scale = lerpf(lenta.pitch_scale, lerpf(0.95, 1.5, clampf(v * 5.0 + maxf(_gas, 0.0) * 0.4, 0.0, 1.0)), minf(1.0, delta * 6.0))
	alta.pitch_scale = lerpf(alta.pitch_scale, 0.75 + 0.18 * marcha + 0.62 * na_marcha + 0.12 * maxf(_gas, 0.0), minf(1.0, delta * 7.0))
	if freando and velocidade > 7.0 and _gas < -0.8:
		Visuais.tocar("moto_freada", -9.0)


# --- Piloto ----------------------------------------------------------------------------------

## O corpo do jogador (vistas de cima) em cima do banco, deitando junto com a moto. A pose é do PosePiloto.
func sentar_corpo(corpo: Node3D) -> void:
	var escala := corpo.scale.x
	var pose := PosePiloto.do_corpo(corpo)
	if pose == null:
		return
	pose.moto = self
	pose.ligada = true
	var no_banco := piloto.global_transform.affine_inverse() * _inclina.global_transform \
		* Transform3D(Basis(Vector3.UP, PI), BANCO - Vector3(0, PosePiloto.QUADRIL * escala, 0))
	var chao := piloto.global_transform.affine_inverse() * _de_onde * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var k := smoothstep(0.0, 1.0, transicao)
	var xf := chao.interpolate_with(no_banco, k)
	xf.origin.y += sin(k * PI) * 0.22  # passa a perna por cima
	corpo.transform = Transform3D(xf.basis.orthonormalized().scaled(Vector3.ONE * escala), xf.origin)


## Onde a mão do corpo fecha: a ponta da manopla (a malha da mão do boneco é virada pra dentro).
func punho(lado: String) -> Vector3:
	return (_punhos[lado] as Node3D).to_global(Vector3(-0.09 if lado == "esquerdo" else 0.09, 0, -0.02))


func mostrar_maos(sim: bool) -> void:
	_maos.visible = sim and transicao >= 0.7
