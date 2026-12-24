class_name MiniCozer
extends MiniMundo
## Massa: o ponto se descobre provando. Toca pra provar um fio e escorre quando estiver al dente. Nhoque é diferente:
## cada um boia quando fica pronto, e aí se pesca.

const PONTO_BOIA := 4.2  # segundos boiando até desmanchar

var _agua: MeshInstance3D
var _massa: Node3D
var _cozida: Node3D
var _nos: Array = []
var _aneis: Array = []
var _notas: Array = []
var _espera := 0.0
var _sel := 0
var _bolhas := 0.0


func _cz() -> Dictionary:
	return movel.preparo.get("cozer", {})


func _boia() -> bool:
	return cfg.has("boia")


func centro() -> Vector3:
	return EstacaoChef.COZEDOR


func plano() -> float:
	return centro().y


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0.04, 0.60, 0.34), centro() + Vector3(0.04, 0.0, 0.0), 40.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - 0.12, c.z - 0.19, 0.24, 0.38)


func progresso() -> float:
	return float(_notas.size()) / int(cfg["boia"]) if _boia() else -1.0


func texto_confirmar() -> String:
	return "" if _boia() else Dados.t("mini_cozer_escorrer")


func pode_confirmar() -> bool:
	return not terminou and float(_cz().get("t", 0.0)) > 1.2


func comecar() -> void:
	if _cz().is_empty():
		movel.preparo["cozer"] = {"t": 0.0, "tempo": float(cfg.get("tempo", 0.0)), "margem": float(cfg.get("margem", 0.0))}
		if _boia():
			var pcs: Array = []
			var ordem := range(int(cfg["boia"]))
			ordem.shuffle()
			for k in int(cfg["boia"]):
				pcs.append({"sobe": 2.2 + 0.95 * ordem[k], "fora": false, "x": -0.07 + 0.07 * (k % 3) + randf_range(-0.012, 0.012), "z": -0.12 + 0.12 * (k / 3) + randf_range(-0.015, 0.015)})
			movel.preparo["cozer"]["pecas"] = pcs
		Visuais.tocar("ingrediente_agua", -3.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.21, 0.36)
	q.orientation = PlaneMesh.FACE_Y
	_agua = MeshInstance3D.new()
	_agua.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#A9D3DE", 0.62)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	_agua.material_override = m
	_agua.position = centro() + Vector3(0, -0.004, 0)
	add_child(_agua)
	if _boia():
		for k in int(cfg["boia"]):
			var no := Node3D.new()
			var v := PratosMundo.peca(str(cfg["modelo"]))
			v.scale *= float(cfg.get("e", 1.0))
			no.add_child(v)
			add_child(no)
			_nos.append(no)
			var a := anel(0.03, 0.005, Mira.COR_PERFEITO, 5)
			a.visible = false
			add_child(a)
			_aneis.append(a)
			if _cz()["pecas"][k]["fora"]:
				_notas.append(_cz()["pecas"][k]["nota"])
				no.visible = false
		return
	var cesto := PratosMundo.peca("loja:cesto_massa")
	cesto.position = centro() + Vector3(0, -0.07, 0)
	add_child(cesto)
	_massa = PratosMundo.peca(str(cfg["cru"]))
	add_child(_massa)
	_cozida = PratosMundo.peca(str(cfg["solto"]))
	_cozida.scale *= 1.1
	add_child(_cozida)


func teclas(v: Vector2, delta: float) -> bool:
	if not _boia():
		ponta = centro()
		return true
	var dentro := range(_nos.size()).filter(func(k): return not _cz()["pecas"][k]["fora"])
	if dentro.is_empty():
		return true
	if not dentro.has(_sel):
		_sel = dentro[0]
	var lista := dentro.map(func(k): return _lugar(k))
	ponta = _lugar(_sel)
	_sel = dentro[escolher(v, delta, dentro.find(_sel), lista)]
	ponta = _lugar(_sel)
	return true


func _lugar(k: int) -> Vector3:
	var p: Dictionary = _cz()["pecas"][k]
	return centro() + Vector3(p["x"], 0, p["z"])


func apertar() -> void:
	if _boia():
		_pescar()
		return
	if _espera > 0.0:
		return
	_espera = 0.55
	var e := estado()
	var fio := PratosMundo.peca("loja:garfo_massa")
	fio.position = centro() + Vector3(0.05, 0.03, 0.02)
	add_child(fio)
	var tw := fio.create_tween()
	tw.tween_property(fio, "position:y", centro().y + 0.12, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_callback(fio.queue_free)
	recado(Dados.t("mini_cozer_" + e), centro() + Vector3(0.03, 0.15, 0), {"cru": Color("#CFE3F2"), "quase": Mira.COR_BOM, "ponto": Mira.COR_PERFEITO.lightened(0.3), "mole": Mira.COR_LONGE.lightened(0.3)}[e], 40, 0.9)
	Visuais.tocar("colherada_prato", -8.0)


func estado() -> String:
	var t: float = _cz()["t"]
	var tempo: float = _cz()["tempo"]
	return "mole" if t > tempo + float(_cz()["margem"]) else ("ponto" if t >= tempo else ("quase" if t >= tempo * 0.72 else "cru"))


func confirmar() -> void:
	if terminou:
		return
	var e := estado()
	var t: float = _cz()["t"]
	var tempo: float = _cz()["tempo"]
	var n := "perfeito" if e == "ponto" else ("bom" if t >= tempo * 0.8 and t <= tempo + float(_cz()["margem"]) + 1.6 else "torto")
	movel.preparo["cozer"] = {}
	Visuais.tocar("escorre_massa", -4.0)
	recado(Dados.t("mini_cozer_" + e), centro() + Vector3(0, 0.16, 0), cor_nota(n), 46)
	create_tween().tween_property(_cozida, "position:y", centro().y + 0.10, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fim(n, 1.0)


func _pescar() -> void:
	var melhor := -1
	var d := 0.05
	for k in _nos.size():
		if _cz()["pecas"][k]["fora"]:
			continue
		var q := Vector2(ponta.x - _lugar(k).x, ponta.z - _lugar(k).z).length()
		if q < d:
			d = q
			melhor = k
	if melhor < 0:
		return
	var p: Dictionary = _cz()["pecas"][melhor]
	var t := float(_cz()["t"]) - float(p["sobe"])
	if t < 0.0:
		recado(texto("_fundo"), _lugar(melhor) + Vector3(0, 0.07, 0), Color("#CFE3F2"), 28, 0.6)
		p["erro"] = true
		return
	var n := "torto" if t > PONTO_BOIA + 1.5 else ("bom" if t > PONTO_BOIA or p.get("erro", false) else "perfeito")
	p["fora"] = true
	p["nota"] = n
	_notas.append(n)
	_aneis[melhor].visible = false
	recado(Dados.t("mira_" + n), _lugar(melhor) + Vector3(0, 0.07, 0), cor_nota(n), 30)
	Visuais.tocar("tira_no_ponto" if n != "torto" else "erro_pedido", -8.0)
	pular(_nos[melhor], centro() + Vector3(0.24, 0.02, -0.06 + 0.02 * _notas.size()), 0.35, 0.1)
	if _notas.size() == _nos.size():
		movel.preparo["cozer"] = {}
		recado(Dados.t("chef_nota_" + media(_notas)), centro() + Vector3(0, 0.16, 0), cor_nota(media(_notas)), 46)
		fim(media(_notas), 1.0)


func andar(delta: float) -> void:
	_espera -= delta
	_bolhas -= delta
	if _bolhas <= 0.0:
		_bolhas = 0.16
		Efeitos.rajada(self, to_global(centro() + Vector3(randf_range(-0.08, 0.08), 0.0, randf_range(-0.14, 0.14))), Color("#EAF6FA"), 3, 0.009, 0.12, 0.4, 0.3)
	if terminou or _cz().is_empty():
		return
	var t: float = _cz()["t"]
	if _boia():
		for k in _nos.size():
			var p: Dictionary = _cz()["pecas"][k]
			if p["fora"]:
				continue
			var sobe := t - float(p["sobe"])
			var y := lerpf(-0.045, 0.004, clampf(sobe * 3.0 + 1.0, 0.0, 1.0))
			_nos[k].position = _lugar(k) + Vector3(0, y + sin(t * 5.0 + k) * 0.0025, 0)
			_nos[k].rotation.y = sin(t * 0.8 + k) * 0.6
			_aneis[k].visible = sobe >= 0.0
			_aneis[k].position = _lugar(k) + Vector3(0, 0.02, 0)
			pintar(_aneis[k], Mira.COR_PERFEITO if sobe < PONTO_BOIA * 0.75 else (Mira.COR_BOM if sobe < PONTO_BOIA else Mira.COR_LONGE))
		return
	var f := clampf(t / 1.6, 0.0, 1.0)  # o feixe amolece e afunda
	_massa.visible = f < 1.0
	_massa.position = centro() + Vector3(0, -0.02 - 0.16 * f, 0)
	_massa.rotation = Vector3(0.35 * f, 0, 0.25 * f)
	_cozida.visible = f > 0.5
	_cozida.position = centro() + Vector3(0, -0.014 + sin(t * 3.0) * 0.002, 0)
	_cozida.rotation.y = sin(t * 0.7) * 0.5


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	if not _boia():
		return demo_toque(centro())
	for k in _cz()["pecas"].size():
		var p: Dictionary = _cz()["pecas"][k]
		if not p.get("fora", false) and float(_cz()["t"]) > float(p["sobe"]):
			return demo_toque(_lugar(k))
	return []
