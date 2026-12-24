class_name ObjetoLoja
extends StaticBody3D
## Base de tudo que fica parado na loja: colisão em caixa + visual da Marin (ou placeholder).
## Quem herda e quer ser interagível sobrescreve acao() e interagir().

var loja: Node = null
var tamanho: Vector3 = Vector3.ONE
var visual: Node3D = null
var id_peca := ""  # id no catálogo data/construcao.json
var bloqueia := true  # cliente desvia (grade de navegação)


func montar(p_loja: Node, categoria: String, id: String, p_tamanho: Vector3, opcoes: Dictionary = {}, interagivel: bool = true) -> ObjetoLoja:
	loja = p_loja
	tamanho = p_tamanho
	name = id.capitalize().replace(" ", "")
	collision_layer = 1 | (2 if interagivel else 0)
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = p_tamanho
	forma.shape = caixa
	forma.position.y = p_tamanho.y / 2.0
	add_child(forma)
	var sombra := SombraContato.da_peca(p_tamanho, opcoes)
	if sombra != null:
		add_child(sombra)
	var ramo := Jogo.ramo if categoria == "loja" or categoria == "produto" else ""
	if opcoes.has("ladrilho"):
		# parede/piso feitos de módulos da Marin repetidos (a cor escolhida no catálogo de pintura)
		visual = _ladrilho(opcoes, p_tamanho)
		if visual != null:
			add_child(visual)
			return self
	visual = Visuais.modelo(categoria, id, ramo, p_tamanho, opcoes)
	if visual.name != "Placeholder" and opcoes.has("escala"):
		visual.scale = opcoes["escala"]  # modelo feito na escala antiga (adulto); encolhido pro mundo chibi
	add_child(visual)
	# pendurado (quadro, luminária de parede/teto): a peça fica no chão, o desenho e a colisão sobem
	var elevar := float(opcoes.get("elevar", 0.0))
	visual.position.y += elevar
	forma.position.y += elevar
	if opcoes.has("luz"):
		var luz := OmniLight3D.new()
		luz.position = opcoes["luz"] + Vector3(0, elevar, 0)
		luz.omni_range = 3.5
		luz.light_energy = 0.45
		luz.light_color = Color("#FFDFAE")
		add_child(luz)
	return self


## Troca só o desenho (pintura nova da parede, porta na cor nova). Colisão e posição ficam.
func refazer_visual(categoria: String, id: String, opcoes: Dictionary) -> void:
	var ramo := Jogo.ramo if categoria == "loja" or categoria == "produto" else ""
	var novo: Node3D = null
	if opcoes.has("ladrilho"):
		novo = _ladrilho(opcoes, tamanho)
	if novo == null:
		novo = Visuais.modelo(categoria, id, ramo, tamanho, opcoes)
		if novo.name != "Placeholder" and opcoes.has("escala"):
			novo.scale = opcoes["escala"]
		novo.position.y += float(opcoes.get("elevar", 0.0))
	if visual != null:
		visual.queue_free()
	visual = novo
	add_child(visual)


## Parede com uma tinta de cada lado (The Sims): duas metades finas, uma com cada módulo.
## A frente é o +Z local da parede comprida em x (ou +X na comprida em z).
static func _ladrilho(opcoes: Dictionary, t: Vector3) -> Node3D:
	var frente := str(opcoes["ladrilho"])
	var tras := str(opcoes.get("ladrilho_tras", frente))
	if tras == frente or t.y <= 1.0 or not ResourceLoader.exists(Visuais.caminho("construcao", tras)):
		return Visuais.ladrilhar("construcao", frente, t)
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var em_z := t.z > t.x
	var meia := Vector3(t.x / 2.0, t.y, t.z) if em_z else Vector3(t.x, t.y, t.z / 2.0)
	var desloc := Vector3(t.x / 4.0, 0, 0) if em_z else Vector3(0, 0, t.z / 4.0)
	for lado in [[frente, 1.0], [tras, -1.0]]:
		var v := Visuais.ladrilhar("construcao", str(lado[0]), meia)
		if v == null:
			return Visuais.ladrilhar("construcao", frente, t)
		v.position = desloc * float(lado[1])
		raiz.add_child(v)
	return raiz


func acao(_jogador: Jogador) -> String:
	return ""


func interagir(_jogador: Jogador) -> void:
	pass
