class_name CabineLuz
extends Node3D
## A cabine UV/LED da manicure: a mão entra pela boca, o sensor acende sozinho, o visor conta o tempo e as lâmpadas de dentro
## endurecem o gel. Quem manda é o PalcoUnhas; aqui ficam o desenho, as luzes e o visor.

const LUZ := Color("#8C66FF")

var _visor: Label3D
var _bts: Array[MeshInstance3D] = []
var _mat_leds: StandardMaterial3D
var _mat_sensor: StandardMaterial3D
var _mat_bt: Array[StandardMaterial3D] = []
var _omni: OmniLight3D
var _esc := 1.0


static func criar(esc: float) -> CabineLuz:
	var r := CabineLuz.new()
	r._esc = esc
	r.scale = Vector3.ONE * esc
	var m := Visuais.modelo("oficina", "cabine_luz", "", Vector3(0.48, 0.2, 0.36), {"cru": true})
	r.add_child(m)
	r._mat_leds = _luminoso(Color("#CDBDF0"), LUZ)
	for mi in _malhas(m, "leds"):
		mi.material_override = r._mat_leds
	r._mat_sensor = _luminoso(Color("#8A8F98"), Color("#5CE07A"))
	for mi in _malhas(m, "sensor"):
		mi.material_override = r._mat_sensor
	for k in 3:
		var mat := _luminoso(Color("#FFFFFF"), Color("#F2B33D"))
		r._mat_bt.append(mat)
		for mi in _malhas(m, "bt_%d" % MaterialUnha.TEMPOS[k]):
			mi.material_override = mat
		var l := _escrito(str(MaterialUnha.TEMPOS[k]), 46, Color("#5F2A42"), 0.00046)
		r.add_child(l)
		l.position = Vector3(-0.088 + k * 0.088, 0.2228, 0.0915)
	r._visor = _escrito("--", 64, Color("#8CF0C8"), 0.00060)
	r.add_child(r._visor)
	r._visor.position = Vector3(0, 0.2310, 0.033)
	r._omni = OmniLight3D.new()
	r._omni.light_color = Color("#9B7BFF")
	r._omni.omni_range = 0.46 * esc
	r._omni.light_energy = 0.0
	r._omni.shadow_enabled = false
	r.add_child(r._omni)
	r._omni.position = Vector3(0, 0.125, 0.08)
	return r


static func _malhas(m: Node, nome: String) -> Array:
	var no := m.find_child(nome, true, false)
	if no == null:
		return []
	return ([no] if no is MeshInstance3D else []) + no.find_children("*", "MeshInstance3D", true, false)


static func _luminoso(cor: Color, acesa: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = acesa
	m.emission_energy_multiplier = 0.0
	return m


static func _escrito(t: String, tam: int, cor: Color, ponto: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Tema.fonte(true)
	l.font_size = tam
	l.modulate = cor
	l.outline_size = 0
	l.pixel_size = ponto
	l.shaded = false
	l.double_sided = false
	l.rotation.x = -PI / 2.0 + deg_to_rad(10.0)
	return l


func mostrar(t: String, cor := Color("#8CF0C8")) -> void:
	_visor.text = t
	_visor.modulate = cor


func acender(v: float) -> void:
	_mat_leds.emission_energy_multiplier = v * 2.6
	_omni.light_energy = v * 0.75


func sensor(on: bool) -> void:
	_mat_sensor.emission_energy_multiplier = 1.8 if on else 0.0


func apertar(i: int) -> void:
	for k in _mat_bt.size():
		_mat_bt[k].emission_energy_multiplier = 0.75 if k == i else 0.0
