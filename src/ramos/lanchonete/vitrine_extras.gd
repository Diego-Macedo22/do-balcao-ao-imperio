class_name VitrineExtras
extends ObjetoLoja
## Estação de extras prontos (estufa de salgados, vitrine de doces, freezer de sorvete): os itens ficam
## expostos em cima, cada um é um alvo (ItemExtra) pra pegar com a mão vazia. Estoque sem fim (o custo já
## está no preço do extra).

var itens: Array = []
var alvos := {}  # id → ItemExtra


func preparar() -> void:
	_montar_itens()


## Liberou uma cozinha: a estação passa a expor os itens novos dela.
func atualizar_itens() -> void:
	for alvo in alvos.values():
		if is_instance_valid(alvo):
			(alvo as Node).free()
	alvos.clear()
	_montar_itens()


func _montar_itens() -> void:
	itens = Extras.da_estacao(id_peca)
	var n := itens.size()
	var largura := tamanho.x * 0.8
	var topo := tamanho.y + float(Dados.peca(id_peca).get("elevar", 0.0))
	for i in n:
		var id: String = itens[i]
		var alvo := ItemExtra.new()
		alvo.estacao = self
		alvo.id = id
		alvo.name = "Item_" + id
		add_child(alvo)
		alvo.position = Vector3(-largura / 2.0 + largura * (i + 0.5) / float(n), topo, 0.02)
		alvo.montar()
		alvos[id] = alvo


## Onde o garçom fica pra pegar.
func ponto_uso() -> Vector3:
	return to_global(Vector3(0, 0, tamanho.z / 2.0 + 0.6))


func acao(j: Jogador) -> String:
	if itens.is_empty():
		return ""
	return (alvos[itens[0]] as ItemExtra).acao(j)


func interagir(j: Jogador) -> void:
	if not itens.is_empty():
		(alvos[itens[0]] as ItemExtra).interagir(j)


## Tira um da estação (o garçom e o jogador): {"tipo": "extra", "item": id}.
func tirar(id: String) -> Dictionary:
	if alvos.has(id):
		(alvos[id] as ItemExtra).pulinho()
	Visuais.tocar("pegar")
	return {"tipo": "extra", "item": id}
