class_name MiniMemoria
extends MiniOficina
## Achar os pares virados pra baixo: os pedaços dos arquivos perdidos, as figurinhas repetidas, os pés de meia.
## cfg: pares, cor (do verso), rotulos ([sinais] opcional).

const SINAIS := ["●", "◆", "★", "■", "▲", "♥", "♣", "♠"]
const CORES := ["#D9382E", "#2F6FD6", "#E0982A", "#1F7A4D", "#8C4FB0", "#E07A9A", "#2BA6A0", "#50565F"]

var _cartas: Array = []  # {no, p, s, aberta, feita, giro}
var _abertas: Array = []
var _espera := 0.0
var _lance := 0
var _viu := {}


func comecar() -> void:
	var pares := clampi(int(cfg.get("pares", 4)) + roundi(dif() * 2.0), 3, 8)
	var s := []
	for k in pares:
		s.append_array([k, k])
	s.shuffle()
	var col := 4 if s.size() <= 8 else (5 if s.size() <= 10 else 6)
	var lin := ceili(s.size() / float(col))
	for k in s.size():
		var p := centro() + Vector3((k % col - (col - 1) / 2.0) * 0.125, 0.008, (k / col - (lin - 1) / 2.0) * 0.155 + 0.03)
		var no := Node3D.new()
		no.position = p
		no.add_child(Forma.caixa(Vector3(0.105, 0.006, 0.135), Color("#FFF8EE"), Vector3(0, -0.003, 0), 0.3))
		no.add_child(Forma.caixa(Vector3(0.105, 0.006, 0.135), Color(str(cfg.get("cor", "#6A4BD8"))), Vector3(0, 0.003, 0), 0.4))
		no.add_child(Forma.caixa(Vector3(0.075, 0.002, 0.10), Color(str(cfg.get("cor", "#6A4BD8"))).lightened(0.25), Vector3(0, 0.007, 0), 0.4))
		var l := letreiro(SINAIS[s[k]], 110)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.no_depth_test = false
		l.modulate = Color(CORES[s[k]])
		l.outline_size = 0
		l.rotation = Vector3(PI / 2.0, 0, 0)
		l.position.y = -0.0075
		no.add_child(l)
		add_child(no)
		_cartas.append({"no": no, "p": p, "s": s[k], "aberta": false, "feita": false})


func plano() -> float:
	return centro().y + 0.01


func progresso() -> float:
	return float(_cartas.filter(func(c): return c["feita"]).size()) / maxf(_cartas.size(), 1.0)


func _virar(c: Dictionary, abre: bool) -> void:
	c["aberta"] = abre
	var no: Node3D = c["no"]
	var tw := no.create_tween()
	tw.tween_property(no, "position:y", c["p"].y + 0.06, 0.09)
	tw.parallel().tween_property(no, "rotation:z", PI if abre else 0.0, 0.2)
	tw.tween_property(no, "position:y", c["p"].y, 0.08)


func apertar() -> void:
	if terminou or _espera > 0.0:
		return
	for c: Dictionary in _cartas:
		if c["feita"] or c["aberta"] or absf(ponta.x - c["p"].x) > 0.058 or absf(ponta.z - c["p"].z) > 0.073:
			continue
		_virar(c, true)
		Visuais.tocar("pegar", -9.0, 1.2)
		_abertas.append(c)
		if _abertas.size() < 2:
			return
		_lance += 1
		var a: Dictionary = _abertas[0]
		if a["s"] == c["s"]:
			a["feita"] = true
			c["feita"] = true
			recado("✔", c["p"] + Vector3(0, 0.08, 0), cor_nota("perfeito"), 46, 0.5)
			Visuais.tocar("encaixe_bom", -7.0)
			_abertas = []
			if progresso() >= 1.0:
				var pares := _cartas.size() / 2.0
				fim(nota_de(1.0 - maxf(_lance - pares * 1.7, 0.0) / (pares * 2.2)), 0.9)
		else:
			erros += int(_viu.has(a["p"]) and _viu.has(c["p"]))  # já tinha visto as duas: distração
			_espera = lerpf(0.85, 0.6, dif())
		_viu[a["p"]] = true
		_viu[c["p"]] = true
		return


func andar(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			for c: Dictionary in _abertas:
				_virar(c, false)
			_abertas = []


func demo() -> Array:
	return demo_toque(_cartas[0]["p"])


func jogada() -> Array:
	if _espera > 0.0:
		return ["esperar"]
	for c: Dictionary in _cartas:
		if c["feita"] or c["aberta"]:
			continue
		if _abertas.is_empty() or _abertas[0]["s"] == c["s"]:
			return ["tocar", c["p"]]
	return ["esperar"]
