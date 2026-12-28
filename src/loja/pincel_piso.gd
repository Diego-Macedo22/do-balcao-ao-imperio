class_name PincelPiso
extends Node3D
## Os quadradinhos de chão escolhidos na Obra, já com o material novo por cima, até confirmar ou cancelar (modo_obra.gd).
## Jeitos: "area" (toque = um quadradinho, arraste = retângulo), "comodo" (toque enche o cômodo) e "tirar" (volta o piso da loja).

const JEITOS := ["area", "comodo", "tirar"]
const SOBE := 0.012

var loja: Loja
var jeito := "area"
var celulas := {}  # Vector2i -> true
var _de := Vector3.INF
var _antes := {}
var _malha: MeshInstance3D
var _borda: MeshInstance3D
var _mat_tirar: StandardMaterial3D
var _mat_borda: StandardMaterial3D


func preparar(p_loja: Loja) -> void:
	loja = p_loja
	_malha = MeshInstance3D.new()
	_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malha)
	_borda = MeshInstance3D.new()
	_borda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_borda)
	_mat_tirar = StandardMaterial3D.new()
	_mat_tirar.albedo_color = Color(1.0, 0.55, 0.4, 0.55)
	_mat_tirar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_borda = StandardMaterial3D.new()
	_mat_borda.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_borda.albedo_color = Color("#FFD15C") if Acesso.cores else Color("#2FB4E9")


func existe() -> bool:
	return not celulas.is_empty()


func limpar() -> void:
	celulas.clear()
	_de = Vector3.INF
	_desenhar("")


## O id que os quadradinhos vão ter ("" = tirar).
func alvo(piso: String) -> String:
	return "" if jeito == "tirar" else piso


func area_m2(piso: String) -> float:
	return PisosLoja.mudam(loja, celulas.keys(), alvo(piso)) * PisosLoja.CELULA * PisosLoja.CELULA


func preco(piso: String) -> float:
	return 0.0 if jeito == "tirar" else ceilf(area_m2(piso) * PisosLoja.preco_m2(piso))


## Toque: um quadradinho (tocar de novo tira da escolha) ou o cômodo inteiro.
func tocar(p: Vector3, piso: String) -> void:
	var c := PisosLoja.celula(p)
	if jeito == "comodo":
		var novas := PisosLoja.comodo(loja, c)
		if celulas.has(c):
			for q in novas:
				celulas.erase(q)
		else:
			for q in novas:
				celulas[q] = true
	elif celulas.has(c):
		celulas.erase(c)
	elif PisosLoja.cabe(loja, c):
		celulas[c] = true
	_desenhar(piso)


## Arraste: o retângulo entra na escolha, somando com o que já estava.
func arrastar(de: Vector3, ate: Vector3, piso: String) -> void:
	if _de != de:
		_de = de
		_antes = celulas.duplicate()
	celulas = _antes.duplicate()
	var a := PisosLoja.celula(de)
	var b := PisosLoja.celula(ate)
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for z in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			if PisosLoja.cabe(loja, Vector2i(x, z)):
				celulas[Vector2i(x, z)] = true
	_desenhar(piso)


func soltar() -> void:
	_de = Vector3.INF


func trocar(piso: String) -> void:
	_desenhar(piso)


func _desenhar(piso: String) -> void:
	if celulas.is_empty():
		_malha.mesh = null
		_borda.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bt := SurfaceTool.new()
	bt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := PisosLoja.CELULA
	for c: Vector2i in celulas:
		var x := c.x * t
		var z := c.y * t
		_quadro(st, x, z, x + t, z + t, SOBE)
		var g := 0.035
		if not celulas.has(c + Vector2i.LEFT):
			_quadro(bt, x, z, x + g, z + t, SOBE + 0.004)
		if not celulas.has(c + Vector2i.RIGHT):
			_quadro(bt, x + t - g, z, x + t, z + t, SOBE + 0.004)
		if not celulas.has(c + Vector2i.UP):
			_quadro(bt, x, z, x + t, z + g, SOBE + 0.004)
		if not celulas.has(c + Vector2i.DOWN):
			_quadro(bt, x, z + t - g, x + t, z + t, SOBE + 0.004)
	_malha.mesh = st.commit()
	_borda.mesh = bt.commit()
	_borda.material_override = _mat_borda
	if alvo(piso) == "":
		_malha.material_override = _mat_tirar
	elif PisosLoja.proprio("piso_" + piso):
		_malha.material_override = PisosLoja.material(piso)
	else:  # os módulos da Marin: a mesma textura, um por metro
		var m := StandardMaterial3D.new()
		m.albedo_texture = TelaComputador.amostra_reforma("piso", piso)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		_malha.material_override = m


static func _quadro(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	for p in [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
