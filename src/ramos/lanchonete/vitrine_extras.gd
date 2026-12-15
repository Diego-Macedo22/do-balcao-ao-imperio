class_name VitrineExtras
extends ObjetoLoja
## Estação de extras prontos (estufa de salgados, vitrine de doces, freezer de sorvete): os itens ficam
## expostos em cima, cada um é um alvo (ItemExtra) pra pegar com a mão vazia. Estoque sem fim (o custo já
## está no preço do extra).

var itens: Array = []
var alvos := {}  # id → ItemExtra


func preparar() -> void:
	itens = Extras.da_estacao(id_peca)
	var cat := Dados.peca(id_peca)
	var n := itens.size()
	var largura := float(cat.get("itens_largura", tamanho.x * 0.8))
	# itens_pos: dentro do vidro (estufa, vitrine, freezer); sem ele, em cima da peça
	var base := Vector3(0, tamanho.y + float(cat.get("elevar", 0.0)), 0.02)
	if cat.has("itens_pos"):
		var p: Array = cat["itens_pos"]
		base = Vector3(p[0], p[1], p[2])
	for i in n:
		var id: String = itens[i]
		var alvo := ItemExtra.new()
		alvo.estacao = self
		alvo.id = id
		alvo.escala = float(cat.get("itens_escala", ItemExtra.ESCALA))
		alvo.travessa_visivel = bool(cat.get("itens_travessa", true))
		alvo.name = "Item_" + id
		add_child(alvo)
		alvo.position = base + Vector3(-largura / 2.0 + largura * (i + 0.5) / float(n), 0, 0)
		alvo.montar()
		alvos[id] = alvo


## O item pra onde o jogador está olhando: com os itens atrás do vidro, o raio bate na estação,
## então vale o item mais perto da linha de mira.
func item_mirado(j: Jogador) -> String:
	if itens.is_empty():
		return ""
	if j == null or j.camera == null:
		return itens[0]
	var origem := j.camera.global_position
	var dir := -j.camera.global_basis.z.normalized()
	var melhor: String = itens[0]
	var menor := INF
	for id in itens:
		var p := (alvos[id] as Node3D).global_position + Vector3(0, 0.05, 0)
		var v := p - origem
		var d := (v - dir * v.dot(dir)).length()
		if d < menor:
			menor = d
			melhor = id
	return melhor


## Onde o garçom fica pra pegar.
func ponto_uso() -> Vector3:
	return to_global(Vector3(0, 0, tamanho.z / 2.0 + 0.6))


func acao(j: Jogador) -> String:
	if itens.is_empty():
		return ""
	return (alvos[item_mirado(j)] as ItemExtra).acao(j)


func interagir(j: Jogador) -> void:
	if not itens.is_empty():
		(alvos[item_mirado(j)] as ItemExtra).interagir(j)


## Tira um da estação (o garçom e o jogador): {"tipo": "extra", "item": id}.
func tirar(id: String) -> Dictionary:
	if alvos.has(id):
		(alvos[id] as ItemExtra).pulinho()
	Visuais.tocar("pegar")
	return {"tipo": "extra", "item": id}
