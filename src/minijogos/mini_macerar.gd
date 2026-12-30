class_name MiniMacerar
extends MiniMundo
## Macerar no copo: segura pra erguer o pilão e solta no verde. Fraco não tira o suco; forte demais amarga a hortelã.
## A fruta solta a cor a cada batida boa.

const BOA := Vector2(0.45, 0.72)
const TEMPO := 0.85

var forca := 0.0
var _feitas := 0
var _pilao: Node3D
var _suco: MeshInstance3D
var _pedacos: Array = []
var _notas: Array = []
var _caindo := false


func plano() -> float:
	return centro().y + 0.1


func largura() -> float:
	return 0.34


func vista() -> Array:
	return [centro() + Vector3(0, 0.38, 0.34), centro() + Vector3(0, 0.07, 0), 40.0]


func teclas(_v: Vector2, _d: float) -> bool:
	return true


func progresso() -> float:
	return forca


func faixa_boa() -> Vector2:
	return BOA


func demo() -> Array:
	return demo_segurar(centro() + Vector3(0, 0.1, 0), TEMPO * 0.6)


func comecar() -> void:
	var copo := PratosMundo.peca("copo_alto")
	copo.position = centro()
	add_child(copo)
	for k in (cfg["itens"] as Array).size():
		var ing := str(cfg["itens"][k])
		gastar(ing)
		for i in 2:
			var v := PratosChef.modelo(ing)
			var c := Vitrine.caixa_de(v)
			v.scale *= 0.034 / maxf(maxf(c.size.x, c.size.z), 0.001)
			v.position = centro() + Vector3(0.012 * cos(k * 2.4 + i * 3.0), 0.014 + 0.012 * (k * 2 + i), 0.012 * sin(k * 2.4 + i * 3.0))
			v.rotation.y = k + i * 1.7
			add_child(v)
			_pedacos.append(v)
	_suco = PratosChef._disco(0.029, Color(str(cfg["cor"])), 0.15)
	_suco.position = centro() + Vector3(0, 0.012, 0)
	_suco.scale = Vector3(0.2, 1, 0.2)
	add_child(_suco)
	_pilao = Node3D.new()
	var cabo := CylinderMesh.new()
	cabo.top_radius = 0.008
	cabo.bottom_radius = 0.016
	cabo.height = 0.2
	_pilao.add_child(LojaQuiosque._parte(cabo, Color("#A9753F"), Vector3(0, 0.1, 0)))
	_pilao.position = centro() + Vector3(0, 0.12, 0)
	add_child(_pilao)


func apertar() -> void:
	if not _caindo and not terminou:
		forca = 0.0


func soltar() -> void:
	if _caindo or terminou or forca <= 0.02:
		return
	_caindo = true
	var f := forca
	var tw := _pilao.create_tween()
	tw.tween_property(_pilao, "position:y", centro().y + 0.03, 0.07).set_ease(Tween.EASE_IN)
	tw.tween_callback(_bateu.bind(f))
	tw.tween_property(_pilao, "position:y", centro().y + 0.12, 0.16)
	tw.tween_callback(func():
		_caindo = false
		forca = 0.0)


func _bateu(f: float) -> void:
	Visuais.tocar("colherada_prato", -6.0, 0.7 + 0.5 * f)
	if f < BOA.x:
		recado(texto("_fraco"), centro() + Vector3(0, 0.22, 0), Color("#FFF8EE"), 30)
		return  # não conta: é só bater de novo
	_feitas += 1
	_notas.append("perfeito" if f <= BOA.y else ("bom" if f < 0.88 else "torto"))
	if f > BOA.y:
		recado(texto("_forte"), centro() + Vector3(0, 0.22, 0), cor_nota(_notas[-1]), 30)
	var k := float(_feitas) / int(cfg["batidas"])
	for p: Node3D in _pedacos:
		p.scale *= Vector3(1.03, 0.82, 1.03)
		p.position.y = lerpf(p.position.y, centro().y + 0.012, 0.3)
	_suco.scale = Vector3(0.2 + 0.8 * k, 1, 0.2 + 0.8 * k)
	_suco.position.y = centro().y + 0.012 + 0.03 * k
	if _feitas >= int(cfg["batidas"]):
		nota_final(media(_notas))


func andar(delta: float) -> void:
	if apertado and not _caindo and not terminou:
		forca = minf(1.0, forca + delta / TEMPO)
		_pilao.position.y = centro().y + 0.12 + 0.08 * forca
		if forca >= 1.0:
			apertado = false
			soltar()
