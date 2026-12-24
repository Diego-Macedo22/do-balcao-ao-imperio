class_name PrateleiraCozinha
extends Geladeira
## Estante da cozinha: o estoque de verdade (pedido do Diego). Começa vazia e mostra só o que foi
## guardado: a caixa que o caminhão deixou na calçada vem pra cá na mão e aparece no andar; pegar
## daqui (pra repor a estação) tira de lá. Divide o estoque com a geladeira.
## Modelo do Duet `loja/lanchonete/prateleira_cozinha.glb` (estante aramada de 4 andares); sem ele,
## uma estante de madeira com os mesmos andares feita aqui.

const MADEIRA := Color("#C9935F")
const MADEIRA_ESCURA := Color("#9C6B43")

## Altura do tampo de cada andar, de baixo pra cima (as do modelo do Duet).
const ANDARES: Array[float] = [0.14, 0.58, 1.02, 1.46]
const ANDARES_ESTOQUE := [1.02, 0.58, 0.14]  # na altura da mão primeiro; o de cima é das bandejas

const SLOTS_POR_ANDAR := 3

var _estoque: Node3D


func preparar() -> void:
	if visual == null or visual.name == "Placeholder":
		if visual != null:
			visual.queue_free()
		visual = _madeira()
		add_child(visual)
	_estoque = Node3D.new()
	_estoque.name = "Estoque"
	add_child(_estoque)
	Eventos.estoque_mudou.connect(_mostrar_estoque)
	_mostrar_estoque()
	_chamar_bandeja.call_deferred()


## A bandeja do garçom mora aqui: o painel de ferramentas põe o gancho dela no andar de cima.
func _chamar_bandeja() -> void:
	if loja != null and loja.suporte_vassoura != null and is_instance_valid(loja.suporte_vassoura):
		loja.suporte_vassoura.atualizar()


func _exit_tree() -> void:
	# vendida/levantada: a bandeja volta pro canto da limpeza até a prateleira voltar
	if loja != null and is_instance_valid(loja) and not loja.is_queued_for_deletion() and loja.is_inside_tree() \
			and loja.suporte_vassoura != null and is_instance_valid(loja.suporte_vassoura) and not loja.suporte_vassoura.is_queued_for_deletion():
		loja.suporte_vassoura.atualizar.call_deferred()


func acao(j: Jogador) -> String:
	if j.segura("bandeja") and loja.suporte_vassoura != null:
		return loja.suporte_vassoura.acao(j)  # guardar a bandeja aqui
	var t := super(j)
	return Dados.t("acao_prateleira_vazia") if t == Dados.t("acao_geladeira_vazia") else t


func interagir(j: Jogador) -> void:
	if j.segura("bandeja") and loja.suporte_vassoura != null:
		loja.suporte_vassoura.interagir(j)
		return
	super(j)


## Uma caixinha por ingrediente guardado (com o produto em cima e quantas caixas tem), andar por andar.
func _mostrar_estoque() -> void:
	if _estoque == null:
		return
	for f in _estoque.get_children():
		f.queue_free()
	var i := 0
	var ings := Jogo.estoque_reserva.keys()
	ings.sort()
	for ing in ings:
		var n := int(Jogo.estoque_reserva[ing])
		if n <= 0 or not Dados.produtos.has(ing):
			continue
		if i >= ANDARES_ESTOQUE.size() * SLOTS_POR_ANDAR:
			break
		var x := (float(i % SLOTS_POR_ANDAR) - 1.0) * tamanho.x / 3.2
		var slot := Node3D.new()
		slot.position = Vector3(x, float(ANDARES_ESTOQUE[int(i / SLOTS_POR_ANDAR)]), 0.0)
		_estoque.add_child(slot)
		var cx := Visuais.modelo("prop", "caixa_papelao", "", Vector3(0.24, 0.15, 0.2), {"cor": Color("#B08A5A")})
		_caber(cx, 0.24)
		slot.add_child(cx)
		var prod := Visuais.modelo("produto", str(ing), Jogo.ramo, Vector3(0.1, 0.05, 0.1),
			{"forma": "cilindro", "cor": Color(str(Dados.produtos[ing].get("cor_placeholder", "#999999")))})
		_caber(prod, 0.11)
		prod.position.y = Vitrine.caixa_de(cx).end.y * cx.scale.y + 0.005
		slot.add_child(prod)
		if n > 1:
			var l := Label3D.new()
			l.text = "×%d" % n
			l.font_size = 48
			l.outline_size = 10
			l.pixel_size = 0.003
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = Vector3(0, prod.position.y + 0.12, 0.1)
			slot.add_child(l)
		for g in slot.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i += 1


## Encolhe o modelo pra caber em `largura` (m) no andar (os modelos vêm em tamanhos variados).
func _caber(no: Node3D, largura: float) -> void:
	var c := Vitrine.caixa_de(no)
	var maior := maxf(c.size.x * no.scale.x, c.size.z * no.scale.z)
	if maior > largura:
		no.scale *= largura / maior


## Andares de tábua com laterais e fundo, madeira clara (cozy, sem quinas vivas demais).
func _madeira() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var clara := Visuais.material(MADEIRA)
	var escura := Visuais.material(MADEIRA_ESCURA)
	for y in ANDARES:
		var t := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(tamanho.x, 0.04, tamanho.z)
		t.mesh = b
		t.material_override = clara
		t.position.y = y - 0.02
		raiz.add_child(t)
	for lado in [-1.0, 1.0]:
		var l := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.04, tamanho.y, tamanho.z)
		l.mesh = b
		l.material_override = escura
		l.position = Vector3(lado * (tamanho.x / 2.0 - 0.02), tamanho.y / 2.0, 0)
		raiz.add_child(l)
	var fundo := MeshInstance3D.new()
	var bf := BoxMesh.new()
	bf.size = Vector3(tamanho.x - 0.06, tamanho.y - 0.14, 0.015)
	fundo.mesh = bf
	fundo.material_override = escura
	fundo.position = Vector3(0, 0.14 + (tamanho.y - 0.14) / 2.0, -tamanho.z / 2.0 + 0.01)
	raiz.add_child(fundo)
	return raiz
