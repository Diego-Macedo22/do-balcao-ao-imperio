class_name Praia
extends RefCounted
## Areia e mar de verdade: areia com manchas, grão, marca do vento, pegadas e beira molhada; mar que muda de cor com a fundura,
## anda e quebra em espuma. Quanto melhor a qualidade gráfica, mais coisa os dois shaders fazem (`riqueza`); na Baixa a areia volta
## a ser cor lisa. Nada aqui é transparente nem lê a tela: no celular isso custaria mais que todo o resto da praia.

const RIQUEZA := {"desempenho": 0.0, "normal": 1.0, "ultra": 2.0, "maxima": 3.0}
const RUIDO := "res://assets/texturas/praia/ruido.png"
const FIM_DA_AREIA := -20.0  # z na cidade: daqui pro mar é praia

static var _areias: Array[ShaderMaterial] = []
static var _estado := {}  # a hora do céu, pra quem chega depois
static var _mar: ShaderMaterial
static var _pecas: Array[ShaderMaterial] = []
static var _na_cidade := Transform3D()


static func riqueza() -> float:
	return float(RIQUEZA.get(Graficos.qualidade, 2.0))


static func _novo(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/loja/%s.gdshader" % shader)
	m.set_shader_parameter("ruido", load(RUIDO))
	if shader == "areia":
		m.set_shader_parameter("detalhe", load(Materia.DETALHE))
	m.set_shader_parameter("riqueza", riqueza())
	return m


## O chão das áreas que têm praia. `liso` é o material de sempre (Baixa e áreas sem areia).
static func vestir_chao(mi: MeshInstance3D, liso: Material) -> void:
	if mi.mesh.get_aabb().position.z > FIM_DA_AREIA:
		return
	mi.set_meta("liso", liso)
	if _areias.is_empty() or not is_instance_valid(_areias[0]):
		_areias = [_novo("areia")]
	mi.material_override = _areias[0] if riqueza() > 0.0 else liso
	_ao_mudar(mi)


## Uma peça de areia fora da malha da cidade, no espaço da loja (o quiosque).
static func vestir_peca(mi: MeshInstance3D, liso: Material) -> void:
	mi.set_meta("liso", liso)
	var m := _novo("areia")
	m.set_shader_parameter("so_areia", true)
	m.set_shader_parameter("pra_cidade", Projection(_na_cidade))
	_pecas.append(m)
	mi.set_meta("areia", m)
	mi.material_override = m if riqueza() > 0.0 else liso
	_ao_mudar(mi)


## A cidade chegou: do espaço da loja pro dela, pras manchas continuarem de uma areia na outra.
static func casar(da_loja: Transform3D) -> void:
	_na_cidade = da_loja
	for m in _pecas:
		m.set_shader_parameter("pra_cidade", Projection(da_loja))


## Troca o mar do .glb (um retângulo de 4 pontos e uma faixa de espuma parada) pelo que anda.
static func vestir_mar(mi: MeshInstance3D) -> void:
	_mar = _novo("mar")
	mi.set_meta("mar", true)
	mi.mesh = _malha_do_mar(riqueza() > 1.5)
	hora(_estado)
	mi.material_override = _mar
	mi.extra_cull_margin = 1.0
	_ao_mudar(mi)


## Fileiras juntas perto da areia, onde a onda se vê, e largas no fundo.
static func _malha_do_mar(com_onda: bool) -> ArrayMesh:
	var y := -0.1
	var zs: Array[float] = [-93.0]
	if com_onda:
		var z := -94.0
		var passo := 2.2
		while z > -300.0:
			zs.append(z)
			z -= passo
			passo *= 1.055
	zs.append(-1300.0)  # até o horizonte: o do .glb acabava em -260 e aparecia o chão de baixo
	var colunas := 40 if com_onda else 1
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in zs:
		for i in colunas + 1:
			v.append(Vector3(lerpf(-500.0, 500.0, float(i) / colunas) * (1.0 if z > -200.0 else 3.0), y, z))
	for j in zs.size() - 1:
		for i in colunas:
			var a := j * (colunas + 1) + i
			idx.append_array([a, a + colunas + 1, a + 1, a + 1, a + colunas + 1, a + colunas + 2])
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Quem está na praia fica num grupo: a cidade tira e põe pedaços da árvore, e um sinal ligado em cada um se perderia.
static func _ao_mudar(mi: MeshInstance3D) -> void:
	mi.add_to_group("praia")
	if not Graficos.mudou.is_connected(_mudou):
		Graficos.mudou.connect(_mudou)


static func _mudou(_q: String) -> void:
	var r := riqueza()
	for m: ShaderMaterial in _areias + _pecas + ([_mar] if _mar != null else []):
		m.set_shader_parameter("riqueza", r)
	for mi: MeshInstance3D in Graficos.get_tree().get_nodes_in_group("praia"):
		if mi.has_meta("mar"):
			mi.mesh = _malha_do_mar(r > 1.5)
		elif r > 0.0:
			mi.material_override = mi.get_meta("areia") if mi.has_meta("areia") else _areias[0]
		else:
			mi.material_override = mi.get_meta("liso")


## A água reflete o céu da hora: `estado` é a linha misturada do Ceu.
static func hora(estado: Dictionary) -> void:
	_estado = estado
	if _mar == null or estado.is_empty():
		return
	_mar.set_shader_parameter("ceu", (estado["horiz"] as Color).lerp(estado["meio"], 0.6).lerp(Color("#2B4E8C"), 0.8 * float(estado["noite"])))
	_mar.set_shader_parameter("dia", 1.0 - float(estado["noite"]))
