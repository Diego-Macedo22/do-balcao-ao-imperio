class_name CmdMinijogos
extends RefCounted
## Mod Menu: qualquer minijogo na hora, sem esperar o cliente certo aparecer.


static func comandos(loja: Loja) -> Array:
	var cozinha := not Negocio.atual().eh_varejo()
	return [
		{"id": "pizza", "cat": "minigames", "icone": "conquista_pizzaiolo", "nome": "lab_pizza", "fecha": true, "se": cozinha, "opcoes": func(): return [4, 6, 8, 12].map(func(n):
			return [Dados.t("lab_pizza_n", {"n": n}), "conquista_pizzaiolo", func(): pedir(loja, _receita_pizza(), {"pedacos": n})])},
		{"id": "pizza_etapa", "cat": "minigames", "icone": "conquista_pizzaiolo", "nome": "lab_pizza_etapa", "fecha": true, "se": cozinha, "opcoes": func(): return ["massa", "molho_tomate", "queijo", "servir"].map(func(e):
			return [Dados.t("lab_pizza_" + e), "conquista_pizzaiolo", func(): _etapa_da_pizza(loja, e)])},
		{"id": "prato", "cat": "minigames", "icone": "acao_servir", "nome": "lab_prato", "fecha": true, "se": cozinha, "opcoes": func(): return ModoTeste.receitas().map(func(r):
			return [Dados.nome_receita(r), "acao_servir", func(): pedir(loja, r)])},
	]


static func _receita_pizza() -> String:
	for r in ModoTeste.receitas():
		if PizzaVisual.eh_receita(r):
			return r
	return ""


## Abre a bancada já na etapa escolhida, com a pizza pronta até ali.
static func _etapa_da_pizza(loja: Loja, etapa: String) -> void:
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	var bp := loja.bancada_pizza
	if not is_instance_valid(bp):
		return
	bp.descartar()
	var tem: Array = {"massa": ["massa"], "molho_tomate": ["massa", "molho_tomate"], "queijo": ["massa", "molho_tomate", "queijo"]}.get(etapa, ["massa", "molho_tomate", "queijo", "calabresa", "calabresa", "azeitona"])
	bp.receber({"coberturas": tem, "ponto": "pronto" if etapa == "servir" else "cru", "seed": randi() % 1000, "forno_t": 0.0, "oregano": false,
		"fatiada": etapa == "servir", "cortes": CortePizza.iguais(8, 0.2) if etapa == "servir" else []})
	loja.abrir_pizza(bp)
	var tela := loja._tela_aberta as TelaPizza
	if etapa == "servir":
		tela._on_servir()
	else:
		tela._soltou(etapa, true)


static func pedir(loja: Loja, receita: String, ajustes := {}) -> void:
	ModoTeste.equipar(loja)
	ModoTeste.encher()
	ModoTeste.pedir(loja, receita, ajustes)
