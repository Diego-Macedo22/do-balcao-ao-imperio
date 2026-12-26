class_name CmdMinijogos
extends RefCounted
## Mod Menu: qualquer minijogo na hora, sem esperar o cliente certo aparecer.


static func comandos(loja: Loja) -> Array:
	var cozinha := not Negocio.atual().eh_varejo()
	return [
		{"id": "pizza", "cat": "minigames", "icone": "conquista_pizzaiolo", "nome": "lab_pizza", "fecha": true, "se": cozinha, "opcoes": func(): return [4, 6, 8, 12].map(func(n):
			return [Dados.t("lab_pizza_n", {"n": n}), "conquista_pizzaiolo", func(): pedir(loja, _receita_pizza(), {"pedacos": n})])},
		{"id": "prato", "cat": "minigames", "icone": "acao_servir", "nome": "lab_prato", "fecha": true, "se": cozinha, "opcoes": func(): return ModoTeste.receitas().map(func(r):
			return [Dados.nome_receita(r), "acao_servir", func(): pedir(loja, r)])},
	]


static func _receita_pizza() -> String:
	for r in ModoTeste.receitas():
		if PizzaVisual.eh_receita(r):
			return r
	return ""


static func pedir(loja: Loja, receita: String, ajustes := {}) -> void:
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	ModoTeste.pedir(loja, receita, ajustes)
