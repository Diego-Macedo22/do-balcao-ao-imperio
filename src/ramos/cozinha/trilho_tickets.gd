class_name TrilhoTickets
extends Node3D
## O trilho de pedidos pendurado em cima da bancada (como nas cozinhas de verdade): cada pedido
## anotado vira uma comandinha de papel presa no trilho, com o número, o nome e os ingredientes
## desenhados em ordem. Dá pra ler de pé e também na câmera de cima da bancada.

const MAX := 3
const PAPEL := Vector2(0.19, 0.24)
const PASSO := 0.215
const ICONE := 0.046
const ALTURA_BARRA := 0.42  # trilho_comandas.glb: centro da barra acima da base

var com_modelo := false  # com o modelo, cada comanda vai num prendedor fixo (x −0,215, 0, +0,215)

var loja: Node
var filtro: Callable  # (Pedido) -> bool: a pizzaria só mostra pizza; vazio = tudo
var _desenhado := ""


static func criar(p_loja: Node, largura: float, p_filtro := Callable()) -> TrilhoTickets:
	var t := TrilhoTickets.new()
	t.name = "TrilhoTickets"
	t.loja = p_loja
	t.filtro = p_filtro
	if Visuais.existe("loja", "trilho_comandas", Jogo.ramo):
		# modelo do Duet: pés na bancada e barra em y 0,42; o nó fica na altura da barra
		var modelo := Visuais.modelo("loja", "trilho_comandas", Jogo.ramo, Vector3(0.93, 0.44, 0.1))
		modelo.position.y = -ALTURA_BARRA
		t.add_child(modelo)
		t.com_modelo = true
		return t
	var barra := MeshInstance3D.new()
	barra.name = "Barra"
	var m := BoxMesh.new()
	m.size = Vector3(largura, 0.025, 0.035)
	barra.mesh = m
	barra.material_override = Visuais.material(Color("#B9C0C7"))
	t.add_child(barra)
	for lado in [-1, 1]:  # suportes até a parede/bancada
		var s := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.02, 0.4, 0.02)
		s.mesh = sm
		s.material_override = barra.material_override
		s.position = Vector3(lado * (largura / 2.0 - 0.02), -0.2, -0.01)
		t.add_child(s)
	return t


func _ready() -> void:
	Eventos.pedidos_mudaram.connect(atualizar)
	atualizar()


func pedidos() -> Array:
	if loja == null or not ("tickets" in loja):
		return []
	var lista: Array = loja.tickets
	if filtro.is_valid():
		lista = lista.filter(filtro)
	return lista.slice(0, MAX)


func atualizar() -> void:
	var lista := pedidos()
	var chave := Dados.idioma + ",".join(lista.map(func(p): return "%d:%s" % [p.numero, p.receita]))
	if chave == _desenhado:
		return
	_desenhado = chave
	for f in get_children():
		if str(f.name).begins_with("Ticket"):
			f.queue_free()
	var x0 := -PASSO if com_modelo else -float(lista.size() - 1) * PASSO / 2.0
	for k in lista.size():
		var tk := _ticket(lista[k])
		tk.name = "Ticket%d" % k
		tk.position = Vector3(x0 + k * PASSO, -0.012, 0.022)
		tk.rotation.x = -0.6  # inclinado pra trás: lê de pé e de cima
		add_child(tk)
		# entra balançando, preso no trilho
		tk.rotation.z = 0.25
		var tw := tk.create_tween()
		tw.tween_property(tk, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _ticket(p: Pedido) -> Node3D:
	var raiz := Node3D.new()
	var papel := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = PAPEL
	papel.mesh = q
	papel.position.y = -PAPEL.y / 2.0
	var mat := Visuais.material(Color("#FFF8E6")).duplicate() as StandardMaterial3D  # o do cache é compartilhado
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists("res://assets/ui/comanda_papel.png"):  # papel serrilhado da Marin
		mat.albedo_color = Color.WHITE
		mat.albedo_texture = load("res://assets/ui/comanda_papel.png")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	papel.material_override = mat
	raiz.add_child(papel)
	var prendedor := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.05, 0.02, 0.012)
	prendedor.mesh = pm
	prendedor.material_override = Visuais.material(Color("#5C6670"))
	prendedor.position = Vector3(0, -0.005, 0.004)
	raiz.add_child(prendedor)
	var titulo := Label3D.new()
	titulo.text = ("#%d %s" % [p.numero, Dados.nome_receita(p.receita)]) if p.delivery == "" \
		else Dados.t("ticket_delivery", {"n": p.numero, "pedido": Dados.nome_receita(p.receita)})
	if p.drive != "":
		titulo.text = Dados.t("dt_ticket", {"n": p.numero, "pedido": Dados.nome_receita(p.receita)})
	titulo.font_size = 54
	titulo.pixel_size = 0.0007
	titulo.modulate = Color("#3A2A1E")
	titulo.outline_size = 0
	titulo.width = PAPEL.x / 0.0007
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.position = Vector3(0, -0.045, 0.002)
	raiz.add_child(titulo)
	# ingredientes de cima pra baixo (a ordem da pilha de baixo pra cima, lida no papel do topo)
	var ordem := p.esperado(Dados.ramo(Jogo.ramo)).duplicate()
	if ordem.has("pao"):
		ordem.append("pao")
	ordem.reverse()
	var colunas := 3 if ordem.size() > 4 else 2
	for k in ordem.size():
		var ic := Sprite3D.new()
		ic.texture = Visuais.icone_do_jogo(str(ordem[k]))
		if ic.texture == null:
			continue
		ic.pixel_size = ICONE / maxf(ic.texture.get_width(), 1.0)
		ic.double_sided = false
		var col := k % colunas
		var lin := k / colunas
		ic.position = Vector3((col - (colunas - 1) / 2.0) * 0.056, -0.11 - lin * 0.05, 0.003)
		raiz.add_child(ic)
	return raiz
