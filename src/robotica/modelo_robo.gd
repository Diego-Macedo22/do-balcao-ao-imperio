class_name ModeloRobo
extends Node3D
## O robô em 3D, montado das peças que ele tem: rodas, motor à vista, bateria nas costas, antena da placa, olhos do sensor, carcaça na
## cor escolhida e a ferramenta na frente (+Z). Quem usa chama `andar(velocidade)` pra rodas girarem e `mexer(...)` na ferramenta.

const ALTURA := {"roda_pequena": 0.13, "roda_grande": 0.19, "roda_esteira": 0.15, "roda_omni": 0.14, "roda_chiclete": 0.17}
const ESCURO := Color("#2E3440")
const METAL := Color("#AEB6BD")
const OURO := Color("#FFC93C")

static var _malhas := {}

var robo: Dictionary
var rodas: Array = []
var ferramenta: Node3D
var garras: Array = []  # [nó, lado]
var olhos: Node3D
var corpo: Node3D
var _fumaca: CPUParticles3D
var _chassi := true
var _pisca := 2.0
var _bate := 0.0


static func criar(r: Dictionary, chassi := true) -> ModeloRobo:
	var m := ModeloRobo.new()
	m.robo = r
	m._chassi = chassi
	m.montar()
	return m


## Uma peça sozinha, pras fotos dos cartões (Vitrine, id "rob:<modelo>").
static func so_a_peca(modelo: String) -> ModeloRobo:
	return criar({"cores": ["#E8643C", "#F7C548"], "pecas": {str(Robotica.comp(modelo)["lugar"]): {"m": modelo, "q": 1.0}}}, false)


## Caixa de quina macia (a mesma conta do gerador de modelos em Python).
static func macia(t: Vector3, q: float, cor: Color, pos := Vector3.ZERO, brilho := 0.4) -> MeshInstance3D:
	var k := "%s|%s" % [t, q]
	if not _malhas.has(k):
		var h := t / 2.0
		q = minf(q, minf(h.x, minf(h.y, h.z)) * 0.95)
		var dentro := h - Vector3.ONE * q
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base := 0
		for eixo in 3:
			var a := (eixo + 1) % 3
			var b := (eixo + 2) % 3
			for s: float in [1.0, -1.0]:
				var la := [-h[a], -h[a] + q * 0.3, -dentro[a], dentro[a], h[a] - q * 0.3, h[a]]
				var lb := [-h[b], -h[b] + q * 0.3, -dentro[b], dentro[b], h[b] - q * 0.3, h[b]]
				for u: float in la:
					for v: float in lb:
						var p := Vector3.ZERO
						p[eixo] = s * h[eixo]
						p[a] = u
						p[b] = v
						var d := p.clamp(-dentro, dentro)
						var n := (p - d).normalized()
						st.set_normal(n)
						st.add_vertex(d + n * q)
				for i in 5:
					for j in 5:
						var c := base + i * 6 + j
						var f := [c, c + 7, c + 6, c, c + 1, c + 7] if s > 0.0 else [c, c + 6, c + 7, c, c + 7, c + 1]
						for x: int in f:
							st.add_index(x)
				base += 36
		_malhas[k] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _malhas[k]
	mi.material_override = Forma.material(cor, brilho)
	mi.position = pos
	return mi


func _mod(lugar: String) -> String:
	return str((robo["pecas"] as Dictionary).get(lugar, {}).get("m", ""))


func montar() -> void:
	Forma.remover_filhos(self)
	rodas = []
	garras = []
	ferramenta = null
	olhos = null
	var c1 := Color(str(robo["cores"][0]))
	var c2 := Color(str(robo["cores"][1]))
	var alto: float = ALTURA.get(_mod("base"), 0.07)
	corpo = Node3D.new()
	corpo.position.y = alto
	add_child(corpo)
	_base(_mod("base"), c2)
	# o chassi aparece sempre: é onde tudo encaixa
	if _chassi:
		corpo.add_child(macia(Vector3(0.36, 0.045, 0.44), 0.015, ESCURO, Vector3(0, 0.0, 0)))
	_motor(_mod("motor"))
	_engrenagem(_mod("engrenagem"))
	_carcaca(_mod("carcaca"), c1, c2)
	_bateria(_mod("bateria"))
	_cerebro(_mod("cerebro"))
	_cabo(_mod("cabo"))
	_sensor(_mod("sensor"), c2)
	_ferramenta(_mod("ferramenta"), c2)


func _base(m: String, c2: Color) -> void:
	match m:
		"":
			return
		"roda_esteira":
			for x: float in [-0.24, 0.24]:
				add_child(macia(Vector3(0.13, 0.20, 0.54), 0.09, ESCURO, Vector3(x, 0.10, 0), 0.1))
				for k in 3:
					var d := _eixo(Vector3(x + 0.066 * signf(x), 0.10, -0.16 + 0.16 * k))
					d.add_child(_deitado(0.055, 0.02, c2))
					d.add_child(Forma.caixa(Vector3(0.026, 0.085, 0.018), METAL))
				for k in 7:
					add_child(Forma.caixa(Vector3(0.136, 0.018, 0.03), Color("#4A5160"), Vector3(x, 0.20, -0.20 + 0.067 * k)))
		_:
			var r: float = {"roda_pequena": 0.085, "roda_grande": 0.145, "roda_omni": 0.10, "roda_chiclete": 0.125}[m]
			var larga: float = {"roda_pequena": 0.07, "roda_grande": 0.065, "roda_omni": 0.085, "roda_chiclete": 0.12}[m]
			for x: float in [-1.0, 1.0]:
				for z: float in [-0.15, 0.15]:
					var d := _eixo(Vector3(x * (0.20 + larga / 2.0), r, z))
					d.add_child(_deitado(r, larga, Color("#F06CA8") if m == "roda_chiclete" else ESCURO))
					d.add_child(_deitado(r * 0.56, larga + 0.014, c2))
					d.add_child(_deitado(r * 0.2, larga + 0.03, METAL))
					for k in (8 if m == "roda_omni" else 5):  # roletes ou parafusos: é por eles que se vê girar
						var t := TAU * k / (8.0 if m == "roda_omni" else 5.0)
						var onde := Vector3(0, cos(t), sin(t)) * r * (0.94 if m == "roda_omni" else 0.38)
						if m == "roda_omni":
							d.add_child(Forma.esfera(0.026, Color("#F2B33D"), onde))
						else:
							d.add_child(Forma.caixa(Vector3(larga + 0.022, 0.016, 0.016), ESCURO, onde))


func _eixo(p: Vector3) -> Node3D:
	var d := Node3D.new()
	d.position = p
	add_child(d)
	rodas.append(d)
	return d


static func _deitado(r: float, larga: float, cor: Color) -> MeshInstance3D:
	var c := Forma.cilindro(r, larga, cor, Vector3.ZERO, 0.3)
	c.rotation.z = PI / 2.0
	return c


func _motor(m: String) -> void:
	if m == "":
		return
	var cor: Color = {"motor_brinquedo": Color("#E8C15A"), "motor_passo": Color("#5A6472"), "motor_forte": Color("#B5482F"), "motor_corrida": Color("#2FA7C9"), "motor_trovao": Color("#7B2FD6")}[m]
	var t: float = {"motor_brinquedo": 0.045, "motor_passo": 0.055, "motor_forte": 0.075, "motor_corrida": 0.055, "motor_trovao": 0.065}[m]
	for x: float in [-0.10, 0.10]:
		var c := Forma.cilindro(t, 0.15, cor, Vector3(x, 0.05, -0.245), 0.6)
		c.rotation.x = PI / 2.0
		corpo.add_child(c)
		var ponta := Forma.cilindro(t * 0.62, 0.05, METAL if m != "motor_trovao" else OURO, Vector3(x, 0.05, -0.33), 0.8)
		ponta.rotation.x = PI / 2.0
		corpo.add_child(ponta)


func _engrenagem(m: String) -> void:
	if m == "":
		return
	var cor: Color = {"eng_simples": METAL, "eng_forca": Color("#D98A3D"), "eng_longa": Color("#8FA7C9"), "eng_cristal": Color("#4BE0C4")}[m]
	for x: float in [-0.186, 0.186]:
		var d := Node3D.new()
		d.position = Vector3(x, 0.085, 0.0)
		corpo.add_child(d)
		rodas.append(d)
		d.add_child(_deitado(0.05, 0.02, cor))
		for k in 4:
			var dente := Forma.caixa(Vector3(0.018, 0.122, 0.022), cor, Vector3.ZERO, 0.6)
			dente.rotation.x = PI / 4.0 * k
			d.add_child(dente)


func _carcaca(m: String, c1: Color, c2: Color) -> void:
	match m:
		"car_papelao":
			corpo.add_child(macia(Vector3(0.32, 0.23, 0.34), 0.012, Color("#C99A63"), Vector3(0, 0.14, 0), 0.05))
			corpo.add_child(macia(Vector3(0.325, 0.05, 0.10), 0.01, c1, Vector3(0, 0.17, 0.0), 0.05))
			corpo.add_child(Forma.caixa(Vector3(0.06, 0.005, 0.345), Color("#E8D3A4"), Vector3(0, 0.257, 0)))
		"car_plastico":
			corpo.add_child(macia(Vector3(0.35, 0.25, 0.38), 0.085, c1, Vector3(0, 0.145, 0), 0.55))
			corpo.add_child(macia(Vector3(0.24, 0.035, 0.24), 0.016, c2, Vector3(0, 0.268, -0.01), 0.5))
		"car_bolha":
			var b := Forma.esfera(0.20, c1, Vector3(0, 0.125, 0), 0.7)
			b.scale = Vector3(0.95, 0.82, 1.02)
			corpo.add_child(b)
			var faixa := Forma.cilindro(0.196, 0.035, c2, Vector3(0, 0.10, 0), 0.5)
			faixa.scale.z = 1.06
			corpo.add_child(faixa)
		"car_aluminio":
			corpo.add_child(macia(Vector3(0.35, 0.24, 0.39), 0.03, c1, Vector3(0, 0.14, 0), 0.7))
			for x: float in [-1.0, 1.0]:
				corpo.add_child(macia(Vector3(0.02, 0.15, 0.27), 0.008, Color("#D5DBE0"), Vector3(x * 0.178, 0.16, -0.01), 0.8))
			corpo.add_child(macia(Vector3(0.27, 0.02, 0.30), 0.008, Color("#D5DBE0"), Vector3(0, 0.262, 0), 0.8))
			corpo.add_child(macia(Vector3(0.10, 0.012, 0.31), 0.005, c2, Vector3(0, 0.274, 0)))
		"car_aco":
			corpo.add_child(macia(Vector3(0.39, 0.25, 0.43), 0.035, c1, Vector3(0, 0.14, 0), 0.5))
			for y: float in [0.055, 0.225]:
				corpo.add_child(macia(Vector3(0.41, 0.04, 0.45), 0.012, Color("#6B7480"), Vector3(0, y, 0), 0.7))
			for x: float in [-1.0, 1.0]:
				for z: float in [-0.16, 0.0, 0.16]:
					corpo.add_child(Forma.esfera(0.016, OURO, Vector3(x * 0.203, 0.225, z), 0.7))
			corpo.add_child(macia(Vector3(0.16, 0.05, 0.20), 0.016, c2, Vector3(0, 0.275, -0.04)))
		"car_carbono":
			corpo.add_child(macia(Vector3(0.34, 0.20, 0.42), 0.06, Color("#23262E"), Vector3(0, 0.12, 0), 0.75))
			for x: float in [-1.0, 1.0]:
				var asa := macia(Vector3(0.03, 0.15, 0.30), 0.012, c1, Vector3(x * 0.168, 0.16, -0.04), 0.7)
				asa.rotation.z = -x * 0.22
				corpo.add_child(asa)
			var aba := macia(Vector3(0.32, 0.02, 0.09), 0.008, c2, Vector3(0, 0.285, -0.19), 0.7)
			aba.rotation.x = 0.25
			corpo.add_child(aba)
			for x: float in [-0.10, 0.10]:
				corpo.add_child(macia(Vector3(0.018, 0.08, 0.04), 0.006, METAL, Vector3(x, 0.245, -0.19)))


func _topo() -> float:
	return {"": 0.03, "car_papelao": 0.255, "car_plastico": 0.28, "car_bolha": 0.285, "car_aluminio": 0.275, "car_aco": 0.265, "car_carbono": 0.22}[_mod("carcaca")]


func _bateria(m: String) -> void:
	if m == "":
		return
	var y := 0.13 if _mod("carcaca") != "" else 0.08
	match m:
		"bat_pilhas":
			for x: float in [-0.06, 0.0, 0.06]:
				corpo.add_child(Forma.cilindro(0.025, 0.11, Color("#2E3440"), Vector3(x, y, -0.20), 0.5))
				corpo.add_child(Forma.cilindro(0.026, 0.035, Color("#D98A3D"), Vector3(x, y + 0.05, -0.20), 0.7))
		"bat_litio":
			corpo.add_child(macia(Vector3(0.20, 0.10, 0.05), 0.015, Color("#3E8A5E"), Vector3(0, y, -0.20)))
			corpo.add_child(Forma.caixa(Vector3(0.11, 0.03, 0.008), Color("#D7F5DD"), Vector3(0, y, -0.227)))
		"bat_blocao":
			corpo.add_child(macia(Vector3(0.28, 0.17, 0.12), 0.015, ESCURO, Vector3(0, y + 0.02, -0.22)))
			corpo.add_child(macia(Vector3(0.285, 0.04, 0.125), 0.01, Color("#D9382E"), Vector3(0, y + 0.07, -0.22)))
			for x: float in [-0.08, 0.08]:
				corpo.add_child(Forma.cilindro(0.016, 0.035, METAL, Vector3(x, y + 0.12, -0.22), 0.8))
		"bat_solar":
			corpo.add_child(macia(Vector3(0.18, 0.09, 0.05), 0.015, OURO, Vector3(0, y, -0.20)))
			var painel := Node3D.new()
			painel.position = Vector3(0, _topo() + 0.075, -0.17)
			painel.rotation.x = -0.45
			painel.add_child(macia(Vector3(0.28, 0.012, 0.15), 0.004, Color("#1D3F73"), Vector3.ZERO, 0.85))
			for k in 3:
				painel.add_child(Forma.caixa(Vector3(0.004, 0.014, 0.15), Color("#9CC4F0"), Vector3(-0.07 + 0.07 * k, 0.001, 0)))
			corpo.add_child(painel)


func _cerebro(m: String) -> void:
	if m == "":
		return
	var cor: Color = {"placa_basica": Color("#D9382E"), "placa_dupla": Color("#F2B33D"), "ctrl_central": Color("#2FA7FF"), "ctrl_vagalume": Color("#B6FF3C")}[m]
	var y := _topo()
	for x: float in ([-0.085, 0.085] if m in ["placa_dupla", "ctrl_central"] else [0.10]):
		corpo.add_child(Forma.cilindro(0.007, 0.12, METAL, Vector3(x, y + 0.055, -0.09), 0.8))
		corpo.add_child(brilhante(Forma.esfera(0.021 if m != "ctrl_vagalume" else 0.034, cor, Vector3(x, y + 0.12, -0.09)), cor))


static func brilhante(mi: MeshInstance3D, cor: Color, forca := 0.9) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	mi.material_override = m
	return mi


func _cabo(m: String) -> void:
	if m == "":
		return
	var cores: Array = {"cabo_remendo": ["#D9382E", "#F2B33D"], "cabo_flex": ["#2F6FD6", "#2F6FD6"], "cabo_prata": ["#E8EEF4", "#E8EEF4"]}[m]
	for k in 2:
		var x := -0.13 + 0.26 * k
		for j in 5:  # o fio sai do motor e entra na carcaça num arco
			var t := j / 4.0
			corpo.add_child(Forma.esfera(0.013, Color(str(cores[k])), Vector3(x, 0.09 + sin(t * PI) * 0.06, -0.27 + t * 0.09), 0.6))


func _sensor(m: String, c2: Color) -> void:
	olhos = Node3D.new()
	var y: float = {"": 0.05, "car_bolha": 0.15, "car_carbono": 0.13}.get(_mod("carcaca"), 0.165)
	var z: float = {"": 0.17, "car_papelao": 0.172, "car_plastico": 0.19, "car_bolha": 0.19, "car_aluminio": 0.196, "car_aco": 0.222, "car_carbono": 0.205}[_mod("carcaca")]
	olhos.position = Vector3(0, y, z)
	corpo.add_child(olhos)
	match m:
		"":
			if _mod("cerebro") != "" and _mod("carcaca") != "":  # sem sensor ele só tem dois botões de olho
				for x: float in [-0.05, 0.05]:
					olhos.add_child(Forma.esfera(0.018, ESCURO, Vector3(x, 0, 0), 0.8))
		"cam_olhao":
			for x: Array in [[0.072, 0.05, ESCURO], [0.058, 0.064, Color("#F5F5F5")], [0.036, 0.074, Color("#2FA7FF")], [0.018, 0.080, ESCURO]]:
				var d := Forma.cilindro(x[0], x[1], x[2], Vector3.ZERO, 0.8)
				d.rotation.x = PI / 2.0
				olhos.add_child(d)
		"cam_coruja":
			for lado: float in [-0.062, 0.062]:
				for x: Array in [[0.058, 0.05, OURO], [0.046, 0.06, ESCURO], [0.026, 0.066, Color("#FFD23F")]]:
					var d := Forma.cilindro(x[0], x[1], x[2], Vector3(lado, 0, 0), 0.8)
					d.rotation.x = PI / 2.0
					if x[2] == Color("#FFD23F"):
						brilhante(d, x[2])
					olhos.add_child(d)
		_:
			olhos.add_child(macia(Vector3(0.22, 0.10, 0.04), 0.018, Color("#16232E"), Vector3.ZERO, 0.8))
			var cor: Color = {"sen_toque": Color("#FFD23F"), "sen_ultra": Color("#4BE0C4"), "sen_linha": Color("#FF7AB6")}[m]
			for x: float in [-0.052, 0.052]:
				var o := Forma.esfera(0.026, cor, Vector3(x, 0, 0.018))
				o.scale.z = 0.4
				olhos.add_child(brilhante(o, cor, 1.2))
			if m == "sen_ultra":
				for x: float in [-0.13, 0.13]:
					var d := Forma.cilindro(0.026, 0.035, METAL, Vector3(x, -0.01, 0), 0.8)
					d.rotation.x = PI / 2.0
					olhos.add_child(d)
			elif m == "sen_linha":
				olhos.add_child(macia(Vector3(0.16, 0.02, 0.05), 0.006, c2, Vector3(0, -y + 0.01, 0.02)))


func _ferramenta(m: String, c2: Color) -> void:
	if m == "":
		return
	ferramenta = Node3D.new()
	ferramenta.position = Vector3(0, 0.04, 0.21)
	corpo.add_child(ferramenta)
	match m:
		"braco_garra", "braco_polvo":
			for x: float in [-1.0, 1.0]:
				var g := Node3D.new()
				g.position = Vector3(x * 0.12, 0, 0)
				ferramenta.add_child(g)
				garras.append([g, x])
				if m == "braco_garra":
					g.add_child(macia(Vector3(0.045, 0.06, 0.15), 0.014, OURO.darkened(0.05), Vector3(0, 0, 0.07)))
					var ponta := macia(Vector3(0.035, 0.07, 0.09), 0.012, ESCURO, Vector3(-x * 0.022, 0, 0.165))
					ponta.rotation.y = -x * 0.55
					g.add_child(ponta)
				else:
					for k in 6:
						g.add_child(Forma.esfera(0.042 - 0.004 * k, Color("#B65BD6") if k % 2 == 0 else Color("#D88CF0"), Vector3(-x * 0.012 * k * k * 0.35, 0.02 * sin(k * 1.1), 0.035 * k), 0.6))
		"braco_ima":
			ferramenta.add_child(macia(Vector3(0.06, 0.05, 0.12), 0.012, ESCURO, Vector3(0, 0.02, 0.05)))
			for x: float in [-0.07, 0.07]:
				ferramenta.add_child(macia(Vector3(0.055, 0.06, 0.11), 0.014, Color("#D9382E"), Vector3(x, 0.02, 0.13)))
				ferramenta.add_child(macia(Vector3(0.057, 0.062, 0.04), 0.012, Color("#E8EEF4"), Vector3(x, 0.02, 0.20), 0.8))
			ferramenta.add_child(macia(Vector3(0.19, 0.06, 0.05), 0.014, Color("#D9382E"), Vector3(0, 0.02, 0.08)))
		"braco_bandeja":
			ferramenta.add_child(macia(Vector3(0.34, 0.02, 0.26), 0.008, c2, Vector3(0, -0.02, 0.14), 0.5))
			for x: float in [-0.165, 0.165]:
				ferramenta.add_child(macia(Vector3(0.018, 0.05, 0.26), 0.006, METAL, Vector3(x, 0.0, 0.14), 0.7))
		"atu_pa":
			var pa := macia(Vector3(0.48, 0.15, 0.03), 0.012, OURO.darkened(0.08), Vector3(0, 0.0, 0.10), 0.5)
			pa.rotation.x = 0.42
			ferramenta.add_child(pa)
			for k in 4:
				var f := Forma.caixa(Vector3(0.05, 0.15, 0.006), ESCURO, Vector3(-0.16 + 0.107 * k, 0.005, 0.118))
				f.rotation = Vector3(0.42, 0, 0.5)
				f.scale.y = 0.85
				ferramenta.add_child(f)
		"atu_mola":
			for k in 5:
				var anel := Forma.cilindro(0.045, 0.012, METAL, Vector3(0, 0.03, 0.02 + 0.024 * k), 0.8)
				anel.rotation.x = PI / 2.0
				ferramenta.add_child(anel)
			ferramenta.add_child(macia(Vector3(0.15, 0.12, 0.08), 0.035, Color("#D9382E"), Vector3(0, 0.03, 0.17), 0.5))
		"atu_aspirador":
			ferramenta.add_child(macia(Vector3(0.44, 0.06, 0.12), 0.025, c2, Vector3(0, -0.03, 0.08), 0.5))
			ferramenta.add_child(macia(Vector3(0.40, 0.025, 0.04), 0.008, ESCURO, Vector3(0, -0.06, 0.13)))
			var tubo := Forma.cilindro(0.032, 0.14, METAL, Vector3(0, 0.03, 0.03), 0.5)
			tubo.rotation.x = 0.6
			ferramenta.add_child(tubo)


# --- Vida -----------------------------------------------------------------------------------------

## Rodas pela velocidade (m/s), corpo balançando e fumaça de quem apanhou.
func andar(delta: float, v: float, dano := 0.0, leva := 0) -> void:
	for r: Node3D in rodas:
		r.rotation.x = fposmod(r.rotation.x + v * delta / 0.11, TAU)
	if not Acesso.calma:
		_bate += delta * (6.0 + absf(v) * 9.0)
		corpo.position.y = ALTURA.get(_mod("base"), 0.07) + sin(_bate) * 0.004 * (1.0 + minf(absf(v), 2.0))
		_pisca -= delta
		if olhos != null:
			olhos.scale.y = 0.15 if _pisca < 0.0 else 1.0
		if _pisca < -0.10:
			_pisca = randf_range(1.6, 4.5)
	for g: Array in garras:
		(g[0] as Node3D).rotation.y = move_toward((g[0] as Node3D).rotation.y, (-0.05 if leva > 0 else 0.35) * float(g[1]), delta * 5.0)
	if dano > 0.45 and _fumaca == null:
		_fumaca = CPUParticles3D.new()
		_fumaca.amount = 10
		_fumaca.lifetime = 0.9
		_fumaca.mesh = SphereMesh.new()
		(_fumaca.mesh as SphereMesh).radius = 0.05
		(_fumaca.mesh as SphereMesh).height = 0.10
		_fumaca.material_override = Forma.material(Color(0.35, 0.36, 0.40, 0.45), 0.0, true)
		_fumaca.direction = Vector3.UP
		_fumaca.gravity = Vector3(0, 0.6, 0)
		_fumaca.initial_velocity_min = 0.25
		_fumaca.initial_velocity_max = 0.45
		_fumaca.position = Vector3(0, 0.38, -0.1)
		add_child(_fumaca)


## A ferramenta dá o tranco.
func bater() -> void:
	if ferramenta == null or not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(ferramenta, "position:z", 0.37, 0.07)
	tw.tween_property(ferramenta, "position:z", 0.21, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
