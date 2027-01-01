class_name MiniVolume
extends MiniCorreio
## Base dos trabalhos em volta de uma encomenda grande, na calçada e no tamanho de verdade. O ponteiro do palco anda num plano; aqui o
## que vale é onde ele aparece na tela em cima da peça (`em_cima`), então dá pra tocar na quina de trás e no alto da geladeira.

const TOQUE := 0.075  # raio do toque, em alturas de tela
const VEL_TECLA := 0.55  # alturas de tela por segundo, no teclado

var _peca: Node3D
var _alvo_tecla: MeshInstance3D
var _cursor := Vector2.ZERO


func centro() -> Vector3:
	return Vector3(0, tamanho().y * 0.55, tamanho().z / 2.0)


func plano() -> float:
	return 0.02


func tapete() -> void:
	add_child(Forma.caixa(Vector3(tamanho().x + 0.9, 0.012, tamanho().z + 0.9), Color("#4E8580"), Vector3(0, 0.0, 0.1), 0.05))
	add_child(Forma.caixa(Vector3(tamanho().x + 0.8, 0.012, tamanho().z + 0.8), Color("#5F9893"), Vector3(0, 0.002, 0.1), 0.05))


## A medida da peça montada: a câmera não pula entre um passo e outro.
func tamanho() -> Vector3:
	return Volume.v3(Volume.item(pacote)["medida"])


func vista() -> Array:
	var t := tamanho()
	var longe := maxf(t.x * 0.95, t.y * 1.25) + 1.15
	return [Vector3(0, maxf(t.y + 0.55, 1.45), longe), Vector3(0, t.y * 0.40, 0.12), 44.0]


func largura() -> float:
	return tamanho().x + 1.0


## Como a peça está, com o que já se fez nesta visita.
func agora() -> Dictionary:
	return pacote.merged(fez, true)


func desenhar(extra: Dictionary = {}) -> void:
	if is_instance_valid(_peca):
		_peca.queue_free()
	_peca = Volume.visual(agora().merged(extra, true))
	add_child(_peca)
	move_child(_peca, 0)


# --- O ponteiro na tela -----------------------------------------------------------------------------

func cam() -> Camera3D:
	return get_viewport().get_camera_3d()


func na_tela(p: Vector3) -> Vector2:
	return cam().unproject_position(to_global(p)) / get_viewport().get_visible_rect().size.y


func em_cima(p: Vector3, raio := TOQUE) -> bool:
	return na_tela(p).distance_to(na_tela(ponta)) < raio


## O ponto do plano do ponteiro que aparece em cima de `p` (pro robô dos testes e pra mão que ensina).
func no_plano(p: Vector3) -> Vector3:
	var c := to_local(cam().global_position)
	var d := p - c
	return c + d * ((plano() - c.y) / minf(d.y, -0.02))


## Onde fica o que está na mão: no raio do ponteiro, um palmo na frente da peça.
func na_mao(recuo := 0.12) -> Vector3:
	var c := to_local(cam().global_position)
	return c + (ponta - c).normalized() * maxf(c.distance_to(Vector3(0, tamanho().y * 0.4, tamanho().z / 2.0)) - recuo, 0.5)


func teclas(v: Vector2, delta: float) -> bool:
	var tela := get_viewport().get_visible_rect().size
	if _alvo_tecla == null:
		_alvo_tecla = anel(0.05, 0.014, Color("#FFD23F"), 10)
		add_child(_alvo_tecla)
		_cursor = tela * 0.5
	_cursor = (_cursor + v * VEL_TECLA * tela.y * delta).clamp(Vector2(30, 90), tela - Vector2(30, 20))
	var de := to_local(cam().project_ray_origin(_cursor))
	var d := to_local(cam().project_ray_origin(_cursor) + cam().project_ray_normal(_cursor)) - de
	ponta = de + d * ((plano() - de.y) / minf(d.y, -0.01))
	return true


func _process(delta: float) -> void:
	super(delta)
	if _alvo_tecla != null:
		_alvo_tecla.visible = por_tecla and not terminou
		if _alvo_tecla.visible:
			_alvo_tecla.position = na_mao(0.3)
			_alvo_tecla.rotation.x = PI / 2.0 - 0.5


## Um anel de frente pra câmera, em volta de um ponto da peça.
func alvo(p: Vector3, raio: float, cor: Color) -> MeshInstance3D:
	var a := anel(raio, raio * 0.22, cor)
	add_child(a)
	a.position = p
	a.global_basis = cam().global_basis * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, 0.15, 1))
	return a


func aviso(t: String, p: Vector3, cor := Color("#FFF8EE"), tam := 46, dura := 1.0) -> void:
	recado(t, p, cor, tam, dura)
	var l := get_child(-1) as Label3D
	if l != null:
		l.pixel_size = 0.0022


func falhou(p: Vector3, chave: String) -> void:
	erros += 1
	Visuais.tocar("encaixe_torto", -4.0)
	aviso(Dados.t(chave), p + Vector3(0, 0.1, 0.1), cor_nota("torto"), 40)


func jogada() -> Array:
	var g := gesto()
	return [] if g.is_empty() else (["arrastar", g[0], g[1]] if g[0] != g[1] else ["tocar", g[0]])


func gesto() -> Array:
	return []
