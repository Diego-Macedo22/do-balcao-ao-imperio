class_name PistaDrive
extends Node3D
## A pista do drive-thru em volta da loja: vem da rua pela direita, contorna por trás e sai pela esquerda, com a loja sempre do
## lado do motorista. É um caminho só, medido em metros desde o começo (`s`): os carros andam por ele e param em pontos dele.

const AFASTADA := 1.5  # do meio da pista até a face de fora da parede
const ATRAS := 1.85  # atrás a curva é fechada dos dois lados: mais folga pro carro não raspar na quina
const MEIA := 1.12  # metade da largura
const RUA_Z := 14.6
const GUIA_Z := 13.0
const ALTO := 0.015  # acima da calçada
const ENTRADA := {"matriz": 10.9, "filial": 7.4}  # x por onde entra (e sai, do outro lado); longe das motos da entrega
const VEM := -36.0
const VAI := 42.0

var pontos := PackedVector3Array()
var _acum := PackedFloat32Array()
var s_entra := 0.0  # já fora da rua
var s_sai := 0.0  # antes de voltar pra ela
var comprimento := 0.0


static func _na_filial() -> bool:
	return Cidade.origem != "loja"


static func entrada() -> float:
	return float(ENTRADA["filial" if _na_filial() else "matriz"])


## A pista cabe no terreno desta unidade?
static func cabe(loja: Loja) -> bool:
	return cabe_em(loja.retangulo_lote())


static func cabe_em(r: Rect2) -> bool:
	var livre := Cidade.LIVRE_FILIAL if _na_filial() else Cidade.LIVRE
	var meia := maxf(r.end.x, -r.position.x) + 0.2 + AFASTADA + MEIA
	return meia <= minf(livre.end.x, -livre.position.x) + 0.05 and r.position.y - 0.2 - ATRAS - MEIA >= livre.position.y


func montar(loja: Loja) -> void:
	for f in get_children():
		f.queue_free()
	_tracar(loja)
	_desenhar(loja.altura_rua())


func _tracar(loja: Loja) -> void:
	var r := loja.retangulo_lote()
	var fora := maxf(r.end.x, -r.position.x) + 0.2 + AFASTADA
	var e := maxf(entrada(), fora)
	var atras := r.position.y - 0.2 - ATRAS
	var q := [Vector2(VEM, RUA_Z), Vector2(e, RUA_Z), Vector2(e, 8.0), Vector2(fora, 5.0), Vector2(fora, atras),
		Vector2(-fora, atras), Vector2(-fora, 5.0), Vector2(-e, 8.0), Vector2(-e, RUA_Z), Vector2(VAI, RUA_Z)]
	if e - fora < 0.6:  # quase reto: sem o S
		q = [q[0], Vector2(fora, RUA_Z), q[4], q[5], Vector2(-fora, RUA_Z), q[9]]
	var plano := PackedVector2Array([q[0]])
	for i in range(1, q.size() - 1):
		var de: Vector2 = q[i - 1] - q[i]
		var pra: Vector2 = q[i + 1] - q[i]
		var raio := minf(2.0, minf(de.length(), pra.length()) * 0.48)
		var a: Vector2 = q[i] + de.normalized() * raio
		var b: Vector2 = q[i] + pra.normalized() * raio
		for k in 9:
			var t := k / 8.0
			plano.append(a.lerp(q[i], t).lerp((q[i] as Vector2).lerp(b, t), t))
	plano.append(q[-1])
	pontos.clear()
	_acum.clear()
	var s := 0.0
	var rua := loja.altura_rua()
	for i in plano.size():  # de meio em meio metro: a rampa da guia precisa de pontos no meio das retas
		var n := 1 if i == 0 else maxi(ceili(plano[i - 1].distance_to(plano[i]) / 0.4), 1)
		for k in n:
			var p: Vector2 = plano[i] if i == 0 else plano[i - 1].lerp(plano[i], (k + 1.0) / n)
			var ponto := Vector3(p.x, altura(p.y, rua), p.y)
			if not pontos.is_empty():
				s += pontos[-1].distance_to(ponto)
			pontos.append(ponto)
			_acum.append(s)
	comprimento = s
	s_entra = 0.0
	for i in pontos.size():
		if pontos[i].z <= GUIA_Z:
			if s_entra == 0.0:
				s_entra = _acum[i]
			s_sai = _acum[i]


static func altura(z: float, rua: float) -> float:
	return lerpf(ALTO, rua, clampf((z - GUIA_Z) / 0.7, 0.0, 1.0))


func ponto(s: float) -> Vector3:
	s = clampf(s, 0.0, comprimento)
	var i := clampi(_acum.bsearch(s), 1, pontos.size() - 1)
	return pontos[i - 1].lerp(pontos[i], clampf((s - _acum[i - 1]) / maxf(_acum[i] - _acum[i - 1], 0.0001), 0.0, 1.0))


## Pra onde a pista vai em `s` (deitado).
func direcao(s: float) -> Vector3:
	return ((ponto(s + 0.25) - ponto(s - 0.25)) * Vector3(1, 0, 1)).normalized()


## O lado do motorista: o da loja.
func esquerda(s: float) -> Vector3:
	return Vector3.UP.cross(direcao(s))


## O lugar da pista mais perto de `p` (só na volta da loja, nunca na rua).
func mais_perto(p: Vector3) -> float:
	var melhor := s_entra
	var menor := INF
	for i in pontos.size():
		if _acum[i] < s_entra or _acum[i] > s_sai:
			continue
		var d := Vector2(pontos[i].x - p.x, pontos[i].z - p.z).length()
		if d < menor:
			menor = d
			melhor = _acum[i]
	return melhor


# --- O desenho ------------------------------------------------------------------------------------------

const ASFALTO := Color("#6E6A72")
const GUIA := Color("#D8D2C6")
const TINTA := Color("#FFF1C9")

func _desenhar(rua: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := PackedVector3Array()
	var de := s_entra - 1.0
	var ate := s_sai + 1.0
	var n := ceili((ate - de) / 0.35)
	var antes := []
	for i in n + 1:
		var s := lerpf(de, ate, float(i) / n)
		var p := ponto(s)
		var l := esquerda(s)
		var fila := []
		for x in [MEIA + 0.1, MEIA, -MEIA, -MEIA - 0.1]:
			var q: Vector3 = p + l * float(x)
			q.y = altura(q.z, rua) + (0.012 if absf(x) > MEIA else 0.0)
			fila.append(q)
		if not antes.is_empty():
			for k in 3:
				var quad := [antes[k], antes[k + 1], fila[k + 1], fila[k]]
				quad.reverse()
				Fachada._face(st, quad, ASFALTO if k == 1 else GUIA)
				if k == 1:
					topo.append_array([quad[0], quad[1], quad[2], quad[0], quad[2], quad[3]])
			for k in [0, 3]:  # a beirada desce até o chão
				var baixo := Vector3(0, -0.12, 0)
				var saia := [antes[k], fila[k], fila[k] + baixo, antes[k] + baixo]
				if k == 0:
					saia.reverse()
				Fachada._face(st, saia, GUIA.darkened(0.25))
		antes = fila
	# setas no chão, de tantos em tantos metros
	var s_seta := s_entra + 2.4
	while s_seta < s_sai - 1.5:
		_seta(st, s_seta)
		s_seta += 5.5
	var mi := MeshInstance3D.new()
	mi.name = "Pista"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var corpo := StaticBody3D.new()
	corpo.name = "Chao"
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var malha := ConcavePolygonShape3D.new()
	malha.set_faces(topo)
	malha.backface_collision = true
	forma.shape = malha
	corpo.add_child(forma)
	add_child(corpo)


func _seta(st: SurfaceTool, s: float) -> void:
	var c := ponto(s) + Vector3(0, 0.012, 0)
	var f := direcao(s)
	var l := esquerda(s)
	var p := func(x: float, y: float) -> Vector3: return c + f * x + l * y
	Fachada._face(st, [p.call(0.1, 0.07), p.call(0.1, -0.07), p.call(-0.55, -0.07), p.call(-0.55, 0.07)], TINTA)
	Fachada._face(st, [p.call(0.6, 0.0), p.call(0.1, -0.26), p.call(0.1, 0.26)], TINTA)
