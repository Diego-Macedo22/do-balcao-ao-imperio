class_name MiniDesmontar
extends MiniVolume
## Desparafusar o que sai (perna de mesa, roda e pedal de bicicleta): rodar o dedo em volta do parafuso até ele soltar. A mesa fica de
## pernas pro ar. Na casa do freguês é o mesmo gesto ao contrário: cada parte volta pro lugar e aperta.

const VOLTAS := 1.5
const LONGE := 0.20  # alturas de tela: fora disso a chave escapa

var montando := false
var _partes: Array = []  # {no, pega (onde roda), girou, feito}
var _vez: Dictionary = {}
var _antes := 0.0
var _bandeja: Node3D
var _guia: MeshInstance3D
var _giro_guia := 0.0


func _mesa() -> Transform3D:
	var it := Volume.item(pacote)
	return Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, float(it["vira"]), 0)) if it.has("vira") else Transform3D()


func comecar() -> void:
	var it := Volume.item(pacote)
	_peca = Volume.visual(agora().merged({"solto": false, "sem": range((it["soltas"] as Array).size()), "postos": [], "cinta": 0.0, "selo": ""}, true))
	_peca.transform = _mesa()
	add_child(_peca)
	_bandeja = (load("res://assets/modelos/loja/correios/caixa_pecas.glb") as PackedScene).instantiate()
	_bandeja.position = Vector3(tamanho().x / 2.0 + 0.25, 0.01, tamanho().z / 2.0 + 0.35)
	add_child(_bandeja)
	for i in (it["soltas"] as Array).size():
		var s: Dictionary = it["soltas"][i]
		var no := Volume.parte(str(s["modelo"]))
		add_child(no)
		var x := {"no": no, "pega": _mesa() * Volume.v3(s["pega"]), "girou": 0.0, "feito": false, "lugar": _mesa() * Volume.lugar_da_parte(s, false), "na_caixa": _na_caixa(i), "fixa": s.get("fixa", false)}
		if x["fixa"]:  # quem roda é o parafuso, não a parte
			var pf := Node3D.new()
			pf.add_child(Forma.cilindro(0.034, 0.022, Color("#C9CED4"), Vector3.ZERO, 0.6))
			pf.add_child(Forma.caixa(Vector3(0.050, 0.008, 0.010), Color("#4A505C"), Vector3(0, 0.012, 0), 0.2))
			pf.rotation.x = PI / 2.0
			pf.position = x["pega"]
			add_child(pf)
			x["parafuso"] = pf
		no.transform = x["na_caixa"] if montando else x["lugar"]
		_partes.append(x)
	_guia = alvo(Vector3.ZERO, 0.11, Color("#FFD23F"))
	_escolher()


func _na_caixa(i: int) -> Transform3D:
	if Volume.item(pacote)["soltas"][i].get("fixa", false):  # grande demais pra bandeja: fica de pé ali do lado
		return Transform3D(Basis(), Vector3(tamanho().x / 2.0 + 0.22 + 0.14 * i, 0.0, -0.05))
	var roda := str(Volume.item(pacote)["soltas"][i]["modelo"]) == "parte_roda"
	var b := Basis(Vector3.RIGHT, PI / 2.0) if roda else Basis(Vector3.BACK, PI / 2.0)
	return Transform3D(b, _bandeja.position + (Vector3(0, 0.15, 0) if roda else Vector3(0.28 if tamanho().y < 0.8 else 0.06, 0.06 + 0.03 * (i % 2), (i - 1.5) * 0.085)))


func _escolher() -> void:
	_vez = {}
	for x: Dictionary in _partes:
		if not x["feito"]:
			_vez = x
			break
	_guia.visible = not _vez.is_empty()
	if not _vez.is_empty():
		_guia.position = _vez["pega"]
		if montando:  # a parte pula da bandeja pro lugar; falta apertar
			var no: Node3D = _vez["no"]
			no.create_tween().tween_property(no, "transform", _vez["lugar"], 0.3).set_trans(Tween.TRANS_CUBIC)


func progresso() -> float:
	var v := 0.0
	for x: Dictionary in _partes:
		v += 1.0 if x["feito"] else clampf(float(x["girou"]) / (TAU * VOLTAS), 0.0, 1.0)
	return v / maxf(_partes.size(), 1.0)


func _angulo() -> float:
	return (na_tela(ponta) - na_tela(_vez["pega"])).angle()


func apertar() -> void:
	if not _vez.is_empty():
		_antes = _angulo()


func andar(_delta: float) -> void:
	if _vez.is_empty() or terminou:
		return
	_guia.scale = Vector3.ONE * (1.0 + 0.06 * sin(tempo * 5.0))
	if not apertado:
		return
	var d := na_tela(ponta).distance_to(na_tela(_vez["pega"]))
	var a := _angulo()
	var g := absf(wrapf(a - _antes, -PI, PI))
	_antes = a
	if d > LONGE or d < 0.012 or g > 1.6:
		return
	var antes := float(_vez["girou"])
	_vez["girou"] = antes + g
	var no: Node3D = _vez["no"]
	if int(antes / 0.8) != int(float(_vez["girou"]) / 0.8):
		Visuais.tocar("pop_ui", -10.0, 0.7 + 0.5 * progresso())
	var k := clampf(float(_vez["girou"]) / (TAU * VOLTAS), 0.0, 1.0)
	var eixo := Vector3.UP if Volume.item(pacote).has("vira") else Vector3.BACK
	var sai := (1.0 - k if montando else k) * 0.07
	var lugar: Transform3D = _vez["lugar"]
	if _vez["fixa"]:
		var pf: Node3D = _vez["parafuso"]
		pf.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, (-1.0 if montando else 1.0) * float(_vez["girou"])), (_vez["pega"] as Vector3) + Vector3(0, 0, sai))
		if k >= 1.0:
			_saiu(_vez)
		return
	no.transform = Transform3D(Basis(eixo, (-1.0 if montando else 1.0) * float(_vez["girou"]) if no.mesh.get_aabb().size.y > 0.2 else 0.0) * lugar.basis, lugar.origin + eixo * sai)
	if k >= 1.0:
		_saiu(_vez)


func _saiu(x: Dictionary) -> void:
	x["feito"] = true
	apertado = false
	var no: Node3D = x["no"]
	if x.has("parafuso") and not montando:
		var pf: Node3D = x["parafuso"]
		pf.create_tween().tween_property(pf, "position", _bandeja.position + Vector3(-0.15 + 0.12 * _partes.find(x), 0.05, 0), 0.25)
	Visuais.tocar("encaixe_bom", -6.0, 1.0 + 0.3 * progresso())
	var tw := no.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if montando:
		tw.tween_property(no, "transform", x["lugar"], 0.12)
	else:
		tw.tween_property(no, "position", no.position + Vector3(0, 0.15, 0.18), 0.16)
		tw.tween_property(no, "transform", x["na_caixa"], 0.28)
	_escolher()
	if _vez.is_empty():
		fez["solto"] = not montando
		var n := nota_por(3.5 * _partes.size() + 4.0)
		aviso(Dados.t("vol_montou" if montando else "vol_desmontou"), Vector3(0, tamanho().y + 0.2, 0), cor_nota(n), 56, 1.1)
		fim(n, 1.0)


func _roda() -> Array:
	var c: Vector3 = _vez["pega"]
	var lado := to_local(cam().global_position + cam().global_basis.x) - to_local(cam().global_position)
	var cima := to_local(cam().global_position + cam().global_basis.y) - to_local(cam().global_position)
	return range(17).map(func(k): return no_plano(c + (lado * cos(k * TAU / 16.0) + cima * sin(k * TAU / 16.0)) * 0.13))


func demo() -> Array:
	return demo_passar(_roda(), 1.6) if progresso() < 0.1 and not _vez.is_empty() else []


func jogada() -> Array:
	return ["passar", _roda()] if not _vez.is_empty() else []
