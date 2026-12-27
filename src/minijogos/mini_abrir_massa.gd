class_name MiniAbrirMassa
extends MiniJogo
## Abrir a massa da pizza na mão: a bola está no meio da tábua; aperta, puxa a beirada pra fora e dá a volta até encostar
## no anel. Esticou demais num lado só, fica fina e torta. No fim ela voa girando e cai aberta.

const R := CortePizza.RAIO * PizzaVisual.ESCALA  # da pizza média
var raio: float:  # a da vez: P, M ou G
	get: return R * (Embalagens.fator(bancada.pizza) if bancada != null else 1.0)
const LADOS := 28
const ANEIS := [0.0, 0.35, 0.65, 0.84, 0.94, 1.0]
const COMECO := 0.44
const DEMAIS := 1.13
const COR := Color("#F1DDB0")

var bancada: BancadaPizza
var _r := PackedFloat32Array()
var _malha: MeshInstance3D
var _anel: MeshInstance3D
var _mudou := true
var _som := 0.0
var _pulso := 0.0


func plano() -> float:
	return BancadaPizza.LUGAR_PIZZA.y + 0.012


func largura() -> float:
	return 0.5


func limites() -> Rect2:
	var c := BancadaPizza.LUGAR_PIZZA
	return Rect2(c.x - raio * 1.15, c.z - raio * 1.15, raio * 2.3, raio * 2.3)


func vista() -> Array:
	var c := BancadaPizza.LUGAR_PIZZA
	return [c + Vector3(0, 0.62, 0.34), c + Vector3(0, 0, 0.0), 40.0]


func titulo() -> String:
	return Dados.t("massa_titulo")


func dica() -> String:
	if terminou:
		return ""
	return Dados.t("massa_dica_teclas" if por_tecla else ("massa_dica_volta" if _menor() > 0.6 else "massa_dica"))


func progresso() -> float:
	var soma := 0.0
	for v in _r:
		soma += clampf((v - COMECO) / (0.93 - COMECO), 0.0, 1.0)
	return soma / LADOS


func texto_confirmar() -> String:
	return Dados.t("corte_confirmar")


func pode_confirmar() -> bool:
	return not terminou and progresso() > 0.5


func comecar() -> void:
	bancada = movel as BancadaPizza
	if bancada._visual_pizza != null:
		bancada._visual_pizza.visible = false
	_r.resize(LADOS)
	_r.fill(COMECO)
	_malha = MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR
	mat.roughness = 0.85
	_malha.material_override = mat
	_malha.position = BancadaPizza.LUGAR_PIZZA
	add_child(_malha)
	_anel = anel(raio + 0.003, 0.005, Color(1, 1, 1, 0.75), 4)
	_anel.position = BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.003, 0)
	add_child(_anel)
	_desenhar()
	_malha.scale = Vector3(0.6, 1.6, 0.6)
	create_tween().tween_property(_malha, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Efeitos.rajada(self, to_global(BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.03, 0)), Color("#F4EAD2"), 14, 0.03, 0.6, -3.0, 0.5)
	Visuais.tocar("prato_colocado", -8.0)


func _menor() -> float:
	var m := 9.0
	for v in _r:
		m = minf(m, v)
	return m


func _maior() -> float:
	var m := 0.0
	for v in _r:
		m = maxf(m, v)
	return m


func andar(delta: float) -> void:
	if terminou:
		return
	_pulso += delta
	pintar(_anel, Color(1, 1, 1, 0.55 + 0.25 * sin(_pulso * 4.0)))
	if apertado:
		_puxar(Vector2(ponta.x - BancadaPizza.LUGAR_PIZZA.x, ponta.z - BancadaPizza.LUGAR_PIZZA.z) / raio, delta)
	if _mudou:
		_desenhar()
	if _menor() >= 0.93:
		confirmar()


## A beirada mais perto do dedo vem com ele, e puxa um pouco as vizinhas.
func _puxar(p: Vector2, delta: float) -> void:
	var d := p.length()
	if d < 0.12:
		return
	var ang := p.angle()
	var moveu := 0.0
	for k in LADOS:
		var longe := angle_difference(k * TAU / LADOS, ang)
		var w := exp(-longe * longe / 0.16)
		if w < 0.03 or d <= _r[k]:
			continue
		if d > _r[k] + 0.75:
			continue  # o dedo está longe da massa: não gruda
		var antes := _r[k]
		_r[k] = minf(_r[k] + (d - _r[k]) * w * (1.0 - exp(-11.0 * delta)), 1.2)
		moveu += _r[k] - antes
	if moveu > 0.0005:
		_mudou = true
		_som -= delta
		if _som <= 0.0:
			_som = 0.28
			Visuais.tocar("espalha_crepe", -10.0)


func _desenhar() -> void:
	_mudou = false
	var area := 0.0
	for v in _r:
		area += v * v / LADOS
	var alto := lerpf(0.058, 0.010, clampf((sqrt(area) - COMECO) / (1.0 - COMECO), 0.0, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aberta := clampf(1.0 - alto / 0.058, 0.0, 1.0)
	for a in ANEIS.size():
		var f: float = ANEIS[a]
		var cupula := sqrt(maxf(1.0 - f * f, 0.0))
		var borda := [0.75, 0.75, 0.8, 1.25, 1.3, 0.0][a] as float
		var y := alto * lerpf(cupula, borda, aberta)
		for k in LADOS:
			var t := k * TAU / LADOS
			st.add_vertex(Vector3(cos(t) * _r[k] * f * raio, y, sin(t) * _r[k] * f * raio))
	for a in ANEIS.size() - 1:
		for k in LADOS:
			var p := a * LADOS + k
			var q := a * LADOS + (k + 1) % LADOS
			for i in [p, p + LADOS, q + LADOS, p, q + LADOS, q]:
				st.add_index(i)
	st.generate_normals()
	_malha.mesh = st.commit()


func confirmar() -> void:
	if terminou:
		return
	var tortura := maxf(_maior() - 1.03, 0.0) + maxf(0.9 - _menor(), 0.0)
	var nota := "perfeito" if tortura < 0.08 else ("bom" if tortura < 0.2 else "torto")
	# a massa fica com o jeito que foi esticada
	var x := 0.0
	var z := 0.0
	for k in LADOS:
		var t := k * TAU / LADOS
		x += _r[k] * cos(t) * cos(t) * 2.0 / LADOS
		z += _r[k] * sin(t) * sin(t) * 2.0 / LADOS
	bancada.pizza["oval"] = [snappedf(clampf(x / ((x + z) / 2.0), 0.95, 1.05), 0.001), snappedf(clampf(z / ((x + z) / 2.0), 0.95, 1.05), 0.001)]
	bancada.dar_nota(nota)
	_malha.visible = false
	_anel.visible = false
	bancada._redesenhar()
	bancada.girar_no_ar()
	recado(Dados.t("massa_nota_" + nota), BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.1, 0), cor_nota(nota), 44, 0.8)
	fim(nota, 0.75)


func largar() -> void:
	if is_instance_valid(bancada) and bancada._visual_pizza != null:
		bancada._visual_pizza.visible = true


func demo() -> Array:
	var c := BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.012, 0)
	return demo_passar([c + Vector3(raio * 0.4, 0, 0)] + range(17).map(func(k): return c + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * raio), 2.6)
