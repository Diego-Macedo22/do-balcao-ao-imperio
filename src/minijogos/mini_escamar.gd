class_name MiniEscamar
extends MiniMundo
## Limpar o peixe na mesa: raspa do rabo pra cabeça, em passadas curtas (contra a escama ela salta; a favor, escorrega),
## e no fim um corte só por baixo, seguindo a linha. Quanto mais limpo, mais filé rende.

const C := 0.30
const COLUNAS := 9
const FILAS := 3

var especie := "tainha"
var _escamas: Array = []  # {no, limpa}
var _raspador: Node3D
var _antes := Vector3.INF
var _errou := 0.0
var _certo := 0.0
var _fase := "raspar"  # raspar, cortar
var _corte := 0.0
var _desvio := 0.0
var _linha: MeshInstance3D


func centro() -> Vector3:
	return Vector3(0.06, movel.tamanho.y, 0.04)


func plano() -> float:
	return centro().y + 0.05


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [centro() + Vector3(0, 0.5, 0.32), centro() + Vector3(0, 0.02, 0), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.2, centro().z - 0.09, 0.4, 0.2)


func acima_do_dedo() -> float:
	return 24.0


func titulo() -> String:
	return Dados.t("mini_escamar")


func dica() -> String:
	return Dados.t("mini_escamar_dica" if _fase == "raspar" else "mini_escamar_corte")


func progresso() -> float:
	return float(_escamas.filter(func(e): return e["limpa"]).size()) / maxf(_escamas.size(), 1.0) if _fase == "raspar" else _corte


func demo() -> Array:
	var c := centro() + Vector3(0, 0.05, 0)
	return demo_arrastar(c + Vector3(0.12, 0, 0), c + Vector3(-0.1, 0, 0), 0.8)


func comecar() -> void:
	var p := Pesca.modelo(especie)
	p.rotation.x = -PI / 2.0  # deitado de lado na tábua
	p.position = centro() + Vector3(0, 0.03, 0.04)
	add_child(p)
	for i in COLUNAS:
		for j in FILAS:
			var s := CylinderMesh.new()
			s.top_radius = 0.009
			s.bottom_radius = 0.011
			s.height = 0.003
			s.radial_segments = 7
			var no := LojaQuiosque._parte(s, Color("#DDE7EA").darkened(0.1 * ((i + j) % 2)), centro() + Vector3(-0.075 + 0.02 * i, 0.055 - 0.006 * absi(j - 1), -0.026 + 0.026 * j))
			no.rotation.z = -0.35
			add_child(no)
			_escamas.append({"no": no, "limpa": false})
	var b := BoxMesh.new()
	b.size = Vector3(0.2, 0.001, 0.003)
	_linha = marca(b, Color("#FFD23F"), 5)
	_linha.position = centro() + Vector3(-0.01, 0.055, 0.05)
	_linha.visible = false
	add_child(_linha)
	_raspador = Node3D.new()
	var f := PratosMundo.peca("loja:faca_sushi")
	f.rotation.y = PI / 2.0
	_raspador.add_child(f)
	add_child(_raspador)


func andar(delta: float) -> void:
	_raspador.position = _raspador.position.lerp(ponta + Vector3(0, 0.012 if apertado else 0.05, 0), 1.0 - exp(-26.0 * delta))
	if terminou:
		return
	if not apertado:
		_antes = Vector3.INF
		return
	var dx := 0.0 if _antes == Vector3.INF else ponta.x - _antes.x
	_antes = ponta
	if _fase == "cortar":
		if dx < 0.0 and absf(ponta.z - _linha.position.z) < 0.05:
			_corte = minf(1.0, _corte - dx / 0.2)
			_desvio = lerpf(_desvio, absf(ponta.z - _linha.position.z), 0.1)
		if _corte >= 1.0:
			Visuais.tocar("faca_corte_unico", -2.0)
			nota_final(nota_de(1.0 - clampf(_errou / maxf(_certo, 0.01), 0.0, 0.5) - _desvio * 12.0))
		return
	if absf(dx) < 0.0006:
		return
	for e: Dictionary in _escamas:
		if e["limpa"]:
			continue
		var no: Node3D = e["no"]
		if Vector2(no.position.x - ponta.x, no.position.z - ponta.z).length() > 0.024:
			continue
		if dx > 0.0:  # a favor da escama: escorrega e amassa a carne
			_errou += dx
			continue
		_certo += -dx
		e["limpa"] = true
		Visuais.tocar("faca_corte_unico", -20.0, 2.0)
		var tw := no.create_tween()
		tw.tween_property(no, "position", no.position + Vector3(randf_range(-0.08, 0.02), 0.07, randf_range(-0.06, 0.06)), 0.18)
		tw.tween_property(no, "scale", Vector3.ONE * 0.01, 0.12)
		tw.tween_callback(no.hide)
	if progresso() >= 0.96:
		_fase = "cortar"
		_linha.visible = true
		Visuais.tocar("sino_bancada", -10.0)
