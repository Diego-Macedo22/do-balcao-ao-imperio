class_name NegocioQuiosque
extends NegocioRestaurante
## Quiosque de praia: pequeno, sem zelador, sem obra e sem burocracia. O dia sem o jogador é o mesmo do restaurante,
## com o cozinheiro nos petiscos e o bartender nos drinks.


func criar_loja() -> Loja:
	return LojaQuiosque.new()


## Uniforme de praia por cargo (fontes_blender/vida/banhistas.py).
func modelo_da_equipe(funcao: String, sexo: String) -> String:
	var id := "praia_%s_%s" % [funcao, sexo if sexo in ["f", "m"] else ("f" if hash(funcao) % 2 == 0 else "m")]
	return id if Visuais.existe("personagem", id) else ""


func visual_do_cliente(_tipo: String) -> String:
	return "praia"


func cargos_do_salao() -> Array:
	return ["cozinheiro", "bartender", "atendente", "garcom"]


func peca_serve(id: String) -> bool:
	var p := Dados.peca(id)
	if p.has("ramos"):
		return (p["ramos"] as Array).has(ramo)
	return (Dados.praia["serve"] as Array).has(id) or (Dados.praia["serve_grupos"] as Array).has(str(p.get("grupo", "")))


func estado_inicial(_porte: Dictionary) -> Dictionary:
	var r := Dados.ramo(ramo)
	return {"estoque_estacao": Jogo._para_int(r["estoque_inicial_estacao"]), "estoque_reserva": Jogo._para_int(r["estoque_inicial_reserva"]),
		"obra": {"feitas": [], "liberados": []}, "equipamentos": []}


## A empresa passa a comprar o que as duas bancadas da casa usam; o resto vem com a estação dele (Jogo.liberar_acompanhamentos).
func ao_inaugurar() -> void:
	for ing: String in Dados.ramo(ramo)["estoque_inicial_estacao"]:
		if not Jogo.liberados.has(ing):
			Jogo.liberados.append(ing)


func _cozinha() -> Array:
	return Jogo.funcionarios.filter(func(f): return str(f["funcao"]) in ["cozinheiro", "bartender"])


## Uma estação, uma pessoa: o bar é do bartender e o fogo é do cozinheiro.
func postos_de(cargo: String, layout: Dictionary) -> int:
	var do_bar := (layout.get("pecas", []) as Array).filter(func(e): return str(e.get("id", "")) == "bar_praia").size()
	match cargo:
		"bartender": return do_bar
		"cozinheiro": return int(Operacao.contar(layout)["estacoes"]) - do_bar
	return super(cargo, layout)
