class_name MiniCobrir
extends MiniJogo
## Espalhar o molho com a concha ou jogar o queijo com a mão: aparece só onde passou. Ficar parado num lugar empelota.
## Cobriu a massa toda, termina sozinho.

const N := 34
const RAIO := 0.137 * PizzaVisual.ESCALA  # até onde o molho e o queijo vão, na média
var raio: float:  # a da vez: P, M ou G
	get: return RAIO * (Embalagens.fator(bancada.pizza) if bancada != null else 1.0)
const SOMBREADOR := """
shader_type spatial;
uniform sampler2D cor_tex : source_color, filter_linear_mipmap;
uniform sampler2D mascara : filter_linear;
uniform vec4 cor : source_color = vec4(1.0);
uniform mat4 pra_bancada;
uniform vec3 centro;
uniform float raio;
uniform float dureza = 0.8;
varying vec2 onde;
void vertex() {
	onde = ((pra_bancada * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centro).xz / raio * 0.5 + 0.5;
}
void fragment() {
	float n = sin(onde.x * 91.0) * sin(onde.y * 83.0) * 0.5 + sin(onde.x * 37.0 + onde.y * 53.0) * 0.5;
	if (texture(mascara, clamp(onde, 0.02, 0.98)).r + n * 0.12 < 0.42) discard;
	ALBEDO = texture(cor_tex, UV).rgb * cor.rgb;
	ROUGHNESS = dureza;
}
"""

var ing := "molho_tomate"
var bancada: BancadaPizza
var _q := PackedFloat32Array()
var _vale: Array[int] = []
var _tex: ImageTexture
var _mats: Array = []  # [malha, superfície]
var _mao: Node3D
var _chuva: CPUParticles3D
var _antes := Vector3.INF
var _cobriu := 0.0
var _som := 0.0
static var _shader: Shader


func _queijo() -> bool:
	return ing == "queijo"


func passo_id() -> String:
	return "cobrir_" + ing


func plano() -> float:
	return BancadaPizza.LUGAR_PIZZA.y + 0.02


func largura() -> float:
	return 0.48


func limites() -> Rect2:
	var c := BancadaPizza.LUGAR_PIZZA
	return Rect2(c.x - raio * 1.05, c.z - raio * 1.05, raio * 2.1, raio * 2.1)


func vista() -> Array:
	var c := BancadaPizza.LUGAR_PIZZA
	return [c + Vector3(0, 0.62, 0.28), c, 38.0]


func acima_do_dedo() -> float:
	return 40.0


func titulo() -> String:
	return Dados.t("cobrir_titulo_" + ing)


func dica() -> String:
	return "" if terminou else Dados.t("cobrir_dica_" + ing)


func progresso() -> float:
	return clampf(_cobriu / 0.95, 0.0, 1.0)


func texto_confirmar() -> String:
	return Dados.t("corte_confirmar")


func pode_confirmar() -> bool:
	return not terminou and _cobriu >= 0.5


func comecar() -> void:
	bancada = movel as BancadaPizza
	_q.resize(N * N)
	for k in N * N:
		if _celula(k).length() <= 1.0:
			_vale.append(k)
	_tex = ImageTexture.create_from_image(_imagem())
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SOMBREADOR
	var camada := bancada._visual_pizza.find_child("Queijo" if _queijo() else "Molho", true, false) if bancada._visual_pizza != null else null
	if camada != null:
		for mi: MeshInstance3D in camada.find_children("*", "MeshInstance3D", true, false) + ([camada] if camada is MeshInstance3D else []):
			for s in mi.mesh.get_surface_count():
				var base := mi.get_active_material(s) as StandardMaterial3D
				var m := ShaderMaterial.new()
				m.shader = _shader
				m.set_shader_parameter("mascara", _tex)
				m.set_shader_parameter("raio", raio * 1.04)
				m.set_shader_parameter("centro", BancadaPizza.LUGAR_PIZZA)
				m.set_shader_parameter("pra_bancada", bancada.global_transform.affine_inverse())
				if base != null:
					m.set_shader_parameter("cor", base.albedo_color)
					m.set_shader_parameter("cor_tex", base.albedo_texture)
				mi.set_surface_override_material(s, m)
				_mats.append([mi, s])
	_mao = Node3D.new()
	add_child(_mao)
	if _queijo():
		var m := Visuais.modelo("produto", "queijo_cru", PizzaVisual.RAMO, Vector3(0.05, 0.02, 0.05), {"cor": Color("#F6E3A0")})
		m.scale *= Vector3(0.26, 2.2, 0.26)
		_mao.add_child(m)
		_chuva = CPUParticles3D.new()
		_chuva.amount = 46
		_chuva.lifetime = 0.28
		_chuva.emitting = false
		_chuva.direction = Vector3.DOWN
		_chuva.spread = 14.0
		_chuva.initial_velocity_min = 0.25
		_chuva.initial_velocity_max = 0.4
		_chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_chuva.emission_sphere_radius = 0.03
		_chuva.angle_max = 360.0
		var fio := BoxMesh.new()
		fio.size = Vector3(0.013, 0.002, 0.003)
		fio.material = Visuais.material(Color("#F9E7A6"))
		_chuva.mesh = fio
		_mao.add_child(_chuva)
	else:
		var concha := Visuais.modelo("loja", "concha_molho", PizzaVisual.RAMO, Vector3(0.08, 0.09, 0.3), {"cor": Color("#C9CED3")})
		concha.scale = Vector3.ONE * PizzaVisual.ESCALA
		concha.position = Vector3(0, 0, 0.11 * PizzaVisual.ESCALA)
		_mao.add_child(concha)


func _celula(k: int) -> Vector2:
	return Vector2(k % N + 0.5, k / N + 0.5) / N * 2.0 - Vector2.ONE


func _imagem() -> Image:
	var b := PackedByteArray()
	b.resize(N * N)
	for k in N * N:
		b[k] = int(clampf(_q[k], 0.0, 1.0) * 255.0)
	return Image.create_from_data(N, N, false, Image.FORMAT_L8, b)


func andar(delta: float) -> void:
	var veio := ponta if _antes == Vector3.INF else _antes
	_antes = ponta
	_mao.visible = not terminou
	_mao.position = _mao.position.lerp(ponta + Vector3(0, (0.085 if apertado else 0.11) if _queijo() else (0.0 if apertado else 0.035), 0), 1.0 - exp(-26.0 * delta))
	if _chuva != null:
		_chuva.emitting = apertado and not terminou
	if terminou or not apertado:
		return
	var c := BancadaPizza.LUGAR_PIZZA
	var anda := veio.distance_to(ponta)
	var pincel := (0.05 if _queijo() else 0.044) / raio
	var passos := maxi(1, ceili(anda / 0.022))
	var quanto := (delta * 1.7 + minf(anda, 0.09) * 24.0) / passos
	for s in passos:
		var p := veio.lerp(ponta, (s + 1.0) / passos) - c
		var v := Vector2(p.x, p.z) / raio
		for k in _vale:
			var d := v.distance_to(_celula(k))
			if d < pincel:
				_q[k] += quanto * (1.0 - 0.55 * d / pincel)
	_tex.update(_imagem())
	var foi := 0
	for k in _vale:
		if _q[k] >= 0.5:
			foi += 1
	_cobriu = float(foi) / _vale.size()
	_som -= delta + anda * 2.0
	if _som <= 0.0:
		_som = 0.3
		Visuais.tocar("ingrediente_prato" if _queijo() else "espalha_crepe", -12.0)
	if _cobriu >= 0.95:
		confirmar()


## Quanto virou poça (0..1).
func grumos() -> float:
	var n := 0
	for k in _vale:
		if _q[k] > 3.6:
			n += 1
	return float(n) / _vale.size()


func confirmar() -> void:
	if terminou:
		return
	var nota := nota_de(clampf((_cobriu - 0.45) / 0.45, 0.0, 1.0) - grumos() * 1.3)
	bancada.dar_nota(nota)
	recado(Dados.t("cobrir_nota_" + nota), BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.09, 0), cor_nota(nota), 44, 0.7)
	_mostrar_tudo()
	fim(nota, 0.55)


## O que faltou assenta sozinho (o resto do jogo desenha a camada inteira).
func _mostrar_tudo() -> void:
	for k in N * N:
		_q[k] = maxf(_q[k], 1.0)
	_tex.update(_imagem())


func largar() -> void:
	for m in _mats:
		if is_instance_valid(m[0]):
			(m[0] as MeshInstance3D).set_surface_override_material(m[1], null)
	_mats.clear()


func demo() -> Array:
	var c := BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.02, 0)
	return demo_passar(range(33).map(func(k): return c + Vector3(cos(k * TAU / 11.0), 0, sin(k * TAU / 11.0)) * raio * 0.92 * k / 32.0), 2.8)
