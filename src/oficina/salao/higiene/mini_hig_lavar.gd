class_name MiniHigLavar
extends MiniHigiene
## Separar e lavar: os usados vão um por um pra cuba e a escova tira o resto de esmalte e de creme. No meio da bandeja tem um envelope
## que ninguém abriu: esse está limpo e fica onde está.

const BANDEJA := Vector3(-0.300, 0, 0.045)
const CUBA := Vector3(0.010, 0, 0.045)
const TOALHA := Vector3(0.320, 0, 0.045)

var _usados: Array = []  # {no, casa, giro, manchas: [{no, v}], limpo}
var _lacrado: Node3D
var _na_cuba := -1
var _pega := -1
var _escova: Node3D
var _agua: Node3D
var _ant := Vector3.ZERO
var _som := 0.0
var _bolha := 0.0
var _espuma: Array = []


func _n() -> int:
	return 2 + roundi(dif())


func comecar() -> void:
	arrasta = true
	var c := centro()
	modelo("hig_bandeja", c + BANDEJA)
	var cuba := modelo("hig_cuba", c + CUBA)
	_agua = cuba.find_child("agua", true, false) as Node3D
	var t := modelo("unhas_toalha", c + TOALHA + Vector3(0, -0.006, 0))
	t.scale = Vector3(0.245, 1.0, 0.32)
	var ordem := range(INSTRUMENTOS.size())
	ordem.shuffle()
	var vaga := _rng.randi() % (_n() + 1)
	for i in _n() + 1:
		var casa := c + BANDEJA + Vector3((i - _n() / 2.0) * 0.066, 0.010, 0.0)
		if i == vaga:
			_lacrado = envelope(ordem[3], casa, 0.70, 0.05)
			seta(_lacrado, PRONTA)
			_lacrado.set_meta("casa", casa)
			continue
		var g := _rng.randf_range(-0.22, 0.22)
		var no := modelo(INSTRUMENTOS[ordem[_usados.size()]], casa, 1.05, g)
		var manchas: Array = []
		for k in 3:
			var cor := Color(["#C2344E", "#8A5B36", "#D79A86"][k])
			var m := Node3D.new()
			m.position = Vector3([0.004, -0.006, 0.005][k], 0.0125, [-0.040, 0.004, 0.046][k])
			if INSTRUMENTOS[ordem[_usados.size()]] in ["inst_alicate", "inst_tesourinha", "inst_pinca"] and k > 0:
				m.position.x = [0.0, -0.015, 0.016][k]
			for j in 3:
				m.add_child(BonecoSalao.bolota(Vector3(0.0078 - j * 0.0012, 0.0022, 0.0066 - j * 0.0008), cor.lightened(j * 0.06), Vector3(cos(j * 2.2 + k) * 0.0045 * j, 0, sin(j * 2.2 + k) * 0.0045 * j), 0.15))
			no.add_child(m)
			manchas.append({"no": m, "v": 1.0})
		_usados.append({"no": no, "casa": casa, "giro": g, "manchas": manchas, "limpo": false})
	_escova = modelo("hig_escova", c + CUBA + Vector3(0.20, 0.0, 0.16), 1.0, 0.5)


func plano() -> float:
	return centro().y + (0.060 if _na_cuba >= 0 else 0.02)


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_usados.filter(func(u): return u["limpo"]).size() + 1, _n()), _n()]


func dica() -> String:
	return texto("_dica") if _na_cuba < 0 else Dados.t("mini_of_hig_lavar_escova")


func progresso() -> float:
	var s := 0.0
	for u: Dictionary in _usados:
		for m: Dictionary in u["manchas"]:
			s += 1.0 - float(m["v"])
	return s / maxf(_usados.size() * 3.0, 1.0)


func apertar() -> void:
	if _na_cuba >= 0:
		return
	for i in _usados.size():
		if not _usados[i]["limpo"] and Vector2(ponta.x - _usados[i]["casa"].x, (ponta.z - _usados[i]["casa"].z) * 0.4).length() < 0.036:
			_pega = i
			Visuais.tocar("pegar", -10.0, 1.3)
			return
	var l: Vector3 = _lacrado.get_meta("casa")
	if Vector2(ponta.x - l.x, (ponta.z - l.z) * 0.4).length() < 0.036:
		_pega = 99


func soltar() -> void:
	if _pega < 0:
		return
	var i := _pega
	_pega = -1
	var d := ponta - (centro() + CUBA)
	var dentro := absf(d.x) < 0.17 and absf(d.z) < 0.13
	if i == 99:
		if dentro:
			errou(centro() + CUBA, "hig_ja_limpo")
		pular_pra(_lacrado, _lacrado.get_meta("casa"), 0.05, 0.70)
		return
	var u: Dictionary = _usados[i]
	if not dentro:
		pular_pra(u["no"], u["casa"], u["giro"], 1.05)
		return
	_na_cuba = i
	Visuais.tocar("agua_pia", -8.0)
	pular_pra(u["no"], centro() + CUBA + Vector3(0, 0.044, 0), PI / 2.0, 1.45)
	for k in 5:
		_bolhinha(centro() + CUBA + Vector3(_rng.randf_range(-0.10, 0.10), 0.052, _rng.randf_range(-0.06, 0.06)))


func _bolhinha(p: Vector3) -> void:
	if _espuma.size() > 26:
		var velha: Node3D = _espuma.pop_front()
		velha.queue_free()
	var b := Forma.esfera(1.0, Color("#FFFFFF"), p, 0.6)
	b.scale = Vector3.ONE * 0.002
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	_espuma.append(b)
	b.create_tween().tween_property(b, "scale", Vector3(1, 0.7, 1) * _rng.randf_range(0.006, 0.013), 0.25)


func _onde(m: Dictionary) -> Vector3:
	return to_local((m["no"] as Node3D).global_position)


func andar(delta: float) -> void:
	if _agua != null:
		_agua.position.y = 0.050 + sin(tempo * 2.2) * 0.0008
	if _pega >= 0:
		var no: Node3D = _lacrado if _pega == 99 else _usados[_pega]["no"]
		no.position = no.position.lerp(Vector3(ponta.x, centro().y + 0.085, ponta.z), minf(delta * 22.0, 1.0))
		return
	var usa := _na_cuba >= 0 and not terminou
	var quer := ponta + Vector3(0, 0.004 if apertado else 0.035, 0) if usa else centro() + CUBA + Vector3(0.20, 0.0, 0.16)
	_escova.position = _escova.position.lerp(quer, minf(delta * 20.0, 1.0))
	_escova.rotation.y = lerp_angle(_escova.rotation.y, 0.55 + (sin(tempo * 20.0) * 0.10 if usa and apertado else 0.0), minf(delta * 12.0, 1.0))
	var d := minf(Vector2(ponta.x - _ant.x, ponta.z - _ant.z).length(), 0.08)
	_ant = ponta
	if not usa or not apertado or d < 0.0008:
		return
	_som -= delta
	_bolha -= delta
	if _som <= 0.0:
		_som = 0.17
		Visuais.tocar("esfregar", -8.0, 1.1)
	if _bolha <= 0.0:
		_bolha = 0.06
		_bolhinha(ponta + Vector3(_rng.randf_range(-0.03, 0.03), -0.006, _rng.randf_range(-0.02, 0.02)))
	var u: Dictionary = _usados[_na_cuba]
	for m: Dictionary in u["manchas"]:
		if m["v"] <= 0.0 or not perto(_onde(m), 0.030):
			continue
		m["v"] = maxf(float(m["v"]) - d * lerpf(9.0, 7.0, dif()), 0.0)
		(m["no"] as Node3D).scale = Vector3.ONE * lerpf(0.35, 1.0, m["v"])
		if m["v"] <= 0.0:
			(m["no"] as Node3D).visible = false
			Visuais.tocar("limpou", -8.0)
			recado("✦", _onde(m) + Vector3(0, 0.03, 0), Color("#FFF3B0"), 40, 0.5)
	if u["manchas"].all(func(m): return m["v"] <= 0.0):
		_pronto(u)


func _pronto(u: Dictionary) -> void:
	u["limpo"] = true
	_na_cuba = -1
	apertado = false
	var feitos := _usados.filter(func(x): return x["limpo"]).size()
	pular_pra(u["no"], centro() + TOALHA + Vector3((feitos - 1 - (_n() - 1) / 2.0) * 0.066, 0.014, 0), 0.0, 1.05)
	Efeitos.brilho(self, to_global(centro() + CUBA + Vector3(0, 0.09, 0)))
	for b: Node3D in _espuma:
		b.create_tween().tween_property(b, "scale", Vector3.ONE * 0.0005, 0.35)
	if feitos >= _n():
		fim(nota_por(10.0 + _n() * 6.0, 0.25), 0.8)


func demo() -> Array:
	var j := jogada()
	if j[0] == "arrastar":
		return demo_arrastar(j[1], j[2], 0.9)
	return demo_passar(j[1], 1.4) if j[0] == "passar" else []


func jogada() -> Array:
	if terminou:
		return ["esperar"]
	if _na_cuba >= 0:
		for m: Dictionary in _usados[_na_cuba]["manchas"]:
			if m["v"] > 0.0:
				var p := _onde(m)
				var d := Vector3(0.022, 0, 0.008)
				return ["passar", [p - d, p + d, p - d, p + d]]
	for u: Dictionary in _usados:
		if not u["limpo"]:
			return ["arrastar", u["casa"], centro() + CUBA]
	return ["esperar"]
