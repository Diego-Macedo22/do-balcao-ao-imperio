class_name MiniDescascar
extends MiniMundo
## Descascar camarão: pega a cabeça, depois cada anel da casca, e puxa pra fora. Devagar sai inteiro; no tranco rasga.
## Teclado: espaço pega, as setas puxam, espaço solta.

const PUXAR := 0.055  # m até a parte soltar
const TRANCO := 0.75  # m/s: mais que isso rasga a carne
const PARTES := ["cabeca", "casca_1", "casca_2", "casca_3", "casca_4"]

var _k := 0  # qual camarão
var _p := 0  # qual parte
var _bicho: Node3D
var _partes: Array = []
var _alvo: MeshInstance3D
var _pegou := false
var _de := Vector3.ZERO
var _antes := Vector3.ZERO
var _pico := 0.0
var _notas: Array = []


func plano() -> float:
	return centro().y + 0.03


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0, 0.40, 0.24), centro() + Vector3(0, 0.02, 0.01), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.2, centro().z - 0.13, 0.4, 0.26)


func acima_do_dedo() -> float:
	return 26.0


func progresso() -> float:
	return float(_k * PARTES.size() + _p) / (int(cfg["n"]) * PARTES.size())


func comecar() -> void:
	arrasta = true
	add_child(_com(PratosMundo.peca("loja:tabua"), 0.34))
	_alvo = anel(0.022, 0.004, Color("#FFD23F"), 4)
	add_child(_alvo)
	_novo()


static func _com(v: Node3D, larg: float) -> Node3D:
	var c := Vitrine.caixa_de(v)
	v.scale *= larg / maxf(c.size.x, 0.001)
	v.position = EstacaoChef.PRATO - Vector3(0, c.end.y * v.scale.y - 0.012, 0)
	return v


func _novo() -> void:
	_bicho = Node3D.new()
	_bicho.position = centro() + Vector3(0, 0.016, 0)
	_bicho.scale = Vector3.ONE * 1.7  # de perto, no tamanho em que a mão trabalha
	add_child(_bicho)
	_partes.clear()
	var v := Visuais.modelo("produto", str(cfg["modelo"]), "lanchonete", Vector3.ONE * 0.1, {"cru": true})  # com as cascas soltas
	for nome in PARTES:
		var no := v.find_child(nome, true, false) as Node3D
		if no != null:
			_partes.append(no)
	if _partes.size() == PARTES.size():
		_bicho.add_child(v)
	else:
		v.free()
		_desenhar()
	_p = 0
	_bicho.scale *= 0.2
	_bicho.create_tween().tween_property(_bicho, "scale", Vector3.ONE * 1.7, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Sem o modelo de partes soltas: corpo curvo de gomos com a casca por cima.
func _desenhar() -> void:
	_partes.clear()
	for i in 6:
		var a := i / 5.0
		var onde := Vector3(-0.055 + 0.11 * a, 0.004, -0.018 * sin(a * PI))
		_bicho.add_child(_gomo(0.017 - 0.008 * a, Color("#F7C6AE"), onde))
	for i in 5:
		var a := i / 5.0
		var casca := Node3D.new()
		casca.position = Vector3(-0.055 + 0.11 * a, 0.004, -0.018 * sin(a * PI))
		casca.add_child(_gomo((0.025 if i == 0 else 0.0205 - 0.008 * a), Color("#E0714A") if i == 0 else Color("#EC8F68"), Vector3.ZERO))
		_bicho.add_child(casca)
		_partes.append(casca)


static func _gomo(r: float, cor: Color, onde: Vector3) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.6
	s.radial_segments = 14
	s.rings = 7
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = Visuais.material(cor)
	mi.position = onde
	return mi


func _onde() -> Vector3:
	return centro() + Vector3((-0.055 + 0.022 * _p) * 1.7, 0.03, 0)


func demo() -> Array:
	return demo_arrastar(_onde(), _onde() + Vector3(-0.02, 0, 0.1), 0.8)


func apertar() -> void:
	if terminou or _p >= _partes.size():
		return
	if Vector2(ponta.x - _onde().x, ponta.z - _onde().z).length() < 0.05:
		_pegou = true
		_de = Vector3.INF
		_pico = 0.0
		Visuais.tocar("pegar", -14.0)
	else:
		recado(texto("_pega"), _onde() + Vector3(0, 0.05, 0), Color("#FFF8EE"), 28)


func soltar() -> void:
	if _pegou:  # soltou antes: a casca volta
		_pegou = false
		(_partes[_p] as Node3D).position -= (_partes[_p] as Node3D).get_meta("fora", Vector3.ZERO)
		(_partes[_p] as Node3D).remove_meta("fora")


func andar(delta: float) -> void:
	_alvo.visible = not terminou and not _pegou
	_alvo.position = _onde()
	if not _pegou or terminou:
		return
	if _de == Vector3.INF:
		_de = ponta
		_antes = ponta
	var no := _partes[_p] as Node3D
	var fora := (ponta - _de) * Vector3(1, 0, 1)
	_pico = maxf(_pico, lerpf(_pico, ponta.distance_to(_antes) / maxf(delta, 0.004), 0.35))
	_antes = ponta
	var velho: Vector3 = no.get_meta("fora", Vector3.ZERO)
	var novo := fora * 0.35 / 1.7
	no.position += novo - velho
	no.set_meta("fora", novo)
	if fora.length() < PUXAR:
		return
	_pegou = false
	var rasgou := _pico > TRANCO * (1.6 if por_tecla else 1.0)
	_notas.append("bom" if rasgou else "perfeito")
	recado(texto("_rasgou" if rasgou else "_saiu"), _onde() + Vector3(0, 0.05, 0), cor_nota("bom" if rasgou else "perfeito"), 28)
	Visuais.tocar("faca_corte_unico", -12.0, 1.4)
	var tw := no.create_tween()
	tw.tween_property(no, "position", no.position + fora.normalized() * 0.08 + Vector3(0, 0.03, 0), 0.18)
	tw.parallel().tween_property(no, "scale", Vector3.ONE * 0.05, 0.22)
	tw.tween_callback(no.hide)
	_p += 1
	if _p >= _partes.size():
		_k += 1
		var b := _bicho
		var s := b.create_tween()
		s.tween_property(b, "position", centro() + Vector3(0.15, 0.03, -0.06 + 0.05 * _k), 0.22).set_delay(0.15)
		s.parallel().tween_property(b, "scale", Vector3.ONE * 0.8, 0.22).set_delay(0.15)
		if _k >= int(cfg["n"]):
			_p = 0
			_k = int(cfg["n"])
			nota_final(media(_notas))
		else:
			_novo()
