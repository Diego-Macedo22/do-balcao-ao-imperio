class_name MiniAbanar
extends MiniMundo
## Peixe na brasa: o calor vem do abanador. Vai e vem com ele e a brasa acende; parou, ela esfria; exagerou, vira labareda.
## Com um lado pronto, um toque no peixe vira ele. Quanto mais tempo no verde, melhor o ponto dos dois lados.

const BOA := Vector2(0.42, 0.74)
const ESFRIA := 0.3

var _calor := 0.25
var _lados := [0.0, 0.0]
var _baixo := 0
var _bom := 0.0
var _total := 0.0
var _queimou := 0.0
var _antes := Vector3.INF
var _dir := 0
var _tecla := 0
var _virando := false
var _estado := ""
var _peixe: Node3D
var _leque: Node3D
var _brasa: MeshInstance3D
var _anel: MeshInstance3D
var _som := 0.0


func centro() -> Vector3:
	return EstacaoChef.BOCA + Vector3(0, 0.02, 0)


func plano() -> float:
	return centro().y + 0.05


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [centro() + Vector3(0.02, 0.5, 0.42), centro() + Vector3(0.02, 0, 0.03), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.17, centro().z - 0.12, 0.34, 0.3)


func _tempo() -> float:
	return float(cfg["tempo"])


func progresso() -> float:
	return _calor


func faixa_boa() -> Vector2:
	return BOA


func demo() -> Array:
	var c := centro() + Vector3(0, 0.05, 0.12)
	return demo_passar([c, c - Vector3(0.09, 0, 0), c + Vector3(0.09, 0, 0), c - Vector3(0.09, 0, 0), c + Vector3(0.09, 0, 0), c], 1.7)


func comecar() -> void:
	_brasa = PratosChef._disco(0.15, Color("#FF6A2B", 0.5), 0.9)
	(_brasa.mesh as CylinderMesh).material = Mira._sem_luz(Color("#FF6A2B", 0.3), 0)
	_brasa.position = centro() - Vector3(0, 0.05, 0)
	add_child(_brasa)
	_peixe = Node3D.new()
	_peixe.position = centro() + Vector3(0, 0.012, -0.01)
	add_child(_peixe)
	_leque = Node3D.new()
	var l := PratosMundo.peca("abanador")
	l.scale = Vector3.ONE * 0.95
	l.rotation = Vector3(-1.1, 0, 0)
	l.position = Vector3(0, 0.0, 0.2)
	_leque.add_child(l)
	_leque.position = centro() + Vector3(0, 0.09, 0.13)
	add_child(_leque)
	_anel = anel(0.05, 0.006, Mira.COR_PERFEITO, 6)
	_anel.visible = false
	add_child(_anel)
	_vestir()
	Visuais.tocar("carne_chapa", -8.0)


func _vestir() -> void:
	var cima: float = _lados[1 - _baixo]
	var est := "queimado" if _queimou > 2.6 else ("pronto" if cima >= _tempo() * 0.9 else "cru")
	if est == _estado:
		return
	_estado = est
	for f in _peixe.get_children():
		f.queue_free()
	var v := PratosMundo.peca(str(cfg["modelos"][est]))
	v.scale *= float(cfg.get("escala", 1.0))
	_peixe.add_child(v)


func teclas(v: Vector2, _delta: float) -> bool:
	var s := signi(roundi(v.x))
	if s != 0 and s != _tecla:
		_tecla = s
		_abanou()
	ponta = centro() + Vector3(0.07 * _tecla, 0.05, 0.1)
	return true


func _abanou() -> void:
	_calor = minf(1.0, _calor + 0.105)
	if _som <= 0.0:
		_som = 0.12
		Visuais.tocar("sacode_tigela", -18.0, 1.4)


func _lado_pronto() -> bool:
	return _lados[_baixo] >= _tempo()


func apertar() -> void:
	if terminou or _virando or not _lado_pronto() or _baixo == 1:
		return
	if not por_tecla and Vector2(ponta.x - centro().x, ponta.z - centro().z).length() > 0.1:
		return
	_virando = true
	Visuais.tocar("wok_salto", -6.0)
	var tw := pular(_peixe, _peixe.position, 0.36, 0.11)
	_peixe.create_tween().tween_property(_peixe, "rotation:x", TAU / 2.0, 0.36)
	tw.tween_callback(func():
		_peixe.rotation.x = 0.0
		_baixo = 1
		_virando = false
		_vestir()
		recado(texto("_virou"), centro() + Vector3(0, 0.13, 0), Mira.COR_PERFEITO.lightened(0.3), 32)
		Visuais.tocar("carne_chapa", -8.0))


func andar(delta: float) -> void:
	_som -= delta
	if not por_tecla and apertado and _antes != Vector3.INF:
		var dx := ponta.x - _antes.x
		if absf(dx) > 0.0025 and signi(int(signf(dx))) != _dir:
			_dir = signi(int(signf(dx)))
			_abanou()
	_antes = ponta if apertado else Vector3.INF
	var alvo := centro() + Vector3(clampf(ponta.x - centro().x, -0.13, 0.13) if apertado or por_tecla else 0.12, 0.09, 0.13)
	_leque.position = _leque.position.lerp(alvo, 1.0 - exp(-20.0 * delta))
	_leque.rotation.z = lerpf(_leque.rotation.z, (alvo.x - _leque.position.x) * 6.0, 0.3)
	var forca := clampf(_calor, 0.0, 1.0)
	((_brasa.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color = Color("#7A2A12", 0.15).lerp(Color("#FF8A2B", 0.6), forca)
	if terminou or _virando:
		return
	_calor = maxf(0.0, _calor - ESFRIA * delta * (0.6 + _calor))
	_total += delta
	var no_verde := _calor >= BOA.x and _calor <= BOA.y
	if no_verde:
		_bom += delta
	elif _calor > BOA.y:
		_queimou += delta
		if _queimou > 0.3 and _queimou - delta <= 0.3:
			recado(texto("_labareda"), centro() + Vector3(0, 0.14, 0), Mira.COR_LONGE.lightened(0.3), 30)
	if not _lado_pronto():
		_lados[_baixo] = float(_lados[_baixo]) + delta * (1.0 if no_verde else (1.25 if _calor > BOA.y else 0.35))
		if _lado_pronto() and _baixo == 0:
			recado(texto("_vire"), centro() + Vector3(0, 0.14, 0), Mira.COR_PERFEITO.lightened(0.3), 36)
			Visuais.tocar("sino_bancada", -10.0)
	elif _baixo == 0:  # pronto e ninguém virou: vai passando
		_queimou += delta * 0.35
	_anel.visible = _lado_pronto() and _baixo == 0
	_anel.position = centro() + Vector3(0, 0.06, -0.01)
	_vestir()
	if _baixo == 1 and _lado_pronto():
		_baixo = 0  # o de cima agora é o segundo lado, que ficou pronto
		_vestir()
		_anel.visible = false
		var queimou := _queimou > 2.6
		movel.preparo["pontos"].append("queimado" if queimou else "ponto")
		pular(_peixe, EstacaoChef.PRATO + Vector3(0, 0.03, 0))
		nota_final("torto" if queimou else nota_de(0.28 + 0.8 * _bom / maxf(_total, 0.1) - 0.12 * _queimou), 1.1)
