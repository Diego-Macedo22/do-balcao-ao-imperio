class_name MiniEspremer
extends MiniMundo
## Churros: segura pra espremer a massa no óleo e solta na marca, pra saírem do mesmo tamanho.
## Com "bola" (loukoumades), cada bolinho cresce redondo e a marca é um anel do tamanho certo.

const BOLA := 0.022  # raio do bolinho no tamanho certo

var _k := 0
var _t := 0.0  # comprimento que já saiu (m)
var _notas: Array = []
var _nos: Array = []
var _saco: Node3D
var _marcas: Array = []
var _espera := 0.0


func _alvo(k: int) -> float:
	return float(cfg["marcas"][k % cfg["marcas"].size()])


func _y() -> float:
	return EstacaoChef.BOCA.y + 0.075


func _z(k: int) -> float:
	return EstacaoChef.BOCA.z + (k - (int(cfg["n"]) - 1) / 2.0) * 0.055


func _bola() -> bool:
	return bool(cfg.get("bola", 0))


## Onde o bolinho k cai no óleo.
func _pingo(k: int) -> Vector3:
	var a := k * TAU / int(cfg["n"]) + 0.6
	return Vector3(centro().x + cos(a) * 0.06, _y() + 0.004, EstacaoChef.BOCA.z + sin(a) * 0.06)


func centro() -> Vector3:
	return Vector3(EstacaoChef.BOCA.x, _y(), 0)


func plano() -> float:
	return _y()


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0, 0.50, 0.34), centro(), 40.0]


func progresso() -> float:
	return clampf(_t / 0.16, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return Vector2(_alvo(_k) - 0.009, _alvo(_k) + 0.009) / 0.16


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func comecar() -> void:
	add_child(MiniFritar.vasilha({"oleo": cfg["oleo"]}))
	for k in int(cfg["n"]):
		if _bola():
			_bolinho(k)
			continue
		var no := Node3D.new()
		no.position = Vector3(centro().x - 0.07, _y() + 0.004, _z(k))
		var v := PratosMundo.peca(str(cfg["modelo"]))
		var c := Vitrine.caixa_de(v)
		if c.size.z > c.size.x:
			v.rotation.y = PI / 2.0
		_comp = maxf(c.size.x, c.size.z)
		v.position.x = _comp / 2.0
		no.add_child(v)
		no.visible = false
		add_child(no)
		_nos.append(no)
		var b := BoxMesh.new()
		b.size = Vector3(0.004, 0.0008, 0.04)
		var m := marca(b, Mira.COR_PERFEITO, 4)
		m.position = Vector3(centro().x - 0.07 + _alvo(k), _y() + 0.012, _z(k))
		add_child(m)
		_marcas.append(m)
	_saco = Node3D.new()
	var s := PratosMundo.peca("loja:saco_confeitar")
	s.position.y = -Vitrine.caixa_de(s).position.y
	_saco.add_child(s)
	add_child(_saco)


## O bolinho sai com o raio do anel quando chega na marca.
func _bolinho(k: int) -> void:
	var no := Node3D.new()
	no.position = _pingo(k)
	var v := PratosMundo.peca(str(cfg["modelo"]))
	var c := Vitrine.caixa_de(v)
	v.scale *= 2.0 * BOLA / maxf(c.size.x, c.size.z)
	no.add_child(v)
	no.visible = false
	add_child(no)
	_nos.append(no)
	var m := anel(BOLA + 0.002, 0.003, Mira.COR_PERFEITO, 4)
	m.scale.y = 0.15
	m.position = _pingo(k) + Vector3(0, 0.012, 0)
	add_child(m)
	_marcas.append(m)


var _comp := 0.13


func soltar() -> void:
	if _t < 0.02 or terminou:
		return
	var erro := absf(_t - _alvo(_k))
	var n := "perfeito" if erro <= 0.009 else ("bom" if erro <= 0.022 else "torto")
	_notas.append(n)
	recado(Dados.t("chef_nota_perfeito") if n == "perfeito" else texto("_curto" if _t < _alvo(_k) else "_comprido"), _nos[_k].position + Vector3(0.0 if _bola() else _t / 2.0, 0.08, 0), cor_nota(n), 32)
	Visuais.tocar("faca_corte_unico", -10.0)
	_marcas[_k].visible = false
	_k += 1
	_t = 0.0
	_espera = 0.3
	if _k >= int(cfg["n"]):
		_k = int(cfg["n"]) - 1
		_saco.visible = false
		nota_final(media(_notas))


func andar(delta: float) -> void:
	_espera -= delta
	if terminou:
		return
	if apertado and _espera <= 0.0:
		if _t <= 0.0:
			Visuais.tocar("bisnaga_aperta", -4.0)
		_t += delta * (0.075 + 0.015 * _k)
		_nos[_k].visible = true
		if _bola():
			_nos[_k].scale = Vector3.ONE * _t / _alvo(_k)
		else:
			_nos[_k].scale.x = _t / _comp
		if _t >= 0.16:
			apertado = false
			soltar()
			return
	var onde := _pingo(_k) if _bola() else Vector3(centro().x - 0.07 + _t, _y(), _z(_k))
	onde.y = _y() + (0.018 if apertado else 0.045) + (_t * 0.25 if _bola() else 0.0)
	_saco.position = _saco.position.lerp(onde, 1.0 - exp(-18.0 * delta))
	var a := 0.85 if apertado else 1.0
	_saco.scale = _saco.scale.lerp(Vector3(a, 1.0, 1.0 / a), 1.0 - exp(-12.0 * delta))
	pintar(_marcas[_k], Mira.COR_PERFEITO if absf(_t - _alvo(_k)) <= 0.009 else Color("#FFD23F"))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_segurar(centro(), 1.0)
