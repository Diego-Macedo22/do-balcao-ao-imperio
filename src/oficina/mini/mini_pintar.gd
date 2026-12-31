class_name MiniPintar
extends MiniOficina
## Pintar por zonas: molha o pincel no pote e passa em cada parte da cor que a etiqueta dela pede. Cor trocada mancha.
## base (modelo por baixo, no lugar dos dedos de caixa; precisa de `largura`) e macio (zonas arredondadas: unha, mecha, argila).
## cfg: desenho ("miniatura", "unhas", "mechas", "capacete") ou zonas ([[x, z, largura, fundo, cor (índice), altura]]), paleta ([cores]), base (cor do fundo).

const DESENHOS := {
	"miniatura": {"zonas": [[0.0, -0.15, 0.09, 0.09, 0, 0.05], [0.0, -0.045, 0.13, 0.10, 1, 0.045], [-0.095, -0.045, 0.045, 0.11, 0, 0.035],
		[0.095, -0.045, 0.045, 0.11, 0, 0.035], [-0.036, 0.075, 0.058, 0.12, 2, 0.04], [0.036, 0.075, 0.058, 0.12, 2, 0.04], [0.16, -0.06, 0.03, 0.20, 3, 0.03]],
		"paleta": ["#F2C9A0", "#D9382E", "#2F6FD6", "#C6CCD2"], "fundo": "#8E8577"},
	"unhas": {"zonas": [[-0.17, -0.03, 0.05, 0.075, 0, 0.03], [-0.085, -0.11, 0.052, 0.08, 1, 0.03], [0.0, -0.135, 0.054, 0.085, 0, 0.03],
		[0.085, -0.11, 0.052, 0.08, 1, 0.03], [0.17, 0.0, 0.058, 0.075, 2, 0.03]], "paleta": ["#B0305C", "#F2B33D", "#4BA3A0"], "fundo": "#E3B48C", "dedos": true},
	"mechas": {"zonas": [[-0.15, -0.02, 0.05, 0.24, 0, 0.03], [-0.09, -0.03, 0.05, 0.27, 1, 0.034], [-0.03, -0.035, 0.05, 0.28, 0, 0.036],
		[0.03, -0.035, 0.05, 0.28, 2, 0.036], [0.09, -0.03, 0.05, 0.27, 0, 0.034], [0.15, -0.02, 0.05, 0.24, 1, 0.03]],
		"paleta": ["#7A3E22", "#E0A03A", "#C2456B"], "fundo": "#4A3428"},
	"capacete": {"zonas": [[-0.11, 0.0, 0.07, 0.22, 0, 0.05], [0.0, 0.0, 0.13, 0.25, 1, 0.07], [0.11, 0.0, 0.07, 0.22, 0, 0.05], [0.0, 0.15, 0.20, 0.035, 2, 0.04]],
		"paleta": ["#2F6FD6", "#F5F5F5", "#F2B33D"], "fundo": "#2A2D33"},
}
const POTE_X := -0.36

var _zonas: Array = []  # {no, mi, p, t, cor, v}
var _potes: Array = []
var _cor := -1
var _pincel: Node3D
var _cerda: MeshInstance3D
var _ant := Vector3.ZERO
var _som := 0.0
var _reclamou := 0.0


func _d() -> Dictionary:
	return DESENHOS.get(str(cfg.get("desenho", "miniatura")), DESENHOS["miniatura"])


func comecar() -> void:
	var d := _d()
	var pal: Array = cfg.get("paleta", d["paleta"])
	var zs: Array = cfg.get("zonas", d["zonas"])
	var crua := Color(str(cfg.get("fundo", d["fundo"])))
	var c := centro() + Vector3(0.06, 0, 0.02)
	var macio: bool = cfg.get("macio", false)
	if cfg.has("base"):
		var b := MontagemOficina.montar(cfg, true)
		b.position += c
		add_child(b)
	elif d.get("dedos", false):  # a mão embaixo das unhas
		add_child(Forma.caixa(Vector3(0.30, 0.03, 0.16), crua, c + Vector3(0, 0.012, 0.13), 0.2))
		for z: Array in zs:
			add_child(Forma.caixa(Vector3(0.062, 0.026, 0.20), crua, c + Vector3(z[0], 0.012, z[1] + 0.09), 0.2))
	for z: Array in zs:
		var no := Node3D.new()
		no.position = c + Vector3(z[0], 0, z[1])
		add_child(no)
		var mi := Forma.caixa(Vector3(z[2], z[5], z[3]), Color.WHITE, Vector3(0, z[5] / 2.0, 0), 0.4)
		var m := StandardMaterial3D.new()
		m.albedo_color = crua.lightened(0.25)
		m.roughness = 0.6
		if macio:
			mi.mesh = BonecoSalao.bola_barata(0.5, 20)
			mi.scale = Vector3(z[2], maxf(minf(z[2], z[3]) * 0.42, 0.014), z[3])
			mi.position.y = z[5]
			no.rotation.y = deg_to_rad(float(z[6])) if z.size() > 6 else 0.0
		mi.material_override = m
		no.add_child(mi)
		var bola := marca(SphereMesh.new(), Color(str(pal[z[4]])), 6)
		(bola.mesh as SphereMesh).radius = 0.0085
		(bola.mesh as SphereMesh).height = 0.017
		bola.position = Vector3(0, z[5] + 0.006, 0)
		no.add_child(bola)
		var n := letreiro(str(int(z[4]) + 1), 30)
		n.position = Vector3(0, z[5] + 0.024, 0)
		no.add_child(n)
		_zonas.append({"no": no, "mat": m, "crua": m.albedo_color, "p": no.position, "t": Vector2(z[2], z[3]), "cor": int(z[4]), "v": 0.0, "dica": [bola, n], "alto": z[5]})
	for i in pal.size():
		var p := centro() + Vector3(POTE_X, 0, -0.15 + i * 0.115)
		add_child(Forma.cilindro(0.040, 0.045, Color("#F6F1E7"), p + Vector3(0, 0.022, 0), 0.6))
		add_child(Forma.cilindro(0.033, 0.006, Color(str(pal[i])), p + Vector3(0, 0.046, 0), 0.7))
		var l := letreiro(str(i + 1), 34)
		l.position = p + Vector3(0.0, 0.075, 0)
		add_child(l)
		_potes.append({"p": p, "cor": Color(str(pal[i]))})
	_pincel = Node3D.new()
	_pincel.add_child(Forma.cilindro(0.006, 0.13, Color("#8F6038"), Vector3(0, 0.095, 0), 0.5))
	_pincel.add_child(Forma.cilindro(0.008, 0.018, Color("#C6CCD2"), Vector3(0, 0.028, 0), 0.8))
	_cerda = Forma.cilindro(0.003, 0.022, Color("#F5F1E6"), Vector3(0, 0.010, 0), 0.2, 0.009)
	_pincel.add_child(_cerda)
	_pincel.rotation = Vector3(0.35, 0, -0.35)
	add_child(_pincel)


func plano() -> float:
	return centro().y + 0.045


func progresso() -> float:
	var s := 0.0
	for z: Dictionary in _zonas:
		s += float(z["v"])
	return s / maxf(_zonas.size(), 1.0)


func apertar() -> void:
	_ant = ponta
	for i in _potes.size():
		if perto(_potes[i]["p"], 0.055):
			_cor = i
			_cerda.material_override = Forma.material(_potes[i]["cor"], 0.7)
			Visuais.tocar("mergulho" if ResourceLoader.exists("res://assets/audio/sfx/mergulho.wav") else "pegar", -10.0)
			return


func andar(delta: float) -> void:
	_pincel.position = ponta + Vector3(0, -0.012 if apertado else 0.02, 0)
	var d := minf(Vector2(ponta.x - _ant.x, ponta.z - _ant.z).length(), 0.06)
	_ant = ponta
	_som -= delta
	_reclamou -= delta
	if terminou or not apertado or d <= 0.0005:
		return
	for z: Dictionary in _zonas:
		var t: Vector2 = z["t"]
		if absf(ponta.x - z["p"].x) > t.x / 2.0 + 0.008 or absf(ponta.z - z["p"].z) > t.y / 2.0 + 0.008 or z["v"] >= 1.0:
			continue
		if _cor < 0:
			if _reclamou <= 0.0:
				_reclamou = 1.2
				recado(Dados.t("of_molhe"), ponta + Vector3(0, 0.06, 0), cor_nota("torto"), 30)
			return
		if _cor != z["cor"]:
			if _reclamou <= 0.0:
				_reclamou = 1.0
				errou(z["p"], "of_cor_errada")
				z["v"] = maxf(float(z["v"]) - 0.25, 0.0)
			return
		z["v"] = minf(float(z["v"]) + d * lerpf(7.0, 5.0, dif()) * 0.10 / maxf(t.y, 0.06), 1.0)
		(z["mat"] as StandardMaterial3D).albedo_color = (z["crua"] as Color).lerp(_potes[_cor]["cor"], float(z["v"]))
		if _som <= 0.0:
			_som = 0.22
			Visuais.tocar("esfregar", -14.0, 1.3)
		if z["v"] >= 1.0:
			for x: Node3D in z["dica"]:
				x.visible = false
			(z["mat"] as StandardMaterial3D).roughness = 0.25
			Visuais.tocar("limpou", -9.0)
			recado("✦", z["p"] + Vector3(0, 0.07, 0), Color("#FFF3B0"), 40, 0.5)
		break
	if progresso() >= 0.999:
		fim(nota_por(10.0 + _zonas.size() * 2.6, 0.14), 0.9)


func demo() -> Array:
	var p: Vector3 = _potes[0]["p"]
	var z: Vector3 = _zonas[0]["p"]
	return [[0.01, p, false], [0.4, p, true], [0.2, p, false], [0.6, z, false], [0.2, z, true], [0.3, z + Vector3(0, 0, 0.04), true], [0.3, z - Vector3(0, 0, 0.04), true], [0.3, z, false]]


func jogada() -> Array:
	for z: Dictionary in _zonas:
		if z["v"] < 1.0:
			if _cor != z["cor"]:
				return ["tocar", _potes[z["cor"]]["p"]]
			var f := Vector3(0, 0, (z["t"] as Vector2).y * 0.4)
			return ["passar", [z["p"] - f, z["p"] + f, z["p"] - f, z["p"] + f]]
	return []
