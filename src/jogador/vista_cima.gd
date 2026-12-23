class_name VistaCima
extends Node3D
## O jogo visto de cima, com a câmera inclinada (pedido do Diego, 23/12): é a outra forma de jogar, além
## da primeira pessoa. Troca na hora (tecla C, botão Vista no celular ou pausa) e a escolha vai pro save.
##
## Os "olhos" do jogador (Jogador.camera) continuam existindo e mandando em tudo (mira, soltar, colocar
## móvel): aqui eles só miram sozinhos no que estiver mais perto, à frente. Por isso nenhuma estação
## precisa saber em que vista o jogo está.
## Teto e andar de cima somem só pra esta câmera (camada de desenho própria): luz e sombra não mudam.
## No modo obra e na moto a vista dá licença sozinha e depois volta.

const INCLINACAO := deg_to_rad(57.0)
const FOV := 38.0
const ZOOM_MIN := 6.0
const ZOOM_MAX := 22.0
const PAREDE_BAIXA := 0.28  # igual ao modo obra
const CAMADA_TETO := 1 << 19  # camada de desenho que esta câmera não vê
const TUDO := 0xFFFFF
const TEMPO_ENTRADA := 0.45
const MAO_PRIMEIRA := Vector3(0.32, -0.34, -0.55)  # presa nos olhos
const MAO_CIMA := Vector3(0.56, 0.72, -0.3)  # presa no corpo, do lado: de costas também dá pra ver
const TAMANHO_MAO := 1.35  # o que está na mão aparece maior: de longe some
const CORPO_VAZADO := 0.68  # transparência do boneco quando ele tampa o que vai usar
const OLHAR_SEM_ALVO := -0.62  # alcança o tampo de uma mesa ou bancada logo à frente
const ALCANCE_PECA := 1.15  # até a beirada do móvel
const ALCANCE_PESSOA := 2.2  # cliente do outro lado do balcão
const ALCANCE_COISA := 1.6  # coisas soltas: sujeira, dinheiro, caixa...
const COR_ANEL := Color("#E4572E")

var loja: Loja
var ligada := false  # a escolha do jogador
var ativa := false  # ligada e valendo agora (não está no modo obra nem na moto)
var cam: Camera3D
var distancia := 12.0

var _centro := Vector3.ZERO
var _dist_livre := 12.0  # encurta se tiver prédio entre você e a câmera
var _vazado := 0.0
var _entrada := 1.0  # 0 → 1: a câmera sai dos olhos e sobe
var _corpo: Node3D
var _chapeu: Node3D
var _chapeu_id := "?"
var _animador: AnimationPlayer
var _anim := ""
var _anel: MeshInstance3D
var _ouvido: AudioListener3D
var _conferir_em := 0.0
var _paredes := {}  # visual -> altura (escala y) original
var _esfera := SphereShape3D.new()
var _quadro := 0
var _alvo: Node = null
var _alvo_peca: Node3D = null  # onde mirar (a mesa, quando o alvo é quem espera nela)
var _movel: ObjetoLoja = null
var _realce: StandardMaterial3D
var _realcados: Array = []
var _realce_id := 0


func _ready() -> void:
	name = "VistaCima"
	cam = Camera3D.new()
	cam.fov = FOV
	cam.far = 600.0
	add_child(cam)
	_esfera.radius = 2.5
	_realce = StandardMaterial3D.new()
	_realce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_realce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_realce.albedo_color = Color(1.0, 0.93, 0.7, 0.2)


func _j() -> Jogador:
	return loja.jogador


func ligar(sim: bool) -> void:
	ligada = sim
	sincronizar()


## Entra ou sai conforme a escolha e o que está acontecendo.
func sincronizar() -> void:
	var quer := ligada and loja.modo_obra == null and _j().moto == null
	if quer == ativa:
		return
	ativa = quer
	if quer:
		_entrar()
	else:
		_sair()
	if loja.hud != null and not loja.tem_tela_aberta():
		loja.hud.mostrar_controles(true)  # mira, dicas e textos de cada vista


func _entrar() -> void:
	var j := _j()
	_montar_corpo()
	_corpo.visible = true
	_anel.visible = true
	j.mao.reparent(j, false)
	j.mao_base = MAO_CIMA
	j.mao.scale = Vector3.ONE * TAMANHO_MAO
	_centro = j.global_position
	_entrada = 0.0
	_conferir_em = 0.0
	_conferir()
	_posicionar(0.0)
	cam.current = true
	_ouvido.make_current()


func _sair() -> void:
	var j := _j()
	_realcar(null)
	_alvo = null
	_movel = null
	for v in _paredes:
		if is_instance_valid(v):
			(v as Node3D).scale.y = _paredes[v]
	_paredes.clear()
	_corpo.visible = false
	_anel.visible = false
	j.mao.reparent(j.camera, false)
	j.mao.visible = true
	j.mao_base = MAO_PRIMEIRA
	j.mao.scale = Vector3.ONE
	j.camera.rotation = Vector3(j._pitch, 0, 0)
	_ouvido.clear_current()
	if cam.current:
		j.camera.current = true


# --- Você, visto de fora -----------------------------------------------------------------

func _montar_corpo() -> void:
	var j := _j()
	if _corpo == null:
		var sexo := "m" if Jogo.personagem == "masculino" else "f"
		_corpo = Visuais.modelo("personagem", Jogo.modelo_funcionario("cozinheiro", sexo), "", Vector3(0.6, 1.6, 0.6),
			{"forma": "capsula", "cor": Color("#F4E6D0")})
		_corpo.name = "CorpoJogador"
		j.add_child(_corpo)
		var ap := _corpo.find_children("*", "AnimationPlayer", true, false)
		_animador = ap[0] if not ap.is_empty() else null
		_anel = MeshInstance3D.new()  # pra achar você no meio dos funcionários
		var t := TorusMesh.new()
		t.inner_radius = 0.4
		t.outer_radius = 0.47
		t.rings = 32
		t.ring_segments = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = COR_ANEL
		t.material = m
		_anel.mesh = t
		_anel.scale.y = 0.15
		_anel.position.y = 0.02
		_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.add_child(_anel)
		_ouvido = AudioListener3D.new()  # os sons com lugar são ouvidos de onde você está, não da câmera
		_ouvido.position.y = 1.35
		j.add_child(_ouvido)
	if _chapeu_id != Jogo.chapeu:
		_chapeu_id = Jogo.chapeu
		if _chapeu != null:
			_chapeu.queue_free()
		_chapeu = RetratoChef.vestir(_corpo, _chapeu_id)


func _animar(velocidade: float) -> void:
	var quer := "andando" if velocidade > 0.3 else ("parado" if _j().mao_vazia() else "segurando")
	if quer != _anim:
		_anim = quer
		Visuais.animar(_corpo, quer)
	if _animador != null:
		_animador.speed_scale = clampf(velocidade / 1.9, 0.7, 2.0) if quer == "andando" else 1.0


# --- Andar: pra cima na tela é pra cima no mapa ----------------------------------------------

func direcao(entrada: Vector2) -> Vector3:
	return Vector3(entrada.x, 0.0, entrada.y)


func virar(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.08:
		var j := _j()
		j.rotation.y = lerp_angle(j.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-14.0 * delta))


func aproximar(fator: float) -> void:
	distancia = clampf(distancia * fator, ZOOM_MIN, ZOOM_MAX)


func _unhandled_input(e: InputEvent) -> void:
	if not ativa or _j().bloqueado or not e is InputEventMouseButton or not e.is_pressed():
		return
	match (e as InputEventMouseButton).button_index:
		MOUSE_BUTTON_WHEEL_UP:
			aproximar(0.9)
		MOUSE_BUTTON_WHEEL_DOWN:
			aproximar(1.0 / 0.9)


# --- Câmera ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	sincronizar()
	if not ativa:
		return
	_conferir_em -= delta
	if _conferir_em <= 0.0:
		_conferir_em = 0.2
		_conferir()
	for v in _paredes:
		if is_instance_valid(v):
			var no := v as Node3D
			no.scale.y = lerpf(no.scale.y, float(_paredes[v]) * float(no.get_meta("vista_fator", 1.0)), 1.0 - exp(-12.0 * delta))
	_posicionar(delta)
	# na câmera de perto da bancada, o corpo e a mão não entram na frente
	_corpo.visible = cam.current
	_anel.visible = cam.current
	_j().mao.visible = cam.current
	_animar(Vector2(_j().velocity.x, _j().velocity.z).length())
	_vazar(delta)


## O boneco fica meio transparente quando está na frente (na tela) do que ele vai usar.
func _vazar(delta: float) -> void:
	var quer := 0.0
	if is_instance_valid(_alvo) and is_instance_valid(_alvo_peca) and not _alvo is Cliente:
		var d := _ponto(_alvo_peca) - _j().global_position
		if d.z < -0.2 and absf(d.x) < 0.8:
			quer = CORPO_VAZADO
	elif _j().segura("movel") and _j().global_transform.basis.z.z > 0.6:
		quer = CORPO_VAZADO  # o móvel que está colocando fica logo ali atrás
	if is_equal_approx(quer, _vazado):
		return
	_vazado = move_toward(_vazado, quer, delta * 4.0)
	for g in _corpo.find_children("*", "MeshInstance3D", true, false):
		_material_vazado(g)


## Cada material do boneco tem uma cópia translúcida (GeometryInstance3D.transparency não vale no
## gl_compatibility, que é o do celular). Inteiro, volta o material original.
func _material_vazado(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var chave := "vista_material_%d" % s
		if not mi.has_meta(chave):
			var original := mi.get_active_material(s) as BaseMaterial3D
			if original == null:
				continue
			var copia := original.duplicate() as BaseMaterial3D
			copia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			mi.set_meta(chave, [mi.get_surface_override_material(s), copia, original.albedo_color.a])
		var m: Array = mi.get_meta(chave)
		(m[1] as BaseMaterial3D).albedo_color.a = float(m[2]) * (1.0 - _vazado)
		mi.set_surface_override_material(s, m[1] if _vazado > 0.0 else m[0])


## Até onde a câmera pode ir sem entrar num prédio (só na rua: a loja vira casinha de boneca).
func _distancia_livre(foco: Vector3, para: Vector3) -> float:
	if loja.retangulo_lote().grow(0.3).has_point(Vector2(foco.x, foco.z)):
		return distancia
	var q := PhysicsRayQueryParameters3D.create(foco, foco + para * distancia, 1)
	var fora: Array[RID] = [_j().get_rid()]
	for i in 6:
		q.exclude = fora
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return distancia
		if not hit["collider"] is ObjetoLoja:
			return clampf(foco.distance_to(hit["position"]) - 0.4, 3.0, distancia)
		fora.append((hit["collider"] as CollisionObject3D).get_rid())
	return distancia


func _posicionar(delta: float) -> void:
	var j := _j()
	_centro = _centro.lerp(j.global_position, 1.0 - exp(-9.0 * delta))
	var foco := _centro + Vector3(0, 0.5, 0)
	var para := Vector3(0, sin(INCLINACAO), cos(INCLINACAO))
	_dist_livre = lerpf(_dist_livre, _distancia_livre(foco, para), 1.0 - exp(-8.0 * delta))
	var xf := Transform3D(Basis(), foco + para * _dist_livre).looking_at(foco)
	if _entrada < 1.0:
		_entrada = minf(1.0, _entrada + delta / TEMPO_ENTRADA)
		var olhos := j.camera.global_transform
		xf = olhos.interpolate_with(xf, ease(_entrada, -2.2))
	cam.global_transform = xf


# --- Casinha de boneca: sem teto, e as paredes que tampam a vista ficam baixas --------------------

func _conferir() -> void:
	_montar_corpo()
	var p := _j().global_position
	var em_cima := loja.chao_em(p) > 0.0
	var dentro := loja.retangulo_lote().grow(0.3).has_point(Vector2(p.x, p.z))
	cam.cull_mask = TUDO if em_cima else TUDO & ~CAMADA_TETO
	if loja.teto != null:
		_camada(loja.teto, true)
	for o in loja.pecas:
		if not is_instance_valid(o) or o.visual == null:
			continue
		var no_alto: bool = o.position.y >= 2.5
		if ModoObra._eh_parede(o):
			_camada(o.visual, no_alto)
			# fundo e lados não tampam nada: ficam inteiros, com o papel de parede e os quadros
			var inteira: bool = o.id_peca in ["parede_fundo", "parede_esquerda", "parede_direita"] and dentro
			_abaixar(o.visual, 1.0 if inteira or (em_cima and not no_alto) else PAREDE_BAIXA)
			continue
		if o == loja.porta:
			_camada(o.visual, o.visual.scale.y < 0.5)  # aberta, a porta de enrolar ficaria flutuando lá no alto
			continue
		var cat := Dados.peca(o.id_peca)
		var pendurada := float(cat.get("elevar", 0.0)) >= 1.9
		var solta: bool = cat.get("na_parede", false) and not (dentro and _em_parede_inteira(o.position))
		_camada(o.visual, no_alto or pendurada or solta)


func _em_parede_inteira(p: Vector3) -> bool:
	var r := loja.retangulo_lote()
	return minf(p.z - r.position.y, minf(p.x - r.position.x, r.end.x - p.x)) < 0.45


func _abaixar(visual: Node3D, fator: float) -> void:
	if not _paredes.has(visual):
		_paredes[visual] = visual.scale.y
	visual.set_meta("vista_fator", fator)


## Põe (ou tira) o desenho na camada que esta câmera não vê. As outras câmeras veem todas.
func _camada(raiz: Node3D, teto: bool) -> void:
	if bool(raiz.get_meta("vista_teto", false)) == teto:
		return
	raiz.set_meta("vista_teto", teto)
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).layers = CAMADA_TETO if teto else 1


# --- Mira automática ------------------------------------------------------------------------

## Vira os olhos pro que está mais perto, à frente. Devolve [alvo do botão de ação, móvel que dá pra mover].
func mirar() -> Array:
	var j := _j()
	_quadro += 1
	# o alvo pode sumir de um quadro pro outro (cliente que foi embora, sujeira limpa)
	if _quadro % 4 == 0 or (is_instance_valid(_alvo) and _alvo.is_queued_for_deletion()):
		_buscar()
	if not is_instance_valid(_alvo) or not is_instance_valid(_alvo_peca):
		_alvo = null
		_alvo_peca = null
	if not is_instance_valid(_movel):
		_movel = null
	if _alvo != null:
		_olhar_para(_ponto(_alvo_peca))
	else:
		olhar_a_frente()
	_realcar(_alvo if cam.current else null)
	return [_alvo, _movel if j.mao_vazia() else null]


func olhar_a_frente() -> void:
	_j().camera.rotation = Vector3(OLHAR_SEM_ALVO, 0, 0)


## Sem alvo nenhum (tela aberta, carregando móvel).
func largar_alvo() -> void:
	_alvo = null
	_alvo_peca = null
	_realcar(null)


func _olhar_para(p: Vector3) -> void:
	var olhos := _j().camera
	var d := p - olhos.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		olhos.look_at(p)


func _buscar() -> void:
	var j := _j()
	var espaco := j.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _esfera
	q.transform.origin = j.global_position + Vector3(0, 0.9, 0)
	q.collision_mask = 2 | Construcao.CAMADA_MOVEL
	q.collide_with_areas = true
	q.exclude = [j.get_rid()]
	var com_prato := j.segura("lanche") or j.segura("bandeja")
	var achados: Array = []  # [nota, alvo, onde mirar]
	var moveis: Array = []
	var vistos := {}
	for h in espaco.intersect_shape(q, 64):
		var col := h["collider"] as CollisionObject3D
		if col == null or vistos.has(col):
			continue
		vistos[col] = true
		var n := _nota(col)
		if n >= INF:
			continue
		var peca := col as ObjetoLoja
		if peca != null and com_prato and Superficie.tem(peca):
			# com o prato na mão, perto da mesa de quem espera sentado: põe na mesa
			var quem := loja.cliente_esperando_na_mesa(peca, int(j.segurando.get("numero", 0)))
			if quem != null:
				achados.append([n - 0.3, quem, peca])
		if col.collision_layer & 2:
			var no := j._interagivel_de(col)
			if no != null:
				achados.append([n - (0.2 if no == _alvo else 0.0), no, col])
		if peca != null and col.collision_layer & Construcao.CAMADA_MOVEL and not ModoObra._eh_parede(peca):
			moveis.append([n, peca])
	achados.sort_custom(func(a, b): return a[0] < b[0])
	moveis.sort_custom(func(a, b): return a[0] < b[0])
	_alvo = null
	_alvo_peca = null
	var dica: Array = []  # ação que começa com "!" (só dica): vale se não tiver nada melhor por perto
	for a in achados:
		if not dica.is_empty() and float(a[0]) > float(dica[0]) + 0.8:
			break
		if not _a_vista(a[2]):
			continue
		_olhar_para(_ponto(a[2]))  # estações com vários lugares (bicos, salgados) respondem pelo olhar
		var texto := str(a[1].acao(j))
		if texto == "":
			continue
		if texto.begins_with("!"):
			if dica.is_empty():
				dica = a
			continue
		_alvo = a[1]
		_alvo_peca = a[2]
		break
	if _alvo == null and not dica.is_empty():
		_alvo = dica[1]
		_alvo_peca = dica[2]
	_movel = null
	for m in moveis:
		if _a_vista(m[1]) and loja.construcao.acao_levantar(m[1]) != "":
			_movel = m[1]
			break


## Quanto menor, melhor: perto e à frente. INF = fora do alcance.
func _nota(col: CollisionObject3D) -> float:
	var j := _j()
	var p := _ponto(col, 0.0)
	var d := Vector2(p.x - j.global_position.x, p.z - j.global_position.z)
	var longe := d.length()
	var alcance := ALCANCE_COISA
	var extra := 0.0
	if col is ObjetoLoja:
		alcance = ALCANCE_PECA
		extra = 0.35  # aqui a distância é até a beirada, não até o meio
	elif j._interagivel_de(col) is Cliente:
		alcance = ALCANCE_PESSOA
	if longe > alcance or absf(p.y - j.global_position.y) > 2.6:
		return INF
	var frente := -j.global_transform.basis.z
	var lado := 1.0 - d.normalized().dot(Vector2(frente.x, frente.z)) if longe > 0.05 else 0.0
	if lado > 1.35 and longe > 0.5:
		return INF  # atrás de você
	return longe + extra + lado * 0.6


## Onde mirar: num móvel, o ponto do tampo mais perto do jogador (`dentro`: um pouco pra dentro da
## beirada); no resto, o meio da colisão.
func _ponto(no: Node3D, dentro := 0.22) -> Vector3:
	var o := no as ObjetoLoja
	if o == null:
		for f in no.get_children():
			if f is CollisionShape3D:
				return (f as CollisionShape3D).global_position
		return no.global_position
	var l := o.to_local(_j().global_position)
	var mx := maxf(0.0, o.tamanho.x / 2.0 - dentro)
	var mz := maxf(0.0, o.tamanho.z / 2.0 - dentro)
	return o.to_global(Vector3(clampf(l.x, -mx, mx), minf(o.tamanho.y, 1.3), clampf(l.z, -mz, mz)))


## Nada de usar a chapa do outro lado da parede: um raio por cima dos móveis só bate em parede.
func _a_vista(no: Node3D) -> bool:
	var j := _j()
	var y := loja.chao_em(j.global_position) + 1.95
	var de := Vector3(j.global_position.x, y, j.global_position.z)
	var ate := Vector3(no.global_position.x, y, no.global_position.z)
	if not no is ObjetoLoja:
		ate = de + (ate - de).limit_length(maxf(0.0, de.distance_to(ate) - 0.45))  # coisa no vão da janela de entrega
	if de.distance_to(ate) < 0.05:
		return true
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1)
	var fora: Array[RID] = [j.get_rid()]
	if no is CollisionObject3D:
		fora.append((no as CollisionObject3D).get_rid())
	q.exclude = fora
	return j.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## O que o botão vai usar fica mais claro: de cima não tem o pontinho da mira.
func _realcar(no: Node) -> void:
	var id := no.get_instance_id() if no != null else 0
	if id == _realce_id:
		return
	_realce_id = id
	for m in _realcados:
		if is_instance_valid(m):
			(m as MeshInstance3D).material_overlay = null
	_realcados.clear()
	if no == null:
		return
	for m in no.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = _realce
		_realcados.append(m)
