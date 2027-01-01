class_name MentorLoja
extends Node3D
## Quem recebe o jogador na loja nova: anda até perto do que o passo pede, vira pra ele e comemora cada acerto. Não tem colisão
## nem ocupa lugar na fila. No fim se despede e sai pela porta.

const PASSO := 2.6  # m/s
const LONGE := 1.7  # m do que ele está mostrando

var loja: Loja
var ramo := ""
var _corpo: Node3D
var _rota: Array[Vector3] = []
var _onde := Vector3.INF  # o que está mostrando
var _festa := 0.0
var _indo_embora := false
var _t := 0.0


static func dados(p_ramo: String) -> Dictionary:
	return TutorialVarejo.plano(p_ramo).get("mentor", {})


static func corpo(p_ramo: String) -> Node3D:
	var m := dados(p_ramo)
	var c := Aparencia.boneco(str(m["corpo"]), m["ap"])
	Acessorios.por_chapeu(c, str(m.get("chapeu", "")))
	return c


## O busto dele pro cartão (Vitrine.fotos).
static func da_foto(p_ramo: String) -> Node3D:
	var r := Node3D.new()
	var c := corpo(p_ramo)
	c.rotation.y += PI + 0.5
	r.add_child(c)
	r.set_meta("enquadra", AABB(Vector3(-0.38, 0.66, -0.2), Vector3(0.76, 0.84, 0.4)))
	return r


func _ready() -> void:
	name = "MentorLoja"
	_corpo = corpo(ramo)
	_corpo.scale *= Perspectiva.GENTE
	add_child(_corpo)
	_corpo.add_child(SombraContato.redonda(0.34))
	Visuais.animar(_corpo, "parado")


## Vai pra perto de `alvo` (do lado de cá, virado pro jogador).
func mostrar(alvo: Vector3) -> void:
	if _indo_embora or (_onde.is_finite() and Vector2(alvo.x - _onde.x, alvo.z - _onde.z).length() < 1.2):
		return
	_onde = alvo
	var lado := loja.jogador.global_position - alvo
	lado.y = 0
	lado = (lado.normalized() if lado.length() > 0.3 else Vector3.BACK).rotated(Vector3.UP, 0.9)
	_rota = loja.caminho(global_position, loja.ponto_livre_perto(Vector3(alvo.x, loja.jogador.global_position.y, alvo.z) + lado * LONGE))


func comemorar() -> void:
	_festa = 1.3
	if not Acesso.calma:
		Efeitos.pulinho(_corpo, 0.1)


func ir_embora() -> void:
	_indo_embora = true
	_festa = 0.0
	_rota = loja.caminho(global_position, loja.porta_entrada)
	_rota.append(loja.porta_entrada + Vector3(0, 0, 3.0))


func _process(delta: float) -> void:
	visible = loja.modo_obra == null
	_t += delta
	_festa -= delta
	if not _rota.is_empty() and _festa <= 0.0:
		var d := _rota[0] - global_position
		d.y = 0
		if d.length() < 0.12:
			_rota.pop_front()
		else:
			global_position += d.normalized() * minf(PASSO * delta, d.length())
			global_position.y = lerpf(global_position.y, _rota[0].y, minf(delta * 8.0, 1.0))
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(delta * 9.0, 1.0))
		Visuais.animar(_corpo, "andando")
		return
	if _indo_embora:
		queue_free()
		return
	var p := loja.jogador.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-p.x, -p.z), minf(delta * 6.0, 1.0))
	Visuais.animar(_corpo, "feliz" if _festa > 0.0 else "parado")
