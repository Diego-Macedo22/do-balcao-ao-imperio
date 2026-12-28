class_name Atendimento
extends Node3D
## Atender por cima do balcão: quem está do lado de dentro, virado pro cliente, anota e entrega sem dar a volta.
## Não é alcance maior pra tudo: só vale cliente que quer serviço AGORA (Cliente.acao), com um balcão entre os
## dois, os dois encostados nele e sem parede no caminho. O resto continua no alcance de sempre.
## O nó desenha a marca de quem chama: o balcão tapa o pé do cliente, então a marca fica em cima da cabeça.

const FOLGA_JOGADOR := 1.05  # m do tampo até o centro de quem atende
const FOLGA_CLIENTE := 1.25  # m do tampo até o centro do cliente (o lugar da fila)
const LARGURA := 1.35  # m de lado: atende o cliente da frente, não o vizinho de três bancos
const SO_COM := ["", "bloquinho", "lanche", "bandeja"]  # com caixa, lixo ou dinheiro na mão não é hora de atender

var loja: Node
var _marca: Node3D
var _icone: Sprite3D
var _seta: MeshInstance3D
var _de: Cliente = null
var _t := 0.0


## O cliente que o jogador atende daqui, por cima do balcão; null se nenhum. `mira` = quanto precisa estar
## virado pra ele (cosseno).
static func cliente_do_outro_lado(loja: Node, j: Jogador, mira := 0.25) -> Cliente:
	if loja == null or not str(j.segurando.get("tipo", "")) in SO_COM:
		return null
	var frente := -j.global_basis.z
	var melhor: Cliente = null
	var menor := INF
	for c in _chamando(loja, j):
		var ate: Vector3 = (c.global_position - j.global_position) * Vector3(1, 0, 1)
		if ate.length() < 0.05 or frente.dot(ate.normalized()) < mira:
			continue
		if balcao_entre(loja, j.global_position, c.global_position) == null or _parede_entre(loja, j, c):
			continue
		var nota := ate.length() - frente.dot(ate.normalized())
		if nota < menor:
			menor = nota
			melhor = c
	return melhor


static func _chamando(loja: Node, j: Jogador) -> Array:
	var r := []
	var c: Cliente = loja.cliente_aguardando_anotacao()
	if c != null:
		r.append(c)
	if j.segura("lanche") or j.segura("bandeja"):
		for e in loja.esperando:
			if is_instance_valid(e) and (e as Cliente).assento.is_empty() and str(e.acao(j)) != "":
				r.append(e)
	return r


## O balcão que separa os dois pontos: um de cada lado do tampo, os dois encostados nele.
static func balcao_entre(loja: Node, a: Vector3, b: Vector3) -> ObjetoLoja:
	for o in loja.pecas:
		if not is_instance_valid(o) or str(Dados.peca(o.id_peca).get("papel", "")) != "balcao":
			continue
		var inv: Transform3D = o.global_transform.affine_inverse()
		var la := inv * a
		var lb := inv * b
		var meia: Vector3 = o.tamanho / 2.0
		if signf(la.z) == signf(lb.z) or absf(la.y) > 1.0 or absf(la.x - lb.x) > LARGURA:
			continue
		# onde a linha entre os dois cruza o tampo
		var x := lerpf(la.x, lb.x, absf(la.z) / maxf(absf(la.z) + absf(lb.z), 0.01))
		if absf(x) > meia.x + 0.05:
			continue
		if absf(la.z) <= meia.z + FOLGA_JOGADOR and absf(lb.z) <= meia.z + FOLGA_CLIENTE:
			return o
	return null


## Parede (não móvel) entre os dois, na altura do peito.
static func _parede_entre(loja: Node, j: Jogador, c: Cliente) -> bool:
	var q := PhysicsRayQueryParameters3D.create(j.global_position + Vector3(0, 1.25, 0), c.global_position + Vector3(0, 1.25, 0), 1)
	q.exclude = [j.get_rid(), c.get_rid()]
	var o := loja.get_world_3d().direct_space_state.intersect_ray(q).get("collider") as ObjetoLoja
	return o != null and ModoObra._eh_parede(o)


# --- A marca em cima da cabeça --------------------------------------------------------------

func _ready() -> void:
	name = "MarcaAtendimento"
	_marca = Node3D.new()
	add_child(_marca)
	_seta = MeshInstance3D.new()
	var cone := CylinderMesh.new()  # seta pra baixo
	cone.top_radius = 0.15
	cone.bottom_radius = 0.0
	cone.height = 0.2
	cone.radial_segments = 14
	_seta.mesh = cone
	_seta.material_override = _material()
	_seta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marca.add_child(_seta)
	_icone = Sprite3D.new()
	_icone.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icone.no_depth_test = true
	_icone.shaded = false
	_icone.render_priority = 7
	_icone.position.y = 0.36
	_marca.add_child(_icone)
	_marca.visible = false


## Freguês no balcão ou, sem ninguém lá, a turma que espera mesa ou já escolheu.
func _quem_chama() -> Cliente:
	var c: Cliente = loja.cliente_aguardando_anotacao()
	for g: GrupoMesa in loja.recepcao.grupos:
		if c == null and g.fase in ["esperando", "pedir"] and not g.grande_demais:
			c = g.lider()
	return c


func _material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Tema.DESTAQUE
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 6
	return m


## De cima: quem está chamando ganha a marca pequena; quem o botão vai atender, a grande e pulando.
func _process(delta: float) -> void:
	_t += delta
	var j: Jogador = loja.jogador
	var de_cima: bool = loja.camera_jogo != null and loja.camera_jogo.mandando()
	var escolhido := j.alvo as Cliente if j.acao_atual != "" and not j.acao_atual.begins_with("!") else null
	var c: Cliente = escolhido if escolhido != null else (_quem_chama() if de_cima else null)
	_marca.visible = de_cima and c != null and is_instance_valid(c)
	if not _marca.visible:
		_de = null
		return
	if c != _de:
		_de = c
		_t = 0.0
		_icone.texture = Visuais.icone("acao_servir" if c.estado == "esperando" else "bloquinho")
		if _icone.texture != null:
			_icone.pixel_size = 0.42 / maxf(1.0, float(_icone.texture.get_width()))
	var forte := escolhido != null
	var pulo := absf(sin(_t * 4.5)) * 0.12 if forte else 0.0
	_marca.global_position = c.global_position + Vector3(0, c.altura_da_marca() + pulo, 0)
	_marca.scale = Vector3.ONE * (1.25 if forte else 0.8)
	(_seta.material_override as StandardMaterial3D).albedo_color.a = 1.0 if forte else 0.55
	_icone.modulate.a = 1.0 if forte else 0.6
