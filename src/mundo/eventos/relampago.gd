extends EventoVivo
## Promoção relâmpago: a rua inteira aparece de uma vez, com o relógio correndo em cima da porta.

var _t := 0.0
var _placa: Label3D


func comecar() -> void:
	var z := loja.retangulo_lote().end.y
	_placa = Label3D.new()
	_placa.font = Tema.fonte(true)
	_placa.font_size = 96
	_placa.outline_size = 28
	_placa.pixel_size = 0.0045
	_placa.modulate = Color("#FFD23F")
	_placa.outline_modulate = Color("#8A2A16")
	_placa.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	add_child(_placa)
	_placa.position = loja.porta_entrada + Vector3(0, 2.35, -0.6)
	pino("pino_evento_relampago", loja.porta_entrada + Vector3(0, 3.0, 1.0)).position.z = z + 1.0


func passo(dt: float) -> void:
	_placa.text = "%d" % ceili(resta)
	_t -= dt
	if _t <= 0.0:
		_t = 5.0
		if loja.clientes.size() < loja.max_clientes() + 1:
			loja._novo_cliente()


func contou(tipo: String, _d: Dictionary) -> void:
	if tipo == "atender":
		somar()
