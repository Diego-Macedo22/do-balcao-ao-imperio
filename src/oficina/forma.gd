class_name Forma
extends RefCounted
## Formas simples (caixa, cilindro, esfera) e as peças das bancadas de serviço. Peça com modelo próprio em
## assets/modelos/oficina/<id>.glb usa o modelo; sem ele, a caixa da cor pedida.

static var _mats := {}


static func material(cor: Color, brilho := 0.35, transparente := false) -> StandardMaterial3D:
	var k := "%s|%s|%s" % [cor.to_html(), brilho, transparente]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 1.0 - brilho
		if transparente or cor.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[k] = m
	return _mats[k]


static func _no(malha: PrimitiveMesh, cor: Color, pos: Vector3, brilho: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	malha.material = material(cor, brilho)
	mi.mesh = malha
	mi.position = pos
	return mi


static func caixa(t: Vector3, cor: Color, pos := Vector3.ZERO, brilho := 0.35) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = t
	return _no(b, cor, pos, brilho)


static func cilindro(r: float, h: float, cor: Color, pos := Vector3.ZERO, brilho := 0.35, r2 := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0.0 else r2
	c.height = h
	c.radial_segments = 20
	c.rings = 1
	return _no(c, cor, pos, brilho)


static func esfera(r: float, cor: Color, pos := Vector3.ZERO, brilho := 0.35) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = r
	e.height = r * 2.0
	e.radial_segments = 18
	e.rings = 9
	return _no(e, cor, pos, brilho)


## Peça da bancada: "oficina:pc_fonte", "tipo:bola_campo" (o produto da loja, com cores), ou só o id da oficina.
static func peca(id: String, c1 := Color("#E8E2D6"), c2 := Color("#3A3D45")) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Peca"
	if id.begins_with("tipo:"):
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloMercadoria.malha_tipo(id.trim_prefix("tipo:").trim_suffix("@lado"), c1, c2)
		if id.ends_with("@lado"):  # deitada: na bancada a câmera olha de cima, e bicicleta em pé vira um risco
			mi.basis = Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0)
			mi.position.y = -(Transform3D(mi.basis) * mi.mesh.get_aabb()).position.y
		raiz.add_child(mi)
		return raiz
	var cam := "res://assets/modelos/oficina/%s.glb" % id
	if ResourceLoader.exists(cam):
		var v := Visuais.modelo("oficina", id, "", Vector3(0.1, 0.05, 0.1), {})
		tingir(v, c1, c2)
		raiz.add_child(v)
		return raiz
	raiz.add_child(caixa(Vector3(0.09, 0.03, 0.09), c1, Vector3(0, 0.015, 0)))
	return raiz


## Põe a cor nas superfícies `pintura` e `detalhe` do modelo.
static func tingir(v: Node3D, c1: Color, c2: Color) -> void:
	var nos: Array = v.find_children("*", "MeshInstance3D", true, false)
	if v is MeshInstance3D:
		nos.append(v)
	for mi: MeshInstance3D in nos:
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var comp := Visuais.componente_do_material(mi.mesh.surface_get_material(s))
			if comp in ["pintura", "detalhe"]:
				mi.set_surface_override_material(s, material(c1 if comp == "pintura" else c2, 0.4))


## Caixa em volta de tudo que o nó desenha, no espaço dele.
static func medida(n: Node3D) -> AABB:
	var r := AABB()
	var tem := false
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != n and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b := t * mi.mesh.get_aabb()
		r = b if not tem else r.merge(b)
		tem = true
	return r


## Escala pra caber em `largura` metros (o maior lado visto de cima) e apoia no zero.
static func ajustar(n: Node3D, largura: float) -> Node3D:
	var b := medida(n)
	var maior := maxf(b.size.x, b.size.z)
	if maior <= 0.001:
		return n
	var f := largura / maior
	var fora := Node3D.new()
	fora.name = "Ajustada"
	n.scale = Vector3.ONE * f
	n.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * f
	fora.add_child(n)
	return fora


## Deixa translúcido (o lugar onde a peça vai).
static func fantasma(n: Node3D, cor := Color("#FFD23F", 0.38)) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = material(cor, 0.1, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func remover_filhos(n: Node) -> void:
	for f in n.get_children():
		n.remove_child(f)  # sai já: quem entra no lugar pode ter o mesmo nome
		f.queue_free()
