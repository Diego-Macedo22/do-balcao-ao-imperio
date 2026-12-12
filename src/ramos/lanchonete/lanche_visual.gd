class_name LancheVisual
extends RefCounted
## Pilha de ingredientes (de baixo pra cima) usando os modelos de produto da Marin, ou discos coloridos.


static func criar(ingredientes: Array, ramo: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Lanche"
	var y := 0.0
	for ing in ingredientes:
		var dados: Dictionary = Dados.produtos.get(ing, {})
		var altura := float(dados.get("altura", 0.02))
		var largura := 0.11 if ing != "alface" else 0.125
		var peca := Visuais.modelo("produto", str(ing), ramo, Vector3(largura, altura, largura),
			{"forma": "cilindro", "cor": Color(str(dados.get("cor_placeholder", "#999999")))})
		peca.position.y = y
		raiz.add_child(peca)
		y += altura
	return raiz
