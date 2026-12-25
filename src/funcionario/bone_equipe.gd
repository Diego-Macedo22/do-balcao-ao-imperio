class_name BoneEquipe
extends RefCounted
## O boné da equipe: copa de seis gomos, botão, aba curvada e o fecho atrás. Entra no lugar da malha que vinha no .glb
## (1.183 triângulos, toda rachada de perto), no mesmo tamanho e no mesmo ponto do modelo dela.

const CENTRO := Vector3(0, -0.40, -0.27)
const RAIO := Vector3(0.69, 0.98, 0.69)
const GOMOS := 12
const ALTURAS := [0.0, 0.22, 0.46, 0.70, 0.88]  # quanto sobe cada fileira da copa
const ABA := 66.0  # graus de cada lado da frente

static var _malha: ArrayMesh


static func malha() -> ArrayMesh:
	if _malha != null:
		return _malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# copa
	st.set_smooth_group(1)
	for j in ALTURAS.size():
		for i in GOMOS:
			# a costura entre os gomos é um fio mais escura (cada gomo são duas colunas)
			var a := _copa(i, j)
			var b := _copa(i + 1, j)
			if j == ALTURAS.size() - 1:
				_tri(st, [a, b, CENTRO + Vector3(0, RAIO.y, 0)], [_tom(i), _tom(i + 1), 0.92])
			else:
				var c := _copa(i + 1, j + 1)
				var d := _copa(i, j + 1)
				_tri(st, [a, b, c], [_tom(i), _tom(i + 1), _tom(i + 1)])
				_tri(st, [a, c, d], [_tom(i), _tom(i + 1), _tom(i)])
	# botão
	st.set_smooth_group(2)
	for i in 6:
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		var topo := CENTRO + Vector3(0, RAIO.y - 0.01, 0)
		_tri(st, [topo + Vector3(cos(b) * 0.08, 0, sin(b) * 0.08), topo + Vector3(cos(a) * 0.08, 0, sin(a) * 0.08), topo + Vector3(0, 0.06, 0)], [0.7, 0.7, 0.85])
	# aba, por cima e por baixo
	for lado in [1, -1]:
		st.set_smooth_group(3 if lado > 0 else 4)
		for i in 8:
			for v in 2:
				var q := [_aba(i, v, lado), _aba(i + 1, v, lado), _aba(i + 1, v + 1, lado), _aba(i, v + 1, lado)]
				if lado < 0:
					q.reverse()
				var t := 0.9 if lado > 0 else 0.62
				_tri(st, [q[0], q[2], q[1]], [t, t, t])
				_tri(st, [q[0], q[3], q[2]], [t, t, t])
	st.set_smooth_group(5)
	for i in 8:  # beirada
		var a := _aba(i, 2, 1)
		var b := _aba(i + 1, 2, 1)
		var c := _aba(i + 1, 2, -1)
		var d := _aba(i, 2, -1)
		_tri(st, [a, c, b], [0.8, 0.8, 0.8])
		_tri(st, [a, d, c], [0.8, 0.8, 0.8])
	# o vão do fecho, atrás
	st.set_smooth_group(6)
	var base := _atras(0.0, 0.10)
	for i in 6:
		var a := PI * i / 6.0
		var b := PI * (i + 1) / 6.0
		_tri(st, [base, _atras(cos(b) * 0.26, 0.10 + sin(b) * 0.26), _atras(cos(a) * 0.26, 0.10 + sin(a) * 0.26)], [0.28, 0.28, 0.28])
	st.generate_normals()
	st.index()
	_malha = st.commit()
	return _malha


static func _tri(st: SurfaceTool, p: Array, tons: Array) -> void:
	for k in [0, 2, 1]:
		st.set_color(Color(tons[k], tons[k], tons[k]))
		st.add_vertex(p[k])


static func _tom(i: int) -> float:
	return 0.88 if i % 2 == 0 else 1.0


static func _pele(ang: float, h: float, fora := 0.0) -> Vector3:
	var r := pow(maxf(1.0 - pow(h, 2.3), 0.0), 1.0 / 2.3) + fora
	return CENTRO + Vector3(sin(ang) * r * RAIO.x, h * RAIO.y, cos(ang) * r * RAIO.z)


static func _copa(i: int, j: int) -> Vector3:
	return _pele(TAU * i / GOMOS, ALTURAS[j])


static func _atras(x: float, h: float) -> Vector3:
	return _pele(PI - x, h, 0.012)


static func _aba(i: int, v: int, lado: int) -> Vector3:
	var a := deg_to_rad(lerpf(-ABA, ABA, i / 8.0))
	var dentro := _pele(a, 0.0)
	var k := v / 2.0
	var fora := 0.60 * pow(maxf(cos(a * 90.0 / ABA), 0.0), 0.5)  # a ponta fecha na copa
	return dentro + Vector3(sin(a) * fora * k * 0.12, 0.13 - k * (0.08 + 0.20 * pow(sin(a), 2.0)) + 0.022 * lado * (1.0 - 0.4 * k), fora * k)
