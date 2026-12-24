class_name MiniEnrolar
extends MiniMundo
## Enrolar com pressão constante: empurra a esteira da frente pro fundo num passo só, nem devagar (solta) nem de uma
## vez (rasga). Serve pro sushi, pro temaki (cone) e pro shawarma.

const LENTO := 0.16  # voltas da folha por segundo
const RAPIDO := 0.55

var _av := 0.0
var _vel := 0.0
var _bom := 0.0
var _total := 0.0
var _rolo: Node3D
var _malha: MeshInstance3D
var _folha: Node3D  # o que vai sumindo debaixo do rolo
var _anel: MeshInstance3D
var _fala: Label3D
var _pegou := false
var _som := 0.0
var _parou := 0.0


func _f() -> float:
	return float(cfg["fundo"])


func plano() -> float:
	return centro().y + 0.02


func largura() -> float:
	return 0.42


func vista() -> Array:
	return [centro() + Vector3(0, 0.44, 0.34), centro() + Vector3(0, 0.0, 0.0), 40.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - 0.1, c.z - _f() / 2.0 - 0.02, 0.2, _f() + 0.04)


func progresso() -> float:
	return _av


func comecar() -> void:
	_folha = Node3D.new()
	_folha.position = centro() + Vector3(0, 0, -_f() / 2.0)
	add_child(_folha)
	var fixo: Array = []
	var some: Array = []
	for item in cfg.get("cena", []):
		(fixo if str((item as Dictionary)["m"] if item is Dictionary else item).begins_with("loja:") else some).append(item)
	var base := PratosMundo.montar(fixo, movel.como_lanche())
	base.position = centro()
	add_child(base)
	var v := PratosMundo.montar(some, movel.como_lanche())
	v.position.z = _f() / 2.0
	_folha.add_child(v)
	_rolo = Node3D.new()
	add_child(_rolo)
	var cil := CylinderMesh.new()
	cil.height = float(cfg["largo"])
	cil.top_radius = float(cfg["raio"])
	cil.bottom_radius = float(cfg["raio"]) * (0.25 if _cone() else 1.0)
	cil.radial_segments = 20
	_malha = MeshInstance3D.new()
	_malha.mesh = cil
	_malha.rotation.z = PI / 2.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(str(cfg["cor"]))
	m.roughness = 0.6
	_malha.material_override = m
	_rolo.add_child(_malha)
	_anel = anel(0.024, 0.005, Color("#FFD23F"), 5)
	add_child(_anel)
	_fala = letreiro("", 40)
	add_child(_fala)
	_por()


func _cone() -> bool:
	return str(cfg.get("tipo", "rolo")) == "cone"


func _z() -> float:
	return centro().z + lerpf(_f() / 2.0, -_f() / 2.0, _av)


func _por() -> void:
	var r: float = float(cfg["raio"]) * lerpf(0.35, 1.0, sqrt(_av))
	_rolo.position = Vector3(centro().x, centro().y + 0.010 + r, _z())
	_rolo.scale = Vector3(1, r / float(cfg["raio"]), r / float(cfg["raio"]))
	_rolo.visible = _av > 0.01
	_malha.rotation = Vector3(-_av * TAU * 1.5, 0, PI / 2.0)
	_folha.scale.z = maxf(1.0 - _av, 0.001)
	_folha.visible = _av < 0.97
	_anel.position = Vector3(centro().x, centro().y + 0.03 + 2.0 * r * float(_av > 0.02), _z())


func teclas(v: Vector2, delta: float) -> bool:
	var empurra := apertado or v.y < -0.3
	_vel = clampf(_vel + (0.55 if empurra else -0.5) * delta, 0.0, 1.2)
	_av = minf(_av + _vel * delta, 1.0)
	_pegou = _pegou or empurra
	return true


func apertar() -> void:
	if not por_tecla and absf(ponta.z - _z()) < 0.06:
		_pegou = true


func andar(delta: float) -> void:
	if terminou or delta <= 0.0:
		return
	if not por_tecla:
		var antes := _av
		if apertado and not _pegou and absf(ponta.z - _z()) < 0.05:
			_pegou = true
		if apertado and _pegou:
			var quer := clampf((centro().z + _f() / 2.0 - ponta.z) / _f(), 0.0, 1.0)
			if quer > _av:  # só pra frente: desenrolar não dá
				_av = move_toward(_av, quer, 1.3 * delta)
		elif not apertado:
			_pegou = false
		_vel = lerpf(_vel, (_av - antes) / delta, 1.0 - exp(-7.0 * delta))
	var estado := "certo" if _vel >= LENTO and _vel <= RAPIDO else ("devagar" if _vel < LENTO else "rapido")
	if _av > 0.02 and _av < 0.985:
		_total += delta
		if estado == "certo":
			_bom += delta
	var cor: Color = {"certo": Mira.COR_PERFEITO, "devagar": Mira.COR_BOM, "rapido": Mira.COR_LONGE}[estado]
	pintar(_anel, cor if _av > 0.02 else Color("#FFD23F"))
	_fala.visible = _av > 0.02
	_fala.text = Dados.t("mini_enrolar_" + estado)
	_fala.modulate = cor.lightened(0.3)
	_por()
	_fala.position = _rolo.position + Vector3(0.0, 0.09, 0)
	_som -= _vel * delta
	if _som <= 0.0 and _vel > 0.05:
		_som = 0.18
		Visuais.tocar("esteira", -8.0)
	if _av >= 0.999:
		_acabar()


func _acabar() -> void:
	var v := 1.15 * _bom / maxf(_total, 0.1)
	arte()["firme"] = snappedf(clampf(v, 0.0, 1.0), 0.01)
	_folha.visible = false
	_anel.visible = false
	_fala.visible = false
	if cfg.has("final"):
		_rolo.visible = false
		var f := PratosMundo.peca(str(cfg["final"]))
		f.position = centro() + Vector3(0, 0.012, 0)
		add_child(f)
		Efeitos.pulinho(f)
	nota_final(nota_de(v))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_arrastar(centro() + Vector3(0, 0, float(cfg["fundo"]) / 2.0), centro() + Vector3(0, 0, -float(cfg["fundo"]) / 2.0), 1.8)
