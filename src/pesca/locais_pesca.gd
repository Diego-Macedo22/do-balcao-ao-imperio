class_name LocaisPesca
extends Node3D
## Onde se pesca: a beira do mar, o trapiche e o costão (data/pesca.json → locais, em metros da cidade). Sem a cidade, só o
## ponto ao lado do quiosque. Cada um é um PontoToque com uma placa; o +Z do nó olha pro mar.

const AGUA := -0.1  # altura do mar na cidade (cidade2_chao.glb, malha "mar")
const VISTA := 140.0

var loja: Loja
var _placas: Array[Label3D] = []


func _traduzir() -> void:
	for l in _placas:
		l.text = Dados.t("pesca_placa")


func montar(p_loja: Loja) -> LocaisPesca:
	Dados.idioma_mudou.connect(_traduzir)  # método, não função solta: some junto com o nó
	name = "LocaisPesca"
	loja = p_loja
	if loja.cidade != null:
		Vias.esperar()  # a altura da areia vem de lá
		add_child(LetreiroCidade.new().montar(loja.cidade))
	for id: String in Pesca.ORDEM_LOCAIS:
		var l: Dictionary = Pesca.cfg("locais")[id]
		var no := Node3D.new()
		no.name = id
		if loja.cidade != null:
			add_child(no)
			var y := Vias.altura_da_areia(Vector2(l["x"], l["z"])) if not l.has("modelo") else 0.0
			no.transform = loja.cidade.transform * Transform3D(Basis(Vector3.UP, PI), Vector3(l["x"], y, l["z"]))
		elif loja is LojaQuiosque and l.has("quiosque"):
			add_child(no)
			no.position = Vector3(l["quiosque"][0], 0, l["quiosque"][1])
		else:
			no.free()
			continue
		_ponto(no, id, l)
	return self


func _ponto(no: Node3D, id: String, l: Dictionary) -> void:
	var onde := Vector3.ZERO
	match str(l.get("modelo", "")):
		"trapiche": onde = _trapiche(no)
		"costao_pedras": onde = _costao(no)
	var alvo := Node3D.new()  # de onde se arremessa (o `movel` do minijogo)
	alvo.name = "Alvo"
	alvo.position = onde
	alvo.set_meta("agua", (AGUA - no.position.y - onde.y) if loja.cidade != null else 0.03)
	no.add_child(alvo)
	var placa := Node3D.new()
	placa.position = onde + Vector3(1.0, 0, -2.4)  # atrás de quem pesca, fora da vista do mar
	no.add_child(placa)
	var poste := BoxMesh.new()
	poste.size = Vector3(0.07, 1.2, 0.07)
	placa.add_child(LojaQuiosque._parte(poste, Color("#9C7346"), Vector3(0, 0.6, 0)))
	var tabua := BoxMesh.new()
	tabua.size = Vector3(0.75, 0.34, 0.05)
	placa.add_child(LojaQuiosque._parte(tabua, Color("#2BA6A0"), Vector3(0, 1.15, -0.02)))
	var letra := Label3D.new()
	letra.font_size = 52
	letra.pixel_size = 0.0021
	letra.outline_size = 0
	letra.position = Vector3(0, 1.15, -0.05)
	letra.rotation.y = PI  # lida por quem vem da areia
	placa.add_child(letra)
	letra.text = Dados.t("pesca_placa")
	_placas.append(letra)
	PontoToque.criar(placa, Vector3(1.1, 1.7, 0.6), Vector3(0, 0.85, 0),
		func(): return Dados.t("acao_pescar", {"l": Dados.t("local_" + id)}),
		func(_j: Jogador): loja.abrir_tela(TelaPesca.nova(id, alvo)))
	var covo := Covo.new()
	covo.position = onde + (Vector3(-1.7, 0, -0.5) if id == "beira" else Vector3(-0.85, 0, -0.9))
	no.add_child(covo)
	covo.montar(loja, id, alvo)
	for g in no.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = VISTA


## Chão andável com a forma do que está desenhado.
static func _solido(no: Node3D, peca: Node3D) -> void:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	no.add_child(corpo)
	for mi: MeshInstance3D in peca.find_children("*", "MeshInstance3D", true, false):
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		var xf := Transform3D()
		var n: Node = mi
		while n != no:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		cs.transform = xf
		corpo.add_child(cs)


## O píer entra 20 m no mar; a prancha de subida começa na areia.
static func _trapiche(no: Node3D) -> Vector3:
	var alto := 0.42
	var peca := Node3D.new()
	no.add_child(peca)
	if Visuais.existe("cidade", "trapiche"):
		var v := Visuais.modelo("cidade", "trapiche", "", Vector3(3, 1, 24), {"cru": true})
		v.position.y = alto
		peca.add_child(v)
	else:
		var tab := MultiMesh.new()
		tab.transform_format = MultiMesh.TRANSFORM_3D
		var b := BoxMesh.new()
		b.size = Vector3(2.4, 0.07, 0.36)
		tab.mesh = b
		tab.instance_count = 60
		for i in 60:
			tab.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.012 * sin(i * 7.3)), Vector3(0.03 * sin(i * 3.1), alto - 0.035, 0.2 + i * 0.4)))
		var tabuas := MultiMeshInstance3D.new()
		tabuas.multimesh = tab
		tabuas.material_override = Visuais.material(Color("#B98A57"))
		no.add_child(tabuas)
		var est := MultiMesh.new()
		est.transform_format = MultiMesh.TRANSFORM_3D
		est.mesh = Drinks._cil(0.11, 0.1, 2.9, 8)
		est.instance_count = 18
		for i in 18:
			est.set_instance_transform(i, Transform3D(Basis(), Vector3(1.12 if i % 2 == 0 else -1.12, alto - 0.95 + (0.35 if i % 6 < 2 else 0.0), 0.6 + (i / 2) * 2.8)))
		var estacas := MultiMeshInstance3D.new()
		estacas.multimesh = est
		estacas.material_override = Visuais.material(Color("#7A5230"))
		no.add_child(estacas)
	var corpo := StaticBody3D.new()
	no.add_child(corpo)
	var piso := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(2.5, 0.3, 24.0)
	piso.shape = f
	piso.position = Vector3(0, alto - 0.15, 12.0)
	corpo.add_child(piso)
	var rampa := CollisionShape3D.new()
	var r := BoxShape3D.new()
	r.size = Vector3(2.4, 0.1, 2.4)
	rampa.shape = r
	rampa.position = Vector3(0, alto / 2.0 - 0.02, -1.05)
	rampa.rotation.x = -atan2(alto, 2.2)
	corpo.add_child(rampa)
	var tabua := BoxMesh.new()
	tabua.size = Vector3(2.2, 0.06, 2.4)
	var t := LojaQuiosque._parte(tabua, Color("#A87B4C"), rampa.position)
	t.rotation.x = rampa.rotation.x
	no.add_child(t)
	return Vector3(0, alto, 22.8)


## Pedras na ponta da praia: dá pra subir nelas.
static func _costao(no: Node3D) -> Vector3:
	var peca := Node3D.new()
	no.add_child(peca)
	if Visuais.existe("cidade", "costao_pedras"):
		peca.add_child(Visuais.modelo("cidade", "costao_pedras", "", Vector3(14, 1, 9), {"cru": true}))
		_solido(no, peca)
		return Vector3(0, 0.9, 3.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for a: Array in [[0.0, 0.0, 5.0, 0.62], [0.4, 3.2, 4.4, 0.72], [-3.6, 1.6, 3.4, 0.5], [3.9, 1.9, 3.2, 0.55], [-1.6, 5.0, 2.6, 0.4], [2.6, 5.4, 2.4, 0.36], [-5.6, 3.9, 2.0, 0.3], [5.9, 4.4, 1.9, 0.32]]:
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 9
		s.rings = 5
		var mi := LojaQuiosque._parte(s, Color("#8D8478").darkened(rng.randf_range(0.0, 0.18)), Vector3(a[0], -0.25, a[1]))
		mi.scale = Vector3(a[2], (a[3] + 0.25) * 2.0, a[2] * 0.85)
		mi.rotation.y = rng.randf() * TAU
		peca.add_child(mi)
	_solido(no, peca)
	return Vector3(0.4, 0.70, 3.3)
