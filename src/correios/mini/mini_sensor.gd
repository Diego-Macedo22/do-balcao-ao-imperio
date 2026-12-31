class_name MiniSensor
extends MiniCorreio
## A manutenção do desviador automático: duas lentes empoeiradas pra esfregar. Quanto mais sujo, mais poeira.

const RAIO := 0.115

var _poeira: Array = []  # [[nó, quanto falta], ...]
var _antes := Vector3.INF
var _total := 0


func comecar() -> void:
	for s in [-1.0, 1.0]:
		var c: Vector3 = centro() + Vector3(0.17 * s, 0, 0)
		add_child(Forma.cilindro(RAIO + 0.022, 0.03, Color("#4A5560"), c + Vector3(0, 0.012, 0), 0.5))
		add_child(Forma.cilindro(RAIO, 0.012, Color("#2F6F7E"), c + Vector3(0, 0.03, 0), 0.9))
		add_child(Forma.cilindro(RAIO * 0.45, 0.004, Color("#12313A"), c + Vector3(0, 0.038, 0), 0.9))
		add_child(Forma.cilindro(RAIO * 0.14, 0.004, Color("#E8F5FB"), c + Vector3(0.03, 0.042, -0.035), 0.9))
		for i in 5 + roundi(5.0 * float(pacote.get("sujeira", 0.5))):
			var a: float = i * 2.4 + s
			var r: float = RAIO * 0.86 * sqrt((i + 0.5) / 10.0)
			var g := Forma.esfera(0.03 + 0.008 * (i % 3), Color("#B9A98C").darkened(0.06 * (i % 3)), c + Vector3(cos(a) * r, 0.042, sin(a) * r))
			g.scale.y = 0.22
			add_child(g)
			_poeira.append([g, 1.0])
	_total = _poeira.size()


func progresso() -> float:
	return 1.0 - float(_poeira.size()) / maxf(_total, 1.0)


func andar(_delta: float) -> void:
	if terminou:
		return
	if not apertado:
		_antes = Vector3.INF
		return
	var passo_ := ponta.distance_to(_antes) if _antes.is_finite() else 0.0
	_antes = ponta
	for x: Array in _poeira.duplicate():
		if perto((x[0] as Node3D).position, 0.062):
			x[1] -= passo_ * 9.0
			(x[0] as Node3D).scale = Vector3(maxf(x[1], 0.2), 0.22, maxf(x[1], 0.2))
			if x[1] <= 0.0:
				_poeira.erase(x)
				Efeitos.rajada(self, (x[0] as Node3D).position, Color("#D9CDB4"), 3, 0.012, 0.5)
				(x[0] as Node3D).queue_free()
				Visuais.tocar("pop_ui", -14.0, 1.3 + 0.05 * (_total - _poeira.size()))
	if _poeira.is_empty():
		recado("✨", centro() + Vector3(0, 0.1, 0), cor_nota("perfeito"), 80)
		fim(nota_por(9.0), 0.8)


func demo() -> Array:
	var c := centro()
	return demo_passar([c + Vector3(-0.25, 0, -0.05), c + Vector3(-0.08, 0, 0.05), c + Vector3(0.08, 0, -0.05), c + Vector3(0.25, 0, 0.05)], 1.6)


func gesto() -> Array:
	return []
