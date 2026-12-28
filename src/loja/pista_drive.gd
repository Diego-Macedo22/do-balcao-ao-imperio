class_name PistaDrive
extends Node3D
## A pista do drive-thru: sai da rua, passa pela faixa que o jogador construiu na grade do pátio (GradePatio, com a loja sempre
## do lado do motorista) e volta pra rua. Sem faixa construída, vale a volta na loja, que é a que vem com a janela.
## É um caminho só, medido em metros desde o começo (`s`): os carros andam por ele e param em pontos dele.
## Na rua a mão encostada na loja vai pra -x: quem entra vem da direita, e na saída também vira à direita.

const MEIA := 1.12  # metade da largura
const RUA_Z := 14.6  # sem cidade em volta
const GUIA_Z := GradePatio.GUIA_Z
const ALTO := 0.02  # acima da calçada
const VEM := 42.0
const VAI := -36.0

var pontos := PackedVector3Array()
var _acum := PackedFloat32Array()
var s_entra := 0.0  # já fora da rua
var s_sai := 0.0  # antes de voltar pra ela
var s_beira := -INF  # o último ponto ainda na pista de rolamento, fora do caminho do caminhão da entrega
var comprimento := 0.0


## A volta na loja cabe no terreno desta unidade?
static func cabe(loja: Loja) -> bool:
	return cabe_em(loja.retangulo_lote())


static func cabe_em(r: Rect2) -> bool:
	var livre := GradePatio.terreno()
	var meia := maxf(r.end.x, -r.position.x) + GradePatio.FOLGA_PAREDE + GradePatio.LADO
	return meia <= minf(livre.end.x, -livre.position.x) + 0.06 and r.position.y - GradePatio.FOLGA_PAREDE - GradePatio.LADO >= livre.position.y - 0.06


## A faixa por onde os carros passam agora: a construída, ou a volta que vem com a janela.
static func faixa_de(loja: Loja) -> Array[Vector2i]:
	var g := loja.patio.grade
	return g.faixa if not g.faixa.is_empty() else g.volta()


func montar(loja: Loja) -> void:
	for f in get_children():
		f.queue_free()
	_tracar(loja)
	_desenhar(loja.altura_rua())


func _tracar(loja: Loja) -> void:
	var g := loja.patio.grade
	var f := faixa_de(loja)
	if f.size() < 3:
		return
	var de := g.centro(f[0]).x
	var ate := g.centro(f[-1]).x
	var pt := loja.patio
	var pela_rua := pt.faixa_da_rua() >= 0
	var q := []
	if pela_rua:  # pela faixa de rolamento de verdade, desde onde ela começa
		var x := minf(pt.p_da_rua(0.5).x, 60.0)
		while x > de + 11.0:
			q.append(Vector2(x, pt.z_da_rua(x)))
			x -= 5.0
	if q.is_empty():
		q.append(Vector2(VEM, pt.z_da_rua(VEM) if pela_rua else RUA_Z))
	if pela_rua and pt._tem_acostamento(de):
		q.append_array([Vector2(de + 7.6, pt.z_da_rua(de + 7.6)), Vector2(de + 4.6, PatioCarros.ACOSTAMENTO + 0.6), Vector2(de, PatioCarros.ACOSTAMENTO)])
	else:
		q.append(Vector2(de, pt.z_da_rua(de) if pela_rua else RUA_Z))
	for i in f.size():
		var m := g.centro(f[i])
		var abre := Vector2.ZERO
		if i > 0 and i < f.size() - 1:  # na quina o carro abre um pouco, pra traseira não raspar
			var v := f[i] - f[i - 1] - (f[i + 1] - f[i])
			for e in 2:  # menos quando o lado de fora é a parede da loja
				var p := f[i]
				p[e] += v[e]
				if p.x >= 0 and p.x < g.nx and p.y < g.nz:
					v[e] = 0
			abre = Vector2(v.x, -v.y) * 0.28
		q.append(Vector2(m.x, m.z) + abre)
	q.append(Vector2(ate, pt.z_da_rua(ate) if pela_rua else RUA_Z))
	if pela_rua:
		var x := ate - 6.0
		var fim := maxf(pt.p_da_rua(Vias.m[pt.faixa_da_rua()] - 1.0).x, -60.0)
		while x > fim:
			q.append(Vector2(x, pt.z_da_rua(x)))
			x -= 5.0
	else:
		q.append(Vector2(VAI, RUA_Z))
	var plano := arredondar(q, 1.7)
	pontos.clear()
	_acum.clear()
	var s := 0.0
	var rua := loja.altura_rua()
	for i in plano.size():
		var ponto := Vector3(plano[i].x, altura(plano[i].y, rua), plano[i].y)
		if not pontos.is_empty():
			s += pontos[-1].distance_to(ponto)
		pontos.append(ponto)
		_acum.append(s)
	comprimento = s
	s_entra = 0.0
	s_beira = -INF
	for i in pontos.size():
		if s_entra == 0.0 and pontos[i].z >= Entregas.Z_RUA + 2.0:
			s_beira = _acum[i] - 1.6  # `s` é o meio do carro; quem não pode passar é o para-choque
		if pontos[i].z <= GUIA_Z:
			if s_entra == 0.0:
				s_entra = _acum[i]
			s_sai = _acum[i]


## Um caminho de retas vira um caminho que um carro faz: curva em cada quina, e um ponto a cada 40 cm (a rampa da guia precisa
## de pontos no meio das retas).
static func arredondar(q: Array, raio_max: float) -> PackedVector2Array:
	var limpo := [q[0]]
	for i in range(1, q.size()):  # sem repetir ponto nem guardar o que está no meio de uma reta
		if (q[i] as Vector2).distance_to(limpo[-1]) < 0.05:
			continue
		if limpo.size() > 1 and absf((limpo[-1] - limpo[-2]).normalized().cross((q[i] - limpo[-1]).normalized())) < 0.001 and (limpo[-1] - limpo[-2]).dot(q[i] - limpo[-1]) > 0.0:
			limpo[-1] = q[i]
		else:
			limpo.append(q[i])
	var plano := PackedVector2Array([limpo[0]])
	for i in range(1, limpo.size() - 1):
		var de: Vector2 = limpo[i - 1] - limpo[i]
		var pra: Vector2 = limpo[i + 1] - limpo[i]
		var raio := minf(raio_max, minf(de.length() * (0.49 if i > 1 else 0.9), pra.length() * (0.49 if i < limpo.size() - 2 else 0.9)))
		var a: Vector2 = limpo[i] + de.normalized() * raio
		var b: Vector2 = limpo[i] + pra.normalized() * raio
		for k in 9:
			var t := k / 8.0
			plano.append(a.lerp(limpo[i], t).lerp((limpo[i] as Vector2).lerp(b, t), t))
	plano.append(limpo[-1])
	var r := PackedVector2Array([plano[0]])
	for i in range(1, plano.size()):
		var n := maxi(ceili(plano[i - 1].distance_to(plano[i]) / 0.4), 1)
		for k in n:
			r.append(plano[i - 1].lerp(plano[i], (k + 1.0) / n))
	return r


static func altura(z: float, rua: float) -> float:
	return lerpf(ALTO, rua, clampf((z - GUIA_Z) / 0.7, 0.0, 1.0))


func ponto(s: float) -> Vector3:
	if s < 0.0:  # quem ainda vem lá de trás, e quem já passou do fim: segue reto
		return pontos[0] + (pontos[0] - pontos[1]).normalized() * -s
	if s > comprimento:
		return pontos[-1] + (pontos[-1] - pontos[-2]).normalized() * (s - comprimento)
	var i := clampi(_acum.bsearch(s), 1, pontos.size() - 1)
	return pontos[i - 1].lerp(pontos[i], clampf((s - _acum[i - 1]) / maxf(_acum[i] - _acum[i - 1], 0.0001), 0.0, 1.0))


## Pra onde a pista vai em `s` (deitado).
func direcao(s: float) -> Vector3:
	return ((ponto(s + 0.25) - ponto(s - 0.25)) * Vector3(1, 0, 1)).normalized()


## O lado do motorista: o da loja.
func esquerda(s: float) -> Vector3:
	return Vector3.UP.cross(direcao(s))


## O ponto da rua por onde os carros passam mais perto de `p`, antes de entrar.
func na_rua(p: Vector3) -> float:
	var melhor := 0.0
	var menor := INF
	for i in pontos.size():
		if _acum[i] > s_entra:
			break
		var d := Vector2(pontos[i].x - p.x, pontos[i].z - p.z).length()
		if d < menor:
			menor = d
			melhor = _acum[i]
	return melhor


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
		var dentro := Vector2(MEIA, MEIA)  # esquerda, direita: numa curva bem fechada a beirada de dentro não passa do centro dela
		for w: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
			var k := direcao(s + w - 0.35).signed_angle_to(direcao(s + w + 0.35), Vector3.UP) / 0.7
			if absf(k) > 0.01:
				dentro[0 if k > 0.0 else 1] = minf(dentro[0 if k > 0.0 else 1], 0.85 / absf(k))
		for x: float in [MEIA + 0.1, MEIA, -MEIA, -MEIA - 0.1]:
			var lim := dentro.x if x > 0.0 else dentro.y
			var q: Vector3 = p + l * (x if lim >= MEIA else signf(x) * lim * (1.0 if absf(x) > MEIA else 0.92))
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
