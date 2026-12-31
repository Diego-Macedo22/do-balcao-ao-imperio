class_name Tombo
extends Node
## Levou a vassourada e VOOU: a pessoa vira boneco de pano, gira, quica no chão e na parede, derruba quem estiver no caminho,
## escorrega, fica vendo estrelas, sacode a cabeça e volta correndo pro lugar dela. Desenho animado: ninguém se machuca.
##
## Ninguém fica preso, por construção: só o CORPO (o visual) voa. A pessoa de verdade (fila, mesa, pedido, tarefa) fica onde
## estava, com o relógio parado, e no fim o corpo volta exatamente pra lá. Quem é da rua (Intruso) anda junto com o corpo e
## acorda onde caiu. Tem prazo pra tudo (TETO), limite de distância (LONGE) e, se algo sumir no meio, `_exit_tree` põe no lugar.
## Não usa RigidBody: é uma conta por quadro e dois raios, igual em qualquer aparelho.

const META := "tombando"
const G := 15.0
const TETO := 9.0  # s: passou disso, volta na marra
const LONGE := 11.0  # m do lugar de onde saiu
const ALTO := 3.2  # m do chão (dentro da loja o teto pede)
const MEIO := 0.62  # altura do meio do corpo
const JUNTOS := 6  # tombos ao mesmo tempo
const CORRIDA := 3.6

static var agora := 0  # quantos estão tombando

var loja: Loja
var no: Node3D
var corpo: Node3D
var vezes := 1  # pancadas no ar: malabarismo
var andou := 0.0  # m do voo, pro recorde
var fase := "voa"
var _base := Transform3D()
var _centro0 := Vector3.ZERO  # o meio do corpo, no espaço do corpo
var _p := Vector3.ZERO  # o meio do corpo, no mundo
var _v := Vector3.ZERO
var _q := Quaternion.IDENTITY
var _giro := Vector3.ZERO  # rad/s
var _de := Vector3.ZERO  # onde estava
var _chao0 := 0.0
var _t := 0.0
var _total := 0.0
var _quica := 0
var _camada := 0
var _fundo := 0  # quantas pessoas antes dele no boliche
var _move_no := false
var _mole: Molenga
var _estrelas: MultiMeshInstance3D
var _deitado := Quaternion.IDENTITY
var _olhou := 0.0
var _parados: Array[Node] = []  # quem eu fiz parar de pensar
var _pose: SkeletonModifier3D
var _acabou := false


## Derruba `p_no` pro lado `dir`. `forca`: 1 = vassourada. Devolve null se não dá (criança, gente demais no ar...).
static func derrubar(p_loja: Loja, p_no: Node3D, dir: Vector3, forca: float, fundo := 0) -> Tombo:
	if p_no.has_meta(META):
		var t: Tombo = p_no.get_meta(META)
		if is_instance_valid(t):
			t.de_novo(dir, forca)
			return t
	var c := corpo_de(p_no)
	if c == null or agora >= JUNTOS or p_no.get("crianca") == true:
		return null
	var novo := Tombo.new()
	novo.name = "Tombo"
	novo.loja = p_loja
	novo.no = p_no
	novo.corpo = c
	novo._fundo = fundo
	p_loja.add_child(novo)
	novo._comecar(dir, forca)
	return novo


static func corpo_de(n: Node3D) -> Node3D:
	var s := n.get("_corpo_sentado") as Node3D
	if s != null and s.visible:
		return s
	var c := n.get("_corpo") as Node3D
	return c if c != null and c.is_visible_in_tree() else null


func _comecar(dir: Vector3, forca: float) -> void:
	agora += 1
	no.set_meta(META, self)
	_base = corpo.transform
	_centro0 = corpo.global_transform.affine_inverse() * (corpo.global_position + Vector3(0, MEIO, 0))
	_de = no.global_position
	_chao0 = _de.y
	_p = corpo.global_position + Vector3(0, MEIO, 0)
	_move_no = no is Intruso
	if not _move_no:
		_parar(no)
		_parar(no.get("_animador"))
	var co := no as CollisionObject3D
	if co != null:
		_camada = co.collision_layer
		co.collision_layer = 0  # quem está no ar não barra a passagem
	for sk: Skeleton3D in corpo.find_children("*", "Skeleton3D", true, false):
		if sk.find_bone("arm-left") < 0:
			continue
		_pose = sk.get_node_or_null("PoseCliente")
		if _pose != null:
			_pose.active = false
		_mole = Molenga.new()
		if not _mole.preparar(sk):
			_mole.free()
			_mole = null
		break
	Visuais.animar(corpo, "parado")
	_impulso(dir, forca)
	if _fundo == 0:
		Visuais.tocar_em("apito_voa", _p, -9.0, randf_range(0.92, 1.12))


func _parar(n: Node) -> void:
	if n != null and n.is_processing():
		n.set_process(false)
		_parados.append(n)


func _impulso(dir: Vector3, forca: float) -> void:
	var f := clampf(forca, 0.5, 2.4)
	var d := (dir * Vector3(1, 0, 1)).normalized()
	var k := 0.6 if Acesso.calma else 1.0
	_v = d * (3.4 + 2.5 * f) * k + Vector3(0, (3.6 + 1.1 * f) * k, 0)
	var lado := d.cross(Vector3.UP)
	_giro = (-lado * randf_range(5.0, 8.0) + Vector3.UP * randf_range(-3.5, 3.5)) * sqrt(f) * (0.45 if Acesso.calma else 1.0)
	fase = "voa"
	_t = 0.0
	_quica = 0
	if _mole != null:
		_mole.jeito = Molenga.AR
		_mole.peso = 1.0
		_mole.tranco(f)


## Outra pancada antes de cair: sobe de novo (com limite, senão vai parar na lua).
func de_novo(dir: Vector3, forca: float) -> void:
	if fase == "volta" or _acabou:
		return
	vezes += 1
	_impulso(dir, forca * (1.0 if vezes < 5 else 0.6))
	if vezes >= 2:
		letreiro(loja, _p + Vector3(0, 0.7, 0), "x%d!" % vezes, Color("#7BE08A"))
		Jogo.contar("malabarismos")


# --- A cada quadro --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_instance_valid(no) or not is_instance_valid(corpo):
		queue_free()
		return
	var dt := minf(delta, 0.05)  # engasgou: a conta não atravessa parede
	_t += dt
	_total += dt
	if _total > TETO and fase != "volta":
		_levantar()
		_total = 0.0
	if _mole != null:
		_mole.avancar(dt)
	if _move_no and no.get("tonto") != null:
		no.set("tonto", maxf(float(no.get("tonto")), 0.35))
	match fase:
		"voa": _voar(dt)
		"escorrega": _escorregar(dt)
		"caido": _ficar_caido()
		"levanta": _ficar_de_pe()
		"volta": _voltar(dt)
	if _acabou:
		return
	_por_corpo()


func _chao(p: Vector3) -> float:
	var y: float = loja.chao_em(p)
	return y if absf(y - _chao0) < 1.2 else _chao0  # não despenca do mezanino nem sobe pra ele


## De pé o corpo precisa de meia altura; deitado, da grossura da barriga.
func _apoio() -> float:
	return lerpf(0.17, 0.5, absf((_q * Vector3.UP).y))


func _voar(dt: float) -> void:
	_v.y -= G * dt
	_bater_na_parede(dt)
	_p += _v * dt
	andou = maxf(andou, ((_p - _de) * Vector3(1, 0, 1)).length())
	var w := _giro.length()
	if w > 0.01:
		_q = (Quaternion(_giro / w, w * dt) * _q).normalized()
	_boliche()
	var y := _chao(_p) + _apoio()
	_p.y = minf(_p.y, y + ALTO)
	if _p.y > y or _v.y > 0.0:
		return
	_p.y = y
	_quica += 1
	var forte := absf(_v.y)
	Efeitos.poeira(loja, Vector3(_p.x, y - _apoio(), _p.z))
	Visuais.tocar_em("mola", _p, -6.0 - 4.0 * _quica, 1.25 - 0.12 * _quica)
	if _mole != null:
		_mole.tranco(clampf(forte * 0.18, 0.2, 1.0))
	if forte > 2.4 and _quica < 4:
		_v = Vector3(_v.x * 0.72, forte * 0.46, _v.z * 0.72)
		_giro *= 0.75
	else:
		_v.y = 0.0
		fase = "escorrega"
		_t = 0.0
		_deitar()
		if Vector2(_v.x, _v.z).length() > 1.2:
			Visuais.tocar_em("escorregada", _p, -9.0, randf_range(0.9, 1.15))


func _escorregar(dt: float) -> void:
	_bater_na_parede(dt)
	_p += _v * dt
	andou = maxf(andou, ((_p - _de) * Vector3(1, 0, 1)).length())
	_v = _v.move_toward(Vector3.ZERO, 7.5 * dt)
	_q = _q.slerp(_deitado, minf(1.0, dt * 11.0)).normalized()
	_p.y = move_toward(_p.y, _chao(_p) + _apoio(), dt * 4.0)
	_boliche()
	if _v.length() < 0.15 and _t > 0.3 or _t > 1.6:
		fase = "caido"
		_t = 0.0
		if _mole != null:
			_mole.jeito = Molenga.CHAO
		_por_estrelas()
		Visuais.tocar_em("passarinhos", _p, -10.0)
		_medir()


## O jeito deitado mais perto de como ele caiu: de costas ou de bruços, na direção que estiver.
func _deitar() -> void:
	var cima := (_q * Vector3.UP) * Vector3(1, 0, 1)
	if cima.length() < 0.1:
		cima = -_v * Vector3(1, 0, 1) if _v.length() > 0.3 else Vector3.FORWARD
	cima = cima.normalized()
	# a frente do corpo (que já veio girada do lugar de onde saiu) olha pro teto ou pro chão, o que estiver mais perto
	var frente0 := (no.global_transform.basis * _base.basis).orthonormalized() * Vector3(0, 0, 1)
	var z := _q * frente0
	var barriga := Vector3.UP if z.y >= -0.2 else Vector3.DOWN
	var de := Basis(Vector3.UP.cross(frente0).normalized(), Vector3.UP, frente0)
	var pra := Basis(cima.cross(barriga).normalized(), cima, barriga)
	_deitado = (pra * de.inverse()).get_rotation_quaternion()


func _ficar_caido() -> void:
	_q = _q.slerp(_deitado, 0.2).normalized()
	if _t > (1.1 if _move_no else 0.75):
		_levantar()


func _levantar() -> void:
	fase = "levanta"
	_t = 0.0
	_deitado = _q
	if _mole != null:
		_mole.jeito = Molenga.LEVANTA
	Visuais.tocar_em("pegar", _p, -8.0, 0.8)


const DE_PE := 0.55

func _ficar_de_pe() -> void:
	var k := minf(_t / DE_PE, 1.0)
	var m := 1.0 - pow(1.0 - k, 3.0)
	_q = _deitado.slerp(Quaternion.IDENTITY, m + sin(k * PI) * 0.12).normalized()
	_p.y = _chao(_p) + maxf(lerpf(0.17, MEIO, m), _apoio())
	if _mole != null:
		_mole.peso = 1.0 - k * k
	if k < 1.0:
		return
	_q = Quaternion.IDENTITY
	if _move_no or _longe_de_casa().length() < 0.12:
		_fim()
		return
	fase = "volta"
	_t = 0.0
	if _estrelas != null:
		_estrelas.visible = false


func _longe_de_casa() -> Vector3:
	return (no.global_transform * _base.origin - (_p - Vector3(0, MEIO, 0))) * Vector3(1, 0, 1)


## Corre de volta pro lugar dele (com vergonha).
func _voltar(dt: float) -> void:
	var d := _longe_de_casa()
	var l := d.length()
	if l < 0.1 or _t > 5.0:
		_fim()
		return
	Visuais.animar(corpo, "correndo" if l > 1.0 else "andando")
	_p += d / l * minf(l, CORRIDA * (1.0 + maxf(0.0, _t - 2.0)) * dt)
	_p.y = lerpf(_chao(_p), (no.global_transform * _base.origin).y, clampf(1.0 - l / 0.6, 0.0, 1.0)) + MEIO
	# olha pra onde corre
	var agora_frente := (no.global_transform.basis * _base.basis).orthonormalized() * Vector3(0, 0, 1)
	_q = Quaternion(Vector3.UP, lerp_angle(_angulo_volta, agora_frente.signed_angle_to(d, Vector3.UP), minf(1.0, dt * 12.0)))
	_angulo_volta = _q.get_euler().y


var _angulo_volta := 0.0


func _por_corpo() -> void:
	var fixa := no.global_transform * _base if not _move_no else Transform3D(no.global_transform.basis, _p) * _base
	var g := Transform3D(Basis(_q) * fixa.basis, Vector3.ZERO)
	g.origin = _p - g.basis * _centro0
	if _move_no:
		no.global_position = Vector3(_p.x, _chao(_p), _p.z)
	corpo.global_transform = g
	if _estrelas != null:
		_estrelas.global_transform = Transform3D(Basis(Vector3.UP, _total * 5.0), _p + _q * Vector3(0, 0.62, 0) + Vector3(0, 0.22, 0))


# --- Bater nas coisas -----------------------------------------------------------------------------

func _bater_na_parede(dt: float) -> void:
	var h := _v * Vector3(1, 0, 1)
	if h.length() < 0.2:
		return
	if ((_p - _de) * Vector3(1, 0, 1)).length() > LONGE and h.dot(_p - _de) > 0.0:
		_v = Vector3(_v.x * 0.2, _v.y, _v.z * 0.2)
		return
	var d := h.normalized()
	var q := PhysicsRayQueryParameters3D.create(_p, _p + d * (h.length() * dt + 0.34), 1)
	if loja.jogador != null:
		q.exclude = [loja.jogador.get_rid()]
	var r := loja.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return
	var outro := r["collider"] as Node3D
	if outro is Cliente or outro is Funcionario:
		_derruba(outro, d)
		return
	var n: Vector3 = r["normal"] * Vector3(1, 0, 1)
	if n.length() < 0.2:
		return
	n = n.normalized()
	if h.dot(n) >= 0.0:  # já está dentro de alguma coisa: deixa sair
		return
	var bate := h.bounce(n) * 0.5
	if h.length() > 2.2:
		Visuais.tocar_em("pancada_oca", _p, -8.0, 0.8)
		Efeitos.rajada(loja, r["position"], Color("#FFF3DC"), 6, 0.07, 1.6, -2.0, 0.4)
		if _mole != null:
			_mole.tranco(0.7)
		_giro = Vector3(-_giro.x, _giro.y + randf_range(-3, 3), -_giro.z) * 0.7
	_v = Vector3(bate.x, _v.y, bate.z)


## Quem está no caminho também cai (até o terceiro da fila; daí pra frente o embalo acabou).
func _boliche() -> void:
	_olhou -= get_process_delta_time()
	if _olhou > 0.0 or _fundo >= 2 or Vector2(_v.x, _v.z).length() < 1.6:
		return
	_olhou = 0.07
	for g: Node3D in Pancada.todos(loja):
		if g != no and not g.has_meta(META) and ((g.global_position - _p) * Vector3(1, 0, 1)).length() < 0.62 and absf(g.global_position.y - _chao0) < 1.0:
			_derruba(g, (_v * Vector3(1, 0, 1)).normalized())
			return


func _derruba(outro: Node3D, d: Vector3) -> void:
	if _fundo >= 2 or outro.has_meta(META):
		return
	if Tombo.derrubar(loja, outro, d + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), 0.7, _fundo + 1) == null:
		return
	Visuais.tocar_em("pancada_oca", _p, -4.0, 1.15)
	letreiro(loja, outro.global_position + Vector3(0, 1.7, 0), Dados.t("arr_boliche"), Color("#FFD94A"))
	_v = Vector3(_v.x * 0.6, maxf(_v.y, 1.6), _v.z * 0.6)
	Jogo.contar("boliche_gente")


# --- Enfeite --------------------------------------------------------------------------------------

static var _malha_estrela: MultiMesh


func _por_estrelas() -> void:
	if _malha_estrela == null:
		var e := SphereMesh.new()
		e.radius = 0.045
		e.height = 0.09
		e.radial_segments = 5
		e.rings = 2
		e.material = Visuais.material(Color("#FFD94A"))
		_malha_estrela = MultiMesh.new()
		_malha_estrela.transform_format = MultiMesh.TRANSFORM_3D
		_malha_estrela.mesh = e
		_malha_estrela.instance_count = 5
		for i in 5:
			_malha_estrela.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(TAU * i / 5.0), 0.12 * sin(TAU * i / 2.5), sin(TAU * i / 5.0)) * 0.27))
	if _estrelas == null:
		_estrelas = MultiMeshInstance3D.new()
		_estrelas.multimesh = _malha_estrela
		_estrelas.top_level = true
		_estrelas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_estrelas)
	_estrelas.visible = true


## Uma palavra de gibi que salta e some.
static func letreiro(p_loja: Node, onde: Vector3, texto: String, cor: Color) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = Tema.fonte()
	l.font_size = 72
	l.outline_size = 22
	l.modulate = cor
	l.outline_modulate = Color("#3A2419")
	l.pixel_size = 0.0042
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	p_loja.add_child(l)
	l.global_position = onde
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.25, 0.09).from(Vector3.ONE * 0.2)
	tw.tween_property(l, "scale", Vector3.ONE, 0.09)
	tw.tween_interval(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(l, "global_position:y", onde.y + 0.35, 0.2)
	tw.tween_callback(l.queue_free)


## Voo comprido vira recorde (fica salvo).
func _medir() -> void:
	if _fundo > 0 or andou < 3.0:
		return
	letreiro(loja, _p + Vector3(0, 1.0, 0), "%.1f m" % andou, Color("#FFF3DC"))
	var e: Dictionary = Jogo.extra("vassoura")
	if andou > float(e.get("recorde", 4.0)) + 0.05:
		e["recorde"] = snappedf(andou, 0.1)
		Eventos.avisar(Dados.t("arr_recorde", {"m": ("%.1f" % andou).replace(".", "," if Dados.idioma != "en" else ".")}), "bom")
		Visuais.tocar("comemoracao", -8.0)


# --- Fim ------------------------------------------------------------------------------------------

func _fim() -> void:
	if _acabou:
		return
	_acabou = true
	_devolver()
	queue_free()


## Tudo como estava: transform do corpo, colisão, pensamento e gestos.
func _devolver() -> void:
	if is_instance_valid(corpo):
		corpo.transform = _base
	if is_instance_valid(_mole):
		_mole.queue_free()
	if is_instance_valid(_pose):
		_pose.active = true
	if is_instance_valid(no):
		if no.has_meta(META) and no.get_meta(META) == self:
			no.remove_meta(META)
		var co := no as CollisionObject3D
		if co != null and co.collision_layer == 0 and str(no.get("estado")) != "saindo":
			co.collision_layer = _camada
		if _move_no and no.is_inside_tree():
			var p: Vector3 = no.global_position
			if (no as Intruso).dentro():
				p = loja.ponto_livre_perto(p)
			no.global_position = Vector3(p.x, _chao(p), p.z)
			var rota: Array = no.get("_rota")
			if not rota.is_empty():
				(no as Intruso).ir(rota[-1])
	for n in _parados:
		if is_instance_valid(n):
			n.set_process(true)
	_parados.clear()


func _exit_tree() -> void:
	agora = maxi(0, agora - 1)
	if not _acabou:
		_acabou = true
		_devolver()
