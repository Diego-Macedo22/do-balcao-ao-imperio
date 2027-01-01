class_name CmdMundo
extends RefCounted
## Mod Menu: ir pra qualquer canto da cidade.


static func comandos(loja: Loja) -> Array:
	return [
		{"id": "ir", "cat": "mundo", "icone": "icone_mapa", "nome": "lab_ir", "fecha": true, "opcoes": func(): return lugares(loja)},
		{"id": "loja", "cat": "mundo", "icone": "app_vendas", "nome": "lab_ir_loja", "fecha": true, "acao": func(): levar(loja, Vector3(0, 0.05, loja.retangulo_lote().end.y - 1.5))},
		{"id": "frete", "cat": "eventos", "icone": "app_vendas", "nome": "lab_frete", "se": loja.frete != null, "fecha": true, "acao": func(): loja.frete.chamar()},
	]


static func levar(loja: Loja, p: Vector3) -> void:
	if loja.jogador.moto != null:
		loja.jogador.moto.descer()
	loja.jogador.velocity = Vector3.ZERO
	loja.jogador.global_position = p + Vector3(0, 0.3, 0)


static func lugares(loja: Loja) -> Array:
	var r := []
	if loja.cidade == null:
		return r
	var m: Dictionary = loja.cidade.marcadores
	for id: String in Imperio.terrenos():
		if m.has(id):
			var frente := Vector3(0, 0, 11.0).rotated(Vector3.UP, float(m[id]["giro"]))
			r.append([Imperio.nome_terreno(id), "icone_mapa", func(): levar(loja, (m[id]["pos"] as Vector3) + frente)])
	return r
