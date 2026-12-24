class_name MiniPregas
extends MiniMundo
## Fechar a borda beliscando: o repulgue da empanada e as pregas do jiaozi. O anel fecha em cima de cada dobrinha e o
## toque na hora certa sela; o ritmo acelera um pouco a cada uma.

const RITMO := 0.95  # segundos do anel fechar na primeira prega

var _k := 0
var _t := 0.0
var _notas: Array = []
var _peca: Node3D
var _alvo: MeshInstance3D
var _anel: MeshInstance3D
var _pontos: Array = []
var _y := 0.02


func _n() -> int:
	return int(cfg["n"])


func plano() -> float:
	return centro().y + 0.05


func largura() -> float:
	return 0.44


func vista() -> Array:
	return [centro() + Vector3(0, 0.40, 0.30), centro() + Vector3(0, 0.01, 0.02), 40.0]


func progresso() -> float:
	return float(_k) / _n()


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func ritmo() -> float:
	return RITMO * pow(0.95, _k)


## 0 = anel aberto, 1 = em cima da prega.
func fase() -> float:
	return _t / ritmo()


func comecar() -> void:
	_peca = _massa(str(cfg["de"]))
	var c := Vitrine.caixa_de(_peca)
	var e := float(cfg.get("e", 1.0))
	_y = c.size.y * e * float(cfg.get("alto", 0.35))
	for k in _n():
		var a := lerpf(PI * 0.93, PI * 0.07, float(k) / (_n() - 1))
		_pontos.append(Vector3(cos(a) * float(cfg["largo"]) / 2.0, _y, float(cfg["z0"]) + sin(a) * float(cfg["fundo"])) * Vector3(e, 1, e))
	_alvo = anel(0.017, 0.005, Mira.COR_PERFEITO, 6)
	_anel = anel(0.017, 0.004, Color("#FFF8EE"), 7)
	add_child(_alvo)
	add_child(_anel)
	andar(0.0)


func _massa(id: String) -> Node3D:
	var no := Node3D.new()
	no.add_child(PratosMundo.peca(id))
	no.scale = Vector3.ONE * float(cfg.get("e", 1.0))
	no.position = centro() + Vector3(0, 0.004, 0)
	add_child(no)
	return no


func apertar() -> void:
	if terminou or _k >= _n() or fase() < 0.35:  # toque dobrado não conta
		return
	var erro := absf(fase() - 1.0) * ritmo()
	_selar("perfeito" if erro < 0.11 else ("bom" if erro < 0.24 else "torto"))


func _selar(n: String) -> void:
	_notas.append(n)
	var onde: Vector3 = centro() + _pontos[_k]
	recado(texto("_ok") if n == "perfeito" else Dados.t("mira_" + n), onde + Vector3(0, 0.05, 0), cor_nota(n), 28, 0.6)
	Visuais.tocar("dobra_massa", -8.0 if n != "torto" else -14.0)
	# a dobrinha fica marcada: funda e certa, ou frouxa
	var d := MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = 0.0055 if n != "torto" else 0.0035
	m.height = 0.026
	m.radial_segments = 8
	m.rings = 2
	d.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(str(cfg.get("cor", "#F0D9A6")))
	mat.roughness = 0.8
	d.material_override = mat
	d.position = onde + Vector3(0, 0.002, 0)
	d.rotation = Vector3(PI / 2.0, 0, 0)
	d.rotate_y(atan2(_pontos[_k].x, _pontos[_k].z + 0.03) + 0.5)
	add_child(d)
	Efeitos.pulinho(d, 0.2)
	_k += 1
	_t = 0.0
	if _k >= _n():
		_alvo.visible = false
		_anel.visible = false
		var nota := media(_notas)
		await get_tree().create_timer(0.25).timeout
		if not is_inside_tree():
			return
		for c in get_children():
			if c is MeshInstance3D:
				c.visible = false
		_peca.queue_free()
		_peca = _massa(str(cfg["ate"]))
		Efeitos.pulinho(_peca, 0.06)
		nota_final(nota, 1.0)


func andar(delta: float) -> void:
	if terminou or _k >= _n():
		return
	_t += delta
	if fase() > 1.5:  # passou sem beliscar: ficou aberta
		_selar("torto")
		return
	var p: Vector3 = centro() + _pontos[_k]
	_alvo.position = p
	_anel.position = p
	var f := fase()
	_anel.scale = Vector3(1, 0.15, 1) * maxf(1.0 + (1.0 - f) * 2.6, 0.55)
	pintar(_anel, Mira.COR_PERFEITO if absf(f - 1.0) * ritmo() < 0.11 else Color("#FFF8EE"))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	if _k >= _n():
		return []
	var p: Vector3 = centro() + _pontos[_k]
	return [[0.01, p + Vector3(0.03, 0, 0.04), false], [ritmo() * 0.8, p, false], [0.15, p, true], [0.3, p, false]]


func demo_tecla(_preso: bool) -> String:
	return Dados.t("tecla_espaco")
