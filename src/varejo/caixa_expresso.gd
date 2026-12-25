class_name CaixaExpresso
extends CaixaRegistradora
## Caixa de autoatendimento: o freguês passa sozinho o que comprou (até MAXIMO peças). Mais devagar que um bom operador, mas não
## falta e não entra na folha.

const MAXIMO := 3
const POR_PECA := 2.6

var _t := 0.0
var _de: ClienteVarejo = null


func preparar() -> void:
	pass


func acao(_j: Jogador) -> String:
	return ""


func animar_cobranca() -> void:
	pass


func _process(delta: float) -> void:
	var fila: Array = loja.fila_de(self)
	var c: ClienteVarejo = fila[0] if not fila.is_empty() else null
	if c == null or c.estado != "caixa" or not c.chegou():
		_de = null
		return
	if c != _de:
		_de = c
		c.reservado = true
		_t = POR_PECA * c.sacola.size() + 1.5
	var antes := int(_t / POR_PECA)
	_t -= delta
	if int(_t / POR_PECA) != antes:
		Visuais.tocar_em("bip_caixa", global_position + Vector3.UP, -8.0)
	if _t <= 0.0:
		_de = null
		c.pagar(0.35)
