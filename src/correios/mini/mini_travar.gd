class_name MiniTravar
extends MiniVolume
## Travar porta, forno e gaveta com fita zebrada: pegar a ponta de um lado, esticar até o outro e soltar em cima do anel. Porta que abre
## no caminhão bate até soltar a dobradiça.

var _travas: Array = []
var _i := 0
var _puxa := false
var _fita: Node3D
var _marcas: Array = []


func comecar() -> void:
	arrasta = true
	_travas = Volume.item(pacote)["travas"]
	desenhar({"travas": []})
	fez["travas"] = []
	_nova()


func _ponta(k: int) -> Vector3:
	var t: Array = _travas[_i]
	var meio := Vector3(float(t[3]), float(t[4]), 0) / 2.0
	return Volume.v3(t) + (-meio if (k == 0) == (_i % 2 == 0) else meio) + Vector3(0, 0, 0.02)


func _nova() -> void:
	for a in _marcas:
		a.queue_free()
	_marcas = [] if _i >= _travas.size() else [alvo(_ponta(0), 0.045, Color("#F4793B")), alvo(_ponta(1), 0.045, Color("#FFD23F"))]


func progresso() -> float:
	return float(_i) / maxf(_travas.size(), 1.0)


func apertar() -> void:
	if terminou or _marcas.is_empty():
		return
	_puxa = em_cima(_ponta(0), 0.07)
	if _puxa:
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if not _puxa:
		return
	_puxa = false
	var d := na_tela(_ponta(1)).distance_to(na_tela(ponta))
	if is_instance_valid(_fita):
		_fita.queue_free()
	if d > 0.07:
		falhou(_ponta(1), "vol_trava_curta")
		return
	add_child(Volume.trava(_travas[_i]))
	Efeitos.pulinho(get_child(-1), 0.02)
	Visuais.tocar("encaixe_bom", -6.0, 1.0 + 0.3 * progresso())
	(fez["travas"] as Array).append(_i)
	fez["material"] = float(fez.get("material", 0.0)) + float(Volume.cfg()["materiais"]["trava"]["custo"])
	_i += 1
	_nova()
	if _i >= _travas.size():
		var n := nota_por(4.0 * _travas.size() + 2.0, 0.14)
		aviso(Dados.t("vol_travou"), Vector3(0, minf(tamanho().y + 0.22, 1.05), tamanho().z / 2.0), cor_nota(n), 56, 1.1)
		fim(n, 1.0)


func andar(_delta: float) -> void:
	for k in _marcas.size():
		(_marcas[k] as Node3D).scale = Vector3.ONE * (1.0 + 0.08 * sin(tempo * 5.0 + k))
	if not _puxa:
		return
	if is_instance_valid(_fita):
		_fita.queue_free()
	var a := na_tela(_ponta(0))
	var b := na_tela(_ponta(1))
	var k := clampf((na_tela(ponta) - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.05, 1.0)
	_fita = Volume.trava(_travas[_i], k)
	_fita.position = _ponta(0).lerp(_ponta(1), k / 2.0) + Vector3(0, 0, -0.012)
	add_child(_fita)


func demo() -> Array:
	return demo_arrastar(no_plano(_ponta(0)), no_plano(_ponta(1)), 1.0) if _i == 0 and not _marcas.is_empty() else []


func gesto() -> Array:
	return [] if _marcas.is_empty() or terminou else [no_plano(_ponta(0)), no_plano(_ponta(1))]
