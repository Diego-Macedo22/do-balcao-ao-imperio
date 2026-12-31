class_name MiniLimparBancada
extends MiniMundo
## Limpar a estação depois de uns pratos. No tampo, o pano empurra casca e farelo até a pazinha da beirada e esfrega o que
## grudou; o que escapa pelos lados vai pro chão da cozinha de verdade. Na brasa é a grelha: escova no sentido das barras.

const MEIO := Vector2(0.23, 0.17)  # metade da área limpa (x, z)
const PA := 0.115  # metade da boca da pazinha
const RAIO := 0.062  # do pano
const RITMO_BOM := 13.0  # s

var estacao := "fogareiro_praia"
var no_chao := 0
var _restos: Array = []  # {no, r}
var _manchas: Array = []  # {no, v}
var _ferr: Node3D
var _antes := Vector3.INF
var _t := 0.0
var _som := 0.0
var _total := 0.0


func _grelha() -> bool:
	return estacao == "brasa_praia"


func centro() -> Vector3:
	return EstacaoChef.BOCA + Vector3(0, 0.02, 0) if _grelha() else EstacaoChef.PRATO + Vector3(-0.02, 0, 0)


func plano() -> float:
	return centro().y + 0.012


func largura() -> float:
	return 0.62


func vista() -> Array:
	return [centro() + Vector3(0, 0.66, 0.46), centro() + Vector3(0, 0, 0.0 if _grelha() else 0.07), 44.0]


func limites() -> Rect2:
	return Rect2(centro().x - MEIO.x - 0.08, centro().z - MEIO.y, MEIO.x * 2.0 + 0.16, MEIO.y * 2.0 + 0.08)


func titulo() -> String:
	return Dados.t("mini_limpar_grelha" if _grelha() else "mini_limpar_bancada")


func dica() -> String:
	return Dados.t("mini_limpar_grelha_dica" if _grelha() else "mini_limpar_bancada_dica")


func progresso() -> float:
	return 1.0 - _falta() / maxf(_total, 0.01)


func _falta() -> float:
	var s := float(_restos.size()) * 0.5
	for m: Dictionary in _manchas:
		s += float(m["v"])
	return s


func demo() -> Array:
	var c := Vector3(centro().x, plano(), centro().z)
	if _grelha():
		return demo_passar([c + Vector3(-0.05, 0, -0.1), c + Vector3(-0.05, 0, 0.1), c + Vector3(-0.05, 0, -0.1), c + Vector3(-0.05, 0, 0.1)], 1.6)
	return demo_passar([c + Vector3(0.0, 0, -0.12), c + Vector3(0, 0, 0.19)], 1.1)


func comecar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var crosta := [Color("#3A2A20"), Color("#5A3420")]
	var molho: Array = [Color("#F2A93B"), Color("#E2574A"), Color("#8FBF4F")] if estacao == "bar_praia" else [Color("#8A4B2A"), Color("#B5662F"), Color("#6E4A2E")]
	for k in 7 if _grelha() else 5:
		var a := k * 2.4 + rng.randf()
		var d := sqrt((k + 0.6) / 7.0) * 0.82
		var no := Node3D.new()
		no.position = centro() + Vector3(cos(a) * d * MEIO.x * (0.62 if _grelha() else 0.85), 0.001 + 0.0004 * k, sin(a) * d * MEIO.y * 0.8)
		for j in 4:
			var c := CylinderMesh.new()
			c.top_radius = 0.034 - j * 0.005
			c.bottom_radius = c.top_radius
			c.height = 0.0012
			c.radial_segments = 14
			var cor: Color = crosta[j % 2] if _grelha() else molho[k % 3]
			var t := marca(c, Color(cor, 0.62 if _grelha() else 0.5), 2)
			((t.mesh as PrimitiveMesh).material as StandardMaterial3D).no_depth_test = false  # o pano passa por cima da mancha
			t.position = Vector3(cos(j * 2.1 + k) * 0.017 * j, 0.0003 * j, sin(j * 2.1 + k) * 0.015 * j)
			no.add_child(t)
		add_child(no)
		_manchas.append({"no": no, "v": 1.0})
	if not _grelha():
		var cores: Array = [Color("#7FB043"), Color("#F2C230"), Color("#FF9A3D")] if estacao == "bar_praia" else [Color("#D9B163"), Color("#C98A3B"), Color("#7FB043")]
		for k in 11:
			var b := BoxMesh.new()
			b.size = Vector3(rng.randf_range(0.014, 0.026), 0.008, rng.randf_range(0.01, 0.018))
			var p := Vector2(rng.randf_range(-0.85, 0.85) * MEIO.x, rng.randf_range(-0.85, 0.45) * MEIO.y)
			var no := LojaQuiosque._parte(b, cores[k % 3], centro() + Vector3(p.x, 0.006, p.y))
			no.rotation.y = rng.randf() * TAU
			add_child(no)
			_restos.append(no)
		var beira := Node3D.new()
		beira.position = centro() + Vector3(0, -0.012, MEIO.y + 0.055)
		beira.add_child(_caixote(Vector3(PA * 2.0, 0.006, 0.09), Color("#2BA6A0"), Vector3(0, 0, 0)))
		beira.add_child(_caixote(Vector3(PA * 2.0, 0.03, 0.008), Color("#23918B"), Vector3(0, 0.014, 0.045)))
		for x: float in [-PA, PA]:
			beira.add_child(_caixote(Vector3(0.008, 0.03, 0.09), Color("#23918B"), Vector3(x, 0.014, 0)))
		add_child(beira)
	_total = _falta()
	_ferr = Node3D.new()
	var f := ModelosPraia.peca("escova_aco" if _grelha() else "pano_bancada")
	f.scale = Vector3.ONE * (1.25 if _grelha() else 0.85)
	f.position.z = 0.06 if _grelha() else 0.0  # a cabeça da escova embaixo do dedo
	_ferr.add_child(f)
	add_child(_ferr)


func _caixote(tam: Vector3, cor: Color, onde: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return LojaQuiosque._parte(b, cor, onde)


func andar(delta: float) -> void:
	if terminou:
		return
	_t += delta
	var passa := apertado or por_tecla
	_ferr.position = _ferr.position.lerp(ponta + Vector3(0, 0.0 if passa else 0.05, 0), 1.0 - exp(-28.0 * delta))
	if not passa:
		_antes = Vector3.INF
		return
	var mov := Vector3.ZERO if _antes == Vector3.INF else (ponta - _antes) * Vector3(1, 0, 1)
	_antes = ponta
	if mov.length() < 0.0008:
		return
	_som -= delta
	if _som <= 0.0:
		_som = 0.17
		Visuais.tocar("esfregar", -9.0, 1.3 if _grelha() else 1.0)
	_esfregar(mov)
	_empurrar(mov)
	if _manchas.is_empty() and _restos.is_empty():
		nota_final(nota_de(1.0 - 0.22 * no_chao - maxf(_t - RITMO_BOM, 0.0) * 0.03))


func _esfregar(mov: Vector3) -> void:
	var anda := minf(mov.length(), 0.09)
	if _grelha():
		anda = minf(absf(mov.z) + absf(mov.x) * 0.2, 0.09)  # de lado a escova só pula de barra em barra
	for m: Dictionary in _manchas.duplicate():
		var no: Node3D = m["no"]
		if Vector2(no.position.x - ponta.x, no.position.z - ponta.z).length() > RAIO:
			continue
		m["v"] = float(m["v"]) - anda * (3.0 if _grelha() else 4.2)
		no.scale = Vector3.ONE * lerpf(0.5, 1.0, maxf(m["v"], 0.0))
		for t: MeshInstance3D in no.get_children():
			((t.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color.a = 0.6 * maxf(m["v"], 0.0)
		if m["v"] <= 0.0:
			_manchas.erase(m)
			no.queue_free()
			Visuais.tocar("limpou", -9.0)
			recado("✦", no.position + Vector3(0, 0.03, 0), Color("#FFF3B0"), 38, 0.5)


## O pano leva na frente o que está solto.
func _empurrar(mov: Vector3) -> void:
	var c := centro()
	for no: Node3D in _restos.duplicate():
		var d := (no.position - ponta) * Vector3(1, 0, 1)
		if d.length() > RAIO:
			continue
		no.position += mov + mov.normalized() * minf(maxf(RAIO * 0.7 - d.length(), 0.0), mov.length())  # úmido: arrasta junto e vai juntando na frente
		no.position.z = maxf(no.position.z, c.z - MEIO.y)  # atrás tem a parede da bancada
		no.rotation.y += mov.length() * 30.0
		var x := no.position.x - c.x
		var z := no.position.z - c.z
		if z > MEIO.y and absf(x) <= PA:
			_restos.erase(no)
			pular(no, c + Vector3(clampf(x, -PA + 0.02, PA - 0.02), 0.0, MEIO.y + 0.055), 0.16, 0.02)
			Visuais.tocar("pegar", -14.0, 1.6)
		elif z > MEIO.y or absf(x) > MEIO.x + 0.04:
			_restos.erase(no)
			no_chao += 1
			var tw := pular(no, no.position + Vector3(0.1 * signf(x), -0.5, 0.12), 0.35, 0.03)
			tw.tween_callback(no.hide)
			recado(Dados.t("mini_limpar_bancada_caiu"), no.position + Vector3(0, 0.05, 0), Mira.COR_LONGE.lightened(0.3), 28)
