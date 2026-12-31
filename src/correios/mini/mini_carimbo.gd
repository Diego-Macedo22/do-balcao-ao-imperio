class_name MiniCarimbo
extends MiniCorreio
## O endereço está escrito na etiqueta; os carimbos, enfileirados, cada um na cor da rota. É bater o certo. Bater o errado também funciona:
## o pacote passeia e volta.

var _cx: Node3D
var _carimbos: Array = []  # [nó, destino, casa]
var _pegou := -1
var _alvo: Vector3
var _topo := 0.0


func comecar() -> void:
	arrasta = true
	var p := pacote.duplicate()
	p["selo"] = ""
	p["voltou"] = false
	_cx = Forma.ajustar(Correio.visual(p), {"p": 0.25, "m": 0.27, "g": 0.3}[p["caixa"] if str(p["caixa"]) != "" else p["tam"]] if not Correio.gigante(p) else 0.62)
	_cx.position = centro() + Vector3(0, 0, 0.1)
	add_child(_cx)
	_topo = Forma.medida(_cx).size.y
	var et := Node3D.new()
	et.add_child(Forma.caixa(Vector3(0.2, 0.002, 0.085), Color("#FFFDF4"), Vector3.ZERO, 0.1))
	var l := letreiro("%s\n%s" % [Dados.t("cor_para"), Correio.nome_destino(str(pacote["destino"]))], 34)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation.x = -PI / 2.0
	l.modulate = Color("#3A2A20")
	l.outline_modulate = Color("#FFFDF4")
	l.position = Vector3(-0.03, 0.004, 0)
	et.add_child(l)
	et.position = _cx.position + Vector3(0, _topo + 0.004, 0.025)
	add_child(et)
	_alvo = et.position + Vector3(0.068, 0.004, 0)
	var a := anel(0.028, 0.005, Color("#FFD23F"))
	a.position = _alvo
	add_child(a)
	var rs := Correio.rotas()
	if not rs.has(pacote["destino"]):
		rs.append(pacote["destino"])
	for i in rs.size():
		var no := Node3D.new()
		var cor := Correio.cor_destino(rs[i])
		no.add_child(Forma.cilindro(0.033, 0.022, cor, Vector3(0, 0.011, 0)))
		no.add_child(Forma.cilindro(0.011, 0.05, Color("#8A5A34"), Vector3(0, 0.045, 0)))
		no.add_child(Forma.esfera(0.02, Color("#A66C3E"), Vector3(0, 0.078, 0)))
		no.position = centro() + Vector3((i - (rs.size() - 1) / 2.0) * minf(0.15, 0.8 / rs.size()), 0, -0.17)
		add_child(no)
		_carimbos.append([no, rs[i], no.position])
		placa(Correio.nome_destino(rs[i]), no.position + Vector3(0, 0.0, 0.062), 30 if rs.size() < 6 else 25, cor.lightened(0.6))


func apertar() -> void:
	for i in _carimbos.size():
		if perto(_carimbos[i][2], 0.06):
			_pegou = i
			Visuais.tocar("pegar", -8.0)
			return


func soltar() -> void:
	if _pegou < 0:
		return
	var c: Array = _carimbos[_pegou]
	_pegou = -1
	if not perto(_alvo, 0.1):
		c[0].create_tween().tween_property(c[0], "position", c[2], 0.15)
		return
	fez["selo"] = c[1]
	var certo: bool = c[1] == pacote["destino"]
	var tw: Tween = c[0].create_tween()
	tw.tween_property(c[0], "position", _alvo, 0.07)
	tw.tween_callback(func():
		Visuais.tocar("carimbo", -4.0)
		var t := Forma.cilindro(0.03, 0.001, Correio.cor_destino(c[1]), _alvo, 0.1)
		add_child(t)
		Efeitos.pulinho(_cx, 0.02))
	tw.tween_property(c[0], "position", c[2], 0.2)
	recado(Correio.nome_destino(c[1]) + ("  ✔" if certo else "  ?!"), _alvo + Vector3(0, 0.12, 0), cor_nota("perfeito" if certo else "torto"), 48, 1.1)
	fim(nota_por(7.0) if certo else "torto", 0.9)


func andar(delta: float) -> void:
	if _pegou >= 0:
		seguir(_carimbos[_pegou][0], delta, _topo + 0.06)


func _certo() -> Vector3:
	for c in _carimbos:
		if c[1] == pacote["destino"]:
			return c[2]
	return centro()


func demo() -> Array:
	return demo_arrastar(_certo(), _alvo, 0.8)


func gesto() -> Array:
	return [_certo(), _alvo]
