class_name JuntaMalhas
extends RefCounted
## Junta muitas peças pequenas (as camisas da arara) numa malha só, como Visuais._mesclar, mas sem parar o jogo: os números de
## cada peça são lidos da placa de vídeo uma vez e ficam guardados nela; a conta roda em outro fio; no fim só sobe a malha pronta.

var _tarefa := -1
var _saida: Array = []  # [{mat, arrays, lods}]


## `pecas`: [[Mesh, Transform3D]]. Fica pronta quando `pronta()` disser.
func comecar(pecas: Array) -> JuntaMalhas:
	var dados := pecas.map(func(p): return [_partes(p[0]), p[1]])  # ler a malha é do fio principal
	_tarefa = WorkerThreadPool.add_task(func(): _saida = _juntar(dados), false, "junta malhas")
	return self


func pronta() -> bool:
	return _tarefa < 0 or WorkerThreadPool.is_task_completed(_tarefa)


## A malha (null se não tinha peça nenhuma). Chamada antes da hora, espera a conta acabar.
func pegar() -> ArrayMesh:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
	return _montar(_saida)


## Tudo agora mesmo (loja abrindo, tela de arrumação).
static func ja(pecas: Array) -> ArrayMesh:
	return _montar(_juntar(pecas.map(func(p): return [_partes(p[0]), p[1]])))


static func _montar(superficies: Array) -> ArrayMesh:
	if superficies.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for s: Dictionary in superficies:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s["arrays"], [], s["lods"])
		mesh.surface_set_material(mesh.get_surface_count() - 1, s["mat"])
	return mesh


## Cada superfície da peça: {mat, v, n, cor, uv, idx, lods: [[erro, índices]]}. Guardado na própria malha.
static func _partes(m: Mesh) -> Array:
	if m.has_meta("partes"):
		return m.get_meta("partes")
	var r: Array = []
	for s in m.get_surface_count():
		var mat := m.surface_get_material(s)
		var origem := m
		var qual := s
		if Visuais._vidro(mat):
			mat = Visuais._material_vidro(mat)
		elif Visuais._cor_chapada(mat):
			origem = Visuais._com_cor_de_vertice(m, s, mat as StandardMaterial3D)
			qual = 0
			mat = Visuais._material_paleta_unico()
		elif not Materia.e_paleta(mat):
			mat = Visuais._material_unico(mat)
			if Materia.e_paleta(mat):
				origem = Visuais._com_marca(m, s, "")
				qual = 0
		var a := origem.surface_get_arrays(qual)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		r.append({"mat": mat, "v": v, "n": a[Mesh.ARRAY_NORMAL], "cor": a[Mesh.ARRAY_COLOR], "uv": a[Mesh.ARRAY_TEX_UV], "idx": idx,
			"lods": Visuais._lods_da_peca(m, s, Vector3.ONE)})
	m.set_meta("partes", r)
	return r


## Só mexe em números: pode rodar em qualquer fio.
static func _juntar(dados: Array) -> Array:
	var por_material := {}
	for d in dados:
		var xf: Transform3D = d[1]
		var gira := Transform3D(xf.basis.orthonormalized(), Vector3.ZERO)
		var escala := xf.basis.get_scale()
		var fator := maxf(escala.x, maxf(escala.y, escala.z))
		for p: Dictionary in d[0]:
			if not por_material.has(p["mat"]):
				por_material[p["mat"]] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "cor": PackedColorArray(), "uv": PackedVector2Array(),
					"idx": PackedInt32Array(), "pecas": [], "tem_cor": false, "tem_uv": false}
			var g: Dictionary = por_material[p["mat"]]
			var base: int = g["v"].size()
			var n: int = p["v"].size()
			g["v"].append_array(xf * (p["v"] as PackedVector3Array))
			g["n"].append_array(gira * (p["n"] as PackedVector3Array))
			if p["cor"] is PackedColorArray:
				g["cor"].append_array(p["cor"])
				g["tem_cor"] = true
			else:
				var brancas := PackedColorArray()
				brancas.resize(n)
				brancas.fill(Color.WHITE)
				g["cor"].append_array(brancas)
			if p["uv"] is PackedVector2Array:
				g["uv"].append_array(p["uv"])
				g["tem_uv"] = true
			else:
				var zeros := PackedVector2Array()
				zeros.resize(n)
				g["uv"].append_array(zeros)
			g["pecas"].append({"vtx": base, "idx": g["idx"].size(), "n_idx": p["idx"].size(),
				"lods": p["lods"].map(func(l): return [l[0] * fator, l[1]])})
			g["idx"].append_array(_somar(p["idx"], base))
	var r: Array = []
	for mat in por_material:
		var g: Dictionary = por_material[mat]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g["v"]
		arrays[Mesh.ARRAY_NORMAL] = g["n"]
		arrays[Mesh.ARRAY_INDEX] = g["idx"]
		if g["tem_cor"]:
			arrays[Mesh.ARRAY_COLOR] = g["cor"]
		if g["tem_uv"]:
			arrays[Mesh.ARRAY_TEX_UV] = g["uv"]
		r.append({"mat": mat, "arrays": arrays, "lods": Visuais._lods_mesclados(g["pecas"], g["idx"])})
	return r


static func _somar(idx: PackedInt32Array, base: int) -> PackedInt32Array:
	if base == 0:
		return idx
	var r := idx.duplicate()
	for i in r.size():
		r[i] += base
	return r
