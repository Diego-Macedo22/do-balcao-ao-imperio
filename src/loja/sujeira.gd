class_name Sujeira
extends StaticBody3D
## Sujeira no chão, de dois tipos:
## - "sujeira": varre com a vassoura. Três vassouradas e ela sai voando (de propósito);
##   com a pá de lixo liberada, são duas e a pá recolhe.
## - "mancha": refri derramado (só aparece depois que o spray foi liberado). Borrifa uma vez
##   e esfrega duas com o pano.
## Com o taco: uma tacada manda qualquer sujeira longe (home run).

const VASSOURADAS := 3
const ESFREGADAS := 2
## Refri de verdade: cola (caramelo translúcido), laranja, guaraná e limão. Nada de "petróleo".
const CORES_MANCHA := [Color("#9C5A2E"), Color("#F29A2E"), Color("#E3B04B"), Color("#B9D36A")]
const COR_GUARDANAPO := [Color("#FFFDF6"), Color("#F3EBDD"), Color("#FFF4E0")]

var loja: Node = null
var tipo := "sujeira"
var golpes := 0
var borrifada := false
var _visual: Node3D


func preparar(p_loja: Node, p_tipo := "sujeira") -> void:
	loja = p_loja
	tipo = p_tipo
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.7, 0.25, 0.7)
	forma.shape = caixa
	forma.position.y = 0.12
	add_child(forma)
	if tipo == "mancha":
		_visual = _poca(CORES_MANCHA[randi() % CORES_MANCHA.size()])
	else:
		_visual = _bagunca()
	_visual.rotation.y = randf() * TAU
	add_child(_visual)


## Poça de refri: três gotas achatadas, brilhantes, meio transparentes.
func _poca(cor: Color) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Mancha"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(cor, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic_specular = 0.9
	for i in 3:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var r: float = [0.26, 0.14, 0.09][i]
		c.top_radius = r
		c.bottom_radius = r
		c.height = 0.006
		c.radial_segments = 20
		mi.mesh = c
		mi.material_override = mat
		mi.position = [Vector3.ZERO, Vector3(0.24, 0, 0.1), Vector3(-0.08, 0, 0.27)][i] + Vector3(0, 0.004 + i * 0.0005, 0)
		mi.scale = Vector3(1.0, 1.0, [0.75, 1.0, 0.8][i])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	# o copo que derrubou, deitado do lado (às vezes)
	if randf() < 0.6:
		var copo := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.045
		cc.bottom_radius = 0.035
		cc.height = 0.13
		cc.radial_segments = 12
		copo.mesh = cc
		copo.material_override = Visuais.material(Color("#E4572E") if randf() < 0.5 else Color("#FFFDF6"))
		copo.rotation = Vector3(0, 0, PI / 2.0)
		copo.position = Vector3(-0.24, 0.042, -0.08)
		raiz.add_child(copo)
	return raiz


## Bagunça de mesa caída no chão: guardanapos amassados, migalhas e um pinguinho de ketchup.
func _bagunca() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Bagunca"
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in rng.randi_range(2, 3):
		var g := MeshInstance3D.new()
		var bola := SphereMesh.new()
		bola.radius = 0.065
		bola.height = 0.09
		bola.radial_segments = 6  # poucas faces = papel amassado
		bola.rings = 3
		g.mesh = bola
		g.material_override = Visuais.material(COR_GUARDANAPO[i % COR_GUARDANAPO.size()])
		g.position = Vector3(rng.randf_range(-0.2, 0.2), 0.03, rng.randf_range(-0.2, 0.2))
		g.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		g.scale = Vector3(rng.randf_range(0.8, 1.3), rng.randf_range(0.6, 1.0), rng.randf_range(0.8, 1.2))
		raiz.add_child(g)
	# guardanapo aberto, chapado no chão
	var aberto := MeshInstance3D.new()
	var folha := BoxMesh.new()
	folha.size = Vector3(0.16, 0.003, 0.16)
	aberto.mesh = folha
	aberto.material_override = Visuais.material(COR_GUARDANAPO[0])
	aberto.position = Vector3(rng.randf_range(-0.15, 0.15), 0.003, rng.randf_range(-0.15, 0.15))
	aberto.rotation.y = rng.randf() * TAU
	raiz.add_child(aberto)
	var cor_migalha := Visuais.material(Color("#C98B4A"))
	for i in 8:
		var m := MeshInstance3D.new()
		var cx := BoxMesh.new()
		cx.size = Vector3.ONE * rng.randf_range(0.012, 0.022)
		m.mesh = cx
		m.material_override = cor_migalha
		m.position = Vector3(rng.randf_range(-0.25, 0.25), 0.008, rng.randf_range(-0.25, 0.25))
		m.rotation.y = rng.randf() * TAU
		raiz.add_child(m)
	if rng.randf() < 0.5:
		var k := MeshInstance3D.new()
		var d := CylinderMesh.new()
		d.top_radius = 0.035
		d.bottom_radius = 0.035
		d.height = 0.004
		d.radial_segments = 12
		k.mesh = d
		var mk := StandardMaterial3D.new()
		mk.albedo_color = Color("#C8302A")
		mk.roughness = 0.15
		k.material_override = mk
		k.position = Vector3(rng.randf_range(-0.15, 0.15), 0.003, rng.randf_range(-0.15, 0.15))
		raiz.add_child(k)
	for filho in raiz.get_children():
		(filho as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


func golpes_vassoura() -> int:
	return 2 if Ferramentas.tem("pa_lixo") else VASSOURADAS


func acao(j: Jogador) -> String:
	if j.segura("taco"):
		return Dados.t("acao_tacada")
	if tipo == "mancha":
		if j.segura("esfregao"):
			return Dados.t("acao_passar_esfregao")
		if j.segura("spray"):
			if not borrifada:
				return Dados.t("acao_borrifar")
			return Dados.t("acao_esfregar", {"n": golpes + 1, "total": ESFREGADAS})
		return Dados.t("acao_precisa_spray") if not Ferramentas.tem("balde_esfregao") else Dados.t("acao_precisa_esfregao")
	if j.segura("vassoura"):
		return Dados.t("acao_varrer", {"n": golpes + 1, "total": golpes_vassoura()})
	return Dados.t("acao_precisa_vassoura")


## Esfregão: uma passada limpa a mancha inteira e deixa a placa de piso molhado.
func _esfregao(j: Jogador) -> void:
	if loja.sujeiras.has(self):
		loja.sujeira_limpa(self, j, "esfregada")
		loja.por_placa_molhado(global_position, 6.0, j)


func interagir(j: Jogador) -> void:
	if j.segura("taco"):
		var t := j.usar_ferramenta()
		get_tree().create_timer(t * 0.35).timeout.connect(_tacada.bind(j))  # no meio do golpe
		return
	if tipo == "mancha":
		if j.segura("esfregao"):
			var t := j.usar_ferramenta()
			_encolher(0.5)
			get_tree().create_timer(t * 0.8).timeout.connect(_esfregao.bind(j))
			return
		if not j.segura("spray"):
			return
		if not borrifada:
			borrifada = true
			j.usar_ferramenta("borrifar")
			_brilho()
			return
		j.usar_ferramenta("esfregar")
		golpes += 1
		_encolher(float(golpes) / ESFREGADAS)
		if golpes >= ESFREGADAS:
			loja.sujeira_limpa(self, j, "esfregada")
		return
	if not j.segura("vassoura"):
		return
	golpes += 1
	var total := golpes_vassoura()
	var recolher := Ferramentas.tem("pa_lixo") and golpes >= total
	j.usar_ferramenta("recolher" if recolher else "")
	Visuais.tocar("vassoura")
	_encolher(float(golpes) / total * 0.6)
	if golpes >= total:
		loja.sujeira_limpa(self, j, "pa" if recolher else "voando")


func _tacada(j: Jogador) -> void:
	if loja.sujeiras.has(self):
		loja.sujeira_limpa(self, j, "tacada")


## Fica menor a cada golpe (0 = inteira, 1 = sumiu).
func _encolher(f: float) -> void:
	var tw := create_tween()
	var s := maxf(0.15, 1.0 - f)
	tw.tween_property(_visual, "scale", Vector3(s, 1.0, s), 0.18).set_trans(Tween.TRANS_SINE)


## Depois de borrifar a mancha fica com espuminha.
func _brilho() -> void:
	for i in 5:
		var b := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = randf_range(0.025, 0.045)
		e.height = e.radius * 1.4
		b.mesh = e
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b.material_override = m
		b.position = Vector3(randf_range(-0.2, 0.2), 0.01, randf_range(-0.2, 0.2))
		b.scale = Vector3.ZERO
		_visual.add_child(b)
		var tw := b.create_tween()
		tw.tween_interval(0.25 + i * 0.05)
		tw.tween_property(b, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
