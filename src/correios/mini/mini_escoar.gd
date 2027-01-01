class_name MiniEscoar
extends MiniVolume
## Tirar a água de dentro (lavadora, aquário): levar a mangueira até o balde, segurar o registro e soltar quando o balde estiver cheio sem
## transbordar. Ele vai embora e entra outro. Água que sobra pesa, vaza e molha o resto da carga.

const BOA := Vector2(0.74, 0.94)

var _ligada := false
var _puxa := false
var _nivel := 0.0  # do balde
var _resta := 3.0  # baldes de água lá dentro
var _total := 3.0
var _troca := 0.0
var _abriu := false
var _notas: Array = []
var _balde: Node3D
var _agua_balde: MeshInstance3D
var _mangueira: Array = []
var _registro: Node3D
var _jato: MeshInstance3D
var _marcas: Array = []
var _agua_dentro: MeshInstance3D


func comecar() -> void:
	arrasta = false
	var it := Volume.item(pacote)
	_total = float(it["litros"])
	_resta = _total
	desenhar({"escorrido": true} if it.has("vidro") else {})
	if it.has("vidro"):
		_agua_dentro = Volume.transparente(Volume.v3(it["agua"]), Volume.v3(it["agua"], 3), Color(0.30, 0.66, 0.86, 0.48))
		add_child(_agua_dentro)
	_balde = Node3D.new()
	_balde.add_child(Forma.cilindro(0.155, 0.27, Color("#F4793B"), Vector3(0, 0.145, 0), 0.4))
	_balde.add_child(Forma.cilindro(0.168, 0.022, Color("#FFF3DC"), Vector3(0, 0.285, 0), 0.4))
	_balde.add_child(Forma.cilindro(0.142, 0.010, Color("#7A3A1C"), Vector3(0, 0.293, 0), 0.1))
	_balde.position = _lugar()
	add_child(_balde)
	_agua_balde = Forma.cilindro(0.140, 0.012, Color("#5DB7DE"), Vector3(0, 0.297, 0), 0.9)
	_balde.add_child(_agua_balde)
	_registro = Node3D.new()
	_registro.add_child(Forma.cilindro(0.040, 0.035, Color("#3D8FD1"), Vector3.ZERO, 0.5))
	_registro.add_child(Forma.caixa(Vector3(0.13, 0.026, 0.022), Color("#FFD23F"), Vector3(0, 0.026, 0), 0.4))
	_registro.rotation.x = PI / 2.0
	_registro.position = _ralo() + Vector3(0, 0, 0.03)
	add_child(_registro)
	for k in 9:
		var g := Forma.cilindro(0.024, 0.10, Color("#4FA66B"), Vector3.ZERO, 0.3)
		add_child(g)
		_mangueira.append(g)
	_jato = Forma.cilindro(0.020, 0.10, Color("#8AD0EC"), Vector3.ZERO, 0.9)
	_jato.visible = false
	add_child(_jato)
	_marcas = [alvo(_ralo() + Vector3(0, 0, 0.14), 0.07, Color("#F4793B")), alvo(_boca(), 0.10, Color("#FFD23F"))]
	_curvar(_ralo() + Vector3(0.04, -0.02, 0.16))


func _ralo() -> Vector3:
	return Volume.v3(Volume.item(pacote)["ralo"])


func _lugar() -> Vector3:
	return Vector3(tamanho().x / 2.0 + 0.16, 0.0, tamanho().z / 2.0 + 0.34)


func _boca() -> Vector3:
	return _lugar() + Vector3(0, 0.40, 0)


## A mangueira numa curva do ralo até `ate`.
func _curvar(ate: Vector3) -> void:
	var de := _ralo() + Vector3(0, 0, 0.05)
	var meio := (de + ate) / 2.0 + Vector3(0, 0.10, 0.08)
	var antes := de
	for k in _mangueira.size():
		var t := (k + 1.0) / _mangueira.size()
		var p := de.lerp(meio, t).lerp(meio.lerp(ate, t), t)
		var g: Node3D = _mangueira[k]
		var d := p - antes
		var c := maxf(d.length(), 0.001)
		var y := d / c
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		g.transform = Transform3D(Basis(x, y * (c * 1.25 / 0.10), x.cross(y)), (p + antes) / 2.0)
		antes = p


func faixa_boa() -> Vector2:
	return BOA if _ligada else Vector2.ZERO


func progresso() -> float:
	return minf(_nivel, 1.0) if _ligada else 0.0


func dica() -> String:
	return Dados.t("mini_cor_escoar_dica2" if _ligada else "mini_cor_escoar_dica")


func apertar() -> void:
	if terminou or _ligada:
		return
	_puxa = em_cima(_ralo() + Vector3(0, 0, 0.14), 0.11)
	if _puxa:
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if _puxa:
		_puxa = false
		if not em_cima(_boca(), 0.14):
			_curvar(_ralo() + Vector3(0.04, -0.02, 0.16))
			falhou(_boca(), "vol_mangueira_solta")
			return
		_ligada = true
		_curvar(_boca())
		for a in _marcas:
			a.queue_free()
		_marcas = [alvo(_registro.position + Vector3(0, 0, 0.05), 0.085, Color("#FFD23F"))]
		Visuais.tocar("encaixe_bom", -6.0)
	elif _ligada and _abriu and _nivel >= BOA.x - 0.16 and _troca <= 0.0:
		_levar_balde()


func _levar_balde() -> void:
	var n := "perfeito" if _nivel >= BOA.x and _nivel <= BOA.y else ("bom" if _nivel < 1.0 else "torto")
	_notas.append(n)
	_troca = 0.55
	_abriu = false
	Visuais.tocar("encaixe_" + n, -5.0)
	aviso(Dados.t("vol_balde_" + n), _boca() + Vector3(0, 0.12, 0), cor_nota(n), 44)
	var tw := _balde.create_tween().set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_balde, "position", _lugar() + Vector3(1.1, 0, 0.1), 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _nivel = 0.0)
	tw.tween_property(_balde, "position", _lugar(), 0.25).set_ease(Tween.EASE_OUT)


func andar(delta: float) -> void:
	for a: Node3D in _marcas:
		a.scale = Vector3.ONE * (1.0 + 0.08 * sin(tempo * 5.0))
	if _puxa:
		var c := to_local(cam().global_position)
		_curvar(c + (ponta - c).normalized() * c.distance_to(_boca()))
	_agua_balde.position.y = lerpf(0.03, 0.300, minf(_nivel, 1.0))
	_agua_balde.visible = _nivel > 0.02
	if not _ligada or terminou:
		_jato.visible = false
		return
	_troca -= delta
	var corre := apertado and _troca <= 0.0 and em_cima(_registro.position, 0.15) and _resta > 0.0
	_registro.rotation.z = lerp_angle(_registro.rotation.z, PI / 2.0 if corre else 0.0, minf(delta * 14.0, 1.0))
	_jato.visible = corre
	if corre:
		_abriu = true
		var v := delta * (0.34 + 0.30 * _resta / _total)  # com menos água dentro, ela sai mais devagar
		_resta = maxf(_resta - v, 0.0)
		var antes := _nivel
		_nivel += v
		var fundo := _balde.position.y + _agua_balde.position.y
		var alto := maxf(_boca().y - fundo, 0.05)
		_jato.scale = Vector3(1.0 + 0.1 * sin(tempo * 40.0), alto / 0.10, 1.0)
		_jato.position = Vector3(_lugar().x, fundo + alto / 2.0, _lugar().z)
		if int(antes * 12.0) != int(_nivel * 12.0):
			Visuais.tocar("pop_ui", -13.0, 0.5 + 0.7 * minf(_nivel, 1.2))
		if _agua_dentro != null:
			var k := maxf(_resta / _total, 0.02)
			var it := Volume.item(pacote)
			_agua_dentro.scale.y = k
			_agua_dentro.position.y = float(it["agua"][4]) - float(it["agua"][1]) * (1.0 - k) / 2.0
			_agua_dentro.visible = _resta > 0.0
		if _nivel >= 1.05:  # transbordou: poça no tapete e balde novo
			apertado = false
			erros += 1
			var poca := Forma.cilindro(0.20 + 0.05 * erros, 0.006, Color("#8AD0EC"), _lugar() + Vector3(-0.06, 0.012, 0.04), 0.9)
			add_child(poca)
			_levar_balde()
		if _resta <= 0.0:
			_secou()


func _secou() -> void:
	apertado = false
	_jato.visible = false
	for a in _marcas:
		a.queue_free()
	_marcas = []
	var v := 1.0
	for q in _notas:
		v -= {"perfeito": 0.0, "bom": 0.08, "torto": 0.26}[q]
	var n := nota_de(v - maxf(tempo - 20.0, 0.0) * 0.01)
	fez["escorrido"] = true
	aviso(Dados.t("vol_secou"), Vector3(0, minf(tamanho().y + 0.22, 1.05), tamanho().z / 2.0), cor_nota(n), 56, 1.1)
	fim(n, 1.0)


func demo() -> Array:
	if not _ligada:
		return demo_arrastar(no_plano(_ralo() + Vector3(0, 0, 0.14)), no_plano(_boca()), 1.1)
	return demo_segurar(no_plano(_registro.position)) if _notas.is_empty() and _nivel < 0.05 else []


func demo_tecla(_preso: bool) -> String:
	return Dados.t("tecla_espaco")


func jogada() -> Array:
	if terminou:
		return []
	if not _ligada:
		return ["arrastar", no_plano(_ralo() + Vector3(0, 0, 0.14)), no_plano(_boca())]
	if _troca > 0.0:
		return []
	var vez := _notas.size()
	return ["segurar", no_plano(_registro.position), func(): return _nivel >= 0.82 or _resta <= 0.0 or _notas.size() != vez]
