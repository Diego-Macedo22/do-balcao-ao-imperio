class_name Fantasia
extends RefCounted
## Dia especial de loja de prateleira se vê na porta: parte dos fregueses vem a caráter (fantasia no encontro de cosplay, capacete na
## pedalada, véu no sábado das noivas...). Tudo é preso na cabeça (Figurino) ou no tronco e vale pro corpo em pé e pro sentado.
## Cada enfeite é montado uma vez e copiado: as malhas e os materiais são os mesmos pra todo mundo.

const CHANCE := 0.6
## dia especial -> o que as pessoas vestem
const DO_DIA := {
	"premiere": ["heroi", "mago", "antenas", "cavaleiro"],
	"cosplay": ["gato", "mago", "antenas", "heroi", "cavaleiro", "ninja", "raposa"], "torneio": ["viseira", "mago"], "exposicao": ["boina"], "colecionadores": ["coco", "boina"],
	"pedalada": ["capacete_bike"], "corrida_rua": ["testeira"], "varzea": ["testeira", "gorro_time"],
	"casamentos": ["veu", "cartola", "flor"], "remendos": ["lenco"],
	"mutirao": ["lenco"], "lan": ["fone"], "volta_aulas": ["capelo"],
	"noivas": ["veu", "flor"], "esmaltes": ["flor"], "descanso": ["toalha"], "desenho_pequeno": ["flor", "gorro_time"],
}
const CORES := {
	"premiere": ["#2E2456", "#F2B33D"],
	"cosplay": ["#8E4FC2", "#2F9E8F", "#D9445B", "#3E6FD6", "#F08A2C"], "torneio": ["#2F9E5B", "#6A3FB5"], "exposicao": ["#B8328C", "#3D4A6B"], "colecionadores": ["#3A3128", "#6B4A2E"],
	"pedalada": ["#E8482F", "#2F7FD6", "#F2B33D", "#2E9E6B"], "corrida_rua": ["#E8482F", "#2F7FD6", "#F2B33D"], "varzea": ["#C8322B", "#2456A8"],
	"casamentos": ["#26222C", "#E88BA8"], "remendos": ["#C9607F", "#3D78B8"], "mutirao": ["#3FA7C9", "#F2B33D"], "lan": ["#5A3FC0", "#1FA88F"], "volta_aulas": ["#26304A"],
	"noivas": ["#E88BA8", "#C79BE0"], "esmaltes": ["#E0457B", "#8E4FC2", "#F08A2C"], "descanso": ["#F4EFE6", "#BFE3DA"], "desenho_pequeno": ["#2F9E8F", "#E0457B"],
}

static var _prontas := {}


## O que este freguês veste hoje ({} = roupa de todo dia).
static func sortear(rng: RandomNumberGenerator) -> Dictionary:
	if not Negocio.atual().eh_varejo():
		return {}
	var dia := EventosRamo.hoje()
	if dia.is_empty() or not DO_DIA.has(dia["id"]) or not Servicos.estacoes().has(dia["estacao"]) or rng.randf() > CHANCE:
		return {}
	var qual: String = DO_DIA[dia["id"]][rng.randi() % DO_DIA[dia["id"]].size()]
	var cor: String = CORES[dia["id"]][rng.randi() % CORES[dia["id"]].size()]
	return {"chapeu": qual, "cor": cor} if qual in ["cartola", "coco"] else {"fantasia": qual, "cor": cor}


## As duas cores das bandeirinhas de hoje ([] = dia comum).
static func bandeirinhas() -> Array:
	if not Negocio.atual().eh_varejo():
		return []
	var dia := EventosRamo.hoje()
	if dia.is_empty() or not Servicos.estacoes().has(dia["estacao"]):
		return []
	var c: Array = CORES.get(dia["id"], [])
	return [c[0], c[1]] if c.size() > 1 else ["#F2B33D", c[0]] if c.size() == 1 else []


static func vestir(corpo: Node3D, v: Dictionary) -> void:
	var id := str(v["fantasia"])
	var cor := Color(str(v.get("cor", "#8E4FC2")))
	var n := Figurino.na_cabeca(corpo, "RoupaGrupo")
	if n == null:
		return
	n.add_child(_pronta(id, cor))
	if id == "heroi":
		_capa(corpo, cor)


static func _pronta(id: String, cor: Color) -> Node3D:
	var k := id + cor.to_html()
	if not _prontas.has(k):
		var n := Node3D.new()
		n.name = "Fantasia"
		_montar(n, id, cor)
		for c: MeshInstance3D in n.get_children():
			c.owner = n
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_guardar(k, n)
	return _prontas[k].instantiate()


## Guardada como cena: não fica nó solto na memória.
static func _guardar(k: String, n: Node) -> void:
	_prontas[k] = PackedScene.new()
	(_prontas[k] as PackedScene).pack(n)
	n.free()


static func _montar(n: Node3D, id: String, cor: Color) -> void:
	var m := Figurino._mat(cor)
	var claro := Figurino._mat(cor.lightened(0.45))
	var escuro := Figurino._mat(Color("#2B2730"))
	var branco := Figurino._mat(Color("#FBF6EC"))
	var ouro := Figurino._mat(RoupaGrupo.OURO)
	match id:
		"gato", "raposa":
			var pelo := Figurino._mat(Color("#E8772E")) if id == "raposa" else m
			_faixa(n, 0.05, 0.57, pelo)
			for s in [-1, 1]:
				_cone(n, 0.17, 0.40, Vector3(s * 0.25, 0.84, 0.06), pelo, Vector3(0, 0, -s * 14))
				_cone(n, 0.095, 0.25, Vector3(s * 0.25, 0.81, 0.145), branco if id == "raposa" else claro, Vector3(0, 0, -s * 14))
		"mago":
			_cil(n, 0.62, 0.03, Vector3(0, 0.56, 0), m)
			_cone(n, 0.37, 0.80, Vector3(0, 0.96, -0.02), m, Vector3(-7, 0, 0))
			_faixa(n, 0.07, 0.575, ouro)
			Figurino._por(n, PecaSeguranca._bola(0.075), Vector3(0, 0.73, 0.30), ouro)
		"antenas":
			_faixa(n, 0.05, 0.56, m)
			for s in [-1, 1]:
				_cil(n, 0.018, 0.36, Vector3(s * 0.20, 0.80, 0), escuro, Vector3(0, 0, -s * 18))
				Figurino._por(n, PecaSeguranca._bola(0.08), Vector3(s * 0.26, 1.0, 0), claro)
		"heroi":
			_faixa(n, 0.17, 0.215, m, 0.385, 0.40)
			for s in [-1, 1]:
				Figurino._por(n, _olho(), Vector3(s * 0.15, 0.30, 0.385), branco)
		"cavaleiro":
			var aco := PecaSeguranca._mat(Color("#AEB6BF"), 0.35)
			Figurino._por(n, Figurino.copa(Vector2(0.45, 0.46), 0.36), Vector3(0, 0.45, 0), aco)
			_faixa(n, 0.06, 0.45, ouro, 0.46, 0.47)
			for k in 5:
				Figurino._por(n, PecaSeguranca._bola(0.10 - absf(k - 2) * 0.012), Vector3(0, 0.90 - absf(k - 2) * 0.045, 0.20 - k * 0.11), m)
		"ninja":
			Figurino._por(n, Figurino.copa(Vector2(0.44, 0.45), 0.24), Vector3(0, 0.47, 0), escuro)
			_faixa(n, 0.10, 0.44, m, 0.45, 0.46)
			for s in [-1, 1]:
				PecaSeguranca._caixa(n, Vector3(0.09, 0.34, 0.02), Vector3(s * 0.08, 0.30, -0.49), m).rotation_degrees = Vector3(-14, 0, s * 16)
		"viseira":
			_faixa(n, 0.09, 0.50, m)
			_cil(n, 0.34, 0.02, Vector3(0, 0.52, 0.22), claro, Vector3(10, 0, 0))
		"boina":
			var b := PecaSeguranca._bola(0.44)
			b.height = 0.24
			(PecaSeguranca._por(n, b, Vector3(0.07, 0.64, -0.02), m) as Node3D).rotation_degrees = Vector3(-6, 0, -12)
			_cil(n, 0.02, 0.07, Vector3(0.10, 0.79, -0.02), m)
		"capacete_bike":
			Figurino._por(n, Figurino.copa(Vector2(0.44, 0.47), 0.29), Vector3(0, 0.50, 0), m)
			for x in [-0.15, 0.0, 0.15]:
				PecaSeguranca._caixa(n, Vector3(0.05, 0.05, 0.62), Vector3(x, 0.785 - absf(x) * 0.2, 0), escuro)
			_faixa(n, 0.045, 0.485, branco, 0.445, 0.475)
		"testeira":
			_faixa(n, 0.10, 0.46, m)
			_faixa(n, 0.03, 0.495, branco, 0.435, 0.44)
		"gorro_time":
			Figurino._por(n, Figurino.copa(Vector2(0.43, 0.44), 0.26), Vector3(0, 0.49, 0), m)
			_faixa(n, 0.10, 0.47, branco, 0.44, 0.45)
			Figurino._por(n, PecaSeguranca._bola(0.09), Vector3(0, 0.78, 0), branco)
		"veu":
			for k in 7:
				var a := PI * (0.12 + 0.76 * k / 6.0)
				Figurino._por(n, PecaSeguranca._bola(0.062), Vector3(cos(a) * 0.36, 0.60, sin(a) * 0.36), [m, branco, claro][k % 3])
			var pano := PecaSeguranca._caixa(n, Vector3(0.72, 0.85, 0.02), Vector3(0, 0.22, -0.46), branco)
			pano.rotation_degrees.x = 6
			_faixa(n, 0.04, 0.565, branco)
		"flor":
			for k in 5:
				Figurino._por(n, PecaSeguranca._bola(0.07), Vector3(0.36, 0.52, 0.12) + Vector3(0.02, cos(TAU * k / 5.0) * 0.085, sin(TAU * k / 5.0) * 0.085), m)
			Figurino._por(n, PecaSeguranca._bola(0.055), Vector3(0.40, 0.52, 0.12), ouro)
		"lenco":
			Figurino._por(n, Figurino.copa(Vector2(0.44, 0.45), 0.26), Vector3(0, 0.46, 0), m)
			for k in 6:
				var a := TAU * k / 6.0
				Figurino._por(n, PecaSeguranca._bola(0.03), Vector3(cos(a) * 0.25, 0.70, sin(a) * 0.25), branco)
			_cone(n, 0.12, 0.22, Vector3(0, 0.44, -0.50), m, Vector3(-50, 0, 0))
		"toalha":
			Figurino._por(n, Figurino.copa(Vector2(0.45, 0.46), 0.34), Vector3(0, 0.45, 0), m)
			var rolo := PecaSeguranca._bola(0.24)
			rolo.height = 0.34
			(PecaSeguranca._por(n, rolo, Vector3(0.03, 0.90, 0.04), m) as Node3D).rotation_degrees.z = -18
			_faixa(n, 0.08, 0.45, claro, 0.46, 0.47)
		"fone":
			var arco := TorusMesh.new()
			arco.inner_radius = 0.385
			arco.outer_radius = 0.435
			arco.rings = 24
			arco.ring_segments = 8
			(PecaSeguranca._por(n, arco, Vector3(0, 0.27, 0), escuro) as Node3D).rotation_degrees.x = 90
			for s in [-1, 1]:
				_cil(n, 0.125, 0.09, Vector3(s * 0.41, 0.27, 0), m, Vector3(0, 0, 90))
			_cil(n, 0.012, 0.24, Vector3(0.34, 0.12, 0.26), escuro, Vector3(70, -35, 0))
		"capelo":
			Figurino._por(n, Figurino.copa(Vector2(0.42, 0.43), 0.22, true), Vector3(0, 0.50, 0), m)
			PecaSeguranca._caixa(n, Vector3(0.86, 0.035, 0.86), Vector3(0, 0.735, 0), m).rotation_degrees.y = 45
			_cil(n, 0.012, 0.22, Vector3(0.42, 0.62, 0.12), ouro)
			Figurino._por(n, PecaSeguranca._bola(0.04), Vector3(0.42, 0.51, 0.12), ouro)


static func _faixa(n: Node3D, alto: float, y: float, m: Material, rx := 0.43, rz := 0.435) -> void:
	Figurino._por(n, Figurino.copa(Vector2(rx, rz), alto, true), Vector3(0, y, 0), m)


static func _cone(n: Node3D, r: float, alto: float, p: Vector3, m: Material, giro := Vector3.ZERO) -> void:
	PecaSeguranca._cil(n, r, alto, p, m, giro * (PI / 180.0), "", 0.0)


static func _cil(n: Node3D, r: float, alto: float, p: Vector3, m: Material, giro := Vector3.ZERO) -> void:
	PecaSeguranca._cil(n, r, alto, p, m, giro * (PI / 180.0))


static func _olho() -> SphereMesh:
	var o := PecaSeguranca._bola(0.075)
	o.height = 0.085
	return o


## A capa, presa no tronco: abre pra baixo e fica atrás das costas.
static func _capa(corpo: Node3D, cor: Color) -> void:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty() or (sks[0] as Skeleton3D).find_bone("torso") < 0:
		return
	if not _prontas.has("capa" + cor.to_html()):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const L := 6
		for i in L:
			for j in 3:
				var p := func(a: int, b: int) -> Vector3:
					var u := a / float(L) * 2.0 - 1.0
					var d := b / 3.0
					return Vector3(u * lerpf(0.20, 0.34, d), -d * 0.56, -0.05 * d - 0.03 * cos(u * PI * 1.5) * d)
				var q: Array[Vector3] = [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
				for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
					st.add_vertex(v)
		st.generate_normals()
		var no := MeshInstance3D.new()
		no.name = "Capa"
		no.mesh = st.commit()
		var m := Figurino._mat(cor).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		no.material_override = m
		_guardar("capa" + cor.to_html(), no)
	var capa: Node3D = _prontas["capa" + cor.to_html()].instantiate()
	Acessorios.pendurar(corpo, sks[0], capa, "torso", Transform3D(Basis.IDENTITY, Vector3(0, 0.62, -0.20)))
