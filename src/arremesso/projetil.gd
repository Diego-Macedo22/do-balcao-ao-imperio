class_name Projetil
extends RigidBody3D
## Uma coisa no ar, com a física de verdade: gira, bate na parede, quica e para. Com alvo travado, o arremesso já sai na
## conta certa e só é corrigido de leve no caminho; sem alvo, vai aonde a força mandar. No fim vira de novo um ItemSolto
## (dá pra catar), ou se espalha, conforme "cai" em data/arremesso.json.

signal terminou(como: String)  # "encaixou", "acertou", "caiu", "derramou", "quebrou"

const PERTO := 0.34  # m do ponto de encaixe em que a coisa entra
const VIDA := 6.0

var loja: Node
var item := {}
var alvo: Node = null
var quem: Node = null  # quem jogou (não se acerta sozinho)
var com := ""  # a ferramenta que lançou ("" = na mão)
var _cfg := {}
var _t := 0.0
var _parado := 0.0
var _tocou := false
var _antes := Vector3.ZERO
var _fim := false
var _giro := Vector3.ZERO
var _livre := 0.0  # s em que não acerta gente (acabou de bater em alguém)


static func lancar(p_loja: Node, p_item: Dictionary, visual: Node3D, de: Vector3, vel: Vector3, p_quem: Node = null, p_alvo: Node = null) -> Projetil:
	var p := Projetil.new()
	p.loja = p_loja
	p.item = p_item
	p.quem = p_quem
	p.alvo = p_alvo
	p._cfg = Arremessaveis.do_item(p_item)
	var r := float(p._cfg.get("raio", 0.1))
	p.collision_layer = 0
	p.collision_mask = 1
	p.mass = float(p._cfg.get("massa", 0.5))
	p.continuous_cd = true
	p.contact_monitor = true
	p.max_contacts_reported = 3
	var fis := PhysicsMaterial.new()
	fis.bounce = 0.28
	fis.friction = 0.9
	p.physics_material_override = fis
	p.angular_damp = 0.6
	var cs := CollisionShape3D.new()
	var e := SphereShape3D.new()
	e.radius = r
	cs.shape = e
	p.add_child(cs)
	p.add_child(visual)
	p_loja.add_child(p)
	p.global_position = de
	p._antes = de
	p.linear_velocity = vel
	if p_quem is Jogador:
		p.add_collision_exception_with(p_quem)
	if bool(p._cfg.get("frisbee", false)):
		p.angular_velocity = Vector3(0, 14, 0)
		p.angular_damp = 0.0
	else:
		p.angular_velocity = Vector3(randf_range(-9, -5), randf_range(-3, 3), randf_range(-3, 3))
	Perspectiva.marcar(visual, 1.3)
	p.body_entered.connect(p._bateu)
	return p


func _physics_process(delta: float) -> void:
	if _fim:
		return
	_t += delta
	_livre -= delta
	var agora := global_position
	if is_instance_valid(alvo) and (not _tocou or _t < 1.8):  # quicou na beirada e caiu no lugar: vale
		var p := Arremessaveis.ponto(alvo, item)
		var perto := PERTO * (1.5 if alvo is Cliente else 1.0)
		if Geometry3D.get_closest_point_to_segment(p, _antes, agora).distance_to(p) < perto and not alvo.is_in_group(Arremessaveis.GENTE):
			_encaixar(p)
			return
		# o alvo pode andar (cliente, ladrão): puxa um pouco pro lado certo, sem mudar a altura do voo
		var falta := (p - agora) * Vector3(1, 0, 1) if not _tocou else Vector3.ZERO
		var v := linear_velocity * Vector3(1, 0, 1)
		if falta.length() > 0.05 and v.length() > 0.5:
			var novo := v.lerp(falta.normalized() * v.length(), minf(1.0, (9.0 if alvo.is_in_group(Arremessaveis.GENTE) else 5.0) * delta))
			linear_velocity = Vector3(novo.x, linear_velocity.y, novo.z)
	if alvo == null and bool(_cfg.get("cesta", false)) and linear_velocity.y < 0.0:  # sem mira travada também vale: entrou, entrou
		for c: LixeiraPraia in get_tree().get_nodes_in_group(LixeiraPraia.GRUPO):
			if c.passou_na_boca(_antes, agora) and c.aceita_arremesso(item):
				alvo = c
				_encaixar(c.ponto_de_encaixe(item))
				return
	if _livre <= 0.0 and linear_velocity.length() > 1.6:
		var g := _gente_no_caminho(_antes, agora)
		if g != null:
			_acertar(g)
	_antes = agora
	if agora.y < -4.0 or _t > VIDA:
		_cair()
		return
	if _tocou:
		_parado = _parado + delta if linear_velocity.length() < 0.5 else 0.0
		if _parado > 0.12 or _t > 3.5:
			_cair()


func _gente_no_caminho(a: Vector3, b: Vector3) -> Node3D:
	var r := 0.36 + float(_cfg.get("raio", 0.1))
	for c in Pancada.todos(loja):
		if c == quem or (is_instance_valid(alvo) and not alvo.is_in_group(Arremessaveis.GENTE)):
			continue  # com alvo travado, o lançamento passa por cima da fila
		var pe: Vector3 = (c as Node3D).global_position
		var alto := 0.95 if c.get("sentado") == true or c.get("crianca") == true else 1.5
		var p := Geometry3D.get_closest_points_between_segments(a, b, pe, pe + Vector3(0, alto, 0))
		if p[0].distance_to(p[1]) < r + (0.16 if c == alvo else 0.0):  # quem estava na mira: não precisa ser no meio
			return c
	return null


func _acertar(g: Node3D) -> void:
	_livre = 0.6
	var forca := float(_cfg.get("susto", 0.5)) * clampf(linear_velocity.length() / 8.0, 0.5, 1.8)
	var de := linear_velocity
	linear_velocity = Vector3(-de.x * 0.15, 1.6, -de.z * 0.15)
	_tocou = true
	alvo = null
	Visuais.tocar_em("caixa_batendo", global_position, -4.0, 1.2)
	Pancada.em(loja, g, item, de, forca, quem)
	terminou.emit("acertou")
	if str(_cfg.get("cai", "")) == "derrama":
		_cair()


func _bateu(no: Node) -> void:
	if _fim:
		return
	if no == alvo and not no is Cliente:  # encostou na própria estação: o resto é com ela
		_encaixar.call_deferred(Arremessaveis.ponto(alvo, item))
		return
	var v := linear_velocity.length()
	if not _tocou:
		Visuais.tocar_em("bola_quica" if v > 3.0 else "pegar", global_position, -8.0, randf_range(0.8, 1.1))
	_tocou = true
	if str(_cfg.get("cai", "")) in ["derrama", "quebra"]:
		_cair.call_deferred()


func _encaixar(p: Vector3) -> void:
	if _fim or not is_instance_valid(alvo):
		return
	_fim = true
	freeze = true
	var no := alvo
	var sobra := Arremessaveis.entregar(loja, no, item, p, quem)
	if sobra.is_empty():
		Visuais.tocar_em("encaixe_perfeito", p, -3.0)
		Efeitos.brilho(loja, p + Vector3(0, 0.1, 0))
		if quem is Jogador:
			loja.arremesso.acertou(no, item, p)
		terminou.emit("encaixou")
	else:
		item = sobra
		ItemSolto.largar(loja, item, _soltar_visual(), _chao(p), rotation.y)
		terminou.emit("caiu")
	queue_free()


func _soltar_visual() -> Array:
	var v := get_child(1) as Node3D
	var filhos := v.get_children()
	for f in filhos:
		v.remove_child(f)
	return filhos


## O chão ou tampo logo abaixo.
func _chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.25, 0), p + Vector3(0, -8, 0), 1)
	q.exclude = [get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() else Vector3(p.x, loja.altura_do_chao(p), p.z)


func _cair() -> void:
	if _fim:
		return
	_fim = true
	freeze = true
	var p := _chao(global_position)
	var dentro: bool = loja.retangulo_lote().has_point(Vector2(p.x, p.z))
	match str(_cfg.get("cai", "fica")):
		"derrama":
			Efeitos.rajada(loja, p + Vector3(0, 0.1, 0), Color("#8A4B2A"), 18, 0.06, 2.2)
			Visuais.tocar_em("ingrediente_agua", p, -2.0)
			if dentro:
				loja.sujar(p, "mancha" if Ferramentas.tem("spray_limpeza") else "sujeira")
			terminou.emit("derramou")
		"quebra":
			Efeitos.rajada(loja, p + Vector3(0, 0.1, 0), Color("#F4F1EA"), 20, 0.07, 2.8)
			Visuais.tocar_em("caramelo_quebra", p, 0.0)
			if dentro:
				loja.sujar(p)
			terminou.emit("quebrou")
		"areia":  # errou a lixeira da praia: volta a ser lixo no chão
			if loja is LojaQuiosque:
				(loja as LojaQuiosque).areia.soltar(p, str(item.get("qual", "")))
			else:
				ItemSolto.largar(loja, item, _soltar_visual(), p, rotation.y)
			terminou.emit("caiu")
		"caixa":  # a do fornecedor volta a ser caixa de entrega: nada se perde
			loja.entregas.criar_caixa(Entregas.PREFIXO_MERC + str(item.get("id", "")), p + Vector3(0, 0.4, 0), Vector3.ZERO)
			terminou.emit("caiu")
		_:
			if str(item.get("tipo", "")) == "saco_lixo" and loja.saco_foi_embora(p):
				Eventos.avisar(Dados.t("aviso_lixo_fora"), "bom")
				Efeitos.poeira(loja, p)
			else:
				ItemSolto.largar(loja, item, _soltar_visual(), p, rotation.y)
			terminou.emit("caiu")
	queue_free()
