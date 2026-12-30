class_name LetreiroCidade
extends Node3D
## O nome da cidade em letras grandes na entrada da praia, daqueles de tirar foto. O nome vem de Dados.t("cidade_nome").

const ONDE := Vector3(62.0, 0.0, -34.0)  # na cidade: areia, logo depois do calçadão
const CORES := ["#FF7A59", "#FFC24B", "#2BA6A0", "#FFF8EE"]
const ALTO := 1.7


func montar(cidade: Node3D) -> LetreiroCidade:
	name = "LetreiroCidade"
	var y := Vias.altura_da_areia(Vector2(ONDE.x, ONDE.z))
	transform = cidade.transform * Transform3D(Basis(), Vector3(ONDE.x, y, ONDE.z))
	var letras := Dados.t("cidade_nome").to_upper()
	var x := 0.0
	var nos: Array[MeshInstance3D] = []
	for i in letras.length():
		var m := TextMesh.new()
		m.text = letras[i]
		m.font = Tema.fonte(true)
		m.font_size = 96
		m.pixel_size = ALTO / 68.0  # altura da maiúscula em 96
		m.depth = 0.34
		m.curve_step = 6.0
		m.material = Visuais.material(Color(str(CORES[i % CORES.size()])))
		var mi := MeshInstance3D.new()
		mi.mesh = m
		var larg := m.get_aabb().size.x
		mi.position = Vector3(x + larg / 2.0, 0.28 - m.get_aabb().position.y, 0)
		x += larg + 0.16
		nos.append(mi)
		add_child(mi)
	for mi in nos:
		mi.position.x -= x / 2.0
	var base := BoxMesh.new()
	base.size = Vector3(x + 0.8, 0.3, 0.9)
	add_child(LojaQuiosque._parte(base, Color("#A87B4C"), Vector3(0, 0.13, 0)))
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(x + 0.8, 2.2, 0.9)
	cs.shape = f
	cs.position.y = 1.1
	corpo.add_child(cs)
	add_child(corpo)
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = 220.0
	return self
