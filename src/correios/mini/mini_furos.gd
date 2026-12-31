class_name MiniFuros
extends MiniCorreio
## Encomenda viva precisa de ar: fazer os furos na tampa sem cutucar o passageiro, que passeia lá dentro. Caracol é lento, mas este corre.

const FUROS := 6
const LONGE := 0.062

var _furos: Array = []  # [posição, anel, feito]
var _bicho: Node3D
var _vai := Vector3.ZERO
var _pressa := 1.0


func comecar() -> void:
	paredes(0.11)
	_bicho = coisa(0.115)
	_bicho.position = centro() + Vector3(0.05, 0.004, 0.02)
	add_child(_bicho)
	add_child(Forma.caixa(Vector3(0.38, 0.003, 0.30), Color(0.84, 0.67, 0.46, 0.34), centro() + Vector3(0, 0.112, 0), 0.1))
	for i in FUROS:
		var p := centro() + Vector3((i % 3 - 1) * 0.118, 0.118, (i / 3 - 0.5) * 0.15)
		var a := anel(0.024, 0.005, Color("#FFD23F"))
		a.position = p
		add_child(a)
		_furos.append([p, a, false])
	_vai = _bicho.position


func plano() -> float:
	return centro().y + 0.11


func progresso() -> float:
	return float(_furos.filter(func(f): return f[2]).size()) / FUROS


func apertar() -> void:
	for f: Array in _furos:
		if f[2] or not perto(f[0], 0.05):
			continue
		if _perto_do_bicho(f[0]):
			errou(f[0], "cor_furo_ai")
			_pressa = 2.6  # susto
			Efeitos.pulinho(_bicho, 0.03)
			return
		f[2] = true
		(f[1] as Node3D).queue_free()
		var b := marca(CylinderMesh.new(), Color("#3A2618"), 3)
		(b.mesh as CylinderMesh).top_radius = 0.014
		(b.mesh as CylinderMesh).bottom_radius = 0.014
		(b.mesh as CylinderMesh).height = 0.002
		b.position = f[0]
		add_child(b)
		Visuais.tocar("pop_ui", -4.0, 0.7 + 0.1 * progresso())
		if progresso() >= 1.0:
			fez["furos"] = true
			recado(Dados.t("cor_furo_pronto"), centro() + Vector3(0, 0.24, 0), cor_nota("perfeito"), 46, 1.0)
			fim(nota_por(11.0), 0.9)
		return


func _perto_do_bicho(p: Vector3) -> bool:
	return Vector2(p.x - _bicho.position.x, p.z - _bicho.position.z).length() < LONGE


func andar(delta: float) -> void:
	if terminou:
		return
	var d := _vai - _bicho.position
	if d.length() < 0.01:
		_vai = centro() + Vector3(_rng.randf_range(-0.12, 0.12), 0.004, _rng.randf_range(-0.09, 0.09))
		return
	_pressa = move_toward(_pressa, 1.0, delta)
	_bicho.position += d.normalized() * minf(0.055 * _pressa * delta, d.length())
	_bicho.rotation.y = lerp_angle(_bicho.rotation.y, atan2(-d.z, d.x), minf(delta * 4.0, 1.0))


func demo() -> Array:
	return demo_toque(gesto()[0]) if progresso() == 0.0 and not gesto().is_empty() else []


## O furo mais longe do passageiro.
func gesto() -> Array:
	var r := []
	var longe := LONGE + 0.01
	for f: Array in _furos:
		var d := Vector2(f[0].x - _bicho.position.x, f[0].z - _bicho.position.z).length()
		if not f[2] and d > longe:
			longe = d
			r = [f[0], f[0]]
	return r
