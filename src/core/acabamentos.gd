class_name Acabamentos
## Troca o acabamento (madeira, metal, tinta, estofado, pedra) de cada parte de um móvel.
## A escolha fica na entrada da peça no layout: {"acabamento": {"tampo": "madeira/nogueira", "pes": "metal/latao"}}.
## Peças iguais com o mesmo acabamento dividem o material: escolher cor não aumenta os draw calls.
## Dados em data/acabamentos.json; as partes vêm do nome do material no .glb (DIRECAO_ARTE.md, seção 2).

const PASTA := "res://assets/texturas/materiais/"
const INOX := Color("#C3CBD1")  # cor que o metal de atlas do Duet já traz pintada na textura

static var _prontos := {}  # "id do original|acabamento" -> material


static func familia(id: String) -> Dictionary:
	return Dados.acabamentos.get("familias", {}).get(id, {})


## {nome, cor, tex, metal, rug} de "madeira/nogueira", ou {} se não existe (save velho, nome errado).
static func dados(escolha: String) -> Dictionary:
	return familia(escolha.get_slice("/", 0)).get(escolha.get_slice("/", 1), {}) if escolha.count("/") == 1 else {}


static func familias_de(componente: String) -> Array:
	return Dados.acabamentos.get("componentes", {}).get(componente, {}).get("familias", [])


## Partes personalizáveis de um modelo, na ordem de data/acabamentos.json.
static func componentes(visual: Node3D) -> Array:
	var tem := {}
	for s in _superficies(visual):
		tem[Visuais.componente_do_material(s[2])] = true
	return Dados.acabamentos.get("componentes", {}).keys().filter(func(c): return tem.has(c))


## Veste o modelo com as escolhas; parte sem escolha volta ao material de fábrica.
static func aplicar(visual: Node3D, escolhas: Dictionary) -> void:
	MalhaLeve.desfazer(visual)
	for s in _superficies(visual):
		var c := Visuais.componente_do_material(s[2])
		if c == "":
			continue
		var e := str(escolhas.get(c, ""))
		var vale := not dados(e).is_empty() and e.get_slice("/", 0) in familias_de(c)
		(s[0] as MeshInstance3D).set_surface_override_material(s[1], _material(s[2], c, e) if vale else null)


## Como a parte vem do .glb, no mesmo formato de `dados` (textura pronta em "textura").
static func de_fabrica(visual: Node3D, componente: String) -> Dictionary:
	for s in _superficies(visual):
		var m := s[2] as StandardMaterial3D
		if Visuais.componente_do_material(m) == componente:
			var t := m.albedo_texture
			return {"cor": m.albedo_color.to_html(false), "metal": m.metallic, "rug": m.roughness,
				"textura": t if t != null and t.resource_path.begins_with(PASTA) else null}
	return {"cor": "FFFFFF"}


## [malha, superfície, material de fábrica] de tudo que tem no modelo.
static func _superficies(visual: Node3D) -> Array:
	var r := []
	if visual == null:
		return r
	var malhas := visual.find_children("*", "MeshInstance3D", true, false)
	if visual is MeshInstance3D:
		malhas.append(visual)
	for m in malhas:
		var mesh := MalhaLeve.inteira(m)
		for i in (mesh.get_surface_count() if mesh != null else 0):
			if mesh.surface_get_material(i) is StandardMaterial3D:
				r.append([m, i, mesh.surface_get_material(i)])
	return r


static func _material(original: StandardMaterial3D, componente: String, escolha: String) -> StandardMaterial3D:
	var chave := "%d|%s" % [original.get_instance_id(), escolha]
	if _prontos.has(chave):
		return _prontos[chave]
	var a := dados(escolha)
	var m := original.duplicate() as StandardMaterial3D  # mantém a sombra pintada nos vértices
	m.albedo_color = Color(str(a["cor"]))
	m.metallic = float(a.get("metal", 0.0))
	m.roughness = float(a.get("rug", 0.5))
	var tex := original.albedo_texture
	if tex != null and not tex.resource_path.begins_with(PASTA):
		# modelo com atlas próprio (Duet): a sombra e o desenho estão na textura, só a cor muda
		if componente == "metal":
			var c := m.albedo_color
			m.albedo_color = Color(minf(c.r / INOX.r, 1.0), minf(c.g / INOX.g, 1.0), minf(c.b / INOX.b, 1.0))
	else:
		var arq := str(a.get("tex", ""))
		m.albedo_texture = load(PASTA + arq + ".png") if arq != "" else null
		m.texture_repeat = true
	m.metallic_texture = null
	m.roughness_texture = null
	m.resource_name = original.resource_name
	_prontos[chave] = m
	return m
