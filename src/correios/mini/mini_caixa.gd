class_name MiniCaixa
extends MiniCorreio
## Três caixas abertas e a coisa: pôr na menor em que ela cabe. Pequena demais, ela pula fora; grande demais serve, mas gasta papelão
## e a coisa vai sambando lá dentro.

const LARGO := {"p": 0.17, "m": 0.23, "g": 0.30}

var _no: Node3D
var _lugar: Dictionary = {}
var _caixas: Dictionary = {}
var _pegou := false
var _casa: Vector3


func comecar() -> void:
	arrasta = true
	var x := -0.36
	for t in Correio.TAMANHOS:
		var l: float = LARGO[t]
		x += l / 2.0
		var cx := Forma.ajustar(Forma.peca("tipo:aberta_" + t, Correio.PAPELAO, Color("#E9D9BC")), l)
		cx.position = centro() + Vector3(x, 0, -0.13)
		add_child(cx)
		_lugar[t] = cx.position
		_caixas[t] = cx
		placa("%s  %d" % [t.to_upper(), Correio.quantos_tem("caixa_" + t)], cx.position + Vector3(0, 0.0, l * 0.36 + 0.03), 40)
		x += l / 2.0 + 0.035
	_no = coisa({"p": 0.12, "m": 0.175, "g": 0.235}[pacote["tam"]])
	_casa = centro() + Vector3(0, 0, 0.17)
	_no.position = _casa
	add_child(_no)


func apertar() -> void:
	_pegou = perto(_no.position, 0.12)
	if _pegou:
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	for t: String in _lugar:
		if perto(_lugar[t], LARGO[t] * 0.62):
			_por(t)
			return
	_no.create_tween().tween_property(_no, "position", _casa, 0.16)


func _por(t: String) -> void:
	var sobra := Correio.TAMANHOS.find(t) - Correio.TAMANHOS.find(pacote["tam"])
	if sobra < 0:  # não coube: a caixa cospe
		errou(_lugar[t], "cor_nao_cabe")
		var tw := _no.create_tween()
		tw.tween_property(_no, "position", _lugar[t] + Vector3(0, 0.24, 0.12), 0.16).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_no, "rotation", Vector3(0.6, 2.0, 0.4), 0.16)
		tw.tween_property(_no, "position", _casa, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_no, "rotation", Vector3.ZERO, 0.2)
		return
	fez["caixa"] = t
	var tw := _no.create_tween()
	tw.tween_property(_no, "position", _lugar[t] + Vector3(0, 0.02, 0), 0.16)
	tw.parallel().tween_property(_no, "scale", _no.scale * 0.92, 0.16)
	tw.tween_callback(func(): Efeitos.pulinho(_caixas[t], 0.03))
	Visuais.tocar("caixa_batendo", -8.0)
	if sobra > 0:
		recado(Dados.t("cor_sobrou_caixa"), _lugar[t] + Vector3(0, 0.12, 0), cor_nota("bom"), 34, 1.2)
	fim("perfeito" if sobra == 0 and erros == 0 else ("bom" if sobra == 0 or (sobra == 1 and erros == 0) else "torto"), 0.8)


func andar(delta: float) -> void:
	if _pegou:
		seguir(_no, delta, 0.13)


func demo() -> Array:
	return demo_arrastar(_casa, _lugar[pacote["tam"]], 0.8)


func gesto() -> Array:
	return [_casa, _lugar[pacote["tam"]]]
