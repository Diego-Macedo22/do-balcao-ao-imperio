class_name SombraContato
extends Node3D
## Sombra de contato: um tapetinho escuro e macio embaixo de cada móvel, parede e pessoa. As lâmpadas não
## fazem sombra (custaria caro no celular) e, sem isto, tudo parece flutuar.
## Cada sombra é só um ponto com medida; quem desenha é a `Prancha` da loja, todas num draw call só.

const COR := Color(0.16, 0.09, 0.05)  # marrom quente, nunca preto
const ALTURA := 0.012  # acima do piso (e das áreas de piso da obra, que sobem 3 mm cada)
const GRUPO := "sombra_contato"

const PRANCHAS := "pranchas_sombra"
var _prancha: Prancha
var _indice := -1

var base := Vector2.ONE  # tamanho do miolo (m)
var borda := 0.16  # em quantos metros some pra fora
var forca := 0.42  # 0 a 1


## Uma vaga por sombra visível no mesmo mundo. Não percorre as peças imóveis a cada quadro.
func _enter_tree() -> void:
	set_notify_transform(true)
	for p: Prancha in get_tree().get_nodes_in_group(PRANCHAS):
		if p.get_world_3d() == get_world_3d():
			_prancha = p
			_atualizar()
			break


func _exit_tree() -> void:
	if is_instance_valid(_prancha):
		_prancha.retirar(self)
	_prancha = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_atualizar()
	elif what == NOTIFICATION_TRANSFORM_CHANGED and _indice >= 0 and is_instance_valid(_prancha):
		_prancha.posicionar(self)


func _atualizar() -> void:
	if not is_instance_valid(_prancha):
		return
	if is_visible_in_tree():
		_prancha.incluir(self)
	else:
		_prancha.retirar(self)


## Sombra de um retângulo `base` (m), que some em `borda` metros pra fora. `forca` de 0 a 1.
static func caixa(p_base: Vector2, p_borda := 0.16, p_forca := 0.42) -> SombraContato:
	var s := SombraContato.new()
	s.name = "SombraContato"
	s.base = p_base
	s.borda = p_borda
	s.forca = p_forca
	s.position.y = ALTURA
	s.add_to_group(GRUPO)
	return s


## Sombra redonda (gente, vaso, banqueta).
static func redonda(p_raio: float, p_forca := 0.45) -> SombraContato:
	return caixa(Vector2.ZERO, p_raio, p_forca)


## A sombra certa pra uma peça da loja, ou null (piso, quadro na parede, coisa pequena em cima da mesa).
static func da_peca(tamanho: Vector3, opcoes: Dictionary) -> SombraContato:
	if float(opcoes.get("elevar", 0.0)) > 0.05 or tamanho.y < 0.12:
		return null
	if opcoes.has("ladrilho"):
		return caixa(Vector2(tamanho.x, tamanho.z), 0.34, 0.34) if tamanho.y > 1.0 else null  # parede
	var b := Vector2(tamanho.x, tamanho.z)
	if minf(b.x, b.y) < 0.12:
		return null
	return caixa(b * 0.94, clampf(tamanho.y * 0.16, 0.06, 0.2), 0.42)


## Desenha todas as sombras da loja numa MultiMesh. A conta da borda macia fica no shader.
class Prancha extends MultiMeshInstance3D:
	var _ativas: Array[SombraContato] = []

	func _ready() -> void:
		name = "SombrasDeContato"
		var q := PlaneMesh.new()
		q.size = Vector2.ONE
		var m := ShaderMaterial.new()
		m.shader = load("res://src/loja/sombra_contato.gdshader")
		m.set_shader_parameter("cor", SombraContato.COR)
		m.render_priority = -1  # antes dos vidros
		q.material = m
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = q
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 20, 80))
		add_to_group(PRANCHAS)
		for s: SombraContato in get_tree().get_nodes_in_group(SombraContato.GRUPO):
			if not is_instance_valid(s._prancha) and s.get_world_3d() == get_world_3d():
				s._prancha = self
				s._atualizar()

	func _exit_tree() -> void:
		for s in _ativas:
			s._indice = -1
			s._prancha = null
		_ativas.clear()
		request_ready()

	func incluir(s: SombraContato) -> void:
		if s._indice >= 0:
			return
		s._indice = _ativas.size()
		_ativas.append(s)
		if _ativas.size() > multimesh.instance_count:
			# Redimensionar apaga o buffer. Reenvia já, sem deixar o chão sem sombras por um quadro.
			multimesh.instance_count = maxi(32, multimesh.instance_count * 2)
			for outra in _ativas:
				_gravar(outra)
		else:
			_gravar(s)
		multimesh.visible_instance_count = _ativas.size()

	func retirar(s: SombraContato) -> void:
		if s._indice < 0:
			return
		var ultima: SombraContato = _ativas.pop_back()
		if ultima != s:
			ultima._indice = s._indice
			_ativas[s._indice] = ultima
			_gravar(ultima)
		s._indice = -1
		multimesh.visible_instance_count = _ativas.size()

	func _gravar(s: SombraContato) -> void:
		posicionar(s)
		var tam := s.base + Vector2.ONE * s.borda * 2.0
		multimesh.set_instance_custom_data(s._indice, Color(tam.x, tam.y, s.borda, s.forca))

	func posicionar(s: SombraContato) -> void:
		var tam := s.base + Vector2.ONE * s.borda * 2.0
		var t := s.global_transform
		multimesh.set_instance_transform(s._indice, Transform3D(t.basis * Basis.from_scale(Vector3(tam.x, 1, tam.y)), t.origin))
