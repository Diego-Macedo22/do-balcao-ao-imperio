class_name RiscoMolho
extends RefCounted
## Molho riscado à mão no cachorro-quente: o traço do jogador (pontos x, z, espessura, no espaço do pão) vira um
## cordão de molho de verdade e vai junto com o lanche ("riscos") pra mão, a bandeja e a mesa.
## Cada molho tem o desenho dele: ketchup em zigue-zague, mostarda em onda, maionese em voltinhas largas.

const MEIO := 0.105  # metade do comprimento que leva molho (m)
const LARGO := 0.0125  # quanto o desenho abre pros lados
const TOPO := 0.0475  # altura do alto da salsicha
const CURVA := 0.018  # raio da salsicha: o molho escorre acompanhando
const GROSSO := 0.0042
const COR := {"ketchup": "#D9301F", "mostarda": "#F5BE1E", "maionese": "#FFF4DA"}


## O desenho que o jogador segue, da ponta esquerda pra direita: [Vector2(x, z)].
static func guia(molho: String, n := 60) -> Array:
	var r: Array = []
	for k in n:
		var t := k / float(n - 1)
		var z := 0.0
		match molho:
			"ketchup": z = 1.0 - 2.0 * absf(fposmod(t * 4.0, 1.0) * 2.0 - 1.0)
			"mostarda": z = sin(t * TAU * 3.0)
			_: z = sin(t * TAU * 2.0 + PI)
		r.append(Vector2(lerpf(-MEIO, MEIO, t), z * LARGO))
	return r


static func altura(z: float) -> float:
	return TOPO - CURVA + sqrt(maxf(CURVA * CURVA - z * z, 0.0))


## Cordão de molho passando pelos traços. `traços`: [[Vector3(x, z, espessura)...]...]
## `y_fixo` >= 0: em cima de um prato (plano), sem a curva da salsicha; `cor` vale no lugar da do molho.
static func malha(tracos: Array, molho: String, y_fixo := -1.0, cor := Color.TRANSPARENT, relevo: Relevo = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Risco"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LADOS := 6
	var tem := false
	for traco in tracos:
		if (traco as Array).is_empty():
			continue
		var pts: Array = (traco as Array).duplicate()
		if pts.size() == 1:
			pts.append(pts[0] + Vector3(0.001, 0, 0))
		# pontas arredondadas
		var linha: Array = [[pts[0], 0.35]]
		for p in pts:
			linha.append([p, 1.0])
		linha.append([pts[-1], 0.35])
		var antes: Array = []
		for k in linha.size():
			var p: Vector3 = linha[k][0]
			var a: Vector3 = linha[maxi(k - 1, 0)][0]
			var b: Vector3 = linha[mini(k + 1, linha.size() - 1)][0]
			var dir := Vector2(b.x - a.x, b.y - a.y)
			dir = dir.normalized() if dir.length() > 0.00001 else Vector2.RIGHT
			var r: float = p.z * linha[k][1]
			var ponta_fora := dir * (GROSSO * 0.7 if k == linha.size() - 1 else (-GROSSO * 0.7 if k == 0 else 0.0))
			var chao := relevo.molho(p.x, p.y) if relevo != null else (altura(p.y) if y_fixo < 0.0 else y_fixo)
			var meio := Vector3(p.x + ponta_fora.x, chao + p.z * 0.35, p.y + ponta_fora.y)
			var lado := Vector3(-dir.y, 0, dir.x)
			var anel: Array = []
			for q in LADOS:
				var ang := q * TAU / LADOS
				var n := lado * cos(ang) + Vector3.UP * sin(ang)
				anel.append([meio + n * r, n])
			if not antes.is_empty():
				for q in LADOS:
					var q2 := (q + 1) % LADOS
					for v in [antes[q], anel[q2], anel[q], antes[q], antes[q2], anel[q2]]:  # face pra fora: ao contrário a luz vinha por baixo
						st.set_normal(v[1])
						st.add_vertex(v[0])
						tem = true
			antes = anel
	if tem:
		mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(str(COR.get(molho, Dados.produtos.get(molho, {}).get("cor_placeholder", "#D8432B")))) if cor.a <= 0.0 else cor
	mat.emission_enabled = true  # um pouco de luz própria: o cordão é fininho e sumia na sombra
	mat.emission = mat.albedo_color * 0.18
	mat.roughness = 0.28
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Troca o molho pronto (modelo) pelo que o jogador riscou, em cada camada de molho do cachorro-quente.
static func aplicar(prato: Node3D, ings: Array, riscos: Dictionary) -> void:
	if riscos.is_empty():
		return
	for i in mini(ings.size(), prato.get_child_count()):
		var molho := str(ings[i])
		if not riscos.has(molho):
			continue
		var camada := prato.get_child(i) as Node3D
		var novo := Node3D.new()
		novo.add_child(malha(riscos[molho], molho))
		prato.add_child(novo)
		prato.move_child(novo, i)
		prato.remove_child(camada)
		camada.queue_free()


## 0..1: quanto do desenho levou molho e quão perto da linha o traço ficou. [cobriu, capricho]
static func medir(tracos: Array, molho: String) -> Array:
	var g := guia(molho)
	var pts: Array = []
	for t in tracos:
		pts.append_array(t)
	if pts.is_empty():
		return [0.0, 0.0]
	var cobertos := 0
	var soma := 0.0
	for alvo in g:
		var d := INF
		for p in pts:
			d = minf(d, Vector2(p.x, p.y).distance_to(alvo))
		if d < 0.011:
			cobertos += 1
		soma += clampf(1.0 - (d - 0.0035) / 0.0085, 0.0, 1.0)
	var fora := 0
	for p in pts:
		if absf(p.x) > MEIO + 0.012 or absf(p.y) > 0.024:
			fora += 1
	return [cobertos / float(g.size()), soma / g.size() * (1.0 - fora / float(pts.size()))]
