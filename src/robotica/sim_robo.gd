class_name SimRobo
extends RefCounted
## Um robô visto de cima, andando de verdade: o motor empurra até onde a roda agarra, o peso segura, a precisão manda na direção, a
## bateria acaba e pancada estraga. Os números são os de Robotica.atributos. Sem nada de desenho: os testes e os rivais usam o mesmo.

const RAIO := 0.28  # m

var a: Dictionary
var p := Vector2.ZERO
var v := Vector2.ZERO
var ang := 0.0  # pra onde olha
var carga := 1.0
var gastou := 0.0
var dano := 0.0  # 0 a 1
var leva: Array = []  # as caixas na garra
var espera := 0.0  # até a ferramenta poder de novo
var _forte := 0.0  # s de empurrão reforçado
var _balanco := 0.0
var _t := 0.0
var _apertou := false
var usou := ""  # o que a ferramenta fez neste passo ("pega", "solta", "empurra", "mola")
var topo := 0.0  # a maior velocidade que já fez


func _init(atributos: Dictionary, onde := Vector2.ZERO, olha := 0.0) -> void:
	a = atributos
	p = onde
	ang = olha
	carga = float(a["carga"])


func frente() -> Vector2:
	return Vector2.from_angle(ang)


func peso() -> float:
	var m := float(a["peso"])
	for c: Dictionary in leva:
		m += float(c["m"])
	return m


func bateria() -> float:
	return clampf(carga / maxf(float(a["carga"]), 0.01), 0.0, 1.0)


func _rende() -> float:
	return (1.0 - 0.45 * dano) * (1.0 if carga > 0.0 else 0.32)


func faz(oque: String) -> bool:
	return (a["faz"] as Array).has(oque)


## dir: pra onde se quer ir (tamanho 0 a 1). chao: quanto o piso agarra. freio: quanto da velocidade o piso deixa (grama < 1).
func andar(dt: float, dir: Vector2, acao: bool, chao := 1.0, freio := 1.0, guia := false) -> void:
	_t += dt
	usou = ""
	espera = maxf(espera - dt, 0.0)
	_forte = maxf(_forte - dt, 0.0)
	dir = dir.limit_length(1.0)
	var quer := dir.length()
	var m := peso()
	var rende := _rende()
	if quer > 0.05:
		# mão trêmula: quanto menos precisão, mais o robô serpenteia
		_balanco = sin(_t * 5.3) * 0.5 + sin(_t * 2.1 + 1.0) * 0.5
		var alvo := dir.angle() + _balanco * (1.0 - float(a["precisao"]) / 100.0) * (0.16 if guia else 0.42)
		var vira := float(a["giro"]) * rende * (0.55 + 0.45 * chao) * float(a["peso"]) / m
		ang = rotate_toward(ang, alvo, vira * dt)
		quer *= clampf(cos(angle_difference(ang, alvo)) * 1.25, 0.0, 1.0)
	var f := frente()
	var lado := f.orthogonal()
	var vf := v.dot(f)
	var vl := v.dot(lado)
	var agarra := float(a["aderencia"]) * chao * m / float(a["peso"])
	var reforco := float(a["impulso"]) if _forte > 0.0 else 1.0
	var empurra := minf(float(a["forca"]) * rende * reforco, agarra * (1.0 + (reforco - 1.0) * 0.6))
	var alvo_v := float(a["vel"]) * rende * freio * quer * sqrt(float(a["peso"]) / m) * (1.0 + (reforco - 1.0) * 0.35)
	vf += clampf((alvo_v - vf) * 9.0, -maxf(empurra, agarra * 0.35) / m, empurra / m) * dt
	# de lado a roda segura até derrapar: estabilidade é o quanto ela aguenta
	var segura := agarra * (0.55 + 0.95 * float(a["estabilidade"])) / m
	vl += clampf(-vl * 14.0, -segura, segura) * dt
	v = f * vf + lado * vl
	p += v * dt
	topo = maxf(topo, v.length())
	var gasta := float(a["consumo"]) * (0.18 + 0.82 * quer) * (1.35 if _forte > 0.0 else 1.0) * dt
	carga = maxf(carga - gasta, 0.0)
	gastou += gasta
	if acao and not _apertou:
		_usar()
	_apertou = acao


func _usar() -> void:
	match str(a["acao"]):
		"pega":
			usou = "pega"  # a ProvaRobo sabe o que tem por perto
		"empurra", "mola":
			if espera > 0.0 or carga <= 0.0:
				return
			usou = str(a["acao"])
			espera = float(a["espera"])
			carga = maxf(carga - 2.0, 0.0)
			if usou == "empurra":
				_forte = 0.7
			else:
				v += frente() * 1.1


## Pancada com velocidade `forte` (m/s) contra alguma coisa de `m` kg.
func apanhar(forte: float, m := 5.0) -> void:
	if forte > 0.55:
		dano = minf(dano + (forte - 0.45) * sqrt(m) * 1.7 / float(a["resistencia"]), 1.0)
