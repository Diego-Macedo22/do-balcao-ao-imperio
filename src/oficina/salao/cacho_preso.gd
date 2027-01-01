class_name CachoPreso
extends RefCounted
## O que sai da cabeça quando se prende ou arma o cabelo (rabo, maria-chiquinha, coque, moicano), feito das mesmas mechas do resto:
## uma grade própria, com a forma do cacho, entregue ao fios.gdshader.

const C := CabeloVivo.C
const L := CabeloVivo.L

var malha := ArrayMesh.new()
var fio: ShaderMaterial
var base: ShaderMaterial
var tipo := 0
var simples := false
var _cores: ImageTexture


## `forma.call(c, j)` diz onde fica cada ponto: 64 colunas em volta, 21 linhas da raiz à ponta. `cima`: pra onde crescem os fios na raiz.
func _init(forma: Callable, textura: int, cor: Color, alto := 0.10) -> void:
	tipo = maxi(textura - 1, 0)
	var w := C + 1
	var pos := PackedVector3Array()
	for j in L:
		for c in w:
			pos.append(forma.call(c % C, j))
	var nor := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var grade := PackedFloat32Array()
	grade.resize(C * (L + 1) * 4)
	var n8 := PackedByteArray()
	n8.resize(C * L * 4)
	var andado := PackedFloat32Array()
	andado.resize(C)
	for j in L:
		for c in w:
			var k := c % C
			var baixo := pos[mini(j + 1, L - 1) * w + k] - pos[maxi(j - 1, 0) * w + k]
			var n := baixo.cross(pos[j * w + (k + 1) % C] - pos[j * w + (k + C - 1) % C])
			n = n.normalized() if n.length_squared() > 0.0000000001 else (nor[-w] if j > 0 else Vector3.UP)
			nor.append(n)
			uv.append(Vector2(c / float(C) * 3.0, j / float(L - 1) * 1.5))
			uv2.append(Vector2.ONE)
			if c == C:
				continue
			if j > 0:
				andado[c] += pos[j * w + c].distance_to(pos[(j - 1) * w + c])
			var g := (j * C + c) * 4
			grade[g] = pos[j * w + c].x
			grade[g + 1] = pos[j * w + c].y
			grade[g + 2] = pos[j * w + c].z
			grade[g + 3] = textura + minf(andado[c], 3.8) * 0.25
			n8[g] = int(n.x * 127.0 + 128.0)
			n8[g + 1] = int(n.y * 127.0 + 128.0)
			n8[g + 2] = int(n.z * 127.0 + 128.0)
			n8[g + 3] = int(alto / 0.4 * 255.0)
	for c in C:
		grade[(L * C + c) * 4] = L - 1
	var idx := PackedInt32Array()
	for j in L - 1:
		for c in C:
			var v := j * w + c
			idx.append_array([v, v + 1, v + w + 1, v, v + w + 1, v + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var cv := PackedColorArray()
	cv.resize(pos.size())
	cv.fill(Color.WHITE)
	arr[Mesh.ARRAY_COLOR] = cv
	arr[Mesh.ARRAY_INDEX] = idx
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var t0 := ImageTexture.create_from_image(Image.create_from_data(C, L + 1, false, Image.FORMAT_RGBAF, grade.to_byte_array()))
	var t1 := ImageTexture.create_from_image(Image.create_from_data(C, L, false, Image.FORMAT_RGBA8, n8))
	fio = Mechas.material(tipo)
	fio.set_shader_parameter("grade", t0)
	fio.set_shader_parameter("normais", t1)
	base = Mechas.base()
	base.set_shader_parameter("grade", t0)
	base.set_shader_parameter("desenho", Penteado.desenho(Penteado.TEXTURAS[textura]))
	base.set_shader_parameter("recuo", 0.012)
	base.set_shader_parameter("fundo", 0.74)
	pintar(cor, 0.0)
	malha.surface_set_material(0, base)


## Gráfico baixo: só a forma, sem os fios por cima.
func sem_mechas(sem: bool) -> void:
	simples = sem
	base.set_shader_parameter("recuo", 0.0 if sem else 0.012)
	base.set_shader_parameter("fundo", 1.0 if sem else 0.74)


func pintar(cor: Color, agua: float) -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(cor, agua))
	if _cores == null:
		_cores = ImageTexture.create_from_image(img)
		fio.set_shader_parameter("cores", _cores)
	else:
		_cores.update(img)
	base.set_shader_parameter("tinta", cor)


func mostrar(pai: Node3D, perto: bool) -> void:
	var b := MeshInstance3D.new()
	b.name = "Preso%d" % pai.get_child_count()
	b.mesh = malha
	pai.add_child(b)
	if simples:
		return
	var f := MeshInstance3D.new()
	f.mesh = Mechas.malha(tipo, perto)
	f.material_override = fio
	b.add_child(f)


# --- As formas ------------------------------------------------------------------------------------------

static func de(qual: String, textura: int, cor: Color) -> Array:
	match qual:
		"rabo":
			return [CachoPreso.new(_tubo([Vector3(0, 0.565, -0.36), Vector3(0, 0.62, -0.50), Vector3(0, 0.40, -0.63), Vector3(0, 0.12, -0.58), Vector3(0, -0.13, -0.51)], [0.05, 0.115, 0.15, 0.13, 0.05]), textura, cor)]
		"marias":
			return [-1.0, 1.0].map(func(s):
				if textura >= 2 and textura != 4:
					return CachoPreso.new(_bola(Vector3(s * 0.53, 0.52, -0.10), Vector3(0.19, 0.19, 0.19), 0.0), textura, cor)
				return CachoPreso.new(_tubo([Vector3(s * 0.40, 0.50, -0.10), Vector3(s * 0.54, 0.50, -0.10), Vector3(s * 0.58, 0.26, -0.11), Vector3(s * 0.52, 0.02, -0.12)], [0.045, 0.11, 0.125, 0.04]), textura, cor))
		"coque":
			return [CachoPreso.new(_bola(Vector3(0, 0.70, -0.13), Vector3(0.19, 0.16, 0.19), 0.17), textura, cor)]
		"moicano":
			return [CachoPreso.new(_crista, textura, cor, 0.12)]
	return []


static func _bola(meio: Vector3, r: Vector3, torce: float) -> Callable:
	return func(c: int, j: int) -> Vector3:
		var t := PI * (0.02 + 0.93 * j / float(L - 1))
		var a := TAU * c / C + torce * j
		return meio + Vector3(sin(t) * sin(a), cos(t), sin(t) * cos(a)) * r


static func _tubo(pts: Array, raios: Array) -> Callable:
	var curva := Curve3D.new()
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.18
		curva.add_point(pts[i], -d, d)
	var total := curva.get_baked_length()
	return func(c: int, j: int) -> Vector3:
		var f := j / float(L - 1)
		var d := (curva.sample_baked(total * minf(f + 0.03, 1.0)) - curva.sample_baked(total * maxf(f - 0.03, 0.0))).normalized()
		var lado := Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK
		var outro := lado.cross(d).normalized()
		lado = d.cross(outro).normalized()
		var g := minf(f, 0.999) * (raios.size() - 1)
		var r := lerpf(raios[int(g)], raios[int(g) + 1], smoothstep(0.0, 1.0, g - int(g)))
		var a := -TAU * c / C
		return curva.sample_baked(total * f) + (lado * sin(a) + outro * cos(a)) * r


## Moicano: uma lâmina da testa à nuca. As colunas vão por um lado e voltam pelo outro; as linhas sobem da raiz à ponta.
static func _crista(c: int, j: int) -> Vector3:
	var ida := c < C / 2
	var s := (c if ida else C - 1 - c) / float(C / 2 - 1)
	var a := lerpf(-0.55, 2.05, s)  # da testa (pra frente) à nuca
	var raiz := Vector3(0, 0.30 + 0.27 * minf(cos(a) * 1.35, 1.0), 0.27 * sin(-a) * 1.18 - 0.01)
	if a > 1.45:
		raiz.y = lerpf(raiz.y, 0.20, (a - 1.45) / 0.6)
	var pra := Vector3(0, cos(a * 0.92), sin(-a * 0.92))
	var alto := (0.26 + 0.05 * sin(s * 34.0)) * (1.0 - 0.45 * smoothstep(0.55, 1.0, s)) * (0.80 + 0.20 * smoothstep(0.0, 0.15, s))
	var f := j / float(L - 1)
	var fino := 0.085 * (1.0 - 0.85 * f) * sin(PI * clampf(s * 0.94 + 0.03, 0.0, 1.0)) + 0.008
	return raiz + pra * (alto * f) + Vector3(-fino if ida else fino, 0, 0)
