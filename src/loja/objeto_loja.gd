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
	for lado in [[frente, 1.0], [tras, -1.0]]:
		var v := Visuais.ladrilhar("construcao", str(lado[0]), meia)
		if v == null:
			return Visuais.ladrilhar("construcao", frente, t)
		# o módulo tem espessura própria (15 cm): a face de fora fica rente à da colisão. Centrada na metade, ela
		# passava 2,5 cm da colisão e engolia o que fica encostado na parede (mofo do Dia 0, quadro)
		var folga := (t.x if em_z else t.z) / 2.0 - _meia_espessura(v, em_z)
		var desloc := Vector3(folga, 0, 0) if em_z else Vector3(0, 0, folga)
		v.position = desloc * float(lado[1])
		raiz.add_child(v)
	return raiz


static func _meia_espessura(v: Node3D, em_z: bool) -> float:
	var m := 0.0
	for g: MultiMeshInstance3D in v.find_children("*", "MultiMeshInstance3D", true, false):
		var b := g.multimesh.get_aabb()
		m = maxf(m, b.end.x if em_z else b.end.z)
	return m


## Quanto a face desenhada fica pra dentro da caixa de colisão (parede de um módulo só: 2,5 cm). Quem encosta
## alguma coisa na parede por raio (mofo) desconta isto pra não flutuar nem ficar engolido (negativo: passa da caixa).
func recuo_da_face() -> float:
	if visual == null or tamanho.y <= 1.0:
		return 0.0
	var em_z := tamanho.z > tamanho.x
	var m := 0.0
	for g: MultiMeshInstance3D in visual.find_children("*", "MultiMeshInstance3D", true, false):
		var pai := g.get_parent() as Node3D
		var fora := pai.position if pai != visual else Vector3.ZERO
		var b := g.multimesh.get_aabb()
		m = maxf(m, (fora.x + b.end.x) if em_z else (fora.z + b.end.z))
	return minf(tamanho.x, tamanho.z) / 2.0 - m if m > 0.0 else 0.0


func acao(_jogador: Jogador) -> String:
	return ""


func interagir(_jogador: Jogador) -> void:
	pass
