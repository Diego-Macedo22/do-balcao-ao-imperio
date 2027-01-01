class_name MiniCinta
extends MiniVolume
## Passar as duas cintas e apertar a catraca: frouxa, a carga dança no baú; apertada demais, a cinta amassa a encomenda. O verde é o
## ponto, e com a prática ele fica mais estreito.

const QUANTAS := 2

var _i := 0
var _passou := false
var _puxando := false
var _forca := 0.0
var _notas: Array = []
var _fita: Node3D
var _marcas: Array = []


func comecar() -> void:
	arrasta = false
	desenhar({"cintas": 0})
	_nova()


func _m() -> Vector3:
	return Volume.medida(agora().merged({"cinta": 0.0}, true))


func _x() -> float:
	return (_i * 2 - 1) * _m().x * 0.27


func _nova() -> void:
	_passou = false
	_forca = 0.0
	for a in _marcas:
		if is_instance_valid(a):
			a.queue_free()
	_marcas = [alvo(Vector3(_x(), _m().y * 0.12, _m().z / 2.0 + 0.05), 0.06, Color("#F4793B")), alvo(Vector3(_x(), _m().y + 0.04, -_m().z * 0.1), 0.06, Color("#FFD23F"))]


func faixa_boa() -> Vector2:
	var meia := 0.11 - 0.04 * minf(float(Correio.estado().get("volumes", 0)) / 12.0, 1.0)
	return Vector2(0.78 - meia, 0.78 + meia) if _passou else Vector2.ZERO


func progresso() -> float:
	return _forca if _passou else 0.0


func dica() -> String:
	return Dados.t("mini_cor_cinta_dica2" if _passou else "mini_cor_cinta_dica")


func apertar() -> void:
	if terminou:
		return
	if not _passou:
		_puxando = em_cima(_marcas[0].position, 0.10)
		if _puxando:
			Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if _puxando:
		_puxando = false
		if em_cima(_marcas[1].position, 0.11):
			_passou = true
			for a in _marcas:
				a.queue_free()
			_marcas = []
			_fita = Volume.cinta(_m(), _x())
			add_child(_fita)
			_marcas = [alvo(Vector3(_x(), _m().y + 0.05, _m().z * 0.18 + 0.06), 0.09, Color("#FFD23F"))]
			Visuais.tocar("encaixe_bom", -6.0)
		else:
			falhou(_marcas[1].position, "vol_cinta_escapou")
		return
	if _passou and _forca > 0.08:
		_travar()


func _travar() -> void:
	var f := faixa_boa()
	var n := "perfeito" if _forca >= f.x and _forca <= f.y else ("bom" if _forca >= f.x - 0.16 and _forca <= f.y + 0.06 else "torto")
	_notas.append(n)
	if _forca > f.y + 0.06:
		fez["espremido"] = true
	aviso(Dados.t("vol_cinta_" + (n if n != "torto" else ("demais" if _forca > f.y else "frouxa"))), Vector3(_x(), _m().y + 0.2, 0), cor_nota(n), 50)
	Visuais.tocar("encaixe_" + n, -4.0)
	_i += 1
	if _i < QUANTAS:
		_nova()
		return
	_passou = false
	for a in _marcas:
		a.queue_free()
	_marcas = []
	var v := 0.0
	for q in _notas:
		v += {"perfeito": 1.0, "bom": 0.75, "torto": 0.35}[q] / QUANTAS
	fez["cinta"] = v
	fez["selo"] = pacote["destino"]
	fez["material"] = float(fez.get("material", 0.0)) + float(Volume.cfg()["materiais"]["cinta"]["custo"]) * QUANTAS
	fim(media(_notas), 1.0)


func andar(delta: float) -> void:
	if _passou and apertado and not terminou and em_cima(_marcas[0].position, 0.16):
		var antes := _forca
		_forca += delta * (0.42 + 0.30 * _forca)
		if int(antes * 14.0) != int(_forca * 14.0):
			Visuais.tocar("pop_ui", -9.0, 0.6 + 0.6 * _forca)
		_fita.scale = Vector3(1.0, 1.0 - 0.012 * _forca, 1.0 - 0.02 * _forca)
		if _forca >= 1.0:
			apertado = false
			_forca = 1.0
			_travar()


func demo() -> Array:
	if _i > 0 or _marcas.is_empty():
		return []
	return demo_arrastar(no_plano(_marcas[0].position), no_plano(_marcas[1].position)) if not _passou else demo_segurar(no_plano(_marcas[0].position))


func demo_tecla(_preso: bool) -> String:
	return Dados.t("tecla_espaco")


func jogada() -> Array:
	if _marcas.is_empty() or terminou:
		return []
	if not _passou:
		return ["arrastar", no_plano(_marcas[0].position), no_plano(_marcas[1].position)]
	var vez := _i
	return ["segurar", no_plano(_marcas[0].position), func(): return _forca >= 0.76 or _i != vez]
