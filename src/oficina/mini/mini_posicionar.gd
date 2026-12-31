class_name MiniPosicionar
extends MiniOficina
## Pôr no lugar certo, reto: a arte na camisa, a película na tela, o número nas costas, o adesivo no capacete. Arrasta até a marca; a
## peça balança e o botão vira ela de 15 em 15 graus. cfg: roupa/base/conjunto (onde vai), arte ([{t:[x,z], cor, sinal, p:[x,z]}]), cores.

var _artes: Array = []  # {no, alvo, giro (graus), feito}
var _i := 0
var _pegou := false
var _desvio := Vector3.ZERO
var _fant: MeshInstance3D
var _notas: Array = []
const SOLTA := Vector3(0.33, 0.03, 0.05)


func comecar() -> void:
	arrasta = true
	var fundo: Node3D
	if cfg.has("roupa"):
		fundo = Tecido.peca_aberta(str(cfg["roupa"]), cores()[0], cores()[1])
	elif cfg.has("conjunto") or cfg.has("base"):
		fundo = MontagemOficina.montar(cfg, cfg.get("inteiro", true))
	else:
		fundo = Forma.caixa(Vector3(0.3, 0.02, 0.26), cores()[0], Vector3(0, 0.01, 0))
	fundo.position += centro() + Vector3(-0.06, 0, 0)
	add_child(fundo)
	var alto := Forma.medida(fundo).end.y if not fundo is MeshInstance3D else 0.02
	for a: Dictionary in cfg.get("arte", [{"t": [0.11, 0.09], "cor": "#F2B33D", "sinal": "★", "p": [0, -0.03]}]):
		var t: Array = a["t"]
		var no := Node3D.new()
		no.add_child(Forma.caixa(Vector3(t[0], 0.004, t[1]), Color(str(a.get("cor", "#F2B33D")), float(a.get("alfa", 1.0))), Vector3.ZERO, 0.5))
		if str(a.get("sinal", "")) != "":
			var l := letreiro(str(a["sinal"]), int(a.get("letra", 90)))
			l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			l.rotation.x = -PI / 2.0
			l.position.y = 0.006
			no.add_child(l)
		no.visible = false
		add_child(no)
		_artes.append({"no": no, "t": t, "alvo": centro() + Vector3(-0.06 + a["p"][0], alto + 0.004, a["p"][1]), "giro": 0, "feito": false})
	_nova()


func _nova() -> void:
	if _fant != null:
		_fant.queue_free()
	var a: Dictionary = _artes[_i]
	_fant = marca(BoxMesh.new(), Color("#FFD23F", 0.45), 4)
	(_fant.mesh as BoxMesh).size = Vector3(a["t"][0] + 0.008, 0.001, a["t"][1] + 0.008)
	_fant.position = a["alvo"] - Vector3(0, 0.002, 0)
	add_child(_fant)
	a["giro"] = [-30, -15, 15, 30, 45][_rng.randi() % 5]
	a["no"].position = centro() + SOLTA
	a["no"].rotation.y = deg_to_rad(a["giro"])
	a["no"].visible = true
	Efeitos.pulinho(a["no"])


func plano() -> float:
	return centro().y + 0.03


func titulo() -> String:
	return texto() if _artes.size() < 2 else "%s (%d/%d)" % [texto(), mini(_i + 1, _artes.size()), _artes.size()]


func opcoes() -> Array:
	return [] if terminou else [["↺", ""], ["↻", ""]]


func escolher(i: int) -> void:
	if terminou:
		return
	_artes[_i]["giro"] = int(_artes[_i]["giro"]) + (15 if i == 0 else -15)
	Visuais.tocar("pegar", -10.0, 1.2)


func texto_confirmar() -> String:
	return "" if terminou else Dados.t("of_colar")


func pode_confirmar() -> bool:
	return not terminou and not _pegou and (_artes[_i]["no"] as Node3D).position.distance_to(centro() + SOLTA) > 0.05


func confirmar() -> void:
	var a: Dictionary = _artes[_i]
	var no: Node3D = a["no"]
	var d := Vector2(no.position.x - a["alvo"].x, no.position.z - a["alvo"].z).length()
	var g := absf(fposmod(float(a["giro"]) + 180.0, 360.0) - 180.0)
	var n := "perfeito" if d < lerpf(0.016, 0.010, dif()) and g < 1.0 else ("bom" if d < 0.034 and g < 16.0 else "torto")
	_notas.append(n)
	no.position.y = a["alvo"].y
	recado(Dados.t("mira_" + n), no.position + Vector3(0, 0.08, 0), cor_nota(n), 40)
	Visuais.tocar("encaixe_" + n, -5.0)
	a["feito"] = true
	_i += 1
	if _i >= _artes.size():
		_i = _artes.size() - 1
		_fant.visible = false
		fim(media(_notas), 0.9)
	else:
		_nova()


func apertar() -> void:
	var no: Node3D = _artes[_i]["no"]
	_pegou = not terminou and perto(no.position, 0.10)
	_desvio = (no.position - ponta) * Vector3(1, 0, 1)


func soltar() -> void:
	_pegou = false
	var a: Dictionary = _artes[_i]
	if perto(a["alvo"] - _desvio, 0.013) and not terminou:  # quase em cima: ajuda a assentar
		(a["no"] as Node3D).position = a["alvo"] + Vector3(0, 0.01, 0)


func andar(delta: float) -> void:
	if terminou:
		return
	var a: Dictionary = _artes[_i]
	var no: Node3D = a["no"]
	if _pegou:
		no.position = Vector3(ponta.x + _desvio.x, a["alvo"].y + 0.02, ponta.z + _desvio.z)
	no.rotation.y = lerp_angle(no.rotation.y, deg_to_rad(float(a["giro"])), minf(delta * 14.0, 1.0))


func demo() -> Array:
	return demo_arrastar(centro() + SOLTA, _artes[0]["alvo"], 1.0)


func jogada() -> Array:
	var a: Dictionary = _artes[_i]
	if int(a["giro"]) != 0:
		return ["opcao", 1 if int(a["giro"]) > 0 else 0]
	if (a["no"] as Node3D).position.distance_to(a["alvo"]) > 0.02:
		return ["arrastar", (a["no"] as Node3D).position, a["alvo"]]
	return ["confirmar"]
