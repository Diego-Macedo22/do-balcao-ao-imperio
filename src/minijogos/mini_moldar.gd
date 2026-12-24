class_name MiniMoldar
extends MiniMundo
## Dar forma com as mãos: segura pra apertar e solta com a força no verde. Pouco esfarela, demais amassa.

var _i := 0
var _aperto := 0
var _forca := 0.0
var _notas: Array = []
var _nos: Array = []
var _anel: MeshInstance3D
var _espera := 0.0
var _gota := 0.0


func _n() -> int:
	return int(cfg["n"])


func plano() -> float:
	return centro().y + 0.03


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0, 0.40, 0.36), centro() + Vector3(0, 0.03, 0.01), 40.0]


func progresso() -> float:
	return _forca


func faixa_boa() -> Vector2:
	return Vector2(cfg["faixa"][0], cfg["faixa"][1])


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func _cru(k: int) -> Vector3:
	return centro() + Vector3(0.17, 0.012, (k - (_n() - 1) / 2.0) * 0.085)


func _feito(k: int) -> Vector3:
	return centro() + Vector3(-0.17, 0.012, (k - (_n() - 1) / 2.0) * 0.085)


func comecar() -> void:
	for x in [0.17, -0.17]:
		var t := LancheVisual.bandeja()
		var c := Vitrine.caixa_de(t)
		t.scale = Vector3(0.11 / maxf(c.size.x, 0.01), 1.0, 0.30 / maxf(c.size.z, 0.01))
		t.position = centro() + Vector3(x, 0.002, 0)
		add_child(t)
	for k in _n():
		var no := Node3D.new()
		var v := PratosMundo.peca(str(cfg["de"]))
		_medir(v, str(cfg["ate"]))
		no.add_child(v)
		no.position = _cru(k)
		add_child(no)
		_nos.append(no)
	_anel = anel(0.075, 0.008, Color(1, 1, 1, 0.8), 3)
	_anel.position = centro() + Vector3(0, 0.004, 0)
	add_child(_anel)
	_chamar()


## A massa crua do tamanho da peça pronta (o monte de arroz é maior que o bolinho).
func _medir(v: Node3D, id: String) -> void:
	var alvo := PratosMundo.peca(id)
	var a := Vitrine.caixa_de(alvo).size
	var b := Vitrine.caixa_de(v).size
	alvo.free()
	v.scale *= clampf(maxf(a.x, a.z) / maxf(maxf(b.x, b.z), 0.001), 0.3, 1.5) * 1.05


func _chamar() -> void:
	pular(_nos[_i], centro() + Vector3(0, 0.02, 0), 0.25, 0.05)
	_nos[_i].create_tween().tween_property(_nos[_i], "scale", Vector3.ONE * 1.35, 0.25)
	_espera = 0.25


func soltar() -> void:
	if _forca <= 0.02 or _i >= _n():
		_forca = 0.0
		return
	var f := faixa_boa()
	var n := "perfeito" if _forca >= f.x and _forca <= f.y else ("bom" if _forca >= f.x - 0.14 and _forca <= f.y + 0.12 else "torto")
	var fala := Dados.t("chef_nota_perfeito") if n == "perfeito" else texto("_pouco" if _forca < f.x else "_muito")
	recado(fala, centro() + Vector3(0, 0.13, 0), cor_nota(n), 36)
	Visuais.tocar("encaixe_" + n, -8.0)
	_notas.append(n)
	_forca = 0.0
	_aperto += 1
	_espera = 0.3
	if _aperto < int(cfg["apertos"]):
		return
	_aperto = 0
	var no: Node3D = _nos[_i]
	for c in no.get_children():
		c.queue_free()
	no.add_child(PratosMundo.peca(str(cfg["ate"])))
	pular(no, _feito(_i), 0.35)
	no.create_tween().tween_property(no, "scale", Vector3.ONE, 0.35)
	_i += 1
	_espera = 0.4
	if _i >= _n():
		nota_final(media(_notas), 1.0)
	else:
		_chamar()


func andar(delta: float) -> void:
	_espera -= delta
	if terminou or _i >= _n():
		return
	if apertado and _espera <= 0.0:
		if _forca <= 0.0:
			Visuais.tocar("molda_massa", -7.0)
		_forca += delta * (0.62 + 0.1 * _aperto)
		if _forca >= 1.0:  # apertou até espirrar pelos dedos
			_forca = 1.0
			apertado = false
			soltar()
			return
	var no: Node3D = _nos[_i]
	if _espera <= 0.0:
		var alvo := Vector3(1.0 + 0.35 * _forca, 1.0 - 0.45 * _forca, 1.0 + 0.35 * _forca) * 1.35
		no.scale = no.scale.lerp(alvo, 1.0 - exp(-18.0 * delta))
	if cfg.has("pinga") and _forca > 0.15:  # limão: o suco escorre enquanto aperta
		_gota -= delta
		if _gota <= 0.0:
			_gota = 0.09
			Efeitos.rajada(self, to_global(centro() + Vector3(0, 0.02, 0.01)), Color(str(cfg["pinga"])), 3, 0.008, 0.25, 0.4, 0.4)
	var f := faixa_boa()
	pintar(_anel, Color(1, 1, 1, 0.8) if _forca <= 0.0 else (Mira.COR_PERFEITO if _forca >= f.x and _forca <= f.y else (Mira.COR_BOM if _forca < f.x else Mira.COR_LONGE)))
	_anel.scale = Vector3(1, 0.15, 1) * (1.15 - 0.3 * _forca)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_segurar(centro(), 0.8)
