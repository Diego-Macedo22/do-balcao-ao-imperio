class_name MaoFerramenta
extends Node3D
## A ferramenta na mão do jogador (primeira pessoa) e as animações de uso. Fica dentro do nó "Mao"
## da câmera (canto de baixo à direita). Cada uso é um tween com antecipação, golpe e volta suave
## (curvas seno/back), pra ler bem no celular.
##   vassoura: duas vassouradas de lado; com a pá na outra mão, a última recolhe a sujeira
##   spray: borrifa (aperta o gatilho, sai névoa) e esfrega com o pano em círculo
##   bloquinho: a caneta rabisca o pedido
##   bandeja: os lanches vão em cima, balança de leve
##   taco: no ombro; o golpe arma atrás, passa rápido e segue o movimento
##   saco_lixo: pesado, balança ao andar; arremesso por cima do ombro

var tipo := ""
var ferramenta: Node3D  # o modelo principal (vassoura, spray, bloquinho, bandeja, taco, saco)
var secundaria: Node3D  # a outra mão: pá (com a vassoura) ou pano (com o spray)
var ocupada := false
var _base: Transform3D
var _base2: Transform3D
var _tw: Tween
var _balanco := 0.0


static func criar(p_tipo: String, item: Dictionary = {}) -> MaoFerramenta:
	var m := MaoFerramenta.new()
	m.name = "Ferramenta"
	m.tipo = p_tipo
	m._montar(item)
	return m


func _montar(item: Dictionary) -> void:
	match tipo:
		"vassoura":
			ferramenta = Ferramentas.modelo("vassoura")
			# o pegador na mão, as cerdas lá embaixo na frente
			ferramenta.get_child(0).position.y = -0.98
			ferramenta.rotation_degrees = Vector3(52, 0, 20)
			ferramenta.position = Vector3(0.06, 0.0, 0.1)
			if Ferramentas.tem("pa_lixo"):
				secundaria = Ferramentas.modelo("pa_lixo")
				secundaria.get_child(0).position.y = -0.45
				secundaria.rotation_degrees = Vector3(40, 25, -12)
				secundaria.position = Vector3(-0.48, 0.0, 0.0)
		"aspirador":
			# a alça na mão e a boca rente ao chão, lá na frente
			ferramenta = Ferramentas.modelo("aspirador")
			ferramenta.get_child(0).rotation.y = PI
			Aspirador.deitar(ferramenta, 70.0)
			ferramenta.rotation_degrees = Vector3(70, 0, -13)
			ferramenta.position = Vector3(-0.27, -0.24, -0.92)
		"esfregao":
			# como a vassoura: a mão perto do topo, as tiras lá no chão na frente
			ferramenta = Ferramentas.esfregao()
			ferramenta.get_child(0).position.y = -0.9
			ferramenta.rotation_degrees = Vector3(64, 0, 16)
			ferramenta.position = Vector3(0.04, 0.02, 0.1)
		"spray":
			ferramenta = Ferramentas.modelo("spray_limpeza")
			ferramenta.rotation_degrees = Vector3(8, 165, 0)  # o bico (+Z do modelo) pra frente
			ferramenta.position = Vector3(-0.02, -0.1, 0.0)
			secundaria = Ferramentas.modelo("pano_limpeza")
			secundaria.rotation_degrees = Vector3(-20, 20, 10)
			secundaria.position = Vector3(-0.5, -0.12, -0.02)
		"bloquinho":
			ferramenta = Ferramentas.modelo("bloquinho_pedido")
			ferramenta.rotation_degrees = Vector3(-40, 18, 0)  # virado pra quem lê
			ferramenta.position = Vector3(-0.14, 0.08, 0.22)
		"bandeja":
			# a de praça de alimentação (vermelha, do Duet); a redonda cinza é só do garçom
			ferramenta = LancheVisual.bandeja()
			ferramenta.scale = Vector3.ONE * 0.8
			ferramenta.rotation_degrees = Vector3(10, 0, 0)
			ferramenta.position = Vector3(-0.17, -0.02, -0.04)
			_por_itens(item.get("itens", []))
		"taco":
			ferramenta = Ferramentas.modelo("taco_beisebol")
			# no ombro: o cabo na mão (+Z do modelo) e o bastão pra cima e pra trás
			ferramenta.get_child(0).position.z = -0.33
			ferramenta.rotation_degrees = Vector3(118, 25, -28)
			ferramenta.position = Vector3(0.06, -0.04, 0.1)
		"saco_lixo":
			ferramenta = Ferramentas.modelo("saco_lixo")
			ferramenta.position = Vector3(-0.06, -0.2, 0.08)
			ferramenta.rotation_degrees = Vector3(0, 30, 6)
	if ferramenta != null:
		add_child(ferramenta)
		_base = ferramenta.transform
	if secundaria != null:
		add_child(secundaria)
		_base2 = secundaria.transform
	# entra na mão subindo de baixo
	position.y = -0.35
	var tw := create_tween()
	tw.tween_property(self, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lanches em cima da bandeja (três por andar, lado a lado).
func _por_itens(itens: Array) -> void:
	var antigo := ferramenta.find_child("Itens", false, false)
	if antigo != null:
		antigo.free()
	ferramenta.add_child(Bandeja.visual_itens(itens))
	# cada andar a mais desce a mão e encolhe um pouco: a pilha não pode tapar a mira
	var de_cima := maxi(ceili(itens.size() / float(Bandeja.MAX)) - 1, 0)
	_base = Transform3D(Basis.from_euler(Vector3(deg_to_rad(10.0), 0, 0)).scaled(Vector3.ONE * (0.8 - 0.07 * de_cima)), Vector3(-0.17, -0.02 - 0.075 * de_cima, -0.04))
	ferramenta.transform = _base


func atualizar_itens(itens: Array) -> void:
	if tipo == "bandeja" and ferramenta != null:
		if _tw != null:
			_tw.kill()  # dois itens seguidos: o pulinho começa de novo (não dá pra emendar num que já está andando)
		_por_itens(itens)
		_pulinho()


func _process(delta: float) -> void:
	# o saco é pesado: balança sozinho
	if tipo == "saco_lixo" and ferramenta != null and not ocupada:
		_balanco += delta * 3.0
		ferramenta.rotation.z = _base.basis.get_euler().z + sin(_balanco) * 0.08


## Toca a animação de uso. Devolve quanto tempo leva (quem chamou pode esperar o golpe).
func usar(acao: String = "") -> float:
	if ferramenta == null:
		return 0.0
	if _tw != null and _tw.is_valid():
		_tw.kill()
		ferramenta.transform = _base
		if secundaria != null:
			secundaria.transform = _base2
	ocupada = true
	_tw = create_tween()
	var dur := 0.0
	match tipo:
		"vassoura": dur = _varrer(acao == "recolher")
		"esfregao": dur = _passar_esfregao()
		"spray": dur = _esfregar() if acao == "esfregar" else _borrifar()
		"bloquinho": dur = _rabiscar()
		"bandeja": dur = _pulinho()
		"taco": dur = _tacada()
		"saco_lixo": dur = _arremessar()
	_tw.tween_callback(func(): ocupada = false)
	return dur


func _rot(base: Transform3D, graus: Vector3) -> Transform3D:
	return Transform3D(base.basis * Basis.from_euler(graus * PI / 180.0), base.origin)


func _varrer(recolher: bool) -> float:
	# vassourada: puxa da direita pra esquerda rente ao chão, duas vezes, e volta
	var ida := _rot(_base, Vector3(0, 0, 28))
	var volta := _rot(_base, Vector3(-6, 0, -26))
	# cerdas que dobram e abrem no chão (animação `varrer` da vassoura do Duet, 0,74 s, mesmo tempo)
	var anim := ferramenta.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and anim.has_animation("varrer"):
		anim.stop()
		anim.play("varrer")
	_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(ferramenta, "transform", ida, 0.12)
	_tw.tween_property(ferramenta, "transform", volta, 0.16)
	_tw.tween_property(ferramenta, "transform", ida, 0.14)
	_tw.tween_property(ferramenta, "transform", volta, 0.16)
	_tw.tween_property(ferramenta, "transform", _base, 0.16)
	if secundaria != null:
		# a pá encosta no chão pra receber, e levanta no fim (recolheu)
		var t2 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var no_chao := Transform3D(_base2.basis, _base2.origin + Vector3(0.05, -0.06, -0.04))
		t2.tween_property(secundaria, "transform", no_chao, 0.18)
		t2.tween_interval(0.4)
		if recolher:
			t2.tween_property(secundaria, "transform", _rot(_base2, Vector3(28, 0, 0)), 0.14).set_trans(Tween.TRANS_BACK)
			t2.tween_interval(0.12)
		t2.tween_property(secundaria, "transform", _base2, 0.2)
	return 0.74


func _passar_esfregao() -> float:
	# vaivém pra frente e pra trás (empurra e puxa) três vezes, com um zigue-zague de lado
	var frente := Transform3D(_base.basis * Basis.from_euler(Vector3(-0.32, 0.0, -0.12)), _base.origin + Vector3(-0.03, -0.03, -0.12))
	var tras := Transform3D(_base.basis * Basis.from_euler(Vector3(0.12, 0.0, 0.14)), _base.origin + Vector3(0.02, 0.02, 0.06))
	_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in 3:
		_tw.tween_property(ferramenta, "transform", frente, 0.17)
		_tw.tween_property(ferramenta, "transform", tras, 0.17)
	_tw.tween_property(ferramenta, "transform", _base, 0.16)
	return 1.18


func _borrifar() -> float:
	# aponta, aperta o gatilho duas vezes (psst psst) com névoa, volta
	var mira := Transform3D(_base.basis * Basis.from_euler(Vector3(-0.35, 0.25, 0)), _base.origin + Vector3(-0.04, 0.06, -0.08))
	_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_property(ferramenta, "transform", mira, 0.14)
	var gatilho := Ferramentas.peca(ferramenta, "gatilho")
	for i in 2:
		_tw.tween_callback(_nevoa)
		if gatilho != null:
			var g0 := gatilho.rotation.x
			_tw.tween_property(gatilho, "rotation:x", g0 - 0.45, 0.06)
			_tw.tween_property(gatilho, "rotation:x", g0, 0.1)
		else:
			_tw.tween_interval(0.16)
	_tw.tween_property(ferramenta, "transform", _base, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return 0.66


func _nevoa() -> void:
	var bico := Ferramentas.peca(ferramenta, "bico")
	nevoa(bico if bico != null else ferramenta)


## Borrifada de spray saindo de `pai` (o bico aponta pro +Z do modelo). Também usada pelo zelador.
static func nevoa(pai: Node3D) -> void:
	Visuais.tocar("spray", -4.0)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 18
	p.lifetime = 0.45
	p.explosiveness = 0.9
	p.direction = Vector3(0, 0, 1)  # o bico aponta pra +Z do modelo
	p.spread = 14.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, -0.3, 0)
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var gota := SphereMesh.new()
	gota.radius = 0.006
	gota.height = 0.012
	p.mesh = gota
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.92, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mat
	pai.add_child(p)
	p.finished.connect(p.queue_free)


func _esfregar() -> float:
	# o pano vai pra frente e esfrega em círculos (duas voltas), o spray descansa
	var alvo := secundaria if secundaria != null else ferramenta
	var b := _base2 if secundaria != null else _base
	# o pano desce pro meio da tela (onde está a mancha) e esfrega em círculos
	var frente := Transform3D(b.basis * Basis.from_euler(Vector3(-1.1, 0, 0)), Vector3(-0.2, -0.2, -0.26))
	_tw.tween_property(alvo, "transform", frente, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_method(func(a: float):
		alvo.transform = Transform3D(frente.basis, frente.origin + Vector3(cos(a) * 0.1 - 0.1, 0.0, sin(a) * 0.06)),
		0.0, TAU * 2.0, 0.7)
	_tw.tween_property(alvo, "transform", b, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return 1.02


func _rabiscar() -> float:
	# a caneta rabisca em zigue-zague descendo as linhas do bloquinho
	var caneta := Ferramentas.peca(ferramenta, "caneta")
	var ponta := Ferramentas.peca(ferramenta, "ponta_caneta")
	var c0 := caneta.position if caneta != null else Vector3.ZERO
	var p0 := ponta.position if ponta != null else Vector3.ZERO
	var perto := _rot(_base, Vector3(-8, 0, 0))
	_tw.tween_property(ferramenta, "transform", Transform3D(perto.basis, perto.origin + Vector3(0, 0.04, 0.03)), 0.12)
	if caneta != null:
		_tw.tween_method(func(a: float):
			# a ponta corre as linhas do bloco (coordenadas do modelo da Marin)
			var alvo := Vector3(-0.08 + fposmod(a, 1.0) * 0.16, 0.29 - floorf(a) * 0.07 + sin(a * TAU * 4.0) * 0.01, 0.045)
			var d := alvo - p0
			caneta.position = c0 + d
			if ponta != null:
				ponta.position = p0 + d,
			0.0, 2.95, 0.6)
		_tw.tween_callback(func():
			caneta.position = c0
			if ponta != null:
				ponta.position = p0)
	else:
		_tw.tween_interval(0.6)
	_tw.tween_property(ferramenta, "transform", _base, 0.15)
	return 0.87


func _pulinho() -> float:
	if _tw == null or not _tw.is_valid():
		_tw = create_tween()
	var cima := Transform3D(_base.basis, _base.origin + Vector3(0, 0.03, 0))
	_tw.tween_property(ferramenta, "transform", cima, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_property(ferramenta, "transform", _base, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return 0.3


func _tacada() -> float:
	# arma atrás do ombro, golpe rápido atravessando a tela, acompanha e volta pro ombro
	var armado := Transform3D(_base.basis * Basis.from_euler(Vector3(0.35, -0.5, 0.2)), _base.origin + Vector3(0.08, 0.04, 0.06))
	var golpe := Transform3D(Basis.from_euler(Vector3(-1.45, 0.9, 1.4)), _base.origin + Vector3(-0.35, -0.05, -0.12))
	var fim := Transform3D(Basis.from_euler(Vector3(-1.2, 1.6, 1.0)), _base.origin + Vector3(-0.55, -0.1, 0.0))
	_tw.tween_property(ferramenta, "transform", armado, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func(): Visuais.tocar("whoosh"))
	_tw.tween_property(ferramenta, "transform", golpe, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(ferramenta, "transform", fim, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(0.1)
	_tw.tween_property(ferramenta, "transform", _base, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return 0.81


func _arremessar() -> float:
	# leva o saco pra trás e solta por cima do ombro (o saco "voando" é de quem chamou)
	var atras := Transform3D(_base.basis * Basis.from_euler(Vector3(0.6, 0, 0)), _base.origin + Vector3(0.05, 0.05, 0.2))
	var solta := Transform3D(_base.basis * Basis.from_euler(Vector3(-0.9, 0, 0)), _base.origin + Vector3(0, 0.45, -0.3))
	_tw.tween_property(ferramenta, "transform", atras, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tw.tween_property(ferramenta, "transform", solta, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func(): ferramenta.visible = false)
	return 0.3
