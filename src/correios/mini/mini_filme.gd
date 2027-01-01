class_name MiniFilme
extends MiniVolume
## Enrolar a encomenda no filme plástico, de baixo pra cima: o rolo atravessa a faixa de ponta a ponta, sem correr. Puxado depressa
## demais ele rasga, e aquela volta começa de novo.

const CORRE := 4.4  # larguras por segundo: daí pra cima o filme rasga

var _faixas := 3
var _i := 0
var _de := 1.0  # o pedaço já coberto desta faixa (0 a 1 no comprimento)
var _ate := 0.0
var _tem := false
var _ant := 0.0
var _vel := 0.0
var _peles: Array = []
var _rolo: Node3D
var _marcas: Array = []


func _m() -> Vector3:
	return Volume.medida(agora().merged({"cinta": 0.0}, true))


func comecar() -> void:
	desenhar({"cinta": 0.0})
	_faixas = clampi(roundi(_m().y / 0.34), 2, 4)
	_rolo = Node3D.new()
	_rolo.add_child(Forma.cilindro(0.048, 0.26, Color("#DCEFF6"), Vector3.ZERO, 0.7))
	_rolo.add_child(Forma.cilindro(0.022, 0.38, Color("#C99A63"), Vector3.ZERO, 0.2))
	add_child(_rolo)
	_nova()


func _altura(k: int) -> float:
	return _m().y * (k + 0.5) / _faixas


func _ponto(t: float) -> Vector3:
	return Vector3((t - 0.5) * (_m().x + 0.06), _altura(mini(_i, _faixas - 1)), _m().z / 2.0 + 0.03)


func _nova() -> void:
	_tem = false
	_de = 1.0
	_ate = 0.0
	for a in _marcas:
		a.queue_free()
	_marcas = []
	if _i < _faixas:
		var lado := float(_i % 2)
		_marcas = [alvo(_ponto(lado), 0.06, Color("#F4793B")), alvo(_ponto(1.0 - lado), 0.06, Color("#FFD23F"))]
		_rolo.position = _ponto(lado) + Vector3(0, 0, 0.05)


func progresso() -> float:
	return (_i + (maxf(_ate - _de, 0.0) if _tem else 0.0)) / _faixas


func _onde() -> float:
	var a := na_tela(_ponto(0.0))
	var b := na_tela(_ponto(1.0))
	return (na_tela(ponta) - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001)


func _longe() -> float:
	return absf(na_tela(ponta).y - na_tela(_ponto(clampf(_onde(), 0.0, 1.0))).y)


func apertar() -> void:
	if terminou:
		return
	_ant = clampf(_onde(), 0.0, 1.0)
	_vel = 0.0
	if _longe() < 0.11:
		Visuais.tocar("pegar", -10.0)


func soltar() -> void:
	_vel = 0.0


func andar(delta: float) -> void:
	for k in _marcas.size():
		(_marcas[k] as Node3D).scale = Vector3.ONE * (1.0 + 0.08 * sin(tempo * 5.0 + k))
	if terminou or _i >= _faixas:
		return
	var t := clampf(_onde(), 0.0, 1.0)
	if not apertado or _longe() > 0.13:
		_ant = t
		_vel = 0.0
		return
	_rolo.position = _rolo.position.lerp(_ponto(t) + Vector3(0, 0, 0.05), minf(delta * 20.0, 1.0))
	_rolo.rotation.y += (t - _ant) * 14.0
	if not _tem:  # começa numa das pontas, pra filme prender
		if t > 0.16 and t < 0.84:
			_ant = t
			return
		_tem = true
		_de = t
		_ate = t
	_vel = lerpf(_vel, absf(t - _ant) / maxf(delta, 0.001), minf(delta * 9.0, 1.0))
	if _vel > CORRE:
		_rasgou()
		return
	if t <= _ate + 0.25 and t >= _de - 0.25:  # sem pular pedaço
		_de = minf(_de, t)
		_ate = maxf(_ate, t)
	if int(_ant * 9.0) != int(t * 9.0):
		Visuais.tocar("pop_ui", -14.0, 0.6 + 0.3 * progresso())
	_ant = t
	_pele()
	if _de < 0.05 and _ate > 0.95:
		_deu_a_volta()


func _pele() -> void:
	while _peles.size() <= _i:
		var n := Volume.filme(_m(), float(_peles.size()) / _faixas, float(_peles.size() + 1) / _faixas)
		add_child(n)
		_peles.append(n)
	var p: Node3D = _peles[_i]
	var k := maxf(_ate - _de, 0.01)
	p.scale.x = k
	p.position.x = ((_de + _ate) / 2.0 - 0.5) * _m().x


func _rasgou() -> void:
	if _peles.size() > _i:
		(_peles.pop_back() as Node3D).queue_free()
	apertado = false
	falhou(_ponto(0.5), "vol_filme_rasgou")
	_nova()


func _deu_a_volta() -> void:
	var p: Node3D = _peles[_i]
	p.scale.x = 1.0
	p.position.x = 0.0
	apertado = false
	Efeitos.pulinho(p, 0.01)
	Visuais.tocar("encaixe_bom", -6.0, 0.9 + 0.3 * progresso())
	_i += 1
	_nova()
	if _i < _faixas:
		return
	_rolo.visible = false
	var n := nota_por(4.0 * _faixas + 3.0, 0.16)
	fez["cinta"] = {"perfeito": 1.0, "bom": 0.85, "torto": 0.6}[n]
	fez["selo"] = pacote["destino"]
	fez["material"] = float(fez.get("material", 0.0)) + float(Volume.cfg()["materiais"]["filme"]["custo"])
	aviso(Dados.t("vol_filme_" + n), Vector3(0, minf(_m().y + 0.24, 1.05), _m().z / 2.0), cor_nota(n), 56, 1.1)
	fim(n, 1.0)


func _vai() -> Array:
	var lado := float(_i % 2)
	return range(7).map(func(k): return no_plano(_ponto(absf(lado - k / 6.0))))


func demo() -> Array:
	return demo_passar(_vai(), 1.5) if _i == 0 and not _tem else []


func jogada() -> Array:
	return ["passar", _vai()] if not terminou and _i < _faixas else []
