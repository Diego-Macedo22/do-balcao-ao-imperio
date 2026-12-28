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
	visual = _desenho_proprio(opcoes)
	if visual != null:
		visual.position.y += float(opcoes.get("elevar", 0.0))
		forma.position.y += float(opcoes.get("elevar", 0.0))
		add_child(visual)
		return self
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
	var novo := _desenho_proprio(opcoes) if vaos.is_empty() else PortaParede.casca_com_vaos(opcoes, tamanho, vaos)
	if novo != null:
		novo.position.y += float(opcoes.get("elevar", 0.0))
	elif opcoes.has("ladrilho"):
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
	_esticar_pontas()


## Parede original: as aberturas que estão nela, [x0, x1, y0, y1, é porta] contadas do meio, no eixo comprido (Paredes.abrir_casca).
var vaos: Array = []


## Abre (ou fecha) os vãos no desenho e na colisão. Vidro continua sólido; porta deixa passar.
func definir_vaos(novos: Array) -> void:
	if novos == vaos:
		return
	vaos = novos
	var em_z := tamanho.z > tamanho.x
	var comp := tamanho.z if em_z else tamanho.x
	for c in get_children():
		if c is CollisionShape3D:
			remove_child(c)
			c.queue_free()
	var blocos := []  # [de, até, y0, y1]
	var a := -comp / 2.0
	for v: Array in vaos:
		if not v[4]:
			continue
		blocos.append([a, v[0], 0.0, tamanho.y])
		blocos.append([v[0], v[1], v[3], tamanho.y])
		a = v[1]
	blocos.append([a, comp / 2.0, 0.0, tamanho.y])
	for b: Array in blocos:
		if b[1] - b[0] < 0.01 or b[3] - b[2] < 0.01:
			continue
		var cs := CollisionShape3D.new()
		var cx := BoxShape3D.new()
		var l: float = b[1] - b[0]
		cx.size = Vector3(tamanho.x, b[3] - b[2], l) if em_z else Vector3(l, b[3] - b[2], tamanho.z)
		cs.shape = cx
		var m: float = (b[0] + b[1]) / 2.0
		cs.position = Vector3(0, (b[2] + b[3]) / 2.0, m) if em_z else Vector3(m, (b[2] + b[3]) / 2.0, 0)
		add_child(cs)
	(loja as Loja).revestir(self)


## Peça que monta o próprio desenho (porta na parede). null = o de sempre.
func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	return null


var _pontas := Vector2.ZERO


## Parede: quanto o desenho passa (ou falta) em cada ponta (-X, +X local) pra fechar a quina com a vizinha
## (Paredes.ajustar_pontas). A colisão não muda.
func definir_pontas(p: Vector2) -> void:
	if p.is_equal_approx(_pontas):
		return
	_pontas = p
	_esticar_pontas()


func _esticar_pontas() -> void:
	if visual != null and (_pontas != Vector2.ZERO or visual.has_meta("esticada")):
		visual.set_meta("esticada", true)
		visual.scale.x = (tamanho.x + _pontas.x + _pontas.y) / tamanho.x
		visual.position.x = (_pontas.y - _pontas.x) / 2.0


## Parede com uma tinta de cada lado (The Sims): duas metades finas, uma com cada módulo.
## A frente é o +Z local da parede comprida em x (ou +X na comprida em z).
static func _ladrilho(opcoes: Dictionary, t: Vector3) -> Node3D:
	var frente := str(opcoes["ladrilho"])
	var tras := str(opcoes.get("ladrilho_tras", frente))
	if PisosLoja.proprio(frente):
		return PisosLoja.desenho(frente, t)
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
		# cada cor fica na sua metade da espessura. O módulo tem 15 cm próprios: sem afinar, as duas metades de uma parede de
		# dentro ocupavam o mesmo lugar e brigavam na tela
		var esp := (t.x if em_z else t.z) / 2.0
		var meia_esp := _meia_espessura(v, em_z)
		var fino := esp / (meia_esp * 2.0) if meia_esp > 0.001 else 1.0
		v.scale = Vector3(fino, 1, 1) if em_z else Vector3(1, 1, fino)
		v.position = (Vector3(esp / 2.0, 0, 0) if em_z else Vector3(0, 0, esp / 2.0)) * float(lado[1])
		raiz.add_child(v)
	return raiz


static func _meia_espessura(v: Node3D, em_z: bool) -> float:
	var b: AABB = v.get_meta("caixa", AABB())
	return b.end.x if em_z else b.end.z


## Quanto a face desenhada fica pra dentro da caixa de colisão (parede de um módulo só: 2,5 cm). Quem encosta
## alguma coisa na parede por raio (mofo) desconta isto pra não flutuar nem ficar engolido (negativo: passa da caixa).
func recuo_da_face() -> float:
	if visual == null or tamanho.y <= 1.0:
		return 0.0
	var em_z := tamanho.z > tamanho.x
	var m := 0.0
	for v: Node3D in [visual] + visual.get_children().filter(func(q): return q is Node3D):
		if v.has_meta("caixa"):
			var b: AABB = (v.transform if v != visual else Transform3D()) * (v.get_meta("caixa") as AABB)
			m = maxf(m, b.end.x if em_z else b.end.z)
	return minf(tamanho.x, tamanho.z) / 2.0 - m if m > 0.0 else 0.0


func acao(_jogador: Jogador) -> String:
	return ""


func interagir(_jogador: Jogador) -> void:
	pass
