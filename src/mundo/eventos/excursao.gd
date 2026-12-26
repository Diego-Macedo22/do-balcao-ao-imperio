extends EventoVivo
## Uma turma de escola entra de uma vez: atender quantos der antes do ônibus sair.

var _faltam := 0
var _t := 0.0


func comecar() -> void:
	_faltam = meta + 1


func passo(dt: float) -> void:
	_t -= dt
	if _faltam > 0 and _t <= 0.0:
		_t = 0.75
		_faltam -= 1
		loja._novo_cliente()
		var c: Cliente = loja.clientes[-1]
		c.paciencia_max *= 1.5  # criança na excursão espera cantando
		c.paciencia = c.paciencia_max
		if is_instance_valid(c._corpo):
			c._corpo.scale *= 0.84
			c._corpo.set_meta("persp_base", (c._corpo.get_meta("persp_base", Vector3.ONE) as Vector3) * 0.84)


func contou(tipo: String, _d: Dictionary) -> void:
	if tipo == "atender":
		somar()
