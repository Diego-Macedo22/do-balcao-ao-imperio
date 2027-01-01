class_name MiniVacuo
extends MiniVolume
## Ensacar e tirar o ar: puxar o saco por cima do colchão e segurar o aspirador na válvula. O motor esquenta: solte no vermelho e
## deixe esfriar. Se ele ferver, para um tempo e o ar volta. No fim o colchão ocupa metade do caminhão.

var _ensacado := false
var _puxa := false
var _cobre := 0.0
var _ar := 1.0
var _calor := 0.0
var _parado := 0.0
var _saco: Node3D
var _passo_saco := -1
var _marcas: Array = []
var _valvula: MeshInstance3D
var _bico: Node3D


func comecar() -> void:
	arrasta = false
	desenhar({"vacuo": false})
	_marcas = [alvo(_lado(0.0), 0.07, Color("#F4793B")), alvo(_lado(1.0), 0.07, Color("#FFD23F"))]


func _m() -> Vector3:
	return Volume.v3(Volume.item(pacote)["medida"])


func _lado(t: float) -> Vector3:
	return Vector3((t - 0.5) * (_m().x + 0.02), _m().y + 0.02, 0)


func _furo() -> Vector3:
	return Vector3(_m().x * 0.30, _alto() + 0.06, _m().z * 0.22)


## A altura de agora: cheia de ar ou murcha.
func _alto() -> float:
	return lerpf(float(Volume.item(pacote)["murcha"][1]), _m().y, _ar)


func progresso() -> float:
	return 1.0 - _ar if _ensacado else _cobre * 0.99


func dica() -> String:
	return Dados.t("mini_cor_vacuo_dica2" if _ensacado else "mini_cor_vacuo_dica")


func apertar() -> void:
	if terminou or _ensacado:
		return
	_puxa = em_cima(_lado(0.0), 0.11)
	if _puxa:
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if not _puxa:
		return
	_puxa = false
	if _cobre < 0.93:
		_cobre = 0.0
		_desenhar_saco()
		falhou(_lado(1.0), "vol_saco_curto")
		return
	_cobre = 1.0
	_ensacado = true
	_desenhar_saco()
	for a in _marcas:
		a.queue_free()
	_marcas = []
	Visuais.tocar("encaixe_bom", -5.0)
	_valvula = alvo(_furo(), 0.085, Mira.COR_PERFEITO)
	_bico = Node3D.new()
	_bico.add_child(Forma.cilindro(0.050, 0.10, Color("#159A8C"), Vector3(0, 0.06, 0), 0.5))
	_bico.add_child(Forma.cilindro(0.028, 0.26, Color("#2E3440"), Vector3(0, 0.22, 0), 0.3))
	add_child(_bico)


func _desenhar_saco() -> void:
	var k := int(_cobre * 24.0)
	if k == _passo_saco:
		return
	_passo_saco = k
	if is_instance_valid(_saco):
		_saco.queue_free()
	_saco = null
	if _cobre > 0.02:
		_saco = Volume.saco(_m(), _cobre)
		add_child(_saco)


func andar(delta: float) -> void:
	for k in _marcas.size():
		(_marcas[k] as Node3D).scale = Vector3.ONE * (1.0 + 0.08 * sin(tempo * 5.0 + k))
	if terminou:
		return
	if _puxa:
		var a := na_tela(_lado(0.0))
		var b := na_tela(_lado(1.0))
		_cobre = clampf((na_tela(ponta) - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		_desenhar_saco()
	if not _ensacado:
		return
	_parado = maxf(_parado - delta, 0.0)
	var suga := apertado and _parado <= 0.0 and em_cima(_furo(), 0.14)
	if suga:
		_ar = maxf(_ar - delta * (0.17 + 0.16 * _ar), 0.0)
		var antes := _calor
		_calor += delta * 0.52
		if int(antes * 16.0) != int(_calor * 16.0):
			Visuais.tocar("pop_ui", -12.0, 0.5 + _calor)
		if _calor >= 1.0:
			_parado = 1.6
			_ar = minf(_ar + 0.18, 1.0)
			falhou(_furo(), "vol_motor_ferveu")
	else:
		_calor = maxf(_calor - delta * 0.75, 0.0)
		if _parado > 0.0:
			_ar = minf(_ar + delta * 0.05, 1.0)
	var k := _alto() / _m().y
	_peca.scale.y = k
	_saco.scale.y = k
	_valvula.position = _furo()
	pintar(_valvula, Mira.COR_PERFEITO if _calor < 0.55 else (Color("#FFD23F") if _calor < 0.78 else Color("#E5484D")))
	_bico.position = _furo() + Vector3(0, -0.02 if suga else 0.10, 0) + Vector3(sin(tempo * 70.0), 0, cos(tempo * 63.0)) * (0.004 * _calor if suga else 0.0)
	if _ar <= 0.0:
		_murchou()


func _murchou() -> void:
	_valvula.visible = false
	_bico.visible = false
	var n := nota_por(13.0, 0.22)
	fez["vacuo"] = true
	fez["cinta"] = {"perfeito": 1.0, "bom": 0.85, "torto": 0.6}[n]
	fez["selo"] = pacote["destino"]
	fez["material"] = float(fez.get("material", 0.0)) + float(Volume.cfg()["materiais"]["vacuo"]["custo"])
	Visuais.tocar("encaixe_" + n, -4.0)
	aviso(Dados.t("vol_vacuo_" + n), Vector3(0, _m().y + 0.3, 0), cor_nota(n), 56, 1.1)
	fim(n, 1.0)


func demo() -> Array:
	if _ensacado:
		return demo_segurar(no_plano(_furo())) if _ar > 0.95 else []
	return demo_arrastar(no_plano(_lado(0.0)), no_plano(_lado(1.0)), 1.2)


func demo_tecla(_preso: bool) -> String:
	return Dados.t("tecla_espaco")


func jogada() -> Array:
	if terminou:
		return []
	if not _ensacado:
		return ["arrastar", no_plano(_lado(0.0)), no_plano(_lado(1.0))]
	if _calor > 0.25 or _parado > 0.0:
		return []
	return ["segurar", no_plano(_furo()), func(): return _calor > 0.80 or _ar <= 0.0]
