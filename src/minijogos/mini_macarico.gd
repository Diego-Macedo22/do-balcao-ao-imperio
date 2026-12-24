class_name MiniMacarico
extends MiniMundo
## Maçarico: derreter o açúcar (ou gratinar o queijo) até dourar por inteiro, sem parar num ponto só, que queima.

var _q: Array = []
var _dentro: Array = []
var _disco: MeshInstance3D
var _mao: Node3D
var _chama: MeshInstance3D
var _dourou := 0.0
var _queimou := 0.0
var _som := 0.0
var _avisou := false


func _y() -> float:
	return float(cfg["y"])


func _raio() -> float:
	return float(cfg["raio"])


func plano() -> float:
	return centro().y + _y()


func largura() -> float:
	return 0.32


func vista() -> Array:
	return [centro() + Vector3(0, _y() + 0.36, 0.22), centro() + Vector3(0, _y(), 0.0), 38.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - _raio(), c.z - _raio(), _raio() * 2, _raio() * 2)


func progresso() -> float:
	return _dourou


func texto_confirmar() -> String:
	return Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and _dourou >= 0.4


func acima_do_dedo() -> float:
	return 40.0


func comecar() -> void:
	cena()
	_q.resize(ArteComida.DISCO_N * ArteComida.DISCO_N)
	_q.fill(0.0)
	_dentro = ArteComida.disco_dentro()
	_disco = ArteComida.disco(_raio(), ArteComida.disco_textura(_q, _cor()), 0.2)
	_disco.position = centro() + Vector3(0, _y() + 0.001, 0)
	add_child(_disco)
	_mao = Node3D.new()
	var v := PratosMundo.peca("loja:macarico")
	# deitado à direita, com o bico (−Z do modelo) apontando pro prato: não tapa o que está queimando
	v.basis = Basis(Vector3.BACK, 1.0) * Basis(Vector3.UP, PI / 2.0)
	v.position = Vector3(0.188, 0.026, 0)
	_mao.add_child(v)
	var ch := CylinderMesh.new()
	ch.top_radius = 0.002
	ch.bottom_radius = 0.012
	ch.height = 0.046
	ch.radial_segments = 10
	_chama = marca(ch, Color("#6FC3FF", 0.75), 5)
	_chama.position = Vector3(0.011, 0.018, 0)
	_chama.rotation.z = -0.57
	_mao.add_child(_chama)
	add_child(_mao)


func _cor() -> Callable:
	return ArteComida.cor_calor.bind(cfg["cores"])


func andar(delta: float) -> void:
	_mao.visible = not terminou
	_mao.position = _mao.position.lerp(ponta, 1.0 - exp(-26.0 * delta))
	_chama.visible = apertado and not terminou
	_chama.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() / 26.0))
	if terminou or not apertado:
		return
	var p := Vector2(ponta.x - centro().x, ponta.z - centro().z)
	for k in _dentro:
		var d := p.distance_to(ArteComida.celula(k, _raio()))
		if d < 0.026:
			_q[k] = minf(_q[k] + delta * 2.1 * (1.0 - d / 0.026), 3.0)
	_som -= delta
	if _som <= 0.0:
		_som = 0.48
		Visuais.tocar("macarico", -6.0)
	if Engine.get_process_frames() % 2 != 0:
		return
	(_disco.material_override as StandardMaterial3D).albedo_texture = ArteComida.disco_textura(_q, _cor())
	_dourou = float(_dentro.filter(func(k): return _q[k] >= 0.6).size()) / _dentro.size()
	_queimou = float(_dentro.filter(func(k): return _q[k] >= 2.0).size()) / _dentro.size()
	if _queimou > 0.03 and not _avisou:
		_avisou = true
		recado(Dados.t("chef_grelha_queimou"), centro() + Vector3(0, _y() + 0.06, 0), Mira.COR_LONGE.lightened(0.3), 34)
	if _dourou >= 0.97:
		confirmar()


func confirmar() -> void:
	if terminou:
		return
	arte()["macarico"] = _q.map(func(q): return snappedf(q, 0.01))
	Visuais.tocar("caramelo_quebra", -5.0)
	nota_final(nota_de(clampf((_dourou - 0.4) / 0.5, 0.0, 1.0) - _queimou * 1.6))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_roda(centro() + Vector3(0, _y(), 0), _raio() * 0.6, 2.4)
