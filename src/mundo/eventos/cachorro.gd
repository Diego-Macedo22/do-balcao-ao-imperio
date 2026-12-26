extends EventoVivo
## Um vira-lata entra correndo e passeia pelo salão. Cada carinho ele corre pra outro canto; no terceiro, vai embora feliz.

const RAPIDEZ := 2.7
var _dog: Node3D
var _rota: Array[Vector3] = []
var _para := 0.0
var _t := 0.0
var _toque: PontoToque


func comecar() -> void:
	_dog = Node3D.new()
	add_child(_dog)
	var m := Visuais._instanciar("res://assets/modelos/mundo/cachorro.glb")
	_dog.add_child(m)
	_dog.position = loja.porta_entrada + Vector3(0, 0, 1.0)
	_toque = PontoToque.criar(_dog, Vector3(1.0, 1.0, 1.2), Vector3(0, 0.4, 0), func(): return Dados.t("mv_ev_cachorro_acao"), _carinho)
	pino("evento_cachorro", Vector3(0, 1.15, 0), _dog).pixel_size = 0.0016
	_correr()


func _correr() -> void:
	var l := pontos_do_salao(1)
	if not l.is_empty():
		_rota = loja.caminho(_dog.position, l[0])


func _process(delta: float) -> void:
	_t += delta
	var m := _dog.get_child(0) as Node3D
	if _rota.is_empty():
		m.position.y = 0.0
		_para -= delta
		if _para <= 0.0:
			_para = 1.6
			_correr()
		return
	var d := (_rota[0] - _dog.position) * Vector3(1, 0, 1)
	if d.length() < 0.12:
		_rota.pop_front()
		return
	_dog.position += d.normalized() * minf(RAPIDEZ * delta, d.length())
	_dog.rotation.y = lerp_angle(_dog.rotation.y, atan2(d.x, d.z), minf(1.0, 10.0 * delta))
	if not Acesso.calma:
		m.position.y = absf(sin(_t * 11.0)) * 0.09


func _carinho(_j: Jogador) -> void:
	Efeitos.coracoes(mundo, _dog.position + Vector3(0, 0.9, 0))
	Visuais.tocar("pop_ui")
	_para = 0.8
	_correr()
	somar()


func alvo() -> Variant:
	return _dog.global_position
