class_name QueimaFogos
extends Node3D
## Queima de fogos sobre o mar de Maravela, do anoitecer até a loja dormir: na virada do ano de verdade (31/12 e 1/1, pelo
## relógio do aparelho) e, no calendário do jogo, a cada CADA dias. É só festa: não muda dinheiro nem XP.
## Custo: até BOCAS desenhos somados, sem luz, sombra nem física; fora da festa sobra um relógio de 2 em 2 s.

const CADA := 15
const HORA := 18.9
const BOCAS := 5
const FAISCAS := 90
const LONGE := Vector2(-190.0, -150.0)  # z na cidade: em cima do mar, depois do trapiche
const CORES := ["#FF3B3F", "#FFB52E", "#22E39A", "#2E9BFF", "#B25CFF", "#FF4FA8", "#FFE3A0"]
const LETRAS := {"0": "0111010001100111010111001100010111000000", "1": "0010001100001000010000100001000111000000", "2": "0111010001000010001000100010001111100000",
	"3": "1111000001000010111000001000011111000000", "4": "0001000110010101001011111000100001000000", "5": "1111110000111100000100001100010111000000",
	"6": "0111010000111101000110001100010111000000", "7": "1111100001000100010001000010000100000000", "8": "0111010001011101000110001100010111000000", "9": "0111010001100010111100001000010111000000"}

var loja: Loja
var ano := 0  # > 0: é a virada do ano de verdade, e ele aparece escrito no céu
var _bocas: Array[Dictionary] = []
var _espera := 0.0
var _tiros := 0
var _avisou := false
var _ligado := false  # soltando; desligado, o que já subiu termina de cair


## Hoje tem? Devolve o ano que está chegando (ou chegou), 0 pra noite de festa do jogo e -1 quando não tem nada.
static func hoje(data := {}, dia := -1) -> int:
	var d: Dictionary = data if not data.is_empty() else Time.get_date_dict_from_system()
	if int(d["month"]) == 12 and int(d["day"]) == 31:
		return int(d["year"]) + 1
	if int(d["month"]) == 1 and int(d["day"]) == 1:
		return int(d["year"])
	var q := Jogo.dia if dia < 0 else dia
	return 0 if q > 0 and q % CADA == 0 else -1


static func criar(p_loja: Loja) -> QueimaFogos:
	var f := QueimaFogos.new()
	f.name = "QueimaFogos"
	f.loja = p_loja
	return f


func _ready() -> void:
	transform = loja.cidade.transform if loja.cidade != null else Transform3D.IDENTITY
	for i in BOCAS:
		_bocas.append(boca(self))
	set_process(false)
	var t := Timer.new()
	t.wait_time = 2.0
	t.autostart = true
	t.timeout.connect(_olhar_relogio)
	add_child(t)


static func boca(pai: Node3D) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	mm.mesh = q
	mm.instance_count = FAISCAS
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -90.0, Vector3.ONE * 180.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/vida/fogos.gdshader")
	mi.material_override = mat
	mi.visible = false
	pai.add_child(mi)
	return {"no": mi, "mat": mat, "t": 9.0, "dura": 0.0}


func _olhar_relogio() -> void:
	ano = hoje()
	var vai := ano >= 0 and loja.hora_atual() >= HORA and loja.dia_zero == null and not loja.tem_tela_aberta()
	if vai and not _avisou:
		_avisou = true
		Eventos.avisar(Dados.t("fogos_ano" if ano > 0 else "fogos_festa", {"ano": ano}), "bom")
	_ligado = vai
	if vai:
		set_process(true)
	if loja.hora_atual() < HORA:
		_avisou = false


func _process(delta: float) -> void:
	for b: Dictionary in _bocas:
		if b["t"] >= b["dura"]:
			continue
		b["t"] += delta
		(b["mat"] as ShaderMaterial).set_shader_parameter("t", maxf(b["t"], 0.0))
		(b["no"] as Node3D).visible = b["t"] >= 0.0 and b["t"] < b["dura"]
		if b["t"] >= 0.0 and not b["som"]:
			b["som"] = true
			Visuais.tocar("fogos")
	if not _ligado:
		set_process(_bocas.any(func(b): return b["t"] < b["dura"]))
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = randf_range(1.6, 2.6) if Acesso.calma else randf_range(0.55, 1.5)
		_tiros += 1
		if _tiros % 14 == 0 and ano > 0:
			_escrever(str(ano))
		elif _tiros % 9 == 0:
			_soltar(_livre(), figura("coracao" if randf() < 0.5 else "estrela"), _lugar(), 20.0, 3.4, true)
		else:
			_soltar(_livre(), figura("anel" if randf() < 0.3 else "bola"), _lugar(), randf_range(20.0, 36.0), randf_range(2.0, 3.0), false)


func _livre() -> Dictionary:
	for b: Dictionary in _bocas:
		if b["t"] >= b["dura"]:
			return b
	return {}


## Em frente de quem está olhando, sempre em cima da água.
func _lugar() -> Vector3:
	var eu := global_transform.affine_inverse() * loja.jogador.global_position
	return Vector3(clampf(eu.x + randf_range(-75.0, 75.0), -300.0, 300.0), randf_range(48.0, 86.0), randf_range(LONGE.x, LONGE.y))


func _soltar(b: Dictionary, pontos: PackedVector3Array, onde: Vector3, raio: float, dura: float, parado: bool, atraso := 0.0, cor := "") -> void:
	if b.is_empty():
		return
	por_pontos((b["no"] as MultiMeshInstance3D).multimesh, pontos)
	var mat := b["mat"] as ShaderMaterial
	mat.set_shader_parameter("raio", raio)
	mat.set_shader_parameter("dura", dura)
	mat.set_shader_parameter("desenho", float(parado))
	mat.set_shader_parameter("lado", 2.5 if parado else 2.0)
	mat.set_shader_parameter("cor", Color(cor if cor != "" else CORES.pick_random()))
	mat.set_shader_parameter("cor2", Color(CORES[-1] if parado else CORES.pick_random()))
	(b["no"] as Node3D).position = onde
	b["t"] = -atraso
	b["dura"] = dura
	b["som"] = false


static func por_pontos(mm: MultiMesh, pontos: PackedVector3Array) -> void:
	for i in FAISCAS:
		var p := pontos[i % pontos.size()] * 0.5 + Vector3.ONE * 0.5
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(p.x, p.y, p.z, randf()))


## O ano inteiro no céu: cada algarismo é uma boca.
func _escrever(txt: String) -> void:
	for b: Dictionary in _bocas:
		b["t"] = b["dura"]
		(b["no"] as Node3D).visible = false
	var meio := _lugar()
	meio.y = 66.0
	for i in mini(txt.length(), BOCAS):
		_soltar(_bocas[i], letra(txt[i]), meio + Vector3((i - (txt.length() - 1) / 2.0) * 25.0, 0, 0), 14.0, 4.6, true, i * 0.22, "#FFB52E")
	_espera = 5.2


static func letra(c: String) -> PackedVector3Array:
	var r := PackedVector3Array()
	var m := str(LETRAS.get(c, LETRAS["0"]))
	for i in 35:
		if m[i] == "1":
			r.append(Vector3((i % 5 - 2) / 4.2, (3 - i / 5) / 3.4, 0))
	return r


static func figura(tipo: String) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in FAISCAS:
		var a := TAU * i / FAISCAS
		match tipo:
			"coracao":
				r.append(Vector3(pow(sin(a), 3.0), (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 17.0, 0))
			"estrela":
				var k := fposmod(a / TAU * 10.0, 2.0)
				var ponta := Vector2.UP.rotated(floorf(a / TAU * 5.0) * TAU / 5.0) * -1.0
				var vale := Vector2.UP.rotated((floorf(a / TAU * 5.0) + 0.5) * TAU / 5.0) * -0.42
				var outra := Vector2.UP.rotated((floorf(a / TAU * 5.0) + 1.0) * TAU / 5.0) * -1.0
				var v := ponta.lerp(vale, k) if k < 1.0 else vale.lerp(outra, k - 1.0)
				r.append(Vector3(v.x, v.y, 0))
			"anel":
				r.append(Vector3(cos(a), 0.25 * sin(a), sin(a)) if i % 3 > 0 else Vector3(cos(a), sin(a * 2.0), sin(a)) * 0.35)
			_:
				var y := 1.0 - 2.0 * (i + 0.5) / FAISCAS
				var g := i * 2.39996
				r.append(Vector3(cos(g) * sqrt(1.0 - y * y), y, sin(g) * sqrt(1.0 - y * y)) * randf_range(0.75, 1.0))
	return r
