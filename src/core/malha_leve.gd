class_name MalhaLeve
extends RefCounted
## Junta as superfícies de um móvel já montado num desenho por textura, sem mudar a aparência. O .glb traz um material por
## parte (tampo, pintura, metal, puxador...), que é o que o dono da loja personaliza; na tela, cada um era um draw call.
## Aqui a cor de cada parte vai pra cor do vértice, o brilho e o metal vão pro UV2, e quem tem textura divide o desenho com
## quem não tem. A malha inteira fica guardada: trocar um acabamento desfaz, pinta e junta de novo.
## A malha leve é a mesma pra peças iguais.

const META := "malha_inteira"
const SHADER := """
shader_type spatial;
render_mode %s;
uniform sampler2D desenho : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable, hint_default_white;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	// COLOR.a: 0 = cor lisa, 0.5 = com a textura, 1 = textura com o brilho e o metal dela
	ALBEDO = COLOR.rgb * mix(vec3(1.0), texture(desenho, UV).rgb, step(0.25, COLOR.a));
	ROUGHNESS = UV2.x;
	METALLIC = UV2.y;
	%s
}
"""
const COM_ORM := "vec3 brilho = mix(vec3(1.0), texture(orm, UV).rgb, step(0.75, COLOR.a));\n\tROUGHNESS *= brilho.g;\n\tMETALLIC *= brilho.b;"

static var _prontas := {}  # "malha|materiais" -> Mesh (null = não compensa)
static var _shaders := {}
static var _materiais := {}


## Deixa leves todas as malhas de `raiz` que têm mais de um material.
static func aplicar(raiz: Node) -> void:
	if raiz == null:
		return
	var malhas := raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		malhas.append(raiz)
	for mi: MeshInstance3D in malhas:
		if mi.has_meta(META) or mi.material_override != null or mi.skin != null or not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() < 2:
			continue
		var nova := _leve(mi)
		if nova == null:
			continue
		var trocados := []
		for s in mi.get_surface_override_material_count():
			trocados.append(mi.get_surface_override_material(s))
		mi.set_meta(META, [mi.mesh, trocados])
		mi.mesh = nova


## Volta às malhas do .glb, com um material por parte (pra trocar acabamento).
static func desfazer(raiz: Node) -> void:
	if raiz == null:
		return
	var malhas := raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		malhas.append(raiz)
	for mi: MeshInstance3D in malhas:
		if mi.has_meta(META):
			var g: Array = mi.get_meta(META)
			mi.remove_meta(META)
			mi.mesh = g[0]
			for s in (g[1] as Array).size():
				mi.set_surface_override_material(s, g[1][s])


## A malha com um material por parte, esteja ela leve ou não.
static func inteira(mi: MeshInstance3D) -> Mesh:
	return mi.get_meta(META)[0] if mi.has_meta(META) else mi.mesh


static func _leve(mi: MeshInstance3D) -> Mesh:
	if mi.mesh.has_meta("leve") and _de_fabrica(mi):
		return mi.mesh.get_meta("leve")
	var chave := str(mi.mesh.get_instance_id())
	var mats: Array = []
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s)
		mats.append(m)
		chave += "|" + (_resumo(m) if _serve(m, mi.mesh, s) else "-%d" % (m.get_instance_id() if m != null else 0))
	if _prontas.has(chave):
		return _prontas[chave]
	_prontas[chave] = _montar(mi.mesh, mats)
	return _prontas[chave]


## Ninguém trocou o acabamento de nenhuma parte: a malha leve que veio assada (ModelosProntos) serve.
static func _de_fabrica(mi: MeshInstance3D) -> bool:
	for s in mi.get_surface_override_material_count():
		if mi.get_surface_override_material(s) != null:
			return false
	return true


static func _resumo(m: StandardMaterial3D) -> String:
	return "%s %.3f %.3f %d %d %d%d" % [m.albedo_color.to_html(), m.roughness, m.metallic, _id(m.albedo_texture), _id(m.metallic_texture), m.cull_mode, int(m.vertex_color_use_as_albedo)]


static func _id(t: Texture2D) -> int:
	return t.get_instance_id() if t != null else 0


## Só entra o que o shader sabe repetir igual: opaco, sem luz própria, sem relevo.
static func _serve(mat: Material, mesh: ArrayMesh, s: int) -> bool:
	if not mat is StandardMaterial3D or mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
		return false
	var m := mat as StandardMaterial3D
	return m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.emission_enabled and not m.normal_enabled \
		and not m.uv1_triplanar and m.uv1_scale == Vector3.ONE and m.uv1_offset == Vector3.ZERO and m.next_pass == null \
		and m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and m.cull_mode != BaseMaterial3D.CULL_FRONT \
		and is_equal_approx(m.metallic_specular, 0.5) and m.metallic_texture == m.roughness_texture and not m.ao_enabled \
		and not m.rim_enabled and not m.clearcoat_enabled and not m.no_depth_test and not m.billboard_mode


static func _montar(mesh: ArrayMesh, mats: Array) -> Mesh:
	var grupos: Array = []  # {tex, orm, vaza, s: [superfícies]}
	var lisas: Array = []
	var fora: Array = []
	for s in mats.size():
		if not _serve(mats[s], mesh, s):
			fora.append(s)
			continue
		var m := mats[s] as StandardMaterial3D
		if m.albedo_texture == null:
			lisas.append(s)
			continue
		var g: Dictionary = {}
		for x: Dictionary in grupos:
			if x["tex"] == m.albedo_texture and (m.metallic_texture == null or x["orm"] == null or x["orm"] == m.metallic_texture):
				g = x
				break
		if g.is_empty():
			g = {"tex": m.albedo_texture, "orm": null, "s": []}
			grupos.append(g)
		if m.metallic_texture != null:
			g["orm"] = m.metallic_texture
		(g["s"] as Array).append(s)
	if not lisas.is_empty():
		if grupos.is_empty():
			grupos.append({"tex": null, "orm": null, "s": []})
		(grupos[0]["s"] as Array).append_array(lisas)
	if grupos.size() + fora.size() >= mats.size():
		return null
	var nova := ArrayMesh.new()
	var guardados := []
	for g: Dictionary in grupos:
		guardados.append(_juntar(nova, mesh, mats, g))
	var lods: Array = mesh.get_meta("lods", [])
	for s: int in fora:
		var ld: Dictionary = lods[s] if s < lods.size() else {}
		nova.add_surface_from_arrays(mesh.surface_get_primitive_type(s), mesh.surface_get_arrays(s), [], ld)
		nova.surface_set_material(nova.get_surface_count() - 1, mats[s])
		guardados.append(ld)
	nova.set_meta("lods", guardados)
	return nova


static func _juntar(nova: ArrayMesh, mesh: ArrayMesh, mats: Array, g: Dictionary) -> Dictionary:
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var cor := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ind := PackedInt32Array()
	var pecas := []
	var vaza := false
	for s: int in g["s"]:
		var m := mats[s] as StandardMaterial3D
		vaza = vaza or m.cull_mode == BaseMaterial3D.CULL_DISABLED
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n := v.size()
		var base := pos.size()
		var i0 := ind.size()
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			idx = PackedInt32Array(range(n))
		for i in idx:
			ind.append(base + i)
		pecas.append({"vtx": base, "idx": i0, "n_idx": idx.size(), "lods": Visuais._lods_da_peca(mesh, s, Vector3.ONE)})
		pos.append_array(v)
		nor.append_array(arr[Mesh.ARRAY_NORMAL])
		var u := PackedVector2Array()
		if m.albedo_texture != null and arr[Mesh.ARRAY_TEX_UV] != null:
			u = arr[Mesh.ARRAY_TEX_UV]
		else:
			u.resize(n)
		uv.append_array(u)
		var b := PackedVector2Array()
		b.resize(n)
		b.fill(Vector2(m.roughness, m.metallic))
		uv2.append_array(b)
		var cs := PackedColorArray()
		cs.resize(n)
		var chapa := Color(m.albedo_color, 0.0 if m.albedo_texture == null else (0.5 if m.metallic_texture == null else 1.0))
		cs.fill(chapa)
		var tinha: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		if m.vertex_color_use_as_albedo and tinha.size() == n:
			var tom := m.albedo_color.srgb_to_linear()
			for i in n:
				var c := (tom * (tinha[i].srgb_to_linear() if m.vertex_color_is_srgb else tinha[i])).linear_to_srgb()
				c.a = chapa.a
				cs[i] = c
		cor.append_array(cs)
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pos
	dados[Mesh.ARRAY_NORMAL] = nor
	dados[Mesh.ARRAY_COLOR] = cor
	dados[Mesh.ARRAY_TEX_UV] = uv
	dados[Mesh.ARRAY_TEX_UV2] = uv2
	dados[Mesh.ARRAY_INDEX] = ind
	var lods: Dictionary = Visuais._lods_mesclados(pecas, ind)
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados, [], lods, Visuais._aperto(dados))
	nova.surface_set_material(nova.get_surface_count() - 1, _material(g["tex"], g["orm"], vaza))
	return lods


static func _material(tex: Texture2D, orm: Texture2D, vaza: bool) -> ShaderMaterial:
	var chave := "%d|%d|%s" % [_id(tex), _id(orm), vaza]
	if not _materiais.has(chave):
		var tipo := "%s|%s" % [vaza, orm != null]
		if not _shaders.has(tipo):
			var sh := Shader.new()
			sh.code = SHADER % ["cull_disabled" if vaza else "cull_back", COM_ORM if orm != null else ""]
			_shaders[tipo] = sh
		var m := ShaderMaterial.new()
		m.shader = _shaders[tipo]
		if tex != null:
			m.set_shader_parameter("desenho", tex)
		if orm != null:
			m.set_shader_parameter("orm", orm)
		_materiais[chave] = m
	return _materiais[chave]
