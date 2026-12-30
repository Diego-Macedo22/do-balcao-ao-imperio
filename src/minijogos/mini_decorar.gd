class_name MiniDecorar
extends MiniMundo
## Finalizar o drink: o gelo cai no copo (um toque por pedra) e cada enfeite vai da bancada pro lugar dele, marcado no copo.

const PEDRAS := 3

var _pedras := 0
var _itens: Array = []  # {no, base, alvo, posto}
var _mao := -1
var _sel := 0
var _notas: Array = []
var _balde: Node3D
var _anel: MeshInstance3D
var _liq: Node3D


func _enfeites() -> Array:
	return cfg["enfeites"]


func plano() -> float:
	return centro().y + 0.12


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [centro() + Vector3(0, 0.38, 0.42), centro() + Vector3(0, 0.06, 0.02), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.22, centro().z - 0.12, 0.44, 0.26)


func acima_do_dedo() -> float:
	return 30.0


func progresso() -> float:
	return float(_pedras + _notas.size()) / (PEDRAS + _enfeites().size())


func _copo() -> Vector3:
	return centro() + Vector3(0, 0.12, 0)


func demo() -> Array:
	return demo_toque(_copo()) if _pedras < PEDRAS or _itens.is_empty() else demo_arrastar(_itens[0]["base"], _copo())


func comecar() -> void:
	arrasta = true
	for ing in PratosChef.ingredientes(rid()):  # o que nenhum passo gastou (gelo, água com gás) entra aqui
		gastar(ing)
	var copo := PratosMundo.peca(str(cfg["copo"]))
	copo.position = centro()
	add_child(copo)
	_liq = PratosMundo.peca("liq:%s:%s%s" % [cfg["cor"], cfg["cor2"], ":t" if cfg["copo"] == "copo_tropical" else ""])
	_liq.position = centro() + Vector3(0, 0.012, 0)
	if cfg["copo"] != "copo_tropical":
		_liq.scale.y = 0.75
	add_child(_liq)
	_anel = anel(0.03, 0.004, Color("#FFD23F"), 5)
	add_child(_anel)
	for k in _enfeites().size():
		var e: Dictionary = _enfeites()[k]
		var no := Node3D.new()
		var v := PratosMundo.peca(str(e["m"]))
		no.add_child(v)
		var base := centro() + Vector3(-0.17 + 0.075 * k, 0.012, 0.10)
		no.position = base
		add_child(no)
		var p: Array = e["p"]
		_itens.append({"no": no, "base": base, "alvo": centro() + Vector3(p[0], p[1], p[2]), "giro": deg_to_rad(float(e.get("g", 0.0))), "posto": false})


func apertar() -> void:
	if terminou:
		return
	if _pedras < PEDRAS:
		_gelo()
		return
	var perto := 0.07
	_mao = -1
	for k in _itens.size():
		var d := Vector2(ponta.x - _itens[k]["base"].x, ponta.z - _itens[k]["base"].z).length()
		if not _itens[k]["posto"] and d < perto:
			perto = d
			_mao = k
	if _mao >= 0:
		Visuais.tocar("pegar", -10.0)


func _gelo() -> void:
	var g := PratosMundo.peca("gelo_cubo")
	var a := _pedras * 2.2
	g.position = _copo() + Vector3(0, 0.12, 0)
	add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "position", centro() + Vector3(cos(a) * 0.011, 0.085 + 0.01 * _pedras, sin(a) * 0.011), 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Visuais.tocar("colherada_prato", -6.0, 1.7))
	tw.tween_property(_liq, "scale:y", 0.75 + 0.25 * (_pedras + 1) / PEDRAS, 0.12)
	_pedras += 1
	if _pedras >= PEDRAS and _itens.is_empty():
		nota_final("perfeito")


func soltar() -> void:
	if _mao < 0:
		return
	var i: Dictionary = _itens[_mao]
	_mao = -1
	var no: Node3D = i["no"]
	var d := Vector2(no.position.x - i["alvo"].x, no.position.z - i["alvo"].z).length()
	if d > 0.075:  # longe do copo: volta pra bancada
		no.create_tween().tween_property(no, "position", i["base"], 0.2)
		return
	i["posto"] = true
	var n := "perfeito" if d < 0.022 else ("bom" if d < 0.045 else "torto")
	_notas.append(n)
	var tw := no.create_tween()
	tw.tween_property(no, "position", i["alvo"], 0.16)
	tw.parallel().tween_property(no, "rotation:y", i["giro"], 0.16)
	recado(Dados.t("chef_nota_" + n), _copo() + Vector3(0, 0.08, 0), cor_nota(n), 28)
	if _itens.all(func(x): return x["posto"]):
		nota_final(media(_notas))


func andar(delta: float) -> void:
	_anel.visible = not terminou
	if _pedras < PEDRAS:
		_anel.position = _copo()
		return
	var proximo: Dictionary = {}
	for i in _itens:
		if not i["posto"]:
			proximo = i
			break
	if _mao >= 0:
		proximo = _itens[_mao]
		var no: Node3D = proximo["no"]
		no.position = no.position.lerp(Vector3(ponta.x, centro().y + 0.16, ponta.z), 1.0 - exp(-20.0 * delta))
	if proximo.is_empty():
		_anel.visible = false
		return
	_anel.position = proximo["alvo"] if _mao >= 0 else proximo["base"] + Vector3(0, 0.004, 0)
