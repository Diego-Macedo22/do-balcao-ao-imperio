class_name MiniTraco
extends MiniOficina
## Seguir o risco sem escapar: fita do presente, corda da raquete, costura da barra, solda da placa, adesivo.
## cfg: desenho ("laco", "raquete", "costura", "solda", "estrela", "ancora", "coracao", "folha", "flor"), cores ([fundo, tinta]),
## tela ("braco" ou "unha": onde o desenho do salão é feito) e cheio (cor que preenche o desenho no fim).

const DESENHOS := {
	"laco": [[-0.17, 0.0], [0.17, 0.0], [0.17, -0.12], [0.0, -0.12], [0.0, 0.12], [0.0, 0.0], [0.06, -0.045], [0.10, 0.0], [0.0, 0.0], [-0.06, -0.045], [-0.10, 0.0], [0.0, 0.0]],
	"costura": [[-0.21, 0.09], [-0.15, 0.08], [-0.07, 0.10], [0.0, 0.08], [0.08, 0.10], [0.15, 0.08], [0.21, 0.09]],
	"solda": [[-0.13, -0.08], [-0.04, -0.08], [-0.04, 0.0], [0.05, 0.0], [0.05, 0.07], [0.13, 0.07]],
	"ancora": [[0, -0.09], [0.016, -0.084], [0.022, -0.068], [0.01, -0.052], [0.042, -0.05], [0.042, -0.032], [0.01, -0.032], [0.01, 0.04], [0.034, 0.03], [0.046, 0.008], [0.036, 0.008], [0.058, -0.016], [0.078, 0.01], [0.066, 0.012], [0.048, 0.05], [0, 0.076], [-0.048, 0.05], [-0.066, 0.012], [-0.078, 0.01], [-0.058, -0.016], [-0.036, 0.008], [-0.046, 0.008], [-0.034, 0.03], [-0.01, 0.04], [-0.01, -0.032], [-0.042, -0.032], [-0.042, -0.05], [-0.01, -0.052], [-0.022, -0.068], [-0.016, -0.084], [0, -0.09]],
	"folha": [[-0.105, 0.045], [-0.095, -0.005], [-0.060, -0.048], [-0.010, -0.068], [0.045, -0.066], [0.100, -0.050], [0.082, 0.000], [0.045, 0.040], [-0.005, 0.060], [-0.055, 0.060],
		[-0.105, 0.045], [-0.040, 0.012], [0.040, -0.024]],
}
const ALTO := {"braco": 0.081, "unha": 0.031}  # altura da tela do salão em cima do tampo

var _pts := PackedVector2Array()
var _comp := 0.0
var _i := 0
var _solto := true
var _fora := 0.0
var _soma := 0.0
var _med := 0
var _rastro: Node3D
var _guia: Array = []
var _anel: MeshInstance3D
var _som := 0.0


func comecar() -> void:
	var des := str(cfg.get("desenho", "laco"))
	var brutos: Array = DESENHOS.get(des, [])
	match des:
		"raquete":
			var n := 5 + roundi(dif() * 2.0)
			for k in n:
				var z := lerpf(-0.105, 0.105, k / float(n - 1))
				var l := 0.085 * sqrt(maxf(1.0 - pow(z / 0.14, 2.0), 0.05)) + 0.012
				brutos.append_array([[-l, z], [l, z]] if k % 2 == 0 else [[l, z], [-l, z]])
			_raquete()
		"estrela", "coracao", "flor":
			brutos = _contorno(des)
		"laco":
			_embrulho()
		"costura":
			if dif() < 0.5:
				_perna()
			else:
				var t := Tecido.peca_aberta("vestido", cores()[0], cores()[1])
				t.position = centro() + Vector3(0, 0, -0.06)
				t.scale = Vector3(1.7, 1, 0.75)
				add_child(t)
		"solda":
			add_child(Forma.caixa(Vector3(0.34, 0.012, 0.24), Color("#1F7A4D"), centro() + Vector3(0, -0.004, 0), 0.4))
			for p in [[-0.13, -0.08], [0.13, 0.07], [-0.10, 0.05], [0.09, -0.06]]:
				add_child(Forma.caixa(Vector3(0.05, 0.02, 0.04), Color("#2A2D33"), centro() + Vector3(p[0] - signf(p[0]) * -0.02, 0.008, p[1])))
	if cfg.has("tela"):
		_tela()
	var esc := float(cfg.get("escala", 1.2 if cfg.get("tela", "") == "braco" else (1.0 if cfg.has("tela") else 1.25)))
	# pontos de 1 em 1 cm
	for k in brutos.size() - 1:
		var a := Vector2(brutos[k][0], brutos[k][1]) * esc
		var b := Vector2(brutos[k + 1][0], brutos[k + 1][1]) * esc
		var q := maxi(int(a.distance_to(b) / 0.010), 1)
		for j in q:
			_pts.append(a.lerp(b, j / float(q)))
	_pts.append(Vector2(brutos[-1][0], brutos[-1][1]) * esc)
	var cor := Color("#FFFFFF", 0.65)
	for k in range(0, _pts.size(), 2):
		var m := marca(BoxMesh.new(), cor, 4)
		(m.mesh as BoxMesh).size = Vector3(0.007, 0.0008, 0.007)
		m.position = _p3(_pts[k])
		add_child(m)
		_guia.append(m)
	_rastro = Node3D.new()
	add_child(_rastro)
	_anel = anel(0.024, 0.006, Color("#FFD23F"), 6)
	add_child(_anel)


## Desenhos que saem de conta: estrela, coração e a flor de quatro pétalas.
static func _contorno(des: String) -> Array:
	var r: Array = []
	match des:
		"estrela":
			for k in 11:
				var q := 0.084 if k % 2 == 0 else 0.038
				r.append([sin(TAU * k / 10.0) * q, 0.006 - cos(TAU * k / 10.0) * q])
		"coracao":
			for k in 25:
				var t := PI + TAU * k / 24.0
				r.append([0.0053 * 16.0 * pow(sin(t), 3.0), -0.0048 * (13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 0.008])
		"flor":
			for k in 41:
				var t := TAU * k / 40.0
				var q := 0.064 + 0.028 * cos(4.0 * t)
				r.append([sin(t) * q, -cos(t) * q])
	return r


## O braço de boneco ou a unha gigante em que se desenha: nada de agulha, é caneta mágica.
func _tela() -> void:
	if cfg["tela"] == "braco":
		var b := Forma.ajustar(Forma.peca("boneco_braco", cores()[0], Color("#64293F")), 0.74)
		b.position = CENTRO + Vector3(0, 0.0, 0.0)
		add_child(b)
		return
	var u := BonecoSalao.bolota(Vector3(0.150, 0.030, 0.130), cores()[0], CENTRO + Vector3(0, 0.0, 0.0), 0.75)
	add_child(u)
	add_child(BonecoSalao.bolota(Vector3(0.185, 0.020, 0.170), Color("#E9B58F"), CENTRO + Vector3(0, -0.006, 0.055), 0.2))


## A cor que preenche o desenho pronto (estrela, coração, folha).
func _encher() -> void:
	var pol := _pts.slice(0, _pts.size() - 1)
	if str(cfg.get("desenho", "")) == "folha":  # sem a nervura
		pol = PackedVector2Array(DESENHOS["folha"].slice(0, 10).map(func(p): return Vector2(p[0], p[1]) * (1.2 if cfg.get("tela", "") == "braco" else 1.0)))
	var mi := BonecoSalao.recorte(pol, 0.0004, Color(str(cfg["cheio"])))
	mi.position = centro() + Vector3(0, 0.0012, 0)
	mi.scale = Vector3(0.05, 1, 0.05)
	add_child(mi)
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _raquete() -> void:
	var aro := TorusMesh.new()
	aro.inner_radius = 0.130
	aro.outer_radius = 0.150
	aro.material = Forma.material(cores()[0], 0.6)
	var mi := MeshInstance3D.new()
	mi.mesh = aro
	mi.scale = Vector3(1.0, 1.0, 1.22)
	mi.position = centro()
	add_child(mi)
	add_child(Forma.caixa(Vector3(0.03, 0.022, 0.22), Color("#2A2D33"), centro() + Vector3(0, 0, 0.285)))
	for k in 7:
		add_child(Forma.caixa(Vector3(0.0025, 0.002, 0.30 * sqrt(1.0 - pow((k - 3) / 3.9, 2.0))), Color("#F5F1E6"), centro() + Vector3((k - 3) * 0.034, 0.0, 0)))


## A barra da calça vista de perto: uma perna só, larga o bastante pra linha inteira cair no pano (nas duas ela passava pelo vão).
func _perna() -> void:
	var t := Tecido.new()
	t._por(PackedVector2Array([Vector2(-0.27, -0.24), Vector2(0.27, -0.24), Vector2(0.31, 0.17), Vector2(-0.31, 0.17)]), 0, false)
	for faixa: Array in [[Vector2(0.215, -0.24), Vector2(0.222, -0.24), Vector2(0.254, 0.17), Vector2(0.247, 0.17)], [Vector2(-0.309, 0.153), Vector2(0.309, 0.153), Vector2(0.31, 0.160), Vector2(-0.31, 0.160)]]:
		t._por(PackedVector2Array(faixa), 0, true)
	var mi := MeshInstance3D.new()
	mi.mesh = Tecido.malha(t.pedacos, cores()[0], cores()[1])
	mi.material_override = Tecido.material()
	mi.position = centro()
	add_child(mi)


func _embrulho() -> void:
	add_child(Forma.caixa(Vector3(0.44, 0.09, 0.32), cores()[0], centro() + Vector3(0, -0.047, 0), 0.3))


func plano() -> float:
	return centro().y + 0.006


func centro() -> Vector3:
	if cfg.has("tela"):
		return CENTRO + Vector3(0, float(ALTO.get(cfg["tela"], 0.0)), 0)
	return CENTRO + (Vector3(0, 0.092, 0) if str(cfg.get("desenho", "laco")) == "laco" else Vector3.ZERO)


func _p3(v: Vector2, y := 0.004) -> Vector3:
	return centro() + Vector3(v.x, y, v.y)


func progresso() -> float:
	return float(_i) / maxf(_pts.size() - 1, 1.0)


func _passe() -> float:
	return lerpf(0.045, 0.030, dif())


func apertar() -> void:
	if perto(_p3(_pts[_i]), 0.06):
		_solto = false


func soltar() -> void:
	_solto = true


func andar(delta: float) -> void:
	_anel.visible = not terminou
	_anel.position = _p3(_pts[_i], 0.008)
	_anel.scale = Vector3(1, 0.15, 1) * (1.0 + 0.1 * sin(tempo * 8.0))
	if terminou or _solto:
		return
	var v := Vector2(ponta.x - centro().x, ponta.z - centro().z)
	# avança enquanto o ponteiro passa pelos próximos pontos
	for salto in 8:
		if _i >= _pts.size() - 1:
			break
		var prox := _pts[mini(_i + 1, _pts.size() - 1)]
		var dir := (prox - _pts[_i]).normalized()
		var passou := (v - _pts[_i]).dot(dir) >= 0.006 or v.distance_to(prox) < 0.022 \
			or v.distance_to(_pts[mini(_i + 3, _pts.size() - 1)]) < 0.010  # numa quina basta chegar perto, ou já ter virado
		if not passou or v.distance_to(prox) > _passe() * 1.4:
			break
		_soma += absf((v - prox).dot(dir.orthogonal()))
		_med += 1
		_desenhar(_pts[_i], prox)
		_i += 1
		_som -= 1.0
	if _som <= 0.0:
		_som = 6.0
		Visuais.tocar({"solda": "chapa_chiando", "costura": "carretilha_corte", "raquete": "cabide_arara"}.get(str(cfg.get("desenho", "")), "embrulhar_som"), -16.0, 1.2)
	if v.distance_to(_pts[_i]) > _passe() * 2.0:
		_solto = true
		errou(_p3(_pts[_i]), "of_escapou")
	if _i >= _pts.size() - 1:
		var m := _soma / maxf(_med, 1.0)
		if str(cfg.get("desenho", "laco")) == "laco":
			_laco()
		elif cfg.has("cheio"):
			_encher()
		fim(nota_de(1.0 - erros * 0.16 - maxf(m - 0.006, 0.0) * 28.0), 0.9)


func _desenhar(a: Vector2, b: Vector2) -> void:
	var des := str(cfg.get("desenho", "laco"))
	if des == "costura" and _i % 3 == 2:
		return
	var esp: float = {"laco": 0.018, "raquete": 0.004, "costura": 0.005, "solda": 0.009}.get(des, 0.01)
	var t := Forma.caixa(Vector3(a.distance_to(b) + 0.001, 0.003 if des != "solda" else 0.005, esp), cores()[1] if des != "solda" else Color("#C6CCD2"), _p3((a + b) / 2.0, 0.002 + _i * 0.00001), 0.6)
	t.rotation.y = -(b - a).angle()
	_rastro.add_child(t)


## O laço pronto, fofo.
func _laco() -> void:
	for s in [-1.0, 1.0]:
		var t := TorusMesh.new()
		t.inner_radius = 0.018
		t.outer_radius = 0.045
		t.material = Forma.material(cores()[1], 0.5)
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.scale = Vector3(1.4, 1.0, 0.8)
		mi.position = _p3(Vector2(s * 0.055, 0), 0.02)
		mi.rotation.z = s * 0.35
		add_child(mi)
	var no := Forma.esfera(0.020, cores()[1], _p3(Vector2.ZERO, 0.022), 0.5)
	add_child(no)
	Efeitos.pulinho(no)


func demo() -> Array:
	var r: Array = []
	for k in range(0, mini(_pts.size(), 45), 6):
		r.append(_p3(_pts[k]))
	return demo_passar(r, 1.8)
